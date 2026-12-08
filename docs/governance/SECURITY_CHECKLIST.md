# Security and DevSecOps checklist

This checklist links to control-by-control status in the [requirements register](REQUIREMENTS_TRACEABILITY.md). Use scoped, authorized targets and synthetic data. Windows local results establish only the evidenced scope.

| Area | Review and gate |
| --- | --- |
| Repository and supply chain | Scan candidates and history for privileged secrets without printing values. Run lockfile reproducibility, license and maintenance review, dependency/SCA, SAST and IaC checks and generate an SBOM per release artifact. Decide severity gates and owners. Rotate a leaked secret through incident procedures. |
| CI and signing | Use named reviews, checks, scoped short-lived identities, separate staging/production, protected release approvals and a tested signed rollback artifact. Review APK/IPA manifests. No approved remote/pipeline or production signing is recorded. D-08b and separate Git authorization apply. |
| Device and privacy | Inspect transport, backup/device transfer, cache/temp files, external storage and previews, clipboard, permissions, file providers and links on supported devices. No sensitive data in telemetry. Review platform security guidance and OS behavior. |
| Account and API | Verify token and session validity, MFA for privileged operations, request ownership/rules, allowlists, quotas, timeouts and versioned contracts. Test expected failure and stale/cross-account cases against approved staging. |
| Commerce | Server-controlled purchases, signed notification/receipt validation, entitlement expiry/restore/revocation and duplicate handling. Review admin role and audit requirements. |
| Infrastructure | Use minimum cloud scope, reviewed config, regular access/patch/drift checks, resource limits, tested restore/rollback and cost alerts. Evaluate public edge/CDN and more advanced protections only with measured need and approval. |
| Independent verification | Review applicable mobile/API controls and arrange independent assessment for high-risk release surfaces. Close high and critical risks before the dependent release. No formal certification is claimed. |

Initial baseline has Git ignore rules, local scan evidence, a locked dependency set, local static analysis and automated checks. This checkpoint adds governance. Dedicated SCA/SBOM/secret/SAST pipelines, CI branch protections, reproducible signed release and staging assessments still need execution. [Security policy](SECURITY.md) · [Risk register](RISK_REGISTER.md)
