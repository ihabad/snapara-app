# Production release checklist

Assessment date shown per gate. Owners are responsibilities pending assignment. Every required gate must become Pass with exact artifact, environment and evidence before founder approval. An Android debug checkpoint supports local verification.

| Gate | Status | Owner | Date | Evidence | Residual risk or blocker |
| --- | --- | --- | --- | --- | --- |
| Documented architecture and phase scope | Pass | Architecture | 2026-12-08 | [System design](SYSTEM_DESIGN.md) and [product source](../product/README.md) | Production implementation and capacity gates below are open. |
| Founder V5 synthetic visual foundation | Pass | Founder/design | 2026-12-08 | [Approved Android renders](../phase-2b.1/README.md) | New production states require review against the locked design. |
| Product behavior and verified identity | Blocked | Mobile/identity | 2026-12-08 | [Phase 2A local](../phase-2a-acceptance.md) | Real providers, provisioning and verified access, product completeness. |
| Security, IAM and rules | Blocked | Security/backend | 2026-12-08 | [STRIDE model](THREAT_MODEL.md) and [risk register](RISK_REGISTER.md) | Effective stage/prod rules, cloud access review and high-risk closure. |
| Private data and restore | Blocked | Storage/mobile | 2026-12-08 | [Native ADR](../adr/0001-private-native-storage.md) and [Phase 2C](../phase-2c/README.md) | Verified product access, physical Android/iOS vault and exclusions, restore, lifecycle policy and production migration proof. |
| Data privacy and legal/store disclosures | Blocked | Privacy/founder | 2026-12-08 | [Data inventory](DATA_PRIVACY.md) | Vendor, consent, rights policy, markets, contacts and qualified review. |
| Account deletion entry points | Blocked | Privacy/backend/release | 2026-12-08 | [Approved privacy policies](../privacy-checkpoint/approved-policies.md) | Verify accessible in-app flow, trustworthy server deletion and a working web resource linked in Google Play Console. [Google Play requirements](https://support.google.com/googleplay/android-developer/answer/13327111) |
| Static analysis, unit/widget and local checks | Pass | Flutter/QA | 2026-12-08 | [Phase 2B.1 checks](../phase-2b.1/README.md) | Scope is local and synthetic. |
| Native compatibility, localization and accessibility | Blocked | QA/design | 2026-12-08 | [Testing strategy](TESTING_STRATEGY.md) | iOS, real devices, TalkBack/VoiceOver and native-speaker approval. |
| Release signing and protected pipeline | Fail | Release | 2026-12-08 | [Android Gradle configuration](../../android/app/build.gradle.kts) | Android points to debug signing. iOS team/provisioning and approvals are pending. |
| Supply chain and quality | Blocked | Security/release | 2026-12-08 | [Security checklist](SECURITY_CHECKLIST.md) | Verified SBOM/SCA/SAST, artifact signing and authorized staging tests. |
| Performance, availability and quotas | Blocked | Performance/operations | 2026-12-08 | [Proposed budgets](PERFORMANCE_BUDGET.md) | Physical profile baselines, staging load and owner-approved SLOs. |
| Operations and recovery | Blocked | Operations/security | 2026-12-08 | [Incident plan](INCIDENT_RESPONSE.md) | Alert/contact assignments, authorized monitoring and rollback/restore exercises. |
| Subscription and store submissions | Blocked | Commerce/founder | 2026-12-08 | [D-07](../decision-register.md) | Sandbox receipts and notifications, approvals and store review. |
| Infrastructure and spending | Blocked | Finance/founder | 2026-12-08 | [Cost model](INFRASTRUCTURE_COSTS.md) | Staging budget, owner, approved project and live quota review. |
| Payment card collection and direct handling | Not applicable | Commerce/privacy | 2026-12-08 | [API boundary](API_SECURITY.md) | Scope uses platform billing. Review applicability if the commercial model changes. |

Review deployment target, artifact provenance and rollback runbook with the authorized release owner. Record residual risk and any scope-specific applicability decision. See [threat and risk](RISK_REGISTER.md) for critical/high blockers before release.
