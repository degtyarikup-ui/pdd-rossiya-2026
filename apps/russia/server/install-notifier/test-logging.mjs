import { test } from 'node:test';
import assert from 'node:assert/strict';
import { inflateSync } from 'node:zlib';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';
import worker, { buildUserRegistrationMessage, buildPremiumPurchaseMessage, buildReportMessage, dailyChartPoints, sendDailyReport, finishPendingDailyReport, dailyReportEnd, buildDailyReportMessage, flushBufferedStats, sanitizeAnalyticsEvent } from './worker.js';
import { buildPremiumDailyMessage, isPaidPremiumEvent, premiumChartPoint, premiumPurchaseEvent } from './premium_analytics.js';
import { renderDailyChart, pngBase64 } from './daily_chart.js';
import { metadataFields, attributedDestination } from './attribution.js';
import { TelegramQueue } from './telegram_queue.js';
import { signSession } from './user_auth.js';

class Storage {
  data=new Map(); alarm=null;
  async get(k){ return this.data.get(k); }
  async put(k,v){ this.data.set(k,structuredClone(v)); }
  async delete(k){ this.data.delete(k); }
  async list({prefix='',limit=Infinity}={}){return new Map([...this.data].filter(([k])=>k.startsWith(prefix)).sort().slice(0,limit));}
  async getAlarm(){return this.alarm;}
  async setAlarm(v){this.alarm=v;}
  async transaction(fn){return fn(this);}
}
function setup(){
  const env={INSTALLS:new Storage(), TELEGRAM_TOPIC_SUBSCRIPTIONS:'45', BOT_TOKEN:'test',CHAT_ID:'test',SHARED_SECRET:'test',SESSION_SECRET:'test'};
  env.INSTALLS.list = async ({prefix}) => ({keys:[...env.INSTALLS.data.keys()].filter(k=>k.startsWith(prefix)).map(name=>({name})),list_complete:true});
  env.INSTALLS.get = async key => Array.isArray(key) ? new Map(key.map(k=>[k,JSON.parse(env.INSTALLS.data.get(k)??null)])) : env.INSTALLS.data.get(key);
  const state={storage:new Storage()},queue=new TelegramQueue(state,env);
  env.TELEGRAM={idFromName:s=>s,get:()=>({fetch:(u,o)=>queue.fetch(new Request(u,o))})};
  return {env,state,queue};
}
test('marketing attribution is distinct from store, sanitized and HTML-escaped',()=>{
  const u={id:'google_test',platform:'android',installStore:'Google Play',marketingSource:'threads',marketingCampaign:'release_48',attributionMethod:'play_referrer',device:'<device>',name:'<name>',ipCountry:'RU',ipCity:'<city>'};
  const msg=buildUserRegistrationMessage(u,42);
  assert.doesNotMatch(msg,/Новая регистрация|<b>Имя:<\/b>/);
  assert.match(msg,/Источник:<\/b> Threads · release_48/);assert.match(msg,/Установка:<\/b> Google Play/);
  assert.match(msg,/&lt;device&gt;/);assert.doesNotMatch(msg,/<device>|<name>|<city>/);
  assert.match(buildUserRegistrationMessage({platform:'ios'},1),/Источник:<\/b> Не определён/);
  assert.equal(metadataFields({marketingSource:'__proto__',marketingCampaign:'<script>',device:'x'.repeat(400)}).marketingSource,'unknown');
  assert.equal(metadataFields({device:'x'.repeat(400)}).device.length,100);
  assert.ok(buildPremiumPurchaseMessage({...u,tierName:'<b>fake</b>'}).startsWith('⭐⭐⭐\n<b>Покупка Premium</b>'));
  assert.match(buildPremiumPurchaseMessage({...u,tierName:'<b>fake</b>'}),/&lt;b&gt;fake&lt;\/b&gt;/);
  assert.ok(buildReportMessage({message:'<complaint>'}).startsWith('🚩🚩🚩🚩🚩🚩🚩🚩\n'));
});
test('store renewal banner shows one check per renewal and fills the first three slots with stars', () => {
  for (const [paymentNumber, banner, renewalNumber] of [
    [2, '✅⭐⭐', 1],
    [3, '✅✅⭐', 2],
    [4, '✅✅✅', 3],
    [5, '✅✅✅✅', 4],
    [6, '✅✅✅✅✅', 5],
  ]) {
    const message = buildPremiumPurchaseMessage({ store: 'appstore', tier: 'threeMonths', renewal: true, paymentNumber });
    assert.ok(message.startsWith(banner + '\n<b>' + renewalNumber + '-е продление Premium</b>'));
  }
  const trial = buildPremiumPurchaseMessage({ tier: 'weekly', renewal: true, trialConversion: true });
  assert.ok(trial.startsWith('⭐⭐⭐\n<b>💳 Первая оплата после пробного периода</b>'));
  const purchase = buildPremiumPurchaseMessage({ tier: 'weekly', renewal: true, paymentNumber: 1 });
  assert.ok(purchase.startsWith('⭐⭐⭐\n<b>Покупка Premium</b>'));
  const large = buildPremiumPurchaseMessage({ renewal: true, paymentNumber: Number.MAX_SAFE_INTEGER });
  assert.equal(large.split('\n')[0], '✅'.repeat(1000) + '…');
});
test('registration groups account, source and device details in the Telegram message', () => {
  const user = { name: 'Тест', email: 'test@example.com', provider: 'yandex', id: 'yandex_test',
    platform: 'android', appVersion: '2.2.7+70', installStore: 'Google Play',
    marketingSource: 'google_play_organic', marketingMedium: 'organic', attributionMethod: 'play_organic',
    device: 'TECNO CM5', os: 'Android 16', locale: 'ru-RU', ipCountry: 'RU', ipCity: 'Arzamas' };
  assert.equal(buildUserRegistrationMessage(user, 8908), [
    '🇷🇺 <b>Тест</b>', 'Всего с аккаунтом: #8 908', '',
    '• <b>Email:</b> test@example.com', '• <b>Вход:</b> 🟡 Яндекс',
    '• <b>Платформа:</b> 🤖 Android • v2.2.7+70', '• <b>Установка:</b> Google Play',
    '• <b>Источник:</b> Органика Google Play', '• <b>Канал:</b> organic', '',
    '• <b>Устройство:</b> TECNO CM5 · Android 16', '• <b>Язык устройства:</b> 🇷🇺',
    '• <b>ID:</b> <code>yandex_test</code>', '• <b>Регион:</b> RU · Arzamas',
  ].join('\n'));
  assert.match(buildUserRegistrationMessage({ locale: 'zh_Hant_TW' }), /🇹🇼$/);
  assert.match(buildUserRegistrationMessage({ locale: 'ru' }), /Язык устройства:<\/b> ru$/);
  assert.match(buildUserRegistrationMessage({}), /Источник:<\/b> Не определён$/);
});
test('Google Play and web receive campaign tags; iOS receives aggregate ct without guessed identity',()=>{
  const play=new URL(attributedDestination('https://play.google.com/store/apps/details?id=ru.pdd.pdd_app','threads','launch'));
  assert.equal(play.searchParams.get('id'),'ru.pdd.pdd_app');
  assert.equal(new URLSearchParams(play.searchParams.get('referrer')).get('utm_source'),'threads');
  assert.equal(new URL(attributedDestination('https://apps.apple.com/ru/app/id6792369533','threads','launch')).searchParams.get('ct'),'launch');
  assert.equal(new URL(attributedDestination('https://app.pdd-drive.ru/','threads','launch')).searchParams.get('utm_source'),'threads');
});
test('landing link used by user preserves Threads through clicks into stores',()=>{
  const listeners={},events=[];
  const context={URL,URLSearchParams,window:{location:{search:'?ref=threads',pathname:'/links/',hostname:'pdd-drive.ru'}},document:{referrer:'',readyState:'loading',addEventListener:(n,f)=>{listeners[n]=f;}},navigator:{userAgent:'Android',sendBeacon:(u,b)=>events.push(JSON.parse(b))},sessionStorage:{getItem:()=>null,setItem:()=>{}},localStorage:{getItem:()=>true},setTimeout};
  vm.runInNewContext(readFileSync(new URL('../../web_landing/ru/assets/tracker.js', import.meta.url),'utf8'),context);
  assert.equal(events[0].source,'threads');
  const anchor={tagName:'A',href:'https://play.google.com/store/apps/details?id=ru.pdd.pdd_app',getAttribute:()=>null};
  listeners.click({target:anchor});
  assert.equal(events.at(-1).source,'threads');assert.equal(events.at(-1).type,'click');
  assert.equal(new URLSearchParams(new URL(anchor.href).searchParams.get('referrer')).get('utm_source'),'threads');
});
test('first known acquisition survives subsequent profile sync and missing fields',async()=>{
  const {env,state}=setup(),id='google_test';
  const token=await signSession(env,{user:{id,provider:'google',email:'test@example.org'},expiresAt:Date.now()+60000,generation:''});
  const call=body=>worker.fetch(new Request('https://test/api/user/sync',{method:'POST',headers:{'x-install-secret':'test',authorization:'Bearer '+token,'content-type':'application/json'},body:JSON.stringify({id,provider:'google',name:'Test',app:'ru',platform:'android',...body})}),env);
  assert.equal((await call({marketingSource:'threads',marketingCampaign:'launch',attributionMethod:'play_referrer',device:'Phone',installStore:'Google Play'})).status,200);
  assert.equal((await call({marketingSource:'instagram',marketingCampaign:'later'})).status,200);
  const saved=JSON.parse(await env.INSTALLS.get('user:'+id));
  assert.equal(saved.marketingSource,'threads');assert.equal(saved.marketingCampaign,'launch');assert.equal(saved.device,'Phone');
  assert.equal((await state.storage.list({prefix:'q:'})).size,0,'no individual registration notification');
});
test('seven-day chart uses 22–22 slots and missing history is explicitly unavailable',async()=>{
  const {env}=setup();await env.INSTALLS.put('slot:2026-10-03:night',JSON.stringify({installs:5,registrations:2}));await env.INSTALLS.put('slot:2026-10-03:day',JSON.stringify({installs:8,registrations:6}));
  const points=await dailyChartPoints(env,new Date('2026-10-03T19:00:00Z'));
  assert.equal(points.at(-1).installs,13);assert.equal(points.at(-1).registrations,8);assert.equal(points[0].available,false);
  const png=await renderDailyChart(points);
  assert.equal(Buffer.from(png).subarray(0,8).toString('hex'),'89504e470d0a1a0a');
  let offset=8,idat=[];while(offset<png.length){const length=new DataView(png.buffer,png.byteOffset+offset).getUint32(0);if(Buffer.from(png.subarray(offset+4,offset+8)).toString()==='IDAT')idat.push(png.subarray(offset+8,offset+8+length));offset+=length+12;}
  assert.equal(inflateSync(Buffer.concat(idat)).length,961*520);assert.ok(pngBase64(png).length<100000);
});
test('daily report photo and text enqueue atomically, deduplicate and survive photo rejection',async()=>{
  const {env,state,queue}=setup(),original=globalThis.fetch;
  try{
    await sendDailyReport(env,new Date('2026-10-03T19:00:00Z'),'daily:2026-10-03');
    const entries=await state.storage.list({prefix:'q:'});assert.ok(entries.size>=1);assert.ok(entries.values().next().value.photoBase64);
    await sendDailyReport(env,new Date('2026-10-03T19:00:00Z'),'daily:2026-10-03');assert.equal((await state.storage.list({prefix:'q:'})).size,entries.size);
    let calls=0;
    globalThis.fetch=async(url,options)=>{calls++;assert.match(url,/sendPhoto$/);assert.ok(options.body instanceof FormData);assert.equal(options.body.get('photo').type,'image/png');return Response.json({ok:false},{status:400});};
    await queue.alarm();assert.equal(calls,1);assert.equal((await state.storage.list({prefix:'q:'})).values().next().value.photoBase64,undefined);
    globalThis.fetch=async(url)=>{assert.match(url,/sendMessage$/);return Response.json({ok:true});};await queue.alarm();assert.equal((await state.storage.list({prefix:'q:'})).size,entries.size-1);
  }finally{globalThis.fetch=original;}
});
test('public tracker cannot forge purchases, reports or registrations',async()=>{
  const {env}=setup();for(const type of ['purchase','report','registration']){
    const r=await worker.fetch(new Request('https://test/api/track',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({type})}),env);assert.equal(r.status,400);
  }
});
test('daily report waits for stats backlog and retries without a duplicate summary',async()=>{
  const {env,state}=setup();
  await env.INSTALLS.put('tg:daily_pending',JSON.stringify({scheduledTime:Date.parse('2026-10-03T19:00:00Z')}));
  let complete=false;
  env.STATS={idFromName:s=>s,get:()=>({fetch:async()=>new Response('stats',{status:complete?200:202})})};
  await finishPendingDailyReport(env);
  assert.ok(await env.INSTALLS.get('tg:daily_pending'));assert.equal((await state.storage.list({prefix:'q:'})).size,0);
  complete=true;await finishPendingDailyReport(env);
  assert.equal(await env.INSTALLS.get('tg:daily_pending'),undefined);
  const count=(await state.storage.list({prefix:'q:'})).size;assert.ok(count>0);
  await finishPendingDailyReport(env);assert.equal((await state.storage.list({prefix:'q:'})).size,count);
});
test('photo delivery retains durable bytes and retries Telegram rate limits after restart',async t=>{
  const {env,state,queue}=setup(),original=globalThis.fetch;
  let clock=Date.now();t.mock.method(Date,'now',()=>clock);
  try{
    const png=await renderDailyChart(Array.from({length:7},()=>({date:'2026-10-03',available:false})));
    await queue.fetch(new Request('https://queue/enqueue',{method:'POST',body:JSON.stringify({text:'Report',photoBase64:pngBase64(png)})}));
    globalThis.fetch=async()=>Response.json({ok:false,parameters:{retry_after:120}},{status:429});
    const before=Date.now();await queue.alarm();assert.ok(state.storage.alarm>=before+120000);
    const restarted=new TelegramQueue(state,env);
    globalThis.fetch=async(_,opts)=>{assert.equal((await opts.body.get('photo').arrayBuffer()).byteLength,png.length);return Response.json({ok:true});};
    clock=state.storage.alarm;
    await restarted.alarm();assert.equal((await state.storage.list({prefix:'q:'})).size,0);
  }finally{globalThis.fetch=original;}
});

test('email is always explicit, including Apple private addresses and unavailable email',()=>{
  for(const email of ['alias@privaterelay.appleid.com','alias@private.icloud.com']){
    const msg=buildUserRegistrationMessage({email},1);
    assert.ok(msg.includes(email));assert.match(msg,/защищённый адрес Apple/);
    assert.ok(buildPremiumPurchaseMessage({email}).includes(email));
  }
  assert.match(buildUserRegistrationMessage({},1),/Email:<\/b> —/);
  assert.match(buildUserRegistrationMessage({email:'real@example.com'},1),/real@example.com/);
  assert.match(buildUserRegistrationMessage({email:'<bad>@example.com'},1),/&lt;bad&gt;/);
});

test('midnight report and chart select the last completed period', async () => {
  const now = new Date('2026-10-03T21:07:00Z');
  assert.equal(dailyReportEnd(now).toISOString(), '2026-10-03T19:00:00.000Z');
  assert.equal(dailyReportEnd(new Date('2026-10-04T18:59:59Z')).toISOString(), '2026-10-03T19:00:00.000Z');
  assert.equal(dailyReportEnd(new Date('2026-10-04T19:00:00Z')).toISOString(), '2026-10-04T19:00:00.000Z');
  const {env} = setup();
  await env.INSTALLS.put('slot:2026-10-03:day',JSON.stringify({installs:2263,registrations:2703}));
  await env.INSTALLS.put('slot:2026-10-04:night',JSON.stringify({installs:352,registrations:366}));
  assert.equal((await dailyChartPoints(env,now)).at(-1).installs,2263);
  const text = buildDailyReportMessage({data:{views:10,clicks:20,clicksByStore:{'App Store':4,social_youtube:16},installs:2263,registrations:2703,purchases:0,reports:0},end:dailyReportEnd(now)});
  assert.match(text,/2 окт 22:00 — 3 окт 22:00/);
  assert.match(text,/Переходы в магазины: <b>4<\/b>/);
  assert.match(text,/Покупки Premium: <b>—<\/b>/);
  assert.doesNotMatch(text,/CR|Посетители/);
});

test('summary fits a photo caption with visible hierarchy', () => {
 const text=buildDailyReportMessage({data:{views:5630,clicksByStore:{'App Store':5729},installs:2263,registrations:2703},end:new Date('2026-10-03T19:00Z')});
 assert.ok(text.length < 1024);
 assert.match(text,/<b>Итоги за сутки<\/b>/);
 assert.match(text,/Первые запуски: <b>2 263<\/b>/);
 assert.doesNotMatch(text,/2026|Всего:|Google Play|CR|\$0/);
});

test('unknown sources stay hidden; verified sources are generic; no fake cohort arrows', () => {
 const base={views:1,installs:1,registrations:2,aiRequests:3,reports:4};
 const end=new Date('2026-10-05T19:00Z');
 const unknown=buildDailyReportMessage({data:base,end});
 assert.doesNotMatch(unknown,/Threads|↓/);
 assert.match(unknown,/Источники первых запусков<\/b>\nДо начала разбивки: <b>1/);
 assert.match(unknown,/Жалобы: <b>4<\/b>\n🤖 ИИ-запросы: <b>3<\/b>/);
 const known=buildDailyReportMessage({data:{...base,registrationsByMarketingSource:{threads:2,youtube:1,unknown:10,'<script>':5}},end});
 assert.match(known,/Источники новых аккаунтов/);
 const organic=buildDailyReportMessage({data:{registrations:3,registrationsByMarketingSource:{google_play_organic:2}},end});
 assert.match(organic,/Органика Google Play: <b>2/);
 assert.match(organic,/Без записанного источника: <b>1/);
 assert.match(known,/Threads: <b>2<\/b>/);
 assert.match(known,/YouTube: <b>1<\/b>/);
 assert.doesNotMatch(known,/unknown|script/);
});

test('registration source aggregation preserves multiple channels without guessing unknown', async () => {
 const {env}=setup();
 await flushBufferedStats(env,['threads','youtube','unknown'].map(marketingSource=>({kind:'analytics',ts:Date.parse('2026-10-05T15:00Z'),event:{type:'registration',app:'ru',marketingSource}})));
 const slot=JSON.parse(await env.INSTALLS.get('slot:2026-10-05:day'));
 assert.equal(slot.registrations,3);
 assert.deepEqual(slot.registrationsByMarketingSource,{threads:1,youtube:1});
});

test('daily sources combine both slots, keep old counters and exclude updates from first launches', async () => {
  const {env, state} = setup();
  const end = new Date('2026-10-30T19:00Z');
  await env.INSTALLS.put('slot:2026-10-30:night', JSON.stringify({
    views: 4, viewsBySource: {google: 1, social_other: 3}, threadsViews: 1,
    installs: 2, installsByStore: {'Google Play': 2},
  }));
  const events = [
    {type: 'view', source: 'chatgpt.com'}, {type: 'view', source: 'chatgpt'}, {type: 'view', source: 'threads'},
    {type: 'install', source: 'Google Play', marketingSource: 'google_play_organic'},
    {type: 'install', source: 'App Store'},
    {type: 'install', source: 'Google Play', kind: 'returning', marketingSource: 'youtube'},
    {type: 'install', source: 'Google Play', kind: 'unclassified', marketingSource: 'instagram'},
  ];
  await flushBufferedStats(env, events.map(event => ({
    kind: 'analytics', ts: end.getTime() - 60_000, event: sanitizeAnalyticsEvent(event),
  })));
  assert.ok((await sendDailyReport(env, end)).ok);
  const messages = [...(await state.storage.list({prefix:'q:'})).values()].map(item => item.text).join('\n');
  const views = messages.split('Источники просмотров сайта</b>\n')[1].split('\n\n')[0];
  const launches = messages.split('Источники первых запусков</b>\n')[1].split('\n\n')[0];
  assert.deepEqual(views.split('\n').sort(), [
    'ChatGPT: <b>2</b>', 'Google: <b>1</b>', 'Threads: <b>2</b>', 'Прочие (без детализации): <b>2</b>',
  ].sort());
  assert.equal(launches, 'До начала разбивки: <b>2</b>\nОрганика Google Play: <b>1</b>\nБез записанного источника: <b>1</b>');
  assert.match(messages, /Просмотры: <b>7<\/b>/);
  assert.match(messages, /Первые запуски: <b>4<\/b>/);
});

test('daily report counts paid transactions and excludes manual grants from both slots and days', async () => {
 const {env}=setup();
 const events=[
  {type:'purchase',purchaseSource:'appstore'},
  {type:'purchase',purchaseSource:'web'},
  {type:'purchase',purchaseSource:'admin_grant'},
  {type:'purchase',source:'manual'},
  {type:'purchase',kind:'admin_grant'},
  {type:'purchase',manual:true},
  {type:'purchase',store:'unknown_store'},
 ].map(sanitizeAnalyticsEvent);
 await flushBufferedStats(env,events.map(event=>({kind:'analytics',ts:Date.parse('2026-10-08T15:00Z'),event})));
 const slot=JSON.parse(await env.INSTALLS.get('slot:2026-10-08:day'));
 const day=JSON.parse(await env.INSTALLS.get('day:2026-10-08'));
 assert.equal(slot.purchases,2);assert.equal(day.purchases,2);
 assert.match(buildDailyReportMessage({data:slot,end:new Date('2026-10-08T19:00Z')}),/Покупки Premium: <b>2<\/b>/);
 assert.ok(isPaidPremiumEvent({type:'purchase'}),'old verified purchase events remain countable');
 assert.ok(isPaidPremiumEvent(sanitizeAnalyticsEvent({type:'purchase'})),'old events remain countable after sanitizing');
 assert.ok(isPaidPremiumEvent({type:'purchase',purchaseSource:'appstore',premiumSource:'admin_grant'}),'a longer grant does not hide a real paid transaction');
 assert.equal(isPaidPremiumEvent({type:'purchase',purchaseSource:'unknown'}),false);
});

test('Premium totals deduplicate buyers across slots and chart actual amounts with missing prices visible', async () => {
  const { env, state } = setup();
  const date = '2026-11-07';
  const end = Date.parse(date + 'T19:00Z');
  const account = { id: 'fixture-buyer', app: 'ru', marketingSource: 'threads' };
  const fx = { rubPerUsd: 80, rubPerUnit: { EUR: 96 }, effectiveDate: date, requestedDay: date, checkedAt: new Date(end).toISOString() };
  await env.INSTALLS.put('economy_fx_usd_v1', JSON.stringify(fx));
  const events = await Promise.all([
    ['web', -16, 'weekly', { milliunits: 99000, currency: 'RUB' }],
    ['appstore', -1, 'threeMonths', { milliunits: 3000, currency: 'EUR' }],
    ['googleplay', -1, 'weekly', null, { paid: false }],
  ].map(async ([method, hours, premiumPlan, premiumMoney, reference]) => {
    const ts = end + hours * 3600000;
    const event = await premiumPurchaseEvent(env, account, method, 'web', ts, reference);
    return { kind: 'analytics', ts, event: sanitizeAnalyticsEvent({ ...event, premiumPlan, premiumMoney }) };
  }));
  await flushBufferedStats(env, events);
  const slots = await Promise.all(['night', 'day'].map(async slot => JSON.parse(await env.INSTALLS.get(`slot:${date}:${slot}`))));
  assert.equal(slots[0].premiumPurchases[0][2], slots[1].premiumPurchases[0][2]);
  assert.notEqual((await premiumPurchaseEvent(env, account, 'web', 'web', end)).premiumBuyer, events[0].event.premiumBuyer);
  assert.deepEqual(premiumChartPoint(date, slots, fx), { date, available: true, web: 1.2375, lava: 0, appstore: 3.6, googleplay: 0 });
  assert.equal(premiumChartPoint(date, [{ purchases: 1 }], fx).available, false);
  assert.equal(premiumChartPoint(date, [{ purchases: 1, premiumPurchases: [['appstore', 'unknown', null, null]] }], fx).appstore, null);
  const message = buildPremiumDailyMessage(slots, date, fx);
  assert.match(message, /Покупатели: <b>1<\/b>/);
  assert.match(message, /На неделю: <b>1<\/b>\nНа месяц: <b>0<\/b>\nНа 3 месяца: <b>1<\/b>/);
  assert.match(message, /Threads → СБП: <b>1<\/b>\nThreads → App Store: <b>1<\/b>/);
  assert.match(message, /💰 <b>Сумма покупок: \$4.84<\/b>\nPlatega: \$1.24\nApp Store: \$3.60$/);
  assert.doesNotMatch(message, /fixture-buyer|[a-f0-9]{64}/);

  await env.INSTALLS.put('tg:daily_pending', JSON.stringify({ scheduledTime: end }));
  await finishPendingDailyReport(env);
  const items = [...(await state.storage.list({ prefix: 'q:' })).values()];
  const premium = items.find(item => item.text.includes('Premium за сутки'));
  assert.ok(premium.photoBase64);
  assert.equal(premium.threadId, undefined);
  assert.match(premium.text, /7 ноя 22:00 МСК/);
  await env.INSTALLS.put('tg:daily_pending', JSON.stringify({ scheduledTime: end }));
  await finishPendingDailyReport(env);
  assert.equal((await state.storage.list({ prefix: 'q:' })).size, items.length);
});

test('Premium report leaves an amount unavailable when the CBR rate for its day cannot be loaded', async t => {
  const { env, state } = setup();
  const end = Date.parse('2026-11-07T19:00Z');
  const event = await premiumPurchaseEvent(env, { id: 'fixture-buyer' }, 'web', 'web', end - 1000);
  await flushBufferedStats(env, [{ kind: 'analytics', ts: end - 1000, event: sanitizeAnalyticsEvent({
    ...event, premiumPlan: 'weekly', premiumMoney: { milliunits: 99000, currency: 'RUB' },
  }) }]);
  await env.INSTALLS.put('economy_fx_usd_v1', JSON.stringify({
    rubPerUsd: 80, rubPerUnit: { RUB: 1 }, effectiveDate: '2026-11-06', requestedDay: '2026-11-06', checkedAt: '2026-11-06T19:00Z',
  }));
  t.mock.method(globalThis, 'fetch', async url => {
    assert.match(String(url), /cbr\.ru.*07%2F11%2F2026/);
    return new Response(null, { status: 503 });
  });
  await env.INSTALLS.put('tg:daily_pending', JSON.stringify({ scheduledTime: end }));
  await finishPendingDailyReport(env);
  const items = [...(await state.storage.list({ prefix: 'q:' })).values()];
  const premium = items.find(item => item.text.includes('Premium за сутки'));
  assert.match(premium.text, /💰 <b>Сумма покупок: —<\/b>\nPlatega: —/);
  assert.doesNotMatch(premium.text, /\$1\.24/);
});

test('Telegram topics route errors and purchases to configured thread IDs with resilient fallback', async () => {
  const { env, state, queue } = setup();
  env.TELEGRAM_TOPIC_REGISTRATIONS = 101;
  env.TELEGRAM_TOPIC_PURCHASES = 202;
  env.TELEGRAM_TOPIC_ERRORS = 303;

  // 1. Purchases
  await queue.fetch(new Request('https://queue/enqueue', {
    method: 'POST',
    body: JSON.stringify({ text: 'Purchase', topic: 'purchases' }),
  }));
  const regItem = (await state.storage.list({ prefix: 'q:' })).values().next().value;
  assert.equal(regItem.threadId, 202);

  // 2. Alarm sends with message_thread_id in payload
  let sentBody = null;
  const originalFetch = globalThis.fetch;
  try {
    globalThis.fetch = async (_, opts) => {
      sentBody = JSON.parse(opts.body);
      return Response.json({ ok: true });
    };
    await queue.alarm();
    assert.equal(sentBody.message_thread_id, 202);
    assert.equal(sentBody.text, 'Purchase');

    // 3. Fallback when topic is deleted (Telegram returns 400 Bad Request with thread error)
    await queue.fetch(new Request('https://queue/enqueue', {
      method: 'POST',
      body: JSON.stringify({ text: 'Deleted topic message', threadId: 999 }),
    }));
    let attempts = 0;
    globalThis.fetch = async (_, opts) => {
      attempts++;
      const parsed = JSON.parse(opts.body);
      if (parsed.message_thread_id) {
        return Response.json({ ok: false, description: 'Bad Request: message thread not found' }, { status: 400 });
      }
      return Response.json({ ok: true });
    };
    await queue.alarm(); // first attempt fails with 400 thread not found and strips threadId
    await queue.alarm(); // second attempt sends without threadId and succeeds
    assert.equal(attempts, 2);
    assert.equal((await state.storage.list({ prefix: 'q:' })).size, 0);
  } finally {
    globalThis.fetch = originalFetch;
  }
});



test('video publication failures from cron and every admin launch route go to the errors topic', async () => {
  const scenarios = [
    { path: 'posts/publish', body: { id: 'video' } },
    { path: 'posts/publish-now', body: { ids: ['video'] } },
    { path: 'posts/publish-platform', body: { id: 'video', platform: 'youtube' } },
    { path: 'run', body: {} },
    { cron: true },
  ];
  for (const scenario of scenarios) {
    const { env, state } = setup();
    env.ADMIN_PASSWORD = 'fixture-password';
    env.TELEGRAM_TOPIC_ERRORS = '7';
    await env.INSTALLS.put('social:accounts', JSON.stringify([{ id: 'account', name: 'ПДД Россия', active: true, targets: ['youtube'], driveFolderId: '' }]));
    await env.INSTALLS.put('social:posts', JSON.stringify([{ id: 'video', accountId: 'account', fileName: 'fixture.mp4', status: 'queued', targets: ['youtube'], scheduledAt: new Date(Date.now() - 60000).toISOString() }]));
    // Missing OAuth fails locally; Telegram delivery is held in the isolated DO queue.
    const pending = [], ctx = { waitUntil(promise) { pending.push(promise); } };
    if (scenario.cron) await worker.scheduled({ cron: '*/5 * * * *' }, env, ctx);
    else {
      const response = await worker.fetch(new Request('https://w.test/api/admin/social/' + scenario.path, {
        method: 'POST', headers: { authorization: 'Bearer fixture-password', 'content-type': 'application/json' }, body: JSON.stringify(scenario.body),
      }), env, ctx);
      assert.equal(response.status, 200, scenario.path);
    }
    while (pending.length) await Promise.all(pending.splice(0));
    const queued = [...(await state.storage.list({ prefix: 'q:' })).values()];
    assert.equal(queued.length, 1, scenario.path || 'cron');
    assert.match(queued[0].text, /Автопостинг: ролик не опубликован/);
    assert.equal(queued[0].threadId, 7, scenario.path || 'cron');
  }
});
test('a failed cron task is named in the incident code', async () => {
  const incidents = [];
  const env = { INSTALLS: new Storage(), BOT_TOKEN: 'test', CHAT_ID: 'test',
    TELEGRAM: { idFromName: s => s, get: () => ({ fetch: async (url, options) => {
      if (String(url).endsWith('/incident')) incidents.push(JSON.parse(options.body).incident);
      return Response.json({ ok: true });
    } }) },
    NOTIFICATIONS: { idFromName: s => s, get: () => ({ fetch: async () => new Response('', { status: 500 }) }) } };
  const original = globalThis.fetch;
  globalThis.fetch = async () => { throw new TypeError('offline test'); };
  try {
    const pending = [], ctx = { waitUntil(promise) { pending.push(promise); } };
    await worker.scheduled({ cron: '*/5 * * * *' }, env, ctx);
    while (pending.length) await Promise.all(pending.splice(0));
  } finally { globalThis.fetch = original; }
  const codes = incidents.filter(i => i.operation === 'cron.maintenance').map(i => i.code);
  assert.ok(codes.includes('operation_failed:notifications'), JSON.stringify(codes));
});

test('reconciliation reports the failing KV step without exposing cursor, account or exception text', async () => {
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async () => { throw new TypeError('offline test'); };
  try {
    for (const scope of ['payments', 'subscriptions']) {
      const cursorKey = 'reconcile:' + scope + ':cursor';
      const prefix = scope === 'payments' ? 'pay_order:' : 'user:';
      for (const failingStage of ['read_cursor', 'list', 'save_cursor', 'clear_cursor']) {
        const privateMarker = 'PRIVATE_CURSOR_OR_USER_ID';
        const fault = () => { throw Object.freeze(Object.assign(new Error(privateMarker), { retryable: true })); };
        const kv = new Storage();
        await kv.put(cursorKey, privateMarker);
        const otherKey = scope === 'payments' ? 'reconcile:subscriptions:cursor' : 'reconcile:payments:cursor';
        await kv.put(otherKey, 'preserved-until-complete');
        const otherPrefix = scope === 'payments' ? 'user:' : 'pay_order:';
        await kv.put('user:ok', JSON.stringify({ id: 'ok', verifiedPurchase: true }));
        await kv.put('pay_order:ok', JSON.stringify({ userId: 'ok', orderId: 'ok', status: 'pending',
          createdAt: new Date().toISOString() }));
        const attempts = [], mutations = [];
        const accounts = { idFromName: id => id, get: id => ({ fetch: async url => {
          mutations.push([id, new URL(url).pathname]);
          return Response.json({ ok: true });
        } }) };
        const installs = {
          get: key => key === cursorKey && failingStage === 'read_cursor' ? fault() : kv.get(key),
          list: async options => {
            if (options.prefix === otherPrefix) {
              return { keys: [{ name: otherPrefix + 'ok' }], list_complete: true };
            }
            if (options.prefix === prefix) {
              assert.equal(options.cursor, privateMarker);
              if (failingStage === 'list') fault();
              if (failingStage === 'save_cursor') return { keys: [], list_complete: false, cursor: 'next' };
            }
            return { keys: [], list_complete: true };
          },
          put: (key, value) => key === cursorKey && failingStage === 'save_cursor' ? fault() : kv.put(key, value),
          delete: key => key === cursorKey && failingStage === 'clear_cursor' ? fault() : kv.delete(key),
        };
        const env = { INSTALLS: installs, ACCOUNTS: accounts, BOT_TOKEN: 'test', CHAT_ID: 'test',
          TELEGRAM: { idFromName: s => s, get: () => ({ fetch: async (url, options) => {
            if (String(url).endsWith('/incident')) attempts.push(JSON.parse(options.body).incident);
            return Response.json({ ok: true });
          } }) } };
        const pending = [], ctx = { waitUntil: promise => pending.push(promise) };
        await worker.scheduled({ cron: '*/5 * * * *' }, env, ctx);
        while (pending.length) await Promise.all(pending.splice(0));
        const incidents = attempts.filter(i => i.code.includes(':reconcile'));
        assert.equal(incidents.length, 1);
        assert.equal(incidents[0].code, 'durable_retryable:reconcile:' + scope + '.' + failingStage);
        assert.equal(incidents[0].context.retryable, true);
        assert.ok(!JSON.stringify(incidents).includes(privateMarker));
        assert.equal(await kv.get(cursorKey), privateMarker);
        assert.deepEqual(mutations, [['ok', scope === 'payments' ? '/_account/refresh' : '/_account/reconcile']],
          'the other scan must run exactly once');
        assert.equal(await kv.get(otherKey), undefined, 'other cursor completed despite ' + scope + '.' + failingStage);
      }
    }
  } finally { globalThis.fetch = originalFetch; }
});

 test('registration alerts are suppressed, including legacy queued messages', async () => {
  const { queue, state } = setup();
  const response = await queue.fetch(new Request('https://queue/enqueue', { method: 'POST', body: JSON.stringify({text:'New user',topic:'registrations'}) }));
  assert.equal((await response.json()).suppressed, true);
  await state.storage.put('q:0000000000000001', {text:'🇷🇺 Test\nВсего с аккаунтом: #9 616',threadId:101});
  const originalFetch = globalThis.fetch;
  let sent = 0;
  try {
    globalThis.fetch = async () => { sent++; return Response.json({ok:true}); };
    await queue.alarm();
    assert.equal(sent, 0);
    assert.equal((await state.storage.list({prefix:'q:'})).size, 0);
  } finally { globalThis.fetch = originalFetch; }
});

test('both reconciliation scans can fail independently without advancing cursors or running in parallel', async t => {
  const original = globalThis.fetch;
  globalThis.fetch = async () => { throw new TypeError('offline test'); };
  t.after(() => { globalThis.fetch = original; });
  const kv = new Storage(), incidents = [], calls = [];
  await kv.put('reconcile:payments:cursor', 'first');
  await kv.put('reconcile:subscriptions:cursor', 'second');
  kv.list = async ({ prefix, cursor }) => {
    if (!['pay_order:', 'user:'].includes(prefix)) return { keys: [], list_complete: true };
    calls.push([prefix, cursor]);
    await new Promise(resolve => setTimeout(resolve, 1));
    calls.push(['failed', prefix]);
    throw new Error('PRIVATE_STORAGE_DETAIL');
  };
  const env = { INSTALLS: kv, ACCOUNTS: {}, BOT_TOKEN: 'test', CHAT_ID: 'test',
    TELEGRAM: { idFromName: s => s, get: () => ({ fetch: async (url, options) => {
      if (String(url).endsWith('/incident')) incidents.push(JSON.parse(options.body).incident);
      return Response.json({ ok: true });
    } }) } };
  const pending = [];
  await worker.scheduled({ cron: '*/5 * * * *' }, env, { waitUntil: task => pending.push(task) });
  while (pending.length) await Promise.all(pending.splice(0));
  assert.deepEqual(calls, [['pay_order:', 'first'], ['failed', 'pay_order:'], ['user:', 'second'], ['failed', 'user:']]);
  assert.deepEqual(incidents.map(i => i.code).filter(code => code.includes(':reconcile')).sort(),
    ['operation_failed:reconcile:payments.list', 'operation_failed:reconcile:subscriptions.list']);
  assert.equal(await kv.get('reconcile:payments:cursor'), 'first');
  assert.equal(await kv.get('reconcile:subscriptions:cursor'), 'second');
  assert.ok(!JSON.stringify(incidents).includes('PRIVATE_STORAGE_DETAIL'));
});

test('subscription_topic failure preserves task name in cron incident code, and configured topic avoids Telegram API calls', async () => {
  const { queue } = setup();
  queue.env = { ...queue.env, TELEGRAM_TOPIC_SUBSCRIPTIONS: '42' };
  const originalFetch = globalThis.fetch;
  let telegramApiCalls = 0;
  globalThis.fetch = async () => { telegramApiCalls++; return Response.json({ ok: true }); };
  try {
    const topicRes = await queue.fetch(new Request('https://telegram/subscription-topic'));
    assert.equal(topicRes.status, 200);
    assert.equal((await topicRes.json()).threadId, 42);
    assert.equal(telegramApiCalls, 0);
  } finally { globalThis.fetch = originalFetch; }

  const incidents = [];
  const env = {
    INSTALLS: new Storage(), BOT_TOKEN: 'test', CHAT_ID: 'test',
    TELEGRAM: {
      idFromName: s => s,
      get: () => ({
        fetch: async (url, options) => {
          if (String(url).endsWith('/subscription-topic')) return new Response('', { status: 502 });
          if (String(url).endsWith('/incident')) incidents.push(JSON.parse(options.body).incident);
          return Response.json({ ok: true });
        },
      }),
    },
  };
  const fetchOrig = globalThis.fetch;
  globalThis.fetch = async () => { throw new TypeError('offline test'); };
  try {
    const pending = [], ctx = { waitUntil(promise) { pending.push(promise); } };
    await worker.scheduled({ cron: '*/5 * * * *' }, env, ctx);
    while (pending.length) await Promise.all(pending.splice(0));
  } finally { globalThis.fetch = fetchOrig; }
  const codes = incidents.filter(i => i.operation === 'cron.maintenance').map(i => i.code);
  assert.ok(codes.includes('operation_failed:subscription_topic'), JSON.stringify(codes));
});

test('both daily messages include Lava charges at 22 MSK exactly once, with real currencies and daily buyer identity', async () => {
  const { env, state } = setup();
  const end = Date.parse('2026-12-21T19:00Z');
  const account = { id: 'fixture-user', marketingSource: 'instagram' };
  const base = await premiumPurchaseEvent(env, account, 'web', 'web', end - 1000);
  await flushBufferedStats(env, [{ kind: 'analytics', ts: end - 1000, event: {
    ...base, premiumPlan: 'weekly', premiumMoney: { milliunits: 99000, currency: 'RUB' },
  }}]);
  const { lavaReportFields } = await import('./lava_revenue.js');
  for (const [i, ts] of [end - 86400001, end - 86400000, end - 1, end].entries()) {
    await env.INSTALLS.put('payment_ledger:lava:' + i, JSON.stringify({
      provider: 'lava', awarded: true, at: new Date(ts).toISOString(), renewal: i === 2,
      ...(i === 2 ? { amount: 1.74, currency: 'USD', period: 'PERIOD_180_DAYS' }
        : { amount: 145, currency: 'RUB', period: 'MONTHLY' }),
      ...await lavaReportFields(env, account, {}, ts),
    }));
  }
  await env.INSTALLS.put('economy_fx_usd_v1', JSON.stringify({ rubPerUsd: 100, rubPerUnit: { RUB: 1 },
    requestedDay: '2026-12-21', effectiveDate: '2026-12-21', checkedAt: new Date(end).toISOString() }));
  await env.INSTALLS.put('tg:daily_pending', JSON.stringify({ scheduledTime: end }));
  await finishPendingDailyReport(env);
  const items = [...(await state.storage.list({prefix:'q:'})).values()];
  assert.ok(items.some(item => item.text.includes('Покупки Premium: <b>3</b>')));
  const report = items.find(item => item.text.includes('Premium за сутки'));
  assert.ok(report.photoBase64);
  for (const expected of ['Покупатели: <b>1</b>', 'На месяц: <b>1</b>', 'На 6 месяцев: <b>1</b>',
    'Instagram → Lava.top: <b>2</b>', 'Lava.top: $3.19', 'Сумма покупок: $4.18']) {
    assert.ok(report.text.includes(expected), report.text);
  }
  assert.doesNotMatch(report.text, /fixture-user|[a-f0-9]{64}/);
});
