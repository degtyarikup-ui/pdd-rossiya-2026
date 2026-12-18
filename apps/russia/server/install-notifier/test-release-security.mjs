import { test } from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPair, exportJWK, exportPKCS8, SignJWT } from 'jose';
import worker from './worker.js';
import { handleAuth, readSession, revokeUserSessions, verifyIdentity, tokenHash, signSession } from './user_auth.js';
import { googleEntitlement, verifyStorePurchase, claimPurchase } from './store_verification.js';
import { PurchaseClaims } from './purchase_claims.js';
class KV {
  data = new Map();
  async get(k) { return this.data.get(k) ?? null; }
  async put(k, v) { this.data.set(k, String(v)); }
  async delete(k) { this.data.delete(k); }
}
const env = () => ({ INSTALLS: new KV(), SHARED_SECRET: 'test-key', SESSION_SECRET: 'session-test-secret' });
const request = (path, body, token, key = 'test-key') => new Request('https://app.test' + path, {
  method: body === undefined ? 'GET' : 'POST',
  headers: { 'content-type': 'application/json', ...(key ? { 'x-install-secret': key } : {}), ...(token ? { authorization: 'Bearer ' + token } : {}) },
  ...(body === undefined ? {} : { body: JSON.stringify(body) }),
});
async function login(e) {
  const response = await handleAuth(request('/api/auth/session', {}), e, async () => ({ id: 'google_123', name: 'Test', email: 'test@example.com', provider: 'google', createdAt: new Date().toISOString() }));
  assert.equal(response.status, 200); return response.json();
}
test('session issuing fails closed without key or valid identity', async () => {
  assert.equal((await handleAuth(request('/api/auth/session', {}, null, null), env())).status, 403);
  assert.equal((await handleAuth(request('/api/auth/session', { provider: 'debug', credential: 'debug_tester' }), env())).status, 401);
  const e = env(); delete e.SHARED_SECRET;
  assert.equal((await handleAuth(request('/api/auth/session', {}), e)).status, 403);
});
test('auth diagnostics identify the failed phase without logging credentials or identity', async () => {
  const logs = [], original = console.log;
  console.log = text => logs.push(JSON.parse(text));
  try {
    const e = env();
    const body = { provider: 'google', credential: 'PRIVATE-TOKEN', name: 'PRIVATE-NAME' };
    const denied = await handleAuth(request('/api/auth/session', body, null, null), e);
    assert.equal(denied.status, 403);
    assert.equal(logs.at(-1).outcome, 'app_key_rejected');
    const wrongClient = await handleAuth(request('/api/auth/session', body), e, async () => { throw new Error('wrong client'); });
    assert.equal(wrongClient.status, 401);
    assert.equal(logs.at(-1).outcome, 'oauth_client_rejected');
    await handleAuth(request('/api/auth/session', body), e, async () => { throw new Error('PRIVATE-TOKEN PRIVATE-NAME'); });
    assert.equal(logs.at(-1).outcome, 'credential_rejected');
    const success = await login(e);
    assert.equal(logs.at(-1).outcome, 'session_issued');
    assert.equal(typeof success.token, 'string');
    assert.equal(wrongClient.headers.get('x-auth-diagnostic-id'), logs.find(entry => entry.outcome === 'oauth_client_rejected').requestId);
    const serialized = JSON.stringify(logs);
    for (const value of ['PRIVATE-TOKEN', 'PRIVATE-NAME', 'google_123', success.token, e.SHARED_SECRET, e.SESSION_SECRET]) assert.equal(serialized.includes(value), false);
  } finally { console.log = original; }
});
test('OAuth verifies signature, audience, issuer, expiry', async () => {
  const { privateKey, publicKey } = await generateKeyPair('RS256');
  const jwk = { ...await exportJWK(publicKey), kid: 'test-key', alg: 'RS256', use: 'sig' };
  const original = globalThis.fetch;
  globalThis.fetch = async url => { assert.equal(String(url), 'https://www.googleapis.com/oauth2/v3/certs'); return Response.json({ keys: [jwk] }); };
  try {
    const make = (aud = 'test-client', iss = 'https://accounts.google.com', exp = '5m') => new SignJWT({ email: 'test@example.com', email_verified: true })
      .setProtectedHeader({ alg: 'RS256', kid: 'test-key' }).setSubject('123').setAudience(aud).setIssuer(iss).setIssuedAt().setExpirationTime(exp).sign(privateKey);
    const good = await make();
    assert.equal((await verifyIdentity({ provider: 'google', credential: good }, { GOOGLE_CLIENT_IDS: 'test-client' })).id, 'google_123');
    for (const bad of [await make('wrong'), await make('test-client', 'https://evil.example'), await make('test-client', 'https://accounts.google.com', '-5m'), good.slice(0, -20) + 'invalid']) {
      await assert.rejects(verifyIdentity({ provider: 'google', credential: bad }, { GOOGLE_CLIENT_IDS: 'test-client' }));
    }
  } finally { globalThis.fetch = original; }
});
test('Yandex checks the OAuth client', async () => {
  const original = globalThis.fetch; globalThis.fetch = async () => Response.json({ id: '123', client_id: 'another-client' });
  try { await assert.rejects(verifyIdentity({ provider: 'yandex', credential: 'token' }, {})); }
  finally { globalThis.fetch = original; }
});
test('private APIs reject anonymous and cross-account requests', async () => {
  const e = env(), session = await login(e);
  for (const [path, body] of [
    ['/api/user/progress?userId=google_123', undefined], ['/api/user/status?id=google_123', undefined], ['/api/user/delete', { userId: 'google_123' }],
    ['/api/user/sync', { id: 'google_123' }], ['/api/user/purchase', { userId: 'google_123' }], ['/api/game/score', { userId: 'google_123', score: 100 }],
  ]) {
    assert.equal((await worker.fetch(request(path, body), e)).status, 401, path);
    assert.equal((await worker.fetch(request(path.replace('google_123', 'google_other'), body === undefined ? undefined : { ...body, userId: 'google_other' }, session.token), e)).status, 403, path);
  }
  assert.equal((await worker.fetch(request('/api/user/progress?userId=google_123', undefined, session.token), e)).status, 200);
});
test('self-deletion removes profile, progress and current score and revokes access', async () => {
  const e = env(), session = await login(e), id = 'google_123';
  const boardResponse = await worker.fetch(request('/api/game/leaderboard'), e);
  const { week } = await boardResponse.json();
  await e.INSTALLS.put('user:' + id, JSON.stringify({ id, email: 'test@example.com', isPremium: true }));
  await e.INSTALLS.put('user_email:test@example.com', id);
  await e.INSTALLS.put('user_progress:' + id, JSON.stringify({ game: { best: 100 }, favorites: [1] }));
  await e.INSTALLS.put('users_list', JSON.stringify([id, 'other']));
  await e.INSTALLS.put('game_lb:' + week, JSON.stringify({ [id]: { score: 100 }, other: { score: 50 } }));
  const response = await worker.fetch(request('/api/user/delete', { userId: id }, session.token), e);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { ok: true, deleted: id });
  for (const key of ['user:' + id, 'user_progress:' + id, 'user_email:test@example.com']) {
    assert.equal(await e.INSTALLS.get(key), null, key);
  }
  assert.deepEqual(JSON.parse(await e.INSTALLS.get('users_list')), ['other']);
  assert.deepEqual(JSON.parse(await e.INSTALLS.get('game_lb:' + week)), { other: { score: 50 } });
  assert.equal(await readSession(request('/api/user/progress', undefined, session.token), e), null);
});
test('profile sync cannot forge identity or premium', async () => {
  const e = env(), session = await login(e);
  const response = await worker.fetch(request('/api/user/sync', { id: 'google_123', email: 'victim@example.com', provider: 'apple', isPremium: true, premiumExpiresAt: '2099-01-01T00:00:00Z' }, session.token), e);
  assert.equal(response.status, 200);
  const data = await response.json(); assert.equal(data.user.email, 'test@example.com'); assert.equal(data.user.provider, 'google'); assert.equal(data.isPremium, false);
});
test('expired, revoked and logged-out sessions are denied', async () => {
  const e = env(), session = await login(e);
  assert.ok(await readSession(request('/api/user/progress', undefined, session.token), e));
  await revokeUserSessions(e, 'google_123');
  assert.equal(await readSession(request('/api/user/progress', undefined, session.token), e), null);
  // Signed sessions: no KV write on sign-in; forged or tampered tokens fail.
  const fresh = await login(e);
  assert.ok(fresh.token.startsWith('v1.'));
  const [v, payload, sig] = fresh.token.split('.');
  const forgedSig = v + '.' + payload + '.' + (sig[0] === 'a' ? 'b' : 'a') + sig.slice(1);
  assert.equal(await readSession(request('/api/user/progress', undefined, forgedSig), e), null);
  const other = JSON.parse(atob(payload.replace(/-/g, '+').replace(/_/g, '/'))); other.user.id = 'google_victim';
  const tampered = v + '.' + btoa(JSON.stringify(other)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '') + '.' + sig;
  assert.equal(await readSession(request('/api/user/progress', undefined, tampered), e), null);
  const expired = await signSession(e, { user: { id: 'google_123' }, expiresAt: Date.now() - 1, generation: '' });
  assert.equal(await readSession(request('/api/user/progress', undefined, expired), e), null);
  // Without the session secret no sessions are issued at all.
  const noSecret = { ...e, SESSION_SECRET: undefined };
  assert.equal((await handleAuth(request('/api/auth/session', {}), noSecret, async () => ({ id: 'google_123' }))).status, 503);
});
const productId = 'ru.pdd.pddapp.sub.week';
const subscription = (state = 'ACTIVE') => ({ subscriptionState: 'SUBSCRIPTION_STATE_' + state, lineItems: [{ productId, expiryTime: '2030-01-01T00:00:00Z' }] });
test('replayed restore preserves store expiry rather than extending it', () => {
  const data = subscription();
  assert.equal(googleEntitlement(data, productId, Date.parse('2026-01-01')).expiresAt, googleEntitlement(data, productId, Date.parse('2027-01-01')).expiresAt);
  assert.equal(googleEntitlement(data, productId, Date.parse('2031-01-01')).active, false);
});
test('subscription lifecycle states enforce entitlement', () => {
  for (const state of ['ON_HOLD', 'PENDING', 'PAUSED', 'EXPIRED', 'PENDING_PURCHASE_CANCELED']) assert.equal(googleEntitlement(subscription(state), productId).active, false);
  for (const state of ['ACTIVE', 'CANCELED', 'IN_GRACE_PERIOD']) assert.equal(googleEntitlement(subscription(state), productId).active, true);
  assert.throws(() => googleEntitlement(subscription(), 'wrong-product'));
});
test('unconfigured store and unknown product cannot grant premium', async () => {
  await assert.rejects(verifyStorePurchase({ store: 'googleplay', country: 'ru', productId, purchaseToken: 'token', expiresAt: '2099-01-01' }, {}, 'google_123'));
  await assert.rejects(verifyStorePurchase({ store: 'googleplay', country: 'ru', productId: 'fake', purchaseToken: 'token' }, {}, 'google_123'));
  const e = env(), session = await login(e);
  const response = await worker.fetch(request('/api/user/purchase', { userId: 'google_123', store: 'googleplay', country: 'ru', productId, purchaseToken: 'token', expiresAt: '2099-01-01' }, session.token), e);
  assert.equal(response.status, 503); assert.equal(await e.INSTALLS.get('user:google_123'), null);
});
test('Google verification ignores supplied expiry and validates account binding', async () => {
  const { privateKey } = await generateKeyPair('RS256', { extractable: true });
  const e = { GOOGLE_PLAY_SERVICE_ACCOUNT: JSON.stringify({ client_email: 'test@service.example', private_key: await exportPKCS8(privateKey) }) };
  const original = globalThis.fetch; let accountId = await tokenHash('google_123');
  globalThis.fetch = async url => {
    if (String(url) === 'https://oauth2.googleapis.com/token') return Response.json({ access_token: crypto.randomUUID(), expires_in: 3600 });
    assert.ok(String(url).startsWith('https://androidpublisher.googleapis.com/androidpublisher/v3/applications/ru.pdd.pdd_app/purchases/subscriptionsv2/tokens/'));
    return Response.json({ ...subscription(), externalAccountIdentifiers: { obfuscatedExternalAccountId: accountId } });
  };
  try {
    const body = { store: 'googleplay', country: 'ru', productId, purchaseToken: 'receipt', expiresAt: '2099-01-01' };
    assert.equal((await verifyStorePurchase(body, e, 'google_123')).expiresAt, '2030-01-01T00:00:00.000Z');
    e.INSTALLS = { get: async key => key === 'user:google_123' ? JSON.stringify({ verifiedPurchase: body }) : null };
    const retry = { ...body, productId: 'obsolete-hint' };
    assert.equal((await verifyStorePurchase(retry, e, 'google_123')).reference.productId, productId);
    await assert.rejects(verifyStorePurchase({ ...retry, purchaseToken: 'other' }, e, 'google_123'), /unknown product/);
    await assert.rejects(verifyStorePurchase(retry, e, 'google_other'), /unknown product/);
    accountId = 'wrong-account'; await assert.rejects(verifyStorePurchase(body, e, 'google_123'), /another account/);
  } finally { globalThis.fetch = original; }
});
test('Google trial and test periods keep Premium without recording a paid profile date', async t => {
  const { privateKey } = await generateKeyPair('RS256', { extractable: true });
  const credentials = JSON.stringify({ client_email: 'trial@example.invalid', private_key: await exportPKCS8(privateKey) });
  const trialId = 'ru.pdd.pddapp.sub.3months.trial3d';
  let purchase;
  t.mock.method(globalThis, 'fetch', async url => {
    if (String(url) === 'https://oauth2.googleapis.com/token') return Response.json({ access_token: 'fixture' });
    assert.ok(String(url).includes('/purchases/subscriptionsv2/tokens/'));
    return Response.json(purchase);
  });
  for (const [id, phase, isTest, expectPaid] of [
    [trialId, { freeTrial: {} }, false, false], [trialId, {}, false, false],
    [productId, { basePrice: {} }, true, false], [trialId, { basePrice: {} }, false, true],
  ]) {
    const effects = [];
    const e = { ...env(), BOT_TOKEN: 'test', CHAT_ID: 'test', __DURABLE_EFFECTS: effects, GOOGLE_PLAY_SERVICE_ACCOUNT: credentials,
      PURCHASE_CLAIMS: { idFromName: name => name, get: () => ({ fetch: async () => Response.json({ ok: true }) }) } };
    const session = await login(e);
    purchase = { ...subscription(), ...(isTest ? { testPurchase: {} } : {}),
      lineItems: [{ productId: id, expiryTime: new Date(Date.now() + 3 * 86400000).toISOString(),
        latestSuccessfulOrderId: 'GPA.123', offerPhase: phase }] };
    const response = await worker.fetch(request('/api/user/purchase', {
      store: 'googleplay', country: 'ru', productId: id, purchaseToken: 'fixture', purchaseEntry: 'onboarding',
    }, session.token), e);
    assert.equal(response.status, 200);
    assert.equal((await response.json()).isPremium, true);
    assert.equal(Boolean(JSON.parse(await e.INSTALLS.get('user:google_123')).purchasedAt), expectPaid);
    const messages = effects.filter(effect => effect.kind === 'telegram');
    const trials = messages.filter(effect => effect.text.includes('Начался бесплатный пробный период'));
    assert.equal(trials.length, Number(Boolean(phase.freeTrial)));
    for (const trial of trials) assert.doesNotMatch(trial.text, /Переход к оплате/);
    const purchaseNotices = messages.filter(effect => !trials.includes(effect));
    assert.equal(purchaseNotices.length, Number(expectPaid));
    if (expectPaid) assert.match(purchaseNotices[0].text, /Переход к оплате:<\/b> онбординг/);
  }
});
test('concurrent receipt claims cannot transfer ownership', async () => {
  const data = new Map(); let queue = Promise.resolve();
  const txn = { get: async k => data.get(k), put: async (k, v) => data.set(k, v) };
  const object = new PurchaseClaims({ storage: { transaction: fn => { const next = queue.then(() => fn(txn)); queue = next.catch(() => {}); return next; } } });
  const e = { PURCHASE_CLAIMS: { idFromName: k => k, get: () => ({ fetch: (url, options) => object.fetch(new Request(url, options)) }) } };
  const result = await Promise.allSettled([claimPurchase(e, 'google_a', { key: 'same' }), claimPurchase(e, 'google_b', { key: 'same' })]);
  assert.equal(result.filter(r => r.status === 'fulfilled').length, 1); assert.equal(result.filter(r => r.status === 'rejected').length, 1);
  await claimPurchase(e, 'google_a', { key: 'same' });
});

test('status lookup by email cannot reveal another account', async () => {
  const e = env(), session = await login(e);
  assert.equal((await worker.fetch(request('/api/user/status?email=victim@example.com', undefined, session.token), e)).status, 403);
});

test('Google free, canceled and paid phases use store evidence even when autoRenewEnabled is omitted', async () => {
  const { privateKey } = await generateKeyPair('RS256', { extractable: true });
  const e = { GOOGLE_PLAY_SERVICE_ACCOUNT: JSON.stringify({ client_email: 'trial@test.invalid', private_key: await exportPKCS8(privateKey) }) };
  const sku = 'ru.pdd.pddapp.sub.3months.trial3d';
  const body = { store: 'googleplay', country: 'ru', productId: sku, purchaseToken: 'fixture' };
  const line = { productId: sku, expiryTime: '2030-01-01T00:00:00Z', offerDetails: { offerId: 'trial-3-days' },
    latestSuccessfulOrderId: 'GPA.123', offerPhase: { freeTrial: {} }, autoRenewingPlan: {} };
  const data = { subscriptionState: 'SUBSCRIPTION_STATE_CANCELED', canceledStateContext: { userInitiatedCancellation: {} }, lineItems: [line] };
  const original = globalThis.fetch;
  globalThis.fetch = async url => Response.json(String(url).includes('oauth2.googleapis.com') ? { access_token: 'test' } : data);
  try {
    const verify = () => verifyStorePurchase(body, e, 'google_123');
    const canceled = await verify();
    assert.equal(canceled.freeTrial, true); assert.equal(canceled.active, true);
    assert.equal(canceled.reference.paid, false); assert.equal(canceled.userCanceled, true);
    assert.equal(canceled.paymentNumber, null);
    assert.equal(canceled.autoRenewEnabled, false);
    data.canceledStateContext = { systemInitiatedCancellation: {} };
    assert.equal((await verify()).userCanceled, false);
    data.subscriptionState = 'SUBSCRIPTION_STATE_ACTIVE';
    line.offerPhase = { basePrice: {} }; line.latestSuccessfulOrderId += '..0';
    const firstPaid = await verify();
    assert.equal(firstPaid.firstChargeAfterTrial, true);
    assert.equal(firstPaid.paymentNumber, 1);
    line.latestSuccessfulOrderId = 'GPA.123..2';
    assert.equal((await verify()).paymentNumber, 3);
    line.offerDetails.offerId = 'unknown-offer';
    assert.equal((await verify()).paymentNumber, null);
    delete line.offerDetails.offerId;
    const standardRenewal = await verify();
    assert.equal(standardRenewal.firstChargeAfterTrial, false);
    assert.equal(standardRenewal.paymentNumber, 4);
  } finally { globalThis.fetch = original; }
});

test('early Google delivery retries quietly, an old missing owner and a failed ownership lookup remain incidents', async () => {
  const { handleStoreNotification } = await import('./store_notifications.js');
  let lookup = Response.json({ userId: null });
  const env = { ACCOUNTS: {}, PURCHASE_CLAIMS: { idFromName: key => key, get: () => ({ fetch: async () => lookup.clone() }) } };
  const deliver = age => {
    const data = { packageName: 'ru.pdd.pdd_app', eventTimeMillis: String(Date.now() - age),
      subscriptionNotification: { notificationType: 4, purchaseToken: 'fixture-token' } };
    const request = new Request('https://test/api/store/google/notifications', { method: 'POST',
      body: JSON.stringify({ message: { data: btoa(JSON.stringify(data)) } }) });
    return handleStoreNotification(request, env, 'googleplay', async () => true);
  };
  assert.equal((await deliver(12000)).status, 409);
  assert.equal((await deliver(360000)).status, 503);
  lookup = new Response(null, { status: 503 });
  assert.equal((await deliver(12000)).status, 503);
});
