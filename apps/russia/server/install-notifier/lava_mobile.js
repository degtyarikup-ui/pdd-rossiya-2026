import { tokenHash } from './user_auth.js';
import { abuseBudget } from './request_security.js';
import { lavaAction } from './lava.js';

const denied = () => Response.json({ error: 'forbidden' }, { status: 403 });
const RETURN = 'https://api.pdd-drive.app/api/lava/return/';

// The build gate limits rollout. The existing app session, app key and the
// serialized account owner check still authorize every operation.
export async function mobileCheckout(request, env, user, data) {
  const build = request.headers.get('x-pdd-checkout');
  if (!user?.id || user.id !== data.userId || user.id !== env.__ACCOUNT_ID ||
      !['android', 'ios'].includes(data.platform) || !build || build.length !== 64 ||
      !env.LAVA_MOBILE_DIGEST || await tokenHash(build) !== env.LAVA_MOBILE_DIGEST) return denied();
  const create = data.action === 'create';
  if (create && (typeof data.attempt !== 'string' || !/^[a-f0-9]{64}$/.test(data.attempt))) {
    return Response.json({ error: 'invalid_attempt' }, { status: 400 });
  }
  const action = create ? 'create' : 'status';
  await abuseBudget(request, env, 'lava-' + action, {
    identity: user.id, limit: create ? 8 : 60, globalLimit: 12000, windowMs: 300000,
  });
  return lavaAction(env, user, action, data, RETURN + data.platform);
}

// Never infer payment from a redirect, even a successful one. No credentials,
// account identifiers, provider parameters or links supplied by the caller.
export function mobileReturn(android) {
  const nonce = crypto.randomUUID();
  return new Response(`<!doctype html><html lang="ru"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>ПДД Россия</title><style>
:root{color-scheme:light dark}body{margin:0;min-height:100svh;display:grid;place-items:center;font:16px/1.45 system-ui;text-align:center}
main{padding:24px}h1{font-size:24px}a{display:block;padding:15px 22px;background:#0064f5;color:white;font-weight:600;border-radius:16px;text-decoration:none}
</style><main><h1>ПДД Россия</h1>
${android ? `<a href="pdd-ru-pay://return">Вернуться в приложение</a>
<script nonce="${nonce}">location.replace('pdd-ru-pay://return')</script>` :
  '<p>Закройте это окно, чтобы вернуться в приложение.</p>'}</main></html>`, {
    headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store',
      'X-Robots-Tag': 'noindex', 'Content-Security-Policy': `default-src 'none'; style-src 'unsafe-inline'; script-src 'nonce-${nonce}'; frame-ancestors 'none'; base-uri 'none'` },
  });
}
