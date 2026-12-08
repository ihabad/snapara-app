package com.example.snapara_app.storage

import com.sun.jna.Library
import com.sun.jna.Memory
import com.sun.jna.Native
import com.sun.jna.NativeLong
import com.sun.jna.Pointer
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.security.MessageDigest

// Narrow binding to the upstream libsodium secretstream C API.
internal interface SodiumStream : Library {
    fun sodium_init(): Int
    fun crypto_secretstream_xchacha20poly1305_statebytes(): NativeLong
    fun crypto_secretstream_xchacha20poly1305_init_push(state: Pointer, header: ByteArray, key: ByteArray): Int
    fun crypto_secretstream_xchacha20poly1305_init_pull(state: Pointer, header: ByteArray, key: ByteArray): Int
    fun crypto_secretstream_xchacha20poly1305_push(
        state: Pointer, encrypted: ByteArray, encryptedLength: Pointer?,
        clear: ByteArray, clearLength: Long, associated: ByteArray, associatedLength: Long, tag: Byte,
    ): Int
    fun crypto_secretstream_xchacha20poly1305_pull(
        state: Pointer, clear: ByteArray, clearLength: Pointer?, tag: ByteArray,
        encrypted: ByteArray, encryptedLength: Long, associated: ByteArray, associatedLength: Long,
    ): Int
}

internal object EncryptedMedia {
    const val originalLimit = 2 * 1024 * 1024
    const val thumbnailLimit = 128 * 1024
    private const val chunkSize = 65536
    private const val overhead = 17
    private const val finalTag: Byte = 3
    private const val version = 1

    private val sodium: SodiumStream by lazy {
        Native.load("sodium", SodiumStream::class.java).also {
            if (it.sodium_init() < 0) fail("unavailable")
        }
    }

    private fun <T> withState(action: (Memory) -> T): T {
        val size = sodium.crypto_secretstream_xchacha20poly1305_statebytes().toLong()
        if (size !in 1L..4096L) fail("unavailable")
        return Memory(size).use { state ->
            try { action(state) } finally { state.clear() }
        }
    }

    fun write(file: File, bytes: ByteArray, key: ByteArray, aad: ByteArray) = withState { state ->
        val header = ByteArray(24)
        if (sodium.crypto_secretstream_xchacha20poly1305_init_push(state, header, key) != 0) fail("integrity")
        if (!file.createNewFile()) fail("recovery")
        FileOutputStream(file).use { fileOut ->
            val out = DataOutputStream(BufferedOutputStream(fileOut))
            out.writeInt(version)
            out.write(header)
            val clear = ByteArray(chunkSize)
            try {
                var offset = 0
                while (offset < bytes.size) {
                    val size = minOf(chunkSize, bytes.size - offset)
                    bytes.copyInto(clear, 0, offset, offset + size)
                    val encrypted = ByteArray(size + overhead)
                    val tag = if (offset + size == bytes.size) finalTag else 0.toByte()
                    val status = sodium.crypto_secretstream_xchacha20poly1305_push(
                        state, encrypted, null, clear, size.toLong(), aad, aad.size.toLong(), tag,
                    )
                    if (status != 0) fail("integrity")
                    out.writeInt(encrypted.size)
                    out.write(encrypted)
                    offset += size
                }
                out.flush()
                fileOut.fd.sync()
            } finally {
                clear.fill(0)
            }
        }
    }

    fun read(file: File, record: MediaRecord, key: ByteArray, aad: ByteArray, materialize: Boolean): ByteArray? {
        val result = if (materialize) ByteArray(record.size) else null
        try {
            withState { state ->
                DataInputStream(BufferedInputStream(file.inputStream())).use { input ->
                    if (input.readInt() != version) fail("integrity")
                    val header = ByteArray(24).also { input.readFully(it) }
                    if (sodium.crypto_secretstream_xchacha20poly1305_init_pull(state, header, key) != 0) fail("integrity")
                    val digest = MessageDigest.getInstance("SHA-256")
                    val clear = ByteArray(chunkSize)
                    val tag = ByteArray(1)
                    try {
                        var offset = 0
                        while (offset < record.size) {
                            val size = minOf(chunkSize, record.size - offset)
                            if (input.readInt() != size + overhead) fail("integrity")
                            val encrypted = ByteArray(size + overhead).also { input.readFully(it) }
                            val status = sodium.crypto_secretstream_xchacha20poly1305_pull(
                                state, clear, null, tag, encrypted, encrypted.size.toLong(), aad, aad.size.toLong(),
                            )
                            val expected = if (offset + size == record.size) finalTag else 0.toByte()
                            if (status != 0 || tag[0] != expected) fail("integrity")
                            digest.update(clear, 0, size)
                            if (result != null) clear.copyInto(result, offset, 0, size)
                            offset += size
                        }
                        if (input.read() != -1 || digest.digest().hex() != record.digest) fail("integrity")
                    } finally {
                        clear.fill(0)
                    }
                }
            }
            return result
        } catch (error: Exception) {
            result?.fill(0)
            if (error is IOException) fail("integrity")
            throw error
        }
    }
}
