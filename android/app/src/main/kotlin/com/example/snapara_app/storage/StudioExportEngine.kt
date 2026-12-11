package com.example.snapara_app.storage

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.roundToInt

internal object StudioExportEngine {
    const val SHARE_EXPORTS_DIR = "snapara_share_exports"

    fun shareExportsDir(context: Context): File =
        checkedDirectory(File(context.cacheDir, SHARE_EXPORTS_DIR))

    fun clearAllExports(context: Context) {
        File(context.cacheDir, SHARE_EXPORTS_DIR).listFiles()?.forEach { it.delete() }
    }

    fun deleteExportTicket(context: Context, ticket: String) {
        val safeName = File(ticket).name
        if (safeName != ticket || safeName.contains("..")) fail("invalidMedia")
        File(shareExportsDir(context), safeName).delete()
    }

    fun renderStudioMp4(
        context: Context,
        vault: PrivateVault,
        frameSpecs: List<Map<String, Any?>>,
        title: String,
        style: String,
        aspectRatio: String,
        frameDurationMs: Int,
        watermark: Boolean,
        facePrivacyMode: String,
        manualMaskRect: List<Double>?,
        cancelled: AtomicBoolean,
    ): Map<String, Any?> {
        if (frameSpecs.size < 2) fail("invalidMedia")
        val (outW, outH) = when (aspectRatio) {
            "16:9" -> 1280 to 720
            "4:5" -> 720 to 896 // multiple of 16
            else -> 720 to 1280 // 9:16 default
        }
        val dir = shareExportsDir(context)
        val fileName = "automovie_${newOpaqueId().take(12)}.mp4"
        val outFile = File(dir, fileName)
        val fps = 30
        val framesPerPhoto = maxOf(6, ((frameDurationMs.coerceIn(250, 4000) / 1000.0) * fps).roundToInt())

        val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, outW, outH).apply {
            setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
            setInteger(MediaFormat.KEY_BIT_RATE, 3_200_000)
            setInteger(MediaFormat.KEY_FRAME_RATE, fps)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        }

        val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        val muxer = MediaMuxer(outFile.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var muxerStarted = false
        var trackIndex = -1
        var surface: android.view.Surface? = null

        val bgPaint = Paint().apply { color = Color.rgb(12, 13, 16) }
        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textSize = (outW * 0.042f).coerceIn(24f, 46f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(215, 220, 225, 235)
            textSize = (outW * 0.028f).coerceIn(18f, 30f)
        }
        val watermarkPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(180, 255, 255, 255)
            textSize = (outW * 0.025f).coerceIn(16f, 26f)
            textAlign = Paint.Align.RIGHT
        }

        try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            surface = codec.createInputSurface()
            codec.start()

            val bufferInfo = MediaCodec.BufferInfo()
            var frameIndex = 0L

            fun drainEncoder(endOfStream: Boolean) {
                if (endOfStream) codec.signalEndOfInputStream()
                while (true) {
                    val status = codec.dequeueOutputBuffer(bufferInfo, 10_000)
                    when {
                        status == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                            if (!endOfStream) break
                        }
                        status == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                            if (muxerStarted) fail("recovery")
                            trackIndex = muxer.addTrack(codec.outputFormat)
                            muxer.start()
                            muxerStarted = true
                        }
                        status >= 0 -> {
                            val encodedData = codec.getOutputBuffer(status) ?: fail("recovery")
                            if (bufferInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) {
                                bufferInfo.size = 0
                            }
                            if (bufferInfo.size > 0 && muxerStarted) {
                                encodedData.position(bufferInfo.offset)
                                encodedData.limit(bufferInfo.offset + bufferInfo.size)
                                muxer.writeSampleData(trackIndex, encodedData, bufferInfo)
                            }
                            codec.releaseOutputBuffer(status, false)
                            if (bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                        }
                    }
                }
            }

            // Hold minimal decoded bitmap for one photo at a time
            for ((index, spec) in frameSpecs.withIndex()) {
                if (cancelled.get()) fail("unavailable")
                val mediaId = spec["id"] as? String ?: fail("invalidMedia")
                val label = spec["label"] as? String ?: ""
                val subtitle = spec["subtitle"] as? String ?: ""
                val photoBytes = vault.readArchiveThumbnail(mediaId)
                val decoded = BitmapFactory.decodeByteArray(photoBytes, 0, photoBytes.size)
                    ?: fail("invalidMedia")
                photoBytes.fill(0)

                val masked = applyFacePrivacy(decoded, facePrivacyMode, manualMaskRect)
                if (masked !== decoded) decoded.recycle()

                try {
                    val repetitions = if (index == 0 || index == frameSpecs.lastIndex) {
                        framesPerPhoto + 10
                    } else {
                        framesPerPhoto
                    }
                    repeat(repetitions) {
                        if (cancelled.get()) fail("unavailable")
                        val canvas = surface.lockCanvas(null)
                        try {
                            canvas.drawRect(0f, 0f, outW.toFloat(), outH.toFloat(), bgPaint)
                            drawFittedBitmap(canvas, masked, outW.toFloat(), outH.toFloat())
                            val pad = outW * 0.05f
                            if (style != "minimal" && index == 0) {
                                canvas.drawText(title, pad, pad + textPaint.textSize, textPaint)
                            }
                            if (label.isNotBlank()) {
                                canvas.drawText(label, pad, outH - pad * 1.4f, textPaint)
                            }
                            if (subtitle.isNotBlank()) {
                                canvas.drawText(subtitle, pad, outH - pad * 0.55f, subPaint)
                            }
                            if (watermark) {
                                canvas.drawText("Made with Snapara", outW - pad, outH - pad * 0.55f, watermarkPaint)
                            }
                        } finally {
                            surface.unlockCanvasAndPost(canvas)
                        }
                        frameIndex++
                        drainEncoder(endOfStream = false)
                    }
                } finally {
                    masked.recycle()
                }
            }
            drainEncoder(endOfStream = true)
            if (!outFile.isFile || outFile.length() <= 0L) fail("recovery")
            return mapOf(
                "ticket" to fileName,
                "byteCount" to outFile.length(),
                "mimeType" to "video/mp4",
                "frameCount" to frameSpecs.size,
            )
        } catch (error: Exception) {
            outFile.delete()
            throw error
        } finally {
            runCatching { codec.stop() }
            runCatching { codec.release() }
            runCatching { surface?.release() }
            if (muxerStarted) runCatching { muxer.stop() }
            runCatching { muxer.release() }
        }
    }

    fun generatePdfReport(
        context: Context,
        vault: PrivateVault,
        title: String,
        rangeLabel: String,
        statsSummary: String,
        disclaimer: String,
        beforePhotoId: String?,
        afterPhotoId: String?,
        beforeCaption: String,
        afterCaption: String,
        detailLines: List<String>,
        watermark: Boolean,
        facePrivacyMode: String,
        manualMaskRect: List<Double>?,
    ): Map<String, Any?> {
        val dir = shareExportsDir(context)
        val fileName = "report_${newOpaqueId().take(12)}.pdf"
        val outFile = File(dir, fileName)
        val doc = PdfDocument()
        try {
            val pageInfo = PdfDocument.PageInfo.Builder(595, 842, 1).create()
            val page = doc.startPage(pageInfo)
            val c = page.canvas

            val headerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.rgb(18, 22, 28)
                textSize = 20f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            }
            val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.rgb(80, 90, 102)
                textSize = 12f
            }
            val bodyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.rgb(34, 40, 48)
                textSize = 11.5f
            }

            var y = 48f
            c.drawText(title, 36f, y, headerPaint)
            y += 20f
            c.drawText(rangeLabel, 36f, y, subPaint)
            y += 18f
            c.drawText(statsSummary, 36f, y, bodyPaint)
            y += 24f

            if (beforePhotoId != null || afterPhotoId != null) {
                val frameW = 248f
                val frameH = 330f
                if (beforePhotoId != null) {
                    drawVaultPhotoRect(vault, beforePhotoId, c, RectF(36f, y, 36f + frameW, y + frameH), facePrivacyMode, manualMaskRect)
                    c.drawText(beforeCaption, 36f, y + frameH + 16f, subPaint)
                }
                if (afterPhotoId != null) {
                    drawVaultPhotoRect(vault, afterPhotoId, c, RectF(311f, y, 311f + frameW, y + frameH), facePrivacyMode, manualMaskRect)
                    c.drawText(afterCaption, 311f, y + frameH + 16f, subPaint)
                }
                y += frameH + 38f
            }

            for (line in detailLines.take(12)) {
                c.drawText(line, 36f, y, bodyPaint)
                y += 18f
                if (y > 780f) break
            }

            c.drawText(disclaimer, 36f, 804f, subPaint)
            if (watermark) {
                c.drawText("Made with Snapara", 36f, 822f, subPaint)
            }

            doc.finishPage(page)
            FileOutputStream(outFile).use { doc.writeTo(it) }
            return mapOf(
                "ticket" to fileName,
                "byteCount" to outFile.length(),
                "mimeType" to "application/pdf",
            )
        } catch (error: Exception) {
            outFile.delete()
            throw error
        } finally {
            doc.close()
        }
    }

    fun generateShareCardPng(
        context: Context,
        vault: PrivateVault,
        title: String,
        beforePhotoId: String,
        afterPhotoId: String,
        beforeLabel: String,
        afterLabel: String,
        summaryLine: String?,
        watermark: Boolean,
        facePrivacyMode: String,
        manualMaskRect: List<Double>?,
    ): Map<String, Any?> {
        val w = 1080
        val h = 1350
        val dir = shareExportsDir(context)
        val fileName = "card_${newOpaqueId().take(12)}.png"
        val outFile = File(dir, fileName)
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        try {
            val c = Canvas(bitmap)
            c.drawColor(Color.rgb(14, 15, 19))

            val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                textSize = 44f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            }
            val metaPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.rgb(185, 192, 204)
                textSize = 28f
            }
            val badgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(185, 255, 255, 255)
                textSize = 24f
                textAlign = Paint.Align.RIGHT
            }

            c.drawText(title, 48f, 92f, titlePaint)
            drawVaultPhotoRect(vault, beforePhotoId, c, RectF(48f, 140f, 522f, 1080f), facePrivacyMode, manualMaskRect)
            drawVaultPhotoRect(vault, afterPhotoId, c, RectF(558f, 140f, 1032f, 1080f), facePrivacyMode, manualMaskRect)

            c.drawText(beforeLabel, 48f, 1134f, metaPaint)
            c.drawText(afterLabel, 558f, 1134f, metaPaint)
            if (!summaryLine.isNullOrBlank()) {
                c.drawText(summaryLine, 48f, 1196f, titlePaint.apply { textSize = 32f })
            }
            if (watermark) {
                c.drawText("Made with Snapara", w - 48f, h - 48f, badgePaint)
            }

            FileOutputStream(outFile).use { out ->
                bitmap.compress(Bitmap.CompressFormat.PNG, 95, out)
                out.flush()
            }
            return mapOf(
                "ticket" to fileName,
                "byteCount" to outFile.length(),
                "mimeType" to "image/png",
            )
        } catch (error: Exception) {
            outFile.delete()
            throw error
        } finally {
            bitmap.recycle()
        }
    }

    private fun drawVaultPhotoRect(
        vault: PrivateVault,
        mediaId: String,
        canvas: Canvas,
        target: RectF,
        facePrivacyMode: String,
        manualMaskRect: List<Double>?,
    ) {
        val bytes = vault.readArchiveThumbnail(mediaId)
        val raw = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: fail("invalidMedia")
        bytes.fill(0)
        val masked = applyFacePrivacy(raw, facePrivacyMode, manualMaskRect)
        if (masked !== raw) raw.recycle()
        try {
            canvas.save()
            canvas.clipRect(target)
            val srcRatio = masked.width.toFloat() / masked.height
            val dstRatio = target.width() / target.height()
            val scale = if (srcRatio > dstRatio) {
                target.height() / masked.height
            } else {
                target.width() / masked.width
            }
            val drawW = masked.width * scale
            val drawH = masked.height * scale
            val left = target.centerX() - drawW / 2f
            val top = target.centerY() - drawH / 2f
            canvas.drawBitmap(masked, null, RectF(left, top, left + drawW, top + drawH), Paint(Paint.FILTER_BITMAP_FLAG))
            canvas.restore()
        } finally {
            masked.recycle()
        }
    }

    private fun drawFittedBitmap(canvas: Canvas, src: Bitmap, dstW: Float, dstH: Float) {
        val srcRatio = src.width.toFloat() / src.height
        val dstRatio = dstW / dstH
        val scale = if (srcRatio > dstRatio) dstW / src.width else dstH / src.height
        val drawW = src.width * scale
        val drawH = src.height * scale
        val left = (dstW - drawW) / 2f
        val top = (dstH - drawH) / 2f
        canvas.drawBitmap(src, null, RectF(left, top, left + drawW, top + drawH), Paint(Paint.FILTER_BITMAP_FLAG))
    }

    private fun applyFacePrivacy(
        src: Bitmap,
        mode: String,
        manualMaskRect: List<Double>?,
    ): Bitmap {
        if (mode == "none") return src
        val out = src.copy(Bitmap.Config.ARGB_8888, true)
        val rect = if (manualMaskRect != null && manualMaskRect.size == 4) {
            Rect(
                (manualMaskRect[0].coerceIn(0.0, 0.95) * out.width).roundToInt(),
                (manualMaskRect[1].coerceIn(0.0, 0.95) * out.height).roundToInt(),
                (manualMaskRect[2].coerceIn(0.05, 1.0) * out.width).roundToInt(),
                (manualMaskRect[3].coerceIn(0.05, 1.0) * out.height).roundToInt(),
            )
        } else {
            // Default conservative upper-head framing zone until user drags manual mask
            Rect(
                (out.width * 0.30f).roundToInt(),
                (out.height * 0.04f).roundToInt(),
                (out.width * 0.70f).roundToInt(),
                (out.height * 0.25f).roundToInt(),
            )
        }
        val c = Canvas(out)
        when (mode) {
            "pixelate", "blur" -> {
                val safeW = maxOf(1, rect.width())
                val safeH = maxOf(1, rect.height())
                val sub = Bitmap.createBitmap(out, rect.left, rect.top, safeW, safeH)
                val blockSize = if (mode == "blur") 12 else 22
                val tiny = Bitmap.createScaledBitmap(
                    sub,
                    maxOf(4, safeW / blockSize),
                    maxOf(4, safeH / blockSize),
                    mode == "blur",
                )
                sub.recycle()
                c.drawBitmap(tiny, null, rect, Paint().apply { isFilterBitmap = (mode == "blur") })
                tiny.recycle()
            }
            "mask" -> {
                c.drawRoundRect(
                    RectF(rect),
                    rect.width() * 0.45f,
                    rect.height() * 0.45f,
                    Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(32, 36, 44) },
                )
            }
        }
        return out
    }
}
