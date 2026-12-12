package com.example.snapara_app.storage

import android.content.Context
import android.net.Uri
import android.os.StatFs
import android.os.SystemClock
import com.sun.jna.Library
import com.sun.jna.Native
import com.sun.jna.NativeLong
import com.sun.jna.ptr.LongByReference
import org.json.JSONException
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.EOFException
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.security.MessageDigest
import java.security.SecureRandom
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.ConcurrentHashMap
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import net.zetetic.database.sqlcipher.SQLiteDatabase
import org.json.JSONObject

internal object VaultDocumentUris {
    private const val TOKEN_TTL_MS = 5 * 60_000L
    private const val MAX_TOKENS = 16

    val allowedOutputOperations = setOf("backup_save", "zip_export", "export_save")
    val allowedInputOperations = setOf("backup_restore")

    private data class Entry(
        val uri: Uri,
        val account: String,
        val operation: String,
        val createdAtElapsedMs: Long,
    )

    private val outputs = ConcurrentHashMap<String, Entry>()
    private val inputs = ConcurrentHashMap<String, Entry>()

    private fun prune(map: ConcurrentHashMap<String, Entry>, now: Long) {
        val it = map.entries.iterator()
        while (it.hasNext()) {
            if (now - it.next().value.createdAtElapsedMs > TOKEN_TTL_MS) {
                it.remove()
            }
        }
        while (map.size >= MAX_TOKENS) {
            val oldest = map.entries.minByOrNull { it.value.createdAtElapsedMs }?.key ?: break
            map.remove(oldest)
        }
    }

    fun registerOutput(uri: Uri, account: String, operation: String): String {
        if (operation !in allowedOutputOperations || account.isBlank()) fail("invalidMedia")
        val now = SystemClock.elapsedRealtime()
        prune(outputs, now)
        return newOpaqueId().also { outputs[it] = Entry(uri, account, operation, now) }
    }

    fun registerInput(uri: Uri, account: String, operation: String = "backup_restore"): String {
        if (operation !in allowedInputOperations || account.isBlank()) fail("invalidMedia")
        val now = SystemClock.elapsedRealtime()
        prune(inputs, now)
        return newOpaqueId().also { inputs[it] = Entry(uri, account, operation, now) }
    }

    fun consumeOutput(token: String, expectedAccount: String, expectedOperation: String): Uri? {
        val entry = outputs.remove(token) ?: return null
        if (entry.account != expectedAccount || entry.operation != expectedOperation) return null
        return if (SystemClock.elapsedRealtime() - entry.createdAtElapsedMs <= TOKEN_TTL_MS) {
            entry.uri
        } else {
            null
        }
    }

    fun consumeInput(token: String, expectedAccount: String, expectedOperation: String = "backup_restore"): Uri? {
        val entry = inputs.remove(token) ?: return null
        if (entry.account != expectedAccount || entry.operation != expectedOperation) return null
        return if (SystemClock.elapsedRealtime() - entry.createdAtElapsedMs <= TOKEN_TTL_MS) {
            entry.uri
        } else {
            null
        }
    }

    fun clearForAccount(account: String) {
        outputs.entries.removeIf { it.value.account == account }
        inputs.entries.removeIf { it.value.account == account }
    }

    fun clear() {
        outputs.clear()
        inputs.clear()
    }
}

internal interface SodiumBackupLib : Library {
    fun sodium_init(): Int
    fun crypto_pwhash(
        out: ByteArray,
        outlen: Long,
        passwd: ByteArray,
        passwdlen: Long,
        salt: ByteArray,
        opslimit: Long,
        memlimit: NativeLong,
        alg: Int,
    ): Int

    fun crypto_aead_xchacha20poly1305_ietf_encrypt(
        c: ByteArray,
        clen: LongByReference?,
        m: ByteArray,
        mlen: Long,
        ad: ByteArray,
        adlen: Long,
        nsec: ByteArray?,
        npub: ByteArray,
        k: ByteArray,
    ): Int

    fun crypto_aead_xchacha20poly1305_ietf_decrypt(
        m: ByteArray,
        mlen: LongByReference?,
        nsec: ByteArray?,
        c: ByteArray,
        clen: Long,
        ad: ByteArray,
        adlen: Long,
        npub: ByteArray,
        k: ByteArray,
    ): Int

    fun crypto_secretstream_xchacha20poly1305_statebytes(): NativeLong
    fun crypto_secretstream_xchacha20poly1305_init_push(
        state: com.sun.jna.Pointer,
        header: ByteArray,
        key: ByteArray,
    ): Int

    fun crypto_secretstream_xchacha20poly1305_init_pull(
        state: com.sun.jna.Pointer,
        header: ByteArray,
        key: ByteArray,
    ): Int

    fun crypto_secretstream_xchacha20poly1305_push(
        state: com.sun.jna.Pointer,
        encrypted: ByteArray,
        encryptedLength: LongByReference?,
        clear: ByteArray,
        clearLength: Long,
        associated: ByteArray?,
        associatedLength: Long,
        tag: Byte,
    ): Int

    fun crypto_secretstream_xchacha20poly1305_pull(
        state: com.sun.jna.Pointer,
        clear: ByteArray,
        clearLength: LongByReference?,
        tag: ByteArray,
        encrypted: ByteArray,
        encryptedLength: Long,
        associated: ByteArray?,
        associatedLength: Long,
    ): Int
}

internal object VaultBackupEngine {
    private val MAGIC = "SNPBK1".toByteArray(Charsets.US_ASCII)
    private const val FORMAT_VERSION: Short = 1
    private const val ARGON2ID13 = 2
    private const val SALT_BYTES = 16
    private const val NONCE_BYTES = 24
    private const val KEY_BYTES = 32
    private const val TAG_BYTES = 16
    private const val OPS_LIMIT = 2L
    private const val MEM_LIMIT = 67_108_864L // 64 MiB
    private const val CHUNK_SIZE = 65_536
    private const val STREAM_TAG_FINAL: Byte = 3

    private val sodium: SodiumBackupLib by lazy {
        Native.load("sodium", SodiumBackupLib::class.java).also {
            if (it.sodium_init() < 0) fail("unavailable")
        }
    }

    fun createEncryptedBackup(
        context: Context,
        vault: PrivateVault,
        identity: VaultIdentity,
        db: SQLiteDatabase,
        password: String,
        enableRecoveryKey: Boolean,
        outputUri: Uri,
    ): Map<String, Any?> {
        if (password.length < 8 || password.length > 256) fail("invalidMedia")
        val random = SecureRandom()
        val salt = ByteArray(SALT_BYTES).also { random.nextBytes(it) }
        val masterKey = ByteArray(KEY_BYTES).also { random.nextBytes(it) }
        val pwKey = ByteArray(KEY_BYTES)
        val pwNonce = ByteArray(NONCE_BYTES).also { random.nextBytes(it) }
        val rkRaw = ByteArray(KEY_BYTES)
        val rkNonce = ByteArray(NONCE_BYTES)
        val pwBytes = password.toByteArray(Charsets.UTF_8)

        val snapshot = JournalCatalogDao.exportCatalogSnapshotJson(db, excludeDeleted = true)
        val snapshotBytes = snapshot.toString().toByteArray(Charsets.UTF_8)
        val mediaArray = snapshot.getJSONArray("media")

        try {
            if (sodium.crypto_pwhash(
                    pwKey,
                    KEY_BYTES.toLong(),
                    pwBytes,
                    pwBytes.size.toLong(),
                    salt,
                    OPS_LIMIT,
                    NativeLong(MEM_LIMIT),
                    ARGON2ID13,
                ) != 0
            ) {
                fail("unavailable")
            }

            val uidHash = sha256(identity.account.toByteArray(Charsets.UTF_8))
            val pwWrapped = wrapKey(masterKey, pwKey, pwNonce, uidHash + "pw".toByteArray(Charsets.US_ASCII))
            val rkWrapped = if (enableRecoveryKey) {
                random.nextBytes(rkRaw)
                random.nextBytes(rkNonce)
                wrapKey(masterKey, rkRaw, rkNonce, uidHash + "rk".toByteArray(Charsets.US_ASCII))
            } else {
                ByteArray(KEY_BYTES + TAG_BYTES)
            }

            val streamHeader = ByteArray(NONCE_BYTES)
            val stateSize = sodium.crypto_secretstream_xchacha20poly1305_statebytes().toLong()
            if (stateSize !in 1L..4096L) fail("unavailable")

            var totalBytesWritten = 0L
            val outStream = context.contentResolver.openOutputStream(outputUri) ?: fail("unavailable")
            outStream.use { rawOut ->
                val dataOut = DataOutputStream(BufferedOutputStream(rawOut))
                dataOut.write(MAGIC)
                dataOut.writeShort(FORMAT_VERSION.toInt())
                dataOut.write(uidHash)
                dataOut.write(salt)
                dataOut.writeLong(OPS_LIMIT)
                dataOut.writeLong(MEM_LIMIT)
                dataOut.write(pwNonce)
                dataOut.write(pwWrapped)
                dataOut.writeByte(if (enableRecoveryKey) 1 else 0)
                dataOut.write(rkNonce)
                dataOut.write(rkWrapped)

                com.sun.jna.Memory(stateSize).use { state ->
                    try {
                        if (sodium.crypto_secretstream_xchacha20poly1305_init_push(state, streamHeader, masterKey) != 0) {
                            fail("integrity")
                        }
                        dataOut.write(streamHeader)

                        fun pushChunk(chunk: ByteArray, len: Int, isFinal: Boolean) {
                            val clear = if (chunk.size == len) chunk else chunk.copyOf(len)
                            val encrypted = ByteArray(len + 17)
                            val tag = if (isFinal) STREAM_TAG_FINAL else 0.toByte()
                            if (sodium.crypto_secretstream_xchacha20poly1305_push(
                                    state,
                                    encrypted,
                                    null,
                                    clear,
                                    len.toLong(),
                                    null,
                                    0L,
                                    tag,
                                ) != 0
                            ) {
                                fail("integrity")
                            }
                            dataOut.writeInt(encrypted.size)
                            dataOut.write(encrypted)
                            totalBytesWritten += encrypted.size + 4L
                        }

                        // Entry 1: catalog.json
                        val headerBuf = java.io.ByteArrayOutputStream()
                        DataOutputStream(headerBuf).apply {
                            writeByte(1) // type = catalog
                            writeInt(snapshotBytes.size)
                        }
                        val entryHead = headerBuf.toByteArray()
                        pushChunk(entryHead, entryHead.size, isFinal = false)

                        var offset = 0
                        while (offset < snapshotBytes.size) {
                            val len = minOf(CHUNK_SIZE, snapshotBytes.size - offset)
                            val slice = snapshotBytes.copyOfRange(offset, offset + len)
                            val isLastOverall = mediaArray.length() == 0 && (offset + len == snapshotBytes.size)
                            pushChunk(slice, len, isFinal = isLastOverall)
                            offset += len
                        }

                        // Entries 2..N: encrypted media objects streamed chunk-by-chunk
                        for (i in 0 until mediaArray.length()) {
                            val row = mediaArray.getJSONObject(i)
                            val mediaId = row.getString("id")
                            val mediaSize = row.getInt("size")
                            val isLastMedia = i == mediaArray.length() - 1

                            val metaBuf = java.io.ByteArrayOutputStream()
                            DataOutputStream(metaBuf).apply {
                                writeByte(2)
                                writeUTF(mediaId)
                                writeInt(mediaSize)
                            }
                            val metaBytes = metaBuf.toByteArray()
                            pushChunk(metaBytes, metaBytes.size, isFinal = false)

                            var remaining = mediaSize
                            vault.streamMediaChunks(mediaId) { chunk, size ->
                                remaining -= size
                                val isVeryLast = isLastMedia && remaining <= 0
                                pushChunk(chunk, size, isFinal = isVeryLast)
                            }
                        }
                        dataOut.flush()
                    } finally {
                        state.clear()
                    }
                }
            }

            val recoveryKeyDisplay = if (enableRecoveryKey) rkRaw.hex() else null
            return mapOf(
                "createdAtMs" to System.currentTimeMillis(),
                "mediaCount" to mediaArray.length(),
                "byteCount" to totalBytesWritten,
                "recoveryKey" to recoveryKeyDisplay,
            )
        } finally {
            pwBytes.fill(0)
            pwKey.fill(0)
            masterKey.fill(0)
            rkRaw.fill(0)
            snapshotBytes.fill(0)
        }
    }

    fun restoreEncryptedBackup(
        context: Context,
        vaultRoot: File,
        identity: VaultIdentity,
        inputUri: Uri,
        secret: String,
        usingRecoveryKey: Boolean,
    ): Map<String, Any?> {
        val secretBytes = secret.trim().toByteArray(Charsets.UTF_8)
        val masterKey = ByteArray(KEY_BYTES)
        val derivedKey = ByteArray(KEY_BYTES)
        val stagingId = "restore-${newOpaqueId()}"
        val stagingDir = File(vaultRoot, stagingId)

        try {
            val rawIn = context.contentResolver.openInputStream(inputUri) ?: fail("unavailable")
            rawIn.use { stream ->
                val input = DataInputStream(BufferedInputStream(stream))
                val magic = ByteArray(MAGIC.size).also { input.readFully(it) }
                if (!magic.contentEquals(MAGIC)) fail("invalidMedia")
                val version = input.readShort()
                if (version != FORMAT_VERSION) fail("invalidMedia")
                val uidHash = ByteArray(32).also { input.readFully(it) }
                val expectedUidHash = sha256(identity.account.toByteArray(Charsets.UTF_8))
                if (!MessageDigest.isEqual(uidHash, expectedUidHash)) fail("wrongAccount")

                val salt = ByteArray(SALT_BYTES).also { input.readFully(it) }
                val ops = input.readLong()
                val mem = input.readLong()
                if (ops !in 1L..4L || mem !in 8_388_608L..67_108_864L) fail("invalidMedia")
                val pwNonce = ByteArray(NONCE_BYTES).also { input.readFully(it) }
                val pwWrapped = ByteArray(KEY_BYTES + TAG_BYTES).also { input.readFully(it) }
                val rkEnabled = input.readByte().toInt() == 1
                val rkNonce = ByteArray(NONCE_BYTES).also { input.readFully(it) }
                val rkWrapped = ByteArray(KEY_BYTES + TAG_BYTES).also { input.readFully(it) }

                val unwrapped = if (usingRecoveryKey) {
                    if (!rkEnabled) fail("wrongPassword")
                    val rkBytes = decodeHex(secret.trim()) ?: fail("wrongPassword")
                    if (rkBytes.size != KEY_BYTES) fail("wrongPassword")
                    try {
                        unwrapKey(rkWrapped, rkBytes, rkNonce, uidHash + "rk".toByteArray(Charsets.US_ASCII))
                    } finally {
                        rkBytes.fill(0)
                    }
                } else {
                    if (secretBytes.isEmpty()) fail("wrongPassword")
                    if (sodium.crypto_pwhash(
                            derivedKey,
                            KEY_BYTES.toLong(),
                            secretBytes,
                            secretBytes.size.toLong(),
                            salt,
                            ops,
                            NativeLong(mem),
                            ARGON2ID13,
                        ) != 0
                    ) {
                        fail("unavailable")
                    }
                    unwrapKey(pwWrapped, derivedKey, pwNonce, uidHash + "pw".toByteArray(Charsets.US_ASCII))
                }
                if (unwrapped == null) fail("wrongPassword")
                unwrapped.copyInto(masterKey)
                unwrapped.fill(0)

                val streamHeader = ByteArray(NONCE_BYTES).also { input.readFully(it) }
                val stateSize = sodium.crypto_secretstream_xchacha20poly1305_statebytes().toLong()
                if (stateSize !in 1L..4096L) fail("unavailable")

                if (!stagingDir.mkdirs()) fail("recovery")
                val nextSlot = newOpaqueId().take(8)
                PartitionKeys.writeKeySlot(stagingDir, nextSlot)
                val prodKeys = PartitionKeys.open(
                    stagingDir,
                    identity.partition,
                    create = true,
                    synthetic = identity.isSynthetic,
                    slotOverride = nextSlot,
                )
                val stagedMediaDir = checkedDirectory(File(stagingDir, "media"))
                val stagedDbFile = File(stagingDir, "catalog.db")
                var restoredMediaCount = 0

                com.sun.jna.Memory(stateSize).use { state ->
                    val stagedDb = MediaCatalog.connect(stagedDbFile, prodKeys.database, create = true)
                    try {
                        MediaCatalog.prepare(stagedDb, create = true)
                        if (sodium.crypto_secretstream_xchacha20poly1305_init_pull(state, streamHeader, masterKey) != 0) {
                            fail("integrity")
                        }

                        var sawFinal = false
                        fun pullNextFrame(): Pair<ByteArray, Boolean> {
                            if (sawFinal) fail("integrity")
                            val encLen = input.readInt()
                            if (encLen !in 18..(CHUNK_SIZE + 17)) fail("integrity")
                            val encrypted = ByteArray(encLen).also { input.readFully(it) }
                            val clear = ByteArray(encLen - 17)
                            val tag = ByteArray(1)
                            if (sodium.crypto_secretstream_xchacha20poly1305_pull(
                                    state,
                                    clear,
                                    null,
                                    tag,
                                    encrypted,
                                    encrypted.size.toLong(),
                                    null,
                                    0L,
                                ) != 0
                            ) {
                                fail("integrity")
                            }
                            if (tag[0] == STREAM_TAG_FINAL) sawFinal = true
                            return clear to (tag[0] == STREAM_TAG_FINAL)
                        }

                        // Read Entry 1: catalog.json
                        val (catMeta, _) = pullNextFrame()
                        val catIn = DataInputStream(catMeta.inputStream())
                        if (catIn.readByte().toInt() != 1) fail("integrity")
                        val catalogSize = catIn.readInt()
                        if (catalogSize !in 2..32_000_000) fail("integrity")
                        val catBuf = ByteArray(catalogSize)
                        var catRead = 0
                        while (catRead < catalogSize) {
                            val (chunk, _) = pullNextFrame()
                            if (catRead + chunk.size > catalogSize) fail("integrity")
                            chunk.copyInto(catBuf, catRead)
                            catRead += chunk.size
                        }
                        val snapshotJson = try {
                            JSONObject(catBuf.toString(Charsets.UTF_8))
                        } catch (_: JSONException) {
                            fail("invalidMedia")
                        }
                        try {
                            JournalCatalogDao.restoreCatalogSnapshotJson(stagedDb, snapshotJson)
                        } catch (_: JSONException) {
                            fail("invalidMedia")
                        }

                        val mediaRows = try {
                            snapshotJson.getJSONArray("media")
                        } catch (_: JSONException) {
                            fail("invalidMedia")
                        }
                        if (mediaRows.length() !in 0..10_000) fail("integrity")
                        val expectedById = mutableMapOf<String, Pair<Int, String>>()
                        val parentMap = mutableMapOf<String, String?>()
                        for (i in 0 until mediaRows.length()) {
                            val row = mediaRows.getJSONObject(i)
                            val id = row.getString("id")
                            if (!opaqueId.matches(id) || expectedById.containsKey(id)) fail("integrity")
                            val expectedSize = row.getInt("size")
                            if (expectedSize !in 1..identity.maxOriginalBytes) fail("integrity")
                            expectedById[id] = expectedSize to row.getString("digest")
                            parentMap[id] = if (row.isNull("parent")) null else row.getString("parent")
                        }

                        for (i in 0 until mediaRows.length()) {
                            val (metaBytes, _) = pullNextFrame()
                            val metaIn = DataInputStream(metaBytes.inputStream())
                            if (metaIn.readByte().toInt() != 2) fail("integrity")
                            val mediaId = metaIn.readUTF()
                            if (!opaqueId.matches(mediaId)) fail("integrity")
                            val size = metaIn.readInt()
                            val expected = expectedById[mediaId] ?: fail("integrity")
                            if (expected.first != size || size !in 1..identity.maxOriginalBytes) fail("integrity")

                            val digest = MessageDigest.getInstance("SHA-256")
                            val parentId = parentMap[mediaId]
                            val objKey = if (parentId != null) prodKeys.thumbnail else prodKeys.original
                            val aad = PrivateVault.mediaAad(identity.partition, mediaId, parentId)
                            val outObj = File(stagedMediaDir, mediaId)
                            // Stream directly from XChaCha20-Poly1305 pull chunks into EncryptedMedia
                            // without writing plaintext photographs to flash storage.
                            SecretStreamMediaInputStream(size, digest) { pullNextFrame().first }.use { plainStream ->
                                EncryptedMedia.writeStream(outObj, plainStream, size, objKey, aad)
                            }
                            if (digest.digest().hex() != expected.second) fail("integrity")
                            EncryptedMedia.read(
                                outObj,
                                MediaRecord(mediaId, size, expected.second, parentId, false),
                                objKey,
                                aad,
                                materialize = false,
                            )
                            restoredMediaCount++
                        }
                        if (!sawFinal || restoredMediaCount != expectedById.size) fail("integrity")

                        stagedDb.rawQuery("PRAGMA quick_check(1)", null).use { c ->
                            if (!c.moveToFirst() || c.getString(0) != "ok") fail("recovery")
                        }
                    } finally {
                        prodKeys.close()
                        stagedDb.close()
                        state.clear()
                    }
                }

                return promoteStagedPartition(vaultRoot, identity, stagingDir, restoredMediaCount, nextSlot)
            }
        } catch (error: Exception) {
            val slotToDelete = PartitionKeys.readKeySlot(stagingDir)
            stagingDir.deleteRecursively()
            if (slotToDelete != null) {
                PartitionKeys.deleteKeySlot(identity.partition, slotToDelete)
            }
            if (error is EOFException) fail("integrity")
            throw error
        } finally {
            secretBytes.fill(0)
            masterKey.fill(0)
            derivedKey.fill(0)
        }
    }

    private fun promoteStagedPartition(
        vaultRoot: File,
        identity: VaultIdentity,
        stagingDir: File,
        restoredMediaCount: Int,
        newSlot: String,
    ): Map<String, Any?> {
        File(stagingDir, "pending").mkdirs()
        val liveDir = File(vaultRoot, identity.partition)
        val priorSlot = if (liveDir.exists()) PartitionKeys.readKeySlot(liveDir) else null
        val rollbackDir = File(vaultRoot, "${identity.partition}.prev-${newOpaqueId()}")
        val hadLive = liveDir.exists()
        if (hadLive && !liveDir.renameTo(rollbackDir)) {
            stagingDir.deleteRecursively()
            fail("recovery")
        }
        if (!stagingDir.renameTo(liveDir)) {
            if (hadLive) rollbackDir.renameTo(liveDir)
            stagingDir.deleteRecursively()
            fail("recovery")
        }
        if (hadLive) {
            rollbackDir.deleteRecursively()
            if (priorSlot != newSlot) {
                PartitionKeys.deleteProductionKeys(identity.partition, priorSlot)
            }
        }
        syncDirectory(vaultRoot)
        return mapOf(
            "restoredAtMs" to System.currentTimeMillis(),
            "mediaCount" to restoredMediaCount,
        )
    }

    fun exportOriginalPhotosZip(
        context: Context,
        vault: PrivateVault,
        db: SQLiteDatabase,
        journeyId: String?,
        outputUri: Uri,
    ): Map<String, Any?> {
        val photos = JournalCatalogDao.listActiveExportOriginals(db, journeyId)
        val out = context.contentResolver.openOutputStream(outputUri) ?: fail("unavailable")
        val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply { timeZone = TimeZone.getTimeZone("UTC") }
        var exportedCount = 0
        out.use { rawOut ->
            ZipOutputStream(BufferedOutputStream(rawOut)).use { zip ->
                for (item in photos) {
                    val id = item["id"] as? String ?: continue
                    if (!opaqueId.matches(id)) fail("integrity")
                    val takenAt = (item["takenAt"] as? Number)?.toLong() ?: continue
                    val rawPose = (item["pose"] as? String) ?: "photo"
                    val safePose = rawPose.replace(Regex("[^A-Za-z0-9_-]"), "_").ifEmpty { "photo" }
                    val name = "${fmt.format(Date(takenAt))}_${safePose}_${id.take(8)}.jpg"
                    zip.putNextEntry(ZipEntry(name))
                    vault.streamMediaChunks(id) { chunk, size ->
                        zip.write(chunk, 0, size)
                    }
                    zip.closeEntry()
                    exportedCount++
                }
                zip.finish()
            }
        }
        return mapOf(
            "exportedCount" to exportedCount,
            "exportedAtMs" to System.currentTimeMillis(),
        )
    }

    fun computeStorageDiagnostics(
        vaultRoot: File,
        identity: VaultIdentity,
        shareExportsDir: File,
        db: SQLiteDatabase,
    ): Map<String, Any?> {
        val partitionDir = File(vaultRoot, identity.partition)
        val mediaDir = File(partitionDir, "media")
        val catalogBytes = File(partitionDir, "catalog.db").let { if (it.isFile) it.length() else 0L }

        val thumbIds = db.rawQuery("SELECT id FROM media WHERE parent IS NOT NULL AND pending=0", null).use { c ->
            buildSet { while (c.moveToNext()) add(c.getString(0)) }
        }
        val origIds = db.rawQuery("SELECT id FROM media WHERE parent IS NULL AND pending=0", null).use { c ->
            buildSet { while (c.moveToNext()) add(c.getString(0)) }
        }
        var originalsBytes = 0L
        var thumbnailsBytes = 0L
        var tempVaultBytes = 0L
        mediaDir.listFiles()?.forEach { file ->
            val len = file.length()
            when (file.name) {
                in origIds -> originalsBytes += len
                in thumbIds -> thumbnailsBytes += len
                else -> tempVaultBytes += len
            }
        }
        File(partitionDir, "pending").listFiles()?.forEach { tempVaultBytes += it.length() }

        var exportsVideoBytes = 0L
        var exportsReportBytes = 0L
        val exportFiles = mutableListOf<Map<String, Any?>>()
        shareExportsDir.listFiles()?.sortedByDescending { it.lastModified() }?.forEach { file ->
            if (!file.isFile) return@forEach
            val len = file.length()
            if (file.name.endsWith(".mp4")) exportsVideoBytes += len else exportsReportBytes += len
            exportFiles.add(
                mapOf(
                    "ticket" to file.name,
                    "byteCount" to len,
                    "modifiedAtMs" to file.lastModified(),
                    "kind" to when {
                        file.name.endsWith(".mp4") -> "video"
                        file.name.endsWith(".pdf") -> "pdf"
                        else -> "card"
                    },
                ),
            )
        }
        val availableBytes = runCatching { StatFs(vaultRoot.path).availableBytes }.getOrDefault(0L)
        return mapOf(
            "originalsBytes" to originalsBytes,
            "thumbnailsBytes" to thumbnailsBytes,
            "catalogBytes" to catalogBytes,
            "exportsVideoBytes" to exportsVideoBytes,
            "exportsReportBytes" to exportsReportBytes,
            "tempBytes" to tempVaultBytes,
            "availableBytes" to availableBytes,
            "exportFiles" to exportFiles,
        )
    }

    private fun wrapKey(plainKey: ByteArray, wrappingKey: ByteArray, nonce: ByteArray, aad: ByteArray): ByteArray {
        val out = ByteArray(plainKey.size + TAG_BYTES)
        if (sodium.crypto_aead_xchacha20poly1305_ietf_encrypt(
                out,
                null,
                plainKey,
                plainKey.size.toLong(),
                aad,
                aad.size.toLong(),
                null,
                nonce,
                wrappingKey,
            ) != 0
        ) {
            fail("integrity")
        }
        return out
    }

    private fun unwrapKey(cipher: ByteArray, wrappingKey: ByteArray, nonce: ByteArray, aad: ByteArray): ByteArray? {
        if (cipher.size <= TAG_BYTES) return null
        val out = ByteArray(cipher.size - TAG_BYTES)
        val status = sodium.crypto_aead_xchacha20poly1305_ietf_decrypt(
            out,
            null,
            null,
            cipher,
            cipher.size.toLong(),
            aad,
            aad.size.toLong(),
            nonce,
            wrappingKey,
        )
        return if (status == 0) out else {
            out.fill(0)
            null
        }
    }

    private fun decodeHex(hex: String): ByteArray? {
        val clean = hex.replace("-", "").replace(" ", "")
        if (clean.length % 2 != 0) return null
        return try {
            ByteArray(clean.length / 2) { i ->
                clean.substring(i * 2, i * 2 + 2).toInt(16).toByte()
            }
        } catch (_: NumberFormatException) {
            null
        }
    }
}

internal class SecretStreamMediaInputStream(
    expectedSize: Int,
    private val digest: MessageDigest,
    private val pullChunk: () -> ByteArray,
) : InputStream() {
    private var remaining: Int = expectedSize
    private var currentChunk: ByteArray? = null
    private var chunkOffset: Int = 0
    private val singleByte = ByteArray(1)

    override fun read(): Int {
        val count = read(singleByte, 0, 1)
        if (count < 0) return -1
        val value = singleByte[0].toInt() and 0xFF
        singleByte[0] = 0
        return value
    }

    override fun read(b: ByteArray, off: Int, len: Int): Int {
        if (off < 0 || len < 0 || off + len > b.size) fail("invalidMedia")
        if (len == 0) return 0
        if (remaining <= 0) {
            releaseChunk()
            return -1
        }
        var active = currentChunk
        if (active == null || chunkOffset >= active.size) {
            releaseChunk()
            val pulled = pullChunk()
            if (pulled.isEmpty() || pulled.size > remaining) {
                pulled.fill(0)
                fail("integrity")
            }
            digest.update(pulled, 0, pulled.size)
            currentChunk = pulled
            chunkOffset = 0
            active = pulled
        }
        val toCopy = minOf(len, active.size - chunkOffset)
        active.copyInto(b, off, chunkOffset, chunkOffset + toCopy)
        chunkOffset += toCopy
        remaining -= toCopy
        if (chunkOffset >= active.size) {
            releaseChunk()
        }
        return toCopy
    }

    private fun releaseChunk() {
        currentChunk?.fill(0)
        currentChunk = null
        chunkOffset = 0
    }

    override fun close() {
        singleByte[0] = 0
        releaseChunk()
    }
}
