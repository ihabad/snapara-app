# Phase 2A requirements traceability

| ID | Source | Acceptance criterion and observed status |
| --- | --- | --- |
| REFS-01 | Founder Phase 2A §§1–2 and V5 atlas | Passed. Both in-project files match the previously recorded SHA-256 and original Downloads file. V5 continues to govern visual work. |
| AUTH-01 | Native master §§11, 48.6, 49.1 | Passed locally. Widget tests reject protected routes from signed-out, unverified, unavailable, and superseded sessions. The Android SDK test registers a second UID and keeps the verified preview closed. |
| AUTH-02 | Native master §§3, 11, 49.1 | Passed on Android and the Auth emulator. Verification unlocks the route, logout closes it, and password reset rejects the old password and accepts the new one. |
| AUTH-03 | Native master §§11, 48.6, 49.1 | Synthetic Apple and Google claims passed rules checks. Real tokens, redirects, provider linking and email delivery remain open for staging. |
| ACCOUNT-01 | Native master §§2, 7, 42 | Passed locally. A verified active owner can read their own allowlisted profile. Signed-out, anonymous, other-account, malformed, suspended and missing-account cases deny access. |
| ACCOUNT-02 | Native master §§2, 7, 39, 42 | Passed locally. Client writes, queries, cross-account entitlements, and unknown or private paths deny access. A trusted fixture alone can change the entitlement. Store verification, IAM, and trusted endpoints still require separate tests. |
| PRIVATE-01 | Native master §§2.1, 42, 49.3–49.6 | ADR finalized. Native encryption, backups, recovery, migrations, exclusions and deletion require implementation and physical-device evidence before accepting private data. |
| NAV-01 | Native master §49.2 and approved V5 | Product navigation remains Today, Progress, Capture, Lifestyle and Reports. The protected local preview gate passed. Product screens are outside this checkpoint. |
| LOC-01 | Native master §§6, 48.7 | Passed. Localization generated for English, Spanish, Thai, Indonesian, and Vietnamese. All five locales were exercised in Flutter widget tests. |
| ENV-01 | Founder Phase 2A §§3, 7–8 | Passed for Windows and Android. Flutter Doctor passed, APK inspection confirmed distinct app IDs and Firebase projects, and the local variant package contains the host-only network policy. The local release task is absent. iOS requires a provisioned Xcode environment. |

See the [Phase 2A acceptance report](phase-2a-acceptance.md) for commands, device evidence, and open decisions.

## Limited Phase 2B extension

| ID | Source | Acceptance criterion and observed status |
| --- | --- | --- |
| DS-01 | V5 atlas and limited Phase 2B approval | Shared colors, spacing, typography, surfaces and controls are implemented. Review the actual Android renders at the founder checkpoint. |
| DS-02 | Native master §49.2 | Showcase preserves Today, Progress, Capture, Lifestyle and Reports in order. Capture has the prominent center control at standard text size. The preview directory is development-only. |
| DS-03 | Native master §§6, 48.7 | Five locale variants render in widget tests. Layout tests cover 320×568 at 200% text and a forced RTL navigation ordering case. Native-speaker copy review and native accessibility testing remain release work. |
| DS-04 | Limited Phase 2B approval and native master §§2.1, 42 | Local debug showcase opens synthetic fixtures only. The default Android APK contains zero showcase images and retains its existing Firebase project. New routes are confined to the dedicated showcase entry point. |
| DS-05 | Native master §§37.3, 39 and limited Phase 2B approval | Free/Pro specification is preserved. Optional trials, single premium exports and referral rewards remain disabled. No checkout or entitlement implementation was added. |

See the [Phase 2B acceptance report](phase-2b/README.md) for verification evidence.

## Permanent governance references

See the [enterprise engineering register](governance/REQUIREMENTS_TRACEABILITY.md) for cross-cutting security, reliability, operations, testing and release requirements. The [179-state native design matrix](design/SNAPARA_V5_CONFORMANCE.md) tracks V5 patterns and rendered review. [Phase 2B.1 evidence](phase-2b.1/README.md) records visual and interaction verification.

## Phase 2C extension

| ID | Source | Scope and evidence |
| --- | --- | --- |
| STORE-01 | Native master §§2.1, 10.1, 42, 49.3–49.6 and DAT-01, DAT-06, ARC-08 | Android local debug can opt into SQLCipher and authenticated media under a partition-specific Keystore wrapper and no-backup root. The [acceptance report](phase-2c/README.md) records wrong-key and corruption evidence. |
| STORE-02 | Native master §§2.1, 5, 10.1 and DAT-03–05 | Preserve original hashes, reserve and publish atomically, and exercise rollback and interrupted writes with synthetic inputs. |
| STORE-03 | Native master §§3, 42 and ARC-05, DAT-09 | Reject stale completions and foreign leases or object IDs. Synthetic identity is distinct from the verified product session. |
| STORE-04 | Native master §§2.1, 49.3–49.6 and DAT-07–08, SEC-10 | Device backup, factory reset/transfer, iOS, product identity and D-05/D-06 are separate gates. |

## Phase 2D extension

| ID | Source | Evidence and remaining gate |
| --- | --- | --- |
| STORE-05 | Native master §§2.1, 40, 42 and REL-05, DAT-03, QA-04 | Android exercises actual force-stop and relaunch at three durable write boundaries. Synthetic low-space/ENOSPC coverage is separate from OS disk-full, reboot and vendor recovery. |
| STORE-06 | Native master §§42, 48.6 and DAT-06, DAT-09 | Android test host protects its window and expires foreground leases. Physical key authorization and product biometric/passcode behavior remain release gates. |
| STORE-07 | Native master §§2.1, 29, 49.6 and DAT-01, SEC-10 | Separate iOS Keychain/file protection source and simulator tests are staged. Signed-device tests, SQLCipher/media integration and actual backup exclusion remain open. |
| STORE-08 | Native master §§8, 40 and PERF-02, QA-04 | Synthetic Android storage workload covers 96 originals and 60 MiB, with digest and sampled PSS evidence. Profile-build workloads and real codec and timeline tests remain open. |

## Approved private data policies

| ID | Source | Bounded evidence and next gate |
| --- | --- | --- |
| STORE-09 | Native master §48.6 and D-05.1–D-05.2 | Tests cover offline validation and app-lock transitions. Product grant persistence, durable revocation, authentic OS prompts and physical device verification remain open. |
| STORE-10 | Native master §§14, 29, 40, 49.6 and D-05.3–D-06 | Tests cover retention, deletion/recovery preconditions, exact ZIP scope and byte-preserving Android ZIP generation in memory. Native purge and erasure, encrypted archive/restore and selected destination integration remain open. |

## Phase 2E synthetic capture and media

| ID | Source | Scope |
| --- | --- | --- |
| CAM-01 | Native master §§3, 27, 49.3 · V5 33–37, 138–139 | Synthetic lifecycle, lens, pose, timer, manual capture, confirmation and retake. Read-only Android camera capabilities. Physical camera and actual OS permissions remain gated. |
| CAM-02 | Native master §§27–28, 49.3 · V5 new13 | Manual framing and adjustable reference overlay. Geometry validates supplied anchors and declines unsafe alignment. Model inference and saved alignment derivatives remain open. |
| MED-01 | Native master §§2.1, 7–8, 28, 49.4 · V5 38, new10 | Bounded JPEG imports, encrypted catalog metadata, unchanged originals, separately encrypted oriented thumbnails, repeat-file detection and paged synthetic archive. Production picker, platform-native formats and physical evidence remain gated. |

[Phase 2E evidence](phase-2e/README.md)

Phase 2E.1 extends CAM-01 with distinct permission, countdown cancellation and save recovery states. MED-01 covers per-item import outcomes, cancellation and retry, paged fixture-journey aggregation, date/pose grouping and full-frame viewing inside the synthetic account lease. [Corrected Android checkpoint](phase-2e.1/README.md)

Phase 2F adds emulator-native Camera2 and Android permission behavior to CAM-01 and a system picker and oriented 512 px derivatives to MED-01. Capture and picker tickets stay in a synthetic foreground vault scope. CAM-02 retains manual guidance on Android. Physical hardware, HEIF/HEIC admission and live pose evidence are tracked at their own gates. [Phase 2F verification](phase-2f/README.md)
