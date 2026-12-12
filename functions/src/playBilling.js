import { createHash } from 'node:crypto';
import {
  CallableRejection,
  assertVerifiedCaller,
  computeObfuscatedAccountId,
} from './accountLifecycle.js';

export const ALLOWED_PLAY_PRODUCT_IDS = new Set([
  'snapara_pro_monthly',
  'snapara_pro_annual',
]);

export const ALLOWED_ANDROID_PACKAGES = new Set([
  'app.snapara',
  'app.snapara.staging',
  'app.snapara.local',
]);

const ACTIVE_PLAY_STATES = new Set([
  'SUBSCRIPTION_STATE_ACTIVE',
  'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
  'SUBSCRIPTION_STATE_CANCELED',
]);

export function hashPurchaseToken(purchaseToken) {
  return createHash('sha256').update(purchaseToken).digest('hex');
}

export function normalizePlaySubscriptionState(playSub, nowMs = Date.now()) {
  const lineItems = Array.isArray(playSub?.lineItems) ? playSub.lineItems : [];
  const primary = lineItems[0] ?? {};
  const state = typeof playSub?.subscriptionState === 'string'
    ? playSub.subscriptionState
    : 'SUBSCRIPTION_STATE_UNSPECIFIED';
  const expiryIso = primary.expiryTime;
  const expiryMs = typeof expiryIso === 'string' ? Date.parse(expiryIso) : Number.NaN;
  const hasFutureExpiry = Number.isFinite(expiryMs) && expiryMs > nowMs;
  const autoRenewing = Boolean(primary.autoRenewingPlan?.autoRenewEnabled);
  const acknowledgementState = playSub?.acknowledgementState ?? 'ACKNOWLEDGEMENT_STATE_UNSPECIFIED';
  const obfuscatedExternalAccountId =
    playSub?.externalAccountIdentifiers?.obfuscatedExternalAccountId ?? null;

  const isEntitled = ACTIVE_PLAY_STATES.has(state) && hasFutureExpiry;
  return {
    plan: isEntitled ? 'pro' : 'free',
    status: state,
    validUntilMs: isEntitled ? expiryMs : null,
    autoRenewing,
    needsAcknowledge:
      isEntitled && acknowledgementState === 'ACKNOWLEDGEMENT_STATE_PENDING',
    obfuscatedExternalAccountId,
  };
}

export async function verifyPlaySubscriptionHandler({
  auth,
  data = {},
  db,
  playApi,
  obfuscationSalt,
  nowMs = () => Date.now(),
  serverTimestamp,
  timestampFromMillis,
}) {
  const caller = assertVerifiedCaller(auth);
  const { uid } = caller;
  const productId = validateProductId(data.productId);
  const purchaseToken = validatePurchaseToken(data.purchaseToken);
  const packageName = validatePackageName(data.packageName);

  const playSub = await playApi.getSubscriptionV2({ packageName, purchaseToken });
  const normalized = normalizePlaySubscriptionState(playSub, nowMs());
  const expectedObfuscated = computeObfuscatedAccountId(uid, obfuscationSalt);
  if (
    normalized.obfuscatedExternalAccountId &&
    normalized.obfuscatedExternalAccountId !== expectedObfuscated
  ) {
    throw new CallableRejection(
      'permission-denied',
      'Purchase account identifier mismatch.',
    );
  }

  const tokenHash = hashPurchaseToken(purchaseToken);
  const bindingRef = db.collection('purchaseBindings').doc(tokenHash);
  const entRef = db.collection('entitlements').doc(uid);
  const billingRef = db.collection('billingState').doc(uid);
  const userRef = db.collection('users').doc(uid);

  await db.runTransaction(async (tx) => {
    const [bindingSnap, userSnap] = await Promise.all([
      tx.get(bindingRef),
      tx.get(userRef),
    ]);
    if (!userSnap.exists || userSnap.data()?.status !== 'active') {
      throw new CallableRejection('permission-denied', 'Account is not active.');
    }
    if (bindingSnap.exists && bindingSnap.data()?.uid !== uid) {
      throw new CallableRejection(
        'permission-denied',
        'Purchase token is already bound to a different account.',
      );
    }

    const now = serverTimestamp();
    tx.set(
      bindingRef,
      {
        uid,
        store: 'google_play',
        packageName,
        productId,
        status: normalized.status,
        updatedAt: now,
      },
      { merge: true },
    );

    const entitlementDoc = {
      plan: normalized.plan,
      verifiedAt: now,
      ...(normalized.validUntilMs != null
        ? { validUntil: timestampFromMillis(normalized.validUntilMs) }
        : {}),
    };
    tx.set(entRef, entitlementDoc);

    tx.set(
      billingRef,
      {
        obfuscatedAccountId: expectedObfuscated,
        plan: normalized.plan,
        status: normalized.status,
        productId,
        store: 'google_play',
        autoRenewing: normalized.autoRenewing,
        validUntilMs: normalized.validUntilMs,
        verifiedAt: now,
      },
      { merge: true },
    );
  });

  if (normalized.needsAcknowledge) {
    await playApi.acknowledgeSubscription({
      packageName,
      productId,
      purchaseToken,
    });
  }

  return {
    plan: normalized.plan,
    status: normalized.status,
    validUntilMs: normalized.validUntilMs,
    autoRenewing: normalized.autoRenewing,
  };
}

export async function restorePlayPurchasesHandler({
  auth,
  data = {},
  db,
  playApi,
  obfuscationSalt,
  nowMs = () => Date.now(),
  serverTimestamp,
  timestampFromMillis,
}) {
  assertVerifiedCaller(auth);
  const rawPurchases = Array.isArray(data.purchases) ? data.purchases : [];
  if (rawPurchases.length > 10) {
    throw new CallableRejection('invalid-argument', 'Too many purchase entries.');
  }

  let bestPro = null;
  let sawRejectedForeign = false;
  for (const item of rawPurchases) {
    if (!item || typeof item !== 'object') continue;
    try {
      const verified = await verifyPlaySubscriptionHandler({
        auth,
        data: {
          productId: item.productId,
          purchaseToken: item.purchaseToken,
          packageName: item.packageName,
        },
        db,
        playApi,
        obfuscationSalt,
        nowMs,
        serverTimestamp,
        timestampFromMillis,
      });
      if (verified.plan === 'pro') {
        if (!bestPro || (verified.validUntilMs ?? 0) > (bestPro.validUntilMs ?? 0)) {
          bestPro = verified;
        }
      }
    } catch (error) {
      if (error instanceof CallableRejection && error.code === 'permission-denied') {
        sawRejectedForeign = true;
        continue;
      }
      throw error;
    }
  }

  if (bestPro) {
    return bestPro;
  }
  if (sawRejectedForeign && rawPurchases.length > 0) {
    throw new CallableRejection(
      'permission-denied',
      'No verified subscriptions belonging to this account were found.',
    );
  }
  return {
    plan: 'free',
    status: 'NO_ACTIVE_SUBSCRIPTION',
    validUntilMs: null,
    autoRenewing: false,
  };
}

export async function playRtdnWebhookHandler({
  headers = {},
  body = {},
  db,
  playApi,
  verifyPubSubJwt,
  expectedAudience,
  expectedServiceAccount,
  nowMs = () => Date.now(),
  serverTimestamp,
  timestampFromMillis,
}) {
  const authHeader = headers.authorization ?? headers.Authorization ?? '';
  const bearerMatch = /^Bearer\s+(.+)$/i.exec(String(authHeader).trim());
  if (!bearerMatch) {
    return { status: 401, body: { error: 'Missing bearer token' } };
  }

  let claims;
  try {
    claims = await verifyPubSubJwt(bearerMatch[1], expectedAudience);
  } catch {
    return { status: 403, body: { error: 'Invalid OIDC token' } };
  }
  if (
    claims?.email_verified !== true ||
    claims?.aud !== expectedAudience ||
    (expectedServiceAccount && claims?.email !== expectedServiceAccount)
  ) {
    return { status: 403, body: { error: 'Unauthorized publisher identity' } };
  }

  const message = body?.message;
  const messageId = typeof message?.messageId === 'string' ? message.messageId.trim() : '';
  const encodedData = typeof message?.data === 'string' ? message.data : '';
  if (!messageId || !encodedData) {
    return { status: 400, body: { error: 'Malformed Pub/Sub envelope' } };
  }

  let decoded;
  try {
    decoded = JSON.parse(Buffer.from(encodedData, 'base64').toString('utf8'));
  } catch {
    return { status: 400, body: { error: 'Malformed notification payload' } };
  }

  const subNotice = decoded?.subscriptionNotification;
  const packageName = decoded?.packageName;
  const purchaseToken = subNotice?.purchaseToken;
  if (
    !subNotice ||
    !ALLOWED_ANDROID_PACKAGES.has(packageName) ||
    typeof purchaseToken !== 'string' ||
    purchaseToken.length === 0
  ) {
    return { status: 204, body: { ignored: true } };
  }

  const tokenHash = hashPurchaseToken(purchaseToken);
  const eventRef = db.collection('rtdnEvents').doc(messageId);
  const bindingRef = db.collection('purchaseBindings').doc(tokenHash);

  const alreadyProcessed = await db.runTransaction(async (tx) => {
    const existing = await tx.get(eventRef);
    if (existing.exists) return true;
    tx.set(eventRef, {
      tokenHash,
      notificationType: subNotice.notificationType ?? null,
      receivedAt: serverTimestamp(),
    });
    return false;
  });

  if (alreadyProcessed) {
    return { status: 200, body: { deduplicated: true } };
  }

  const bindingSnap = await bindingRef.get();
  if (!bindingSnap.exists) {
    return { status: 202, body: { unbound: true } };
  }
  const boundUid = bindingSnap.data()?.uid;
  if (typeof boundUid !== 'string' || boundUid.startsWith('deleted:')) {
    return { status: 200, body: { skippedDeletedAccount: true } };
  }

  const playSub = await playApi.getSubscriptionV2({ packageName, purchaseToken });
  const normalized = normalizePlaySubscriptionState(playSub, nowMs());

  const userRef = db.collection('users').doc(boundUid);
  const entRef = db.collection('entitlements').doc(boundUid);
  const billingRef = db.collection('billingState').doc(boundUid);

  await db.runTransaction(async (tx) => {
    const userSnap = await tx.get(userRef);
    if (!userSnap.exists || userSnap.data()?.status !== 'active') {
      return;
    }
    const now = serverTimestamp();
    tx.set(entRef, {
      plan: normalized.plan,
      verifiedAt: now,
      ...(normalized.validUntilMs != null
        ? { validUntil: timestampFromMillis(normalized.validUntilMs) }
        : {}),
    });
    tx.set(
      billingRef,
      {
        plan: normalized.plan,
        status: normalized.status,
        autoRenewing: normalized.autoRenewing,
        validUntilMs: normalized.validUntilMs,
        verifiedAt: now,
      },
      { merge: true },
    );
    tx.set(
      bindingRef,
      {
        status: normalized.status,
        updatedAt: now,
      },
      { merge: true },
    );
  });

  return { status: 200, body: { processed: true, plan: normalized.plan } };
}

function validateProductId(raw) {
  if (typeof raw !== 'string' || !ALLOWED_PLAY_PRODUCT_IDS.has(raw)) {
    throw new CallableRejection('invalid-argument', 'Unknown subscription SKU.');
  }
  return raw;
}

function validatePurchaseToken(raw) {
  if (typeof raw !== 'string') {
    throw new CallableRejection('invalid-argument', 'Invalid purchase token.');
  }
  const trimmed = raw.trim();
  if (trimmed.length < 8 || trimmed.length > 512) {
    throw new CallableRejection('invalid-argument', 'Invalid purchase token.');
  }
  return trimmed;
}

function validatePackageName(raw) {
  const value = typeof raw === 'string' && raw.trim() ? raw.trim() : 'app.snapara';
  if (!ALLOWED_ANDROID_PACKAGES.has(value)) {
    throw new CallableRejection('invalid-argument', 'Unsupported package name.');
  }
  return value;
}
