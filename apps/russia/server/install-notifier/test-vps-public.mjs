import test from 'node:test';
import assert from 'node:assert/strict';
import { monitorPublicApi, monitorVps, VPS_SNAPSHOT_KEY } from './ops_vps_monitor.js';

const initial = Date.parse('2026-12-18T12:00:00Z');
const at = tick => initial + tick * 300000;
const ok = () => Response.json({ ok: true, available: true });
const unavailable = () => new Response('private upstream detail', { status: 503 });

function setup() {
  const kv = new Map();
  const writes = [], sent = [];
  const env = {
    INSTALLS: {
      get: async key => kv.get(key),
      put: async (key, value) => { writes.push(key); kv.set(key, JSON.parse(value)); },
      delete: async key => { writes.push(key); kv.delete(key); },
    },
    CHAT_ID: '-10001', BOT_TOKEN: 'test', PDD_VPS_HEALTH_PASSWORD: 'private', SITE_GATEWAY_IP: '192.0.2.1',
  };
  const notify = async (text, key, options) => {
    assert.deepEqual(options, { topic: 'errors' });
    assert.match(key, /^pdd-vps-/);
    sent.push({ text, key });
    return Response.json({ ok: true });
  };
  const probe = (tick, fetcher) => monitorPublicApi(env, notify, at(tick), fetcher);
  const local = (tick, failures, sample = tick) => {
    if (failures) kv.set(VPS_SNAPSHOT_KEY, { updatedAt: at(sample), failures });
    return monitorVps(env, notify, at(tick));
  };
  return { env, kv, writes, sent, notify, probe, local };
}

test('public monitor uses only unauthenticated read-only GET, bounded timeout, no cache or redirects', async () => {
  const { env, sent, writes, notify, probe } = setup();
  const calls = [];
  const fetcher = (url, init) => {
    calls.push({ url, init });
    return Response.json({ ok: true, available: false });
  };
  for (const key of Object.keys(env)) {
    await monitorPublicApi({ ...env, [key]: undefined }, notify, initial, fetcher);
  }
  assert.equal(calls.length, 0);
  await probe(0, fetcher);
  await probe(1, fetcher);
  assert.equal(calls.length, 2);
  const { url, init } = calls[0];
  assert.equal(url, 'https://api.pdd-drive.app/api/pay/status');
  assert.equal(init.method, 'GET');
  assert.equal(init.redirect, 'manual');
  assert.ok(init.signal instanceof AbortSignal);
  assert.equal(init.body, undefined);
  assert.equal(init.cf.cacheTtlByStatus['100-599'], -1);
  assert.deepEqual(init.headers, { 'Cache-Control': 'no-cache, no-store', Accept: 'application/json' });
  assert.deepEqual(writes, []);
  assert.deepEqual(sent, []);
});

test('public failures require consecutive runs, skip duplicate ticks and clear after one recovery', async () => {
  const { sent, probe, writes } = setup();
  await probe(0, unavailable);
  await probe(0, unavailable);
  await probe(1, ok);
  await probe(2, unavailable);
  await probe(4, unavailable);
  assert.deepEqual(sent, []);
  await probe(5, unavailable);
  const mark = writes.length;
  await probe(6, unavailable);
  assert.equal(writes.length, mark);
  await probe(7, ok);
  await probe(8, ok);
  assert.equal(writes.length, mark + 1);
  assert.deepEqual(sent.map(m => m.key), ['pdd-vps-public-alert:' + at(4), 'pdd-vps-public-recovered:' + at(4)]);
  assert.match(sent[0].text, /Cloudflare.*HTTP 503/);
  assert.match(sent[1].text, /снова отвечает/);
});

test('public probe reports only a bounded diagnosis, even if failure types change', async () => {
  for (const [fetcher, expected] of [
    [() => Response.redirect('https://example.org/private'), /HTTP 302/],
    [() => new Response('private'), /формат/],
    [() => Response.json({ ok: true, available: 'true' }), /формат/],
    [() => Response.json({ ok: false, available: true }), /формат/],
    [() => Response.json({ ok: true, available: true, data: 'private'.repeat(1000) }), /формат/],
    [() => { throw new DOMException('private', 'TimeoutError'); }, /таймаут/],
    [() => { throw new Error('private', { cause: { code: 'CERT_HAS_EXPIRED' } }); }, /TLS/],
    [() => { throw new Error('private SSL handshake failed'); }, /TLS/],
    [() => { throw new TypeError('private'); }, /ошибка сети/],
  ]) {
    const { sent, probe, kv } = setup();
    await probe(0, unavailable);
    await probe(1, fetcher);
    assert.equal(sent.length, 1);
    assert.match(sent[0].text, expected);
    assert.doesNotMatch(JSON.stringify([sent, ...kv.entries()]), /private/);
  }
});

test('a rejected Telegram enqueue never marks a public alert or recovery as delivered', async () => {
  const { env, probe, sent } = setup();
  const rejected = async () => new Response(null, { status: 503 });
  await probe(0, unavailable);
  await assert.rejects(monitorPublicApi(env, rejected, at(1), unavailable), /notification unavailable/);
  await probe(1, unavailable);
  await assert.rejects(monitorPublicApi(env, rejected, at(2), ok), /notification unavailable/);
  await probe(3, ok);
  assert.equal(sent.length, 2);
  assert.match(sent[1].text, /снова отвечает/);
});

test('VPS monitor skips the same snapshot and an older apparent recovery; public monitoring is independent', async () => {
  const { sent, local, probe } = setup();
  await local(0, ['payment_api']);
  await local(1);
  assert.equal(sent.length, 0);
  await local(2, ['payment_api']);
  assert.equal(sent.length, 0);
  await probe(2, unavailable);
  await local(3, ['payment_api']);
  await local(3, [], 2);
  await probe(3, unavailable);
  assert.deepEqual(sent.map(m => m.key), ['pdd-vps-alert:' + at(2), 'pdd-vps-public-alert:' + at(2)]);
  await local(4, []);
  await probe(4, ok);
  assert.deepEqual(sent.slice(2).map(m => m.key), ['pdd-vps-recovered:' + at(2), 'pdd-vps-public-recovered:' + at(2)]);
});

test('VPS monitor confirms each ongoing symptom even if others change and reports a later outage', async () => {
  const { sent, local } = setup();
  await local(0, ['disk', 'site']);
  await local(1, ['disk', 'payment_api']);
  assert.equal(sent.length, 1);
  assert.match(sent[0].text, /Диск/);
  assert.doesNotMatch(sent[0].text, /СБП|Страница/);
  await local(2, ['disk', 'payment_api']);
  await local(3, ['disk', 'payment_api']);
  assert.equal(sent.length, 2);
  assert.match(sent[1].text, /СБП/);
  assert.doesNotMatch(sent[1].text, /Диск/);
  assert.notEqual(sent[0].key, sent[1].key);
  await local(4, []);
  await local(5, []);
  assert.equal(sent.length, 3);
  assert.match(sent[2].text, /восстановился/);
});

test('missing heartbeats are independently confirmed and an existing v1 alert is not repeated', async () => {
  const { kv, sent, local } = setup();
  kv.set('pdd:vps:monitor:v1', { ready: true, alerted: true, signature: 'disk', since: at(-1) });
  await local(0, ['disk']);
  await local(1, ['disk']);
  await local(3);
  assert.deepEqual(sent, []);
  await local(4);
  await local(5);
  await local(6, []);
  assert.equal(sent.length, 2);
  assert.match(sent[0].text, /перестал/);
  assert.equal(sent[1].key, 'pdd-vps-recovered:' + at(-1));
});
