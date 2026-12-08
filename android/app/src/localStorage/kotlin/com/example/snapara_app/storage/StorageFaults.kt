package com.example.snapara_app.storage

import android.os.SystemClock
import android.database.sqlite.SQLiteException
import java.io.File
import java.io.RandomAccessFile

/** Operates only on fresh synthetic partitions provisioned by this call. */
internal object StorageFaults {
    fun run(root: File): Map<String, Any> {
        val started = SystemClock.elapsedRealtime()
        val bytes = ByteArray(150_001) { (it % 251).toByte() }
        val result = linkedMapOf<String, Any>()
        val media = fixture()
        val original = PrivateVault.open(root, media).use { vault ->
            val record = vault.save(bytes)
            expect("locked") { PrivateVault.open(root, media).close() }
            result["exclusivePartitionWriter"] = true
            check(vault.read(record.id).contentEquals(bytes))
            expect("integrity") { vault.verifyWithWrongMediaKey(record) }
            result["wrongMediaKey"] = true
            record
        }

        val database = File(File(root, media.partition), "catalog.db")
        val signature = ByteArray(16)
        database.inputStream().use { java.io.DataInputStream(it).readFully(signature) }
        check(!signature.contentEquals("SQLite format 3\u0000".toByteArray()))
        expectDatabaseFailure {
            MediaCatalog.connect(database, ByteArray(32) { 12 }, false).use {
                MediaCatalog.prepare(it, false)
            }
        }
        result["wrongDatabaseKeyAndEncryptedHeader"] = true

        PrivateVault.open(root, media).use { vault ->
            RandomAccessFile(vault.published(original), "rw").use { file ->
                file.seek(40)
                val previous = file.read()
                check(previous >= 0)
                file.seek(40)
                file.write(previous xor 1)
            }
            expect("integrity") { vault.read(original.id) }
        }
        result["modifiedCiphertext"] = true

        val damagedCatalog = fixture()
        PrivateVault.open(root, damagedCatalog).use { it.save(bytes) }
        val damagedDb = File(File(root, damagedCatalog.partition), "catalog.db")
        RandomAccessFile(damagedDb, "rw").use { file ->
            file.seek(64)
            val previous = file.read()
            file.seek(64)
            file.write(previous xor 1)
        }
        val corruptedDigest = sha256(damagedDb.readBytes())
        expectDatabaseFailure { PrivateVault.open(root, damagedCatalog).close() }
        check(sha256(damagedDb.readBytes()).contentEquals(corruptedDigest))
        result["corruptedCatalogPreserved"] = true

        val unwritten = fixture()
        val abandoned = PrivateVault.open(root, unwritten).use { vault ->
            expect("testInterrupted") { vault.save(bytes, afterReservation = { fail("testInterrupted") }) }
            vault.pending().single()
        }
        PrivateVault.open(root, unwritten).use { vault ->
            check(vault.pending().isEmpty())
            expect("missing") { vault.read(abandoned.id) }
            check(vault.read(vault.save(bytes).id).contentEquals(bytes))
        }
        result["unwrittenReservationRecovered"] = true

        for (afterPublication in listOf(false, true)) {
            val identity = fixture()
            val pending = PrivateVault.open(root, identity).use { vault ->
                val interrupt = { fail("testInterrupted") }
                expect("testInterrupted") {
                    vault.save(bytes, afterWrite = if (afterPublication) null else interrupt,
                        afterPublish = if (afterPublication) interrupt else null)
                }
                vault.pending().single().also {
                    expect("missing") { vault.read(it.id) }
                }
            }
            PrivateVault.open(root, identity).use { vault ->
                check(vault.read(pending.id).contentEquals(bytes))
                check(pending.digest == sha256(bytes).hex())
                check(vault.pending().isEmpty())
            }
            result[if (afterPublication) "afterPublicationRecovery" else "afterWriteRecovery"] = true
        }

        val truncated = fixture()
        PrivateVault.open(root, truncated).use { vault ->
            expect("testInterrupted") { vault.save(bytes, afterWrite = { fail("testInterrupted") }) }
            vault.interruptStage(vault.pending().single())
        }
        expect("integrity") { PrivateVault.open(root, truncated).close() }
        result["truncatedPendingFailsClosed"] = true

        val missing = fixture()
        PrivateVault.open(root, missing).use { it.save(bytes) }
        val wrapped = File(File(root, missing.partition), "wrapped-keys")
        val originalWrap = wrapped.readBytes()
        PartitionKeys.deleteSyntheticAlias(missing.partition)
        expect("recovery") { PrivateVault.open(root, missing).close() }
        check(wrapped.readBytes().contentEquals(originalWrap))
        result["missingKeystoreAlias"] = true

        val invalid = fixture()
        PrivateVault.open(root, invalid).use { it.save(bytes) }
        val damaged = File(File(root, invalid.partition), "wrapped-keys")
        RandomAccessFile(damaged, "rw").use { file ->
            file.seek(file.length() - 1)
            val previous = file.read()
            file.seek(file.length() - 1)
            file.write(previous xor 1)
        }
        expect("recovery") { PrivateVault.open(root, invalid).close() }
        result["invalidWrappedKeyset"] = true

        checkMigration(root, bytes)
        result["migrationRollbackAndRetry"] = true
        result["faultSuiteMs"] = SystemClock.elapsedRealtime() - started
        return result
    }

    private fun fixture() = ProbeIdentity("syntheticTest", "fixture-${newOpaqueId()}")

    private fun checkMigration(root: File, bytes: ByteArray) {
        val identity = fixture()
        val directory = checkedDirectory(File(root, identity.partition))
        val database = File(directory, "catalog.db")
        val row = MediaRecord(newOpaqueId(), bytes.size, sha256(bytes).hex(), null, false)
        PartitionKeys.open(directory, identity.partition, true).use { keys ->
            MediaCatalog.connect(database, keys.database, true).use { db ->
                db.execSQL("CREATE TABLE media (id TEXT PRIMARY KEY NOT NULL, size INTEGER NOT NULL CHECK(size>0), digest TEXT NOT NULL, pending INTEGER NOT NULL CHECK(pending IN (0,1)))")
                db.execSQL("INSERT INTO media(id,size,digest,pending) VALUES(?,?,?,0)", arrayOf<Any>(row.id, row.size, row.digest))
                db.version = 1
                expect("testInterrupted") { MediaCatalog.prepare(db, false) { fail("testInterrupted") } }
            }
            MediaCatalog.connect(database, keys.database, false).use { db ->
                check(db.version == 1)
                db.rawQuery("PRAGMA table_info(media)", null).use {
                    while (it.moveToNext()) check(it.getString(1) != "parent")
                }
                MediaCatalog.prepare(db, false)
                check(db.version == MediaCatalog.version)
                check(MediaCatalog.get(db, row.id) == row)
            }
        }
    }

    private fun expect(code: String, action: () -> Unit) {
        try {
            action()
        } catch (error: StorageFault) {
            check(error.code == code)
            return
        }
        error("Synthetic fault did not occur")
    }

    private fun expectDatabaseFailure(action: () -> Unit) {
        try {
            action()
        } catch (error: StorageFault) {
            check(error.code == "recovery")
            return
        } catch (_: SQLiteException) {
            return
        }
        error("Incorrect key opened a synthetic catalog")
    }
}
