import {json, readBody, requireThat} from './http.js';
import {telegramKind} from './support.js';
import {diagnostic, purchaseMessage, registrationMessage, reportMessage, stamp} from './telegram_reports.js';
import {enqueueDaily, dailyReport} from './telegram_daily.js';
import {incidentMessage} from './telegram_incident.js';
import {classify, checkRepeatedSpikes, enqueueSpikes, errorCsv, errorDigest, exportHelp, spikeMessage} from './telegram_error_log.js';

const admin = 'https://pdd-install-notifier.sergei-pdd.workers.dev/admin?country=il#';
const topics = ['errors','purchases','subscriptions','reports','content','expenses','reviews','registrations'];
const integer = n => Number.isSafeInteger(n) && n > 1;
export function settings(env) {
  if (env.COUNTRY !== 'il' || !env.IL_TELEGRAM) return null;
  let c;
  try { c = JSON.parse(env.IL_TELEGRAM); } catch { return null; }
  if (!Number.isSafeInteger(c?.chat) || !/^-100\d+$/.test(c.chat) || !integer(c.owner) ||
      !/^\d{6,}:[\w-]{30,}$/.test(c.token) || !/^[a-f0-9]{64}$/.test(c.secret) ||
      !topics.every(k=>integer(c.topics?.[k])) || new Set(topics.map(k=>c.topics[k])).size!==topics.length) return null;
  return c;
}

export const webhookUrl = 'https://pdd-israel-api.sergei-pdd.workers.dev/api/telegram';

export function reviewForumKey(c) {
  return ['il', c.token.split(':')[0], c.chat, c.topics.reviews].join('/');
}

export async function reviewRequest(env, action, update) {
  const c = settings(env);
  requireThat(c && env.IL_REVIEWS_ENABLED === 'true' && env.IL_REVIEWS, 503, 'reviews_disabled');
  // A different bot, chat or topic must never inherit earlier message mappings.
  const hub = env.IL_REVIEWS.get(env.IL_REVIEWS.idFromName(reviewForumKey(c)));
  const response = await hub.fetch('https://reviews/' + action, {
    method: action === 'status' ? 'GET' : 'POST', body: update ? JSON.stringify(update) : undefined,
  });
  requireThat(response.ok, 503, 'reviews_unavailable');
  return json(await response.json());
}

export async function telegramStatus(env, checkWebhook = false) {
  const state = await env.IL_DB.prepare(`SELECT count(*) pending, count(*) FILTER (WHERE attempts>0) deferred
    FROM il_tg_queue WHERE delivered IS NULL`).first();
  const c = settings(env);
  const result = {configured:!!c, registrations:!!c && env.IL_TELEGRAM_REGISTRATIONS==='true', ...state};
  if (c && checkWebhook) {
    try {
      const info = await telegram(c,'getWebhookInfo',{});
      result.webhook = info.url === webhookUrl &&
        (!info.allowed_updates?.length || info.allowed_updates.includes('message'));
      if (env.IL_REVIEWS_ENABLED === 'true') {
        result.reviewCallbacks = result.webhook && (!info.allowed_updates?.length || info.allowed_updates.includes('callback_query'));
      }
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

export async function telegram(c, method, params, file) {
  const payload = ['getWebhookInfo','setWebhook','answerCallbackQuery'].includes(method)
    ? params : {...params,chat_id:c.chat};
  let body, headers;
  if (file) {
    body = new FormData();
    for (const [key,value] of Object.entries(payload))
      body.append(key,typeof value==='object' ? JSON.stringify(value) : String(value));
    if (method==='sendPhoto') body.append('photo',file,(params.parse_mode ? 'pdd-report.' : 'support.')+file.type.split('/')[1]);
    else body.append('document',new Blob([file],{type:'text/csv;charset=utf-8'}),'pdd-israel-errors.csv');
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
    if (method==='editMessageText' && data?.error_code===400 && /message is not modified/i.test(data.description)) return true;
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

function send(c, thread, text, section, html = false) {
  if (thread!==null && !integer(thread)) throw new DeliveryError(400);
  return telegram(c,'sendMessage',{
    ...(thread===null?{}:{message_thread_id:thread}),text,
    ...(html ? {parse_mode:'HTML'} : {}),
    link_preview_options:{is_disabled:true},protect_content:true,
    ...(section?{reply_markup:adminButton(section)}:{})
  });
}

export async function privateForum(c) {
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
  const isNew = !row;
  if (isNew) {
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
      if (close && event.bucket!=='closing/'+event.id) {
        await send(c,thread,'✅ Обращение завершено. Новое сообщение откроет тему снова.');
        await db.prepare('UPDATE il_tg_queue SET bucket=? WHERE id=?').bind('closing/'+event.id,event.id).run();
      }
      await telegram(c,close?'closeForumTopic':'reopenForumTopic',{message_thread_id:thread});
      await db.prepare('UPDATE il_tg_threads SET closed=? WHERE client=? AND topic=?')
        .bind(close?1:0,client,thread).run();
    }
    if (close) return;
  }
  const lang = ['ru','he','en'].includes(language) ? ' · '+language.toUpperCase() : '';
  const heading = isNew ? '💬 Новое обращение в техподдержку' : '💬 Пользователь';
  if (sender==='user' && kind===telegramKind && await privateForum(c)) {
    return relayMessage(db,c,event,thread,heading+lang+' · '+stamp(event.created));
  }
  const text = sender==='user' ? heading+lang+(mime?' · с фото':'')+
    '\nПереписка по кнопке ниже. Напишите ответ прямо в этой теме. Закрыть обращение — /close.'
    : '✅ Ответ поддержки сохранён';
  await send(c,thread,text+'\n'+stamp(event.created),'support/'+thread);
}

// Render charts off the request path. If Telegram rejects the photo itself,
// deliver the same report as text. Never replay after an ambiguous timeout here.
async function sendReport(db, c, created, premium) {
  const {text,photo} = await dailyReport(db,created,premium);
  if (photo && text.length<=1024) {
    try {
      return await telegram(c,'sendPhoto',{
        caption:text,parse_mode:'HTML',protect_content:true,reply_markup:adminButton('analytics'),
      },new Blob([photo],{type:'image/png'}));
    } catch (error) {
      if (error.code!==400) throw error;
    }
  }
  return send(c,null,text,'analytics',true);
}

async function dispatch(db, c, event, env) {
  const {kind,ref,created,repeats} = event;
  const post = (key,body,section) => send(c,c.topics[key],body,section,true);
  switch (kind) {
    case 'support': return supportLog(db,c,event);
    case 'daily': case 'premium': return sendReport(db,c,created,kind==='premium');
    case 'registration': {
      // Check visibility at send time, including every retry, before reading PII.
      if (env.IL_TELEGRAM_REGISTRATIONS!=='true' || !await privateForum(c)) return false;
      const message = await registrationMessage(db,event);
      return message ? post('registrations',message,'users') : false;
    }
    case 'error_digest': {
      const text = await errorDigest(db,created);
      return text ? post('errors',text,'diagnostics') : false;
    }
    case 'spike': return post('errors',spikeMessage(ref),'diagnostics');
    case 'error': {
      const info = diagnostic(ref);
      if (info.level === 'recovered') return false;
      const family = classify(info);
      if (family) {
        await enqueueSpikes(db,Date.now(),family);
        return false;
      }
      if (info.limitRepeats && await db.prepare(`SELECT 1 FROM il_tg_queue
        WHERE kind='error' AND ref=? AND delivered>? LIMIT 1`).bind(ref,Date.now()-3600000).first())
        return false;
      const {n} = await db.prepare(`SELECT count(*) n FROM il_tg_queue
        WHERE kind='error' AND delivered>? AND delivered>0`).bind(Date.now()-600000).first();
      if (n>=20) return false; // Still counted in the digest and available in the export.
      if (info.operation==='iap.products') {
        // Old outbox records have no context. Match the exact group and its
        // first event instead of exposing the entire diagnostics payload.
        const row = await db.prepare(`SELECT json_extract(data,'$.context') details FROM il_events
          WHERE type='diagnostics' AND created=? AND json_array(json_extract(data,'$.category'),
          json_extract(data,'$.operation'),json_extract(data,'$.code'),json_extract(data,'$.provider'),
          json_extract(data,'$.appVersion'),json_extract(data,'$.platform'))=? LIMIT 1`)
          .bind(created,ref).first();
        if (row?.details) info.context = JSON.parse(row.details);
      }
      return post('errors',incidentMessage(info,created,repeats),'diagnostics');
    }
    case 'export':
      if (ref==='help') return post('errors',exportHelp);
      return telegram(c,'sendDocument',{message_thread_id:c.topics.errors,protect_content:true,
        caption:ref.startsWith('day')?'Журнал ошибок за сутки':'Журнал ошибок за последние 90 дней'},
        await errorCsv(db,ref));
    case 'report': {
      const report = await db.prepare('SELECT question,category,language,version FROM il_reports WHERE id=?')
        .bind(ref).first();
      if (!report) return;
      return post('reports',reportMessage(report,created),'reports');
    }
    case 'purchase': case 'renew':
      return post('purchases',purchaseMessage(event),'economy');
    case 'expense': {
      const expense = await db.prepare('SELECT minor,currency FROM il_expenses WHERE id=?').bind(ref).first();
      if (!expense) return false;
      return post('expenses','💳 <b>Расход</b>\n'+(expense.minor/100).toFixed(2)+' '+expense.currency+' · '+stamp(created),'economy');
    }
    case 'referral':
      return post('subscriptions','🎁 <b>Приглашение</b>\nДобавлено дней: по 2\n\n🕓 '+stamp(created),'users');
    case 'grant':
      return post('subscriptions','🎁 <b>Ручная выдача Premium</b>\n\n• <b>Режим:</b> Продление: +'+Number(ref)+' дн.\n\n🕓 '+stamp(created),'users');
    case 'promo':
      return post('subscriptions','<b>🎟 Активирован промокод</b>\nДобавлено дней: '+Number(ref)+'\n\n🕓 '+stamp(created),'users');
    case 'notice': return post('content','🔔 <b>Опубликовано уведомление в приложении</b>\n\n🕓 '+stamp(created),'notifications');
    case 'push': return post('content','🔔 <b>Запущена отправка push</b>\n\n🕓 '+stamp(created),'notifications');
    case 'content':
      return post('content','📝 <b>Публикация</b> · '+({draft:'черновик',approved:'согласована',archive:'в архиве'}[ref])+'\n\n🕓 '+stamp(created),'publications');
    case 'ready':
      return send(c,null,'🇮🇱 Логи ПДД Израиль подключены\n'+stamp(created)+
        '\nСводки в 22:00 по Иерусалиму. Обращения поддержки открываются в отдельных темах.','analytics');
    default: throw new DeliveryError(400);
  }
}

export async function drain(env, dailyAt, checkSpikes = false) {
  const c = settings(env);
  if (!c) return;
  const db = env.IL_DB;
  if (dailyAt) await enqueueDaily(db,dailyAt);
  const now = Date.now();
  if (checkSpikes) {
    try { await checkRepeatedSpikes(db,now); }
    catch { console.warn('IL Telegram spike check unavailable'); }
  }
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
        const sent = await dispatch(db,c,event,env);
        await db.prepare(`UPDATE il_tg_queue SET delivered=?,
          ref=CASE WHEN kind='registration' THEN NULL ELSE ref END WHERE id=?`)
          .bind(sent===false ? 0 : Date.now(),event.id).run();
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
  const update = await readBody(request,128000);
  const {message:m, callback_query:callback} = update;
  const ok = () => json({ok:true});
  const target = callback?.message || m;
  if (target?.chat?.id===c.chat && target.chat.type==='supergroup' &&
      target.message_thread_id===c.topics.reviews) {
    if (env.IL_REVIEWS_ENABLED === 'true' && (callback?.data?.startsWith('rv:') ||
        m?.reply_to_message || /^\/reviews(?:@\w+)?(?:\s|$)/.test(m?.text || ''))) {
      await reviewRequest(env,'update',update);
    }
    return ok();
  }
  if (m?.chat?.id!==c.chat || m.chat.type!=='supergroup' || m.from?.id!==c.owner || m.from.is_bot ||
      m.sender_chat || m.forward_origin || m.via_bot || m.is_automatic_forward ||
      !integer(m.message_id) || !integer(m.message_thread_id) ||
      typeof m.text!=='string') return ok();
  const db = env.IL_DB, thread = m.message_thread_id;
  const command = m.text.trim().replace(/^(\/\w+)@PddDriveIsraelLogsBot\b/i,'$1');
  const key = 'tg/'+m.message_id;
  const download = /^\/export(?:_((?:all|day)(?:_full)?))?$/i.exec(command);
  if (thread===c.topics.errors && download) {
    await db.prepare("INSERT OR IGNORE INTO il_tg_queue(kind,ref,created,bucket) VALUES('export',?,?,?)")
      .bind(download[1]?.toLowerCase() || 'help',Date.now(),key).run();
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
