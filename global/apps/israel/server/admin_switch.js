import { adminVersion, sessionCookie } from './admin_auth.js';
import { digest, hex, requireThat } from './http.js';

const ru = 'https://pdd-install-notifier.sergei-pdd.workers.dev';
const il = 'https://pdd-israel-api.sergei-pdd.workers.dev';
const week = 7 * 86400000;
const code = /^[a-f0-9]{64}$/;
const random = () => hex(crypto.getRandomValues(new Uint8Array(32)));

export async function issueSwitch(env, source, expires) {
  const now = Date.now();
  requireThat(env.COUNTRY === 'il' && typeof source === 'string' && code.test(source));
  requireThat(Number.isSafeInteger(expires) && expires > now && expires <= now + week);
  const ticket = random();
  const result = await env.IL_DB.prepare(
    `INSERT INTO il_admin_switch(ticket_hash,source,version,issued,source_expires)
     SELECT ?,?,?,?,? WHERE NOT EXISTS (SELECT 1 FROM il_admin_revoked WHERE source=?)`
  ).bind(await digest(ticket), source, await adminVersion(env), now, expires, source).run();
  return result.meta.changes === 1 ? ticket : null;
}

export async function revokeSwitch(env, source) {
  requireThat(env.COUNTRY === 'il' && typeof source === 'string' && code.test(source));
  const db = env.IL_DB;
  await db.batch([
    db.prepare('INSERT OR REPLACE INTO il_admin_revoked VALUES(?,?)').bind(source, Date.now() + week),
    db.prepare('DELETE FROM il_admin_sessions WHERE key IN (SELECT session_key FROM il_admin_switch WHERE source=?)').bind(source),
    db.prepare('DELETE FROM il_admin_switch WHERE source=?').bind(source),
  ]);
  return true;
}

// Top-level form POST from the fixed Russian origin. No password, cookies,
// account identifiers, redirect destinations or ticket in the URL.
export async function acceptSwitch(request, env) {
  const url = new URL(request.url);
  requireThat(url.origin === il && !url.search && request.headers.get('origin') === ru, 403);
  requireThat(request.headers.get('content-type')?.split(';')[0] === 'application/x-www-form-urlencoded', 415);
  requireThat(request.body && Number(request.headers.get('content-length') || 0) <= 256, 413);
  // HTTP/2 clients may omit Content-Length. Bound the actual bytes as well.
  const bytes = new Uint8Array(256);
  let length = 0;
  for await (const chunk of request.body) {
    requireThat(length + chunk.length <= bytes.length, 413);
    bytes.set(chunk, length);
    length += chunk.length;
  }
  const form = new URLSearchParams(new TextDecoder().decode(bytes.subarray(0, length)));
  const ticket = form.get('ticket');
  requireThat(code.test(ticket || ''), 400);
  const section = form.get('section') || '';
  const target = /^(analytics|tasks|links|publications|users|ai|offers|paywall|promocodes|economy|notifications|support|reports|diagnostics)$/.test(section)
    ? section : 'analytics';
  const now = Date.now();
  const db = env.IL_DB;
  const token = random(), key = await digest(token), hash = await digest(ticket);
  // In one D1 transaction, create a session and bind the one-use ticket
  // to it. Carry over the absolute lifetime of the parent login.
  const [insert] = await db.batch([
    db.prepare(`INSERT INTO il_admin_sessions(key,version,created,seen)
      SELECT ?,version,source_expires-?,? FROM il_admin_switch
      WHERE ticket_hash=? AND session_key IS NULL AND version=? AND issued>? AND source_expires>?
      RETURNING created`).bind(key, week, now, hash, await adminVersion(env), now-60000, now),
    db.prepare(`UPDATE il_admin_switch SET session_key=? WHERE ticket_hash=? AND session_key IS NULL
      AND EXISTS (SELECT 1 FROM il_admin_sessions WHERE key=?)`).bind(key, hash, key),
  ]);
  const row = insert.results[0];
  const destination = new URL('/admin',il);
  if (target === 'diagnostics') destination.searchParams.set('section',target);
  if (!row) destination.searchParams.set('switch','expired');
  destination.hash = target;
  const headers = new Headers({
    'Cache-Control': 'no-store', 'Referrer-Policy': 'no-referrer',
    Location: destination.href,
  });
  if (row) headers.set('Set-Cookie', sessionCookie(token, Math.ceil((row.created + week - now) / 1000)));
  return new Response(null, {status:303, headers});
}
