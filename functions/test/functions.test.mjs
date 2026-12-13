import assert from 'node:assert/strict';
import test from 'node:test';
import {
  CallableRejection,
  computeObfuscatedAccountId,
  deleteUserAccountHandler,
  ensureAccountProvisionedHandler,
} from '../src/accountLifecycle.js';
import {
  hashPurchaseToken,
  normalizePlaySubscriptionState,
  playRtdnWebhookHandler,
  restorePlayPurchasesHandler,
  verifyPlaySubscriptionHandler,
} from '../src/playBilling.js';
import {
  ANDROID_PUBLISHER_BASE_URL,
  ANDROID_PUBLISHER_SCOPE,
  createPlayDeveloperApiClient,
  createPubSubOidcVerifier,
} from '../src/googlePlayClient.js';

function createFakeDb() {
  const store = new Map();

  function key(collection, id) {
    return `${collection}/${id}`;
  }

  function clone(value) {
    if (value === null || typeof value !== 'object') return value;
    if (value instanceof Date) return new Date(value.getTime());
    if (Array.isArray(value)) return value.map(clone);
    const out = {};
    for (const [k, v] of Object.entries(value)) {
      out[k] = clone(v);
    }
    return out;
  }

  function makeRef(collection, id) {
    return {
      collection,
      id,
      path: key(collection, id),
      async get() {
        const data = store.get(key(collection, id));
        return {
          exists: data !== undefined,
          data: () => (data === undefined ? undefined : clone(data)),
        };
      },
      async set(data, options = {}) {
        const k = key(collection, id);
        if (options.merge && store.has(k)) {
          store.set(k, { ...store.get(k), ...clone(data) });
        } else {
          store.set(k, clone(data));
        }
      },
      async delete() {
        store.delete(key(collection, id));
      },
    };
  }

  return {
    store,
    collection(name) {
      return {
        doc(id) {
          return makeRef(name, id);
        },
        where(field, op, value) {
          assert.equal(op, '==');
          return {
            async get() {
              const docs = [];
              for (const [fullKey, docData] of store.entries()) {
                if (fullKey.startsWith(`${name}/`) && docData?.[field] === value) {
                  const id = fullKey.slice(name.length + 1);
                  docs.push({
                    id,
                    ref: makeRef(name, id),
                    data: () => clone(docData),
                  });
                }
              }
              return { docs };
            },
          };
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        get: (ref) => ref.get(),
        set: (ref, data, options) => ref.set(data, options),
        delete: (ref) => ref.delete(),
      };
      return fn(tx);
    },
    batch() {
      const ops = [];
      return {
        delete(ref) {
          ops.push(() => ref.delete());
        },
        set(ref, data, options) {
          ops.push(() => ref.set(data, options));
        },
        async commit() {
          for (const op of ops) await op();
        },
      };
    },
  };
}

const nowMs = () => Date.UTC(2026, 11, 13, 0, 0, 0);
const nowSec = () => Math.floor(nowMs() / 1000);
const serverTimestamp = () => new Date(nowMs());
const timestampFromMillis = (ms) => new Date(ms);

function verifiedAuth(uid = 'uid-owner-123', provider = 'password', authTimeOffset = 30) {
  return {
    uid,
    token: {
      email_verified: true,
      auth_time: nowSec() - authTimeOffset,
      firebase: { sign_in_provider: provider },
    },
  };
}

test('ensureAccountProvisioned provisions allowlisted user, free entitlement, and obfuscated ID idempotently', async () => {
  const db = createFakeDb();
  const res1 = await ensureAccountProvisionedHandler({
    auth: verifiedAuth('uid-prov-1'),
    data: { displayName: '  Alex Rivera  ', username: 'Alex_Fit!' },
    db,
    serverTimestamp,
    obfuscationSalt: 'unit-test-salt',
  });
  assert.equal(res1.status, 'active');
  assert.equal(res1.plan, 'free');
  assert.equal(res1.displayName, 'Alex Rivera');
  assert.equal(res1.username, 'alex_fit');
  assert.equal(res1.obfuscatedAccountId, computeObfuscatedAccountId('uid-prov-1', 'unit-test-salt'));

  const userDoc = db.store.get('users/uid-prov-1');
  assert.deepEqual(
    Object.keys(userDoc).sort(),
    ['createdAt', 'displayName', 'status', 'updatedAt', 'username'],
  );
  const entDoc = db.store.get('entitlements/uid-prov-1');
  assert.deepEqual(Object.keys(entDoc).sort(), ['plan', 'verifiedAt']);

  // Calling again refuses suspended/deletionPending accounts cleanly.
  db.store.set('users/uid-prov-1', { ...userDoc, status: 'suspended' });
  await assert.rejects(
    () => ensureAccountProvisionedHandler({
      auth: verifiedAuth('uid-prov-1'),
      db,
      serverTimestamp,
      obfuscationSalt: 'unit-test-salt',
    }),
    (e) => e instanceof CallableRejection && e.code === 'permission-denied',
  );
});

test('deleteUserAccount requires fresh reauth, revokes tokens/Apple, anonymizes bindings, and deletes user records idempotently', async () => {
  const db = createFakeDb();
  await ensureAccountProvisionedHandler({
    auth: verifiedAuth('uid-del-1', 'apple.com'),
    db,
    serverTimestamp,
  });
  db.store.set('purchaseBindings/hash-1', {
    uid: 'uid-del-1',
    productId: 'snapara_pro_monthly',
  });

  const revoked = [];
  const deleted = [];
  const appleRevoked = [];
  const authAdmin = {
    revokeRefreshTokens: async (uid) => revoked.push(uid),
    deleteUser: async (uid) => deleted.push(uid),
  };

  // Stale auth_time (> 5 minutes) must fail closed.
  await assert.rejects(
    () => deleteUserAccountHandler({
      auth: verifiedAuth('uid-del-1', 'apple.com', 600),
      authAdmin,
      db,
      nowSeconds: nowSec,
      serverTimestamp,
    }),
    (e) => e instanceof CallableRejection && e.code === 'failed-precondition',
  );
  assert.equal(db.store.has('users/uid-del-1'), true);

  // Fresh reauth completes deletion cleanly.
  const out = await deleteUserAccountHandler({
    auth: verifiedAuth('uid-del-1', 'apple.com', 15),
    authAdmin,
    db,
    revokeAppleToken: async (uid) => appleRevoked.push(uid),
    nowSeconds: nowSec,
    serverTimestamp,
  });
  assert.deepEqual(out, { deleted: true, uidDeleted: true });
  assert.deepEqual(appleRevoked, ['uid-del-1']);
  assert.deepEqual(revoked, ['uid-del-1']);
  assert.deepEqual(deleted, ['uid-del-1']);
  assert.equal(db.store.has('users/uid-del-1'), false);
  assert.equal(db.store.has('entitlements/uid-del-1'), false);
  assert.equal(db.store.has('billingState/uid-del-1'), false);
  assert.match(db.store.get('purchaseBindings/hash-1').uid, /^deleted:/);

  // Idempotent retry when Auth user was already removed.
  const retry = await deleteUserAccountHandler({
    auth: verifiedAuth('uid-del-1', 'apple.com', 10),
    authAdmin: {
      revokeRefreshTokens: async () => {
        throw Object.assign(new Error('gone'), { code: 'auth/user-not-found' });
      },
      deleteUser: async () => {
        throw Object.assign(new Error('gone'), { code: 'auth/user-not-found' });
      },
    },
    db,
    nowSeconds: nowSec,
    serverTimestamp,
  });
  assert.deepEqual(retry, { deleted: true, uidDeleted: true });
});

test('verifyPlaySubscription binds token to UID, prevents cross-UID replay, acknowledges once, and handles restore/RTDN', async () => {
  const db = createFakeDb();
  const salt = 'play-test-salt';
  await ensureAccountProvisionedHandler({
    auth: verifiedAuth('uid-buyer-1'),
    db,
    serverTimestamp,
    obfuscationSalt: salt,
  });
  await ensureAccountProvisionedHandler({
    auth: verifiedAuth('uid-attacker-2'),
    db,
    serverTimestamp,
    obfuscationSalt: salt,
  });

  const acked = [];
  const futureExpiry = new Date(nowMs() + 30 * 86_400_000).toISOString();
  let currentSub = {
    subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE',
    acknowledgementState: 'ACKNOWLEDGEMENT_STATE_PENDING',
    externalAccountIdentifiers: {
      obfuscatedExternalAccountId: computeObfuscatedAccountId('uid-buyer-1', salt),
    },
    lineItems: [
      {
        expiryTime: futureExpiry,
        autoRenewingPlan: { autoRenewEnabled: true },
      },
    ],
  };

  const playApi = {
    getSubscriptionV2: async () => currentSub,
    acknowledgeSubscription: async (args) => acked.push(args.purchaseToken),
  };

  const token = 'play-token-secret-123456';
  const result = await verifyPlaySubscriptionHandler({
    auth: verifiedAuth('uid-buyer-1'),
    data: {
      productId: 'snapara_pro_annual',
      purchaseToken: token,
      packageName: 'app.snapara',
    },
    db,
    playApi,
    obfuscationSalt: salt,
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(result.plan, 'pro');
  assert.equal(result.autoRenewing, true);
  assert.deepEqual(acked, [token]);
  assert.equal(db.store.get('entitlements/uid-buyer-1').plan, 'pro');

  // Replay attempt from another UID must fail closed.
  await assert.rejects(
    () => verifyPlaySubscriptionHandler({
      auth: verifiedAuth('uid-attacker-2'),
      data: {
        productId: 'snapara_pro_annual',
        purchaseToken: token,
        packageName: 'app.snapara',
      },
      db,
      playApi,
      obfuscationSalt: salt,
      nowMs,
      serverTimestamp,
      timestampFromMillis,
    }),
    (e) => e instanceof CallableRejection && e.code === 'permission-denied',
  );
  assert.equal(db.store.get('entitlements/uid-attacker-2').plan, 'free');

  // Restore purchases skips foreign tokens and restores valid owner plan.
  const restored = await restorePlayPurchasesHandler({
    auth: verifiedAuth('uid-buyer-1'),
    data: {
      purchases: [
        { productId: 'snapara_pro_annual', purchaseToken: token, packageName: 'app.snapara' },
      ],
    },
    db,
    playApi,
    obfuscationSalt: salt,
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(restored.plan, 'pro');

  // RTDN rejects missing/invalid OIDC bearer token, then processes revocation cleanly and deduplicates.
  const payloadB64 = Buffer.from(
    JSON.stringify({
      packageName: 'app.snapara',
      subscriptionNotification: { notificationType: 12, purchaseToken: token },
    }),
  ).toString('base64');

  const unauthRes = await playRtdnWebhookHandler({
    headers: {},
    body: { message: { messageId: 'evt-1', data: payloadB64 } },
    db,
    playApi,
    verifyPubSubJwt: async () => ({}),
    expectedAudience: 'https://rtdn.snapara.test',
    expectedServiceAccount: 'pubsub@snapara.iam.gserviceaccount.com',
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(unauthRes.status, 401);

  currentSub = {
    subscriptionState: 'SUBSCRIPTION_STATE_REVOKED',
    acknowledgementState: 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED',
    lineItems: [{ expiryTime: new Date(nowMs() - 1000).toISOString() }],
  };

  const validRtdn = await playRtdnWebhookHandler({
    headers: { authorization: 'Bearer oidc-ok' },
    body: { message: { messageId: 'evt-1', data: payloadB64 } },
    db,
    playApi,
    verifyPubSubJwt: async () => ({
      email_verified: true,
      aud: 'https://rtdn.snapara.test',
      email: 'pubsub@snapara.iam.gserviceaccount.com',
    }),
    expectedAudience: 'https://rtdn.snapara.test',
    expectedServiceAccount: 'pubsub@snapara.iam.gserviceaccount.com',
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(validRtdn.status, 200);
  assert.equal(validRtdn.body.plan, 'free');
  assert.equal(db.store.get('entitlements/uid-buyer-1').plan, 'free');

  // Re-delivering same messageId deduplicates cleanly.
  const dupRtdn = await playRtdnWebhookHandler({
    headers: { authorization: 'Bearer oidc-ok' },
    body: { message: { messageId: 'evt-1', data: payloadB64 } },
    db,
    playApi,
    verifyPubSubJwt: async () => ({
      email_verified: true,
      aud: 'https://rtdn.snapara.test',
      email: 'pubsub@snapara.iam.gserviceaccount.com',
    }),
    expectedAudience: 'https://rtdn.snapara.test',
    expectedServiceAccount: 'pubsub@snapara.iam.gserviceaccount.com',
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(dupRtdn.body.deduplicated, true);
  assert.equal(hashPurchaseToken(token).length, 64);

  const grace = normalizePlaySubscriptionState({
    subscriptionState: 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
    lineItems: [{ expiryTime: futureExpiry }],
  }, nowMs());
  assert.equal(grace.plan, 'pro');

  const hold = normalizePlaySubscriptionState({
    subscriptionState: 'SUBSCRIPTION_STATE_ON_HOLD',
    lineItems: [{ expiryTime: futureExpiry }],
  }, nowMs());
  assert.equal(hold.plan, 'free');
});

test('createPlayDeveloperApiClient and createPubSubOidcVerifier fail closed until configured and wire subscriptionsv2/acknowledge/RTDN cleanly', async () => {
  const unconfiguredClient = createPlayDeveloperApiClient({ env: {} });
  await assert.rejects(
    () => unconfiguredClient.getSubscriptionV2({
      packageName: 'app.snapara.staging',
      purchaseToken: 'tok-unconfigured-1',
    }),
    (e) => e instanceof CallableRejection && e.code === 'failed-precondition',
  );
  await assert.rejects(
    () => unconfiguredClient.acknowledgeSubscription({
      packageName: 'app.snapara.staging',
      productId: 'snapara_pro_monthly',
      purchaseToken: 'tok-unconfigured-1',
    }),
    (e) => e instanceof CallableRejection && e.code === 'failed-precondition',
  );

  const disabledVerifier = createPubSubOidcVerifier({ env: {} });
  await assert.rejects(
    () => disabledVerifier('oidc-token', 'https://rtdn.snapara.test'),
    /OIDC verifier not configured/,
  );

  const db = createFakeDb();
  await ensureAccountProvisionedHandler({
    auth: verifiedAuth('uid-staging-1'),
    data: { displayName: 'Staging Member' },
    db,
    serverTimestamp,
    obfuscationSalt: 'staging-salt-value',
  });

  const calls = [];
  const futureExpiry = new Date(nowMs() + 30 * 86_400_000).toISOString();
  let subPayload = {
    subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE',
    acknowledgementState: 'ACKNOWLEDGEMENT_STATE_PENDING',
    externalAccountIdentifiers: {
      obfuscatedExternalAccountId: computeObfuscatedAccountId(
        'uid-staging-1',
        'staging-salt-value',
      ),
    },
    lineItems: [
      {
        expiryTime: futureExpiry,
        autoRenewingPlan: { autoRenewEnabled: true },
      },
    ],
  };

  const playApi = createPlayDeveloperApiClient({
    env: { SNAPARA_PLAY_BILLING_ENABLED: 'true' },
    authClientFactory: async ({ scopes }) => {
      assert.deepEqual(scopes, [ANDROID_PUBLISHER_SCOPE]);
      return {
        getAccessToken: async () => ({ token: 'stub-oauth-access-token' }),
      };
    },
    fetchImpl: async (url, init) => {
      calls.push({ url, method: init.method, auth: init.headers.authorization });
      if (init.method === 'POST') {
        return new Response(null, { status: 204 });
      }
      if (url.includes('missing-tok')) {
        return new Response(JSON.stringify({ error: { code: 404 } }), {
          status: 404,
        });
      }
      if (url.includes('error-503')) {
        return new Response('unavailable', { status: 503 });
      }
      return new Response(JSON.stringify(subPayload), {
        status: 200,
        headers: { 'content-type': 'application/json' },
      });
    },
  });

  const verified = await verifyPlaySubscriptionHandler({
    auth: verifiedAuth('uid-staging-1'),
    data: {
      productId: 'snapara_pro_monthly',
      purchaseToken: 'tok-staging-monthly-1',
      packageName: 'app.snapara.staging',
    },
    db,
    playApi,
    obfuscationSalt: 'staging-salt-value',
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(verified.plan, 'pro');
  assert.equal(calls.length, 2);
  assert.equal(
    calls[0].url,
    `${ANDROID_PUBLISHER_BASE_URL}/applications/app.snapara.staging/purchases/subscriptionsv2/tokens/tok-staging-monthly-1`,
  );
  assert.equal(calls[0].auth, 'Bearer stub-oauth-access-token');
  assert.equal(
    calls[1].url,
    `${ANDROID_PUBLISHER_BASE_URL}/applications/app.snapara.staging/purchases/subscriptions/snapara_pro_monthly/tokens/tok-staging-monthly-1:acknowledge`,
  );
  assert.equal(calls[1].method, 'POST');

  await assert.rejects(
    () => playApi.getSubscriptionV2({
      packageName: 'app.snapara.staging',
      purchaseToken: 'missing-tok-1234',
    }),
    (e) => e instanceof CallableRejection && e.code === 'not-found',
  );
  await assert.rejects(
    () => playApi.getSubscriptionV2({
      packageName: 'app.snapara.staging',
      purchaseToken: 'error-503-token',
    }),
    (e) => e instanceof CallableRejection && e.code === 'unavailable',
  );

  subPayload = {
    subscriptionState: 'SUBSCRIPTION_STATE_EXPIRED',
    acknowledgementState: 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED',
    lineItems: [{ expiryTime: new Date(nowMs() - 60_000).toISOString() }],
  };

  const oidcVerifier = createPubSubOidcVerifier({
    env: {
      SNAPARA_RTDN_ENABLED: 'true',
      SNAPARA_RTDN_AUDIENCE: 'https://rtdn.snapara.staging',
      SNAPARA_RTDN_SERVICE_ACCOUNT: 'pubsub-rtdn@snapara-staging.iam.gserviceaccount.com',
    },
    oauthClient: {
      async verifyIdToken({ idToken, audience }) {
        assert.equal(audience, 'https://rtdn.snapara.staging');
        if (idToken === 'bad-issuer') {
          return { getPayload: () => ({ iss: 'https://evil.example', email_verified: true }) };
        }
        return {
          getPayload: () => ({
            iss: 'https://accounts.google.com',
            aud: audience,
            email: 'pubsub-rtdn@snapara-staging.iam.gserviceaccount.com',
            email_verified: true,
          }),
        };
      },
    },
  });

  const rtdnBody = {
    message: {
      messageId: 'evt-staging-1',
      data: Buffer.from(
        JSON.stringify({
          packageName: 'app.snapara.staging',
          subscriptionNotification: {
            notificationType: 13,
            purchaseToken: 'tok-staging-monthly-1',
          },
        }),
      ).toString('base64'),
    },
  };

  const badIssuerRes = await playRtdnWebhookHandler({
    headers: { authorization: 'Bearer bad-issuer' },
    body: rtdnBody,
    db,
    playApi,
    verifyPubSubJwt: oidcVerifier,
    expectedAudience: 'https://rtdn.snapara.staging',
    expectedServiceAccount: 'pubsub-rtdn@snapara-staging.iam.gserviceaccount.com',
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(badIssuerRes.status, 403);

  const okRtdnRes = await playRtdnWebhookHandler({
    headers: { authorization: 'Bearer valid-oidc' },
    body: rtdnBody,
    db,
    playApi,
    verifyPubSubJwt: oidcVerifier,
    expectedAudience: 'https://rtdn.snapara.staging',
    expectedServiceAccount: 'pubsub-rtdn@snapara-staging.iam.gserviceaccount.com',
    nowMs,
    serverTimestamp,
    timestampFromMillis,
  });
  assert.equal(okRtdnRes.status, 200);
  assert.equal(okRtdnRes.body.plan, 'free');
  assert.equal(db.store.get('entitlements/uid-staging-1').plan, 'free');
});
