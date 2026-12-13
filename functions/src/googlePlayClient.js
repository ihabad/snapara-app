import { GoogleAuth, OAuth2Client } from 'google-auth-library';
import { CallableRejection } from './accountLifecycle.js';
import {
  ALLOWED_ANDROID_PACKAGES,
  ALLOWED_PLAY_PRODUCT_IDS,
} from './playBilling.js';

export const ANDROID_PUBLISHER_SCOPE =
  'https://www.googleapis.com/auth/androidpublisher';
export const ANDROID_PUBLISHER_BASE_URL =
  'https://androidpublisher.googleapis.com/androidpublisher/v3';
const GOOGLE_OIDC_ISSUERS = new Set([
  'accounts.google.com',
  'https://accounts.google.com',
]);

function parseServiceAccountCredentials(rawJson) {
  if (typeof rawJson !== 'string' || !rawJson.trim()) {
    return null;
  }
  let parsed;
  try {
    parsed = JSON.parse(rawJson);
  } catch {
    throw new CallableRejection(
      'failed-precondition',
      'Google Play Developer API credentials are malformed.',
    );
  }
  if (
    !parsed ||
    typeof parsed !== 'object' ||
    typeof parsed.client_email !== 'string' ||
    !parsed.client_email.trim() ||
    typeof parsed.private_key !== 'string' ||
    !parsed.private_key.trim()
  ) {
    throw new CallableRejection(
      'failed-precondition',
      'Google Play Developer API credentials are incomplete.',
    );
  }
  return parsed;
}

export function createPlayDeveloperApiClient({
  env = process.env,
  authClientFactory,
  fetchImpl = fetch,
  timeoutMs = 15_000,
} = {}) {
  const enabled = env.SNAPARA_PLAY_BILLING_ENABLED === 'true';

  async function resolveAccessToken() {
    if (!enabled) {
      throw new CallableRejection(
        'failed-precondition',
        'Google Play Developer API credentials are not configured.',
      );
    }

    const credentials = parseServiceAccountCredentials(
      env.SNAPARA_PLAY_SERVICE_ACCOUNT_JSON,
    );
    let client;
    try {
      if (authClientFactory) {
        client = await authClientFactory({
          scopes: [ANDROID_PUBLISHER_SCOPE],
          credentials,
        });
      } else {
        const auth = new GoogleAuth({
          scopes: [ANDROID_PUBLISHER_SCOPE],
          ...(credentials ? { credentials } : {}),
        });
        client = await auth.getClient();
      }
      const tokenResult = await client.getAccessToken();
      const token =
        typeof tokenResult === 'string' ? tokenResult : tokenResult?.token;
      if (typeof token !== 'string' || !token.trim()) {
        throw new Error('Missing access token');
      }
      return token;
    } catch (error) {
      if (error instanceof CallableRejection) throw error;
      throw new CallableRejection(
        'failed-precondition',
        'Google Play Developer API credentials are unavailable.',
      );
    }
  }

  async function callPlayApi(path, { method = 'GET', body } = {}) {
    const accessToken = await resolveAccessToken();
    let response;
    try {
      response = await fetchImpl(`${ANDROID_PUBLISHER_BASE_URL}${path}`, {
        method,
        headers: {
          authorization: `Bearer ${accessToken}`,
          ...(body !== undefined ? { 'content-type': 'application/json' } : {}),
        },
        ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
        redirect: 'error',
        signal: AbortSignal.timeout(timeoutMs),
      });
    } catch {
      throw new CallableRejection(
        'unavailable',
        'Google Play Developer API is temporarily unavailable.',
      );
    }

    if (response.status === 404 || response.status === 410) {
      throw new CallableRejection(
        'not-found',
        'Subscription purchase was not found.',
      );
    }
    if (response.status === 401 || response.status === 403) {
      throw new CallableRejection(
        'failed-precondition',
        'Google Play Developer API authorization failed.',
      );
    }
    if (response.status === 400) {
      throw new CallableRejection(
        'invalid-argument',
        'Invalid Google Play purchase parameters.',
      );
    }
    if (response.status >= 500 || response.status === 429) {
      throw new CallableRejection(
        'unavailable',
        'Google Play Developer API is temporarily unavailable.',
      );
    }
    if (!response.ok) {
      throw new CallableRejection(
        'unavailable',
        'Unexpected Google Play Developer API response.',
      );
    }

    if (response.status === 204) {
      return {};
    }
    const text = await response.text();
    if (!text) {
      return {};
    }
    try {
      return JSON.parse(text);
    } catch {
      throw new CallableRejection(
        'unavailable',
        'Malformed Google Play Developer API response.',
      );
    }
  }

  return {
    async getSubscriptionV2({ packageName, purchaseToken }) {
      if (!ALLOWED_ANDROID_PACKAGES.has(packageName)) {
        throw new CallableRejection('invalid-argument', 'Unsupported package name.');
      }
      if (typeof purchaseToken !== 'string' || !purchaseToken.trim()) {
        throw new CallableRejection('invalid-argument', 'Invalid purchase token.');
      }
      return callPlayApi(
        `/applications/${encodeURIComponent(packageName)}/purchases/subscriptionsv2/tokens/${encodeURIComponent(purchaseToken.trim())}`,
      );
    },

    async acknowledgeSubscription({ packageName, productId, purchaseToken }) {
      if (!ALLOWED_ANDROID_PACKAGES.has(packageName)) {
        throw new CallableRejection('invalid-argument', 'Unsupported package name.');
      }
      if (!ALLOWED_PLAY_PRODUCT_IDS.has(productId)) {
        throw new CallableRejection('invalid-argument', 'Unknown subscription SKU.');
      }
      if (typeof purchaseToken !== 'string' || !purchaseToken.trim()) {
        throw new CallableRejection('invalid-argument', 'Invalid purchase token.');
      }
      await callPlayApi(
        `/applications/${encodeURIComponent(packageName)}/purchases/subscriptions/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken.trim())}:acknowledge`,
        { method: 'POST', body: {} },
      );
    },
  };
}

export function createPubSubOidcVerifier({
  env = process.env,
  oauthClient,
} = {}) {
  const enabled = env.SNAPARA_RTDN_ENABLED === 'true';
  const configuredAudience = String(env.SNAPARA_RTDN_AUDIENCE ?? '').trim();
  const configuredServiceAccount = String(
    env.SNAPARA_RTDN_SERVICE_ACCOUNT ?? '',
  ).trim();
  let client = oauthClient;

  return async function verifyPubSubJwt(idToken, expectedAudience) {
    const audience = String(expectedAudience ?? configuredAudience).trim();
    if (!enabled || !audience || !configuredServiceAccount) {
      throw new Error('OIDC verifier not configured');
    }
    if (typeof idToken !== 'string' || !idToken.trim()) {
      throw new Error('Missing OIDC token');
    }
    client ??= new OAuth2Client();
    const ticket = await client.verifyIdToken({
      idToken: idToken.trim(),
      audience,
    });
    const payload = ticket.getPayload();
    if (!payload || !GOOGLE_OIDC_ISSUERS.has(payload.iss)) {
      throw new Error('Unexpected OIDC issuer');
    }
    return payload;
  };
}
