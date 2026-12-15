import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { fixture, identity, session, request } from './fixture-account.mjs';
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
        { currency: 'EUR', amount: 5, periodicity: 'MONTHLY' }] }] } }] });
    if (path === 'v3/invoice') {
      if (mock.timeout) throw new Error('timeout');
      return Response.json({ id: contract, amountTotal: { amount, currency }, paymentUrl: mock.paymentUrl }, { status: 201 });
    }
    if (path === 'v2/invoices/' + contract) return Response.json(bill);
    if (path === 'v1/subscriptions/' + contract) return Response.json(sub);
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
