import { adminCookieToken, verifyAdminAuth } from './admin_security.js';
import { digest } from './request_security.js';

const ru = 'https://pdd-install-notifier.sergei-pdd.workers.dev';
const il = 'https://pdd-israel-api.sergei-pdd.workers.dev';
const sourceId = token => digest('israel-admin-source-v1:' + token);
const reply = (status, body = {}) => Response.json(body, {
  status, headers: { 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' },
});

// Only a first-party, CSRF-verified browser session can authorize a switch.
// Neither the RU password nor the session cookie crosses the Worker boundary.
export async function issueIsraelLogin(request, env) {
  const token = adminCookieToken(request);
  if (new URL(request.url).origin !== ru || request.headers.get('origin') !== ru ||
      request.headers.has('authorization')) return reply(403);
  if (!token || !await verifyAdminAuth(request, env)) return reply(401);
  const session = JSON.parse(await env.INSTALLS.get('admin_session:' + token));
  if (!session || session.expiresAt <= Date.now()) return reply(401);
  if (!env.ISRAEL_ADMIN) return reply(503);
  const ticket = await env.ISRAEL_ADMIN.issue(await sourceId(token), session.expiresAt);
  if (!ticket) return reply(401);
  return reply(200, { ticket });
}

export async function revokeIsraelLogin(env, token) {
  if (env.ISRAEL_ADMIN) await env.ISRAEL_ADMIN.revoke(await sourceId(token));
}

// The Russian panel remains the single UI. Once the Russian session has been
// checked, this private service binding asks the Israel Worker to execute the
// corresponding admin route against its own D1 database.
export async function proxyIsraelAdmin(request, env, url) {
  if (!env.ISRAEL_ADMIN) return reply(503, { error: 'israel_admin_unavailable' });
  if (!await verifyAdminAuth(request, env)) return reply(401, { error: 'unauthorized' });
  const raw = url.pathname.slice('/api/admin/'.length);
  const path = raw === 'stats' ? 'analytics' : raw;
  if (!/^[a-z0-9/_-]{1,120}$/.test(path)) return reply(400, { error: 'invalid_admin_route' });
  const query = new URLSearchParams(url.search);
  query.delete('country');
  let body = null;
  if (request.method === 'POST') body = new Uint8Array(await request.clone().arrayBuffer());
  try {
    const result = await env.ISRAEL_ADMIN.adminRpc(path, request.method, body, query.toString());
    const headers = new Headers(result.headers || []);
    headers.set('Cache-Control', 'no-store');
    return new Response(result.body || null, { status: result.status || 502, headers });
  } catch (error) {
    console.error('Israel admin proxy failed', error?.name || 'error');
    return reply(502, { error: 'israel_admin_unavailable' });
  }
}

// A standalone document avoids loading customer data or the analytics bundle.
// The password form only calls the normal same-origin login API.
export function israelLoginPage(request) {
  if (new URL(request.url).origin !== ru) return reply(404);
  const nonce = crypto.randomUUID();
  return new Response(`<!doctype html><html lang="ru"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Общий вход · PDD Drive</title>
<style nonce="${nonce}">
*{box-sizing:border-box}body{margin:0;padding:16px;background:#f4f5f7;color:#17191e;font:14px/1.45 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif}
main{max-width:400px;margin:clamp(20px,14vh,180px) auto 0;background:white;border-radius:20px;padding:30px}
h1{margin:0;font-size:22px;letter-spacing:-.6px}p{color:#636d7b}a{color:#0574f8;font-size:13px}
input,button{display:block;width:100%;font:inherit;border:0;border-radius:11px;padding:12px;margin:6px 0 16px;background:#f4f5f7}
button{cursor:pointer;background:#0574f8;color:white;font-weight:600}button:disabled{opacity:.6}label{color:#636d7b;font-size:13px}
</style></head><body><main>
<h1>PDD Drive · Общий вход</h1><p role="status" id="status">Открываем панель Израиля…</p>
<form id="login" hidden method="post" action="/api/admin/login">
<label>Пароль российской админки<input required name="password" type="password" autocomplete="current-password"></label>
<button>Войти и открыть Израиль</button></form>
<a id="fallback" href="${il}/admin" rel="noreferrer">Перейти к отдельному входу Израиля</a>
<form hidden id="handoff" method="post" action="${il}/admin/from-ru">
<input type="hidden" name="ticket"><input type="hidden" name="section"></form>
</main><script nonce="${nonce}">
const login = document.querySelector('#login'), statusText = document.querySelector('#status');
const handoff = document.querySelector('#handoff'), fallback = document.querySelector('#fallback');
const section = location.hash.slice(1).split('/')[0];
handoff.elements.section.value = /^(analytics|tasks|links|publications|users|ai|offers|paywall|promocodes|economy|notifications|support|reports|diagnostics)$/.test(section) ? section : 'analytics';
fallback.hash = handoff.elements.section.value;
async function proceed(signIn) {
  const button = login.querySelector('button');
  button.disabled = true;
  try {
    const options = { cache:'no-store', redirect:'error', mode:'same-origin' };
    const response = signIn ? await fetch('/api/admin/login', {
      ...options, method:'POST', headers:{'Content-Type':'application/json'},
      body:JSON.stringify({password:login.elements.password.value})
    }) : await fetch('/api/admin/session', options);
    if (response.status === 401) {
      login.hidden = false;
      login.elements.password.focus();
      statusText.textContent = signIn ? 'Проверьте пароль и попробуйте ещё раз.' : 'Один вход для панелей России и Израиля.';
      return;
    }
    if (response.status === 429) {
      statusText.textContent = 'Слишком много попыток. Повторите вход позже.';
      return;
    }
    if (!response.ok) throw Error();
    login.reset();
    login.hidden = true;
    statusText.textContent = 'Открываем панель Израиля…';
    const {csrfToken} = await response.json();
    if (!csrfToken) throw Error();
    const grant = await fetch('/api/admin/israel', {
      ...options, method:'POST', headers:{'x-admin-csrf':csrfToken}
    });
    if (!grant.ok) throw Error();
    const {ticket} = await grant.json();
    if (!/^[a-f0-9]{64}$/.test(ticket)) throw Error();
    handoff.elements.ticket.value = ticket;
    handoff.submit();
  } catch {
    statusText.textContent = 'Общий вход временно недоступен. Обновите страницу или войдите отдельно.';
  } finally {
    button.disabled = false;
  }
}
login.onsubmit = event => {event.preventDefault(); proceed(true);};
addEventListener('pageshow', event => { if (event.persisted) location.replace('/admin'); });
proceed(false);
</script></body></html>`, {headers:{
    'Content-Type':'text/html; charset=utf-8', 'Cache-Control':'no-store',
    'Referrer-Policy':'strict-origin', 'X-Frame-Options':'DENY', 'X-Content-Type-Options':'nosniff',
    'Content-Security-Policy': `default-src 'none'; connect-src 'self'; script-src 'nonce-${nonce}'; style-src 'nonce-${nonce}'; frame-ancestors 'none'; base-uri 'none'; form-action 'self' ${il}`,
  }});
}
