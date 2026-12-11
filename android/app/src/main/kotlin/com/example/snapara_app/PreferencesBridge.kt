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
                val weightUnit = prefs.getString(KEY_WEIGHT_UNIT, "kg") ?: "kg"
                val lengthUnit = prefs.getString(KEY_LENGTH_UNIT, "cm") ?: "cm"
                val hideWeight = prefs.getBoolean(KEY_HIDE_WEIGHT, false)
                result.success(
                    mapOf(
                        "themeMode" to if (themeMode in allowedThemeModes) themeMode else "system",
                        "locale" to if (locale in allowedLocales) locale else "",
                        "weightUnit" to if (weightUnit in allowedWeightUnits) weightUnit else "kg",
                        "lengthUnit" to if (lengthUnit in allowedLengthUnits) lengthUnit else "cm",
                        "hideWeightTracking" to hideWeight,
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
            "saveWeightUnit" -> {
                val unit = call.argument<String>("unit")
                if (unit == null || unit !in allowedWeightUnits) {
                    result.error("invalidArgs", "Unsupported weight unit.", null)
                    return
                }
                prefs.edit().putString(KEY_WEIGHT_UNIT, unit).apply()
                result.success(null)
            }
            "saveLengthUnit" -> {
                val unit = call.argument<String>("unit")
                if (unit == null || unit !in allowedLengthUnits) {
                    result.error("invalidArgs", "Unsupported length unit.", null)
                    return
                }
                prefs.edit().putString(KEY_LENGTH_UNIT, unit).apply()
                result.success(null)
            }
            "saveHideWeightTracking" -> {
                val hidden = call.argument<Boolean>("hidden")
                if (hidden == null) {
                    result.error("invalidArgs", "Boolean value required.", null)
                    return
                }
                prefs.edit().putBoolean(KEY_HIDE_WEIGHT, hidden).apply()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        private const val CHANNEL_NAME = "app.snapara/preferences"
        private const val KEY_THEME_MODE = "theme_mode"
        private const val KEY_LOCALE = "locale"
        private const val KEY_WEIGHT_UNIT = "weight_unit"
        private const val KEY_LENGTH_UNIT = "length_unit"
        private const val KEY_HIDE_WEIGHT = "hide_weight_tracking"
        private val allowedThemeModes = setOf("system", "dark", "light")
        private val allowedLocales = setOf("", "en", "es", "th", "id", "vi", "pt_BR")
        private val allowedWeightUnits = setOf("kg", "lb", "st_lb", "lb_oz")
        private val allowedLengthUnits = setOf("cm", "in", "ft_in")
    }
}
