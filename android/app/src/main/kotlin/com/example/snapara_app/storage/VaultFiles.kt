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

internal fun rejectSymlinkChain(file: File, root: File) {
    val canonicalRoot = root.canonicalFile
    var cur: File? = file.absoluteFile
    while (cur != null) {
        val st = runCatching { Os.lstat(cur.path) }.getOrNull()
        if (st != null && OsConstants.S_ISLNK(st.st_mode)) {
            fail("invalidMedia")
        }
        if (cur.canonicalFile == canonicalRoot) break
        cur = cur.parentFile
    }
}

internal fun resolveAuthorizedRegularFile(
    rawPath: String,
    allowedRoot: File,
    requiredNamePattern: Regex? = null,
): File {
    if (rawPath.isBlank() || rawPath.indexOf('\u0000') >= 0) fail("invalidMedia")
    val candidate = File(rawPath)
    val name = candidate.name
    if (name.isBlank() || name == "." || name == ".." || name.contains('/') || name.contains('\\')) {
        fail("invalidMedia")
    }
    if (requiredNamePattern != null && !requiredNamePattern.matches(name)) fail("invalidMedia")
    val rootCanonical = allowedRoot.canonicalFile
    val canonical = candidate.canonicalFile
    if (canonical.parentFile != rootCanonical) fail("invalidMedia")
    rejectSymlinkChain(candidate, rootCanonical)
    if (!canonical.isFile) fail("invalidMedia")
    return canonical
}

internal fun resolveAuthorizedNewDestination(
    rawPath: String,
    allowedRoot: File,
    requiredNamePattern: Regex? = null,
): File {
    if (rawPath.isBlank() || rawPath.indexOf('\u0000') >= 0) fail("invalidMedia")
    val candidate = File(rawPath)
    val name = candidate.name
    if (name.isBlank() || name == "." || name == ".." || name.contains('/') || name.contains('\\')) {
        fail("invalidMedia")
    }
    if (requiredNamePattern != null && !requiredNamePattern.matches(name)) fail("invalidMedia")
    val rootCanonical = checkedDirectory(allowedRoot).canonicalFile
    val canonicalParent = candidate.parentFile?.canonicalFile ?: fail("invalidMedia")
    if (canonicalParent != rootCanonical) fail("invalidMedia")
    rejectSymlinkChain(candidate, rootCanonical)
    val canonical = File(rootCanonical, name)
    if (canonical.exists()) fail("recovery")
    return canonical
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
