import { SignJWT, jwtVerify } from 'jose';
import { durableRequest } from './durable_request.js';
import { verifyProviderJwt } from './provider_keys.js';
import { abuseBudget, boundedJson, digest, HttpFailure } from './request_security.js';

import { exchangeSerbiaProgress, deleteSerbiaAccount } from './serbia_progress.js';

const prefix = '/api/serbia/auth/';
const issuer = 'pdd-serbia-accounts';
const audience = 'rs.pdd.pdd_app';
const lifetime = 30 * 86400;
const methods = { google: 'POST', me: 'GET', logout: 'POST', account: 'DELETE', progress: 'POST' };
const json = (body, status = 200) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
const unauthorized = () => new HttpFailure(401, 'invalid credentials');
const unavailable = () => new HttpFailure(503, 'authentication unavailable', { 'Retry-After': '5' });
const clients = value => String(value || '').split(',').map(s => s.trim()).filter(Boolean);

async function googleProfile(credential, env) {
  if (typeof credential !== 'string' || !credential || credential.length > 16384) throw unauthorized();
  const android = clients(env.SERBIA_GOOGLE_ANDROID_CLIENT_IDS);
  const web = clients(env.SERBIA_GOOGLE_CLIENT_IDS);
  if (credential.split('.').length !== 3) throw unauthorized();
  if (!web.length) throw unavailable();

  try {
    const { payload } = await verifyProviderJwt('google', credential, env, {
      issuer: ['https://accounts.google.com', 'accounts.google.com'],
      audience: web, algorithms: ['RS256'], requiredClaims: ['sub', 'iat', 'exp'],
    });
    if (typeof payload.sub !== 'string' || !payload.sub || payload.sub.length > 255) throw unauthorized();
    if (payload.azp && ![...web, ...android].includes(payload.azp)) throw unauthorized();
    const email = payload.email_verified === true && typeof payload.email === 'string' ? payload.email.slice(0, 320) : '';
    return { subject: payload.sub, name: String(payload.name || email.split('@')[0] || 'Google').slice(0, 120), email };
  } catch (error) {
    if (error.authTemporary || error.name === 'TimeoutError' || error.name === 'AbortError' ||
        error instanceof TypeError || ['ERR_JWKS_TIMEOUT', 'ERR_JWKS_INVALID'].includes(error.code)) throw unavailable();
    throw unauthorized();
  }
}

async function verifiedSession(request, key) {
  const match = /^Bearer ([A-Za-z0-9._-]{1,2048})$/.exec(request.headers.get('authorization') || '');
  if (!match) throw unauthorized();
  try {
    const { payload } = await jwtVerify(match[1], key, {
      issuer, audience, algorithms: ['HS256'], typ: 'rs-session+jwt',
      requiredClaims: ['sub', 'jti', 'exp', 'iat'],
    });
    if (!/^[a-f0-9]{64}$/.test(payload.sub) || typeof payload.jti !== 'string') throw unauthorized();
    return payload;
  } catch { throw unauthorized(); }
}

function callAccount(env, subject, body) {
  // Same binding as Russia, separate object names; this object never projects
  // a Serbian account into Russian KV, and never receives Google credentials.
  const id = env.ACCOUNTS.idFromName('rs:google:' + subject);
  return durableRequest(env.ACCOUNTS, id, stub => stub.fetch('https://account.internal/_serbia/auth', {
    method: 'POST', body: JSON.stringify(body),
  }), { retryableRead: body.op === 'me' });
}

export async function handleSerbiaAuth(request, env) {
  const op = new URL(request.url).pathname.slice(prefix.length);
  if (!Object.hasOwn(methods, op)) throw new HttpFailure(404, 'not found');
  if (methods[op] !== request.method) throw new HttpFailure(405, 'method not allowed', { Allow: methods[op] });
  if (!env.ACCOUNTS || !env.SESSION_SECRET) throw unavailable();
  const key = new TextEncoder().encode(env.SESSION_SECRET);
  if (op === 'google') {
    const { credential } = await boundedJson(request, 18000);
    await abuseBudget(request, env, 'serbia-google-login', { limit: 25, windowMs: 60000, globalLimit: 1200 });
    const { subject, name, email } = await googleProfile(credential, env);
    const route = await digest('rs:google:' + subject);
    const jti = crypto.randomUUID();
    const expiry = Math.floor(Date.now() / 1000) + lifetime;
    const token = await new SignJWT({}).setProtectedHeader({ alg: 'HS256', typ: 'rs-session+jwt' })
      .setIssuer(issuer).setAudience(audience).setSubject(route).setJti(jti).setIssuedAt().setExpirationTime(expiry).sign(key);
    const response = await callAccount(env, route, { op, name, email, jti, expiry });
    if (!response.ok) return response;
    return json({ ...(await response.json()), token });
  }
  const session = await verifiedSession(request, key);
  const input = op === 'progress' ? await boundedJson(request, 8 * 1024 * 1024) : undefined;
  return callAccount(env, session.sub, { op, jti: session.jti, input });
}

// AccountState serializes this private binding endpoint per Google subject.
// A single bounded record lets deletion invalidate every device atomically.
export async function serbiaAuthState(storage, { op, name, email, jti, expiry, input }) {
  const recordKey = 'rs-auth';
  const record = await storage.get(recordKey);
  const now = Math.floor(Date.now() / 1000);
  if (op === 'google') {
    const user = { id: record?.user.id || crypto.randomUUID(), name, email };
    const sessions = (record?.sessions || []).filter(s => s.expiry > now).slice(-31);
    sessions.push({ jti, expiry });
    await storage.put(recordKey, { user, sessions });
    return json({ user, expiresAt: new Date(expiry * 1000).toISOString() });
  }
  const current = record?.sessions.find(s => s.jti === jti && s.expiry > now);
  if (!current) return json({ error: 'invalid session' }, 401);
  if (op === 'progress') return exchangeSerbiaProgress(storage, input);
  if (op === 'me') return json({ user: record.user, expiresAt: new Date(current.expiry * 1000).toISOString() });
  if (op === 'logout') {
    await storage.put(recordKey, { ...record, sessions: record.sessions.filter(s => s.jti !== jti && s.expiry > now) });
  } else if (op === 'account') {
    await deleteSerbiaAccount(storage, recordKey);
  } else return json({ error: 'not found' }, 404);
  return json({ ok: true });
}
