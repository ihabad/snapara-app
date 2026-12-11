package com.example.snapara_app

import com.example.snapara_app.storage.VaultPlugin
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

interface LocalEngineRegistration {
    fun configureLocalEngine(engine: FlutterEngine)
}

class MainActivity : FlutterFragmentActivity() {
    private var preferencesBridge: PreferencesBridge? = null
    private var vaultPlugin: VaultPlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        preferencesBridge?.detach()
        preferencesBridge = PreferencesBridge(this).also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
        vaultPlugin?.detach()
        vaultPlugin = VaultPlugin(this) { this }.also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
        (application as? LocalEngineRegistration)?.configureLocalEngine(flutterEngine)
    }

    override fun onDestroy() {
        preferencesBridge?.detach()
        preferencesBridge = null
        vaultPlugin?.detach()
        vaultPlugin = null
        super.onDestroy()
    }
}
