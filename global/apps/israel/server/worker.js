import { avatarResponse } from './profile.js';
import { acceptSwitch } from './admin_switch.js';
import { refreshReceipts } from './billing.js';
import { publicPage } from "./public_pages.js";
import {admin} from './admin.js';
import {ai} from './services.js';
import {defaults,setting} from './config.js';
import { ApiError, json, readBody, requireThat } from './http.js';
import { login } from './auth.js';
import { accountRequest } from './accounts.js';
import { receive, events } from './events.js';
import { drain, wake, webhook, reviewRequest } from './telegram.js';
import { support } from './support.js';

async function handle(request, env) {
  const db = env.IL_DB;
  requireThat(env.COUNTRY === 'il' && db,503,'wrong_environment');
  const {pathname:path, searchParams:query} = new URL(request.url);
  if (request.method === "GET" || request.method === "HEAD") {
    const page = publicPage(path,query.get("lang"));
    if (page) return request.method === "HEAD" ? new Response(null,{headers:page.headers}) : page;
  }
  const route = request.method + ' ' + path;
  const ip = 'israel:' + (request.headers.get('cf-connecting-ip') || 'local');
  requireThat((await env.IL_LIMIT.limit({key:ip})).success,429,'rate_limited');
  if (route==='POST /api/telegram') return webhook(request,env);
  if (route==='POST /admin/from-ru') return acceptSwitch(request,env);
  if (path === '/admin' && request.method === 'GET') {
    const section = query.get('section');
    // Diagnostics has no view in the shared shell. Serve the existing IL login
    // and client here. All data still goes through authenticated admin routes.
    if (section === 'diagnostics') return admin(request,env,new URL(request.url));
    // Legacy Telegram buttons use /admin#support/<topic>. The fragment never
    // reaches this server. Leave it off Location so the browser carries it over.
    return Response.redirect(
      'https://pdd-install-notifier.sergei-pdd.workers.dev/admin?country=il' +
        (/^[a-z]+$/.test(section || '') ? '#' + section : ''), 302);
  }
  if(path.startsWith('/api/admin/'))return admin(request,env,new URL(request.url));
  if(request.method==='GET' && /^\/r\/[a-f0-9-]{36}$/.test(path)){
    const result=await db.prepare("UPDATE il_work SET visits=visits+1 WHERE section='links' AND state='active' AND id=? RETURNING detail").bind(path.slice(3)).first();
    requireThat(result,404);
    return Response.redirect(result.detail,302);
  }
  if (route === 'GET /health') {
    await db.prepare('SELECT 1 FROM il_installs LIMIT 1').first();
    return json({ok:true,app:'il',api:1});
  }
  requireThat(!query.has('app') || query.get('app') === 'il',403,'wrong_country');
  if (request.method==='GET' && path.startsWith('/api/avatars/')) return avatarResponse(db,path);
  if (route === 'GET /api/app-update') {
    const row = await db.prepare('SELECT payload FROM il_releases WHERE platform=?').bind(query.get('platform')).first();
    return json({ok:true,release:row ? {...JSON.parse(row.payload),app:'il',packageId:'online.pdddrive.israel'} : null});
  }
  if (route === 'GET /api/lava/available' || route === 'GET /api/pay/status') return json({ok:true,available:false,enabled:false});
  if(route==='GET /api/paywall-buttons')return json(await setting(db,'paywall'));
  if(route==='GET /api/pay/catalog')return json({version:1,nativeOnly:true,...defaults.offers});
  if (route === 'GET /api/notifications') {
    const now = Date.now();
    const rows = await db.prepare(
      "SELECT * FROM il_broadcasts WHERE language IN (?, '*') AND start_ms<=? AND end_ms>? ORDER BY start_ms DESC LIMIT 50"
    ).bind(query.get('language') || 'ru',now,now).all();
    const messages = rows.results.map(r => ({...JSON.parse(r.payload),id:r.id,createdAt:r.start_ms,expiresAt:r.end_ms}));
    return json({ok:true,config:await setting(db,'notices'),messages});
  }
  // Public app marker prevents a misrouted client. It grants no read access.
  requireThat(request.headers.get('x-pdd-app') === 'online.pdddrive.israel',403,'wrong_app');
  if (['POST /','POST /api/support/send','POST /api/auth/session','POST /api/user/profile','POST /api/user/promo/claim'].includes(route)) {
    requireThat((await env.IL_SEND_LIMIT.limit({key:ip+path})).success,429,'rate_limited');
  }
  let body = {};
  if (request.method === 'POST' && route !== 'POST /api/auth/logout') {
    const max = path === '/api/support/send' ? 14100000 : path === '/api/user/progress/sync' ? 8100000 : path === '/api/user/profile' ? 180000 : path === '/api/ai/chat' ? 65536 : 32768;
    body = await readBody(request,max);
    requireThat(body.country == null || body.country === 'il',403,'wrong_country');
  }
  if (route==='POST /api/ai/chat'||route==='GET /api/ai/status')return ai(request,env,body,query);
  if (route === 'POST /') return receive(db,body);
  if (['POST /api/usage','POST /api/diagnostics','POST /api/notifications/events'].includes(route)) return events(db,route,body);
  if (path.startsWith('/api/support/')) return support(request,db,route,body,query);
  if (route === 'POST /api/auth/session') return login(env,body);
  if (path.startsWith('/api/user/') || route === 'POST /api/auth/logout') return accountRequest(request,env,route,body,query);
  throw new ApiError(404,'not_found');
}

export default {
  async fetch(request, env, ctx) {
    const path = new URL(request.url).pathname;
    const internal = path.startsWith('/api/admin/') || path==='/api/telegram';
    const app = request.headers.get('x-pdd-app')==='online.pdddrive.israel';
    try {
      const response = await handle(request,env);
      if (request.method==='POST' && response.ok && (internal ||
          ['/', '/api/auth/session','/api/diagnostics','/api/support/send','/api/user/purchase','/api/user/promo/claim'].includes(path))) {
        wake(env,ctx);
      }
      return response;
    } catch (error) {
      if ((app || internal) && (!(error instanceof ApiError) || error.status>=500)) {
        const area = path.startsWith('/api/auth/')?'auth':path.startsWith('/api/ai/')?'ai':
          path==='/api/user/purchase'?'purchase':path.startsWith('/api/support/')?'support':internal?'internal':'api';
        wake(env,ctx,area);
      }
      if (error instanceof ApiError) return json({ok:false,error:error.message},error.status);
      console.error('Israel API request failed',error.name);
      return json({ok:false,error:'unavailable'},503);
    }
  },
  async scheduled(controller,env,ctx) {
    requireThat(env.COUNTRY === 'il');
    const now = Date.now();
    const db = env.IL_DB;
    if (controller?.cron==='* * * * *') {
      const tick = controller.scheduledTime || now;
      const date = new Date(tick);
      const reportTime = date.getUTCMinutes()===0 && [19,20].includes(date.getUTCHours());
      if (date.getUTCMinutes()%5===0) {
        if (env.IL_REVIEWS_ENABLED === 'true') {
          const polling = reviewRequest(env,'poll').catch(() => console.warn('IL review poll unavailable'));
          if (ctx?.waitUntil) ctx.waitUntil(polling);
          else await polling;
        }
        await refreshReceipts(env,tick);
      }
      return drain(env,reportTime ? tick : null,date.getUTCMinutes()%5===0);
    }
    await db.batch([
      db.prepare("DELETE FROM il_tg_queue WHERE created<?").bind(now-90*86400000),
      db.prepare('DELETE FROM il_admin_switch WHERE session_key IS NULL AND issued<=?').bind(now-60000),
      db.prepare('DELETE FROM il_admin_revoked WHERE until_ms<=?').bind(now),
      db.prepare('DELETE FROM il_admin_sessions WHERE created<=? OR seen<=?').bind(now-7*86400000,now-12*3600000),
      db.prepare("DELETE FROM il_ai WHERE day<date('now','-90 days')"),
      db.prepare('DELETE FROM il_sessions WHERE expires<=?').bind(now),
      db.prepare('DELETE FROM il_events WHERE created<?').bind(now-90*86400000),
    ]);
  }
};
