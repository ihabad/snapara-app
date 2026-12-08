package com.example.snapara_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

interface LocalEngineRegistration {
    fun configureLocalEngine(engine: FlutterEngine)
}

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        (application as? LocalEngineRegistration)?.configureLocalEngine(flutterEngine)
    }
}
