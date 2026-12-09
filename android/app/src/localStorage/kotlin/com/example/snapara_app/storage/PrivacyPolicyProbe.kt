package com.example.snapara_app.storage

import android.app.KeyguardManager
import android.content.Context
import android.graphics.Bitmap
import android.os.SystemClock
import android.provider.Settings
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

internal object PrivacyPolicyProbe {
    fun deviceFacts(context: Context): Map<String, Any> {
        val keyguard = context.getSystemService(KeyguardManager::class.java)
        return mapOf(
            "credentialConfigured" to (keyguard?.isDeviceSecure == true),
            "deviceLocked" to (keyguard?.isDeviceLocked != false),
            "bootSession" to Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, -1),
            "elapsedMs" to SystemClock.elapsedRealtime(),
            "wallMs" to System.currentTimeMillis(),
        )
    }

    fun validateOriginalZip(root: File): Map<String, Any> {
        val identity = ProbeIdentity("syntheticTest", "fixture-zip-${newOpaqueId()}")
        val included = syntheticPng(0xff5b6571.toInt())
        val excluded = syntheticPng(0xffc7ef45.toInt())
        PrivateVault.open(root, identity).use { vault ->
            val original = vault.save(included)
            val unselected = vault.save(excluded)
            val derivative = vault.save(syntheticPng(0xff000000.toInt()), original.id)
            val zip = OriginalPngZip.encode(vault, listOf(original.id))
            try {
                ZipInputStream(ByteArrayInputStream(zip)).use { input ->
                    check(input.nextEntry.name == "${original.id}.png")
                    check(input.readBytes().contentEquals(included))
                    check(input.nextEntry == null)
                }
                check(vault.read(original.id).contentEquals(included))
                check(vault.read(unselected.id).contentEquals(excluded))
                check(vault.read(original.id).let { sha256(it).hex() } == original.digest)
            } finally {
                zip.fill(0)
            }
            expect("missing") { OriginalPngZip.encode(vault, listOf(derivative.id)) }
            expect("limit") { OriginalPngZip.encode(vault, listOf(original.id, original.id)) }
            val other = ProbeIdentity("syntheticPreview", identity.account)
            PrivateVault.open(root, other).use { otherVault ->
                expect("missing") { OriginalPngZip.encode(otherVault, listOf(original.id)) }
            }
        }
        return mapOf("selectedOriginalOnly" to true, "originalDigestPreserved" to true, "rejectedForeignAndDerived" to true)
    }

    private fun syntheticPng(color: Int): ByteArray {
        val image = Bitmap.createBitmap(16, 16, Bitmap.Config.ARGB_8888)
        return try {
            image.eraseColor(color)
            ByteArrayOutputStream().use {
                check(image.compress(Bitmap.CompressFormat.PNG, 100, it))
                it.toByteArray()
            }
        } finally {
            image.recycle()
        }
    }

    private fun expect(code: String, action: () -> Unit) {
        try {
            action()
        } catch (fault: StorageFault) {
            check(fault.code == code)
            return
        }
        error("The synthetic archive request should have been rejected")
    }
}

/** Fixture-only encoder. It hands no plaintext to a filesystem or provider. */
private object OriginalPngZip {
    private const val totalLimit = 4 * 1024 * 1024

    fun encode(vault: PrivateVault, originals: List<String>): ByteArray {
        if (originals.isEmpty() || originals.size > 8 || originals.toSet().size != originals.size) fail("limit")
        val output = ClearableOutput()
        var total = 0
        try {
            ZipOutputStream(output).use { zip ->
                for (id in originals) {
                    val bytes = vault.readOriginal(id)
                    try {
                        total += bytes.size
                        if (total > totalLimit) fail("limit")
                        zip.putNextEntry(ZipEntry("$id.png"))
                        zip.write(bytes)
                        zip.closeEntry()
                    } finally {
                        bytes.fill(0)
                    }
                }
            }
            return output.toByteArray()
        } finally {
            output.clear()
        }
    }

    private class ClearableOutput : ByteArrayOutputStream() {
        fun clear() {
            buf.fill(0)
            reset()
        }
    }
}
