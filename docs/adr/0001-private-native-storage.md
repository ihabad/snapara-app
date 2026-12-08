# ADR 0001 · Private native storage

**Status.** Finalized Phase 2A engineering decision with an opt-in synthetic Android implementation in Phase 2C. See the [acceptance report](../phase-2c/README.md) for observed evidence. The product and platform gates below govern rollout. The source requirements are the [native master](../product/Snapara_Final_Flutter_Master_Prompt_V1.txt) §§2, 2.1, 7, 10.1, 42, and 49.3–49.6.

## Decision

Use an app-private SQLCipher database and authenticated encrypted files under one private root per verified Firebase UID and environment. Maintain one local timeline referenced by stable IDs. Today, Progress, Lifestyle, and Reports read the same records through typed repositories. Keep developer/sample data in a separate store with independent identity and keys. Network-facing account code has no access to the local records. [SQLCipher design](https://www.zetetic.net/sqlcipher/design/)

Within that root, keep the database and its sidecars, immutable media, encrypted derived cache, and staging/journal files in distinct subdirectories. Resolve the root using an opaque account partition ID bound to the environment and verified UID. Store the binding and key version with the device-protected account record. Repository transactions use opaque IDs and canonical paths inside this root. A local authentication verification result alone does not authorize access to a different partition.

| Area | Proposed design |
| --- | --- |
| Structured data | Use a vetted SQLCipher binding on iOS and Android. Keep metadata, timeline records, notes, health values and media IDs in the encrypted database. Open with a random per-account database key. Verify the active cipher provider, integrity options, journal/WAL and temporary-file behavior on both platforms. Disallow plaintext SQLite fallback. |
| Media and caches | Encrypt originals and derivatives as separate immutable objects using the established libsodium secretstream interface with XChaCha20-Poly1305 or its reviewed native binding. Use fresh stream headers, domain-separated media key material, bound asset and format identifiers, and a verified final tag. Use opaque storage names. Derive previews and exports separately. [libsodium secretstream](https://doc.libsodium.org/secret-key_cryptography/secretstream) |
| Keys | Generate independent random keys for the account database and media. Android uses a non-exportable Keystore key to wrap them using platform AES-GCM, checking hardware-backed status where available. iOS stores keys in a non-synchronizing Keychain record with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`. Keep keys out of Flutter preferences, logs, backups and analytics. Gate media access on the foreground app lock and use verified platform user-presence controls where supported. [Android Keystore](https://developer.android.com/privacy-and-security/keystore) · [Apple Keychain accessibility](https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility) |
| Account isolation | Bind database and media roots, key aliases, and pending jobs to the verified UID and environment. Invalidate callbacks and cancel background jobs on sign-out or switch. Close the old database, drop key handles and clear decrypted caches before showing another account. Reopen only after verified identity or approved bounded offline session validation for the same UID. |
| Original media | Preserve encoded source bytes and intrinsic metadata. Verify a content hash during import or capture and store it inside the encrypted database. Create separately keyed or independently encrypted derivatives for rotations, crops, alignment, redaction, previews, and exports. Never rewrite caller-owned source files or replace a preserved original during retry or restore. |

## Writes and migrations

1. In a database transaction, reserve an opaque asset ID and record a pending write. Stream-encrypt to a new temporary file on the same volume in the private root.
2. Complete the authentication tag, verify the written data, flush and durably sync the file, and use a native atomic publication operation that preserves any existing original. Sync the directory where supported. Commit the ready metadata in a second SQLCipher transaction.
3. Reconcile pending entries at startup. Finalize a fully verified published object for the same account, retry an incomplete operation where possible, and quarantine suspicious ciphertext or metadata. Keep unverified objects out of views, backups, and exports. Preserve recoverable originals.
4. Use versioned schema migrations, transactional data changes where supported, and an encrypted pre-migration snapshot for destructive or cross-file migrations. Verify integrity and reopen before promoting a migrated store. Use resumable journals for filesystem changes. Reject an unsupported newer schema without changing it. Test each supported upgrade and failure interruption.

Keep caches and temporary directories inside the same account boundary. Stream decrypt into bounded memory when native APIs permit it. Any unavoidable codec spill requires an app-private, excluded, protected temporary location, minimal lifetime, and verified cleanup on failure, resume, sign-out, and deletion. Use redacted status signals without sensitive filenames or payloads. Prevent private content in snapshots, notifications, logs, crash reports, and plugin analytics.

## Backup and restoration

- Generate a consistent encrypted backup of the validated database snapshot, original media and required manifests only on explicit request. Stream to an encrypted local staging package before handing it to a user-selected destination. Verify space, completion and integrity. Use the platform file picker for local files, iCloud Drive, or Google Drive when available and selected by the user.
- Use an independent random archive key. Define a versioned reviewed envelope using library-provided authenticated encryption and separate key wraps for the user's password and high-entropy recovery key. Use libsodium's Argon2id password hashing/KDF with a fresh salt and bounded cost parameters. Apply authenticated framing to encrypted content and integrity verification to the archive manifest. Exclude device keys and account tokens. Require a security review of the container format, dependencies, parameters and threat model before implementation. [libsodium password hashing](https://doc.libsodium.org/password_hashing/default_phf)
- Verify the entire archive, size limits, record and archive versions, account binding, original hashes, and archive entry paths before promoting a restore. Decrypt only into a protected staging store for the same verified UID, encrypt under fresh device-protected keys, and promote after validation. Keep the current store and originals recoverable until promotion succeeds. An explicit cross-account recovery flow requires a separate decision.
- Retain no plaintext intermediate export by default. Explain loss of access if both recovery credentials are lost and distinguish user-controlled recovery from OS migration. A user-selected export follows its own disclosure and cannot be revoked by Snapara after delivery.

## Platform backup policy

| Platform | Policy and evidence required |
| --- | --- |
| Android | Keep the existing manifest backup opt-out. Place private roots in `Context.getNoBackupFilesDir()` and use app-private cache for ephemeral data. When storage lands, add explicit cloud-backup and device-transfer exclusions for all used private storage domains on API 31+, with applicable legacy exclusions on older versions. Audit database and WAL, files, preferences, device-protected storage, keys and temporary outputs. Verify physical-device transfer and restore on supported vendors because `allowBackup=false` alone can have device-transfer exceptions. [Android backup policy](https://developer.android.com/identity/data/autobackup) |
| iOS | Use an account directory under private app support with the backup exclusion resource value and complete file protection where compatible with the foreground-only policy. Reapply exclusions on creation, replacement and migration. Check descendants, database sidecars, protected temporary files and actual backup contents. Use device-only Keychain accessibility and no key synchronization. [Apple backup exclusion](https://developer.apple.com/documentation/foundation/urlresourcevalues/isexcludedfrombackup) |

## Deletion, failure and recovery

| Event | Required behavior |
| --- | --- |
| Sign-out or account switch | Close the current store, cancel jobs, remove decrypted state, and clear access until the correct identity returns. Preserve encrypted originals and keys for that account. |
| Delete local data | Require deliberate confirmation, close the store, destroy only the selected account's keys and erase its database, media, caches and pending files. Preserve remote account and subscription access. Report completion after reconciliation. |
| Delete account and all data | Reauthenticate online and execute an idempotent server deletion sequence. Block new writes and revoke sessions. Remove the permitted backend account records under the approved retention policy, plus local keys and files on the current device. Communicate queued or partial work accurately. Already exported copies, user-held backup files, store subscriptions, and other offline devices need distinct disclosure and handling. |
| Disk full, process death, or locked device | Preserve the last verified store. Roll back or reconcile pending changes, offer retry, and defer protected work until unlock. |
| Invalidated or lost key, corruption, or failed migration | Preserve encrypted evidence and originals. Enter a locked recovery state. Offer an integrity-checked restore under the verified account. Do not create a new empty store over the previous data or silently fall back to plaintext. |

## Gates before storing real private data

Approve and test the SQLCipher and libsodium bindings, linking and licenses, supported OS levels, secure key handling, biometric and passcode policy, and the backup format. Verify iOS and Android on physical devices with lock and key invalidation tests, wrong credentials, modified files, low storage, interrupted writes, migration/rollback, account switches, cloud and transfer exclusions, account and local deletion, and real backup recovery. Confirm offline session limits, other-device deletion behavior, retention, and whether the master’s bulk ZIP export is permitted as a separate disclosed export. Record proof before describing encryption or backup exclusions as implemented.

For each supported platform, demonstrate an unreadable database and media copy without the correct keys, unchanged original hashes after derive/restore, isolation across two accounts, and recovery to either the prior verified state or the new verified state at every write interruption. An authorization test or emulator smoke test cannot substitute for these device measurements. The remaining policy decisions are tracked in the [decision register](../decision-register.md).

## Phase 2C implementation boundary

The local Android flavor has a debug opt-in that adds a separate, synthetic probe. The probe uses a SQLCipher catalog with explicit cipher and integrity checks, an Android Keystore wrapping alias with three independent database, original and thumbnail keys per partition, and libsodium secretstream for media. Ciphertext files and the encrypted catalog live under `noBackupFilesDir`. A pending catalog row and synced, authenticated staging file precede same-volume no-replacement publication. Version 1 to 2 implements one additive fixture migration. This does not establish a production migration or archive format.

An active lease binds the adapter to one synthetic identity and Flutter engine. Closing drops the native session, closes the database and clears managed key arrays. Switching also drops results from the prior Dart generation. The current byte bridge bounds supplied originals and pre-encoded thumbnails. Native decode, thumbnail creation, lifetime guarantees for every runtime copy, product auth wiring, app lock, archive restore, deletion, OS migration and iOS have independent implementation or verification gates.

## Phase 2D validation and iOS foundation

The Android synthetic probe adds a foreground epoch, secure activity window and background handle revocation. Successful native replies are checked against the foreground epoch on the Android main thread before delivery. Media writes check available space before reserving a record. See the [Phase 2D report](../phase-2d/README.md) for process termination, storage pressure, key and library evidence. The foreground guard does not choose a user-presence or offline product policy.

The isolated iOS Swift package provides device-only Keychain and complete file protection/exclusion primitives, with fixture tests staged for Xcode. It is separate from Runner. SQLCipher, authenticated media, native session wiring and signed-device backup/restore require the iOS integration checkpoint. [iOS validation plan](../phase-2d/ios-parity.md)
