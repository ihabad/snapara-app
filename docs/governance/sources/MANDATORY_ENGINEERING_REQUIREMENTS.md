# SNAPARA — MANDATORY ENTERPRISE ENGINEERING, SECURITY AND RELIABILITY REQUIREMENTS

## Priority: P0 — Permanent Project Governance

These instructions supplement all previous Snapara Phase 1 and Phase 1B instructions.

They are mandatory throughout the application's development lifecycle, not optional recommendations.

Do not restart the project, discard completed work, or repeat verified implementation unnecessarily.

## 1. Authoritative project references

Apply the following sources of truth:

1. Native Flutter Master Product Requirements — functionality, business rules and founder decisions.
2. Snapara V5 Apple Dark Full Atlas — authoritative visual design and UX.
3. Flutter Enterprise Engineering Playbook — engineering, security, reliability, scalability and operational standards.
4. These mandatory engineering requirements.
5. Root AGENTS.md — permanent repository instructions.

V4 remains superseded for visual implementation.

Maintain Snapara's local-first privacy architecture. Generic enterprise infrastructure recommendations must not override the requirement to keep private photographs, health records, lifestyle records and journey data encrypted and local.

## 2. Immediate assignment — integrate into Phase 1B

Inspect the existing project and completed Phase 1 work.

Read the supplied engineering playbook, master requirements and V5 atlas when available locally.

Create a comprehensive requirements traceability register covering every applicable requirement from the engineering playbook and these instructions.

For every requirement, record:

- Unique requirement ID.
- Source document.
- Description.
- Priority.
- Implementation phase.
- Applicability.
- Responsible subsystem.
- Dependencies.
- Acceptance criteria.
- Required verification evidence.
- Current status.
- Unresolved risks.

Use these statuses:

- Not started.
- Planned.
- Implemented.
- Verified.
- Blocked.
- Not applicable, with justification.

Never mark a requirement as verified based solely on documentation or code existence.

Identify gaps in the existing project without unnecessarily replacing working technologies.

## 3. Permanent engineering architecture

Preserve the existing feature-first architecture, GoRouter and ChangeNotifier unless a documented technical need justifies a change and the founder approves it.

Maintain clear separation between:

- Presentation and reusable UI components.
- State management.
- Application use cases.
- Domain and business rules.
- Repositories.
- Data sources.
- Native platform services.
- Authentication and approved remote services.

Use consistent dependency injection.

Prevent duplicated logic, circular dependencies, unnecessary abstractions, resource leaks and uncontrolled global state.

Handle lifecycle events, backgrounding, resume, orientation changes, session expiry, process death, application upgrades and resource disposal.

## 4. Backend and system architecture

Retain Firebase where appropriate.

Use managed infrastructure initially, with a documented future scaling strategy.

Evaluate:

- Load balancing and autoscaling.
- Horizontal and vertical scalability.
- Client and server caching.
- Cache expiration and invalidation.
- Database indexing and query optimization.
- Transactions and concurrency.
- API gateways and request limits.
- Rate limiting.
- Background jobs and durable queues.
- Backpressure.
- Connection pooling where applicable.
- CDN and public asset delivery where appropriate.
- Third-party service quotas.
- Capacity planning and infrastructure costs.

Do not deploy expensive or unnecessary infrastructure prematurely.

Record measurable triggers that would justify adopting advanced infrastructure.

Private media and personal records must not be uploaded to cloud infrastructure without an explicit founder-approved, user-consented feature.

## 5. Crash prevention and reliability

Establish centralized exception handling and consistent error classification.

Every relevant feature must handle:

- Loading.
- Empty data.
- Success.
- Recoverable error.
- Permanent error.
- Offline operation.
- Timeout.
- Cancellation.
- Interrupted operations.
- Permission denial.
- Expired sessions.
- Low storage.
- Low memory.
- Unavailable dependencies.

Prevent duplicate submissions, repeated critical writes, race conditions and conflicting asynchronous operations.

Use bounded retries with exponential backoff and jitter only when safe.

Use operation-level idempotency for critical retryable actions.

Never retry non-idempotent operations blindly.

Prevent silent failures and preserve existing user data after errors.

Establish durable recovery for important interrupted import, export, backup and rendering operations.

## 6. Database and data integrity

Design the private database and media vault before implementing real personal-data features.

Include:

- Encrypted SQLite.
- Encrypted app-private media files.
- Platform-protected keys.
- Account isolation.
- Canonical source-of-truth records.
- Appropriate primary keys, foreign keys and uniqueness constraints.
- Indexes based on actual query patterns.
- Atomic transactions.
- Concurrent update protection.
- Versioned migrations.
- Original media preservation.
- Separate derived media.
- Cache cleanup.
- Temporary-file protection.
- Backup integrity validation.
- Encrypted restoration.
- Corruption and interruption recovery.
- Data retention and deletion policies.

Define the behavior of account switching, sign-out, uninstall, device loss, backup failure, missing keys and corrupted data.

Do not introduce automatic remote synchronization of private records.

Where synchronization exists for explicitly approved account or business data, document conflict-resolution behavior.

Do not implement custom cryptographic algorithms.

## 7. Security architecture and threat modeling

Create a system threat model using STRIDE.

Identify sensitive assets, trust boundaries, entry points, data flows, attacker capabilities and mitigation controls.

Maintain a security risk register with severity, likelihood, impact, mitigation, owner, implementation deadline and verification evidence.

Apply relevant principles from:

- OWASP MASVS and MASTG.
- OWASP ASVS.
- OWASP API Security Top 10.
- NIST Secure Software Development Framework.
- CIS security guidance where applicable.

Verify current official guidance when implementing specific controls.

Do not claim formal certification or regulatory compliance based solely on checklists.

Resolve critical and high-severity release-blocking findings before production release.

## 8. Authentication and authorization

Preserve verified authentication requirements.

Use appropriate managed authentication and secure session handling.

Implement server-side authorization, resource ownership verification and deny-by-default access policies.

Never trust client-provided roles, prices, ownership, subscription status or administrative permissions.

Review:

- Session expiration.
- Token refresh and revocation.
- Account recovery.
- Email verification.
- Google and Apple provider configuration.
- Account enumeration prevention.
- Login abuse protection.
- Privileged-account MFA.
- Reauthentication for sensitive actions.
- Cross-account data isolation.
- Deep-link validation.

Enforce an approved Firebase field allowlist and test unauthorized reads and writes.

Keep language, appearance, private photographs and personal preferences local unless a specific approved requirement states otherwise.

## 9. Mobile security and privacy

Never expose private API keys, service-account credentials, signing passwords, administrative tokens or other privileged secrets in the Flutter client or Git repository.

Use platform-protected secure storage and encrypted transport.

Review insecure local files, caches, temporary media, logs, notifications, clipboard exposure, activity previews and external sharing.

Evaluate appropriate application-integrity protections without treating device attestation, obfuscation or root detection as substitutes for authorization.

Validate native permissions, exported components, deep links and file-sharing boundaries.

Verify Android automatic-backup and device-transfer exclusions and iOS backup exclusions.

Require explicit user consent before external disclosure of private data.

## 10. API and backend security

For applicable remote services:

- Maintain an API and endpoint inventory.
- Document contracts, errors, versioning and pagination.
- Validate all untrusted input server-side.
- Verify identity and resource authorization.
- Enforce request size limits, quotas and deadlines.
- Prevent replay and duplicate critical writes.
- Use transactions and idempotency where applicable.
- Verify webhook signatures and freshness.
- Deduplicate webhook events.
- Implement retry, reconciliation and failure handling.
- Protect privileged service credentials.
- Apply least privilege, administrator MFA and access auditing.

Separate development, staging and production environments.

Do not change production Firebase configuration, deploy production security rules or create paid infrastructure without authorization.

## 11. Payments, fraud and abuse prevention

Before implementing commercial features, establish:

- Native store purchase verification.
- Server-controlled entitlements.
- Duplicate transaction prevention.
- Purchase restoration.
- Cancellation, pending, refund and failure states.
- Verified webhook or notification handling.
- Reconciliation.
- Account abuse controls.
- Rate limits.
- Administrative audit trails.

Never grant premium access solely from an unverified client response.

Do not store payment card details.

Apply moderation or content safety controls only where the product's actual functionality requires them.

For local AI features, validate outputs, limit permissions, preserve privacy and prevent unsupported health interpretations.

## 12. Flutter and native performance

Establish measurable performance budgets.

Minimize unnecessary rebuilds.

Use lazy rendering, pagination, bounded caching and appropriate thumbnail generation.

Do not decode an entire lifetime photo archive into memory.

Avoid expensive processing on the UI thread.

Profile:

- Startup time.
- Frame rendering and jank.
- Memory consumption.
- Image decoding.
- Camera preview.
- Native media processing.
- Video rendering.
- Database queries.
- Battery and thermal behavior.
- Long-running operations.

Test release or profile builds on representative low-end Android and supported iOS devices.

Record actual measurements rather than assumed performance.

## 13. Testing and quality engineering

Maintain a complete testing strategy covering:

- Unit tests.
- Widget tests.
- Integration tests.
- API contract tests.
- Backend and database authorization tests.
- Concurrency and duplicate-submission tests.
- Offline and degraded-network tests.
- Timeout and dependency-outage tests.
- Session-expiration tests.
- Process-death and interruption tests.
- Migration and restoration tests.
- Security and cross-account tests.
- Accessibility and large-text tests.
- Localization and regional formatting.
- Physical-device compatibility.
- Performance, load, stress and soak testing where applicable.

Add regression tests for meaningful bug fixes.

Do not disable failing checks merely to obtain a passing result.

## 14. DevSecOps and dependency management

Establish reproducible builds and automated quality checks.

Maintain:

- Static analysis.
- Automated tests.
- Dependency version locking.
- Dependency vulnerability scanning.
- Secret scanning.
- License checks.
- Software bill of materials.
- Appropriate static application security testing.
- Authorized staging security testing.
- Protected release processes.
- Secure signing.
- Deployment approval and rollback procedures.

Review dependencies for maintenance, provenance, licensing and actual necessity.

Do not purchase services or introduce paid CI infrastructure without approval.

Do not push source code to a remote repository until the founder approves the destination and candidate tracked files have been reviewed.

## 15. Observability and incident response

Design centralized, privacy-safe error reporting and structured logging.

Never include private photographs, health values, journal content, credentials or sensitive personal records in telemetry.

Define:

- Crash-free session objectives.
- Performance objectives.
- Backend availability and latency objectives.
- Error-rate thresholds.
- Alert ownership.
- Security incident severity.
- Incident response procedures.
- Emergency credential revocation.
- Recovery procedures.
- Rollback procedures.
- Backup restoration drills.
- Disaster recovery objectives.
- Infrastructure budget alerts.

Avoid enabling third-party telemetry until its data collection and privacy implications have been reviewed.

## 16. Privacy, legal and business operations

Maintain a data inventory documenting collection purpose, storage location, access, retention, disclosure and deletion.

Review SDK and vendor data flows.

Document applicable privacy and legal requirements, supported markets and app-store disclosure obligations.

Identify requirements needing qualified legal review.

Do not claim compliance without supporting evidence.

Prepare account deletion, data export, user consent, support and privacy-policy requirements.

## 17. Mandatory documentation

Create or update the following documents, reusing existing equivalent files where appropriate:

- Root AGENTS.md
- ARCHITECTURE.md
- SYSTEM_DESIGN.md
- DEVELOPMENT_ROADMAP.md
- SECURITY.md
- SECURITY_ARCHITECTURE.md
- THREAT_MODEL.md
- API_SECURITY.md
- SECURITY_CHECKLIST.md
- INCIDENT_RESPONSE.md
- DATABASE_DESIGN.md
- DATA_PRIVACY.md
- TESTING_STRATEGY.md
- PERFORMANCE_BUDGET.md
- SCALING_STRATEGY.md
- INFRASTRUCTURE_COSTS.md
- RISK_REGISTER.md
- REQUIREMENTS_TRACEABILITY.md
- RELEASE_CHECKLIST.md
- DEVELOPMENT_STATUS.md
- Architecture decision records.

Keep documentation aligned with actual implementation.

AGENTS.md must permanently refer to these governing documents and require their applicable standards during every feature implementation.

## 18. Mandatory feature workflow

Before implementing any feature:

- Review applicable requirements.
- Identify dependencies.
- Review architectural impact.
- Assess security and privacy.
- Identify concurrency and data-integrity risks.
- Define failure and recovery states.
- Establish acceptance criteria and relevant tests.
- Reuse existing components.
- Identify decisions requiring founder approval.

After implementing any feature:

- Run static analysis.
- Run applicable automated tests.
- Verify affected device workflows.
- Review security and privacy.
- Review performance and memory.
- Update the requirements traceability register.
- Update architecture and implementation documentation.
- Report commands executed, actual evidence, failures and remaining risks.

Never claim functionality is complete or verified without supporting evidence.

## 19. Production release gate

Do not approve commercial release unless required gates pass.

Include architecture, functionality, security, privacy, data integrity, recovery, accessibility, localization, testing, performance, monitoring, signing, deployment, subscriptions, app-store requirements and infrastructure costs.

Every release gate must record:

- Pass, fail, blocked or not applicable.
- Owner.
- Date.
- Supporting evidence.
- Residual risk.

A successful debug build is not production acceptance.

No architecture guarantees zero crashes or zero security incidents.

## 20. Required Phase 1B deliverable

Integrate these mandatory standards into the existing Phase 1B checkpoint.

Provide:

1. Current architecture assessment.
2. Recommended system architecture.
3. Identified risks and future bottlenecks.
4. Confirmed Flutter folder structure.
5. Backend and database strategy.
6. Immediate implementation priorities.
7. Future scaling strategy and triggers.
8. Updated phased roadmap.
9. Complexity and infrastructure cost considerations.
10. Founder decisions requiring approval.
11. Requirements traceability register.
12. Threat model and risk register.
13. Updated AGENTS.md.
14. Implementation and verification evidence.
15. Items to implement now, before launch, and during future growth.

The enterprise engineering requirements must be incorporated into permanent project governance immediately.

Do not implement every advanced infrastructure control immediately.

Complete documentation, assessment and already-authorized safe Phase 1B foundation work.

Do not begin Phase 2 feature implementation until the Phase 1B acceptance review is complete.