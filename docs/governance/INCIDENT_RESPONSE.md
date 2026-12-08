# Snapara incident response

Founder appoints a primary and backup for incident command, on-call engineering, security/privacy, communications and recovery before launch. Store vetted contact paths and emergency access instructions in the approved company channel. The repository keeps roles and procedure. It holds no secret or customer data.

| Severity | Examples and initial action |
| --- | --- |
| Critical | Suspected private-data disclosure, privileged credential compromise, cross-account exposure or unrecoverable wide outage. Contain the affected boundary, preserve redacted evidence and alert the incident commander, founder and privacy owner immediately. Block release until resolution is verified. |
| High | Ongoing auth, entitlement, storage or release failure with sustained user impact. Assign owner, limit blast radius, communicate status and track recovery. |
| Moderate or low | Localized defect or degraded optional flow. Track owners, scope and trends. Escalate if sensitive data or broader impact appears. |

1. Record timestamps, variant/environment, revision, affected boundary, expected impact and redacted evidence. Identify who owns containment and communication. Report promptly through the approved internal channel.
2. Disable the compromised path or identity if authorized. Limit access, rotate or revoke Firebase, cloud, store or signing credentials via approved procedures and consult the platform owner. Preserve crucial logs/material securely and avoid unnecessary copies of private data.
3. Restore approved release/rules configuration or restart the verified workload following the rollback plan. Reconcile pending account or store events and verify the safe state before resuming. Restore user-controlled encrypted records only under the native ADR and consent policy.
4. Validate health, authorization, storage integrity, recovery, cost and risk. Assign required user, store or regulator communication to the authorized privacy/legal owner. Record an after-action review and follow-up controls.
5. Exercise an access revocation, rollback, database recovery and dependency outage drill before launch. Review proposed service objectives and last-valid-backup recovery expectations. Rehearse model and application security responsibilities as operators change. [Risk register](RISK_REGISTER.md) · [Performance and service targets](PERFORMANCE_BUDGET.md)

Centralized reporting is a design requirement. Use only approved structured allowlisted events, redacted correlation IDs and bounded retention. Keep photos, personal records, credentials, user free text and local paths out of logs, traces and crash payloads. Approve collection before any third-party service. Record alert thresholds, safe destinations, ownership, data residency and budget before enabling telemetry.
