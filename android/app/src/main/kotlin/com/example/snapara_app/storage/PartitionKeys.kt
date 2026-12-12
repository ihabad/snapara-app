package com.example.snapara_app.storage

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import android.util.Base64
import java.io.DataInputStream
import java.io.File
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.Mac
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

        private fun alias(partition: String, synthetic: Boolean, slot: String? = null): String {
            val base = if (synthetic) "snapara.local.storage.v1.$partition" else "snapara.vault.v1.$partition"
            return if (slot.isNullOrEmpty()) base else "$base.$slot"
        }

        internal fun readKeySlot(dir: File): String? {
            val slotFile = File(dir, "key-slot")
            if (!slotFile.isFile) return null
            return slotFile.readText(Charsets.UTF_8).trim().takeIf { it.matches(Regex("[0-9a-f]{8}")) }
        }

        internal fun writeKeySlot(dir: File, slot: String) {
            File(dir, "key-slot").writeText(slot, Charsets.UTF_8)
        }

        private fun grantAlias(partition: String) = "snapara.offline.grant.v1.$partition"

        fun deleteSyntheticAlias(partition: String) = keyStore().deleteEntry(alias(partition, synthetic = true))

        fun inspectSyntheticKey(partition: String): String = inspectKey(partition, synthetic = true)

        @Suppress("DEPRECATION")
        fun inspectKey(partition: String, synthetic: Boolean, slot: String? = null): String {
            val key = keyStore().getKey(alias(partition, synthetic, slot), null) as? SecretKey ?: fail("recovery")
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

        fun open(
            dir: File,
            partition: String,
            create: Boolean,
            synthetic: Boolean = true,
            slotOverride: String? = null,
        ): PartitionKeys {
            val slot = slotOverride ?: readKeySlot(dir)
            val alias = alias(partition, synthetic, slot)
            val wrappedFile = File(dir, "wrapped-keys")
            val wrapper = AtomicFile(wrappedFile)
            val store = keyStore()
            val aad = "snapara-storage-keyset-v1:$partition".toByteArray(Charsets.UTF_8)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            val clear = try {
                if (create) {
                    if (wrappedFile.exists() || store.containsAlias(alias)) fail("recovery")
                    val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
                    generator.init(
                        KeyGenParameterSpec.Builder(
                            alias,
                            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
                        ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                            .setRandomizedEncryptionRequired(true)
                            .setKeySize(256)
                            .build()
                    )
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
                        DataInputStream(stream).let { input ->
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

        fun sealOfflineGrant(grantsDir: File, partition: String, payload: String) {
            val dir = checkedDirectory(grantsDir)
            val store = keyStore()
            val alias = grantAlias(partition)
            val key = (store.getKey(alias, null) as? SecretKey) ?: run {
                val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_HMAC_SHA256, "AndroidKeyStore")
                generator.init(
                    KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY)
                        .build()
                )
                generator.generateKey()
            }
            val payloadBytes = payload.toByteArray(Charsets.UTF_8)
            val mac = Mac.getInstance("HmacSHA256").apply {
                init(key)
                update("snapara-offline-grant-v1:$partition:".toByteArray(Charsets.UTF_8))
                update(payloadBytes)
            }.doFinal()
            val encodedPayload = Base64.encodeToString(payloadBytes, Base64.NO_WRAP)
            val encodedMac = Base64.encodeToString(mac, Base64.NO_WRAP)
            val file = AtomicFile(File(dir, "$partition.grant"))
            val stream = file.startWrite()
            try {
                stream.write("$encodedPayload\n$encodedMac".toByteArray(Charsets.UTF_8))
                stream.fd.sync()
                file.finishWrite(stream)
                syncDirectory(dir)
            } catch (error: Exception) {
                file.failWrite(stream)
                throw error
            }
        }

        fun verifyOfflineGrant(grantsDir: File, partition: String): String? {
            val file = File(grantsDir, "$partition.grant")
            if (!file.isFile) return null
            val store = keyStore()
            val key = store.getKey(grantAlias(partition), null) as? SecretKey ?: return null
            return try {
                val lines = AtomicFile(file).readFully().toString(Charsets.UTF_8).split('\n')
                if (lines.size != 2) return null
                val payloadBytes = Base64.decode(lines[0], Base64.NO_WRAP)
                val storedMac = Base64.decode(lines[1], Base64.NO_WRAP)
                val expectedMac = Mac.getInstance("HmacSHA256").apply {
                    init(key)
                    update("snapara-offline-grant-v1:$partition:".toByteArray(Charsets.UTF_8))
                    update(payloadBytes)
                }.doFinal()
                if (!MessageDigest.isEqual(storedMac, expectedMac)) null
                else payloadBytes.toString(Charsets.UTF_8)
            } catch (_: Exception) {
                null
            }
        }

        fun clearOfflineGrant(grantsDir: File, partition: String) {
            File(grantsDir, "$partition.grant").delete()
            File(grantsDir, "$partition.grant.bak").delete()
            runCatching { keyStore().deleteEntry(grantAlias(partition)) }
        }

        fun clearAllOfflineGrants(grantsDir: File) {
            if (grantsDir.isDirectory) {
                grantsDir.listFiles()?.forEach { file ->
                    if (file.name.endsWith(".grant") || file.name.endsWith(".grant.bak")) {
                        file.delete()
                    }
                }
            }
            runCatching {
                val store = keyStore()
                val aliases = store.aliases().toList()
                for (alias in aliases) {
                    if (alias.startsWith("snapara.offline.grant.v1.")) {
                        store.deleteEntry(alias)
                    }
                }
            }
        }

        fun deleteKeySlot(partition: String, slot: String) {
            runCatching { keyStore().deleteEntry(alias(partition, synthetic = false, slot = slot)) }
        }

        fun deleteUncommittedProductionAlias(partition: String) {
            runCatching { keyStore().deleteEntry(alias(partition, synthetic = false, slot = null)) }
        }

        fun deleteProductionKeys(partition: String, oldSlot: String? = null) {
            runCatching { keyStore().deleteEntry(alias(partition, synthetic = false, slot = null)) }
            if (oldSlot != null) {
                runCatching { keyStore().deleteEntry(alias(partition, synthetic = false, slot = oldSlot)) }
            }
            runCatching { keyStore().deleteEntry(grantAlias(partition)) }
        }
    }
}
