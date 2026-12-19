import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { createAdminSession, adminCsrfToken } from './admin_security.js';

const ru = 'https://pdd-install-notifier.sergei-pdd.workers.dev';
const il = 'https://pdd-israel-api.sergei-pdd.workers.dev';
const run = (url, env, headers) => worker.fetch(new Request(url, headers && { method:'POST', headers }), env);
test('country handoff requires a RU session, correct host, origin and CSRF, and revokes only linked logins', async () => {
  const sessions = new Map(), calls = [], ticket = 'f'.repeat(64);
  const env = { ADMIN_PASSWORD:crypto.randomUUID(), SESSION_SECRET:crypto.randomUUID(),
    INSTALLS: { put:(k,v)=>sessions.set(k,v), get:k=>sessions.get(k), delete:k=>sessions.delete(k) },
    ISRAEL_ADMIN:{
      issue: (...args) => { calls.push(args); return ticket; },
      revoke: (...args) => { calls.push(args); return true; },
    },
  };
  const token = await createAdminSession(env);
  const valid = { origin:ru, cookie:'pdd_admin_token='+token, 'x-admin-csrf':await adminCsrfToken(env,token) };
  const url = ru + '/api/admin/israel';
  for (const [overrides, expected] of [
    [{origin:il},403],[{cookie:''},401],[{'x-admin-csrf':''},403],
    [{authorization:'Bearer '+env.ADMIN_PASSWORD},403],[{'sec-fetch-site':'cross-site'},403],
  ]) assert.equal((await run(url,env,{...valid,...overrides})).status,expected);
  assert.equal((await run(il+'/api/admin/israel',env,valid)).status,403);
  assert.equal(calls.length,0);
  const r = await run(url,env,valid);
  assert.equal(r.status,200);
  assert.equal(r.headers.get('cache-control'),'no-store');
  assert.deepEqual(await r.json(),{ticket});
  assert.equal(calls[0].length,2);
  assert.match(calls[0][0],/^[0-9a-f]{64}$/);
  assert.notEqual(calls[0][0],token);
  assert.equal(calls[0][1],JSON.parse(sessions.get('admin_session:'+token)).expiresAt);
  assert.equal((await run(ru+'/api/admin/logout',env,valid)).status,200);
  assert.deepEqual(calls[1],[calls[0][0]]);
  assert.equal((await run(url,env,valid)).status,401);
});
test('only the standalone RU bridge can submit to Israel and only with a nonce', async()=>{
  const r = await run(ru+'/admin/israel', {});
  const html = await r.text();
  const nonce = html.match(/<script nonce="([^"]+)">/)[1];
  const policy = r.headers.get('content-security-policy');
  assert.ok(policy.includes("script-src 'nonce-"+nonce+"'"));
  assert.ok(policy.includes("form-action 'self' "+il));
  assert.ok(!policy.includes('unsafe-inline'));
  assert.equal(r.headers.get('referrer-policy'),'strict-origin');
  assert.equal((await run(il+'/admin/israel',{})).status,404);
  const normal = await run(ru+'/admin',{});
  assert.equal(normal.headers.get('referrer-policy'),'no-referrer');
  assert.ok(normal.headers.get('content-security-policy').endsWith("form-action 'self'"));
});
