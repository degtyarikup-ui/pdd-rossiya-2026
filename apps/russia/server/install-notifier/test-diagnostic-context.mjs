import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { tokenHash } from './user_auth.js';
import { TelegramQueue } from './telegram_queue.js';
import { reportIncident } from './diagnostics.js';
import { incidentGuide } from './incident_copy.js';
import { sanitizeDiagnosticContext, diagnosticNotificationPolicy, serverErrorContext } from './diagnostic_context.js';
import { buildErrorCsv } from './telegram_export.js';

class Storage {
  data = new Map(); alarm = null;
  async get(key) { return structuredClone(this.data.get(key)); }
  async put(key, value) { this.data.set(key, structuredClone(value)); }
  async delete(key) { this.data.delete(key); }
  async list({prefix = '', limit = Infinity} = {}) { return new Map([...this.data].filter(([key]) => key.startsWith(prefix)).sort().slice(0, limit)); }
  async getAlarm() { return this.alarm; }
  async setAlarm(value) { this.alarm = value; }
  async transaction(fn) { return fn(this); }
}
function setup() {
  const env = { BOT_TOKEN: 'test', CHAT_ID: 'test', SHARED_SECRET: crypto.randomUUID(), INSTALLS: new Storage() };
  const storage = new Storage(), queue = new TelegramQueue({storage}, env);
  env.TELEGRAM = {idFromName: s => s, get: () => ({fetch: (url, options) => queue.fetch(new Request(url, options))})};
  return {env, storage};
}
const entries = (storage, prefix) => [...storage.data].filter(([key]) => key.startsWith(prefix)).map(([, value]) => value);
const id = () => crypto.randomUUID().replaceAll('-', '');

test('only the server alerts on a confirmed purchase ownership conflict, while both reports stay in the log', async () => {
  const {env, storage} = setup();
  const incident = { category: 'purchase', code: 'purchase_belongs_to_another_account', status: 403 };
  await reportIncident(env, { ...incident, id: id(), origin: 'client', operation: 'premium.verify' });
  assert.equal(entries(storage, 'q:').length, 0);
  const [record] = entries(storage, 'log:');
  assert.equal(record.notificationReason, 'info_only');
  assert.equal(record.level, 'Для сведения');

  await reportIncident(env, { ...incident, id: id(), origin: 'server', operation: 'api.user.purchase' });
  assert.equal(entries(storage, 'q:').length, 1);
  assert.equal(entries(storage, 'log:').length, 2);

  await reportIncident(env, { ...incident, id: id(), origin: 'client', operation: 'premium.verify', code: 'http_403' });
  assert.equal(entries(storage, 'q:').length, 2);
});

test('image failures retain a safe subsystem in diagnostics and CSV', async () => {
  const {env, storage} = setup();
  await reportIncident(env, { id:id(), origin:'client', category:'app',
    operation:'flutter.framework', code:'network:http', platform:'android',
    context:{stage:'framework_image', library:'https://private.test/SECRET'} });
  const [record] = entries(storage, 'log:');
  assert.deepEqual(record.context, {stage:'framework_image'});
  assert.match(buildErrorCsv([record]), /framework_image/);
  assert.doesNotMatch(JSON.stringify([...storage.data]), /private|SECRET/);
});

test('all five known missing store products survive in Telegram and CSV', async () => {
  const {env, storage} = setup();
  const products = ['1month', '6months', '3months', '3months.v2', '3months.trial3d'].map(s => 'ru.pdd.pddapp.sub.' + s);
  const context = {phase:'paywall', stage:'query', requestedCount:5, returnedCount:0, missingCount:5,
    missingIds: ['PRIVATE', ...products, products[0], 'ru.pdd.pddapp.sub.week']};
  await reportIncident(env, {id:id(), origin:'client', category:'purchase', operation:'iap.products', code:'products_not_found', context});
  const [record] = entries(storage, 'log:');
  assert.deepEqual(record.context.missingIds, products);
  assert.ok(buildErrorCsv([record]).includes(products.join(', ')));
  assert.ok(entries(storage, 'q:')[0].text.includes(products.join(', ')));
  assert.doesNotMatch(JSON.stringify([...storage.data]), /PRIVATE/);
});

test('new client fields survive diagnostics, Telegram and CSV without raw messages or identifiers', async () => {
  const {env, storage} = setup(), installId = id();
  const context = { phase: 'paywall', stage: 'query', attempt: 3, requestedCount: 27, returnedCount: 0,
    missingCount: 27, missingIds: ['ru.pdd.pddapp.sub.week', 'user@example.com'],
    sdkSource: 'app_store', sdkCodeHash: '0123456789abcdef', message: 'TOP_SECRET',
    frames: ['package:pdd_app/data/services/iap_service.dart:320:7', 'https://private.test/token=TOP_SECRET'] };
  const response = await worker.fetch(new Request('https://test/api/diagnostics', {method: 'POST',
    headers: {'x-install-secret': env.SHARED_SECRET, 'content-type':'application/json'},
    body: JSON.stringify({installId, events: [{id: id(), ts: Date.now(), category: 'purchase', operation: 'iap.products', code:'channel-error', platform:'ios', appVersion:'2.2.4+65', os:'iOS 26.5', context}]}),
  }), env);
  assert.equal(response.status, 200);
  const [record] = entries(storage, 'log:');
  assert.match(record.installation, /^[a-f0-9]{16}$/);
  assert.equal(record.os, 'iOS 26.5');
  assert.equal(record.context.attempt, 3);
  assert.deepEqual(record.context.missingIds, ['ru.pdd.pddapp.sub.week']);
  assert.deepEqual(record.context.frames, [context.frames[0]]);
  const csv = buildErrorCsv([record]);
  assert.match(csv, /ID установки \(обезличенный\);ОС;Контекст загрузки/);
  assert.ok(csv.includes(record.installation));
  assert.ok(csv.includes('iOS 26.5;paywall;query;3;27;0;27'));
  assert.match(entries(storage, 'q:')[0].text, /экран оплаты/);
  assert.doesNotMatch(JSON.stringify([...storage.data]), /TOP_SECRET|user@example|private\.test/);
  assert.ok(!JSON.stringify([...storage.data]).includes(installId));
});

test('hourly prefetch grouping never suppresses a foreground or payment failure and retains every incident', async () => {
  const {env, storage} = setup(), realNow = Date.now;
  let now = realNow(); Date.now = () => now;
  const send = (operation, phase) => reportIncident(env, { id: id(), ts: now, origin:'client', category:'purchase', operation, code:'sdk_error', context:{phase,stage:'query'} });
  try {
    await send('iap.products', 'background');
    now += 11*60000;
    await send('iap.products', 'background');
    assert.equal(entries(storage, 'q:').length, 1);
    assert.equal(entries(storage, 'log:').length, 2);
    await send('iap.products', 'paywall');
    assert.equal(entries(storage, 'q:').length, 2);
    await send('premium.verify', 'background');
    now += 11*60000;
    await send('premium.verify', 'background');
    assert.equal(entries(storage, 'q:').length, 4);
    assert.equal(incidentGuide({category:'purchase',operation:'premium.verify',code:'sdk_error',context:{phase:'background'}}).level, 'critical');
    now += 40*60000;
    await send('iap.products', 'background');
    assert.equal(entries(storage, 'q:').length, 5);
    assert.equal(entries(storage, 'log:').length, 6);
    assert.match(entries(storage, 'q:').at(-1).text, /Повторов с прошлого сообщения: 1/);
  } finally { Date.now = realNow; }
});

test('old clients get grouping without inferred foreground or missing diagnostic values', async () => {
  const {env, storage} = setup();
  await reportIncident(env, {id:id(), origin:'client', operation:'iap.products', category:'purchase', code:'sdk_error'});
  const record = entries(storage, 'log:')[0];
  const legacyFingerprint = await tokenHash([record.origin, record.category, record.operation, record.code, record.provider, record.platform, record.appVersion].join('|'));
  assert.ok((await storage.get('errors:state')).groups[legacyFingerprint], 'old notification groups retain the same storage key');
  assert.deepEqual(record.context, {});
  assert.equal(record.os, '');
  assert.equal(record.installation, '');
  assert.equal(diagnosticNotificationPolicy(record).windowMs, 3600000);
  assert.equal(diagnosticNotificationPolicy({...record,context:{phase:'paywall'}}).windowMs, 600000);
});

test('recovered sign-in stays in CSV as informational, not as a false duplicate or Telegram alarm', async () => {
  const {env, storage} = setup();
  await reportIncident(env, {id:id(), origin:'client', operation:'auth.recovered', category:'auth', code:'fallback_ok:2x'});
  assert.equal(entries(storage, 'q:').length, 0);
  const [record] = entries(storage, 'log:');
  assert.equal(record.notificationReason, 'info_only');
  assert.match(buildErrorCsv([record]), /нет \(для сведения\)/);
  assert.equal(incidentGuide({operation:'startup.premium',code:'timeout',category:'app'}).level, 'low');
  assert.equal(incidentGuide({operation:'iap.products',code:'sdk_error',category:'purchase',context:{phase:'background'}}).level, 'low');
  assert.equal(incidentGuide({operation:'iap.products',code:'sdk_error',category:'purchase',context:{phase:'purchase'}}).level, 'high');
  assert.equal(incidentGuide({operation:'flutter.framework',code:'exception_StateError',category:'app'}).level, 'high');
});

test('server error context contains type and module location without private URLs, paths or exception text', () => {
  const error = new TypeError('TOP_SECRET user@example.com');
  error.stack = 'TypeError: TOP_SECRET\n at query (/Users/private/project/worker.js:123:8)\n at token (https://private.test/path?TOP_SECRET)';
  assert.deepEqual(serverErrorContext(error), {stage:'server',errorType:'TypeError',frames:['worker.js:123:8']});
  error.retryable = true; error.overloaded = false;
  assert.deepEqual(serverErrorContext(error), {stage:'server',errorType:'TypeError',frames:['worker.js:123:8'],retryable:true,overloaded:false});
  const context = sanitizeDiagnosticContext({phase:'TOP_SECRET',stage:'bad',errorType:'TOP_SECRET',attempt:-1,returnedCount:1e20,frames:['https://a.test/private'],missingIds:['TOP_SECRET']});
  assert.deepEqual(context, {frames:[], missingIds:[]});
  assert.doesNotMatch(JSON.stringify(context), /TOP_SECRET|private/);
  assert.deepEqual(sanitizeDiagnosticContext({ retryable: 'TOP_SECRET', overloaded: {} }), {});
});

test('support context accepts only fixed stages and integer error statuses, excluding private properties', () => {
  for (const supportStage of ['list', 'seed']) for (const upstreamStatus of [400, 503, 599]) {
    const context = sanitizeDiagnosticContext({ supportStage, upstreamStatus, message: 'TOP_SECRET',
      url: 'https://private.test/?token=TOP_SECRET', body: 'TOP_SECRET', userId: 'private-user', request: {} });
    assert.deepEqual(context, { supportStage, upstreamStatus });
    const error = Object.assign(new Error('TOP_SECRET'), { supportStage, upstreamStatus,
      body: 'TOP_SECRET', url: 'https://private.test', userId: 'private-user', retryable: false });
    error.stack = 'Error: TOP_SECRET\n at read (https://private.test/?token=TOP_SECRET)';
    assert.deepEqual(serverErrorContext(error), { stage: 'server', errorType: 'Error',
      supportStage, retryable: false, upstreamStatus, frames: [] });
    assert.doesNotMatch(JSON.stringify(context), /TOP_SECRET|private/);
  }
  for (const supportStage of ['append', 'list?token=TOP_SECRET', 1, {}, null]) {
    assert.deepEqual(sanitizeDiagnosticContext({ supportStage }), {});
  }
  for (const upstreamStatus of [0, 200, 399, 600, 1000, 503.1, '503', NaN, Infinity, null]) {
    assert.deepEqual(sanitizeDiagnosticContext({ upstreamStatus }), {});
  }
});

test('auth transport preserves bounded HTTP status and stage without raw response data', () => {
 const result = sanitizeDiagnosticContext({stage:'telegram_check',httpStatus:503,body:'SECRET',verifier:'SECRET',headers:{authorization:'SECRET'}});
 assert.deepEqual(result,{stage:'telegram_check',httpStatus:503});
 assert.equal(sanitizeDiagnosticContext({httpStatus:999}).httpStatus,undefined);
});

test('bare framework network failures stay in the CSV without alerts, other framework errors still alert', async () => {
  const {env, storage} = setup();
  const event = {origin:'client', category:'app', operation:'flutter.framework', code:'network:http',
    platform:'iOS', appVersion:'2.2.9', context:{stage:'framework'}};
  for (const delta of [{}, {platform:'android', appVersion:'2.2.10'},
    {context:{stage:'framework', frames:['package:pdd_app/main.dart:42']}}, {code:'invalid_response'}]) {
    await reportIncident(env, {...event, ...delta, id:id()});
  }
  assert.deepEqual(entries(storage, 'log:').map(row => row.notificationReason).sort(),
    ['environment', 'environment', 'environment', 'sent']);
  assert.equal(entries(storage, 'q:').length, 1);
});

test('server error context captures hyphenated bundles and package:flutter fallback frames', () => {
  const error = new Error('TOP_SECRET');
  error.stack = 'Error: TOP_SECRET\n at handle (/opt/build/pdd-install-notifier.js:5201:12)\n at ext (https://private.test/x.js:1:2)\n at token (https://private.test/secret?TOP_SECRET)';
  assert.deepEqual(serverErrorContext(error), {
    stage: 'server',
    errorType: 'Error',
    frames: ['pdd-install-notifier.js:5201:12', 'x.js:1:2'],
  });
  assert.doesNotMatch(JSON.stringify(serverErrorContext(error)), /private\.test|TOP_SECRET/);
  const flutterCtx = sanitizeDiagnosticContext({
    stage: 'framework',
    frames: ['package:flutter/src/widgets/framework.dart:5123:12', 'https://private.test/secret'],
  });
  assert.deepEqual(flutterCtx, {
    stage: 'framework',
    frames: ['package:flutter/src/widgets/framework.dart:5123:12'],
  });
});

test('repeated purchase_belongs_to_another_account alerts for same user group for 12 hours while distinct users still alert', async () => {
  const {env, storage} = setup(), realNow = Date.now;
  let now = realNow(); Date.now = () => now;
  const incident = { origin: 'server', category: 'purchase', operation: 'api.user.purchase', code: 'purchase_belongs_to_another_account', status: 403 };
  try {
    await reportIncident(env, { ...incident, id: id(), ts: now, userId: 'telegram_1' });
    assert.equal(entries(storage, 'q:').length, 1);
    now += 30 * 60000;
    await reportIncident(env, { ...incident, id: id(), ts: now, userId: 'telegram_1' });
    assert.equal(entries(storage, 'q:').length, 1);
    assert.equal(entries(storage, 'log:').length, 2);
    await reportIncident(env, { ...incident, id: id(), ts: now, userId: 'telegram_2' });
    assert.equal(entries(storage, 'q:').length, 2);
  } finally { Date.now = realNow; }
});
