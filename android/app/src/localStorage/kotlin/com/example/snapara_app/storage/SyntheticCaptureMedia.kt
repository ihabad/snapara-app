package com.example.snapara_app.storage

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.ExifInterface
import android.os.Debug
import android.os.Build
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer

internal data class CaptureDetails(
    val journey: String,
    val takenAt: Long,
    val pose: String,
    val orientation: Int,
    val capturedAtSuggestion: String?,
) {
    init {
        if (!Regex("fixture-[a-z0-9-]{1,40}").matches(journey) ||
            takenAt !in 1L..4102444800000L ||
            pose !in setOf("front", "left", "right", "back") ||
            orientation !in 1..8 ||
            (capturedAtSuggestion != null && !exifDate.matches(capturedAtSuggestion))) fail("invalidMedia")
    }

    companion object {
        val exifDate = Regex("[0-9]{4}:[0-9]{2}:[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}")
    }
}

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
        ExifInterface(ByteArrayInputStream(bytes))
            .getAttributeInt(ExifInterface.TAG_ORIENTATION, 1).takeIf { it in 1..8 } ?: 1

    fun persist(vault: PrivateVault, bytes: ByteArray, journey: String, takenAt: Long,
                pose: String, maxEdge: Int = archiveEdge): Map<String, Any?> {
        val exif = ExifInterface(ByteArrayInputStream(bytes))
        val orientation = exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, 1).takeIf { it in 1..8 } ?: 1
        val suggestion = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
            ?.takeIf(CaptureDetails.exifDate::matches)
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

    fun thumbnail(bytes: ByteArray, orientation: Int, maxEdge: Int = edge): ByteArray {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        val mime = options.outMimeType
        if (mime !in setOf("image/jpeg", "image/png", "image/heif", "image/heic") ||
            options.outWidth !in 1..8192 || options.outHeight !in 1..8192 ||
            options.outWidth.toLong() * options.outHeight > 24_000_000L) fail("invalidMedia")
        if (mime == "image/heif" || mime == "image/heic") {
            if (Build.VERSION.SDK_INT < 28) fail("invalidMedia")
            val decoded = ImageDecoder.decodeBitmap(ImageDecoder.createSource(ByteBuffer.wrap(bytes))) {
                decoder, info, _ ->
                val scale = minOf(1f, maxEdge.toFloat() / maxOf(info.size.width, info.size.height))
                decoder.setTargetSize(maxOf(1, (info.size.width * scale).toInt()),
                    maxOf(1, (info.size.height * scale).toInt()))
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
            return try { encode(decoded) } finally { decoded.recycle() }
        }
        var sample = 1
        while (maxOf(options.outWidth, options.outHeight) / sample > maxEdge * 2) sample *= 2
        val original = BitmapFactory.decodeByteArray(bytes, 0, bytes.size,
            BitmapFactory.Options().apply { inSampleSize = sample }) ?: fail("invalidMedia")
        try {
            val matrix = orientationMatrix(orientation)
            val rotated = Bitmap.createBitmap(original, 0, 0, original.width, original.height, matrix, true)
            try {
                val scale = minOf(1f, maxEdge.toFloat() / maxOf(rotated.width, rotated.height))
                val scaled = Bitmap.createScaledBitmap(rotated,
                    maxOf(1, (rotated.width * scale).toInt()), maxOf(1, (rotated.height * scale).toInt()), true)
                try {
                    return encode(scaled)
                } finally {
                    if (scaled !== rotated) scaled.recycle()
                }
            } finally {
                if (rotated !== original) rotated.recycle()
            }
        } finally {
            original.recycle()
        }
    }

    private fun encode(bitmap: Bitmap): ByteArray = ByteArrayOutputStream().use { output ->
        for (quality in listOf(90, 76, 60)) {
            output.reset()
            if (!bitmap.compress(Bitmap.CompressFormat.JPEG, quality, output)) fail("invalidMedia")
            if (output.size() <= EncryptedMedia.thumbnailLimit) return@use output.toByteArray()
        }
        fail("limit")
    }

    private fun orientationMatrix(orientation: Int) = Matrix().apply {
        when (orientation) {
            2 -> setScale(-1f, 1f)
            3 -> setRotate(180f)
            4 -> setScale(1f, -1f)
            5 -> { setRotate(90f); postScale(-1f, 1f) }
            6 -> setRotate(90f)
            7 -> { setRotate(270f); postScale(-1f, 1f) }
            8 -> setRotate(270f)
        }
    }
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
