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
                val lastBackupAtMs = if (prefs.contains(KEY_LAST_BACKUP_MS)) {
                    prefs.getLong(KEY_LAST_BACKUP_MS, 0L)
                } else {
                    null
                }
                val backupReminderEnabled = prefs.getBoolean(KEY_BACKUP_REMINDER, true)
                val facePrivacy = prefs.getString(KEY_FACE_PRIVACY, "none") ?: "none"
                val hideIdentityOnExport = prefs.getBoolean(KEY_HIDE_IDENTITY_EXPORT, false)
                val hideDatesOnExport = prefs.getBoolean(KEY_HIDE_DATES_EXPORT, false)
                result.success(
                    mapOf(
                        "themeMode" to if (themeMode in allowedThemeModes) themeMode else "system",
                        "locale" to if (locale in allowedLocales) locale else "",
                        "weightUnit" to if (weightUnit in allowedWeightUnits) weightUnit else "kg",
                        "lengthUnit" to if (lengthUnit in allowedLengthUnits) lengthUnit else "cm",
                        "hideWeightTracking" to hideWeight,
                        "lastBackupAtMs" to lastBackupAtMs,
                        "backupReminderEnabled" to backupReminderEnabled,
                        "facePrivacyMode" to if (facePrivacy in allowedFacePrivacyModes) facePrivacy else "none",
                        "hideIdentityOnExport" to hideIdentityOnExport,
                        "hideDatesOnExport" to hideDatesOnExport,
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
            "saveLastBackupAtMs" -> {
                val ms = call.argument<Number>("timestampMs")?.toLong()
                if (ms == null) {
                    prefs.edit().remove(KEY_LAST_BACKUP_MS).apply()
                } else {
                    prefs.edit().putLong(KEY_LAST_BACKUP_MS, ms).apply()
                }
                result.success(null)
            }
            "saveBackupReminderEnabled" -> {
                val enabled = call.argument<Boolean>("enabled")
                if (enabled == null) {
                    result.error("invalidArgs", "Boolean value required.", null)
                    return
                }
                prefs.edit().putBoolean(KEY_BACKUP_REMINDER, enabled).apply()
                result.success(null)
            }
            "saveExportPrivacyDefaults" -> {
                val face = call.argument<String>("facePrivacyMode") ?: "none"
                if (face !in allowedFacePrivacyModes) {
                    result.error("invalidArgs", "Unsupported face privacy mode.", null)
                    return
                }
                val hideIdentity = call.argument<Boolean>("hideIdentityOnExport") ?: false
                val hideDates = call.argument<Boolean>("hideDatesOnExport") ?: false
                prefs.edit()
                    .putString(KEY_FACE_PRIVACY, face)
                    .putBoolean(KEY_HIDE_IDENTITY_EXPORT, hideIdentity)
                    .putBoolean(KEY_HIDE_DATES_EXPORT, hideDates)
                    .apply()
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
        private const val KEY_LAST_BACKUP_MS = "last_backup_at_ms"
        private const val KEY_BACKUP_REMINDER = "backup_reminder_enabled"
        private const val KEY_FACE_PRIVACY = "face_privacy_mode"
        private const val KEY_HIDE_IDENTITY_EXPORT = "hide_identity_on_export"
        private const val KEY_HIDE_DATES_EXPORT = "hide_dates_on_export"
        private val allowedThemeModes = setOf("system", "dark", "light")
        private val allowedLocales = setOf("", "en", "es", "th", "id", "vi", "pt_BR")
        private val allowedWeightUnits = setOf("kg", "lb", "st_lb", "lb_oz")
        private val allowedLengthUnits = setOf("cm", "in", "ft_in")
        private val allowedFacePrivacyModes = setOf("none", "blur", "pixelate", "mask")
    }
}
