package com.example.snapara_app

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Lightweight, privacy-preserving Android Health Connect status & system-settings
 * bridge (`app.snapara/health_sync`).
 *
 * Strictly targets Android Health Connect (never Google Fit). Does not fabricate
 * granted permissions or zero-filled health metrics when a dedicated Health
 * Connect SDK package is not yet authorized in this build.
 */
class HealthSyncBridge(
    private val context: Context,
) : MethodChannel.MethodCallHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null

    fun attach(messenger: BinaryMessenger) {
        detach()
        channel = MethodChannel(messenger, CHANNEL_NAME).also {
            it.setMethodCallHandler(this)
        }
    }

    fun detach() {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "loadStatus" -> reply(result, buildStatusPayload())
            "connect" -> reply(result, buildStatusPayload())
            "requestPermissions" -> reply(result, buildStatusPayload())
            "disconnect" -> reply(result, buildStatusPayload())
            "openNativePermissions" -> {
                val opened = launchHealthConnectSettings()
                reply(result, opened)
            }
            "readRangeMetrics" -> {
                // Never invent zero values when native Health Connect read SDK
                // permissions are not configured.
                reply(
                    result,
                    mapOf(
                        "stepsTotal" to null,
                        "activeMinutesTotal" to null,
                        "sleepMinutesAvg" to null,
                        "latestWeightGrams" to null,
                    ),
                )
            }
            else -> mainHandler.post { result.notImplemented() }
        }
    }

    private fun buildStatusPayload(): Map<String, Any?> {
        val available = isHealthConnectAvailable()
        val categories = mapOf(
            "steps" to "unavailable",
            "activity" to "unavailable",
            "sleep" to "unavailable",
            "weight" to "unavailable",
        )
        return mapOf(
            "provider" to "health_connect",
            "platformAvailable" to available,
            "status" to "unavailable",
            "categories" to categories,
            "lastSyncedAtMs" to null,
        )
    }

    private fun isHealthConnectAvailable(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            return true
        }
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.getPackageInfo(
                    HEALTH_CONNECT_PACKAGE,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.getPackageInfo(HEALTH_CONNECT_PACKAGE, 0)
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun launchHealthConnectSettings(): Boolean {
        val intents = listOf(
            Intent("android.health.connect.action.HEALTH_HOME_SETTINGS"),
            Intent("androidx.health.ACTION_HEALTH_CONNECT_SETTINGS"),
        )
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (intent.resolveActivity(context.packageManager) != null) {
                    context.startActivity(intent)
                    return true
                }
            } catch (_: Throwable) {
                // Try fallback intent cleanly.
            }
        }
        return false
    }

    private fun reply(result: MethodChannel.Result, value: Any?) {
        mainHandler.post { result.success(value) }
    }

    companion object {
        private const val CHANNEL_NAME = "app.snapara/health_sync"
        private const val HEALTH_CONNECT_PACKAGE = "com.google.android.apps.healthdata"
    }
}
