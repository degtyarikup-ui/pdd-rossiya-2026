import test from 'node:test';
import assert from 'node:assert/strict';
import { accountRead } from './account_state.js';
import { reconcilePayments } from './account_maintenance.js';
import { fixture, seedOrder, MemoryStorage } from './fixture-account.mjs';
import { monitorPlatega, PaymentScan } from './ops_platega_monitor.js';
import { refreshPaymentOrder } from './payments.js';
import { TelegramQueue } from './telegram_queue.js';
import worker from './worker.js';

const confirm = () => Response.json({ status: 'CONFIRMED', paymentDetails: { amount: 99, currency: 'RUB' } });
const disconnect = () => { throw new TypeError('Network connection lost PRIVATE'); };
const start = Date.UTC(2026, 11, 18, 12, 5);
const at = index => start + index * 300000;

test('only a scheduled GET retries a quick disconnect under the original deadline and grants once', async t => {
  const { env } = fixture(), order = await seedOrder(env);
  const seen = [];
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    seen.push({ url, ...init });
    return seen.length < 3 ? disconnect() : confirm();
  });
  await assert.rejects(refreshPaymentOrder(env, order, {}), { diagnosticCode: 'payment_provider_unavailable' });
  assert.equal(seen.length, 1, 'no extra customer-side requests');
  const scan = await reconcilePayments(env);
  assert.deepEqual([scan.total, scan.checked, scan.deferred], [1, 1, 0]);
  assert.equal(seen.length, 3);
  assert.equal(seen[1].signal, seen[2].signal);
  assert.ok(seen.every(call => call.method === 'GET' && call.redirect === 'manual' &&
    call.url.endsWith('/transaction/' + order.txId) && !call.body));
  const user = async () => JSON.parse(await accountRead(env, order.userId, 'user:' + order.userId));
  const before = await user();
  assert.equal(before.isPremium, true);
  await reconcilePayments(env);
  assert.equal((await user()).premiumExpiresAt, before.premiumExpiresAt);
  assert.equal(Object.keys((await user()).webPayments).length, 1);
});

test('the scheduled check still sees refunds and never repeats account mutations', async t => {
  const { env, objects } = fixture(), order = await seedOrder(env);
  let calls = 0;
  t.mock.method(globalThis, 'fetch', async () => {
    calls++;
    if (calls === 1) return confirm();
    if (calls === 2) disconnect();
    return Response.json({ status: 'CHARGEBACKED' });
  });
  await reconcilePayments(env);
  await objects.get(order.userId).alarm();
  assert.equal((await env.INSTALLS.get('pay_order:' + order.orderId, 'json')).status, 'confirmed');
  assert.equal((await reconcilePayments(env)).checked, 1);
  const read = async () => JSON.parse(await accountRead(env, order.userId, 'payment_ledger:' + order.orderId));
  const ledger = await read();
  assert.ok(ledger.reversed);
  assert.equal((await reconcilePayments(env)).checked, 0, 'a stale projection does not qualify as recovery');
  assert.deepEqual(await read(), ledger);
  assert.equal(calls, 3);
});

test('one confirmed and two unconfirmed retry slots bound load during a provider outage', async t => {
  const { env } = fixture();
  const orders = [];
  for (const status of ['confirmed', 'confirmed', 'pending', 'pending', 'pending']) orders.push(await seedOrder(env, { status }));
  const calls = [];
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    calls.push([url.split('/').at(-1), init.method]);
    disconnect();
  });
  const scan = await reconcilePayments(env);
  assert.deepEqual([scan.total, scan.checked, scan.deferred, scan.provider, scan.unconfirmed], [5, 0, 5, 5, 3]);
  assert.equal(calls.length, 8);
  assert.ok(calls.every(([, method]) => method === 'GET'));
  for (const group of [orders.slice(0, 2), orders.slice(2)]) {
    const counts = group.map(o => calls.filter(([id]) => id === o.txId).length).sort();
    assert.deepEqual(counts, group.length === 2 ? [1, 2] : [1, 2, 2]);
  }
  for (const order of orders) {
    const saved = await accountRead(env, order.userId, 'pay_order:' + order.orderId);
    assert.deepEqual(JSON.parse(saved), order);
    assert.equal(await accountRead(env, order.userId, 'payment_ledger:' + order.orderId), null);
  }
});

test('no retry on HTTP responses, malformed body, aborts, timeouts, POST export or ambiguous results', async t => {
  let reply;
  const calls = [];
  t.mock.method(globalThis, 'fetch', async (url, init) => { calls.push([init.method, url]); return reply(); });
  for (reply of [
    ...[401, 404, 429, 503].map(status => () => Response.json({}, { status })),
    () => new Response('not JSON'),
    () => Response.json({}),
    () => { throw new TypeError('fetch failed', { cause: { code: 'ETIMEDOUT' } }); },
    () => { throw new Error('Network timeout'); },
    ...['AbortError', 'TimeoutError'].map(name => () => { throw new DOMException('network', name); }),
  ]) {
    const { env } = fixture();
    await seedOrder(env);
    const scan = await reconcilePayments(env);
    assert.equal(scan.deferred, 1);
    assert.deepEqual(calls.splice(0).map(([method]) => method), ['GET']);
  }
  for (reply of [disconnect, () => Response.json([])]) {
    const { env } = fixture();
    await seedOrder(env, { status: 'creation_unknown', txId: null, createdAt: new Date(Date.now() - 120000).toISOString() });
    const scan = await reconcilePayments(env);
    assert.equal(scan.deferred, reply === disconnect ? 1 : 0);
    assert.equal(scan.checked, 0);
    await reconcilePayments(env);
    assert.equal(calls.length, 1, 'the existing lookup cooldown is respected');
    const [method, url] = calls.pop();
    assert.equal(method, 'POST');
    assert.match(url, /transaction\/export\/json$/);
  }
});

test('an unrelated transaction from export cannot qualify as a clean check', async t => {
  const { env } = fixture(), txId = crypto.randomUUID();
  const order = await seedOrder(env, { status: 'creation_unknown', txId: null,
    createdAt: new Date(Date.now() - 120000).toISOString() });
  t.mock.method(globalThis, 'fetch', async (_, init) => init.method === 'POST'
    ? Response.json([{ payload: order.orderId, recordId: txId }])
    : Response.json({ payload: 'wrong', status: 'CONFIRMED' }));
  const scan = await reconcilePayments(env);
  assert.equal(scan.checked, 0);
  assert.equal(scan.provider, 0);
  assert.equal(await accountRead(env, order.userId, 'payment_ledger:' + order.orderId), null);
});

test('a lost account response never replays the RPC and does not consume the subscription cursor', async t => {
  t.mock.method(console, 'log', () => {});
  const { env } = fixture();
  for (let i = 0; i < 26; i++) await seedOrder(env);
  await env.INSTALLS.put('reconcile:subscriptions:cursor', 'PRIVATE_CURSOR');
  const jobs = [];
  env.ACCOUNTS.get = () => ({ fetch: async (_, init) => {
    jobs.push(JSON.parse(init.body));
    throw Object.assign(new Error('PRIVATE'), { retryable: true });
  } });
  const scan = await reconcilePayments(env);
  assert.equal(scan.deferred, 25);
  assert.equal(scan.provider, 0);
  assert.equal(jobs.length, 25);
  assert.equal(new Set(jobs.map(j => j.orderId)).size, 25);
  assert.equal(jobs.filter(j => j.retryStatus).length, 2);
  assert.equal(await env.INSTALLS.get('reconcile:payments:cursor'), '25');
  assert.equal(await env.INSTALLS.get('reconcile:subscriptions:cursor'), 'PRIVATE_CURSOR');
});

function sample(key, status = 'pending') {
  const scan = new PaymentScan();
  const row = { status, createdAt: new Date(start - 15 * 60000).toISOString(), userId: 'PRIVATE' };
  scan.record('PRIVATE_good', row, new Response(null, { headers: { 'x-pdd-sbp-check': 'checked' } }));
  if (key) scan.record('PRIVATE_' + key, row, new Response(null, { status: 503, headers: { 'x-pdd-sbp-check': 'deferred' } }));
  return scan;
}

test('two adjacent pages affecting distinct orders alert once, only two real clean checks resolve it', async t => {
  const { env } = fixture();
  Object.assign(env, { CHAT_ID: 'fixture', BOT_TOKEN: 'fixture' });
  const sent = [], logs = [];
  t.mock.method(console, 'warn', (...line) => logs.push(line));
  const notify = async (text, key, options) => { sent.push({ text, key, ...options }); return new Response(); };
  const run = (i, scan) => monitorPlatega(env, notify, scan, at(i));
  await run(0, sample('A'));
  await run(0, sample('B'));
  await run(1, sample('A'));
  await run(3, sample('B'));
  assert.equal(sent.length, 0, 'same tick, same order and a missed tick are insufficient');
  assert.doesNotMatch(JSON.stringify([...env.INSTALLS.data]), /PRIVATE/);
  await run(4, sample('C', 'confirmed'));
  await run(5, sample('D'));
  assert.equal(sent.length, 1);
  assert.match(sent[0].text, /2 из 4 записей \(50%\)/);
  assert.match(sent[0].text, /без подтверждения по данным обхода — 1 · самому старому 35 мин/);
  await run(6, sample());
  await run(7, new PaymentScan());
  await run(8, sample());
  await run(9, sample('D'));
  await run(10, sample());
  await run(10, sample());
  assert.equal(sent.length, 1);
  await run(11, sample());
  await run(12, sample());
  assert.deepEqual(sent.map(s => s.key), ['platega_alert:deferred:' + at(3), 'platega_alert:recovered:' + at(3)]);
  assert.ok(sent.every(item => item.topic === 'errors'));
  assert.doesNotMatch(JSON.stringify({ logs, sent }), /PRIVATE/);
  assert.equal(env.INSTALLS.data.size, 0);
});

test('queue failures never cause an orphan recovery and protected alerts stay out of the general chat', async t => {
  const { env } = fixture();
  Object.assign(env, { CHAT_ID: 'fixture', BOT_TOKEN: 'fixture' });
  const storage = new MemoryStorage(), queue = new TelegramQueue({ storage }, env), keys = [];
  const notify = (text, dedupKey, options) => { keys.push(dedupKey); return queue.enqueue({ text, dedupKey, ...options }); };
  await monitorPlatega(env, notify, sample('X'), at(0));
  await assert.rejects(monitorPlatega(env, notify, sample('Y'), at(1)), /monitoring unavailable/);
  await monitorPlatega(env, notify, sample(), at(2));
  await monitorPlatega(env, notify, sample(), at(3));
  assert.deepEqual(keys, ['platega_alert:deferred:' + at(0)]);
  const threads = [];
  t.mock.method(globalThis, 'fetch', async (_, init) => {
    threads.push(JSON.parse(init.body).message_thread_id);
    return Response.json({ description: 'message thread not found' }, { status: 400 });
  });
  env.TELEGRAM_TOPIC_ERRORS = '7';
  await monitorPlatega(env, notify, sample('X'), at(4));
  await monitorPlatega(env, notify, sample('Y'), at(5));
  await queue.alarm();
  await queue.alarm();
  assert.deepEqual(threads, [7]);
  assert.equal((await storage.list({ prefix: 'failed:' })).size, 1);
});

test('scheduled integration monitors a completed payment page and does not block subscription refresh', async t => {
  const { env } = fixture(), sends = [], calls = [];
  Object.assign(env, { CHAT_ID: 'fixture', BOT_TOKEN: 'fixture' });
  t.mock.method(globalThis, 'fetch', async () => { throw new Error('offline fixture'); });
  env.TELEGRAM = { idFromName: id => id, get: () => ({ fetch: async (url, init) => {
    if (url.endsWith('/enqueue')) {
      const body = JSON.parse(init.body);
      if (body.dedupKey?.startsWith('platega_alert:')) sends.push(body);
    }
    return Response.json({ ok: true });
  } }) };
  await env.INSTALLS.put('user:ok', JSON.stringify({ id: 'ok', verifiedPurchase: true }));
  env.ACCOUNTS.get = () => ({ fetch: async url => {
    const path = new URL(url).pathname;
    calls.push(path);
    return new Response(null, { status: path === '/_account/reconcile' ? 503 : 200 });
  } });
  for (let i = 0; i < 2; i++) {
    const order = await seedOrder(env);
    const pending = [];
    await worker.scheduled({ cron: '*/5 * * * *', scheduledTime: at(i) }, env, { waitUntil: p => pending.push(p) });
    while (pending.length) await Promise.all(pending.splice(0));
    await env.INSTALLS.delete('pay_order:' + order.orderId);
  }
  assert.deepEqual(calls, ['/_account/reconcile', '/_account/refresh', '/_account/reconcile', '/_account/refresh']);
  assert.equal(sends.length, 1);
  assert.equal(sends[0].topic, 'errors');
});
