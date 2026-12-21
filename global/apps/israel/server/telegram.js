import {json, readBody, requireThat} from './http.js';
import {telegramKind} from './support.js';
import {diagnostic, enqueueDaily, errorExport, stamp, summary, version} from './telegram_reports.js';

const admin = 'https://pdd-install-notifier.sergei-pdd.workers.dev/admin?country=il#';
const topics = ['errors','purchases','subscriptions','reports','content','expenses','reviews','registrations'];
const integer = n => Number.isSafeInteger(n) && n > 1;
function settings(env) {
  if (env.COUNTRY !== 'il' || !env.IL_TELEGRAM) return null;
  let c;
  try { c = JSON.parse(env.IL_TELEGRAM); } catch { return null; }
  if (!Number.isSafeInteger(c?.chat) || !/^-100\d+$/.test(c.chat) || !integer(c.owner) ||
      !/^\d{6,}:[\w-]{30,}$/.test(c.token) || !/^[a-f0-9]{64}$/.test(c.secret) ||
      !topics.every(k=>integer(c.topics?.[k])) || new Set(topics.map(k=>c.topics[k])).size!==topics.length) return null;
  return c;
}

export async function telegramStatus(env, checkWebhook = false) {
  const state = await env.IL_DB.prepare(`SELECT count(*) pending, count(*) FILTER (WHERE attempts>0) deferred
    FROM il_tg_queue WHERE delivered IS NULL`).first();
  const c = settings(env);
  const result = {configured:!!c, ...state};
  if (c && checkWebhook) {
    try {
      const info = await telegram(c,'getWebhookInfo',{});
      result.webhook = info.url === 'https://pdd-israel-api.sergei-pdd.workers.dev/api/telegram' &&
        (!info.allowed_updates?.length || info.allowed_updates.includes('message'));
      result.waiting = info.pending_update_count;
      result.lastErrorAt = info.last_error_date || null;
      const bot = await telegram(c,'getChatMember',{user_id:Number(c.token.split(':')[0])});
      result.topicAdmin = bot.status === 'administrator' && bot.can_manage_topics === true;
      const owner = await telegram(c,'getChatMember',{user_id:c.owner});
      result.ownerPresent = ['creator','administrator','member'].includes(owner.status);
      result.privateForum = await privateForum(c);
    } catch { result.checkFailed = true; }
  }
  return result;
}

class DeliveryError extends Error {
  constructor(code, retry) {
    super('telegram_delivery');
    this.code = code;
    this.retry = retry;
  }
}

async function telegram(c, method, params, file) {
  const payload = method==='getWebhookInfo' ? params : {...params,chat_id:c.chat};
  let body, headers;
  if (file) {
    body = new FormData();
    for (const [key,value] of Object.entries(payload))
      body.append(key,typeof value==='object' ? JSON.stringify(value) : String(value));
    if (method==='sendPhoto') body.append('photo',file,'support.'+file.type.split('/')[1]);
    else body.append('document',new Blob([file],{type:'text/tab-separated-values'}),'israel-errors.tsv');
  } else {
    body = JSON.stringify(payload);
    headers = {'content-type':'application/json'};
  }
  // Never include fetch exceptions, provider descriptions or URLs in logs.
  let response, data;
  try {
    // workerd only accepts manual or follow. Never forward a bot request on redirects.
    response = await fetch('https://api.telegram.org/bot'+c.token+'/'+method,{
      method:'POST',headers,body,redirect:'manual',signal:AbortSignal.timeout(8000)
    });
    data = await response.json();
  } catch { throw new DeliveryError(response?.status || 0); }
  if (!response.ok || !data?.ok) {
    if (['reopenForumTopic','closeForumTopic'].includes(method) &&
        data?.error_code===400 && /TOPIC_NOT_MODIFIED/.test(data.description)) return true;
    throw new DeliveryError(response.status,Number(data?.parameters?.retry_after));
  }
  return data.result;
}

function adminButton(section) {
  const url = section === 'diagnostics'
    ? 'https://pdd-israel-api.sergei-pdd.workers.dev/admin?section=diagnostics#diagnostics'
    : admin+section;
  return {inline_keyboard:[[{text:'Открыть в админке ↗',url}]]};
}

function send(c, thread, text, section) {
  if (thread!==null && !integer(thread)) throw new DeliveryError(400);
  return telegram(c,'sendMessage',{
    ...(thread===null?{}:{message_thread_id:thread}),text,
    link_preview_options:{is_disabled:true},protect_content:true,
    ...(section?{reply_markup:adminButton(section)}:{})
  });
}

async function privateForum(c) {
  const chat = await telegram(c,'getChat',{});
  return chat?.id===c.chat && chat.type==='supergroup' && chat.is_forum===true &&
    !chat.username && !chat.active_usernames?.length;
}

// Only fetch the authorised message, never history, names or account details.
// Telegram's caption and text limits differ. Keep text plain, avoid previews
// and split on Unicode code points so an emoji cannot be cut in half.
async function relayMessage(db,c,event,thread,heading) {
  const message = await db.prepare(`SELECT text,mime FROM il_messages
    WHERE id=? AND sender='user' AND kind=?`).bind(event.ref,telegramKind).first();
  if (!message) return;
  const section = 'support/'+thread;
  const full = heading+(message.text?'\n\n'+message.text:'');
  const caption = full.length<=1024 ? full : heading;
  // Support rows have no aggregation key. Save only a cursor in that unique
  // field so retry_after on a later part doesn't resend an accepted photo.
  const prefix='support/'+event.id+'/';
  const [mode='text',count='0'] = event.bucket?.startsWith(prefix)
    ? event.bucket.slice(prefix.length).split('/') : [];
  let photo=mode;
  async function checkpoint(n) {
    await db.prepare('UPDATE il_tg_queue SET bucket=? WHERE id=?')
      .bind(prefix+photo+'/'+n,event.id).run();
    await new Promise(resolve=>setTimeout(resolve,1050));
  }
  if (message.mime && photo==='text') {
    const {results} = await db.prepare('SELECT bytes FROM il_images WHERE message=? ORDER BY part')
      .bind(event.ref).all();
    if (!results.length) return;
    const file = new Blob(results.map(r=>new Uint8Array(r.bytes)),{type:message.mime});
    try {
      await telegram(c,'sendPhoto',{message_thread_id:thread,protect_content:true,
        caption,reply_markup:adminButton(section)},file);
      if (caption===full) return;
      photo='sent';
    } catch (error) {
      if (error.code!==400) throw error;
      // Unsupported dimensions or image format. Keep the original in the panel.
      photo='failed';
    }
    if (photo==='sent') await checkpoint(0);
  }
  const body = photo==='sent' ? message.text :
    photo==='failed' ? heading+' · фото в админке\n\n'+message.text : full;
  const parts=[];
  let part='';
  for (const char of body) {
    if (part.length+char.length>4096) { parts.push(part); part=''; }
    part+=char;
  }
  parts.push(part);
  for (let i=Number(count);i<parts.length;i++) {
    if (!parts[i].trim()) continue;
    await send(c,thread,parts[i],section);
    if (i+1<parts.length) await checkpoint(i+1);
  }
}

async function supportLog(db, c, event) {
  const message = await db.prepare('SELECT client,sender,language,mime,kind FROM il_messages WHERE id=?')
    .bind(event.ref).first();
  if (!message) return; // Already deleted by the account owner.
  const {client,sender,kind,mime,language} = message;
  const close = kind==='closed';
  let row = await db.prepare('SELECT * FROM il_tg_threads WHERE client=? AND chat=?').bind(client,c.chat).first();
  if (!row) {
    const result = await telegram(c,'createForumTopic',{name:'💬 Поддержка #'+event.id,icon_color:0x6FB9F0});
    const topic = result?.message_thread_id;
    if (!integer(topic) || Object.values(c.topics).includes(topic)) throw new DeliveryError(400);
    row = await db.prepare(`INSERT INTO il_tg_threads(client,topic,chat)
      SELECT ?,?,? WHERE EXISTS (SELECT 1 FROM il_messages WHERE id=?)
      ON CONFLICT(client) DO UPDATE SET topic=excluded.topic, chat=excluded.chat, closed=0 RETURNING *`)
      .bind(client,topic,c.chat,event.ref).first();
    if (!row) return;
  }
  const thread = row.topic;
  if (!integer(thread) || Object.values(c.topics).includes(thread)) throw new DeliveryError(400);
  if (close || row.closed) {
    if (Boolean(row.closed)!==close) {
      await telegram(c,close?'closeForumTopic':'reopenForumTopic',{message_thread_id:thread});
      await db.prepare('UPDATE il_tg_threads SET closed=? WHERE client=? AND topic=?')
        .bind(close?1:0,client,thread).run();
    }
    if (close) return;
  }
  const lang = ['ru','he','en'].includes(language) ? ' · '+language.toUpperCase() : '';
  if (sender==='user' && kind===telegramKind && await privateForum(c)) {
    return relayMessage(db,c,event,thread,'💬 Пользователь'+lang+' · '+stamp(event.created));
  }
  const text = sender==='user' ? '💬 Новое сообщение'+lang+(mime?' · с фото':'')+
    '\nПереписка по кнопке ниже. Напишите ответ прямо в этой теме. Закрыть обращение — /close.'
    : '✅ Ответ поддержки сохранён';
  await send(c,thread,text+'\n'+stamp(event.created),'support/'+thread);
}

async function dispatch(db, c, event) {
  const {kind,ref,created,repeats} = event;
  const post = (key,body,section) => send(c,c.topics[key],body+'\n'+stamp(created),section);
  switch (kind) {
    case 'support': return supportLog(db,c,event);
    case 'daily': case 'premium':
      return send(c,kind==='daily'?null:c.topics.purchases,await summary(db,created,kind==='premium'),'analytics');
    case 'error': {
      const info = diagnostic(ref);
      if (info.level === 'recovered') return false;
      if (info.limitRepeats && await db.prepare(`SELECT 1 FROM il_tg_queue
        WHERE kind='error' AND ref=? AND delivered>? LIMIT 1`).bind(ref,Date.now()-3600000).first())
        return false;
      const {n} = await db.prepare(`SELECT count(*) n FROM il_tg_queue
        WHERE kind='error' AND delivered>? AND delivered>0`).bind(Date.now()-600000).first();
      if (n>=20) return false; // Still counted in the digest and available in the export.
      const icon = info.level === 'warning' ? '🟡 ' : '🔴 ';
      return post('errors',icon+info.text+(repeats>1?' × '+repeats:''),'diagnostics');
    }
    case 'export':
      return telegram(c,'sendDocument',{message_thread_id:c.topics.errors,protect_content:true},
        await errorExport(db,ref==='all'));
    case 'report': {
      const report = await db.prepare('SELECT question,category,language,version FROM il_reports WHERE id=?')
        .bind(ref).first();
      if (!report) return;
      const number = /^[A-Za-z_-]{0,6}\d{1,6}$/.test(report.question)?' №'+report.question:'';
      return post('reports',['🚩 Жалоба на вопрос'+number,report.category,
        ['he','en','ru'].includes(report.language)?report.language.toUpperCase():'',version(report.version)]
        .filter(Boolean).join(' · '),'reports');
    }
    case 'purchase': case 'renew': {
      const [store,product] = ref.split('/');
      const label = store==='appstore'?'App Store':'Google Play';
      const term = product.endsWith('.6months')?'6 месяцев':product.endsWith('.month')?'месяц':'другой тариф';
      return post('purchases',(kind==='renew'?'✅ Продление':'⭐ Покупка')+' Premium · '+label+' · '+term,'economy');
    }
    case 'expense': {
      const expense = await db.prepare('SELECT minor,currency FROM il_expenses WHERE id=?').bind(ref).first();
      if (expense) return post('expenses','💳 Расход · '+(expense.minor/100).toFixed(2)+' '+expense.currency,'economy');
      return;
    }
    case 'referral': return post('subscriptions','🎁 Приглашение · по 2 дня Premium','users');
    case 'grant': case 'promo':
      return post('subscriptions','🎁 '+(kind==='grant'?'Ручная выдача':'Промокод')+' · дней Premium — '+Number(ref),'users');
    case 'notice': return post('content','🔔 Опубликовано уведомление в приложении','notifications');
    case 'push': return post('content','🔔 Запущена отправка push','notifications');
    case 'content':
      return post('content','📝 Публикация · '+({draft:'черновик',approved:'согласована',archive:'в архиве'}[ref]),'publications');
    case 'ready':
      return send(c,null,'🇮🇱 Логи ПДД Израиль подключены\n'+stamp(created)+
        '\nСводки в 22:00 по Иерусалиму. Обращения поддержки открываются в отдельных темах.','analytics');
    default: throw new DeliveryError(400);
  }
}

export async function drain(env, dailyAt) {
  const c = settings(env);
  if (!c) return;
  const db = env.IL_DB;
  if (dailyAt) await enqueueDaily(db,dailyAt);
  const now = Date.now();
  const ready = await db.prepare(`SELECT 1 FROM il_tg_queue WHERE delivered IS NULL AND due<=? LIMIT 1`).bind(now).first();
  if (!ready) return;
  const lease = crypto.randomUUID();
  const claimed = await db.prepare('UPDATE il_tg_lock SET lease=?,until_ms=? WHERE id=1 AND until_ms<=? RETURNING id')
    .bind(lease,now+60000,now).first();
  if (!claimed) return;
  let pause = 0;
  try {
    const {results} = await db.prepare(`SELECT * FROM il_tg_queue WHERE delivered IS NULL AND due<=?
      ORDER BY id LIMIT 10`).bind(now).all();
    for (const event of results) {
      if (Date.now()-now>15000) break;
      try {
        const sent = await dispatch(db,c,event);
        await db.prepare('UPDATE il_tg_queue SET delivered=? WHERE id=?').bind(sent===false ? 0 : Date.now(),event.id).run();
      } catch (error) {
        const delay = Math.max(error.retry||0,Math.min(3600,30*2**Math.min(7,event.attempts)));
        console.warn('IL Telegram delivery deferred',event.kind,error.code|0);
        await db.prepare('UPDATE il_tg_queue SET attempts=attempts+1,due=? WHERE id=?')
          .bind(Date.now()+delay*1000,event.id).run();
        if (error.code===429) { pause = 1000*(error.retry||60); break; }
        if (event.kind==='support') break;
      }
      if (results.length>1) await new Promise(resolve=>setTimeout(resolve,1050));
    }
  } finally {
    await db.prepare('UPDATE il_tg_lock SET until_ms=?,lease=NULL WHERE lease=?').bind(Date.now()+pause,lease).run();
  }
}

export function wake(env, ctx, failure) {
  if (!ctx?.waitUntil || !settings(env)) return;
  ctx.waitUntil((async()=>{
    if (failure) {
      const db = env.IL_DB, now = Date.now();
      const ref = JSON.stringify(['server',failure,'unavailable']);
      await db.prepare(`INSERT INTO il_tg_queue(kind,ref,created,bucket) VALUES('error',?,?,?)
        ON CONFLICT(bucket) DO UPDATE SET repeats=repeats+1`).bind(ref,now,'server/'+failure+'/'+Math.floor(now/600000)).run();
    }
    await drain(env);
  })().catch(()=>console.warn('IL Telegram queue unavailable')));
}

export async function webhook(request, env) {
  const c = settings(env);
  requireThat(c && request.headers.get('x-telegram-bot-api-secret-token')===c.secret,403,'forbidden');
  const {message:m} = await readBody(request,128000);
  const ok = () => json({ok:true});
  if (m?.chat?.id!==c.chat || m.chat.type!=='supergroup' || m.from?.id!==c.owner || m.from.is_bot ||
      m.sender_chat || m.forward_origin || m.via_bot || m.is_automatic_forward ||
      !integer(m.message_id) || !integer(m.message_thread_id) ||
      typeof m.text!=='string') return ok();
  const db = env.IL_DB, thread = m.message_thread_id;
  const command = m.text.trim().replace(/^(\/\w+)@PddDriveIsraelLogsBot\b/i,'$1');
  const key = 'tg/'+m.message_id;
  if (thread===c.topics.errors && /^\/export(?:_all|_day)?$/.test(command)) {
    await db.prepare("INSERT OR IGNORE INTO il_tg_queue(kind,ref,created,bucket) VALUES('export',?,?,?)")
      .bind(command==='/export_all'?'all':'day',Date.now(),key).run();
    return ok();
  }
  // Only the configured owner in an active, mapped support topic can reply.
  // Keep /reply for old pinned instructions. Never forward other bot commands.
  if (Object.values(c.topics).includes(thread)) return ok();
  const close = /^\/close$/i.test(command);
  const reply = /^\/reply\s+(\S[\s\S]*)$/i.exec(command);
  if (!command || (!close && !reply && command.startsWith('/'))) return ok();
  const value = close ? '' : reply?.[1] ?? command;
  if ([...value].length>4096) return ok();
  await db.prepare(`INSERT OR IGNORE INTO il_messages(id,client,text,ts,sender,kind)
    SELECT ?,client,?,?,'support',? FROM il_tg_threads WHERE chat=? AND topic=? AND closed=0
      AND (SELECT coalesce(kind,'') FROM il_messages WHERE client=il_tg_threads.client
        ORDER BY ts DESC,rowid DESC LIMIT 1) != 'closed'`)
    .bind(key,value,Date.now(),close?'closed':null,c.chat,thread).run();
  return ok();
}
