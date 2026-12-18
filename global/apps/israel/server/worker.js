import { ApiError, json, readBody, requireThat } from './http.js';
import { login } from './auth.js';
import { accountRequest } from './accounts.js';
import { receive, events } from './events.js';
import { support } from './support.js';

async function handle(request, env) {
  const db = env.IL_DB;
  requireThat(env.COUNTRY === 'il' && db,503,'wrong_environment');
  const {pathname:path, searchParams:query} = new URL(request.url);
  const route = request.method + ' ' + path;
  const ip = 'israel:' + (request.headers.get('cf-connecting-ip') || 'local');
  requireThat((await env.IL_LIMIT.limit({key:ip})).success,429,'rate_limited');
  if (route === 'GET /health') {
    await db.prepare('SELECT 1 FROM il_installs LIMIT 1').first();
    return json({ok:true,app:'il',api:1});
  }
  requireThat(!query.has('app') || query.get('app') === 'il',403,'wrong_country');
  if (route === 'GET /api/app-update') {
    const row = await db.prepare('SELECT payload FROM il_releases WHERE platform=?').bind(query.get('platform')).first();
    return json({ok:true,release:row ? {...JSON.parse(row.payload),app:'il',packageId:'online.pdddrive.israel'} : null});
  }
  if (route === 'GET /api/lava/available' || route === 'GET /api/pay/status') return json({ok:true,available:false,enabled:false});
  if (route === 'GET /api/notifications') {
    const now = Date.now();
    const rows = await db.prepare(
      "SELECT * FROM il_broadcasts WHERE language IN (?, '*') AND start_ms<=? AND end_ms>? ORDER BY start_ms DESC LIMIT 50"
    ).bind(query.get('language') || 'ru',now,now).all();
    const messages = rows.results.map(r => ({...JSON.parse(r.payload),id:r.id,createdAt:r.start_ms,expiresAt:r.end_ms}));
    return json({ok:true,config:{popupEnabled:true,pushEnabled:false,streakEnabled:true},messages});
  }
  // Public app marker prevents a misrouted client. It grants no read access.
  requireThat(request.headers.get('x-pdd-app') === 'online.pdddrive.israel',403,'wrong_app');
  if (['POST /','POST /api/support/send','POST /api/auth/session','POST /api/user/promo/claim'].includes(route)) {
    requireThat((await env.IL_SEND_LIMIT.limit({key:ip+path})).success,429,'rate_limited');
  }
  let body = {};
  if (request.method === 'POST' && route !== 'POST /api/auth/logout') {
    const max = path === '/api/support/send' ? 14100000 : path === '/api/user/progress/sync' ? 8100000 : 32768;
    body = await readBody(request,max);
    requireThat(body.country == null || body.country === 'il',403,'wrong_country');
  }
  if (route === 'POST /') return receive(db,body);
  if (['POST /api/usage','POST /api/diagnostics','POST /api/notifications/events'].includes(route)) return events(db,route,body);
  if (path.startsWith('/api/support/')) return support(request,db,route,body,query);
  if (route === 'POST /api/auth/session') return login(env,body);
  if (path.startsWith('/api/user/') || route === 'POST /api/auth/logout') return accountRequest(request,db,route,body,query);
  throw new ApiError(404,'not_found');
}

export default {
  async fetch(request, env) {
    try { return await handle(request,env); }
    catch (error) {
      if (error instanceof ApiError) return json({ok:false,error:error.message},error.status);
      console.error('Israel API request failed',error.name);
      return json({ok:false,error:'unavailable'},503);
    }
  },
  async scheduled(_,env) {
    requireThat(env.COUNTRY === 'il');
    const now = Date.now();
    const db = env.IL_DB;
    await db.batch([
      db.prepare('DELETE FROM il_sessions WHERE expires<=?').bind(now),
      db.prepare('DELETE FROM il_events WHERE created<?').bind(now-90*86400000),
    ]);
  }
};
