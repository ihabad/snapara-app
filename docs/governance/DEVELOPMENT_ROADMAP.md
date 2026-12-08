# Development roadmap and acceptance gates

The [native product master](../product/README.md) defines feature sequencing and scope. These engineering gates apply within the already approved product phases.

| Stage | Work | Exit evidence and dependency |
| --- | --- | --- |
| Phase 1B addendum · now | Register both enterprise sources, current architecture, threat/risk model, test/operations and release criteria. Keep the reviewed repo checkpoint and existing SDK. | Founder review of this addendum. Mitigation and planned rows remain visible. |
| Phase 2A · previously accepted locally | Verified account emulator, negative rules, Android integration and stale check handling. | [Local evidence](../phase-2a-acceptance.md). D-03, D-04 and D-08b remain separate live gates. |
| Phase 2B / 2B.1 · current | V5 component standard, synthetic representative screens, render review and local regressions. | [Rendered review](../phase-2b.1/README.md) and founder visual approval before Phase 3. |
| Before accepting private records | Design review of storage ports, native encryption, account partitions, data integrity, backup and recovery. Implement after the applicable authorization. | Device-only keys, cross-account isolation, corruption and interruption drill, unchanged original digests and Android/iOS backup proof. D-05 and D-06. |
| Before production identity and commerce | Authorize staging, contracts, OAuth linking, trusted writers, provider/email verification, entitlements, receipt validation, idempotency and reconciliation. | Staging IAM and effective rules, actual OAuth and stores, negative authorization, refund/revocation and restore evidence. D-03, D-04, D-07 and D-08b. |
| Before launch | Ship only approved feature scope. Complete physical device and localization review, budgets, secure release build, support/privacy, security review, operations and rollback drill. | Every applicable [release gate](RELEASE_CHECKLIST.md) passes with evidence and founder approval. |
| Growth | Improve measured query/worker/media bottlenecks, then evaluate edge cache, stronger quotas and automation. | [Capacity triggers](SCALING_STRATEGY.md) and approved cost impact. |
| Enterprise scale | Evaluate advanced network segmentation, distributed architecture or formal assurance when scale or obligations justify it. | Approved evidence of need, owner, funding, recovery plan and privacy review. |

Immediate technical priorities are founder review of the visuals, staging/policy decisions that block identity, physical-device storage proof before real personal data, and accountable release ownership. The [decision register](../decision-register.md) tracks unresolved product decisions and separate approval boundaries.
