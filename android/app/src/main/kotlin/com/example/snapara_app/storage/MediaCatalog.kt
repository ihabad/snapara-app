package com.example.snapara_app.storage

import android.database.Cursor
import java.io.File
import net.zetetic.database.DatabaseErrorHandler
import net.zetetic.database.sqlcipher.SQLiteDatabase

internal data class CaptureDetails(
    val journey: String,
    val takenAt: Long,
    val pose: String,
    val orientation: Int,
    val capturedAtSuggestion: String?,
) {
    init {
        if (!journeyRegex.matches(journey) ||
            takenAt !in 1L..4102444800000L ||
            pose !in setOf("front", "left", "right", "back") ||
            orientation !in 1..8 ||
            (capturedAtSuggestion != null && !exifDate.matches(capturedAtSuggestion))) fail("invalidMedia")
    }

    companion object {
        val journeyRegex = Regex("[A-Za-z0-9_-]{1,64}")
        val syntheticJourneyRegex = Regex("fixture-[a-z0-9-]{1,40}")
        val exifDate = Regex("[0-9]{4}:[0-9]{2}:[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}")
    }
}

internal data class MediaRecord(
    val id: String,
    val size: Int,
    val digest: String,
    val parent: String?,
    val pending: Boolean,
) {
    fun response(): Map<String, Any> = mapOf("id" to id, "sha256" to digest, "byteCount" to size)
}

internal data class CaptureEntry(
    val original: MediaRecord,
    val details: CaptureDetails,
    val thumbnail: String?,
) {
    fun response(): Map<String, Any?> = original.response() + mapOf(
        "journey" to details.journey,
        "takenAt" to details.takenAt,
        "pose" to details.pose,
        "orientation" to details.orientation,
        "exifDate" to details.capturedAtSuggestion,
        "thumbnail" to thumbnail,
    )
}

internal data class WorkspaceOverviewCounts(
    val journeyCount: Int,
    val photoCount: Int,
    val timelineCount: Int,
) {
    fun response(): Map<String, Int> = mapOf(
        "journeyCount" to journeyCount,
        "photoCount" to photoCount,
        "timelineCount" to timelineCount,
    )
}

internal object MediaCatalog {
    const val version = 7

    fun connect(file: File, key: ByteArray, create: Boolean): SQLiteDatabase {
        System.loadLibrary("sqlcipher")
        val flags = SQLiteDatabase.OPEN_READWRITE or if (create) SQLiteDatabase.CREATE_IF_NECESSARY else 0
        return SQLiteDatabase.openDatabase(file.path, key, null, flags, DatabaseErrorHandler { _, _ ->
            // Preserve encrypted files intact for manual or verified recovery.
            fail("recovery")
        }, null)
    }

    fun prepare(
        db: SQLiteDatabase,
        create: Boolean,
        beforeUpgradeBackup: ((Int) -> Unit)? = null,
        beforeUpgradeCommit: (() -> Unit)? = null,
    ) {
        db.rawQuery("PRAGMA cipher_version", null).use {
            if (!it.moveToFirst() || it.getString(0).isNullOrBlank()) fail("unavailable")
        }
        db.execSQL("PRAGMA temp_store=MEMORY")
        db.execSQL("PRAGMA synchronous=FULL")
        db.execSQL("PRAGMA foreign_keys=ON")
        db.rawQuery("PRAGMA secure_delete=ON", null).use { it.moveToFirst() }
        when {
            db.version == 0 && create -> transaction(db) {
                db.execSQL(
                    "CREATE TABLE media (id TEXT PRIMARY KEY NOT NULL, size INTEGER NOT NULL CHECK(size > 0), " +
                        "digest TEXT NOT NULL, pending INTEGER NOT NULL CHECK(pending IN (0,1)))"
                )
                db.execSQL("ALTER TABLE media ADD COLUMN parent TEXT REFERENCES media(id)")
                db.execSQL("CREATE INDEX media_pending ON media(pending)")
                createCaptureTable(db)
                createUnifiedV4Schema(db)
                createStudioV6Schema(db)
                db.version = version
            }
            db.version in 1 until version -> {
                beforeUpgradeBackup?.invoke(db.version)
                transaction(db) {
                    val startingVersion = db.version
                    if (startingVersion == 1) {
                        db.execSQL("ALTER TABLE media ADD COLUMN parent TEXT REFERENCES media(id)")
                        db.execSQL("CREATE INDEX media_pending ON media(pending)")
                    }
                    if (startingVersion <= 2) {
                        createCaptureTable(db)
                    }
                    if (startingVersion <= 3) {
                        createUnifiedV4Schema(db)
                    }
                    if (startingVersion <= 4) {
                        migrateV4ToV5(db)
                    }
                    if (startingVersion <= 5) {
                        createStudioV6Schema(db)
                    }
                    if (startingVersion <= 6) {
                        migrateV6ToV7(db)
                    }
                    db.version = version
                    beforeUpgradeCommit?.invoke()
                }
            }
            db.version != version -> fail("recovery")
        }
        db.rawQuery("PRAGMA quick_check(1)", null).use {
            if (!it.moveToFirst() || it.getString(0) != "ok") fail("recovery")
        }
    }

    private fun createCaptureTable(db: SQLiteDatabase) {
        db.execSQL(
            "CREATE TABLE IF NOT EXISTS capture_details (" +
                "original TEXT PRIMARY KEY NOT NULL REFERENCES media(id) ON DELETE CASCADE," +
                " journey TEXT NOT NULL, taken_at INTEGER NOT NULL, pose TEXT NOT NULL," +
                " orientation INTEGER NOT NULL CHECK(orientation BETWEEN 1 AND 8), exif_date TEXT)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS capture_journey_date ON capture_details(journey, taken_at DESC, original DESC)")
        db.execSQL("CREATE INDEX IF NOT EXISTS media_parent ON media(parent, pending)")
    }

    private fun createUnifiedV4Schema(db: SQLiteDatabase) {
        db.execSQL(
            "CREATE TABLE IF NOT EXISTS journeys (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "title TEXT NOT NULL," +
                "goal_type TEXT NOT NULL," +
                "started_at INTEGER NOT NULL DEFAULT 0," +
                "duration_days INTEGER CHECK(duration_days IS NULL OR duration_days > 0)," +
                "created_at INTEGER NOT NULL," +
                "updated_at INTEGER NOT NULL," +
                "archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)))"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS journeys_active_updated ON journeys(archived, updated_at DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS timeline_events (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "event_type TEXT NOT NULL," +
                "occurred_at INTEGER NOT NULL," +
                "media_id TEXT REFERENCES media(id) ON DELETE SET NULL," +
                "reference_id TEXT," +
                "summary TEXT," +
                "created_at INTEGER NOT NULL)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS timeline_journey_time ON timeline_events(journey_id, occurred_at DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS weight_records (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "recorded_at INTEGER NOT NULL," +
                "weight_grams INTEGER NOT NULL CHECK(weight_grams > 0)," +
                "note TEXT)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS weight_journey_time ON weight_records(journey_id, recorded_at DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS measurement_records (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "recorded_at INTEGER NOT NULL," +
                "metric TEXT NOT NULL," +
                "value_millimeters INTEGER NOT NULL CHECK(value_millimeters > 0)," +
                "note TEXT)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS measurement_journey_time ON measurement_records(journey_id, recorded_at DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS nutrition_entries (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "logged_at INTEGER NOT NULL," +
                "meal_slot TEXT NOT NULL," +
                "calories INTEGER CHECK(calories IS NULL OR calories >= 0)," +
                "protein_tenths_g INTEGER CHECK(protein_tenths_g IS NULL OR protein_tenths_g >= 0)," +
                "note TEXT)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS nutrition_journey_time ON nutrition_entries(journey_id, logged_at DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS sleep_entries (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "sleep_date INTEGER NOT NULL," +
                "duration_minutes INTEGER NOT NULL CHECK(duration_minutes BETWEEN 1 AND 1440)," +
                "quality INTEGER NOT NULL CHECK(quality BETWEEN 1 AND 5)," +
                "note TEXT)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS sleep_journey_date ON sleep_entries(journey_id, sleep_date DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS activity_entries (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "logged_at INTEGER NOT NULL," +
                "activity_type TEXT NOT NULL," +
                "duration_minutes INTEGER NOT NULL CHECK(duration_minutes BETWEEN 1 AND 1440)," +
                "calories INTEGER CHECK(calories IS NULL OR calories >= 0)," +
                "note TEXT)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS activity_journey_time ON activity_entries(journey_id, logged_at DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS habit_definitions (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "title TEXT NOT NULL," +
                "target_per_day INTEGER NOT NULL DEFAULT 1 CHECK(target_per_day > 0)," +
                "archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1))," +
                "created_at INTEGER NOT NULL)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS habit_def_journey_active ON habit_definitions(journey_id, archived)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS habit_logs (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "habit_id TEXT NOT NULL REFERENCES habit_definitions(id) ON DELETE CASCADE," +
                "logged_date INTEGER NOT NULL," +
                "completed_count INTEGER NOT NULL CHECK(completed_count >= 0)," +
                "created_at INTEGER NOT NULL," +
                "UNIQUE(habit_id, logged_date))"
        )

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS photo_derivatives (" +
                "id TEXT PRIMARY KEY NOT NULL REFERENCES media(id) ON DELETE CASCADE," +
                "original_id TEXT NOT NULL REFERENCES media(id) ON DELETE CASCADE," +
                "kind TEXT NOT NULL," +
                "width INTEGER NOT NULL CHECK(width > 0)," +
                "height INTEGER NOT NULL CHECK(height > 0)," +
                "created_at INTEGER NOT NULL)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS photo_derivatives_original ON photo_derivatives(original_id, kind)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS recently_deleted (" +
                "media_id TEXT PRIMARY KEY NOT NULL REFERENCES media(id) ON DELETE CASCADE," +
                "journey_id TEXT REFERENCES journeys(id) ON DELETE SET NULL," +
                "removed_at INTEGER NOT NULL," +
                "purge_at INTEGER NOT NULL CHECK(purge_at > removed_at))"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS recently_deleted_purge ON recently_deleted(purge_at ASC)")
    }

    private fun migrateV4ToV5(db: SQLiteDatabase) {
        val existingColumns = buildSet {
            db.rawQuery("PRAGMA table_info(journeys)", null).use { cursor ->
                while (cursor.moveToNext()) add(cursor.getString(1))
            }
        }
        if ("started_at" !in existingColumns) {
            db.execSQL("ALTER TABLE journeys ADD COLUMN started_at INTEGER NOT NULL DEFAULT 0")
            db.execSQL("UPDATE journeys SET started_at = created_at WHERE started_at = 0")
        }
        if ("duration_days" !in existingColumns) {
            db.execSQL(
                "ALTER TABLE journeys ADD COLUMN duration_days INTEGER CHECK(duration_days IS NULL OR duration_days > 0)"
            )
        }
    }

    private fun createStudioV6Schema(db: SQLiteDatabase) {
        db.execSQL(
            "CREATE TABLE IF NOT EXISTS saved_studio_projects (" +
                "id TEXT PRIMARY KEY NOT NULL," +
                "journey_id TEXT NOT NULL REFERENCES journeys(id) ON DELETE CASCADE," +
                "kind TEXT NOT NULL," +
                "title TEXT NOT NULL," +
                "config_json TEXT NOT NULL," +
                "status TEXT NOT NULL," +
                "created_at INTEGER NOT NULL," +
                "updated_at INTEGER NOT NULL)"
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS studio_projects_journey_updated ON saved_studio_projects(journey_id, updated_at DESC)")

        db.execSQL(
            "CREATE TABLE IF NOT EXISTS vault_profile_settings (" +
                "id INTEGER PRIMARY KEY NOT NULL CHECK(id = 1)," +
                "height_mm INTEGER CHECK(height_mm IS NULL OR height_mm BETWEEN 1000 AND 2500)," +
                "age_years INTEGER CHECK(age_years IS NULL OR age_years BETWEEN 13 AND 120)," +
                "show_bmi INTEGER NOT NULL DEFAULT 0 CHECK(show_bmi IN (0,1))," +
                "updated_at INTEGER NOT NULL)"
        )
    }

    private fun migrateV6ToV7(db: SQLiteDatabase) {
        val existingColumns = buildSet {
            db.rawQuery("PRAGMA table_info(vault_profile_settings)", null).use { cursor ->
                while (cursor.moveToNext()) add(cursor.getString(1))
            }
        }
        if ("age_years" !in existingColumns) {
            db.execSQL(
                "ALTER TABLE vault_profile_settings ADD COLUMN age_years INTEGER CHECK(age_years IS NULL OR age_years BETWEEN 13 AND 120)"
            )
        }
    }

    fun transaction(db: SQLiteDatabase, work: () -> Unit) {
        db.beginTransaction()
        try {
            work()
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun insert(db: SQLiteDatabase, record: MediaRecord) {
        db.execSQL(
            "INSERT INTO media(id,size,digest,pending,parent) VALUES(?,?,?,1,?)",
            arrayOf<Any?>(record.id, record.size, record.digest, record.parent),
        )
    }

    fun insertCapture(db: SQLiteDatabase, id: String, capture: CaptureDetails) {
        db.execSQL(
            "INSERT INTO capture_details VALUES(?,?,?,?,?,?)",
            arrayOf<Any?>(id, capture.journey, capture.takenAt, capture.pose, capture.orientation, capture.capturedAtSuggestion),
        )
    }

    private const val captureSelect =
        "SELECT m.id,m.size,m.digest,m.parent,m.pending,c.journey,c.taken_at," +
            "c.pose,c.orientation,c.exif_date,(SELECT child.id FROM media child " +
            "WHERE child.parent=m.id AND child.pending=0 ORDER BY child.id LIMIT 1) " +
            "FROM capture_details c JOIN media m ON m.id=c.original " +
            "WHERE m.pending=0 AND NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=m.id)"

    fun findCapture(
        db: SQLiteDatabase,
        details: CaptureDetails,
        digest: String,
        maxOriginalBytes: Int = EncryptedMedia.originalLimit,
    ): CaptureEntry? =
        db.rawQuery(
            "$captureSelect AND c.journey=? AND c.pose=? AND m.digest=? LIMIT 1",
            arrayOf(details.journey, details.pose, digest),
        ).use {
            if (it.moveToFirst()) capture(it, maxOriginalBytes) else null
        }

    fun captureById(
        db: SQLiteDatabase,
        id: String,
        maxOriginalBytes: Int = EncryptedMedia.originalLimit,
    ): CaptureEntry? =
        db.rawQuery("$captureSelect AND c.original=? LIMIT 1", arrayOf(id)).use {
            if (it.moveToFirst()) capture(it, maxOriginalBytes) else null
        }

    fun listCaptures(
        db: SQLiteDatabase,
        journey: String?,
        offset: Int,
        syntheticOnly: Boolean = true,
        maxOriginalBytes: Int = EncryptedMedia.originalLimit,
    ): List<CaptureEntry> {
        val pattern = if (syntheticOnly) CaptureDetails.syntheticJourneyRegex else CaptureDetails.journeyRegex
        if ((journey != null && !pattern.matches(journey)) || offset !in 0..100_000) fail("invalidMedia")
        val scope = if (journey == null) "" else " AND c.journey=?"
        val arguments = if (journey == null) arrayOf(offset.toString()) else arrayOf(journey, offset.toString())
        return db.rawQuery("$captureSelect$scope ORDER BY c.taken_at DESC,c.original DESC LIMIT 16 OFFSET ?", arguments).use {
            buildList { while (it.moveToNext()) add(capture(it, maxOriginalBytes)) }
        }
    }

    fun workspaceOverview(db: SQLiteDatabase): WorkspaceOverviewCounts {
        val journeys = countQuery(db, "SELECT COUNT(*) FROM journeys WHERE archived=0")
        val photos = countQuery(
            db,
            "SELECT COUNT(*) FROM media m WHERE m.pending=0 AND m.parent IS NULL " +
                "AND NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=m.id)",
        )
        val timeline = countQuery(db, "SELECT COUNT(*) FROM timeline_events")
        return WorkspaceOverviewCounts(journeys, photos, timeline)
    }

    private fun countQuery(db: SQLiteDatabase, sql: String): Int =
        db.rawQuery(sql, null).use { cursor ->
            if (cursor.moveToFirst()) cursor.getInt(0) else 0
        }

    private fun capture(row: Cursor, maxOriginalBytes: Int) = CaptureEntry(
        record(row, maxOriginalBytes),
        CaptureDetails(
            row.getString(5),
            row.getLong(6),
            row.getString(7),
            row.getInt(8),
            row.getString(9),
        ),
        row.getString(10),
    )

    fun markReady(db: SQLiteDatabase, id: String) {
        db.execSQL("UPDATE media SET pending=0 WHERE id=? AND pending=1", arrayOf(id))
    }

    fun discardUnwrittenReservation(db: SQLiteDatabase, id: String) {
        db.execSQL("DELETE FROM media WHERE id=? AND pending=1", arrayOf(id))
    }

    fun get(
        db: SQLiteDatabase,
        id: String,
        maxOriginalBytes: Int = EncryptedMedia.originalLimit,
    ): MediaRecord? =
        db.rawQuery("SELECT id,size,digest,parent,pending FROM media WHERE id=?", arrayOf(id)).use {
            if (it.moveToFirst()) record(it, maxOriginalBytes) else null
        }

    fun pending(
        db: SQLiteDatabase,
        maxOriginalBytes: Int = EncryptedMedia.originalLimit,
    ): List<MediaRecord> =
        db.rawQuery("SELECT id,size,digest,parent,pending FROM media WHERE pending=1 LIMIT 33", null).use {
            buildList {
                while (it.moveToNext()) add(record(it, maxOriginalBytes))
                if (size > 32) fail("recovery")
            }
        }

    private fun record(row: Cursor, maxOriginalBytes: Int): MediaRecord {
        val id = row.getString(0)
        val parent = row.getString(3)
        val size = row.getLong(1)
        val digest = row.getString(2)
        val limit = if (parent == null) maxOriginalBytes else EncryptedMedia.thumbnailLimit
        if (!opaqueId.matches(id) || (parent != null && !opaqueId.matches(parent)) ||
            size !in 1L..limit.toLong() || !digest.matches(Regex("[0-9a-f]{64}"))) fail("recovery")
        return MediaRecord(id, size.toInt(), digest, parent, row.getInt(4) == 1)
    }
}
