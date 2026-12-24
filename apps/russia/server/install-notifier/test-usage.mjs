import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import worker, { flushBufferedStats } from './worker.js';
import { StatsBuffer } from './stats_buffer.js';
import { USAGE_FEATURES, usageSnapshot } from './usage_analytics.js';
import { ANALYTICS_CLIENT_JS, ANALYTICS_VIEW_HTML } from './analytics_ui.js';

class Storage {
  data = new Map(); alarm = null;
  async get(k) { return structuredClone(this.data.get(k)); }
  async put(k, v) { this.data.set(k, structuredClone(v)); }
  async delete(k) { for (const key of Array.isArray(k) ? k : [k]) this.data.delete(key); }
  async list({ prefix = '', limit = Infinity } = {}) {
    return new Map([...this.data].filter(([k]) => k.startsWith(prefix)).sort().slice(0, limit));
  }
  async getAlarm() { return this.alarm; }
  async setAlarm(at) { this.alarm = at; }
  async deleteAlarm() { this.alarm = null; }
  async transaction(fn) { return fn(this); }
}
function setup() {
  const kv = new Map(), writes = [], state = { storage: new Storage() };
  const env = { SHARED_SECRET: 'test', ADMIN_PASSWORD: 'pw', INSTALLS: {
    get: async k => kv.get(k) ?? null,
    list: async () => ({ keys: [], list_complete: true }),
    put: async (k, v) => { writes.push(k); kv.set(k, v); },
  } };
  const buffer = new StatsBuffer(state, env);
  env.STATS = { idFromName: s => s, get: () => ({ fetch: (u, o) => buffer.fetch(new Request(u, o)) }) };
  const post = (body, secret = 'test') => worker.fetch(new Request('https://w.test/api/usage', {
    method: 'POST', headers: { 'content-type': 'application/json', 'x-install-secret': secret }, body: JSON.stringify(body),
  }), env);
  const body = { installId: 'a'.repeat(32), platform: 'android', events: [{ id: 'b'.repeat(32), feature: 'tickets', ts: Date.now() }] };
  return { env, buffer, state, kv, writes, post, body };
}

test('usage acceptance is durable, repeated delivery counts once and uses only day KV writes', async () => {
  const { post, body, buffer, state, kv, writes } = setup();
  assert.equal((await post(body)).status, 200);
  assert.equal((await post(body)).status, 200);
  assert.equal((await state.storage.list({ prefix: 'q:' })).size, 1);
  assert.equal(writes.length, 0);
  assert.equal(await buffer.flush(), true);
  assert.equal(writes.length, 1);
  assert.ok(writes[0].startsWith('day:'));
  const saved = JSON.parse([...kv.values()][0]);
  assert.equal(saved.usage.tickets.starts, 1);
  assert.equal(Object.keys(saved.usage.tickets.installations).length, 1);
  assert.ok(!JSON.stringify(saved).includes(body.installId));
  assert.equal(saved.installs, 0);
  assert.equal((await post(body)).status, 200);
  assert.equal((await state.storage.list({ prefix: 'q:' })).size, 0);
});

test('current Flutter iOS payload is accepted and stored with canonical platform', async () => {
  const { post, body, state, writes } = setup();
  const response = await post({ ...body, platform: 'iOS' });
  assert.equal(response.status, 200);
  const queued = [...(await state.storage.list({ prefix: 'q:' })).values()];
  assert.equal(queued.length, 1);
  assert.equal(queued[0].platform, 'ios');
  assert.equal(queued[0].feature, body.events[0].feature);
  assert.equal(writes.length, 0);
});

test('all Flutter UsageFeature keys, including drive, work in a single atomic batch', async () => {
  const dart = await readFile(new URL('../../lib/data/services/usage_reporter.dart', import.meta.url), 'utf8');
  const entries = dart.match(/\benum\s+UsageFeature\s*\{([^;]+);/)?.[1];
  assert.ok(entries, 'expected the UsageFeature enum');
  const keys = entries.replace(/\/\/[^\n]*/g, '').split(',').map(s => s.trim()).filter(Boolean).map(entry => {
    const value = entry.match(/^(\w+)(?:\(\s*(['"])(\w+)\2\s*\))?$/);
    assert.ok(value, 'unexpected UsageFeature declaration: ' + entry);
    return value[3] ?? value[1]; // wireName ?? name
  });
  assert.equal(new Set(keys).size, keys.length);
  for (const key of ['app_open', 'tickets', 'drive', 'game']) assert.ok(keys.includes(key), key);

  const { post, body, state, buffer, kv, writes } = setup();
  const ts = Date.now();
  body.events = keys.map((feature, i) => ({ feature, ts, id: i.toString(16).padStart(32, '0') }));
  const invalid = { feature: 'unsupported_mode', ts, id: 'f'.repeat(32) };
  const rejected = await post({ ...body, events: [...body.events, invalid] });
  assert.equal(rejected.status, 400);
  assert.equal((await rejected.json()).error, 'bad usage event');
  assert.equal(state.storage.data.size, 0);
  assert.equal(writes.length, 0);

  assert.equal((await post(body)).status, 200);
  assert.equal((await post(body)).status, 200);
  assert.equal((await state.storage.list({ prefix: 'q:' })).size, keys.length);
  assert.equal(await buffer.flush(), true);
  const date = new Date(ts + 3 * 3600000).toISOString().slice(0, 10);
  const report = usageSnapshot([{ date, data: JSON.parse(kv.get('day:' + date)) }], 'ru');
  assert.equal(report.activity.periodTotal, 1);
  assert.equal(report.features.app_open, undefined);
  for (const key of keys.filter(key => key !== 'app_open')) {
    assert.deepEqual(report.features[key], { starts: 1, installations: 1 }, key);
  }
});

test('anonymous app opens and mode starts share one daily installation, without inflating mode usage', async () => {
  const { post, body, buffer, kv } = setup();
  body.events = ['app_open', 'tickets', 'app_open', 'exam'].map((feature, i) => ({
    id: i.toString(16).padStart(32, '0'), feature, ts: Date.now(),
  }));
  assert.equal((await post(body)).status, 200);
  assert.equal((await post(body)).status, 200);
  assert.equal((await post({ ...body, installId: 'c'.repeat(32), platform: 'iOS', events: [body.events[0]] })).status, 200);
  await buffer.flush();
  const days = [...kv].filter(([key]) => key.startsWith('day:')).map(([key, value]) => ({date: key.slice(4), data: JSON.parse(value)}));
  assert.equal(days.length, 1);
  const snapshot = usageSnapshot(days, 'ru');
  assert.deepEqual(snapshot.activity.days, [{date: days[0].date, total: 2, android: 1, ios: 1, web: 0, unknown: 0}]);
  assert.equal(Object.values(snapshot.features).reduce((n, feature) => n + feature.starts, 0), 2);
  assert.equal(snapshot.features.app_open, undefined);
  assert.ok(!JSON.stringify(snapshot).includes(body.installId));
  assert.equal(usageSnapshot(days, 'by').activity.days[0].total, 0);
});

test('activity history unions legacy feature IDs and preserves unknown platforms instead of guessing', () => {
  const id = 'a'.repeat(32), other = 'b'.repeat(32);
  const days = [
    {date: '2026-10-07', data: null},
    {date: '2026-10-08', data: {usage: {tickets: {installations: {[id]: true}}, exam: {installations: {[id]: true, [other]: true}}}}},
    {date: '2026-10-09', data: {usage: {tickets: {installations: {[id]: true}}}, activity: {[id]: 'android'}}},
    {date: '2026-10-10', data: null},
  ];
  assert.deepEqual(usageSnapshot(days).activity.days, [
    {date: '2026-10-07', total: null},
    {date: '2026-10-08', total: 2, android: 0, ios: 0, web: 0, unknown: 2},
    {date: '2026-10-09', total: 1, android: 1, ios: 0, web: 0, unknown: 0},
    {date: '2026-10-10', total: 0, android: 0, ios: 0, web: 0, unknown: 0},
  ]);
});

test('platform compatibility does not accept unknown names or write rejected batches', async () => {
  const { post, body, state, writes } = setup();
  for (const platform of ['IOS', 'macOS', 'Android', 'unknown', '', null]) {
    const response = await post({ ...body, platform });
    assert.equal(response.status, 400, String(platform));
    assert.equal((await response.json()).error, 'bad usage batch');
  }
  assert.equal((await state.storage.list({ prefix: 'q:' })).size, 0);
  assert.equal(state.storage.data.size, 0);
  assert.equal(writes.length, 0);
});

test('usage API rejects invalid, future, stale and unsigned batches before accepting any event', async () => {
  const { post, body, state } = setup();
  assert.equal((await post(body, '')).status, 401);
  assert.equal((await post(body, 'wrong')).status, 401);
  for (const invalid of [
    { ...body, installId: '__proto__' }, { ...body, platform: 'fake' },
    { ...body, events: [] }, { ...body, events: Array(51).fill(body.events[0]) },
    { ...body, events: [...body.events, { ...body.events[0], feature: '__proto__' }] },
    { ...body, events: [{ ...body.events[0], ts: Date.now() + 3600000 }] },
    { ...body, events: [{ ...body.events[0], ts: Date.now() - 91 * 86400000 }] },
  ]) assert.equal((await post(invalid)).status, 400);
  assert.equal((await state.storage.list({ prefix: 'q:' })).size, 0);
});

test('usage uniques are a period union, Moscow midnight is respected, raw IDs stay out of admin API', async () => {
  const env = setup().env;
  const ids = ['c'.repeat(32), 'd'.repeat(32)];
  const events = [
    { installation: ids[0], ts: Date.parse('2026-10-08T20:59:00Z'), feature: 'game' },
    { installation: ids[0], ts: Date.parse('2026-10-08T21:01:00Z'), feature: 'game' },
    { installation: ids[1], ts: Date.parse('2026-10-08T21:02:00Z'), feature: 'game' },
  ].map(e => ({ ...e, kind: 'usage', platform: 'android' }));
  await flushBufferedStats(env, events);
  const days = [];
  for (const date of ['2026-10-07', '2026-10-08', '2026-10-09']) days.push({ date, data: JSON.parse(await env.INSTALLS.get('day:' + date) || 'null') });
  const snapshot = usageSnapshot(days);
  assert.deepEqual(snapshot.features.game, { starts: 3, installations: 2 });
  assert.deepEqual(snapshot.timeline.map(d => d.features.game.installations), [null, 1, 2]);
  assert.equal(snapshot.activity.periodTotal, 2);
  assert.deepEqual(snapshot.activity.days.map(d => d.total), [null, 1, 2]);
  assert.deepEqual(snapshot.activity.days.slice(1).map(d => d.android), [1, 2]);
  assert.ok(ids.every(id => !JSON.stringify(snapshot).includes(id)));
  assert.equal(usageSnapshot(days, 'by').features.game.starts, 0);
  const response = await worker.fetch(new Request('https://w.test/api/admin/stats?days=1', { headers: { authorization: 'Bearer pw' } }), env);
  assert.equal(response.status, 200);
  const stats = await response.json();
  assert.ok(stats.usage.features.tickets);
  assert.ok(ids.every(id => !JSON.stringify(stats).includes(id)));
});

test('usage does not replace existing counters when flushed together with other analytics', async () => {
  const { env } = setup();
  await flushBufferedStats(env, [
    { kind: 'analytics', event: { type: 'view', app: 'ru' } },
    { kind: 'usage', feature: 'feed', installation: 'e'.repeat(32) },
  ]);
  const date = new Date(Date.now() + 3 * 3600000).toISOString().slice(0, 10);
  const day = JSON.parse(await env.INSTALLS.get('day:' + date));
  assert.equal(day.views, 1);
  assert.equal(day.usage.feed.starts, 1);
  assert.doesNotThrow(() => new Function(ANALYTICS_CLIENT_JS));
  assert.match(ANALYTICS_VIEW_HTML, /Использование режимов/);
});

for (const feature of USAGE_FEATURES) {
  test(`${feature} launches survive ingestion, deduplication and period aggregation`, async () => {
    const { post, body, buffer, kv } = setup();
    body.events[0].feature = feature;
    assert.equal((await post(body)).status, 200);
    assert.equal((await post(body)).status, 200);
    await buffer.flush();
    const days = [...kv].filter(([key]) => key.startsWith('day:'))
      .map(([key, value]) => ({ date: key.slice(4), data: JSON.parse(value) }));
    const snapshot = usageSnapshot(days);
    assert.deepEqual(snapshot.features[feature], { starts: 1, installations: 1 });
    assert.equal(snapshot.timeline[0].features[feature].starts, 1);
  });
}

test('new modes distinguish unavailable history from zero recorded starts', () => {
  const report = usageSnapshot(['2026-10-26', '2026-10-27'].map(date => ({date, data: {}})));
  assert.equal(report.collectionFrom.marathon, '2026-10-27');
  assert.equal(report.collectionFrom.road_signs, '2026-10-27');
  assert.equal(report.collectionFrom.tickets, '2026-10-08');
  for (const feature of ['marathon', 'road_signs']) {
    assert.deepEqual(report.timeline[0].features[feature], {starts: null, installations: null});
    assert.deepEqual(report.timeline[1].features[feature], {starts: 0, installations: 0});
  }
  assert.equal(report.timeline[0].features.tickets.starts, 0);
});

test('violator, mistakes and favorites start collection independently of earlier modes', () => {
  const report = usageSnapshot(['2026-11-03', '2026-11-04'].map(date => ({ date, data: {} })));
  for (const feature of ['violator', 'mistakes', 'favorites']) {
    assert.equal(report.collectionFrom[feature], '2026-11-04');
    assert.deepEqual(report.timeline[0].features[feature], { starts: null, installations: null });
    assert.deepEqual(report.timeline[1].features[feature], { starts: 0, installations: 0 });
  }
  assert.equal(report.timeline[0].features.parking.starts, 0);
});

test('drive distinguishes unavailable history from periods with zero launches', () => {
  const report = usageSnapshot(['2026-12-21', '2026-12-22'].map(date => ({ date, data: {} })));
  assert.equal(report.collectionFrom.drive, '2026-12-22');
  assert.deepEqual(report.timeline.map(day => day.features.drive), [
    { starts: null, installations: null }, { starts: 0, installations: 0 },
  ]);
});

test('mixed batches preserve all current modes, historical games and deduplicate replay', async () => {
  const { post, body, buffer, kv } = setup();
  body.events = USAGE_FEATURES.map((feature, index) => ({
    id: index.toString(16).padStart(32, '0'), feature, ts: Date.now(),
  }));
  assert.equal((await post(body)).status, 200);
  assert.equal((await post(body)).status, 200);
  await buffer.flush();
  const days = [...kv].filter(([key]) => key.startsWith('day:'))
    .map(([key, value]) => ({ date: key.slice(4), data: JSON.parse(value) }));
  const report = usageSnapshot(days);
  assert.equal(Object.values(report.features).reduce((sum, feature) => sum + feature.starts, 0), USAGE_FEATURES.length);
  for (const feature of USAGE_FEATURES) {
    assert.deepEqual(report.features[feature], { starts: 1, installations: 1 });
  }
});

test('lightweight analytics session check requires authorization and reads no stats', async () => {
  const { env } = setup();
  env.INSTALLS.get = async () => { throw new Error('session check must not scan statistics'); };
  for (const [authorization, status] of [['', 401], ['Bearer pw', 200]]) {
    const response = await worker.fetch(new Request('https://w.test/api/admin/session', {
      headers: { authorization },
    }), env);
    assert.equal(response.status, status);
    assert.equal(response.headers.get('Cache-Control'), 'no-store');
  }
});

test('analytics overlaps day reads with bounded concurrency and preserves period totals', async () => {
  const { env } = setup();
  let active = 0, peak = 0;
  env.INSTALLS.get = async key => {
    if (!key.startsWith('day:')) return null;
    peak = Math.max(peak, ++active);
    await new Promise(resolve => setTimeout(resolve, 5));
    active--;
    return JSON.stringify({ views: 3, clicks: 1, installs: 1 });
  };
  const response = await worker.fetch(new Request('https://w.test/api/admin/stats?days=1', {
    headers: { authorization: 'Bearer pw' },
  }), env);
  const stats = await response.json();
  assert.equal(response.status, 200);
  assert.equal(stats.totals.views, 3);
  assert.equal(stats.previous.views, 3);
  assert.ok(peak > 1 && peak <= 8, 'concurrent day reads: ' + peak);
});
