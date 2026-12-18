import { test } from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPair, exportPKCS8, SignJWT } from 'jose';
import { PurchaseClaims } from './purchase_claims.js';
import { resubscriptionStart, reconcileAppleResubscription } from './apple_resubscription.js';
import { fixture, request as fixtureRequest, session } from './fixture-account.mjs';
import { accountRead } from './account_state.js';
import { verifyStorePurchase, refreshStoreEntitlement, claimPurchase } from './store_verification.js';
import worker, { handleAccountMaintenance } from './worker.js';
import { signSession } from './user_auth.js';
import { accountTokenForUserId } from './store_account.js';
import { premiumDate } from './premium_message.js';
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
    { patch: { transactionReason: 'PURCHASE' }, active: true, shouldLog: true },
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
      body: JSON.stringify({ ...body, productId: data.productId, price: '99 ₽', purchaseEntry: 'onboarding' }),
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
    assert.equal(historyRequests, Number(shouldLog && data.transactionReason === 'RENEWAL'));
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
      const initialPurchase = data.transactionReason === 'PURCHASE';
      if (initialPurchase) assert.match(purchaseEffects[0].text, /<b>Покупка Premium<\/b>/);
      else assert.ok(purchaseEffects[0].text.startsWith('🔄\n<b>Продление Premium</b>'));
      assert.equal(purchaseEffects[0].text.includes('Переход к оплате:</b> онбординг'), initialPurchase);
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

async function resubFixture() {
  const oldId = 'apple_previous', id = 'yandex_new';
  const oldToken = await accountTokenForUserId(oldId), newToken = await accountTokenForUserId(id);
  const now = Date.now();
  const current = transaction({ appAccountToken: newToken, inAppOwnershipType: 'PURCHASED',
    transactionReason: 'PURCHASE', purchaseDate: now - 10000, price: 99000 });
  const trial = { ...current, transactionId: '122', isUpgraded: true,
    purchaseDate: now - 15000, price: 0, offerDiscountType: 'FREE_TRIAL' };
  const previous = { ...current, appAccountToken: oldToken, transactionId: '101',
    purchaseDate: now - 90000000, expiresDate: now - 20000 };
  const source = { id: oldId, verifiedPurchases: { appstore: { ...body, transactionId: '101', environment: 'Production' } },
    entitlements: { appstore: { expiresAt: new Date(previous.expiresDate).toISOString() } } };
  const records = new Map([['user:' + id, JSON.stringify({ id, entitlements: { referral: { expiresAt: '2099-01-01' } } })]]);
  const data = new Map([['owner', oldId]]);
  const claims = new PurchaseClaims({ storage: { get: k => data.get(k),
    transaction: fn => fn({ get: k => data.get(k), put: (k,v) => data.set(k,v) }) } });
  const e = { ...env, __ACCOUNT_ID: id, __DURABLE_EFFECTS: [],
    INSTALLS: { get: async k => records.get(k), put: async (k,v) => records.set(k,v) },
    ACCOUNTS: { idFromName: k => k, get: k => ({ fetch: async () => {
      assert.equal(k, oldId); return Response.json({ value: JSON.stringify(source) });
    } }) },
    PURCHASE_CLAIMS: { idFromName: k => k, get: k => ({ fetch: (url, opts) => {
      assert.equal(k, 'appstore:100'); return claims.fetch(new Request(url, opts));
    } }) } };
  const history = [trial, current, previous];
  const fetch = u => {
    const path = new URL(u).pathname;
    if (path.includes('/history/')) return historyResponse(history);
    if (path.includes('/subscriptions/')) return statusResponse(current, 1,
      { environment: 'Production', originalTransactionId: '100', autoRenewStatus: 1 });
    return signed(current).then(signedTransactionInfo => Response.json({ signedTransactionInfo }));
  };
  return { oldId, id, oldToken, newToken, current, trial, previous, history, source, records, data, claims, e, fetch };
}

test('Apple resubscription requires a new purchase after a lapse, including upgraded trial', async () => {
  const { oldToken, newToken, current, trial, previous, history } = await resubFixture();
  const check = (list, latest = current) => resubscriptionStart(list, latest, previous, oldToken, newToken);
  assert.equal(check(history), trial.purchaseDate);
  assert.equal(check([current, previous]), current.purchaseDate);
  for (const patch of [{ appAccountToken: oldToken }, { appAccountToken: undefined },
      { inAppOwnershipType: 'FAMILY_SHARED' }, { transactionReason: 'RENEWAL' },
      { revocationDate: Date.now() }, { environment: 'Sandbox' }, { purchaseDate: previous.expiresDate }]) {
    assert.equal(check([{ ...trial, ...patch }, current, previous]), null);
  }
  for (const patch of [{ appAccountToken: undefined }, { transactionId: '102' }, { isUpgraded: true },
      { expiresDate: current.expiresDate }, { originalTransactionId: '200' }]) {
    assert.equal(check([current, { ...previous, ...patch }]), null);
  }
  assert.equal(check(history, { ...current, isUpgraded: true }), null);
  assert.equal(check(history, { ...current, revocationDate: 1 }), null);
  assert.equal(check(history, { ...current, transactionId: '102' }), null);
});

test('Apple support recovery uses current paid receipt, preserves referral and is idempotent', async () => {
  const { e, id, current, data, records, source, fetch, claims, oldId } = await resubFixture();
  const before = JSON.stringify(source);
  const run = () => handleAccountMaintenance('/_account/apple-resubscription',
    new Request('https://internal/', { method: 'POST', body: JSON.stringify(body) }), e);
  await withApple(fetch, async () => {
    assert.equal((await run()).status, 200);
    assert.equal(data.get('owner'), id);
    const user = JSON.parse(records.get('user:' + id));
    assert.equal(user.entitlements.appstore.expiresAt, new Date(current.expiresDate).toISOString());
    assert.equal(user.premiumSource, 'referral');
    assert.equal(user.autoRenewEnabled, true);
    assert.equal(user.verifiedPurchases.appstore.transactionId, body.transactionId);
    assert.equal(JSON.stringify(source), before);
    const count = e.__DURABLE_EFFECTS.length;
    assert.equal((await run()).status, 200);
    assert.equal(e.__DURABLE_EFFECTS.length, count);
    const stale = await claims.fetch(new Request('https://purchase-claims/resubscribe', {
      method: 'POST', body: JSON.stringify({ expectedOwner: oldId, userId: 'google_other', start: Date.now() }) }));
    assert.equal(stale.status, 403);
    assert.equal(data.get('owner'), id);
  });
});

test('Apple purchase checks both profiles, proof completeness and current status before changing a claim', async () => {
  for (const mode of ['active','target','expired','grace','missing','partial','missingToken','ok']) {
    const { id, oldId, e, source, current, data, history, fetch, records } = await resubFixture();
    if (mode === 'active') source.entitlements.appstore.expiresAt = '2099-01-01';
    if (mode === 'target') records.set('user:' + id, JSON.stringify({id, entitlements:{appstore:{expiresAt:null}}}));
    if (mode === 'missing') delete source.verifiedPurchases;
    const api = u => {
      if (mode === 'partial' && u.includes('/history/')) return historyResponse(history, { hasMore:true });
      if (u.includes('/subscriptions/')) {
        if (mode === 'missingToken') return statusResponse({ ...current, appAccountToken: undefined });
        if (mode === 'expired' || mode === 'grace') return statusResponse(current, mode === 'expired' ? 2 : 4);
      }
      return fetch(u);
    };
    await withApple(api, async () => {
      const verified = await verifyStorePurchase(body,e,id);
      if (mode === 'ok') {
        assert.equal((await claimPurchase(e,id,verified)).orderId, current.transactionId);
        assert.equal(data.get('owner'), id);
      } else {
        await assert.rejects(claimPurchase(e,id,verified), /another account/);
        assert.equal(data.get('owner'), oldId);
      }
    });
  }
});

test('expired operator request cannot invoke a repair', async () => {
  const env = { INSTALLS: { get: () => JSON.stringify({ userId:'apple_test', transactionId:'123',
    productId:body.productId, until: Date.now()-1 }) }, ACCOUNTS: { idFromName: () => assert.fail() } };
  await reconcileAppleResubscription(env);
});

for (const repair of [false, true]) test('Apple resubscription through AccountState and ' +
    (repair ? 'maintenance' : 'session'), async () => {
  const { e, id, oldId, current, source, data, fetch } = await resubFixture();
  const { env: runtime, restart } = fixture();
  Object.assign(runtime, env, { PURCHASE_CLAIMS: e.PURCHASE_CLAIMS });
  await runtime.INSTALLS.put('user:' + oldId, JSON.stringify(source));
  await runtime.INSTALLS.put('user:' + id, JSON.stringify({id,provider:'yandex'}));
  await runtime.INSTALLS.put('ops:apple-resubscription:v1',
    JSON.stringify({ ...body, userId:id, until:Date.now()+300000 }));
  await withApple(fetch, async () => {
    if (repair) await reconcileAppleResubscription(runtime);
    else {
      const r = await worker.fetch(fixtureRequest('/api/user/purchase', body, await session(runtime,id)), runtime);
      assert.equal(r.status,200);
    }
    restart(id);
    const saved = JSON.parse(await accountRead(runtime,id,'user:'+id));
    assert.equal(saved.isPremium,true);
    assert.equal(saved.premiumExpiresAt,new Date(current.expiresDate).toISOString());
    assert.equal(saved.autoRenewEnabled,true);
    assert.equal(data.get('owner'),id);
    assert.deepEqual(JSON.parse(await accountRead(runtime,oldId,'user:'+oldId)),source);
  });
});
