package com.example.snapara_app.storage

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Debug
import java.io.ByteArrayOutputStream
import java.io.File

internal object SyntheticCaptureMedia {
    private const val edge = 240
    const val archiveEdge = 512

    fun cameraCapabilities(context: Context): Map<String, Boolean> {
        val camera = context.getSystemService(CameraManager::class.java)
        val facings = camera?.cameraIdList.orEmpty().mapNotNull { id ->
            camera?.getCameraCharacteristics(id)?.get(CameraCharacteristics.LENS_FACING)
        }
        return mapOf(
            "front" to (CameraCharacteristics.LENS_FACING_FRONT in facings),
            "rear" to (CameraCharacteristics.LENS_FACING_BACK in facings),
        )
    }

    fun memoryKiB(): Int = Debug.MemoryInfo().also { Debug.getMemoryInfo(it) }.totalPss

    fun verifyTransforms(): Boolean {
        val source = testJpeg(64, 24)
        for (orientation in 1..8) {
            val target = thumbnail(source, orientation)
            val image = BitmapFactory.decodeByteArray(target, 0, target.size)
            try {
                check(image.width == if (orientation >= 5) 24 else 64)
                check(image.height == if (orientation >= 5) 64 else 24)
            } finally {
                image.recycle()
            }
        }
        try {
            thumbnail(testJpeg(8193, 1), 1)
            error("Oversized synthetic image was not rejected")
        } catch (fault: StorageFault) {
            check(fault.code == "invalidMedia")
        }
        val gif = android.util.Base64.decode(
            "R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7",
            android.util.Base64.DEFAULT,
        )
        try {
            thumbnail(gif, 1)
            error("Unsupported GIF was not rejected")
        } catch (fault: StorageFault) {
            check(fault.code == "invalidMedia")
        }
        return true
    }

    private fun testJpeg(width: Int, height: Int): ByteArray {
        val image = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        return try {
            ByteArrayOutputStream().use { output ->
                check(image.compress(Bitmap.CompressFormat.JPEG, 75, output))
                output.toByteArray()
            }
        } finally {
            image.recycle()
        }
    }

    fun importFixture(context: Context, vault: PrivateVault, slot: Int, journey: String,
               takenAt: Long, pose: String): Map<String, Any?> {
        if (slot !in 1..2) fail("invalidMedia")
        val bytes = context.assets.open("flutter_assets/assets/showcase/fixture-$slot.jpg").use(::readBoundedPhoto)
        try {
            return persist(vault, bytes, journey, takenAt, pose, edge)
        } finally {
            bytes.fill(0)
        }
    }

    fun orientation(bytes: ByteArray): Int =
        CaptureMediaCodec.orientationFromBytes(bytes)

    fun persist(vault: PrivateVault, bytes: ByteArray, journey: String, takenAt: Long,
                pose: String, maxEdge: Int = archiveEdge): Map<String, Any?> {
        if (!CaptureDetails.syntheticJourneyRegex.matches(journey)) fail("invalidMedia")
        val orientation = CaptureMediaCodec.orientationFromBytes(bytes)
        val suggestion = CaptureMediaCodec.exifDateFromBytes(bytes)
        val details = CaptureDetails(journey, takenAt, pose, orientation, suggestion)
        val alreadySaved = vault.findCapture(details, sha256(bytes).hex())
        if (alreadySaved?.thumbnail != null) {
            return alreadySaved.response() + ("duplicate" to true)
        }
        val derivative = thumbnail(bytes, orientation, maxEdge)
        try {
            val original = alreadySaved?.original ?: vault.save(bytes, capture = details)
            val preview = vault.save(derivative, parent = original.id)
            return CaptureEntry(original, alreadySaved?.details ?: details, preview.id).response() +
                ("duplicate" to (alreadySaved != null))
        } finally {
            derivative.fill(0)
        }
    }

    fun archiveThumbnail(vault: PrivateVault, id: String): ByteArray {
        val capture = vault.captureById(id) ?: fail("missing")
        val existing = capture.thumbnail?.let { vault.read(it) }
        if (existing != null) {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(existing, 0, existing.size, bounds)
            if (maxOf(bounds.outWidth, bounds.outHeight) >= archiveEdge - 1) return existing
            existing.fill(0)
        }
        val original = vault.readOriginal(id)
        return try { thumbnail(original, capture.details.orientation, archiveEdge) }
        finally { original.fill(0) }
    }

    fun thumbnail(bytes: ByteArray, orientation: Int, maxEdge: Int = edge): ByteArray =
        CaptureMediaCodec.thumbnailFromBytes(bytes, orientation, maxEdge)
}

internal fun readBoundedPhoto(stream: java.io.InputStream): ByteArray {
    val buffer = ByteArray(EncryptedMedia.originalLimit + 1)
    try {
        var written = 0
        while (written < buffer.size) {
            val n = stream.read(buffer, written, buffer.size - written)
            if (n < 0) break
            if (n == 0) fail("invalidMedia")
            written += n
        }
        if (written !in 1..EncryptedMedia.originalLimit) fail("limit")
        return buffer.copyOf(written)
    } finally {
        buffer.fill(0)
    }
}
