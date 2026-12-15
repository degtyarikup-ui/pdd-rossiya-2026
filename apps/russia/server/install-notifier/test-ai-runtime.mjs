// First run wrangler deploy --dry-run --outdir <output>. Supply AI_WORKER_BUNDLE
// and NODE_PATH pointing to Wrangler's node_modules, with Miniflare 5 installed.
import { createRequire } from 'node:module';
import { randomBytes, randomUUID } from 'node:crypto';
import { resolve } from 'node:path';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import test from 'node:test';

test('workerd checks both APIs, AES-GCM, SQLite and routing through the deployed module', {
  skip: !process.env.AI_WORKER_BUNDLE,
}, async t => {
  const { Miniflare, convertV4MiniflareOptions } = createRequire(import.meta.url)('miniflare');
  const key = 'sk-' + randomUUID();
  const text = JSON.stringify({ scope: 'pdd', reply: 'Ответ' });
  const calls = [];
  const mf = new Miniflare(convertV4MiniflareOptions({
    modules: [{ type: 'ESModule', path: resolve('worker-test.js'), contents: readFileSync(process.env.AI_WORKER_BUNDLE, 'utf8') }],
    compatibilityDate: '2024-11-01',
    kvNamespaces: ['INSTALLS'],
    durableObjects: {
      AI_QUOTAS: { className: 'AiQuotaState', useSQLite: true },
      SECURITY: { className: 'SecurityState', useSQLite: true },
      STATS: { className: 'StatsBuffer', useSQLite: true },
    },
    bindings: {
      GEMINI_API_KEY: randomUUID(), AI_KEY_ENCRYPTION_KEY: randomBytes(32).toString('hex'),
      ADMIN_PASSWORD: randomUUID(), SHARED_SECRET: randomUUID(),
    },
    outboundService: async req => {
      calls.push(req.url);
      if (req.url === 'https://api.openai.com/v1/responses' && req.headers.get('authorization') === 'Bearer ' + key) {
        return Response.json({ status: 'completed', output: [
          { type: 'message', role: 'assistant', content: [{ type: 'output_text', text }] },
        ] });
      }
      if (req.url.startsWith('https://generativelanguage.googleapis.com/') && req.headers.has('x-goog-api-key')) {
        return Response.json({ candidates: [{ content: { parts: [{ text }] } }] });
      }
      return new Response(null, { status: 400 });
    },
  }));
  t.after(() => mf.dispose());
  const env = await mf.getBindings();
  await env.INSTALLS.put('ai_config_model', 'gemini-3.5-flash-lite');
  const api = async (suffix, body, app = false) => {
    const response = await mf.dispatchFetch('https://local.invalid/api/' + (app ? '' : 'admin/') + 'ai/' + suffix, {
      method: body ? 'POST' : 'GET',
      headers: { 'content-type': 'application/json',
        ...(app ? { 'x-install-secret': env.SHARED_SECRET } : { authorization: 'Bearer ' + env.ADMIN_PASSWORD }) },
      body: body ? JSON.stringify(body) : undefined,
    });
    const raw = await response.text();
    assert.equal(raw.includes(key), false);
    assert.equal(response.status, 200, suffix);
    return JSON.parse(raw);
  };
  const model = 'gpt-6-luna';
  const chat = () => api('chat', { questionText: 'ПДД', installationId: '1'.repeat(32) }, true);
  assert.equal((await chat()).model, 'gemini-3.5-flash-lite');
  await api('keys', { provider: 'openai', action: 'save', model, key, revision: 0 });
  assert.equal((await api('stats')).stats.keys.openai.custom, true);
  await api('config', { model, revision: 1 });
  const d = await chat();
  assert.equal(d.model, model);
  assert.equal(d.generated, true);
  assert.equal(d.scopeBlocked, false);
  assert.equal(calls.length, 4);
});
