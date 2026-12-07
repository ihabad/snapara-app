# Snapara decision register

| Decision | Status and owner | Impact |
| --- | --- | --- |
| D-01 Visual and product authority | Accepted by founder | V5 is the working UI and UX source. The native master governs behavior, security, privacy and business logic. Product destinations remain Today, Progress, Capture, Lifestyle and Reports. |
| D-02 Local verification environment | Engineering decision | Use the loopback-only `demo-snapara-phase2a` project, a separate Android debug app ID, and synthetic email accounts. Keep the existing app and Firebase configuration intact. |
| D-03 Account schema and trusted writers | Conditionally approved for isolated verification. Founder approval before live use. | Approve the [field allowlist](firebase-account-boundary.md), username character and normalization policy, and any legal acceptance fields and retention. Device preferences stay local, email stays in Auth, and no custom `photoUrl` field is needed. |
| D-04 Real Google and Apple verification | Open. Founder or Firebase administrator. | Identify an authorized staging project and provider registrations. Confirm real token claims, redirect and email handling, and account linking for Apple relay/omitted email. Keep verified identity mandatory. |
| D-05 Encrypted native storage | Engineering decision recorded. Product policy and physical-device verification pending. | Use the [storage ADR](adr/0001-private-native-storage.md). Before rollout, approve bounded offline session limits, supported biometric/passcode fallback, account deletion retention, and recovery across accounts or offline devices. |
| D-06 Bulk export policy | Open. Founder. | Resolve early ZIP-export wording against the encrypted recovery contract. Confirm whether an independently disclosed bulk ZIP export is supported. |
| D-07 Subscription lifecycle | Open for real store verification. Founder and commerce owner. | Preserve Free/Pro terms. Confirm authoritative expiry, grace, refund, and account transfer behavior before applying local or server entitlements. Emulator rules authorize reads, and the client cannot write entitlements. |
| D-08 Initial Git commit and release provisioning | Open. Founder. | Review proposed commit contents before staging. Approve any staging project setup, production signing work, Apple provisioning, or remote operation on its own terms. |
