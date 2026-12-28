// Notifications screen of the assembled admin with local, isolated campaigns.
// `node test-notifications-ui.mjs --serve` prints a URL to open in a browser;
// without the flag Playwright checks the editor, preview and history.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { generateKeyPairSync } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import worker from './worker.js';
import { fixture } from './fixture-account.mjs';
import { NotificationsState, DEFAULT_NOTIFICATION_CONFIG } from './notifications.js';

// The inputs are visually hidden; click their visible labels so Playwright
// waits for scrolling/layout to settle instead of forcing a hidden coordinate.
async function choose(page, selector, checked = true) {
  const input = page.locator(selector);
  if (await input.isChecked() !== checked) await input.locator('..').click();
  assert.equal(await input.isChecked(), checked);
}

class MemoryKV {
  constructor() { this.store = new Map(); this.metadata = new Map(); }
  async get(key, options) {
    const value = this.store.get(key) ?? null;
    if (value === null) return null;
    if (options === 'json' || options?.type === 'json') return JSON.parse(value);
    return options?.type === 'arrayBuffer' ? value : typeof value === 'string' ? value : value;
  }
  async getWithMetadata(key, options) { return { value: await this.get(key, options), metadata: this.metadata.get(key) || null }; }
  async put(key, value, options) {
    this.store.set(key, value instanceof ArrayBuffer ? value : String(value));
    if (options?.metadata) this.metadata.set(key, options.metadata); else this.metadata.delete(key);
  }
  async delete(key) { this.store.delete(key); this.metadata.delete(key); }
  async list({ prefix = '' } = {}) { return { keys: [...this.store.keys()].filter(k => k.startsWith(prefix)).map(name => ({ name })), list_complete: true }; }
}

function notificationsNamespace(env) {
  const data = new Map();
  const storage = {
    get: async k => structuredClone(data.get(k)), put: async (k, v) => data.set(k, structuredClone(v)),
    delete: async k => data.delete(k), setAlarm: async () => {},
    list: async ({ prefix }) => new Map([...data].filter(([k]) => k.startsWith(prefix)).map(([k, v]) => [k, structuredClone(v)])),
  };
  const object = new NotificationsState({ storage }, env);
  return { data, namespace: { idFromName: () => 'admin-notifications', get: () => ({ fetch: (url, init) => object.fetch(new Request(url, init)) }) } };
}

export async function preview({buttons = false} = {}) {
  const { privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
  const env = { INSTALLS: new MemoryKV(), ADMIN_PASSWORD: crypto.randomUUID(), SESSION_SECRET: crypto.randomUUID(),
    FCM_SERVICE_ACCOUNT: JSON.stringify({ project_id: 'preview', client_email: 'preview@test.invalid', private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }) }) };
  const { data, namespace } = notificationsNamespace(env);
  env.NOTIFICATIONS = namespace;
  if (buttons) {
    env.ACCOUNTS = fixture().env.ACCOUNTS;
    env.PLATEGA_SECRET = crypto.randomUUID();
    env.PLATEGA_MERCHANT_ID = crypto.randomUUID();
  }
  await data.set('config', { ...DEFAULT_NOTIFICATION_CONFIG, pushEnabled: true });
  const now = Date.now(), day = 86400000;
  const seed = [
    { kind: 'push', inAppKind: 'news', title: 'Новые билеты 2026', body: 'Мы обновили все 40 билетов по новым правилам. Загляните в раздел «Билеты».', status: 'accepted', action: 'tickets', createdAt: now - 2 * 3600000 },
    { kind: 'banner', layout: 'image', title: '', body: '', imageUrl: 'https://pdd-drive.ru/assets/icon-192.png', action: 'url', actionUrl: 'https://pdd-drive.app/pay', buyerTracking: true, createdAt: now - day, metrics: [140, 12, 3] },
    { kind: 'popup', title: 'Тест окна', body: 'Проверка на своём аккаунте', target: 'me@example.test', createdAt: now - 3 * day },
  ];
  for (const item of seed) {
    const id = crypto.randomUUID();
    data.set('message:' + id, { id, app: 'ru', platform: 'all', store: 'all', enabled: true, startAt: item.createdAt, expiresAt: item.createdAt + 7 * day,
      layout: 'standard', button: true, buttonText: '', dismissText: '', imageUrl: '', accent: '', emoji: '', actionUrl: '', target: '', inApp: false,
      status: item.kind === 'push' ? 'accepted' : 'published', ...item, metrics: undefined });
    if (item.metrics) await env.INSTALLS.put('notice_metrics:' + id, JSON.stringify({ view: item.metrics[0], click: item.metrics[1], buyer: item.metrics[2] }));
  }
  await env.INSTALLS.put('user_email:me@example.test', 'google_preview');
  await env.INSTALLS.put('user_email:friend@example.test', 'google_friend');
  await env.INSTALLS.put('user:google_friend', JSON.stringify({ id: 'google_friend', email: 'friend@example.test', name: 'Друг' }));
  await env.INSTALLS.put('user:google_preview', JSON.stringify({ id: 'google_preview', email: 'me@example.test', name: 'Админ' }));
  const server = createServer(async (incoming, outgoing) => {
    try {
      const url = new URL(incoming.url, `http://${incoming.headers.host}`), headers = new Headers(incoming.headers);
      if (url.pathname.startsWith('/api/admin/')) headers.set('authorization', `Bearer ${env.ADMIN_PASSWORD}`);
      const chunks = []; for await (const chunk of incoming) chunks.push(chunk);
      const body = chunks.length ? Buffer.concat(chunks) : undefined;
      const response = await worker.fetch(new Request(url, { method: incoming.method, headers, body }), env, { waitUntil(p) { p.catch(() => {}); } });
      outgoing.writeHead(response.status, Object.fromEntries(response.headers));
      outgoing.end(Buffer.from(await response.arrayBuffer()));
    } catch (e) { outgoing.writeHead(500); outgoing.end(String(e)); }
  });
  await new Promise(resolve => server.listen(Number(process.env.PORT) || 0, '127.0.0.1', resolve));
  return { url: `http://127.0.0.1:${server.address().port}`, data, async close() { server.closeAllConnections(); await new Promise(resolve => server.close(resolve)); } };
}

if (process.argv.includes('--serve')) {
  const app = await preview(); console.log(app.url + '/admin#notifications');
  for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, async () => { await app.close(); process.exit(0); });
} else test('notifications editor previews every channel and sends a test before everyone', { timeout: 90000 }, async t => {
  let chromium;
  try { ({ chromium } = createRequire(import.meta.url)('playwright')); } catch { t.skip('Playwright не найден (NODE_PATH)'); return; }
  const app = await preview();
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  try {
    const page = await browser.newPage({ reducedMotion: 'reduce', viewport: { width: 1440, height: 1000 } });
    const errors = []; page.on('pageerror', e => errors.push(e.message));
    await page.goto(app.url + '/admin', {waitUntil:'domcontentloaded'});
    await page.click('[data-feature="notifications"]');
    await page.waitForSelector('#nt-history .nf-msg');
    assert.equal(await page.locator('#nt-history .nf-msg').count(), 3);
    const buyers = page.getByRole('img', { name: 'Купили Премиум по СБП по ссылке из уведомления: 3. Из кликов: 25.0%' });
    assert.equal(await buyers.textContent(), 'Купили: 3');
    assert.equal(await buyers.locator('svg').count(), 1);
    // Picture only: the window shows the picture, the list shows an entry.
    await choose(page, 'input[name="nt-place"][value="popup"]');
    await page.fill('#nt-title', 'Новая версия');
    assert.match(await page.textContent('#nt-screen'), /Новая версия/);
    // A push: title is limited for lock screens and previewed per platform.
    await choose(page, '#nt-push');
    assert.equal(await page.getAttribute('#nt-title', 'maxlength'), '50');
    assert.match(await page.textContent('#nt-screen'), /Раскрыто.*Новая версия/);
    // iPhone picture: a thumbnail on the lock screen, above the text when expanded.
    page.once('dialog', dialog => dialog.accept('https://pdd-drive.ru/assets/icon-192.png'));
    await page.click('#nt-drop [data-img="url"]');
    assert.equal(await page.locator('#nt-screen .in .th').count(), 1);
    assert.equal(await page.locator('#nt-screen .in.big .pic').count(), 1);
    await page.click('#nt-os [data-os="android"]');
    const image = page.locator('#nt-screen .nf-android-image');
    assert.equal(await image.count(), 1);
    const androidPreview = await page.evaluate(() => {
      const style = getComputedStyle(document.querySelector('#nt-screen .nf-android-image'));
      return { aspectRatio: style.aspectRatio, backgroundImage: style.backgroundImage };
    });
    assert.equal(androidPreview.aspectRatio, '2 / 1');
    assert.match(androidPreview.backgroundImage, /icon-192\.png/);
    for (const width of [320, 1920]) {
      await page.setViewportSize({ width, height: 900 });
      const preview = await page.locator('.nf-preview').boundingBox();
      const phone = await page.locator('.nf-phone').boundingBox();
      const editor = await page.locator('#nt-form').boundingBox();
      assert.ok(phone.x >= preview.x && phone.x + phone.width <= preview.x + preview.width);
      assert.ok(preview.x + preview.width <= width);
      if (width === 320) assert.ok(preview.y >= editor.y + editor.height);
      else assert.ok(preview.x >= editor.x + editor.width);
    }
    await page.setViewportSize({ width: 1440, height: 1000 });
    assert.match(await page.textContent('#nt-screen'), /ПДД Россия 2027/);
    assert.equal(await page.isDisabled('input[name="nt-platform"][value="web"]'), true);
    // Platforms are picked independently; a push never goes to the web.
    assert.equal(await page.isChecked('input[name="nt-platform"][value="web"]'), false);
    await choose(page, 'input[name="nt-platform"][value="ios"]', false);
    assert.deepEqual(await page.evaluate(() => [...document.querySelectorAll('input[name="nt-platform"]:checked')].map(x => x.value)), ['android']);
    await choose(page, 'input[name="nt-platform"][value="ios"]');
    // A test goes to my account without confirmation.
    await page.click('#nt-test');
    await page.fill('#nt-target', 'me@example.test');
    await page.click('#nt-me-save');
    await page.waitForFunction(() => document.querySelectorAll('#nt-history .nf-msg').length === 4);
    const test = [...app.data.values()].find(m => m?.target === 'me@example.test' && m.kind === 'push');
    // Several test accounts: each ticked one gets its own copy.
    await page.click('#nt-me');
    await page.fill('#nt-target', 'friend@example.test');
    await page.click('#nt-me-save');
    assert.equal(await page.textContent('#nt-test'), 'Отправить на 2');
    await page.click('#nt-test');
    await page.waitForFunction(() => document.querySelectorAll('#nt-history .nf-msg').length === 6);
    await choose(page, '#nt-recips input[data-rc="1"]', false);
    assert.equal(await page.textContent('#nt-test'), 'Отправить себе');
    assert.equal(test.inAppKind, 'popup');
    assert.match(test.targetTopic, /^pdd_account_[a-f0-9]{64}$/);
    // Everyone: confirmation first.
    await page.click('#nt-publish');
    assert.equal(await page.isVisible('#nt-confirm'), true);
    await page.click('#nt-confirm-send');
    await page.waitForFunction(() => document.querySelectorAll('#nt-history .nf-msg').length === 7);
    // Permanent means inbox-only, and copying preserves the chosen lifetime.
    await choose(page, 'input[name="nt-place"][value="popup"]');
    await choose(page, 'input[name="nt-days"][value="forever"]');
    assert.equal(await page.isChecked('input[name="nt-place"][value="news"]'), true);
    assert.equal(await page.isDisabled('input[name="nt-place"][value="popup"]'), true);
    assert.equal(await page.isDisabled('input[name="nt-place"][value="banner"]'), true);
    assert.equal(await page.isDisabled('#nt-push'), true);
    assert.equal(await page.isVisible('#nt-tabs [data-tab="home"]'), false);
    assert.match(await page.textContent('#nt-lifetime-note'), /Только в списке/);
    await page.fill('#nt-title', 'История обновлений');
    await page.click('#nt-publish');
    assert.match(await page.textContent('#nt-confirm-tags'), /Постоянно/);
    await page.click('#nt-confirm-send');
    await page.waitForFunction(() => document.querySelectorAll('#nt-history .nf-msg').length === 8);
    const permanent = [...app.data.values()].find(m => m?.persistent);
    assert.equal(permanent.kind, 'news');
    assert.ok(permanent.expiresAt > Date.now() + 365 * 86400000);
    await page.click('[data-nt-copy="' + permanent.id + '"]');
    assert.equal(await page.isChecked('input[name="nt-days"][value="forever"]'), true);
    await choose(page, 'input[name="nt-days"][value="1"]');
    assert.equal(await page.isDisabled('input[name="nt-place"][value="popup"]'), false);
    assert.equal(await page.isDisabled('#nt-push'), false);
    assert.match(await page.textContent('#nt-lifetime-note'), /исчезнет и из списка/);
    await page.click('[data-nt-toggle="' + permanent.id + '"]');
    await page.waitForFunction(id => document.querySelector('[data-nt-toggle="'+id+'"]').dataset.enabled === 'true', permanent.id);
    assert.equal(app.data.get('message:' + permanent.id).enabled, false);
    for (const width of [390, 820]) {
      await page.setViewportSize({ width, height: 900 });
      assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'no horizontal scroll at ' + width);
    }
    assert.deepEqual(errors, []);
  } finally { await browser.close(); await app.close(); }
});

if (!process.argv.includes('--serve')) test('notification history shows deadlines and updates expiry locally', { timeout: 30000 }, async t => {
  let chromium;
  try { ({ chromium } = createRequire(import.meta.url)('playwright')); } catch { t.skip('Playwright не найден (NODE_PATH)'); return; }
  const app = await preview();
  const now = Date.now(), messages = [...app.data.values()].filter(m => m?.id);
  const temporary = messages.find(m => m.kind === 'popup');
  temporary.expiresAt = now + 65000;
  const permanent = messages.find(m => m.kind === 'banner');
  Object.assign(permanent, { kind: 'news', persistent: true, expiresAt: 253402300799999 });
  const scheduled = messages.find(m => m.kind === 'push');
  Object.assign(scheduled, { kind: 'news', startAt: now + 3600000, expiresAt: now + 7200000, status: 'scheduled' });
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  try {
    const page = await browser.newPage({ reducedMotion: 'reduce', viewport: { width: 1268, height: 1000 } });
    // Keep the 65-second fixture independent of page and asset load time.
    await page.clock.install({ time: new Date(now - 10000) });
    await page.clock.pauseAt(new Date(now));
    let reads = 0;
    page.on('request', request => { if (new URL(request.url()).pathname === '/api/admin/notifications' && request.method() === 'GET') reads++; });
    await page.goto(app.url + '/admin', {waitUntil:'domcontentloaded'});
    await page.click('[data-feature="notifications"]');
    const row = page.locator('[data-nt-message="'+temporary.id+'"]');
    await row.waitFor();
    assert.match(await row.textContent(), /Исчезнет:.*МСК.*Осталось: [12] мин/);
    assert.equal(await row.locator('time').getAttribute('datetime'), new Date(temporary.expiresAt).toISOString());
    assert.match(await page.locator('[data-nt-message="'+permanent.id+'"] [data-nt-lifetime]').textContent(), /Без срока/);
    assert.match(await page.locator('[data-nt-message="'+scheduled.id+'"] [data-nt-lifetime]').textContent(), /Исчезнет:.*Осталось:/);
    await page.clock.fastForward(61000);
    assert.match(await row.locator('[data-nt-lifetime]').textContent(), /Осталось: [1-9] с/);
    const requestsBefore = reads;
    await page.clock.fastForward(5000);
    assert.match(await row.locator('[data-nt-lifetime]').textContent(), /Исчезло из приложения:/);
    assert.match(await row.locator('[data-nt-status]').textContent(), /Срок истёк/);
    assert.equal(await row.locator('[data-nt-toggle]').count(), 0);
    assert.equal(reads, requestsBefore, 'the countdown never polls the server');
    if (process.env.NOTIFICATIONS_UI_SCREENSHOTS) {
      await page.locator('#nt-history').screenshot({ path: fileURLToPath(new URL('../../../output/notification-history-countdown.png', import.meta.url)) });
    }
    for (const width of [390, 820]) {
      await page.setViewportSize({ width, height: 900 });
      assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'countdown fits at ' + width);
    }
  } finally { await browser.close(); await app.close(); }
});

if (!process.argv.includes('--serve')) test('audience and store chips preserve independent selections through drafts, publishing and copying', { timeout: 60000 }, async t => {
  let chromium;
  try { ({ chromium } = createRequire(import.meta.url)('playwright')); } catch { t.skip('Playwright не найден (NODE_PATH)'); return; }
  const app = await preview();
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  try {
    const page = await browser.newPage({ reducedMotion: 'reduce', viewport: { width: 1440, height: 1100 } });
    const errors=[];page.on('pageerror', e=>errors.push(e.message));
    await page.goto(app.url + '/admin', {waitUntil:'domcontentloaded'});
    // Migrate the previous editor's single-store draft.
    await page.evaluate(()=>localStorage.setItem('nt-draft',JSON.stringify({s:{store:'rustore'},title:'Старый черновик'})));
    await page.reload({waitUntil:"domcontentloaded"});
    await page.click('[data-feature="notifications"]');
    await page.waitForSelector('#nt-history .nf-msg');
    const checked=async name=>page.locator('input[name="'+name+'"]:checked').evaluateAll(xs=>xs.map(x=>x.value));
    assert.deepEqual(await checked('nt-store'),['rustore']);
    assert.deepEqual(await checked('nt-audience'),['guest','registered','premium']);
    assert.equal(await page.locator('input[name="nt-store"][value="all"]').count(),0);
    await page.click('#nt-reset');
    assert.deepEqual(await checked('nt-store'),['play','rustore']);
    await page.fill('#nt-title','Только Premium в RuStore');
    await choose(page, 'input[name="nt-store"][value="play"]', false);
    await choose(page, 'input[name="nt-audience"][value="guest"]', false);
    await choose(page, 'input[name="nt-audience"][value="registered"]', false);
    assert.deepEqual(await checked('nt-audience'),['premium']);
    assert.equal(await page.isDisabled('#nt-push'),true);
    assert.match(await page.textContent('#nt-push-state'),/все категории/);
    await page.reload({waitUntil:"domcontentloaded"});
    await page.click('[data-feature="notifications"]');
    await page.waitForSelector('#nt-history .nf-msg');
    assert.deepEqual(await checked('nt-store'),['rustore']);
    assert.deepEqual(await checked('nt-audience'),['premium']);
    await page.click('#nt-publish');
    assert.match(await page.textContent('#nt-confirm-tags'),/Все платформы.*RuStore.*Premium/);
    assert.doesNotMatch(await page.textContent('#nt-confirm-tags'),/Все пользователи|Не зарегистрированные/);
    await page.click('#nt-confirm-send');
    await page.waitForFunction(()=>document.querySelectorAll('#nt-history .nf-msg').length===4);
    const campaign=[...app.data.values()].find(m=>m?.title==='Только Premium в RuStore');
    assert.deepEqual(campaign.audiences,['premium']);assert.equal(campaign.store,'rustore');
    const row=page.locator('[data-nt-message="'+campaign.id+'"]');
    assert.equal(await row.locator('.nf-who').textContent(),'Premium');
    await row.locator('[data-nt-copy]').click();
    assert.deepEqual(await checked('nt-store'),['rustore']);
    assert.deepEqual(await checked('nt-audience'),['premium']);
    await choose(page, 'input[name="nt-audience"][value="premium"]', false);
    assert.equal(await page.isDisabled('#nt-publish'),true);
    assert.equal(await page.getAttribute('#nt-publish','title'),'Выберите категорию пользователей');
    await choose(page, 'input[name="nt-audience"][value="guest"]');
    await choose(page, 'input[name="nt-audience"][value="registered"]');
    assert.deepEqual(await checked('nt-audience'),['guest','registered']);
    await choose(page, 'input[name="nt-store"][value="rustore"]', false);
    assert.equal(await page.getAttribute('#nt-publish','title'),'Выберите магазин');
    await choose(page, 'input[name="nt-platform"][value="android"]', false);
    assert.equal(await page.isVisible('#nt-stores'),false);
    assert.equal(await page.isDisabled('#nt-publish'),false);
    await choose(page, 'input[name="nt-platform"][value="android"]');
    await choose(page, 'input[name="nt-store"][value="play"]');
    await choose(page, 'input[name="nt-store"][value="rustore"]');
    assert.deepEqual(await checked('nt-store'),['play','rustore']);
    for (const width of [1440,820,390]) {
      await page.setViewportSize({width,height:1100});
      assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),'chips fit at '+width);
      if (process.env.NOTIFICATIONS_UI_SCREENSHOTS) await page.locator('#nt-form').screenshot({path:fileURLToPath(new URL('../../../output/notification-audience-'+width+'.png',import.meta.url))});
    }
    assert.deepEqual(errors,[]);
  } finally { await browser.close();await app.close(); }
});

if (!process.argv.includes('--serve')) test('profile banners compose optional parts, preserve image ratios and move the following sections', { timeout: 90000 }, async t => {
  let chromium;
  try { ({ chromium } = createRequire(import.meta.url)('playwright')); } catch { t.skip('Playwright не найден (NODE_PATH)'); return; }
  const app = await preview();
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  try {
    const page = await browser.newPage({ reducedMotion: 'reduce', viewport: { width: 1440, height: 1100 } });
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.route('https://assets.example.test/**', route => {
      const tall = route.request().url().includes('tall');
      return route.fulfill({ contentType: 'image/svg+xml', body: '<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="'+(tall?1620:180)+'"><rect width="100%" height="100%" fill="#e8f2fe"/><circle cx="800" cy="90" r="150" fill="#0574f8"/><path d="M80 90h480" stroke="#0574f8" stroke-width="18" stroke-linecap="round"/></svg>' });
    });
    await page.goto(app.url + '/admin', {waitUntil:'domcontentloaded'});
    await page.click('[data-feature="notifications"]');
    await page.waitForSelector('#nt-history .nf-msg');
    await choose(page, 'input[name="nt-place"][value="profile"]');
    assert.equal(await page.isVisible('#nt-tabs [data-tab="profile"]'), true);
    assert.equal(await page.isVisible('#nt-tabs [data-tab="home"]'), false);
    assert.equal(await page.getAttribute('#nt-body', 'maxlength'), '1000');
    assert.match(await page.textContent('#nt-place-note'), /Под Premium/);
    assert.equal(await page.isDisabled('#nt-publish'), true);
    assert.equal(await page.locator('.ap-profile .pb').count(), 0, 'empty card takes no space');

    // A standalone button is content, with an explicit label and action.
    await page.check('#nt-profile-button');
    assert.equal(await page.getAttribute('#nt-publish', 'title'), 'Выберите действие для кнопки');
    await page.selectOption('#nt-action', 'tickets');
    assert.equal(await page.getAttribute('#nt-publish', 'title'), 'Добавьте текст кнопки');
    await page.fill('#nt-button', 'Продолжить подготовку');
    assert.equal(await page.isDisabled('#nt-publish'), false);
    assert.equal(await page.locator('.pb.only-button .pb-button').textContent(), 'Продолжить подготовку');
    const publish = async () => {
      const count = await page.locator('#nt-history .nf-msg').count();
      await page.click('#nt-publish');
      assert.match(await page.textContent('#nt-confirm-tags'), /В профиле/);
      await page.click('#nt-confirm-send');
      await page.waitForFunction(n => document.querySelectorAll('#nt-history .nf-msg').length === n + 1, count);
      return [...app.data.values()].filter(m => m?.kind === 'profile').sort((a,b) => b.createdAt-a.createdAt)[0];
    };
    const button = await publish();
    assert.equal(button.layout, 'standard');
    assert.equal(button.button, true);
    assert.equal(button.title, '');
    assert.equal(button.imageUrl, '');
    assert.equal(await page.locator('[data-nt-message="'+button.id+'"] strong').textContent(), button.buttonText);
    await page.click('[data-nt-copy="'+button.id+'"]');
    assert.equal(await page.isChecked('#nt-profile-button'), true);
    assert.equal(await page.inputValue('#nt-button'), button.buttonText);

    const setImage = async name => {
      if (await page.locator('#nt-drop [data-img="remove"]').count()) await page.click('#nt-drop [data-img="remove"]');
      page.once('dialog', dialog => dialog.accept('https://assets.example.test/'+name+'.svg'));
      await page.click('#nt-drop [data-img="url"]');
      await page.waitForFunction(() => document.querySelector('#nt-drop b').textContent.startsWith('1080 ×'));
      await page.locator('.pb img').evaluate(img => img.decode());
    };
    await setImage('short');
    assert.equal(await page.locator('.pb img').count(), 1);
    assert.equal(await page.locator('.pb .pb-button').count(), 1);
    const combined = await publish();
    assert.equal(combined.layout, 'standard', 'image plus button stays composed');
    assert.equal(combined.imageWidth, 1080);
    assert.equal(combined.imageHeight, 180);
    assert.equal(combined.button, true);
    await page.click('[data-nt-copy="'+combined.id+'"]');
    assert.equal(await page.isChecked('#nt-profile-button'), true);
    assert.match(await page.textContent('#nt-drop'), /1080 × 180/);

    // Text-only, picture-only and all parts use the same flowing card.
    await page.uncheck('#nt-profile-button');
    assert.equal(await page.locator('.pb-content').count(), 0, 'image-only has no empty text padding');
    const imageOnly = await publish();
    assert.equal(imageOnly.layout, 'image');
    assert.equal(imageOnly.button, false);
    await page.click('[data-nt-copy="'+imageOnly.id+'"]');
    assert.equal(await page.isChecked('#nt-profile-button'), false);
    await page.click('#nt-drop [data-img="remove"]');
    await page.fill('#nt-body', 'Короткая подсказка для подготовки.');
    assert.equal(await page.isDisabled('#nt-publish'), false);
    assert.equal(await page.locator('.pb p').textContent(), 'Короткая подсказка для подготовки.');
    assert.equal(await page.locator('.pb img,.pb .pb-button').count(), 0);
    await page.fill('#nt-title', 'Готовьтесь в удобном темпе');
    await page.fill('#nt-body', 'Разбирайте сложные ситуации и возвращайтесь к ошибкам. '.repeat(8));
    await page.check('#nt-profile-button');
    await page.fill('#nt-button', 'Открыть билеты');
    await setImage('short');
    const layout = () => page.evaluate(() => {
      const card = document.querySelector('.pb').getBoundingClientRect();
      const image = document.querySelector('.pb img').getBoundingClientRect();
      const premium = document.querySelector('.pr-premium').getBoundingClientRect();
      const next = document.querySelector('.pr-section').getBoundingClientRect();
      const scroller = document.querySelector('.ap-profile .ap-body');
      return { imageWidth: image.width, imageHeight: image.height, cardHeight: card.height, gapBefore: card.top-premium.bottom, gapAfter: next.top-card.bottom, scrollHeight: scroller.scrollHeight, clientHeight: scroller.clientHeight };
    });
    const short = await layout();
    assert.ok(Math.abs(short.imageHeight/short.imageWidth-1/6)<.01);
    assert.ok(short.gapBefore>=8 && short.gapAfter>=8, 'content has separate non-overlapping rows');
    await setImage('tall');
    const tall = await layout();
    assert.ok(Math.abs(tall.imageHeight/tall.imageWidth-1.5)<.01, 'portrait is not cropped or capped');
    assert.ok(tall.cardHeight>short.cardHeight+200, 'tall image grows the card');
    assert.ok(tall.gapAfter>=8 && tall.scrollHeight>tall.clientHeight, 'following content flows below the card');
    await page.locator('.ap-profile .ap-body').evaluate(el => { el.scrollTop=el.scrollHeight; });
    assert.equal(await page.locator('.pr-section').last().evaluate(el => {
      const b=el.getBoundingClientRect(),s=el.closest('.ap-body').getBoundingClientRect();return b.bottom<=s.bottom+1;
    }), true, 'bottom section remains reachable');

    await page.reload({waitUntil:"domcontentloaded"});
    await page.click('[data-feature="notifications"]');
    await page.waitForSelector('#nt-history .nf-msg');
    assert.equal(await page.isChecked('input[name="nt-place"][value="profile"]'), true);
    assert.equal(await page.isChecked('#nt-profile-button'), true);
    assert.equal(await page.inputValue('#nt-button'), 'Открыть билеты');
    // The in-app placement survives enabling push and remains distinct from home.
    await page.fill('#nt-body', 'Подготовка к экзамену каждый день');
    await choose(page, '#nt-push');
    await page.click('#nt-tabs [data-tab="profile"]');
    assert.equal(await page.locator('.ap-profile .pb').count(), 1);
    await page.click('#nt-publish');
    assert.match(await page.textContent('#nt-confirm-tags'), /Пуш.*В профиле/);
    await page.click('#nt-confirm-send');
    await page.waitForFunction(() => document.querySelectorAll('#nt-history .nf-msg').length === 7);
    const push = [...app.data.values()].find(m => m?.kind==='push' && m.inAppKind==='profile');
    assert.equal(push.imageWidth, 1080);
    assert.equal(push.imageHeight, 1620);
    await page.click('[data-nt-copy="'+push.id+'"]');
    assert.equal(await page.isChecked('input[name="nt-place"][value="profile"]'), true);
    await choose(page, '#nt-push', false);
    await page.click('#nt-tabs [data-tab="profile"]');
    for (const width of [1440,820,390]) {
      await page.setViewportSize({width,height:1100});
      assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),'profile editor fits at '+width);
      assert.equal(await page.locator('#nt-places label').count(),4);
      if (process.env.NOTIFICATIONS_UI_SCREENSHOTS) await page.locator('#notifications-view').screenshot({path:fileURLToPath(new URL('../../../output/notification-profile-'+width+'.png',import.meta.url))});
    }
    assert.deepEqual(errors, []);
  } finally { await browser.close(); await app.close(); }
});

if (!process.argv.includes('--serve')) test('payment buttons are independent of notifications and preview the saved choices', { timeout: 60000 }, async t => {
  let chromium;
  try { ({ chromium } = createRequire(import.meta.url)('playwright')); } catch { t.skip('Playwright не найден (NODE_PATH)'); return; }
  const browser = await chromium.launch({headless:true,executablePath:process.env.CHROME_PATH||'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
  const app = await preview({buttons:true});
  try {
    const page = await browser.newPage({viewport:{width:1800,height:870}});
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.setDefaultTimeout(6000);
    await page.goto(app.url + '/admin#paywall', {waitUntil:'domcontentloaded'});
    await page.waitForSelector('#pb-standard:enabled');
    const snap = async name => {
      if (process.env.PAYWALL_REVIEW) await page.screenshot({path:process.env.PAYWALL_REVIEW+'/'+name+'.png'});
    };
    const slot = (store, key) => `.pb-device[data-store="${store}"] [data-slot="${key}"]`;
    const standard = slot('googleplay','standard');
    const lava = slot('googleplay','lava');
    const phones = page.locator('.pb-phone:visible');
    const assertWide = async () => {
      assert.equal(await phones.count(), 3);
      assert.equal(await page.isVisible('.pb-store-tabs'), false);
      const rects = await phones.evaluateAll(items => items.map(item => item.getBoundingClientRect().toJSON()));
      assert.ok(rects.every((rect,index) => Math.abs(rect.top - rects[0].top) < 1 && rect.width > 180 &&
        (!index || rect.left > rects[index-1].right)), JSON.stringify(rects));
      assert.equal(await page.locator('.pb-device figcaption svg:visible').count(), 3);
    };
    await assertWide();
    assert.equal(await page.locator('.pb-stores svg').count(), 6);
    assert.equal(await page.inputValue('#pb-standard'), 'Оформить подписку');
    await page.fill('#pb-lava','  ');
    await page.locator('#pb-lava').blur();
    assert.equal(await page.isDisabled('#pb-save'),true);
    assert.match(await page.textContent('#pb-status'), /подпись кнопки 2/);
    await page.click('#pb-lava-reset');
    await page.selectOption('#pb-lava-action','platega');
    assert.equal(await page.inputValue('#pb-lava'), 'Оформить подписку в РФ');
    assert.equal(await page.textContent('#pb-legacy-provider'), 'Platega · СБП');
    assert.equal(await page.textContent('#pb-legacy-label'), ' · «Оформить подписку в РФ»');
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    const legacy = await (await page.request.get(app.url+'/api/paywall-buttons')).json();
    assert.equal(legacy.lava.action, 'platega');
    assert.equal(legacy.lava.label, await page.inputValue('#pb-lava'));
    const apple = await (await page.request.get(app.url+'/api/paywall-buttons?store=appstore')).json();
    assert.equal(apple.lava.action, 'platega');
    assert.equal(apple.lava.label, legacy.lava.label);
    assert.equal(apple.standard.label, await page.inputValue('#pb-standard'));
    await snap('buttons-wide');
    await page.selectOption('#pb-lava-action','lava');
    assert.equal(await page.textContent('#pb-legacy-provider'), 'Lava.top');
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    const restored = await (await page.request.get(app.url+'/api/paywall-buttons')).json();
    assert.equal(restored.lava.action, 'lava');
    assert.equal(restored.lava.label, legacy.lava.label);
    assert.ok(restored.revision > legacy.revision);
    await page.fill('#pb-lava','Подписка в РФ');
    assert.equal(await page.isDisabled('[name=standardStores][value=rustore]'), true);
    await page.check('[name=standardIcon][value=star]');
    await page.uncheck('[name=lavaStores][value=appstore]');
    assert.equal(await page.locator('.pb-action[data-slot=standard] svg:visible').count(), 2);
    assert.equal(await page.isVisible(slot('appstore','lava')), false);
    assert.equal(await page.isVisible(slot('rustore','standard')), false);
    assert.equal(await page.textContent(slot('rustore','lava')), 'Подписка в РФ');
    assert.equal(await page.isVisible(lava), true);
    await page.setViewportSize({width:1440,height:850});
    await assertWide();
    await snap('buttons-wide-compact');
    await page.setViewportSize({width:1220,height:850});
    assert.equal(await phones.count(), 1);
    assert.equal(await page.locator('.pb-store-tabs svg:visible').count(), 3);
    await page.check('[name=pb-preview-store][value=appstore]');
    assert.equal(await page.isVisible(slot('appstore','lava')), false);
    assert.equal(await page.isVisible(slot('appstore','standard')), true);
    await page.check('[name=pb-preview-store][value=rustore]');
    assert.equal(await page.isVisible(slot('rustore','standard')), false);
    assert.equal(await page.isVisible(slot('rustore','lava')), true);
    await page.check('[name=pb-preview-store][value=googleplay]');
    await page.click('#pb-lava-reset');
    await page.check('[name=standardIcon][value=none]');
    await page.check('[name=lavaStores][value=appstore]');
    const styles = await page.locator('.pb-action').evaluateAll(items => items.map(item => {
      const s = getComputedStyle(item);
      return [s.backgroundColor,s.color,s.borderRadius,s.height,s.width,s.font,s.border];
    }));
    assert.deepEqual(styles[0],styles[1]);
    assert.equal(styles[1][0],'rgb(255, 255, 255)');
    const select = id => page.check('input[name=lavaIcon][value='+id+']');
    const glyph = page.locator(lava + ' svg');
    assert.equal(await glyph.count(),1);
    await select('none');
    assert.equal(await glyph.count(),0);
    assert.equal(await page.isEnabled('#pb-save'),true);
    await select('card');
    assert.equal(await page.isDisabled('#pb-save'),true);
    const stale = await browser.newPage();
    await stale.goto(app.url + '/admin#paywall', {waitUntil:'domcontentloaded'});
    await stale.waitForSelector('#pb-standard:enabled');
    await select('none');
    await page.uncheck('#pb-standard-on');
    await page.click('#pb-lava-on');
    assert.ok(await page.isChecked('#pb-lava-on'));
    assert.match(await page.textContent('#pb-status'),/хотя бы одну/);
    await page.fill('#pb-lava','Оплатить картой');
    assert.equal(await page.isVisible(standard),false);
    assert.equal(await page.textContent(lava),'Оплатить картой');
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    await stale.fill('#pb-standard','Старый экран');
    await stale.click('#pb-save');
    await stale.waitForSelector('#pb-retry:visible',{timeout:5000});
    assert.match(await stale.textContent('#pb-status'),/другой вкладке/);
    await stale.click('#pb-retry');
    await stale.waitForSelector('#pb-standard:enabled');
    assert.equal(await stale.inputValue('#pb-lava'),'Оплатить картой');
    await stale.close();
    await page.reload({waitUntil:"domcontentloaded"});
    await page.waitForSelector('#pb-lava:enabled');
    assert.equal(await page.isChecked('#pb-standard-on'),false);
    assert.equal(await page.inputValue('#pb-lava'),'Оплатить картой');
    assert.equal(await glyph.count(),0);
    await snap('buttons-single');
    await select('wallet');
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    await page.reload({waitUntil:"domcontentloaded"});
    await page.waitForSelector('#pb-lava:enabled');
    assert.equal(await page.isChecked('[name=lavaIcon][value=wallet]'),true);
    assert.equal(await glyph.locator('path').getAttribute('d'), await page.locator('[name=lavaIcon]:checked + span path').getAttribute('d'));
    await page.check('#pb-standard-on');
    await page.uncheck('#pb-lava-on');
    assert.equal(await page.isDisabled('#pb-save'),true);
    assert.match(await page.textContent('#pb-status'),/RuStore/);
    await page.selectOption('#pb-standard-action','lava');
    await page.check('[name=standardStores][value=rustore]');
    await page.check('[name=standardIcon][value=bolt]');
    await page.fill('#pb-standard','Выбрать тариф');
    await page.click('#pb-lava-reset');
    assert.equal(await page.inputValue('#pb-lava'),'Оформить подписку в РФ');
    assert.equal(await page.textContent('#pb-legacy-label'), ' · «Выбрать тариф»');
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    await page.click('[data-feature="notifications"]');
    assert.equal(await page.locator('#nt-places input[value=paywall], #nt-tabs [data-tab=paywall]').count(),0);
    assert.equal(await page.isVisible('#pb-form'),false);
    await page.click('[data-feature="paywall"]');
    await page.waitForSelector('#pb-standard:enabled');
    assert.equal(await page.isVisible('#notifications-view'),false);
    assert.equal(await page.inputValue('#pb-standard'),'Выбрать тариф');
    await page.setViewportSize({width:390,height:844});
    assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
    await snap('buttons-narrow');
    await page.check('#pb-lava-on');
    await page.uncheck('[name=lavaStores][value=appstore]');
    await page.selectOption('#pb-lava-action','platega');
    assert.equal(await page.textContent(lava),'Оформить подписку в РФ');
    await page.selectOption('#pb-standard-action','link');
    assert.equal(await page.inputValue('#pb-standard'),'Выбрать тариф');
    await page.fill('#pb-standard-url','http://example.org');
    assert.equal(await page.locator('#pb-form').evaluate(form=>form.checkValidity()),false);
    await page.fill('#pb-standard-url','https://example.org/pay?a=1');
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    await page.reload({waitUntil:"domcontentloaded"});
    await page.waitForSelector('#pb-lava:enabled');
    assert.equal(await page.isChecked('[name=standardIcon][value=bolt]'),true);
    assert.equal(await page.isChecked('[name=standardStores][value=rustore]'),true);
    assert.equal(await page.inputValue('#pb-standard-url'),'https://example.org/pay?a=1');
    assert.equal(await page.inputValue('#pb-lava-action'),'platega');
    assert.equal(await page.isChecked('[name=lavaStores][value=appstore]'),false);
    await page.check('[name=pb-preview-store][value=appstore]');
    assert.equal(await page.isVisible(slot('appstore','lava')),false);
    assert.equal(await page.isVisible(slot('appstore','standard')),true);
    for (const width of [320, 390, 820, 1024, 1180, 1440, 2200]) {
      await page.setViewportSize({ width, height: 844 });
      assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1), 'fits at ' + width);
      if (width === 320 || width === 1180) {
        await page.locator('.pb-preview').scrollIntoViewIfNeeded();
        await snap('buttons-' + width);
      }
      if (width >= 1440) await assertWide();
      else assert.equal(await phones.count(), 1);
    }
    assert.deepEqual(errors,[]);
  } finally { await browser.close(); await app.close(); }
});

if (!process.argv.includes('--serve')) test('reserve preview keeps admin choices and removes duplicate SBP per store', {timeout:60000}, async t => {
  let chromium;
  try { ({ chromium } = createRequire(import.meta.url)('playwright')); } catch { t.skip('Playwright не найден (NODE_PATH)'); return; }
  const browser = await chromium.launch({headless:true,executablePath:process.env.CHROME_PATH||'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
  const app = await preview({buttons:true});
  try {
    const page = await browser.newPage({viewport:{width:1800,height:990}, reducedMotion:'reduce'});
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    page.setDefaultTimeout(6000);
    await page.goto(app.url + '/admin#paywall',{waitUntil:'domcontentloaded'});
    await page.waitForSelector('#pb-standard:enabled');
    assert.equal(await page.isVisible('#pb-standard-reserve'),false);
    await page.selectOption('#pb-standard-action','platega');
    await page.fill('#pb-standard','Оформить через Platega');
    await page.fill('#pb-lava','Оформить с картой РФ');
    await page.selectOption('#pb-lava-fallback','platega');
    await page.fill('#pb-lava-caption','  ');
    assert.ok(await page.isDisabled('#pb-save'));
    await page.fill('#pb-lava-caption','Оплатить через СБП');
    await page.check('#pb-android-sbp');
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    await page.reload({waitUntil:'domcontentloaded'});
    await page.waitForSelector('#pb-lava-caption:enabled');
    assert.equal(await page.isChecked('#pb-android-sbp'),true);
    assert.equal(await page.inputValue('#pb-lava-fallback'),'platega');
    assert.equal(await page.inputValue('#pb-lava-caption'),'Оплатить через СБП');
    const captions = store => page.locator('.pb-device[data-store="'+store+'"] .pb-action:visible span').allTextContents();
    assert.deepEqual(await captions('rustore'),['Оформить с картой РФ']);
    await page.selectOption('#pb-mode','down');
    assert.equal(await page.isDisabled('#pb-save'),true);
    for (const store of ['googleplay','appstore']) assert.deepEqual(await captions(store),['Оформить через Platega']);
    assert.deepEqual(await captions('rustore'),['Оплатить через СБП']);
    assert.equal(await page.textContent('#pb-legacy-provider'),'Platega · СБП');
    for (const width of [1800, 1280, 820, 390, 320]) {
      await page.setViewportSize({width,height:990});
      assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),'fits at '+width);
      if (process.env.PAYWALL_REVIEW && [1800,390].includes(width))
        await page.screenshot({path:process.env.PAYWALL_REVIEW+'/reserve-'+width+'.png', fullPage:true});
    }
    await page.setViewportSize({width:1800,height:990});
    await page.selectOption('#pb-mode','up');
    assert.equal(await page.textContent('#pb-legacy-provider'),'Lava.top');
    assert.deepEqual(await captions('googleplay'),['Оформить через Platega','Оформить с картой РФ']);
    await page.selectOption('#pb-lava-fallback','');
    await page.uncheck('#pb-android-sbp');
    assert.equal(await page.isVisible('#pb-mode'),false);
    await page.click('#pb-save');
    await page.waitForSelector('#pb-status:has-text("Сохранено")');
    await page.reload({waitUntil:'domcontentloaded'});
    await page.waitForSelector('#pb-lava:enabled');
    assert.equal(await page.inputValue('#pb-lava-fallback'),'');
    assert.equal(await page.isChecked('#pb-android-sbp'),false);
    await page.selectOption('#pb-lava-action','plans');
    assert.equal(await page.textContent('#pb-legacy-provider'),'Platega · СБП');
    assert.equal(await page.textContent('#pb-legacy-label'),' · «Оформить через Platega»');
    assert.deepEqual(errors,[]);
  } finally { await browser.close(); await app.close(); }
});
