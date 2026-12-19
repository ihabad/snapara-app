package com.example.snapara_app

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal class PreferencesBridge(context: Context) : MethodChannel.MethodCallHandler {
    private val appContext = context.applicationContext
    private val prefs = appContext.getSharedPreferences(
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
                val progressPhotoReminderEnabled = prefs.getBoolean(KEY_PROGRESS_PHOTO_REMINDER, true)
                val dailyHabitReminderEnabled = prefs.getBoolean(KEY_DAILY_HABIT_REMINDER, true)
                val nutritionReminderEnabled = prefs.getBoolean(KEY_NUTRITION_REMINDER, false)
                val waterReminderEnabled = prefs.getBoolean(KEY_WATER_REMINDER, false)
                val weeklyProgressEnabled = prefs.getBoolean(KEY_WEEKLY_PROGRESS_ENABLED, true)
                val monthlyRecapReminderEnabled = prefs.getBoolean(KEY_MONTHLY_RECAP_REMINDER, true)
                val milestoneAlertsEnabled = prefs.getBoolean(KEY_MILESTONE_ALERTS_ENABLED, true)
                val securityNotificationsEnabled = prefs.getBoolean(KEY_SECURITY_NOTIFICATIONS_ENABLED, true)
                val lockVaultOnAppOpen = readLockVaultOnAppOpen(appContext, prefs)
                val mirrorExperienceMode = prefs.getString(KEY_MIRROR_EXPERIENCE_MODE, "live_preview") ?: "live_preview"
                val bodyProfileCompleted = prefs.getBoolean(KEY_BODY_PROFILE_COMPLETED, false)
                val cameraPrivacyAcknowledged = prefs.getBoolean(KEY_CAMERA_PRIVACY_ACKNOWLEDGED, false)
                val externalAiConsentGranted = prefs.getBoolean(KEY_EXTERNAL_AI_CONSENT, false)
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
                        "progressPhotoReminderEnabled" to progressPhotoReminderEnabled,
                        "dailyHabitReminderEnabled" to dailyHabitReminderEnabled,
                        "nutritionReminderEnabled" to nutritionReminderEnabled,
                        "waterReminderEnabled" to waterReminderEnabled,
                        "weeklyProgressEnabled" to weeklyProgressEnabled,
                        "monthlyRecapReminderEnabled" to monthlyRecapReminderEnabled,
                        "milestoneAlertsEnabled" to milestoneAlertsEnabled,
                        "securityNotificationsEnabled" to securityNotificationsEnabled,
                        "lockVaultOnAppOpen" to lockVaultOnAppOpen,
                        "mirrorExperienceMode" to if (mirrorExperienceMode in allowedExperienceModes) mirrorExperienceMode else "live_preview",
                        "bodyProfileCompleted" to bodyProfileCompleted,
                        "cameraPrivacyAcknowledged" to cameraPrivacyAcknowledged,
                        "externalAiConsentGranted" to externalAiConsentGranted,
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
                try {
                    writeLockVaultOnAppOpen(appContext, prefs, enabled)
                    result.success(null)
                } catch (_: Exception) {
                    result.error("unavailable", "Unable to seal vault lock preference.", null)
                }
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
                val progressPhotoEnabled = call.argument<Boolean>("progressPhotoReminderEnabled") ?: true
                val dailyHabitEnabled = call.argument<Boolean>("dailyHabitReminderEnabled") ?: true
                val nutritionEnabled = call.argument<Boolean>("nutritionReminderEnabled") ?: false
                val waterEnabled = call.argument<Boolean>("waterReminderEnabled") ?: false
                val monthlyRecapEnabled = call.argument<Boolean>("monthlyRecapReminderEnabled") ?: true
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
                    .putBoolean(KEY_PROGRESS_PHOTO_REMINDER, progressPhotoEnabled)
                    .putBoolean(KEY_DAILY_HABIT_REMINDER, dailyHabitEnabled)
                    .putBoolean(KEY_NUTRITION_REMINDER, nutritionEnabled)
                    .putBoolean(KEY_WATER_REMINDER, waterEnabled)
                    .putBoolean(KEY_MONTHLY_RECAP_REMINDER, monthlyRecapEnabled)
                    .apply()
                result.success(null)
            }
            "saveMirrorExperienceMode" -> {
                val mode = call.argument<String>("mode")
                if (mode == null || mode !in allowedExperienceModes) {
                    result.error("invalidArgs", "Unsupported mirror experience mode.", null)
                    return
                }
                prefs.edit().putString(KEY_MIRROR_EXPERIENCE_MODE, mode).apply()
                result.success(null)
            }
            "saveBodyProfileCompleted" -> {
                val completed = call.argument<Boolean>("completed")
                if (completed == null) {
                    result.error("invalidArgs", "Boolean value required.", null)
                    return
                }
                prefs.edit().putBoolean(KEY_BODY_PROFILE_COMPLETED, completed).apply()
                result.success(null)
            }
            "saveCameraConsent" -> {
                val ack = call.argument<Boolean>("privacyAcknowledged")
                val ai = call.argument<Boolean>("externalAiConsentGranted")
                if (ack == null || ai == null) {
                    result.error("invalidArgs", "Boolean consent values required.", null)
                    return
                }
                prefs.edit()
                    .putBoolean(KEY_CAMERA_PRIVACY_ACKNOWLEDGED, ack)
                    .putBoolean(KEY_EXTERNAL_AI_CONSENT, ai)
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
        private const val KEY_PROGRESS_PHOTO_REMINDER = "progress_photo_reminder_enabled"
        private const val KEY_DAILY_HABIT_REMINDER = "daily_habit_reminder_enabled"
        private const val KEY_NUTRITION_REMINDER = "nutrition_reminder_enabled"
        private const val KEY_WATER_REMINDER = "water_reminder_enabled"
        private const val KEY_MONTHLY_RECAP_REMINDER = "monthly_recap_reminder_enabled"
        private const val KEY_WEEKLY_PROGRESS_ENABLED = "weekly_progress_enabled"
        private const val KEY_MILESTONE_ALERTS_ENABLED = "milestone_alerts_enabled"
        private const val KEY_SECURITY_NOTIFICATIONS_ENABLED = "security_notifications_enabled"
        private const val KEY_LOCK_VAULT_ON_OPEN = "lock_vault_on_open"
        private const val KEY_MIRROR_EXPERIENCE_MODE = "mirror_experience_mode"
        private const val KEY_BODY_PROFILE_COMPLETED = "body_profile_completed"
        private const val KEY_CAMERA_PRIVACY_ACKNOWLEDGED = "camera_privacy_acknowledged"
        private const val KEY_EXTERNAL_AI_CONSENT = "external_ai_consent_granted"
        private const val SEALED_PREFS_ALIAS = "snapara.prefs.seal.v1"
        private const val SEALED_PREFS_VERSION: Byte = 1
        private const val SEALED_PREFS_IV_SIZE = 12
        private const val SEALED_PREFS_TAG_SIZE = 16
        private val allowedThemeModes = setOf("system", "dark", "light")
        private val allowedLocales = setOf(
            "",
            "en",
            "es",
            "pt",
            "pt_BR",
            "de",
            "zh",
            "vi",
            "id",
            "th",
            "hi",
            "fr",
        )
        private val allowedWeightUnits = setOf("kg", "lb", "st_lb", "lb_oz")
        private val allowedLengthUnits = setOf("cm", "in", "ft_in")
        private val allowedFacePrivacyModes = setOf("none", "blur", "pixelate", "mask")
        private val allowedExperienceModes = setOf("avatar", "live_preview")

        private val lockPrefMutex = Any()

        private fun sealedSecurityFile(context: Context): File {
            val vaultDir = File(context.applicationContext.noBackupFilesDir, "snapara-vault")
            if (!vaultDir.isDirectory) vaultDir.mkdirs()
            return File(vaultDir, "security-prefs.sealed")
        }

        private fun sealAad(context: Context): ByteArray =
            "snapara-security-prefs-v1:${context.applicationContext.packageName}".toByteArray(Charsets.UTF_8)

        private fun readLockVaultOnAppOpen(
            context: Context,
            prefs: android.content.SharedPreferences,
        ): Boolean = synchronized(lockPrefMutex) {
            val file = sealedSecurityFile(context)
            if (!file.isFile) {
                val legacyConfigured = prefs.contains(KEY_LOCK_VAULT_ON_OPEN)
                val legacyValue = if (legacyConfigured) prefs.getBoolean(KEY_LOCK_VAULT_ON_OPEN, false) else false
                if (legacyConfigured) {
                    runCatching {
                        writeSealedLockFlag(context, legacyValue)
                        prefs.edit().remove(KEY_LOCK_VAULT_ON_OPEN).apply()
                    }
                }
                return legacyValue
            }
            // Tampered, truncated, or Keystore-invalidated sealed file fails safe (true = require unlock)
            // rather than silently dropping lock protection.
            return runCatching {
                val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                val key = store.getKey(SEALED_PREFS_ALIAS, null) as? SecretKey ?: return@runCatching true
                val expectedLen = 1 + SEALED_PREFS_IV_SIZE + 1 + SEALED_PREFS_TAG_SIZE
                val bytes = AtomicFile(file).readFully()
                if (bytes.size != expectedLen || bytes[0] != SEALED_PREFS_VERSION) {
                    return@runCatching true
                }
                val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                cipher.init(
                    Cipher.DECRYPT_MODE,
                    key,
                    GCMParameterSpec(128, bytes, 1, SEALED_PREFS_IV_SIZE),
                )
                cipher.updateAAD(sealAad(context))
                val plain = cipher.doFinal(bytes, 1 + SEALED_PREFS_IV_SIZE, 1 + SEALED_PREFS_TAG_SIZE)
                if (plain.size != 1) return@runCatching true
                plain[0].toInt() == 1
            }.getOrDefault(true)
        }

        private fun writeSealedLockFlag(context: Context, enabled: Boolean) {
            val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            val key = (store.getKey(SEALED_PREFS_ALIAS, null) as? SecretKey) ?: run {
                val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
                generator.init(
                    KeyGenParameterSpec.Builder(
                        SEALED_PREFS_ALIAS,
                        KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
                    ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                        .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                        .setRandomizedEncryptionRequired(true)
                        .setKeySize(256)
                        .build(),
                )
                generator.generateKey()
            }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, key)
            if (cipher.iv.size != SEALED_PREFS_IV_SIZE) error("Invalid IV size")
            cipher.updateAAD(sealAad(context))
            val encrypted = cipher.doFinal(byteArrayOf(if (enabled) 1 else 0))
            val atomic = AtomicFile(sealedSecurityFile(context))
            val stream = atomic.startWrite()
            try {
                stream.write(SEALED_PREFS_VERSION.toInt())
                stream.write(cipher.iv)
                stream.write(encrypted)
                stream.fd.sync()
                atomic.finishWrite(stream)
            } catch (error: Exception) {
                atomic.failWrite(stream)
                throw error
            }
        }

        private fun writeLockVaultOnAppOpen(
            context: Context,
            prefs: android.content.SharedPreferences,
            enabled: Boolean,
        ) = synchronized(lockPrefMutex) {
            writeSealedLockFlag(context, enabled)
            prefs.edit().remove(KEY_LOCK_VAULT_ON_OPEN).apply()
        }

        fun isLockVaultOnAppOpen(context: Context): Boolean {
            val app = context.applicationContext
            val prefs = app.getSharedPreferences("snapara_preferences", Context.MODE_PRIVATE)
            return readLockVaultOnAppOpen(app, prefs)
        }
    }
}
