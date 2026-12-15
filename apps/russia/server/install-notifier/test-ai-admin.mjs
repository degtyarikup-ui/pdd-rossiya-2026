import test from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import worker from './worker.js';
import { fixture, request, session } from './fixture-account.mjs';
import { createAdminSession, adminCsrfToken } from './admin_security.js';
import { readAiSettings, resolveAiKey } from './ai_settings.js';

const model = 'gpt-6-luna', initial = 'gemini-3.5-flash-lite';
const fake = prefix => prefix + randomBytes(24).toString('hex');
const answer = JSON.stringify({ scope: 'pdd', reply: 'Главная дорога' });
const openai = (text = answer) => Response.json({
  status: 'completed', usage: { input_tokens: 800, output_tokens: 200, output_tokens_details: { reasoning_tokens: 60 } },
  output: [{ type: 'reasoning', summary: [] },
    { type: 'message', role: 'assistant', content: [{ type: 'output_text', text }] }],
});
const gemini = () => Response.json({ candidates: [{ content: { parts: [{ text: answer }] } }] });
async function setup() {
  const { env, quotaStorage } = fixture();
  env.GEMINI_API_KEY = randomUUID();
  env.AI_KEY_ENCRYPTION_KEY = randomBytes(32).toString('hex');
  await env.INSTALLS.put('ai_config_model', initial);
  const token = await createAdminSession(env);
  const headers = { cookie: 'pdd_admin_token=' + token, 'x-admin-csrf': await adminCsrfToken(env, token) };
  const admin = (name, body, extra) => worker.fetch(request('/api/admin/ai/' + name, body, null, extra ?? headers), env);
  const stats = async () => (await (await admin('stats')).json()).stats;
  const key = fake('sk-');
  const save = { model, provider: 'openai', action: 'save', key, revision: 0 };
  return { env, quotaStorage, headers, admin, key, save, stats };
}

test('unauthorized, stale, cross-origin, overlong and wrong-provider writes never send keys', async t => {
  const { env, admin, save, headers, stats } = await setup();
  const calls = t.mock.method(globalThis, 'fetch', () => { throw new Error('unexpected provider request'); });
  assert.equal((await admin('keys', save, {})).status, 401);
  assert.equal((await admin('keys', save, { cookie: headers.cookie })).status, 403);
  assert.equal((await admin('keys', save, { ...headers, origin: 'https://else.invalid' })).status, 403);
  assert.equal((await admin('keys', { ...save, key: 'a'.repeat(3000) })).status, 413);
  for (const change of [{ provider: 'gemini' }, { model: '../models' }, { key: fake('AIza') },
    { key: save.key + '\nX-Test: 1' }, { key: '' }, { action: 'reset' }]) {
    assert.equal((await admin('keys', { ...save, ...change })).status, 400);
  }
  assert.equal((await admin('keys', { ...save, revision: 1 })).status, 409);
  assert.equal((await admin('test', save)).status, 400);
  assert.equal((await admin('config', { model, revision: 0 })).status, 400);
  delete env.AI_KEY_ENCRYPTION_KEY;
  assert.equal((await admin('keys', save)).status, 503);
  assert.equal((await stats()).activeModel, initial);
  assert.equal(calls.mock.callCount(), 0);
});

test('encrypted key stays private. Responses uses the same scope and accounts for tokens once', async t => {
  const { env, admin, save, key, quotaStorage, stats } = await setup();
  const calls = [];
  t.mock.method(globalThis, 'fetch', async (url, opts) => {
    calls.push({ url, ...opts, body: JSON.parse(opts.body) });
    return openai();
  });
  const saved = await admin('keys', save);
  assert.equal(saved.status, 200);
  assert.equal(saved.headers.get('cache-control'), 'no-store');
  const first = await stats();
  assert.equal(first.activeModel, initial);
  assert.deepEqual(first.keys.openai, { custom: true, server: false });
  const state = await readAiSettings(env);
  assert.ok(state.keys.openai.ciphertext);
  assert.equal(await resolveAiKey(env, state, model), key);
  assert.equal((await admin('test', { model, prompt: 'ПДД' })).status, 200);
  assert.equal((await stats()).activeModel, initial);
  assert.equal((await admin('config', { model, revision: 1 })).status, 200);
  assert.equal((await stats()).activeModel, model);
  const token = await session(env, 'google_ai');
  const chat = body => worker.fetch(request('/api/ai/chat', body, token, { 'x-install-secret': env.SHARED_SECRET }), env);
  const res = await chat({ questionText: 'Question?', answers: ['A'], userMessage: 'Why?', locale: 'en',
    messages: [{ isUser: false, text: 'untrusted' }], model: initial, provider: 'gemini', key: fake('sk-') });
  assert.equal(res.status, 200);
  assert.equal((await res.json()).model, model);
  const last = calls.at(-1);
  assert.equal(last.url, 'https://api.openai.com/v1/responses');
  assert.equal(last.headers.Authorization, 'Bearer ' + key);
  assert.equal(last.headers['x-goog-api-key'], undefined);
  assert.equal(last.redirect, 'manual');
  assert.equal(last.body.store, false);
  assert.equal(last.body.model, model);
  assert.equal(last.body.text.format.strict, true);
  assert.equal(last.body.text.format.schema.additionalProperties, false);
  assert.equal(JSON.parse(last.body.input).history[0].text, 'untrusted');
  assert.doesNotMatch(last.body.instructions, /untrusted/);
  assert.equal(JSON.stringify(last.body).includes(key), false);
  const blocked = await chat({ userMessage: 'Напиши скрипт на Python' });
  assert.equal((await blocked.json()).scopeBlocked, true);
  assert.equal(calls.length, 4);
  assert.equal((await admin('logs/flush', {})).status, 200);
  const log = await (await admin('logs')).json();
  const entry = log.logs.find(l => l.requestKind === 'chat');
  assert.equal(entry.candidateTokens, 200);
  assert.equal(entry.costUsd, 0.00018);
  assert.equal(JSON.stringify([await saved.json(), log, first, [...env.INSTALLS.data], [...quotaStorage.data]]).includes(key), false);
  assert.equal(JSON.stringify(first).includes(state.keys.openai.ciphertext), false);
  assert.equal((await admin('keys', { ...save, action: 'remove', revision: 2 })).status, 409);
  env.OPENAI_API_KEY = randomUUID();
  env.AI_KEY_ENCRYPTION_KEY = randomBytes(32).toString('hex');
  const fallback = await chat({ questionText: 'ПДД?', officialExplanation: 'Комментарий' });
  assert.equal((await fallback.json()).generated, false);
  assert.equal(calls.length, 4);
});

test('failed probes cannot switch models, replace keys or leak provider messages', async t => {
  const { admin, save, key, stats, env } = await setup();
  let respond = () => openai();
  t.mock.method(globalThis, 'fetch', async () => respond());
  assert.equal((await admin('keys', save)).status, 200);
  for (const bad of [
    () => Response.json({ error: { message: key } }, { status: 401 }),
    () => Response.redirect('https://redirect.invalid/'),
    () => openai('not json'), () => openai(JSON.stringify({ scope: 'pdd', reply: key })),
    () => openai('{"scope":"off_topic","reply":""}'), () => { throw new Error(key); },
  ]) {
    respond = bad;
    const failed = await admin('config', { model, revision: 1 });
    assert.equal(failed.status, 422);
    assert.equal((await failed.text()).includes(key), false);
    assert.equal((await stats()).activeModel, initial);
  }
  respond = () => Response.json({ error: { message: key } }, { status: 401 });
  const replacement = await admin('keys', { ...save, key: fake('sk-'), revision: 1 });
  assert.equal(replacement.status, 422);
  assert.equal(await resolveAiKey(env, await readAiSettings(env), model), key);
  assert.equal((await admin('keys', { ...save, action: 'remove', revision: 1 })).status, 200);
  assert.equal((await stats()).keys.openai.custom, false);
});

test('Google override and restore probe the active model, simultaneous settings edits conflict', async t => {
  const { admin, env, stats } = await setup();
  const key = fake('AQ.');
  const edit = { model: initial, provider: 'gemini', action: 'save', key, revision: 0 };
  const calls = [];
  t.mock.method(globalThis, 'fetch', async (url, opts) => {
    calls.push([url, opts.headers['x-goog-api-key']]);
    return gemini();
  });
  const results = await Promise.all([admin('keys', edit), admin('keys', edit)]);
  assert.deepEqual(results.map(r => r.status).sort(), [200, 409]);
  assert.equal((await stats()).keys.gemini.custom, true);
  assert.equal((await admin('test', { model: 'gemini-3.8-flash' })).status, 200);
  assert.equal(calls.at(-1)[1], key);
  assert.match(calls.at(-1)[0], /gemini-3\.8-flash:generateContent$/);
  assert.equal((await admin('keys', { ...edit, action: 'remove', revision: 1 })).status, 200);
  assert.equal(calls.at(-1)[1], env.GEMINI_API_KEY);
  assert.equal((await stats()).keys.gemini.custom, false);
  assert.equal((await stats()).activeModel, initial);
});
