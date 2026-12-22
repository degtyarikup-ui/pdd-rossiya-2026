import test from 'node:test';
import assert from 'node:assert/strict';
import { NotificationsState, validateCampaign, campaignMatches, pushCondition, DEFAULT_NOTIFICATION_CONFIG } from './notifications.js';
import { NOTIFICATIONS_CLIENT_JS } from './notifications_ui.js';
import worker from './worker.js';
import { signSession } from './user_auth.js';
const sample = (overrides = {}) => ({ id: crypto.randomUUID(), kind: 'popup', app:'ru', platform:'all', title:'Новости', body:'Новые вопросы', expiresAt:Date.now()+86400000, ...overrides });
function setup(env={}) {
 const data = new Map(); const storage = { get:async k=>data.get(k),put:async(k,v)=>data.set(k,structuredClone(v)),delete:async k=>data.delete(k),list:async({prefix})=>new Map([...data].filter(([k])=>k.startsWith(prefix))),setAlarm:async()=>{} };
 const object = new NotificationsState({storage},env);
 const call=(path,body)=>object.fetch(new Request('https://notifications'+path,{method:body?'POST':'GET',...(body?{body:JSON.stringify(body)}:{})}));
 return {call,data,object};
}
test('permanent news stay in the inbox without allowing permanent windows, banners or pushes', async () => {
 const now = Date.now(), startAt = now + 86400000;
 const permanent = sample({kind:'news',persistent:true,expiresAt:null,startAt});
 const validated = validateCampaign(permanent, now);
 assert.equal(validated.persistent, true);
 assert.equal(campaignMatches(validated,'ru','ios',now), false);
 assert.equal(campaignMatches(validated,'ru','ios',startAt), true);
 assert.equal(campaignMatches(validated,'ru','ios',now+365*86400000), true);
 assert.equal(typeof clientMessage(validated).expiresAt, 'number', 'older inbox clients keep working');
 for (const kind of ['popup','banner','push','profile']) assert.throws(() => validateCampaign({...permanent,kind},now), /только в списке/);
 assert.throws(() => validateCampaign(sample({persistent:'true'}),now));
 assert.throws(() => validateCampaign(sample({expiresAt:null}),now));
 const {call} = setup();
 await call('/publish',sample({kind:'news',persistent:true,expiresAt:null}));
 const list = async () => (await (await call('/client?app=ru&platform=ios&inbox=1')).json()).messages;
 const [message] = await list();
 assert.equal(message.persistent, true);
 assert.equal((await (await call('/client?app=ru&platform=ios')).json()).messages.length,0);
 await call('/toggle',{id:message.id,enabled:false});
 assert.equal((await list()).length,0);
 await call('/toggle',{id:message.id,enabled:true});
 assert.equal((await list()).length,1);
 await call('/delete',{id:message.id});
 assert.equal((await list()).length,0);
});
test('Paywall links reach compatible clients on all platforms', async () => {
 const { call } = setup();
 const button = sample({kind:'paywall',platforms:['android','web'],title:'',body:'',buttonText:'Подробнее',
   accent:'#12AB34',action:'url',actionUrl:'https://example.test/offer?a=1',persistent:true});
 const list = async query => (await (await call('/client?app=ru&inbox=1&'+query)).json()).messages;
 assert.deepEqual(await list('platform=android&paywallButton=1'), []);
 assert.throws(() => validateCampaign({...button,buttonText:''}), /текст кнопки Paywall/);
 assert.throws(() => validateCampaign({...button,buttonText:'  ',imageUrl:'https://example.test/icon.png'}), /текст кнопки Paywall/);
 assert.throws(() => validateCampaign({...button,actionUrl:'javascript:void(0)'}), /https/);
 assert.equal((await call('/publish',button)).status,200);
 assert.deepEqual(await list('platform=android'), []);
 assert.deepEqual(await list('platform=ios&paywallButton=1'), []);
 const [message] = await list('platform=web&paywallButton=1');
 assert.equal(message.kind,'paywall');
 assert.equal(message.actionUrl,button.actionUrl);
 assert.equal(message.buttonText,button.buttonText);
 assert.equal(message.imageUrl,'');
 assert.equal(message.accent,button.accent);
 await call('/toggle',{id:button.id,enabled:false});
 assert.deepEqual(await list('platform=web&paywallButton=1'), []);

 const iosOnly = {...button,id:crypto.randomUUID(),platforms:['ios']};
 assert.equal((await call('/publish',iosOnly)).status,200);
 assert.deepEqual(await list('platform=ios'), []);
 const [iosMessage] = await list('platform=ios&paywallButton=1');
 assert.equal(iosMessage.id,iosOnly.id);
 assert.equal(iosMessage.action,'url');
 assert.equal(iosMessage.actionUrl,button.actionUrl);
 assert.deepEqual(await list('platform=web&paywallButton=1'), []);
});
test('newer campaigns do not push permanent news out of the inbox after ten entries', async () => {
 const {call} = setup();
 const permanent = sample({kind:'news',persistent:true,expiresAt:null});
 await call('/publish',permanent);
 for (let i=0;i<12;i++) await call('/publish',sample({kind:'news',title:'Новость '+i}));
 const messages = (await (await call('/client?app=ru&platform=ios&inbox=1')).json()).messages;
 assert.equal(messages.length,13);
 assert.ok(messages.some(m => m.id===permanent.id && m.persistent));
});
test('test then broadcast produces one inbox entry and inherits only this recipient’s seen IDs', async () => {
 const {call,data} = setup();
 const first = sample({target:'me@test.invalid'});
 const other = sample({target:'other@test.invalid'});
 await call('/publish',first); await call('/publish',other);
 const broadcast = sample(); await call('/publish',broadcast);
 data.get('message:'+first.id).createdAt = Date.now()-20;
 data.get('message:'+other.id).createdAt = Date.now()-20;
 data.get('message:'+broadcast.id).createdAt = Date.now()-10;
 const list = async email => (await (await call('/client?app=ru&platform=ios&inbox=1&email='+email)).json()).messages;
 let messages = await list('me@test.invalid');
 assert.equal(messages.length,1);
 assert.equal(messages[0].id,broadcast.id);
 assert.deepEqual(messages[0].seenIds,[first.id]);
 assert.deepEqual((await list('other@test.invalid'))[0].seenIds,[other.id]);
 assert.equal((await list('stranger@test.invalid'))[0].seenIds,undefined);
 // An expired test is still an alias, until its history is pruned.
 data.get('message:'+first.id).expiresAt = data.get('message:'+broadcast.id).createdAt + 1;
 assert.deepEqual((await list('me@test.invalid'))[0].seenIds,[first.id]);
 // Independent broadcasts with the same text remain separate campaigns.
 data.get('message:'+first.id).expiresAt = Date.now()+86400000;
 const independent = sample(); await call('/publish',independent);
 messages = await list('me@test.invalid');
 assert.equal(messages.length,2);
 assert.equal(messages.find(m => m.id===independent.id).seenIds,undefined);
 // A subsequent deliberate test is a new message.
 const later = sample({target:'me@test.invalid'}); await call('/publish',later);
 data.get('message:'+later.id).createdAt = Date.now()+1;
 assert.equal((await list('me@test.invalid')).length,3);
});
test('a permanent campaign preserves an uploaded image beyond its previous KV expiration', async () => {
 const id = crypto.randomUUID(), puts=[];
 const {call} = setup({INSTALLS:{
   getWithMetadata:async key => { assert.equal(key,'ntimg:'+id); return {value:new ArrayBuffer(4),metadata:{type:'image/png'}}; },
   put:async (...args) => puts.push(args),
 }});
 assert.equal((await call('/publish',sample({kind:'news',persistent:true,expiresAt:null,imageUrl:'https://test/api/notifications/image/'+id}))).status,200);
 assert.equal(puts.length,1);
 assert.deepEqual(puts[0][2],{metadata:{type:'image/png'}});
});
test('input validation rejects missing text, unknown country, expired and oversized campaigns',()=>{
 for(const bad of [{kind:'push',title:'',body:''},{kind:'push',title:'x'.repeat(51)},{app:'xx'},{expiresAt:Date.now()-1},{title:'x'.repeat(81)},{kind:'push',body:'x'.repeat(301)},{kind:'push',platform:'web'}])assert.throws(()=>validateCampaign(sample(bad)));
});
test('country and platform targeting is exact; expired/disabled messages are hidden',()=>{
 const item=validateCampaign(sample({platform:'ios'}));
 assert.equal(campaignMatches(item,'ru','ios'),true);
 assert.equal(campaignMatches(item,'by','ios'),false);
 assert.equal(campaignMatches(item,'ru','android'),false);
 assert.equal(campaignMatches({...item,enabled:false},'ru','ios'),false);
 assert.equal(campaignMatches(item,'ru','ios',item.expiresAt),false);
});
test('push targeting uses mobile topic for six combinations, exact topics otherwise',()=>{
 assert.equal(pushCondition(sample({app:'all',platform:'all'})),"'pdd_mobile' in topics");
 assert.equal(pushCondition(sample({platform:'ios'})),"'pdd_ru_ios' in topics");
 assert.equal((pushCondition(sample({app:'all',platform:'android'})).match(/in topics/g)||[]).length,3);
});
test('publication survives concurrent retries without duplicate campaigns',async()=>{
 const {call,data}=setup(), msg=sample();
 const results=await Promise.all([call('/publish',msg),call('/publish',msg)]);
 assert.equal(results[0].status,200);assert.equal((await results[1].json()).duplicate,true);
 assert.equal([...data.keys()].filter(k=>k.startsWith('message:')).length,1);
 assert.equal((await call('/publish',{...msg,title:'Другое'})).status,409);
});
test('global and individual popup toggles immediately affect client feed',async()=>{
 const {call}=setup(), msg=sample({platform:'ios'}); await call('/publish',msg);
 assert.equal((await (await call('/client?app=ru&platform=ios')).json()).messages.length,1);
 assert.equal((await (await call('/client?app=by&platform=ios')).json()).messages.length,0);
 await call('/toggle',{id:msg.id,enabled:false});
 assert.equal((await (await call('/client?app=ru&platform=ios')).json()).messages.length,0);
 await call('/toggle',{id:msg.id,enabled:true});
 await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,popupEnabled:false});
 assert.equal((await (await call('/client?app=ru&platform=ios')).json()).messages.length,0);
 assert.equal((await call('/publish',sample())).status,409);
 assert.equal((await call('/client?app=invalid&platform=ios')).status,400);
});
test('pushes cannot be enabled or queued without real provider credentials',async()=>{
 const {call}=setup();
 assert.equal((await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true})).status,409);
 assert.equal((await call('/publish',sample({kind:'push'}))).status,409);
 assert.equal((await (await call('/admin')).json()).pushConfigured,false);
});
test('worker protects all notification mutations and admin read with session auth',async()=>{
 for(const path of ['/api/admin/notifications','/api/admin/notifications/config','/api/admin/notifications/publish','/api/admin/notifications/toggle']){
 const r=await worker.fetch(new Request('https://test'+path,{method:path.endsWith('notifications')?'GET':'POST',body:path.endsWith('notifications')?undefined:'{}'}),{INSTALLS:{get:async()=>null}});
 assert.equal(r.status,401);
 }
});
test('admin page embeds one functional notifications screen and complete client compiles',async()=>{
 new Function(NOTIFICATIONS_CLIENT_JS);
 const html=await(await worker.fetch(new Request('https://test/admin'),{})).text();
 assert.equal((html.match(/id="notifications-view"/g)||[]).length,1);
 new Function([...html.matchAll(/<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/g)].map(match => match[1]).join('\n'));
 assert.match(html,/data-feature="notifications"/);
});

import { generateKeyPairSync } from 'node:crypto';
import { sendPush } from './notifications.js';
const { privateKey } = generateKeyPairSync('rsa', { modulusLength:2048 });
const fcmEnv={FCM_SERVICE_ACCOUNT:JSON.stringify({project_id:'test-project',client_email:'sender@test.invalid',private_key:privateKey.export({type:'pkcs8',format:'pem'})})};
test('FCM sender exchanges signed credentials and sends exact audience without user emails',async()=>{
 const calls=[];
 const result=await sendPush(fcmEnv,validateCampaign(sample({kind:'push',platform:'ios'})),async(url,opts)=>{
   calls.push({url,opts});
   return Response.json(url.includes('oauth2')?{access_token:crypto.randomUUID(),expires_in:3600}:{name:'projects/test-project/messages/id'});
 });
 assert.match(result,/messages\/id$/);assert.equal(calls.length,2);
 assert.equal(calls[0].opts.body.get('assertion').split('.').length,3);
 const message=JSON.parse(calls[1].opts.body).message;
 assert.equal(message.condition,"'pdd_ru_ios' in topics");assert.equal(message.android.notification.channel_id,'admin_messages');
 assert.equal(message.data.campaignId,message.apns.headers['apns-collapse-id']);
 assert.equal(message.token,undefined);assert.equal(message.data.email,undefined);
});
test('persistent queue sends once; accepted broadcasts cannot be recalled',async()=>{
 const {call,object,data}=setup(fcmEnv);
 await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
 const msg=sample({kind:'push'});await call('/publish',msg);
 const original=globalThis.fetch;let calls=0;
 globalThis.fetch=async()=>{calls++;return Response.json({name:'projects/test-project/messages/ok'});};
 try{await object.alarm();await object.alarm();}finally{globalThis.fetch=original;}
 assert.equal(calls,1);assert.equal(data.get('message:'+msg.id).status,'accepted');
 // Sent pushes are listed in the inbox of new clients only, as news.
 const list=async q=>(await (await call('/client?app=ru&platform=ios'+q)).json()).messages;
 assert.equal((await list('')).length,0);
 assert.deepEqual((await list('&inbox=1')).map(m=>m.kind),['news']);
 // Disabling hides it from the list; it never recalls or resends the push.
 assert.equal((await call('/toggle',{id:msg.id,enabled:false})).status,200);
 assert.equal((await list('&inbox=1')).length,0);
 assert.equal((await call('/toggle',{id:msg.id,enabled:true})).status,200);
 globalThis.fetch=async()=>{calls++;return Response.json({name:'x'});};
 try{await object.alarm();}finally{globalThis.fetch=original;}
 assert.equal(calls,1);assert.equal(data.get('message:'+msg.id).status,'accepted');
});
test('queued pushes are not listed before they are sent',async()=>{
 const {call}=setup(fcmEnv);
 await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
 await call('/publish',sample({kind:'push'}));
 assert.equal((await (await call('/client?app=ru&platform=ios&inbox=1')).json()).messages.length,0);
});
test('unknown network outcome never automatically repeats a broadcast',async()=>{
 const {call,object,data}=setup(fcmEnv);
 await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
 const msg=sample({kind:'push'});await call('/publish',msg);
 const original=globalThis.fetch;let calls=0;
 globalThis.fetch=async()=>{calls++;throw new Error('timeout');};
 try{await object.alarm();await object.alarm();}finally{globalThis.fetch=original;}
 assert.equal(calls,1);assert.equal(data.get('message:'+msg.id).status,'unknown');
});
test('global push switch pauses pending broadcasts without a network call',async()=>{
 const {call,object,data}=setup(fcmEnv);
 await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
 const msg=sample({kind:'push'});await call('/publish',msg);
 await call('/config',DEFAULT_NOTIFICATION_CONFIG);
 const original=globalThis.fetch;globalThis.fetch=async()=>{throw new Error('must not send');};
 try{await object.alarm();}finally{globalThis.fetch=original;}
 assert.equal(data.get('message:'+msg.id).status,'queued');
});
test('client route clones immutable Durable Object response headers before adding CORS',async()=>{
 const env={NOTIFICATIONS:{idFromName:()=> 'state',get:()=>({fetch:async()=>Response.redirect('https://test/client',302)})}};
 const r=await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=ios'),env);
 assert.equal(r.status,302);assert.equal(r.headers.get('Access-Control-Allow-Origin'),'*');
});
test('client feed sends each CORS header once so browsers accept it',async()=>{
 const env={NOTIFICATIONS:{idFromName:()=> 'state',get:()=>({fetch:async()=>Response.json({messages:[]},{headers:{'cache-control':'no-store'}})})}};
 const r=await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=web'),env);
 assert.equal(r.status,200);assert.equal(r.headers.get('Access-Control-Allow-Origin'),'*');
 assert.equal(r.headers.get('Access-Control-Allow-Methods'),'GET, POST, OPTIONS');assert.equal(r.headers.get('cache-control'),'no-store');
 assert.deepEqual((await r.json()).messages,[]);
});

test('client feed recovers if a transient error arrives while reading the body', async t => {
  const events = [];
  t.mock.method(console, 'log', line => events.push(JSON.parse(line)));
  const calls = [];
  const env = { NOTIFICATIONS: {
    idFromName: id => id,
    get: () => {
      const stub = {};
      stub.fetch = async url => {
        calls.push({ url, stub });
        if (calls.length === 1) return new Response(new ReadableStream({
          start(controller) { controller.error(Object.assign(new Error('PRIVATE'), { retryable: true })); },
        }));
        return Response.json({ messages: [{ id: 'restored' }] }, { headers: { 'cache-control': 'no-store' } });
      };
      return stub;
    },
  } };
  const result = await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=android'), env);
  assert.equal(result.status, 200);
  assert.equal(result.headers.get('cache-control'), 'no-store');
  assert.deepEqual(await result.json(), { messages: [{ id: 'restored' }], pushTopics: [] });
  assert.equal(calls.length, 2);
  assert.notEqual(calls[0].stub, calls[1].stub);
  assert.equal(calls[0].url, calls[1].url);
  assert.equal(events[0].outcome, 'recovered');
  assert.equal(events[0].httpStatus, 200);
  assert.doesNotMatch(JSON.stringify(events), /PRIVATE/);
});

test('client feed keeps overload and HTTP errors visible without replay', async t => {
  t.mock.method(console, 'error', () => {});
  t.mock.method(console, 'log', () => {});
  for (const status of [503, 429]) {
    let attempts = 0;
    const env = { NOTIFICATIONS: { idFromName: id => id, get: () => ({ fetch: async () => {
      attempts++;
      if (status === 429) return new Response(null, { status });
      return new Response(new ReadableStream({
        start(controller) { controller.error(Object.assign(new Error('overload'), { retryable: true, overloaded: true })); },
      }));
    } }) } };
    const result = await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=android'), env);
    assert.equal(result.status, status);
    assert.equal(attempts, 1);
  }
});
import { buildPushMessage, clientMessage, userTopic } from './notifications.js';
test('customization: banner limits, https-only images/links, accent format, scheduling',()=>{
  for(const bad of [{kind:'banner',body:'x'.repeat(201)},{imageUrl:'http://x.test/a.png'},{accent:'red'},{action:'url'},{action:'hack'},{layout:'x'},{startAt:Date.now()+40*86400000}])assert.throws(()=>validateCampaign(sample(bad)));
  const start=Date.now()+3600000;
  const item=validateCampaign(sample({kind:'banner',imageUrl:'https://x.test/a.png',accent:'#112233',action:'url',actionUrl:'https://x.test',startAt:start,expiresAt:start+86400000}));
  assert.equal(item.status,'scheduled');assert.equal(campaignMatches(item,'ru','ios'),false);assert.equal(campaignMatches(item,'ru','ios',start+1),true);
  assert.equal(clientMessage(item).kind,'banner');assert.equal(clientMessage(item).status,undefined);
});
test('image banners accept image-only content and preserve the link in the client payload',()=>{
  const item=validateCampaign(sample({kind:'banner',layout:'image',title:undefined,body:undefined,imageUrl:'https://cdn.test/banner.png',action:'url',actionUrl:'https://pdd-drive.ru/tarify/'}));
  assert.equal(item.title,'');assert.equal(item.body,'');
  const message=clientMessage(item);
  assert.equal(message.layout,'image');assert.equal(message.imageUrl,'https://cdn.test/banner.png');
  assert.equal(message.action,'url');assert.equal(message.actionUrl,'https://pdd-drive.ru/tarify/?utm_source=in_app_banner&utm_medium=banner&utm_campaign='+item.id);
  assert.equal(validateCampaign(sample({kind:'banner',layout:'image',title:'',body:'',imageUrl:'https://cdn.test/banner.png'})).action,'none');
});
test('image-only layout requires an HTTPS image and is not allowed for pushes; empty messages are rejected',()=>{
  const image={layout:'image',imageUrl:'https://cdn.test/banner.png',title:'',body:''};
  for(const bad of [{...image,kind:'push'},{...image,kind:'banner',imageUrl:''},{...image,kind:'banner',imageUrl:'http://cdn.test/banner.png'},{...image,kind:'banner',imageUrl:'javascript:alert(1)'},{...image,kind:'banner',action:'url',actionUrl:''},{...image,kind:'banner',action:'url',actionUrl:'http://pdd-drive.ru'},{...image,kind:'banner',title:42},{kind:'banner',title:'',body:''},{kind:'popup',title:'',body:''}]) {
    assert.throws(()=>validateCampaign(sample(bad)));
  }
});
test('image campaigns survive publication, retry and dismissal toggles in the client feed',async()=>{
  const {call}=setup(),msg=sample({kind:'banner',layout:'image',title:'',body:'',imageUrl:'https://cdn.test/banner.webp',action:'url',actionUrl:'https://pdd-drive.ru/'});
  assert.equal((await call('/publish',msg)).status,200);
  assert.equal((await (await call('/publish',msg)).json()).duplicate,true);
  const feed=await (await call('/client?app=ru&platform=android&imageBanners=1')).json();
  assert.equal(feed.messages.length,1);assert.equal(feed.messages[0].layout,'image');assert.equal(feed.messages[0].title,'');
  assert.equal(feed.messages[0].actionUrl,'https://pdd-drive.ru/?utm_source=in_app_banner&utm_medium=banner&utm_campaign='+feed.messages[0].id);
  assert.equal((await call('/publish',{...msg,layout:'standard',title:'Новости',body:'Новые вопросы'})).status,409);
  await call('/toggle',{id:msg.id,enabled:false});
  assert.equal((await (await call('/client?app=ru&platform=android&imageBanners=1')).json()).messages.length,0);
});
test('image campaigns require explicit client capability while legacy cards remain visible',async()=>{
  const {call}=setup();
  const image=sample({kind:'banner',layout:'image',title:'',body:'',imageUrl:'https://cdn.test/banner.png'});
  const ordinary=sample({kind:'banner'});
  await call('/publish',image);await call('/publish',ordinary);
  for(const suffix of ['', '&imageBanners=0', '&imageBanners=true']) {
    const feed=await (await call('/client?app=ru&platform=ios'+suffix)).json();
    assert.deepEqual(feed.messages.map(m=>m.id),[ordinary.id]);
  }
  const feed=await (await call('/client?app=ru&platform=ios&imageBanners=1')).json();
  assert.equal(feed.messages.length,2);assert.ok(feed.messages.some(m=>m.id===image.id));
});
test('public notification route forwards image capability to the Durable Object',async()=>{
  const paths=[];
  const env={NOTIFICATIONS:{idFromName:()=> 'state',get:()=>({fetch:async path=>{paths.push(new URL(path));return Response.json({messages:[]});}})}};
  await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=web&imageBanners=1'),env);
  assert.equal(paths[0].searchParams.get('imageBanners'),'1');
  await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=web'),env);
  assert.notEqual(paths[1].searchParams.get('imageBanners'),'1');
});
test('profile cards compose image, title, text and button independently',()=>{
  for (let mask=1;mask<16;mask++) {
    const image=Boolean(mask&1),title=Boolean(mask&2),body=Boolean(mask&4),button=Boolean(mask&8);
    const item=validateCampaign(sample({kind:'profile',title:title?'Знаки без ошибок':'',body:body?'Короткая тренировка на каждый день':'',
      imageUrl:image?'https://cdn.test/profile.png':'',button,buttonText:button?'Начать':'',action:button?'game':'none',
      ...(image?{imageWidth:1080,imageHeight:mask===1?120:1440}:{})}));
    assert.equal(item.layout,image&&!title&&!body&&!button?'image':'standard');
    assert.equal(item.button,button);
    const message=clientMessage(item);
    assert.equal(message.kind,'profile');assert.equal(message.button,button);
    assert.equal(message.imageWidth,image?1080:undefined);
    assert.equal(message.imageHeight,image?(mask===1?120:1440):undefined);
  }
  assert.equal(validateCampaign(sample({kind:'profile'})).button,false,'new placement never invents a button');
  assert.equal(validateCampaign(sample({kind:'profile',body:'x'.repeat(1000)})).body.length,1000,'profile text is not constrained by the home card height');
  assert.equal(validateCampaign(sample({kind:'profile',title:'',body:'',button:true,buttonText:'Открыть',action:'tickets',layout:'image'})).layout,'standard');
});
test('profile cards reject empty content, incomplete buttons and malformed image dimensions',()=>{
  for (const bad of [
    {title:'',body:'',button:false},
    {title:'',body:'',button:true,buttonText:'Открыть',action:'none'},
    {button:true,buttonText:'',action:'tickets'},
    {button:true,buttonText:'Открыть',action:'url',actionUrl:'http://test.invalid'},
    {button:'true',buttonText:'Открыть',action:'tickets'},
    {body:'x'.repeat(1001)},
  ]) assert.throws(()=>validateCampaign(sample({kind:'profile',...bad})));
  for (const dims of [
    {imageWidth:1080},{imageHeight:720},{imageWidth:0,imageHeight:720},
    {imageWidth:1080,imageHeight:20001},{imageWidth:1.5,imageHeight:720},
    {imageWidth:'1080',imageHeight:720},{imageWidth:null,imageHeight:720},
  ]) assert.throws(()=>validateCampaign(sample({kind:'profile',imageUrl:'https://cdn.test/p.png',...dims})),/Размер картинки/);
  assert.throws(()=>validateCampaign(sample({kind:'profile',imageWidth:1080,imageHeight:720})),/Размер картинки/);
  assert.equal(validateCampaign(sample({kind:'profile',imageUrl:'https://cdn.test/p.png',imageWidth:20000,imageHeight:1})).imageHeight,1);
  assert.equal(clientMessage(validateCampaign(sample({kind:'profile',imageUrl:'https://cdn.test/p.png'}))).imageWidth,undefined,'metadata remains optional for older saved drafts and direct API callers');
});
test('profile cards and profile pushes are never delivered to clients without the exact capability',async()=>{
  const {call}=setup(fcmEnv);
  await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
  const ordinary=sample({kind:'banner'});
  const profile=sample({kind:'profile'});
  const image=sample({kind:'profile',title:'',body:'',imageUrl:'https://cdn.test/p.png'});
  const button=sample({kind:'profile',title:'',body:'',button:true,buttonText:'Тренироваться',action:'tickets'});
  const push=sample({kind:'push',inAppKind:'profile'});
  for (const message of [ordinary,profile,image,button,push]) assert.equal((await call('/publish',message)).status,200);
  for (const suffix of ['', '&profileBanners=0', '&profileBanners=true', '&imageBanners=1&imagePopups=1&inbox=1']) {
    const messages=(await (await call('/client?app=ru&platform=ios'+suffix)).json()).messages;
    assert.deepEqual(messages.map(m=>m.id),[ordinary.id]);
  }
  const messages=(await (await call('/client?app=ru&platform=ios&profileBanners=1')).json()).messages;
  assert.equal(messages.length,5,'profile capability includes image-only composition');
  assert.equal(messages.find(m=>m.id===image.id).layout,'image');
  assert.deepEqual([messages.find(m=>m.id===push.id).kind,messages.find(m=>m.id===push.id).push],['profile',true]);
});
test('profile dimensions survive publication and distinguish idempotent requests',async()=>{
  const {call}=setup();
  const message=sample({kind:'profile',imageUrl:'https://cdn.test/p.png',imageWidth:1080,imageHeight:180});
  assert.equal((await call('/publish',message)).status,200);
  assert.equal((await (await call('/publish',message)).json()).duplicate,true);
  assert.equal((await call('/publish',{...message,imageHeight:1200})).status,409);
  const list=async()=> (await (await call('/client?app=ru&platform=web&profileBanners=1')).json()).messages;
  assert.deepEqual((await list()).map(m=>[m.imageWidth,m.imageHeight]),[[1080,180]]);
  await call('/toggle',{id:message.id,enabled:false});assert.equal((await list()).length,0);
  await call('/toggle',{id:message.id,enabled:true});assert.equal((await list()).length,1);
});
test('a profile test with an attributed link aliases its identical broadcast, preserving different destinations',async()=>{
  const {call,data}=setup();
  const content={kind:'profile',imageUrl:'https://cdn.test/p.png',imageWidth:1080,imageHeight:180,
    button:true,buttonText:'Подробнее',action:'url',actionUrl:'https://pdd-drive.ru/tarify/?offer=profile'};
  const personal=sample({...content,target:'me@test.invalid'});
  const broadcast=sample(content);
  const another=sample({...content,actionUrl:'https://pdd-drive.ru/'});
  await call('/publish',personal);await call('/publish',broadcast);await call('/publish',another);
  data.get('message:'+personal.id).createdAt=Date.now()-20;
  data.get('message:'+broadcast.id).createdAt=Date.now()-10;
  const messages=(await (await call('/client?app=ru&platform=ios&profileBanners=1&email=me@test.invalid')).json()).messages;
  assert.equal(messages.length,2);
  const received=messages.find(m=>m.id===broadcast.id);
  assert.deepEqual(received.seenIds,[personal.id]);
  assert.equal(new URL(received.actionUrl).searchParams.get('utm_campaign'),broadcast.id,'delivery keeps the real campaign attribution');
  assert.equal(new URL(received.actionUrl).searchParams.get('utm_medium'),'profile');
  assert.equal(messages.find(m=>m.id===another.id).seenIds,undefined,'different destinations never share dismissals');
});
test('public notification route forwards profile capability without enabling it for old clients',async()=>{
  const paths=[];
  const env={NOTIFICATIONS:{idFromName:()=> 'state',get:()=>({fetch:async path=>{paths.push(new URL(path));return Response.json({messages:[]});}})}};
  for (const suffix of ['&profileBanners=1','','&profileBanners=true']) {
    await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=web'+suffix),env);
  }
  assert.equal(paths[0].searchParams.get('profileBanners'),'1');
  assert.equal(paths[1].searchParams.get('profileBanners'),'');
  assert.equal(paths[2].searchParams.get('profileBanners'),'true');
});
test('push payload carries image, accent, action and iOS mutable-content',()=>{
  const m=buildPushMessage(validateCampaign(sample({kind:'push',emoji:'🎉',imageUrl:'https://x.test/a.png',accent:'#112233',action:'game'})));
  assert.equal(m.notification.image,'https://x.test/a.png');assert.equal(m.notification.title,'🎉 Новости');
  assert.equal(m.android.notification.color,'#112233');assert.equal(m.apns.payload.aps['mutable-content'],1);
  assert.equal(m.apns.fcm_options.image,'https://x.test/a.png');assert.equal(m.data.action,'game');
});
test('push with inApp shows as popup in client feed; scheduled push waits',async()=>{
  const {call,object,data}=setup(fcmEnv);
  await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
  const msg=sample({kind:'push',inApp:true,platform:'ios'});await call('/publish',msg);
  const feed=await (await call('/client?app=ru&platform=ios')).json();
  assert.equal(feed.messages.length,1);assert.equal(feed.messages[0].kind,'popup');assert.equal(feed.messages[0].push,true);
  const later=sample({kind:'push',startAt:Date.now()+3600000,expiresAt:Date.now()+7200000});await call('/publish',later);
  const original=globalThis.fetch;let calls=0;globalThis.fetch=async()=>{calls++;return Response.json({name:'ok'});};
  try{await object.alarm();await object.alarm();}finally{globalThis.fetch=original;}
  assert.equal(calls,1);assert.equal(data.get('message:'+later.id).status,'queued');
  assert.equal((await call('/delete',{id:later.id})).status,200);assert.equal(data.has('message:'+later.id),false);
});
test('personal account test targeting delivers only to matching email or userId and uses personal push topic',async()=>{
  const {call}=setup();
  const personal=sample({target:'  Admin@Test.ru  ',platform:'ios'});
  await call('/publish',personal);
  assert.equal((await (await call('/client?app=ru&platform=ios')).json()).messages.length,0);
  assert.equal((await (await call('/client?app=ru&platform=ios&email=other@test.ru')).json()).messages.length,0);
  assert.equal((await (await call('/client?app=ru&platform=ios&email=admin@test.ru')).json()).messages.length,1);
  assert.equal((await (await call('/client?app=ru&platform=ios&userId=admin@test.ru')).json()).messages.length,1);
  const topic='pdd_account_'+'a'.repeat(64);
  personal.targetTopic=topic;
  assert.throws(()=>pushCondition({...personal,targetTopic:''}),/защищённым аккаунтом/);
  assert.equal(pushCondition(validateCampaign({...personal,kind:'push'})),`'${topic}' in topics && 'pdd_ru_ios' in topics`);
  assert.equal(pushCondition(validateCampaign({...personal,kind:'push',platform:'all'})),`'${topic}' in topics`);
});
test('campaign editor is Russia-only, without global switches or release settings',async()=>{
  const html=await(await worker.fetch(new Request('https://test/admin'),{})).text();
  assert.doesNotMatch(html,/data-nt-config|id="up-form"/);
  assert.doesNotMatch(html.match(/<form id="nt-form"[\s\S]*?<\/form>/)[0], /Беларусь|Сербия/);
  assert.match(html,/id="nt-target"/);
  assert.match(html,/id="nt-test"/);
});
test('alarm route dispatches due pushes and onFormEdit handles form events',async()=>{
  const {call}=setup(fcmEnv);
  await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
  const res=await call('/alarm');
  assert.equal(res.status,200);
  assert.equal((await res.json()).ok,true);
  const html=await(await worker.fetch(new Request('https://test/admin'),{})).text();
  assert.match(html,/function onFormEdit/);
});



test('windows and banners compose optional title, text and button',()=>{
  const popup=validateCampaign(sample({kind:'popup',title:'',body:'',layout:'standard',imageUrl:'https://cdn.test/p.png',action:'url',actionUrl:'https://pdd-drive.ru/',buttonText:'Открыть'}));
  assert.equal(popup.layout,'image');assert.equal(popup.button,false);assert.equal(popup.buttonText,'');
  const titleOnly=validateCampaign(sample({title:'Новая версия',body:'',button:false,buttonText:'x',dismissText:'Позже'}));
  assert.equal(titleOnly.layout,'standard');assert.equal(titleOnly.body,'');assert.equal(titleOnly.button,false);assert.equal(titleOnly.buttonText,'');assert.equal(titleOnly.dismissText,'');
  const textOnly=validateCampaign(sample({kind:'banner',title:'',body:'Обновитесь',layout:'image'}));
  assert.equal(textOnly.layout,'standard');assert.equal(textOnly.button,true);
  assert.equal(clientMessage(titleOnly).button,false);
  assert.equal(clientMessage({...titleOnly,button:undefined}).button,true,'legacy campaigns keep their button');
  assert.throws(()=>validateCampaign(sample({title:'',body:'',imageUrl:''})));
});
test('picture-only windows require the newer client capability',async()=>{
  const {call}=setup(),msg=sample({kind:'popup',title:'',body:'',imageUrl:'https://cdn.test/p.png'});
  assert.equal((await call('/publish',msg)).status,200);
  assert.equal((await (await call('/client?app=ru&platform=android&imageBanners=1')).json()).messages.length,0);
  assert.equal((await (await call('/client?app=ru&platform=android&imagePopups=1')).json()).messages.length,0);
  const feed=await (await call('/client?app=ru&platform=android&imageBanners=1&imagePopups=1')).json();
  assert.equal(feed.messages.length,1);assert.equal(feed.messages[0].kind,'popup');assert.equal(feed.messages[0].layout,'image');
});

test('in-app messages can target one Android store',async()=>{
  for(const bad of [{platform:'ios',store:'play'},{platform:'android',store:'apple'},{kind:'push',platform:'android',store:'rustore'}])assert.throws(()=>validateCampaign(sample(bad)));
  const {call}=setup(),msg=sample({platform:'android',store:'rustore'});
  assert.equal((await call('/publish',msg)).status,200);
  const feed=async q=>(await (await call('/client?app=ru&platform=android'+q)).json()).messages.length;
  assert.equal(await feed('&store=rustore'),1);
  assert.equal(await feed('&store=play'),0);
  assert.equal(await feed(''),0,'builds without a store never get store-only messages');
  assert.equal(validateCampaign(sample()).store,'all');
});

test('inbox news reach only clients with the notification inbox',async()=>{
  assert.equal(validateCampaign(sample({kind:'news',title:'',body:'',imageUrl:'https://cdn.test/n.png'})).layout,'image','a picture alone is a valid inbox entry');
  const {call}=setup(),msg=sample({kind:'news',title:'Оплата по СБП',body:'Премиум теперь можно купить по СБП',action:'premium',buttonText:'Открыть'});
  assert.equal((await call('/publish',msg)).status,200);
  assert.equal((await (await call('/client?app=ru&platform=android')).json()).messages.length,0,'old clients would show news as a popup');
  const feed=await (await call('/client?app=ru&platform=android&inbox=1')).json();
  assert.equal(feed.messages.length,1);assert.equal(feed.messages[0].kind,'news');assert.equal(feed.messages[0].action,'premium');
  assert.ok(feed.messages[0].createdAt>0);
});

test('a push chooses how devices without it see it: inbox, window or banner',async()=>{
  assert.equal(validateCampaign(sample({kind:'push'})).inAppKind,'news');
  assert.equal(validateCampaign(sample({kind:'push',inApp:true})).inAppKind,'popup','old editor flag');
  assert.throws(()=>validateCampaign(sample({kind:'push',inAppKind:'modal'})));
  assert.throws(()=>validateCampaign(sample({kind:'push',inAppKind:'banner',body:'x'.repeat(201)})),/баннера/);
  const {call}=setup(fcmEnv);
  await call('/config',{...DEFAULT_NOTIFICATION_CONFIG,pushEnabled:true});
  const msg=sample({kind:'push',inAppKind:'banner',platform:'android'});
  assert.equal((await call('/publish',msg)).status,200);
  const feed=await (await call('/client?app=ru&platform=android&inbox=1')).json();
  assert.deepEqual(feed.messages.map(m=>[m.kind,m.push]),[['banner',true]]);
  const plain=clientMessage(validateCampaign(sample({kind:'banner'})));
  assert.equal(plain.push,false);
});
test('a push needs only one line of text; empty lines are omitted from the payload',()=>{
  const titleOnly=buildPushMessage(validateCampaign(sample({kind:'push',body:''})));
  assert.deepEqual(titleOnly.notification,{title:'Новости'});
  const textOnly=buildPushMessage(validateCampaign(sample({kind:'push',title:'',emoji:'🎉'})));
  assert.deepEqual(textOnly.notification,{body:'Новые вопросы'});
});
test('any set of platforms: exact matching, store only narrows Android, pushes skip web',()=>{
  const two=validateCampaign(sample({platforms:['web','ios']}));
  assert.equal(two.platform,'some');assert.equal(two.platforms,'ios,web');
  assert.deepEqual(['ios','android','web'].map(p=>campaignMatches(two,'ru',p)),[true,false,true]);
  assert.equal(validateCampaign(sample({platforms:['ios','android','web']})).platform,'all');
  assert.equal(validateCampaign(sample({platforms:['android']})).platform,'android');
  for(const bad of [{platforms:[]},{platforms:['ios','tv']},{platform:'some'},{kind:'push',platforms:['ios','web']}])assert.throws(()=>validateCampaign(sample(bad)));
  const store=validateCampaign(sample({platforms:['ios','android'],store:'rustore'}));
  assert.equal(campaignMatches(store,'ru','ios'),true);
  assert.equal(campaignMatches(store,'ru','android',Date.now(),{},'play'),false);
  assert.equal(campaignMatches(store,'ru','android',Date.now(),{},'rustore'),true);
  const push=validateCampaign(sample({kind:'push',platforms:['ios','android']}));
  assert.equal(pushCondition(push),"'pdd_ru_ios' in topics || 'pdd_ru_android' in topics");
  const mine=validateCampaign(sample({kind:'push',platforms:['android'],target:'me@test.ru',targetTopic:'pdd_account_'+'b'.repeat(64)}));
  assert.equal(pushCondition(mine),`'pdd_account_${'b'.repeat(64)}' in topics && 'pdd_ru_android' in topics`);
});

test('each combination of user categories matches exactly; legacy campaigns reach everyone', async () => {
  const categories = ['guest', 'registered', 'premium'];
  const users = [{}, {userId:'google_free'}, {userId:'google_paid',premiumActive:true}];
  const {call} = setup();
  for (let mask=1;mask<8;mask++) {
    const audiences = categories.filter((_, i) => mask & (1 << i));
    const msg = sample({audiences});
    assert.equal((await call('/publish', msg)).status, 200);
    assert.equal((await (await call('/publish', {...msg,audiences:[...audiences].reverse()})).json()).duplicate, true);
    const validated = validateCampaign(msg);
    users.forEach((user, i) => assert.equal(campaignMatches(validated,'ru','ios',Date.now(),user), audiences.includes(categories[i])));
    assert.equal((await call('/publish', {...msg,audiences:mask===7?['guest']:categories})).status, 409);
  }
  for (const audiences of [[], ['unknown'], 'premium', null, ['guest', false]]) assert.throws(() => validateCampaign(sample({audiences})), /категорию/);
  for (const user of users) assert.equal(campaignMatches({...validateCampaign(sample()),audiences:undefined},'ru','ios',Date.now(),user), true);
  // A personal test is delivered to the selected test account even when it
  // belongs to another category; the subsequent broadcast keeps its filter.
  const personal = validateCampaign(sample({target:'google_free',audiences:['guest']}));
  assert.equal(campaignMatches(personal,'ru','ios',Date.now(),users[1]), true);
  assert.equal(campaignMatches({...personal,target:''},'ru','ios',Date.now(),users[1]), false);
  assert.throws(() => validateCampaign(sample({kind:'push',audiences:['premium']})), /отключите пуш/);
});

test('store checkboxes accept either or both stores and reject an empty selection', () => {
  assert.equal(validateCampaign(sample({stores:['play','rustore']})).store, 'all');
  for (const store of ['play','rustore']) {
    const msg=validateCampaign(sample({platforms:['ios','android'],stores:[store],audiences:['premium']}));
    assert.equal(msg.store, store);
    assert.equal(campaignMatches(msg,'ru','ios',Date.now(),{userId:'paid',premiumActive:true}), true);
    assert.equal(campaignMatches(msg,'ru','android',Date.now(),{userId:'paid',premiumActive:true},store), true);
    assert.equal(campaignMatches(msg,'ru','android',Date.now(),{userId:'paid',premiumActive:true},store==='play'?'rustore':'play'), false);
    assert.equal(campaignMatches(msg,'ru','android',Date.now(),{userId:'paid'},store), false);
  }
  for (const stores of [[], ['unknown'], 'play', null]) assert.throws(() => validateCampaign(sample({stores})), /магазин/);
});

test('public feed derives categories from the current profile, ignoring forged parameters and stale session premium', async () => {
  const kv=new Map(), env={SESSION_SECRET:crypto.randomUUID(),INSTALLS:{get:async key=>kv.get(key)??null}};
  const {call}=setup();
  env.NOTIFICATIONS={idFromName:()=> 'state',get:()=>({fetch:(url,init)=>call(new URL(url).pathname+new URL(url).search, init?.body?JSON.parse(init.body):undefined)})};
  const messages={};
  for (const audience of ['guest','registered','premium']) {
    const msg=sample({kind:'news',audiences:[audience]});
    assert.equal((await call('/publish',msg)).status,200);messages[audience]=msg.id;
  }
  const id='google_current';
  const token=await signSession(env,{user:{id,email:'current@test.invalid',isPremium:true},generation:'',expiresAt:Date.now()+86400000});
  const read=async signed=>{
    const r=await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=ios&inbox=1&userId=someone_else&audiences=premium&premiumActive=1&isPremium=true',{
      headers:signed?{authorization:'Bearer '+token}:{},
    }),env);
    assert.equal(r.status,200);return (await r.json()).messages.map(m=>m.id);
  };
  assert.deepEqual(await read(false),[messages.guest]);
  for (const [profile,category] of [
    [{id,isPremium:false},'registered'],
    [{id,isPremium:true,premiumExpiresAt:new Date(Date.now()+86400000).toISOString()},'premium'],
    [{id,isPremium:true,premiumExpiresAt:new Date(Date.now()-1000).toISOString()},'registered'],
    [{id,isPremium:true,premiumExpiresAt:null},'premium'],
    [{id,isPremium:true,premiumExpiresAt:'invalid'},'registered'],
  ]) {
    kv.set('user:'+id,JSON.stringify(profile));
    assert.deepEqual(await read(true),[messages[category]]);
  }
});

test('feed reads the live profile with the session and never uses it after revocation', async () => {
  const id = 'google_feed', reads = [], calls = [];
  let revoked = null;
  const env = {
    SESSION_SECRET: crypto.randomUUID(), INSTALLS: {},
    ACCOUNTS: { idFromName: x => x, get: () => ({ fetch: async (url, { body }) => {
      reads.push([new URL(url).pathname, JSON.parse(body).keys]);
      return Response.json({ values: [null, revoked, JSON.stringify({ id, isPremium: true, premiumExpiresAt: null })] });
    } }) },
    NOTIFICATIONS: { idFromName: x => x, get: () => ({ fetch: async url => {
      calls.push(new URL(url).searchParams);
      return Response.json({ messages: [] });
    } }) },
  };
  const token = await signSession(env, { user: { id }, generation: '', expiresAt: Date.now() + 60000 });
  const feed = async () => (await worker.fetch(new Request('https://test/api/notifications?app=ru&platform=android',
    { headers: { authorization: 'Bearer ' + token } }), env)).json();
  assert.equal((await feed()).pushTopics.length, 1);
  assert.equal(calls[0].get('premiumActive'), '1');
  revoked = String(Date.now() + 60000);
  assert.deepEqual((await feed()).pushTopics, []);
  assert.equal(calls[1].get('userId'), '');
  assert.equal(calls[1].get('premiumActive'), '0');
  assert.equal(reads.length, 2);
  for (const [path, keys] of reads) {
    assert.equal(path, '/_account/read-many');
    assert.equal(keys[2], 'user:' + id);
  }
});
