package com.example.snapara_app.storage

import java.io.File
import net.zetetic.database.DatabaseErrorHandler
import net.zetetic.database.sqlcipher.SQLiteDatabase

internal data class MediaRecord(
    val id: String, val size: Int, val digest: String,
    val parent: String?, val pending: Boolean,
) {
    fun response(): Map<String, Any> = mapOf("id" to id, "sha256" to digest, "byteCount" to size)
}

internal object MediaCatalog {
    const val version = 2

    fun connect(file: File, key: ByteArray, create: Boolean): SQLiteDatabase {
        System.loadLibrary("sqlcipher")
        val flags = SQLiteDatabase.OPEN_READWRITE or if (create) SQLiteDatabase.CREATE_IF_NECESSARY else 0
        return SQLiteDatabase.openDatabase(file.path, key, null, flags, DatabaseErrorHandler { _, _ ->
            // The bridge preserves the encrypted files for recovery.
            fail("recovery")
        }, null)
    }

    fun prepare(db: SQLiteDatabase, create: Boolean, beforeUpgradeCommit: (() -> Unit)? = null) {
        db.rawQuery("PRAGMA cipher_version", null).use {
            if (!it.moveToFirst() || it.getString(0).isNullOrBlank()) fail("unavailable")
        }
        db.execSQL("PRAGMA temp_store=MEMORY")
        db.execSQL("PRAGMA synchronous=FULL")
        db.execSQL("PRAGMA foreign_keys=ON")
        when {
            db.version == 0 && create -> transaction(db) {
                db.execSQL("CREATE TABLE media (id TEXT PRIMARY KEY NOT NULL, size INTEGER NOT NULL CHECK(size > 0), digest TEXT NOT NULL, pending INTEGER NOT NULL CHECK(pending IN (0,1)))")
                db.execSQL("ALTER TABLE media ADD COLUMN parent TEXT REFERENCES media(id)")
                db.execSQL("CREATE INDEX media_pending ON media(pending)")
                db.version = version
            }
            db.version == 1 -> transaction(db) {
                db.execSQL("ALTER TABLE media ADD COLUMN parent TEXT REFERENCES media(id)")
                db.execSQL("CREATE INDEX media_pending ON media(pending)")
                db.version = version
                beforeUpgradeCommit?.invoke()
            }
            db.version != version -> fail("recovery")
        }
        db.rawQuery("PRAGMA quick_check(1)", null).use {
            if (!it.moveToFirst() || it.getString(0) != "ok") fail("recovery")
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
        db.execSQL("INSERT INTO media(id,size,digest,pending,parent) VALUES(?,?,?,1,?)",
            arrayOf<Any?>(record.id, record.size, record.digest, record.parent))
    }

    fun markReady(db: SQLiteDatabase, id: String) {
        db.execSQL("UPDATE media SET pending=0 WHERE id=? AND pending=1", arrayOf(id))
    }

    fun discardUnwrittenReservation(db: SQLiteDatabase, id: String) {
        db.execSQL("DELETE FROM media WHERE id=? AND pending=1", arrayOf(id))
    }

    fun get(db: SQLiteDatabase, id: String): MediaRecord? =
        db.rawQuery("SELECT id,size,digest,parent,pending FROM media WHERE id=?", arrayOf(id)).use {
            if (it.moveToFirst()) record(it) else null
        }

    fun pending(db: SQLiteDatabase): List<MediaRecord> =
        db.rawQuery("SELECT id,size,digest,parent,pending FROM media WHERE pending=1 LIMIT 33", null).use {
            buildList {
                while (it.moveToNext()) add(record(it))
                if (size > 32) fail("recovery")
            }
        }

    private fun record(row: android.database.Cursor): MediaRecord {
        val id = row.getString(0)
        val parent = row.getString(3)
        val size = row.getLong(1)
        val digest = row.getString(2)
        val limit = if (parent == null) EncryptedMedia.originalLimit else EncryptedMedia.thumbnailLimit
        if (!opaqueId.matches(id) || (parent != null && !opaqueId.matches(parent)) ||
            size !in 1L..limit.toLong() || !digest.matches(Regex("[0-9a-f]{64}"))) fail("recovery")
        return MediaRecord(id, size.toInt(), digest, parent, row.getInt(4) == 1)
    }
}

internal val opaqueId = Regex("[0-9a-f]{32}")
