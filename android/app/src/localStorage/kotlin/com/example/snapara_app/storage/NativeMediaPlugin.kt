
package com.example.snapara_app.storage

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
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
import android.provider.MediaStore
import android.provider.Settings
import android.util.Size
import android.view.Surface
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.view.TextureRegistry
import kotlin.math.abs

internal object NativeMediaPolicy {
    @Suppress("DEPRECATION")
    fun enabled(context: Context): Boolean {
        if (context.packageName != "app.snapara.local" ||
            context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE == 0 ||
            Build.HARDWARE !in setOf("ranchu", "goldfish")) return false
        return context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
            .metaData?.getBoolean("app.snapara.emulator_native_media") == true
    }
}

internal class NativeMediaPlugin(
    private val host: StorageHost,
    private val owner: Any,
) : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener, PluginRegistry.ActivityResultListener,
    Application.ActivityLifecycleCallbacks {
    private val main = Handler(Looper.getMainLooper())
    private lateinit var textures: TextureRegistry
    private var bridge: MethodChannel? = null
    private var binding: ActivityPluginBinding? = null
    private var permission: MethodChannel.Result? = null
    private var picker: Pair<ProbeIdentity, MethodChannel.Result>? = null
    private var returnedPicks: Pair<List<String>, MethodChannel.Result>? = null
    private var camera: LocalCamera? = null
    private val activity get() = binding?.activity ?: fail("unavailable")

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        textures = binding.textureRegistry
        bridge = MethodChannel(binding.binaryMessenger, "app.snapara/native_media")
        bridge?.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        detach()
        bridge?.setMethodCallHandler(null)
        bridge = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
        binding.addActivityResultListener(this)
        binding.activity.application.registerActivityLifecycleCallbacks(this)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = detach()

    override fun onDetachedFromActivity() = detach()

    private fun detach() {
        closeCamera()
        permission?.error("unavailable", null, null)
        picker?.second?.error("unavailable", null, null)
        returnedPicks?.second?.error("unavailable", null, null)
        permission = null
        picker = null
        returnedPicks = null
        binding?.let {
            it.removeRequestPermissionsResultListener(this)
            it.removeActivityResultListener(this)
            it.activity.application.unregisterActivityLifecycleCallbacks(this)
        }
        binding = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "permission" -> result.success(permissionState())
                "requestPermission" -> requestPermission(result)
                "openSettings" -> {
                    activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", activity.packageName, null)))
                    result.success(null)
                }
                "openCamera" -> {
                    if (permissionState() != "ready") fail("locked")
                    closeCamera()
                    val front = call.argument<Boolean>("front") ?: fail("invalidMedia")
                    val local = LocalCamera(activity, textures, host, owner, main) {
                        bridge?.invokeMethod("cameraInterrupted", null)
                    }
                    camera = local
                    local.open(front, result)
                }
                "takePhoto" -> (camera ?: fail("unavailable")).take(result)
                "closeCamera" -> { closeCamera(); result.success(null) }
                "pickPhotos" -> pickPhotos(result)
                else -> result.notImplemented()
            }
        } catch (fault: StorageFault) {
            result.error(fault.code, null, null)
        } catch (_: RuntimeException) {
            result.error("unavailable", null, null)
        }
    }

    private fun permissionState(): String {
        val current = activity
        if (current.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) return "ready"
        if (current.shouldShowRequestPermissionRationale(Manifest.permission.CAMERA)) return "denied"
        return if (current.getPreferences(Context.MODE_PRIVATE).getBoolean("nativeCameraDenied", false)) {
            "blocked"
        } else "permission"
    }

    private fun requestPermission(result: MethodChannel.Result) {
        val state = permissionState()
        if (state == "ready" || state == "blocked") {
            result.success(state)
            return
        }
        if (permission != null) fail("unavailable")
        permission = result
        try {
            activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA_PERMISSION)
        } catch (error: RuntimeException) {
            permission = null
            throw error
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>,
                                            grantResults: IntArray): Boolean {
        if (requestCode != CAMERA_PERMISSION) return false
        val result = permission ?: return false
        permission = null
        if (grantResults.isNotEmpty()) {
            activity.getPreferences(Context.MODE_PRIVATE).edit()
                .putBoolean("nativeCameraDenied", grantResults[0] != PackageManager.PERMISSION_GRANTED).apply()
        }
        result.success(permissionState())
        return true
    }

    @Suppress("DEPRECATION")
    private fun pickPhotos(result: MethodChannel.Result) {
        if (picker != null) fail("unavailable")
        val identity = host.pickIdentity(owner, host.foregroundToken())
        val intent = if (Build.VERSION.SDK_INT >= 33) {
            Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*")
                .putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, minOf(8, MediaStore.getPickImagesMaxLimit()))
        } else {
            Intent(Intent.ACTION_OPEN_DOCUMENT).setType("image/*")
                .addCategory(Intent.CATEGORY_OPENABLE).putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
        intent.putExtra(Intent.EXTRA_LOCAL_ONLY, true)
        picker = identity to result
        try {
            activity.startActivityForResult(intent, PICK_PHOTOS)
        } catch (error: RuntimeException) {
            picker = null
            throw error
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_PHOTOS) return false
        val (identity, callback) = picker ?: return false
        picker = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            callback.success(emptyList<String>())
            return true
        }
        val uris = data.clipData?.let { clip -> List(minOf(clip.itemCount, 8)) { clip.getItemAt(it).uri } }
            ?: listOfNotNull(data.data)
        try {
            val tokens = host.registerPicked(owner, identity, uris.filterNotNull())
            if (host.foregroundToken() != null) {
                callback.success(tokens)
            } else {
                returnedPicks = tokens to callback
            }
        } catch (fault: StorageFault) {
            callback.error(fault.code, null, null)
        }
        return true
    }

    private fun closeCamera(): Boolean {
        val prior = camera ?: return false
        camera = null
        prior.close()
        return true
    }

    override fun onActivityPaused(activity: Activity) {
        if (activity === binding?.activity && closeCamera()) bridge?.invokeMethod("cameraInterrupted", null)
    }

    override fun onActivityCreated(activity: Activity, state: Bundle?) = Unit
    override fun onActivityStarted(activity: Activity) = Unit
    override fun onActivityResumed(activity: Activity) {
        if (activity === binding?.activity) main.post {
            val (tokens, callback) = returnedPicks ?: return@post
            returnedPicks = null
            callback.success(tokens)
        }
    }
    override fun onActivityStopped(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) = Unit
    override fun onActivityDestroyed(activity: Activity) = Unit

    private companion object {
        const val CAMERA_PERMISSION = 4381
        const val PICK_PHOTOS = 4382
    }
}

private class LocalCamera(
    private val activity: Activity,
    private val textures: TextureRegistry,
    private val host: StorageHost,
    private val owner: Any,
    private val main: Handler,
    private val interrupted: () -> Unit,
) {
    private var closed = false
    private var device: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private var producer: TextureRegistry.SurfaceProducer? = null
    private var reader: ImageReader? = null
    private var opening: MethodChannel.Result? = null
    private data class Still(val epoch: Any, val result: MethodChannel.Result)
    private var still: Still? = null
    private var orientation = 0
    private var displayAngle = 0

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
            val sizes = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
                ?: fail("unavailable")
            val preview = bounded(sizes.getOutputSizes(SurfaceTexture::class.java), 1280 * 960)
            val photo = bounded(sizes.getOutputSizes(ImageFormat.JPEG), 1600 * 1200)
            val sensor = characteristics.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 0
            displayAngle = when (activity.windowManager.defaultDisplay.rotation) {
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
                    if (closed) { value.close(); return }
                    device = value
                    try {
                        value.createCaptureSession(listOf(display, images.surface),
                            object : CameraCaptureSession.StateCallback() {
                                override fun onConfigured(configured: CameraCaptureSession) {
                                    if (closed) { configured.close(); return }
                                    session = configured
                                    try {
                                        val request = value.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
                                        request.addTarget(display)
                                        configured.setRepeatingRequest(request.build(), null, main)
                                        val current = opening
                                        opening = null
                                        current?.success(mapOf("id" to texture.id(),
                                            "width" to preview.width, "height" to preview.height,
                                            "rotation" to orientation, "mirror" to front))
                                    } catch (_: Exception) { failOpen() }
                                }

                                override fun onConfigureFailed(value: CameraCaptureSession) {
                                    value.close()
                                    failOpen()
                                }
                            }, main)
                    } catch (_: Exception) { failOpen() }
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
        sizes.orEmpty().filter { it.width.toLong() * it.height <= maxPixels && it.width >= 320 && it.height >= 240 }
            .sortedWith(compareBy<Size> { abs(it.width.toFloat() / it.height - 4f / 3f) }
                .thenByDescending { it.width.toLong() * it.height }).firstOrNull() ?: fail("unavailable")

    fun take(result: MethodChannel.Result) {
        val active = session ?: fail("unavailable")
        val current = device ?: fail("unavailable")
        val target = reader?.surface ?: fail("unavailable")
        val epoch = host.foregroundToken() ?: fail("locked")
        host.pickIdentity(owner, epoch)
        if (still != null) fail("unavailable")
        val ticket = Still(epoch, result)
        still = ticket
        try {
            val request = current.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
            request.addTarget(target)
            request.set(CaptureRequest.JPEG_ORIENTATION, orientation)
            request.set(CaptureRequest.JPEG_QUALITY, 95.toByte())
            active.capture(request.build(), null, main)
            main.postDelayed({
                if (still === ticket) {
                    still = null
                    ticket.result.error("unavailable", null, null)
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
            val capture = still ?: return
            still = null
            try {
                val plane = image.planes.single().buffer
                if (plane.remaining() !in 1..EncryptedMedia.originalLimit) fail("limit")
                val bytes = ByteArray(plane.remaining())
                plane.get(bytes)
                val digest = sha256(bytes).hex()
                val token = host.stageCamera(owner, capture.epoch, bytes)
                capture.result.success(mapOf("id" to token, "sha256" to digest))
            } catch (fault: StorageFault) {
                capture.result.error(fault.code, null, null)
            } catch (_: Exception) {
                capture.result.error("unavailable", null, null)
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
        still?.result?.error("unavailable", null, null)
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
