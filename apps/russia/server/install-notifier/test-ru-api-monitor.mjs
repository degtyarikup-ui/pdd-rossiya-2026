import test from 'node:test';
import assert from 'node:assert/strict';
import { receiveRuApiMonitor } from './ops_ru_api_monitor.js';
import worker from './worker.js';

const now = Date.UTC(2026, 11, 18, 20, 15);
const env = { SITE_GATEWAY_IP: '192.0.2.10', PDD_VPS_HEALTH_PASSWORD: 'fixture',
  CHAT_ID: 'test', BOT_TOKEN: 'test', TELEGRAM: {} };
const alert = { host: 'gateway', kind: 'alert', since: now - 600000, at: now, failed: 2, total: 5 };
const paired = { total: 5, gatewayOnlyFailed: 2, primaryOnlyFailed: 0, bothFailed: 0,
  peerTotal: 5, peerFailed: 0, peerCleanSamples: 2 };
function receive(body, send, ip = env.SITE_GATEWAY_IP, auth = 'Bearer fixture', bindings = env) {
  const request = new Request('https://edge.pdd-drive.app/_internal/vps-ru-api', {
    method: 'POST', headers: { 'cf-connecting-ip': ip, authorization: auth }, body: JSON.stringify(body),
  });
  return receiveRuApiMonitor(request, bindings, send, now);
}

test('only authenticated VPS checks are acknowledged and a delivery probe never posts', async () => {
  assert.equal((await receive({ kind: 'check' })).status, 204);
  assert.equal((await receive(alert, undefined, '192.0.2.11')).status, 404);
  assert.equal((await receive(alert, undefined, undefined, 'Bearer wrong')).status, 404);
  assert.equal((await receive(alert, undefined, undefined, undefined, { ...env, TELEGRAM: null })).status, 503);
});

test('monitor accepts only fixed names, timestamps and aggregate ISP counts', async () => {
  for (const delta of [{ host: '<b>unsafe</b>' }, { host: 'toString' }, { text: 'extra' }, { kind: 'send' },
    { since: now + 1 }, { at: now + 120000 }, { since: 1, at: 2 }, { total: 1 }, { total: 6 },
    { failed: 1 }, { failed: 6 }, { failed: '2' }, { host: 'probes' }, { kind: 'recovered' }]) {
    assert.equal((await receive({ ...alert, ...delta })).status, 400);
  }
  assert.equal((await receive({ text: 'x'.repeat(1100) })).status, 413);
});

test('requires bounded, consistent paired counts and known recovery thresholds', async () => {
  for (const delta of [
    { total: 4 }, { total: 6 }, { total: 3.5 }, { peerTotal: 4 }, { peerTotal: 6 }, { peerFailed: 1 },
    { primaryOnlyFailed: 1 }, { gatewayOnlyFailed: -1 }, { gatewayOnlyFailed: 1 }, { bothFailed: 1 },
    { peerCleanSamples: 3 }, { peerCleanSamples: '2' }, { asn: 65001 },
    { total: 4, peerTotal: 4, peerCleanSamples: 2 }, { total: 2, peerFailed: 4, peerCleanSamples: 0 },
    { primaryOnlyFailed: 3, bothFailed: 1, peerFailed: 4, peerCleanSamples: 0 },
  ]) {
    assert.equal((await receive({ ...alert, paired: { ...paired, ...delta } })).status, 400, JSON.stringify(delta));
  }
  const recovery = { ...alert, kind: 'recovered', failed: 0 };
  for (const invalid of [
    { ...alert, paired: null }, { ...alert, paired: [] }, { ...alert, paired: {} },
    { ...alert, paired, other: 'raw' }, { ...alert, paired, host: 'primary' },
    { ...alert, paired, failed: { toString: 1 } }, { ...alert, paired, total: 0, failed: 0, host: 'probes' },
    { ...alert, cleanSamples: 4 }, { ...recovery, paired }, { ...recovery, cleanSamples: 4 },
    { ...recovery, host: 'primary', cleanSamples: 17 }, { ...recovery, host: 'probes', total: 0, cleanSamples: 4 },
  ]) assert.equal((await receive(invalid)).status, 400);
});

test('only two fully paired and clean peer results identify an isolated route failure', async () => {
  const sent = [];
  const send = async (_, text, key) => { sent.push({ text, key }); return Response.json({ ok: true }); };
  const primary = { ...alert, host: 'primary', paired: { ...paired, gatewayOnlyFailed: 0, primaryOnlyFailed: 2 } };
  const events = [
    { ...alert, paired }, primary, { ...alert, paired: { ...paired, peerCleanSamples: 1 } },
    { ...alert, paired: { ...paired, total: 3, gatewayOnlyFailed: 1, peerCleanSamples: 0 } },
    { ...alert, paired: { ...paired, peerFailed: 1, bothFailed: 1, gatewayOnlyFailed: 1, peerCleanSamples: 0 } },
    { ...alert, paired: { ...paired, total: 0, gatewayOnlyFailed: 0, peerTotal: 0, peerCleanSamples: 0 } },
    alert, { ...alert, host: 'primary', failed: 0, kind: 'recovered', cleanSamples: 4 },
    { ...alert, host: 'primary', failed: 0, kind: 'recovered' },
  ];
  for (const event of events) assert.equal((await receive(event, send)).status, 204);
  assert.match(sent[0].text, /^🟠 .*одном маршруте.*\n.*api\.pdd-drive\.app.*\n.*2 из 5.*\n.*workers\.dev/);
  assert.match(sent[1].text, /^🟠 .*одном маршруте.*\n.*workers\.dev.*\n.*2 из 5.*\n.*api\.pdd-drive\.app/);
  for (const { text } of sent.slice(2, 7)) assert.match(text, /^🔴 /);
  assert.match(sent[3].text, /Сравнение неполное/);
  assert.match(sent[4].text, /со сбоем обоих маршрутов — 1/);
  assert.match(sent[5].text, /Сравнение неполное/);
  assert.equal(sent[0].key, sent[6].key);
  assert.match(sent[7].text, /Четыре проверки/);
  assert.match(sent[8].text, /Две проверки/);
  assert.equal(sent[7].key, sent[8].key);
});

test('per-host alerts and recoveries have stable, distinct errors-topic delivery keys', async () => {
  const sent = [];
  const send = async (_, text, key, options) => {
    assert.deepEqual(options, { topic: 'errors' });
    assert.match(key, /^pdd-vps-ru:/);
    assert.match(text, /23:15 МСК/);
    sent.push({ text, key });
    return Response.json({ ok: true });
  };
  for (const event of [alert, alert, { ...alert, kind: 'recovered', failed: 0 },
    { ...alert, host: 'primary' }, { ...alert, host: 'probes', failed: 0, total: 0 },
    { ...alert, host: 'probes', failed: 0, total: 0, kind: 'recovered' }]) {
    assert.equal((await receive(event, send)).status, 204);
  }
  assert.equal(sent[0].key, sent[1].key);
  assert.equal(new Set(sent.map(x => x.key)).size, 5);
  assert.match(sent[0].text, /api\.pdd-drive\.app.*\n.*2 из 5/);
  assert.match(sent[3].text, /workers\.dev/);
  assert.match(sent[4].text, /Недостаточно|Не хватает данных/);
  assert.equal((await receive(alert, async () => new Response(null, { status: 503 }))).status, 503);
});

test('production routes expose only GET health and relay an authorized event to the errors queue', async t => {
  const original = globalThis.fetch;
  t.after(() => { globalThis.fetch = original; });
  const sent = [];
  globalThis.fetch = () => { throw new Error('no external requests'); };
  const bindings = { ...env, TELEGRAM: {
    idFromName: id => id,
    get: () => ({ fetch: async (url, options) => {
      assert.equal(url, 'https://telegram/enqueue');
      sent.push(JSON.parse(options.body));
      return Response.json({ ok: true });
    } }),
  } };
  const run = (url, init) => worker.fetch(new Request(url, init), bindings, {
    waitUntil: () => assert.fail('no extra tasks'),
  });
  for (const host of ['api.pdd-drive.app', 'pdd-install-notifier.sergei-pdd.workers.dev']) {
    const url = 'https://' + host + '/api/pay/globalping-status';
    const status = await run(url);
    assert.equal(status.status, 200);
    assert.equal(status.headers.get('cache-control'), 'no-store');
    assert.deepEqual(await status.json(), { ok: true, available: false, methods: ['sbp'] });
    assert.notEqual((await run(url, { method: 'POST' })).status, 200);
  }
  const url = 'https://edge.pdd-drive.app/_internal/vps-ru-api';
  const headers = { 'cf-connecting-ip': env.SITE_GATEWAY_IP, 'authorization': 'Bearer fixture' };
  const post = { method: 'POST', headers, body: JSON.stringify({ ...alert, since: Date.now() - 600000, at: Date.now() }) };
  assert.equal((await run(url)).status, 404);
  assert.equal((await run(url, { ...post, headers: {} })).status, 404);
  assert.equal((await run(url, { ...post, body: '{}' })).status, 400);
  assert.equal((await run(url, { ...post, body: '{"kind":"check"}' })).status, 204);
  assert.deepEqual(sent, []);
  assert.equal((await run(url, post)).status, 204);
  assert.equal(sent.length, 1);
  assert.equal(sent[0].topic, 'errors');
  assert.match(sent[0].dedupKey, /^pdd-vps-ru:gateway:/);
});
