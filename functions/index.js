import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, onRequest } from 'firebase-functions/v2/https';
import {
  CallableRejection,
  deleteUserAccountHandler,
  ensureAccountProvisionedHandler,
} from './src/accountLifecycle.js';
import {
  playRtdnWebhookHandler,
  restorePlayPurchasesHandler,
  verifyPlaySubscriptionHandler,
} from './src/playBilling.js';

initializeApp();

const db = getFirestore();
const authAdmin = getAuth();
const enforceAppCheck = process.env.SNAPARA_ENFORCE_APP_CHECK === 'true';

function toHttpsError(error) {
  if (error instanceof CallableRejection) {
    return new HttpsError(error.code, error.message, error.details);
  }
  return error instanceof HttpsError
    ? error
    : new HttpsError('internal', 'Internal error.');
}

function unconfiguredPlayApi() {
  return {
    async getSubscriptionV2() {
      throw new HttpsError(
        'failed-precondition',
        'Google Play Developer API credentials are not configured.',
      );
    },
    async acknowledgeSubscription() {
      throw new HttpsError(
        'failed-precondition',
        'Google Play Developer API credentials are not configured.',
      );
    },
  };
}

export const ensureAccountProvisioned = onCall(
  { enforceAppCheck },
  async (request) => {
    try {
      return await ensureAccountProvisionedHandler({
        auth: request.auth,
        data: request.data,
        db,
        serverTimestamp: () => FieldValue.serverTimestamp(),
        obfuscationSalt: process.env.SNAPARA_ACCOUNT_OBFUSCATION_SALT,
      });
    } catch (error) {
      throw toHttpsError(error);
    }
  },
);

export const deleteUserAccount = onCall(
  { enforceAppCheck },
  async (request) => {
    try {
      return await deleteUserAccountHandler({
        auth: request.auth,
        authAdmin,
        db,
        serverTimestamp: () => FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw toHttpsError(error);
    }
  },
);

export const verifyPlaySubscription = onCall(
  { enforceAppCheck },
  async (request) => {
    try {
      return await verifyPlaySubscriptionHandler({
        auth: request.auth,
        data: request.data,
        db,
        playApi: unconfiguredPlayApi(),
        obfuscationSalt: process.env.SNAPARA_ACCOUNT_OBFUSCATION_SALT,
        serverTimestamp: () => FieldValue.serverTimestamp(),
        timestampFromMillis: (ms) => Timestamp.fromMillis(ms),
      });
    } catch (error) {
      throw toHttpsError(error);
    }
  },
);

export const restorePlayPurchases = onCall(
  { enforceAppCheck },
  async (request) => {
    try {
      return await restorePlayPurchasesHandler({
        auth: request.auth,
        data: request.data,
        db,
        playApi: unconfiguredPlayApi(),
        obfuscationSalt: process.env.SNAPARA_ACCOUNT_OBFUSCATION_SALT,
        serverTimestamp: () => FieldValue.serverTimestamp(),
        timestampFromMillis: (ms) => Timestamp.fromMillis(ms),
      });
    } catch (error) {
      throw toHttpsError(error);
    }
  },
);

export const playRtdnWebhook = onRequest(async (req, res) => {
  if (req.method !== 'POST') {
    res.status(405).json({ error: 'Method Not Allowed' });
    return;
  }
  const result = await playRtdnWebhookHandler({
    headers: req.headers,
    body: req.body,
    db,
    playApi: unconfiguredPlayApi(),
    verifyPubSubJwt: async () => {
      throw new Error('OIDC verifier not configured');
    },
    expectedAudience: process.env.SNAPARA_RTDN_AUDIENCE ?? '',
    expectedServiceAccount: process.env.SNAPARA_RTDN_SERVICE_ACCOUNT ?? '',
    serverTimestamp: () => FieldValue.serverTimestamp(),
    timestampFromMillis: (ms) => Timestamp.fromMillis(ms),
  });
  res.status(result.status).json(result.body);
});
