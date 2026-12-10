import assert from 'node:assert/strict';
import test from 'node:test';
import { monitorVps } from './ops_vps_monitor.js';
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
  const env = { INSTALLS: memory(), PDD_VPS_HEALTH_PASSWORD: 'test', BOT_TOKEN: 'test', CHAT_ID: '-100123' };
  const sent = [];
  const notify = async (text, dedupKey, options) => {
    sent.push({ text, dedupKey });
    assert.equal(options.topic, 'errors');
    return Response.json({ ok: true });
  };
  const tick = (step, failures) => {
    const now = initial + step * fiveMinutes;
    return monitorVps(env, notify, now, async (url, options) => {
      assert.equal(url, 'https://vps30847.mnogoweb.in/_internal/vps-health');
      assert.equal(options.headers.Authorization, 'Basic ' + btoa('pdd-monitor:test'));
      return Response.json({ updatedAt: now, failures });
    });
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
  const billingPassword = crypto.randomUUID();
  const env = {
    BOT_TOKEN: 'test', CHAT_ID: '-100123', TELEGRAM: {}, PDD_EXPENSE_NOTIFICATIONS: 'true',
    CLOUDFLARE_BILLING_TOKEN: 'test', CLOUDFLARE_BILLING_ACCOUNT_ID: 'example',
    PDD_VPS_BILLING_PASSWORD: billingPassword, PDD_MNOGOWEB_SERVICE_ID: '123',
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
  const invoice = { id: 7, service_id: 123, status: 1, type: 'Services', paid_date: '2026-12-10', amount_total: 580, curr: 'RUR' };
  const fetcher = async (url, options) => {
    assert.equal(url, 'https://vps30847.mnogoweb.in/_internal/vps-billing');
    assert.equal(options.headers.Authorization, 'Basic ' + btoa('pdd-billing:' + billingPassword));
    return Response.json({ status: true, response: { invoices: [
      invoice, { ...invoice, id: 8, service_id: 999 }, { ...invoice, id: 9, type: 'Balance' },
      { ...invoice, id: 10, status: 0 },
    ] } });
  };
  await postNewExpenses(env, notify, ensureTopic, { now: initial, fetcher });
  await postNewExpenses(env, notify, ensureTopic, { now: initial + 3 * fiveMinutes, fetcher });
  assert.equal(topicSetups, 1);
  assert.deepEqual(Object.keys(sent), ['pdd-expense:cloudflare:cf-1', 'pdd-expense:mnogoweb:7', 'pdd-expense:manual:1']);
  assert.match(sent['pdd-expense:manual:1'], /&lt;ПДД&gt;/);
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
