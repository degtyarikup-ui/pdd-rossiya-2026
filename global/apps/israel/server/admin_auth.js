import { digest, hex, requireThat, readBody, json } from './http.js';
const cookie = '__Host-il_admin';
const flags = '; Path=/; HttpOnly; Secure; SameSite=Lax';
const hour = 3600000;
async function csrf(token) {
  return digest('il-csrf:' + token);
}

export async function adminVersion(env) {
  requireThat(/^[a-f0-9]{64}$/.test(env.IL_ADMIN_HASH || ''), 503, 'unconfigured');
  return digest('il-admin:' + env.IL_ADMIN_HASH);
}
export function sessionCookie(token, seconds = 604800) {
  return cookie + '=' + token + flags + '; Max-Age=' + seconds;
}

export async function authenticate(request, env, path) {
  const db = env.IL_DB;
  const now = Date.now();
  const post = request.method === 'POST';
  requireThat(post || request.method === 'GET', 405);

  if (post)
    requireThat(
      request.headers.get('origin') === new URL(request.url).origin &&
        request.headers.get('sec-fetch-site') !== 'cross-site',
      403,
      'origin',
    );
  const version = await adminVersion(env);
  if (path === 'login') {
    requireThat(post, 405);
    const key = request.headers.get('cf-connecting-ip') || 'local';
    requireThat((await env.IL_LOGIN.limit({ key })).success, 429, 'rate_limited');
    const body = await readBody(request, 1024);
    const candidate = await digest('il-admin:' + (await digest(String(body.password || '').trim())));
    requireThat(candidate === version, 401, 'invalid_password');
    const token = hex(crypto.getRandomValues(new Uint8Array(32)));
    await db
      .prepare('INSERT INTO il_admin_sessions VALUES(?,?,?,?)')
      .bind(await digest(token), version, now, now)
      .run();
    const r = json({ ok: true, csrf: await csrf(token) });
    r.headers.set('Set-Cookie', sessionCookie(token));
    return r;
  }
  const token = /(?:^|;\s*)__Host-il_admin=([a-f0-9]{64})(?:;|$)/.exec(
    request.headers.get('cookie') || '',
  )?.[1];
  requireThat(token, 401, 'login_required');
  const hash = await digest(token);
  const row = await db.prepare('SELECT * FROM il_admin_sessions WHERE key=?').bind(hash).first();
  requireThat(
    row && row.version === version && now - row.created < 168 * hour && now - row.seen < 12 * hour,
    401,
    'expired',
  );
  if (post) requireThat(request.headers.get('x-admin-csrf') === (await csrf(token)), 403, 'csrf');
  if (path === 'logout') {
    requireThat(post, 405);
    await db.prepare('DELETE FROM il_admin_sessions WHERE key=?').bind(hash).run();
    const r = json({ ok: true });
    r.headers.set('Set-Cookie', cookie + '=' + flags + '; Max-Age=0');
    return r;
  }
  if (now - row.seen > hour / 2)
    await db.prepare('UPDATE il_admin_sessions SET seen=? WHERE key=?').bind(now, hash).run();
  if (path === 'session') return json({ ok: true, csrf: await csrf(token) });
  return null;
}
