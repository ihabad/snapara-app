package com.example.snapara_app

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

internal class PreferencesBridge(context: Context) : MethodChannel.MethodCallHandler {
    private val prefs = context.applicationContext.getSharedPreferences(
        "snapara_preferences",
        Context.MODE_PRIVATE,
    )
    private var channel: MethodChannel? = null

    fun attach(messenger: BinaryMessenger) {
        channel?.setMethodCallHandler(null)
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
            "load" -> {
                val themeMode = prefs.getString(KEY_THEME_MODE, "system") ?: "system"
                val locale = prefs.getString(KEY_LOCALE, "") ?: ""
                result.success(
                    mapOf(
                        "themeMode" to if (themeMode in allowedThemeModes) themeMode else "system",
                        "locale" to if (locale in allowedLocales) locale else "",
                    ),
                )
            }
            "saveThemeMode" -> {
                val mode = call.argument<String>("mode")
                if (mode == null || mode !in allowedThemeModes) {
                    result.error("invalidArgs", "Unsupported theme mode.", null)
                    return
                }
                prefs.edit().putString(KEY_THEME_MODE, mode).apply()
                result.success(null)
            }
            "saveLocale" -> {
                val locale = call.argument<String>("locale") ?: ""
                if (locale !in allowedLocales) {
                    result.error("invalidArgs", "Unsupported locale code.", null)
                    return
                }
                prefs.edit().putString(KEY_LOCALE, locale).apply()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        private const val CHANNEL_NAME = "app.snapara/preferences"
        private const val KEY_THEME_MODE = "theme_mode"
        private const val KEY_LOCALE = "locale"
        private val allowedThemeModes = setOf("system", "dark", "light")
        private val allowedLocales = setOf("", "en", "es", "th", "id", "vi", "pt_BR")
    }
}
