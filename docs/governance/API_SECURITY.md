# API and approved service contracts

## Inventory and trust boundary

| Operation or resource | Status and caller | Identity, authorization and data |
| --- | --- | --- |
| Managed Auth registration, verification mail, login, reset, reload and logout | Phase 2A local integration through Firebase SDK. Demo project only in regression. | See the [Auth adapter and test](../../integration_test/local_authentication_test.dart). No verification links, passwords or session tokens in telemetry or custom profile documents. Uniform password reset feedback. |
| Exact Firestore reads of `users/{uid}` and `entitlements/{uid}` | Local rules tested, no deployed approval | Verified active owner only. Whitelisted fields, typed status and timestamps. Client collection queries and writes denied. |
| Trusted reserve/change username and provision profile | Proposed, D-03 and D-08b | Versioned contract uses verified subject, approved normalization and 3–20 character requirement, transactional uniqueness, typed allowlisted payload and server timestamps. Availability is a budgeted boolean without a user directory. |
| Sensitive account deletion and trusted state changes | Proposed, D-05 and D-08b | Require recent verified authentication and policy-approved retention. Revoke, block writes and run idempotent deletion/reconciliation. Record minimal redacted audit evidence. |
| Store verification, restore and notifications | Proposed, D-07 and D-08b | Verify official store result, identity and environment. Associate UID and unique transaction, persist trusted entitlement and deduplicate events. No card data. |
| Approved business/referral metrics | Future approval and consent | Closed enum, time bucket and minimal permitted attribution. No private record identifiers or content. |

Developer harness host and ports are documented in [the Firebase emulator README](../../dev/firebase/README.md). Store and trusted routes are proposed capabilities with paths and schemas to be approved. Keep a versioned OpenAPI or equivalent contract for any approved owned endpoint before it ships.

## Contract controls

Use typed allowlists and bound input size, pagination, rate, concurrency, processing time and vendor quota. Enforce object, property and function authorization on the server and return uniform errors for sensitive account existence. Publish versioned error categories, safe retry information and request IDs. Use native SDK serializers, parameterized queries, an approved outbound endpoint allowlist and no caller-supplied backend URLs. The current owner reads require no pagination.

For retryable critical writes, bind an idempotency identifier to actor, operation and canonical request. Apply transactional uniqueness and compare/update constraints. Retry only safe cases with bounded backoff and jitter. Webhook processing validates origin, signature, freshness and environment, deduplicates event and purchase IDs, and supports delayed deliveries, failure quarantine, reconciliation and restricted manual recovery with audit. Use bounded durable queues only where restart recovery requires them.

Separate dev, staging and production Firebase/IAM. Before approval exercise resource-owner denials, malformed request classes, oversized inputs, duplicate/canceled work, concurrent uniqueness, rate and timeout limits, revocation, direct SDK/endpoint checks and store notifications. Use synthetic or sandbox data with permission. Keep tokens, private-record fields, signatures and secrets out of logs. [Proposed field allowlist](../firebase-account-boundary.md) · [Staging checklist](../staging-configuration-checklist.md)
