import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import worker from './worker.js';
import { fixture, request } from './fixture-account.mjs';

test('admin stages a discount, activates a rate and sees stale edits across tabs', { timeout: 45000 }, async () => {
  const { env } = fixture();
  const { chromium } = createRequire(import.meta.url)('playwright');
  const browser = await chromium.launch({ headless: true, executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  try {
    const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
    const errors = [];
    page.on('pageerror', err => errors.push(err.message));
    const origin = 'https://fixture.invalid';
    await page.route('**/*', async route => {
      const req = route.request();
      if (new URL(req.url()).origin !== origin) return route.abort();
      const response = await worker.fetch(new Request(req.url(), {
        method: req.method(), headers: { ...req.headers(), authorization: 'Bearer fixture-admin' },
        ...(req.postData() ? { body: req.postData() } : {}),
      }), env, {waitUntil: p => p.catch(() => {})});
      await route.fulfill({status: response.status, headers: Object.fromEntries(response.headers), body: await response.text()});
    });
    await page.goto(origin + '/admin#offers');
    const panel = page.locator('#offers-view');
    const current = panel.locator('#offers-sbp-current');
    await current.filter({hasText:'290 ₽'}).waitFor();
    assert.equal(await panel.evaluate(el => el.scrollWidth <= el.clientWidth), true);
    const edit = key => panel.locator('[data-edit="' + key + '"]').click();
    const dialog = panel.getByRole('dialog');
    const choose = mode => dialog.locator('[name="mode"][value="' + mode + '"]').check();
    const apply = () => dialog.getByRole('button', {name:'Применить', exact:true}).click();
    for (const width of [320,390,768,1344]) {
      await page.setViewportSize({width,height:844});
      assert.ok(await panel.evaluate(el => el.scrollWidth <= el.clientWidth));
      for (const key of ['sbp','appstore','googleplay','draft']) {
        assert.ok(await panel.locator('[data-edit="' + key + '"]').isVisible());
      }
    }
    await page.setViewportSize({width:390,height:844});
    await edit('sbp');
    assert.ok(await dialog.getByRole('button', {name:'Применить',exact:true}).isDisabled());
    await choose('standard');
    await page.keyboard.press('Escape');
    assert.ok(await dialog.isHidden());
    assert.match(await current.textContent(), /290 ₽/);
    await edit('sbp');
    const trialCheck = panel.getByRole('button', { name:'Проверить пробный период СБП' });
    const trialStatus = panel.locator('#offers-sbp-trial-status');
    const probe = '**/api/admin/premium-offers/sbp-trial';
    for (const [trialSupported, maxTrialPeriodDays, minTrialAmount, message] of [
      [false,0,0,'не разрешает'],
      [true,30,1.25,'1,25 ₽'],
      [true,2,0,'2 дн.'],
      [true,3,0,'разрешает 3 дня за 0 ₽'],
    ]) {
      await page.route(probe, route => route.fulfill({json:{trialSupported,maxTrialPeriodDays,minTrialAmount}}), {times:1});
      await trialCheck.click();
      await trialStatus.filter({hasText:message}).waitFor();
    }
    await page.route(probe, route => route.fulfill({status:503,json:{error:'sbp_trial_unavailable'}}), {times:1});
    await trialCheck.click();
    await trialStatus.filter({hasText:'Не удалось проверить'}).waitFor();
    await dialog.getByRole('button', {name:'Отмена'}).click();
    const saveDraft = async price => {
      await edit('draft');
      await dialog.getByLabel('Акционная цена, ₽').fill(price);
      await dialog.getByRole('button', {name:'Сохранить черновик'}).click();
      await dialog.waitFor({state:'hidden'});
    };
    await saveDraft('240');
    assert.match(await panel.locator('#offers-draft-price').textContent(), /240 ₽/);
    assert.match(await current.textContent(), /290 ₽/);
    const activate = async mode => {
      await edit('sbp');
      await choose(mode);
      await apply();
      await dialog.waitFor({state:'hidden'});
    };
    await activate('standard');
    await current.filter({hasText:'370 ₽'}).waitFor();
    await activate('promotion');
    await current.filter({hasText:'240 ₽ по акции'}).waitFor();
    await saveDraft('250');
    assert.match(await current.textContent(), /240 ₽ по акции/);
    await activate('promotion');
    await current.filter({hasText:'250 ₽ по акции'}).waitFor();
    assert.match(await panel.locator('#offers-googleplay-current').textContent(), /289 ₽ в каталоге РФ/);
    await edit('googleplay');
    assert.deepEqual(await dialog.locator('.of-choice small').allTextContents(),
      ['289 ₽ в каталоге РФ','370 ₽ в каталоге РФ','289 ₽ в каталоге РФ']);
    assert.ok(await dialog.locator('#offers-play-region').isVisible());
    await page.keyboard.press('Escape');
    await edit('appstore');
    assert.ok(await dialog.locator('#offers-play-region').isHidden());
    await choose('standard');
    await dialog.getByLabel('3 дня бесплатно').check();
    await apply();
    await dialog.waitFor({state:'hidden'});
    await panel.locator('#offers-appstore-trial-value').filter({hasText:'3 дня бесплатно'}).waitFor();
    assert.match(await panel.locator('#offers-googleplay-trial-value').textContent(), /Выключен/);
    const url = '/api/admin/premium-offers';
    const settings = (await (await worker.fetch(request(url,undefined,'fixture-admin'),env)).json()).settings;
    assert.deepEqual(settings.storeTrials, {appstore:true, googleplay:false});
    const modified = await worker.fetch(request(url, {operation:'activate_sbp', revision:settings.revision, mode:'legacy'}, 'fixture-admin'), env);
    assert.equal(modified.status, 200);
    await activate('standard');
    await panel.locator('#offers-state').filter({hasText:'другой вкладке'}).waitFor();
    assert.ok(await panel.getByRole('button',{name:'Изменить тариф СБП',exact:true}).isDisabled());
    await panel.getByRole('button',{name:'Обновить'}).click();
    await current.filter({hasText:'290 ₽'}).waitFor();
    assert.deepEqual(errors, []);
  } finally { await browser.close(); }
});

test('public tariffs follow the catalog, reconfirm changed leads and recover failed loads', {timeout:45000}, async () => {
  const { chromium } = createRequire(import.meta.url)('playwright');
  const root = new URL('../../web_landing/ru/', import.meta.url);
  const [html, js] = await Promise.all(['tarify/index.html','assets/tariffs.js'].map(path => readFile(new URL(path, root),'utf8')));
  const origin = 'https://fixture.invalid';
  const browser = await chromium.launch({headless:true, executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
  try {
    const page = await browser.newPage();
    let amount = 370, live = false, unavailable = false, legacy = false;
    const leads = [], errors = [];
    page.on('pageerror', e => errors.push(e.message));
    const catalog = () => ({version:1,tariffs:{monthly:{priceRub:145,days:30},threeMonths:{priceRub:amount,days:90},sixMonths:{priceRub:690,days:180}}});
    await page.route('**/*', async route => {
      const req = route.request(), u = new URL(req.url());
      if (u.pathname === '/tarify/') return route.fulfill({contentType:'text/html',body:html});
      if (u.pathname === '/assets/tariffs.js') return route.fulfill({contentType:'text/javascript',body:js});
      if (u.pathname.startsWith('/api/pay/')) {
        const headers = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Methods':'GET, POST, OPTIONS','Access-Control-Allow-Headers':'content-type'};
        if (req.method() === 'OPTIONS') return route.fulfill({status:204,headers});
        if (u.pathname.endsWith('/status')) return route.fulfill({json:{available:live},headers});
        if (u.pathname.endsWith('/catalog')) {
          if (unavailable) return route.fulfill({status:503,headers});
          return route.fulfill(legacy ? {body:'pdd-install-notifier: ok',headers} : {json:catalog(),headers});
        }
        const quote = req.postDataJSON();
        leads.push(quote);
        assert.equal(quote.catalogVersion, 1);
        return route.fulfill(quote.expectedPriceRub === amount
          ? {json:{ok:true,available:live},headers}
          : {status:409,json:{code:'price_changed', catalog:catalog()},headers});
      }
      if (u.pathname === '/app/') return route.fulfill({contentType:'text/html',body:'checkout'});
      return route.fulfill({status:200,body:''});
    });
    const url = origin + '/tarify/';
    await page.goto(url);
    const buy = page.locator('[data-tier="threeMonths"]');
    await buy.filter({hasText:'370 ₽'}).waitFor();
    assert.equal(await page.locator('[data-tier="weekly"]').count(), 0);
    for (const [tier, amount] of [['monthly',145],['sixMonths',690]]) {
      assert.equal(await page.locator('[data-tier="' + tier + '"]').textContent(), 'Оплатить ' + amount + ' ₽');
    }
    assert.equal(JSON.parse(await page.locator('#tariff-schema').textContent()).mainEntity.offers[1].price, '370');
    assert.ok((await page.locator('.plan.hit .plan-note').textContent()).includes('123 ₽'));
    await buy.click();
    await page.locator('#pay-title').filter({hasText:'370 ₽'}).waitFor();
    await page.locator('#pay-email').fill('a@example.invalid');
    amount = 240;
    await page.getByRole('button',{name:'Сообщить о запуске'}).click();
    await page.locator('#pay-title').filter({hasText:'240 ₽'}).waitFor();
    assert.equal(leads.length, 1);
    assert.ok(await page.locator('#pay-error').isVisible());
    await page.getByRole('button',{name:'Сообщить о запуске'}).click();
    await page.locator('#pay-done').waitFor();
    assert.deepEqual(leads.map(p => p.expectedPriceRub), [370,240]);
    unavailable = true;
    await page.reload();
    await page.locator('#tariff-retry').waitFor();
    assert.equal(await buy.isDisabled(), true);
    assert.equal(JSON.parse(await page.locator('#tariff-schema').textContent()).mainEntity.offers, undefined);
    unavailable = false;
    legacy = true;
    live = true;
    await page.locator('#tariff-retry').click();
    await buy.filter({hasText:'290 ₽'}).waitFor();
    await buy.click();
    await page.waitForURL(origin + '/app/?checkout=sbp&tier=threeMonths');
    assert.deepEqual(errors, []);
  } finally { await browser.close(); }
});

test('public tariffs prefer api.pdd-drive.app and fall back to workers.dev on network error', {timeout:30000}, async () => {
  const { chromium } = createRequire(import.meta.url)('playwright');
  const root = new URL('../../web_landing/ru/', import.meta.url);
  const [html, js] = await Promise.all(['tarify/index.html','assets/tariffs.js'].map(path => readFile(new URL(path, root),'utf8')));
  const origin = 'https://fixture.invalid';
  const browser = await chromium.launch({headless:true, executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
  try {
    const page = await browser.newPage();
    const seenHosts = [], errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.route('**/*', async route => {
      const req = route.request(), u = new URL(req.url());
      if (u.pathname === '/tarify/') return route.fulfill({contentType:'text/html',body:html});
      if (u.pathname === '/assets/tariffs.js') return route.fulfill({contentType:'text/javascript',body:js});
      if (u.pathname.startsWith('/api/pay/')) {
        seenHosts.push(u.hostname);
        if (u.hostname === 'api.pdd-drive.app') return route.abort('failed');
        const headers = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Methods':'GET, POST, OPTIONS','Access-Control-Allow-Headers':'content-type'};
        if (req.method() === 'OPTIONS') return route.fulfill({status:204,headers});
        if (u.pathname.endsWith('/status')) return route.fulfill({json:{available:true},headers});
        if (u.pathname.endsWith('/catalog')) return route.fulfill({json:{version:1,tariffs:{weekly:{priceRub:99,days:7},threeMonths:{priceRub:290,days:90}}},headers});
      }
      return route.fulfill({status:200,body:''});
    });
    await page.goto(origin + '/tarify/');
    await page.locator('[data-tier="threeMonths"]').filter({hasText:'290 ₽'}).waitFor();
    assert.ok(seenHosts.includes('api.pdd-drive.app'));
    assert.ok(seenHosts.includes('pdd-install-notifier.sergei-pdd.workers.dev'));
    assert.deepEqual(errors, []);
  } finally { await browser.close(); }
});
