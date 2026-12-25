import { test } from 'node:test';
import {generateKeyPair, exportJWK, exportPKCS8, SignJWT} from 'jose';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import worker from '../worker.js';
import { issueSwitch, revokeSwitch } from '../admin_switch.js';
import { digest, hex } from '../http.js';

function fixture() {
  const sql = new DatabaseSync(':memory:');
  sql.exec('PRAGMA foreign_keys=ON');
  sql.exec(readFileSync(new URL('../migrations/0001_israel.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../migrations/0002_study.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../migrations/0003_admin.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../migrations/0004_telegram.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../migrations/0005_illustrations.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../migrations/0006_subscription_checks.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../migrations/0007_admin_switch.sql',import.meta.url),'utf8'));
  sql.exec(readFileSync(new URL('../migrations/0008_profile.sql',import.meta.url),'utf8'));
  const limiter = {limit:()=>({success:true})};
  const env = {COUNTRY:'il',IL_LOGIN:limiter,IL_LIMIT:limiter,IL_SEND_LIMIT:limiter,IL_DB:{
    prepare(query) {
      const statement = sql.prepare(query);
      let args = [];
      return {
        bind(...values) { args = values.map(v => v instanceof ArrayBuffer ? new Uint8Array(v) : v); return this; },
        first:()=>statement.get(...args),
        all:()=>({results:statement.all(...args)}),
        run:()=>{
          const total = () => sql.prepare('SELECT total_changes() AS n').get().n;
          const before = total();
          statement.run(...args);
          return {meta:{changes:total()-before}};
        },
      };
    },
    batch(queries) {
      sql.exec('BEGIN');
      try {
        const results = queries.map(q => ({...q.all(),meta:sql.prepare('SELECT changes() AS changes').get()}));
        sql.exec('COMMIT');
        return results;
      } catch(e) { sql.exec('ROLLBACK'); throw e; }
    },
  }};
  const call = (path,body,headers={})=>worker.fetch(new Request('https://example.invalid'+path,{
    method:body === undefined ? 'GET' : 'POST',
    headers:{'content-type':'application/json','x-pdd-app':'online.pdddrive.israel',...headers},
    body:JSON.stringify(body),
  }),env);
  return {call,sql,env};
}
const random = () => hex(crypto.getRandomValues(new Uint8Array(32)));
async function login(sql,id) {
  const token = 'il_'+random();
  sql.prepare('INSERT INTO il_accounts(id,profile,created) VALUES(?,?,?)').run(id,'{}',Date.now());
  sql.prepare('INSERT INTO il_sessions VALUES(?,?,?)').run(await digest(token),id,Date.now()+100000);
  return {authorization:'Bearer '+token};
}

test('configuration pins the IL worker and a single IL database without domain routes',()=>{
  const config = readFileSync(new URL('../wrangler.toml',import.meta.url),'utf8');
  assert.match(config,/^name = "pdd-israel-api"/);
  assert.equal(config.match(/database_id = /g).length,1);
  assert.match(config,/database_name = "pdd-israel-db"/);
  assert.doesNotMatch(config,/routes?\s*=|script_name|kv_namespaces|services/);
  assert.equal(config.match(/durable_objects/g).length,1);
  assert.match(config,/\[\[durable_objects\.bindings\]\]\s+name = "IL_REVIEWS"\s+class_name = "IsraelStoreReviews"/);
  assert.match(config,/new_sqlite_classes = \["IsraelStoreReviews"\]/);
});
test('isolation, health, throttling and unavailable providers',async()=>{
  const {call,env} = fixture();
  assert.equal((await call('/health')).status,200);
  assert.equal((await call('/api/notifications?app=ru')).status,403);
  assert.equal((await call('/',{country:'ru',kind:'new'})).status,403);
  assert.equal((await call('/',{country:'il'},{'x-pdd-app':'other'})).status,403);
  assert.equal((await call('/api/user/progress')).status,401);
  assert.equal((await call('/api/auth/session',{provider:'apple',credential:'bad'})).status,401);
  assert.equal((await call('/api/auth/session',{provider:'google',credential:'bad'})).status,501);
  env.COUNTRY='other';
  assert.equal((await call('/health')).status,503);
  env.COUNTRY='il';
  env.IL_LIMIT={limit:()=>({success:false})};
  assert.equal((await call('/health')).status,429);
});
test('idempotent telemetry, no raw device ID, reports for all classes',async()=>{
  const {call,sql} = fixture();
  const device = random().slice(0,32);
  for(let i=0;i<2;i++){
    assert.equal((await call('/',{country:'il',kind:'new',install_id:device})).status,200);
    assert.equal((await call('/api/usage',{installId:device,events:[{id:'abc',ts:1,feature:'feed'}]})).status,200);
  }
  assert.equal(sql.prepare('select count(*) n from il_events').get().n,1);
  assert.equal(sql.prepare('select count(*) n from il_installs').get().n,1);
  assert.notEqual(sql.prepare('select device from il_installs').get().device,device);
  for (const category of ['B','A','C1','C','D','1']) {
    assert.equal((await call('/',{country:'il',kind:'report',question_id:'1',category,message:'בדיקה'})).status,200);
  }
  assert.equal(sql.prepare('select count(*) n from il_reports').get().n,6);
});
test('guest support checks the credential on text and photos and receives operator replies',async()=>{
  const {call,sql} = fixture();
  const key = random(), clientId='guest_v2_'+await digest(key), headers={'x-support-secret':key};
  const body = {clientId,text:'בדיקה',imageBase64:btoa('\xff\xd8\xff'+'a'.repeat(760000))};
  const result = await (await call('/api/support/send',body,headers)).json();
  assert.equal(result.message.text,body.text);
  const file = result.message.imageUrl+'&clientId='+clientId;
  assert.equal((await call(file)).status,403);
  assert.equal((await (await call(file,undefined,headers)).arrayBuffer()).byteLength,760003);
  const path = '/api/support/messages?clientId='+clientId;
  assert.equal((await call(path,undefined,{'x-support-secret':random()})).status,403);
  sql.prepare("INSERT INTO il_messages(id,client,sender,text,ts) VALUES('reply',?,'support','OK',?)").run(clientId,result.message.ts+1);
  const thread = await (await call(path,undefined,headers)).json();
  assert.deepEqual(thread.messages.map(m=>m.text),[body.text,'OK']);
});
test('six categories, versioned merge, favourites, resets, account isolation and deletion',async()=>{
  const {call,sql} = fixture();
  const userId='apple_test', headers = await login(sql,userId);
  const read = '/api/user/progress';
  const sync = progress=>call(read+'/sync',{userId,progress},headers);
  assert.equal((await call(read+'?userId=other',undefined,headers)).status,403);
  const data = {favoritesC1:['a'],favoriteStatesC1:{a:{present:true,updatedAt:1}}};
  for (const c of ['B','A','C1','C','D','1']) data['questionProgress'+c]={q:{answeredAt:4}};
  assert.equal((await sync(data)).status,200);
  await sync({favoriteStatesC1:{a:{present:false,updatedAt:2}},questionProgressC:{q:{answeredAt:2}}});
  const {progress} = await (await call(read,undefined,headers)).json();
  assert.deepEqual(progress.favoritesC1,[]);
  for (const c of ['B','A','C1','C','D','1']) assert.equal(progress['questionProgress'+c].q.answeredAt,4);
  assert.equal(progress.game,undefined);
  await sync({resetAt:5});
  assert.deepEqual((await (await sync(data)).json()).progress.questionProgress1,{});
  assert.equal((await (await call('/api/user/sync',{id:userId,isPremium:true},headers)).json()).isPremium,false);
  assert.equal((await call('/api/user/delete',{userId},headers)).status,200);
  assert.equal((await call(read,undefined,headers)).status,401);
});
test('the same offline answer is credited once, on both leaderboards',async()=>{
  const {sql,call} = fixture();
  const userId = 'apple_first', headers = await login(sql,userId);
  const sync = ()=>call('/api/user/progress/sync',{userId,progress:{
    questionProgressC1:{'12':{isCorrect:true,answeredAt:10}},
    ticketProgressD:{'22':{totalAnswered:30,correctAnswers:26,answeredAt:12}},
  }},headers);
  const results = await Promise.all([sync(),sync()]);
  const points = await Promise.all(results.map(async r=>(await r.json()).ratingAwarded));
  assert.deepEqual(points.sort(),[0,135]);
  const overview = await (await call('/api/user/rating/overview',undefined,headers)).json();
  assert.equal(overview.weekScore,135);
  assert.equal(overview.seasonScore,135);
  assert.equal(overview.cohort.me.rank,1);
  const month = await (await call('/api/user/rating/season',undefined,headers)).json();
  assert.equal(month.me.score,135);
});

test('invitation applies once, never to self or an older account',async()=>{
  const {sql,call} = fixture();
  const a = await login(sql,'apple_a'), b = await login(sql,'apple_b');
  sql.exec("UPDATE il_accounts SET created=created-10000 WHERE id='apple_a'");
  sql.exec("UPDATE il_accounts SET profile=json_object('email',id)");
  const info = async h=>(await call('/api/user/referral',undefined,h)).json();
  const claim = async (code,h)=>(await call('/api/user/promo/claim',{code},h)).json();
  const one = (await info(a)).code, two = (await info(b)).code;
  assert.equal((await claim(one,a)).error,'cannot_refer_self');
  assert.equal((await claim(two,a)).error,'referral_ineligible');
  const applied = await claim(one,b);
  assert.equal(applied.daysAdded,2);
  assert.equal(applied.alreadyApplied,false);
  const again = await claim(one,b);
  assert.equal(again.alreadyApplied,true);
  assert.equal(again.premiumExpiresAt,applied.premiumExpiresAt);
  assert.equal((await info(a)).invitedCount,1);
});

async function operator(call,env){
  const password=random();
  env.IL_ADMIN_HASH=await digest(password);
  const origin='https://example.invalid';
  const response=await call('/api/admin/login',{password},{origin});
  assert.equal(response.status,200);
  const cookie=response.headers.get('set-cookie').split(';')[0];
  return {origin,cookie,'x-admin-csrf':(await response.json()).csrf};
}
test('admin sections require their own login, origin and CSRF token; logout revokes access',async()=>{
  const {call,env} = fixture();
  const headers=await operator(call,env);
  const path='/api/admin/';
  const panel=await call('/admin');
  assert.equal(panel.status,302);
  // A redirect without its own fragment preserves legacy #support/<topic>.
  const shared='https://pdd-install-notifier.sergei-pdd.workers.dev/admin?country=il';
  assert.equal(panel.headers.get('location'),shared);
  assert.equal((await call('/admin?section=support')).headers.get('location'),shared+'#support');
  for(const section of ['analytics','tasks','links','publications','users','ai','offers','paywall','promocodes','economy','notifications','support','reports','diagnostics']){
    assert.equal((await call(path+section)).status,401);
    assert.equal((await call(path+section,undefined,headers)).status,200,section);
  }
  for(const h of [{origin:'https://other.invalid'},{'x-admin-csrf':''}]){
    assert.equal((await call(path+'tasks',{}, {...headers,...h})).status,403);
  }
  assert.equal((await call(path+'tasks',{title:'test',detail:'one',state:'todo'},headers)).status,200);
  assert.equal((await call(path+'logout',{},headers)).status,200);
  assert.equal((await call(path+'users',undefined,headers)).status,401);
});
test('promo codes, limit and idempotent admin grants',async()=>{
  const {call,env,sql} = fixture();
  const admin=await operator(call,env),a=await login(sql,'apple_1'),b=await login(sql,'apple_2');
  const grant={grant:crypto.randomUUID(),account:'apple_1',days:1};
  await call('/api/admin/users',grant,admin);
  await call('/api/admin/users',grant,admin);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_grants').get().n,1);
  const code='ILTEST';
  assert.equal((await call('/api/admin/promocodes',{code,days:7,quota:1},admin)).status,200);
  const claim=async h=>(await call('/api/user/promo/claim',{code},h)).json();
  const first=await claim(a);
  assert.equal(first.daysAdded,7);
  assert.equal((await claim(a)).premiumExpiresAt,first.premiumExpiresAt);
  assert.equal((await claim(b)).error,'promo_exhausted');
});
test('IL operator replies to the correct guest and targets notices by language',async()=>{
  const {call,env} = fixture();
  const admin=await operator(call,env),key=random(),clientId='guest_v2_'+await digest(key),guest={'x-support-secret':key};
  await call('/api/support/send',{clientId,text:'שלום'},guest);
  assert.equal((await call('/api/admin/support',{client:clientId,text:'OK'},admin)).status,200);
  assert.equal((await (await call('/api/support/messages?clientId='+clientId,undefined,guest)).json()).messages.at(-1).text,'OK');
  assert.equal((await call('/api/admin/notifications',{language:'he',kind:'news',title:'שלום',body:'בדיקה',days:2,destination:'feed'},admin)).status,200);
  const feed=async lang=>(await (await call('/api/notifications?app=il&language='+lang)).json()).messages;
  assert.equal((await feed('he')).length,1);
  assert.equal((await feed('ru')).length,0);
});
test('AI respects quota, locale and login while receipt verification fails closed',async()=>{
  const {call,env,sql}=fixture();
  const headers=await login(sql,'google_1');
  const result=await call('/api/user/purchase',{userId:'google_1',store:'googleplay'},headers);
  assert.equal(result.status,503);
  const payload={locale:'he',installationId:random().slice(0,32),questionText:'?',answers:['yes','no'],correctAnswerIndex:1};
  env.IL_AI={run:async(_,input)=>({response:input.messages[0].content.includes('Hebrew')?'בדיקה':''})};
  assert.equal((await call('/api/ai/chat',{...payload,userMessage:'?'})).status,401);
  for(const remaining of [2,1,0])assert.equal((await (await call('/api/ai/chat',payload)).json()).remaining,remaining);
  assert.equal((await call('/api/ai/chat',payload)).status,429);
});

test('analytics uses local midnight and unique dates over Jerusalem DST',async()=>{
  const {analyticsRange}=await import('../periods.js');
  const spring=analyticsRange(Date.parse('2026-03-27T21:10:00Z'),3);
  assert.deepEqual(spring.keys,['2026-03-26','2026-03-27','2026-03-28']);
  assert.equal(spring.start,Date.parse('2026-03-25T22:00:00Z'));
  const fall=analyticsRange(Date.parse('2026-10-25T21:55:00Z'),2);
  assert.deepEqual(fall.keys,['2026-10-24','2026-10-25']);
  assert.equal(fall.start,Date.parse('2026-10-23T21:00:00Z'));
});

test('only active HTTPS links redirect, stale changes are rejected, admin rotation ends sessions',async()=>{
  const {call,env}=fixture();
  const admin=await operator(call,env);
  const path='/api/admin/links';
  const item={title:'A',detail:'https://example.org/',state:'active'};
  assert.equal((await call(path,{...item,detail:'javascript:alert(1)'},admin)).status,400);
  assert.equal((await call(path,item,admin)).status,200);
  const [link]=(await (await call(path,undefined,admin)).json()).rows;
  const go=()=>call('/r/'+link.id);
  assert.equal((await go()).headers.get('location'),item.detail);
  assert.equal((await call(path,{...link,updated:0},admin)).status,409);
  assert.equal((await call(path,{...link,state:'archive'},admin)).status,200);
  assert.equal((await go()).status,404);
  env.IL_ADMIN_HASH=await digest(random());
  assert.equal((await call(path,undefined,admin)).status,401);
});

test('notification metrics count a device once per event and a stopped campaign disappears',async()=>{
  const {call,env}=fixture();
  const admin=await operator(call,env);
  const path='/api/admin/notifications';
  await call(path,{language:'*',kind:'popup',title:'Hello',body:'World',days:1,destination:'topics'},admin);
  const get=async()=> (await (await call(path,undefined,admin)).json()).rows[0];
  const {id}=await get();
  const data={installId:random().slice(0,32),events:['view','click'].map(event=>({ts:Date.now(),campaignId:id,event}))};
  for(let i=0;i<2;i++)assert.equal((await call('/api/notifications/events',data)).status,200);
  const row=await get();
  assert.equal(row.views,1);
  assert.equal(row.clicks,1);
  assert.equal((await call(path,{action:'stop',id},admin)).status,200);
  assert.deepEqual((await (await call('/api/notifications')).json()).messages,[]);
});

test('Play review credentials authenticate only an isolated ordinary account', async () => {
  const {call,env,sql} = fixture();
  const code=random().slice(0,32);
  const body={provider:'review',credential:code,userId:'google_real',name:'changed',isAdmin:true};
  await login(sql,'google_real');
  assert.equal((await call('/api/auth/session',body)).status,401);
  env.IL_REVIEW_HASH=await digest('il-play-review:'+code);
  assert.equal((await call('/api/auth/session',{...body,credential:random().slice(0,32)})).status,401);
  const result=await (await call('/api/auth/session',body)).json();
  assert.equal(result.user.id,'review_play_il');
  assert.equal(result.user.name,'Play Review');
  assert.equal(result.user.provider,'review');
  const auth={authorization:'Bearer '+result.token};
  assert.equal((await call('/api/user/delete',{userId:'google_real'},auth)).status,403);
  assert.notEqual((await call('/api/admin/analytics',undefined,auth)).status,200);
  assert.equal((await call('/api/user/delete',{userId:result.user.id},auth)).status,200);
  assert.equal((await call('/api/user/progress',undefined,auth)).status,401);
  assert.equal((await call('/api/auth/session',body)).status,200);
  assert.ok(sql.prepare("SELECT 1 FROM il_accounts WHERE id='google_real'").get());
});

import {drain} from '../telegram.js';
import {enqueueDaily,summary} from '../telegram_daily.js';
import {errorCsv} from '../telegram_error_log.js';
import {reportRange} from '../periods.js';

function telegramFixture(t, jwk) {
  const f=fixture();
  const c={token:'123456:'+random().slice(0,35),secret:random(),chat:-100123456,owner:57,
    topics:{errors:11,purchases:12,subscriptions:13,reports:14,content:15,expenses:16,reviews:17,registrations:18}};
  f.env.IL_TELEGRAM=JSON.stringify(c);
  const sent=[];
  const api=t.mock.method(globalThis,'fetch',async(url,options)=>{
    assert.equal(options.redirect,'manual');
    if (jwk && ['https://www.googleapis.com/oauth2/v3/certs','https://appleid.apple.com/auth/keys'].includes(url))
      return Response.json({keys:[jwk]});
    assert.ok(url.startsWith('https://api.telegram.org/bot'+c.token+'/'));
    const method=url.split('/').at(-1);
    const body=options.body instanceof FormData? Object.fromEntries(options.body): JSON.parse(options.body);
    assert.equal(+body.chat_id,c.chat);
    sent.push({method,...body});
    const result = method==='createForumTopic'?{message_thread_id:67}
      :method==='getChat'?{id:c.chat,type:'supergroup',is_forum:true}:true;
    return Response.json({ok:true,result});
  });
  const hook=(message,secret=c.secret)=>f.call('/api/telegram',{message:{
    message_id:88,chat:{id:c.chat,type:'supergroup'},from:{id:c.owner},message_thread_id:67,...message
  }},{'x-telegram-bot-api-secret-token':secret});
  return {...f,api,sent,c,hook};
}

test('real session flow queues one private registration per account and never sends credentials',async t=>{
  // All identities and keys here are ephemeral. The real login handler verifies
  // local fixtures and the mock rejects any call outside the expected hosts.
  const {publicKey,privateKey}=await generateKeyPair('RS256');
  const {call,env,sql,sent,c,api}=telegramFixture(t,await exportJWK(publicKey));
  env.IL_GOOGLE_AUDIENCE='il-test';
  env.IL_TELEGRAM_REGISTRATIONS='true';
  async function credentials(provider,sub,claims={}) {
    const google=provider==='google';
    const credential=await new SignJWT(claims).setSubject(sub).setIssuedAt().setExpirationTime('5m')
      .setProtectedHeader({alg:'RS256'})
      .setAudience(google?'il-test':'online.pdddrive.israel')
      .setIssuer(google?'https://accounts.google.com':'https://appleid.apple.com')
      .sign(privateKey);
    return {provider,credential,platform:google?'android':'iOS',appVersion:'1.0.2+13',
      email:'spoof@example.invalid',name:'ignored',device:'hidden',authorizationCode:'not-logged'};
  }
  const pending=()=>sql.prepare("SELECT * FROM il_tg_queue WHERE kind='registration' AND delivered IS NULL").all();
  const review=random().slice(0,32);
  env.IL_REVIEW_HASH=await digest('il-play-review:'+review);
  assert.equal((await call('/api/auth/session',{provider:'review',credential:review})).status,200);
  assert.equal((await call('/api/auth/session',{provider:'google',credential:'bad'})).status,401);
  await login(sql,'google_existing');
  await call('/api/auth/session',await credentials('google','existing'));
  assert.equal(pending().length,0);

  const first=await credentials('google','example',{name:'Dana & <b>Levi</b>',email:'dana@example.invalid',email_verified:true});
  const requests=await Promise.all([call('/api/auth/session',first),call('/api/auth/session',first)]);
  assert.deepEqual(requests.map(r=>r.status),[200,200]);
  assert.equal(pending().length,1);
  assert.doesNotMatch(pending()[0].ref,/Dana|example.invalid|credential|hidden|not-logged/);
  api.mock.mockImplementationOnce(async()=>Response.json({ok:false,parameters:{retry_after:30}},{status:429}));
  await drain(env);
  assert.equal(pending()[0].attempts,1);
  sql.exec('UPDATE il_tg_queue SET due=0; UPDATE il_tg_lock SET until_ms=0');
  await Promise.all([drain(env),drain(env)]);
  assert.deepEqual(sent.map(m=>m.method),['getChat','sendMessage']);
  const msg=sent.at(-1);
  assert.equal(msg.message_thread_id,c.topics.registrations);
  assert.equal(msg.parse_mode,'HTML');
  assert.equal(msg.protect_content,true);
  assert.match(msg.text,/🇮🇱 <b>Dana &amp; &lt;b&gt;Levi&lt;\/b&gt;<\/b>\nВсего с аккаунтом: #2/);
  assert.match(msg.text,/dana@example.invalid.*🌐 Google.*🤖 Android • v1.0.2\+13.*<code>google_example<\/code>/s);
  assert.doesNotMatch(JSON.stringify(msg),/spoof|ignored|hidden|not-logged|credential/);
  assert.ok(!JSON.stringify(msg).includes(first.credential));
  assert.equal(sql.prepare("SELECT ref FROM il_tg_queue WHERE kind='registration'").get().ref,null);
  await call('/api/auth/session',first);
  assert.equal(pending().length,0);

  const apple=await credentials('apple','second',{name:'Yael',email:'relay@privaterelay.appleid.com',email_verified:'true'});
  const promises=[];
  const response=await worker.fetch(new Request('https://example.invalid/api/auth/session',{method:'POST',
    headers:{'content-type':'application/json','x-pdd-app':'online.pdddrive.israel'},body:JSON.stringify(apple)}),
    env,{waitUntil:p=>promises.push(p)});
  assert.equal(response.status,200);
  await Promise.all(promises);
  assert.equal(sent.length,4);
  assert.match(sent.at(-1).text,/#3.*relay@privaterelay.appleid.com \(защищённый адрес Apple\).*🍏 Apple ID.*🍎 iOS/s);

  const third=await credentials('apple','third',{email:'unverified@example.invalid'});
  const session=await (await call('/api/auth/session',third)).json();
  await call('/api/user/delete',{userId:'apple_third'},{authorization:'Bearer '+session.token});
  assert.equal(pending().length,0);
  await call('/api/auth/session',third);
  api.mock.mockImplementationOnce(async()=>Response.json({ok:true,result:{
    id:c.chat,type:'supergroup',is_forum:true,username:'public',
  }}));
  await drain(env);
  assert.equal(sent.length,4);
  assert.equal(pending().length,0);
  env.IL_TELEGRAM_REGISTRATIONS='false';
  await call('/api/auth/session',await credentials('google','disabled'));
  assert.equal(pending().length,0);

  env.IL_TELEGRAM_REGISTRATIONS='true';
  sql.exec("CREATE TRIGGER no_session BEFORE INSERT ON il_sessions BEGIN SELECT RAISE(ABORT,'failed'); END;");
  assert.equal((await call('/api/auth/session',await credentials('apple','rolledback'))).status,503);
  assert.equal(pending().length,0);
  assert.equal(sql.prepare("SELECT count(*) n FROM il_accounts WHERE id='apple_rolledback'").get().n,0);
});

test('IL keeps recovered logins in admin only and distinguishes catalog requests from payments',async t=>{
  const {call,env,sql,sent}=telegramFixture(t);
  const admin=await operator(call,env);
  const installId=random().slice(0,32);
  async function record(id,category,operation,provider,code,context,platform='android') {
    const event={ts:1,id,category,operation,provider,code,context,appVersion:'1.0.1+11'};
    assert.equal((await call('/api/diagnostics',{installId,platform,events:[event]})).status,200);
    await drain(env);
  }
  await record('a','auth','auth.recovered','google','retry_ok:2x',{attempt:2});
  assert.equal(sent.length,0);
  const context={phase:'paywall',stage:'query',attempt:3,requestedCount:2,returnedCount:0,missingCount:2};
  await record('b','purchase','iap.products','googleplay','products_not_found',
    {...context,token:'PRIVATE',frames:['PRIVATE'],missingIds:['PRIVATE']});
  await record('c','purchase','iap.products','appstore','storekit_no_response',
    {phase:'PRIVATE',stage:'PRIVATE',returnedCount:-1,requestedCount:101,attempt:'3'},'iOS');
  await record('d','purchase','iap.buy','googleplay','item_unavailable');
  assert.equal(sent.length,3);
  assert.match(sent[0].text,/🟠 <b>Не удалось загрузить тарифы Premium<\/b>.*products_not_found/s);
  const link = new URL(sent[0].reply_markup.inline_keyboard[0][0].url);
  assert.equal(link.href,ilPanel+'/admin?section=diagnostics#diagnostics');
  const page=await call(link.pathname+link.search);
  assert.equal(page.status,200);
  assert.equal(page.headers.get('cache-control'),'no-store');
  const html=await page.text();
  assert.match(html,/Диагностика приложения/);
  assert.doesNotMatch(html,/products_not_found|retry_ok:2x/);
  assert.match(sent[1].text,/🟠 <b>Не удалось загрузить тарифы Premium<\/b>.*storekit_no_response/s);
  assert.match(sent[2].text,/🟠 <b>Не удалось начать покупку Premium<\/b>.*iap.buy/s);
  assert.doesNotMatch(JSON.stringify(sent),/PRIVATE|paywall/);
  const {rows}=await (await call('/api/admin/diagnostics',undefined,admin)).json();
  assert.equal(rows.length,4);
  assert.doesNotMatch(JSON.stringify(rows),/PRIVATE/);
  const getRow=code=>rows.find(row=>JSON.parse(row.data).code===code);
  assert.equal(getRow('retry_ok:2x').level,'recovered');
  assert.equal(getRow('products_not_found').level,'warning');
  assert.deepEqual(JSON.parse(getRow('products_not_found').data).context,context);
  assert.equal(JSON.parse(getRow('storekit_no_response').data).context,undefined);
  const report=await errorCsv(env.IL_DB,'day');
  assert.doesNotMatch(report,/auth.recovered|PRIVATE/);
  assert.match(report,/iap.products.*googleplay/);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_tg_queue WHERE delivered IS NULL').get().n,0);
});

test('Apple device failures are counted in the digest, while a burst alerts the errors topic',async t=>{
  const {call,env,sql,sent,c}=telegramFixture(t);
  const now=Date.now();
  for (let i=0;i<6;i++) {
    const event={ts:now,id:'apple-'+i,category:'auth',operation:'auth.provider',
      provider:'apple',code:'apple_unknown',appVersion:'1.0.2+12'};
    await call('/api/diagnostics',{installId:random().slice(0,32),platform:'iOS',events:[event]});
    if(i===0) await drain(env);
  }
  assert.equal(sent.length,0);
  assert.equal(sql.prepare("SELECT repeats FROM il_tg_queue WHERE kind='error'").get().repeats,6);
  await worker.scheduled({cron:'* * * * *',scheduledTime: Math.ceil(now/300000)*300000},env);
  assert.equal(sent.length,1);
  assert.equal(sent[0].message_thread_id,c.topics.errors);
  assert.match(sent[0].text,/Всплеск ошибок.*<b>6<\/b>/s);
  await drain(env);
  assert.equal(sent.length,1);
});

test('IL diagnostics only, no untrusted descriptions or identity, retries and dedup',async t=>{
  const {call,env,sql,c,api,sent}=telegramFixture(t);
  const event={ts:1,id:'e',category:'purchase',operation:'iap.buy',code:'storekit_duplicate_product_object',
    userId:'member-77889',provider:'name@example.test',appVersion:'1.0.0+9',os:'SENSITIVE'};
  const data={installId:random().slice(0,32),platform:'iOS',events:[event,{...event,id:'f'}]};
  for (let i=0;i<2;i++) assert.equal((await call('/api/diagnostics',data)).status,200);
  assert.equal(sql.prepare('SELECT repeats FROM il_tg_queue').get().repeats,2);
  await drain({...env,COUNTRY:'ru'});
  await drain({...env,IL_TELEGRAM:JSON.stringify({...c,topics:{}})});
  assert.equal(sent.length,0);
  api.mock.mockImplementationOnce(async()=>Response.json({ok:false,parameters:{retry_after:120}},{status:429}));
  await drain(env);
  assert.ok(sql.prepare('SELECT due FROM il_tg_queue').get().due>Date.now()+110000);
  await drain(env);
  assert.equal(sent.length,0);
  sql.exec('UPDATE il_tg_queue SET due=0; UPDATE il_tg_lock SET until_ms=0');
  await Promise.all([drain(env),drain(env)]);
  assert.equal(sent.length,1);
  assert.equal(sent[0].message_thread_id,c.topics.errors);
  assert.match(sent[0].text,/iOS.*1.0.0\+9.*iap.buy.*storekit_duplicate_product_object.*Повторов с прошлого сообщения: 1/s);
  assert.doesNotMatch(JSON.stringify(sent),/member-|SENSITIVE|@example/);
  await call('/api/diagnostics',{...data,events:[{...event,id:'g'}]});
  await drain(env);
  assert.equal(sent.length,1);
  assert.equal(sql.prepare('SELECT repeats FROM il_tg_queue').get().repeats,3);
});

test('report is private and sent to the IL topic, delivery never blocks HTTP',async t=>{
  const {env,sent,c}=telegramFixture(t);
  const pending=[];
  const res=await worker.fetch(new Request('https://example.invalid/',{method:'POST',
    headers:{'content-type':'application/json','x-pdd-app':'online.pdddrive.israel'},
    body:JSON.stringify({country:'il',kind:'report',question_id:'123',category:'B',language:'he',message:'private'})}),
    env,{waitUntil:p=>pending.push(p)});
  assert.equal(res.status,200);
  await Promise.all(pending);
  assert.equal(sent[0].message_thread_id,c.topics.reports);
  assert.match(sent[0].text,/123.*B.*HE/s);
  assert.doesNotMatch(JSON.stringify(sent),/private/);
});

test('owner-only webhook, bound support links, idempotent reply, close and reopen, deleted account',async t=>{
  const {env,sql,c,sent,call,hook}=telegramFixture(t);
  const clientId='apple_private_account', user=await login(sql,clientId);
  const admin=await operator(call,env);
  const chat=()=>call('/api/support/send',{clientId,text:'private text',language:'he'},user);
  await chat();
  await drain(env);
  assert.equal(sent[0].method,'createForumTopic');
  assert.equal(sent[1].message_thread_id,67);
  assert.doesNotMatch(JSON.stringify(sent),/private/);
  assert.equal(sent[1].reply_markup.inline_keyboard[0][0].url,
    'https://pdd-install-notifier.sergei-pdd.workers.dev/admin?country=il#support/67');
  assert.match(sent[1].text,/Новое обращение в техподдержку/);
  assert.match(sent[1].text,/прямо в этой теме/);
  const link='/api/admin/support?topic=67';
  assert.equal((await call(link)).status,401);
  const conversation=await (await call(link,undefined,admin)).json();
  assert.equal(conversation.client,clientId);
  assert.equal(conversation.threads[0].topic,67);
  assert.equal(conversation.threads[0].ticket,1);
  assert.equal(conversation.messages[0].text,'private text');
  assert.equal((await (await call('/api/admin/support?topic=99',undefined,admin)).json()).client,'');
  const text='/reply שלום';
  assert.equal((await hook({text},'wrong')).status,403);
  for(const wrong of [{from:{id:1}},{chat:{id:43,type:'supergroup'}},{message_thread_id:c.topics.errors},
      {forward_origin:{}},{sender_chat:{}},{via_bot:{}},{from:{id:c.owner,is_bot:true}},
      {text:'/help'},{text:'/reply'},{text:'/close@another_bot'},{text:'   '},
      {text:'note',message_thread_id:68},{text:'note',from:{id:58}}])await hook({text,...wrong});
  const answers=()=>sql.prepare("SELECT text FROM il_messages WHERE sender='support'").all();
  assert.equal(answers().length,0);
  for(let i=0;i<2;i++)await hook({text:' Здравствуйте '});
  assert.equal(answers().length,1);
  const inbox=await (await call('/api/support/messages?clientId='+clientId,undefined,user)).json();
  assert.equal(inbox.messages.at(-1).sender,'support');
  assert.equal(inbox.messages.at(-1).text,'Здравствуйте');
  await drain(env);
  for(let i=0;i<2;i++)await hook({message_id:89,text:'/reply@PddDriveIsraelLogsBot שלום'});
  assert.equal(answers().length,2);
  assert.equal(answers()[1].text,'שלום');
  await drain(env);
  await hook({message_id:90,text:'/close'});
  await hook({message_id:91,text:'do not deliver during close'});
  await drain(env);
  assert.match(sent.at(-2).text,/✅ Обращение завершено/);
  assert.equal(sent.at(-1).method,'closeForumTopic');
  await hook({message_id:92,text:'do not deliver after close'});
  assert.equal(answers().length,3);
  await chat();
  await drain(env);
  assert.equal(sent.at(-2).method,'reopenForumTopic');
  assert.equal(sent.at(-1).message_thread_id,67);
  await call('/api/user/delete',{userId:clientId},user);
  await hook({message_id:93,text});
  assert.equal(answers().length,0);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_tg_threads').get().n,0);
});

test('Telegram status checks only routing and membership, without exposing bot configuration',async t=>{
  const {call,env,c,api}=telegramFixture(t);
  const admin=await operator(call,env);
  const url='/api/admin/diagnostics?webhook=1';
  assert.equal((await call(url)).status,401);
  await call('/api/admin/diagnostics',undefined,admin);
  assert.equal(api.mock.callCount(),0);
  api.mock.mockImplementation(async(endpoint,options)=>{
    const body=JSON.parse(options.body);
    if(endpoint.endsWith('/getWebhookInfo')){
      assert.deepEqual(body,{});
      return Response.json({ok:true,result:{url:'https://pdd-israel-api.sergei-pdd.workers.dev/api/telegram',
        pending_update_count:0,allowed_updates:['message'],last_error_message:'private'}});
    }
    if(endpoint.endsWith('/getChat'))return Response.json({ok:true,result:{id:c.chat,type:'supergroup',is_forum:true}});
    assert.ok(endpoint.endsWith('/getChatMember'));
    assert.equal(body.chat_id,c.chat);
    return Response.json({ok:true,result:{status:body.user_id===c.owner?'creator':'administrator',
      can_manage_topics:true,user:{username:'private'}}});
  });
  const data=await (await call(url,undefined,admin)).json();
  assert.deepEqual(data.telegram,{configured:true,registrations:false,pending:0,deferred:0,webhook:true,
    waiting:0,lastErrorAt:null,topicAdmin:true,ownerPresent:true,privateForum:true});
  assert.equal(api.mock.callCount(),4);
});

test('exports restricted to owner in the error thread',async t=>{
  const {hook,env,c,sent}=telegramFixture(t);
  const cmd={text:'/export_all',message_thread_id:c.topics.errors};
  await hook({...cmd,from:{id:54}});
  await hook({...cmd,message_thread_id:99});
  await drain(env);
  assert.equal(sent.length,0);
  await hook(cmd); await hook(cmd);
  await drain(env);
  assert.equal(sent.length,1);
  assert.equal(sent[0].method,'sendDocument');
  assert.match(await sent[0].document.text(),/Иерусалим/);
  assert.match(sent[0].document.name,/\.csv$/);
  await hook({...cmd,message_id:89,text:'/export'});
  await drain(env);
  assert.match(sent.at(-1).text,/export_day_full/);
  await hook({...cmd,message_id:90,text:'/export_all_full@PddDriveIsraelLogsBot'});
  await drain(env);
  assert.equal(sent.at(-1).method,'sendDocument');
});

test('install pings stay silent and both daily graphs go to General at 22:00 in Israel',async t=>{
  const {env,sql,call,sent,c}=telegramFixture(t);
  await login(sql,'apple_test');
  await call('/',{country:'il',kind:'new',install_id:random().slice(0,32)});
  assert.equal(sql.prepare('SELECT count(*) n FROM il_tg_queue').get().n,0);
  const winter=Date.parse('2026-12-18T20:00Z'),summer=Date.parse('2026-06-18T19:00Z');
  assert.ok(reportRange(winter));assert.ok(reportRange(summer));
  assert.equal(reportRange(summer+3600000),null);
  assert.equal(reportRange(winter-3600000),null);
  const spring=reportRange(Date.parse('2026-03-27T19:00Z'));
  assert.equal(spring.at(-1)-spring.at(-2),23*3600000);
  sql.prepare('UPDATE il_installs SET created=?').run(winter-1);
  assert.match(await summary(env.IL_DB,winter,false),/Первые запуски: <b>1<\/b>/);
  await enqueueDaily(env.IL_DB,winter);
  await worker.scheduled({cron:'* * * * *',scheduledTime:winter},env);
  assert.equal(sent.length,2);
  for (const report of sent) {
    assert.equal(report.message_thread_id,undefined);
    assert.equal(report.method,'sendPhoto');
    assert.equal(report.photo.type,'image/png');
    assert.equal(report.parse_mode,'HTML');
    assert.match(report.caption,/22:00/);
  }
});

test('store renewal, grant, promo, content and notification routing',async t=>{
  const {sql,call,env,c,sent}=telegramFixture(t);
  const admin=await operator(call,env);
  const id='google_user',user=await login(sql,id);
  await call('/api/admin/users',{grant:crypto.randomUUID(),account:id,days:4},admin);
  await call('/api/admin/promocodes',{code:'SECRET777',days:2,quota:1},admin);
  await call('/api/user/promo/claim',{code:'SECRET777'},user);
  sql.exec(`INSERT INTO il_store VALUES('receipt','subject','appstore','online.pdddrive.israel.sub.6months',100,100);
    UPDATE il_store SET expires=100; UPDATE il_store SET expires=110;`);
  await call('/api/admin/publications',{title:'article',detail:'내용',state:'draft'},admin);
  await call('/api/admin/notifications',{language:'he',kind:'news',title:'hey',body:'privacy',days:2,destination:'feed'},admin);
  await drain(env);
  assert.deepEqual(sent.map(m=>m.message_thread_id),[13,13,12,12,15,15]);
  assert.doesNotMatch(JSON.stringify(sent),/SECRET777|google_user|receipt|article|privacy/);
  assert.equal(sent[2].message_thread_id,c.topics.purchases);
  assert.match(sent[0].text,/🎁 <b>Ручная выдача Premium/);
  assert.match(sent[1].text,/🎟 Активирован промокод/);
  assert.match(sent[2].text,/⭐⭐⭐\n<b>Покупка Premium.*6 месяцев.*🍏 App Store/s);
  assert.match(sent[3].text,/🔄\n<b>Продление Premium/);
  assert.ok(sent.every(m=>m.parse_mode==='HTML'));
});

test('only IL operator can record an expense and Telegram gets just amount and currency once',async t=>{
  const {call,env,sent,c}=telegramFixture(t);
  const path='/api/admin/economy',admin=await operator(call,env);
  const body={expense:crypto.randomUUID(),title:'private invoice',amount:'12,30',currency:'ILS'};
  assert.equal((await call(path,body)).status,403);
  assert.equal((await call(path,{...body,amount:'-1'},admin)).status,400);
  for(let i=0;i<2;i++)assert.equal((await call(path,body,admin)).status,200);
  const list=(await (await call(path,undefined,admin)).json()).expenses;
  assert.equal(list.length,1);assert.equal(list[0].minor,1230);
  await drain(env);
  assert.equal(sent[0].message_thread_id,c.topics.expenses);
  assert.match(sent[0].text,/12.30 ILS/);
  assert.doesNotMatch(JSON.stringify(sent),/private/);
});

test('non-JSON redirects are never followed or acknowledged as delivered',async t=>{
  const {env,sql,api,sent}=telegramFixture(t);
  sql.exec("INSERT INTO il_tg_queue(kind,created) VALUES('ready',unixepoch()*1000)");
  api.mock.mockImplementationOnce(async(url,options)=>{
    if(options.redirect!=='manual')return Response.json({ok:true,result:true});
    return Response.redirect('https://example.invalid/',302);
  });
  await drain(env);
  const row=sql.prepare('SELECT attempts,delivered FROM il_tg_queue').get();
  assert.equal(row.attempts,1);
  assert.equal(row.delivered,null);
  assert.equal(sent.length,0);
});

test('tutor uses only matching private images, including on follow-ups, and refunds failures',async()=>{
  const {call,env,sql}=fixture();
  const headers=await login(sql,'google_5');
  sql.exec("INSERT INTO il_illustrations VALUES('1.jpg','/9j/AA==');INSERT INTO il_question_images VALUES('il_0001','1.jpg')");
  const sent=[];
  const payload={installationId:random().slice(0,32),locale:'ru',questionId:'il_0001',
    questionText:'?',answers:['A','B'],correctAnswerIndex:1,imageUrl:'https://example.invalid/not-allowed'};
  env.IL_AI={run:async(_,input)=>{sent.push(input.messages);return {response:'ok'};}};
  for(const body of [payload,{...payload,userMessage:'Why?',locale:'he'}]){
    assert.equal((await call('/api/ai/chat',body,headers)).status,200);
    const [system,user]=sent.at(-1);
    assert.ok(system.content.includes(body.locale==='he'?'Hebrew':'Russian'));
    assert.equal(user.content[1].image_url.url,'data:image/jpeg;base64,/9j/AA==');
    assert.equal(JSON.parse(user.content[0].text).correct,'B');
    assert.doesNotMatch(JSON.stringify(user),/example.invalid/);
  }
  sql.exec("UPDATE il_illustrations SET jpeg='bad'");
  assert.equal((await call('/api/ai/chat',payload,headers)).status,503);
  assert.equal(sent.length,2);
  assert.equal((await call('/api/ai/chat',{...payload,questionId:'il_0002'},headers)).status,200);
  assert.equal(typeof sent.at(-1)[1].content,'string');
  assert.match(sent.at(-1)[0].content,/No image/);
});

import { accountToken, refreshReceipts } from '../billing.js';

async function paymentFixture(store) {
  const f=fixture();
  const id='google_il_tester';
  const headers=await login(f.sql,id);
  const {privateKey}=await generateKeyPair(store==='appstore'?'ES256':'RS256',{extractable:true});
  const key=await exportPKCS8(privateKey);
  const app='online.pdddrive.israel';
  const productId=app+(store==='appstore'?'.sub.6months':'.sub.month');
  Object.assign(f.env,{IL_RECEIPT_KEY:random(),IL_BILLING_MODE:'test',
    IL_APPSTORE:JSON.stringify({issuer:'test',keyId:'test',privateKey:key}),
    IL_PLAY:JSON.stringify({client_email:'test@example.invalid',private_key:key})});
  const body={store,productId,userId:id,transactionId:'123456',purchaseToken:'test_il_token_100'};
  const buy=(fields={})=>f.call('/api/user/purchase',{...body,...fields},headers);
  const status=async()=> (await f.call('/api/user/status',undefined,headers)).json();
  return {...f,id,headers,body,app,privateKey,buy,status};
}

test('Google Play validates owner, period, test flag, expiry, duplicates and revocation independently of a grant', async t=>{
  const {sql,env,id,body,buy,status}=await paymentFixture('googleplay');
  let expires=Date.now()+86400000;
  const data={testPurchase:{},externalAccountIdentifiers:{obfuscatedExternalAccountId:'foreign'},
    subscriptionState:'SUBSCRIPTION_STATE_ACTIVE',lineItems:[{productId:body.productId,offerDetails:{basePlanId:'monthly'},expiryTime:new Date(expires).toISOString()}]};
  t.mock.method(globalThis,'fetch',async url=>{
    if(url==='https://oauth2.googleapis.com/token')return Response.json({access_token:'mock'});
    assert.ok(url.endsWith('/online.pdddrive.israel/purchases/subscriptionsv2/tokens/'+body.purchaseToken));
    return Response.json(data);
  });
  assert.equal((await buy({productId:'online.pdddrive.israel.sub.week'})).status,400);
  assert.equal((await buy()).status,403);
  data.externalAccountIdentifiers.obfuscatedExternalAccountId=await digest(id);
  delete data.testPurchase;
  assert.equal((await buy()).status,400);
  data.testPurchase={};
  data.subscriptionState='SUBSCRIPTION_STATE_PENDING';
  assert.equal((await buy()).status,400);
  assert.equal((await status()).isPremium,false);
  data.subscriptionState='SUBSCRIPTION_STATE_CANCELED';
  for(let n=0;n<2;n++)assert.equal((await buy()).status,200);
  assert.equal(sql.prepare('SELECT count(*) AS n FROM il_store').get().n,1);
  assert.ok(!sql.prepare('SELECT proof FROM il_receipt_checks').get().proof.includes(body.purchaseToken));
  assert.equal((await status()).premiumExpiresAt,new Date(expires).toISOString());
  const bonus=Date.now()+600000;
  sql.prepare('UPDATE il_accounts SET premium_until=?').run(bonus);
  data.subscriptionState='SUBSCRIPTION_STATE_EXPIRED';
  await refreshReceipts(env,Date.now()+7*3600000);
  assert.equal((await status()).premiumExpiresAt,new Date(bonus).toISOString());
  sql.exec('DELETE FROM il_accounts');
  assert.equal(sql.prepare('SELECT count(*) AS n FROM il_receipt_checks').get().n,0);
});

test('Play production validates the base plan and keeps license purchases off the ledger',async t=>{
  const {sql,env,id,app,body,buy,status,headers,call}=await paymentFixture('googleplay');
  Object.assign(env,{IL_BILLING_MODE:'off',IL_PLAY_MODE:'production',IL_APPSTORE_MODE:'production',IL_AI:{}});
  const expires=Date.now()+300000;
  const item={productId:app+'.sub.6months',offerDetails:{basePlanId:'monthly'},expiryTime:new Date(expires).toISOString()};
  const data={testPurchase:{},externalAccountIdentifiers:{obfuscatedExternalAccountId:await digest(id)},
    subscriptionState:'SUBSCRIPTION_STATE_ACTIVE',lineItems:[item]};
  t.mock.method(globalThis,'fetch',async url=>{
    if(url==='https://oauth2.googleapis.com/token')return Response.json({access_token:'mock'});
    assert.equal(url,'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/'+app+'/purchases/subscriptionsv2/tokens/'+body.purchaseToken);
    return Response.json(data);
  });
  const subscribe=()=>buy({productId:item.productId});
  assert.equal((await subscribe()).status,400);
  item.offerDetails.basePlanId='six-months';
  const test=await (await subscribe()).json();
  assert.equal(test.premiumSource,'googleplay');
  assert.ok(test.sandboxPass && !test.sandboxPass.includes(body.purchaseToken));
  const review={...headers,'x-il-play-sandbox':test.sandboxPass};
  const sync=async h=>(await call('/api/user/sync',{},h)).json();
  assert.equal((await sync(review)).isPremium,true);
  assert.equal((await sync({...headers,'x-il-apple-sandbox':test.sandboxPass})).isPremium,false);
  assert.equal((await status()).isPremium,false);
  assert.equal((await (await call('/api/ai/status?installationId='+'0'.repeat(32),undefined,review)).json()).limit,50);
  const now=Date.now();
  t.mock.method(Date,'now',()=>now+70000);
  item.expiryTime=new Date(expires+300000).toISOString();
  assert.equal((await sync(review)).premiumExpiresAt,item.expiryTime);
  data.subscriptionState='SUBSCRIPTION_STATE_EXPIRED';
  assert.equal((await sync(review)).isPremium,false);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_store').get().n,0);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_receipt_checks').get().n,0);
  assert.equal(sql.prepare("SELECT count(*) n FROM il_tg_queue WHERE kind IN ('purchase','renew')").get().n,0);
  delete data.testPurchase;
  data.subscriptionState='SUBSCRIPTION_STATE_ACTIVE';
  for(let i=0;i<2;i++) {
    const paid=await (await subscribe()).json();
    assert.equal(paid.isPremium,true);
    assert.equal(paid.sandboxPass,undefined);
  }
  assert.equal((await status()).premiumSource,'googleplay');
  assert.equal(sql.prepare('SELECT mode FROM il_receipt_checks').get().mode,'production');
  assert.equal(sql.prepare('SELECT count(*) n FROM il_store').get().n,1);
  data.subscriptionState='SUBSCRIPTION_STATE_ON_HOLD';
  await refreshReceipts(env,now+7*3600000);
  assert.equal((await status()).isPremium,false);
});

test('Apple sandbox checks latest transaction, bundle, owner, renewal and refund; unconfigured mode blocks sale',async t=>{
  const {id,app,env,body,privateKey,buy,status,sql}=await paymentFixture('appstore');
  const tx={bundleId:app,environment:'Sandbox',transactionId:'123456',originalTransactionId:'77',
    productId:body.productId,appAccountToken:await accountToken(id),expiresDate:Date.now()+2*86400000};
  let state=1;
  t.mock.method(globalThis,'fetch',async url=>{
    assert.equal(url,'https://api.storekit-sandbox.apple.com/inApps/v1/subscriptions/123456');
    const signedTransactionInfo=await new SignJWT(tx).setProtectedHeader({alg:'ES256'}).sign(privateKey);
    return Response.json({bundleId:app,environment:'Sandbox',data:[{lastTransactions:[
      {status:state,originalTransactionId:'77',signedTransactionInfo}]}]});
  });
  env.IL_BILLING_MODE='off';
  assert.equal((await buy()).status,503);
  env.IL_BILLING_MODE='test';
  tx.bundleId='another.app';
  assert.equal((await buy()).status,400);
  tx.bundleId=app;
  tx.appAccountToken='other';
  assert.equal((await buy()).status,403);
  tx.appAccountToken=await accountToken(id);
  assert.equal((await buy()).status,200);
  tx.expiresDate+=86400000; tx.transactionId='123457';
  await refreshReceipts(env,Date.now()+7*3600000);
  assert.equal((await status()).premiumExpiresAt,new Date(tx.expiresDate).toISOString());
  assert.equal(sql.prepare("SELECT count(*) AS n FROM il_tg_queue WHERE kind='renew'").get().n,1);
  state=5;tx.revocationDate=Date.now();
  await refreshReceipts(env,Date.now()+14*3600000);
  assert.equal((await status()).isPremium,false);
});

test('iOS production checks, restores and renews independently while Play stays off', async t=>{
  const {env,app,buy,status,id,headers,body,call,sql,privateKey}=await paymentFixture('appstore');
  Object.assign(env,{IL_BILLING_MODE:'off',IL_APPSTORE_MODE:'production'});
  const config=async store=>(await (await call('/api/user/store/status?store='+store,undefined,headers)).json()).configured;
  assert.equal(await config('appstore'),true);
  assert.equal(await config('googleplay'),false);
  assert.equal((await buy({store:'googleplay'})).status,503);
  const tx={bundleId:app,environment:'Production',transactionId:'123456',originalTransactionId:'77',
    productId:app+'.sub.month',appAccountToken:await accountToken(id),expiresDate:Date.now()+2*86400000};
  const response={bundleId:app,appAppleId:6849475542,environment:'Production'};
  let state=1;
  t.mock.method(globalThis,'fetch',async (url,options)=>{
    assert.equal(url,'https://api.storekit.apple.com/inApps/v1/subscriptions/123456');
    assert.equal(options.redirect,'manual');
    const signedTransactionInfo=await new SignJWT(tx).setProtectedHeader({alg:'ES256'}).sign(privateKey);
    return Response.json({...response,data:[{lastTransactions:[{status:state,originalTransactionId:'77',signedTransactionInfo}]}]});
  });
  const month=()=>buy({productId:app+'.sub.month'});
  assert.equal((await buy()).status,400);
  response.appAppleId=42;
  assert.equal((await month()).status,400);
  response.appAppleId=6849475542;
  for (let i=0;i<2;i++) assert.equal((await month()).status,200);
  assert.equal(sql.prepare('SELECT mode FROM il_receipt_checks').get().mode,'production');
  assert.equal(sql.prepare('SELECT count(*) n FROM il_store').get().n,1);
  assert.equal((await status()).premiumSource,'appstore');
  tx.productId=body.productId;
  tx.expiresDate+=86400000;
  await refreshReceipts(env,Date.now()+7*3600000);
  assert.equal((await status()).premiumExpiresAt,new Date(tx.expiresDate).toISOString());
  assert.equal(sql.prepare('SELECT product FROM il_store').get().product,body.productId);
  state=5;
  await refreshReceipts(env,Date.now()+14*3600000);
  assert.equal((await status()).isPremium,false);
});

test('App Review uses a sealed session pass only for a verified Apple Sandbox purchase',async t=>{
  const {env,app,buy,status,id,headers,body,call,sql,privateKey}=await paymentFixture('appstore');
  Object.assign(env,{IL_BILLING_MODE:'off',IL_APPSTORE_MODE:'production',IL_AI:{}});
  const tx={bundleId:app,environment:'Sandbox',transactionId:'123456',originalTransactionId:'77',
    productId:body.productId,appAccountToken:'someone else',expiresDate:Date.now()+300000};
  let code=4040005, sandboxCalls=0;
  t.mock.method(globalThis,'fetch',async url=>{
    if(url.includes('api.storekit.apple.com'))return Response.json({errorCode:code},{status:404});
    assert.ok(url.startsWith('https://api.storekit-sandbox.apple.com/'));
    sandboxCalls++;
    const signedTransactionInfo=await new SignJWT(tx).setProtectedHeader({alg:'ES256'}).sign(privateKey);
    return Response.json({bundleId:app,environment:'Sandbox',data:[{lastTransactions:[
      {status:1,originalTransactionId:'77',signedTransactionInfo}]}]});
  });
  assert.equal((await buy()).status,400);
  assert.equal(sandboxCalls,0);
  code=4040010;
  assert.equal((await buy()).status,403);
  tx.appAccountToken=await accountToken(id);
  const result=await (await buy()).json();
  assert.equal(result.isPremium,true);
  assert.ok(result.sandboxPass);
  assert.equal((await status()).isPremium,false);
  const review={...headers,'x-il-apple-sandbox':result.sandboxPass};
  const read=async h=>(await call('/api/user/status',undefined,h)).json();
  assert.equal((await read(review)).isPremium,true);
  assert.equal((await read({...headers,'x-il-apple-sandbox':result.sandboxPass+'x'})).isPremium,false);
  const other='il_'+random();
  sql.prepare('INSERT INTO il_sessions VALUES(?,?,?)').run(await digest(other),id,Date.now()+900000);
  assert.equal((await read({...review,authorization:'Bearer '+other})).isPremium,false);
  const ai=async h=>(await (await call('/api/ai/status?installationId='+'a'.repeat(32),undefined,h)).json()).limit;
  assert.equal(await ai(review),50);
  assert.equal(await ai(headers),3);
  const now=Date.now();
  t.mock.method(Date,'now',()=>now+70000);
  tx.expiresDate+=300000;
  assert.equal((await read(review)).premiumExpiresAt,new Date(tx.expiresDate).toISOString());
  tx.revocationDate=Date.now();
  assert.equal((await read(review)).isPremium,false);
  for(const table of ['il_store','il_receipt_checks']) assert.equal(sql.prepare('SELECT count(*) n FROM '+table).get().n,0);
  assert.equal(sql.prepare("SELECT count(*) n FROM il_tg_queue WHERE kind IN ('purchase','renew')").get().n,0);
});

test('all supported languages explain both stores and purchase data',async()=>{
  const {call}=fixture();
  for (const lang of ['ru','he','en']) {
    const terms=await (await call('/terms?lang='+lang)).text();
    const privacy=await (await call('/privacy?lang='+lang)).text();
    assert.match(terms,/App Store/);
    assert.match(terms,/Google Play/);
    assert.match(privacy,/Google Play/);
    assert.match(terms,/Premium/);
    assert.match(terms,/24/);
    assert.match(privacy,/транзакции|transaction identifier|מזהה העסקה/);
    assert.match(privacy,/Telegram/);
  }
});

const ruPanel = 'https://pdd-install-notifier.sergei-pdd.workers.dev';
const ilPanel = 'https://pdd-israel-api.sergei-pdd.workers.dev';
function accept(env,ticket,section='economy',origin=ruPanel) {
  const body = new URLSearchParams({ticket,section}).toString();
  return worker.fetch(new Request(ilPanel+'/admin/from-ru',{
    method:'POST',headers:{origin,'content-type':'application/x-www-form-urlencoded'},body,
  }),env);
}
test('shared sign-in returns to the IL diagnostic view, including after ticket expiry',async()=>{
  const {env,call}=fixture();
  env.IL_ADMIN_HASH=random();
  const ticket=await issueSwitch(env,random(),Date.now()+90000);
  const response=await accept(env,ticket,'diagnostics');
  assert.equal(response.headers.get('location'),ilPanel+'/admin?section=diagnostics#diagnostics');
  const cookie=response.headers.get('set-cookie').split(';')[0];
  assert.equal((await call('/api/admin/diagnostics',undefined,{cookie})).status,200);
  const expired=await accept(env,ticket,'diagnostics');
  assert.equal(expired.headers.get('location'),ilPanel+'/admin?section=diagnostics&switch=expired#diagnostics');
  assert.equal(expired.headers.has('set-cookie'),false);
});

test('switch is one-use, revocable and independent from a direct Israel login',async()=>{
  const {env,call,sql} = fixture();
  const direct = await operator(call,env);
  const source = random(), expires = Date.now()+90000;
  const ticket = await issueSwitch(env,source,expires);
  assert.equal(sql.prepare('SELECT ticket_hash FROM il_admin_switch').get().ticket_hash,await digest(ticket));
  assert.equal((await accept(env,ticket,'tasks',ilPanel)).status,403);
  assert.equal((await accept(env,ticket,'a'.repeat(300))).status,413);
  const [r,replay] = await Promise.all([accept(env,ticket),accept(env,ticket)]);
  const ok = [r,replay].filter(x=>x.headers.has('set-cookie'));
  assert.equal(ok.length,1);
  assert.equal(ok[0].status,303);
  assert.equal(ok[0].headers.get('location'),ilPanel+'/admin#economy');
  const cookie=ok[0].headers.get('set-cookie');
  assert.match(cookie,/^__Host-il_admin=[a-f0-9]{64}; Path=\/; HttpOnly; Secure; SameSite=Lax/);
  assert.ok(+cookie.split('Max-Age=')[1] <= 90);
  const h={cookie:cookie.split(';')[0]};
  assert.equal((await call('/api/admin/session',undefined,h)).status,200);
  assert.equal((await call('/api/admin/tasks',{}, {...h,origin:'https://example.invalid'})).status,403);
  const pending = await issueSwitch(env,source,expires);
  await revokeSwitch(env,source);
  assert.equal((await call('/api/admin/session',undefined,h)).status,401);
  assert.equal((await call('/api/admin/session',undefined,direct)).status,200);
  assert.equal((await accept(env,pending)).headers.has('set-cookie'),false);
  assert.equal(await issueSwitch(env,source,expires),null);
});
test('switch rejects stale grants, password rotation and arbitrary destinations',async()=>{
  const {env,sql} = fixture();
  env.IL_ADMIN_HASH=random();
  const grant=()=>issueSwitch(env,random(),Date.now()+360000);
  const ticket=await grant();
  sql.exec('UPDATE il_admin_switch SET issued=issued-61000');
  assert.equal((await accept(env,ticket)).headers.has('set-cookie'),false);
  const beforeChange=await grant();
  env.IL_ADMIN_HASH=random();
  assert.equal((await accept(env,beforeChange)).headers.has('set-cookie'),false);
  assert.equal(sql.prepare('SELECT COUNT(*) n FROM il_admin_sessions').get().n,0);
  const good=await accept(env,await grant(),'users/private-id?test=1');
  assert.equal(good.headers.get('location'),ilPanel+'/admin#analytics');
  assert.equal((await accept(env,random())).headers.has('set-cookie'),false);
  await assert.rejects(issueSwitch(env,random(),Date.now()-1));
  await assert.rejects(issueSwitch(env,random(),Date.now()+9*86400000));
});

test('support forwards only explicitly submitted messages to the private Israeli topic',async t=>{
  const {call,env,sql,sent,c,api}=telegramFixture(t);
  const key=random(), clientId='guest_v2_'+await digest(key), headers={'x-support-secret':key};
  const chat=async fields=>{
    const r=await call('/api/support/send',{clientId,language:'ru',userName:'private identity',...fields},headers);
    assert.equal(r.status,200);
    await drain(env);
  };
  const telegramNotice='support-v1';
  await chat({text:'old private text',telegramNotice:true,kind:'telegram_support_v1'});
  assert.doesNotMatch(JSON.stringify(sent),/old private text/);
  const text='Здравствуйте! <b>Вопрос<\/b> & שלום 😊';
  await chat({text,telegramNotice});
  const msg=sent.at(-1);
  assert.equal(msg.method,'sendMessage');
  assert.equal(msg.message_thread_id,67);
  assert.equal(msg.chat_id,c.chat);
  assert.equal(msg.protect_content,true);
  assert.equal(msg.link_preview_options.is_disabled,true);
  assert.equal(msg.parse_mode,undefined);
  assert.ok(msg.text.endsWith(text));
  assert.doesNotMatch(JSON.stringify(sent),/private identity|guest_v2_|old private text/);
  const raw='\xff\xd8\xff'+'a'.repeat(760000);
  await chat({text:'скриншот',imageBase64:btoa(raw),telegramNotice});
  const photo=sent.at(-1);
  assert.equal(photo.method,'sendPhoto');
  assert.equal(+photo.message_thread_id,67);
  assert.equal(photo.protect_content,'true');
  assert.equal(photo.photo.size,raw.length);
  assert.equal(photo.photo.type,'image/jpeg');
  assert.match(photo.caption,/скриншот/);
  assert.match(JSON.parse(photo.reply_markup).inline_keyboard[0][0].url,/country=il#support\/67$/);
  await chat({text:'no notice again',imageBase64:btoa(raw)});
  assert.equal(sent.at(-1).method,'sendMessage');
  assert.doesNotMatch(JSON.stringify(sent),/no notice again/);
  api.mock.mockImplementationOnce(async()=>Response.json({ok:true,result:{
    id:c.chat,type:'supergroup',is_forum:true,username:'public_group'}}));
  await chat({text:'never in a public group',telegramNotice});
  assert.doesNotMatch(JSON.stringify(sent),/never in a public group/);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_tg_queue WHERE delivered IS NULL').get().n,0);
  const inbox=await (await call('/api/support/messages?clientId='+clientId,undefined,headers)).json();
  assert.equal(inbox.messages.length,5);
  assert.ok(inbox.messages.every(m=>!m.kind));
});

test('long Telegram captions preserve the photo and every Unicode code point',async t=>{
  const {call,env,sent}=telegramFixture(t);
  const key=random(),clientId='guest_v2_'+await digest(key);
  const text='ש'+'😊'.repeat(4500);
  await call('/api/support/send',{clientId,text,telegramNotice:'support-v1',imageBase64:btoa('\xff\xd8\xff')},
    {'x-support-secret':key});
  await drain(env);
  const photos=sent.filter(m=>m.method==='sendPhoto');
  assert.equal(photos.length,1);
  assert.ok(photos[0].caption.length<=1024);
  const messages=sent.filter(m=>m.method==='sendMessage');
  assert.equal(messages.map(m=>m.text).join(''),text);
  assert.ok(messages.every(m=>m.text.length<=4096 && m.text.isWellFormed()));
});

test('retry after rate limit resumes after a successful photo without sending it twice',async t=>{
  const {call,env,sql,api,sent}=telegramFixture(t);
  const key=random(),clientId='guest_v2_'+await digest(key);
  const text='A'.repeat(1200);
  await call('/api/support/send',{clientId,text,telegramNotice:'support-v1',imageBase64:btoa('\xff\xd8\xff')},
    {'x-support-secret':key});
  api.mock.mockImplementationOnce(async()=>Response.json({ok:false,parameters:{retry_after:60}},{status:429}),3);
  await drain(env);
  assert.equal(sent.filter(s=>s.method==='sendPhoto').length,1);
  const state=sql.prepare('SELECT attempts,delivered,bucket FROM il_tg_queue').get();
  assert.equal(state.attempts,1);
  assert.equal(state.delivered,null);
  assert.match(state.bucket,/^support\/\d+\/sent\/0$/);
  sql.exec('UPDATE il_tg_queue SET due=0; UPDATE il_tg_lock SET until_ms=0');
  await drain(env);
  assert.equal(sent.filter(s=>s.method==='sendPhoto').length,1);
  assert.equal(sent.at(-1).text,text);
  assert.ok(sql.prepare('SELECT delivered FROM il_tg_queue').get().delivered);
});

test('IL profile accepts only owner edits, syncs photos and removes stale avatar links', async()=>{
  const {call,sql} = fixture();
  const id = 'apple_profile';
  const headers = await login(sql,id);
  const other = await login(sql,'google_other');
  sql.prepare("UPDATE il_accounts SET profile=? WHERE id=?").run(JSON.stringify({name:'First',email:'a@example.invalid'}),id);
  const edit = (fields,h=headers)=>call('/api/user/profile',{id,...fields},h);
  assert.equal((await edit({nickname:'Nick'},{})).status,401);
  assert.equal((await edit({nickname:'Nick'},other)).status,403);
  for (const nickname of [' ',123,'<>','bad\u202e','\u200e','a'.repeat(31)])
    assert.equal((await edit({nickname})).status,400);
  assert.equal((await edit({avatar:'photo',photo:'data:image/jpeg,xyz'})).status,400);
  assert.equal((await edit({avatar:'https://example.invalid'})).status,400);
  const {deflateSync} = await import('node:zlib');
  const {crc32} = await import('node:zlib');
  function chunk(name,bytes){
    const data = Buffer.concat([Buffer.from(name),bytes]);
    const n=Buffer.alloc(4), crc=Buffer.alloc(4);
    n.writeUInt32BE(bytes.length); crc.writeUInt32BE(crc32(data));
    return Buffer.concat([n,data,crc]);
  }
  const parts = [Buffer.from('89504e470d0a1a0a','hex'),
    chunk('IHDR',Buffer.from('000000a0000000a00806000000','hex')),
    chunk('IDAT',deflateSync(Buffer.alloc(160*(1+160*4)))),chunk('IEND',Buffer.alloc(0))];
  const photo=Buffer.concat(parts).toString('base64');
  parts.splice(2,0,chunk('tEXt',Buffer.from('Comment\0sensitive metadata')));
  const uploaded = await (await edit({avatar:'photo',photo:Buffer.concat(parts).toString('base64'),nickname:'  תמר  '})).json();
  assert.equal(uploaded.profile.nickname,'תמר');
  assert.equal(uploaded.profile.photo,photo);
  const sync = async fields=>(await call('/api/user/sync',{id,...fields},headers)).json();
  assert.deepEqual((await sync({})).profile,uploaded.profile);
  assert.equal((await sync({knownAvatarId:uploaded.profile.avatarId})).profile.photo,undefined);
  assert.equal((await edit({nickname:'יעל'})).status,200);
  const {periods} = await import('../periods.js');
  sql.prepare('INSERT INTO il_scores(period,account,league,points) VALUES(?,?,1,10)').run(periods(Date.now()).week,id);
  const board = async()=> (await (await call('/api/user/rating/overview',undefined,other)).json()).cohort.top[0];
  const row=await board();
  assert.equal(row.name,'יעל'); assert.equal(row.photo,undefined); assert.equal(row.email,undefined);
  const url=new URL(row.avatarUrl);
  assert.equal(url.hostname,'pdd-israel-api.sergei-pdd.workers.dev');
  const avatar=await call(url.pathname,undefined,{'x-pdd-app':''});
  assert.equal(avatar.headers.get('content-type'),'image/png');
  assert.deepEqual(Buffer.from(await avatar.arrayBuffer()),Buffer.from(photo,'base64'));
  const reset=await (await edit({nickname:null,avatar:'default'})).json();
  assert.equal(reset.profile.useDefaultAvatar,true);
  assert.equal(reset.profile.revision,3);
  assert.equal((await board()).name,'First');
  assert.equal((await call(url.pathname)).status,404);
  assert.equal((await edit({avatar:'photo',photo})).status,200);
  const url2=new URL((await board()).avatarUrl);
  assert.notEqual(url2.pathname,url.pathname);
  assert.equal((await call('/api/user/delete',{userId:id},headers)).status,200);
  assert.equal((await call(url2.pathname)).status,404);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_profiles').get().n,0);
});

test('Israel reviews route only signed Telegram updates for the reserved forum topic and protect admin endpoints',async t=>{
  const {call,env,c,hook,sql}=telegramFixture(t);
  const calls=[];
  env.IL_REVIEWS_ENABLED='true';
  env.IL_REVIEWS={idFromName:x=>x,get:()=>({fetch:async(url,options)=>{
    calls.push([new URL(url).pathname,options.method]);
    return Response.json({ok:true});
  }})};
  const topic={message_thread_id:c.topics.reviews};
  const cb={callback_query:{id:'callback',data:'rv:p:'+'b'.repeat(24),from:{id:78},
    message:{...topic,chat:{type:'supergroup',id:c.chat},message_id:91}}};
  assert.equal((await call('/api/telegram',cb)).status,403);
  const headers=await operator(call,env);
  assert.equal((await call('/api/admin/reviews/status')).status,401);
  assert.equal((await call('/api/admin/reviews/poll',{}, {...headers,'x-admin-csrf':'wrong'})).status,403);
  await hook({...topic,text:'plain text'});
  await hook({message_thread_id:c.topics.content,text:'/reviews'});
  assert.equal(calls.length,0);
  await hook({...topic,text:'/reviews'});
  await hook({...topic,text:'Спасибо',from:{id:78},reply_to_message:{message_id:50}});
  await call('/api/telegram',cb,{'x-telegram-bot-api-secret-token':c.secret});
  await call('/api/admin/reviews/status',undefined,headers);
  await call('/api/admin/reviews/poll',{},headers);
  await worker.scheduled({cron:'* * * * *',scheduledTime:Date.parse('2026-12-24T08:05:00Z')},env);
  assert.deepEqual(calls,[['/update','POST'],['/update','POST'],['/update','POST'],['/status','GET'],['/poll','POST'],['/poll','POST']]);
  assert.equal(sql.prepare('SELECT count(*) n FROM il_messages').get().n,0);
});
