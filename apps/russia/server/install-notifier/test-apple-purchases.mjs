import { test } from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPair, exportPKCS8, SignJWT } from 'jose';
import { verifyStorePurchase, refreshStoreEntitlement } from './store_verification.js';
import worker, { handleAccountMaintenance } from './worker.js';
import { signSession } from './user_auth.js';
import { accountTokenForUserId } from './store_account.js';
import { premiumDate } from './premium_message.js';
import { accountRead } from './account_state.js';
import { fixture, identity, request } from './fixture-account.mjs';
const { privateKey } = await generateKeyPair('ES256', { extractable: true });
const env = { APPLE_IAP_PRIVATE_KEY: await exportPKCS8(privateKey), APPLE_IAP_KEY_ID: 'test-key', APPLE_IAP_ISSUER_ID: 'test-issuer' };
const body = { store: 'appstore', country: 'ru', productId: 'u.pdd.pddApp.premium.week', transactionId: '123' };
const transaction = (overrides = {}) => ({ bundleId: 'ru.pdd.pddApp', productId: body.productId, transactionId: '123', originalTransactionId: '100', environment: 'Production', expiresDate: Date.now() + 7 * 86400000, ...overrides });
async function signed(data) { return new SignJWT(data).setProtectedHeader({ alg: 'ES256' }).sign(privateKey); }
async function withApple(callback, run) { const original = globalThis.fetch; globalThis.fetch = callback; try { return await run(); } finally { globalThis.fetch = original; } }
test('production Apple payment verifies and preserves exact expiry', async () => {
  const data = transaction();
  await withApple(async url => { assert.equal(String(url), 'https://api.storekit.apple.com/inApps/v1/transactions/123'); return Response.json({ signedTransactionInfo: await signed(data) }); }, async () => {
    const result = await verifyStorePurchase(body, env, 'apple_test');
    assert.equal(result.active, true); assert.equal(result.expiresAt, new Date(data.expiresDate).toISOString()); assert.equal(result.key, 'appstore:100');
  });
});
test('buyer evidence uses the verified store response rather than client price or environment', async () => {
  for (const [patch, paid, refunded] of [[{ price: 99000 }, true, false], [{ price: 0 }, false, false], [{}, null, false], [{ price: 99000, revocationDate: Date.now() }, true, true]]) {
    const data = transaction(patch);
    await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(data, 5) : Response.json({ signedTransactionInfo: await signed(data) }), async () => {
      const result = await verifyStorePurchase({ ...body, price: 1, environment: 'Sandbox', paid: false }, env, 'apple_test');
      assert.equal(result.reference.paid, paid);
      assert.equal(result.reference.refunded, refunded);
      assert.equal(result.reference.environment, 'Production');
      assert.equal(result.reference.evidenceVersion, 1);
    });
  }
});
test('production not found falls back to sandbox', async () => {
  const hosts = [];
  await withApple(async url => { hosts.push(new URL(url).hostname); if (hosts.length === 1) return Response.json({ errorCode: 4040010 }, { status: 404 }); return Response.json({ signedTransactionInfo: await signed(transaction({ environment: 'Sandbox' })) }); }, async () => assert.equal((await verifyStorePurchase(body, env, 'apple_test')).active, true));
  assert.deepEqual(hosts, ['api.storekit.apple.com', 'api.storekit-sandbox.apple.com']);
});
test('explicit sandbox validates sandbox environment', async () => {
  await withApple(async url => { assert.equal(new URL(url).hostname, 'api.storekit-sandbox.apple.com'); return Response.json({ signedTransactionInfo: await signed(transaction({ environment: 'Sandbox' })) }); }, async () => assert.equal((await verifyStorePurchase(body, { ...env, APPLE_IAP_ENVIRONMENT: 'sandbox' }, 'apple_test')).active, true));
});
test('Apple authentication and temporary failures do not fall back or grant', async () => {
  for (const status of [401, 403, 429, 500]) { let calls = 0; await withApple(async () => { calls++; return new Response('', { status }); }, async () => assert.rejects(verifyStorePurchase(body, env, 'apple_test'))); assert.equal(calls, 1); }
});
test('wrong bundle, product, transaction, environment and invalid expiry fail closed', async () => {
  for (const changes of [{ bundleId: 'other' }, { productId: 'other' }, { transactionId: '999' }, { environment: 'Sandbox' }, { expiresDate: null }, { originalTransactionId: undefined }]) {
    await withApple(async () => Response.json({ signedTransactionInfo: await signed(transaction(changes)) }), async () => assert.rejects(verifyStorePurchase(body, env, 'apple_test')));
  }
});
test('expired and refunded transactions do not grant access', async () => {
  for (const changes of [{ expiresDate: Date.now() - 1000 }, { revocationDate: Date.now() }]) {
    await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(transaction(changes), 2) : Response.json({ signedTransactionInfo: await signed(transaction(changes)) }), async () => assert.equal((await verifyStorePurchase(body, env, 'apple_test')).active, false));
  }
});
test('purchase endpoint grants access, restore is idempotent, another account is rejected', async () => {
  const records = new Map(), owners = new Map();
  const e = { ...env, SHARED_SECRET: 'test-secret', SESSION_SECRET: 'test-session', INSTALLS: { get: async k => records.get(k) ?? null, put: async (k, v) => records.set(k, v) }, PURCHASE_CLAIMS: { idFromName: k => k, get: k => ({ fetch: async (_, options) => { const { userId } = JSON.parse(options.body); if (owners.has(k) && owners.get(k) !== userId) return new Response('', { status: 403 }); owners.set(k, userId); return Response.json({ ok: true }); } }) } };
  const data = transaction({ appAccountToken: await accountTokenForUserId('apple_test') });
  const purchase = async id => {
    const token = await signSession(e, { user: { id, provider: 'apple', email: 'test@example.com' }, expiresAt: Date.now() + 60000, generation: '' });
    return worker.fetch(new Request('https://test/api/user/purchase', { method: 'POST', headers: { 'content-type': 'application/json', 'x-install-secret': e.SHARED_SECRET, authorization: `Bearer ${token}` }, body: JSON.stringify({ ...body, userId: id }) }), e);
  };
  await withApple(async () => Response.json({ signedTransactionInfo: await signed(data) }), async () => {
    for (let i = 0; i < 2; i++) { const response = await purchase('apple_test'); assert.equal(response.status, 200); const result = await response.json(); assert.equal(result.isPremium, true); assert.equal(result.premiumExpiresAt, new Date(data.expiresDate).toISOString()); }
    assert.equal((await purchase('apple_other')).status, 403); assert.equal(JSON.parse(records.get('user:apple_test')).verifiedPurchase.transactionId, '123'); assert.equal(records.has('user:apple_other'), false);
  });
});

async function statusResponse(data, status = 1, renewal) {
  return Response.json({ environment: data.environment, bundleId: data.bundleId,
    data: [{ lastTransactions: [{ originalTransactionId: data.originalTransactionId, status,
      signedTransactionInfo: await signed(data), ...(renewal ? { signedRenewalInfo: await signed(renewal) } : {}) }] }] });
}
async function historyResponse(entries, { hasMore = false, revision = 'complete' } = {}) {
  return Response.json({ environment: 'Production', bundleId: 'ru.pdd.pddApp', hasMore, revision,
    signedTransactions: await Promise.all(entries.map(signed)) });
}
test('one quarterly Apple renewal notification for repeated verified callbacks', async () => {
  const id = 'apple_test', productId = 'ru.pdd.pddApp.sub.3months';
  const records = new Map([['user:' + id, JSON.stringify({ id, app: 'ru' })]]);
  const effects = [];
  const e = { ...env, __ACCOUNT_ID: id, BOT_TOKEN: 'test', CHAT_ID: 'test', __DURABLE_EFFECTS: effects,
    INSTALLS: { get: async key => records.get(key), put: async (key, value) => records.set(key, value) },
    PURCHASE_CLAIMS: { idFromName: key => key, get: () => ({ fetch: async () => Response.json({ userId: id }) }) } };
  const purchaseDate = Date.now() - 60000;
  const data = transaction({ productId, purchaseDate, price: 290000, transactionReason: 'RENEWAL' });
  const original = transaction({ transactionId: '100', purchaseDate: purchaseDate - 90 * 86400000, price: 290000 });
  let historyRequests = 0;
  const event = renewalEvent => new Request('https://internal/_account/iap-event', {
    method: 'POST', body: JSON.stringify({ reference: { ...body, productId }, key: 'appstore:100', renewalEvent }) });
  await withApple(async url => {
    const endpoint = new URL(url);
    if (endpoint.pathname.includes('/history/')) {
      historyRequests++;
      assert.equal(endpoint.pathname, '/inApps/v2/history/123');
      assert.equal(endpoint.searchParams.get('productType'), 'AUTO_RENEWABLE');
      assert.equal(endpoint.searchParams.get('endDate'), String(purchaseDate + 1));
      return historyResponse([original]);
    }
    return endpoint.pathname.includes('/subscriptions/') ? statusResponse(data)
      : Response.json({ signedTransactionInfo: await signed(data) });
  }, async () => {
    for (const renewal of [false, true, true]) {
      assert.equal((await handleAccountMaintenance('/_account/iap-event', event(renewal), e)).status, 200);
      assert.equal(effects.filter(effect => effect.kind === 'telegram').length, Number(renewal));
    }
    const [notice] = effects.filter(effect => effect.kind === 'telegram');
    assert.ok(notice.text.startsWith('✅⭐⭐\n<b>1-е продление Premium</b>'));
    assert.equal(historyRequests, 1);
  });
});

test('Apple payment number follows purchase dates across pages and counts each paid period once', async () => {
  const purchaseDate = Date.now() - 60000;
  const current = transaction({ purchaseDate, price: 990, transactionReason: 'RENEWAL' });
  const earlier = (transactionId, changes = {}) => transaction({ transactionId, price: 990,
    purchaseDate: purchaseDate - 7 * 86400000, ...changes });
  const originalTrial = earlier('100', { price: 0, offerDiscountType: 'FREE_TRIAL' });
  const paid = [earlier('121'), earlier('122', { purchaseDate: purchaseDate - 3600000 })];
  const refunded = earlier('120', { revocationDate: Date.now() });
  const otherSubscription = earlier('110', { originalTransactionId: '109' });
  const later = earlier('124', { purchaseDate: purchaseDate + 1 });
  const revisions = [];
  await withApple(async url => {
    const endpoint = new URL(url);
    if (!endpoint.pathname.includes('/history/')) return Response.json({ signedTransactionInfo: await signed(current) });
    const revision = endpoint.searchParams.get('revision');
    revisions.push(revision);
    return revision
      ? historyResponse([originalTrial, ...paid, refunded, later, current])
      : historyResponse([paid[0], refunded, otherSubscription], { hasMore: true, revision: 'next' });
  }, async () => {
    const result = await verifyStorePurchase(body, env, 'apple_test');
    assert.equal(await result.getPaymentNumber(), 3);
    assert.deepEqual(revisions, [null, 'next']);
  });
});
test('restoring an App Store receipt logs only a current paid period and uses Apple price and date', async () => {
  const id = 'apple_test';
  const appAccountToken = await accountTokenForUserId(id);
  const purchaseDate = Date.now() - 60000;
  const expired = Date.now() - 1000;
  const gracePeriodExpiresDate = Date.now() + 86400000;
  const cases = [
    { patch: { expiresDate: expired }, status: 3, active: false },
    { patch: { expiresDate: expired }, status: 4, active: true },
    { patch: { revocationDate: expired }, active: false },
    { patch: { environment: 'Sandbox' }, active: true },
    { patch: { price: 0 }, active: true },
    { patch: { price: null }, active: true },
    { patch: { purchaseDate: Date.now() - 31 * 86400000 }, active: true },
    { patch: { purchaseDate: Date.now() + 3600000 }, active: true },
    { patch: {}, active: true, shouldLog: true },
  ];
  for (const { patch, status, active, shouldLog = false } of cases) {
    const records = new Map(), effects = [];
    const data = transaction({ transactionReason: 'RENEWAL', appAccountToken, purchaseDate, price: 990, currency: 'USD', ...patch });
    const renewal = { originalTransactionId: data.originalTransactionId, environment: data.environment,
      autoRenewStatus: 1, gracePeriodExpiresDate };
    const e = { ...env, SHARED_SECRET: crypto.randomUUID(), SESSION_SECRET: crypto.randomUUID(),
      BOT_TOKEN: 'test', CHAT_ID: 'test', __DURABLE_EFFECTS: effects,
      APPLE_IAP_ENVIRONMENT: data.environment === 'Sandbox' ? 'sandbox' : 'production',
      INSTALLS: { get: async key => records.get(key), put: async (key, value) => records.set(key, value) },
      PURCHASE_CLAIMS: { idFromName: key => key, get: () => ({ fetch: async () => Response.json({ ok: true }) }) } };
    const token = await signSession(e, { user: { id, provider: 'apple' }, expiresAt: Date.now() + 60000, generation: '' });
    const restore = () => worker.fetch(new Request('https://test/api/user/purchase', {
      method: 'POST', headers: { 'x-install-secret': e.SHARED_SECRET, authorization: `Bearer ${token}` },
      body: JSON.stringify({ ...body, price: '99 ₽' }),
    }), e);
    let historyRequests = 0;
    await withApple(async url => {
      const path = new URL(url).pathname;
      if (path.includes('/history/')) {
        historyRequests++;
        return new Response('', { status: 503 });
      }
      return path.includes('/subscriptions/') ? statusResponse(data, status, renewal)
        : Response.json({ signedTransactionInfo: await signed(data) });
    }, async () => {
      for (let attempt = 0; attempt < 2; attempt++) {
        const response = await restore();
        assert.equal(response.status, 200);
        assert.equal((await response.json()).isPremium, active);
      }
    });
    assert.equal(records.has('notified_purch:123'), shouldLog);
    assert.equal(historyRequests, Number(shouldLog));
    const profile = JSON.parse(records.get('user:' + id));
    // Legacy Apple receipts can grant access without a price. The profile keeps
    // the verified receipt date while the purchase feed requires proof of payment.
    const profileHasReceipt = data.environment === 'Production' && data.price !== 0 && !data.revocationDate;
    assert.equal(profile.purchasedAt, profileHasReceipt ? new Date(data.purchaseDate).toISOString() : undefined);
    const purchaseEffects = effects.filter(effect => effect.kind !== 'stats' || effect.item.kind !== 'premium-revenue');
    assert.deepEqual(purchaseEffects.map(effect => effect.kind), shouldLog ? ['telegram', 'stats'] : []);
    const revenueEffects = effects.filter(effect => effect.kind === 'stats' && effect.item.kind === 'premium-revenue');
    assert.equal(revenueEffects.length, data.environment === 'Production' ? 2 : 0, 'both restores retain only analytics observations of the exact transaction');
    for (const effect of revenueEffects) {
      assert.equal(effect.item.revenue.purchasedAt, new Date(data.purchaseDate).toISOString());
      assert.equal(effect.item.revenue.refunded, Boolean(data.revocationDate));
      assert.equal(effect.item.revenue.money?.milliunits || 0, data.price || 0);
    }
    if (shouldLog) {
      assert.ok(purchaseEffects[0].text.startsWith('🔄\n<b>Продление Premium</b>'));
      assert.match(purchaseEffects[0].text, /0,99\s*\$/);
      assert.doesNotMatch(purchaseEffects[0].text, /99 ₽/);
      assert.ok(purchaseEffects[0].text.includes('Дата оплаты:</b> ' + premiumDate(data.purchaseDate)));
    }
  }
});
test('restoring an expired period finds the renewed subscription and records latest transaction', async () => {
  const old = transaction({ expiresDate: Date.now() - 1000 });
  const renewed = transaction({ transactionId: '124' });
  await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(renewed) : Response.json({ signedTransactionInfo: await signed(old) }), async () => {
    const result = await verifyStorePurchase(body, env, 'apple_test');
    assert.equal(result.active, true); assert.equal(result.reference.transactionId, '124');
    assert.equal(result.expiresAt, new Date(renewed.expiresDate).toISOString());
  });
});
test('refresh uses current subscription status, respects expiry/refund and preserves admin grant on errors', async () => {
  const old = transaction(), renewed = transaction({ transactionId: '124', expiresDate: Date.now() + 90 * 86400000 });
  for (const status of [1, 2, 3, 5]) {
    const user = { id: 'apple_test', isPremium: true, premiumSource: 'appstore', verifiedPurchase: body };
    await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(renewed, status) : Response.json({ signedTransactionInfo: await signed(old) }), async () => {
      await refreshStoreEntitlement({ ...env, INSTALLS: { put: async () => {} } }, user);
      assert.equal(user.isPremium, status === 1); assert.equal(user.verifiedPurchase.transactionId, '124');
    });
  }
  const grant = { id: 'apple_test', isPremium: true, premiumSource: 'admin_grant', premiumExpiresAt: '2030-01-01', verifiedPurchase: body };
  await withApple(async () => { throw new Error('must not query store for an admin grant'); }, async () => {
    await refreshStoreEntitlement(env, grant); assert.equal(grant.isPremium, true); assert.equal(grant.premiumExpiresAt, '2030-01-01');
  });
});
test('grace period uses the verified grace expiry', async () => {
  const old = transaction(), expired = transaction({ expiresDate: Date.now() - 1000 });
  const grace = Date.now() + 86400000;
  await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(expired, 4, { originalTransactionId: '100', environment: 'Production', gracePeriodExpiresDate: grace }) : Response.json({ signedTransactionInfo: await signed(old) }), async () => {
    const result = await verifyStorePurchase(body, env, 'apple_test', { refresh: true });
    assert.equal(result.active, true); assert.equal(result.expiresAt, new Date(grace).toISOString());
  });
});
test('temporary status failure preserves existing entitlement without extending it', async () => {
  const user = { id: 'apple_test', isPremium: true, premiumSource: 'appstore', premiumExpiresAt: '2030-01-01', verifiedPurchase: body };
  await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? new Response('', { status: 503 }) : Response.json({ signedTransactionInfo: await signed(transaction()) }), async () => {
    await refreshStoreEntitlement(env, user); assert.equal(user.isPremium, true); assert.equal(user.premiumExpiresAt, '2030-01-01');
  });
});
test('a store that does not answer ends with a bounded 503, not a hung account request', async () => {
  const { withStoreDeadline, StoreError } = await import('./store_verification.js');
  const started = Date.now();
  await assert.rejects(withStoreDeadline(new Promise(() => {}), 20), error => error instanceof StoreError && error.status === 503 && error.message === 'store verification timeout');
  assert.ok(Date.now() - started < 1000);
  assert.equal(await withStoreDeadline(Promise.resolve('fast'), 1000), 'fast');
});
test('status refresh keeps the saved entitlement when Apple is slower than its deadline', async () => {
  const user = { id: 'apple_test', isPremium: true, premiumSource: 'appstore', premiumExpiresAt: '2030-01-01', verifiedPurchase: body };
  let writes = 0;
  await withApple(() => new Promise(() => {}), async () => {
    await refreshStoreEntitlement({ ...env, INSTALLS: { put: async () => { writes++; } } }, user, { deadlineMs: 20 });
  });
  assert.equal(user.isPremium, true); assert.equal(user.premiumExpiresAt, '2030-01-01'); assert.equal(writes, 0);
});
test('status polling refreshes renewed subscription without restarting the app', async () => {
  const records = new Map(), effects = [];
  const old = transaction({ expiresDate: Date.now() - 1000 }), renewed = transaction({ transactionId: '124', purchaseDate: Date.now() - 120000, price: 1990, currency: 'USD' });
  const e = { ...env, __DURABLE_EFFECTS: effects, SHARED_SECRET: crypto.randomUUID(), SESSION_SECRET: crypto.randomUUID(), INSTALLS: { get: async k => records.get(k) ?? null, put: async (k, v) => records.set(k, v) } };
  records.set('user:apple_test', JSON.stringify({ id: 'apple_test', isPremium: true, premiumSource: 'appstore', premiumExpiresAt: new Date(old.expiresDate).toISOString(), verifiedPurchase: body }));
  const token = await signSession(e, { user: { id: 'apple_test', email: 'test@example.com' }, expiresAt: Date.now() + 60000, generation: '' });
  await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(renewed) : Response.json({ signedTransactionInfo: await signed(old) }), async () => {
    const response = await worker.fetch(new Request('https://test/api/user/status', { headers: { 'x-install-secret': e.SHARED_SECRET, authorization: `Bearer ${token}` } }), e);
    assert.equal(response.status, 200);
    const data = await response.json();
    assert.equal(data.isPremium, true); assert.equal(data.premiumExpiresAt, new Date(renewed.expiresDate).toISOString());
    assert.equal(JSON.parse(records.get('user:apple_test')).verifiedPurchase.transactionId, '124');
    assert.equal(effects.length, 1, 'an order without a verified renewal reason is only accounted');
    assert.equal(effects[0].item.kind, 'premium-revenue');
    assert.equal(effects[0].item.revenue.money.milliunits, 1990);
    assert.equal(effects[0].item.revenue.purchasedAt, new Date(renewed.purchaseDate).toISOString());
  });
});

test('refresh and Apple callback recover one paid renewal in its purchase slot, including an already saved order', async t => {
  // A delayed check the following Moscow day mirrors the missed billing recovery.
  const now = Date.UTC(2026, 11, 2, 3, 25), purchaseDate = Date.UTC(2026, 10, 30, 23, 32);
  t.mock.timers.enable({ apis: ['Date'], now });
  const id = 'apple_test', data = transaction({ purchaseDate, transactionReason: 'RENEWAL', price: 990, currency: 'USD' });
  const original = transaction({ transactionId: '100', purchaseDate: purchaseDate - 7 * 86400000, price: 990 });
  await withApple(async url => {
    const path = new URL(url).pathname;
    if (path.includes('/history/')) return historyResponse([original, data]);
    return path.includes('/subscriptions/') ? statusResponse(data) : Response.json({ signedTransactionInfo: await signed(data) });
  }, async () => {
    for (const flow of [['refresh', 'iap-event', 'refresh'], ['iap-event', 'refresh', 'iap-event']]) {
      const records = new Map([['user:' + id, JSON.stringify({ id, app: 'ru', isPremium: true,
        premiumSource: 'appstore', premiumExpiresAt: new Date(data.expiresDate).toISOString(), verifiedPurchase: body })]]);
      const effects = [];
      const e = { ...env, __ACCOUNT_ID: id, BOT_TOKEN: 'test', CHAT_ID: 'test', __DURABLE_EFFECTS: effects,
        INSTALLS: { get: async key => records.get(key), put: async (key, value) => records.set(key, value) },
        PURCHASE_CLAIMS: { idFromName: key => key, get: () => ({ fetch: async () => Response.json({ userId: id }) }) } };
      for (const action of flow) {
        const path = '/_account/' + action;
        const request = new Request('https://internal' + path, { method: 'POST', body: JSON.stringify({
          reference: body, key: 'appstore:100', renewalEvent: true,
        }) });
        assert.equal((await handleAccountMaintenance(path, request, e)).status, 200);
        t.mock.timers.tick(6 * 60000);
      }
      const notices = effects.filter(effect => effect.kind === 'telegram');
      assert.equal(notices.length, 1);
      assert.equal(notices[0].dedupKey, 'notified_purch:123');
      assert.equal(notices[0].options.topic, 'purchases');
      assert.match(notices[0].text, /1-е продление Premium/);
      const purchases = effects.filter(effect => effect.item?.kind === 'analytics');
      assert.equal(purchases.length, 1);
      assert.equal(purchases[0].item.ts, purchaseDate);
      assert.equal(purchases[0].item.event.premiumLedgerTracked, true);
    }
  });
});

async function earlyRenewalFixture(t) {
  const now = Date.UTC(2026, 11, 3, 1, 8, 29);
  const purchaseDate = Date.UTC(2026, 11, 3, 9, 8, 10);
  t.mock.timers.enable({ apis: ['Date'], now });
  const id = 'apple_early_renewal', profileKey = 'user:' + id;
  const { env: e, states, objects, restart } = fixture();
  Object.assign(e, env, { APPLE_NOTIFICATION_TOKEN: 'a'.repeat(64), BOT_TOKEN: 'test', CHAT_ID: 'test' });
  await e.INSTALLS.put(profileKey, JSON.stringify({ ...identity(id), app: 'ru' }));
  let renewal = transaction({ transactionReason: 'RENEWAL', purchaseDate, price: 99000, currency: 'RUB',
    expiresDate: purchaseDate + 7 * 86400000 });
  const initial = transaction({ transactionId: '100', purchaseDate: purchaseDate - 7 * 86400000,
    expiresDate: purchaseDate, price: 99000, currency: 'RUB' });
  const payload = { signedPayload: await signed({ notificationType: 'DID_RENEW', signedDate: now,
    data: { signedTransactionInfo: await signed(renewal) } }) };
  const notices = [], stats = [], verifiedAt = [];
  e.PURCHASE_CLAIMS = { idFromName: key => key, get: () => ({
    fetch: async () => Response.json({ userId: id }),
  }) };
  e.TELEGRAM = { idFromName: key => key, get: () => ({
    fetch: async (_url, options) => { notices.push(JSON.parse(options.body)); return Response.json({ ok: true }); },
  }) };
  e.STATS = { idFromName: key => key, get: () => ({
    fetch: async (_url, options) => { stats.push(JSON.parse(options.body)); return Response.json({ ok: true }); },
  }) };
  let providerStatus = 'active';
  return {
    purchaseDate, notices, stats, verifiedAt,
    fireAlarm: async at => {
      t.mock.timers.tick(at - Date.now());
      await states.get(id).deleteAlarm();
      await objects.get(id).alarm();
    },
    nextAlarm: () => states.get(id).getAlarm(),
    restart: async () => { restart(id); await accountRead(e, id, profileKey); },
    setStatus: value => { providerStatus = value; },
    movePurchaseTo: at => { renewal = { ...renewal, purchaseDate: at, expiresDate: at + 7 * 86400000 }; },
    deliver: () => worker.fetch(request('/api/store/apple/notifications?token=' + e.APPLE_NOTIFICATION_TOKEN, payload), e),
    run: run => withApple(async url => {
      const path = new URL(url).pathname;
      if (path.includes('/history/')) return historyResponse([initial, renewal]);
      if (path.includes('/subscriptions/')) {
        verifiedAt.push(Date.now());
        if (providerStatus === 'unavailable') return new Response('', { status: 503 });
      }
      const data = providerStatus === 'refunded' ? { ...renewal, revocationDate: Date.now() } : renewal;
      return path.includes('/subscriptions/') ? statusResponse(data, providerStatus === 'refunded' ? 5 : 1)
        : Response.json({ signedTransactionInfo: await signed(data) });
    }, run),
  };
}

test('an Apple renewal confirmed eight hours early survives restart and sends once at purchase time', async t => {
  const f = await earlyRenewalFixture(t);
  await f.run(async () => {
    for (let i = 0; i < 2; i++) assert.equal((await f.deliver()).status, 200);
    assert.equal(f.notices.length, 0);
    await f.restart();
    await f.fireAlarm(await f.nextAlarm());
    assert.equal(f.notices.length, 0);
    assert.equal(await f.nextAlarm(), f.purchaseDate);
    assert.ok(f.stats.some(item => item.kind === 'premium-revenue' && item.revenue.purchasedAt === new Date(f.purchaseDate).toISOString()));

    await f.fireAlarm(f.purchaseDate);
    assert.equal(f.verifiedAt.filter(at => at === f.purchaseDate).length, 1);
    assert.equal(f.notices.length, 1);
    const [notice] = f.notices;
    assert.equal(notice.topic, 'purchases');
    assert.equal(notice.dedupKey, 'notified_purch:123');
    assert.match(notice.text, /1-е продление Premium/);
    assert.ok(notice.text.includes('Дата оплаты:</b> ' + premiumDate(f.purchaseDate)));
    assert.ok(notice.text.includes('Уведомление: ' + premiumDate(f.purchaseDate)));
    assert.equal((await f.deliver()).status, 200);
    await f.fireAlarm(await f.nextAlarm());
    assert.equal(f.notices.length, 1);
  });
});

test('a scheduled Apple renewal retries a failed verification and suppresses a refund at delivery', async t => {
  const f = await earlyRenewalFixture(t);
  await f.run(async () => {
    assert.equal((await f.deliver()).status, 200);
    await f.fireAlarm(await f.nextAlarm());
    f.setStatus('unavailable');
    await f.fireAlarm(f.purchaseDate);
    assert.equal(f.notices.length, 0);
    const retryAt = await f.nextAlarm();
    assert.ok(retryAt > f.purchaseDate && retryAt <= f.purchaseDate + 65000);

    f.setStatus('refunded');
    await f.restart();
    await f.fireAlarm(retryAt);
    assert.ok(f.stats.some(item => item.kind === 'premium-revenue' && item.revenue.refunded === true));
    assert.equal(f.notices.length, 0);
    assert.equal(await f.nextAlarm(), null);
  });
});

test('a changed Apple purchase date keeps the renewal scheduled at the new time', async t => {
  const f = await earlyRenewalFixture(t);
  await f.run(async () => {
    assert.equal((await f.deliver()).status, 200);
    await f.fireAlarm(await f.nextAlarm());
    const newPurchaseTime = f.purchaseDate + 60 * 60000;
    f.movePurchaseTo(newPurchaseTime);
    await f.fireAlarm(f.purchaseDate);
    assert.equal(f.notices.length, 0);
    assert.equal(await f.nextAlarm(), newPurchaseTime);

    await f.fireAlarm(newPurchaseTime);
    assert.equal(f.notices.length, 1);
    assert.ok(f.notices[0].text.includes('Дата оплаты:</b> ' + premiumDate(newPurchaseTime)));
  });
});

test('background Apple checks do not send old, expired, unpriced, free, sandbox, refunded or initial receipts as renewals', async () => {
  const id = 'apple_test', now = Date.now();
  const cases = [{ purchaseDate: now - 31 * 86400000 }, { expiresDate: now - 1000 },
    { price: null }, { price: 0 }, { environment: 'Sandbox' }, { revocationDate: now },
    { transactionReason: 'PURCHASE' }, { purchaseDate: now + 3600000 }];
  for (const patch of cases) {
    const data = transaction({ purchaseDate: now - 60000, price: 990, currency: 'USD',
      transactionReason: 'RENEWAL', ...patch });
    const records = new Map([['user:' + id, JSON.stringify({ id, app: 'ru', isPremium: true,
      premiumSource: 'appstore', premiumExpiresAt: new Date(data.expiresDate).toISOString(), verifiedPurchase: body })]]);
    const effects = [];
    const e = { ...env, __ACCOUNT_ID: id, BOT_TOKEN: 'test', CHAT_ID: 'test', __DURABLE_EFFECTS: effects,
      APPLE_IAP_ENVIRONMENT: data.environment === 'Sandbox' ? 'sandbox' : 'production',
      INSTALLS: { get: async key => records.get(key), put: async (key, value) => records.set(key, value) } };
    await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(data, 1)
      : Response.json({ signedTransactionInfo: await signed(data) }), async () => {
      assert.equal((await handleAccountMaintenance('/_account/refresh', new Request('https://internal/_account/refresh'), e)).status, 200);
    });
    assert.equal(effects.some(effect => effect.kind === 'telegram' || effect.item?.kind === 'analytics'), false, JSON.stringify(patch));
    assert.equal(records.has('notified_purch:123'), false);
  }
});

test('Apple renewal status is read even outside grace period', async () => {
  for (const value of [0, 1, undefined]) {
    const data = transaction();
    await withApple(async url => new URL(url).pathname.includes('/subscriptions/')
      ? statusResponse(data, 1, { originalTransactionId: '100', environment: 'Production', autoRenewStatus: value })
      : Response.json({ signedTransactionInfo: await signed(data) }), async () => {
      const result = await verifyStorePurchase(body, env, 'apple_test', { refresh: true });
      assert.equal(result.autoRenewEnabled, value === 1 ? true : value === 0 ? false : null);
      assert.equal(result.active, true);
    });
  }
});

test('a refund of an earlier Apple period updates its revenue while latest renewal still grants access', async () => {
  const id = 'apple_test', effects = [], records = new Map([['user:' + id, JSON.stringify({ id, app: 'ru' })]]);
  const old = transaction({ price: 990, currency: 'USD', purchaseDate: Date.now() - 8 * 86400000, revocationDate: Date.now(), expiresDate: Date.now() - 86400000 });
  const latest = transaction({ transactionId: '124', price: 1990, currency: 'USD', purchaseDate: Date.now() - 86400000 });
  const e = { ...env, __ACCOUNT_ID: id, __DURABLE_EFFECTS: effects,
    INSTALLS: { get: async key => records.get(key), put: async (key, value) => records.set(key, value) },
    PURCHASE_CLAIMS: { idFromName: key => key, get: () => ({ fetch: async () => Response.json({ userId: id }) }) } };
  await withApple(async url => new URL(url).pathname.includes('/subscriptions/') ? statusResponse(latest)
    : Response.json({ signedTransactionInfo: await signed(old) }), async () => {
    const response = await handleAccountMaintenance('/_account/iap-event', new Request('https://internal/_account/iap-event', {
      method: 'POST', body: JSON.stringify({ reference: body, key: 'appstore:100', renewalEvent: false }) }), e);
    assert.equal(response.status, 200);
  });
  assert.equal(JSON.parse(records.get('user:' + id)).isPremium, true);
  const observations = effects.map(effect => effect.item?.revenue).filter(Boolean);
  assert.equal(observations.length, 2);
  assert.equal(observations[0].refunded, true);
  assert.equal(observations[1].refunded, false);
  assert.notEqual(observations[0].id, observations[1].id);
  assert.equal(effects.some(effect => effect.kind === 'telegram'), false);
});

test('unpublished quarterly SKUs verify the store period, including the free trial and its first paid renewal', async () => {
  const now = Date.now();
  for (const suffix of ['v2', 'trial3d', 'trial3d.legacy']) {
    const productId = 'ru.pdd.pddApp.sub.3months.' + suffix;
    const free = suffix.startsWith('trial3d');
    const current = transaction({ productId, price: free ? 0 : 370000, expiresDate: now + (free ? 3 : 90) * 86400000 });
    const renewal = transaction({ productId, transactionId: '124', price: 370000, expiresDate: current.expiresDate + 90 * 86400000 });
    await withApple(async url => new URL(url).pathname.includes('/subscriptions/')
      ? statusResponse(renewal) : Response.json({ signedTransactionInfo: await signed(current) }), async () => {
      const start = await verifyStorePurchase({ ...body, productId }, env, 'apple_test');
      assert.equal(start.active, true);
      assert.equal(start.expiresAt, new Date(current.expiresDate).toISOString());
      assert.equal(start.reference.paid, !free);
      const paid = await verifyStorePurchase({ ...body, productId }, env, 'apple_test', { refresh: true });
      assert.equal(paid.key, start.key);
      assert.equal(paid.expiresAt, new Date(renewal.expiresDate).toISOString());
      assert.equal(paid.reference.paid, true);
    });
  }
});

test('verified trial, cancellation and first paid order go to their own Telegram topics once', async () => {
  const id = 'apple_test', productId = 'ru.pdd.pddApp.sub.3months.trial3d';
  const records = new Map([['user:' + id, JSON.stringify({ id, app: 'ru' })]]);
  const effects = [];
  const e = { ...env, __ACCOUNT_ID: id, BOT_TOKEN: 'test', CHAT_ID: 'test', __DURABLE_EFFECTS: effects,
    INSTALLS: { get: async key => records.get(key), put: async (key, value) => records.set(key, value) },
    PURCHASE_CLAIMS: { idFromName: key => key, get: () => ({ fetch: async () => Response.json({ userId: id }) }) } };
  const purchaseDate = Date.now() - 60000;
  const originalTrial = transaction({ transactionId: '100', productId, purchaseDate: purchaseDate - 93 * 86400000,
    price: 0, offerDiscountType: 'FREE_TRIAL' });
  let data = { ...originalTrial, transactionId: '123' };
  let firstCharge;
  let autoRenewStatus = 1;
  const deliver = async renewalEvent => {
    const request = new Request('https://internal/_account/iap-event', { method: 'POST',
      body: JSON.stringify({ reference: { ...body, productId, transactionId: data.transactionId },
        key: 'appstore:100', renewalEvent }) });
    assert.equal((await handleAccountMaintenance('/_account/iap-event', request, e)).status, 200);
  };
  await withApple(async url => {
    const path = new URL(url).pathname;
    if (path.includes('/history/')) return historyResponse([originalTrial, firstCharge, data]);
    return path.includes('/subscriptions/')
      ? statusResponse(data, 1, { originalTransactionId: '100', environment: 'Production', autoRenewStatus })
      : Response.json({ signedTransactionInfo: await signed(data) });
  }, async () => {
    await deliver(false);
    autoRenewStatus = 0;
    await deliver(false); await deliver(false);
    autoRenewStatus = 1;
    await deliver(false);
    firstCharge = data = transaction({ productId, price: 370000, transactionId: '124',
      purchaseDate: purchaseDate - 90 * 86400000, transactionReason: 'RENEWAL' });
    await deliver(true); await deliver(true);
    data = { ...data, transactionId: '125', purchaseDate };
    await deliver(true);
  });
  const messages = effects.filter(item => item.kind === 'telegram');
  assert.deepEqual(messages.map(item => item.options.topic), ['subscriptions', 'subscriptions', 'purchases', 'purchases']);
  for (const [i, pattern] of [/бесплатный пробный период/, /Отключено автопродление/, /Первая оплата после пробного периода/, /1-е продление Premium/].entries()) {
    assert.match(messages[i].text, pattern);
  }
  for (const message of messages.filter(item => item.options.topic === 'purchases')) {
    assert.ok(message.text.includes('<b>Код аккаунта:</b> <code>PDD-906F1DE2BD77</code>'));
  }
});
