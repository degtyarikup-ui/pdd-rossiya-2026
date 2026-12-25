import { ReviewStores, STORE_NAMES, REPLY_LIMITS } from './review_stores.js';
import { settings, telegram, privateForum, webhookUrl, reviewForumKey } from './telegram.js';
import { digest } from './http.js';

const POLL_INTERVAL = 9 * 60000;
const FAILED_POLL_INTERVAL = 4 * 60000;
const ALERT_INTERVAL = 6 * 3600000;
function describePollError(error) {
  if (error.message === 'store_not_configured') return 'Нет настроек доступа';
  if (error.status) return 'HTTP ' + error.status;
  if (error.message === 'store_timeout') return 'Истекло время ожидания';
  if (error.message === 'store_connection') return 'Ошибка соединения';
  if (error.message === 'invalid_store_response') return 'Некорректный ответ магазина';
  return 'Ошибка обработки отзывов';
}
const escape = (value) =>
  String(value ?? '').replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' })[c]);
function excerpt(value, limit) {
  let result = '';
  for (const char of String(value ?? '')) {
    const next = escape(char);
    if (result.length + next.length > limit) return result + '…';
    result += next;
  }
  return result;
}
const statusName = (status) =>
  ({
    PUBLISHED: 'Опубликован',
    MODERATION: 'На модерации',
    PENDING_PUBLISH: 'Ожидает публикации',
    REJECTED: 'Отклонён магазином',
    DELETED: 'Удалён',
  })[status] ||
  status ||
  '';
export const reviewHash = async (value) => (await digest(value)).slice(0, 24);
export const reviewVersion = (r) => JSON.stringify([r.text, r.rating, r.date]);
export function reviewCard(r, changed = false) {
  return [
    `<b>${changed ? 'Обновлённый отзыв' : 'Отзыв'} · ${STORE_NAMES[r.store]} · ПДД Израиль</b>`,
    '⭐'.repeat(Math.min(5, Math.max(0, Number(r.rating) || 0))),
    `<b>${excerpt(r.author || 'Аноним', 150)}</b> · ${escape(String(r.date || '').slice(0, 10))}${r.version ? ' · версия ' + excerpt(r.version, 60) : ''}`,
    '',
    excerpt(r.text, 2100),
    '',
    r.response ? `<b>Наш ответ:</b> ${excerpt(r.response, 600)}` : '<b>Пока без ответа</b>',
    r.responseStatus ? escape(statusName(r.responseStatus)) : '',
    '',
    'Чтобы ответить, используйте «Ответить» на это сообщение. Бот покажет предпросмотр и попросит подтвердить публикацию.',
  ]
    .filter((x) => x !== null)
    .join('\n');
}

// One private object per Israel forum. Serialize polls, alarms and Telegram
// callbacks across awaits, including the final store read before a public reply.
export class IsraelStoreReviews {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.stores = new ReviewStores(env);
    this.tail = Promise.resolve();
    this.c = settings(env);
    // Old alarms must stay dormant if the bot or destination changes.
    if (this.c && state.id && !state.id.equals(env.IL_REVIEWS.idFromName(reviewForumKey(this.c))))
      this.c = null;
  }
  serial(fn) {
    const p = this.tail.then(fn);
    this.tail = p.catch(() => {});
    return p;
  }
  fetch(request) {
    return this.serial(async () => {
      const path = new URL(request.url).pathname;
      if (!this.c || this.env.IL_REVIEWS_ENABLED !== 'true') return new Response(null, { status: 503 });
      if (path === '/status' && request.method === 'GET')
        return Response.json({
          stores: (await this.state.storage.get('stores')) || {},
          queued: (await this.state.storage.list({ prefix: 'out:' })).size,
        });
      if (request.method !== 'POST') return new Response(null, { status: 405 });
      if (path === '/poll') {
        await this.poll();
        return Response.json({ stores: (await this.state.storage.get('stores')) || {} });
      }
      if (path === '/update') return Response.json({ handled: await this.update(await request.json()) });
      return new Response('not found', { status: 404 });
    });
  }
  tg(method, body) {
    return telegram(this.c, method, body);
  }
  privateForum() {
    return privateForum(this.c);
  }
  say(text, extra = {}) {
    return this.tg('sendMessage', {
      message_thread_id: this.c.topics.reviews,
      parse_mode: 'HTML',
      text,
      protect_content: true,
      link_preview_options: { is_disabled: true },
      ...extra,
    });
  }
  async setup() {
    const info = await this.tg('getWebhookInfo', {});
    if (info.url !== webhookUrl || !(await this.privateForum())) throw new Error('invalid_review_forum');
    // Extend only the existing IL webhook, retaining its secret and pending events.
    const types = info.allowed_updates || [];
    if (types.length && (!types.includes('callback_query') || !types.includes('message'))) {
      await this.tg('setWebhook', {
        url: webhookUrl,
        secret_token: this.c.secret,
        allowed_updates: [...new Set([...types, 'message', 'callback_query'])],
      });
    }
  }
  async wake(delay = 1000) {
    const at = Date.now() + delay;
    const old = await this.state.storage.getAlarm();
    if (!old || old > at) await this.state.storage.setAlarm(at);
  }
  async poll() {
    await this.setup();
    const statuses = (await this.state.storage.get('stores')) || {};
    const results = {};
    for (const store of Object.keys(STORE_NAMES)) {
      const previous = statuses[store] || {};
      const interval = previous.ok === false ? FAILED_POLL_INTERVAL : POLL_INTERVAL;
      if (Date.now() - (previous.checkedAt || 0) < interval) continue;
      let count = 0;
      try {
        for await (const fetched of this.stores.list(store)) {
          const hash = await reviewHash(store + ':' + fetched.id);
          const old = await this.state.storage.get('r:' + hash);
          const review = { ...old, ...fetched, hash };
          const changed = old && reviewVersion(old) !== reviewVersion(review);
          const responseChanged =
            old && (old.response !== review.response || old.responseStatus !== review.responseStatus);
          const notify = !old || changed;
          if (notify || responseChanged) {
            const out = 'out:' + hash;
            const existing = await this.state.storage.get(out);
            const item = notify ? { hash, changed: !!changed } : existing || { hash, refresh: true };
            // Never record an imported review without also queuing its card.
            await this.state.storage.put({ ['r:' + hash]: review, [out]: item });
          }
          count++;
        }
        const now = Date.now();
        statuses[store] = {
          ok: true,
          count,
          checkedAt: now,
          initialized: true,
          lastSuccess: now,
          ...(previous.alertAt ? { alertAt: previous.alertAt } : {}),
        };
        results[store] = { ok: true, count };
      } catch (error) {
        const now = Date.now();
        const failures = previous.ok === false ? (previous.failures || 1) + 1 : 1;
        const reason = describePollError(error);
        statuses[store] = { ...previous, ok: false, checkedAt: now, failures, error: reason };
        results[store] = { ok: false, failures, reason };
        if (failures >= 2 && (!previous.alertAt || now - previous.alertAt >= ALERT_INTERVAL)) {
          try {
            await this.say(
              `⚠️ ${STORE_NAMES[store]} — повторная проверка отзывов не удалась (${escape(reason)}). Проверим снова автоматически.`,
            );
            statuses[store].alertAt = now;
          } catch {
            results[store].alertFailed = true;
          }
        }
      }
      await this.state.storage.put('stores', statuses);
    }
    if ((await this.state.storage.list({ prefix: 'out:', limit: 1 })).size) await this.wake();
    for (const prefix of ['d:', 'u:']) {
      for (const [key, row] of await this.state.storage.list({ prefix })) {
        if (Date.now() - (row.createdAt ?? row) > 7 * 86400000) await this.state.storage.delete(key);
      }
    }
    if (Object.keys(results).length) console.info(JSON.stringify({ event: 'store_reviews_poll', results }));
    // Recover successful but unacknowledged writes by reading the store. Never
    // issue a second public write from this reconciliation path.
    for (const [key, draft] of await this.state.storage.list({ prefix: 'd:' })) {
      if (!['publishing', 'unknown'].includes(draft.status) || Date.now() - draft.createdAt > 86400000)
        continue;
      try {
        const review = await this.state.storage.get('r:' + draft.hash);
        const fresh = await this.stores.get(review);
        if (fresh.response !== draft.text) continue;
        draft.status = 'published';
        await this.state.storage.put({
          [key]: draft,
          ['r:' + draft.hash]: { ...review, ...fresh },
          ['out:' + draft.hash]: { hash: draft.hash, refresh: true },
        });
        await this.wake();
        await this.finish(
          draft,
          `<b>Ответ найден в магазине · ${STORE_NAMES[review.store]}</b>\n${excerpt(draft.text, 3200)}`,
        );
      } catch {
        /* Retry read-only reconciliation during the next poll. */
      }
    }
  }
  async alarm() {
    return this.serial(async () => {
      if (!this.c || this.env.IL_REVIEWS_ENABLED !== 'true') return;
      const pending = await this.state.storage.list({ prefix: 'out:', limit: 1 });
      for (const [key, item] of pending) {
        try {
          if (!(await this.privateForum())) throw new Error('invalid_review_forum');
          const review = await this.state.storage.get('r:' + item.hash);
          if (item.refresh && review.cardMessage) {
            try {
              await this.tg('editMessageText', {
                message_id: review.cardMessage,
                text: reviewCard(review),
                parse_mode: 'HTML',
                link_preview_options: { is_disabled: true },
              });
            } catch (error) {
              // A removed card can no longer be edited. Do not block later reviews.
              if (error.code !== 400) throw error;
            }
          } else {
            const sent = await this.say(reviewCard(review, item.changed));
            if (!Number.isSafeInteger(sent.message_id) || sent.message_id < 1)
              throw new Error('missing_message');
            if (review.cardMessage) await this.state.storage.delete('m:' + review.cardMessage);
            review.cardMessage = sent.message_id;
            await this.state.storage.put({ ['r:' + item.hash]: review, ['m:' + sent.message_id]: item.hash });
          }
          await this.state.storage.delete(key);
        } catch (e) {
          await this.wake(Math.max(30000, Number(e.retry || 0) * 1000));
          return;
        }
      }
      if ((await this.state.storage.list({ prefix: 'out:', limit: 1 })).size) await this.wake(3500);
    });
  }
  async isAdmin(from) {
    if (!from?.id || from.is_bot) return false;
    const user = await this.tg('getChatMember', { user_id: from.id });
    return ['creator', 'administrator'].includes(user.status);
  }
  async update(update) {
    const callback = update?.callback_query,
      message = callback?.message || update?.message;
    if (
      message?.chat?.id !== this.c.chat ||
      message.chat.type !== 'supergroup' ||
      message.message_thread_id !== this.c.topics.reviews ||
      !Number.isSafeInteger(message.message_id) ||
      message.forward_origin ||
      message.via_bot ||
      message.sender_chat ||
      message.is_automatic_forward
    )
      return false;
    if (callback && (!callback.from || !callback.data?.startsWith('rv:'))) return false;
    if (!(await this.privateForum())) return false;
    const from = callback?.from || message.from;
    if (!(await this.isAdmin(from))) {
      if (callback) await this.answer(callback, 'Публиковать могут только администраторы чата.');
      else await this.say('Публиковать ответы могут только администраторы чата.');
      return true;
    }
    if (callback) return this.confirm(callback);
    if (/^\/reviews(?:@\w+)?(?:\s|$)/.test(message.text || '')) {
      const statuses = (await this.state.storage.get('stores')) || {};
      await this.say(
        '<b>Подключение магазинов</b>\n' +
          Object.keys(STORE_NAMES)
            .map((s) => {
              const x = statuses[s];
              return `${x?.ok ? '✅' : '⚠️'} ${STORE_NAMES[s]}: ${x ? (x.ok ? `отзывов получено: ${x.count}` : x.error) : 'ожидание первой проверки'}${x?.lastSuccess ? ' · ' + new Date(x.lastSuccess).toLocaleString('ru-RU', { timeZone: 'Asia/Jerusalem' }) : ''}`;
            })
            .join('\n') +
          '\n\nПроверка каждые 10 минут. Ответьте текстом на карточку отзыва.',
      );
      return true;
    }
    const hash = await this.state.storage.get('m:' + message.reply_to_message?.message_id);
    if (!hash) return false;
    const key = 'u:' + message.message_id;
    if (await this.state.storage.get(key)) return true;
    const review = await this.state.storage.get('r:' + hash);
    if (!review || review.cardMessage !== message.reply_to_message.message_id) return false;
    if (await this.state.storage.get('out:' + hash)) {
      await this.say('Карточка обновляется. Дождитесь новой версии и ответьте на неё.');
      return true;
    }
    const text = message.text?.trim();
    const limit = REPLY_LIMITS[review.store];
    if (!text || text.length > limit) {
      await this.say(`Нужен текстовый ответ от 1 до ${limit} символов для ${STORE_NAMES[review.store]}.`, {
        reply_parameters: { message_id: message.message_id },
      });
      return true;
    }
    const id = crypto.randomUUID().replace(/-/g, '').slice(0, 24);
    const draft = {
      id,
      hash,
      card: review.cardMessage,
      text,
      author: from.id,
      createdAt: Date.now(),
      version: reviewVersion(review),
      previousResponse: review.response,
      status: 'draft',
    };
    const preview = await this.say(
      `Предпросмотр · ${STORE_NAMES[review.store]}\nОтзыв: ${(review.author || 'Аноним').slice(0, 100)} · ${review.rating}⭐\n\n${text}\n\n${review.response ? 'Этот текст заменит текущий ответ.' : 'Ответ будет публичным от имени разработчика.'}\nПодтвердить может автор этого ответа. Черновик действует 24 часа.`,
      {
        parse_mode: undefined,
        reply_parameters: { message_id: review.cardMessage },
        reply_markup: {
          inline_keyboard: [
            [
              { text: 'Опубликовать', callback_data: 'rv:p:' + id },
              { text: 'Отменить', callback_data: 'rv:x:' + id },
            ],
          ],
        },
      },
    );
    if (!Number.isSafeInteger(preview.message_id) || preview.message_id < 1) throw new Error('missing_preview');
    draft.previewMessage = preview.message_id;
    await this.state.storage.put({ ['d:' + id]: draft, [key]: Date.now() });
    return true;
  }
  async answer(callback, text) {
    // An expired Telegram spinner must not undo a persisted decision.
    return this.tg('answerCallbackQuery', { callback_query_id: callback.id, text, show_alert: false }).catch(
      () => {},
    );
  }
  async finish(draft, text) {
    await this.tg('editMessageText', {
      message_id: draft.previewMessage,
      text,
      parse_mode: 'HTML',
      reply_markup: { inline_keyboard: [] },
    });
  }
  async confirm(callback) {
    const match = /^rv:([px]):([a-f0-9]{24})$/.exec(callback.data || '');
    if (!match) {
      await this.answer(callback, 'Неизвестное действие.');
      return true;
    }
    const draft = await this.state.storage.get('d:' + match[2]);
    if (!draft || draft.author !== callback.from.id || draft.previewMessage !== callback.message.message_id) {
      await this.answer(callback, 'Подтвердить может только автор этого ответа.');
      return true;
    }
    if (draft.status !== 'draft') {
      await this.answer(callback, 'Этот черновик уже обработан. Повторной отправки не будет.');
      return true;
    }
    if (Date.now() - draft.createdAt > 86400000) {
      draft.status = 'expired';
      await this.state.storage.put('d:' + draft.id, draft);
      await this.answer(callback, 'Черновик устарел. Ответьте на карточку заново.');
      return true;
    }
    if (match[1] === 'x') {
      draft.status = 'cancelled';
      await this.state.storage.put('d:' + draft.id, draft);
      await this.answer(callback, 'Публикация отменена.');
      await this.finish(draft, 'Ответ отменён. В магазин ничего не отправлено.');
      return true;
    }
    await this.answer(callback, 'Проверяю отзыв и отправляю ответ…');
    let review = await this.state.storage.get('r:' + draft.hash);
    if (
      !review ||
      review.cardMessage !== draft.card ||
      reviewVersion(review) !== draft.version ||
      review.response !== draft.previousResponse
    ) {
      draft.status = 'stale';
      await this.state.storage.put('d:' + draft.id, draft);
      await this.finish(draft, 'Карточка изменилась. Ответьте заново на последний отзыв.');
      return true;
    }
    let fresh;
    try {
      fresh = await this.stores.get(review);
    } catch {
      await this.say(
        'Не удалось проверить актуальность отзыва. Ответ не отправлен. Попробуйте подтвердить позже.',
      );
      return true;
    }
    if (reviewVersion(fresh) !== draft.version || fresh.response !== draft.previousResponse) {
      draft.status = 'stale';
      await this.state.storage.put('d:' + draft.id, draft);
      review = { ...review, ...fresh };
      await this.state.storage.put({
        ['r:' + draft.hash]: review,
        ['out:' + draft.hash]: { hash: draft.hash, changed: true },
      });
      await this.wake();
      await this.finish(
        draft,
        'Отзыв или ответ изменился после создания черновика. Публикация остановлена. Проверьте обновлённую карточку и ответьте заново.',
      );
      return true;
    }
    // Persist intent before the public write. Never blindly retry a timed-out
    // write: reconcile by reading the actual response after an ambiguous result.
    draft.status = 'publishing';
    await this.state.storage.put('d:' + draft.id, draft);
    try {
      const responseStatus = await this.stores.publish(fresh, draft.text);
      review = { ...review, responseStatus, response: draft.text };
      draft.status = 'published';
      await this.state.storage.put({
        ['r:' + draft.hash]: review,
        ['d:' + draft.id]: draft,
        ['out:' + draft.hash]: { hash: draft.hash, refresh: true },
      });
      await this.wake();
      await this.finish(
        draft,
        `<b>Ответ принят · ${STORE_NAMES[review.store]}</b>\n${escape(statusName(review.responseStatus))}\n\n${excerpt(draft.text, 3200)}`,
      );
    } catch (error) {
      if (draft.status === 'published') return true; // Telegram failure after successful write.
      draft.status =
        error.status >= 400 && error.status < 500 && ![408, 429].includes(error.status) ? 'failed' : 'unknown';
      await this.state.storage.put('d:' + draft.id, draft);
      await this.finish(
        draft,
        draft.status === 'failed'
          ? `Магазин отклонил ответ (HTTP ${error.status}). Исправьте текст или доступ и создайте новый черновик.`
          : 'Результат отправки пока неизвестен. Автоматически повторять публикацию не будем. Проверьте ответ в магазине перед новой отправкой.',
      );
    }
    return true;
  }
}
