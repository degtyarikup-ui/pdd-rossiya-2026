import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { readFile } from 'node:fs/promises';
import { fixture, identity, request, session as appSession } from './fixture-account.mjs';
import { recordPaywallProbe } from './premium_offers.js';
import worker from './worker.js';

test('mobile static checkout through actual Worker, OAuth, cookies, recurring consent, return and cancellation', { timeout: 60000 }, async t => {
  const { chromium } = createRequire(import.meta.url)('playwright');
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  t.after(() => browser.close());
  const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
  page.setDefaultTimeout(6000);
  const screen = async name => {
    assert.equal(await page.locator('a[href^="/pay/"]').count(), 0, name);
    assert.doesNotMatch(await page.locator('article').innerText(), /СБП|Platega/i, name);
    await page.evaluate(() => document.fonts.ready);
    if (process.env.LAVA_SHOTS) await page.screenshot({ path: process.env.LAVA_SHOTS + '/' + name + '.png', fullPage: true });
    for (const width of [320, 390, 768, 1440, 390]) {
      await page.setViewportSize({ width, height: 844 });
      assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true, name);
    }
  };
  const { env } = fixture();
  const profile = identity('yandex_42');
  await env.INSTALLS.put('user:' + profile.id, JSON.stringify(profile));
  env.LAVA_API_KEY = crypto.randomUUID();
  const origin = 'https://pdd-drive.app';
  const contract = crypto.randomUUID(), email = 'pdd@example.org', amount = 370, currency = 'RUB';
  const datetime = new Date().toISOString(), expiredAt = new Date(Date.now() + 90 * 86400000).toISOString();
  const receipt = 'receipt@example.org';
  let loseResponse = false;
  let created, cancelled = 0, paid = false;
  const errors = [];
  let statusCount = 0, dropStatus = 0, invoicePosts = 0;
  page.on('pageerror', err => errors.push(err.message));
  t.mock.method(globalThis, 'fetch', async (url, options) => {
    if (url.startsWith('https://login.yandex.ru/')) return Response.json({
      client_id: '94aa539db4634e44bf0b209d9a2205d2', id: '42', default_email: email, real_name: 'Алексей',
    });
    if (url.includes('v2/products?')) return Response.json({ items: [{ data: {
      id: '8007ac7b-877d-4fd7-98ec-9640879d3b82', type: 'SUBSCRIPTION',
      offers: [{ id: '09890044-38eb-44f2-bf02-45ff275000d8', prices: [
        { currency, amount: 145, periodicity: 'MONTHLY' }, { currency, amount, periodicity: 'PERIOD_90_DAYS' },
        { currency, amount: 690, periodicity: 'PERIOD_180_DAYS' },
      ] }],
    } }] });
    if (url.endsWith('v3/invoice')) {
      invoicePosts++;
      created = JSON.parse(options.body);
      return Response.json({ id: contract, amountTotal: { amount, currency }, paymentUrl: 'https://app.lava.top/payment' });
    }
    if (options.method === 'DELETE') { cancelled++; return new Response(null, { status: 204 }); }
    if (url.endsWith(contract)) return Response.json({ type: 'SUBSCRIPTION_FIRST_INVOICE', buyer: { email: receipt }, receipt: { amount, currency },
      status: paid ? 'COMPLETED' : 'NEW', id: contract, periodicity: 'PERIOD_90_DAYS', subscriptionStatus: 'ACTIVE',
      datetime, expiredAt });
    throw new Error('unexpected external request');
  });
  await page.route('**/*', async route => {
    const req = route.request(), url = new URL(req.url());
    if (url.host === 'api.pdd-drive.app') {
      if (req.method() === 'POST' && url.pathname === '/api/lava/status') {
        statusCount++;
        if (dropStatus > 0) { dropStatus--; return route.abort('failed'); }
      }
      const response = await worker.fetch(new Request(req.url(), {
        method: req.method(), headers: await req.allHeaders(),
        ...(req.postData() ? { body: req.postData() } : {}),
      }), env);
      if (loseResponse && url.pathname === '/api/lava/create' && req.method() === 'POST') {
        loseResponse = false;
        return route.abort('failed');
      }
      return route.fulfill({ status: response.status, headers: Object.fromEntries(response.headers), body: await response.text() });
    }
    if (url.host === 'oauth.yandex.ru') {
      const callback = url.searchParams.get('redirect_uri') + '#access_token=fixture&state=' + url.searchParams.get('state');
      return route.fulfill({ contentType:'text/html', body: '<script>location.replace(' + JSON.stringify(callback) + ')</script>' });
    }
    if (url.host === 'app.lava.top') return route.fulfill({ body: 'Payment' });
    if (url.host === 'accounts.google.com') return route.fulfill({ contentType: 'text/javascript', body: 'window.google={accounts:{oauth2:{}}}' });
    if (url.origin !== origin) return route.abort();
    const staging = process.env.LAVA_PAGES;
    const path = staging && /^\/(lava|app)\//.test(url.pathname)
      ? staging + url.pathname + (url.pathname.endsWith('/') ? 'index.html' : '')
      : url.pathname === '/app/yandex-auth.html' ? '../../web/yandex-auth.html'
      : '../../web_landing/ru' + url.pathname + (url.pathname.endsWith('/') ? 'index.html' : '');
    try { await readFile(path); return route.fulfill({ path }); } catch { return route.abort(); }
  });
  await page.goto(origin + '/lava/');
  const shown = id => page.locator('#' + id).waitFor({ state: 'visible' });
  const click = id => page.locator('#' + id).click();
  await shown('login');
  assert.equal(statusCount, 0, 'no subscription request before login from a direct link');
  assert.equal(await page.locator('#login button:enabled').count(), 4);
  assert.equal(await page.locator('#manual').isVisible(), false);
  await screen('login');
  // An old login and an unreachable API must leave the login controls usable.
  await page.evaluate(() => sessionStorage.setItem('lava_until', String(Date.now() + 60000)));
  dropStatus = 2;
  await page.reload();
  await shown('retry');
  assert.equal(statusCount, 2);
  assert.equal(await page.locator('#login button:enabled').count(), 4);
  assert.equal(await page.locator('#manual').isVisible(), false);
  await screen('restore-error');
  // The browser-only route also reaches checkout without a mobile match.
  await click('yandex');
  await shown('checkout');
  assert.equal(await page.locator('#plans input').count(), 3);
  assert.equal(invoicePosts, 0);
  await click('logout');
  await shown('login');
  const afterWeb = statusCount;
  const save = await worker.fetch(request('/api/admin/paywall-buttons', {
    revision:0, routeAndroidSbp:true, standard:{enabled:true,label:'Магазин'},
    lava:{enabled:true,label:'Картой',action:'lava'},
  }, 'fixture-admin'), env);
  assert.equal(save.status, 200);
  await recordPaywallProbe(env, Date.now(), true, false, true);
  const handoff = await (await worker.fetch(request('/api/user/pay-intent', {
    email, client:'android', method:'sbp', installStore:'RuStore', tier:'weekly',
  }, await appSession(env, profile.id)), env)).json();
  assert.equal(handoff.order, undefined);
  const landing = new URL(handoff.url);
  assert.equal(landing.origin + landing.pathname, origin + '/lava/');
  landing.searchParams.set('status', 'success'); // Cannot grant access on return.
  await page.goto(landing.href);
  assert.equal(statusCount, afterWeb, 'no subscription request on first Android launch');
  dropStatus = 1;
  await click('yandex');
  await shown('checkout');
  assert.equal(statusCount, afterWeb + 2, 'transient failure after login retried once');
  assert.equal(page.url(), origin + '/lava/');
  assert.equal(await page.getByLabel('Почта для чека', { exact: true }).inputValue(), email);
  assert.equal(await page.locator('input[type=checkbox], #receipt-hint').count(), 0);
  assert.equal(await page.locator('#pay').isEnabled(), true);
  assert.equal((await page.locator('#pay').innerText()).replaceAll('\u00a0', ' '), 'Подписаться за 145 ₽ в месяц');
  assert.equal(await page.locator('#renewal-info').isVisible(), true);
  await screen('monthly');
  await page.getByRole('radio', { name: /6 месяцев/ }).click();
  assert.equal((await page.locator('#pay').innerText()).replaceAll('\u00a0', ' '), 'Подписаться за 690 ₽ каждые 180 дней');
  await page.getByRole('radio', { name: /3 месяца/ }).click();
  assert.equal((await page.locator('#pay').innerText()).replaceAll('\u00a0', ' '), 'Подписаться за 370 ₽ каждые 90 дней');
  assert.equal(invoicePosts, 0);
  await page.route('**/api/lava/create', route => route.fulfill({
    status: 422, headers: { 'access-control-allow-origin': origin, 'access-control-allow-credentials': 'true' },
    json: { error: 'invoice_rejected' },
  }), { times: 1 });
  await click('pay');
  await shown('alert');
  assert.equal(await page.locator('#checkout').isVisible(), true);
  assert.doesNotMatch(await page.locator('#alert').innerText(), /почт/i);
  await page.locator('#email').fill(receipt);
  assert.equal(await page.locator('#address').innerText(), email);
  await screen('plans');
  const session = await page.evaluate(() => fetch('https://api.pdd-drive.app/api/lava/status', {
    method: 'POST', credentials: 'include', headers: { 'Content-Type': 'application/json' }, body: '{}',
  }).then(r => r.json()).then(r => r.session));
  await page.route('**/api/lava/create', route => route.fulfill({
    status: 200, headers: { 'access-control-allow-origin': origin, 'access-control-allow-credentials': 'true' },
    json: { state: 'creating', session, account: profile, retryAfterMs: 1000 },
  }), { times: 1 });
  await click('pay');
  await page.getByText('Не удалось открыть оплату', { exact: true }).waitFor();
  assert.equal(await page.locator('#retry').isVisible(), false);
  await shown('checkout');
  assert.equal(await page.locator('#email').inputValue(), receipt);
  assert.equal(await page.locator('input:checked').inputValue(), 'PERIOD_90_DAYS');
  assert.equal(invoicePosts, 0);
  loseResponse = true;
  await click('pay');
  await page.waitForURL('https://app.lava.top/payment');
  assert.equal(invoicePosts, 1);
  assert.equal(created.email, receipt);
  assert.equal(created.periodicity, 'PERIOD_90_DAYS');
  await page.goto(origin + '/lava/?status=success&invoiceId=' + contract);
  await shown('pending');
  assert.equal(await page.locator('#success').isVisible(), false);
  paid = true;
  await click('retry');
  await shown('stop');
  assert.equal(await page.locator('#open').getAttribute('href'), 'ru.pdd.pddapp://premium');
  await screen('paid');
  await click('stop');
  await click('keep');
  assert.equal(cancelled, 0);
  await click('stop');
  await click('cancel');
  await page.getByText(/Автопродление отключено/).waitFor();
  assert.equal(cancelled, 1);
  await page.reload();
  await page.getByText(/Автопродление отключено/).waitFor();
  await screen('cancelled');
  await click('logout');
  await shown('login');
  const before = statusCount;
  await page.reload();
  await shown('login');
  assert.equal(statusCount, before);
  assert.equal(invoicePosts, 1);
  assert.deepEqual(errors, []);
});
