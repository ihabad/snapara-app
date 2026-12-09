package com.example.snapara_app.storage

import android.app.Activity
import android.app.Application
import android.content.Context
import android.database.sqlite.SQLiteException
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.system.ErrnoException
import android.view.WindowManager
import com.example.snapara_app.LocalEngineRegistration
import com.example.snapara_app.MainActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicReference

class StorageApplication : Application(), LocalEngineRegistration, Application.ActivityLifecycleCallbacks {
    private val host by lazy {
        check(packageName in setOf("app.snapara.local", "app.snapara.local.physicalprobe"))
        val root = checkedDirectory(File(noBackupFilesDir, "snapara-phase2c-probe"))
        syncDirectory(noBackupFilesDir)
        StorageHost(root, applicationContext)
    }

    override fun onCreate() {
        super.onCreate()
        registerActivityLifecycleCallbacks(this)
    }

    override fun onActivityCreated(activity: Activity, state: Bundle?) {
        if (activity is MainActivity) activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    override fun onActivityResumed(activity: Activity) {
        if (activity is MainActivity) host.resume()
    }

    override fun onActivityPaused(activity: Activity) {
        if (activity is MainActivity) host.pause()
    }

    override fun onActivityStarted(activity: Activity) = Unit
    override fun onActivityStopped(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) = Unit
    override fun onActivityDestroyed(activity: Activity) = Unit

    override fun configureLocalEngine(engine: FlutterEngine) {
        engine.plugins.add(StoragePlugin(host))
    }
}

private class StoragePlugin(private val host: StorageHost) : FlutterPlugin {
    private var channel: MethodChannel? = null
    private val owner = Any()
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val messenger = binding.binaryMessenger
        channel = MethodChannel(messenger, "app.snapara/private_storage_probe",
            io.flutter.plugin.common.StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue())
        channel!!.setMethodCallHandler { call, result ->
            val epoch = host.foregroundToken()
            try {
                val value = host.call(owner, call, epoch)
                main.post {
                    try {
                        if (call.method == "close" || host.isCurrent(epoch)) {
                            result.success(value)
                        } else {
                            result.error("locked", null, null)
                        }
                    } finally {
                        (value as? ByteArray)?.fill(0)
                    }
                }
            } catch (error: StorageFault) {
                result.error(error.code, null, null)
            } catch (_: SQLiteException) {
                result.error("recovery", null, null)
            } catch (_: IOException) {
                result.error("recovery", null, null)
            } catch (_: ErrnoException) {
                result.error("recovery", null, null)
            } catch (_: LinkageError) {
                result.error("unavailable", null, null)
            } catch (_: Exception) {
                result.error("unavailable", null, null)
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        host.detachLater(owner)
    }
}

private class StorageHost(private val root: File, private val context: Context) {
    private data class Session(val owner: Any, val lease: String, val epoch: Any, val vault: PrivateVault)
    private val foreground = AtomicReference<Any?>(null)
    private val lifecycleCleanup = Executors.newSingleThreadExecutor()
    private var active: Session? = null

    fun foregroundToken(): Any? = foreground.get()
    fun isCurrent(epoch: Any?): Boolean = epoch != null && foreground.get() === epoch

    fun resume() {
        foreground.set(Any())
    }

    fun pause() {
        foreground.set(null)
        cleanup { closeStale() }
    }

    fun detachLater(owner: Any) {
        cleanup { closeOwned(owner) }
    }

    private fun cleanup(closeSession: () -> Unit) {
        lifecycleCleanup.execute {
            try {
                synchronized(this) { closeSession() }
            } catch (_: SQLiteException) {
                // The session was revoked and key arrays were cleared before returning.
                android.util.Log.w("SnaparaStorageProbe", "Synthetic catalog handle close failed")
            } catch (_: IOException) {
                android.util.Log.w("SnaparaStorageProbe", "Synthetic file handle close failed")
            }
        }
    }

    private fun closeStale() {
        active?.let { if (!isCurrent(it.epoch)) close() }
    }

    private fun closeOwned(owner: Any) {
        if (active?.owner == owner) close()
    }

    private fun close() {
        val prior = active
        active = null
        prior?.vault?.close()
    }

    @Synchronized
    fun call(owner: Any, call: MethodCall, epoch: Any?): Any? {
        if (call.method == "close") {
            closeOwned(owner)
            return null
        }
        closeStale()
        if (epoch == null || !isCurrent(epoch)) fail("locked")
        fun <T> arg(name: String): T = call.argument<T>(name) ?: fail("locked")
        return when (call.method) {
            "open" -> {
                close()
                val identity = ProbeIdentity(arg("environment"), arg("account"))
                val lease = newOpaqueId()
                active = Session(owner, lease, epoch, PrivateVault.open(root, identity))
                lease
            }
            "runSyntheticFaults" -> {
                if (active != null) fail("locked")
                StorageFaults.run(root)
            }
            "runPhase2DValidation" -> {
                if (active != null) fail("locked")
                StorageValidation.run(root)
            }
            "readSyntheticPrivacyFacts" -> PrivacyPolicyProbe.deviceFacts(context)
            "readSyntheticCameraCapabilities" -> SyntheticCaptureMedia.cameraCapabilities(context)
            "verifySyntheticCaptureTransforms" -> SyntheticCaptureMedia.verifyTransforms()
            "readSyntheticCaptureMemory" -> SyntheticCaptureMedia.memoryKiB()
            "runSyntheticOriginalZip" -> {
                if (active != null) fail("locked")
                PrivacyPolicyProbe.validateOriginalZip(root)
            }
            "armPhase2DInterruption" -> {
                if (active != null) fail("locked")
                ProcessInterruption.arm(root, arg("run"), arg("boundary"))
            }
            "recoverPhase2DInterruption" -> {
                if (active != null) fail("locked")
                ProcessInterruption.recover(root, arg("run"), arg("boundary"), arg("original"), arg("pending"))
            }
            else -> {
                val session = active ?: fail("locked")
                if (session.owner != owner || call.argument<String>("lease") != session.lease) fail("locked")
                try {
                    when (call.method) {
                        "saveOriginal" -> save(session.vault, arg("bytes"), null)
                        "saveThumbnail" -> save(session.vault, arg("bytes"), arg("parent"))
                        "readMedia" -> session.vault.read(arg("id"))
                        "importSyntheticCapture" -> SyntheticCaptureMedia.importFixture(
                            context, session.vault, arg("slot"), arg("journey"), arg<Number>("takenAt").toLong(), arg("pose"),
                        )
                        "listSyntheticCaptures" -> {
                            val journey = call.argument<Any>("journey")
                            if (journey != null && journey !is String) fail("invalidMedia")
                            session.vault.listCaptures(journey as String?, arg("offset")).map { it.response() }
                        }
                        else -> fail("unavailable")
                    }
                } catch (error: Exception) {
                    if (error !is StorageFault || error.code in setOf("integrity", "recovery")) close()
                    throw error
                }
            }
        }
    }

    private fun save(vault: PrivateVault, bytes: ByteArray, parent: String?): Map<String, Any> =
        try { vault.save(bytes, parent).response() } finally { bytes.fill(0) }
}
