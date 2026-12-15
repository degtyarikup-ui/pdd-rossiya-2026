// NODE_PATH=<playwright modules> npm run test:ai:ui
// All HTTPS requests are intercepted. No calls to live providers or accounts.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { readFile } from 'node:fs/promises';
import { randomBytes, randomUUID } from 'node:crypto';
import worker from './worker.js';
import { fixture } from './fixture-account.mjs';
import { createAdminSession } from './admin_security.js';

test('both providers in the assembled panel, key lifecycle, effective model and compact layout', async t => {
  const { env } = fixture();
  env.AI_KEY_ENCRYPTION_KEY = randomBytes(32).toString('hex');
  env.GEMINI_API_KEY = randomUUID();
  await env.INSTALLS.put('ai_config_model', 'gemini-3.5-flash-lite');
  const token = await createAdminSession(env);
  const { chromium } = createRequire(import.meta.url)('playwright');
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  t.after(() => browser.close());
  const page = await browser.newPage({ viewport: { width: 1440, height: 1060 } });
  page.setDefaultTimeout(4500);
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  const origin = 'https://pdd.invalid', synthetic = 'sk-' + randomUUID();
  await page.context().addCookies([{ name: 'pdd_admin_token', value: token, url: origin, httpOnly: true, secure: true }]);
  const text = '{"scope":"pdd","reply":"Тестовый ответ"}';
  t.mock.method(globalThis, 'fetch', async url => {
    if (url === 'https://api.openai.com/v1/responses') return Response.json({
      status: 'completed', output: [{ type: 'message', role: 'assistant', content: [{ type: 'output_text', text }] }],
    });
    if (String(url).startsWith('https://generativelanguage.googleapis.com/')) {
      return Response.json({ candidates: [{ content: { parts: [{ text }] } }] });
    }
    return new Response(null, { status: 404 });
  });
  await page.route('**/*', async route => {
    const req = route.request(), url = new URL(req.url());
    if (url.hostname === 'pdd-drive.ru' && ['/assets/icon-192.png', '/assets/favicon.png'].includes(url.pathname)) {
      return route.fulfill({ contentType: 'image/png', body: await readFile(new URL('../../web_landing/ru' + url.pathname, import.meta.url)) });
    }
    if (url.origin !== origin) return route.abort();
    if (url.pathname !== '/admin' && !/^\/api\/admin\/(ai\/|session)/.test(url.pathname)) return route.fulfill({ json: { ok: true } });
    const result = await worker.fetch(new Request(url, {
      method: req.method(), headers: await req.allHeaders(), body: req.postData() || undefined,
    }), env);
    const body = await result.text();
    assert.equal(body.includes(synthetic), false);
    await route.fulfill({ status: result.status, headers: Object.fromEntries(result.headers), body });
  });
  await page.goto(origin + '/admin#ai');
  const ui = id => page.locator('#ai-' + id);
  const wait = (id, value) => ui(id).filter({ hasText: value }).waitFor({ state: 'visible' });
  await wait('m-model', 'Gemini 3.5 Flash-Lite');
  assert.equal(await ui('model-select').locator('option').count(), 6);
  await ui('model-select').selectOption('gemini-3.8-flash');
  await ui('test-send-btn').click();
  await wait('test-result-box', 'Тестовый ответ');
  await ui('provider-select').selectOption('openai');
  assert.equal(await ui('model-select').locator('option').count(), 5);
  assert.equal(await ui('test-send-btn').isDisabled(), true);
  await ui('key-input').fill(synthetic);
  await ui('provider-select').selectOption('gemini');
  assert.equal(await ui('key-input').inputValue(), '');
  await ui('provider-select').selectOption('openai');
  await ui('key-input').fill(synthetic);
  await ui('key-save').click();
  await wait('key-status', 'проверен и сохранён');
  assert.equal(await ui('key-input').inputValue(), '');
  assert.equal(await ui('m-model').textContent(), 'Gemini 3.5 Flash-Lite');
  await ui('test-send-btn').click();
  await wait('test-result-box', 'Тестовый ответ');
  if (process.env.AI_PREVIEW) await page.screenshot({ path: process.env.AI_PREVIEW + '/desktop.png' });
  await page.locator('#save-ai-model-btn').click();
  await wait('m-model', 'GPT-6 Luna');
  await page.reload();
  await wait('m-model', 'GPT-6 Luna');
  assert.equal(await ui('provider-select').inputValue(), 'openai');
  assert.equal(await ui('key-remove').isVisible(), false);
  assert.equal(await page.evaluate(s => [document.body.innerHTML, JSON.stringify(localStorage), JSON.stringify(sessionStorage)].some(v => v.includes(s)), synthetic), false);
  await page.setViewportSize({ width: 390, height: 900 });
  await ui('key-input').scrollIntoViewIfNeeded();
  if (process.env.AI_PREVIEW) await page.screenshot({ path: process.env.AI_PREVIEW + '/mobile.png' });
  assert.ok(await ui('view').evaluate(view => view.scrollWidth <= view.clientWidth + 1));
  await ui('provider-select').selectOption('gemini');
  await ui('model-select').selectOption('gemini-3.5-flash-lite');
  await page.locator('#save-ai-model-btn').click();
  await wait('m-model', 'Gemini 3.5 Flash-Lite');
  await ui('provider-select').selectOption('openai');
  page.once('dialog', d => d.accept());
  await ui('key-remove').click();
  await wait('key-state', 'Нет ключа');
  assert.deepEqual(errors, []);
});
