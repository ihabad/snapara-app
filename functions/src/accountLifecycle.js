import { createHmac, createHash } from 'node:crypto';

export const ALLOWED_PROVIDERS = new Set(['password', 'google.com', 'apple.com']);
export const DEFAULT_REAUTH_MAX_AGE_SECONDS = 300;

export class CallableRejection extends Error {
  constructor(code, message, details = undefined) {
    super(message);
    this.code = code;
    this.details = details;
  }
}

export function assertVerifiedCaller(authContext) {
  if (!authContext?.uid) {
    throw new CallableRejection('unauthenticated', 'Authentication is required.');
  }
  const token = authContext.token ?? {};
  const provider = token.firebase?.sign_in_provider;
  if (token.email_verified !== true || !ALLOWED_PROVIDERS.has(provider)) {
    throw new CallableRejection('permission-denied', 'Verified account required.');
  }
  return {
    uid: authContext.uid,
    provider,
    authTimeSeconds: typeof token.auth_time === 'number' ? token.auth_time : 0,
  };
}

export function computeObfuscatedAccountId(uid, salt) {
  const effectiveSalt = typeof salt === 'string' && salt.length > 0
    ? salt
    : 'snapara-local-emulator-account-salt';
  const digest = createHmac('sha256', effectiveSalt)
    .update(`snapara-obfuscated-v1:${uid}`)
    .digest('hex');
  return `${digest.slice(0, 8)}-${digest.slice(8, 12)}-${digest.slice(12, 16)}-${digest.slice(16, 20)}-${digest.slice(20, 32)}`;
}

export function normalizeDisplayName(raw, fallback = 'Snapara Member') {
  if (typeof raw !== 'string') return fallback;
  const cleaned = raw.trim().replace(/\s+/g, ' ');
  if (!cleaned) return fallback;
  return cleaned.slice(0, 48);
}

export function normalizeUsername(raw, uid) {
  if (typeof raw === 'string') {
    const cleaned = raw.trim().toLowerCase().replace(/[^a-z0-9_-]/g, '');
    if (cleaned.length >= 3 && cleaned.length <= 20) {
      return cleaned;
    }
  }
  const suffix = createHash('sha256').update(uid).digest('hex').slice(0, 10);
  return `user_${suffix}`;
}

export async function ensureAccountProvisionedHandler({
  auth,
  data = {},
  db,
  serverTimestamp,
  obfuscationSalt,
}) {
  const caller = assertVerifiedCaller(auth);
  const { uid } = caller;
  const userRef = db.collection('users').doc(uid);
  const entRef = db.collection('entitlements').doc(uid);
  const billingRef = db.collection('billingState').doc(uid);
  const obfuscatedAccountId = computeObfuscatedAccountId(uid, obfuscationSalt);

  const outcome = await db.runTransaction(async (tx) => {
    const [userSnap, entSnap, billingSnap] = await Promise.all([
      tx.get(userRef),
      tx.get(entRef),
      tx.get(billingRef),
    ]);

    const now = serverTimestamp();
    let userData;
    if (userSnap.exists) {
      userData = userSnap.data();
      if (userData?.status !== 'active') {
        throw new CallableRejection(
          'permission-denied',
          'Account is not active.',
        );
      }
    } else {
      userData = {
        username: normalizeUsername(data?.username, uid),
        displayName: normalizeDisplayName(data?.displayName),
        status: 'active',
        createdAt: now,
        updatedAt: now,
      };
      tx.set(userRef, userData);
    }

    let entData;
    if (entSnap.exists) {
      entData = entSnap.data();
    } else {
      entData = {
        plan: 'free',
        verifiedAt: now,
      };
      tx.set(entRef, entData);
    }

    if (!billingSnap.exists || billingSnap.data()?.obfuscatedAccountId !== obfuscatedAccountId) {
      tx.set(
        billingRef,
        {
          obfuscatedAccountId,
          plan: entData.plan === 'pro' ? 'pro' : 'free',
          status: entData.plan === 'pro' ? 'active' : 'free',
          updatedAt: now,
        },
        { merge: true },
      );
    }

    return {
      status: userData.status,
      plan: entData.plan === 'pro' ? 'pro' : 'free',
      username: userData.username,
      displayName: userData.displayName,
      obfuscatedAccountId,
    };
  });

  return outcome;
}

export async function deleteUserAccountHandler({
  auth,
  authAdmin,
  db,
  revokeAppleToken = async () => {},
  nowSeconds = () => Math.floor(Date.now() / 1000),
  maxReauthAgeSeconds = DEFAULT_REAUTH_MAX_AGE_SECONDS,
  serverTimestamp,
}) {
  const caller = assertVerifiedCaller(auth);
  const { uid, provider, authTimeSeconds } = caller;
  const age = nowSeconds() - authTimeSeconds;
  if (!Number.isFinite(authTimeSeconds) || authTimeSeconds <= 0 || age > maxReauthAgeSeconds || age < -60) {
    throw new CallableRejection(
      'failed-precondition',
      'Recent re-authentication is required before deleting this account.',
      { reason: 'reauth-required' },
    );
  }

  const userRef = db.collection('users').doc(uid);
  const entRef = db.collection('entitlements').doc(uid);
  const billingRef = db.collection('billingState').doc(uid);
  const reqRef = db.collection('deletionRequests').doc(uid);
  const deletedUidDigest = createHash('sha256').update(uid).digest('hex');

  await db.runTransaction(async (tx) => {
    const [userSnap, reqSnap] = await Promise.all([tx.get(userRef), tx.get(reqRef)]);
    const now = serverTimestamp();
    if (reqSnap.exists && reqSnap.data()?.status === 'completed') {
      return;
    }
    if (userSnap.exists) {
      tx.set(
        userRef,
        {
          status: 'deletionPending',
          updatedAt: now,
        },
        { merge: true },
      );
    }
    tx.set(
      reqRef,
      {
        status: 'deletionPending',
        provider,
        requestedAt: now,
      },
      { merge: true },
    );
  });

  if (provider === 'apple.com') {
    await revokeAppleToken(uid);
  }

  await runIgnoreUserNotFound(() => authAdmin.revokeRefreshTokens(uid));

  const bindingsSnap = await db
    .collection('purchaseBindings')
    .where('uid', '==', uid)
    .get();

  const batch = db.batch();
  batch.delete(userRef);
  batch.delete(entRef);
  batch.delete(billingRef);
  for (const doc of bindingsSnap.docs) {
    batch.set(
      doc.ref,
      {
        uid: `deleted:${deletedUidDigest}`,
        accountDeleted: true,
        updatedAt: serverTimestamp(),
      },
      { merge: true },
    );
  }
  batch.set(
    reqRef,
    {
      status: 'completed',
      completedAt: serverTimestamp(),
    },
    { merge: true },
  );
  await batch.commit();

  await runIgnoreUserNotFound(() => authAdmin.deleteUser(uid));

  return {
    deleted: true,
    uidDeleted: true,
  };
}

async function runIgnoreUserNotFound(work) {
  try {
    await work();
  } catch (error) {
    if (error?.code === 'auth/user-not-found') {
      return;
    }
    throw error;
  }
}
