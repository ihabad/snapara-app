package com.example.snapara_app.storage

import android.app.Application
import android.database.sqlite.SQLiteException
import android.system.ErrnoException
import com.example.snapara_app.LocalEngineRegistration
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

class StorageApplication : Application(), LocalEngineRegistration {
    private val host by lazy {
        check(packageName == "app.snapara.local")
        val root = checkedDirectory(File(noBackupFilesDir, "snapara-phase2c-probe"))
        syncDirectory(noBackupFilesDir)
        StorageHost(root)
    }

    override fun configureLocalEngine(engine: FlutterEngine) {
        engine.plugins.add(StoragePlugin(host))
    }
}

private class StoragePlugin(private val host: StorageHost) : FlutterPlugin {
    private var channel: MethodChannel? = null
    private val owner = Any()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val messenger = binding.binaryMessenger
        channel = MethodChannel(messenger, "app.snapara/private_storage_probe",
            io.flutter.plugin.common.StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue())
        channel!!.setMethodCallHandler { call, result ->
            try {
                result.success(host.call(owner, call))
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
        host.detach(owner)
    }
}

private class StorageHost(private val root: File) {
    private data class Session(val owner: Any, val lease: String, val vault: PrivateVault)
    private var active: Session? = null

    @Synchronized
    fun detach(owner: Any) {
        if (active?.owner == owner) close()
    }

    private fun close() {
        val prior = active
        active = null
        prior?.vault?.close()
    }

    @Synchronized
    fun call(owner: Any, call: MethodCall): Any? {
        fun <T> arg(name: String): T = call.argument<T>(name) ?: fail("locked")
        return when (call.method) {
            "open" -> {
                close()
                val identity = ProbeIdentity(arg("environment"), arg("account"))
                val lease = newOpaqueId()
                active = Session(owner, lease, PrivateVault.open(root, identity))
                lease
            }
            "close" -> {
                detach(owner)
                null
            }
            "runSyntheticFaults" -> {
                // Dedicated fixture identities and paths; never operates on a caller's records.
                if (active != null) fail("locked")
                StorageFaults.run(root)
            }
            else -> {
                val session = active ?: fail("locked")
                if (session.owner != owner || call.argument<String>("lease") != session.lease) fail("locked")
                try {
                    when (call.method) {
                        "saveOriginal" -> save(session.vault, arg("bytes"), null)
                        "saveThumbnail" -> save(session.vault, arg("bytes"), arg("parent"))
                        "readMedia" -> session.vault.read(arg("id"))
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
