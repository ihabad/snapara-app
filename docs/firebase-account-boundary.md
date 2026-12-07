# Proposed Firebase account boundary

**Status: Verified in the Phase 2A local emulators.** The proposed schema and rules remain pending live use. The native master §§2, 7, 11, 37, 39, 42, and 49 authorize account identity, purchase verification, referral or challenge attribution, and consented non-sensitive business measurements. The tables define the proposed permitted fields. Schema expansion requires an explicit reviewed purpose.

## Account allowlist

| Location | Allowed fields and purpose | Access |
| --- | --- | --- |
| Firebase Authentication | Firebase-managed UID, email, email verification state, and provider identity for password, Google, or Apple. Auth manages credentials and sessions. | Use Firebase Auth. Keep credentials and ID or refresh tokens out of Firestore, logs, and app analytics. |
| `users/{uid}` | UID in the document path. `username` and `displayName` as strings. `status` as a server-controlled enum of `active`, `suspended`, or `deletionPending`. `createdAt` and `updatedAt` as server timestamps. | Verified active owner can get their own document. A trusted service provisions it and handles profile changes and status transitions. |
| `usernames/{normalizedUsername}` | `uid` for a unique, transactionally reserved username. Apply the master’s 3–20 character limit. Confirm permitted characters, Unicode normalization, and case policy before reservations go live. | Trusted service only. Availability returns a rate-limited boolean without exposing an account or listing names. |
| `entitlements/{uid}` | `plan` as `free` or `pro`, `validUntil` as the verified end timestamp where applicable, and `verifiedAt` as a server timestamp. | Active owner can get their own result. Trusted store verification and authenticated server notifications alone update entitlement. Verify expiration and revocation before granting Pro. |

Keep email in Auth. A Firestore email field requires a demonstrated need and separate approval. Custom profile documents exclude `photoUrl`, locale, appearance, units, and all other device preferences. Avoid copying a federated provider’s profile image. Keep any terms or privacy acceptance metadata outside this allowlist until the legal requirement, wording, and retention are confirmed.

## Business data allowed in later approved phases

| Purpose | Permitted record fields | Access |
| --- | --- | --- |
| Purchase verification and deduplication | Store identifier, SKU, opaque store transaction reference or receipt fingerprint, associated UID, normalized verification outcome and validity timestamps, and processed event ID. Any raw receipt or purchase token requires a separate retention and access decision. | Trusted verification worker only. Client sends purchase proof through the verified endpoint. The worker verifies proof and binds it to the authorized account before granting or restoring an entitlement. |
| Referral and challenge attribution | Server-generated code, code type, UID or approved partner identifier for the issuer, attributed account UID if a registration or paid conversion must be deduplicated, event type, and server timestamp. Store partner completion only as consented aggregate count per campaign and period. | Trusted referral/challenge service only. Return only the caller’s approved referral view or permitted aggregates. Partner views have no participant private records or participant activity timeline. |
| Consented business metrics | Owner consent record with enabled state, policy version, and server timestamp. Aggregate approved event kind, time bucket, and count for clicks, registrations, conversions, or approved campaign completions. | Gate intake on recorded consent where applicable. Use a closed enumeration and typed inputs. Retain no free-form content or analytics identifiers in aggregate rows. |

Exclude journey IDs and settings, photographs and provider image URLs, video and audio, pose landmarks and analysis, private event dates, lifestyle logs, notes, health readings, measurements and private backups. Also exclude filenames, local paths, derived thumbnails and private metadata from outbound payloads, logs, analytics and crash reports. Use separate typed Firebase account DTOs and native local repositories so app record objects cannot be written to Firebase. Add no private storage path or generic upload endpoint.

## Proposed Firestore rules

The initial client surface supports an exact-path owner get. The profile provisioning and edit endpoint accepts only `username` and `displayName` as profile inputs. It derives the UID from a verified token, validates the payload, enforces username uniqueness in one transaction, and stamps server fields. Provider and account verification must fail closed. This draft assumes Firebase issues `email_verified == true` for each accepted verified sign-in. Check actual password, Google, and Apple token behavior in a test project. Any Apple credential with no suitable claim needs a separately reviewed trusted verification contract before access can be granted. A client assertion or provider name alone is insufficient.

The isolated [rules file](../dev/firebase/firestore.rules) applies this policy. It also checks the permitted field keys and basic types on both owner-readable documents. An accidental privileged write containing a field outside the allowlist causes the client read to fail closed. The rules leave all client mutations disabled.

Review the full effective ruleset for overlapping allows. Server SDKs bypass Firestore client rules, so enforce the allowlist, authorization, and account state server-side with least-privilege IAM, safe log handling, and explicit service identities. Treat purchase webhooks and admin routes as separate trust boundaries. Restrict account and entitlement reads to online data where required for access decisions and define cache clearing at sign-out or account switch. Firestore rules do not validate an offline token or revoke access to data already cached. [Firebase rules conditions](https://firebase.google.com/docs/firestore/security/rules-conditions) · [Firebase Auth claims in rules](https://firebase.google.com/docs/rules/rules-and-auth)

## Required verification before deployment

| Layer | Required cases |
| --- | --- |
| Firestore Emulator Suite | Verified active owners can get their profile and entitlements. Deny signed-out, unverified, anonymous, unapproved-provider, missing-status, suspended, deletion-pending, and cross-user reads. Deny all lists and collection-group reads. |
| Firestore Emulator Suite | Deny self and cross-user creates, updates, deletes, and batch mutations of identity, timestamps, status, entitlements, and nested or unknown paths. Deny arbitrary private record objects or credential fields for every client identity. |
| Trusted service tests | Reject non-allowlisted keys and nested objects, invalid or oversized names, spoofed UIDs, stale or revoked credentials, suspended accounts, direct entitlement requests, forged or replayed store events, and duplicate username races. Verify server timestamps and uniqueness on create, rename, retries, and deletion. |
| Trusted service and data-flow tests | Trace requests, analytics and crash output to prove private data does not leave the device. Verify consent revocation, no event intake without consent where required, and no participation data exposed to partners. |
| Approved non-production Firebase and devices | Verify real provider token claims, password verification and recovery transitions, account switching and cache isolation, authorization after revocation, and restricted IAM. Review deployed rules separately with read-only Console access. |

Phase 2A executes the local [Auth and rules suite](../dev/firebase/account-boundary.test.mjs). Trusted provisioning, real Apple and Google provider checks, store purchase verification, and review of any deployed rules remain open. [Firebase rules testing](https://firebase.google.com/docs/firestore/security/test-rules-emulator)
