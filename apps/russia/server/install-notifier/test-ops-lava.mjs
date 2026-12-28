import test from 'node:test';
import assert from 'node:assert/strict';
import { monitorLavaCatalog } from './ops_lava_monitor.js';
import { buildIncidentMessage } from './diagnostics.js';
import { incidentGuide } from './incident_copy.js';
import { fixture, identity, MemoryStorage, session, request } from './fixture-account.mjs';
import { TelegramQueue } from './telegram_queue.js';
import worker from './worker.js';
import { accountWrite } from './account_state.js';

const start = Date.UTC(2026, 11, 18, 14, 15);
const step = 15 * 60000;
const catalog = currencies => Response.json({ items: [{
  id: '8007ac7b-877d-4fd7-98ec-9640879d3b82', type: 'SUBSCRIPTION',
  offers: [{ id: '09890044-38eb-44f2-bf02-45ff275000d8',
    prices: currencies.map(currency => ({ currency, periodicity: 'MONTHLY', amount: 123 })) }],
}] });

function setup(t) {
  const { env } = fixture();
  const original = globalThis.fetch;
  t.after(() => { globalThis.fetch = original; });
  const sent = [], logs = [];
  const notify = async (text, key, options) => {
    sent.push({ text, key, ...options });
    return Response.json({ ok: true });
  };
  Object.assign(env, { LAVA_API_KEY: crypto.randomUUID(), LAVA_MOBILE_DIGEST: 'test',
    CHAT_ID: 'test', BOT_TOKEN: 'test', TELEGRAM_TOPIC_ERRORS: '7',
    TELEGRAM: { idFromName: id => id, get: () => ({ fetch: async (url, options) => {
      if (url.endsWith('/incident')) logs.push(JSON.parse(options.body).incident);
      return Response.json({ ok: true });
    } }) } });
  return { env, sent, logs, notify, tick: i => monitorLavaCatalog(env, notify, start + step * i) };
}

test('Lava catalog only reads plans, alerts once per outage and recovers without exposing a key', async t => {
  const { env, tick, sent } = setup(t);
  let calls = 0, api = () => new Response('PRIVATE', { status: 401 });
  globalThis.fetch = async (url, opts) => {
    calls++;
    assert.equal(opts.method, 'GET');
    assert.match(url, /^https:\/\/gate\.lava\.top\/api\/v2\/products\?/);
    assert.equal(opts.redirect, 'manual');
    assert.equal(opts.headers['X-Api-Key'], env.LAVA_API_KEY);
    return api();
  };
  await tick(0); await tick(0); await tick(1/3);
  assert.equal(calls, 1);
  await tick(2);
  assert.equal(sent.length, 0);
  await tick(3); await tick(4);
  assert.equal(sent.length, 1);
  assert.match(sent[0].text, /доступ к каталогу/);
  const outage = () => env.INSTALLS.get('pdd:lava:monitor:v1', 'json');
  const since = (await outage()).since;
  assert.match((await outage()).failure, /доступ к каталогу/);
  api = () => catalog(['RUB']);
  await tick(5);
  assert.equal(sent.length, 1, 'missing USD for active mobile checkout is not a recovery');
  assert.equal((await outage()).since, since);
  assert.match((await outage()).failure, /долларовых/);
  assert.doesNotMatch(JSON.stringify(await outage()), /PRIVATE/);
  api = () => catalog(['USD', 'RUB']);
  await tick(6); await tick(7);
  assert.equal(sent.length, 2);
  assert.match(sent[1].text, /снова доступен/);
  assert.ok(sent.every(s => s.topic === 'errors' && s.key.startsWith('lava_alert:catalog:')));
  assert.notEqual(sent[0].key, sent[1].key);
  assert.ok(!JSON.stringify(sent).includes(env.LAVA_API_KEY));
  assert.doesNotMatch(JSON.stringify(sent), /PRIVATE/);
  assert.equal(env.INSTALLS.data.size, 0);
});

test('five-minute cron probes the gateway and reads the merchant catalog only on quarter hours', async t => {
  const { env } = setup(t);
  Object.assign(env, { PDD_VPS_HEALTH_PASSWORD: 'test', SITE_GATEWAY_IP: '192.0.2.1' });
  const seen = [];
  globalThis.fetch = async (url, opts) => {
    if (url === 'https://api.pdd-drive.app/api/pay/status') {
      seen.push(['gateway', opts.method, !!opts.headers['X-Api-Key']]);
      return Response.json({ ok: true, available: true });
    }
    if (String(url).startsWith('https://gate.lava.top/api/')) {
      seen.push(['catalog', opts.method, !!opts.headers['X-Api-Key']]);
      return catalog(['USD', 'RUB']);
    }
    throw new TypeError('offline fixture');
  };
  for (const offset of [0, 300000, 600000]) {
    const pending = [];
    await worker.scheduled({ cron: '*/5 * * * *', scheduledTime: start + offset }, env, { waitUntil: p => pending.push(p) });
    while (pending.length) await Promise.all(pending.splice(0));
  }
  assert.deepEqual(seen.filter(v => v[0] === 'gateway'), Array(3).fill(['gateway', 'GET', false]));
  assert.deepEqual(seen.filter(v => v[0] === 'catalog'), [['catalog', 'GET', true]]);
});

test('a failed cancellation has one urgent incident and no internal headers in the public response', async t => {
  const { env, logs } = setup(t);
  const id = 'google_123', reference = crypto.randomUUID();
  await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
  await accountWrite(env, id, 'lava:' + id, JSON.stringify({
    state: 'paid', renewing: true, reference, contract: crypto.randomUUID(), email: 'private@example.invalid',
  }));
  const calls = [];
  globalThis.fetch = async (_url, init) => {
    calls.push(init.method);
    return new Response('PRIVATE', { status: 403 });
  };
  const pending = [];
  const r = await worker.fetch(request('/api/user/lava', { action: 'cancel', reference, userId: id },
    await session(env), { 'x-pdd-lava-step': 'checkout' }), env, { waitUntil: p => pending.push(p) });
  while (pending.length) await Promise.all(pending.splice(0));
  assert.equal(r.status, 502);
  assert.equal(r.headers.get('x-pdd-lava-step'), null);
  assert.deepEqual(await r.json(), { error: 'provider_unavailable' });
  assert.deepEqual(calls, ['DELETE']);
  assert.equal(logs.length, 1);
  assert.equal(logs[0].category, 'purchase');
  assert.equal(logs[0].code, 'lava_provider_unavailable:cancel');
  assert.equal(logs[0].context.stage, 'lava_verify');
  assert.equal(logs[0].context.lavaStatus, 403);
  assert.equal(r.headers.get('x-pdd-lava-status'), null);
  assert.equal(incidentGuide(logs[0]).level, 'critical');
  const message = buildIncidentMessage(logs[0]);
  assert.match(message, /Lava.top/);
  assert.match(message, /Отключение автопродления не подтверждено/);
  assert.match(message, /PDD-[A-F0-9]{12}/);
  assert.doesNotMatch(message, /PRIVATE|private@example|contractId|X-Api-Key|google_123|fixture@example/);
  assert.ok(!message.includes(reference));
});

test('VPS and Lava alerts cannot fall back to the main chat if a topic is missing or deleted', async t => {
  const { env } = setup(t);
  const storage = new MemoryStorage();
  const queue = new TelegramQueue({ storage }, env);
  const seen = [];
  globalThis.fetch = async (_url, opts) => {
    seen.push(JSON.parse(opts.body).message_thread_id);
    return Response.json({ description: 'message thread not found' }, { status: 400 });
  };
  for (const key of ['pdd-vps-public-alert:1', 'lava_alert:catalog:failed:3', 'lava_alert:sync:4']) {
    const item = { text: 'notice', dedupKey: key, topic: 'errors' };
    delete env.TELEGRAM_TOPIC_ERRORS;
    assert.equal((await queue.enqueue(item)).status, 503);
    env.TELEGRAM_TOPIC_ERRORS = '7';
    assert.equal((await queue.enqueue(item)).status, 200);
    assert.equal((await (await queue.enqueue(item)).json()).duplicate, true);
    await queue.alarm();
    await queue.alarm();
  }
  assert.deepEqual(seen, [7, 7, 7]);
  assert.equal((await storage.list({ prefix: 'failed:' })).size, 3);
});

test('checkout and notification failures keep only the server stage in diagnostics', async t => {
  const { env, logs } = setup(t);
  const id = 'google_123', pending = [];
  await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
  globalThis.fetch = async () => new Response('PRIVATE', { status: 403 });
  const ctx = { waitUntil: task => pending.push(task) };
  const response = await worker.fetch(request('/api/user/lava', {
    action: 'checkout', platform: 'android', userId: id,
  }, await session(env), { 'x-pdd-lava-stage': 'lava_verify', 'x-pdd-lava-status': '500', 'x-pdd-lava-reason': 'PRIVATE' }), env, ctx);
  while (pending.length) await Promise.all(pending.splice(0));
  assert.equal(response.status, 502);
  assert.equal(response.headers.get('x-pdd-lava-stage'), null);
  assert.equal(logs[0].code, 'lava_provider_unavailable:checkout');
  assert.equal(logs[0].context.stage, 'lava_catalog');
  assert.equal(logs[0].context.lavaStatus, 403);
  assert.equal(logs[0].context.lavaReason, 'http');
  assert.match(buildIncidentMessage(logs[0]), /Lava.top · HTTP 403/);
  assert.equal(response.headers.get('x-pdd-lava-status'), null);
  assert.equal(response.headers.get('x-pdd-lava-reason'), null);
  env.NOTIFICATIONS = { idFromName: () => 'feed', get: () => ({
    fetch: async () => { throw new Error('PRIVATE'); },
  }) };
  const feed = await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=android'), env, ctx);
  while (pending.length) await Promise.all(pending.splice(0));
  assert.equal(feed.status, 500);
  assert.equal(logs[1].context.stage, 'notice_feed');
  assert.ok(!JSON.stringify(logs).includes('PRIVATE'));
});

test('legacy Android probes the public page separately without leaking credentials or disabling native Lava', async t => {
  const { env, tick } = setup(t);
  const edit = async change => (await worker.fetch(request('/api/admin/paywall-buttons', change, 'fixture-admin'), env)).json();
  await edit({ revision:0, routeAndroidSbp:true, standard:{enabled:true,label:'Магазин'},
    lava:{enabled:true, label:'Картой', action:'lava'} });
  let entry = () => new Response('gateway failed', {status:502});
  t.mock.method(globalThis, 'fetch', async (url, opts) => {
    if (url.startsWith('https://gate.lava.top/')) return catalog(['RUB', 'USD']);
    assert.equal(url, 'https://pdd-drive.app/lava/');
    assert.equal(opts.method, 'GET');
    assert.equal(opts.redirect, 'manual');
    assert.equal(opts.headers['X-Api-Key'], undefined);
    return entry();
  });
  for (const [i, page, available] of [
    [0, entry, false],
    [1, () => new Response('Wrong page', {headers:{'content-type':'text/html'}}), false],
    [2, () => new Response('<script src="checkout.js"></script><form id="checkout">',
      {headers:{'content-type':'text/html; charset=utf-8'}}), true],
    [3, () => { throw new TypeError('network'); }, false],
  ]) {
    entry = page;
    await tick(i / 3);
    const { health } = await edit();
    assert.equal(health.androidPage, available);
    assert.equal(health.ok, true);
    assert.equal(health.down, false);
  }
});

test('Lava reserve switches per store, ignores duplicate probes and recovers without changing the draft', async t => {
  const { env, restart } = fixture();
  env.LAVA_API_KEY = crypto.randomUUID();
  // No Telegram credentials. Routing still works when alert delivery is down.
  const edit = async change => (await worker.fetch(request('/api/admin/paywall-buttons', change, 'fixture-admin'), env)).json();
  const view = async store => (await worker.fetch(request('/api/paywall-buttons' + (store ? '?store=' + store : '')), env)).json();
  const fallback = { action: 'platega', label: 'Через СБП' };
  const config = { revision: 0,
    standard: { action: 'platega', label: 'Платега', enabled: true, stores: ['googleplay','appstore'] },
    lava: { action: 'lava', label: 'Картой', enabled: true, icon: 'star', fallback },
  };
  const draft = await edit(config);
  const first = await view('rustore'), old = await view();
  assert.equal(first.lava.action, 'lava');
  assert.equal(first.lava.fallback, undefined);
  let ok = false;
  const calls = [];
  t.mock.method(globalThis, 'fetch', async (url, opts) => {
    calls.push([url.split('?')[0],opts.method]);
    return ok ? catalog(['RUB']) : new Response(null, { status: 500 });
  });
  const check = minutes => monitorLavaCatalog(env, () => assert.fail('no Telegram'), start + minutes * 60000);
  await check(0); await check(0);
  assert.deepEqual(await view('rustore'), first);
  await check(5);
  restart('paywall-buttons');
  const down = await view('rustore');
  assert.ok(down.revision > first.revision);
  assert.equal(down.lava.action,'platega');
  assert.equal(down.lava.label, fallback.label);
  assert.equal(down.lava.icon, 'wallet');
  assert.equal(down.health, undefined);
  for (const store of ['googleplay', 'appstore']) {
    const current = await view(store);
    assert.equal(current.standard.enabled, true);
    assert.equal(current.standard.label, 'Платега');
    assert.equal(current.lava.enabled, false);
  }
  const legacy = await view();
  assert.ok(legacy.revision > old.revision);
  assert.equal(legacy.lava.action, 'platega');
  assert.equal(legacy.standard.enabled, false);
  assert.equal((await edit()).revision, draft.revision);
  assert.equal((await edit()).lava.action, 'lava');
  const saved = await edit({ ...draft, health: { active:false }, lava: { ...draft.lava, label: 'С карты' } });
  assert.equal(saved.health.active, true);
  const updated = await view('rustore');
  assert.ok(updated.revision > down.revision);
  ok = true;
  await check(10);
  assert.deepEqual(await view('rustore'), updated);
  await check(5); // delayed old invocation
  await check(15);
  const back = await view('rustore');
  assert.equal(back.lava.action,'lava');
  assert.equal(back.lava.label,'С карты');
  assert.equal(back.lava.icon,'star');
  assert.ok(back.revision > updated.revision);
  assert.ok((await view()).revision > legacy.revision);
  assert.equal((await view()).lava.action,'lava');
  assert.equal((await edit()).revision, saved.revision);
  assert.ok(calls.length && calls.every(([url,method]) => url === 'https://gate.lava.top/api/v2/products' && method === 'GET'));
});
