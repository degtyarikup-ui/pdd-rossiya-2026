import { digest as supportDigest } from './request_security.js';
const supportSecret = 'a'.repeat(64);
const supportGuest = 'guest_v2_' + await supportDigest(supportSecret);
import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { reportIncident, handleClientIncident, errorCode, buildIncidentMessage } from './diagnostics.js';
import { incidentCopy } from './incident_copy.js';
import { TelegramQueue } from './telegram_queue.js';
import { handleAuth, signSession } from './user_auth.js';
import { exportPKCS8, generateKeyPair, SignJWT } from 'jose';

class Storage {
  data = new Map(); alarm = null;
  async get(key) { return structuredClone(this.data.get(key)); }
  async put(key, value) { this.data.set(key, structuredClone(value)); }
  async delete(key) { this.data.delete(key); }
  async list({ prefix = '', limit = Infinity } = {}) { return new Map([...this.data].filter(([key]) => key.startsWith(prefix)).sort().slice(0, limit)); }
  async getAlarm() { return this.alarm; }
  async setAlarm(value) { this.alarm = value; }
  async transaction(fn) { return fn(this); }
}
function setup() {
  const env = { SHARED_SECRET: 'test', SESSION_SECRET: 'test', BOT_TOKEN: 'test', CHAT_ID: 'test', INSTALLS: new Storage() };
  const state = { storage: new Storage() };
  const queue = new TelegramQueue(state, env);
  env.TELEGRAM = { idFromName: value => { assert.equal(value, 'test'); return value; }, get: () => ({ fetch: (url, options) => queue.fetch(new Request(url, options)) }) };
  return { env, state, queue };
}
const event = (overrides = {}) => ({ id: 'a'.repeat(32), ts: Date.now(), category: 'auth', operation: 'auth.provider', code: 'network', provider: 'google', platform: 'android', appVersion: '2.2.0+50', ...overrides });
const request = (body, headers = {}) => new Request('https://test/api/diagnostics', { method: 'POST', headers: { 'content-type': 'application/json', 'x-install-secret': 'test', ...headers }, body: typeof body === 'string' ? body : JSON.stringify(body) });
const messages = async state => [...(await state.storage.list({ prefix: 'q:' })).values()].map(item => item.text);

test('diagnostics require the app key, validate a whole batch and enforce actual byte limits', async () => {
  const { env, state } = setup();
  const valid = { installId: 'b'.repeat(32), events: [event({ code: 'missing_credential' })] };
  assert.equal((await handleClientIncident(request(valid, { 'x-install-secret': '' }), env)).status, 403);
  assert.equal((await handleClientIncident(request('x'.repeat(16385)), env)).status, 413);
  for (const body of [{ ...valid, installId: 'wrong' }, { ...valid, events: [event({ code: 'missing_credential' }), event({ ts: 0 })] }, { ...valid, events: [event({ category: 'infrastructure' })] }, { ...valid, events: [event({ operation: '<script>' })] }]) {
    assert.equal((await handleClientIncident(request(body), env)).status, 400);
  }
  assert.equal((await messages(state)).length, 0);
  assert.equal((await handleClientIncident(request(valid), env)).status, 200);
  assert.equal((await handleClientIncident(request(valid), env)).status, 200);
  assert.equal((await messages(state)).length, 1);
});

test('messages escape HTML, omit raw secrets and only show verified account identity', async () => {
  const { env, state } = setup();
  const token = await signSession(env, { user: { id: 'google_real' }, expiresAt: Date.now() + 60000, generation: '' });
  const body = { installId: 'b'.repeat(32), events: [event({ code: 'missing_credential', userId: 'google_fake', message: 'credential=TOP_SECRET', stack: 'Bearer TOP_SECRET', device: '<phone>' })] };
  await handleClientIncident(request(body, { authorization: 'Bearer ' + token }), env);
  const text = (await messages(state))[0];
  assert.doesNotMatch(text, /TOP_SECRET|google_fake|<phone>|b{32}/);
  assert.match(text, /&lt;phone&gt;/);
  assert.match(text, /Установка:/);
  body.events = [event({ id: 'c'.repeat(32), operation: 'auth.session', code: 'invalid_response', userId: 'google_real' })];
  await handleClientIncident(request(body, { authorization: 'Bearer ' + token }), env);
  assert.match((await messages(state))[1], /google_real/);
});

test('durable cooldown survives restarts, counts repeats and limits error storms without blocking purchases', async () => {
  const { env, state } = setup();
  await reportIncident(env, event());
  await reportIncident(env, event({ id: 'c'.repeat(32) }));
  const restarted = new TelegramQueue(state, env);
  env.TELEGRAM.get = () => ({ fetch: (url, options) => restarted.fetch(new Request(url, options)) });
  await reportIncident(env, event({ id: 'd'.repeat(32) }));
  assert.equal((await messages(state)).length, 1);
  const stored = await state.storage.get('errors:state');
  assert.equal(Object.values(stored.groups)[0].repeats, 2);
  Object.values(stored.groups)[0].at -= 3600001;
  await state.storage.put('errors:state', stored);
  await reportIncident(env, event({ id: 'e'.repeat(32) }));
  assert.match((await messages(state))[1], /Повторов с прошлого сообщения: 2/);
  for (let i = 0; i < 30; i++) await reportIncident(env, event({ id: crypto.randomUUID(), operation: 'test.failure_' + i }));
  assert.equal((await messages(state)).length, 20);
  await restarted.fetch(new Request('https://queue/enqueue', { method: 'POST', body: JSON.stringify({ text: 'Purchase success' }) }));
  assert.equal((await messages(state)).at(-1), 'Purchase success');
  assert.equal((await state.storage.get('errors:state')).overflow, 12);
});

test('auth failures use stable outcomes and request ID, with credentials excluded', async () => {
  const { env, state } = setup();
  let task;
  const r = await handleAuth(new Request('https://test/api/auth/session', { method: 'POST', headers: { 'x-install-secret': 'test' }, body: JSON.stringify({ provider: 'apple', credential: 'TOP_SECRET' }) }), env,
    async () => { throw new DOMException('TOP_SECRET', 'TimeoutError'); }, e => { task = reportIncident(env, e); });
  assert.equal(r.status, 503);
  assert.equal(r.headers.get('Retry-After'), '1');
  // onFailure schedules in the worker; this direct hook is asynchronous.
  await task;
  const text = (await messages(state))[0];
  assert.match(text, /provider_timeout/);
  assert.ok(text.includes(r.headers.get('x-auth-diagnostic-id')));
  assert.doesNotMatch(text, /TOP_SECRET/);
});

test('web auth exposes Retry-After and the diagnostic id without retrying a provider rate limit early', async () => {
  const { env } = setup(), originalFetch = globalThis.fetch;
  globalThis.fetch = async () => new Response('{}', { status: 429, headers: { 'Retry-After': '30' } });
  try {
    const response = await worker.fetch(new Request('https://test/api/auth/session', {
      method: 'POST', headers: { 'x-install-secret': 'test', 'content-type': 'application/json' },
      body: JSON.stringify({ provider: 'google', credential: 'fixture-access-token' }),
    }), env);
    assert.equal(response.status, 503);
    assert.equal(response.headers.get('Retry-After'), '30');
    assert.equal(response.headers.get('Access-Control-Allow-Origin'), '*');
    const exposed = response.headers.get('Access-Control-Expose-Headers').toLowerCase().split(',').map(s => s.trim());
    assert.ok(exposed.includes('retry-after'));
    assert.ok(exposed.includes('x-auth-diagnostic-id'));
    assert.match(response.headers.get('x-auth-diagnostic-id'), /^[a-f0-9-]{36}$/);
  } finally { globalThis.fetch = originalFetch; }
});

test('worker catches storage crashes, preserves CORS and never recursively reports diagnostics delivery', async () => {
  const { env, state } = setup();
  env.INSTALLS.get = async () => { throw new Error('KV quota exceeded TOP_SECRET'); };
  const r = await worker.fetch(new Request('https://test/api/pay/status'), env);
  // Use user storage: reading a profile must fail instead of fabricating premium.
  const token = await signSession(env, { user: { id: 'google_real' }, expiresAt: Date.now() + 60000, generation: '' });
  const failed = await worker.fetch(new Request('https://test/api/user/premium', { headers: { authorization: 'Bearer ' + token } }), env);
  assert.equal(failed.status, 500);
  assert.equal(failed.headers.get('Access-Control-Allow-Origin'), '*');
  assert.match((await messages(state))[0], /storage_quota/);
  assert.doesNotMatch((await messages(state))[0], /TOP_SECRET/);
  env.TELEGRAM.get = () => ({ fetch: async () => { throw new Error('Telegram unavailable'); } });
  const unavailable = await worker.fetch(request({ installId: 'b'.repeat(32), events: [event()] }), { ...env, INSTALLS: new Storage() });
  assert.equal(unavailable.status, 503);
  assert.equal(r.status, 200);
});

test('classification never includes raw exception messages', () => {
  assert.equal(errorCode(new Error('KV quota exceeded: TOP_SECRET')), 'storage_quota');
  assert.equal(errorCode(new Error('https://provider/?token=TOP_SECRET')), 'operation_failed');
});

test('platform internal errors return 503 without waiting for blocked diagnostic identity lookup', async t => {
  t.mock.method(console, 'error', () => {});
  const { env, state } = setup();
  const token = await signSession(env, { user: { id: 'google_real' }, expiresAt: Date.now() + 60000, generation: '' });
  const failure = new Error('internal error; reference = 185s62c9h07iotqpjb2ek3ep');
  const waits = [];
  let release, entered, reads = 0;
  const blocked = new Promise(resolve => { release = resolve; });
  const started = new Promise(resolve => { entered = resolve; });
  env.ACCOUNTS = { idFromName: x => x, get: () => ({ fetch: async input => {
    if (new URL(input.url || input).pathname === '/_account/read-many') {
      reads++; entered(); await blocked; return Response.json({ values: [null, null] });
    }
    throw failure;
  } }) };
  try {
    const pending = worker.fetch(new Request('https://test/api/user/progress', {
      headers: { authorization: 'Bearer ' + token },
    }), env, { waitUntil: task => waits.push(task) });
    const response = await Promise.race([pending, new Promise((_, reject) => {
      const timer = setTimeout(() => reject(new Error('API response blocked by diagnostics')), 1000);
      timer.unref();
    })]);
    assert.equal(response.status, 503);
    assert.equal(response.headers.get('Retry-After'), '5');
    await started;
    assert.equal(reads, 1);
    assert.ok(waits.length > 0);
    assert.equal((await messages(state)).length, 0);
  } finally { release(); }
  await Promise.all(waits);
  const text = (await messages(state))[0];
  assert.match(text, /Cloudflare вернула внутренний инфраструктурный сбой/);
  assert.doesNotMatch(text, /185s62c9|Точная причина пока не определена/);
  assert.equal(errorCode(failure), 'cloudflare_internal_error');
  assert.equal(errorCode(Object.assign(new Error(failure.message), { overloaded: true })), 'durable_overloaded');
  assert.equal(errorCode(new Error('application internal error; reference = 185s62c9h07iotqpjb2ek3ep')), 'operation_failed');
});

test('support read classification preserves platform overload, reset and timeout priority', () => {
  const support = { code: 'ERR_SUPPORT_READ_UNAVAILABLE', message: 'private provider response' };
  assert.equal(errorCode(support), 'support_read_unavailable');
  assert.equal(errorCode({ ...support, overloaded: true, retryable: true }), 'durable_overloaded');
  assert.equal(errorCode({ ...support, message: 'Durable Object storage operation exceeded timeout which caused object to be reset.', retryable: true }), 'durable_storage_timeout');
  assert.equal(errorCode({ ...support, retryable: true }), 'durable_retryable');
  assert.equal(errorCode({ ...support, name: 'TimeoutError' }), 'timeout');
  assert.equal(errorCode({ ...support, name: 'AbortError' }), 'timeout');
  assert.equal(errorCode({ ...support, overloaded: 'true', retryable: 1 }), 'support_read_unavailable');
  assert.equal(errorCode({ code: 'ERR_SUPPORT_READ_UNAVAILABLE_PRIVATE', message: 'private response' }), 'operation_failed');
});

test('support read protocol failures return retryable 503 with safe stage and upstream diagnostics', async t => {
  const logged = [];
  t.mock.method(console, 'error', (...args) => logged.push(args));
  for (const supportStage of ['list', 'seed']) {
    const { env, state } = setup();
    // Avoid Telegram polling; the test only exercises the support storage and
    // diagnostic queue. No external request or provider credential is needed.
    await env.INSTALLS.put('tg:webhook_active', '1');
    const upstreamStatus = supportStage === 'list' ? 503 : 502;
    env.SUPPORT = { idFromName: value => value, get: () => ({ fetch: async input => {
      const path = new URL(typeof input === 'string' ? input : input.url).pathname;
      if (supportStage === 'seed' && path === '/list') return Response.json({ ok: true, initialized: false, messages: [] });
      return new Response('TOP_SECRET raw provider response', { status: upstreamStatus });
    } }) };
    const response = await worker.fetch(new Request('https://test/api/support/messages?clientId=' + supportGuest + '', { headers: { 'x-support-secret': supportSecret } }), env);
    assert.equal(response.status, 503);
    assert.equal(response.headers.get('Retry-After'), '1');
    assert.equal(response.headers.get('Access-Control-Allow-Origin'), '*');
    assert.deepEqual(await response.json(), { error: 'server unavailable' });
    const records = [...(await state.storage.list({ prefix: 'log:' })).values()];
    assert.equal(records.length, 1);
    assert.equal(records[0].code, 'support_read_unavailable');
    assert.equal(records[0].context.supportStage, supportStage);
    assert.equal(records[0].context.upstreamStatus, upstreamStatus);
    const text = (await messages(state))[0];
    assert.match(text, /Не удалось загрузить сообщения поддержки/);
    assert.match(text, /Хранилище сообщений поддержки вернуло ошибку или некорректный ответ/);
    assert.match(text, /проверить этап чтения и HTTP-статус хранилища по ID диагностики/);
    assert.ok(text.includes('Этап чтения поддержки: ' + supportStage));
    assert.ok(text.includes('HTTP хранилища поддержки: ' + upstreamStatus));
    assert.doesNotMatch(text, /Точная причина пока не определена|перегрузк/);
    assert.doesNotMatch(JSON.stringify({ logged, records, text }), /TOP_SECRET|raw provider response|clientId=/);
  }
});

test('Telegram exposes sanitized support stages, HTTP statuses and explicit false platform flags', () => {
  const base = event({ origin: 'server', category: 'infrastructure', operation: 'api.support.messages', code: 'support_read_unavailable' });
  const text = buildIncidentMessage({ ...base, context: { supportStage: 'list', upstreamStatus: 503,
    retryable: false, overloaded: true, message: 'TOP_SECRET', url: 'https://private.test' } });
  assert.match(text, /Этап чтения поддержки: list/);
  assert.match(text, /HTTP хранилища поддержки: 503/);
  assert.match(text, /retryable=false · overloaded=true/);
  assert.doesNotMatch(text, /TOP_SECRET|private\.test/);
  const legacy = buildIncidentMessage(base);
  assert.doesNotMatch(legacy, /Этап чтения поддержки:|HTTP хранилища поддержки:|Флаги хранилища:/);
  const injected = buildIncidentMessage({ ...base, context: { supportStage: 'seed TOP_SECRET', upstreamStatus: 600,
    retryable: 'TOP_SECRET', overloaded: {}, errorType: 'TOP_SECRET', frames: ['https://private.test'], userId: 'private-user' } });
  assert.doesNotMatch(injected, /TOP_SECRET|private\.test|private-user|Этап чтения поддержки:|HTTP хранилища поддержки:|Флаги хранилища:/);
});

test('rejected authenticated purchase is reported but unauthorized traffic is quiet', async () => {
  const { env, state } = setup();
  const call = token => worker.fetch(new Request('https://test/api/user/purchase', { method: 'POST', headers: { 'x-install-secret': 'test', authorization: 'Bearer ' + token }, body: JSON.stringify({ store: 'googleplay', country: 'ru', productId: 'fake', purchaseToken: 'TOP_SECRET' }) }), env);
  assert.equal((await call('invalid')).status, 401);
  assert.equal((await messages(state)).length, 0);
  const token = await signSession(env, { user: { id: 'google_real' }, expiresAt: Date.now() + 60000, generation: '' });
  assert.equal((await call(token)).status, 422);
  assert.match((await messages(state))[0], /unknown_product/);
  assert.match((await messages(state))[0], /google_real/);
  assert.doesNotMatch((await messages(state))[0], /TOP_SECRET/);
  const { privateKey } = await generateKeyPair('ES256', { extractable: true });
  const appleEnv = {
    ...env,
    APPLE_IAP_PRIVATE_KEY: await exportPKCS8(privateKey),
    APPLE_IAP_KEY_ID: 'test-key',
    APPLE_IAP_ISSUER_ID: 'test-issuer',
    PURCHASE_CLAIMS: { idFromName: key => key, get: () => ({ fetch: async () => Response.json({ userId: null }) }) },
  };
  const invalidTx = await worker.fetch(new Request('https://test/api/user/purchase', {
    method: 'POST',
    headers: { 'x-install-secret': 'test', authorization: 'Bearer ' + token },
    body: JSON.stringify({ store: 'appstore', country: 'ru', productId: 'u.pdd.pddApp.premium.week', transactionId: 'bad!' }),
  }), appleEnv);
  assert.equal(invalidTx.status, 400);
  assert.match((await messages(state)).at(-1), /invalid_transaction/);
  const signedTx = await new SignJWT({
    bundleId: 'ru.pdd.pddApp',
    productId: 'u.pdd.pddApp.premium.week',
    transactionId: '123',
    originalTransactionId: '100',
    environment: 'Production',
    expiresDate: Date.now() + 86400000,
  }).setProtectedHeader({ alg: 'ES256' }).sign(privateKey);
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async url => {
    assert.equal(String(url), 'https://api.storekit.apple.com/inApps/v1/transactions/123');
    return Response.json({ signedTransactionInfo: signedTx });
  };
  try {
    const legacyOwner = await worker.fetch(new Request('https://test/api/user/purchase', {
      method: 'POST',
      headers: { 'x-install-secret': 'test', authorization: 'Bearer ' + token },
      body: JSON.stringify({ store: 'appstore', country: 'ru', productId: 'u.pdd.pddApp.premium.week', transactionId: '123' }),
    }), appleEnv);
    assert.equal(legacyOwner.status, 409);
  } finally {
    globalThis.fetch = originalFetch;
  }
  assert.match((await messages(state)).at(-1), /legacy_purchase_owner_required/);
});

test('progress failures show real profile identity, plain explanation and technical details last', async () => {
  const { env, state } = setup();
  await env.INSTALLS.put('user:google_real', JSON.stringify({ id: 'google_real', name: 'Анна <Тест>', email: 'anna@example.org', provider: 'google', platform: 'android', appVersion: '2.1.8+47', device: 'Pixel' }));
  await reportIncident(env, event({ category: 'infrastructure', origin: 'server', operation: 'api.user.progress.sync', code: 'operation_failed', status: 500, userId: 'google_real', platform: null, appVersion: null }));
  const message = (await messages(state))[0];
  assert.match(message, /Не удалось синхронизировать прогресс/);
  assert.match(message, /Точная причина пока не определена/);
  assert.match(message, /Анна &lt;Тест&gt;/);
  assert.match(message, /anna@example.org/);
  assert.match(message, /Google/);
  assert.match(message, /Android v2.1.8\+47/);
  assert.ok(message.indexOf('👤') < message.indexOf('api.user.progress.sync'));
});

test('storage outage retains trusted session context and unverified clients cannot invent a name', async () => {
  const { env, state } = setup();
  env.INSTALLS.get = async () => { throw new Error('unavailable'); };
  await reportIncident(env, event({ userId: 'google_real', user: { id: 'google_real', name: 'Анна', email: 'anna@example.org', provider: 'google' } }));
  assert.match((await messages(state))[0], /Анна/);
  assert.match((await messages(state))[0], /anna@example.org/);
  env.INSTALLS = new Storage();
  await handleClientIncident(request({ installId: 'b'.repeat(32), events: [event({ id: 'd'.repeat(32), operation: 'auth.session', code: 'invalid_response', userId: 'google_fake', user: { id: 'google_fake', name: 'FAKE_NAME', email: 'fake@example.org' }, userName: 'FAKE_NAME' })] }), env);
  const message = (await messages(state))[1];
  assert.match(message, /Аккаунт ещё не определён/);
  assert.doesNotMatch(message, /FAKE_NAME|fake@example.org|google_fake/);
});

test('known payment reasons are readable, unknown codes remain honest and message fits Telegram', () => {
  const message = buildIncidentMessage(event({ category: 'purchase', operation: 'api.user.purchase', code: 'purchase_belongs_to_another_account', provider: 'appstore' }));
  assert.match(message, /Эта покупка уже привязана к другому аккаунту/);
  assert.match(message, /App Store/);
  const signIn = buildIncidentMessage(event({ operation: 'auth.provider', code: 'sign_in_failed:10', store: 'rustore' }));
  assert.match(signIn, /<code>sign_in_failed:10<\/code>/);
  assert.match(signIn, /Сервис входа сообщил об ошибке/);
  assert.match(signIn, /RuStore/);
  assert.doesNotMatch(buildIncidentMessage(event({ store: null })), /RuStore/);
  assert.match(buildIncidentMessage(event({ operation: 'constructor', code: '__proto__', provider: '__proto__', platform: 'constructor' })), /Точная причина пока не определена/);
  assert.match(incidentCopy(event({ operation: 'new.unknown', code: 'sdk_error' })).reason, /Точная причина пока не определена/);
  const longest = buildIncidentMessage(event({ category: 'infrastructure', origin: 'server', operation: 'api.user.progress.sync', code: 'storage_rate_limited', userId: '&'.repeat(200), userName: '&'.repeat(120), userEmail: '&'.repeat(160), device: '&'.repeat(100), installation: 'a'.repeat(16), diagnosticId: 'a'.repeat(36), status: 500 }), 1000000, 1000000);
  assert.ok(longest.length < 4096);
  assert.equal(errorCode(new Error('KV PUT failed: 429 Too Many Requests')), 'storage_rate_limited');
});
