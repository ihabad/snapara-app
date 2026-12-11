package com.example.snapara_app.storage

import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import android.os.StatFs
import java.io.File
import java.io.RandomAccessFile
import java.util.UUID
import net.zetetic.database.sqlcipher.SQLiteDatabase

internal data class ProbeIdentity(val environment: String, val account: String) {
    init {
        if (environment !in setOf("syntheticTest", "syntheticPreview") ||
            !account.matches(Regex("fixture-[a-z0-9-]{1,64}"))) fail("locked")
    }

    val partition: String = sha256("$environment\u0000$account".toByteArray(Charsets.UTF_8)).hex()
}

internal fun newOpaqueId(): String = UUID.randomUUID().toString().replace("-", "")

internal class PrivateVault private constructor(
    private val dir: File,
    private val identity: ProbeIdentity,
    private val keys: PartitionKeys,
    private val db: SQLiteDatabase,
    private val partitionLock: RandomAccessFile,
    private val availableBytes: (File) -> Long,
) : AutoCloseable {
    private val journals = checkedDirectory(File(dir, "pending"))
    private val objects = checkedDirectory(File(dir, "media"))

    companion object {
        private val heldPartitions = mutableSetOf<String>()

        fun open(
            root: File,
            identity: ProbeIdentity,
            availableBytes: (File) -> Long = { StatFs(it.path).availableBytes },
        ): PrivateVault {
            val dir = File(root, identity.partition)
            val create = dir.mkdir()
            if (create) syncDirectory(root)
            if (!dir.isDirectory) fail("recovery")
            val lock = lockPartition(dir)
            try {
                val file = File(dir, "catalog.db")
                if (!create && !file.isFile) fail("recovery")
                val keys = PartitionKeys.open(dir, identity.partition, create)
                try {
                    val db = MediaCatalog.connect(file, keys.database, create)
                    try {
                        MediaCatalog.prepare(db, create)
                        val vault = PrivateVault(dir, identity, keys, db, lock, availableBytes)
                        vault.reconcile()
                        if (create) syncDirectory(dir)
                        return vault
                    } catch (error: Throwable) {
                        db.close()
                        throw error
                    }
                } catch (error: Throwable) {
                    keys.close()
                    throw error
                }
            } catch (error: Throwable) {
                releasePartition(dir, lock)
                throw error
            }
        }

        @Synchronized
        private fun lockPartition(dir: File): RandomAccessFile {
            // Do not open a second descriptor: closing one can release process-wide locks.
            if (!heldPartitions.add(dir.path)) fail("locked")
            try {
                val handle = RandomAccessFile(File(dir, "vault.lock"), "rw")
                try {
                    if (handle.channel.tryLock() == null) fail("locked")
                    return handle
                } catch (error: Throwable) {
                    handle.close()
                    throw error
                }
            } catch (error: Throwable) {
                heldPartitions.remove(dir.path)
                throw error
            }
        }

        @Synchronized
        private fun releasePartition(dir: File, handle: RandomAccessFile) {
            try {
                handle.close()
            } finally {
                heldPartitions.remove(dir.path)
            }
        }
    }

    private fun stage(record: MediaRecord) = File(journals, record.id)
    internal fun published(record: MediaRecord) = File(objects, record.id)
    private fun key(record: MediaRecord) = if (record.parent == null) keys.original else keys.thumbnail
    private fun aad(record: MediaRecord) =
        "snapara-media-v1:${identity.partition}:${record.id}:${record.parent.orEmpty()}".toByteArray(Charsets.UTF_8)

    fun save(bytes: ByteArray, parent: String? = null, afterWrite: (() -> Unit)? = null,
             afterPublish: (() -> Unit)? = null, afterReservation: (() -> Unit)? = null,
             capture: CaptureDetails? = null): MediaRecord {
        val limit = if (parent == null) EncryptedMedia.originalLimit else EncryptedMedia.thumbnailLimit
        if (bytes.size !in 1..limit) fail("limit")
        if (parent != null && ready(parent).parent != null) fail("missing")
        // Allow space for authenticated framing and small catalog/journal writes.
        if (availableBytes(dir) < bytes.size.toLong() + 1024 * 1024) fail("lowSpace")
        if (MediaCatalog.pending(db).size >= 32) fail("recovery")
        val record = MediaRecord(newOpaqueId(), bytes.size, sha256(bytes).hex(), parent, true)
        if (capture == null) {
            MediaCatalog.insert(db, record)
        } else {
            check(parent == null)
            MediaCatalog.transaction(db) {
                MediaCatalog.insert(db, record)
                MediaCatalog.insertCapture(db, record.id, capture)
            }
        }
        afterReservation?.invoke()
        EncryptedMedia.write(stage(record), bytes, key(record), aad(record))
        syncDirectory(journals)
        afterWrite?.invoke()
        verify(record, stage(record))
        publish(record)
        afterPublish?.invoke()
        MediaCatalog.markReady(db, record.id)
        return record.copy(pending = false)
    }

    fun findCapture(details: CaptureDetails, digest: String) = MediaCatalog.findCapture(db, details, digest)
    fun captureById(id: String) = MediaCatalog.captureById(db, id)
    fun listCaptures(journey: String?, offset: Int) = MediaCatalog.listCaptures(db, journey, offset)

    fun read(id: String): ByteArray {
        val record = ready(id)
        return EncryptedMedia.read(published(record), record, key(record), aad(record), true)!!
    }

    fun readOriginal(id: String): ByteArray {
        val record = ready(id)
        if (record.parent != null) fail("missing")
        return EncryptedMedia.read(published(record), record, keys.original, aad(record), true)!!
    }

    internal fun verifyWithWrongMediaKey(record: MediaRecord) {
        val wrongKey = key(record).copyOf().also { it[0] = (it[0].toInt() xor 1).toByte() }
        try {
            EncryptedMedia.read(published(record), record, wrongKey, aad(record), false)
        } finally {
            wrongKey.fill(0)
        }
    }

    internal fun pending() = MediaCatalog.pending(db)
    internal fun interruptStage(record: MediaRecord) {
        stage(record).outputStream().use { it.write(0) }
    }

    private fun ready(id: String): MediaRecord {
        if (!opaqueId.matches(id)) fail("missing")
        return MediaCatalog.get(db, id)?.takeUnless { it.pending } ?: fail("missing")
    }

    private fun publish(record: MediaRecord) {
        // The lifetime partition lock excludes other vault writers between the check and rename.
        val destination = published(record)
        if (hasObject(destination)) fail("recovery")
        Os.rename(stage(record).path, destination.path)
        syncDirectory(objects)
        syncDirectory(journals)
    }

    private fun verify(record: MediaRecord, file: File) {
        EncryptedMedia.read(file, record, key(record), aad(record), false)
    }

    private fun hasObject(file: File): Boolean {
        val mode = try {
            Os.lstat(file.path).st_mode
        } catch (error: ErrnoException) {
            if (error.errno == OsConstants.ENOENT) return false
            throw error
        }
        if (!OsConstants.S_ISREG(mode)) fail("recovery")
        return true
    }

    private fun reconcile() {
        for (record in MediaCatalog.pending(db)) {
            val target = published(record)
            val temporary = stage(record)
            val hasTemporary = hasObject(temporary)
            when {
                hasObject(target) -> {
                    verify(record, target)
                    if (hasTemporary) {
                        Os.remove(temporary.path)
                        syncDirectory(journals)
                    }
                }
                hasTemporary -> {
                    verify(record, temporary)
                    publish(record)
                }
                // The pending commit predates the first file write. It was never visible.
                else -> {
                    MediaCatalog.discardUnwrittenReservation(db, record.id)
                    continue
                }
            }
            MediaCatalog.markReady(db, record.id)
        }
    }

    override fun close() {
        try {
            db.close()
        } finally {
            keys.close()
            releasePartition(dir, partitionLock)
        }
    }
}
