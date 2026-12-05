import test from 'node:test';
import assert from 'node:assert/strict';
import { SignJWT, exportJWK, generateKeyPair } from 'jose';
import worker from './worker.js';
import { fixture, session as russianSession } from './fixture-account.mjs';
import { sessionAccountId } from './user_auth.js';

const web = 'serbian-web.apps.googleusercontent.com';
const android = 'serbian-android.apps.googleusercontent.com';
const { privateKey, publicKey } = await generateKeyPair('RS256', { extractable: true });
const jwk = { ...await exportJWK(publicKey), kid: 'serbia-test-key', alg: 'RS256', use: 'sig' };
const expiry = () => Math.floor(Date.now() / 1000) + 3600;

function setup(t) {
  const state = fixture();
  Object.assign(state.env, { SERBIA_GOOGLE_CLIENT_IDS: web, SERBIA_GOOGLE_ANDROID_CLIENT_IDS: android });
  t.mock.method(globalThis, 'fetch', async url => {
    assert.equal(String(url), 'https://www.googleapis.com/oauth2/v3/certs');
    return Response.json({ keys: [jwk] });
  });
  return state;
}
async function credential(claims = {}) {
  return new SignJWT({ iss: 'https://accounts.google.com', aud: web, azp: android, sub: 'provider-user',
    name: 'Ana', email: 'ana@example.invalid', email_verified: true, exp: expiry(), ...claims,
  }).setIssuedAt().setProtectedHeader({ alg: 'RS256', kid: jwk.kid }).sign(privateKey);
}
function api(env, path, method, data, token) {
  const headers = { 'content-type': 'application/json' };
  if (token) headers.authorization = 'Bearer ' + token;
  return worker.fetch(new Request('https://worker.test/api/serbia/auth/' + path,
    { method, headers, ...(data ? { body: JSON.stringify(data) } : {}) }), env);
}
function login(env, credential, extra = {}) { return api(env, 'google', 'POST', { credential, ...extra }); }
const me = (env, token) => api(env, 'me', 'GET', null, token);
const logout = (env, token) => api(env, 'logout', 'POST', null, token);
const remove = (env, token) => api(env, 'account', 'DELETE', null, token);

test('concurrent first sign-ins share one Serbian account, logout revokes only the device, deletion revokes all', async t => {
  const { env, states, restart } = setup(t);
  const proof = await credential();
  const receipts = await Promise.all([login(env, proof), login(env, proof, { name: 'Malicious client', id: 'foreign' })]);
  assert.deepEqual(receipts.map(r => r.status), [200, 200]);
  const [a, b] = await Promise.all(receipts.map(r => r.json()));
  assert.notEqual(a.token, b.token);
  assert.deepEqual(a.user, b.user);
  assert.equal(a.user.name, 'Ana');
  assert.equal(a.user.email, 'ana@example.invalid');
  assert.ok(Date.parse(a.expiresAt) > Date.now());
  const ids = [...states.keys()];
  assert.equal(ids.length, 1);
  assert.match(ids[0], /^rs:google:[a-f0-9]{64}$/);
  restart(ids[0]);
  assert.deepEqual((await (await me(env, a.token)).json()).user, a.user);
  assert.equal((await logout(env, a.token)).status, 200);
  assert.equal((await me(env, a.token)).status, 401);
  assert.equal((await me(env, b.token)).status, 200);
  const changed = await (await login(env, await credential({ name: 'Ana B', email: 'other@example.invalid' }))).json();
  assert.equal(changed.user.id, a.user.id);
  assert.equal(changed.user.name, 'Ana B');
  const unrelated = await (await login(env, await credential({ sub: 'other-subject' }))).json();
  assert.notEqual(unrelated.user.id, a.user.id);
  assert.equal((await remove(env, b.token)).status, 200);
  assert.equal((await me(env, b.token)).status, 401);
  assert.equal((await me(env, changed.token)).status, 401);
  assert.equal(states.get(ids[0]).data.size, 0);
  assert.equal((await me(env, unrelated.token)).status, 200);
  assert.notEqual((await (await login(env, proof)).json()).user.id, a.user.id);
  assert.deepEqual([...env.INSTALLS.data.keys()].filter(k => !k.startsWith('auth_jwks:')), []);
  for (const storage of states.values()) assert.ok(!JSON.stringify([...storage.data]).includes(proof));
});

test('rejects wrong audience, issuer, expiration, presenter, mock profile and missing configuration', async t => {
  const { env, states } = setup(t);
  for (const claims of [{ aud: 'ru' }, { iss: 'https://issuer.invalid' }, { exp: 1 }, { azp: 'foreign-android' }]) {
    assert.equal((await login(env, await credential(claims))).status, 401);
  }
  assert.equal((await login(env, '', { email: 'ana@example.invalid', sub: 'guess' })).status, 401);
  assert.equal((await api(env, 'google', 'GET')).status, 405);
  assert.equal((await login(env, 'x'.repeat(19000))).status, 413);
  delete env.SERBIA_GOOGLE_CLIENT_IDS;
  env.GOOGLE_CLIENT_IDS = web;
  assert.equal((await login(env, await credential())).status, 503);
  assert.equal(states.size, 0);
});

test('Serbian session credentials are separate from Russian sessions and Google tokens', async t => {
  const { env } = setup(t);
  const jwt = await credential();
  const { token } = await (await login(env, jwt)).json();
  const request = new Request('https://worker.test/api/user/status', { headers: { authorization: 'Bearer ' + token } });
  assert.equal(await sessionAccountId(request, env), null);
  for (const invalid of [null, jwt, await russianSession(env)]) {
    assert.equal((await me(env, invalid)).status, 401);
    assert.equal((await remove(env, invalid)).status, 401);
  }
  assert.equal((await me(env, token)).status, 200);
});

test('accepts a verified web presenter, never grants trust to opaque tokens or unverified mail', async t => {
  const { env } = setup(t);
  assert.equal((await login(env, 'fixture-google-access')).status, 401);
  const proof = await credential({ azp: web, email_verified: false });
  const result = await login(env, proof);
  assert.equal(result.status, 200);
  assert.equal((await result.json()).user.email, '');
});

test('missing server resources never create an account', async t => {
  const { env, states } = setup(t);
  delete env.SESSION_SECRET;
  assert.equal((await login(env, await credential())).status, 503);
  assert.equal(states.size, 0);
});

test('progress survives a restart and concurrent phones, is account-scoped, and is erased with the account', async t => {
  const { env, states, restart } = setup(t);
  const proof = await credential();
  const sign = async c => (await (await login(env,c)).json()).token;
  const [a,b,other] = await Promise.all([sign(proof),sign(proof),sign(await credential({sub:'second-account'}))]);
  const sync = (token, revision, snapshot) => api(env,'progress','POST',{revision,snapshot},token);
  const fields = Object.fromEntries(Array.from({length:1747},(_,i)=>['q/'+i,[1,{isCorrect:i%2===0,selectedAnswers:[0]}]]));
  const snapshot = {epoch:0,fields};
  assert.equal((await sync(null,0)).status,401);
  assert.equal((await sync(a,0,{epoch:0,fields:{'attempt/q/a':[1,[]]}})).status,400);
  assert.deepEqual(await (await sync(a,0,snapshot)).json(),{revision:1});
  for (const id of states.keys()) restart(id);
  const stale = await (await sync(b,0,{epoch:0,fields:{}})).json();
  assert.deepEqual(stale,{revision:1,snapshot});
  assert.deepEqual(await (await sync(other,0)).json(),{revision:0});
  const first = {epoch:0,fields:{...fields,'fav/a':[2,true]}};
  const second = {epoch:0,fields:{...fields,'fav/b':[3,true]}};
  const writes = await Promise.all([sync(a,1,first),sync(b,1,second)]);
  const results = await Promise.all(writes.map(r=>r.json()));
  assert.deepEqual(results.map(r=>r.revision),[2,2]);
  assert.equal(results.filter(r=>r.snapshot).length,1);
  assert.equal((await sync(b,2,{epoch:500,fields:{}})).status,200);
  assert.deepEqual(await (await sync(a,2,first)).json(),{revision:3,snapshot:{epoch:500,fields:{}}});
  assert.equal((await remove(env,a)).status,200);
  assert.equal((await sync(b,3)).status,401);
  assert.deepEqual(await (await sync(await sign(proof),0)).json(),{revision:0});
  assert.ok([...states.values()].every(s=>[...s.data.keys()].every(k=>!k.startsWith('rs-progress'))));
});
