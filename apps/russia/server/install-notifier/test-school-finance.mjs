import test from 'node:test';
import assert from 'node:assert/strict';
import worker, { executeAccountEffect } from './worker.js';
import { accountRead } from './account_state.js';
import { settleOrder } from './payments.js';
import { TelegramQueue } from './telegram_queue.js';
import { executeSchoolPurchaseEffect, flushSchoolPayoutNotices, handleAdminSchools } from './school_finance.js';
import { createAdminSession, adminCsrfToken } from './admin_security.js';
import { fixture, MemoryStorage, request, seedOrder, identity } from './fixture-account.mjs';

const CBR_XML = `<?xml version="1.0" encoding="windows-1251"?>
<ValCurs Date="01.12.2026" name="Foreign Currency Market">
  <Valute ID="R01235"><NumCode>840</NumCode><CharCode>USD</CharCode><Nominal>1</Nominal><Name>Доллар США</Name><Value>92,5000</Value></Valute>
  <Valute ID="R01239"><NumCode>978</NumCode><CharCode>EUR</CharCode><Nominal>1</Nominal><Name>Евро</Name><Value>100,2500</Value></Valute>
</ValCurs>`;

function makeSchoolPortalMock() {
  const recorded = [];
  const adminCalls = [];
  const acks = [];
  let notices = [];
  let failRecordAttempts = 0;

  const portal = {
    async recordPurchase(payloadJson) {
      if (failRecordAttempts > 0) {
        failRecordAttempts--;
        return JSON.stringify({ status: 503, body: { error: 'temporary_unavailable' } });
      }
      const p = JSON.parse(payloadJson);
      recorded.push(p);
      return JSON.stringify({
        status: 200,
        body: {
          id: recorded.length,
          public_code: 'TRX-MOCK' + recorded.length,
          status: p.refunded ? 'refunded' : (p.fxRateMicros || p.originalCurrency === 'RUB' || p.netKopecks != null ? 'confirmed' : 'pending_review'),
        },
      });
    },
    async pendingPayoutNotices() {
      return JSON.stringify({ status: 200, body: notices.filter(n => !n.sent) });
    },
    async ackPayoutNotices(ackJson) {
      const items = JSON.parse(ackJson);
      acks.push(...items);
      for (const item of items) {
        if (item.ok) {
          const found = notices.find(n => n.notice_id === item.notice_id);
          if (found) found.sent = true;
        }
      }
      return JSON.stringify({ status: 200, body: { updated: items.length } });
    },
    async adminFinance(op, payloadJson) {
      const payload = JSON.parse(payloadJson || '{}');
      adminCalls.push({ op, payload });
      if (op === 'overview') {
        return JSON.stringify({
          status: 200,
          body: {
            schools: [{ id: 1, name: 'Автошкола Тест', active: true, available_kopecks: 150000, reserved_kopecks: 100000, paid_kopecks: 0, confirmed_net_kopecks: 250000, reconciliation_ok: true }],
            pending_purchases: [
              { id: 10, public_code: 'TRX-USD1', channel: 'appstore', environment: 'production', external_id: 'apple-usd-1', original_currency: 'USD', original_micros: 4990000, charged_at: '2026-12-01T10:00:00.000Z', review_reason: 'fx_unavailable' },
              { id: 11, public_code: 'TRX-WEB1', channel: 'web', environment: 'production', external_id: '00000000-0000-0000-0000-000000000111', original_currency: 'RUB', charged_at: '2026-12-01T10:00:00.000Z', review_reason: 'mismatch' },
            ],
            payouts: [],
            totals: { confirmed_net_kopecks: 250000, available_kopecks: 150000, reserved_kopecks: 100000, paid_kopecks: 0, pending_purchases_count: 2, open_payouts_count: 1 },
          },
        });
      }
      return JSON.stringify({ status: 200, body: { ok: true, op, payload } });
    },
  };

  return {
    binding: { getByName: () => portal },
    recorded,
    adminCalls,
    acks,
    setNotices(list) { notices = list.map(item => ({ ...item, sent: false })); },
    setFailRecordAttempts(n) { failRecordAttempts = n; },
  };
}

test('Platega settleOrder pushes durable school-purchase effect and retries via AccountState without blocking Premium', async () => {
  const { env, objects } = fixture();
  const portalMock = makeSchoolPortalMock();
  env.SCHOOL_PORTAL = portalMock.binding;

  const user = { ...identity('google_sbp'), app: 'ru' };
  await env.INSTALLS.put('user:google_sbp', JSON.stringify(user));
  const order = await seedOrder(env, {
    orderId: '11111111-1111-1111-1111-111111111111',
    txId: 'tx-370',
    userId: 'google_sbp',
    tier: 'year',
    days: 365,
    amount: 370,
    currency: 'RUB',
  });

  // First SchoolPortal write fails once -> AccountState retains effect and grants Premium immediately!
  portalMock.setFailRecordAttempts(1);
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async url => {
    if (String(url).includes('app.platega.io/transaction/')) {
      return Response.json({
        id: 'tx-370',
        status: 'CONFIRMED',
        payload: order.orderId,
        paymentDetails: { amount: 370, currency: 'RUB' },
      });
    }
    throw new Error('Unexpected fetch ' + url);
  };

  try {
    const callbackRes = await worker.fetch(
      request('/api/pay/platega/callback', { id: 'tx-370', payload: order.orderId }, null, {
        'x-merchantid': env.PLATEGA_MERCHANT_ID,
        'x-secret': env.PLATEGA_SECRET,
      }),
      env,
      { waitUntil: () => {} },
    );
    assert.equal(callbackRes.status, 200);

    // User already got Premium in authoritative AccountState even before SchoolPortal succeeded
    const updatedUser = JSON.parse(await accountRead(env, 'google_sbp', 'user:google_sbp'));
    assert.ok(updatedUser.webPayments?.[order.orderId]);

    // First alarm flush hits transient 503 on SchoolPortal and retains effect (`flush()` returns pendingWork=true)
    const pendingMore = await objects.get('google_sbp').flush();
    assert.equal(pendingMore, true);
    assert.equal(portalMock.recorded.length, 0);

    // Second flush succeeds!
    const pendingAfter = await objects.get('google_sbp').flush();
    assert.equal(pendingAfter, false);
    assert.equal(portalMock.recorded.length, 1);
    assert.equal(portalMock.recorded[0].channel, 'web');
    assert.equal(portalMock.recorded[0].grossKopecks, 37000);
    assert.equal(portalMock.recorded[0].netKopecks, 37000);
    assert.equal(portalMock.recorded[0].paid, true);

    // Chargeback webhook flows through settleOrder -> AccountState -> SchoolPortal
    globalThis.fetch = async () => Response.json({
      id: 'tx-370',
      status: 'CHARGEBACKED',
      payload: order.orderId,
      paymentDetails: { amount: 370, currency: 'RUB' },
    });
    const cb2 = await worker.fetch(
      request('/api/pay/platega/callback', { id: 'tx-370', payload: order.orderId }, null, {
        'x-merchantid': env.PLATEGA_MERCHANT_ID,
        'x-secret': env.PLATEGA_SECRET,
      }),
      env,
      { waitUntil: () => {} },
    );
    assert.equal(cb2.status, 200);
    await objects.get('google_sbp').flush();
    assert.equal(portalMock.recorded.length, 2);
    assert.equal(portalMock.recorded[1].refunded, true);
    assert.equal(portalMock.recorded[1].paid, false);
  } finally {
    globalThis.fetch = originalFetch;
  }
});

test('Platega mismatch emits needsReview purchase', async () => {
  const { env } = fixture();
  const portalMock = makeSchoolPortalMock();
  env.SCHOOL_PORTAL = portalMock.binding;
  const order = {
    orderId: '22222222-2222-2222-2222-222222222222',
    txId: 'tx-mismatch',
    userId: 'google_123',
    tier: 'year',
    days: 365,
    amount: 370,
    currency: 'RUB',
    status: 'pending',
    createdAt: '2026-12-01T10:00:00.000Z',
  };
  await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));

  const originalFetch = globalThis.fetch;
  globalThis.fetch = async () => Response.json({
    id: 'tx-mismatch',
    status: 'CONFIRMED',
    payload: order.orderId,
    paymentDetails: { amount: 150, currency: 'RUB' },
  });
  try {
    await settleOrder(env, order, { jsonResponse: Response.json, esc: s => s });
    assert.equal(portalMock.recorded.length, 1);
    assert.equal(portalMock.recorded[0].needsReview, true);
    assert.equal(portalMock.recorded[0].reviewReason, 'mismatch');
    assert.equal(portalMock.recorded[0].netKopecks, 15000);
  } finally {
    globalThis.fetch = originalFetch;
  }
});

test('Store USD purchase converts via CBR FX or records pending_review when CBR unavailable; Google retries on null metadata', async () => {
  const { env } = fixture();
  const portalMock = makeSchoolPortalMock();
  env.SCHOOL_PORTAL = portalMock.binding;

  // Case 1: Apple USD with CBR XML available
  await executeSchoolPurchaseEffect(
    {
      payload: {
        channel: 'appstore',
        environment: 'production',
        externalId: 'apple-usd-ok',
        accountId: 'apple_u1',
        productId: 'premium_month',
        chargedAt: '2026-12-01T10:00:00.000Z',
        paid: true,
        refunded: false,
        originalCurrency: 'USD',
        originalMicros: 4990000,
        netOriginalMicros: 4990000,
      },
    },
    env,
    {
      fxFetch: async () => new Response(CBR_XML, { status: 200 }),
    },
  );
  assert.equal(portalMock.recorded.length, 1);
  assert.equal(portalMock.recorded[0].fxRateMicros, 92_500_000);
  assert.equal(portalMock.recorded[0].fxDate, '2026-12-01');

  // Case 2: EUR when CBR is down -> still forwards without fxRateMicros so SchoolPortal marks pending_review
  const envNoCache = fixture().env;
  envNoCache.SCHOOL_PORTAL = portalMock.binding;
  await executeSchoolPurchaseEffect(
    {
      payload: {
        channel: 'appstore',
        environment: 'production',
        externalId: 'apple-eur-pending',
        accountId: 'apple_u1',
        productId: 'premium_month',
        chargedAt: '2026-12-01T11:00:00.000Z',
        paid: true,
        refunded: false,
        originalCurrency: 'EUR',
        originalMicros: 5000000,
        netOriginalMicros: 5000000,
      },
    },
    envNoCache,
    {
      fxFetch: async () => new Response('down', { status: 503 }),
    },
  );
  assert.equal(portalMock.recorded.length, 2);
  assert.equal(portalMock.recorded[1].fxRateMicros, undefined);

  // Case 3: Google Play metadata transiently null -> throws so AccountState retries, then succeeds when available
  await assert.rejects(
    () =>
      executeSchoolPurchaseEffect(
        {
          payload: {
            channel: 'googleplay',
            environment: 'production',
            externalId: 'GPA.1234-5678-9012-00001',
            accountId: 'google_u1',
            productId: 'premium_year',
            country: 'ru',
            googleOrder: { id: 'GPA.1234-5678-9012-00001', country: 'ru' },
          },
        },
        env,
        { googleOrderDetails: async () => null },
      ),
    /metadata unavailable/,
  );

  await executeSchoolPurchaseEffect(
    {
      payload: {
        channel: 'googleplay',
        environment: 'production',
        externalId: 'GPA.1234-5678-9012-00001',
        accountId: 'google_u1',
        productId: 'premium_year',
        country: 'ru',
        googleOrder: { id: 'GPA.1234-5678-9012-00001', country: 'ru' },
      },
    },
    env,
    {
      googleOrderDetails: async () => ({
        money: { milliunits: 270000, currency: 'RUB' },
        purchasedAt: '2026-12-01T12:00:00.000Z',
        paid: true,
        refunded: false,
      }),
    },
  );
  assert.equal(portalMock.recorded.length, 3);
  assert.equal(portalMock.recorded[2].originalCurrency, 'RUB');
  assert.equal(portalMock.recorded[2].netOriginalMicros, 270_000_000);
});

test('Payout ping delivers anonymized Telegram notice with dedup and topic fallback (purchases)', async () => {
  const { env } = fixture();
  const portalMock = makeSchoolPortalMock();
  env.SCHOOL_PORTAL = portalMock.binding;
  env.BOT_TOKEN = 'test-bot-token';
  env.CHAT_ID = '-100999';
  await env.INSTALLS.put('telegram_topics', JSON.stringify({ purchases: 4242 }));

  const tgStorage = new MemoryStorage();
  const tgQueue = new TelegramQueue({ storage: tgStorage }, env);
  env.TELEGRAM = {
    idFromName: () => 'tg',
    get: () => ({ fetch: (url, init) => tgQueue.fetch(new Request(url, init)) }),
  };

  portalMock.setNotices([
    {
      notice_id: 77,
      payout_code: 'PAY-9999AABB',
      school_id: 1,
      school_name: 'Автошкола «Старт»',
      amount_kopecks: 150_000,
      status: 'new',
      due_at: '2026-12-15T15:00:00.000Z',
    },
  ]);

  const pingRes = await worker.fetch(
    new Request('https://api.pdd-drive.app/api/auth/schools/payouts/ping', { method: 'POST' }),
    env,
    { waitUntil: () => {} },
  );
  assert.equal(pingRes.status, 200);
  const pingBody = await pingRes.json();
  assert.equal(pingBody.sent, 1);
  assert.equal(portalMock.acks[0].ok, true);

  // Verify TelegramQueue stored message with fallback 'purchases' threadId and zero sensitive info
  const queued = [...(await tgStorage.list({ prefix: 'q:' })).values()];
  assert.equal(queued.length, 1);
  assert.equal(queued[0].threadId, 4242);
  assert.ok(queued[0].text.includes('PAY-9999AABB'));
  assert.ok(queued[0].text.includes('1 500 ₽'));
  assert.ok(!queued[0].text.includes('4070'));
  assert.ok(!queued[0].text.includes('ИНН'));

  // Subsequent ping sees zero pending notices
  const ping2 = await flushSchoolPayoutNotices(env, { sendTelegram: async () => Response.json({ ok: true }) });
  assert.equal(ping2.sent, 0);
});

test('Admin /api/admin/schools requires auth + CSRF and executes FX recalc & Platega recheck', async () => {
  const { env } = fixture();
  const portalMock = makeSchoolPortalMock();
  env.SCHOOL_PORTAL = portalMock.binding;

  // Unauthenticated rejected
  const unauth = await worker.fetch(new Request('https://example.invalid/api/admin/schools'), env, { waitUntil: () => {} });
  assert.equal(unauth.status, 401);

  // Cookie POST without CSRF rejected
  const sessionToken = await createAdminSession(env);
  const noCsrf = await worker.fetch(
    new Request('https://example.invalid/api/admin/schools/adjust', {
      method: 'POST',
      headers: { cookie: 'pdd_admin_token=' + sessionToken, 'content-type': 'application/json' },
      body: JSON.stringify({ schoolId: 1, amountKopecks: 50000, reason: 'test' }),
    }),
    env,
    { waitUntil: () => {} },
  );
  assert.equal(noCsrf.status, 403);

  const csrf = await adminCsrfToken(env, sessionToken);
  const fxRes = await handleAdminSchools(
    new Request('https://example.invalid/api/admin/schools/purchase/recalculate-fx', {
      method: 'POST',
      headers: { cookie: 'pdd_admin_token=' + sessionToken, 'x-admin-csrf': csrf, 'content-type': 'application/json' },
      body: JSON.stringify({ purchaseId: 10 }),
    }),
    env,
    { fxFetch: async () => new Response(CBR_XML, { status: 200 }) },
  );
  assert.equal(fxRes.status, 200);
  const fxCall = portalMock.adminCalls.find(c => c.op === 'recalculate_fx');
  assert.equal(fxCall.payload.fxRateMicros, 92_500_000);

  // Recheck Platega mismatch against live Platega order status
  await env.INSTALLS.put(
    'pay_order:00000000-0000-0000-0000-000000000111',
    JSON.stringify({
      orderId: '00000000-0000-0000-0000-000000000111',
      txId: 'tx-fixed',
      userId: 'google_123',
      tier: 'year',
      amount: 370,
      currency: 'RUB',
      confirmedAt: '2026-12-01T10:05:00.000Z',
    }),
  );
  const recheckRes = await handleAdminSchools(
    new Request('https://example.invalid/api/admin/schools/purchase/recheck', {
      method: 'POST',
      body: JSON.stringify({ purchaseId: 11 }),
    }),
    env,
    {
      readPaymentTransaction: async () => ({
        status: 'CONFIRMED',
        paymentDetails: { amount: 370, currency: 'RUB' },
      }),
    },
  );
  assert.equal(recheckRes.status, 200);
  assert.equal(portalMock.recorded.at(-1).grossKopecks, 37000);
});
