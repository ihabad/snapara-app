# Snapara system design

## Observed repository

The dedicated local Git baseline is `6250a2e`. Windows/Android debugging, the local Flutter Auth controller, the Firebase rules emulator, and the 2B.1 synthetic showcase have executed evidence. The default app remains the existing Firebase bootstrap with its developer counter. Real account writers, production product routes, private storage services, store verification, native iOS execution and external operations are unverified or unimplemented.

| Directory | Observed role | In-scope direction |
| --- | --- | --- |
| `lib/app/` | Bootstrap composition and GoRouter | Root composition, session guard and app lifecycle hooks. |
| `lib/core/theme/`, `lib/core/widgets/` | V5 theme and reusable components | One UI system, shared failure semantics and consistent input behaviors. Shared domain behavior stays with its owning feature. |
| `lib/features/authentication/{data,presentation}/` | Repository interface, Firebase adapter, ChangeNotifier session gate | Isolate Firebase and token lifecycle. Add use-case or domain modules where dependencies justify them. |
| `lib/features/counter/` | Existing developer counter and in-memory data | Preserve based on scope. |
| `lib/features/showcase/` | Preview routes, sample interaction and fixtures in a separate local entry | Keep fixtures, provider marks and routes outside normal product access. |
| `lib/l10n/`, `android/`, `ios/` | Five ARBs, platform scaffolds and debug flavor | Platform adapters and build/package isolation. |
| `dev/firebase/`, `test/`, `integration_test/`, `test_driver/` | Loopback rules and tests, Flutter and Android evidence | Keep test identities separate and extend evidence by feature and platform. |

## Proposed boundaries

```mermaid
flowchart LR
    UI[Flutter UI] --> C[Feature controller]
    C --> U[Use cases and domain rules]
    U --> L[Private repository interface]
    L --> V[Local SQLCipher and encrypted media]
    V --> K[Device-protected keys]
    V --> X[Explicit user-selected backup or export]
    U --> A[Approved account repository]
    A --> I[Managed Firebase identity]
    A --> P[Allowlisted Firestore owner reads]
    W[Trusted account or commerce service] --> P
    S[Apple and Google store notifications] --> W
```

Inject service interfaces in the app composition root. Use one direction of dependencies toward the feature's contracts. Features request use cases and state updates through typed APIs. Only native adapters own key handles, file lifecycle and platform resources. The local repository result carries structured status, explicit cancellation and retry semantics. Separate DTO types keep private records out of account serialization. The showcase references neither private nor account repositories.

Retain Firebase Auth/Firestore for approved account data while traffic and requirements fit their managed primitives. A single managed trusted writer is the initial proposal for usernames and account state. A separate restricted identity or service scope handles store verification if approved. Compare any future alternative on authorization, transactional uniqueness, region, cost, portability and operator burden. Product records use the SQLCipher/media ADR. See [API security](API_SECURITY.md), [database design](DATABASE_DESIGN.md) and [scaling triggers](SCALING_STRATEGY.md).

At lifecycle boundaries, cancel stale requests by generation and UID. On background, lock or suspend private access per approved policy and redact app snapshots. On switch, close repository resources and drop decrypted buffers before opening the next partition. Restore durable work on process death only after account and operation revalidation. Test rotation, resize, back, resume, upgrade, low resources and invalidated credentials. Preserve verified originals and fail closed wherever state is ambiguous. Only stale-session rejection and limited UI lifecycle interactions have current local evidence.
