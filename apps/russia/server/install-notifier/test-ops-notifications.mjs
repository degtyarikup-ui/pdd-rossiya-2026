import assert from 'node:assert/strict';
import test from 'node:test';
import { monitorVps, receiveVpsSnapshot, VPS_SNAPSHOT_KEY } from './ops_vps_monitor.js';
import { postNewExpenses } from './ops_expenses.js';
import { TelegramQueue } from './telegram_queue.js';

const initial = Date.parse('2026-12-10T12:00:00Z');
const fiveMinutes = 5 * 60000;

function memory(seed = {}) {
  const values = new Map(Object.entries(seed));
  return {
    async get(key, type) {
      const value = values.get(key);
      return value == null ? null : type === 'json' ? JSON.parse(value) : value;
    },
    async put(key, value) { values.set(key, value); },
    async delete(key) { values.delete(key); },
    async list({ prefix }) { return new Map([...values].filter(([key]) => key.startsWith(prefix))); },
    async transaction(task) { return task(this); },
    async getAlarm() { return null; },
    async setAlarm() {},
  };
}

test('VPS monitor confirms a fault twice and reports recovery only once', async () => {
  const env = {
    INSTALLS: memory(), PDD_VPS_HEALTH_PASSWORD: 'test', SITE_GATEWAY_IP: '192.0.2.1',
    BOT_TOKEN: 'test', CHAT_ID: '-100123',
  };
  const sent = [];
  const notify = async (text, dedupKey, options) => {
    sent.push({ text, dedupKey });
    assert.equal(options.topic, 'errors');
    return Response.json({ ok: true });
  };
  const tick = async (step, failures) => {
    const now = initial + step * fiveMinutes;
    const update = await receiveVpsSnapshot(new Request('https://edge.pdd-drive.app/_internal/vps-ops', {
      method: 'POST', headers: { Authorization: 'Bearer test', 'cf-connecting-ip': '192.0.2.1' },
      body: JSON.stringify({ updatedAt: now, failures }),
    }), env, now);
    assert.equal(update.status, 204);
    return monitorVps(env, notify, now);
  };
  await tick(0, []);
  await tick(1, ['payment_api']);
  assert.equal(sent.length, 1);
  await tick(2, ['payment_api']);
  await tick(3, ['payment_api']);
  await tick(4, []);
  await tick(5, []);
  assert.deepEqual(sent.map(item => item.dedupKey), [
    'pdd-vps-monitor-enabled',
    'pdd-vps-alert:' + (initial + fiveMinutes),
    'pdd-vps-recovered:' + (initial + fiveMinutes),
  ]);
  assert.match(sent[1].text, /API СБП/);
});

test('new expenses include confirmed invoices and one-off entries, with one notification per ID', async () => {
  const invoice = { id: 7, service_id: 123, status: 1, type: 'Services', paid_date: '2026-12-10', amount_total: 580, curr: 'RUR' };
  const env = {
    BOT_TOKEN: 'test', CHAT_ID: '-100123', TELEGRAM: {}, PDD_EXPENSE_NOTIFICATIONS: 'true',
    CLOUDFLARE_BILLING_TOKEN: 'test', CLOUDFLARE_BILLING_ACCOUNT_ID: 'example',
    PDD_MNOGOWEB_SERVICE_ID: '123', PDD_VPS_HEALTH_PASSWORD: 'test', SITE_GATEWAY_IP: '192.0.2.1',
    INSTALLS: memory({
      economy_cloudflare_v1: JSON.stringify({
        accountId: 'example', updatedAt: new Date(initial).toISOString(),
        invoices: [
          { id: 'cf-old', date: '2026-12-09', amount: 3, currency: 'USD' },
          { id: 'cf-1', date: '2026-12-10', amount: 5, currency: 'USD' },
        ],
      }),
      economy_config: JSON.stringify({ extraExpenses: [
        { id: '1', title: 'Редактура <ПДД>', amount: 1000, date: '2026-12-10', createdAt: new Date(initial).toISOString() },
        { id: '2', title: 'Cloudflare', amount: 5, currency: 'USD', date: '2026-12-10', createdAt: new Date(initial).toISOString() },
        { id: '3', title: 'Плановый расход', amount: 50, frequency: 'monthly', date: '2026-12-10', createdAt: new Date(initial).toISOString() },
      ] }),
    }),
  };
  const sent = {};
  let topicSetups = 0;
  const ensureTopic = async () => { topicSetups++; return Response.json({ threadId: 44 }); };
  const notify = async (text, key, options) => {
    assert.equal(options.topic, 'expenses');
    assert.equal(sent[key], undefined);
    sent[key] = text;
    return Response.json({ ok: true });
  };
  const submit = (row, address = '192.0.2.1') => receiveVpsSnapshot(new Request('https://edge.pdd-drive.app/_internal/vps-ops', {
    method: 'POST', headers: { Authorization: 'Bearer test', 'cf-connecting-ip': address },
    body: JSON.stringify({ updatedAt: initial, failures: [], billing: { updatedAt: initial, invoices: [row] } }),
  }), env, initial);
  assert.equal((await submit(invoice, '192.0.2.2')).status, 404);
  assert.equal((await submit({ ...invoice, service_id: 999 })).status, 400);
  assert.equal((await submit({ ...invoice, type: 'Balance' })).status, 400);
  assert.equal((await submit({ ...invoice, status: 0 })).status, 400);
  assert.equal((await submit({ ...invoice, description: 'private detail' })).status, 204);
  assert.equal((await env.INSTALLS.get(VPS_SNAPSHOT_KEY, 'json')).billing.invoices[0].description, undefined);
  await postNewExpenses(env, notify, ensureTopic, { now: initial });
  await postNewExpenses(env, notify, ensureTopic, { now: initial + 3 * fiveMinutes });
  assert.equal(topicSetups, 1);
  assert.deepEqual(Object.keys(sent), ['pdd-expense:cloudflare:cf-1', 'pdd-expense:manual:1']);
  assert.match(sent['pdd-expense:manual:1'], /&lt;ПДД&gt;/);
});

test('VPS reports once from 22:00 Moscow, groups paid invoices and waits for a fresh balance', async () => {
  const balanceAt = Date.parse('2026-12-11T19:00:00Z');
  const item = { id: 7, paid_date: '2026-12-10', amount_total: 0.78, curr: 'RUR' };
  const env = {
    BOT_TOKEN: 'test', CHAT_ID: '-100123', TELEGRAM: {}, PDD_EXPENSE_NOTIFICATIONS: 'true',
    PDD_MNOGOWEB_SERVICE_ID: '123',
    INSTALLS: memory({ 'pdd:expense-notifications:v1': JSON.stringify({
      startedAt: initial, seen: { 'mnogoweb:7': true }, mnogowebEnabled: true,
    }) }),
  };
  const sent = [];
  const notify = async (text, key, options) => {
    sent.push({ text, key, topic: options.topic });
    return Response.json({ ok: true });
  };
  const tick = async (now, updatedAt = now) => {
    await env.INSTALLS.put(VPS_SNAPSHOT_KEY, JSON.stringify({ billing: {
      updatedAt: now, invoices: [item, item, { ...item, id: 8 }, { ...item, id: 9, paid_date: '2026-12-11' }],
      balance: { amount: 798.44, currency: 'RUR', updatedAt },
    } }));
    await postNewExpenses(env, notify, async () => assert.fail('Topic already exists'), { now });
  };
  await tick(balanceAt - 15 * 60000);
  await tick(balanceAt, balanceAt - 31 * 60000);
  assert.deepEqual(sent, []);
  await tick(balanceAt + 15 * 60000);
  await tick(balanceAt + 30 * 60000);
  assert.equal(sent.length, 1);
  assert.equal(sent[0].key, 'pdd-expense:mnogoweb:daily:2026-12-10');
  assert.equal(sent[0].topic, 'expenses');
  assert.match(sent[0].text, /Оплаченные счета: 1,56\s*₽/);
  assert.match(sent[0].text, /Баланс Mnogoweb: 798,44\s*₽ на 22:15 МСК/);
});

test('a deleted financial topic does not send expenses to General', async t => {
  const originalFetch = globalThis.fetch;
  t.after(() => { globalThis.fetch = originalFetch; });
  let requests = 0;
  globalThis.fetch = async (_url, options) => {
    requests++;
    assert.equal(JSON.parse(options.body).message_thread_id, 44);
    return Response.json({ ok: false, description: 'Bad Request: message thread not found' }, { status: 400 });
  };
  const storage = memory();
  const queue = new TelegramQueue({ storage }, {
    BOT_TOKEN: 'test', CHAT_ID: '-100123', TELEGRAM_TOPIC_EXPENSES: '44', INSTALLS: memory(),
  });
  const response = await queue.enqueue({ text: 'Expense notice', topic: 'expenses', dedupKey: 'expense:one' });
  assert.equal(response.ok, true);
  await queue.alarm();
  await queue.alarm();
  assert.equal(requests, 1);
  assert.equal((await storage.list({ prefix: 'failed:' })).size, 1);
});

function routeQueue(t, respond = () => null) {
  const storage = memory(), calls = [];
  const env = { BOT_TOKEN: 'fixture', CHAT_ID: '-100123', TELEGRAM_TOPIC_ERRORS: '7' };
  let now = initial;
  t.mock.method(Date, 'now', () => now);
  t.mock.method(globalThis, 'fetch', async (url, options) => {
    const method = url.split('/').at(-1), body = JSON.parse(options.body);
    calls.push({ method, ...body });
    return respond(method, body) ?? Response.json({ ok: true, result: {
      chat: { id: Number(body.chat_id) }, message_thread_id: body.message_thread_id,
      message_id: body.message_id ?? calls.length,
    } });
  });
  // Fresh queue instances model a restart between accepting and sending.
  const queue = () => new TelegramQueue({ storage }, env);
  const enqueue = async (kind, since = initial, host = 'primary') => {
    const dedupKey = 'pdd-vps-ru:' + host + ':' + since + ':' + kind;
    const text = (kind === 'alert' ? '🔴 Сбой ' : '🟢 Восстановлено ') + host + ' ' + since;
    const response = await queue().enqueue({ text, topic: 'errors', dedupKey });
    assert.equal(response.status, 200);
    return response.json();
  };
  return { storage, calls, env, enqueue, drain: () => queue().alarm(), advance: ms => { now += ms; } };
}

test('workers.dev alerts are immediate and recovery edits only the matching delivered message, once', async t => {
  const { calls, storage, enqueue, drain } = routeQueue(t);
  await enqueue('alert');
  await enqueue('recovered');
  await drain();
  assert.equal(calls.length, 1);
  assert.equal(calls[0].method, 'sendMessage');
  assert.equal(calls[0].message_thread_id, 7);
  assert.match(calls[0].text, /^🔴/);
  await drain();
  assert.equal(calls[1].method, 'editMessageText');
  assert.equal(calls[1].chat_id, '-100123');
  assert.equal(calls[1].message_id, 1);
  assert.equal(calls[1].message_thread_id, undefined);
  assert.equal(calls[1].text, '🟢 Восстановлено primary ' + initial + '\n\n' + calls[0].text);
  assert.equal((await enqueue('alert')).duplicate, true);
  assert.deepEqual((await enqueue('recovered')).delivery, { messageId: 1, threadId: 7 });
  await drain();
  assert.equal(calls.length, 2);
  assert.equal(await storage.get('ops:ru_api:primary'), null);
});

test('an old, unknown or mismatched recovery never edits a different route, chat, thread or incident', async t => {
  const { calls, storage, enqueue, drain, advance, env } = routeQueue(t);
  async function send(...args) { await enqueue(...args); await drain(); }
  await send('recovered', initial - 1);
  await send('alert');
  for (const host of ['gateway', 'probes']) {
    await send('alert', initial, host);
    await send('recovered', initial, host);
  }
  await send('alert', initial + 1);
  assert.equal((await storage.list({ prefix: 'ops:ru_api:' })).size, 1);
  await send('recovered');
  env.TELEGRAM_TOPIC_ERRORS = '8';
  await send('recovered', initial + 1);
  await send('alert', initial + 2);
  env.CHAT_ID = '-100222';
  await send('recovered', initial + 2);
  await send('alert', initial + 3);
  advance(86400001);
  await send('recovered', initial + 3);
  assert.equal(calls.length, 13);
  assert.ok(calls.every(call => call.method === 'sendMessage' && call.message_thread_id));
  assert.equal(calls[8].message_thread_id, 8);
  assert.equal(calls[10].chat_id, '-100222');
});

test('deleted workers.dev alert falls back to a separate protected recovery without delaying the queue', async t => {
  const { calls, enqueue, drain } = routeQueue(t, method => method === 'editMessageText'
    ? Response.json({ ok: false, description: 'message to edit not found' }, { status: 400 }) : null);
  await enqueue('alert');
  await enqueue('recovered');
  await enqueue('alert', initial, 'gateway');
  await drain();
  await drain();
  await drain();
  assert.deepEqual(calls.map(c => c.method), ['sendMessage', 'editMessageText', 'sendMessage', 'sendMessage']);
  assert.match(calls[2].text, /^🟢/);
  assert.equal(calls[2].message_thread_id, 7);
  assert.match(calls[3].text, /gateway/);
});

test('edit rate limits survive restart and an already edited recovery is not sent twice', async t => {
  let edits = 0;
  const { calls, storage, enqueue, drain, advance } = routeQueue(t, method => {
    if (method !== 'editMessageText') return null;
    return ++edits === 1 ? Response.json({ parameters: { retry_after: 20 } }, { status: 429 })
      : Response.json({ description: 'Bad Request: message is not modified' }, { status: 400 });
  });
  await enqueue('alert');
  await enqueue('recovered');
  await drain();
  await drain();
  assert.equal(await storage.get('telegram:retry_at'), initial + 21000);
  advance(20000);
  await drain();
  assert.equal(calls.length, 2);
  advance(1000);
  await drain();
  assert.deepEqual(calls.map(c => c.method), ['sendMessage', 'editMessageText', 'editMessageText']);
  assert.deepEqual((await enqueue('recovered')).delivery, { messageId: 1, threadId: 7 });
  assert.equal((await storage.list({ prefix: 'q:' })).size, 0);
});
