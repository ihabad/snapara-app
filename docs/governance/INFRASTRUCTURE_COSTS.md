# Infrastructure cost assumptions

**Planning model.** No account/vendor quotes, new paid service or production configuration change is implied. Finance and the founder must approve region, quotas and explicit spending before creating billable infrastructure. Obtain dated official pricing and a vendor calculator export after the project, region and usage are chosen.

| Scenario | DAU | Assumed approved reads/month | 15-minute busy interval average | Raw response data/month at 2 KiB/read |
| --- | ---: | ---: | ---: | ---: |
| Pilot | 1,000 | 90,000 | 0.17 reads/s | 0.184 GB |
| Early public | 10,000 | 900,000 | 1.67 reads/s | 1.843 GB |
| Growth sensitivity | 100,000 | 9,000,000 | 16.67 reads/s | 18.432 GB |

Model reads as DAU × 3 × 30, and busy interval as DAU × 3 × 5% ÷ 900 seconds. These values exclude writes, protocol overhead, retries, account email, abuse, store notifications and logs. Add an explicit multi-fold burst sensitivity margin once real demand and quotas are measured. A media vault stays on device and therefore contributes no approved cloud storage or egress cost.

Track Firebase identity/billable auth events, Firestore reads/writes/index amplification, region and network egress, CPU/time and memory for approved trusted workers, bounded storage and telemetry retention, backups for expressly approved remote config/records, email/send quotas, store API and platform accounts, CI/signing/test device access and staffing. Start with local emulators and free or existing tools. Model base, burst and outage/retry cases, net cost per active account or verified transaction and termination/data export cost. Assign billing owner and per-environment allocation.

Before billable staging, agree a hard-action escalation policy and expected estimates, with notification thresholds proposed at 50%, 80% and 100% of approved budget. Review costs and quota headroom weekly during rollout. Billing alerts require operational follow-through and do not imply automatic spend caps. [Scaling triggers](SCALING_STRATEGY.md)
