# Managed infrastructure and scaling strategy

Start with the existing Firebase managed Auth and proposed Firestore account boundary. Add a trusted worker only for approved account/commerce responsibilities. Keep local data and processing on device. The initial private-data bottlenecks are native CPU/thermal and image/archive bounds, not cloud throughput.

## Capacity assumptions

Use scenarios of 1,000, 10,000 and 100,000 daily active accounts and three approved reads/day/account for modeling. Assume 5% of reads fall into a busy 15 minutes. Measure actual peaks, simultaneous sessions, read amplification, writes and vendor quotas in staging before setting limits. Estimate in-flight requests as arrival-rate × observed service time, and model incident and store-event bursts separately. [Cost model](INFRASTRUCTURE_COSTS.md)

## Proposed triggers for evaluation

| Evidence | Consider | Required proof and guard |
| --- | --- | --- |
| Staging p95 exceeds the budget or request/error metrics show repeat bottleneck at representative loads | Optimize queries and indexes, payload shape, quotas and concurrency first | Compare before/after latency and capacity with matching fixtures and environment. |
| Worker CPU, queue or vendor quota stays above ~70% of an approved limit during repeated busy intervals | Managed autoscaling, horizontal/stateless or vertical tuning, named per-user/API limits, backpressure and health-aware routing | Test expected peak, 2× peak and graceful shutdown. Establish per-vendor timeouts, circuit breaker if needed and budget approval. |
| Repeated reads are measured to be material to latency or cost | Bounded user-scoped account cache with TTL, invalidation and immediate sign-out cleanup where semantics permit. CDN for public immutable assets | Cache key includes identity/environment for regulated account data. No stale verification or plan grant. No CDN, Redis or remote cache for private records. |
| Durable jobs miss agreed recovery intervals or backlog grows after dependency errors | Durable queue, bounded retries, dedup, dead-letter and reconciliation. Native private media uses a local journal | Prove delivery/recovery, restart, cancellation and capacity. Only authorized remote work uses remote jobs. |
| Endpoint growth, resource abuse or compliance requires centralized control | Managed edge, rate limits, gateway/WAF, private connectivity and IaC | Assess bypass, service IAM, privacy, quotas and operating cost. Backend authorization still applies. |
| A tuned single-region system repeatedly misses approved availability or cost objectives | Evaluate data partitioning, multiregion, service decomposition, read replicas, advanced monitoring and SIEM | Evidence, reliability model and explicit approval including consistency, deletion/retention and incident ownership. |

Firestore comes with managed primitives. Connection pooling is out of scope for its client/service SDK. Re-evaluate when adopting a separately managed relational service. Keep workload-specific owner and trigger thresholds current after load testing. No paid or managed service changes are made under this addendum.
