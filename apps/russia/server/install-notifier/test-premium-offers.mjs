import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { storeProducts } from './store_products.js';
import { fixture, identity, request, session } from './fixture-account.mjs';
import { accountRead } from './account_state.js';
import { paywallMonitorPolicy, recordPaywallProbe } from './premium_offers.js';
import { tokenHash } from './user_auth.js';

const admin = (env, change, token = 'fixture-admin') =>
  worker.fetch(request('/api/admin/premium-offers', change, token), env);
const read = env => worker.fetch(request('/api/pay/catalog'), env);

test('offers start inactive, require admin and version every change independently', async () => {
  const { env, restart } = fixture();
  const publicResponse = await read(env);
  assert.equal(publicResponse.headers.get('Cache-Control'), 'no-store');
  const initial = await publicResponse.json();
  assert.equal(initial.tariffs.weekly.priceRub, 99);
  assert.equal(initial.tariffs.threeMonths.priceRub, 290);
  assert.deepEqual(initial.storeTrials, { appstore: false, googleplay: false });
  assert.deepEqual(initial.nativeQuarter, { appstore: 'legacy', googleplay: 'legacy' });
  assert.equal(initial.settings, undefined);
  const draft = { operation: 'save_promotion', revision: 0, priceRub: 250 };
  assert.equal((await admin(env, draft, null)).status, 401);
  assert.equal((await admin(env, draft, await session(env))).status, 401);
  assert.equal((await admin(env, {...draft, priceRub: 370})).status, 400);
  const results = await Promise.all([admin(env, draft), admin(env, draft)]);
  assert.deepEqual(results.map(r => r.status).sort(), [200, 409]);
  assert.deepEqual(await (await read(env)).json(), initial);
  const change = async (operation, revision, fields) => {
    const response = await admin(env, { operation, revision, ...fields });
    assert.equal(response.status, 200);
    return (await response.json()).catalog;
  };
  assert.equal((await change('activate_sbp', 1, { mode:'standard' })).tariffs.threeMonths.priceRub, 370);
  assert.equal((await change('activate_sbp', 2, { mode:'promotion' })).tariffs.threeMonths.priceRub, 250);
  assert.equal((await change('save_promotion', 3, { priceRub:200 })).tariffs.threeMonths.priceRub, 250);
  const apple = await change('set_store', 4, { store:'appstore', mode:'standard', trial:true });
  assert.deepEqual(apple.storeTrials, {appstore:true, googleplay:false});
  assert.deepEqual(apple.nativeQuarter, {appstore:'standard', googleplay:'legacy'});
  restart('premium-offers');
  assert.deepEqual(await (await read(env)).json(), apple);
  const former = await change('activate_sbp', 5, {mode:'legacy'});
  assert.deepEqual(former.tariffs, initial.tariffs);
});

test('checkout binds the quoted price, legacy protocol and in-flight orders to distinct terms', async () => {
  const { env } = fixture();
  const payments = new Map();
  const original = globalThis.fetch;
  globalThis.fetch = async (url, init) => {
    if (url === 'https://app.platega.io/transaction/process') {
      const data = JSON.parse(init.body);
      const transactionId = crypto.randomUUID();
      payments.set(transactionId, { ...data, status: 'PENDING' });
      return Response.json({ transactionId, url:'https://pay.platega.io/' + transactionId });
    }
    return Response.json(payments.get(String(url).split('/').at(-1)));
  };
  try {
    const oldId = 'google_old', modernId = 'google_new';
    const oldToken = await session(env, oldId), token = await session(env, modernId);
    const body = { email:'a@example.invalid', method:'sbp', tier:'threeMonths', checkout:'sbp' };
    const quote = expectedPriceRub => ({ catalogVersion:1, expectedPriceRub });
    const pay = (token, fields = {}) => worker.fetch(request('/api/user/pay-intent', {...body, ...fields}, token), env);
    const switchMode = (revision, mode) => admin(env, { operation:'activate_sbp', revision, mode });
    assert.equal((await switchMode(0, 'standard')).status, 200);
    const stale = await pay(token, quote(290));
    assert.equal(stale.status, 409);
    assert.equal((await stale.json()).catalog.tariffs.threeMonths.priceRub, 370);
    assert.equal((await pay(token, {expectedPriceRub:1})).status, 400);
    assert.equal((await pay(token, {tier:'__proto__'})).status, 400);
    assert.equal((await pay(token, {method:'constructor'})).status, 400);
    assert.equal(payments.size, 0);
    assert.equal((await pay(oldToken)).status, 200);
    const order = await (await pay(token, quote(370))).json();
    assert.ok(order.url);
    assert.deepEqual([...payments.values()].map(tx => tx.paymentDetails.amount), [290, 370]);
    assert.equal((await switchMode(1, 'promotion')).status, 200);
    const pending = await pay(token, quote(290));
    assert.equal(pending.status, 409);
    const conflict = await pending.json();
    assert.equal(conflict.code, 'pending_order');
    assert.equal(conflict.amount, 370);
    assert.equal(conflict.url, undefined);
    const check = () => worker.fetch(request('/api/user/pay-check', { catalogVersion:1, current:true }, token), env);
    const resumed = await (await check()).json();
    assert.equal(resumed.amount, 370);
    assert.equal(resumed.tier, 'threeMonths');
    assert.equal(resumed.url, order.url);
    const oldResume = await (await worker.fetch(request('/api/user/pay-check', {current:true}, token), env)).json();
    assert.equal(oldResume.status, 'pending');
    assert.equal(oldResume.url, undefined);
    assert.equal((await pay(token)).status, 409);
    assert.equal(payments.size, 2);
    const tx = [...payments.values()].at(-1);
    tx.status = 'CONFIRMED';
    assert.equal((await (await check()).json()).status, 'confirmed');
    const ledger = JSON.parse(await accountRead(env, modernId, 'payment_ledger:'+order.order));
    assert.equal(ledger.days, 90);
    assert.equal(ledger.amount, 370);
    const newDiscounted = await (await pay(token, quote(290))).json();
    assert.ok(newDiscounted.url);
    assert.deepEqual([...payments.values()].map(tx => tx.paymentDetails.amount), [290,370,290]);
    for (const [tier, rub, days, suffix] of [['monthly', 145, 30, '1month'], ['sixMonths', 690, 180, '6months']]) {
      assert.equal(storeProducts.googleplay['ru.pdd.pddapp.sub.' + suffix], tier);
      assert.equal(storeProducts.appstore['ru.pdd.pddApp.sub.' + suffix], tier);
      const id = 'google_' + tier;
      const buyer = await session(env, id);
      assert.equal((await pay(buyer, {tier})).status, 400);
      assert.equal((await pay(buyer, {tier, ...quote(99)})).status, 409);
      const created = await (await pay(buyer, {tier, ...quote(rub)})).json();
      assert.ok(created.url);
      const payment = [...payments.values()].at(-1);
      assert.equal(payment.paymentDetails.amount, rub);
      payment.status = 'CONFIRMED';
      const result = await worker.fetch(request('/api/user/pay-check', {catalogVersion:1, current:true}, buyer), env);
      assert.equal((await result.json()).status, 'confirmed');
      const record = JSON.parse(await accountRead(env, id, 'payment_ledger:' + created.order));
      assert.deepEqual([record.tier, record.days, record.amount], [tier, days, rub]);
    }
  } finally { globalThis.fetch = original; }
});

test('lead checks price and a failed catalog read cannot silently charge a different price', async () => {
  const { env } = fixture();
  await admin(env, {operation:'activate_sbp', revision:0, mode:'standard'});
  const lead = fields => worker.fetch(request('/api/pay/lead', { email:'a@example.invalid', tier:'threeMonths', ...fields }), env);
  assert.equal((await lead({catalogVersion:1,expectedPriceRub:290})).status, 409);
  assert.equal(await env.INSTALLS.get('pay_lead:a@example.invalid'), null);
  assert.equal((await lead({catalogVersion:1,expectedPriceRub:370})).status, 200);
  assert.equal(JSON.parse(await env.INSTALLS.get('pay_lead:a@example.invalid')).priceRub, 370);
  const get = env.ACCOUNTS.get;
  env.ACCOUNTS.get = id => id === 'premium-offers'
    ? { fetch: async () => Response.json({error:'unavailable'}, {status:503}) } : get(id);
  assert.equal((await read(env)).status, 503);
  assert.equal((await lead({ catalogVersion:1, expectedPriceRub:370 })).status, 503);
  assert.equal((await lead({})).status, 200);
  assert.equal(JSON.parse(await env.INSTALLS.get('pay_lead:a@example.invalid')).priceRub, 290);
});

test('SBP trial lookup is admin-only, read-only and returns only validated merchant limits', async t => {
  const { env } = fixture();
  const url = '/api/admin/premium-offers/sbp-trial';
  const get = (token, body) => worker.fetch(request(url, body, token), env);
  const good = { trialSupported:true, maxTrialPeriodDays:3, minTrialAmount:0 };
  let provider = () => Response.json({ ...good, privateProviderField:'unused' });
  env.PLATEGA_API = 'https://unrelated.invalid';
  const probe = t.mock.method(globalThis, 'fetch', async (target, opts) => {
    assert.equal(target, 'https://app.platega.io/subscription/trial-supported');
    assert.equal(opts.method, 'GET');
    assert.equal(opts.redirect, 'manual');
    assert.ok(opts.signal instanceof AbortSignal);
    assert.equal(opts.headers['X-MerchantId'], env.PLATEGA_MERCHANT_ID);
    assert.equal(opts.headers['X-Secret'], env.PLATEGA_SECRET);
    return provider();
  });
  const token = 'fixture-admin';
  const before = await (await admin(env)).json();
  assert.equal((await get(null)).status,401);
  assert.equal((await get(await session(env))).status,401);
  assert.equal((await get(token, {})).status,405);
  const secret = env.PLATEGA_SECRET;
  delete env.PLATEGA_SECRET;
  assert.equal((await get(token)).status,503);
  env.PLATEGA_SECRET = secret;
  assert.equal(probe.mock.callCount(),0);
  const allowed = await get(token);
  assert.equal(allowed.headers.get('Cache-Control'),'no-store');
  assert.deepEqual(await allowed.json(),good);
  provider = () => Response.json({trialSupported:false, maxTrialPeriodDays:0, minTrialAmount:0});
  assert.equal((await (await get(token)).json()).trialSupported,false);
  provider = () => Response.json({...good,minTrialAmount:1.25});
  assert.equal((await (await get(token)).json()).minTrialAmount,1.25);
  for (const [reason, providerStatus, reply] of [
    ['invalid_response', null, () => Response.json({ ...good,trialSupported:'true' })],
    ['invalid_response', null, () => Response.json({ ...good,maxTrialPeriodDays:3.5 })],
    ['invalid_response', null, () => Response.json({ ...good,minTrialAmount:0.001 })],
    ['invalid_response', null, () => Response.json({ ...good,minTrialAmount:-1 })],
    ['invalid_response', null, () => Response.json({ trialSupported:true })],
    ['provider_http', 302, () => Response.redirect('https://unrelated.invalid/',302)],
    ['provider_http', 403, () => new Response('private error', {status:403})],
    ['provider_http', 502, () => new Response('private error', {status:502})],
    ['invalid_response', null, () => new Response('not JSON')],
    ['network', null, () => { throw new Error('private provider error'); }],
  ]) {
    provider = reply;
    const res = await get(token);
    assert.equal(res.status,503);
    assert.deepEqual(await res.json(),{error:'sbp_trial_unavailable',reason,...(providerStatus ? {providerStatus} : {})});
  }
  assert.deepEqual(await (await admin(env)).json(),before);
});

test('paywall controls require admin, reject empty combinations, isolate prices and serialize changes', async () => {
  const { env, restart } = fixture();
  const edit = (change, token = 'fixture-admin') =>
    worker.fetch(request('/api/admin/paywall-buttons', change, token), env);
  const view = () => worker.fetch(new Request('https://fixture.invalid/api/paywall-buttons?store=googleplay'), env);
  const defaults = { revision: 0, standard: { enabled:true, label:'Оформить подписку' }, lava: { enabled:true, label:'Оформить подписку в РФ' } };
  const original = await (await admin(env)).json();
  assert.equal((await edit(undefined, null)).status, 401);
  assert.equal((await edit(defaults, await session(env))).status, 401);
  assert.equal((await worker.fetch(request('/api/paywall-buttons', defaults), env)).status, 405);
  const initial = await view();
  assert.equal(initial.headers.get('Cache-Control'), 'no-store');
  assert.deepEqual(await initial.json(), {
    revision:1, standard:{...defaults.standard,action:'plans'}, lava:{...defaults.lava,action:'lava'},
  });
  const off = { enabled:false, label:'Позже' };
  assert.equal((await edit({ ...defaults, standard:off, lava:off })).status, 400);
  for (const lava of [null, {enabled:1,label:'Да'}, {enabled:true,label:'x'.repeat(37)},
    {enabled:true,label:''}, {enabled:true,label:'  '},
    { enabled:true,label:'Оплата\nздесь' }, { enabled:true,label:'\u200B' }]) {
    assert.equal((await edit({ ...defaults, lava })).status, 400);
  }
  const change = { ...defaults, standard:off, lava:{enabled:true,label:' Картой ',url:'https://example.invalid'} };
  const concurrent = await Promise.all([edit(change),edit(change)]);
  assert.deepEqual(concurrent.map(r => r.status).sort(), [200,409]);
  restart('paywall-buttons');
  const after = { revision:1, standard:off, lava:{enabled:true,label:'Картой',icon:'card'} };
  assert.deepEqual(await (await view()).json(), {
    revision:2, standard:{...off, action:'plans'}, lava:{...after.lava, action:'lava'},
  });
  assert.deepEqual(await (await edit()).json(), after);
  assert.equal((await edit({...defaults,revision:1,lava:off})).status, 400);
  assert.equal((await edit({...defaults,revision:1})).status, 200);
  for (const icon of [null,'invalid',{},'https://example.invalid/icon']) {
    assert.equal((await edit({...defaults,revision:2,lava:{...off,icon}})).status,400);
  }
  let revision = 2;
  for (const icon of ['wallet','star','bolt','card','none']) {
    const result = await edit({...defaults,revision:revision++,lava:{...defaults.lava,icon}});
    assert.equal(result.status,200);
    assert.equal((await (await view()).json()).lava.icon,icon);
  }
  assert.equal((await (await edit({...defaults,revision})).json()).lava.icon,'none');
  assert.deepEqual(await (await admin(env)).json(), original);
});

test('admin can change each action and only save safe HTTPS destinations',async()=>{
  const {env}=fixture();
  const save=(button,revision=0)=>worker.fetch(request('/api/admin/paywall-buttons',{
    revision, standard:{enabled:true,label:'Plans',action:'lava'}, lava:{enabled:true,label:'More',...button}
  },'fixture-admin'),env);
  for(const url of ['javascript:void(0)','http://example.org','https://test@example.org','https://',null]){
    assert.equal((await save({action:'link',url})).status,400);
  }
  assert.equal((await save({action:'unknown'})).status,400);
  const url='https://example.org/pay?a=1';
  const saved=await (await save({action:'link',url})).json();
  assert.equal(saved.standard.action,'lava');
  assert.equal(saved.lava.url,url);
  assert.equal((await (await save({},1)).json()).lava.url,url);
  const changed=await (await save({action:'platega',url},2)).json();
  assert.equal(changed.lava.action,'platega');
  assert.equal(changed.lava.url,undefined);
});

test('mobile paywall scopes both slots and serves the selected provider to unscoped clients', async () => {
  const { env, restart } = fixture();
  const read = (store = null) => worker.fetch(new Request('https://fixture.invalid/api/paywall-buttons' +
    (store === null ? '' : '?store=' + store)), env);
  const save = (standard, lava, revision = 0) => worker.fetch(request('/api/admin/paywall-buttons',
    { revision, standard, lava }, 'fixture-admin'), env);
  const initial = await read('rustore');
  assert.equal(initial.headers.get('Cache-Control'), 'no-store');
  assert.equal((await initial.json()).standard.enabled, false);
  assert.equal((await read('unknown')).status, 400);
  const first = { enabled:true, label:'В магазине', action:'plans', icon:'star', stores:['googleplay','appstore'] };
  const second = { enabled:true, label:'Картой', action:'lava', icon:'wallet', stores:['rustore','googleplay'] };
  for (const stores of [null, [], ['googleplay','googleplay'], ['web'], ['rustore'], 'appstore']) {
    assert.equal((await save({ ...first, stores }, second)).status, 400);
  }
  assert.equal((await save({ ...first, icon:'bad' }, second)).status, 400);
  assert.equal((await save(first, { ...second, enabled:false })).status, 400);
  assert.equal((await save(first, second)).status, 200);
  restart('paywall-buttons');
  for (const [store, showFirst, showSecond] of [
    ['appstore',true,false], ['rustore',false,true], ['googleplay',true,true],
  ]) {
    const data = await (await read(store)).json();
    assert.equal(data.standard.enabled, showFirst);
    assert.equal(data.lava.enabled, showSecond);
    assert.equal(data.standard.icon, 'star');
    assert.equal(data.lava.icon, 'wallet');
  }
  const legacy = await (await read()).json();
  assert.equal(legacy.revision, 4);
  assert.equal(legacy.standard.enabled, false);
  assert.deepEqual(legacy.lava, { enabled:true, action:'lava', label:'Картой', icon:'wallet' });
  const oldEdit = await save({ enabled:true, label:'Тарифы' }, { enabled:true, label:'Подписка' }, 1);
  assert.deepEqual((await oldEdit.json()).standard, { ...first, label:'Тарифы' });
  assert.equal((await save(first, { ...second, action:'platega' }, 2)).status, 200);
  assert.equal((await (await read('rustore')).json()).lava.action, 'platega');
  assert.deepEqual((await (await read()).json()).lava, { enabled:true, action:'platega', label:'Картой', icon:'wallet' });
});

test('legacy iOS/Android replace cached Lava with Platega and keep the admin caption and icon', async () => {
  const { env, states } = fixture();
  const get = async path => (await worker.fetch(request(path, undefined, 'fixture-admin'), env)).json();
  const path = '/api/paywall-buttons';
  const editor = '/api/admin/paywall-buttons';
  await get(path);
  const storage = states.get('paywall-buttons');
  const previous = {
    revision: 16,
    standard: { enabled:true, label:'', action:'plans', stores:['googleplay','appstore'] },
    lava: { enabled:true, label:'Оформить подписку в РФ', icon:'star', action:'platega' },
  };
  await storage.put('paywall-buttons', previous);
  const admin = await get(editor);
  assert.equal(admin.standard.label, 'Оформить подписку');
  assert.equal(admin.revision, 16);
  assert.deepEqual(await storage.get('paywall-buttons'), previous);
  for (const store of ['appstore','googleplay','rustore']) {
    const data = await get(path + '?store=' + store);
    assert.equal(data.standard.label, admin.standard.label);
    assert.equal(data.lava.label, admin.lava.label);
    assert.equal(data.lava.action, 'platega');
    assert.ok(data.revision > 16);
  }
  const old = await get(path);
  assert.ok(old.revision > 18);
  assert.equal(old.standard.enabled, false);
  assert.deepEqual(old.lava, { enabled:true, action:'platega', label:admin.lava.label, icon:'star' });
  const change = { ...admin, lava:{ ...admin.lava, label:'Подписаться сегодня' } };
  assert.equal((await worker.fetch(request(editor, change, 'fixture-admin'), env)).status, 200);
  const updated = await get(path);
  assert.ok(updated.revision > old.revision);
  assert.equal(updated.lava.label, change.lava.label);
  assert.equal((await get(path + '?store=appstore')).lava.label, change.lava.label);
  const onlyFirst = {
    revision:17, standard:{enabled:true,action:'lava',label:'Первый способ',icon:'bolt',stores:['googleplay','appstore','rustore']},
    lava:{...change.lava, enabled:false},
  };
  assert.equal((await worker.fetch(request(editor, onlyFirst, 'fixture-admin'), env)).status, 200);
  assert.deepEqual((await get(path)).lava, { enabled:true, action:'lava', label:'Первый способ', icon:'bolt' });
});

test('legacy payment follows manual switches in both slots independently of the store filters', async () => {
  const { env, restart } = fixture();
  const first = { enabled:true, label:'Первая', action:'platega', icon:'bolt' };
  const second = { enabled:true, label:'Вторая', action:'lava', icon:'star' };
  let revision = 0, seen = -1;
  for (const [standard, lava, action, source] of [
    [first, second, 'lava', second],
    [first, {...second,action:'platega'}, 'platega', second],
    [first, {...second,enabled:false}, 'platega', first],
    [first, {...second,action:'plans',stores:['appstore']}, 'platega', first],
    [first, {...second,action:'link',url:'https://example.org'}, 'platega', first],
    [{...first,action:'lava'}, {...second,action:'platega',stores:['rustore']}, 'platega', second],
    [{...first,action:'plans'}, second, 'lava', second],
  ]) {
    const save = await worker.fetch(request('/api/admin/paywall-buttons',
      {standard, lava, revision:revision++}, 'fixture-admin'), env);
    assert.equal(save.status, 200);
    restart('paywall-buttons');
    const data = await (await worker.fetch(request('/api/paywall-buttons'), env)).json();
    assert.ok(data.revision > seen);
    seen = data.revision;
    assert.equal(data.standard.enabled,false);
    assert.deepEqual(data.lava,{enabled:true,action,label:source.label,icon:source.icon});
  }
});

test('backup is opt-in, validated, preserved by older editors and removable during an outage', async () => {
  const { env } = fixture();
  const adminPath = '/api/admin/paywall-buttons';
  const save = change => worker.fetch(request(adminPath, change, 'fixture-admin'), env);
  const view = async () => (await worker.fetch(request('/api/paywall-buttons?store=rustore'), env)).json();
  const item = { action: 'lava', enabled: true, label: 'Картой' };
  const disabled = { ...item, enabled:false };
  const fallback = { action:'platega', label:'СБП' };
  const change = { revision:0, standard:{...item, fallback}, lava:disabled };
  for (const bad of [{ action:'link', label:'СБП' }, {...fallback, url:'https://example.org'},
    {...fallback,label:' '}, {...fallback,label:'a'.repeat(37)}, 'platega', true]) {
    assert.equal((await save({...change, standard:{...item,fallback:bad}})).status,400);
  }
  assert.equal((await save({...change, standard:{...item,action:'platega',fallback}})).status,400);
  const now = Date.now();
  await recordPaywallProbe(env,now,false,false);
  await recordPaywallProbe(env,now+300000,false,false);
  assert.equal((await view()).lava.action,'lava');
  const secret = env.PLATEGA_SECRET;
  delete env.PLATEGA_SECRET;
  assert.equal((await save(change)).status,400);
  env.PLATEGA_SECRET = secret;
  assert.equal((await save(change)).status,200);
  assert.equal((await view()).standard.action,'platega');
  assert.equal((await save({revision:1,standard:item,lava:disabled})).status,200);
  assert.equal((await view()).standard.action,'platega');
  assert.equal((await save({revision:2,standard:{...item,fallback:null},lava:disabled})).status,200);
  assert.equal((await view()).standard.action,'lava');
});

function androidCheckout(t) {
  const { env, restart } = fixture();
  env.LAVA_API_KEY = crypto.randomUUID();
  const orders = new Map();
  t.mock.method(globalThis, 'fetch', async (url, init) => {
    if (url === 'https://app.platega.io/transaction/process') {
      const transactionId = crypto.randomUUID();
      orders.set(transactionId, { ...JSON.parse(init.body), status:'PENDING' });
      return Response.json({ transactionId, url:'https://pay.platega.io/' + transactionId });
    }
    const tx = orders.get(String(url).split('/').at(-1));
    assert.ok(tx, 'only simulated Platega operations are expected');
    return Response.json(tx);
  });
  const save = (revision, fields = {}) => worker.fetch(request('/api/admin/paywall-buttons', {
    revision, standard:{ enabled:true, action:'plans', label:'В магазине', stores:['googleplay','appstore'] },
    lava:{ enabled:true, action:'lava', label:'Картой', fallback:{ action:'platega', label:'СБП' } },
    ...fields,
  }, 'fixture-admin'), env);
  async function pay(id, fields = {}) {
    if (id !== 'google_missing' && !await env.INSTALLS.get('user:' + id)) {
      await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
    }
    const body = { email:'buyer@example.invalid', tier:'threeMonths', method:'sbp',
      client:'android', ...fields };
    const res = await worker.fetch(request('/api/user/pay-intent', body, await session(env, id)), env);
    assert.equal(res.status, 200);
    const data = await res.json();
    if (!data.order) assert.equal(res.headers.get('cache-control'), 'no-store');
    return data;
  }
  async function lava(id, fields) {
    const count = orders.size;
    const data = await pay(id, fields);
    assert.deepEqual(data, { ok:true, available:true, url:data.url });
    assert.match(data.url, /^https:\/\/pdd-drive\.app\/lava\/#from=android&match=[a-f0-9]{32}\.[a-f0-9]{64}$/);
    const [salt, hash] = data.url.split('match=')[1].split('.');
    assert.equal(hash, await tokenHash(salt + ':' + id));
    assert.equal(orders.size, count);
    assert.equal(await accountRead(env, id, 'pay_intent:' + id), null);
    return data.url;
  }
  return { env, restart, orders, save, pay, lava };
}

test('old Android routing is opt-in, survives older editors, and respects the effective store buttons', async t => {
  const { env, restart, orders, save, pay, lava } = androidCheckout(t);
  await recordPaywallProbe(env, Date.now(), true, false, true);
  assert.ok((await pay('google_default')).order);
  for (const value of ['false', 1, null]) assert.equal((await save(0, { routeAndroidSbp:value })).status, 400);
  assert.equal((await save(0, { routeAndroidSbp:true })).status, 200);
  assert.equal((await save(0, { routeAndroidSbp:false })).status, 409);
  const stores = { enabled:true, action:'platega', label:'СБП', stores:['googleplay'] };
  const edit = await save(1, { standard:stores });
  assert.equal((await edit.json()).routeAndroidSbp, true);
  restart('paywall-buttons');
  const mobile = await (await worker.fetch(request('/api/paywall-buttons?store=rustore'), env)).json();
  assert.equal(mobile.routeAndroidSbp, undefined);
  const id = 'google_rustore';
  const url = await lava(id, { installStore:'RuStore', catalogVersion:1, expectedPriceRub:290 });
  assert.notEqual(await lava(id, { source:'RuStore' }), url);
  await lava('google_unscoped');
  assert.equal(orders.size, 1);
  assert.ok((await pay('google_play', { installStore:'Google Play' })).order);
  assert.ok((await pay('google_web', { client:'web', checkout:'sbp' })).order);
  assert.equal((await save(2, { routeAndroidSbp:false })).status, 200);
  assert.ok((await pay('google_off', { installStore:'RuStore' })).order);
  assert.equal(orders.size, 4);
  const onlyRu = { enabled:true, action:'lava', label:'Картой', stores:['rustore'] };
  assert.equal((await save(3, { routeAndroidSbp:true, lava:onlyRu })).status, 200);
  assert.ok((await pay('google_hidden', { store:'googleplay' })).order);
  await lava('google_visible', { store:'rustore' });
  assert.ok((await pay('google_missing', { installStore:'RuStore' })).order);
  const active = identity('google_prepaid');
  active.entitlements = {web:{expiresAt:new Date(Date.now()+86400000).toISOString()}};
  await env.INSTALLS.put('user:' + active.id, JSON.stringify(active));
  assert.ok((await pay(active.id, { installStore:'RuStore' })).order);
  const get = env.ACCOUNTS.get;
  env.ACCOUNTS.get = id => id === 'paywall-buttons'
    ? { fetch: async () => Response.json({ error:'unavailable' }, { status:503 }) } : get(id);
  assert.ok((await pay('google_no_settings', { store:'rustore' })).order);
});

test('existing RuStore Lava with a backup upgrades once on a good probe and never overrides a manual opt-out', async t => {
  const { env, restart, save, lava, pay } = androidCheckout(t);
  const read = async () => (await worker.fetch(request('/api/admin/paywall-buttons', undefined, 'fixture-admin'), env)).json();
  assert.equal((await paywallMonitorPolicy(env)).android, false);
  assert.equal((await save(0)).status, 200);
  const original = await read();
  assert.equal(original.routeAndroidSbp, undefined);
  assert.equal((await paywallMonitorPolicy(env)).android, true);
  const now = Date.now();
  await recordPaywallProbe(env, now - 900000, true, false, false);
  assert.equal((await read()).revision, 1);
  await recordPaywallProbe(env, now - 600000, true, false, true);
  restart('paywall-buttons');
  const upgraded = await read();
  assert.equal(upgraded.routeAndroidSbp, true);
  assert.equal(upgraded.revision, 2);
  assert.deepEqual(upgraded.lava, original.lava);
  await lava('google_migrated', { installStore:'RuStore' });
  assert.equal((await save(1, { routeAndroidSbp:false })).status, 409);
  await recordPaywallProbe(env, now - 300000, true, false, true);
  assert.equal((await read()).revision, 2);
  assert.equal((await save(2, { routeAndroidSbp:false })).status, 200);
  assert.equal((await save(3)).status, 200);
  await recordPaywallProbe(env, now, true, false, true);
  assert.equal((await read()).routeAndroidSbp, false);
  assert.equal((await paywallMonitorPolicy(env)).android, false);
  assert.ok((await pay('google_opted_out', { installStore:'RuStore' })).order);
});

test('a working catalog alone cannot divert older Android away from SBP', async t => {
  const { env, save, pay } = androidCheckout(t);
  assert.equal((await save(0, { routeAndroidSbp:true })).status, 200);
  const now = Date.now();
  await recordPaywallProbe(env, now - 300000, true, false);
  assert.ok((await pay('google_unchecked_page', { installStore:'RuStore' })).order);
  await recordPaywallProbe(env, now, true, false, false);
  assert.ok((await pay('google_failed_page', { installStore:'RuStore' })).order);
});

test('legacy Android retains SBP when Lava is unavailable and can settle its original order after recovery', async t => {
  const { env, orders, save, pay, lava } = androidCheckout(t);
  assert.equal((await save(0, { routeAndroidSbp:true })).status, 200);
  const now = Date.now();
  assert.ok((await pay('google_unknown')).order);
  await recordPaywallProbe(env, now - 3600000, true, false, true);
  assert.ok((await pay('google_stale')).order);
  await recordPaywallProbe(env, now - 900000, false, false);
  await recordPaywallProbe(env, now - 600000, false, false);
  const id = 'google_pending', fields = { installStore:'RuStore' };
  const pending = await pay(id, fields);
  assert.ok(pending.order);
  await recordPaywallProbe(env, now - 300000, true, false, true);
  assert.ok((await pay('google_recovering')).order);
  await recordPaywallProbe(env, now, true, false, true);
  await lava('google_recovered', fields);
  assert.deepEqual(await pay(id, fields), pending);
  assert.equal(orders.size, 4);
  orders.get(pending.url.split('/').at(-1)).status = 'CONFIRMED';
  const check = await worker.fetch(request('/api/user/pay-check', { order:pending.order }, await session(env, id)), env);
  assert.equal((await check.json()).status, 'confirmed');
  assert.equal(JSON.parse(await accountRead(env, id, 'payment_ledger:' + pending.order)).days, 90);
  delete env.LAVA_API_KEY;
  assert.ok((await pay('google_no_key', fields)).order);
});

test('browser SBP validates identity and binds its short session to checkout, owner and price', async () => {
  const {env} = fixture();
  const original = globalThis.fetch;
  const origin = 'https://pdd-drive.app';
  function web(path, data, token, from = origin) {
    const req = request(path, data, token, {origin: from, 'x-pdd-checkout':'sbp'});
    req.headers.delete('x-install-secret');
    return worker.fetch(req, env);
  }
  let charge;
  globalThis.fetch = async (url, init) => {
    if (String(url).includes('tokeninfo')) return Response.json({aud:'513938972930-a7sh1di6odgf77ijltu31lvpuhijcis1.apps.googleusercontent.com',sub:'123',expires_in:3600,email:'test@example.com',email_verified:true});
    if (String(url).includes('googleapis.com')) return Response.json({sub:'123',name:'Test',email_verified:true});
    if (url === 'https://app.platega.io/transaction/process') {
      charge = {...JSON.parse(init.body),status:'PENDING',transactionId:crypto.randomUUID()};
      return Response.json({transactionId:charge.transactionId,url:'https://pay.platega.io/'+charge.transactionId});
    }
    if (charge && String(url).endsWith(charge.transactionId)) return Response.json(charge);
    throw new Error('unexpected route');
  };
  try {
    const login = {provider:'google',credential:'test-access-token'};
    assert.equal((await web('/api/auth/session',login,null,'https://example.invalid')).status,403);
    assert.equal((await web('/api/auth/session',{provider:'unknown'})).status,400);
    const result = await web('/api/auth/session',login);
    assert.equal(result.status,200);
    const {token,expiresAt,user} = await result.json();
    assert.equal(user.id,'google_123');
    assert.ok(Date.parse(expiresAt)-Date.now() <= 3600000);
    const sync='/api/user/sync', check='/api/user/pay-check', intent='/api/user/pay-intent';
    assert.equal((await web('/api/user/delete',{},token)).status,403);
    assert.equal((await web('/api/user/purchase',{},token)).status,403);
    assert.equal((await web('/api/user/status',undefined,await session(env))).status,401);
    assert.equal((await worker.fetch(request(check,{current:true},token),env)).status,401);
    assert.equal((await web(sync,{id:'google_other'},token)).status,403);
    assert.equal((await web(sync,{id:user.id},token)).status,200);
    const body = {tier:'sixMonths',email:'test@example.com',method:'sbp',catalogVersion:1,expectedPriceRub:690};
    assert.equal((await web(intent,{...body,expectedPriceRub:145},token)).status,409);
    assert.equal(charge,undefined);
    const order = await (await web(intent,body,token)).json();
    assert.ok(order.url);
    assert.equal(charge.paymentDetails.amount,690);
    charge.status = 'CONFIRMED';
    const settled = await (await web(check,{order:order.order,catalogVersion:1},token)).json();
    assert.equal(settled.status,'confirmed');
    assert.equal(settled.tier,'sixMonths');
    assert.equal((await (await web('/api/user/status',undefined,token)).json()).isPremium,true);
    assert.equal((await web('/api/auth/logout',undefined,token)).status,403);
    assert.equal((await web('/api/auth/logout',{},token)).status,200);
    assert.equal((await web(check,{current:true},token)).status,401);
  } finally { globalThis.fetch=original; }
});
