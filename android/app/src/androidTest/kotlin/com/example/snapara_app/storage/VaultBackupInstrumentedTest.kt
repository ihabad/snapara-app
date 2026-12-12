package com.example.snapara_app.storage

import android.content.Context
import android.net.Uri
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

class VaultBackupInstrumentedTest {
    private lateinit var context: Context
    private lateinit var vaultRoot: File
    private lateinit var workDir: File

    private val testUidA = "batch1TestUidA123456"
    private val testUidB = "batch1TestUidB654321"
    private val identityA = ProductionIdentity(testUidA)
    private val identityB = ProductionIdentity(testUidB)

    @Before
    fun setUp() {
        context = InstrumentationRegistry.getInstrumentation().targetContext
        vaultRoot = File(context.noBackupFilesDir, "snapara-vault-instrumented-test")
        workDir = File(context.cacheDir, "vault-backup-instrumented-test")
        cleanupAll()
        vaultRoot.mkdirs()
        workDir.mkdirs()
    }

    @After
    fun tearDown() {
        cleanupAll()
    }

    private fun cleanupAll() {
        val partA = File(vaultRoot, identityA.partition)
        PartitionKeys.readKeySlot(partA)?.let { PartitionKeys.deleteProductionKeys(identityA.partition, it) }
        PartitionKeys.deleteProductionKeys(identityA.partition)

        val partB = File(vaultRoot, identityB.partition)
        PartitionKeys.readKeySlot(partB)?.let { PartitionKeys.deleteProductionKeys(identityB.partition, it) }
        PartitionKeys.deleteProductionKeys(identityB.partition)

        vaultRoot.deleteRecursively()
        workDir.deleteRecursively()
    }

    @Test
    fun backupEraseRestoreRoundTripPreservesOriginalsAndThumbnailsByteForByte() {
        val originalBytes = ByteArray(4096) { idx -> ((idx * 31 + 7) and 0xFF).toByte() }
        val thumbBytes = ByteArray(1024) { idx -> ((idx * 17 + 3) and 0xFF).toByte() }
        val backupFile = File(workDir, "roundtrip.snaparabak")

        val origId: String
        val thumbId: String
        val recoveryKey: String

        PrivateVault.open(vaultRoot, identityA).use { vault ->
            val journey = vault.createJourney(
                title = "90-Day Fitness Reset",
                goalType = "strength",
                startedAt = 1_750_000_000_000L,
                durationDays = 90,
                enforceSingleActive = true,
            )
            val journeyId = journey["id"] as String
            vault.upsertWeightRecord(null, journeyId, 1_750_000_005_000L, 76_400, "morning")

            val origRecord = vault.save(
                bytes = originalBytes,
                capture = CaptureDetails(
                    journey = journeyId,
                    takenAt = 1_750_000_010_000L,
                    pose = "front",
                    orientation = 1,
                    capturedAtSuggestion = null,
                ),
            )
            origId = origRecord.id

            val thumbRecord = vault.save(bytes = thumbBytes, parent = origId)
            thumbId = thumbRecord.id

            val receipt = vault.createEncryptedBackup(
                context = context,
                password = "StrongBackupPass#2026",
                enableRecoveryKey = true,
                outputUri = Uri.fromFile(backupFile),
            )
            assertEquals(2, receipt["mediaCount"])
            recoveryKey = receipt["recoveryKey"] as String
            assertTrue(recoveryKey.length == 64)
        }

        // Erase live partition + Keystore slot completely.
        val partDir = File(vaultRoot, identityA.partition)
        val priorSlot = PartitionKeys.readKeySlot(partDir)
        partDir.deleteRecursively()
        PartitionKeys.deleteProductionKeys(identityA.partition, priorSlot)
        assertFalse(partDir.exists())

        // Restore using password into clean partition.
        val restored = VaultBackupEngine.restoreEncryptedBackup(
            context = context,
            vaultRoot = vaultRoot,
            identity = identityA,
            inputUri = Uri.fromFile(backupFile),
            secret = "StrongBackupPass#2026",
            usingRecoveryKey = false,
        )
        assertEquals(2, restored["mediaCount"])

        // Verify original and thumbnail match byte-for-byte with PrivateVault AAD.
        PrivateVault.open(vaultRoot, identityA).use { vault ->
            assertEquals(1, vault.listJourneys(true).size)
            assertArrayEquals(originalBytes, vault.readOriginal(origId))
            assertArrayEquals(thumbBytes, vault.read(thumbId))
        }

        // Verify restore also succeeds using the recovery key.
        val restoredViaKey = VaultBackupEngine.restoreEncryptedBackup(
            context = context,
            vaultRoot = vaultRoot,
            identity = identityA,
            inputUri = Uri.fromFile(backupFile),
            secret = recoveryKey,
            usingRecoveryKey = true,
        )
        assertEquals(2, restoredViaKey["mediaCount"])

        PrivateVault.open(vaultRoot, identityA).use { vault ->
            assertArrayEquals(originalBytes, vault.readOriginal(origId))
            assertArrayEquals(thumbBytes, vault.read(thumbId))
        }
    }

    @Test
    fun rejectsWrongPasswordWrongUidAndOversizedArgon2idWithoutLosingLiveData() {
        val originalBytes = ByteArray(2048) { idx -> ((idx * 13 + 11) and 0xFF).toByte() }
        val backupFile = File(workDir, "guarded.snaparabak")
        val oversizedHeaderFile = File(workDir, "oversized.snaparabak")
        val truncatedFile = File(workDir, "truncated.snaparabak")

        val origId: String
        PrivateVault.open(vaultRoot, identityA).use { vault ->
            val journey = vault.createJourney(
                title = "Live Preserved",
                goalType = "wellness",
                startedAt = 1_750_000_000_000L,
                durationDays = 60,
                enforceSingleActive = true,
            )
            val journeyId = journey["id"] as String
            origId = vault.save(
                bytes = originalBytes,
                capture = CaptureDetails(
                    journey = journeyId,
                    takenAt = 1_750_000_001_000L,
                    pose = "front",
                    orientation = 1,
                    capturedAtSuggestion = null,
                ),
            ).id

            vault.createEncryptedBackup(
                context = context,
                password = "ValidPassword#2026",
                enableRecoveryKey = false,
                outputUri = Uri.fromFile(backupFile),
            )
        }

        // 1) Wrong password -> wrongPassword
        val wrongPwError = runCatching {
            VaultBackupEngine.restoreEncryptedBackup(
                context = context,
                vaultRoot = vaultRoot,
                identity = identityA,
                inputUri = Uri.fromFile(backupFile),
                secret = "WrongPassword#2026",
                usingRecoveryKey = false,
            )
        }.exceptionOrNull() as? StorageFault
        assertNotNull(wrongPwError)
        assertEquals("wrongPassword", wrongPwError?.code)

        // 2) Wrong UID -> wrongAccount
        val wrongUidError = runCatching {
            VaultBackupEngine.restoreEncryptedBackup(
                context = context,
                vaultRoot = vaultRoot,
                identity = identityB,
                inputUri = Uri.fromFile(backupFile),
                secret = "ValidPassword#2026",
                usingRecoveryKey = false,
            )
        }.exceptionOrNull() as? StorageFault
        assertNotNull(wrongUidError)
        assertEquals("wrongAccount", wrongUidError?.code)

        // 3) Oversized Argon2id memory parameter (512 MiB > 64 MiB cap) -> invalidMedia before pwhash
        backupFile.copyTo(oversizedHeaderFile, overwrite = true)
        RandomAccessFile(oversizedHeaderFile, "rw").use { raf ->
            // Header layout: MAGIC(6) + VERSION(2) + UID_HASH(32) + SALT(16) + OPS(8) + MEM(8)
            raf.seek(64L)
            val memBytes = ByteBuffer.allocate(8).putLong(536_870_912L).array()
            raf.write(memBytes)
        }
        val oversizedError = runCatching {
            VaultBackupEngine.restoreEncryptedBackup(
                context = context,
                vaultRoot = vaultRoot,
                identity = identityA,
                inputUri = Uri.fromFile(oversizedHeaderFile),
                secret = "ValidPassword#2026",
                usingRecoveryKey = false,
            )
        }.exceptionOrNull() as? StorageFault
        assertNotNull(oversizedError)
        assertEquals("invalidMedia", oversizedError?.code)

        // 4) Truncated ciphertext -> integrity/recovery error without wiping live partition
        val rawBackup = backupFile.readBytes()
        truncatedFile.writeBytes(rawBackup.copyOf(rawBackup.size - 24))
        val truncatedError = runCatching {
            VaultBackupEngine.restoreEncryptedBackup(
                context = context,
                vaultRoot = vaultRoot,
                identity = identityA,
                inputUri = Uri.fromFile(truncatedFile),
                secret = "ValidPassword#2026",
                usingRecoveryKey = false,
            )
        }.exceptionOrNull() as? StorageFault
        assertNotNull(truncatedError)

        // Confirm live vault still opens cleanly and retains original media bytes intact.
        PrivateVault.open(vaultRoot, identityA).use { vault ->
            assertArrayEquals(originalBytes, vault.readOriginal(origId))
        }
    }

    @Test
    fun clearAllOfflineGrantsDeletesEveryGrantFile() {
        val grantsDir = File(vaultRoot, "offline-grants").apply { mkdirs() }
        val f1 = File(grantsDir, "part1.grant").apply { writeText("a\nb") }
        val f2 = File(grantsDir, "part2.grant.bak").apply { writeText("c\nd") }
        assertTrue(f1.isFile && f2.isFile)

        PartitionKeys.clearAllOfflineGrants(grantsDir)

        assertFalse(f1.exists())
        assertFalse(f2.exists())
    }

    @Test
    fun recoversFromEmptyPartialFirstRunDirectoryAndOrphanedKeystoreAlias() {
        val partDir = File(vaultRoot, identityA.partition).apply { mkdirs() }
        // Simulate an interrupted create that generated the Keystore keyset then lost wrapped-keys + catalog.
        PartitionKeys.open(partDir, identityA.partition, create = true, synthetic = false).close()
        File(partDir, "wrapped-keys").delete()
        File(partDir, "pending").deleteRecursively()
        File(partDir, "media").deleteRecursively()

        PrivateVault.open(vaultRoot, identityA).use { vault ->
            val journey = vault.createJourney("Recovered Journey", "wellness", 1_750_000_000_000L, 30, true)
            assertNotNull(journey["id"])
        }

        // Verify real corruption (catalog.db exists without wrapped-keys) still fails closed.
        File(partDir, "wrapped-keys").delete()
        val fault = runCatching { PrivateVault.open(vaultRoot, identityA) }.exceptionOrNull() as? StorageFault
        assertNotNull(fault)
        assertEquals("recovery", fault?.code)
    }

    @Test
    fun recoversLiveVaultFromOrphanedRollbackDirectory() {
        val originalBytes = ByteArray(1536) { idx -> ((idx * 19 + 5) and 0xFF).toByte() }
        val origId: String
        PrivateVault.open(vaultRoot, identityA).use { vault ->
            val journey = vault.createJourney("Rollback Test", "strength", 1_750_000_000_000L, 30, true)
            val jid = journey["id"] as String
            origId = vault.save(
                bytes = originalBytes,
                capture = CaptureDetails(jid, 1_750_000_002_000L, "front", 1, null),
            ).id
        }

        val liveDir = File(vaultRoot, identityA.partition)
        val rollbackDir = File(vaultRoot, "${identityA.partition}.prev-crash123")
        assertTrue(liveDir.renameTo(rollbackDir))
        assertFalse(liveDir.exists())

        PrivateVault.open(vaultRoot, identityA).use { vault ->
            assertArrayEquals(originalBytes, vault.readOriginal(origId))
        }
        assertFalse(rollbackDir.exists())
        assertTrue(liveDir.isDirectory)
    }
}
