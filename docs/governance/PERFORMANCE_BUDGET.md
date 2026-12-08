# Performance budget and service objectives

The numbers below are initial engineering targets for founder and release-owner review. They are neither measured results nor policies that alter the product. Record baselines and adjust on representative hardware before release. The current Android debug screenshot and cold-launch commands are functional smoke evidence only. There is no physical-device or production performance baseline.

| Surface | Proposed budget | Measurement |
| --- | --- | --- |
| Cold app start | p95 ≤ 2.5 seconds to usable first screen on the declared lower-end supported device | Profile/release signed build, at least 30 cold launches per representative class, fixed scenario and toolchain. Record p50/p95 and errors. Track auth hydration separately. |
| Scroll, navigation and camera overlay | p95 UI and raster frame work fits 16.7 ms at 60 Hz. <1% missed frames as an initial target | Flutter frame timeline and native presentation timing. Run long lists, comparisons and actual camera. Use refresh-rate-aware analysis on faster devices. |
| Memory and images | Set initial thumbnail cache target ≤ 32 MiB and decode only visible/bounded prefetch at display size. No monotonic growth across 20 open/close cycles | Profile Dart and native heaps, byte buffers and native camera/codec lifecycle. Record peak RSS/PSS and OS pressure diagnostics per device. |
| Private store | p95 first timeline page ≤ 150 ms on representative local fixture; query and memory stay bounded as history grows | Synthetic encrypted DB with common and large history, cold/warm query, small page and evidence from SQLite plan. |
| Media work | Bound queues and parallelism, keep expensive work off UI isolate, user-visible progress and cancellation on long operations | Time to first preview, import and render throughput, frame timing, memory, storage headroom and battery/thermal trend over ≥15 minutes. Initial duration budget set after first native baseline. |
| Approved account backend | Monthly availability objective 99.9%, p95 authenticated reads ≤ 400 ms from defined test region, error rate <1% while deps healthy | Staging load and controlled outage paths, then privacy-approved SLIs separating app/account issuer dependency failure. |
| Crash/incident | Initial crash-free session objective ≥ 99.8% once privacy-approved capture exists, report sustained user-impacting error and cost/saturation anomalies | Establish safe denominator, sparse signals, sample and retention policy, alert owner and test input. No metrics collector enabled by this document. |

Measure startup, image decode and viewport memory, native camera and video, DB queries, battery and thermal behavior on real lower-end Android and supported iOS. Use bounded thumbnail generation, lazy pages, cancellation and backpressure. Separate developer emulator warnings from the release dataset. Regressions require fixes or a documented release risk decision in the [release checklist](RELEASE_CHECKLIST.md).
