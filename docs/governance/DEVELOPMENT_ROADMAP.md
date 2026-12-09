# Development roadmap and acceptance gates

The [native product master](../product/README.md) §10.1 governs feature sequence and scope. The engineering checkpoints below break down those phases for review.

| Stage | Work | Exit evidence and dependency |
| --- | --- | --- |
| Phase 1B governance and Phase 2B.1 visuals · accepted | Enterprise governance baseline and V5 component and visual direction. The synthetic Android showcase provides design and interaction evidence. | [Governance](README.md) and [rendered evidence](../phase-2b.1/README.md). Founder approval applies to the local documentation and synthetic visual scope. |
| Phase 2A · accepted locally | Verified account flow, negative rules, Android integration and stale account checks. | [Local evidence](../phase-2a-acceptance.md). D-03, D-04 and D-08b govern live identity and staging. |
| Phase 2C · accepted in local Android emulator scope | Synthetic SQLCipher, Keystore, authenticated media, original integrity, isolated sessions and recoverable publication. | [Phase 2C acceptance](../phase-2c/README.md) and dedicated local commit `7b22496`. |
| Phase 2D · accepted in Android emulator scope | Android process termination, lifecycle and library checks, and source-only iOS key/file protection foundation. | [Phase 2D evidence](../phase-2d/README.md) and local commit `f4341f1`. |
| Privacy policy implementation checkpoint | D-05 and D-06 approved. Verify authorization, retention and egress in bounded synthetic scopes. Continue signed native integrations when available. | [Checkpoint evidence](../privacy-checkpoint/README.md). Physical Android, macOS/iOS build and runtime, actual backup/transfer, maintained crypto and verified product wiring remain gates. |
| Native master Phase 2 · real camera and media | After storage review, prove native capture and permission handling, then pose assistance, Magic Import, original preservation and native media management as specified. Review each increment against V5 and the privacy boundary. | A tested storage path for the applicable platform, native permissions, preserved original hashes and review before real private records. |
| Native master Phase 3 · comparison and progress | Build comparison, charts, measurements, goals and chapters in Flutter against the accepted native media path. | Real capture/import and media prerequisites reviewed. Rendered and native verification per the product and V5 references. |
| Live identity and commerce · separate approval | Staging ownership and contracts, OAuth and verified identity, trusted writers, entitlements, receipt validation, idempotency and reconciliation. | D-03, D-04, D-07 and D-08b. Verify actual providers, rules and IAM, refunds, revocation and restore. |
| Later native master phases and launch | Deliver the remaining approved V1 scope in §10.1 order. Complete physical-device and localization review, operational budgets, release signing, support, privacy and a rollback drill. | Applicable [release gates](RELEASE_CHECKLIST.md) and founder approval. |
| Growth and enterprise scale | Use measured bottlenecks, workload thresholds and cost impact to evaluate scaling and advanced controls. | [Capacity triggers](SCALING_STRATEGY.md), owner, funding, recovery plan and privacy review. |

The [decision register](../decision-register.md) tracks separate policy, live-service and platform approvals. The showcase does not satisfy any production camera, media, comparison or commerce gate.
