import test from 'node:test';
import assert from 'node:assert/strict';
import { fixture, identity, request, session } from './fixture-account.mjs';
import { accountRead, accountRpc, accountWrite, loginGeneration } from './account_state.js';
import { readSession } from './user_auth.js';
import { mergeProgress } from './progress_merge.js';
import { retentionPlan, scanRetention, retentionReport } from './account_retention.js';
import worker from './worker.js';

const DAY = 86400000;
const id = 'google_123';
const school = { active: false, endedAt: null };
const iso = n => new Date(n).toISOString();
async function setup(t, overrides = {}, age = 30) {
  const f = fixture(), { env } = f;
  const now = Date.parse('2027-01-31T12:00:00Z');
  t.mock.timers.enable({ apis: ['Date'], now });
  const user = { ...identity(id), app: 'ru', createdAt: iso(now - age*DAY), lastSeenAt: iso(now - age*DAY), ...overrides };
  const sent = [];
  env.ACCOUNT_RETENTION = 'enforce';
  env.SCHOOL_PORTAL = { getByName: () => ({ studentGroup: async (account, action) => {
    assert.equal(action, 'retention');
    return JSON.stringify({ status: 200, body: school });
  } }) };
  env.RETENTION_EMAIL = { send: async mail => { sent.push(mail); return { messageId: 'test' }; } };
  env.RETENTION_FROM = 'test@example.invalid';
  await env.INSTALLS.put('user:' + id, JSON.stringify(user));
  const review = async () => (await accountRpc(env, id, '/_account/retention', { allowNotice: true })).json();
  const advance = days => t.mock.timers.setTime(now + days*DAY);
  return { ...f, user, sent, review, advance, now };
}

test('calendar months, leap year, school floor, empty sync and real activity', () => {
  const lastSeenAt = '2023-08-31T22:15:18Z';
  const user = { id, provider: 'google', app: 'ru', createdAt: lastSeenAt, lastSeenAt };
  const plan = extra => retentionPlan({ user, school, now: Date.parse('2025-01-01'), ...extra });
  const progress = { ...mergeProgress(null, {}), updatedAt: lastSeenAt };
  assert.equal(plan({ progress }).kind, 'empty');
  for (const value of [{ favoritesAb: ['AB1'] }, { questionProgressCd: { 5: {} } },
    { miniGames: { signs: { totalSolved: 1 } } }, { streak: { longest: 2 } }]) {
    assert.equal(iso(plan({ progress: value }).due), '2024-02-29T22:15:18.000Z');
  }
  assert.equal(iso(plan({ ledger: true }).due), '2024-08-31T22:15:18.000Z');
  assert.equal(iso(plan({ school: { active: false, endedAt: '2024-05-31T22:15:18Z' } }).due), '2024-11-30T22:15:18.000Z');
  assert.equal(plan({ school: { active: true, endedAt: null } }), null);
  assert.equal(plan({ school: { active: false } }), null);
  for (const fields of [{ isPremium: true }, { app: 'by' }, { lastSeenAt: null }, { autoRenewEnabled: true },
    { entitlements: { promo: { expiresAt: null } } }, { premiumExpiresAt: 'invalid' },
    { entitlements: { referral: { expiresAt: '2025-03-01T12:00:00Z' } } }]) {
    assert.equal(plan({ user: { ...user, ...fields } }), null);
  }
});

test('empty account: 30 days quiet + 30 days from acknowledgement, exactly one warning across restarts', async t => {
  const {env, objects, restart, review, sent, advance} = await setup(t, {}, 29);
  const token = await session(env);
  assert.equal((await review()).status, 'blocked');
  advance(1);
  assert.equal((await review()).status, 'warned');
  assert.match(sent[0].text, /30 дней/);
  restart(id);
  advance(30.99);
  assert.equal((await review()).status, 'waiting');
  assert.equal(sent.length, 1);
  advance(31);
  assert.equal((await review()).status, 'deleted');
  assert.equal((await review()).status, 'blocked');
  assert.equal(await accountRead(env, id, 'user:' + id), null);
  assert.ok(await accountRead(env, id, 'auth_generation:' + id));
  assert.equal(await readSession(request('/api/user/status', undefined, token), env), null);
  assert.equal(await accountRead(env, id, 'retention:' + id), null);
  await objects.get(id).alarm();
  assert.equal(await env.INSTALLS.get('user:' + id), null);
  assert.equal(await env.INSTALLS.get('retention:' + id), null);
});

test('a valid signed request or fresh login cancels the old countdown despite stale KV', async t => {
  const {env, review, sent, advance} = await setup(t);
  assert.equal((await review()).status, 'warned');
  advance(29);
  const token = await session(env);
  assert.ok(await readSession(request('/api/user/status', undefined, token), env));
  advance(30);
  assert.equal((await review()).status, 'blocked');
  advance(61);
  assert.equal((await review()).status, 'warned');
  advance(90);
  await loginGeneration(env, id);
  advance(92);
  assert.equal((await review()).status, 'blocked');
  assert.equal(sent.length, 2);
  assert.ok(await accountRead(env, id, 'user:' + id));
});

test('change of email, premium, failed send or a closed portal cannot authorize removal', async t => {
  const {env, user, review, advance} = await setup(t);
  const save = fields => accountWrite(env, id, 'user:' + id, JSON.stringify({ ...user, ...fields }));
  await save({ email: '' });
  assert.equal((await review()).status, 'unreachable');
  await save({});
  env.RETENTION_EMAIL.send = async () => { throw new Error(); };
  assert.equal((await review()).status, 'unreachable');
  advance(31);
  env.RETENTION_EMAIL.send = async () => ({messageId: 'ok'});
  assert.equal((await review()).status, 'warned');
  advance(62);
  await save({ email: 'changed@example.invalid' });
  assert.equal((await review()).status, 'warned');
  advance(93);
  const saved = env.SCHOOL_PORTAL;
  env.SCHOOL_PORTAL = { getByName: () => ({ studentGroup: async () => '{"status":503}' }) };
  await assert.rejects(review);
  env.SCHOOL_PORTAL = saved;
  await save({ isPremium: true, premiumExpiresAt: null });
  assert.equal((await review()).status, 'blocked');
  assert.ok(await accountRead(env, id, 'user:' + id));
});

test('old warning never removes recently synced answers or a pending charge', async t => {
  const {env, review, advance} = await setup(t);
  assert.equal((await review()).status, 'warned');
  advance(31);
  await accountWrite(env, id, 'user_progress:' + id, JSON.stringify({ updatedAt: iso(Date.now()), favoritesAb: ['1'] }));
  assert.equal((await review()).status, 'blocked');
  advance(240);
  await accountWrite(env, id, 'pay_order:old', JSON.stringify({ userId: id, status: 'pending' }));
  assert.equal((await review()).status, 'blocked');
  assert.ok(await accountRead(env, id, 'user_progress:' + id));
});

test('former payer: notify cannot delete, enforce preserves financial ledger and aggregates', async t => {
  const {env, review, advance} = await setup(t, {}, 310);
  const ledger = JSON.stringify({awarded: true});
  await accountWrite(env, id, 'payment_ledger:test', ledger);
  await env.INSTALLS.put('day:2026-07-01', '123');
  assert.equal((await review()).status, 'blocked');
  advance(26);
  env.ACCOUNT_RETENTION = 'notify';
  assert.equal((await review()).kind, 'paid');
  advance(57);
  assert.equal((await review()).status, 'waiting');
  env.ACCOUNT_RETENTION = 'enforce';
  assert.equal((await review()).status, 'deleted');
  assert.equal(await accountRead(env, id, 'payment_ledger:test'), ledger);
  assert.equal(await env.INSTALLS.get('day:2026-07-01'), '123');
});

test('audit is non-destructive, paginated, ignores body mode and exposes aggregate counts only', async t => {
  const {env, user, sent} = await setup(t);
  env.ACCOUNT_RETENTION = 'audit';
  for (let k=0; k<30; k++) {
    const key = 'google_' + (1000+k);
    await env.INSTALLS.put('user:' + key, JSON.stringify({...user, id:key}));
  }
  await scanRetention(env);
  assert.equal((await retentionReport(env)).current.scanned, 25);
  await scanRetention(env);
  const report = await retentionReport(env);
  assert.equal(report.previous.candidate, 31);
  assert.equal(report.previous.empty, 31);
  assert.doesNotMatch(JSON.stringify(report), /google_|@/);
  assert.equal(sent.length, 0);
  const result = await worker.fetch(request('/_account/retention', {allowNotice:true, mode:'enforce'}),env);
  assert.notEqual((await result.json().catch(()=>({}))).status,'warned');
  env.ACCOUNT_RETENTION = 'notify';
  await scanRetention(env);
  assert.equal(sent.length, 2);
  assert.equal((await retentionReport(env)).current.deferred, 23);
});

test('protected accounts include active school, uncertain stores, ongoing Lava and foreign profiles', async t => {
  const {env, user, review, sent} = await setup(t, {}, 500);
  const store = env.SCHOOL_PORTAL;
  env.SCHOOL_PORTAL = { getByName: () => ({studentGroup: async ()=>'{"status":200,"body":{"active":true,"endedAt":null}}'}) };
  assert.equal((await review()).status, 'blocked');
  env.SCHOOL_PORTAL = store;
  for (const fields of [{app:'rs'}, {premiumSource:'appstore'}, {entitlements:{web:{expiresAt:null}}}]) {
    await accountWrite(env,id,'user:'+id,JSON.stringify({...user,...fields}));
    assert.equal((await review()).status, 'blocked');
  }
  await accountWrite(env,id,'user:'+id,JSON.stringify(user));
  await accountWrite(env,id,'lava:'+id,JSON.stringify({state:'pending'}));
  assert.equal((await review()).status, 'blocked');
  assert.equal(sent.length,0);
});

test('signed status inside AccountState withdraws a warning immediately, a revoked session cannot', async t => {
  const {env, review, advance} = await setup(t);
  await review();
  advance(25);
  const bad = await session(env);
  await accountWrite(env, id, 'auth_generation:' + id, 'new');
  assert.equal(await readSession(request('/api/user/status', undefined, bad), env), null);
  assert.ok(await accountRead(env, id, 'retention:' + id));
  await accountWrite(env, id, 'auth_generation:' + id, '');
  const result = await worker.fetch(request('/api/user/status', undefined, await session(env)), env);
  assert.equal(result.status, 200);
  assert.equal(await accountRead(env, id, 'retention:' + id), null);
  advance(31);
  assert.equal((await review()).status, 'blocked');
});

test('recent progress and payment history survive a failed deletion transaction', async t => {
  const {env, review, advance, states} = await setup(t, {}, 380);
  await accountWrite(env, id, 'user_progress:' + id, JSON.stringify({favoritesCd: ['123']}));
  await accountWrite(env, id, 'payment_ledger:item', JSON.stringify({awarded:true}));
  assert.equal((await review()).status, 'warned');
  advance(31);
  states.get(id).failCommit = true;
  await assert.rejects(review);
  assert.ok(await accountRead(env, id, 'user_progress:' + id));
  assert.ok(await accountRead(env, id, 'user:' + id));
  assert.equal(await accountRead(env, id, 'account_deleted:' + id), null);
  assert.ok(await accountRead(env, id, 'payment_ledger:item'));
  assert.equal((await review()).status, 'deleted');
  assert.equal(await accountRead(env, id, 'user_progress:' + id), null);
  assert.ok(await accountRead(env, id, 'payment_ledger:item'));
});

test('no second email after losing the commit that acknowledged provider acceptance', async t => {
  const {env, states, review, advance} = await setup(t);
  let calls = 0;
  env.RETENTION_EMAIL.send = async () => {
    calls++;
    states.get(id).failCommit = true;
    return {messageId:'test'};
  };
  await assert.rejects(review);
  assert.equal((await review()).status, 'unreachable');
  assert.equal(calls,1);
  advance(35);
  env.RETENTION_EMAIL.send = async () => ({messageId:'new'});
  assert.equal((await review()).status,'warned');
  assert.ok(await accountRead(env,id,'user:'+id));
});

test('admin preview loads only counters and never sends warnings', async t => {
  const {env, sent} = await setup(t);
  env.ACCOUNT_RETENTION = 'audit';
  await scanRetention(env);
  const { USERS_CLIENT_JS } = await import('./users_ui.js');
  const { runInNewContext } = await import('node:vm');
  const elements = {'uv-retention':{hidden:true}, 'uv-retention-body':{}};
  const scope = {document:{getElementById:key=>elements[key]},window:{}};
  runInNewContext(USERS_CLIENT_JS,scope);
  scope.uvRenderList = scope.uvSyncRoute = () => {};
  scope.uvFetch = async () => ({users:[], retention: await retentionReport(env)});
  await scope.loadUsersList();
  assert.equal(elements['uv-retention'].hidden,false);
  assert.match(elements['uv-retention-body'].textContent,/Кандидатов 1/);
  assert.doesNotMatch(elements['uv-retention-body'].textContent,/undefined|NaN|google_|@/);
  assert.equal(sent.length,0);
});

test('retention mail uses the correct provider and real app links with a plain text alternative', async t => {
  const { review, sent } = await setup(t);
  await review();
  const { retentionEmail } = await import('./retention_email.js');
  assert.equal(sent[0].html, retentionEmail('Google').html);
  for (const provider of ['Яндекс','Google','Apple']) {
    const { html, text } = retentionEmail(provider);
    for (const body of [html,text]) {
      assert.ok(body.includes('через ' + provider));
      assert.match(body, /30 дней/);
      assert.doesNotMatch(body, /pdd-drive\.app\/app\/|веб-верси|на сайте/i);
      for (const link of ['apps.apple.com/ru/app/id6792369533', 'play.google.com/store/apps/details?id=ru.pdd.pdd_app', 'pdd-drive.app/delete-account.html']) assert.ok(body.includes('https://' + link));
    }
    assert.doesNotMatch(html, /<script|<form|javascript:/);
  }
  assert.throws(() => retentionEmail('<img>'));
});
