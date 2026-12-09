package com.example.snapara_app.storage

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.ExifInterface
import android.os.Debug
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream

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
        val bytes = context.assets.open("flutter_assets/assets/showcase/fixture-$slot.jpg").use { stream ->
            ByteArray(EncryptedMedia.originalLimit + 1).let { buffer ->
                var written = 0
                while (written < buffer.size) {
                    val size = stream.read(buffer, written, buffer.size - written)
                    if (size < 0) break
                    written += size
                }
                if (written !in 1..EncryptedMedia.originalLimit) fail("limit")
                buffer.copyOf(written)
            }
        }
        try {
            val exif = ExifInterface(ByteArrayInputStream(bytes))
            val orientation = exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, 1).takeIf { it in 1..8 } ?: 1
            val suggestion = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
                ?.takeIf(CaptureDetails.exifDate::matches)
            val details = CaptureDetails(journey, takenAt, pose, orientation, suggestion)
            val alreadySaved = vault.findCapture(details, sha256(bytes).hex())
            if (alreadySaved != null && alreadySaved.thumbnail != null) {
                return alreadySaved.response() + ("duplicate" to true)
            }
            val derivative = thumbnail(bytes, orientation)
            try {
                val original = alreadySaved?.original ?: vault.save(bytes, capture = details)
                val thumbnail = vault.save(derivative, parent = original.id)
                return CaptureEntry(original, alreadySaved?.details ?: details, thumbnail.id).response() +
                    ("duplicate" to (alreadySaved != null))
            } finally {
                derivative.fill(0)
            }
        } finally {
            bytes.fill(0)
        }
    }

    fun thumbnail(bytes: ByteArray, orientation: Int): ByteArray {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        if (options.outMimeType != "image/jpeg" ||
            options.outWidth !in 1..8192 || options.outHeight !in 1..8192 ||
            options.outWidth.toLong() * options.outHeight > 24_000_000L) fail("invalidMedia")
        var sample = 1
        while (maxOf(options.outWidth, options.outHeight) / sample > edge * 2) sample *= 2
        val original = BitmapFactory.decodeByteArray(bytes, 0, bytes.size,
            BitmapFactory.Options().apply { inSampleSize = sample }) ?: fail("invalidMedia")
        try {
            val matrix = orientationMatrix(orientation)
            val rotated = Bitmap.createBitmap(original, 0, 0, original.width, original.height, matrix, true)
            try {
                val scale = minOf(1f, edge.toFloat() / maxOf(rotated.width, rotated.height))
                val scaled = Bitmap.createScaledBitmap(rotated,
                    maxOf(1, (rotated.width * scale).toInt()), maxOf(1, (rotated.height * scale).toInt()), true)
                try {
                    return ByteArrayOutputStream().use { output ->
                        if (!scaled.compress(Bitmap.CompressFormat.JPEG, 82, output)) fail("invalidMedia")
                        output.toByteArray()
                    }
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
