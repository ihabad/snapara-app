# Testing strategy and evidence

## Existing executed checks

- Phase 1B verified repo scope, build and Firebase bootstrap. Phase 2A verified the Android and loopback rules boundary, including stale verification and UID switch. Phase 2B.1 repeats relevant checks and adds preview coverage. [Phase 1B](../phase-1b-acceptance.md) · [Phase 2A](../phase-2a-acceptance.md) · [Phase 2B.1](../phase-2b.1/README.md)
- Maintain tests under `test/`, loopback policy tests under `dev/firebase/`, and Android end-to-end and render evidence under `integration_test/`. Preserve negative cases and add regressions for meaningful defects. Record skipped/unexecuted platforms and earlier failed attempts. Investigate flakes with isolation, reproducible data, and ordinary tooling.

## Test matrix

| Layer | Contract and cases | Evidence before acceptance |
| --- | --- | --- |
| Unit and controller | Rules, transient states, canonical data, cancellation, idempotency, retries and stale updates | Focused deterministic tests covering boundary and parallel cases. |
| Flutter widget | Loading/empty/success/error, form/keyboard order, layout/insets, contrast, 200% scale, all locales and RTL | Analyzer, tests and corresponding rendered compositions. |
| Native app/device | Real provider and link/callback behavior, camera/picker and OS permission denial, lifecycle/resume, process death, rotation, device upgrade and low resources | Debug smoke then supported physical Android/iOS and representative release or profile builds. Test TalkBack/VoiceOver and native copies. |
| Private storage | Wrong UID/key, constraints, concurrent writes, migration/rollback, original digest, disk pressure, temp cleanup, transfer/backup exclusion, failed/corrupt/interrupted restore | Witness old or new verified state and record per-platform device test result. |
| API and rules | Contract inputs, malformed/oversized input, authorization, cross-account and field writes, paging, duplicate, token expiry/revocation, offline behavior and timeout | Local authorized emulator plus approved staging tests with sandbox data, managed IAM and exact deployed-rule revision. |
| Commerce | Verify, pending, cancellation, billing retry, refund, failure, out-of-order duplicate events, restore and cross-account | Test for both actual store sandboxes and deployment conditions. |
| Reliability and performance | Offline/slow/unavailable provider, interruption, concurrency and process death. Load/stress/soak for authorized backend, memory/images/thermal for native | Repeatable workloads with p50/p95/p99, throughput, errors, crash and device traces, plus evidence of bounded recovery. |
| Supply-chain and security | Secret/scan outputs, SBOM, release signature, independent review where warranted, backup, incident and rollback rehearsal | Exact revision/artifact, date/scope, owner and findings disposition. Targets and authorization recorded before tests. |

Run `flutter analyze --no-pub`, `flutter test --no-pub` and an Android build for Flutter checkpoint changes. Run the relevant integration and local service suites. Save commands, result counts, OS/toolchain, device, evidence and unresolved risks. Before release require physical devices, platform disclosures and stores, profile budgets, confidentiality checks and verified production release controls. [Release gates](RELEASE_CHECKLIST.md)

The [Phase 2C report](../phase-2c/README.md) records the isolated Android storage command and exact cases. Its interruption hooks throw at known points and reopen the database. A physical process-kill, locked-device, disk-full, power-loss or device-transfer test needs a separate procedure and evidence.
