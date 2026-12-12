import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import test from 'node:test';

const project = 'demo-snapara-phase2a';
const authHost = '127.0.0.1:19099';
const firestoreHost = '127.0.0.1:18080';

assert.equal(process.env.GCLOUD_PROJECT, project, 'Use the demo project with emulators:exec');
assert.equal(process.env.FIREBASE_AUTH_EMULATOR_HOST, authHost);
assert.equal(process.env.FIRESTORE_EMULATOR_HOST, firestoreHost);

const authOrigin = `http://${authHost}`;
const functionsOrigin = process.env.FUNCTIONS_EMULATOR_HOST
  ? `http://${process.env.FUNCTIONS_EMULATOR_HOST}`
  : 'http://127.0.0.1:15001';
const functionsBase = `${functionsOrigin}/${project}/us-central1`;
const documentsPath = `projects/${project}/databases/(default)/documents`;
const documents = `http://${firestoreHost}/v1/${documentsPath}`;

async function request(url, { method = 'GET', token, body } = {}) {
  const response = await fetch(url, {
    method,
    headers: {
      ...(token && { authorization: `Bearer ${token}` }),
      ...(body && { 'content-type': 'application/json' }),
    },
    body: body && JSON.stringify(body),
    redirect: 'error',
    signal: AbortSignal.timeout(15_000),
  });
  return { status: response.status, data: await response.json() };
}

async function auth(action, body, status = 200) {
  const result = await request(
    `${authOrigin}/identitytoolkit.googleapis.com/v1/accounts:${action}?key=demo-local`,
    { method: 'POST', body },
  );
  assert.equal(result.status, status, `Auth ${action}: ${result.data.error?.message ?? ''}`);
  return result.data;
}

function claims(token) {
  return JSON.parse(Buffer.from(token.split('.')[1], 'base64url').toString('utf8'));
}

async function oobCode(email, requestType) {
  const result = await request(`${authOrigin}/emulator/v1/projects/${project}/oobCodes`);
  assert.equal(result.status, 200);
  const code = result.data.oobCodes.findLast(
    (row) => row.email === email && row.requestType === requestType,
  )?.oobCode;
  assert.ok(code, `Emulator recorded ${requestType}`);
  return code;
}

async function newUser() {
  const email = `phase2a-${randomUUID()}@example.test`;
  const password = randomUUID();
  const user = await auth('signUp', { email, password, returnSecureToken: true });
  return { email, password, uid: user.localId, token: user.idToken };
}

function signIn({ email, password }) {
  return auth('signInWithPassword', { email, password, returnSecureToken: true });
}

async function verify(user) {
  await auth('sendOobCode', { requestType: 'VERIFY_EMAIL', idToken: user.token });
  await auth('update', { oobCode: await oobCode(user.email, 'VERIFY_EMAIL') });
  const signedIn = await signIn(user);
  const identity = claims(signedIn.idToken);
  assert.equal(identity.sub, user.uid);
  assert.equal(identity.email_verified, true);
  assert.equal(identity.firebase.sign_in_provider, 'password');
  return { ...user, token: signedIn.idToken };
}

function simulatedProvider(providerId, emailVerified) {
  const sub = randomUUID();
  const postBody = new URLSearchParams({
    providerId,
    id_token: JSON.stringify({
      sub,
      email: `provider-${sub}@example.test`,
      email_verified: emailVerified,
    }),
  }).toString();
  return auth('signInWithIdp', { postBody, requestUri: authOrigin, returnSecureToken: true });
}

const text = (stringValue) => ({ stringValue });
const time = () => ({ timestampValue: new Date().toISOString() });
const profile = (status = 'active') => ({
  username: text('emulator-user'),
  displayName: text('Synthetic test account'),
  status: text(status),
  createdAt: time(),
  updatedAt: time(),
});
const entitlement = () => ({ plan: text('free'), verifiedAt: time() });

async function firestore(path, options, status) {
  const result = await request(`${documents}${path}`, options);
  assert.equal(result.status, status, `${options.method ?? 'GET'} ${path}`);
  return result.data;
}

function seed(path, fields) {
  // The owner bearer is an emulator-only administrative fixture.
  return firestore(path, { method: 'PATCH', token: 'owner', body: { fields } }, 200);
}

async function expectDenied(path, options = {}) {
  const result = await firestore(path, options, 403);
  assert.equal(result.error.status, 'PERMISSION_DENIED');
}

test('isolated Auth and Firestore account boundary', async (t) => {
  const initial = await newUser();
  const other = await verify(await newUser());
  const anonymous = await auth('signUp', { returnSecureToken: true });
  const ownerPath = `/users/${initial.uid}`;
  const ownerEntitlement = `/entitlements/${initial.uid}`;
  const otherPath = `/users/${other.uid}`;
  const otherEntitlement = `/entitlements/${other.uid}`;
  await seed(ownerPath, profile());
  await seed(otherPath, profile());
  await seed(ownerEntitlement, entitlement());
  await seed(otherEntitlement, entitlement());

  await t.test('registration returns an unverified password identity and cannot read', async () => {
    assert.equal(claims(initial.token).email_verified, false);
    await expectDenied(ownerPath, { token: initial.token });
    await expectDenied(ownerEntitlement, { token: initial.token });
  });

  const owner = await verify(initial);
  const { token } = owner;

  await t.test('verification and renewed sign-in unlock own active profile and free entitlement', async () => {
    await firestore(ownerPath, { token }, 200);
    const result = await firestore(ownerEntitlement, { token }, 200);
    assert.equal(result.fields.plan.stringValue, 'free');
    await expectDenied(ownerPath, { token: initial.token });
  });

  await t.test('signed-out and anonymous requests are denied', async () => {
    await expectDenied(ownerPath);
    await expectDenied(ownerEntitlement);
    await expectDenied(ownerPath, { token: anonymous.idToken });
    await expectDenied(ownerEntitlement, { token: anonymous.idToken });
    await seed(`/users/${anonymous.localId}`, profile());
    await expectDenied(`/users/${anonymous.localId}`, { token: anonymous.idToken });
  });

  await t.test('account isolation holds across sign-ins, lists and a collection-group query', async () => {
    await expectDenied(otherPath, { token });
    await expectDenied(otherEntitlement, { token });
    await firestore(otherPath, { token: other.token }, 200);
    await expectDenied(ownerPath, { token: other.token });
    await expectDenied('/users', { token });
    await expectDenied('/entitlements', { token });
    await expectDenied(':runQuery', {
      token, method: 'POST', body: {
        structuredQuery: { from: [{ collectionId: 'users', allDescendants: true }] },
      },
    });
  });

  await t.test('synthetic Google and Apple verification claims are checked by Firestore', async () => {
    for (const provider of ['google.com', 'apple.com']) {
      const user = await simulatedProvider(provider, true);
      const identity = claims(user.idToken);
      assert.equal(identity.firebase.sign_in_provider, provider);
      assert.equal(identity.email_verified, true);
      const path = `/users/${user.localId}`;
      await seed(path, profile());
      await firestore(path, { token: user.idToken }, 200);
    }
    const unverifiedApple = await simulatedProvider('apple.com', false);
    const path = `/users/${unverifiedApple.localId}`;
    await seed(path, profile());
    assert.equal(claims(unverifiedApple.idToken).email_verified, false);
    await expectDenied(path, { token: unverifiedApple.idToken });
  });

  await t.test('only a trusted fixture can publish and remove a Pro entitlement', async () => {
    await seed(ownerEntitlement, {
      plan: text('pro'), validUntil: { timestampValue: new Date(Date.now() + 3600000).toISOString() },
      verifiedAt: time(),
    });
    assert.equal((await firestore(ownerEntitlement, { token }, 200)).fields.plan.stringValue, 'pro');
    await expectDenied(ownerEntitlement, { token: other.token });
    await expectDenied(ownerEntitlement, { method: 'PATCH', token, body: { fields: entitlement() } });
    await seed(ownerEntitlement, entitlement());
    assert.equal((await firestore(ownerEntitlement, { token }, 200)).fields.plan.stringValue, 'free');
  });

  await t.test('clients cannot create, mutate, delete, or batch-write server records', async () => {
    await expectDenied(`/users?documentId=${randomUUID()}`, {
      method: 'POST', token, body: { fields: profile() },
    });
    for (const path of [ownerPath, otherPath, ownerEntitlement, otherEntitlement]) {
      await expectDenied(path, {
        method: 'PATCH', token, body: { fields: { status: text('active'), plan: text('pro') } },
      });
      await expectDenied(path, { method: 'DELETE', token });
    }
    await expectDenied(':commit', {
      method: 'POST', token, body: { writes: [{ delete: `${documentsPath}${ownerPath}` }] },
    });
  });

  await t.test('private paths and malformed documents fail closed', async () => {
    for (const path of [
      `/journeys/${owner.uid}`, `/health/${owner.uid}`,
      `/photos/${owner.uid}`, `${ownerPath}/lifestyle/private`,
    ]) {
      await expectDenied(path, { token });
      await expectDenied(path, {
        token, method: 'PATCH', body: { fields: { journal: text('synthetic fixture') } },
      });
    }
    await seed(ownerPath, { ...profile(), photoUrl: text('https://example.test/image') });
    await expectDenied(ownerPath, { token });
    await expectDenied(ownerEntitlement, { token });
    await seed(ownerPath, profile());
    await seed(ownerEntitlement, { ...entitlement(), receipt: text('fixture') });
    await expectDenied(ownerEntitlement, { token });
    await seed(ownerEntitlement, entitlement());
  });

  await t.test('missing, malformed, suspended and deletion-pending profiles cannot access entitlements', async () => {
    for (const status of ['suspended', 'deletionPending']) {
      await seed(ownerPath, profile(status));
      await expectDenied(ownerPath, { token });
      await expectDenied(ownerEntitlement, { token });
    }
    await seed(ownerPath, { username: text('no-status') });
    await expectDenied(ownerPath, { token });
    await expectDenied(ownerEntitlement, { token });
    await seed(ownerPath, profile());
    const unprovisioned = await verify(await newUser());
    await seed(`/entitlements/${unprovisioned.uid}`, entitlement());
    await expectDenied(`/users/${unprovisioned.uid}`, { token: unprovisioned.token });
    await expectDenied(`/entitlements/${unprovisioned.uid}`, { token: unprovisioned.token });
  });

  await t.test('email reset rejects the old password and preserves verified owner identity', async () => {
    await auth('sendOobCode', { requestType: 'PASSWORD_RESET', email: owner.email });
    const password = randomUUID();
    await auth('resetPassword', {
      oobCode: await oobCode(owner.email, 'PASSWORD_RESET'), newPassword: password,
    });
    await auth('signInWithPassword', { email: owner.email, password: owner.password }, 400);
    const renewed = await signIn({ ...owner, password });
    assert.equal(claims(renewed.idToken).sub, owner.uid);
    assert.equal(claims(renewed.idToken).email_verified, true);
    await firestore(ownerPath, { token: renewed.idToken }, 200);
  });

  await t.test('server-only billing and deletion collections deny every client read and write', async () => {
    await seed(`/purchaseBindings/tok-hash-1`, { uid: text(owner.uid), productId: text('snapara_pro_annual') });
    await seed(`/billingState/${owner.uid}`, { plan: text('pro'), status: text('SUBSCRIPTION_STATE_ACTIVE') });
    await seed(`/deletionRequests/${owner.uid}`, { status: text('deletionPending') });
    await seed(`/rtdnEvents/evt-1`, { notificationType: text('RENEWED') });

    for (const path of [
      '/purchaseBindings/tok-hash-1',
      `/billingState/${owner.uid}`,
      `/deletionRequests/${owner.uid}`,
      '/rtdnEvents/evt-1',
    ]) {
      await expectDenied(path, { token });
      await expectDenied(path, { method: 'PATCH', token, body: { fields: { hacked: text('1') } } });
      await expectDenied(path, { method: 'DELETE', token });
    }
    for (const collectionPath of ['/purchaseBindings', '/billingState', '/deletionRequests', '/rtdnEvents']) {
      await expectDenied(collectionPath, { token });
    }
  });

  await t.test('Cloud Functions emulator provisions verified accounts, fails closed on unconfigured Play billing, and deletes verified accounts', async () => {
    async function callFn(name, idToken, data = {}) {
      const response = await fetch(`${functionsBase}/${name}`, {
        method: 'POST',
        headers: {
          ...(idToken && { authorization: `Bearer ${idToken}` }),
          'content-type': 'application/json',
        },
        body: JSON.stringify({ data }),
        signal: AbortSignal.timeout(15_000),
      });
      return { status: response.status, payload: await response.json() };
    }

    const fnUser = await verify(await newUser());
    // Unauthenticated and unverified callers must be rejected.
    const unauthFn = await callFn('ensureAccountProvisioned', null, {});
    assert.ok(unauthFn.status >= 400);
    const unauthDelete = await callFn('deleteUserAccount', null, {});
    assert.ok(unauthDelete.status >= 400);

    const unverifiedFnUser = await newUser();
    const unverifiedCall = await callFn('ensureAccountProvisioned', unverifiedFnUser.token, {});
    assert.ok(unverifiedCall.status >= 400);
    const unverifiedDelete = await callFn('deleteUserAccount', unverifiedFnUser.token, {});
    assert.ok(unverifiedDelete.status >= 400);

    // Verified caller provisions allowlisted /users/{uid} and free /entitlements/{uid}.
    const provisioned = await callFn('ensureAccountProvisioned', fnUser.token, {
      displayName: 'Stage Four Tester',
      username: 'stage4tester',
    });
    assert.equal(provisioned.status, 200, JSON.stringify(provisioned.payload));
    assert.equal(provisioned.payload.result.status, 'active');
    assert.equal(provisioned.payload.result.plan, 'free');
    assert.ok(provisioned.payload.result.obfuscatedAccountId);

    const userDoc = await firestore(`/users/${fnUser.uid}`, { token: fnUser.token }, 200);
    assert.equal(userDoc.fields.status.stringValue, 'active');
    const entDoc = await firestore(`/entitlements/${fnUser.uid}`, { token: fnUser.token }, 200);
    assert.equal(entDoc.fields.plan.stringValue, 'free');

    // Play billing callable & RTDN webhook fail closed without live Play Developer API credentials.
    const verifyBillingRes = await callFn('verifyPlaySubscription', fnUser.token, {
      productId: 'snapara_pro_annual',
      purchaseToken: 'fake-token-123456789',
      packageName: 'app.snapara',
    });
    assert.ok(verifyBillingRes.status >= 400);

    const rtdnRes = await fetch(`${functionsBase}/playRtdnWebhook`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ message: { messageId: 'm1', data: '' } }),
      signal: AbortSignal.timeout(15_000),
    });
    assert.equal(rtdnRes.status, 401);

    // Verified fresh sign-in deletes Firestore boundary docs + Firebase Auth account cleanly.
    const deleted = await callFn('deleteUserAccount', fnUser.token, {});
    assert.equal(deleted.status, 200, JSON.stringify(deleted.payload));
    assert.equal(deleted.payload.result.deleted, true);

    await expectDenied(`/users/${fnUser.uid}`, { token: fnUser.token });
    await expectDenied(`/entitlements/${fnUser.uid}`, { token: fnUser.token });
    await auth('signInWithPassword', { email: fnUser.email, password: fnUser.password }, 400);
  });
});
