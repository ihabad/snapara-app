package com.example.snapara_app.storage

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Application
import android.content.ClipData
import android.content.ClipDescription
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.graphics.SurfaceTexture
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.ImageReader
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.provider.MediaStore
import android.provider.Settings
import android.util.Size
import android.view.Surface
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.view.TextureRegistry
import java.io.File
import java.io.FileOutputStream
import kotlin.math.abs

internal class ProductionMediaPlugin(
    private val activity: Activity,
    private val textures: TextureRegistry,
) : MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener,
    PluginRegistry.ActivityResultListener,
    Application.ActivityLifecycleCallbacks {

    private data class StagedEntry(val file: File, val account: String)
    private data class PickedEntry(val uri: Uri, val account: String)

    private val main = Handler(Looper.getMainLooper())
    private val host = VaultHost.shared(activity.applicationContext)
    private val stagingRoot = File(File(activity.noBackupFilesDir, "snapara-vault"), "staging")
    private val staged = mutableMapOf<String, StagedEntry>()
    private val picked = mutableMapOf<String, PickedEntry>()
    private val accountRevocationListener: (String?) -> Unit = { _ ->
        main.post { revokeAccountScopedArtifacts() }
    }
    private var channel: MethodChannel? = null
    private var permissionCallback: MethodChannel.Result? = null
    private var pickerCallback: MethodChannel.Result? = null
    private var pickerAccount: String? = null
    private var documentCallback: MethodChannel.Result? = null
    private var documentMode: String? = null
    private var documentOperation: String? = null
    private var documentAccount: String? = null
    private var pendingPickedTokens: List<String>? = null
    private var camera: ProductionCamera? = null
    private var askingPermission = false
    private var pickingPhotos = false
    private var pickingDocument = false

    fun attach(messenger: BinaryMessenger) {
        detach()
        cleanAllStagingFiles()
        host.addAccountRevocationListener(accountRevocationListener)
        activity.application.registerActivityLifecycleCallbacks(this)
        channel = MethodChannel(messenger, CHANNEL_NAME).also {
            it.setMethodCallHandler(this)
        }
    }

    fun detach() {
        closeCamera()
        host.removeAccountRevocationListener(accountRevocationListener)
        runCatching { permissionCallback?.error("unavailable", null, null) }
        runCatching { pickerCallback?.error("unavailable", null, null) }
        runCatching { documentCallback?.error("unavailable", null, null) }
        permissionCallback = null
        pickerCallback = null
        pickerAccount = null
        documentCallback = null
        documentMode = null
        documentOperation = null
        documentAccount = null
        pendingPickedTokens = null
        picked.clear()
        VaultDocumentUris.clear()
        cleanAllStagingFiles()
        runCatching { activity.application.unregisterActivityLifecycleCallbacks(this) }
        channel?.setMethodCallHandler(null)
        channel = null
    }

    private fun revokeAccountScopedArtifacts() {
        picked.clear()
        pendingPickedTokens = null
        pickerAccount = null
        documentAccount = null
        documentOperation = null
        cleanAllStagingFiles()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "permission" -> result.success(permissionState())
                "requestPermission" -> requestPermission(result)
                "openSettings" -> {
                    activity.startActivity(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", activity.packageName, null),
                        ),
                    )
                    result.success(null)
                }
                "openCamera" -> {
                    if (permissionState() != "ready") fail("locked")
                    closeCamera()
                    val front = call.argument<Boolean>("front") ?: fail("invalidMedia")
                    val instance = ProductionCamera(
                        activity = activity,
                        textures = textures,
                        main = main,
                        stageBytes = { bytes -> stageCapturedBytes(bytes) },
                    ) {
                        runCatching { channel?.invokeMethod("cameraInterrupted", null) }
                    }
                    camera = instance
                    instance.open(front, result)
                }
                "takePhoto" -> (camera ?: fail("unavailable")).take(result)
                "closeCamera" -> {
                    closeCamera()
                    result.success(null)
                }
                "pickPhotos" -> launchPhotoPicker(result)
                "stagePickedPhoto" -> {
                    val token = call.argument<String>("token") ?: fail("missing")
                    val account = host.boundAccount() ?: fail("locked")
                    val entry = picked[token] ?: fail("missing")
                    if (entry.account != account) {
                        picked.remove(token)
                        fail("missing")
                    }
                    result.success(stagePickedUri(token, entry.uri, account))
                }
                "discardStagedPhoto" -> {
                    val ticket = call.argument<String>("ticket")
                    if (ticket != null) {
                        staged.remove(ticket)?.file?.delete()
                    }
                    result.success(null)
                }
                "discardAllStaged" -> {
                    picked.clear()
                    cleanAllStagingFiles()
                    result.success(null)
                }
                "pickSaveDocument" -> {
                    val fileName = call.argument<String>("fileName") ?: fail("invalidMedia")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val operation = call.argument<String>("operation") ?: "export_save"
                    launchDocumentCreate(fileName, mimeType, operation, result)
                }
                "pickOpenDocument" -> {
                    val operation = call.argument<String>("operation") ?: "backup_restore"
                    launchDocumentOpen(operation, result)
                }
                "shareExportTicket" -> {
                    val ticket = call.argument<String>("ticket") ?: fail("missing")
                    val mimeType = call.argument<String>("mimeType") ?: "*/*"
                    shareExportTicket(ticket, mimeType)
                    result.success(null)
                }
                "saveExportTicketToUri" -> {
                    val ticket = call.argument<String>("ticket") ?: fail("missing")
                    val uriToken = call.argument<String>("uriToken") ?: fail("missing")
                    saveExportTicketToUri(ticket, uriToken)
                    result.success(null)
                }
                "clearExportCache" -> {
                    val account = host.boundAccount() ?: fail("locked")
                    StudioExportEngine.clearAccountExports(activity, account)
                    result.success(null)
                }
                "deleteExportTicket" -> {
                    val account = host.boundAccount() ?: fail("locked")
                    val ticket = call.argument<String>("ticket") ?: fail("missing")
                    StudioExportEngine.deleteExportTicket(activity, ticket, account)
                    result.success(null)
                }
                "copySensitiveText" -> {
                    val text = call.argument<String>("text") ?: fail("missing")
                    if (text.isEmpty() || text.length > 4096) fail("invalidMedia")
                    val label = call.argument<String>("label")?.takeIf { it.isNotBlank() } ?: "Snapara"
                    val clipboard = activity.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                        ?: fail("unavailable")
                    val clip = ClipData.newPlainText(label, text)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val extras = PersistableBundle().apply {
                            putBoolean(ClipDescription.EXTRA_IS_SENSITIVE, true)
                        }
                        clip.description.extras = extras
                    }
                    clipboard.setPrimaryClip(clip)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (fault: StorageFault) {
            result.error(fault.code, null, null)
        } catch (_: RuntimeException) {
            result.error("unavailable", null, null)
        }
    }

    private fun permissionState(): String {
        if (activity.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            return "ready"
        }
        if (activity.shouldShowRequestPermissionRationale(Manifest.permission.CAMERA)) {
            return "denied"
        }
        return if (activity.getPreferences(Context.MODE_PRIVATE).getBoolean("prodCameraDenied", false)) {
            "blocked"
        } else {
            "permission"
        }
    }

    private fun requestPermission(result: MethodChannel.Result) {
        val state = permissionState()
        if (state == "ready" || state == "blocked") {
            result.success(state)
            return
        }
        if (permissionCallback != null) fail("unavailable")
        permissionCallback = result
        askingPermission = true
        try {
            activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA_PERMISSION_CODE)
        } catch (error: RuntimeException) {
            permissionCallback = null
            askingPermission = false
            throw error
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != CAMERA_PERMISSION_CODE) return false
        askingPermission = false
        val callback = permissionCallback ?: return false
        permissionCallback = null
        if (grantResults.isNotEmpty()) {
            activity.getPreferences(Context.MODE_PRIVATE).edit()
                .putBoolean("prodCameraDenied", grantResults[0] != PackageManager.PERMISSION_GRANTED)
                .apply()
        }
        callback.success(permissionState())
        return true
    }

    @Suppress("DEPRECATION")
    private fun launchPhotoPicker(result: MethodChannel.Result) {
        if (pickerCallback != null) fail("unavailable")
        val account = host.boundAccount() ?: fail("locked")
        picked.clear()
        val intent = if (Build.VERSION.SDK_INT >= 33) {
            Intent(MediaStore.ACTION_PICK_IMAGES)
                .setType("image/*")
                .putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, minOf(12, MediaStore.getPickImagesMaxLimit()))
        } else {
            Intent(Intent.ACTION_OPEN_DOCUMENT)
                .setType("image/*")
                .addCategory(Intent.CATEGORY_OPENABLE)
                .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
        intent.putExtra(Intent.EXTRA_LOCAL_ONLY, true)
        pickerCallback = result
        pickerAccount = account
        pickingPhotos = true
        try {
            activity.startActivityForResult(intent, PICK_PHOTOS_CODE)
        } catch (error: RuntimeException) {
            pickerCallback = null
            pickerAccount = null
            pickingPhotos = false
            throw error
        }
    }

    private fun launchDocumentCreate(
        fileName: String,
        mimeType: String,
        operation: String,
        result: MethodChannel.Result,
    ) {
        if (documentCallback != null) fail("unavailable")
        val account = host.boundAccount() ?: fail("locked")
        if (operation !in VaultDocumentUris.allowedOutputOperations) fail("invalidMedia")
        val safeName = File(fileName).name
        if (safeName.isBlank() || safeName.contains("..") || safeName.length > 120) fail("invalidMedia")
        if (mimeType.isBlank() || mimeType.contains('\n') || mimeType.contains('\r')) fail("invalidMedia")
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(mimeType)
            .putExtra(Intent.EXTRA_TITLE, safeName)
        documentCallback = result
        documentMode = "save"
        documentOperation = operation
        documentAccount = account
        pickingDocument = true
        try {
            activity.startActivityForResult(intent, DOCUMENT_REQUEST_CODE)
        } catch (error: RuntimeException) {
            documentCallback = null
            documentMode = null
            documentOperation = null
            documentAccount = null
            pickingDocument = false
            throw error
        }
    }

    private fun launchDocumentOpen(operation: String, result: MethodChannel.Result) {
        if (documentCallback != null) fail("unavailable")
        val account = host.boundAccount() ?: fail("locked")
        if (operation !in VaultDocumentUris.allowedInputOperations) fail("invalidMedia")
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
        documentCallback = result
        documentMode = "open"
        documentOperation = operation
        documentAccount = account
        pickingDocument = true
        try {
            activity.startActivityForResult(intent, DOCUMENT_REQUEST_CODE)
        } catch (error: RuntimeException) {
            documentCallback = null
            documentMode = null
            documentOperation = null
            documentAccount = null
            pickingDocument = false
            throw error
        }
    }

    private fun shareExportTicket(ticket: String, mimeType: String) {
        val account = host.boundAccount() ?: fail("locked")
        val file = StudioExportEngine.assertTicketOwnedBy(activity, ticket, account)
        val authority = "${activity.packageName}.shareprovider"
        val contentUri = FileProvider.getUriForFile(activity, authority, file)
        val shareIntent = Intent(Intent.ACTION_SEND)
            .setType(mimeType)
            .putExtra(Intent.EXTRA_STREAM, contentUri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        activity.startActivity(Intent.createChooser(shareIntent, null))
    }

    private fun saveExportTicketToUri(ticket: String, uriToken: String) {
        val account = host.boundAccount() ?: fail("locked")
        val file = StudioExportEngine.assertTicketOwnedBy(activity, ticket, account)
        val uri = VaultDocumentUris.consumeOutput(
            token = uriToken,
            expectedAccount = account,
            expectedOperation = "export_save",
        ) ?: fail("missing")
        val out = activity.contentResolver.openOutputStream(uri) ?: fail("unavailable")
        out.use { dst ->
            file.inputStream().use { src ->
                src.copyTo(dst)
            }
            dst.flush()
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == DOCUMENT_REQUEST_CODE) {
            pickingDocument = false
            val callback = documentCallback ?: return false
            val mode = documentMode
            val operation = documentOperation
            val launchAccount = documentAccount
            documentCallback = null
            documentMode = null
            documentOperation = null
            documentAccount = null
            val currentAccount = host.boundAccount()
            if (resultCode != Activity.RESULT_OK ||
                data?.data == null ||
                launchAccount == null ||
                operation == null ||
                currentAccount != launchAccount
            ) {
                callback.success(null)
                return true
            }
            val uri = data.data!!
            val token = if (mode == "open") {
                VaultDocumentUris.registerInput(uri, launchAccount, operation)
            } else {
                VaultDocumentUris.registerOutput(uri, launchAccount, operation)
            }
            callback.success(token)
            return true
        }
        if (requestCode != PICK_PHOTOS_CODE) return false
        pickingPhotos = false
        val callback = pickerCallback ?: return false
        val launchAccount = pickerAccount
        pickerCallback = null
        pickerAccount = null
        val currentAccount = host.boundAccount()
        if (resultCode != Activity.RESULT_OK ||
            data == null ||
            launchAccount == null ||
            currentAccount != launchAccount
        ) {
            callback.success(emptyList<String>())
            return true
        }
        val uris = data.clipData?.let { clip -> List(minOf(clip.itemCount, 12)) { clip.getItemAt(it).uri } }
            ?: listOfNotNull(data.data)
        val tokens = uris.asSequence()
            .filterNotNull()
            .distinct()
            .filter { it.scheme == "content" }
            .take(12)
            .map { uri -> newOpaqueId().also { picked[it] = PickedEntry(uri, launchAccount) } }
            .toList()
        if (activity.hasWindowFocus()) {
            callback.success(tokens)
        } else {
            pendingPickedTokens = tokens
            pickerCallback = callback
        }
        return true
    }

    private fun stageCapturedBytes(bytes: ByteArray): Map<String, Any?> {
        val account = host.boundAccount() ?: fail("locked")
        if (!stagingRoot.isDirectory && !stagingRoot.mkdirs()) fail("recovery")
        val ticket = newOpaqueId()
        val file = File(stagingRoot, ticket)
        try {
            FileOutputStream(file).use { out ->
                out.write(bytes)
                out.flush()
                out.fd.sync()
            }
            val digest = sha256(bytes).hex()
            val metadata = buildStagedMetadata(ticket, file, digest)
            staged[ticket] = StagedEntry(file, account)
            return metadata
        } catch (error: Exception) {
            file.delete()
            throw error
        } finally {
            bytes.fill(0)
        }
    }

    private fun stagePickedUri(token: String, uri: Uri, account: String): Map<String, Any?> {
        if (uri.scheme != "content") fail("invalidMedia")
        if (!stagingRoot.isDirectory && !stagingRoot.mkdirs()) fail("recovery")
        val ticket = newOpaqueId()
        val file = File(stagingRoot, ticket)
        try {
            val measured = activity.contentResolver.openInputStream(uri)?.use { stream ->
                CaptureMediaCodec.copyBoundedStreamToFile(stream, file, EncryptedMedia.productionOriginalLimit)
            } ?: fail("invalidMedia")
            picked.remove(token)
            val metadata = buildStagedMetadata(ticket, file, measured.digest)
            staged[ticket] = StagedEntry(file, account)
            return metadata
        } catch (error: Exception) {
            file.delete()
            throw error
        }
    }

    private fun buildStagedMetadata(ticket: String, file: File, sha256Hex: String): Map<String, Any?> {
        val inspected = CaptureMediaCodec.inspectFile(file)
        val preview = CaptureMediaCodec.thumbnailFromFile(
            file,
            inspected.orientation,
            CaptureMediaCodec.previewEdge,
        )
        return mapOf(
            "ticket" to ticket,
            "path" to file.path,
            "preview" to preview,
            "width" to inspected.width,
            "height" to inspected.height,
            "sha256" to sha256Hex,
            "exifDate" to inspected.exifDate,
            "suggestedTakenAtMs" to inspected.suggestedTakenAtMs,
            "orientation" to inspected.orientation,
        )
    }

    private fun cleanAllStagingFiles() {
        staged.values.forEach { it.file.delete() }
        staged.clear()
        if (stagingRoot.isDirectory) {
            stagingRoot.listFiles()?.forEach { it.delete() }
        }
    }

    private fun closeCamera(): Boolean {
        val prior = camera ?: return false
        camera = null
        prior.close()
        return true
    }

    override fun onActivityPaused(target: Activity) {
        if (target !== activity) return
        if (closeCamera()) {
            runCatching { channel?.invokeMethod("cameraInterrupted", null) }
        }
    }

    override fun onActivityResumed(target: Activity) {
        if (target !== activity) return
        main.post {
            val tokens = pendingPickedTokens
            val callback = pickerCallback
            if (tokens != null && callback != null) {
                pendingPickedTokens = null
                pickerCallback = null
                callback.success(tokens)
            }
        }
    }

    override fun onActivityCreated(target: Activity, savedInstanceState: Bundle?) = Unit
    override fun onActivityStarted(target: Activity) = Unit
    override fun onActivityStopped(target: Activity) {
        if (target !== activity) return
        if (!pickingPhotos && !askingPermission && !pickingDocument) {
            cleanAllStagingFiles()
        }
    }
    override fun onActivitySaveInstanceState(target: Activity, outState: Bundle) = Unit
    override fun onActivityDestroyed(target: Activity) = Unit

    companion object {
        const val CHANNEL_NAME = "app.snapara/vault_media"
        private const val CAMERA_PERMISSION_CODE = 5481
        private const val PICK_PHOTOS_CODE = 5482
        private const val DOCUMENT_REQUEST_CODE = 5483
    }
}

private class ProductionCamera(
    private val activity: Activity,
    private val textures: TextureRegistry,
    private val main: Handler,
    private val stageBytes: (ByteArray) -> Map<String, Any?>,
    private val interrupted: () -> Unit,
) {
    private var closed = false
    private var device: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private var producer: TextureRegistry.SurfaceProducer? = null
    private var reader: ImageReader? = null
    private var opening: MethodChannel.Result? = null
    private var still: MethodChannel.Result? = null
    private var orientation = 0

    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    fun open(front: Boolean, result: MethodChannel.Result) {
        opening = result
        try {
            val manager = activity.getSystemService(CameraManager::class.java) ?: fail("unavailable")
            val lens = if (front) CameraCharacteristics.LENS_FACING_FRONT else CameraCharacteristics.LENS_FACING_BACK
            val id = manager.cameraIdList.firstOrNull {
                manager.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == lens
            } ?: fail("unavailable")
            val characteristics = manager.getCameraCharacteristics(id)
            val sizes = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP) ?: fail("unavailable")
            val preview = bounded(sizes.getOutputSizes(SurfaceTexture::class.java), 1280 * 960)
            val photo = bounded(sizes.getOutputSizes(ImageFormat.JPEG), 2560 * 1920)
            val sensor = characteristics.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 0
            val displayAngle = when (activity.windowManager.defaultDisplay.rotation) {
                Surface.ROTATION_90 -> 90
                Surface.ROTATION_180 -> 180
                Surface.ROTATION_270 -> 270
                else -> 0
            }
            orientation = (sensor + (if (front) displayAngle else -displayAngle) + 360) % 360
            val texture = textures.createSurfaceProducer().also {
                producer = it
                it.setSize(preview.width, preview.height)
            }
            val display = texture.surface
            val images = ImageReader.newInstance(photo.width, photo.height, ImageFormat.JPEG, 2)
            reader = images
            images.setOnImageAvailableListener(::onImage, main)
            manager.openCamera(id, object : CameraDevice.StateCallback() {
                override fun onOpened(value: CameraDevice) {
                    if (closed) {
                        value.close()
                        return
                    }
                    device = value
                    try {
                        value.createCaptureSession(
                            listOf(display, images.surface),
                            object : CameraCaptureSession.StateCallback() {
                                override fun onConfigured(configured: CameraCaptureSession) {
                                    if (closed) {
                                        configured.close()
                                        return
                                    }
                                    session = configured
                                    try {
                                        val request = value.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
                                        request.addTarget(display)
                                        configured.setRepeatingRequest(request.build(), null, main)
                                        val current = opening
                                        opening = null
                                        current?.success(
                                            mapOf(
                                                "id" to texture.id(),
                                                "width" to preview.width,
                                                "height" to preview.height,
                                                "rotation" to orientation,
                                                "mirror" to front,
                                            ),
                                        )
                                    } catch (_: Exception) {
                                        failOpen()
                                    }
                                }

                                override fun onConfigureFailed(configured: CameraCaptureSession) {
                                    configured.close()
                                    failOpen()
                                }
                            },
                            main,
                        )
                    } catch (_: Exception) {
                        failOpen()
                    }
                }

                override fun onDisconnected(value: CameraDevice) {
                    value.close()
                    failOpen()
                }

                override fun onError(value: CameraDevice, error: Int) = onDisconnected(value)
            }, main)
            main.postDelayed({ if (opening != null) failOpen() }, 6500)
        } catch (_: Exception) {
            failOpen()
        }
    }

    private fun bounded(sizes: Array<Size>?, maxPixels: Int): Size =
        sizes.orEmpty()
            .filter { it.width.toLong() * it.height <= maxPixels && it.width >= 320 && it.height >= 240 }
            .sortedWith(
                compareBy<Size> { abs(it.width.toFloat() / it.height - 4f / 3f) }
                    .thenByDescending { it.width.toLong() * it.height },
            )
            .firstOrNull() ?: fail("unavailable")

    fun take(result: MethodChannel.Result) {
        val active = session ?: fail("unavailable")
        val current = device ?: fail("unavailable")
        val target = reader?.surface ?: fail("unavailable")
        if (still != null) fail("unavailable")
        still = result
        try {
            val request = current.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
            request.addTarget(target)
            request.set(CaptureRequest.JPEG_ORIENTATION, orientation)
            request.set(CaptureRequest.JPEG_QUALITY, 95.toByte())
            active.capture(request.build(), null, main)
            main.postDelayed({
                if (still === result) {
                    still = null
                    result.error("unavailable", null, null)
                    failOpen()
                }
            }, 6000)
        } catch (_: Exception) {
            still = null
            result.error("unavailable", null, null)
        }
    }

    private fun onImage(images: ImageReader) {
        if (closed) return
        val image = images.acquireLatestImage() ?: return
        image.use {
            val callback = still ?: return
            still = null
            try {
                val plane = image.planes.firstOrNull()?.buffer ?: fail("invalidMedia")
                if (plane.remaining() !in 1..EncryptedMedia.productionOriginalLimit) fail("limit")
                val bytes = ByteArray(plane.remaining())
                plane.get(bytes)
                callback.success(stageBytes(bytes))
            } catch (fault: StorageFault) {
                callback.error(fault.code, null, null)
            } catch (_: Exception) {
                callback.error("unavailable", null, null)
            }
        }
    }

    private fun failOpen() {
        if (closed) return
        val notify = opening == null
        close()
        if (notify) interrupted()
    }

    fun close() {
        if (closed) return
        closed = true
        opening?.error("unavailable", null, null)
        opening = null
        still?.error("unavailable", null, null)
        still = null
        session?.close()
        device?.close()
        reader?.close()
        producer?.release()
        session = null
        device = null
        reader = null
        producer = null
    }
}
