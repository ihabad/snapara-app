package com.example.snapara_app.storage

import android.os.Process
import android.util.Log
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** Host-driven process tests using only fixed synthetic payloads and fresh fixture partitions. */
internal object ProcessInterruption {
    private const val tag = "SnaparaPhase2D"
    private val runId = Regex("[a-f0-9]{12}")
    private val boundaries = setOf("reserved", "staged", "published")

    private fun identity(run: String, boundary: String): ProbeIdentity {
        if (!runId.matches(run) || boundary !in boundaries) fail("locked")
        return ProbeIdentity("syntheticTest", "fixture-p2d-$run-$boundary")
    }

    private fun bytes(size: Int, seed: Int) = ByteArray(size) { ((it + seed) % 251).toByte() }

    fun arm(root: File, run: String, boundary: String): Nothing {
        val identity = identity(run, boundary)
        PrivateVault.open(root, identity).use { vault ->
            check(vault.pending().isEmpty())
            val original = vault.save(bytes(80_777, 1))
            val awaitTermination = {
                val pending = vault.pending().single()
                Log.i(tag, "READY $run $boundary ${Process.myPid()} ${original.id} ${pending.id}")
                CountDownLatch(1).await(45, TimeUnit.SECONDS)
                fail("recovery")
            }
            vault.save(
                bytes(171_003, 2),
                afterReservation = awaitTermination.takeIf { boundary == "reserved" },
                afterWrite = awaitTermination.takeIf { boundary == "staged" },
                afterPublish = awaitTermination.takeIf { boundary == "published" },
            )
        }
        fail("recovery")
    }

    fun recover(root: File, run: String, boundary: String, original: String, pending: String): Boolean {
        val identity = identity(run, boundary)
        if (!opaqueId.matches(original) || !opaqueId.matches(pending) || original == pending) fail("locked")
        PrivateVault.open(root, identity).use { vault ->
            check(vault.pending().isEmpty())
            check(vault.read(original).contentEquals(bytes(80_777, 1)))
            if (boundary == "reserved") {
                try {
                    vault.read(pending)
                    error("An unwritten object became readable")
                } catch (fault: StorageFault) {
                    check(fault.code == "missing")
                }
            } else {
                check(vault.read(pending).contentEquals(bytes(171_003, 2)))
            }
            check(vault.read(vault.save(bytes(22, 3)).id).contentEquals(bytes(22, 3)))
        }
        Log.i(tag, "RECOVERED $run $boundary ${Process.myPid()}")
        return true
    }
}
