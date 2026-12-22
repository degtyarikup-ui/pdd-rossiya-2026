// A separate short-lived login for the static checkout. Existing identity
// verifiers and account generation, but a different signing key from the app.
// The browser cannot use this cookie as a bearer token for application APIs.
import { accountRpc } from './account_state.js';
import { handleAuth, readSession, sessionAccountId, tokenHash } from './user_auth.js';
import { handleTelegramAuthRequest, handleTelegramAuthCheck } from './telegram_auth.js';
import { abuseBudget, boundedJson, HttpFailure } from './request_security.js';
import { lavaAction, lavaPlans } from './lava.js';
import { forwardLavaHeaders, lavaFailure } from './diagnostic_context.js';

const ORIGIN = 'https://pdd-drive.app';
const COOKIE = '__Host-pdd-lava';
const lifetime = 3600;
const headers = {
  'Access-Control-Allow-Origin': ORIGIN, 'Access-Control-Allow-Credentials': 'true',
  'Access-Control-Allow-Methods': 'POST, OPTIONS', 'Access-Control-Allow-Headers': 'content-type',
  'Vary': 'Origin', 'Cache-Control': 'no-store',
};
function json(data, status = 200, token) {
  const h = { ...headers };
  if (token !== undefined) h['Set-Cookie'] = COOKIE + '=' + token +
    '; Secure; HttpOnly; SameSite=Strict; Path=/; Max-Age=' + (token ? lifetime : 0);
  return Response.json(data, { status, headers: h });
}
async function scoped(env) {
  if (!env.SESSION_SECRET || !env.SHARED_SECRET) throw new HttpFailure(503, 'unavailable');
  return { ...env, __LAVA_LOGIN: true, SESSION_SECRET: await tokenHash('pdd-lava-v1:' + env.SESSION_SECRET) };
}
function internal(env, path, body, token) {
  return new Request('https://api.pdd-drive.app/api/auth/' + path, { method: 'POST',
    headers: { 'content-type': 'application/json', 'x-install-secret': env.SHARED_SECRET,
      ...(token ? { authorization: 'Bearer ' + token } : {}) },
    body: JSON.stringify(body) });
}
function sessionId(token) { return tokenHash('lava-session:' + token); }

async function login(request, env, action, data) {
  const checking = action === 'telegram/check';
  await abuseBudget(request, env, checking ? 'lava-tg-check' : 'lava-login',
    { limit: checking ? 180 : 20, globalLimit: checking ? 18000 : 1200, windowMs: 300000 });
  let result;
  if (action === 'telegram/request') {
    const response = await handleTelegramAuthRequest(internal(env, action, { protocolVersion: 2 }), env);
    if (!response.ok) return json({ error: 'login_failed' }, response.status);
    const { nonce, verifier, botUrl } = await response.json();
    return json({ nonce, verifier, botUrl });
  } else if (checking) {
    if (!/^auth_[a-f0-9]{32}$/.test(data.nonce) || !/^[a-f0-9]{64}$/.test(data.verifier)) return json({ error: 'invalid' }, 400);
    result = await handleTelegramAuthCheck(internal(env, action, { nonce: data.nonce, verifier: data.verifier }), env);
  } else {
    if (!['google', 'yandex', 'apple'].includes(data.provider)) return json({ error: 'invalid' }, 400);
    const { credential, provider, authorizationCode } = data;
    result = await handleAuth(internal(env, 'session', { credential, provider, authorizationCode, platform: 'web' }), env);
  }
  const body = await result.json();
  if (!result.ok) return json({ error: 'login_failed' }, result.status);
  if (checking && body.status === 'pending') return json({ state: 'waiting' });
  if (!body.token) return json({ error: 'login_failed' }, 401);
  return json({ state: 'signed_in' }, 200, body.token);
}

async function dispatch(request, env, action) {
  if (request.headers.get('origin') !== ORIGIN) return json({ error: 'origin' }, 403);
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
  if (request.method !== 'POST' || !/^application\/json\b/i.test(request.headers.get('content-type') || '')) return json({ error: 'method' }, 405);
  const data = await boundedJson(request, action === 'login' ? 24576 : 4096);
  if (action === 'logout') {
    const token = cookie(request);
    if (token) await handleAuth(internal(env, 'logout', {}, token), await scoped(env));
    return json({ state: 'signed_out' }, 200, '');
  }
  if (!env.LAVA_API_KEY?.trim() || !env.ACCOUNTS) return json({ state: 'unavailable' });
  const auth = await scoped(env);
  if (['login', 'telegram/request', 'telegram/check'].includes(action)) return login(request, auth, action, data);
  if (!['status', 'create', 'cancel'].includes(action)) return json({ error: 'unknown' }, 404);
  const token = cookie(request);
  const userId = token && await sessionAccountId(internal(auth, 'session', {}, token), auth);
  if (!userId) return json({ state: 'signed_out' }, 200, '');
  if (action !== 'status' && data.session !== await sessionId(token)) return json({ error: 'stale' }, 409);
  await abuseBudget(request, env, 'lava-' + action, { identity: userId, limit: action === 'status' ? 60 : 8, globalLimit: 12000, windowMs: 300000 });
  const res = await accountRpc(env, userId, '/_account/lava', { token, action, data });
  if (res.status === 401) return json({ state: 'signed_out' }, 200, '');
  return forwardLavaHeaders(res, json(await res.json(), res.status));
}
function cookie(request) {
  return request.headers.get('cookie')?.match(/(?:^|;\s*)__Host-pdd-lava=(v1\.[\w-]{1,3900}\.[a-f0-9]{64})(?:;|$)/)?.[1];
}

export async function lavaWeb(request, env, action) {
  try { return await dispatch(request, env, action); }
  catch (e) {
    if (e instanceof HttpFailure) return json({ error: 'request_failed' }, e.status);
    throw e;
  }
}

export async function lavaAccount(request, env) {
  const { token, action, data } = await request.json();
  const auth = await scoped(env);
  const session = await readSession(internal(auth, 'session', {}, token), auth);
  if (!session || session.user.id !== env.__ACCOUNT_ID) return json({}, 401);
  const { provider, name, email } = session.user;
  if (data.match != null) {
    const parts = /^([a-f0-9]{32})\.([a-f0-9]{64})$/.exec(data.match);
    if (!parts || parts[2] !== await tokenHash(parts[1] + ':' + session.user.id)) {
      return json({ state: 'mismatch', account: { provider, name, email } });
    }
  }
  const res = await lavaAction(env, session.user, action, data);
  return forwardLavaHeaders(res, json({ ...await res.json(), account: { provider, name, email }, session: await sessionId(token) }, res.status));
}

const availability = new WeakMap();
export async function lavaAvailability(env) {
  // No vendor responses, seller account data or error details in the public probe.
  let cached = availability.get(env);
  if (!env.LAVA_API_KEY?.trim()) return json({ available: false });
  if (!cached || cached.until < Date.now()) {
    const result = lavaPlans(env).then(p => p.length > 0, error => {
      console.warn('lava_catalog_unavailable', lavaFailure(error?.reason, error?.code));
      return false;
    });
    cached = { until: Date.now() + 60000, result };
    availability.set(env, cached);
  }
  return json({ available: await cached.result });
}
