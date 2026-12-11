package com.example.snapara_app.storage

import android.app.KeyguardManager
import android.content.Context
import android.os.SystemClock
import android.provider.Settings
import android.system.Os
import android.system.OsConstants
import java.io.File
import java.security.MessageDigest
import java.util.UUID

internal class StorageFault(val code: String) : RuntimeException()

internal fun fail(code: String): Nothing = throw StorageFault(code)

internal fun sha256(bytes: ByteArray): ByteArray =
    MessageDigest.getInstance("SHA-256").digest(bytes)

internal fun ByteArray.hex(): String = joinToString("") { "%02x".format(it) }

internal fun newOpaqueId(): String = UUID.randomUUID().toString().replace("-", "")

internal val opaqueId = Regex("[0-9a-f]{32}")

internal fun syncDirectory(directory: File) {
    val fd = Os.open(directory.path, OsConstants.O_RDONLY, 0)
    try {
        if (!OsConstants.S_ISDIR(Os.fstat(fd).st_mode)) fail("recovery")
        Os.fsync(fd)
    } finally {
        Os.close(fd)
    }
}

internal fun checkedDirectory(dir: File): File {
    if (!dir.isDirectory && !dir.mkdir()) fail("recovery")
    return dir
}

internal object DevicePrivacyFacts {
    fun read(context: Context): Map<String, Any> {
        val keyguard = context.getSystemService(KeyguardManager::class.java)
        return mapOf(
            "credentialConfigured" to (keyguard?.isDeviceSecure == true),
            "deviceLocked" to (keyguard?.isDeviceLocked != false),
            "bootSession" to Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, -1),
            "elapsedMs" to SystemClock.elapsedRealtime(),
            "wallMs" to System.currentTimeMillis(),
        )
    }
}
