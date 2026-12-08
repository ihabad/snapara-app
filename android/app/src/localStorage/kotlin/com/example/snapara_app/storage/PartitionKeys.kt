package com.example.snapara_app.storage

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import java.io.File
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec

internal class PartitionKeys(
    val database: ByteArray,
    val original: ByteArray,
    val thumbnail: ByteArray,
) : AutoCloseable {
    override fun close() {
        database.fill(0)
        original.fill(0)
        thumbnail.fill(0)
    }

    companion object {
        private const val keySize = 32
        private const val ivSize = 12
        private const val tagSize = 16
        private const val version: Byte = 1

        private fun keyStore() = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        private fun alias(partition: String) = "snapara.local.storage.v1.$partition"

        fun deleteSyntheticAlias(partition: String) = keyStore().deleteEntry(alias(partition))

        @Suppress("DEPRECATION")
        fun inspectSyntheticKey(partition: String): String {
            val key = keyStore().getKey(alias(partition), null) as? SecretKey ?: fail("recovery")
            check(key.encoded == null)
            val factory = SecretKeyFactory.getInstance(key.algorithm, "AndroidKeyStore")
            val info = factory.getKeySpec(key, KeyInfo::class.java) as KeyInfo
            if (Build.VERSION.SDK_INT < 31) {
                return if (info.isInsideSecureHardware) "inside-secure-hardware" else "software"
            }
            return when (info.securityLevel) {
                KeyProperties.SECURITY_LEVEL_SOFTWARE -> "software"
                KeyProperties.SECURITY_LEVEL_TRUSTED_ENVIRONMENT -> "trusted-environment"
                KeyProperties.SECURITY_LEVEL_STRONGBOX -> "strongbox"
                else -> "unknown"
            }
        }

        fun open(dir: File, partition: String, create: Boolean): PartitionKeys {
            val alias = alias(partition)
            val wrappedFile = File(dir, "wrapped-keys")
            val wrapper = AtomicFile(wrappedFile)
            val store = keyStore()
            val aad = "snapara-storage-keyset-v1:$partition".toByteArray(Charsets.UTF_8)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            val clear = try {
                if (create) {
                    if (wrappedFile.exists() || store.containsAlias(alias)) fail("recovery")
                    val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
                    generator.init(KeyGenParameterSpec.Builder(
                        alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
                    ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                        .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                        .setRandomizedEncryptionRequired(true).setKeySize(256).build())
                    val wrappingKey = generator.generateKey()
                    val bytes = ByteArray(keySize * 3).also { SecureRandom().nextBytes(it) }
                    try {
                        cipher.init(Cipher.ENCRYPT_MODE, wrappingKey)
                        if (cipher.iv.size != ivSize) fail("recovery")
                        cipher.updateAAD(aad)
                        val encrypted = cipher.doFinal(bytes)
                        val stream = wrapper.startWrite()
                        try {
                            stream.write(version.toInt())
                            stream.write(cipher.iv)
                            stream.write(encrypted)
                            stream.fd.sync()
                            wrapper.finishWrite(stream)
                            syncDirectory(dir)
                        } catch (error: Exception) {
                            wrapper.failWrite(stream)
                            throw error
                        }
                        bytes
                    } catch (error: Exception) {
                        bytes.fill(0)
                        throw error
                    }
                } else {
                    val key = store.getKey(alias, null) as? SecretKey ?: fail("recovery")
                    val size = 1 + ivSize + (keySize * 3) + tagSize
                    val encrypted = wrapper.openRead().use { stream ->
                        if (stream.channel.size() != size.toLong()) fail("recovery")
                        java.io.DataInputStream(stream).let { input ->
                            ByteArray(size).also { input.readFully(it) }
                        }
                    }
                    if (encrypted[0] != version) fail("recovery")
                    cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, encrypted, 1, ivSize))
                    cipher.updateAAD(aad)
                    cipher.doFinal(encrypted, 1 + ivSize, encrypted.size - 1 - ivSize)
                }
            } catch (_: Exception) {
                fail("recovery")
            }
            return try {
                if (clear.size != keySize * 3) fail("recovery")
                PartitionKeys(
                    clear.copyOfRange(0, keySize),
                    clear.copyOfRange(keySize, keySize * 2),
                    clear.copyOfRange(keySize * 2, keySize * 3),
                )
            } finally {
                clear.fill(0)
            }
        }
    }
}
