package com.example.snapara_app.storage

import android.system.Os
import android.system.OsConstants
import java.io.File
import java.security.MessageDigest

internal class StorageFault(val code: String) : RuntimeException()

internal fun fail(code: String): Nothing = throw StorageFault(code)

internal fun sha256(bytes: ByteArray): ByteArray =
    MessageDigest.getInstance("SHA-256").digest(bytes)

internal fun ByteArray.hex(): String = joinToString("") { "%02x".format(it) }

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
