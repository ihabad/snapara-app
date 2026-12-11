package com.example.snapara_app.storage

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.ExifInterface
import android.os.Build
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.nio.ByteBuffer
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

internal data class InspectedPhoto(
    val mime: String,
    val width: Int,
    val height: Int,
    val orientation: Int,
    val exifDate: String?,
    val suggestedTakenAtMs: Long?,
)

internal object CaptureMediaCodec {
    const val previewEdge = 512
    private val supportedMimeTypes = setOf("image/jpeg", "image/png", "image/heif", "image/heic")

    fun inspectFile(file: File): InspectedPhoto {
        if (!file.isFile) fail("invalidMedia")
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, options)
        validateOptions(options)

        val exif = ExifInterface(file.path)
        val orientation = exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, 1).takeIf { it in 1..8 } ?: 1
        val exifDate = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
            ?.takeIf(CaptureDetails.exifDate::matches)
        val suggestedTakenAtMs = exifDate?.let(::parseExifDateMs)
        val swapped = orientation in setOf(5, 6, 7, 8)
        return InspectedPhoto(
            mime = options.outMimeType!!,
            width = if (swapped) options.outHeight else options.outWidth,
            height = if (swapped) options.outWidth else options.outHeight,
            orientation = orientation,
            exifDate = exifDate,
            suggestedTakenAtMs = suggestedTakenAtMs,
        )
    }

    fun orientationFromBytes(bytes: ByteArray): Int =
        ExifInterface(ByteArrayInputStream(bytes))
            .getAttributeInt(ExifInterface.TAG_ORIENTATION, 1).takeIf { it in 1..8 } ?: 1

    fun exifDateFromBytes(bytes: ByteArray): String? =
        ExifInterface(ByteArrayInputStream(bytes))
            .getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
            ?.takeIf(CaptureDetails.exifDate::matches)

    fun copyBoundedStreamToFile(stream: InputStream, destination: File, maxBytes: Int): MeasuredStream {
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(65536)
        var total = 0L
        var succeeded = false
        try {
            FileOutputStream(destination).use { out ->
                while (true) {
                    val readCount = stream.read(buffer)
                    if (readCount < 0) break
                    if (readCount == 0) continue
                    total += readCount
                    if (total > maxBytes.toLong()) fail("limit")
                    digest.update(buffer, 0, readCount)
                    out.write(buffer, 0, readCount)
                }
                if (total <= 0L) fail("invalidMedia")
                out.flush()
                out.fd.sync()
            }
            succeeded = true
            return MeasuredStream(total.toInt(), digest.digest().hex())
        } finally {
            buffer.fill(0)
            if (!succeeded) destination.delete()
        }
    }

    fun thumbnailFromFile(file: File, orientation: Int, maxEdge: Int = previewEdge): ByteArray {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, options)
        val mime = validateOptions(options)
        if (mime == "image/heif" || mime == "image/heic") {
            if (Build.VERSION.SDK_INT < 28) fail("invalidMedia")
            val decoded = ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { decoder, info, _ ->
                val scale = minOf(1f, maxEdge.toFloat() / maxOf(info.size.width, info.size.height))
                decoder.setTargetSize(
                    maxOf(1, (info.size.width * scale).toInt()),
                    maxOf(1, (info.size.height * scale).toInt()),
                )
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
            return try { encodeBounded(decoded) } finally { decoded.recycle() }
        }
        var sample = 1
        while (maxOf(options.outWidth, options.outHeight) / sample > maxEdge * 2) sample *= 2
        val original = BitmapFactory.decodeFile(
            file.path,
            BitmapFactory.Options().apply { inSampleSize = sample },
        ) ?: fail("invalidMedia")
        return transformAndEncode(original, orientation, maxEdge)
    }

    fun thumbnailFromBytes(bytes: ByteArray, orientation: Int, maxEdge: Int = previewEdge): ByteArray {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        val mime = validateOptions(options)
        if (mime == "image/heif" || mime == "image/heic") {
            if (Build.VERSION.SDK_INT < 28) fail("invalidMedia")
            val decoded = ImageDecoder.decodeBitmap(ImageDecoder.createSource(ByteBuffer.wrap(bytes))) { decoder, info, _ ->
                val scale = minOf(1f, maxEdge.toFloat() / maxOf(info.size.width, info.size.height))
                decoder.setTargetSize(
                    maxOf(1, (info.size.width * scale).toInt()),
                    maxOf(1, (info.size.height * scale).toInt()),
                )
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
            return try { encodeBounded(decoded) } finally { decoded.recycle() }
        }
        var sample = 1
        while (maxOf(options.outWidth, options.outHeight) / sample > maxEdge * 2) sample *= 2
        val original = BitmapFactory.decodeByteArray(
            bytes,
            0,
            bytes.size,
            BitmapFactory.Options().apply { inSampleSize = sample },
        ) ?: fail("invalidMedia")
        return transformAndEncode(original, orientation, maxEdge)
    }

    fun imageBounds(bytes: ByteArray): Pair<Int, Int>? {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        return if (options.outWidth > 0 && options.outHeight > 0) {
            options.outWidth to options.outHeight
        } else {
            null
        }
    }

    private fun validateOptions(options: BitmapFactory.Options): String {
        val mime = options.outMimeType
        if (mime !in supportedMimeTypes ||
            options.outWidth !in 1..8192 ||
            options.outHeight !in 1..8192 ||
            options.outWidth.toLong() * options.outHeight > 24_000_000L
        ) {
            fail("invalidMedia")
        }
        return mime!!
    }

    private fun transformAndEncode(original: Bitmap, orientation: Int, maxEdge: Int): ByteArray {
        try {
            val matrix = orientationMatrix(orientation)
            val rotated = Bitmap.createBitmap(original, 0, 0, original.width, original.height, matrix, true)
            try {
                val scale = minOf(1f, maxEdge.toFloat() / maxOf(rotated.width, rotated.height))
                val scaled = Bitmap.createScaledBitmap(
                    rotated,
                    maxOf(1, (rotated.width * scale).toInt()),
                    maxOf(1, (rotated.height * scale).toInt()),
                    true,
                )
                try {
                    return encodeBounded(scaled)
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

    private fun encodeBounded(bitmap: Bitmap): ByteArray = ByteArrayOutputStream().use { output ->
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

    private fun parseExifDateMs(raw: String): Long? = try {
        val fmt = SimpleDateFormat("yyyy:MM:dd HH:mm:ss", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("UTC")
        }
        fmt.parse(raw)?.time
    } catch (_: Exception) {
        null
    }
}
