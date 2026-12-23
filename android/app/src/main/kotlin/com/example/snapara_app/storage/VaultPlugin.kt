package com.example.snapara_app.storage

import android.app.Activity
import android.app.Application
import android.app.KeyguardManager
import android.content.Context
import android.database.sqlite.SQLiteException
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.WindowManager
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.Lifecycle
import com.example.snapara_app.PreferencesBridge
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference
import org.json.JSONException

internal class VaultPlugin(
    private val context: Context,
    private val activityProvider: () -> FragmentActivity?,
) : MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())
    private val owner = Any()
    private val host = VaultHost.shared(context.applicationContext)
    private var channel: MethodChannel? = null

    fun attach(messenger: BinaryMessenger) {
        host.registerActivityProvider(owner, activityProvider)
        channel?.setMethodCallHandler(null)
        val queue = messenger.makeBackgroundTaskQueue()
        channel = MethodChannel(messenger, CHANNEL_NAME, StandardMethodCodec.INSTANCE, queue).also {
            it.setMethodCallHandler(this)
        }
    }

    fun detach() {
        channel?.setMethodCallHandler(null)
        channel = null
        host.detachLater(owner)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "authenticateUser") {
            val account = call.argument<String>("account")
            val title = call.argument<String>("title")?.takeIf { it.isNotBlank() }
                ?: "Unlock Snapara private vault"
            val subtitle = call.argument<String>("subtitle")?.takeIf { it.isNotBlank() }
                ?: "Confirm device presence to open your encrypted records"
            if (account == null) {
                main.post { result.error("locked", null, null) }
                return
            }
            main.post { host.authenticateUser(owner, account, title, subtitle, result) }
            return
        }

        val epoch = host.foregroundToken()
        try {
            val value = host.call(owner, call, epoch)
            main.post { result.success(value) }
        } catch (fault: StorageFault) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} rejected: ${fault.code}")
            main.post { result.error(fault.code, null, null) }
        } catch (error: SQLiteException) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} SQLite error: ${error::class.java.simpleName}")
            main.post { result.error("recovery", null, null) }
        } catch (error: IOException) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} IO error: ${error::class.java.simpleName}")
            main.post { result.error("recovery", null, null) }
        } catch (error: JSONException) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} JSON error: ${error::class.java.simpleName}")
            main.post { result.error("invalidMedia", null, null) }
        } catch (error: IllegalArgumentException) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} argument error: ${error::class.java.simpleName}")
            main.post { result.error("invalidMedia", null, null) }
        } catch (error: ClassCastException) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} type error: ${error::class.java.simpleName}")
            main.post { result.error("invalidMedia", null, null) }
        } catch (error: SecurityException) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} security error: ${error::class.java.simpleName}")
            main.post { result.error("locked", null, null) }
        } catch (error: Exception) {
            android.util.Log.w("SnaparaVault", "Vault call ${call.method} unexpected error: ${error::class.java.simpleName}")
            main.post { result.error("unavailable", null, null) }
        }
    }

    companion object {
        const val CHANNEL_NAME = "app.snapara/private_vault"
    }
}

internal class VaultHost private constructor(
    private val context: Context,
) {
    private data class Session(
        val owner: Any,
        val lease: String,
        val epoch: Any,
        val identity: ProductionIdentity,
        val vault: PrivateVault,
    )

    private data class CompletedAuth(
        val owner: Any,
        val account: String,
        val completedAtElapsedMs: Long,
    )

    private data class VerifiedAuth(
        val owner: Any,
        val account: String,
        val epoch: Any,
    )

    private val root = File(context.noBackupFilesDir, "snapara-vault")
    private val grantsDir = File(root, "offline-grants")
    private val stagingRoot = File(root, "staging")
    private val foreground = AtomicReference<Any?>(null)
    private val lifecycleCleanup: ExecutorService = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val providers = mutableMapOf<Any, () -> FragmentActivity?>()

    private var boundAccount: String? = null
    private val accountRevocationListeners = java.util.concurrent.CopyOnWriteArrayList<(String?) -> Unit>()
    private var active: Session? = null
    private var completedAuth: CompletedAuth? = null
    private var verifiedForEpoch: VerifiedAuth? = null
    private var biometricActive = false
    private var registered = false
    private var secureScreenRequired = false
    private var coldStartSwept = false
    private var renderCancelFlag: AtomicBoolean? = null

    @Synchronized
    fun boundAccount(): String? = boundAccount

    fun addAccountRevocationListener(listener: (String?) -> Unit) {
        accountRevocationListeners.addIfAbsent(listener)
    }

    fun removeAccountRevocationListener(listener: (String?) -> Unit) {
        accountRevocationListeners.remove(listener)
    }

    private fun notifyAccountRevoked(account: String?) {
        for (listener in accountRevocationListeners) {
            runCatching { listener(account) }
        }
    }

    companion object {
        @Volatile
        private var instance: VaultHost? = null

        fun shared(context: Context): VaultHost {
            instance?.let { return it }
            return synchronized(this) {
                instance ?: VaultHost(context.applicationContext).also { host ->
                    host.registerCallbacks(context.applicationContext)
                    host.scheduleColdStartCleanup()
                    instance = host
                }
            }
        }
    }

    private fun scheduleColdStartCleanup() {
        lifecycleCleanup.execute {
            synchronized(this) {
                if (coldStartSwept) return@execute
                coldStartSwept = true
                if (root.isDirectory) {
                    root.listFiles()?.forEach { child ->
                        // Sweep interrupted restore staging only; preserve *.prev-* rollback dirs.
                        if (child.name.startsWith("restore-")) {
                            child.deleteRecursively()
                        }
                    }
                }
                if (stagingRoot.isDirectory) {
                    stagingRoot.listFiles()?.forEach { child ->
                        child.deleteRecursively()
                    }
                }
                StudioExportEngine.clearAllExports(context)
            }
        }
    }

    private fun registerCallbacks(appContext: Context) {
        if (registered) return
        val app = appContext as? Application ?: return
        registered = true
        app.registerActivityLifecycleCallbacks(object : Application.ActivityLifecycleCallbacks {
            override fun onActivityResumed(activity: Activity) {
                if (activity is FragmentActivity) resume(activity)
            }

            override fun onActivityPaused(activity: Activity) {
                if (activity is FragmentActivity) pause(activity)
            }

            override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
            override fun onActivityStarted(activity: Activity) {}
            override fun onActivityStopped(activity: Activity) {
                if (activity is FragmentActivity && !biometricActive) {
                    clearPresenceTokens()
                }
            }

            override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
            override fun onActivityDestroyed(activity: Activity) {}
        })
    }

    @Synchronized
    fun registerActivityProvider(owner: Any, provider: () -> FragmentActivity?) {
        providers[owner] = provider
        val act = provider()
        if (act != null && !act.isFinishing && !act.isDestroyed && foreground.get() == null) {
            if (act.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED) ||
                act.hasWindowFocus()
            ) {
                foreground.set(Any())
            }
        }
    }

    fun foregroundToken(): Any? = foreground.get()
    fun isCurrent(epoch: Any?): Boolean = epoch != null && foreground.get() === epoch

    @Synchronized
    private fun resume(activity: FragmentActivity) {
        val nextEpoch = Any()
        foreground.set(nextEpoch)
        val recent = completedAuth
        if (recent != null && SystemClock.elapsedRealtime() - recent.completedAtElapsedMs <= 15_000L) {
            verifiedForEpoch = VerifiedAuth(recent.owner, recent.account, nextEpoch)
        } else {
            verifiedForEpoch = null
        }
        completedAuth = null
        biometricActive = false
        updateSecureWindowFlag(activity, secureScreenRequired || active != null)
    }

    @Synchronized
    private fun pause(activity: FragmentActivity) {
        foreground.set(null)
        verifiedForEpoch = null
        cleanup { closeStale() }
    }

    @Synchronized
    private fun clearPresenceTokens() {
        completedAuth = null
        verifiedForEpoch = null
    }

    fun detachLater(owner: Any) {
        val noProvidersLeft: Boolean
        synchronized(this) {
            providers.remove(owner)
            noProvidersLeft = providers.isEmpty()
            if (verifiedForEpoch?.owner === owner) verifiedForEpoch = null
            if (completedAuth?.owner === owner) completedAuth = null
        }
        cleanup {
            closeOwned(owner)
            if (noProvidersLeft) {
                VaultDocumentUris.clear()
                StudioExportEngine.clearAllExports(context)
                synchronized(this) { boundAccount = null }
                notifyAccountRevoked(null)
            }
        }
    }

    private fun cleanup(closeSession: () -> Unit) {
        lifecycleCleanup.execute {
            try {
                synchronized(this) { closeSession() }
            } catch (_: SQLiteException) {
                android.util.Log.w("SnaparaVault", "Vault catalog handle close failed after revocation")
            } catch (_: IOException) {
                android.util.Log.w("SnaparaVault", "Vault handle close failed after revocation")
            }
        }
    }

    private fun updateSecureWindowFlag(activity: Activity?, secure: Boolean) {
        if (activity == null || activity.isFinishing || activity.isDestroyed) return
        main.post {
            if (activity.isFinishing || activity.isDestroyed) return@post
            runCatching {
                if (secure) {
                    activity.window?.setFlags(
                        WindowManager.LayoutParams.FLAG_SECURE,
                        WindowManager.LayoutParams.FLAG_SECURE,
                    )
                } else {
                    activity.window?.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
            }
        }
    }

    private fun closeStale() {
        active?.let { if (!isCurrent(it.epoch)) close() }
    }

    private fun closeOwned(owner: Any) {
        if (active?.owner === owner) close()
    }

    private fun close() {
        val prior = active
        active = null
        renderCancelFlag?.set(true)
        if (!secureScreenRequired) {
            prior?.let { updateSecureWindowFlag(providers[it.owner]?.invoke(), false) }
        }
        runCatching { prior?.vault?.close() }
    }

    fun authenticateUser(
        owner: Any,
        account: String,
        title: String,
        subtitle: String,
        result: MethodChannel.Result,
    ) {
        val identity = try {
            ProductionIdentity(account)
        } catch (fault: StorageFault) {
            result.error(fault.code, null, null)
            return
        }
        val activity = synchronized(this) { providers[owner]?.invoke() }
        if (activity == null || activity.isFinishing || activity.isDestroyed) {
            result.error("unavailable", null, null)
            return
        }

        val keyguard = context.getSystemService(KeyguardManager::class.java)
        if (keyguard?.isDeviceSecure != true) {
            result.error("credentialRequired", null, null)
            return
        }
        val allowedAuthenticators = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val biometricManager = BiometricManager.from(activity)
            val candidates = intArrayOf(
                BiometricManager.Authenticators.BIOMETRIC_STRONG or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                BiometricManager.Authenticators.BIOMETRIC_WEAK or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                BiometricManager.Authenticators.DEVICE_CREDENTIAL,
            )
            val resolved = candidates.firstOrNull { authenticators ->
                biometricManager.canAuthenticate(authenticators) == BiometricManager.BIOMETRIC_SUCCESS
            }
            if (resolved == null) {
                result.error("credentialRequired", null, null)
                return
            }
            resolved
        } else {
            0
        }

        var replied = false
        fun finishOnce(action: () -> Unit) {
            if (replied) return
            replied = true
            synchronized(this) { biometricActive = false }
            action()
        }

        synchronized(this) { biometricActive = true }
        val executor = ContextCompat.getMainExecutor(activity)
        val prompt = BiometricPrompt(
            activity,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult) {
                    synchronized(this@VaultHost) {
                        val currentEpoch = foreground.get()
                        if (currentEpoch != null) {
                            verifiedForEpoch = VerifiedAuth(owner, identity.account, currentEpoch)
                            completedAuth = null
                        } else {
                            completedAuth = CompletedAuth(
                                owner,
                                identity.account,
                                SystemClock.elapsedRealtime(),
                            )
                        }
                    }
                    finishOnce { result.success(true) }
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    synchronized(this@VaultHost) {
                        completedAuth = null
                        verifiedForEpoch = null
                    }
                    val canceled = errorCode == BiometricPrompt.ERROR_USER_CANCELED ||
                        errorCode == BiometricPrompt.ERROR_NEGATIVE_BUTTON ||
                        errorCode == BiometricPrompt.ERROR_CANCELED
                    finishOnce {
                        if (canceled) result.success(false) else result.error("locked", null, null)
                    }
                }

                override fun onAuthenticationFailed() {
                    // System prompt keeps waiting until user succeeds or cancels.
                }
            },
        )

        val builder = BiometricPrompt.PromptInfo.Builder()
            .setTitle(title)
            .setSubtitle(subtitle)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setAllowedAuthenticators(allowedAuthenticators)
        } else {
            @Suppress("DEPRECATION")
            builder.setDeviceCredentialAllowed(true)
        }
        try {
            prompt.authenticate(builder.build())
        } catch (_: Exception) {
            synchronized(this) { biometricActive = false }
            finishOnce { result.error("unavailable", null, null) }
        }
    }

    @Synchronized
    fun call(owner: Any, call: MethodCall, epoch: Any?): Any? {
        fun <T> arg(name: String): T = call.argument<T>(name) ?: fail("locked")

        when (call.method) {
            "close" -> {
                closeOwned(owner)
                verifiedForEpoch = null
                completedAuth = null
                return null
            }
            "clearOfflineGrant" -> {
                val account = arg<String>("account")
                val identity = ProductionIdentity(account)
                VaultDocumentUris.clearForAccount(identity.account)
                StudioExportEngine.clearAccountExports(context, identity.account)
                PartitionKeys.clearOfflineGrant(grantsDir, identity.partition)
                if (active?.identity == identity) close()
                if (boundAccount == identity.account) {
                    boundAccount = null
                    notifyAccountRevoked(identity.account)
                }
                verifiedForEpoch = null
                completedAuth = null
                return null
            }
            "clearAllOfflineGrants" -> {
                VaultDocumentUris.clear()
                StudioExportEngine.clearAllExports(context)
                PartitionKeys.clearAllOfflineGrants(grantsDir)
                close()
                boundAccount = null
                notifyAccountRevoked(null)
                verifiedForEpoch = null
                completedAuth = null
                return null
            }
            "setSecureWindow" -> {
                val secure = call.argument<Boolean>("secure") == true
                secureScreenRequired = secure
                val activity = providers.values.firstNotNullOfOrNull { it() }
                updateSecureWindowFlag(activity, secure || active != null)
                return null
            }
            "readDevicePrivacyFacts" -> {
                val facts = DevicePrivacyFacts.read(context).toMutableMap()
                val canAuth = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    BiometricManager.from(context).canAuthenticate(
                        BiometricManager.Authenticators.BIOMETRIC_STRONG or
                            BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                    ) == BiometricManager.BIOMETRIC_SUCCESS
                } else {
                    facts["credentialConfigured"] == true
                }
                facts["biometricOrCredentialAvailable"] = canAuth
                return facts
            }
        }

        closeStale()
        if (epoch == null || !isCurrent(epoch)) fail("locked")

        return when (call.method) {
            "saveOfflineGrant" -> {
                val identity = ProductionIdentity(arg("account"))
                val bootSession = arg<Number>("bootSession").toInt()
                val elapsedMs = arg<Number>("elapsedMs").toLong()
                val wallMs = arg<Number>("wallMs").toLong()
                val payload = "${identity.account}\n$bootSession\n$elapsedMs\n$wallMs"
                PartitionKeys.sealOfflineGrant(grantsDir, identity.partition, payload)
                null
            }
            "readOfflineGrant" -> {
                val identity = ProductionIdentity(arg("account"))
                val payload = PartitionKeys.verifyOfflineGrant(grantsDir, identity.partition)
                    ?: return null
                val lines = payload.split('\n')
                if (lines.size != 4 || lines[0] != identity.account) return null
                val bootSession = lines[1].toIntOrNull() ?: return null
                val elapsedMs = lines[2].toLongOrNull() ?: return null
                val wallMs = lines[3].toLongOrNull() ?: return null
                mapOf(
                    "bootSession" to bootSession,
                    "elapsedMs" to elapsedMs,
                    "wallMs" to wallMs,
                )
            }
            "open" -> {
                val identity = ProductionIdentity(arg("account"))
                if (PreferencesBridge.isLockVaultOnAppOpen(context)) {
                    val verified = verifiedForEpoch
                    if (verified == null || verified.owner !== owner ||
                        verified.account != identity.account || verified.epoch !== epoch
                    ) {
                        fail("locked")
                    }
                }
                close()
                if (boundAccount != null && boundAccount != identity.account) {
                    VaultDocumentUris.clear()
                    StudioExportEngine.clearAllExports(context)
                    notifyAccountRevoked(boundAccount)
                }
                boundAccount = identity.account
                if (!root.isDirectory && !root.mkdirs()) fail("recovery")
                val lease = newOpaqueId()
                val vault = PrivateVault.open(root, identity)
                active = Session(owner, lease, epoch, identity, vault)
                secureScreenRequired = true
                updateSecureWindowFlag(providers[owner]?.invoke(), true)
                lease
            }
            "isSessionOpen" -> {
                val session = active
                session != null &&
                    session.owner === owner &&
                    call.argument<String>("lease") == session.lease
            }
            else -> {
                val session = active ?: fail("locked")
                if (session.owner !== owner || call.argument<String>("lease") != session.lease) {
                    fail("locked")
                }
                try {
                    when (call.method) {
                        "loadWorkspaceOverview" -> session.vault.workspaceOverview().response()
                        "listJourneys" -> session.vault.listJourneys(call.argument<Boolean>("includeArchived") != false)
                        "createJourney" -> session.vault.createJourney(
                            title = arg("title"),
                            goalType = arg("goalType"),
                            startedAt = arg<Number>("startedAt").toLong(),
                            durationDays = call.argument<Number>("durationDays")?.toInt(),
                            enforceSingleActive = call.argument<Boolean>("enforceSingleActive") != false,
                        )
                        "updateJourney" -> session.vault.updateJourney(
                            id = arg("id"),
                            title = arg("title"),
                            goalType = arg("goalType"),
                            durationDays = call.argument<Number>("durationDays")?.toInt(),
                        )
                        "setJourneyArchived" -> session.vault.setJourneyArchived(
                            id = arg("id"),
                            archived = arg("archived"),
                            enforceSingleActive = call.argument<Boolean>("enforceSingleActive") != false,
                        )
                        "loadTodaySummary" -> session.vault.loadTodaySummary(
                            journeyId = call.argument("journeyId"),
                            dayStartMs = arg<Number>("dayStartMs").toLong(),
                            dayEndMs = arg<Number>("dayEndMs").toLong(),
                        )
                        "listTimelineEvents" -> session.vault.listTimelineEvents(
                            journeyId = arg("journeyId"),
                            rangeStartMs = arg<Number>("rangeStartMs").toLong(),
                            rangeEndMs = arg<Number>("rangeEndMs").toLong(),
                            limit = call.argument<Number>("limit")?.toInt() ?: 100,
                            offset = call.argument<Number>("offset")?.toInt() ?: 0,
                        )
                        "listLifestyleDay" -> session.vault.listLifestyleDay(
                            journeyId = arg("journeyId"),
                            dayStartMs = arg<Number>("dayStartMs").toLong(),
                            dayEndMs = arg<Number>("dayEndMs").toLong(),
                        )
                        "listSleepRange" -> session.vault.listSleepRange(
                            journeyId = arg("journeyId"),
                            rangeStartMs = arg<Number>("rangeStartMs").toLong(),
                            rangeEndMs = arg<Number>("rangeEndMs").toLong(),
                        )
                        "upsertNutrition" -> session.vault.upsertNutrition(
                            id = call.argument("id"),
                            journeyId = arg("journeyId"),
                            loggedAt = arg<Number>("loggedAt").toLong(),
                            mealSlot = arg("mealSlot"),
                            calories = call.argument<Number>("calories")?.toInt(),
                            proteinTenthsG = call.argument<Number>("proteinTenthsG")?.toInt(),
                            note = call.argument("note"),
                        )
                        "deleteNutrition" -> {
                            session.vault.deleteNutrition(arg("id"))
                            null
                        }
                        "upsertSleep" -> session.vault.upsertSleep(
                            id = call.argument("id"),
                            journeyId = arg("journeyId"),
                            sleepDate = arg<Number>("sleepDate").toLong(),
                            durationMinutes = arg<Number>("durationMinutes").toInt(),
                            quality = arg<Number>("quality").toInt(),
                            note = call.argument("note"),
                        )
                        "deleteSleep" -> {
                            session.vault.deleteSleep(arg("id"))
                            null
                        }
                        "upsertActivity" -> session.vault.upsertActivity(
                            id = call.argument("id"),
                            journeyId = arg("journeyId"),
                            loggedAt = arg<Number>("loggedAt").toLong(),
                            activityType = arg("activityType"),
                            durationMinutes = arg<Number>("durationMinutes").toInt(),
                            calories = call.argument<Number>("calories")?.toInt(),
                            note = call.argument("note"),
                        )
                        "deleteActivity" -> {
                            session.vault.deleteActivity(arg("id"))
                            null
                        }
                        "createHabit" -> session.vault.createHabit(
                            journeyId = arg("journeyId"),
                            title = arg("title"),
                            targetPerDay = arg<Number>("targetPerDay").toInt(),
                        )
                        "archiveHabit" -> {
                            session.vault.archiveHabit(arg("id"))
                            null
                        }
                        "upsertHabitLog" -> {
                            session.vault.upsertHabitLog(
                                habitId = arg("habitId"),
                                loggedDate = arg<Number>("loggedDate").toLong(),
                                completedCount = arg<Number>("completedCount").toInt(),
                            )
                            null
                        }
                        "listWeightRecords" -> session.vault.listWeightRecords(
                            journeyId = arg("journeyId"),
                            fromMs = call.argument<Number>("fromMs")?.toLong(),
                            toMs = call.argument<Number>("toMs")?.toLong(),
                        )
                        "upsertWeightRecord" -> session.vault.upsertWeightRecord(
                            id = call.argument("id"),
                            journeyId = arg("journeyId"),
                            recordedAt = arg<Number>("recordedAt").toLong(),
                            weightGrams = arg<Number>("weightGrams").toInt(),
                            note = call.argument("note"),
                        )
                        "deleteWeightRecord" -> {
                            session.vault.deleteWeightRecord(arg("id"))
                            null
                        }
                        "listMeasurementRecords" -> session.vault.listMeasurementRecords(
                            journeyId = arg("journeyId"),
                            metric = call.argument("metric"),
                            fromMs = call.argument<Number>("fromMs")?.toLong(),
                            toMs = call.argument<Number>("toMs")?.toLong(),
                        )
                        "upsertMeasurementRecord" -> session.vault.upsertMeasurementRecord(
                            id = call.argument("id"),
                            journeyId = arg("journeyId"),
                            recordedAt = arg<Number>("recordedAt").toLong(),
                            metric = arg("metric"),
                            valueMillimeters = arg<Number>("valueMillimeters").toInt(),
                            note = call.argument("note"),
                        )
                        "deleteMeasurementRecord" -> {
                            session.vault.deleteMeasurementRecord(arg("id"))
                            null
                        }
                        "saveStagedCapture" -> {
                            val staged = resolveAuthorizedRegularFile(
                                rawPath = arg("path"),
                                allowedRoot = stagingRoot,
                                requiredNamePattern = opaqueId,
                            )
                            val result = session.vault.saveStagedCaptureFile(
                                stagedFile = staged,
                                journey = arg("journey"),
                                takenAt = arg<Number>("takenAt").toLong(),
                                pose = arg("pose"),
                                alignedScale = call.argument<Number>("alignScale")?.toDouble(),
                                alignedRadians = call.argument<Number>("alignRadians")?.toDouble(),
                                alignedDx = call.argument<Number>("alignDx")?.toDouble(),
                                alignedDy = call.argument<Number>("alignDy")?.toDouble(),
                            )
                            staged.delete()
                            result
                        }
                        "listCaptures" -> session.vault.listProductionCaptures(
                            journeyId = call.argument("journey"),
                            pose = call.argument("pose"),
                            offset = call.argument<Number>("offset")?.toInt() ?: 0,
                            limit = call.argument<Number>("limit")?.toInt() ?: 16,
                        )
                        "readArchiveThumbnail" -> session.vault.readArchiveThumbnail(arg("id"))
                        "moveToRecentlyDeleted" -> session.vault.moveToRecentlyDeleted(
                            mediaId = arg("id"),
                            removedAtMs = arg<Number>("removedAt").toLong(),
                        )
                        "listRecentlyDeleted" -> session.vault.listRecentlyDeleted(
                            journeyId = call.argument("journey"),
                            nowMs = arg<Number>("nowMs").toLong(),
                        )
                        "restoreFromRecentlyDeleted" -> {
                            session.vault.restoreFromRecentlyDeleted(
                                mediaId = arg("id"),
                                nowMs = arg<Number>("nowMs").toLong(),
                            )
                            null
                        }
                        "permanentlyDeletePhoto" -> {
                            session.vault.permanentlyDeletePhoto(arg("id"))
                            null
                        }
                        "purgeExpiredRecentlyDeleted" -> session.vault.purgeExpiredRecentlyDeleted(
                            nowMs = arg<Number>("nowMs").toLong(),
                        )
                        "saveOriginal" -> {
                            val bytes = arg<ByteArray>("bytes")
                            try { session.vault.save(bytes, null).response() } finally { bytes.fill(0) }
                        }
                        "saveOriginalFile" -> {
                            val authorizedSource = resolveAuthorizedRegularFile(
                                rawPath = arg("path"),
                                allowedRoot = stagingRoot,
                                requiredNamePattern = opaqueId,
                            )
                            session.vault.saveOriginalFile(authorizedSource).response()
                        }
                        "saveThumbnail" -> {
                            val bytes = arg<ByteArray>("bytes")
                            try { session.vault.save(bytes, arg("parent")).response() } finally { bytes.fill(0) }
                        }
                        "readMedia" -> session.vault.read(arg("id"))
                        "readOriginalToFile" -> {
                            val dest = resolveAuthorizedNewDestination(
                                rawPath = arg("destinationPath"),
                                allowedRoot = StudioExportEngine.shareExportsDir(context),
                            )
                            session.vault.readOriginalToFile(arg("id"), dest)
                            true
                        }
                        "listStudioProjects" -> session.vault.listStudioProjects(arg("journeyId"))
                        "upsertStudioProject" -> session.vault.upsertStudioProject(
                            id = call.argument("id"),
                            journeyId = arg("journeyId"),
                            kind = arg("kind"),
                            title = arg("title"),
                            configJson = arg("configJson"),
                            status = arg("status"),
                        )
                        "deleteStudioProject" -> {
                            session.vault.deleteStudioProject(arg("id"))
                            null
                        }
                        "readVaultProfileSettings" -> session.vault.readVaultProfileSettings()
                        "upsertVaultProfileSettings" -> session.vault.upsertVaultProfileSettings(
                            heightMillimeters = call.argument<Number>("heightMillimeters")?.toInt(),
                            showBmi = call.argument<Boolean>("showBmi") == true,
                            ageYears = call.argument<Number>("ageYears")?.toInt(),
                            updateAge = call.hasArgument("ageYears"),
                        )
                        "queryStudioRangeSummary" -> session.vault.queryStudioRangeSummary(
                            journeyId = arg("journeyId"),
                            startMs = arg<Number>("startMs").toLong(),
                            endMs = arg<Number>("endMs").toLong(),
                            pose = call.argument("pose"),
                            includeWeight = call.argument<Boolean>("includeWeight") != false,
                        )
                        "storageDiagnostics" -> session.vault.computeStorageDiagnostics(
                            vaultRoot = root,
                            shareExportsDir = StudioExportEngine.shareExportsDir(context),
                        )
                        "clearExportCache" -> {
                            StudioExportEngine.clearAllExports(context)
                            null
                        }
                        "deleteExportTicket" -> {
                            StudioExportEngine.deleteExportTicket(context, arg("ticket"), session.identity.account)
                            null
                        }
                        "cancelStudioRender" -> {
                            renderCancelFlag?.set(true)
                            null
                        }
                        "renderStudioMp4" -> {
                            @Suppress("UNCHECKED_CAST")
                            val frames = call.argument<List<Map<String, Any?>>>("frames") ?: fail("invalidMedia")
                            @Suppress("UNCHECKED_CAST")
                            val maskRect = (call.argument<List<Number>>("manualMaskRect"))?.map { it.toDouble() }
                            val flag = AtomicBoolean(false)
                            renderCancelFlag = flag
                            try {
                                StudioExportEngine.renderStudioMp4(
                                    context = context,
                                    vault = session.vault,
                                    account = session.identity.account,
                                    frameSpecs = frames,
                                    title = arg("title"),
                                    style = arg("style"),
                                    aspectRatio = arg("aspectRatio"),
                                    frameDurationMs = arg<Number>("frameDurationMs").toInt(),
                                    watermark = call.argument<Boolean>("watermark") != false,
                                    facePrivacyMode = call.argument<String>("facePrivacyMode") ?: "none",
                                    manualMaskRect = maskRect,
                                    cancelled = flag,
                                )
                            } finally {
                                if (renderCancelFlag === flag) renderCancelFlag = null
                            }
                        }
                        "generatePdfReport" -> {
                            @Suppress("UNCHECKED_CAST")
                            val lines = call.argument<List<String>>("detailLines") ?: emptyList()
                            val maskRect = call.argument<List<Number>>("manualMaskRect")?.map { it.toDouble() }
                            StudioExportEngine.generatePdfReport(
                                context = context,
                                vault = session.vault,
                                account = session.identity.account,
                                title = arg("title"),
                                rangeLabel = arg("rangeLabel"),
                                statsSummary = arg("statsSummary"),
                                disclaimer = arg("disclaimer"),
                                beforePhotoId = call.argument("beforePhotoId"),
                                afterPhotoId = call.argument("afterPhotoId"),
                                beforeCaption = call.argument<String>("beforeCaption") ?: "",
                                afterCaption = call.argument<String>("afterCaption") ?: "",
                                detailLines = lines,
                                watermark = call.argument<Boolean>("watermark") != false,
                                facePrivacyMode = call.argument<String>("facePrivacyMode") ?: "none",
                                manualMaskRect = maskRect,
                            )
                        }
                        "generateShareCard" -> {
                            val maskRect = call.argument<List<Number>>("manualMaskRect")?.map { it.toDouble() }
                            StudioExportEngine.generateShareCardPng(
                                context = context,
                                vault = session.vault,
                                account = session.identity.account,
                                title = arg("title"),
                                beforePhotoId = arg("beforePhotoId"),
                                afterPhotoId = arg("afterPhotoId"),
                                beforeLabel = call.argument<String>("beforeLabel") ?: "",
                                afterLabel = call.argument<String>("afterLabel") ?: "",
                                summaryLine = call.argument("summaryLine"),
                                watermark = call.argument<Boolean>("watermark") != false,
                                facePrivacyMode = call.argument<String>("facePrivacyMode") ?: "none",
                                manualMaskRect = maskRect,
                            )
                        }
                        "createEncryptedBackup" -> {
                            val uriToken = arg<String>("uriToken")
                            val uri = VaultDocumentUris.consumeOutput(
                                token = uriToken,
                                expectedAccount = session.identity.account,
                                expectedOperation = "backup_save",
                            ) ?: fail("missing")
                            session.vault.createEncryptedBackup(
                                context = context,
                                password = arg("password"),
                                enableRecoveryKey = call.argument<Boolean>("enableRecoveryKey") != false,
                                outputUri = uri,
                            )
                        }
                        "restoreEncryptedBackup" -> {
                            val uriToken = arg<String>("uriToken")
                            val targetIdentity = session.identity
                            val uri = VaultDocumentUris.consumeInput(
                                token = uriToken,
                                expectedAccount = targetIdentity.account,
                                expectedOperation = "backup_restore",
                            ) ?: fail("missing")
                            val secret = arg<String>("secret")
                            val usingRecoveryKey = call.argument<Boolean>("usingRecoveryKey") == true
                            val targetOwner = session.owner
                            val priorEpoch = session.epoch
                            close()
                            val restored = VaultBackupEngine.restoreEncryptedBackup(
                                context = context,
                                vaultRoot = root,
                                identity = targetIdentity,
                                inputUri = uri,
                                secret = secret,
                                usingRecoveryKey = usingRecoveryKey,
                            )
                            val newLease = newOpaqueId()
                            val reopened = PrivateVault.open(root, targetIdentity)
                            active = Session(targetOwner, newLease, priorEpoch, targetIdentity, reopened)
                            secureScreenRequired = true
                            updateSecureWindowFlag(providers[targetOwner]?.invoke(), true)
                            restored + ("lease" to newLease)
                        }
                        "exportOriginalPhotosZip" -> {
                            val uriToken = arg<String>("uriToken")
                            val uri = VaultDocumentUris.consumeOutput(
                                token = uriToken,
                                expectedAccount = session.identity.account,
                                expectedOperation = "zip_export",
                            ) ?: fail("missing")
                            session.vault.exportOriginalPhotosZip(
                                context = context,
                                journeyId = call.argument("journeyId"),
                                outputUri = uri,
                            )
                        }
                        "eraseLocalVault" -> {
                            val targetIdentity = session.identity
                            val partDir = File(root, targetIdentity.partition)
                            val slot = PartitionKeys.readKeySlot(partDir)
                            close()
                            StudioExportEngine.clearAccountExports(context, targetIdentity.account)
                            VaultDocumentUris.clearForAccount(targetIdentity.account)
                            partDir.deleteRecursively()
                            PartitionKeys.clearOfflineGrant(grantsDir, targetIdentity.partition)
                            PartitionKeys.deleteProductionKeys(targetIdentity.partition, slot)
                            if (boundAccount == targetIdentity.account) {
                                boundAccount = null
                                notifyAccountRevoked(targetIdentity.account)
                            }
                            verifiedForEpoch = null
                            completedAuth = null
                            null
                        }
                        else -> fail("unavailable")
                    }
                } catch (error: Exception) {
                    if (error !is StorageFault || error.code in setOf("integrity", "recovery")) close()
                    throw error
                }
            }
        }
    }
}
