package com.example.snapara_app

import android.content.Intent
import com.example.snapara_app.storage.ProductionMediaPlugin
import com.example.snapara_app.storage.VaultPlugin
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

interface LocalEngineRegistration {
    fun configureLocalEngine(engine: FlutterEngine)
}

class MainActivity : FlutterFragmentActivity() {
    private var preferencesBridge: PreferencesBridge? = null
    private var healthSyncBridge: HealthSyncBridge? = null
    private var vaultPlugin: VaultPlugin? = null
    private var productionMediaPlugin: ProductionMediaPlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        preferencesBridge?.detach()
        preferencesBridge = PreferencesBridge(this).also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
        healthSyncBridge?.detach()
        healthSyncBridge = HealthSyncBridge(this).also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
        vaultPlugin?.detach()
        vaultPlugin = VaultPlugin(this) { this }.also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
        productionMediaPlugin?.detach()
        productionMediaPlugin = ProductionMediaPlugin(this, flutterEngine.renderer).also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
        (application as? LocalEngineRegistration)?.configureLocalEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (productionMediaPlugin?.onRequestPermissionsResult(requestCode, permissions, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (productionMediaPlugin?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        preferencesBridge?.detach()
        preferencesBridge = null
        healthSyncBridge?.detach()
        healthSyncBridge = null
        vaultPlugin?.detach()
        vaultPlugin = null
        productionMediaPlugin?.detach()
        productionMediaPlugin = null
        super.onDestroy()
    }
}
