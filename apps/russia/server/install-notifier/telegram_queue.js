import { handleStoreReviewUpdate } from './store_reviews.js';
import { diagnosticNotificationPolicy } from './diagnostic_context.js';
import { diagnosticSignal, trackSignal, buildSpikeMessage, buildSignalDigest, SIGNAL_REASONS } from './diagnostic_signal.js';
import { incidentGuide } from './incident_copy.js';
import { processTelegramMessageUpdate } from './support_chat.js';
import { isReportPhotoUrl } from './report_questions.js';
import { buildIncidentBatchMessage, incidentBatchIdentity, INCIDENT_BATCH_WINDOW_MS, INCIDENT_BATCH_MAX } from './incident_batch.js';
import { setupTelegramTopics, TELEGRAM_TOPICS } from './telegram_topics.js';
import { EXPORT_COMMAND_MAX_AGE_MS, buildErrorCsv, compactErrorLog, errorLevelLabel, errorLogKey, errorLogRecord, errorLogTime, exportStart, mskStamp, parseExportCommand, ERROR_LOG_PREFIX } from './telegram_export.js';

export const requiresTelegramTopic = topic => topic === 'subscriptions' || topic === 'expenses';

// Delivery to a missing topic must never spill financial or operational
// notices into the general chat, even on Telegram's thread-not-found response.
export const requiresOpsThread = key => typeof key === 'string' &&
  (key.startsWith('lava_alert:') || key.startsWith('platega_alert:') || key.startsWith('pdd-vps-') || key.startsWith('lava_paid:'));

export function telegramChatId(env) {
  const id = env?.CHAT_ID ? String(env.CHAT_ID) : '';
  if (id === '-5556420560') return '-1004472386966';
  return id;
}

export function resolveTopicThreadId(env, topic) {
  if (!topic) return null;
  const key = 'TELEGRAM_TOPIC_' + String(topic).toUpperCase();
  const altKey = 'TG_TOPIC_' + String(topic).toUpperCase();
  const val = env?.[key] ?? env?.[altKey];
  if (val !== undefined && val !== null && val !== '') {
    const num = Number(val);
    if (Number.isInteger(num) && num > 0) return num;
  }
  return null;
}

export async function getTopicThreadId(env, topic, fallback = null) {
  if (!topic) return fallback;
  const fromEnv = resolveTopicThreadId(env, topic);
  if (fromEnv) return fromEnv;
  if (env?.INSTALLS) {
    try {
      const raw = await env.INSTALLS.get('telegram_topics');
      if (raw) {
        const map = typeof raw === 'string' ? JSON.parse(raw) : raw;
        const val = map?.[topic];
        const num = Number(val);
        if (Number.isInteger(num) && num > 0) return num;
      }
    } catch (_) {}
  }
  return fallback;
}

// Резервный опрос без webhook. Тот же экземпляр очереди, что и у алертов:
// журнал и отправка идут через одну сериализованную очередь.
export async function pollErrorCommands(env) {
  if (!env?.TELEGRAM || !env.BOT_TOKEN || !env.CHAT_ID) return null;
  const stub = env.TELEGRAM.get(env.TELEGRAM.idFromName(String(env.CHAT_ID)));
  const response = await stub.fetch('https://telegram/poll-commands', { method: 'POST' });
  return response.ok ? response.json() : null;
}

// Суточная сводка фоновых сбоев (связь или устройство человека): одна строка
// в подчате ошибок вместо отдельных сообщений. Тот же экземпляр, что ведёт журнал.
export async function sendErrorDigest(env) {
  if (!env?.TELEGRAM || !env.BOT_TOKEN || !env.CHAT_ID) return null;
  const stub = env.TELEGRAM.get(env.TELEGRAM.idFromName(String(env.CHAT_ID)));
  const response = await stub.fetch('https://telegram/error-digest', { method: 'POST' });
  if (!response.ok) throw new Error('error digest unavailable');
  return response.json();
}

// Webhook and polling share the log-owning DO and its serial command handler.
export async function handleErrorExportUpdate(env, update) {
  if (!env?.TELEGRAM || !parseExportCommand(update?.message?.text)) return false;
  // Keep the storage identity used by diagnostics, including pre-migration
  // group IDs. Only the outgoing Telegram destination is normalized.
  const stub = env.TELEGRAM.get(env.TELEGRAM.idFromName(String(env.CHAT_ID)));
  const response = await stub.fetch('https://telegram/export-command', {
    method: 'POST', body: JSON.stringify(update),
  });
  if (!response.ok) throw new Error('error export unavailable');
  return Boolean((await response.json()).handled);
}

// One delivered workers.dev alert per queue. A recovery can annotate that
// message without delaying any alert or putting a hold on the shared FIFO.
const primaryAlertKey = 'ops:ru_api:primary';
async function editPrimaryRecovery(env, alert, chatId, threadId, recovery) {
  const age = Date.now() - alert.at;
  if (alert.chatId !== chatId || !threadId || alert.threadId !== threadId ||
      !(age >= 0 && age <= 86400000) || !Number.isSafeInteger(alert.messageId) ||
      alert.messageId <= 0 || !alert.text) return null;
  const text = recovery + '\n\n' + alert.text;
  if (text.length > 4096) return null;
  try {
    const response = await fetch(`https://api.telegram.org/bot${env.BOT_TOKEN}/editMessageText`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ chat_id: chatId, message_id: alert.messageId, text,
        parse_mode: 'HTML', disable_web_page_preview: true }),
      signal: AbortSignal.timeout(4000),
    });
    if (response.status === 429) return response;
    const result = await response.json();
    // A previous delivery may have reached Telegram before the queue restarted.
    if ((response.ok && result.ok) ||
        (response.status === 400 && /message is not modified/i.test(result.description))) {
      return Response.json({ ok: true, result: { message_id: alert.messageId, message_thread_id: threadId } });
    }
  } catch { /* Fall back to the ordinary protected recovery below. */ }
  return null;
}

// Persist before acknowledging a notification. One chat is drained at a
// conservative group-safe rate; Telegram retry_after survives worker restarts.
export class TelegramQueue {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.tail = Promise.resolve();
    this.requiredThreads = new Map();
  }
  serial(fn) {
    const result = this.tail.then(fn);
    this.tail = result.then(() => {}, () => {});
    return result;
  }
  fetch(request) {
    return this.serial(async () => {
      if (new URL(request.url).pathname === '/incident') return this.enqueueIncident(await request.json());
      if (new URL(request.url).pathname === '/export-command') return Response.json({ handled: await this.handleExportUpdate(await request.json()) });
      if (new URL(request.url).pathname === '/poll-commands') return Response.json(await this.pollErrorCommands());
      if (new URL(request.url).pathname === '/subscription-topic') return Response.json({ threadId: await this.requiredTopic('subscriptions') });
      if (new URL(request.url).pathname === '/expense-topic') return Response.json({ threadId: await this.requiredTopic('expenses') });
      if (new URL(request.url).pathname === '/error-digest') return this.enqueueSignalDigest();
      if (new URL(request.url).pathname === '/setup-topics') {
        const response = await setupTelegramTopics(request, this.env, (_env, text, dedupKey, options) => this.enqueue({ text, dedupKey, ...options }));
        if (response.ok) {
          const topics = (await response.clone().json()).topics;
          for (const key of Object.keys(topics).filter(requiresTelegramTopic)) {
            if (topics[key]) this.requiredThreads.set(key, topics[key]);
          }
        }
        return response;
      }
      return this.enqueue(await request.json());
    });
  }
  async requiredTopic(key) {
    if (this.requiredThreads.has(key)) return this.requiredThreads.get(key);
    const existing = await getTopicThreadId(this.env, key);
    if (existing) {
      this.requiredThreads.set(key, existing);
      return existing;
    }
    const topic = TELEGRAM_TOPICS.find(item => item.key === key);
    const response = await setupTelegramTopics(new Request('https://telegram/setup-topics', {
      method: 'POST', body: '{}',
    }), this.env, (_env, text, dedupKey, options) => this.enqueue({ text, dedupKey, ...options }), [topic]);
    if (!response.ok) throw new Error(key === 'subscriptions' ? 'subscription topic unavailable' : 'expense topic unavailable');
    const thread = (await response.json()).topics[key];
    this.requiredThreads.set(key, thread);
    return thread;
  }
  async enqueue(body) {
    const { text, dedupKey, photoBase64, messages, topic } = body;
    if (topic === 'registrations' || String(dedupKey || '').startsWith('notified_reg:')) {
      return Response.json({ ok: true, suppressed: true });
    }
    const explicitThreadId = body.threadId ?? body.message_thread_id;
    const resolvedThreadId = explicitThreadId ? Number(explicitThreadId)
      : requiresTelegramTopic(topic) ? await this.requiredTopic(topic) : await getTopicThreadId(this.env, topic);
    // Never route an account receipt to the general chat if topic lookup fails.
    if (requiresOpsThread(dedupKey) && !resolvedThreadId) return new Response('topic unavailable', { status: 503 });
    const items = messages || [{ text, ...(photoBase64 ? { photoBase64 } : {}) }];
    if (!Array.isArray(items) || items.length < 1 || items.length > 2 || items.some(item =>
      typeof item.text !== 'string' || !item.text || item.text.length > (item.photoBase64 || item.photoUrl ? 1024 : 4096) ||
      (item.photoUrl !== undefined && !isReportPhotoUrl(item.photoUrl)) ||
      (item.photoUrl && item.photoBase64) ||
      (item.photoBase64 && (typeof item.photoBase64 !== 'string' || item.photoBase64.length > 100000 || !/^[A-Za-z0-9+/]+={0,2}$/.test(item.photoBase64)))
    )) return new Response('invalid message', { status: 400 });
    if (!this.env.BOT_TOKEN || !this.env.CHAT_ID) return new Response('not configured', { status: 503 });
    if (dedupKey) {
      const seen = await this.state.storage.get('seen:' + dedupKey);
      if (seen) return Response.json({ ok: true, duplicate: true, ...(seen.delivery ? { delivery: seen.delivery } : {}) });
    }
    // Social errors used to bypass incident grouping entirely. Keep the first
    // notification immediate and retain repeat counts across queue restarts.
    let errorGroups = null, repeated = 0;
    if (body.errorGroupKey !== undefined) {
      if (!/^social:[a-f0-9]{64}$/.test(body.errorGroupKey) || items.length !== 1 || photoBase64 || messages) return new Response('invalid group', { status: 400 });
      const now = Date.now();
      errorGroups = await this.state.storage.get('social:error_groups') || {};
      for (const [key, value] of Object.entries(errorGroups)) if (now - value.at >= 86400000) delete errorGroups[key];
      const previous = errorGroups[body.errorGroupKey];
      if (previous && now - previous.at < 3600000) {
        previous.repeats++;
        await this.state.storage.put('social:error_groups', errorGroups);
        return Response.json({ ok: true, suppressed: true, repeats: previous.repeats });
      }
      repeated = previous?.repeats || 0;
      if (Object.keys(errorGroups).length >= 128) delete errorGroups[Object.keys(errorGroups).sort((a,b) => errorGroups[a].at - errorGroups[b].at)[0]];
      errorGroups[body.errorGroupKey] = { at: now, repeats: 0 };
      if (repeated) items[0] = { ...items[0], text: items[0].text.slice(0, 3900) + '\nПовторов с прошлого сообщения: ' + repeated };
    }
    if (!(await this.state.storage.getAlarm())) await this.state.storage.setAlarm(Date.now() + 1000);
    const sequence = (await this.state.storage.get('sequence') || 0) + 1;
    const keepDelivery = items.length === 1 && dedupKey && (requiresOpsThread(dedupKey) || requiresTelegramTopic(topic));
    await this.state.storage.transaction(async txn => {
      for (let i=0; i<items.length; i++) {
        const itemThreadId = items[i].threadId ?? items[i].message_thread_id ?? resolvedThreadId;
        await txn.put('q:' + String(sequence+i).padStart(16, '0'), {
          text: items[i].text,
          ...(items[i].photoBase64 ? { photoBase64: items[i].photoBase64 } : {}),
          ...(items[i].photoUrl ? { photoUrl: items[i].photoUrl } : {}),
          ...(requiresTelegramTopic(topic) ? { topic } : {}),
          ...(keepDelivery ? { dedupKey } : {}),
          ...(itemThreadId ? { threadId: Number(itemThreadId) } : {})
        });
      }
      await txn.put('sequence', sequence+items.length-1);
      if (dedupKey) await txn.put('seen:' + dedupKey, Date.now());
      if (errorGroups) await txn.put('social:error_groups', errorGroups);
    });
    return Response.json({ ok: true, queued: true });
  }
  async enqueueIncident({ incident, fingerprint }) {
    if (!incident || !/^[a-f0-9]{64}$/.test(fingerprint || '')) return new Response('invalid incident', { status: 400 });
    if (!this.env.BOT_TOKEN || !this.env.CHAT_ID) return new Response('not configured', { status: 503 });
    const threadId = await getTopicThreadId(this.env, 'errors');
    const now = Date.now(), windowMs = 10 * 60000;
    const policy = diagnosticNotificationPolicy(incident);
    const urgent = incidentGuide(incident).level === 'critical';
    // Связь или устройство человека, опоздавшие и тестовые события: в журнал и
    // суточную сводку, без отдельного сообщения. Срочные (оплата) сюда не попадают.
    const signal = urgent ? null : diagnosticSignal(incident, now);
    // Separate urgent cooldowns from lower-severity rechecks and isolate payers/orders.
    if (urgent) fingerprint = JSON.stringify(['urgent', fingerprint, incident.payment?.orderId || incident.payment?.txId ||
      (incident.category === 'purchase' ? incident.userId || incident.installation : null)]);
    const stored = await this.state.storage.get('errors:state') || { recent: [], groups: {}, window: now, count: 0, overflow: 0 };
    stored.recent = stored.recent.filter(item => now - item.at < 86400000);
    if (stored.recent.some(item => item.id === incident.id)) return Response.json({ ok: true, duplicate: true });
    stored.recent.push({ id: incident.id, at: now });
    stored.recent = stored.recent.slice(-2000);
    for (const [key, group] of Object.entries(stored.groups)) if (now - group.at >= 86400000) delete stored.groups[key];
    stored.pendingBatches ||= {};
    for (const [key, pending] of Object.entries(stored.pendingBatches)) if (pending.until <= now) delete stored.pendingBatches[key];
    const group = stored.groups[fingerprint];
    const identity = urgent || signal ? null : incidentBatchIdentity(incident);
    const mayNotify = !signal && policy.notify && !(group && now - group.at < policy.windowMs);
    const pending = mayNotify && identity ? stored.pendingBatches[identity] : null;
    const previousItem = pending ? await this.state.storage.get(pending.key) : null;
    const entry = { incident, repeats: group?.repeats || 0, overflow: stored.overflow };
    const entries = previousItem?.incidentBatch?.entries;
    const combined = entries && entries.length < INCIDENT_BATCH_MAX
      ? buildIncidentBatchMessage([...entries, entry]) : null;
    const merge = combined && combined.length <= 4096;
    if (now - stored.window >= windowMs) { stored.window = now; stored.count = 0; stored.urgentClientCount = 0; }
    // Mobile diagnostics are client supplied. Their own budget cannot exhaust
    // the urgent server lane, even if a device sends forged critical reports.
    const limited = urgent ? incident.origin === 'client' && (stored.urgentClientCount || 0) >= 20 : stored.count >= 20;
    let text = null;
    let reason = 'sent';
    let signalKey = null, signalState = null;
    if (signal) {
      reason = signal.kind;
      if (signal.family) {
        // Всплеск: таких сбоев стало заметно больше обычного — одно общее сообщение.
        signalKey = 'signals:' + signal.family;
        const tracked = trackSignal(await this.state.storage.get(signalKey), incident, now);
        signalState = tracked.state;
        if (tracked.spike) text = buildSpikeMessage(signal.family, tracked.spike);
      }
    }
    else if (!policy.notify) { reason = 'info_only'; }
    else if (!merge && group && now - group.at < policy.windowMs) {
      group.repeats++;
      reason = 'grouped';
    }
    else if (!merge && limited) { stored.overflow++; reason = 'burst_limit'; }
    else {
      if (urgent && incident.origin === 'client') stored.urgentClientCount = (stored.urgentClientCount || 0) + 1;
      if (!urgent && !merge) stored.count++;
      stored.groups[fingerprint] = { at: now, repeats: 0 };
      text = merge ? combined : buildIncidentBatchMessage([entry]);
      if (merge) reason = 'coalesced';
      stored.overflow = 0;
    }
    const protectThread = signal?.family === 'auth_fallback' ||
      (incident.origin === 'server' && incident.code?.startsWith('lava_provider_unavailable:'));
    if (text && protectThread && !threadId) {
      console.error('Telegram errors topic unavailable');
      reason = 'topic_unavailable';
      text = null;
    }
    if (text && !(await this.state.storage.getAlarm())) await this.state.storage.setAlarm(now + 1000);
    await this.state.storage.transaction(async txn => {
      if (text) {
        if (merge) {
          await txn.put(pending.key, { ...previousItem, text, incidentBatch: {
            ...previousItem.incidentBatch, entries: [...entries, entry],
          } });
        } else {
          const sequence = (await txn.get('sequence') || 0) + 1;
          // DO lists keys lexicographically: urgent server, urgent client, then legacy FIFO.
          const prefix = urgent ? (incident.origin === 'server' ? 'q:!0:' : 'q:!1:') : 'q:';
          const key = prefix + String(sequence).padStart(16, '0');
          const until = now + INCIDENT_BATCH_WINDOW_MS;
          await txn.put(key, { text, ...(protectThread ? { protectThread } : {}), ...(threadId ? { threadId: Number(threadId) } : {}),
            ...(identity ? { notBefore: until, incidentBatch: { entries: [entry] } } : {}) });
          await txn.put('sequence', sequence);
          if (identity) {
            stored.pendingBatches[identity] = { key, until };
          }
        }
      }
      if (signalKey) await txn.put(signalKey, signalState);
      await txn.put('errors:state', stored);
    });
    // Сообщение о всплеске — общее: сама запись в чат отдельно не уходила.
    await this.logIncident(incident, Boolean(text) && !signal, now, reason);
    return Response.json({ ok: true, suppressed: !text || Boolean(signal) });
  }
  async enqueueSignalDigest() {
    const now = Date.now();
    const text = buildSignalDigest(await this.readErrorLog(now - 86400000), now);
    if (!text) return Response.json({ ok: true, empty: true });
    return this.enqueue({ text, topic: 'errors',
      dedupKey: 'error_digest:' + new Date(now + 3 * 3600000).toISOString().slice(0, 10) });
  }
  // Журнал для выгрузки. Запись после очереди и в отдельном try: сбой журнала
  // не должен терять уведомление или менять ответ.
  async logIncident(incident, sent, now, reason = sent ? 'sent' : 'grouped') {
    try {
      const ts = Number.isFinite(incident.ts) ? incident.ts : now;
      const receivedAt = Number.isFinite(incident.receivedAt) ? incident.receivedAt : now;
      const record = errorLogRecord({ ...incident, receivedAt }, { ts, sent, reason,
        level: reason === 'info_only' ? 'Для сведения'
          : SIGNAL_REASONS.includes(reason) ? 'Фон' : errorLevelLabel(incident) });
      await this.state.storage.put(errorLogKey(receivedAt, record.id || now), record);
    } catch (error) {
      console.error('Error log write failed', error?.name || 'unknown');
    }
  }
  // Webhook is the primary path. Poll only when Telegram has no webhook;
  // support messages must go through this same consumer, never a second offset.
  async pollErrorCommands() {
    if (!this.env.BOT_TOKEN || !this.env.CHAT_ID) return { ok: false, reason: 'not configured' };
    try {
      const infoResponse = await fetch(`https://api.telegram.org/bot${this.env.BOT_TOKEN}/getWebhookInfo`, {
        signal: AbortSignal.timeout(10000),
      });
      const info = await infoResponse.json().catch(() => null);
      if (!infoResponse.ok || !info?.ok) return { ok: false, status: infoResponse.status };
      if (info.result?.url) return { ok: true, webhook: true };
      const offset = (await this.state.storage.get('tg:offset')) || 0;
      const response = await fetch(`https://api.telegram.org/bot${this.env.BOT_TOKEN}/getUpdates`, {
        method: 'POST', headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ offset, timeout: 0, limit: 50, allowed_updates: ['message', 'callback_query'] }),
        signal: AbortSignal.timeout(10000),
      });
      const result = await response.json().catch(() => null);
      if (!response.ok || !result?.ok || !Array.isArray(result.result)) return { ok: false, status: response.status };
      let handled = 0;
      for (const update of result.result) {
        if (await handleStoreReviewUpdate(update, this.env)) handled++;
        else if (await this.handleExportUpdate(update)) handled++;
        else await processTelegramMessageUpdate(update.message, this.env);
        // A failed export leaves the offset unchanged so the command can retry.
        await this.state.storage.put('tg:offset', update.update_id + 1);
      }
      return { ok: true, updates: result.result.length, handled };
    } catch (error) {
      console.error('Telegram command poll failed', error?.name || 'unknown');
      return { ok: false, reason: 'poll failed' };
    }
  }
  async handleExportUpdate(update) {
    if (!Number.isSafeInteger(update?.update_id) || update.update_id < 0) return false;
    const completed = await this.state.storage.get('export:completed') || [];
    if (completed.includes(update.update_id)) return true;
    const handled = await this.handleErrorCommand(update.message);
    if (handled) await this.state.storage.put('export:completed', [...completed.slice(-127), update.update_id]);
    return handled;
  }
  async handleErrorCommand(message) {
    const mode = parseExportCommand(message?.text);
    if (!mode || message.from?.is_bot || String(message.chat?.id) !== telegramChatId(this.env)) return false;
    const now = Date.now();
    if (now - Number(message.date || 0) * 1000 > EXPORT_COMMAND_MAX_AGE_MS) return false;
    const errorsThread = await getTopicThreadId(this.env, 'errors');
    const replyThread = message.message_thread_id;
    if (mode === 'help' || !errorsThread || Number(replyThread) !== errorsThread) {
      const text = mode === 'help'
        ? 'Журнал ошибок без фона и успешных повторов входа\n/export_day — за сутки\n/export_all — за всё время\n\nВсе записи, включая фон\n/export_day_full — за сутки\n/export_all_full — за всё время\nКоманды работают в подчате «Ошибки и падения».'
        : 'Выгрузка работает в подчате «Ошибки и падения».';
      await this.sendBotMessage(replyThread, text);
      return true;
    }
    const records = await this.readErrorLog(exportStart(mode, now));
    const daily = mode === 'day' || mode === 'day_full';
    const label = daily ? 'за последние сутки' : 'за всё время';
    if (!records.length) {
      await this.sendBotMessage(errorsThread, daily
        ? 'За последние сутки записей об ошибках нет.'
        : 'Записей об ошибках пока нет.');
      return true;
    }
    records.sort((a, b) => errorLogTime(a) - errorLogTime(b));
    const full = mode.endsWith('_full');
    const { visible, counts } = full ? { visible: records } : compactErrorLog(records);
    const summary = full ? '' : ` Из ${records.length} записей отдельно учтены фон (${counts.background}), успешные входы (${counts.recovered}), тесты (${counts.test}) и повторы конфликтов покупки (${counts.ownership}). Полный журнал /export_${mode}_full`;
    if (!visible.length) {
      await this.sendBotMessage(errorsThread, `В кратком журнале ${label} нет записей.${summary}`);
      return true;
    }
    const caption = `Журнал ошибок ${label}, записей ${visible.length}.` +
      (daily ? '' : ` Первая запись от ${mskStamp(errorLogTime(visible[0])).slice(0, 10)}.`) + summary;
    const fileName = `pdd-errors-${daily ? 'sutki' : 'vse'}${full ? '-full' : ''}-${new Date(now + 3 * 3600000).toISOString().slice(0, 10)}.csv`;
    await this.sendBotDocument(errorsThread, fileName, buildErrorCsv(visible), caption);
    return true;
  }
  // Записи читаются страницами: за всё время их может накопиться много.
  async readErrorLog(since) {
    const records = [];
    let start = ERROR_LOG_PREFIX + String(since).padStart(15, '0');
    for (;;) {
      const page = await this.state.storage.list({ prefix: ERROR_LOG_PREFIX, start, limit: 1000 });
      if (!page.size) break;
      for (const value of page.values()) if (errorLogTime(value) >= since) records.push(value);
      start = [...page.keys()].pop() + '\u0000';
    }
    return records;
  }
  async sendBotMessage(threadId, text) {
    const payload = { chat_id: telegramChatId(this.env), text, disable_web_page_preview: true };
    if (threadId) payload.message_thread_id = Number(threadId);
    const response = await fetch(`https://api.telegram.org/bot${this.env.BOT_TOKEN}/sendMessage`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify(payload), signal: AbortSignal.timeout(10000),
    });
    const result = await response.json().catch(() => null);
    if (!response.ok || !result?.ok) throw new Error('error export message failed');
  }
  async sendBotDocument(threadId, fileName, csv, caption) {
    const body = new FormData();
    body.set('chat_id', telegramChatId(this.env));
    body.set('message_thread_id', String(threadId));
    body.set('caption', caption);
    body.set('document', new Blob([csv], { type: 'text/csv' }), fileName);
    const response = await fetch(`https://api.telegram.org/bot${this.env.BOT_TOKEN}/sendDocument`, {
      method: 'POST', body, signal: AbortSignal.timeout(30000),
    });
    const result = await response.json().catch(() => null);
    if (!response.ok || !result?.ok) throw new Error('error export upload failed');
  }
  alarm() {
    return this.serial(async () => {
      const entries = await this.state.storage.list({ prefix: 'q:', limit: 1 });
      if (!entries.size) return;
      const [key, item] = entries.entries().next().value;
      // Old queue records have no topic/dedup key, only the formatted text.
      if (/Всего с аккаунтом: #/.test(item.text || '')) {
        await this.state.storage.delete(key);
        if ((await this.state.storage.list({ prefix: 'q:', limit: 1 })).size) await this.state.storage.setAlarm(Date.now() + 1000);
        return;
      }
      const readyAt = Math.max(item.notBefore || 0, await this.state.storage.get('telegram:retry_at') || 0);
      if (readyAt > Date.now()) { await this.state.storage.setAlarm(readyAt); return; }
      let delay = 3100;
      try {
        let body, headers = {}, method = 'sendMessage';
        const chatId = telegramChatId(this.env);
        const threadId = item.threadId ?? item.message_thread_id;
        if (item.photoBase64) {
          method = 'sendPhoto';
          body = new FormData();
          body.set('chat_id', chatId);
          if (threadId) body.set('message_thread_id', String(threadId));
          body.set('caption', item.text);
          body.set('parse_mode', 'HTML');
          body.set('photo', new Blob([Uint8Array.from(atob(item.photoBase64), c => c.charCodeAt(0))], { type: 'image/png' }), 'pdd-daily.png');
        } else if (item.photoUrl) {
          method = 'sendPhoto';
          headers = { 'content-type': 'application/json' };
          body = JSON.stringify({ chat_id: chatId, photo: item.photoUrl, caption: item.text,
            parse_mode: 'HTML', ...(threadId ? { message_thread_id: Number(threadId) } : {}) });
        } else {
          headers = { 'content-type': 'application/json' };
          const payload = { chat_id: chatId, text: item.text, parse_mode: 'HTML', disable_web_page_preview: true };
          if (threadId) payload.message_thread_id = Number(threadId);
          body = JSON.stringify(payload);
        }
        const primary = method === 'sendMessage' && /^pdd-vps-ru:primary:([1-9]\d*):(alert|recovered)$/.exec(item.dedupKey);
        const active = primary?.[2] === 'recovered' && await this.state.storage.get(primaryAlertKey);
        const matching = active && active.since === primary[1];
        const edited = matching ? await editPrimaryRecovery(this.env, active, chatId, threadId, item.text) : null;
        const response = edited ?? await fetch(`https://api.telegram.org/bot${this.env.BOT_TOKEN}/${method}`, {
          method: 'POST', headers, body,
          signal: AbortSignal.timeout(10000),
        });
        const result = await response.json();
        if (response.ok && result.ok) {
          const notification = item.dedupKey?.split(':', 2).join(':');
          if (['pdd-vps-monitor-enabled', 'pdd-vps-recovered', 'pdd-expense-topic-ready', 'pdd-expense:mnogoweb'].includes(notification)) {
            console.log(JSON.stringify({ event: 'pdd_ops_notification_delivered', notification }));
          }
          if (item.dedupKey && Number.isSafeInteger(result.result?.message_id)) {
            const delivery = { messageId: result.result.message_id, threadId: result.result.message_thread_id };
            await this.state.storage.transaction(async txn => {
              await txn.put('seen:' + item.dedupKey, { delivery });
              if (primary?.[2] === 'alert' && delivery.messageId > 0 && threadId &&
                  delivery.threadId === threadId && String(result.result.chat?.id) === chatId) {
                await txn.put(primaryAlertKey, { ...delivery, chatId, since: primary[1], at: Date.now(), text: item.text });
              } else if (matching) await txn.delete(primaryAlertKey);
              await txn.delete(key);
            });
          } else await this.state.storage.delete(key);
        } else if (response.status === 429) {
          delay = Math.max(delay, (Number(result.parameters?.retry_after) || 60) * 1000 + 1000);
          await this.state.storage.put('telegram:retry_at', Date.now() + delay);
        }
        else if (response.status === 400 && threadId && !requiresTelegramTopic(item.topic) && !item.protectThread && !requiresOpsThread(item.dedupKey) && (result.description?.includes('thread') || result.description?.includes('topic'))) {
          // If the topic was deleted or threadId is invalid in Telegram, retry once without topic so notification is never lost!
          delete item.threadId;
          delete item.message_thread_id;
          await this.state.storage.put(key, item);
        } else if (response.status === 400 && (item.photoBase64 || item.photoUrl)) {
          // Preserve the report even if Telegram rejects an image.
          await this.state.storage.put(key, { text: item.photoUrl ? `${item.text}\n${item.photoUrl}` : item.text, ...(threadId ? { threadId: Number(threadId) } : {}) });
        } else if (response.status === 400) {
          // A malformed message must not block purchases/reports behind it.
          await this.state.storage.put('failed:' + key, { ...item, status: 400, at: Date.now() });
          await this.state.storage.delete(key);
          console.error('Telegram message quarantined', key);
        } else delay = 60000;
      } catch (_) { delay = 60000; }
      if ((await this.state.storage.list({ prefix: 'q:', limit: 1 })).size) {
        await this.state.storage.setAlarm(Date.now() + delay);
      }
    });
  }
}
