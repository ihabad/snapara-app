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
                val dailyCheckInEnabled = prefs.getBoolean(KEY_DAILY_CHECK_IN_ENABLED, true)
                val dailyCheckInHour = prefs.getInt(KEY_DAILY_CHECK_IN_HOUR, 8).coerceIn(0, 23)
                val dailyCheckInMinute = prefs.getInt(KEY_DAILY_CHECK_IN_MINUTE, 0).coerceIn(0, 59)
                val weeklyProgressEnabled = prefs.getBoolean(KEY_WEEKLY_PROGRESS_ENABLED, true)
                val milestoneAlertsEnabled = prefs.getBoolean(KEY_MILESTONE_ALERTS_ENABLED, true)
                val securityNotificationsEnabled = prefs.getBoolean(KEY_SECURITY_NOTIFICATIONS_ENABLED, true)
                val lockVaultOnAppOpen = prefs.getBoolean(KEY_LOCK_VAULT_ON_OPEN, false)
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
                        "dailyCheckInEnabled" to dailyCheckInEnabled,
                        "dailyCheckInHour" to dailyCheckInHour,
                        "dailyCheckInMinute" to dailyCheckInMinute,
                        "weeklyProgressEnabled" to weeklyProgressEnabled,
                        "milestoneAlertsEnabled" to milestoneAlertsEnabled,
                        "securityNotificationsEnabled" to securityNotificationsEnabled,
                        "lockVaultOnAppOpen" to lockVaultOnAppOpen,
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
            "saveLockVaultOnAppOpen" -> {
                val enabled = call.argument<Boolean>("enabled")
                if (enabled == null) {
                    result.error("invalidArgs", "Boolean value required.", null)
                    return
                }
                prefs.edit().putBoolean(KEY_LOCK_VAULT_ON_OPEN, enabled).apply()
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
            "saveDailyCheckInReminder" -> {
                val enabled = call.argument<Boolean>("enabled")
                val hour = call.argument<Number>("hour")?.toInt()
                val minute = call.argument<Number>("minute")?.toInt()
                if (enabled == null || hour == null || hour !in 0..23 || minute == null || minute !in 0..59) {
                    result.error("invalidArgs", "Valid daily check-in reminder arguments required.", null)
                    return
                }
                prefs.edit()
                    .putBoolean(KEY_DAILY_CHECK_IN_ENABLED, enabled)
                    .putInt(KEY_DAILY_CHECK_IN_HOUR, hour)
                    .putInt(KEY_DAILY_CHECK_IN_MINUTE, minute)
                    .apply()
                result.success(null)
            }
            "saveNotificationSettings" -> {
                val dailyEnabled = call.argument<Boolean>("dailyCheckInEnabled")
                val dailyHour = call.argument<Number>("dailyCheckInHour")?.toInt()
                val dailyMinute = call.argument<Number>("dailyCheckInMinute")?.toInt()
                val backupEnabled = call.argument<Boolean>("backupReminderEnabled")
                val weeklyEnabled = call.argument<Boolean>("weeklyProgressEnabled")
                val milestoneEnabled = call.argument<Boolean>("milestoneAlertsEnabled")
                val securityEnabled = call.argument<Boolean>("securityNotificationsEnabled")
                if (dailyEnabled == null || dailyHour == null || dailyHour !in 0..23 ||
                    dailyMinute == null || dailyMinute !in 0..59 ||
                    backupEnabled == null || weeklyEnabled == null ||
                    milestoneEnabled == null || securityEnabled == null
                ) {
                    result.error("invalidArgs", "Valid notification settings required.", null)
                    return
                }
                prefs.edit()
                    .putBoolean(KEY_DAILY_CHECK_IN_ENABLED, dailyEnabled)
                    .putInt(KEY_DAILY_CHECK_IN_HOUR, dailyHour)
                    .putInt(KEY_DAILY_CHECK_IN_MINUTE, dailyMinute)
                    .putBoolean(KEY_BACKUP_REMINDER, backupEnabled)
                    .putBoolean(KEY_WEEKLY_PROGRESS_ENABLED, weeklyEnabled)
                    .putBoolean(KEY_MILESTONE_ALERTS_ENABLED, milestoneEnabled)
                    .putBoolean(KEY_SECURITY_NOTIFICATIONS_ENABLED, securityEnabled)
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
        private const val KEY_DAILY_CHECK_IN_ENABLED = "daily_check_in_enabled"
        private const val KEY_DAILY_CHECK_IN_HOUR = "daily_check_in_hour"
        private const val KEY_DAILY_CHECK_IN_MINUTE = "daily_check_in_minute"
        private const val KEY_WEEKLY_PROGRESS_ENABLED = "weekly_progress_enabled"
        private const val KEY_MILESTONE_ALERTS_ENABLED = "milestone_alerts_enabled"
        private const val KEY_SECURITY_NOTIFICATIONS_ENABLED = "security_notifications_enabled"
        private const val KEY_LOCK_VAULT_ON_OPEN = "lock_vault_on_open"
        private val allowedThemeModes = setOf("system", "dark", "light")
        private val allowedLocales = setOf("", "en", "es", "th", "id", "vi", "pt_BR")
        private val allowedWeightUnits = setOf("kg", "lb", "st_lb", "lb_oz")
        private val allowedLengthUnits = setOf("cm", "in", "ft_in")
        private val allowedFacePrivacyModes = setOf("none", "blur", "pixelate", "mask")

        fun isLockVaultOnAppOpen(context: Context): Boolean =
            context.applicationContext
                .getSharedPreferences("snapara_preferences", Context.MODE_PRIVATE)
                .getBoolean(KEY_LOCK_VAULT_ON_OPEN, false)
    }
}
