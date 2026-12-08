# Snapara enterprise governance and Phase 1B addendum

**Phase 1B enterprise governance baseline approved by the founder.** This addendum incorporates the enterprise requirements into the existing Phase 1B foundation. The previously accepted local Phase 2A and engineering Phase 2B evidence carries forward. The founder also approved the limited Phase 2B.1 synthetic visual foundation.

## Governing sources

| Priority and scope | Local document | SHA-256 for copied source |
| --- | --- | --- |
| 1 · Functionality, commercial rules, privacy and founder decisions | [Native Flutter master](../product/README.md) | Recorded in the source index |
| 2 · Authoritative visual and interaction reference | [V5 Apple Dark Full Atlas](../design/README.md) and [premium UI standard](../design/SNAPARA_PREMIUM_UI_STANDARD.md) | Recorded in the source index |
| 3 · Engineering, security, reliability and operational baseline | [Flutter Enterprise Engineering Playbook v1.0](sources/Flutter_Enterprise_Engineering_Playbook.pdf), all 19 pages | `768F2C56668E64C293C2ED9EE7FCEC5B93A7DD851846A67467656ACF8EACB67A` |
| 4 · Snapara-specific enterprise requirements | [Founder requirements §§1–20](sources/MANDATORY_ENGINEERING_REQUIREMENTS.md) | `56C0875018049AD74D238F17001C7949F382BADA00DA1DE59F2A47EF4264A607` |
| 5 · Permanent implementation workflow | [Root AGENTS.md](../../AGENTS.md) | Maintained in the repo |

The two enterprise sources were copied byte for byte from the supplied local files. V4 is superseded. Private photographs, health, lifestyle and journey data stay encrypted and local under the Snapara product boundary. Capacity planning below applies only to authorized account and commercial data.

## Assessment and priorities

| Horizon | Action and evidence |
| --- | --- |
| Now · documentation and accepted local work | Keep the dedicated Git repository, feature-first Flutter, GoRouter, ChangeNotifier, Firebase isolation, existing V5 checkpoint and tests. Record source coverage, architecture, threats, risks, core budgets, staging approval and production release gates. [Phase 1B evidence](../phase-1b-acceptance.md) · [Phase 2A evidence](../phase-2a-acceptance.md) · [Phase 2B.1 evidence](../phase-2b.1/README.md) |
| Before handling real private data | Implement and prove the [encrypted storage design](DATABASE_DESIGN.md), account isolation, lifecycle and device exclusions. Resolve offline policy, recovery, retention and export. Confirm account provisioning, real providers and deployed staging rules through authorized access. |
| Before launch | Close high and critical risks. Run physical-device QA, staged store verification, backend authorization, disaster recovery and performance checks. Assign release, security, privacy, billing, incident and support owners. Approve signing, store disclosures, markets and operations gates. |
| When measured growth warrants | Review public cache or edge protection, scoped durable workers, scaling and observability using measured limits and an approved budget. [Scaling strategy](SCALING_STRATEGY.md) · [Cost model](INFRASTRUCTURE_COSTS.md) |

## Document index

| Responsibility | Governing documents |
| --- | --- |
| Architecture and implementation | [Architecture and folder structure](../architecture.md), [system design](SYSTEM_DESIGN.md), [roadmap](DEVELOPMENT_ROADMAP.md), [development status](../implementation-progress.md), [native storage ADR](../adr/0001-private-native-storage.md) |
| Security and operations | [Security policy](SECURITY.md), [security architecture](SECURITY_ARCHITECTURE.md), [STRIDE threat model](THREAT_MODEL.md), [risk register](RISK_REGISTER.md), [API security](API_SECURITY.md), [control checklist](SECURITY_CHECKLIST.md), [incident response](INCIDENT_RESPONSE.md) |
| Data protection | [Database design](DATABASE_DESIGN.md), [data privacy and vendor review](DATA_PRIVACY.md), [Firebase account boundary](../firebase-account-boundary.md) |
| Quality and release | [Testing strategy](TESTING_STRATEGY.md), [performance budget](PERFORMANCE_BUDGET.md), [scaling](SCALING_STRATEGY.md), [infrastructure costs](INFRASTRUCTURE_COSTS.md), [release checklist](RELEASE_CHECKLIST.md) |
| Planning and accountability | [Enterprise requirements traceability register](REQUIREMENTS_TRACEABILITY.md), [feature traceability](../requirements-traceability.md), [founder decisions](../decision-register.md), [staging configuration checklist](../staging-configuration-checklist.md) |

Working responsibilities are named by role. Founder confirmation and assignment to people are launch gates. Phase 1B documentation approval does not grant authorization for staging spend, provider or rules deployment, schema changes, release credentials, or commercial rollout.

## Implementation and evidence summary

The register has 108 unique requirements. The coverage check found references to all 20 sections of the founder brief and all 18 numbered playbook sections. Current verification is limited to 12 register rows with scoped local evidence. Counts at this checkpoint are 20 Implemented, 59 Planned, 13 Blocked, 1 Not started and 3 Not applicable with justification. The separate [Phase 2B.1 report](../phase-2b.1/README.md) records analyzer, Flutter, Android and loopback results and scope limits. No infrastructure, production services or private data collection were created as part of governance.

A bounded candidate scan checked 105 working-tree candidate filenames and 65 text files for high-confidence credential signatures. No candidate signing material or matching credential signature was reported. Automated supply-chain and signed-release reviews remain open. [DevSecOps checklist](SECURITY_CHECKLIST.md) · [Release gates](RELEASE_CHECKLIST.md)
