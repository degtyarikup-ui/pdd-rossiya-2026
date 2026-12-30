import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { fixture, identity, session, request, MemoryStorage } from './fixture-account.mjs';
import { TelegramQueue } from './telegram_queue.js';
import { lavaPurchaseEffect, lavaCheckoutContext } from './lava_purchase.js';
import { accountRead } from './account_state.js';
import { handleAppleWebCallback } from './apple_web_callback.js';

const id = 'yandex_42', email = 'buyer+test@example.org', origin = 'https://pdd-drive.app';
const period = 'MONTHLY', amount = 145, currency = 'RUB';
const product = '8007ac7b-877d-4fd7-98ec-9640879d3b82', offer = '09890044-38eb-44f2-bf02-45ff275000d8';
const day = 86400000;
function setup(t) {
  const f = fixture(), { env } = f;
  env.LAVA_API_KEY = crypto.randomUUID();
  const contract = crypto.randomUUID(), paymentUrl = 'https://app.lava.top/pay/' + contract;
  const bill = { id: contract, type: 'SUBSCRIPTION_FIRST_INVOICE', status: 'NEW', buyer: { email }, receipt: { currency, amount } };
  const sub = { ...bill, datetime: new Date().toISOString(), status: 'COMPLETED', subscriptionStatus: 'ACTIVE', periodicity: period,
    expiredAt: new Date(Date.now() + day * 31).toISOString(), recurrentPayments: [] };
  const mock = { bill, sub, calls: [], paymentUrl, contract, price: amount, cancellation: 204 };
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    if (url.startsWith('https://login.yandex.ru/')) {
      return Response.json({ client_id: '94aa539db4634e44bf0b209d9a2205d2', id: '42', real_name: 'User', default_email: email });
    }
    if (!url.startsWith('https://gate.lava.top/api/')) throw new Error('unexpected request');
    assert.equal(init.headers['X-Api-Key'], env.LAVA_API_KEY);
    assert.equal(init.redirect, 'manual', 'workerd must not follow a redirect with the merchant key');
    const path = url.split('/api/')[1];
    const body = init.body && JSON.parse(init.body);
    mock.calls.push({ path, method: init.method, body });
    if (path.startsWith('v2/products?')) return Response.json({ items: [{ data: { id: product, type: 'SUBSCRIPTION', offers: [
      { id: offer, prices: [{ currency, amount: mock.price, periodicity: period }, { currency, amount: 370, periodicity: 'PERIOD_90_DAYS' },
        ...(mock.halfYear ? [{ currency, amount:690, periodicity:'PERIOD_180_DAYS' }] : []),
        { currency: 'USD', amount: 1.74, periodicity: period },
        { currency: 'EUR', amount: 5, periodicity: 'MONTHLY' }] }] } }] });
    if (path === 'v3/invoice') {
      if (mock.refused) return Response.json({ details: body.promoCode ? {promoCode:'invalid'} : { email: 'private@example.com' } }, {status: mock.refused});
      if (mock.timeout) throw new Error('timeout');
      if (mock.invalidResponse) return new Response('private@example.com');
      if (mock.missingId) return Response.json({ paymentUrl: mock.paymentUrl });
      if (body.currency === 'USD') {
        const id = crypto.randomUUID();
        const receipt = { currency: 'USD', amount: 1.74 };
        mock.usd = { ...bill, id, receipt, status: 'IN_PROGRESS' };
        mock.usdSub = { ...sub, id, receipt };
        return Response.json({ id, amountTotal: receipt, paymentUrl: 'https://app.lava.top/pay/' + id }, {status:201});
      }
      return Response.json({ id: contract, amountTotal: mock.total ?? { amount, currency }, paymentUrl: mock.paymentUrl }, { status: 201 });
    }
    if (mock.usd && path === 'v2/invoices/' + mock.usd.id)
      return mock.usdUnavailable ? new Response(null, { status: 503 }) : Response.json(mock.usd);
    if (mock.usd && path === 'v1/subscriptions/' + mock.usd.id) return Response.json(mock.usdSub);
    if (path === 'v2/invoices/' + contract) return mock.unreachable ? new Response(null,{status:503}) : Response.json(bill);
    if (path === 'v1/subscriptions/' + contract) return Response.json(sub);
    if (path.startsWith('v1/subscriptions?') && init.method === 'GET')
      return Response.json({ items: mock.register ?? [] });
    if (path.startsWith('v1/subscriptions?')) return new Response(null, { status: mock.cancellation });
    throw new Error('unhandled');
  });
  let cookie = '', tag;
  const call = async (action, data = {}, opts = {}) => {
    const res = await worker.fetch(new Request('https://api.pdd-drive.app/api/lava/' + action, {
      method: 'POST', headers: { origin, 'content-type': 'application/json', cookie, ...opts },
      body: JSON.stringify({ session: tag, ...data }),
    }), env);
    const header = res.headers.get('set-cookie');
    assert.ok(![...res.headers.keys()].some(key => key.startsWith('x-pdd-lava-')));
    if (header) cookie = header.split(';')[0];
    const payload = await res.json();
    if (payload.session) tag = payload.session;
    return { code: res.status, data: payload, header };
  };
  const login = async () => {
    await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
    const signed = await call('login', { provider: 'yandex', credential: 'test' });
    assert.equal(signed.data.state, 'signed_in');
    assert.match(signed.header, /Secure; HttpOnly; SameSite=Strict/);
    assert.equal(signed.data.token, undefined);
    const result = await call('status');
    assert.equal(result.data.state, 'ready');
    assert.equal(result.data.plans.length, 2);
    return cookie.split('=')[1];
  };
  const create = (extra = {}) => call('create', { email, period, amount, consent: true, ...extra });
  const stored = async key => JSON.parse(await accountRead(env, id, key || 'user:' + id));
  const alarm = async () => {
    const store = f.states.get(id);
    const doc = await store.get('doc:lava:' + id);
    const current = JSON.parse(doc.value);
    current.next = Date.now() - 1;
    await store.put('doc:lava:' + id, { ...doc, value: JSON.stringify(current) });
    await store.put('lava-due', { id, at: current.next });
    await f.objects.get(id).alarm();
  };
  return { ...f, mock, call, login, create, stored, alarm };
}

test('Lava checkout enforces origin, existing identities, separate short session and logout', async t => {
  const { env, login, call, create, mock } = setup(t);
  assert.equal((await call('status')).data.state, 'signed_out');
  assert.equal((await call('login', {}, { origin: 'https://fake.invalid' })).code, 403);
  const token = await login();
  assert.equal((await worker.fetch(request('/api/user/status', undefined, token), env)).status, 401);
  assert.equal((await create({ session: 'previous' })).code, 409);
  assert.equal((await create({ match: '1'.repeat(32) + '.' + '0'.repeat(64) })).data.state, 'mismatch');
  assert.equal((await call('logout')).data.state, 'signed_out');
  assert.equal((await call('status', {}, { cookie: '__Host-pdd-lava=' + token })).data.state, 'signed_out');
  delete env.LAVA_API_KEY;
  assert.equal((await call('status')).data.state, 'unavailable');
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 0);
  assert.equal((await (await worker.fetch(request('/api/pay/status'), env)).json()).available, true);
});

test('web catalog failure keeps provider diagnostics private and never creates an invoice', async t => {
  const { login, env, call, mock } = setup(t);
  await login();
  const logs = [];
  Object.assign(env, { CHAT_ID: 'test', BOT_TOKEN: 'test', TELEGRAM: { idFromName: id => id,
    get: () => ({ fetch: async (url, init) => {
      if (url.endsWith('/incident')) logs.push(JSON.parse(init.body).incident);
      return Response.json({ ok: true });
    } }) } });
  mock.price = -1;
  const response = await call('status');
  assert.equal(response.code, 502);
  assert.equal(response.data.error, 'provider_unavailable');
  assert.deepEqual(logs[0].context, { stage: 'lava_catalog', lavaReason: 'catalog_price' });
  assert.ok(!JSON.stringify(response.data).includes('catalog_price'));
  assert.ok(mock.calls.every(c => c.method === 'GET'));
});

test('consent, server offer and price, one POST across tabs, URL alone cannot award access', async t => {
  const { login, create, call, stored, mock, restart } = setup(t);
  await login();
  assert.equal((await create({ consent: false })).code, 400);
  assert.equal((await create({ amount: 1 })).code, 409);
  mock.price = 200;
  assert.equal((await create()).code, 409);
  mock.price = amount;
  const results = await Promise.all([create({ offerId: 'fake' }), create()]);
  for (const r of results) assert.equal(r.data.paymentUrl, mock.paymentUrl);
  assert.equal(results.filter(r => r.data.created).length, 1);
  const other = await create({ period: 'PERIOD_90_DAYS', amount: 370 });
  assert.equal(other.data.created, undefined);
  assert.equal(other.data.period, period);
  assert.equal(other.data.amount, amount);
  const post = mock.calls.filter(c => c.method === 'POST');
  assert.equal(post.length, 1);
  assert.equal(post[0].body.offerId, offer);
  assert.equal(post[0].body.paymentProvider, undefined);
  assert.equal(post[0].body.clientUtm.utm_source, 'pdd');
  assert.equal(post[0].body.periodicity, period);
  assert.equal(post[0].body.successful_return_url, origin + '/lava/');
  restart(id);
  assert.equal((await call('status?status=success', { invoiceId: mock.contract })).data.state, 'pending');
  assert.ok(!(await stored()).isPremium);
  mock.bill.status = 'COMPLETED';
  mock.bill.receipt = { amount: 1, currency };
  assert.equal((await call('status')).code, 502);
  assert.ok(!(await stored()).isPremium);
});

test('alarm credits without return, renewal is atomic and idempotent, cancellation retains paid time', async t => {
  const { login, create, call, mock, stored, alarm, env, states } = setup(t);
  await login();
  const { reference } = (await create()).data;
  mock.bill.status = 'COMPLETED';
  await alarm();
  assert.equal((await stored()).premiumSource, 'lava');
  const firstSale = await stored('payment_ledger:lava:' + mock.contract);
  assert.match(firstSale.premiumBuyer, /^[a-f0-9]{64}$/);
  assert.ok(!JSON.stringify(firstSale).includes(email));
  const first = mock.sub.expiredAt;
  assert.equal((await stored()).premiumExpiresAt, first);
  assert.equal(await env.INSTALLS.get('lava:' + id), null);
  assert.ok(await states.get(id).getAlarm());
  mock.sub.expiredAt = new Date(Date.now() + 60 * day).toISOString();
  const charge = { id: crypto.randomUUID(), datetime: new Date(Date.now() + 1).toISOString(), status: 'FAILED', currency, amount };
  mock.sub.recurrentPayments.push(charge);
  await alarm();
  assert.equal((await stored()).premiumExpiresAt, first);
  charge.status = 'COMPLETED';
  await alarm();
  await alarm();
  assert.equal((await stored()).premiumExpiresAt, mock.sub.expiredAt);
  assert.equal((await stored('payment_ledger:lava:' + charge.id)).renewal, true);
  const other = await session(env, 'google_9');
  const bad = await worker.fetch(request('/api/user/lava', { action: 'cancel', reference }, other), env);
  assert.notEqual((await bad.json()).state, 'paid');
  assert.equal((await call('cancel', { reference: 'wrong' })).code, 409);
  assert.equal(mock.calls.filter(c => c.method === 'DELETE').length, 0);
  mock.cancellation = 403;
  assert.equal((await call('cancel', { reference })).code, 502);
  assert.equal((await stored('lava:' + id)).renewing, true);
  mock.cancellation = 204;
  for (let i = 0; i < 2; i++) {
    const result = await call('cancel', { reference, email: 'wrong', contractId: 'wrong' });
    assert.equal(result.data.renewing, false);
    assert.equal(result.data.expiresAt, mock.sub.expiredAt);
  }
  const deletes = mock.calls.filter(c => c.method === 'DELETE');
  assert.equal(deletes.length, 2);
  assert.equal(deletes[1].path, 'v1/subscriptions?contractId=' + mock.contract + '&email=buyer%2Btest%40example.org');
  assert.equal((await stored()).premiumExpiresAt, mock.sub.expiredAt);
  await alarm();
  assert.equal((await stored('lava:' + id)).renewing, false);
  assert.equal(await states.get(id).get('lava-due'), undefined);
});

test('external cancellation and late account deletion never re-enable a subscription', async t => {
  const { login, create, call, mock, stored, alarm, env } = setup(t);
  await login();
  await create();
  mock.bill.status = 'COMPLETED';
  mock.sub.subscriptionStatus = 'CANCELLED';
  assert.equal((await call('status')).data.renewing, false);
  assert.equal((await stored()).premiumExpiresAt, mock.sub.expiredAt);
  const result = await worker.fetch(request('/api/user/delete', { userId: id }, await session(env, id)), env);
  assert.equal(result.status, 200);
  assert.equal((await call('status')).data.state, 'signed_out');
  if (await stored('lava:' + id)) await alarm();
  assert.equal(await stored(), null);
  assert.equal(await stored('lava:' + id), null);
});

test('pending debit after account deletion is cancelled without re-creating the profile', async t => {
  const { login, create, mock, stored, alarm, env } = setup(t);
  await login();
  await create();
  const result = await worker.fetch(request('/api/user/delete', { userId: id }, await session(env, id)), env);
  assert.equal(result.status, 200);
  mock.bill.status = 'COMPLETED';
  await alarm();
  assert.equal(await stored(), null);
  assert.equal(await stored('lava:' + id), null);
  assert.equal(mock.calls.at(-1).method, 'DELETE');
});

test('only the initiating checkout can resume a NEW invoice automatically', async t => {
  const { login, create, mock, call } = setup(t);
  await login();
  const deadlines = t.mock.method(AbortSignal, 'timeout');
  const attempt = 'a'.repeat(64);
  assert.equal((await create({ attempt })).data.created, true);
  assert.ok(deadlines.mock.calls.some(c => c.arguments[0] === 25000));
  assert.equal((await call('status')).data.resume, undefined);
  assert.equal((await call('status', { attempt: 'b'.repeat(64) })).data.resume, undefined);
  const resumed = (await call('status', { attempt })).data;
  assert.equal(resumed.resume, true);
  assert.equal(resumed.paymentUrl, mock.paymentUrl);
  mock.bill.status = 'IN_PROGRESS';
  const processing = (await call('status', { attempt })).data;
  assert.equal(processing.state, 'pending');
  assert.equal(processing.resume, undefined);
  assert.equal(processing.paymentUrl, undefined);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

test('missing provider link expires even when the scheduled cleanup is late', async t => {
  const { login, create, mock, call, states, stored } = setup(t);
  await login();
  mock.paymentUrl = 'https://lava.top.invalid/link';
  const result = (await create()).data;
  assert.equal(result.state, 'creating');
  assert.ok(result.retryAfterMs > 0 && result.retryAfterMs <= 10000);
  assert.equal(result.paymentUrl, undefined);
  const store = states.get(id);
  const doc = await store.get('doc:lava:' + id);
  const value = JSON.stringify({ ...JSON.parse(doc.value), next: Date.now() - 1 });
  await store.put('doc:lava:' + id, { ...doc, value });
  assert.equal((await call('status')).data.state, 'ready');
  assert.equal(await stored('lava:' + id), null);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

test('lost creation response does not repeat a POST; Apple returns to the fixed page', async t => {
  const { login, create, mock } = setup(t);
  await login();
  mock.timeout = true;
  assert.equal((await create()).data.state, 'creating');
  assert.equal((await create()).data.state, 'creating');
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
  const res = await handleAppleWebCallback(new Request('https://api.pdd-drive.app/auth/apple/callback', {
    method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ state: 'lava_' + 'a'.repeat(64), code: 'a', id_token: 'b' }),
  }));
  assert.match(res.headers.get('Location'), /^https:\/\/pdd-drive\.app\/lava\/#pdd-oauth=/);
});

test('failed invoices never grant access and a new order cannot overwrite Platega', async t => {
  const { login, create, call, mock, stored, env, states } = setup(t);
  await login();
  await create();
  mock.bill.status = 'FAILED';
  const next = await call('status');
  assert.equal(next.data.state, 'ready');
  assert.equal(next.data.failed, true);
  assert.equal((await stored('lava:' + id)).url, undefined);
  assert.ok(!(await stored()).isPremium);
  const user = await stored();
  const until = new Date(Date.now() + day * 30).toISOString();
  Object.assign(user, { isPremium: true, premiumSource: 'web', premiumExpiresAt: until, entitlements: { web: { expiresAt: until } } });
  const key = 'doc:user:' + id;
  const store = states.get(id);
  await store.put(key, { ...await store.get(key), key: 'user:' + id, value: JSON.stringify(user) });
  assert.equal((await create()).data.state, 'existing');
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
  assert.equal((await stored()).premiumSource, 'web');
  assert.equal((await (await worker.fetch(request('/api/pay/status'), env)).json()).available, true);
});

test('account owner can manage from the app and a simultaneous renewal survives cancellation', async t => {
  const { login, create, call, mock, env, stored, alarm } = setup(t);
  await login();
  const { reference } = (await create()).data;
  const token = await session(env, id);
  const manage = async action => (await worker.fetch(request('/api/user/lava', { action, reference, userId: id }, token), env)).json();
  assert.equal((await manage('status')).paymentUrl, undefined);
  mock.bill.status = 'COMPLETED';
  assert.equal((await call('status')).data.renewing, true);
  assert.equal((await manage('status')).renewing, true);
  assert.equal((await manage('cancel')).renewing, false);
  mock.sub.expiredAt = new Date(Date.now() + 60 * day).toISOString();
  mock.sub.recurrentPayments.push({ id: crypto.randomUUID(), datetime: new Date(Date.now()+1).toISOString(), amount, currency, status: 'COMPLETED' });
  await alarm();
  assert.equal((await stored()).premiumExpiresAt, mock.sub.expiredAt);
  assert.equal((await stored('lava:' + id)).renewing, false);
});

test('Lava reads the RUB subscription from flat and nested products and rejects foreign or ambiguous prices', async t => {
  const { lavaPlans } = await import('./lava.js');
  const env = { LAVA_API_KEY: crypto.randomUUID() };
  const plans = [{ period, amount }, { period: 'PERIOD_90_DAYS', amount: 370 }, { period: 'PERIOD_180_DAYS', amount: 690 }];
  const prices = plans.flatMap(({ period: periodicity, amount }) =>
    ['EUR', 'USD', 'RUB'].map(currency => ({ currency, periodicity, amount: currency === 'RUB' ? amount : 1 })));
  const premium = { id: product, type: 'SUBSCRIPTION', offers: [{ id: offer, prices }] };
  let items = [premium];
  t.mock.method(globalThis, 'fetch', async () => Response.json({ items, nextPage: null }));
  assert.deepEqual(await lavaPlans(env), plans);
  items = [{ type: 'PRODUCT', data: premium }];
  assert.deepEqual(await lavaPlans(env), plans);
  for (const other of [
    { ...premium, id: crypto.randomUUID() },
    { ...premium, type: 'COURSE' },
    { ...premium, offers: [{ id: crypto.randomUUID(), prices }] },
    { ...premium, offers: [{ id: offer, prices: [...prices, prices[2]] }] },
    { ...premium, offers: [{ id: offer, prices: prices.filter(p => p.currency !== 'RUB') }] },
  ]) {
    items = [other];
    await assert.rejects(lavaPlans(env), /Lava unavailable/);
  }
});

test('a later catalog page must use the seller API, original filters and a decreasing cursor', async t => {
  const { lavaPlans } = await import('./lava.js');
  const env = { LAVA_API_KEY: crypto.randomUUID() };
  const cursor = '2026-12-01T00:00:00.000Z';
  const nextPage = 'https://gate.lava.top/api/v2/products?beforeCreatedAt=' + cursor + '&extra=PRIVATE';
  const calls = [];
  let link = nextPage, found = true;
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    calls.push(url);
    assert.equal(init.method, 'GET');
    const request = new URL(url);
    assert.equal(request.origin + request.pathname, 'https://gate.lava.top/api/v2/products');
    assert.equal(request.searchParams.get('productTypes'), 'SUBSCRIPTION');
    assert.equal(request.searchParams.get('showAllSubscriptionPeriods'), 'true');
    assert.ok(!request.searchParams.has('extra'));
    if (found && request.searchParams.get('beforeCreatedAt') === cursor) return Response.json({
      items: [{ data: { id: product, type: 'SUBSCRIPTION', offers: [
        { id: offer, prices: [{ currency, amount, periodicity: period }] }] } }],
    });
    return Response.json({ items: [], nextPage: link });
  });
  assert.deepEqual(await lavaPlans(env), [{ period, amount }]);
  assert.equal(calls.length, 2);
  found = false;
  await assert.rejects(lavaPlans(env), { reason: 'catalog_page' });
  assert.equal(calls.length, 4);
  link = nextPage.replace('gate.lava.top', 'untrusted.invalid');
  await assert.rejects(lavaPlans(env), { reason: 'catalog_page' });
  assert.equal(calls.length, 5);
});

test('catalog retries one broken body or expired connection, never invalid JSON or a second timeout', async t => {
  const { lavaPlans } = await import('./lava.js');
  const env = { LAVA_API_KEY: crypto.randomUUID() };
  const deadlines = [], controllers = [];
  t.mock.method(AbortSignal, 'timeout', ms => {
    deadlines.push(ms);
    const controller = new AbortController();
    controllers.push(controller);
    return controller.signal;
  });
  let failures = ['timeout'], calls = 0;
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    calls++;
    assert.equal(init.method, 'GET');
    switch (failures.shift()) {
      case 'timeout': controllers.at(-1).abort(); throw new Error('late');
      case 'broken': return new Response(new ReadableStream({ start(c) { c.error(new TypeError('disconnected')); } }));
      case 'invalid': return new Response('{');
      default: return Response.json({ items: [{ id: product, type: 'SUBSCRIPTION',
        offers: [{ id: offer, prices: [{ currency, amount, periodicity: period }] }] }] });
    }
  });
  assert.deepEqual(await lavaPlans(env), [{ period, amount }]);
  assert.deepEqual(deadlines, [7500, 3000]);
  failures = ['broken'];
  assert.deepEqual(await lavaPlans(env), [{ period, amount }]);
  failures = ['invalid'];
  await assert.rejects(lavaPlans(env), { reason: 'invalid_response' });
  failures = ['timeout', 'timeout'];
  await assert.rejects(lavaPlans(env), { reason: 'timeout' });
  assert.equal(calls, 7);
});

test('Lava availability reads real catalog shape and never follows a merchant-key redirect', async t => {
  let calls = 0;
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    calls++;
    assert.equal(new URL(url).origin, 'https://gate.lava.top');
    assert.equal(init.redirect, 'manual');
    if (calls === 1) return Response.redirect('https://example.invalid/emulate-redirect', 302);
    return Response.json({ items: [{ id: product, type: 'SUBSCRIPTION', offers: [
      { id: offer, prices: [{ currency, amount, periodicity: period }] },
    ] }] });
  });
  const get = async () => {
    const { env } = fixture();
    env.LAVA_API_KEY = crypto.randomUUID();
    return (await worker.fetch(request('/api/lava/available'), env)).json();
  };
  assert.deepEqual(await get(), { available: false });
  assert.equal(calls, 1);
  assert.deepEqual(await get(), { available: true });
  assert.equal(calls, 2);
});

for (const platform of ['android', 'ios']) {
  test('native ' + platform + ' binds checkout to the app session and reuses the invoice', async t => {
    const { env, mock, stored } = setup(t);
    await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
    const token = await session(env, id);
    const build = 'f'.repeat(64), attempt = '1'.repeat(64);
    const send = (action, extra = {}, auth = token, key = build) => worker.fetch(request('/api/user/lava',
      { userId: id, platform, action, ...extra }, auth, { 'x-pdd-checkout': key }), env);
    const input = { attempt, consent: true, email, period, amount, returnUrl: 'https://invalid.example/' };
    assert.equal((await send('create', input)).status, 403);
    env.LAVA_MOBILE_DIGEST = await (await import('./user_auth.js')).tokenHash(build);
    assert.equal((await send('create', input, token, 'a'.repeat(64))).status, 403);
    assert.equal((await send('create', input, null)).status, 401);
    assert.equal((await send('create', { ...input, userId: 'google_other' })).status, 403);
    assert.equal((await send('create', { ...input, amount: 7 })).status, 409);
    assert.equal((await send('create', { ...input, consent: false })).status, 400);
    assert.equal((await send('create', { ...input, attempt: '' })).status, 400);
    assert.equal((await send('create', { ...input, platform: 'web' })).status, 403);
    const ready = await (await send('checkout')).json();
    assert.equal(ready.state, 'ready');
    assert.equal(ready.plans[0].amount, amount);
    assert.equal(mock.calls.filter(c => c.method === 'POST').length, 0);
    const a = await (await send('create', input)).json();
    assert.equal(a.created, true);
    assert.equal(a.paymentUrl, mock.paymentUrl);
    assert.equal((await (await send('create', input)).json()).created, undefined);
    const posted = mock.calls.filter(c => c.method === 'POST');
    assert.equal(posted.length, 1);
    assert.equal(posted[0].body.email, email);
    assert.equal(posted[0].body.paymentProvider, 'SMART_GLOCAL');
    assert.equal(posted[0].body.paymentMethod, 'CARD');
    assert.equal(posted[0].body.clientUtm, undefined);
    assert.equal(posted[0].body.periodicity, 'MONTHLY');
    mock.bill.status = 'IN_PROGRESS';
    const pending = await (await send('checkout')).json();
    assert.equal(pending.paymentUrl, mock.paymentUrl);
    assert.equal(pending.resume, undefined);
    assert.equal((await (await send('checkout', {attempt: 'b'.repeat(64)})).json()).resume, undefined);
    assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
    for (const key of ['successful_return_url', 'cancel_return_url', 'failure_return_url']) {
      assert.equal(posted[0].body[key], 'https://api.pdd-drive.app/api/lava/return/' + platform);
    }
    assert.equal((await (await send('checkout', { attempt })).json()).resume, true);
    assert.equal((await (await send('status')).json()).state, 'none');
    const page = await worker.fetch(request('/api/lava/return/' + platform + '?status=paid&url=bad.example'), env);
    assert.equal(page.status, 200);
    const html = await page.text();
    assert.ok(!html.includes('bad.example') && !html.includes(email));
    assert.equal(html.includes('pdd-ru-pay://return'), platform === 'android');
    assert.ok(!(await stored()).isPremium);
    mock.bill.status = 'COMPLETED';
    assert.equal((await (await send('checkout')).json()).state, 'paid');
    assert.equal((await stored()).premiumSource, 'lava');
    assert.equal((await stored()).email, identity(id).email);
    assert.equal((await (await send('cancel', { reference: a.reference })).json()).renewing, false);
  });
}

test('old Android and iOS keep Lava compatibility when there are no explicit provider buttons', async t => {
  const { env, mock } = setup(t);
  const edit = await worker.fetch(request('/api/admin/paywall-buttons', {
    revision:0,
    standard:{enabled:true, action:'plans', label:'В магазине', stores:['googleplay','appstore']},
    lava:{enabled:true, action:'link', label:'External', url:'https://example.org', stores:['rustore']},
  }, 'fixture-admin'), env);
  assert.equal(edit.status, 200);
  for (const platform of ['android','ios']) {
    const owner = platform === 'android' ? 'google_legacy' : 'apple_legacy';
    await env.INSTALLS.put('user:' + owner, JSON.stringify(identity(owner)));
    const token = await session(env, owner);
    const result = await worker.fetch(request('/api/user/lava', {
      userId:owner, action:'create', platform, attempt:crypto.randomUUID().replaceAll('-', '').repeat(2),
      consent:true, email, period, amount, currency,
    }, token), env);
    assert.equal((await result.json()).created, true);
  }
  assert.equal(mock.calls.filter(call => call.method === 'POST').length, 2);
});

for (const platform of ['android', 'ios']) {
  test('legacy ' + platform + ' blocks stale Lava creation after switching to Platega and settles existing orders', async t => {
    const { env, mock } = setup(t);
    const owner = platform === 'ios' ? 'apple_manual' : 'google_manual';
    await env.INSTALLS.put('user:' + owner, JSON.stringify(identity(owner)));
    const token = await session(env, owner);
    const change = async (revision, action) => {
      const saved = await worker.fetch(request('/api/admin/paywall-buttons', {
        revision, standard:{enabled:true, action:'plans', label:'В магазине'},
        lava:{enabled:true, action, label:'Оформить подписку в РФ'},
      }, 'fixture-admin'), env);
      assert.equal(saved.status, 200);
    };
    const send = action => worker.fetch(request('/api/user/lava', {
      userId:owner, action, platform, attempt:crypto.randomUUID().replaceAll('-', '').repeat(2),
      consent:true, email, period, amount, currency,
    }, token), env);
    await change(0, 'platega');
    assert.equal((await send('create')).status, 409);
    assert.equal(mock.calls.length, 0);
    await change(1, 'lava');
    assert.equal((await (await send('create')).json()).created, true);
    await change(2, 'platega');
    assert.equal((await send('create')).status, 409);
    mock.bill.status = 'COMPLETED';
    assert.equal((await (await send('checkout')).json()).state, 'paid');
    assert.equal(mock.calls.filter(call => call.method === 'POST').length, 1);
  });
}

for (const slot of ['standard', 'lava']) {
  test('store checkout follows the selected admin action in ' + slot, async t => {
    const { env, states, mock } = setup(t);
    await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
    const token = await session(env, id);
    await worker.fetch(request('/api/paywall-buttons'), env);
    const settings = states.get('paywall-buttons');
    const select = (enabled, action) => settings.put('paywall-buttons', {
      revision: 2,
      standard: { enabled: true, action: 'plans', label: '' },
      lava: { enabled: false, action: 'link', label: '', url: 'https://example.org' },
      [slot]: { enabled, action, label: '' },
    });
    const send = (action, data = {}, auth = token) =>
      worker.fetch(request('/api/user/lava', {
        userId: id, platform: 'android', store: 'googleplay', action, cardCurrencies: true, ...data,
      }, auth), env);
    const input = { attempt: 'a'.repeat(64), consent: true, email, period, amount, currency };
    await select(true, 'plans');
    assert.equal((await send('create', input)).status, 409);
    await select(false, 'lava');
    assert.equal((await send('create', input)).status, 409);
    await select(true, 'lava');
    const config = await settings.get('paywall-buttons');
    config[slot].stores = ['rustore'];
    await settings.put('paywall-buttons', config);
    assert.equal((await send('create', input)).status, 409);
    assert.equal((await send('create', { ...input, store: 'appstore' })).status, 403);
    assert.equal((await send('create', { ...input, store: null })).status, 403);
    await select(true, 'lava');
    assert.equal((await send('create', input, null)).status, 401);
    assert.equal((await send('create', { ...input, userId: 'google_other' })).status, 403);
    const catalog = await (await send('checkout')).json();
    assert.ok(catalog.plans.some(plan => plan.currency === 'USD'));
    assert.equal(mock.calls.filter(call => call.method === 'POST').length, 0);
    assert.equal((await (await send('create', input)).json()).created, true);
    await select(true, 'plans');
    assert.equal((await send('create', input)).status, 409);
    assert.equal((await (await send('checkout')).json()).state, 'pending');
    assert.equal(mock.calls.filter(call => call.method === 'POST').length, 1);
  });
}

for (const status of [400, 500]) {
  test('mobile invoice refusal ' + status + ' does not leak details or submit a second invoice', async t => {
    const { env, mock } = setup(t);
    const owner = status === 400 ? 'telegram_123' : 'apple_123';
    await env.INSTALLS.put('user:' + owner, JSON.stringify(identity(owner)));
    const token = await session(env, owner);
    const key = 'c'.repeat(64);
    env.LAVA_MOBILE_DIGEST = await (await import('./user_auth.js')).tokenHash(key);
    const send = (action) => worker.fetch(request('/api/user/lava', {
      userId: owner, action, platform: status === 400 ? 'android' : 'ios', period, amount, email,
      consent: true, attempt: 'a'.repeat(64),
    }, token, { 'x-pdd-checkout': key }), env);
    const warnings = t.mock.method(console, 'warn', () => {});
    mock.refused = status;
    const response = await send('create');
    const body = await response.json();
    assert.equal(status === 400 ? body.error : body.state, status === 400 ? 'invoice_rejected' : 'creating');
    assert.equal((await (await send('checkout')).json()).state, status === 400 ? 'ready' : 'creating');
    assert.equal(body.paymentUrl, undefined);
    assert.doesNotMatch(JSON.stringify([body, warnings.mock.calls.map(c => c.arguments)]), /private@example/);
    assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
    assert.ok(!JSON.parse(await accountRead(env, owner, 'user:' + owner)).isPremium);
  });
}

for (const scenario of ['direct', 'switch', 'old unavailable', 'late RUB', 'refusal', 'paid before switch',
  'USD unavailable on checkout', 'USD unavailable on alarm']) {
  test('international card checkout: ' + scenario, async t => {
    const f = setup(t);
    const {env, mock, stored} = f;
    await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
    const token = await session(env, id);
    const build = 'f'.repeat(64);
    env.LAVA_MOBILE_DIGEST = await (await import('./user_auth.js')).tokenHash(build);
    const send = async (action, extra = {}) => (await worker.fetch(request('/api/user/lava',
      { userId:id, platform:'android', action, cardCurrencies:true, ...extra }, token, {'x-pdd-checkout':build}), env)).json();
    const rub = { email, amount, period, consent:true, attempt:'1'.repeat(64) };
    const usd = { ...rub, amount:1.74, currency:'USD', attempt:'2'.repeat(64) };
    const plans = (await send('checkout')).plans;
    assert.deepEqual(plans.map(p=>p.currency), ['RUB','RUB','USD']);
    assert.equal((await send('create',{...usd,amount:145})).error,'price_changed');
    assert.equal((await send('create',{...usd,cardCurrencies:false})).error,'price_changed');
    if (scenario !== 'direct') {
      const first = await send('create', rub);
      mock.bill.status = 'IN_PROGRESS';
      assert.equal((await send('checkout')).canSwitch, true);
      assert.equal((await send('create',usd)).paymentUrl,first.paymentUrl);
      usd.switchFrom = first.reference;
      const next = await send('checkout',{switchFrom:first.reference});
      assert.deepEqual(next.plans, [{period,amount:1.74,currency:'USD'}]);
      assert.equal(mock.calls.filter(c=>c.method==='POST').length,1);
      if (scenario === 'paid before switch') {
        mock.bill.status = 'COMPLETED';
        assert.equal((await send('create',usd)).state,'paid');
        assert.equal(mock.calls.filter(c=>c.method==='POST').length,1);
        return;
      }
      if (scenario === 'refusal') {
        mock.refused = 400;
        assert.equal((await send('create',usd)).error,'invoice_rejected');
        assert.equal((await send('checkout')).paymentUrl,first.paymentUrl);
        return;
      }
    }
    const second = await send('create',usd);
    assert.equal(second.created,true);
    assert.equal(second.currency,'USD');
    const posted = mock.calls.filter(c=>c.method==='POST').at(-1).body;
    assert.equal(posted.currency,'USD');
    assert.equal(posted.paymentMethod,'CARD');
    assert.equal(posted.paymentProvider,undefined);
    assert.equal((await send('checkout',{attempt:usd.attempt})).resume,true);
    assert.equal((await send('checkout',{cardCurrencies:false})).paymentUrl,undefined);
    assert.equal((await send('create',usd)).created,undefined);
    if (scenario === 'late RUB') {
      mock.bill.status = 'COMPLETED';
      assert.equal((await send('checkout')).currency,'RUB');
      assert.equal((await stored()).premiumSource,'lava');
      return;
    }
    if (scenario.startsWith('USD unavailable')) {
      const notices = captureLavaNotices(f);
      mock.bill.status = 'COMPLETED';
      mock.usdUnavailable = true;
      const assertRub = result => {
        assert.equal(result.state, 'paid');
        assert.equal(result.reference, usd.switchFrom);
        assert.equal(result.currency, 'RUB');
        assert.equal(result.expiresAt, mock.sub.expiredAt);
        assert.equal(result.paymentUrl, undefined);
      };
      if (scenario.endsWith('alarm')) await f.alarm();
      else assertRub(await send('checkout'));
      assert.equal((await stored()).entitlements?.lava?.expiresAt, mock.sub.expiredAt);
      const receipt = await stored('payment_ledger:lava:' + mock.contract);
      assert.equal(receipt?.awarded, true);
      assertRub(await send('create', usd));

      // The other contract stays under observation, even across a restart.
      mock.usdUnavailable = false;
      f.restart(id);
      const start = mock.calls.length;
      assertRub(await send('checkout'));
      await f.alarm();
      assert.ok(mock.calls.slice(start).some(c => c.path === 'v2/invoices/' + mock.usd.id));
      assert.equal((await stored()).premiumExpiresAt, mock.sub.expiredAt);
      assert.deepEqual(await stored('payment_ledger:lava:' + mock.contract), receipt);
      assert.equal(await stored('payment_ledger:lava:' + mock.usd.id), null);
      assert.equal(mock.calls.filter(c => c.method === 'POST').length, 2);
      assert.equal((await notices(205)).length, 1);
      return;
    }
    mock.usd.status = 'COMPLETED';
    // Production ACTIVE response has no expiredAt on either subscription API.
    delete mock.usdSub.expiredAt;
    mock.usd.receipt.currency = 'RUB';
    assert.equal((await send('checkout')).error,'provider_unavailable');
    assert.ok(!(await stored()).isPremium);
    const notices = scenario === 'old unavailable' ? captureLavaNotices(f) : null;
    if (notices) {
      for (let i = 0; i < 3; i++) await f.alarm();
      assert.equal((await notices(207)).length, 1);
    }
    mock.usd.receipt.currency = 'USD';
    mock.unreachable = scenario === 'old unavailable';
    const result = await send('checkout');
    assert.equal(result.state,'paid');
    assert.equal(result.currency,'USD');
    assert.equal(result.expiresAt,new Date(Date.parse(mock.usdSub.datetime)+30*day).toISOString());
    assert.equal((await stored()).premiumSource,'lava');
    assert.equal((await send('status')).currency,'USD');
    if (notices) {
      assert.equal((await notices(207)).length, 1, 'a partial currency check does not recover the alert');
      mock.unreachable = false;
      await f.alarm();
      assert.match((await notices(207))[1].text, /снова работает/);
    }
    assert.equal((await send('cancel',{reference:second.reference})).renewing,false);
  });
}

test('nullable expiry uses the last verified debit, never sync time or a failed renewal', async t => {
  const {login, create, stored, mock, alarm, call} = setup(t);
  await login();
  const {reference} = (await create()).data;
  mock.bill.status = 'COMPLETED';
  mock.sub.expiredAt = null;
  const start = Date.now() - 20000;
  mock.sub.datetime = new Date(start).toISOString();
  const first = new Date(start + 30*day).toISOString();
  await alarm();
  assert.equal((await stored()).premiumExpiresAt, first);
  const charge = {id:crypto.randomUUID(),datetime:new Date(start+15000).toISOString(),amount,currency,status:'FAILED'};
  mock.sub.recurrentPayments.push(charge);
  await alarm();
  assert.equal((await stored()).premiumExpiresAt, first);
  charge.status = 'COMPLETED';
  await alarm();
  await alarm();
  const second = new Date(start+15000+30*day).toISOString();
  assert.equal((await stored()).premiumExpiresAt, second);
  assert.equal((await call('cancel',{reference})).data.expiresAt,second);
});

test('malformed explicit expiry cannot fall back to a guessed date', async t => {
  const {login,create,mock,stored,call}=setup(t);
  await login();
  await create();
  mock.bill.status='COMPLETED';
  mock.sub.expiredAt='invalid';
  assert.equal((await call('status')).code,502);
  assert.ok(!(await stored()).isPremium);
});

function capturePurchases(env) {
  const storage = new MemoryStorage();
  Object.assign(env, { BOT_TOKEN: crypto.randomUUID(), CHAT_ID: '-12345' });
  const queue = new TelegramQueue({ storage }, env);
  env.TELEGRAM = {
    idFromName: name => name,
    get: () => ({ fetch: (url, init) => queue.fetch(new Request(url, init)) }),
  };
  // An intentional 500/502 can also generate a separate diagnostics alert.
  const messages = async () => Array.from((await storage.list({prefix:'q:'})).values())
    .filter(item => item.dedupKey?.startsWith('lava_paid:') || item.text?.includes('Premium</b> (Lava.top)'));
  return { storage, queue, messages };
}

function captureLavaNotices(fixture) {
  const { storage } = capturePurchases(fixture.env);
  Object.assign(fixture.env, { TELEGRAM_TOPIC_PURCHASES: '205', TELEGRAM_TOPIC_SUBSCRIPTIONS: '206', TELEGRAM_TOPIC_ERRORS: '207' });
  return async (threadId = 206) => {
    await fixture.objects.get(id).flush();
    return [...(await storage.list({prefix:'q:'})).values()].filter(item => item.threadId === threadId);
  };
}

for (const source of ['web', 'app']) {
  test('Lava ' + source + ' cancellation waits for DELETE 204, retains access and produces one private notice', async t => {
    const f = setup(t);
    await f.login();
    const notices = captureLavaNotices(f);
    const { reference } = (await f.create()).data;
    f.mock.bill.status = 'COMPLETED';
    await f.alarm();
    const token = await session(f.env, id);
    const cancel = async () => source === 'web' ? (await f.call('cancel', { reference })).code
      : (await worker.fetch(request('/api/user/lava', { action:'cancel', userId:id, reference }, token), f.env)).status;
    f.mock.cancellation = 403;
    assert.equal(await cancel(), 502);
    assert.deepEqual(await notices(), []);
    f.mock.cancellation = 204;
    assert.equal(await cancel(), 200);
    f.restart(id);
    assert.equal(await cancel(), 200);
    f.mock.sub.subscriptionStatus = 'CANCELLED';
    await f.alarm();
    const items = await notices();
    assert.equal(items.length, 1);
    assert.match(items[0].dedupKey, /^lava_renewal_change:[a-f0-9]{64}$/);
    assert.match(items[0].text, /отключено по запросу через ПДД/);
    assert.match(items[0].text, /PDD-[A-F0-9]{12}/);
    assert.match(items[0].text, /1 месяц.*\n.*МСК/);
    for (const forbidden of [email, id, reference, f.mock.contract, token, '@', 'https://']) {
      assert.ok(!JSON.stringify(items).includes(forbidden));
    }
    assert.equal(f.mock.calls.filter(c => c.method === 'DELETE').length, 2);
    assert.equal((await f.stored()).premiumExpiresAt, f.mock.sub.expiredAt);
  });
}

for (const [status, dateField, expected] of [
  ['CANCELLED', null, /отключено по данным Lava.top/],
  ['ACTIVE', 'cancelledAt', /отключено по данным Lava.top/],
  ['ACTIVE', 'terminatedAt', /прекращена по данным Lava.top/],
  ['FAILED', null, /Не удалось продлить/],
]) {
  test('Verified Lava change ' + (dateField || status) + ' is separate from charge retries and manual cancellation', async t => {
    const f = setup(t);
    await f.login();
    const notices = captureLavaNotices(f);
    await f.create();
    f.mock.bill.status = 'COMPLETED';
    await f.alarm();
    f.mock.sub.recurrentPayments.push({ id:crypto.randomUUID(), datetime:new Date().toISOString(), amount, currency, status:'FAILED' });
    await f.alarm();
    assert.deepEqual(await notices(), []);
    f.mock.sub.subscriptionStatus = status;
    if (dateField) f.mock.sub[dateField] = new Date().toISOString();
    f.mock.sub.receipt = { amount:1, currency };
    await f.alarm();
    assert.deepEqual(await notices(), []);
    f.mock.sub.receipt.amount = amount;
    await f.alarm();
    await f.call('status');
    await f.alarm();
    const items = await notices();
    assert.equal(items.length, 1);
    assert.match(items[0].text, expected);
    assert.doesNotMatch(items[0].text, /запросу через ПДД|возврат|@/i);
    assert.ok(!f.mock.calls.some(c => c.method === 'DELETE'));
    assert.equal((await f.stored()).premiumExpiresAt, f.mock.sub.expiredAt);
  });
}

test('Lava never backfills a cancellation for a subscription first observed as cancelled', async t => {
  const f = setup(t);
  await f.login();
  const notices = captureLavaNotices(f);
  await f.create();
  f.mock.bill.status = 'COMPLETED';
  f.mock.sub.subscriptionStatus = 'CANCELLED';
  await f.alarm();
  assert.equal((await notices(205)).length, 1);
  assert.deepEqual(await notices(), []);
});

test('Failed account commit cannot publish a cancellation before the next confirmed check', async t => {
  const f = setup(t);
  await f.login();
  await f.create();
  f.mock.bill.status = 'COMPLETED';
  await f.alarm();
  const notices = captureLavaNotices(f);
  f.mock.sub.subscriptionStatus = 'CANCELLED';
  f.states.get(id).failCommit = true;
  await assert.rejects(f.alarm(), /fixture transaction commit failure/);
  assert.equal((await f.stored('lava:' + id)).renewing, true);
  assert.deepEqual(await notices(), []);
  await f.alarm();
  assert.equal((await notices()).length, 1);
});

test('Lava deletion emits only an anonymous notice after a confirmed stop', async t => {
  const f = setup(t);
  await f.login();
  await f.create();
  const notices = captureLavaNotices(f);
  const result = await worker.fetch(request('/api/user/delete', { userId:id }, await session(f.env, id)), f.env);
  assert.equal(result.status, 200);
  f.mock.bill.status = 'COMPLETED';
  f.mock.cancellation = 403;
  await f.alarm();
  assert.deepEqual(await notices(), []);
  f.mock.cancellation = 204;
  await f.alarm();
  const items = await notices();
  assert.equal(items.length, 1);
  assert.match(items[0].text, /при удалении аккаунта/);
  assert.doesNotMatch(items[0].text, /PDD-|@|Тариф|Оплаченный/);
  assert.equal(await f.stored(), null);
});

test('Lava sync alerts once on the third failure and confirms a real recovery across restarts', async t => {
  const f = setup(t);
  await f.login();
  await f.create();
  const notices = captureLavaNotices(f);
  f.mock.unreachable = true;
  await f.alarm();
  await f.alarm();
  assert.deepEqual(await notices(207), []);
  await f.alarm();
  const alerts = await notices(207);
  assert.equal(alerts.length, 1);
  assert.match(alerts[0].text, /Три сбоя.*\n.*HTTP 503/);
  f.restart(id);
  const saved = await f.stored('lava:' + id);
  assert.ok(saved.syncAlert);
  await f.alarm();
  assert.equal((await notices(207)).length, 1);
  f.mock.unreachable = false;
  await f.alarm();
  await f.alarm();
  const final = await notices(207);
  assert.equal(final.length, 2);
  assert.match(final[1].text, /снова работает/);
  for (const item of final) {
    assert.ok(item.text.includes(saved.syncAlert.slice(0, 8)));
    assert.doesNotMatch(item.text, /@|yandex_|https:|PDD-/);
  }
  assert.equal((await f.stored('lava:' + id)).syncAlert, undefined);
  assert.equal(f.mock.calls.filter(c=>c.method==='POST').length, 1);
  assert.ok(!(await f.stored()).isPremium);
});

test('Lava does not announce recovery from pre-release failures or abandoned invoice creation', async t => {
  const f = setup(t);
  await f.login();
  f.mock.timeout = true;
  await f.create();
  const notices = captureLavaNotices(f);
  await f.alarm();
  assert.deepEqual(await notices(207), []);
  f.mock.timeout = false;
  await f.create();
  const store = f.states.get(id);
  const doc = await store.get('doc:lava:' + id);
  await store.put('doc:lava:' + id, { ...doc, value: JSON.stringify({...JSON.parse(doc.value), failures:5}) });
  await f.alarm();
  assert.deepEqual(await notices(207), []);
});

for (const [failure, description] of [
  [400, null], [404, null], [422, null], [401, '401'], [403, '403'], [429, '429'], [503, '503'],
  ['link', 'ссылки'], ['price', 'Сумма'], ['timeout', 'время ожидания'],
  ['invalidResponse', 'прочитать ответ'], ['missingId', 'номера счёта'], ['network', 'Нет связи'],
]) {
  test('Lava invoice setup ' + failure + ' keeps the checkout response and filters technical notices', async t => {
    const f = setup(t);
    await f.login();
    const notices = captureLavaNotices(f);
    const now = Date.now();
    t.mock.method(Date, 'now', () => now);
    if (failure === 'link') f.mock.paymentUrl = 'https://example.invalid/invalid';
    else if (failure === 'price') f.mock.total = {amount:1, currency};
    else if (failure === 'timeout') {
      f.mock.timeout = true;
      const original = AbortSignal.timeout.bind(AbortSignal);
      t.mock.method(AbortSignal, 'timeout', ms => ms === 25000 ? AbortSignal.abort() : original(ms));
    } else if (failure === 'network') f.mock.timeout = true;
    else if (typeof failure === 'string') f.mock[failure] = true;
    else f.mock.refused = failure;
    const result = await f.create(failure === 422 ? {promoCode:'INVALID'} : {});
    assert.equal(result.code, failure < 500 ? 422 : 200);
    if (result.code === 200) assert.equal(result.data.state, 'creating');
    assert.equal(f.mock.calls.filter(c=>c.method==='POST').length, 1);
    assert.ok(!(await f.stored()).isPremium);
    const items = await notices(207);
    assert.equal(items.length, description ? 1 : 0);
    if (!description) return;
    assert.ok(items[0].text.includes(description));
    assert.doesNotMatch(items[0].text, /@|yandex_|https:|PDD-|списан|оплачен/i);
    if (failure === 401) {
      await f.create();
      assert.equal((await notices(207)).length, 1);
    }
  });
}

test('web Lava purchase and renewal share the purchases topic, never repeat or emit an unpaid receipt', async t => {
  const {env, mock, login, call, create, alarm, stored, states, objects} = setup(t);
  await login();
  const {messages,queue} = capturePurchases(env);
  const { reference } = (await create()).data;
  const effects = () => states.get(id).list({prefix:'effect:'});
  const receipts = async () => [...(await effects()).values()].filter(e => e.dedupKey?.startsWith('lava_paid:'));
  await call('status');
  assert.equal((await receipts()).length,0);
  mock.bill.status='COMPLETED';
  mock.bill.receipt={amount:1,currency};
  assert.equal((await call('status')).code,502);
  assert.equal((await receipts()).length,0);
  mock.bill.receipt={amount,currency};
  assert.equal((await call('status')).data.state,'paid');
  assert.equal((await stored()).premiumSource, 'lava');
  assert.equal((await messages()).length,0);
  const [item] = await receipts();
  assert.equal(item.options.topic,'purchases');
  assert.equal(item.dedupKey,'lava_paid:'+mock.contract);
  assert.ok(item.text.includes('Покупка Premium</b> (Lava.top)'));
  assert.ok(item.text.includes('1 месяц • <b>145 ₽</b>'));
  assert.ok(item.text.includes('Сайт / веб-приложение'));
  assert.ok(item.text.includes(reference));
  assert.ok(item.text.includes('Автопродление:</b> включено'));
  assert.ok(item.text.includes('Действует до (Lava.top)'));
  assert.ok(item.text.includes('Чек:</b> '+email));
  assert.ok(item.text.includes('Email:</b> '+identity(id).email));
  assert.match(item.text,/PDD-[A-F0-9]{12}/);
  assert.doesNotMatch(item.text,/СБП|Platega|https:\/\//);
  // Missing topic must keep the outbox entry without sending to the general chat.
  await objects.get(id).flush();
  assert.equal((await messages()).length,0);
  assert.equal((await receipts()).length,1);
  await env.INSTALLS.put('telegram_topics',JSON.stringify({purchases:205}));
  await objects.get(id).flush();
  assert.equal((await receipts()).length,0);
  const repeated = await queue.enqueue({ ...item, ...item.options });
  assert.equal((await repeated.json()).duplicate,true);
  await call('status');
  await alarm();
  const initial = await messages();
  assert.equal(initial.length,1);
  assert.equal(initial[0].threadId,205);
  const charge={id:crypto.randomUUID(),datetime:new Date(Date.now()+2000).toISOString(),amount,currency,status:'FAILED'};
  mock.sub.recurrentPayments.push(charge);
  await alarm();
  assert.equal((await messages()).length,1);
  mock.sub.expiredAt=new Date(Date.now()+61*day).toISOString();
  charge.status='COMPLETED';
  await alarm();
  await alarm();
  const delivered=await messages();
  assert.equal(delivered.length,2);
  assert.equal(delivered[1].threadId,205);
  assert.equal(delivered[1].dedupKey,'lava_paid:'+charge.id);
  assert.ok(delivered[1].text.includes('Автопродление Premium</b> (Lava.top)'));
  assert.ok(delivered[1].text.includes(charge.id));
  assert.doesNotMatch(delivered[1].text,/СБП|Platega/);
});

test('mobile Lava USD notification takes platform from checkout and survives a failed commit exactly once',async t=>{
  const {env,mock,states,objects,stored}=setup(t);
  await env.INSTALLS.put('user:'+id,JSON.stringify({...identity(id),platform:'android',
    name:'Alex <b>&\nX',device:'Test mobile',appVersion:'2.2.15',installStore:'Google Play'}));
  const build='f'.repeat(64);
  env.LAVA_MOBILE_DIGEST=await (await import('./user_auth.js')).tokenHash(build);
  const token=await session(env,id);
  const send=(action,extra={})=>worker.fetch(request('/api/user/lava',
    {userId:id,action,platform:'android',cardCurrencies:true,...extra},token,{'x-pdd-checkout':build}),env);
  const {messages}=capturePurchases(env);
  env.TELEGRAM_TOPIC_PURCHASES='107';
  assert.equal((await send('create',{attempt:'a'.repeat(64),period,email,currency:'USD',amount:1.74,consent:true})).status,200);
  mock.usd.status='COMPLETED';
  delete mock.usdSub.expiredAt;
  states.get(id).failCommit=true;
  try { assert.ok((await send('checkout')).status>=500); } catch (err) { assert.match(err.message,/fixture transaction commit failure/); }
  assert.ok(!(await stored()).isPremium);
  assert.equal((await states.get(id).list({prefix:'effect:'})).size,0);
  assert.equal((await send('checkout')).status,200);
  await objects.get(id).flush();
  const delivered=await messages();
  assert.equal(delivered.length,1);
  assert.equal(delivered[0].threadId,107);
  const text=delivered[0].text;
  for(const value of ['1,74 $','Lava.top · USD','Android','Test mobile','Google Play','2.2.15','Alex &lt;b&gt;&amp; X']) assert.ok(text.includes(value),value);
  assert.doesNotMatch(text,/СБП|Platega|https:\/\//);
});

test('receipt for a different platform omits profile device and escapes user text',async()=>{
  const user={...identity(id),platform:'ios',device:'wrong device',name:'<'.repeat(900)};
  const context=lavaCheckoutContext('android',user);
  const order={period:'PERIOD_180_DAYS',amount:8.28,currency:'USD',context,reference:'ref',contract:'contract',renewing:false,
    expiresAt:'2027-06-13T10:00:00Z',url:'https://app.lava.top/private',email:'a&b@example.org'};
  const {text}=await lavaPurchaseEffect(user,order,{id:'contract',datetime:'2026-12-15T19:28:17Z'});
  assert.ok(text.includes('6 месяцев'));
  assert.ok(text.includes('8,28 $'));
  assert.ok(text.includes('Автопродление:</b> отключено'));
  assert.ok(text.includes('15.12.2026, 22:28 МСК'));
  assert.ok(text.includes('a&amp;b@example.org'));
  assert.doesNotMatch(text,/private|wrong device|iOS/);
  assert.ok(text.length<4096);
});

test('a deleted purchases thread cannot redirect a Lava receipt to the general chat', async t => {
  const {env}=fixture();
  const {queue,storage}=capturePurchases(env);
  env.TELEGRAM_TOPIC_PURCHASES='93';
  const payload={text:'Purchase',dedupKey:'lava_paid:'+crypto.randomUUID(),topic:'purchases'};
  assert.equal((await queue.enqueue(payload)).ok,true);
  const sends=[];
  t.mock.method(globalThis,'fetch',async (_,init)=>{
    sends.push(JSON.parse(init.body));
    return Response.json({ok:false,description:'message thread not found'},{status:400});
  });
  await queue.alarm();
  await queue.alarm();
  assert.deepEqual(sends.map(item=>item.message_thread_id),[93]);
  assert.equal((await storage.list({prefix:'failed:'})).size,1);
});

test('promo confirmation uses provider amount for access and the next renewal', async t => {
  const {env,mock,stored,alarm} = setup(t);
  await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
  const token = await session(env,id), build = 'f'.repeat(64);
  env.LAVA_MOBILE_DIGEST = await (await import('./user_auth.js')).tokenHash(build);
  const send = async (action, extra = {}) => (await worker.fetch(request('/api/user/lava',
    {userId:id,platform:'android',action,cardCurrencies:true,...extra},token,{'x-pdd-checkout':build}),env)).json();
  const data = {email,amount,period,consent:true,attempt:'1'.repeat(64),promoCode:'test10'};
  assert.equal((await send('create',{...data,promoCode:'?'})).error,'promo_rejected');
  assert.equal((await send('create',{...data,amount:130.5})).error,'price_changed');
  assert.ok(!mock.calls.some(c=>c.method==='POST'));
  mock.refused=400;
  assert.equal((await send('create',data)).error,'promo_rejected');
  mock.refused=0;
  assert.equal((await send('create',data)).error,'promo_rejected');
  mock.total = {currency,amount:130.50};
  const result=await send('create',data);
  assert.equal(result.discounted,true);
  assert.equal(result.amount,130.50);
  assert.equal(result.paymentUrl,mock.paymentUrl);
  const last=mock.calls.filter(c=>c.method==='POST').at(-1).body;
  assert.equal(last.promoCode,'TEST10');
  assert.equal(last.amount,undefined);
  assert.ok(!JSON.stringify(result).includes('TEST10'));
  assert.equal((await send('checkout')).amount,130.50);
  mock.bill.status='COMPLETED';
  mock.bill.receipt=mock.sub.receipt=mock.total;
  await alarm();
  assert.equal((await stored()).premiumSource,'lava');
  mock.sub.recurrentPayments.push({id:crypto.randomUUID(), datetime:new Date(Date.now()+5000).toISOString(),status:'COMPLETED',...mock.total});
  mock.sub.expiredAt=new Date(Date.now()+day*60).toISOString();
  await alarm();
  assert.equal((await stored()).premiumExpiresAt,mock.sub.expiredAt);
});

test('no undiscounted link when a code yields an unexpected total',async t=>{
  const {mock,login,create}=setup(t);
  await login();
  for(const total of [{amount:111,currency:'USD'},{amount:0,currency},{amount:160,currency},{amount:1.125,currency}]){
    mock.total=total;
    const result=await create({promoCode:'TEST10'});
    assert.equal(result.data.error,'promo_rejected');
    assert.equal(result.data.paymentUrl,undefined);
  }
});

for (const [periodicity,listPrice,discounted] of [['PERIOD_90_DAYS',370,333],['PERIOD_180_DAYS',690,621]]) {
  test('same subscription offer accepts promotional checkout for ' + periodicity, async t=>{
    const {env,mock,stored,alarm}=setup(t);
    await env.INSTALLS.put('user:'+id,JSON.stringify(identity(id)));
    const token=await session(env,id),build='a'.repeat(64);
    env.LAVA_MOBILE_DIGEST=await (await import('./user_auth.js')).tokenHash(build);
    mock.halfYear=true;
    mock.total={currency,amount:discounted};
    const res=await worker.fetch(request('/api/user/lava',{
      userId:id, platform:'ios', action:'create', cardCurrencies:true,
      period:periodicity, amount:listPrice, email, consent:true, attempt:'3'.repeat(64), promoCode:'TEST10'
    },token,{'x-pdd-checkout':build}),env);
    const payload=await res.json();
    assert.equal(payload.amount,discounted);
    const invoice=mock.calls.find(c=>c.path==='v3/invoice').body;
    assert.equal(invoice.offerId,offer);
    assert.equal(invoice.periodicity,periodicity);
    assert.equal(invoice.promoCode,'TEST10');
    mock.bill.status='COMPLETED';
    mock.bill.receipt=mock.sub.receipt=mock.total;
    mock.sub.periodicity=periodicity;
    mock.sub.expiredAt=null;
    await alarm();
    assert.equal(Date.parse((await stored()).premiumExpiresAt),Date.parse(mock.sub.datetime)+(listPrice===370?90:180)*day);
  });
}

test('a conflicting period needs an independent exact match, never just a similarly priced sale', async t => {
  const { login, create, mock, stored, call, alarm } = setup(t);
  await login();
  mock.total = mock.bill.receipt = mock.sub.receipt = { amount: 370, currency };
  const quarter = 'PERIOD_90_DAYS';
  await create({ period: quarter, amount: 370 });
  mock.bill.status = 'COMPLETED';
  mock.sub.expiredAt = null;
  mock.sub.periodicity = 'private@example.org';
  const warnings = t.mock.method(console, 'warn', () => {});
  const exact = { ...mock.sub, periodicity: quarter };
  const other = { ...exact, id: crypto.randomUUID() };
  for (const register of [[], [other], [exact, exact], [{ ...exact, status: 'FAILED' }],
    [{ ...exact, receipt: { amount: 370, currency: 'USD' } }], [{ ...exact, buyer: { email: 'other@example.org' } }],
    [{ ...exact, periodicity: 'PERIOD_180_DAYS' }], [{ ...exact, datetime: 'bad' }]]) {
    mock.register = register;
    assert.equal((await call('status')).code, 502);
    assert.ok(!(await stored()).isPremium);
  }
  assert.ok(!JSON.stringify(warnings.mock.calls.map(c => c.arguments)).includes('@'));
  mock.register = [other, exact];
  await alarm();
  assert.equal((await stored()).entitlements.lava.expiresAt, new Date(Date.parse(exact.datetime) + 90 * day).toISOString());
  assert.equal((await stored('payment_ledger:lava:' + mock.contract)).period, quarter);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

for (const [plan, token, price, days] of [
  ['PERIOD_90_DAYS', 'THREE_MONTHS', 370, 90],
  ['PERIOD_180_DAYS', 'SIX_MONTHS', 690, 180],
]) {
  test('verified long period with alternate provider enum: ' + plan, async t => {
    const { login, create, mock, stored, call, alarm, restart } = setup(t);
    await login();
    mock.halfYear = true;
    mock.total = mock.bill.receipt = mock.sub.receipt = { amount: price, currency };
    await create({ period: plan, amount: price });
    mock.bill.status = 'COMPLETED';
    mock.sub.expiredAt = null;
    mock.register = [mock.sub];
    for (const bad of ['MONTHLY', 'ONE_TIME', 'UNRECOGNIZED', null, days === 90 ? 'SIX_MONTHS' : 'THREE_MONTHS']) {
      mock.sub.periodicity = bad;
      assert.equal((await call('status')).code, 502);
    }
    mock.sub.periodicity = token;
    mock.price = price;
    assert.equal((await call('status')).code, 502, 'same price on another period');
    mock.price = 145;
    mock.sub.expiredAt = new Date(Date.now() + 30 * day).toISOString();
    assert.equal((await call('status')).code, 502, 'contradictory expiry');
    mock.sub.expiredAt = null;
    assert.ok(!(await stored()).isPremium);
    assert.equal(await stored('payment_ledger:lava:' + mock.contract), null);
    await alarm();
    const expected = new Date(Date.parse(mock.sub.datetime) + days * day).toISOString();
    assert.equal((await stored()).premiumExpiresAt, expected);
    assert.equal((await stored('payment_ledger:lava:' + mock.contract)).periodSource, 'catalog');
    restart(id);
    mock.register = [];
    const count = mock.calls.length;
    assert.equal((await call('status')).data.expiresAt, expected);
    assert.equal(mock.calls.length, count + 1);
    mock.sub.receipt = { amount: 1, currency };
    assert.equal((await call('status')).code, 502);
    assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
  });
}

test('private checkout recheck uses only the account contract and retains a longer manual grant', async t => {
  const { recheckLavaPayment } = await import('./ops_lava_recheck.js');
  const { accountWrite } = await import('./account_state.js');
  const { login, create, mock, stored, env, alarm, restart } = setup(t);
  await login();
  const receipt = { amount: 370, currency: 'RUB' };
  mock.total = mock.bill.receipt = mock.sub.receipt = receipt;
  mock.sub.periodicity = 'PERIOD_90_DAYS';
  mock.sub.expiredAt = null;
  await create({ ...receipt, period: mock.sub.periodicity });
  const user = await stored();
  const until = new Date(Date.now() + 91 * day).toISOString();
  const { setEntitlement } = await import('./entitlements.js');
  setEntitlement(user, 'admin_grant', until);
  await accountWrite(env, id, 'user:' + id, JSON.stringify(user));
  const job = { requestId: 'f'.repeat(32), userId: id, until: Date.now() + 120000, contract: crypto.randomUUID() };
  const key = 'ops:lava-recheck:v1';
  const result = () => env.INSTALLS.get('ops:lava-result:' + job.requestId, 'json');
  const initial = mock.calls.length;
  for (const change of [{ until: 0 }, { until: Date.now() + day }, { requestId: 'invalid' }, { userId: 'bad' }]) {
    await env.INSTALLS.put(key, JSON.stringify({ ...job, ...change }));
    await recheckLavaPayment(env);
  }
  assert.equal(mock.calls.length, initial);
  await env.INSTALLS.put(key, JSON.stringify(job));
  mock.bill.status = 'COMPLETED';
  await recheckLavaPayment(env);
  assert.deepEqual(await result(), { state: 'paid' });
  assert.deepEqual(mock.calls.slice(initial).map(c => c.path),
    ['v2/invoices/' + mock.contract, 'v1/subscriptions/' + mock.contract]);
  restart(id);
  await recheckLavaPayment(env);
  assert.equal(mock.calls.length, initial + 2);
  assert.equal((await stored('lava:' + id)).state, 'paid');
  await alarm();
  const updated = await stored();
  assert.equal(updated.premiumSource, 'admin_grant');
  assert.equal(updated.premiumExpiresAt, until);
  assert.equal(updated.entitlements.lava.expiresAt, new Date(Date.parse(mock.sub.datetime) + 90 * day).toISOString());
  assert.equal((await stored('payment_ledger:lava:' + mock.contract)).amount, 370);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

test('redacted failure stage, prompt retry for new payments, no operations on deleted profiles', async t => {
  const { recheckLavaPayment } = await import('./ops_lava_recheck.js');
  const { accountWrite } = await import('./account_state.js');
  const { login, create, mock, stored, env, alarm, call } = setup(t);
  await login();
  await create();
  mock.bill.status = 'COMPLETED';
  mock.sub.buyer = { email: 'another@example.com' };
  const warnings = t.mock.method(console, 'warn', () => {});
  const response = await call('status');
  assert.equal(response.code, 502);
  assert.equal(response.data.error, 'provider_unavailable');
  assert.equal(response.data.reason, undefined);
  await alarm();
  const order = await stored('lava:' + id);
  assert.ok(order.next > Date.now() && order.next <= Date.now() + 15000);
  const job = { userId: id, until: Date.now() + 120000, requestId: 'a'.repeat(32) };
  const run = async () => {
    await env.INSTALLS.put('ops:lava-recheck:v1', JSON.stringify(job));
    await recheckLavaPayment(env);
    return env.INSTALLS.get('ops:lava-result:' + job.requestId, 'json');
  };
  assert.deepEqual(await run(), { state: 'unverified', status: 0, reason: 'buyers_disagree' });
  const output = JSON.stringify(warnings.mock.calls.map(c => c.arguments));
  assert.ok(!output.includes('@') && !output.includes(mock.contract));
  assert.ok(!(await stored()).isPremium);
  assert.equal(await stored('payment_ledger:lava:' + mock.contract), null);
  assert.ok((await stored('lava:' + id)).next <= order.next);
  await accountWrite(env, id, 'lava:' + id, JSON.stringify({ ...order, deleting: true }));
  job.requestId = 'b'.repeat(32);
  const count = mock.calls.length;
  assert.deepEqual(await run(), { state: 'skipped' });
  assert.equal(mock.calls.length, count);
});

test('Lava retries one temporary read within its deadline and respects Retry-After', async t => {
  const { login, mock, call, create } = setup(t);
  await login();
  const send = globalThis.fetch;
  const signals = [];
  let failure = '503';
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    if (init.method === 'GET') {
      signals.push(init.signal);
      if (failure === 'cooldown') return new Response(null, { status: 503, headers: { 'retry-after': '30' } });
      if (failure === '503') { failure = ''; return new Response(null, { status: 503 }); }
      if (failure === 'network') { failure = ''; throw new Error('connection lost'); }
    }
    return send(url, init);
  });
  assert.equal((await create()).data.state, 'pending');
  assert.equal(signals.length, 2);
  assert.equal(signals[0], signals[1]);
  failure = 'network';
  assert.equal((await call('status')).data.state, 'pending');
  assert.equal(signals.length, 4);
  failure = 'cooldown';
  assert.equal((await call('status')).code, 502);
  assert.equal(signals.length, 5);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

test('two transient catalog 503s recover within one deadline, never replay a POST', async t => {
  const { login, create, mock } = setup(t);
  await login();
  const original = globalThis.fetch;
  const reads = [];
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    if (url.includes('v2/products?')) {
      reads.push(init.signal);
      if (reads.length < 3) return new Response(null, { status: 503 });
    }
    return original(url, init);
  });
  assert.equal((await create()).data.state, 'pending');
  assert.equal(reads.length, 3);
  assert.equal(new Set(reads).size, 1);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

test('catalog retry stops on a provider cooldown even after a transient 503', async t => {
  const { login, create, mock } = setup(t);
  await login();
  let calls = 0;
  t.mock.method(globalThis, 'fetch', async () => new Response(null, {
    status: 503, headers: ++calls === 1 ? {} : { 'Retry-After': '90' },
  }));
  assert.equal((await create()).code, 502);
  assert.equal(calls, 2);
  assert.ok(mock.calls.every(c => c.method === 'GET'));
});

for (const stage of ['invoices', 'subscriptions']) {
  test('checkout retries a stalled ' + stage + ' read, then acknowledges the committed mobile grant offline', async t => {
    const { env, login, create, mock, stored, restart } = setup(t);
    await login();
    await create();
    mock.bill.status = 'COMPLETED';
    const auth = await session(env, id);
    const check = () => worker.fetch(request('/api/user/lava', {
      action: 'checkout', platform: 'ios', userId: id, cardCurrencies: true, includeAccess: true,
    }, auth), env);
    const original = globalThis.fetch;
    const signals = new Map(), reads = [];
    t.mock.method(AbortSignal, 'timeout', ms => {
      const controller = new AbortController();
      signals.set(controller.signal, { ms, controller });
      return controller.signal;
    });
    t.mock.method(globalThis, 'fetch', async (url, init) => {
      if (url.includes('/' + stage + '/')) {
        reads.push(init.signal);
        if (reads.length === 1) {
          signals.get(init.signal).controller.abort();
          throw new Error('late');
        }
      }
      return original(url, init);
    });
    const paid = await (await check()).json();
    assert.equal(paid.state, 'paid');
    assert.deepEqual(paid.access, { ok: true, userId: id, isPremium: true,
      premiumExpiresAt: mock.sub.expiredAt, premiumSource: 'lava', storeSubscriptions: {} });
    assert.deepEqual(reads.map(s => signals.get(s).ms), [4000, 3000]);
    assert.notEqual(reads[0], reads[1]);
    const granted = await stored();
    assert.equal(granted.entitlements.lava.expiresAt, mock.sub.expiredAt);
    assert.equal((await stored('payment_ledger:lava:' + mock.contract)).awarded, true);
    restart(id);
    const calls = mock.calls.length;
    assert.deepEqual((await (await check()).json()).access, paid.access);
    assert.equal(mock.calls.length, calls, 'no additional Lava fetch for the active mobile receipt');
    assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
  });
}

test('invoice and subscription reads share the checkout deadline, timeout grants nothing', async t => {
  const { login, create, mock, call, stored } = setup(t);
  await login();
  await create();
  mock.bill.status = 'COMPLETED';
  const original = globalThis.fetch;
  const signals = new Map(), durations = [];
  let clock = Date.now();
  t.mock.method(Date, 'now', () => clock);
  t.mock.method(AbortSignal, 'timeout', ms => {
    const controller = new AbortController();
    signals.set(controller.signal, { ms, controller });
    return controller.signal;
  });
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    const { ms, controller } = signals.get(init.signal);
    durations.push(ms);
    if (durations.length === 2) {
      clock += 2900;
      return original(url, init);
    }
    clock += ms;
    controller.abort();
    throw new Error('timeout');
  });
  assert.equal((await call('status')).code, 502);
  assert.deepEqual(durations, [4000, 3000, 3600]);
  assert.ok(!(await stored()).isPremium);
  assert.equal(await stored('payment_ledger:lava:' + mock.contract), null);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

test('a failed foreground check advances the pending alarm and credits once after the user leaves', async t => {
  const { login, create, call, mock, stored, states, objects, restart } = setup(t);
  await login();
  await create();
  const initial = await stored('lava:' + id);
  assert.ok(initial.next <= Date.now() + 10000);
  assert.equal((await call('status')).data.state, 'pending');
  assert.equal((await stored('lava:' + id)).next, initial.next);
  mock.unreachable = true;
  assert.equal((await call('status')).code, 502);
  const due = (await stored('lava:' + id)).next;
  assert.ok(due < initial.next && due <= Date.now() + 5000);
  assert.equal((await states.get(id).get('lava-due')).at, due);
  assert.ok(await states.get(id).getAlarm() <= due);
  assert.equal(await stored('payment_ledger:lava:' + mock.contract), null);
  assert.ok(!(await stored()).isPremium);
  mock.unreachable = false;
  mock.bill.status = 'COMPLETED';
  restart(id);
  assert.equal((await stored('lava:' + id)).next, due);
  t.mock.method(Date, 'now', () => due + 10);
  await objects.get(id).alarm();
  assert.equal((await stored()).premiumExpiresAt, mock.sub.expiredAt);
  const receipt = await stored('payment_ledger:lava:' + mock.contract);
  assert.equal(receipt.awarded, true);
  assert.ok(Number.isFinite(Date.parse(receipt.verifiedAt)));
  await objects.get(id).alarm();
  assert.deepEqual(await stored('payment_ledger:lava:' + mock.contract), receipt);
  assert.equal(mock.calls.filter(c => c.method === 'POST').length, 1);
});

test('a reserve blocks stale new mobile invoices but an open Lava order can still settle', async t => {
  const { env, mock, login, create, stored } = setup(t);
  const { recordPaywallProbe } = await import('./premium_offers.js');
  await login();
  await create();
  const change = { revision: 0, standard: { enabled:false, action:'plans', label:'В магазине' },
    lava:{ enabled:true, action:'lava', label:'Картой', fallback:{ action:'platega', label:'Через СБП' } } };
  assert.equal((await worker.fetch(request('/api/admin/paywall-buttons', change, 'fixture-admin'),env)).status,200);
  const now = Date.now();
  await recordPaywallProbe(env, now, false, false);
  await recordPaywallProbe(env, now + 300000, false, false);
  const auth = await session(env, id);
  const send = (action, store) => worker.fetch(request('/api/user/lava', {
    userId:id, platform:'android', store, action, attempt:'b'.repeat(64), email, period, amount, consent:true,
  },auth),env);
  for (const store of ['rustore', undefined]) assert.equal((await send('create',store)).status,409);
  mock.bill.status = 'COMPLETED';
  assert.equal((await (await send('checkout','rustore')).json()).state,'paid');
  assert.equal((await stored()).premiumSource,'lava');
  assert.equal(mock.calls.filter(c => c.method === 'POST').length,1);
});
