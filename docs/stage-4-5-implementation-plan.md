# Snapara Stage 4–5 Implementation Plan & Staging Prerequisites

Prepared after completing Stages 1–3 (`#2`, `#12`, `E3`, `#8`, `#9`, `E1`, `E4`, `#13`). No external cloud services, Cloud Functions, Play Console products, or billing infrastructure have been deployed or activated.

---

## Stage 4 — Staging Backend, App Check & Account Lifecycle (`#1`, `#3`, `#14`, `E2`)

### 4.1 Environment Separation (`dev` / `staging` / `production`)
- Keep three isolated Firebase projects:
  1. **Local Emulator (`demo-snapara-phase2a`)**: existing [firebase.json](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/dev/firebase/firebase.json) & [firestore.rules](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/dev/firebase/firestore.rules).
  2. **Staging (`snapara-staging-*`)**: dedicated Firebase Auth + Cloud Firestore + Cloud Functions Gen 2 (`nodejs20`), separate `applicationIdSuffix ".staging"` Android flavor and iOS bundle ID, separate Google Cloud API key restricted to staging package + SHA-1/SHA-256, synthetic tester accounts only.
  3. **Production (`snapara-app-6c224`)**: strictly locked until Stage 4 & 5 staging acceptance passes and founder approves deployment.
- Never upload private photographs, landmarks, weight/measurements, nutrition, sleep, activity, habit entries, journeys, `.snaparabak` archives, or local wrapping keys to Firebase.

### 4.2 Authoritative Firestore Schema, Rules & Account Boundary Sync
- Promote reviewed [firestore.rules](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/dev/firebase/firestore.rules) to staging/root `firebase/` config:
  - `/users/{uid}`: owner-only `get` when `verifiedOwner(uid)` & `activeProfile`; client `list`, `create`, `update`, `delete` = `false`. Fields limited to `status`, `plan`, `username`, `displayName`, `createdAt`, `updatedAt`.
  - `/entitlements/{uid}`: owner-only `get` when `verifiedOwner(uid)` & `activeAccount(uid)` & `validEntitlement`; client `list`/`write` = `false`.
  - `/purchaseBindings/{tokenHash}` (server-only): `allow read, write: if false;` (Admin SDK only, prevents cross-UID token replay).
  - `/deletionRequests/{uid}` (server-only / owner status read if approved): tracks idempotent account deletion state cleanly without exposing private data.
- Provision `/users/{uid}` and default `free` `/entitlements/{uid}` via an idempotent Cloud Function (Auth blocking function `beforeUserSignedIn` or HTTPS callable `ensureAccountProvisioned`) rather than client writes.
- Replace `PendingRemoteAccountBoundaryRepository` in a staging/prod factory wiring once `cloud_firestore` is approved and added, preserving offline fail-closed semantics (`remoteVerified` cached cleanly against D-05.1/D-07 offline windows).

### 4.3 Idempotent, Re-Authenticated Account Deletion (`E2`) & Legal URLs
- Add re-authentication step (`reauthenticateWithCredential` / fresh ID token `auth_time` within 5 minutes) before invoking Cloud Function `deleteUserAccount`:
  - Function behavior (idempotent):
    1. Revoke refresh tokens (`admin.auth().revokeRefreshTokens(uid)`).
    2. Delete `/users/{uid}`, `/entitlements/{uid}` (retain only legally required anonymized commerce audit token/ledger records decoupled from PII if required by tax/store policy, pending legal sign-off).
    3. If provider includes Sign in with Apple (`apple.com`), revoke Apple authorization token using Apple REST `/auth/revoke` with server-stored Sign in with Apple private key in Cloud Secret Manager.
    4. Delete Firebase Auth user (`admin.auth().deleteUser(uid)`).
- Failure & interruption semantics (`E2` & D-05.5):
  - **Remote first or two-phase confirmation:** Execute remote account deletion *after* confirmation and reauthentication, *before* wiping local vault irreversibly—OR preserve local encrypted vault intact until remote deletion returns confirmed success, then invoke local `eraseLocalVault()` so an offline/network/server failure never leaves the user with neither their remote account deleted nor their local recovery data intact (`deletedLocalOnlyBackendPending` only remains if user explicitly chooses local-only erase!).
  - Keep **Erase Local Vault Data** strictly separate from **Delete Account & Data**.
- External URLs (Google Play & App Store requirement):
  - Host HTTPS pages under `https://snapara.app/privacy`, `https://snapara.app/terms`, and `https://snapara.app/delete-account` (Play Store Data Safety external account-deletion request path) and link them from [about_support_page.dart](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/workspace/presentation/about_support_page.dart) using `https://` allowlist validation.

### 4.4 Firebase App Check Evaluation (Stage 2 Carryover to Staging)
- **Android:** `PlayIntegrity` provider (`firebase_app_check` paired with `firebase_core: ^5.2.0`, `firebase_auth: ^7.1.0`; verify exact compatible major version at time of approval); use `AndroidDebugProvider` only inside `localDebug` / internal test builds.
- **iOS:** `AppAttest` (`DeviceCheck` fallback for OS < 14).
- **Identity Platform / Auth prerequisites:** Verify Android package + SHA-256 in Play Console & Firebase Project Settings; link Google Cloud project to Play Console for Play Integrity API.
- **Quotas & Costs:** Play Integrity Standard tier provides `10,000` verdict calls/day free. App Check token TTL (1 hour default) minimizes calls (~1–3 per active user/day), zero extra cost below 10k DAU.
- **Legitimate-device caveats:** Uncertified/degoogled Android emulators fail Play Integrity strong checks; keep App Check **un-enforced (monitoring/metrics mode)** in staging until emulator/debug provider exemptions and Cloud Function rejection metrics are verified. Do not enable production enforcement without founder approval.

### 4.5 API Key Restrictions (`#3`)
- In Google Cloud Console -> Credentials: restrict the Android Firebase API key used in `android/app/google-services.json` strictly by package `app.snapara`, upload/Play App Signing SHA-1 & SHA-256 fingerprints, and API scope (Identity Toolkit, Firebase Installations, Token Service, App Check, Firestore).

---

## Stage 5 — Trusted Store Billing & Entitlement Protection (`#4`, `#6`)

### 5.1 Product Rules & Flagged Conflict Check
- **Authoritative founder rules preserved:**
  - **Free (`$0`):** 1 active journey (archived chapters retained), watermark on AutoMovie/Share exports, **Encrypted Backup & Recovery (`.snaparabak`) INCLUDED on Free & Pro** (D-05.6).
  - **Pro (`$9.99/month` or `$39.99/year`):** Unlimited active journeys, watermark-free Studio exports/reports.
- **Flagged Governance Conflict (per Stage 5 instruction):**
  - [AGENTS.md](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/AGENTS.md) and older Phase 1 docs list **5 launch locales** (`EN, ES, TH, ID, VI`), whereas founder UI requests added **Brazilian Portuguese (`PT-BR`)** (supported cleanly across all UI & ARBs). Founder to confirm `6` launch locales (`EN, ES, TH, ID, VI, PT-BR`) formally in master docs before store submission.
  - Keep **Free & Pro encrypted backup availability** identical across tiers per D-05.6 (never gate recovery behind Pro).

### 5.2 Store Architecture (Google Play Billing & Apple StoreKit 2)
- **Flutter layer:** Implement `StoreBillingRepository` behind [BillingRepository](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/billing/data/billing_repository.dart) (`in_app_purchase` + Play/StoreKit adapters once approved):
  - Display localized prices directly from Store `ProductDetails` (no hardcoded currency assumption outside fallbacks).
  - Attach privacy-preserving obfuscated account ID (`SHA-256(uid + serverSalt)` or opaque `accountBindingId` stored on `/users/{uid}`) as `obfuscatedAccountId` on Play Billing (`applicationUsername` / `appAccountToken` UUID on StoreKit 2). Never pass email or PII to Play/App Store APIs.
- **Server-side verification Cloud Functions (`Node.js 20`):**
  1. `verifyPurchaseAndAcknowledge`: validates Firebase ID token (`auth.uid`), sends `purchaseToken` (Android) or JWS `signedTransactionInfo` (iOS StoreKit 2) to Google Play Developer API `purchases.subscriptionsv2.get` / App Store Server API.
     - Checks transaction isn't already bound to a *different* UID (`/purchaseBindings/{hash}`) to block replay attacks (`#6`).
     - Acknowledges Android purchase server-side (`subscriptions.acknowledge`) only after transactional Firestore write succeeds.
     - Writes `/entitlements/{uid}` (`plan`, `status`, `validUntil`, `gracePeriodEndsAt`, `store`, `autoRenewing`, `verifiedAt`) atomically.
  2. `restorePurchases`: accepts current active store receipts/tokens cleanly for the signed-in UID (rejects stolen tokens bound to another UID unless conflict policy explicitly allows migration via authenticated support).
  3. **RTDN / App Store Server Notifications V2 webhooks:**
     - Google Pub/Sub push endpoint verified via OIDC service account JWT audience check -> processes renewals, cancellations, grace periods, account holds, pending/deferred purchases, refunds, and revocations idempotently.
     - Apple App Store Server Notifications V2 JWS signature verification against Apple Root CA G3 -> same normalized `/entitlements/{uid}` state machine.
- **Offline Entitlement Cache (`D-07`):**
  - Store signed/Keystore-sealed last verified `/entitlements/{uid}` snapshot locally with a bounded offline grace window (`validUntil` + short network tolerance, e.g. up to 7 days matching `D-05.1`, never overriding an explicit `revoked`/`expired` status after reconnection and never using wall clock forward/backward jumps to gain free Pro!).
  - Crucially: expiration/revocation only downgrades to `free` (1 active journey cap on *new* journeys, subtle watermark on *new* exports) — **never** deletes existing photos, archived journeys, or `.snaparabak` recovery!

---

## Staging Infrastructure Prerequisites & Estimated Monthly Costs

1. **Prerequisites requiring founder approval before activation:**
   - Dedicated Google Cloud / Firebase staging project & Blaze pay-as-you-go billing account (required for Cloud Functions + Pub/Sub RTDN + Play Developer API outbound calls).
   - Google Play Console developer account (`app.snapara`), Play App Signing upload keystore, internal test track + configured subscription SKUs (`snapara_pro_monthly`, `snapara_pro_annual`), and Play Developer API service account with `View financial data / Manage orders` permissions.
   - Apple Developer Program account (`app.snapara` iOS Bundle ID), App Store Connect In-App Purchase subscriptions + App Store Server API `.p8` key + Sign in with Apple `.p8` key.
   - Domain DNS & TLS hosting (`https://snapara.app/privacy`, `/terms`, `/delete-account`).
   - Dependency additions requiring separate approval: `cloud_firestore`, `cloud_functions`, `firebase_app_check`, `in_app_purchase`, `url_launcher`.

2. **Estimated Staging / Early Production Managed-Service Costs (Baseline):**
   - **Firebase Auth:** Free up to `50,000` MAU (`$0/mo` staging & early launch).
   - **Firebase App Check (Play Integrity / App Attest):** `$0/mo` up to `10,000` integrity requests/day.
   - **Cloud Firestore + Cloud Functions + Pub/Sub (Blaze Plan):** Typically `< $1–$5/mo` in staging/early beta (within free tier `2M` function invocations, `50k` reads/day, `20k` writes/day); cost scales linearly only with active billing/auth sync events since **zero photos/media or health logs ever touch Firestore/Storage**.
   - **Play Console / Apple Developer registrations:** `$25` one-time (Google Play) + `$99/year` (Apple Developer).
