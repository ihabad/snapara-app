# Snapara STRIDE threat model

Review this model on changes to data classes, routes, platform permissions, providers, store products, schema, jobs, export, backup or environment. Observed local defenses are listed with their limits in the [test strategy](TESTING_STRATEGY.md). Track unclosed controls in the [risk register](RISK_REGISTER.md).

## Assets, actors and boundaries

- Assets include credentials and session tokens, account UID/status, username reservations, subscription evidence, signing and trusted service identities, private original media and metadata, health and lifestyle records, derived output, keys, local databases, encrypted backups and user export choices.
- Actors include the verified owner, another authenticated owner, unauthorized user, device observer or thief, malicious or compromised app on the device, unexpected native/third-party input, malicious client, mistaken operator and compromised privileged identity.
- Entry points include Flutter routes and deep links, provider/email callbacks, Android/iOS entry surfaces, native photo/action flows, import and restore parsers, vault access, client Firebase owner reads, trusted account APIs, store notification and support/administrator actions.
- Approved flows are managed account/entitlement data over authenticated encrypted transport, private data from native entry into the per-account device vault, and only explicit user-chosen backup/export across the device boundary. Non-production assets never share customer data, credentials or service identity with the production environment. [System design](SYSTEM_DESIGN.md)

## STRIDE analysis

| STRIDE | Boundary and relevant threat | Mitigating control and evidence required | Risk |
| --- | --- | --- | --- |
| Spoofing | App route, provider or trusted writer sees stale/cross-account identity. | Bind principal and generation to requests, verify provider audience and fresh tokens, check revocation and require reauth for sensitive actions. Prove on real staging providers plus switching tests. | R-01, R-03 |
| Spoofing | Untrusted source sends a store lifecycle event. | Verify store signatures, environment and transaction ownership, use trusted SDK, bind to UID and reconcile. Store sandbox proof. | R-04 |
| Tampering | App client alters status, username reservation, plan or expiry. | Trusted-only writes, UID ownership, field validation and transaction constraints. Local rules tests pass. Deployed rules and trusted service tests are pending. | R-01 |
| Tampering | Interrupted filesystem or archive promotion leaves incomplete records or overwrites originals. | Authenticated media, immutable objects, journal and atomic publication. Record original digests and last verified state under interrupted writes and restore. | R-02, R-05 |
| Repudiation | Sensitive account or admin action lacks accountable evidence. | Use named access, scoped correlation and a redacted account audit trail with approved retention. Review a staging drill. | R-01, R-09 |
| Information disclosure | Account A accesses Account B via reads, cached results, deep links or local storage. | Exact-path owner read and unknown path deny tested locally. Bind vault and in-flight jobs to UID, clear decrypted state on switch, test both devices and live IAM. | R-01, R-02 |
| Information disclosure | Device backups, task preview, files, logs, clipboard or telemetry expose private content. | Device-only keys, excluded authenticated storage, redaction and minimum consented fields. Verify OS backup and device transfer plus traffic/log inspection. | R-02, R-05, R-07 |
| Information disclosure | Debug artifact, credential or test fixture crosses the release boundary. | Separate build identities and environment, signed artifacts, candidate and package scan. Current APK flavor inspection establishes debug separation. Release controls pending. | R-06 |
| Denial of service | Account abuse, excessive work, provider outage or resource exhaustion makes app unavailable. | Per-identity quotas and deadlines, bounded image/file processing, backpressure and safe recovery. Exercise load, memory, thermal, low-space and degraded service on supported devices. | R-07, R-08 |
| Denial of service | Key unavailable or rolled-back schema prevents vault access. | Preserve encrypted data, recovery gate, versioned migration plus preflight and backup drill. Record outcomes for key loss and corruption. | R-02, R-05 |
| Elevation of privilege | Client or server service gains administrative mutation or writes private records remotely. | Derive ownership server-side, validate fields, least-privilege service IAM, exact roles and no private upload API. Test nonproduction negative access and inspect deployed configuration. | R-01, R-07 |
| Elevation of privilege | Native permission, external file/intent, link or imported media crosses a platform boundary. | Minimized platform permissions, bounded types and file paths, bridge/file-provider review, consent on share, physical device testing. | R-02, R-07 |

Acceptance requires evidence for the applicable trust boundary, including real-device tests for local storage and approved staging tests for live authorization. The model records possible failure, controls and test needs. Current implementation status resides in the [requirements register](REQUIREMENTS_TRACEABILITY.md).

## Phase 2C probe boundary

The storage test bridge is available only in an explicitly opted-in Android local debug build. It accepts only synthetic environments and fixture identities. Product verification and account providers do not call this bridge. The bridge, file framing and native libraries add a test attack surface. Bound byte and journal sizes, use lease and engine checks, authenticate file and partition identifiers, and fail closed on sensitive faults. Rooted-device memory access, actual backup vendors, physical key strength, platform invalidation, native codec input and backup restoration remain open test boundaries. [Phase 2C evidence](../phase-2c/README.md)

## Phase 2E synthetic media boundary

The isolated capture lab resolves two bundled JPEG identifiers inside the native application. It accepts no external path, URI or binary through the capture bridge. The local debug vault checks the synthetic identity before import, thumbnail retrieval and archive paging. The original publishes through the existing journal. Capture metadata shares its pending database transaction and the thumbnail uses a separate encrypted child object. Dimension and byte limits apply before decode, and the archive loads thumbnails as rows enter its viewport. Native picker input, runtime camera permissions, landmark inference and real private-data admission require a new boundary review. [Phase 2E evidence](../phase-2e/README.md)

Phase 2E.1 adds account-wide fixture metadata pages under the existing engine, environment and account lease. The optional journey predicate uses bound query arguments. Original viewing requests one opaque ID on demand. The archive clears its visible media and selection on background, and the image widgets evict their decoded provider. Imported and canceled items are tracked individually for the active session. Native picker input and durable background import jobs retain their separate review gates. [Phase 2E.1 evidence](../phase-2e.1/README.md)

Phase 2F admits Camera2 stills from the opt-in emulator package and system-picker grants that match bundled fixture digests. The native ingress validates size before decode, retains pending original bytes in RAM under a foreground lease, and clears them on release. The underlying encrypted vault still verifies the authenticated original and publishes separate derivatives. Physical camera or library use will need a new boundary review. [Phase 2F evidence](../phase-2f/README.md)
