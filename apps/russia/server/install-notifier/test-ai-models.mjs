import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import worker, { flushBufferedStats } from './worker.js';
import { AI_DEFAULT_MODEL, AI_MODELS, isSupportedAiModel, getActiveAiModel,
  aiModelPricing, aiModelName, aiGenerationConfig, aiReply, aiUsage } from './ai_models.js';
import { AI_PROVIDER_TIMEOUT_MS } from './ai_request.js';
import { fixture, identity, session, MemoryStorage } from './fixture-account.mjs';
import { StatsBuffer } from './stats_buffer.js';

class MemoryKV {
  data = new Map();
  async get(key) { return this.data.get(key) ?? null; }
  async put(key, value) { this.data.set(key, String(value)); }
  async list() { return { keys: [], list_complete: true }; }
}
function environment() {
  return { INSTALLS: new MemoryKV(), ADMIN_PASSWORD: randomUUID(), GEMINI_API_KEY: randomUUID(),
    SHARED_SECRET: randomUUID(), __AI_TEST_QUOTA: true, __DURABLE_EFFECTS: [] };
}
function admin(env, suffix, body, authenticated = true) {
  return worker.fetch(new Request('https://test.invalid/api/admin/ai/' + suffix, {
    method: body === undefined ? 'GET' : 'POST',
    headers: { 'content-type': 'application/json', ...(authenticated ? { authorization: 'Bearer ' + env.ADMIN_PASSWORD } : {}) },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  }), env);
}
const success = () => ({ candidates: [{ content: { parts: [
  { thought: true, text: 'Private thought summary' },
  { text: '{"scope":"pdd","reply":"First paragraph.\\n' }, { text: 'Second paragraph."}' },
] } }], usageMetadata: { promptTokenCount: 800, candidatesTokenCount: 80, thoughtsTokenCount: 120 } });

test('retired settings migrate to the latest default while the legacy setting still supports current models', async () => {
  const env = environment();
  assert.equal(AI_DEFAULT_MODEL, 'gemini-4-hydrogen');
  assert.equal(await getActiveAiModel({}), AI_DEFAULT_MODEL);
  for (const model of ['gemini-1.5-flash', 'gemini-2.5-flash', 'gemini-2.5-pro', 'gemini-3.7-flash', 'unknown', '__proto__', 'constructor']) {
    await env.INSTALLS.put('ai_config_model', model);
    assert.equal(await getActiveAiModel(env), AI_DEFAULT_MODEL, model);
    assert.equal(isSupportedAiModel(model), false, model);
  }
  env.INSTALLS.data.delete('ai_config_model');
  await env.INSTALLS.put('AI_MODEL', 'gemini-3.5-flash-lite');
  assert.equal(await getActiveAiModel(env), 'gemini-3.5-flash-lite');
  await env.INSTALLS.put('ai_config_model', AI_DEFAULT_MODEL);
  assert.equal(await getActiveAiModel(env), AI_DEFAULT_MODEL);
  for (const model of ['gemini-3.8-flash', 'gemini-3.6-flash', 'gemini-3.5-flash-lite', 'gemini-4-hydrogen', 'gemini-4-carbon', 'gemini-4-neon']) {
    assert.equal(AI_MODELS[model].provider, 'gemini');
  }
});

test('admin requires auth and accepts a supported model only after a successful probe', async t => {
  const { env } = fixture();
  env.GEMINI_API_KEY = randomUUID();
  env.OPENAI_API_KEY = randomUUID();
  t.mock.method(globalThis, 'fetch', async url => String(url).includes('api.openai.com')
    ? Response.json({ status: 'completed', output: [{ type: 'message', role: 'assistant', content: [
      { type: 'output_text', text: '{"scope":"pdd","reply":"OK"}' }] }] })
    : Response.json(success()));
  await env.INSTALLS.put('ai_config_model', 'gemini-2.5-pro');
  const statsResponse = await admin(env, 'stats');
  assert.equal(statsResponse.status, 200);
  const { stats } = await statsResponse.json();
  assert.equal(stats.activeModel, AI_DEFAULT_MODEL);
  assert.deepEqual(stats.availableModels.map(model => model.id).sort(), Object.keys(AI_MODELS).sort());
  for (const suffix of ['config', 'test']) assert.equal((await admin(env, suffix, { model: AI_DEFAULT_MODEL }, false)).status, 401);
  assert.equal((await admin(env, 'stats', undefined, false)).status, 401);
  for (const model of ['gemini-1.5-flash', 'gemini-2.5-flash', 'gemini-2.5-pro', 'gemini-3.7-flash', '__proto__', 'constructor', 'toString', '']) {
    assert.equal((await admin(env, 'config', { model })).status, 400, model);
    assert.equal(await env.INSTALLS.get('ai_config_model'), 'gemini-2.5-pro');
  }
  let revision = stats.revision;
  for (const model of Object.keys(AI_MODELS)) {
    const response = await admin(env, 'config', { model, revision });
    assert.equal(response.status, 200);
    const after = (await (await admin(env, 'stats')).json()).stats;
    assert.equal(after.activeModel, model);
    assert.equal(after.revision, ++revision);
  }
});

test('Hydrogen pricing is flat and buffered requests keep their request-time prices', async () => {
  const before = Date.parse('2026-12-31T23:59:59.999Z');
  const after = before + 1;
  const hydrogen = aiModelPricing('gemini-4-hydrogen', before);
  assert.equal(hydrogen.inputPerM, 1.5);
  assert.equal(hydrogen.outputPerM, 7.5);
  const first = aiModelPricing('gemini-3.8-flash', before);
  const second = aiModelPricing('gemini-3.8-flash', after);
  assert.equal(first.inputPerM, 0.75);
  assert.equal(first.outputPerM, 3.75);
  assert.equal(second.inputPerM, 1.5);
  assert.equal(second.outputPerM, 7.5);
  assert.deepEqual(aiModelPricing('gemini-3.6-flash', before), first);
  assert.deepEqual(aiModelPricing('gemini-3.6-flash', after), second);
  const lite = aiModelPricing('gemini-3.5-flash-lite', after);
  assert.equal(lite.inputPerM, 0.3);
  assert.equal(lite.outputPerM, 2.5);
  const env = environment();
  await env.INSTALLS.put('ai_stats_cost_usd', '0');
  await flushBufferedStats(env, [
    { kind: 'ai', model: 'gemini-4-hydrogen', ts: before, promptTokens: 1_000_000, candidateTokens: 1_000_000, userType: 'account', userId: 'google_1', userName: 'User One' },
    { kind: 'ai', model: 'gemini-3.8-flash', ts: before, promptTokens: 1_000_000, candidateTokens: 1_000_000 },
    { kind: 'ai', model: 'gemini-3.5-flash-lite', ts: after, promptTokens: 1_000_000, candidateTokens: 1_000_000 },
  ]);
  assert.equal(Number(await env.INSTALLS.get('ai_stats_cost_usd')), 16.3);
  assert.equal(Number(await env.INSTALLS.get('ai_stats_total_req')), 3);
  await flushBufferedStats(env, [{ kind: 'ai', model: 'gemini-3.6-flash', ts: Date.parse('2026-12-01T00:00:00Z'), promptTokens: 1_000_000, candidateTokens: 1_000_000 }]);
  assert.equal(Number(await env.INSTALLS.get('ai_stats_cost_usd')), 16.8, 'already queued legacy events retain their historical rates');
  assert.equal(aiModelName('gemini-4-hydrogen'), 'Gemini 4 Hydrogen');
  assert.equal(aiModelName('gemini-3.8-flash'), 'Gemini 3.8 Flash');
});

test('new models use low thinking without deprecated temperature and bill thoughts as output', () => {
  for (const model of Object.keys(AI_MODELS)) {
    if (AI_MODELS[model].provider !== 'gemini') continue;
    const config = aiGenerationConfig(model, 2048);
    assert.equal(config.maxOutputTokens, 2048);
    assert.equal(config.thinkingConfig.thinkingLevel, 'low');
    assert.equal('temperature' in config, false);
  }
  assert.deepEqual(JSON.parse(aiReply(success())), { scope: 'pdd', reply: 'First paragraph.\nSecond paragraph.' });
  assert.equal(aiReply({ candidates: [{ content: { parts: [{ text: 'Thinking only', thought: true }] } }] }), '');
  assert.equal(aiReply({ candidates: [] }), '');
  const usage = aiUsage(success());
  assert.equal(usage.promptTokens, 800);
  assert.equal(usage.candidateTokens, 200);
  const zero = aiUsage({ usageMetadata: { promptTokenCount: 0, candidatesTokenCount: 0, thoughtsTokenCount: 0 } });
  assert.equal(zero.promptTokens, 0);
  assert.equal(zero.candidateTokens, 0);
});

test('admin can test a selected model without changing the globally saved model', async () => {
  const env = environment();
  await env.INSTALLS.put('ai_config_model', AI_DEFAULT_MODEL);
  const original = globalThis.fetch; const calls = [];
  globalThis.fetch = async (url, options) => { calls.push({ url: String(url), options }); return Response.json(success()); };
  try {
    const response = await admin(env, 'test', { model: 'gemini-3.5-flash-lite', prompt: 'Explain a traffic sign.' });
    assert.equal(response.status, 200);
    const body = await response.json();
    assert.equal(body.ok, true);
    assert.equal(body.model, 'gemini-3.5-flash-lite');
    assert.equal(body.reply, 'First paragraph.\nSecond paragraph.');
    assert.equal(await env.INSTALLS.get('ai_config_model'), AI_DEFAULT_MODEL);
    assert.equal(calls.length, 1);
    assert.match(calls[0].url, /\/models\/gemini-3\.5-flash-lite:generateContent/);
    assert.ok(calls[0].options.signal instanceof AbortSignal);
    const config = JSON.parse(calls[0].options.body).generationConfig;
    assert.equal(config.thinkingConfig.thinkingLevel, 'low');
    assert.equal('temperature' in config, false);
    const effect = env.__DURABLE_EFFECTS.find(effect => effect.kind === 'stats').item;
    assert.equal(effect.model, 'gemini-3.5-flash-lite');
    assert.equal(effect.promptTokens, 800);
    assert.equal(effect.candidateTokens, 200);
    for (const model of ['gemini-2.5-flash', '__proto__', 'constructor']) {
      assert.equal((await admin(env, 'test', { model, prompt: 'Fixture' })).status, 400);
    }
    assert.equal(calls.length, 1);
  } finally { globalThis.fetch = original; }
});

test('the admin test records a safe provider cause without forwarding upstream data', async () => {
  const original = globalThis.fetch;
  try {
    for (const [reason, response] of [
      ['ai_billing', () => Response.json({ error: { message: 'There are issues with your billing account, please resolve / pay your outstanding balance for project: PRIVATE_PROJECT' } }, { status: 403 })],
      ['ai_billing', () => Response.json({ error: { details: [{ reason: 'BILLING_DISABLED' }] } }, { status: 403 })],
      ['ai_access_denied', () => Response.json({ error: { message: 'Forbidden PRIVATE_PROJECT' } }, { status: 403 })],
      ['ai_quota', () => Response.json({ error: { message: 'Provider error' } }, { status: 429 })],
      ['ai_upstream_unavailable', () => new Response('PRIVATE_PROJECT', { status: 502 })],
      ['ai_timeout', () => { throw new DOMException('PRIVATE_PROJECT', 'TimeoutError'); }],
      ['ai_invalid_reply', () => new Response('PRIVATE_PROJECT')],
      ['ai_invalid_reply', () => Response.json({ candidates: [] })],
      ['ai_invalid_reply', () => Response.json({ candidates: [{ content: { parts: [{ thought: true, text: 'Thought' }] } }] })],
    ]) {
      const env = environment();
      let incident;
      Object.assign(env, { BOT_TOKEN: 'test', CHAT_ID: 'test', TELEGRAM: {
        idFromName: name => name, get: () => ({ fetch: async (_url, options) => {
          incident = JSON.parse(options.body).incident;
          return Response.json({ ok: true });
        } }),
      } });
      globalThis.fetch = async () => response();
      const result = await admin(env, 'test', { model: AI_DEFAULT_MODEL, prompt: 'Fixture' });
      assert.equal(result.status, 503);
      const data = await result.json();
      assert.equal(data.ok, false);
      assert.equal(data.error, 'ai_unavailable');
      assert.equal(data.reason, reason);
      assert.equal(incident?.code, reason);
      assert.doesNotMatch(JSON.stringify([data, incident]), /PRIVATE_PROJECT/);
    }
  } finally { globalThis.fetch = original; }
});

test('app explanations use the migrated default, concatenate public answer parts and record thinking tokens', async () => {
  const env = environment();
  await env.INSTALLS.put('ai_config_model', 'gemini-2.5-pro');
  const originalFetch = globalThis.fetch, originalTimeout = AbortSignal.timeout;
  const calls = [], deadlines = [];
  globalThis.fetch = async (url, options) => { calls.push({ url: String(url), options }); return Response.json(success()); };
  AbortSignal.timeout = ms => { deadlines.push(ms); return originalTimeout(ms); };
  try {
    const result = await worker.fetch(new Request('https://test.invalid/api/ai/chat', {
      method: 'POST', headers: { 'content-type': 'application/json', 'x-install-secret': env.SHARED_SECRET },
      body: JSON.stringify({ installationId: 'a'.repeat(32), questionText: 'Fixture question?',
        answers: ['Fixture answer'], correctAnswerIndex: 0, officialExplanation: 'Official explanation.' }),
    }), env);
    assert.equal(result.status, 200);
    const data = await result.json();
    assert.equal(data.model, AI_DEFAULT_MODEL);
    assert.equal(data.reply, 'First paragraph.\nSecond paragraph.');
    assert.equal(data.generated, true);
    assert.equal(calls.length, 1);
    assert.match(calls[0].url, /\/models\/gemini-4-hydrogen:generateContent/);
    assert.deepEqual(deadlines, [AI_PROVIDER_TIMEOUT_MS]);
    const config = JSON.parse(calls[0].options.body).generationConfig;
    assert.equal(config.thinkingConfig.thinkingLevel, 'low');
    assert.equal('temperature' in config, false);
    const statItem = env.__DURABLE_EFFECTS.find(effect => effect.kind === 'stats').item;
    assert.equal(statItem.candidateTokens, 200);
    assert.equal(statItem.userType, 'guest');
    assert.equal(statItem.requestKind, 'explain');
  } finally { globalThis.fetch = originalFetch; AbortSignal.timeout = originalTimeout; }
});

test('empty generated answers preserve the official explanation fallback for app users', async () => {
  const env = environment(), original = globalThis.fetch;
  globalThis.fetch = async () => Response.json({ candidates: [{ content: { parts: [{ thought: true, text: 'Thought only' }] } }] });
  try {
    const result = await worker.fetch(new Request('https://test.invalid/api/ai/chat', {
      method: 'POST', headers: { 'content-type': 'application/json', 'x-install-secret': env.SHARED_SECRET },
      body: JSON.stringify({ installationId: 'b'.repeat(32), questionText: 'Fixture?', answers: ['Answer'],
        correctAnswerIndex: 0, officialExplanation: 'Official fallback.' }),
    }), env);
    assert.equal(result.status, 200);
    const data = await result.json();
    assert.equal(data.reply, 'Official fallback.');
    assert.equal(data.generated, false);
    assert.equal(data.aiUnavailable, true);
  } finally { globalThis.fetch = original; }
});

test('assembled admin has only current model options, expense logs section without legacy access toggle, and valid JavaScript', async () => {
  const response = await worker.fetch(new Request('https://test.invalid/admin'), environment());
  assert.equal(response.status, 200);
  const html = await response.text();
  assert.match(html, /id="ai-model-select"/);
  assert.match(html, /id="ai-provider-select"/);
  assert.match(html, /type="password"[^>]*id="ai-key-input"[^>]*autocomplete="off"/);
  const filter = html.match(/<select\b[^>]*\bid="ai-logs-model"[^>]*>([\s\S]*?)<\/select>/)?.[1];
  const models = [...filter.matchAll(/<option\b[^>]*\bvalue="([^"]+)"/g)].map(match => match[1]);
  assert.deepEqual(models.sort(), ['all', ...Object.keys(AI_MODELS)].sort());
  assert.match(html, /id="ai-logs-body"/);
  assert.doesNotMatch(html, /Доступ старых версий|ai-legacy-toggle/);
  const scripts = [...html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/g)].map(match => match[1]);
  assert.ok(scripts.length > 0);
  for (const script of scripts) assert.doesNotThrow(() => new Function(script));
  const client = scripts.join('\n');
  assert.match(client, /aiPost\('test'/);
  assert.match(client, /\/api\/admin\/ai\/logs/);
  assert.match(client, /aiPickProvider/);
  assert.doesNotMatch(client, /Доступ старых версий|ai-legacy-toggle/);
});

test('AI expense logs record user, tokens, cost, and model, and require admin auth to read', async () => {
  const { env } = fixture();
  env.GEMINI_API_KEY = randomUUID();
  await env.INSTALLS.put('user:google_123', JSON.stringify({ ...identity('google_123'), entitlements: { admin_grant: { expiresAt: null } } }));
  const token = await session(env, 'google_123');
  const original = globalThis.fetch;
  globalThis.fetch = async () => Response.json(success());
  try {
    const res = await worker.fetch(new Request('https://test.invalid/api/ai/chat', {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-install-secret': env.SHARED_SECRET, authorization: 'Bearer ' + token },
      body: JSON.stringify({ questionText: 'Fixture question?', answers: ['A'], correctAnswerIndex: 0, userMessage: 'Why?' }),
    }), env);
    assert.equal(res.status, 200);
  } finally {
    globalThis.fetch = original;
  }

  assert.equal((await admin(env, 'logs', undefined, false)).status, 401);
  assert.equal((await admin(env, 'logs/flush', {}, false)).status, 401);
  assert.equal((await admin(env, 'logs/flush', {})).status, 200);
  const logsResp = await admin(env, 'logs');
  assert.equal(logsResp.status, 200);
  const { ok, logs } = await logsResp.json();
  assert.equal(ok, true);
  assert.equal(logs.length, 1);
  assert.equal(logs[0].userId, 'google_123');
  assert.equal(logs[0].userName, 'Fixture user');
  assert.equal(logs[0].userEmail, 'fixture@example.invalid');
  assert.equal(logs[0].isPremium, true);
  assert.equal(logs[0].requestKind, 'chat');
  assert.equal(logs[0].model, 'gemini-4-hydrogen');
  assert.equal(logs[0].modelName, 'Gemini 4 Hydrogen');
  assert.equal(logs[0].promptTokens, 800);
  assert.equal(logs[0].candidateTokens, 200);
  assert.equal(logs[0].totalTokens, 1000);
  // 800 * $1.50/1M + 200 * $7.50/1M = 0.0012 + 0.0015 = 0.0027
  assert.equal(logs[0].costUsd, 0.0027);
});

test('queued AI test requests in StatsBuffer show up immediately in stats and logs without duplicating after flush', async () => {
  const { env } = fixture();
  env.GEMINI_API_KEY = randomUUID();
  await env.INSTALLS.put('ai_stats_cost_usd', '0');
  const statsStorage = new MemoryStorage();
  const statsBuffer = new StatsBuffer({ storage: statsStorage }, env);
  env.STATS = { idFromName: id => id, get: () => ({ fetch: (url, opts) => statsBuffer.fetch(new Request(url, opts)) }) };

  const original = globalThis.fetch;
  globalThis.fetch = async () => Response.json(success());
  try {
    const testResp = await admin(env, 'test', { model: 'gemini-4-hydrogen', prompt: 'Разрешен ли разворот?' });
    assert.equal(testResp.status, 200);
  } finally {
    globalThis.fetch = original;
  }

  // Before StatsBuffer flushes to KV: both stats and logs include the pending item.
  assert.equal(await env.INSTALLS.get('ai_stats_logs'), null);
  const statsBefore = (await (await admin(env, 'stats')).json()).stats;
  assert.equal(statsBefore.totalRequests, 1);
  assert.equal(statsBefore.todayRequests, 1);
  assert.equal(statsBefore.totalTokens, 1000);
  assert.equal(statsBefore.costUsd, 0.0027);
  const logsBefore = (await (await admin(env, 'logs')).json()).logs;
  assert.equal(logsBefore.length, 1);
  assert.equal(logsBefore[0].userType, 'admin');
  assert.equal(logsBefore[0].requestKind, 'admin_test');
  assert.equal(logsBefore[0].modelName, 'Gemini 4 Hydrogen');

  // After flushing to KV: totals and logs remain exact with no double-counting.
  assert.equal((await admin(env, 'logs/flush', {})).status, 200);
  assert.ok(await env.INSTALLS.get('ai_stats_logs'));
  const statsAfter = (await (await admin(env, 'stats')).json()).stats;
  assert.equal(statsAfter.totalRequests, 1);
  assert.equal(statsAfter.totalTokens, 1000);
  assert.equal(statsAfter.costUsd, 0.0027);
  const logsAfter = (await (await admin(env, 'logs')).json()).logs;
  assert.equal(logsAfter.length, 1);
});
