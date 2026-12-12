package com.example.snapara_app.storage

import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class VaultSecurityUnitTest {
    @get:Rule
    val tempFolder = TemporaryFolder()

    @Test
    fun pathConfinementRejectsTraversalNullBytesOutsideRootsAndExistingDest() {
        val root = checkedDirectory(tempFolder.newFolder("staging"))
        val outside = tempFolder.newFile("outside.jpg").apply { writeBytes(byteArrayOf(1, 2, 3)) }
        val validName = "0123456789abcdef0123456789abcdef"
        val valid = File(root, validName).apply { writeBytes(byteArrayOf(9, 8, 7)) }

        assertEquals(
            valid.canonicalFile,
            resolveAuthorizedRegularFile(valid.path, root, opaqueId),
        )
        assertEquals(
            "invalidMedia",
            (runCatching {
                resolveAuthorizedRegularFile(outside.path, root, opaqueId)
            }.exceptionOrNull() as? StorageFault)?.code,
        )
        assertEquals(
            "invalidMedia",
            (runCatching {
                resolveAuthorizedRegularFile("${root.path}/../outside.jpg", root, null)
            }.exceptionOrNull() as? StorageFault)?.code,
        )
        assertEquals(
            "invalidMedia",
            (runCatching {
                resolveAuthorizedRegularFile("${valid.path}\u0000.jpg", root, opaqueId)
            }.exceptionOrNull() as? StorageFault)?.code,
        )
        assertEquals(
            "invalidMedia",
            (runCatching {
                resolveAuthorizedRegularFile(File(root, "bad_name.jpg").apply { createNewFile() }.path, root, opaqueId)
            }.exceptionOrNull() as? StorageFault)?.code,
        )

        val exportsDir = checkedDirectory(tempFolder.newFolder("exports"))
        val newDest = resolveAuthorizedNewDestination(File(exportsDir, "out.jpg").path, exportsDir)
        assertEquals("out.jpg", newDest.name)
        valid.let {
            assertEquals(
                "recovery",
                (runCatching {
                    resolveAuthorizedNewDestination(valid.path, root)
                }.exceptionOrNull() as? StorageFault)?.code,
            )
        }
    }

    @Test
    fun secretStreamMediaInputStreamStreamsChunksComputesDigestAndRejectsOverflow() {
        val total = 150_000
        val source = ByteArray(total) { idx -> ((idx * 37 + 1) and 0xFF).toByte() }
        val expectedDigest = sha256(source).hex()
        val chunkSizes = listOf(40_000, 50_000, 35_000, 25_000)
        val chunks = mutableListOf<ByteArray>()
        var offset = 0
        for (sz in chunkSizes) {
            chunks += source.copyOfRange(offset, offset + sz)
            offset += sz
        }
        var pullIdx = 0
        val digest = MessageDigest.getInstance("SHA-256")
        val collected = ByteArrayOutputStream()
        SecretStreamMediaInputStream(total, digest) { chunks[pullIdx++] }.use { input ->
            val buf = ByteArray(16_384)
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                collected.write(buf, 0, n)
            }
            assertEquals(-1, input.read())
        }
        assertArrayEquals(source, collected.toByteArray())
        assertEquals(expectedDigest, digest.digest().hex())
        // Verify source chunks pulled by stream were zeroed cleanly.
        assertTrue(chunks.all { chunk -> chunk.all { b -> b == 0.toByte() } })

        // Overflow chunk must fail closed with "integrity".
        val badDigest = MessageDigest.getInstance("SHA-256")
        val overflowFault = runCatching {
            SecretStreamMediaInputStream(10, badDigest) { ByteArray(12) { 1 } }.use { input ->
                input.read(ByteArray(10))
            }
        }.exceptionOrNull() as? StorageFault
        assertEquals("integrity", overflowFault?.code)
    }
}
