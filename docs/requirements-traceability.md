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
