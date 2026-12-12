package com.example.snapara_app.storage

import android.Manifest
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.ImageReader
import android.net.Uri
import android.os.Handler
import android.os.HandlerThread
import android.system.Os
import androidx.test.platform.app.InstrumentationRegistry
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.abs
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

    @Test
    fun safTokensAndExportTicketsRejectCrossAccountAndWrongOperationAccess() {
        VaultDocumentUris.clear()
        StudioExportEngine.clearAllExports(context)

        val uriA = Uri.parse("content://com.example.provider/doc/backupA")
        val uriB = Uri.parse("content://com.example.provider/doc/backupB")

        val saveTokA = VaultDocumentUris.registerOutput(uriA, testUidA, "backup_save")
        // Cross-account attempt consumes/invalidates without yielding URI
        assertEquals(null, VaultDocumentUris.consumeOutput(saveTokA, testUidB, "backup_save"))

        val zipTokA = VaultDocumentUris.registerOutput(uriA, testUidA, "zip_export")
        // Cross-operation attempt fails closed
        assertEquals(null, VaultDocumentUris.consumeOutput(zipTokA, testUidA, "backup_save"))

        val validSaveA = VaultDocumentUris.registerOutput(uriA, testUidA, "backup_save")
        val validOpenB = VaultDocumentUris.registerInput(uriB, testUidB, "backup_restore")
        assertEquals(uriA, VaultDocumentUris.consumeOutput(validSaveA, testUidA, "backup_save"))
        assertEquals(null, VaultDocumentUris.consumeInput(validOpenB, testUidA, "backup_restore"))

        // Export ticket ownership binding (Account A vs Account B)
        val jpegBuf = ByteArrayOutputStream()
        Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888).apply {
            compress(Bitmap.CompressFormat.JPEG, 90, jpegBuf)
            recycle()
        }
        val sampleJpg = jpegBuf.toByteArray()

        val idA1: String
        val idA2: String
        PrivateVault.open(vaultRoot, identityA).use { vault ->
            val journeyId = vault.createJourney("Share Card Test", "strength", 1_750_000_000_000L, 30, true)["id"] as String
            idA1 = vault.save(
                bytes = sampleJpg,
                capture = CaptureDetails(journeyId, 1_750_000_001_000L, "front", 1, null),
            ).id
            idA2 = vault.save(
                bytes = sampleJpg,
                capture = CaptureDetails(journeyId, 1_750_000_002_000L, "front", 1, null),
            ).id

            val ticketMap = StudioExportEngine.generateShareCardPng(
                context = context,
                vault = vault,
                account = testUidA,
                title = "Card A",
                beforePhotoId = idA1,
                afterPhotoId = idA2,
                beforeLabel = "Day 1",
                afterLabel = "Day 30",
                summaryLine = null,
                watermark = true,
                facePrivacyMode = "none",
                manualMaskRect = null,
            )
            val ticketA = ticketMap["ticket"] as String
            assertTrue(StudioExportEngine.assertTicketOwnedBy(context, ticketA, testUidA).isFile)
            val wrongOwnerFault = runCatching {
                StudioExportEngine.assertTicketOwnedBy(context, ticketA, testUidB)
            }.exceptionOrNull() as? StorageFault
            assertEquals("missing", wrongOwnerFault?.code)
        }
    }

    @Test
    fun pathConfinementRejectsTraversalNullBytesSymlinksAndOutsideFiles() {
        val staging = checkedDirectory(File(workDir, "staging"))
        val outside = File(workDir, "secret.jpg").apply { writeBytes(byteArrayOf(1, 2, 3)) }
        val validName = "0123456789abcdef0123456789abcdef"
        val validFile = File(staging, validName).apply { writeBytes(byteArrayOf(4, 5, 6)) }

        assertEquals(
            validFile.canonicalFile,
            resolveAuthorizedRegularFile(validFile.path, staging, opaqueId),
        )
        assertEquals(
            "invalidMedia",
            (runCatching {
                resolveAuthorizedRegularFile(outside.path, staging, opaqueId)
            }.exceptionOrNull() as? StorageFault)?.code,
        )
        assertEquals(
            "invalidMedia",
            (runCatching {
                resolveAuthorizedRegularFile("${staging.path}/../secret.jpg", staging, null)
            }.exceptionOrNull() as? StorageFault)?.code,
        )
        assertEquals(
            "invalidMedia",
            (runCatching {
                resolveAuthorizedRegularFile("${validFile.path}\u0000.jpg", staging, opaqueId)
            }.exceptionOrNull() as? StorageFault)?.code,
        )

        val linkTarget = File(staging, "fedcba9876543210fedcba9876543210")
        val linked = runCatching {
            Os.symlink(outside.path, linkTarget.path)
            true
        }.getOrDefault(false)
        if (linked) {
            assertEquals(
                "invalidMedia",
                (runCatching {
                    resolveAuthorizedRegularFile(linkTarget.path, staging, opaqueId)
                }.exceptionOrNull() as? StorageFault)?.code,
            )
        }
    }

    @Test
    fun multiChunkRestoreStreamsWithoutMaterializingPlaintextTempMedia() {
        // Exceeds 64 KiB chunk size (192 KiB) to exercise multi-frame SecretStreamMediaInputStream.
        val multiChunkBytes = ByteArray(192 * 1024) { idx -> ((idx * 29 + 3) and 0xFF).toByte() }
        val backupFile = File(workDir, "multichunk.snaparabak")
        val origId: String

        PrivateVault.open(vaultRoot, identityA).use { vault ->
            origId = vault.save(bytes = multiChunkBytes).id
            vault.createEncryptedBackup(
                context = context,
                password = "MultiChunkStream#2026",
                enableRecoveryKey = false,
                outputUri = Uri.fromFile(backupFile),
            )
        }

        val partDir = File(vaultRoot, identityA.partition)
        val slot = PartitionKeys.readKeySlot(partDir)
        partDir.deleteRecursively()
        PartitionKeys.deleteProductionKeys(identityA.partition, slot)

        VaultBackupEngine.restoreEncryptedBackup(
            context = context,
            vaultRoot = vaultRoot,
            identity = identityA,
            inputUri = Uri.fromFile(backupFile),
            secret = "MultiChunkStream#2026",
            usingRecoveryKey = false,
        )

        // Confirm zero leftover tmp_* plaintext files and exact byte-for-byte original integrity.
        val leftoverTemp = vaultRoot.walkTopDown().any { it.name.startsWith("tmp_") || it.name.startsWith("restore-") }
        assertFalse(leftoverTemp)
        PrivateVault.open(vaultRoot, identityA).use { vault ->
            assertArrayEquals(multiChunkBytes, vault.readOriginal(origId))
        }
    }

    @Test
    fun lockVaultPreferenceIsKeystoreSealedAndTamperingFailsSafe() {
        val sealedFile = File(File(context.noBackupFilesDir, "snapara-vault"), "security-prefs.sealed")
        val prefs = context.getSharedPreferences("snapara_preferences", Context.MODE_PRIVATE)
        sealedFile.delete()
        prefs.edit().remove("lock_vault_on_open").commit()

        try {
            // Fresh install preserves default false without forcing lockout.
            assertFalse(com.example.snapara_app.PreferencesBridge.isLockVaultOnAppOpen(context))

            // Saving true seals into security-prefs.sealed and clears plaintext SharedPreferences key.
            val bridge = com.example.snapara_app.PreferencesBridge(context)
            var saveOk = false
            bridge.onMethodCall(
                io.flutter.plugin.common.MethodCall("saveLockVaultOnAppOpen", mapOf("enabled" to true)),
                object : io.flutter.plugin.common.MethodChannel.Result {
                    override fun success(result: Any?) { saveOk = true }
                    override fun error(code: String, msg: String?, details: Any?) {}
                    override fun notImplemented() {}
                },
            )
            assertTrue(saveOk)
            assertTrue(sealedFile.isFile)
            assertFalse(prefs.contains("lock_vault_on_open"))
            assertTrue(com.example.snapara_app.PreferencesBridge.isLockVaultOnAppOpen(context))

            // Flipping plaintext SharedPreferences cannot bypass the sealed true state.
            prefs.edit().putBoolean("lock_vault_on_open", false).commit()
            assertTrue(com.example.snapara_app.PreferencesBridge.isLockVaultOnAppOpen(context))

            // Save false cleanly -> honored while sealed tag is valid.
            bridge.onMethodCall(
                io.flutter.plugin.common.MethodCall("saveLockVaultOnAppOpen", mapOf("enabled" to false)),
                object : io.flutter.plugin.common.MethodChannel.Result {
                    override fun success(result: Any?) {}
                    override fun error(code: String, msg: String?, details: Any?) {}
                    override fun notImplemented() {}
                },
            )
            assertFalse(com.example.snapara_app.PreferencesBridge.isLockVaultOnAppOpen(context))

            // Corrupt/tamper security-prefs.sealed -> fails safe to true (require unlock).
            val raw = sealedFile.readBytes()
            raw[raw.lastIndex] = (raw[raw.lastIndex].toInt() xor 0xFF).toByte()
            sealedFile.writeBytes(raw)
            assertTrue(com.example.snapara_app.PreferencesBridge.isLockVaultOnAppOpen(context))
        } finally {
            sealedFile.delete()
            prefs.edit().remove("lock_vault_on_open").commit()
        }
    }

    @Test
    fun capturesVirtualCameraJpegAndSavesThroughStagedVaultPipeline() {
        InstrumentationRegistry.getInstrumentation().uiAutomation.grantRuntimePermission(
            context.packageName,
            Manifest.permission.CAMERA,
        )
        val manager = context.getSystemService(CameraManager::class.java)
        assertNotNull(manager)
        val cameraId = manager.cameraIdList.firstOrNull {
            manager.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) ==
                CameraCharacteristics.LENS_FACING_BACK
        } ?: manager.cameraIdList.first()
        val chars = manager.getCameraCharacteristics(cameraId)
        val map = chars.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!
        val previewSize = map.getOutputSizes(android.graphics.SurfaceTexture::class.java)
            .filter { it.width.toLong() * it.height <= 1280 * 960 && it.width >= 320 && it.height >= 240 }
            .sortedWith(
                compareBy<android.util.Size> { abs(it.width.toFloat() / it.height - 4f / 3f) }
                    .thenByDescending { it.width.toLong() * it.height },
            )
            .first()
        val photoSize = map.getOutputSizes(ImageFormat.JPEG)
            .filter { it.width.toLong() * it.height <= 2560 * 1920 && it.width >= 320 && it.height >= 240 }
            .sortedWith(
                compareBy<android.util.Size> { abs(it.width.toFloat() / it.height - 4f / 3f) }
                    .thenByDescending { it.width.toLong() * it.height },
            )
            .first()
        val previewTexture = android.graphics.SurfaceTexture(0).apply {
            setDefaultBufferSize(previewSize.width, previewSize.height)
        }
        val previewSurface = android.view.Surface(previewTexture)
        val thread = HandlerThread("camera-test").apply { start() }
        val handler = Handler(thread.looper)
        val reader = ImageReader.newInstance(photoSize.width, photoSize.height, ImageFormat.JPEG, 2)
        val latch = CountDownLatch(1)
        var capturedBytes: ByteArray? = null
        var captureFailure: Throwable? = null
        var openedDevice: CameraDevice? = null
        var activeSession: CameraCaptureSession? = null

        try {
            reader.setOnImageAvailableListener({ r ->
                val img = r.acquireLatestImage() ?: return@setOnImageAvailableListener
                img.use {
                    val buf = it.planes.first().buffer
                    val data = ByteArray(buf.remaining())
                    buf.get(data)
                    capturedBytes = data
                    latch.countDown()
                }
            }, handler)

            manager.openCamera(cameraId, object : CameraDevice.StateCallback() {
                override fun onOpened(device: CameraDevice) {
                    openedDevice = device
                    @Suppress("DEPRECATION")
                    device.createCaptureSession(
                        listOf(previewSurface, reader.surface),
                        object : CameraCaptureSession.StateCallback() {
                            override fun onConfigured(session: CameraCaptureSession) {
                                activeSession = session
                                val previewReq = device.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
                                previewReq.addTarget(previewSurface)
                                session.setRepeatingRequest(previewReq.build(), null, handler)
                                val req = device.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
                                req.addTarget(reader.surface)
                                req.set(CaptureRequest.JPEG_ORIENTATION, 90)
                                req.set(CaptureRequest.JPEG_QUALITY, 95.toByte())
                                session.capture(req.build(), null, handler)
                            }

                            override fun onConfigureFailed(session: CameraCaptureSession) {
                                captureFailure = IllegalStateException("configureFailed")
                                latch.countDown()
                            }
                        },
                        handler,
                    )
                }

                override fun onDisconnected(device: CameraDevice) {
                    captureFailure = IllegalStateException("disconnected")
                    latch.countDown()
                }

                override fun onError(device: CameraDevice, error: Int) {
                    captureFailure = IllegalStateException("error=$error")
                    latch.countDown()
                }
            }, handler)

            assertTrue("Timed out waiting for virtual camera JPEG", latch.await(15, TimeUnit.SECONDS))
            captureFailure?.let { throw it }
            val jpeg = capturedBytes!!
            assertTrue(jpeg.isNotEmpty())

            val stagingRoot = checkedDirectory(File(vaultRoot, "staging"))
            val stagedFile = File(stagingRoot, newOpaqueId()).apply { writeBytes(jpeg) }
            val resolved = resolveAuthorizedRegularFile(stagedFile.path, stagingRoot, opaqueId)

            PrivateVault.open(vaultRoot, identityA).use { vault ->
                val journey = vault.createJourney(
                    title = "Virtual Camera Test",
                    goalType = "fitness",
                    startedAt = 1_750_000_000_000L,
                    durationDays = 30,
                    enforceSingleActive = true,
                )
                val journeyId = journey["id"] as String
                val saved = vault.saveStagedCaptureFile(
                    stagedFile = resolved,
                    journey = journeyId,
                    takenAt = 1_750_000_010_000L,
                    pose = "front",
                    alignedScale = 1.0,
                    alignedRadians = 0.0,
                    alignedDx = 0.0,
                    alignedDy = 0.0,
                )
                val savedId = saved["id"] as String
                assertArrayEquals(jpeg, vault.readOriginal(savedId))
                assertTrue(vault.readArchiveThumbnail(savedId).isNotEmpty())
            }
        } finally {
            runCatching { activeSession?.close() }
            runCatching { openedDevice?.close() }
            runCatching { reader.close() }
            runCatching { previewSurface.release() }
            runCatching { previewTexture.release() }
            thread.quitSafely()
        }
    }
}
