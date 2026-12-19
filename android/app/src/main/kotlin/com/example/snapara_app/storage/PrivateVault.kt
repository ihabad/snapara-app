package com.example.snapara_app.storage

import android.content.Context
import android.net.Uri
import android.os.StatFs
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.RandomAccessFile
import net.zetetic.database.sqlcipher.SQLiteDatabase

internal sealed interface VaultIdentity {
    val environment: String
    val account: String
    val partition: String
    val isSynthetic: Boolean
    val maxOriginalBytes: Int
}

internal data class ProbeIdentity(
    override val environment: String,
    override val account: String,
) : VaultIdentity {
    init {
        if (environment !in setOf("syntheticTest", "syntheticPreview") ||
            !account.matches(Regex("fixture-[a-z0-9-]{1,64}"))) fail("locked")
    }

    override val partition: String = sha256("$environment\u0000$account".toByteArray(Charsets.UTF_8)).hex()
    override val isSynthetic: Boolean = true
    override val maxOriginalBytes: Int = EncryptedMedia.originalLimit
}

internal data class ProductionIdentity(
    override val account: String,
) : VaultIdentity {
    init {
        if (account.startsWith("fixture-") || !account.matches(Regex("[A-Za-z0-9_-]{6,128}"))) {
            fail("locked")
        }
    }

    override val environment: String = "production"
    override val partition: String = sha256("$environment\u0000$account".toByteArray(Charsets.UTF_8)).hex()
    override val isSynthetic: Boolean = false
    override val maxOriginalBytes: Int = EncryptedMedia.productionOriginalLimit
}

internal class PrivateVault private constructor(
    private val dir: File,
    private val identity: VaultIdentity,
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
            identity: VaultIdentity,
            availableBytes: (File) -> Long = { StatFs(it.path).availableBytes },
        ): PrivateVault {
            val dir = File(root, identity.partition)
            if (!dir.exists()) {
                val rollbackPrefix = "${identity.partition}.prev-"
                val rollback = root.listFiles()
                    ?.filter {
                        it.isDirectory &&
                            it.name.startsWith(rollbackPrefix) &&
                            File(it, "catalog.db").isFile &&
                            File(it, "wrapped-keys").isFile
                    }
                    ?.maxByOrNull { it.lastModified() }
                if (rollback != null) {
                    runCatching {
                        Os.rename(rollback.path, dir.path)
                        syncDirectory(root)
                    }
                }
            }
            var create = dir.mkdir()
            if (create) syncDirectory(root)
            if (!dir.isDirectory) fail("recovery")
            val lock = lockPartition(dir)
            try {
                val file = File(dir, "catalog.db")
                val wrappedFile = File(dir, "wrapped-keys")
                if (!create && !file.isFile && !wrappedFile.isFile) {
                    val mediaHasFiles = File(dir, "media").listFiles()?.isNotEmpty() == true
                    if (mediaHasFiles) fail("recovery")
                    // Reset only empty/uncommitted initial directories before any DB or wrapped keys exist.
                    File(dir, "pending").deleteRecursively()
                    File(dir, "media").deleteRecursively()
                    File(dir, "catalog.db-wal").delete()
                    File(dir, "catalog.db-shm").delete()
                    File(dir, "key-slot").delete()
                    create = true
                }
                if (!create && (!file.isFile || !wrappedFile.isFile)) fail("recovery")
                if (create && !identity.isSynthetic) {
                    val existingSlot = PartitionKeys.readKeySlot(dir)
                    if (existingSlot != null) {
                        PartitionKeys.deleteKeySlot(identity.partition, existingSlot)
                    } else {
                        PartitionKeys.deleteUncommittedProductionAlias(identity.partition)
                    }
                }
                val keys = try {
                    PartitionKeys.open(dir, identity.partition, create, synthetic = identity.isSynthetic)
                } catch (error: Throwable) {
                    if (create && !identity.isSynthetic) {
                        PartitionKeys.deleteUncommittedProductionAlias(identity.partition)
                        wrappedFile.delete()
                    }
                    throw error
                }
                try {
                    val db = MediaCatalog.connect(file, keys.database, create)
                    try {
                        MediaCatalog.prepare(
                            db = db,
                            create = create,
                            beforeUpgradeBackup = { fromVersion ->
                                writeEncryptedCatalogSnapshot(dir, file, File(dir, "catalog.pre-v$fromVersion.bak"))
                            },
                        )
                        val vault = PrivateVault(dir, identity, keys, db, lock, availableBytes)
                        vault.reconcile()
                        cleanupOldSnapshots(dir)
                        if (create) syncDirectory(dir)
                        return vault
                    } catch (error: Throwable) {
                        runCatching { db.close() }
                        if (create) {
                            file.delete()
                            File(dir, "catalog.db-wal").delete()
                            File(dir, "catalog.db-shm").delete()
                        }
                        throw error
                    }
                } catch (error: Throwable) {
                    keys.close()
                    if (create && !identity.isSynthetic) {
                        wrappedFile.delete()
                        PartitionKeys.deleteUncommittedProductionAlias(identity.partition)
                    }
                    throw error
                }
            } catch (error: Throwable) {
                releasePartition(dir, lock)
                throw error
            }
        }

        internal fun mediaAad(partition: String, mediaId: String, parentId: String?): ByteArray =
            "snapara-media-v1:$partition:$mediaId:${parentId.orEmpty()}".toByteArray(Charsets.UTF_8)

        private fun writeEncryptedCatalogSnapshot(dir: File, source: File, destination: File) {
            if (!source.isFile) return
            val tmp = File(dir, "${destination.name}.tmp")
            tmp.delete()
            FileInputStream(source).use { input ->
                FileOutputStream(tmp).use { output ->
                    val buffer = ByteArray(65536)
                    while (true) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        output.write(buffer, 0, n)
                    }
                    output.fd.sync()
                }
            }
            Os.rename(tmp.path, destination.path)
            syncDirectory(dir)
        }

        private fun cleanupOldSnapshots(dir: File) {
            for (v in 1 until MediaCatalog.version) {
                File(dir, "catalog.pre-v$v.bak").delete()
                File(dir, "catalog.pre-v$v.bak.tmp").delete()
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
    private fun aad(record: MediaRecord) = mediaAad(identity.partition, record.id, record.parent)

    fun save(
        bytes: ByteArray,
        parent: String? = null,
        afterWrite: (() -> Unit)? = null,
        afterPublish: (() -> Unit)? = null,
        afterReservation: (() -> Unit)? = null,
        capture: CaptureDetails? = null,
    ): MediaRecord {
        val limit = if (parent == null) identity.maxOriginalBytes else EncryptedMedia.thumbnailLimit
        if (bytes.size !in 1..limit) fail("limit")
        if (parent != null && ready(parent).parent != null) fail("missing")
        if (availableBytes(dir) < bytes.size.toLong() + 1024 * 1024) fail("lowSpace")
        if (MediaCatalog.pending(db, identity.maxOriginalBytes).size >= 32) fail("recovery")
        val record = MediaRecord(newOpaqueId(), bytes.size, sha256(bytes).hex(), parent, true)
        reserve(record, capture)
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

    fun saveOriginalFile(
        source: File,
        capture: CaptureDetails? = null,
    ): MediaRecord {
        if (!source.isFile) fail("invalidMedia")
        val measured = source.inputStream().use {
            EncryptedMedia.measureStream(it, identity.maxOriginalBytes)
        }
        if (availableBytes(dir) < measured.size.toLong() + 1024 * 1024) fail("lowSpace")
        if (MediaCatalog.pending(db, identity.maxOriginalBytes).size >= 32) fail("recovery")
        val record = MediaRecord(newOpaqueId(), measured.size, measured.digest, null, true)
        reserve(record, capture)
        source.inputStream().use { input ->
            EncryptedMedia.writeStream(stage(record), input, measured.size, key(record), aad(record))
        }
        syncDirectory(journals)
        verify(record, stage(record))
        publish(record)
        MediaCatalog.markReady(db, record.id)
        return record.copy(pending = false)
    }

    private fun reserve(record: MediaRecord, capture: CaptureDetails?) {
        if (capture == null) {
            MediaCatalog.insert(db, record)
        } else {
            check(record.parent == null)
            MediaCatalog.transaction(db) {
                MediaCatalog.insert(db, record)
                MediaCatalog.insertCapture(db, record.id, capture)
            }
        }
    }

    fun workspaceOverview(): WorkspaceOverviewCounts = MediaCatalog.workspaceOverview(db)

    fun listJourneys(includeArchived: Boolean) = JournalCatalogDao.listJourneys(db, includeArchived)
    fun createJourney(
        title: String,
        goalType: String,
        startedAt: Long,
        durationDays: Int?,
        enforceSingleActive: Boolean,
    ) = JournalCatalogDao.createJourney(db, title, goalType, startedAt, durationDays, enforceSingleActive)

    fun updateJourney(id: String, title: String, goalType: String, durationDays: Int?) =
        JournalCatalogDao.updateJourney(db, id, title, goalType, durationDays)

    fun setJourneyArchived(id: String, archived: Boolean, enforceSingleActive: Boolean) =
        JournalCatalogDao.setJourneyArchived(db, id, archived, enforceSingleActive)

    fun loadTodaySummary(journeyId: String?, dayStartMs: Long, dayEndMs: Long) =
        JournalCatalogDao.loadTodaySummary(db, journeyId, dayStartMs, dayEndMs)

    fun listTimelineEvents(journeyId: String, rangeStartMs: Long, rangeEndMs: Long, limit: Int, offset: Int) =
        JournalCatalogDao.listTimelineEvents(db, journeyId, rangeStartMs, rangeEndMs, limit, offset)

    fun listLifestyleDay(journeyId: String, dayStartMs: Long, dayEndMs: Long) =
        JournalCatalogDao.listLifestyleDay(db, journeyId, dayStartMs, dayEndMs)

    fun listSleepRange(journeyId: String, rangeStartMs: Long, rangeEndMs: Long) =
        JournalCatalogDao.listSleepRange(db, journeyId, rangeStartMs, rangeEndMs)

    fun upsertNutrition(
        id: String?,
        journeyId: String,
        loggedAt: Long,
        mealSlot: String,
        calories: Int?,
        proteinTenthsG: Int?,
        note: String?,
    ) = JournalCatalogDao.upsertNutrition(db, id, journeyId, loggedAt, mealSlot, calories, proteinTenthsG, note)

    fun deleteNutrition(id: String) = JournalCatalogDao.deleteNutrition(db, id)

    fun upsertSleep(
        id: String?,
        journeyId: String,
        sleepDate: Long,
        durationMinutes: Int,
        quality: Int,
        note: String?,
    ) = JournalCatalogDao.upsertSleep(db, id, journeyId, sleepDate, durationMinutes, quality, note)

    fun deleteSleep(id: String) = JournalCatalogDao.deleteSleep(db, id)

    fun upsertActivity(
        id: String?,
        journeyId: String,
        loggedAt: Long,
        activityType: String,
        durationMinutes: Int,
        calories: Int?,
        note: String?,
    ) = JournalCatalogDao.upsertActivity(db, id, journeyId, loggedAt, activityType, durationMinutes, calories, note)

    fun deleteActivity(id: String) = JournalCatalogDao.deleteActivity(db, id)

    fun createHabit(journeyId: String, title: String, targetPerDay: Int) =
        JournalCatalogDao.createHabit(db, journeyId, title, targetPerDay)

    fun archiveHabit(habitId: String) = JournalCatalogDao.archiveHabit(db, habitId)

    fun upsertHabitLog(habitId: String, loggedDate: Long, completedCount: Int) =
        JournalCatalogDao.upsertHabitLog(db, habitId, loggedDate, completedCount)

    fun listWeightRecords(journeyId: String, fromMs: Long?, toMs: Long?) =
        JournalCatalogDao.listWeightRecords(db, journeyId, fromMs, toMs)

    fun upsertWeightRecord(
        id: String?,
        journeyId: String,
        recordedAt: Long,
        weightGrams: Int,
        note: String?,
    ) = JournalCatalogDao.upsertWeightRecord(db, id, journeyId, recordedAt, weightGrams, note)

    fun deleteWeightRecord(id: String) = JournalCatalogDao.deleteWeightRecord(db, id)

    fun listMeasurementRecords(journeyId: String, metric: String?, fromMs: Long?, toMs: Long?) =
        JournalCatalogDao.listMeasurementRecords(db, journeyId, metric, fromMs, toMs)

    fun listStudioProjects(journeyId: String) =
        JournalCatalogDao.listStudioProjects(db, journeyId)

    fun upsertStudioProject(
        id: String?,
        journeyId: String,
        kind: String,
        title: String,
        configJson: String,
        status: String,
    ) = JournalCatalogDao.upsertStudioProject(db, id, journeyId, kind, title, configJson, status)

    fun deleteStudioProject(id: String) =
        JournalCatalogDao.deleteStudioProject(db, id)

    fun readVaultProfileSettings() =
        JournalCatalogDao.readVaultProfileSettings(db)

    fun upsertVaultProfileSettings(
        heightMillimeters: Int?,
        showBmi: Boolean,
        ageYears: Int? = null,
        updateAge: Boolean = false,
    ) = JournalCatalogDao.upsertVaultProfileSettings(
        db = db,
        heightMillimeters = heightMillimeters,
        showBmi = showBmi,
        ageYears = ageYears,
        updateAge = updateAge,
    )

    fun queryStudioRangeSummary(
        journeyId: String,
        startMs: Long,
        endMs: Long,
        pose: String?,
        includeWeight: Boolean,
    ) = JournalCatalogDao.queryStudioRangeSummary(db, journeyId, startMs, endMs, pose, includeWeight)

    fun streamMediaChunks(id: String, onChunk: (chunk: ByteArray, size: Int) -> Unit) {
        val record = ready(id)
        EncryptedMedia.readOriginalToStream(published(record), record, key(record), aad(record), onChunk)
    }

    fun createEncryptedBackup(
        context: Context,
        password: String,
        enableRecoveryKey: Boolean,
        outputUri: Uri,
    ): Map<String, Any?> {
        if (identity.isSynthetic) fail("locked")
        return VaultBackupEngine.createEncryptedBackup(
            context = context,
            vault = this,
            identity = identity,
            db = db,
            password = password,
            enableRecoveryKey = enableRecoveryKey,
            outputUri = outputUri,
        )
    }

    fun exportOriginalPhotosZip(
        context: Context,
        journeyId: String?,
        outputUri: Uri,
    ): Map<String, Any?> {
        if (identity.isSynthetic) fail("locked")
        return VaultBackupEngine.exportOriginalPhotosZip(
            context = context,
            vault = this,
            db = db,
            journeyId = journeyId,
            outputUri = outputUri,
        )
    }

    fun computeStorageDiagnostics(vaultRoot: File, shareExportsDir: File): Map<String, Any?> =
        VaultBackupEngine.computeStorageDiagnostics(vaultRoot, identity, shareExportsDir, db)

    fun upsertMeasurementRecord(
        id: String?,
        journeyId: String,
        recordedAt: Long,
        metric: String,
        valueMillimeters: Int,
        note: String?,
    ) = JournalCatalogDao.upsertMeasurementRecord(db, id, journeyId, recordedAt, metric, valueMillimeters, note)

    fun deleteMeasurementRecord(id: String) = JournalCatalogDao.deleteMeasurementRecord(db, id)

    fun saveStagedCaptureFile(
        stagedFile: File,
        journey: String,
        takenAt: Long,
        pose: String,
        alignedScale: Double? = null,
        alignedRadians: Double? = null,
        alignedDx: Double? = null,
        alignedDy: Double? = null,
    ): Map<String, Any?> {
        if (identity.isSynthetic) fail("locked")
        if (JournalCatalogDao.getJourney(db, journey) == null) fail("missing")
        val inspected = CaptureMediaCodec.inspectFile(stagedFile)
        val measured = stagedFile.inputStream().use {
            EncryptedMedia.measureStream(it, identity.maxOriginalBytes)
        }
        val details = CaptureDetails(journey, takenAt, pose, inspected.orientation, inspected.exifDate)
        val existing = findCapture(details, measured.digest)
        if (existing?.thumbnail != null) {
            return existing.response() + ("duplicate" to true)
        }
        val thumbBytes = CaptureMediaCodec.thumbnailFromFile(
            stagedFile,
            inspected.orientation,
            CaptureMediaCodec.previewEdge,
        )
        val thumbBounds = CaptureMediaCodec.imageBounds(thumbBytes) ?: (1 to 1)
        try {
            val original = existing?.original ?: saveOriginalFile(stagedFile, capture = details)
            val thumbnail = existing?.thumbnail ?: save(thumbBytes, parent = original.id).id
            JournalCatalogDao.recordPhotoSaved(
                db = db,
                journeyId = journey,
                originalId = original.id,
                thumbId = thumbnail,
                thumbWidth = thumbBounds.first,
                thumbHeight = thumbBounds.second,
                takenAt = takenAt,
                pose = pose,
                alignedScale = alignedScale,
                alignedRadians = alignedRadians,
                alignedDx = alignedDx,
                alignedDy = alignedDy,
            )
            return captureById(original.id)?.response()
                ?: (original.response() + mapOf("journey" to journey, "takenAt" to takenAt, "pose" to pose, "orientation" to inspected.orientation, "exifDate" to inspected.exifDate, "thumbnail" to thumbnail))
        } finally {
            thumbBytes.fill(0)
        }
    }

    fun listProductionCaptures(journeyId: String?, pose: String?, offset: Int, limit: Int) =
        JournalCatalogDao.listProductionCaptures(db, journeyId, pose, offset, limit, identity.maxOriginalBytes)

    fun readArchiveThumbnail(id: String): ByteArray {
        val capture = captureById(id) ?: fail("missing")
        capture.thumbnail?.let { thumbId ->
            val existing = read(thumbId)
            val bounds = CaptureMediaCodec.imageBounds(existing)
            if (bounds != null && maxOf(bounds.first, bounds.second) >= CaptureMediaCodec.previewEdge - 1) {
                return existing
            }
            existing.fill(0)
        }
        val original = readOriginal(id)
        return try {
            CaptureMediaCodec.thumbnailFromBytes(original, capture.details.orientation, CaptureMediaCodec.previewEdge)
        } finally {
            original.fill(0)
        }
    }

    fun moveToRecentlyDeleted(mediaId: String, removedAtMs: Long) =
        JournalCatalogDao.moveToRecentlyDeleted(db, mediaId, removedAtMs)

    fun listRecentlyDeleted(journeyId: String?, nowMs: Long) =
        JournalCatalogDao.listRecentlyDeleted(db, journeyId, nowMs)

    fun restoreFromRecentlyDeleted(mediaId: String, nowMs: Long) =
        JournalCatalogDao.restoreFromRecentlyDeleted(db, mediaId, nowMs)

    fun permanentlyDeletePhoto(mediaId: String) {
        val fileIds = JournalCatalogDao.collectAndDeleteMediaTree(db, mediaId)
        for (fileId in fileIds) {
            File(objects, fileId).delete()
            File(journals, fileId).delete()
        }
        syncDirectory(objects)
    }

    fun purgeExpiredRecentlyDeleted(nowMs: Long): Int {
        val fileIds = JournalCatalogDao.collectAndPurgeExpired(db, nowMs)
        for (fileId in fileIds) {
            File(objects, fileId).delete()
            File(journals, fileId).delete()
        }
        if (fileIds.isNotEmpty()) syncDirectory(objects)
        return fileIds.size
    }

    fun findCapture(details: CaptureDetails, digest: String) =
        MediaCatalog.findCapture(db, details, digest, identity.maxOriginalBytes)

    fun captureById(id: String) =
        MediaCatalog.captureById(db, id, identity.maxOriginalBytes)

    fun listCaptures(journey: String?, offset: Int) =
        MediaCatalog.listCaptures(db, journey, offset, identity.isSynthetic, identity.maxOriginalBytes)

    fun read(id: String): ByteArray {
        val record = ready(id)
        return EncryptedMedia.read(published(record), record, key(record), aad(record), true)!!
    }

    fun readOriginal(id: String): ByteArray {
        val record = ready(id)
        if (record.parent != null) fail("missing")
        return EncryptedMedia.read(published(record), record, keys.original, aad(record), true)!!
    }

    fun readOriginalToFile(id: String, destination: File) {
        val record = ready(id)
        if (record.parent != null) fail("missing")
        EncryptedMedia.readToFile(published(record), record, keys.original, aad(record), destination)
    }

    internal fun verifyWithWrongMediaKey(record: MediaRecord) {
        val wrongKey = key(record).copyOf().also { it[0] = (it[0].toInt() xor 1).toByte() }
        try {
            EncryptedMedia.read(published(record), record, wrongKey, aad(record), false)
        } finally {
            wrongKey.fill(0)
        }
    }

    internal fun pending() = MediaCatalog.pending(db, identity.maxOriginalBytes)
    internal fun interruptStage(record: MediaRecord) {
        stage(record).outputStream().use { it.write(0) }
    }

    private fun ready(id: String): MediaRecord {
        if (!opaqueId.matches(id)) fail("missing")
        return MediaCatalog.get(db, id, identity.maxOriginalBytes)?.takeUnless { it.pending } ?: fail("missing")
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
        for (record in MediaCatalog.pending(db, identity.maxOriginalBytes)) {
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
