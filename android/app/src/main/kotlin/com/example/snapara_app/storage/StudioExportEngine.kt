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
    private val ticketFilePattern = Regex("(?:automovie|report|card)_[0-9a-f]{12}\\.(?:mp4|pdf|png)")
    private val ticketOwners = java.util.concurrent.ConcurrentHashMap<String, String>()

    fun shareExportsDir(context: Context): File =
        checkedDirectory(File(context.cacheDir, SHARE_EXPORTS_DIR))

    private fun registerTicket(fileName: String, account: String) {
        if (account.isBlank() || !ticketFilePattern.matches(fileName)) fail("invalidMedia")
        ticketOwners[fileName] = account
    }

    fun assertTicketOwnedBy(context: Context, ticket: String, expectedAccount: String): File {
        if (expectedAccount.isBlank() || ticketOwners[ticket] != expectedAccount) fail("missing")
        return resolveAuthorizedRegularFile(
            rawPath = File(shareExportsDir(context), ticket).path,
            allowedRoot = shareExportsDir(context),
            requiredNamePattern = ticketFilePattern,
        )
    }

    private fun pruneOldExports(dir: File, keepCount: Int = 10) {
        val files = dir.listFiles()?.filter { it.isFile }?.sortedByDescending { it.lastModified() } ?: return
        if (files.size <= keepCount) return
        for (old in files.drop(keepCount)) {
            ticketOwners.remove(old.name)
            old.delete()
        }
    }

    private fun sanitizeOverlayText(raw: String, maxLen: Int = 64): String =
        raw.replace(Regex("[\\p{Cntrl}]"), " ").trim().take(maxLen)

    fun clearAccountExports(context: Context, account: String) {
        val dir = File(context.cacheDir, SHARE_EXPORTS_DIR)
        val iterator = ticketOwners.entries.iterator()
        while (iterator.hasNext()) {
            val entry = iterator.next()
            if (entry.value == account) {
                File(dir, entry.key).delete()
                iterator.remove()
            }
        }
    }

    fun clearAllExports(context: Context) {
        ticketOwners.clear()
        File(context.cacheDir, SHARE_EXPORTS_DIR).listFiles()?.forEach { it.delete() }
    }

    fun deleteExportTicket(context: Context, ticket: String, expectedAccount: String) {
        val file = assertTicketOwnedBy(context, ticket, expectedAccount)
        ticketOwners.remove(file.name)
        file.delete()
    }

    fun renderStudioMp4(
        context: Context,
        vault: PrivateVault,
        account: String,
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
        if (frameSpecs.size !in 2..120) fail("invalidMedia")
        val safeTitle = sanitizeOverlayText(title)
        val (outW, outH) = when (aspectRatio) {
            "16:9" -> 1280 to 720
            "4:5" -> 720 to 896 // multiple of 16
            else -> 720 to 1280 // 9:16 default
        }
        val dir = shareExportsDir(context)
        pruneOldExports(dir)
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

        var codec: MediaCodec? = null
        var muxer: MediaMuxer? = null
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
            val activeCodec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC).also {
                codec = it
            }
            val activeMuxer = MediaMuxer(outFile.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4).also {
                muxer = it
            }
            activeCodec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            val inputSurface = activeCodec.createInputSurface().also { surface = it }
            activeCodec.start()

            val bufferInfo = MediaCodec.BufferInfo()
            var frameIndex = 0L

            fun drainEncoder(endOfStream: Boolean) {
                if (endOfStream) activeCodec.signalEndOfInputStream()
                while (true) {
                    val status = activeCodec.dequeueOutputBuffer(bufferInfo, 10_000)
                    when {
                        status == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                            if (!endOfStream) break
                        }
                        status == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                            if (muxerStarted) fail("recovery")
                            trackIndex = activeMuxer.addTrack(activeCodec.outputFormat)
                            activeMuxer.start()
                            muxerStarted = true
                        }
                        status >= 0 -> {
                            val encodedData = activeCodec.getOutputBuffer(status) ?: fail("recovery")
                            if (bufferInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) {
                                bufferInfo.size = 0
                            }
                            if (bufferInfo.size > 0 && muxerStarted) {
                                encodedData.position(bufferInfo.offset)
                                encodedData.limit(bufferInfo.offset + bufferInfo.size)
                                activeMuxer.writeSampleData(trackIndex, encodedData, bufferInfo)
                            }
                            activeCodec.releaseOutputBuffer(status, false)
                            if (bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                        }
                    }
                }
            }

            // Hold minimal decoded bitmap for one photo at a time
            for ((index, spec) in frameSpecs.withIndex()) {
                if (cancelled.get()) fail("unavailable")
                val mediaId = spec["id"] as? String ?: fail("invalidMedia")
                val label = sanitizeOverlayText(spec["label"] as? String ?: "")
                val subtitle = sanitizeOverlayText(spec["subtitle"] as? String ?: "")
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
                        val canvas = inputSurface.lockCanvas(null)
                        try {
                            canvas.drawRect(0f, 0f, outW.toFloat(), outH.toFloat(), bgPaint)
                            drawFittedBitmap(canvas, masked, outW.toFloat(), outH.toFloat())
                            val pad = outW * 0.05f
                            if (style != "minimal" && index == 0 && safeTitle.isNotBlank()) {
                                canvas.drawText(safeTitle, pad, pad + textPaint.textSize, textPaint)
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
                            inputSurface.unlockCanvasAndPost(canvas)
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
            registerTicket(fileName, account)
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
            runCatching { codec?.stop() }
            runCatching { codec?.release() }
            runCatching { surface?.release() }
            if (muxerStarted) runCatching { muxer?.stop() }
            runCatching { muxer?.release() }
        }
    }

    fun generatePdfReport(
        context: Context,
        vault: PrivateVault,
        account: String,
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
        pruneOldExports(dir)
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
            registerTicket(fileName, account)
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
        account: String,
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
        pruneOldExports(dir)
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
            registerTicket(fileName, account)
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
        val rect = if (manualMaskRect != null && manualMaskRect.size == 4 &&
            manualMaskRect.all { it.isFinite() }
        ) {
            val lFrac = manualMaskRect[0].coerceIn(0.0, 0.94)
            val tFrac = manualMaskRect[1].coerceIn(0.0, 0.94)
            val rFrac = manualMaskRect[2].coerceIn(lFrac + 0.04, 1.0)
            val bFrac = manualMaskRect[3].coerceIn(tFrac + 0.04, 1.0)
            val left = (lFrac * out.width).roundToInt().coerceIn(0, maxOf(0, out.width - 2))
            val top = (tFrac * out.height).roundToInt().coerceIn(0, maxOf(0, out.height - 2))
            val right = (rFrac * out.width).roundToInt().coerceIn(left + 1, out.width)
            val bottom = (bFrac * out.height).roundToInt().coerceIn(top + 1, out.height)
            Rect(left, top, right, bottom)
        } else {
            // Default conservative upper-head framing zone until user drags manual mask
            val left = (out.width * 0.30f).roundToInt().coerceIn(0, maxOf(0, out.width - 2))
            val top = (out.height * 0.04f).roundToInt().coerceIn(0, maxOf(0, out.height - 2))
            val right = (out.width * 0.70f).roundToInt().coerceIn(left + 1, out.width)
            val bottom = (out.height * 0.25f).roundToInt().coerceIn(top + 1, out.height)
            Rect(left, top, right, bottom)
        }
        val c = Canvas(out)
        when (mode) {
            "pixelate", "blur" -> {
                val safeW = maxOf(1, rect.width().coerceAtMost(out.width - rect.left))
                val safeH = maxOf(1, rect.height().coerceAtMost(out.height - rect.top))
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
