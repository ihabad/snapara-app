package com.example.snapara_app.storage

import android.os.Debug
import android.os.SystemClock
import android.system.ErrnoException
import android.system.OsConstants
import java.io.File

internal object StorageValidation {
    fun run(root: File): Map<String, Any> {
        val keyLevel = validateStoragePressure(root)
        val identity = ProbeIdentity("syntheticTest", "fixture-library-${newOpaqueId()}")
        val timings = mutableListOf<Long>()
        val readTimings = mutableListOf<Long>()
        val samples = mutableListOf(pssKiB())
        var totalBytes = 0L
        val records = PrivateVault.open(root, identity).use { vault ->
            List(96) { index ->
                val count = if (index < 8) 2 * 1024 * 1024 else 512 * 1024
                val bytes = ByteArray(count) { ((it + index) % 251).toByte() }
                val started = SystemClock.elapsedRealtime()
                val record = vault.save(bytes)
                timings.add(SystemClock.elapsedRealtime() - started)
                check(record.digest == sha256(bytes).hex())
                totalBytes += count
                bytes.fill(0)
                if ((index + 1) % 16 == 0) samples.add(pssKiB())
                record
            }
        }

        val reopenStarted = SystemClock.elapsedRealtime()
        val reopened = PrivateVault.open(root, identity)
        val reopenMs = SystemClock.elapsedRealtime() - reopenStarted
        reopened.use { vault ->
            records.forEachIndexed { index, record ->
                val started = SystemClock.elapsedRealtime()
                val bytes = vault.read(record.id)
                readTimings.add(SystemClock.elapsedRealtime() - started)
                check(bytes.size == record.size)
                check(sha256(bytes).hex() == record.digest)
                bytes.fill(0)
                if ((index + 1) % 16 == 0) samples.add(pssKiB())
            }
            check(vault.pending().isEmpty())
        }

        return mapOf(
            "keystoreLevel" to keyLevel,
            "originals" to records.size,
            "bytes" to totalBytes,
            "reopenMs" to reopenMs,
            "writeP50Ms" to percentile(timings, 50),
            "writeP95Ms" to percentile(timings, 95),
            "readP50Ms" to percentile(readTimings, 50),
            "readP95Ms" to percentile(readTimings, 95),
            "pssStartKiB" to samples.first(),
            "pssMaxSampleKiB" to samples.max(),
            "pssEndKiB" to samples.last(),
        )
    }

    private fun validateStoragePressure(root: File): String {
        val identity = ProbeIdentity("syntheticTest", "fixture-pressure-${newOpaqueId()}")
        val bytes = ByteArray(80_001) { (it % 251).toByte() }
        var available = Long.MAX_VALUE
        val original = PrivateVault.open(root, identity) { available }.use { vault ->
            val record = vault.save(bytes)
            available = bytes.size.toLong()
            try {
                vault.save(bytes)
                error("Low available space did not reject a write")
            } catch (fault: StorageFault) {
                check(fault.code == "lowSpace")
            }
            check(vault.pending().isEmpty())
            check(vault.read(record.id).contentEquals(bytes))
            available = Long.MAX_VALUE
            try {
                vault.save(bytes, afterReservation = {
                    throw ErrnoException("fixture-write", OsConstants.ENOSPC)
                })
                error("Synthetic ENOSPC did not interrupt a write")
            } catch (error: ErrnoException) {
                check(error.errno == OsConstants.ENOSPC)
            }
            check(vault.pending().size == 1)
            record
        }
        PrivateVault.open(root, identity).use { vault ->
            check(vault.pending().isEmpty())
            check(vault.read(original.id).contentEquals(bytes))
            check(vault.read(vault.save(bytes).id).contentEquals(bytes))
        }
        return PartitionKeys.inspectSyntheticKey(identity.partition)
    }

    private fun pssKiB(): Int = Debug.MemoryInfo().also { Debug.getMemoryInfo(it) }.totalPss

    private fun percentile(samples: List<Long>, percentage: Int): Long =
        samples.sorted()[(samples.size * percentage + 99) / 100 - 1]
}
