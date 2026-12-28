import { privatePushTopic } from './notification_identity.js';
import { accountLookupCode, tokenHash } from './user_auth.js';
import { boundedJson, abuseBudget } from './request_security.js';
import { reportIncident, errorCode, markIncidentReported } from './diagnostics.js';
// Оплата премиума на сайте: СБП через агрегатора Platega (docs.platega.io).
// Покупка периода — разовая, без автопродления; срок начисляется через
// extendEntitlement (источник `web`) и работает на всех платформах, где
// человек вошёл тем же аккаунтом.
//
// Пока у воркера нет секретов PLATEGA_MERCHANT_ID и PLATEGA_SECRET, оплата
// выключена: веб-пейвол показывает заглушку «СБП скоро» и только
// записывает намерение оплатить (аккаунт, тариф, почта для чека) — этого
// требует банк при согласовании. С секретами тот же запрос создаёт платёж
// и возвращает ссылку на платёжную форму; приложение менять не нужно.
//
// Доступ выдаётся только по статусу, полученному у Platega напрямую
// (GET /transaction/{id}), — не по телу уведомления и не по возврату
// клиента на сайт. Повторное подтверждение того же заказа ничего не
// добавляет: заказ отмечается в user.webPayments.

import { premiumBanner, premiumContextLines, premiumDate, premiumPurchaseEntryLine } from './premium_message.js';
import { premiumPurchaseEvent } from './premium_analytics.js';
import { metadataFields } from './attribution.js';
import { putUserRecord } from './user_store.js';
import { entitlementsOf, extendEntitlement, setEntitlement } from './entitlements.js';

import { WEB_TARIFFS, quotedWebTariff, redirectAndroidSbp } from './premium_offers.js';
export { WEB_TARIFFS };

const PLATEGA_API = 'https://app.platega.io';
const PLATEGA_METHODS = { sbp: 2 }; // 2 — СБП (QR и оплата из приложения банка)
// Куда Platega возвращает человека после оплаты: веб-версия приложения РФ.
// Адрес фиксирован на сервере — клиент не может подставить свой.
export const PAY_RETURN_URL = 'https://pdd-drive.app/app/';
// Для приложения Android: после оплаты человек попадает на нейтральную
// страницу «вернитесь в приложение» — веб-версия в браузере ему не нужна.
export const PAY_DONE_URL = 'https://pdd-drive.app/pay-done/';

const EMAIL_RE = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,24}$/;
const ORDER_RE = /^[0-9a-f-]{36}$/;
const NOTICE_CAMPAIGN_RE = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/;
// Повтор того же выбора в течение этого времени не пишется заново, а
// неоплаченный платёж переиспользуется (форма Platega живёт 15 минут).
const REPEAT_MS = 10 * 60 * 1000;
const DAY_MS = 86400000;

export class PaymentError extends Error {
  constructor(code, status = 503, diagnostic = {}) {
    super(code); this.status = status;
    this.diagnosticCode = diagnostic.code;
    this.providerStatus = diagnostic.status;
    this.providerOperation = diagnostic.operation;
  }
}

export function webPaymentsLive(env) {
  return Boolean(env.PLATEGA_MERCHANT_ID && env.PLATEGA_SECRET);
}

function safeEquals(a, b) {
  const x = new TextEncoder().encode(String(a || '')), y = new TextEncoder().encode(String(b || ''));
  let diff = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) diff |= (x[i] || 0) ^ (y[i] || 0);
  return diff === 0 && x.length > 0;
}

function interruptedFetch(error) {
  if (['AbortError', 'TimeoutError'].includes(error?.name) || error?.retryable === false) return false;
  const code = error?.cause?.code || error?.code;
  if (code) return ['ECONNRESET', 'EAI_AGAIN', 'EPIPE', 'UND_ERR_SOCKET'].includes(code);
  const message = error?.message || '';
  return !/time(?:d)?\s*out|abort|certificate|\b(?:tls|ssl)\b/i.test(message) &&
    /\b(network(?:error)?|fetch failed|failed to fetch|connection (?:lost|closed|reset)|disconnected|socket hang up)\b/i.test(message);
}

async function platega(env, path, body, operation = body ? 'create' : 'status', probe) {
  let response;
  try {
    const url = (env.PLATEGA_API || PLATEGA_API) + path;
    const init = {
      method: body ? 'POST' : 'GET',
      headers: { 'content-type': 'application/json', 'X-MerchantId': env.PLATEGA_MERCHANT_ID, 'X-Secret': env.PLATEGA_SECRET },
      ...(body ? { body: JSON.stringify(body) } : {}),
      // The Android checkout waits 30s for the whole request, including the account checkpoint.
      signal: AbortSignal.timeout(operation === 'create' ? 20000 : 7000),
      // workerd supports manual/follow. Never forward merchant credentials on a redirect.
      redirect: 'manual',
    };
    const started = Date.now();
    try {
      response = await fetch(url, init);
    } catch (error) {
      // Only the private scheduled status GET can retry a quick disconnect.
      // Share the original deadline. Never retry HTTP errors, body parsing,
      // account work, callbacks, or either of the provider POSTs.
      if (!probe?.allowRetry || init.method !== 'GET' || operation !== 'status' ||
          init.signal.aborted || Date.now() - started >= 2000 || !interruptedFetch(error)) throw error;
      await new Promise(resolve => setTimeout(resolve, 100));
      if (init.signal.aborted) throw error;
      probe.retried = true;
      response = await fetch(url, init);
    }
  } catch (error) {
    const code = ['AbortError', 'TimeoutError'].includes(error?.name) ? 'payment_provider_timeout' : 'payment_provider_unavailable';
    throw new PaymentError('payment provider unavailable', 503, { code, operation });
  }
  let data = null;
  try { data = await response.json(); } catch (error) {
    if (response.ok && ['AbortError', 'TimeoutError'].includes(error?.name)) {
      throw new PaymentError('payment provider unavailable', 503, { code: 'payment_provider_timeout', operation });
    }
  }
  if (response.status === 404) throw new PaymentError('transaction not found', 404, { code: 'payment_transaction_not_found', status: response.status, operation });
  if (!response.ok) {
    const code = [401, 403].includes(response.status) ? 'payment_provider_auth'
      : response.status === 429 ? 'payment_provider_rate_limited'
      : response.status >= 500 ? 'payment_provider_unavailable' : 'payment_provider_rejected';
    throw new PaymentError('payment provider error', 503, { code, status: response.status, operation });
  }
  if (!data || typeof data !== 'object' || Array.isArray(data) !== (operation === 'lookup')) {
    throw new PaymentError('payment provider error', 503, { code: 'payment_provider_invalid_response', operation });
  }
  return data;
}

export async function readPaymentTransaction(env, txId, probe) {
  const tx = await platega(env, '/transaction/' + encodeURIComponent(txId), null, 'status', probe);
  if (probe) {
    // A malformed/unknown status cannot count as a clean recovery.
    const status = typeof tx.status === 'string' ? tx.status.toUpperCase() : '';
    probe.checked = ['PENDING', 'CONFIRMED', 'CANCELED', 'FAILED', 'CHARGEBACKED'].includes(status);
    if (!status.trim()) probe.deferred = true;
  }
  return tx;
}

async function reportPaymentFailure(env, operation, error, order, user, response) {
  const account = user || { id: order.userId, name: order.name, email: order.accountEmail, provider: order.provider };
  const reported = await reportIncident(env, {
    category: 'purchase', operation, provider: 'platega', userId: account.id, user: account,
    code: error instanceof PaymentError ? error.diagnosticCode || 'payment_provider_error' : errorCode(error),
    status: response?.status >= 400 ? response.status : null,
    payment: { orderId: order.orderId, txId: order.txId, tier: order.tier, amountRub: order.amount ?? order.priceRub,
      method: order.method, client: order.client, providerOperation: error?.providerOperation, providerStatus: error?.providerStatus },
  });
  return response && reported ? markIncidentReported(response) : response;
}

async function readJson(env, key) {
  const raw = await env.INSTALLS.get(key);
  if (!raw) return null;
  try { return JSON.parse(raw); } catch (_) { return null; }
}

// Snapshot at checkout: account metadata can later change on another device.
function paymentContext(body, user) {
  const platform = ['android', 'web'].includes(body.client) ? body.client : null;
  const supplied = body.platform === platform;
  const fallback = user.platform === platform;
  const metadata = supplied ? body : fallback ? user : {};
  const version = supplied ? body.version || body.appVersion : metadata.appVersion;
  return { ...metadataFields(metadata), platform,
    appVersion: typeof version === 'string' ? version.slice(0, 40) : '',
    metadataSource: supplied ? 'checkout' : fallback ? 'profile' : 'unknown' };
}

export function buildSbpPurchaseMessage(order, expiresAt, esc, renewal = false) {
  const context = order.context || {};
  const platform = order.context ? context.platform : order.client;
  return [
    premiumBanner(order.tier, renewal), '<b>Покупка Premium</b> (СБП)', '',
    `• <b>Тариф:</b> ${esc(WEB_TARIFFS[order.tier]?.title || order.tier)} • <b>${esc(String(order.amount))} ₽</b>`,
    `• <b>Пользователь:</b> ${esc(order.name || 'Без имени')}`,
    order.accountCode ? `• <b>Код аккаунта:</b> <code>${esc(order.accountCode)}</code>` : null,
    `• <b>Email:</b> ${esc(order.accountEmail || 'Не указан')}`,
    '• <b>Оплата:</b> СБП · Platega', '• <b>Автопродление:</b> нет', '',
    NOTICE_CAMPAIGN_RE.test(order.noticeCampaignId || '')
      ? `• <b>Переход к оплате:</b> из баннера / уведомления · <code>${esc(order.noticeCampaignId)}</code>` : null,
    premiumPurchaseEntryLine(context.purchaseEntry),
    ...premiumContextLines({ ...context, platform }, esc),
    context.metadataSource === 'profile' ? '• <b>Данные устройства:</b> из последнего профиля на момент создания заказа' : null,
    `• <b>ID аккаунта:</b> <code>${esc(order.userId)}</code>`,
    `• <b>Действует до (СБП):</b> ${premiumDate(expiresAt)}`, '',
    `• <b>Чек:</b> ${esc(order.email || 'Не указан')}`,
    `• <b>Заказ:</b> <code>${esc(order.orderId)}</code>`,
    `• <b>Транзакция:</b> <code>${esc(order.txId || 'Не указана')}</code>`,
    '', `🕓 ${premiumDate(order.confirmedAt)}`,
  ].filter(line => line !== null).join('\n');
}

async function canOpenLava(env, user, body) {
  if (!['google', 'apple', 'yandex', 'telegram'].includes(user.provider) ||
      !await redirectAndroidSbp(env, body)) return false;
  const profile = await readJson(env, 'user:' + user.id);
  if (profile?.id !== user.id) return false;
  // Lava cannot extend an existing prepaid term. Keep the original one-off
  // extension, which adds time after the current expiry.
  const prepaid = entitlementsOf(profile).web;
  return !prepaid || Date.parse(prepaid.expiresAt) <= Date.now();
}

// The old Android dialog opens any returned HTTPS link. Only an issued
// one-off payment has an order ID for that dialog to remember.
export async function handlePayIntent(request, env, user, deps) {
  const { jsonResponse, sendTelegram, esc } = deps;
  let body;
  try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
  const email = String(body?.email || '').trim().toLowerCase();
  const tier = body?.tier;
  const method = body?.method;
  if (!EMAIL_RE.test(email)) return jsonResponse({ error: 'invalid email' }, 400);
  if (typeof tier !== 'string' || !Object.hasOwn(WEB_TARIFFS, tier) || method !== 'sbp') return jsonResponse({ error: 'invalid tariff' }, 400);
  if (!env.INSTALLS) return jsonResponse({ error: 'storage unavailable' }, 503);

  const { tariff, error } = await quotedWebTariff(env, body, jsonResponse);
  if (error) return error;
  const quoteInfo = body.catalogVersion === 1 ? { catalogVersion: 1 } : {};

  // С какого клиента платят: от этого зависит, куда вернуть человека.
  const client = body.client === 'android' ? 'android' : 'web';
  const checkout = client === 'web' && body.checkout === 'sbp';
  const attribution = checkout && typeof body.noticeCampaignId === 'string' &&
    NOTICE_CAMPAIGN_RE.test(body.noticeCampaignId)
    ? { noticeCampaignId: body.noticeCampaignId } : {};
  const live = webPaymentsLive(env);
  const key = 'pay_intent:' + user.id;
  const previous = await readJson(env, key);
  const now = Date.now();
  const repeat = previous && previous.email === email && previous.tier === tier && previous.method === method &&
    previous.priceRub === tariff.priceRub && now - Date.parse(previous.at) < REPEAT_MS;
  if (repeat && !live) return jsonResponse({ ok: true, available: false });
  if (previous?.lastOrder?.orderId) {
    let reserved = await readJson(env, 'pay_order:' + previous.lastOrder.orderId);
    if (reserved && ['creating', 'creation_unknown'].includes(reserved.status)) {
      if (live && reserved.userId === user.id && now - Date.parse(reserved.createdAt) >= 20 * 60000) {
        try { reserved = await refreshPaymentOrder(env, reserved, deps); }
        catch { return jsonResponse({ error: 'payment status unavailable' }, 503); }
      }
      // A repeat tap can open a fresh checkout only after verified cancellation.
      if (!['failed', 'canceled'].includes(reserved.status)) {
        const info = { order: reserved.orderId, status: reserved.status };
        if (reserved.status === 'creating') return jsonResponse({ ...info, error: 'payment creation pending', code: 'payment_creation_pending' }, 503);
        if (reserved.status === 'creation_unknown') return jsonResponse({ ...info, error: 'payment creation requires review', code: 'payment_creation_unknown' }, 409);
        return jsonResponse({ ...info, error: 'pending_order', code: 'pending_order', tier: reserved.tier, amount: reserved.amount }, 409);
      }
    }
    if (live && reserved?.userId === user.id && reserved.status === 'pending') {
      const versioned = body.catalogVersion === 1 || reserved.catalogVersion === 1;
      if (versioned && now - Date.parse(reserved.createdAt) >= REPEAT_MS) {
        // An old Android client cannot resolve a cross-device 409. Verify an aged
        // reservation so an expired provider form never blocks a fresh legacy order.
        try { await settleOrder(env, reserved, deps); }
        catch { return jsonResponse({ error: 'payment status unavailable' }, 503); }
      }
      if (versioned && !['failed', 'canceled'].includes(reserved.status) &&
          (reserved.status !== 'pending' || reserved.tier !== tier || reserved.amount !== tariff.priceRub ||
           reserved.client !== client || reserved.email !== email)) {
        return jsonResponse({ error: 'pending_order', code: 'pending_order', order: reserved.orderId,
          tier: reserved.tier, amount: reserved.amount, status: reserved.status }, 409);
      }
      if (reserved.status === 'pending' && typeof reserved.url === 'string' && reserved.url.startsWith('https://') &&
          (versioned || checkout || (repeat && previous.lastOrder.tier === tier && previous.lastOrder.client === client))) {
        return jsonResponse({ ok: true, available: true, url: reserved.url, order: reserved.orderId });
      }
    }
  }

  // Resolve pending/ambiguous SBP attempts first. No synthetic order, login
  // token or preselected subscription. Lava requires a fresh quote and consent.
  if (client === 'android' && await canOpenLava(env, user, body)) {
    const salt = crypto.randomUUID().replaceAll('-', '');
    const match = salt + '.' + await tokenHash(salt + ':' + user.id);
    return jsonResponse({ ok: true, available: true,
      url: 'https://pdd-drive.app/lava/#from=android&match=' + match }, 200, { 'Cache-Control': 'no-store' });
  }

  const context = paymentContext(body, user);
  if (body.purchaseEntry === 'onboarding') context.purchaseEntry = 'onboarding';

  const app = typeof body.app === 'string' ? body.app.slice(0, 4) : 'ru';
  const intent = {
    userId: user.id, name: user.name || '', accountEmail: user.email || '', email, tier, method, app, client, context,
    ...quoteInfo, priceRub: tariff.priceRub, at: new Date(now).toISOString(),
    firstAt: previous?.firstAt || new Date(now).toISOString(), count: (previous?.count || 0) + 1,
  };

  let order = null;
  if (live) {
    const orderId = crypto.randomUUID();
    const attempt = { ...intent, orderId };
    const webReturn = request.headers.get('origin') === 'https://pdd-drive.ru' ? 'https://pdd-drive.ru/app/' : PAY_RETURN_URL;
    const checkoutQuery = checkout ? `checkout=sbp&tier=${tier}&` : '';
    const back = client === 'android'
      ? { ok: `${PAY_DONE_URL}?order=${orderId}`, fail: `${PAY_DONE_URL}?order=${orderId}&failed=1` }
      : { ok: `${webReturn}?${checkoutQuery}pay=done&order=${orderId}`, fail: `${webReturn}?${checkoutQuery}pay=failed&order=${orderId}` };
    try {
      if (env.__ACCOUNT_CHECKPOINT) {
        order = { orderId, txId: null, userId: user.id, name: user.name || '', accountEmail: user.email || '', provider: user.provider || null,
          email, tier, days: tariff.days, amount: tariff.priceRub, currency: 'RUB', method, app, client, context, ...quoteInfo, ...attribution, status: 'creating', createdAt: new Date(now).toISOString() };
        intent.lastOrder = { orderId, tier, client };
        await env.INSTALLS.put('pay_order:' + orderId, JSON.stringify(order));
        await env.INSTALLS.put(key, JSON.stringify(intent));
        await env.__ACCOUNT_CHECKPOINT();
      }
      const tx = await platega(env, '/transaction/process', {
        paymentMethod: PLATEGA_METHODS[method],
        paymentDetails: { amount: tariff.priceRub, currency: 'RUB' },
        description: `Премиум «ПДД Россия 2027» — ${tariff.title}`,
        return: back.ok,
        failedUrl: back.fail,
        payload: orderId,
        metadata: { userId: user.id, user_email: email },
      });
      const url = tx.url || tx.redirect;
      if (typeof tx.transactionId !== 'string' || typeof url !== 'string' || !url.startsWith('https://')) {
        throw new PaymentError('payment provider error', 503, { code: 'payment_provider_invalid_response', operation: 'create' });
      }
      attempt.txId = tx.transactionId;
      order = {
        orderId, txId: tx.transactionId, userId: user.id, name: user.name || '', accountEmail: user.email || '',
        provider: user.provider || null, email, tier, days: tariff.days, amount: tariff.priceRub, currency: 'RUB',
        method, app, client, context, ...quoteInfo, ...attribution, status: 'pending', url, createdAt: new Date(now).toISOString(),
      };
      await env.INSTALLS.put('pay_order:' + orderId, JSON.stringify(order));
      await env.INSTALLS.put('pay_tx:' + tx.transactionId, orderId);
      intent.lastOrder = { orderId, url, tier, client };
    } catch (error) {
      if (order?.status === 'creating' && [400, 401, 403, 404, 422].includes(error?.providerStatus)) {
        order.status = 'create_failed';
        await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
        await env.__ACCOUNT_CHECKPOINT?.();
      }
      return reportPaymentFailure(env, 'api.user.pay-intent', error, attempt, user,
        jsonResponse({ error: error instanceof PaymentError ? error.message : 'storage unavailable', ...(order?.status === 'creating' ? { code: 'payment_creation_pending', order: order.orderId, status: order.status } : {}) }, error instanceof PaymentError ? error.status : 503));
    }
  }

  // Сводка в метаданных — список в админке читается одним list() без get.
  try {
    await env.INSTALLS.put(key, JSON.stringify(intent), {
      metadata: { email: email.slice(0, 120), tier, method, app, at: intent.at, count: intent.count, live },
    });
  } catch (error) {
    if (!order) throw error;
    return reportPaymentFailure(env, 'api.user.pay-intent', error, order, user,
      jsonResponse({ error: 'storage unavailable' }, 503));
  }

  if (!live && !previous && env.BOT_TOKEN && env.CHAT_ID) {
    const text = [
      '💳 <b>Хотят оплатить на сайте</b> (СБП ещё не подключена)',
      `👤 ${esc(user.name || 'Без имени')} · ${esc(user.email || user.id)}`,
      `📧 Почта для чека: ${esc(email)}`,
      `📦 ${esc(tariff.title)} — ${tariff.priceRub} ₽`,
    ].join('\n');
    try { await sendTelegram(env, text, 'pay_intent:' + user.id, { topic: 'purchases' }); } catch (_) {}
  }
  return jsonResponse(order
    ? { ok: true, available: true, url: order.url, order: order.orderId }
    : { ok: true, available: false });
}

/**
 * Применяет статус заказа, полученный у Platega. Возвращает заказ.
 * CONFIRMED — начисляет срок один раз, CHARGEBACKED — снимает начисленное.
 */
export async function settleOrder(env, order, deps) {
  // Оплаченный заказ ещё может вернуться возвратом (CHARGEBACKED).
  if (order.status === 'chargebacked' || order.status === 'mismatch') return order;
  if (!order.txId) return order; // Unknown create is never retried as a POST.
  return applyPaymentStatus(env, order, deps, await readPaymentTransaction(env, order.txId, deps?.paymentProbe));
}

async function applyPaymentStatus(env, order, deps, tx) {
  if (order.requirePayload && tx.payload !== order.orderId) throw new PaymentError('payment payload mismatch', 409);
  const status = String(tx.status || '').toUpperCase();
  const details = typeof tx.paymentDetails === 'object' && tx.paymentDetails ? tx.paymentDetails : null;

  if (['creating', 'creation_unknown'].includes(order.status)) await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
  if (status === 'CONFIRMED' && ['pending', 'confirmed', 'creating', 'creation_unknown'].includes(order.status)) {
    // Касса может добавлять покупателю комиссию сверху (99 ₽ → 106,92 ₽ при 8%):
    // принимаем сумму не меньше цены тарифа и не больше цены плюс 15%.
    const paidAmount = Number(details?.amount);
    if (!details || !(paidAmount >= order.amount && paidAmount <= order.amount * 1.15) || String(details.currency).toUpperCase() !== order.currency) {
      order.status = 'mismatch';
      await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
      await notify(env, deps, `⚠️ <b>Оплата СБП: сумма не совпала</b>\nЗаказ ${deps.esc(order.orderId)} · ожидали ${order.amount} ₽`, 'pay_mismatch:' + order.orderId);
      return order;
    }
    const deleted = await readJson(env, 'account_deleted:' + order.userId);
    if (deleted && (!order.createdAt || Date.parse(order.createdAt) <= deleted.at)) {
      order.status = 'requires_refund'; order.supportReason = 'account_deleted';
      order.name = ''; order.accountEmail = '';
      await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
      return order;
    }
    const user = await loadUser(env, order);
    user.webPayments = user.webPayments || {};
    let ledger = await readJson(env, 'payment_ledger:' + order.orderId);
    const paid = user.webPayments[order.orderId];
    const wasConfirmed = order.status === 'confirmed';
    if (!ledger && paid) ledger = { ...paid, awarded: true, expiresAt: entitlementsOf(user).web?.expiresAt || null };
    if (!ledger) {
      if (wasConfirmed) {
        // Repair historic confirmed orders whose KV profile was overwritten.
        // The original confirmation anchors the grant; never add a fresh period
        // today for an old/expired payment whose history cannot be reconstructed.
        const at = Date.parse(order.confirmedAt || order.createdAt);
        if (!Number.isFinite(at)) throw new PaymentError('payment history requires review', 409);
        const expiry = new Date(at + order.days * DAY_MS).toISOString();
        const current = entitlementsOf(user).web;
        if (!current || (current.expiresAt != null && Date.parse(current.expiresAt) < Date.parse(expiry))) setEntitlement(user, 'web', expiry);
        ledger = { awarded: true, legacyReconciled: true, expiresAt: expiry };
      } else {
        const now = Date.now();
        const renewal = Object.values(entitlementsOf(user)).some(entry => Date.parse(entry?.expiresAt) > now);
        extendEntitlement(user, 'web', order.days, now);
        ledger = { awarded: true, renewal, expiresAt: entitlementsOf(user).web?.expiresAt || null };
      }
      ledger = { ...ledger, tier: order.tier, days: order.days, amount: order.amount, txId: order.txId, at: order.confirmedAt || new Date().toISOString() };
    }
    if (!paid) {
      if (ledger.expiresAt && !ledger.reversed) {
        const current = entitlementsOf(user).web;
        if (!current || (current.expiresAt != null && Date.parse(current.expiresAt) < Date.parse(ledger.expiresAt))) setEntitlement(user, 'web', ledger.expiresAt);
      }
      user.webPayments[order.orderId] = { ...ledger };
      user.purchasedAt = ledger.at;
      await putUserRecord(env, user);
    }
    await env.INSTALLS.put('payment_ledger:' + order.orderId, JSON.stringify(ledger));
    order.status = 'confirmed';
    order.confirmedAt = order.confirmedAt || new Date().toISOString();
    await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
    if (wasConfirmed) return order;
    if (order.noticeCampaignId && env.SESSION_SECRET) {
      const identity = await privatePushTopic(env, 'account:' + order.userId);
      await deps.trackStats?.(env, null, { id: `notice:${order.noticeCampaignId}:${identity}:buyer`,
        kind: 'notice', campaignId: order.noticeCampaignId, event: 'buyer' });
    }
    const accountCode = await accountLookupCode(order.userId);
    const message = buildSbpPurchaseMessage({ ...order, accountCode }, ledger.expiresAt, deps.esc, ledger.renewal);
    await notify(env, deps, message, 'pay_paid:' + order.orderId);
    try {
      const ts = Date.parse(order.confirmedAt);
      const platform = (order.context ? order.context.platform : order.client) || 'unknown';
      const event = await premiumPurchaseEvent(env, user, 'web', platform, ts);
      event.premiumPlan = order.tier;
      event.premiumMoney = { milliunits: Math.round(order.amount * 1000), currency: order.currency };
      await deps.trackStats?.(env, null, { id: 'pay_paid:' + order.orderId, kind: 'analytics', ts, event });
    } catch (_) {}
  } else if (status === 'CHARGEBACKED' && order.status === 'confirmed') {
    const user = await loadUser(env, order);
    const paid = await readJson(env, 'payment_ledger:' + order.orderId) || user.webPayments?.[order.orderId];
    if (paid && !paid.reversed) {
      const web = entitlementsOf(user).web;
      if (web?.expiresAt) setEntitlement(user, 'web', new Date(Date.parse(web.expiresAt) - paid.days * DAY_MS).toISOString());
      paid.reversed = new Date().toISOString();
      if (user.webPayments?.[order.orderId]) user.webPayments[order.orderId].reversed = paid.reversed;
      await env.INSTALLS.put('payment_ledger:' + order.orderId, JSON.stringify(paid));
      await putUserRecord(env, user);
    }
    order.status = 'chargebacked';
    await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
    await notify(env, deps, `↩️ <b>Возврат платежа на сайте</b>\n${deps.esc(order.accountEmail || order.userId)} · ${order.amount} ₽ — срок снят`, 'pay_chargeback:' + order.orderId);
  } else if (['CANCELED', 'FAILED'].includes(status) && ['pending', 'creating', 'creation_unknown'].includes(order.status)) {
    order.status = status === 'FAILED' ? 'failed' : 'canceled';
    await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
  }
  return order;
}

async function loadUser(env, order) {
  return await readJson(env, 'user:' + order.userId) || {
    id: order.userId, name: order.name || 'Пользователь', email: order.accountEmail || null,
    provider: order.provider || 'guest', country: 'RU', app: order.app || 'ru', createdAt: new Date().toISOString(),
  };
}

async function notify(env, deps, text, dedupKey) {
  if (!env.BOT_TOKEN || !env.CHAT_ID) return;
  try { await deps.sendTelegram(env, text, dedupKey, { topic: 'purchases' }); } catch (_) {}
}

/**
 * POST /api/pay/platega/callback — уведомление Platega о смене статуса.
 * Проверяется по заголовкам X-MerchantId/X-Secret; сам статус всё равно
 * перечитывается у Platega. 200 — уведомление принято (иначе Platega
 * повторит его ещё 3 раза через 5 минут).
 */
export async function handlePlategaCallback(request, env, deps) {
  const { jsonResponse } = deps;
  if (!webPaymentsLive(env) || !env.INSTALLS) return jsonResponse({ error: 'payments disabled' }, 503);
  if (!safeEquals(request.headers.get('x-merchantid'), env.PLATEGA_MERCHANT_ID) ||
      !safeEquals(request.headers.get('x-secret'), env.PLATEGA_SECRET)) {
    return jsonResponse({ error: 'unauthorized' }, 401);
  }
  let body;
  try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
  const txId = typeof body?.id === 'string' ? body.id : '';
  const orderId = (env.__ACCOUNT_ID && ORDER_RE.test(request.headers.get('x-account-order') || '') ? request.headers.get('x-account-order') : null) || (typeof body?.payload === 'string' && ORDER_RE.test(body.payload) ? body.payload : null) ||
    (txId ? await env.INSTALLS.get('pay_tx:' + txId) : null);
  const order = orderId ? await readJson(env, 'pay_order:' + orderId) : null;
  // Чужой или неизвестный платёж подтверждаем, чтобы Platega не повторяла.
  if (!order) return jsonResponse({ error: 'payment order not ready' }, 503);
  if (!order.txId && txId && ['creating', 'creation_unknown'].includes(order.status)) {
    order.txId = txId; order.status = 'creation_unknown'; order.requirePayload = true;
    await env.INSTALLS.put('pay_tx:' + txId, order.orderId);
  }
  if (txId && order.txId !== txId) return jsonResponse({ ok: true, ignored: true });
  try {
    await settleOrder(env, order, deps);
  } catch (error) {
    return reportPaymentFailure(env, 'api.pay.platega.callback', error, order, null,
      jsonResponse({ error: error instanceof PaymentError ? error.message : 'storage unavailable' }, error instanceof PaymentError && error.status < 500 ? 200 : 503));
  }
  return jsonResponse({ ok: true });
}

// The merchant export is only a transaction locator. The status endpoint must
// independently return this order's exact payload before we bind the ID.
async function findPaymentTransaction(env, order) {
  const created = Date.parse(order.createdAt);
  if (!Number.isFinite(created)) throw new PaymentError('invalid order timestamp', 409);
  const rows = await platega(env, '/transaction/export/json', {
    from: new Date(created - 60000).toISOString(),
    to: new Date(Math.min(Date.now(), created + 5 * 60000)).toISOString(),
    paymentMethods: ['2'], timeZoneId: 'UTC',
  }, 'lookup');
  const matches = rows.filter(row => row?.payload === order.orderId);
  if (matches.length !== 1 || !ORDER_RE.test(matches[0]?.recordId || '')) {
    throw new PaymentError('no unique provider transaction for order', 409);
  }
  return matches[0].recordId;
}

/** Reconcile an order using the merchant's export or an explicit dashboard reference. */
export async function reconcilePayment(env, userId, body, deps) {
  const orderId = String(body.order || '');
  const supplied = body.txId === undefined ? null : String(body.txId || '').trim();
  if (!ORDER_RE.test(orderId) || (supplied !== null && (!supplied || supplied.length > 128))) throw new PaymentError('invalid payment reference', 400);
  const order = await readJson(env, 'pay_order:' + orderId);
  if (!order || order.userId !== userId) throw new PaymentError('order not found', 404);
  if (supplied === null && !['creating', 'creation_unknown'].includes(order.status)) return order;
  const txId = supplied ?? order.txId ?? await findPaymentTransaction(env, order);
  if (order.txId && order.txId !== txId) throw new PaymentError('payment transaction mismatch', 409);
  const tx = await readPaymentTransaction(env, txId, deps?.paymentProbe);
  if (tx.payload !== orderId) throw new PaymentError('payment payload mismatch', 409);
  order.txId = txId; order.requirePayload = true;
  if (order.status === 'creating') order.status = 'creation_unknown';
  order.reconciledAt = new Date().toISOString();
  await env.INSTALLS.put('pay_tx:' + txId, orderId);
  await env.INSTALLS.put('pay_order:' + orderId, JSON.stringify(order));
  return applyPaymentStatus(env, order, deps, tx);
}

// Used by both customer status checks and the scheduled reconciliation. A missing
// export row is inconclusive. Look again later without creating a new payment.
export async function refreshPaymentOrder(env, order, deps) {
  if (order.txId || !['creating', 'creation_unknown'].includes(order.status)) {
    return settleOrder(env, order, deps);
  }
  // Operations lists only reservations verified to have failed before outbound I/O.
  // Never infer that a request was unsent from its age or an empty provider export.
  if (!order.url && String(env.PLATEGA_VERIFIED_UNSENT_ORDERS || '').split(',').includes(order.orderId)) {
    order.status = 'failed';
    order.failureReason = 'request_not_sent';
    await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
    return order;
  }
  const age = Date.now() - Date.parse(order.createdAt);
  if (age >= 20 * 60000 && order.status === 'creating') {
    order.status = 'creation_unknown';
    await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
  }
  if (age < 60000 || Date.now() < (order.nextLookupAt || 0)) return order;
  order.nextLookupAt = Date.now() + 5 * 60000;
  await env.INSTALLS.put('pay_order:' + order.orderId, JSON.stringify(order));
  try {
    return await reconcilePayment(env, order.userId, { order: order.orderId }, deps);
  } catch (error) {
    if (!(error instanceof PaymentError)) throw error;
    // An empty/ambiguous export is inconclusive, not a provider outage.
    if (deps?.paymentProbe) {
      deps.paymentProbe.checked = false;
      if (error.diagnosticCode) deps.paymentProbe.deferred = true;
    }
    console.warn('Unlinked SBP order lookup deferred', error.diagnosticCode || error.status);
    return order;
  }
}

/**
 * POST /api/user/pay-check {order} — возврат с платёжной формы: если
 * уведомление ещё не пришло, статус перечитывается у Platega.
 */
export async function handlePayCheck(request, env, user, deps) {
  const { jsonResponse } = deps;
  let body;
  try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
  const current = body?.current === true && !body?.order;
  const intent = current ? await readJson(env, 'pay_intent:' + user.id) : null;
  const orderId = String(current ? intent?.lastOrder?.orderId || '' : body?.order || '');
  if (current && !orderId) return jsonResponse({ ok: true, status: 'none' });
  if (!ORDER_RE.test(orderId)) return jsonResponse({ error: 'invalid order' }, 400);
  let order = env.INSTALLS ? await readJson(env, 'pay_order:' + orderId) : null;
  if (!order || order.userId !== user.id) return jsonResponse({ error: 'order not found' }, 404);
  if (current && !['pending', 'creating', 'creation_unknown', 'requires_refund', 'mismatch'].includes(order.status)) {
    return jsonResponse({ ok: true, status: 'none' });
  }
  if (['pending', 'confirmed', 'creating', 'creation_unknown'].includes(order.status) && webPaymentsLive(env)) {
    try { order = await refreshPaymentOrder(env, order, deps); } catch (error) {
      await reportPaymentFailure(env, 'payment.check', error, order, user);
    }
  }
  // A legacy checkout has no way to show a different snapshot price from
  // another device. It can still check settlement and retrieve the Premium term.
  const canResume = body.catalogVersion === 1 || order.catalogVersion !== 1 ||
    (['weekly', 'threeMonths'].includes(order.tier) && order.amount === WEB_TARIFFS[order.tier]?.priceRub);
  return jsonResponse({ ok: true, status: order.status, order: order.orderId,
    ...(body.catalogVersion === 1 ? { tier: order.tier, amount: order.amount } : {}),
    ...(canResume && order.status === 'pending' && typeof order.url === 'string' && order.url.startsWith('https://') ? { url: order.url } : {}) });
}

/**
 * POST /api/pay/lead {email, tier} — выбор тарифа на странице /tarify/
 * лендинга (без входа в аккаунт): заглушка «оплата скоро» и почта для
 * письма о запуске. Одна запись на почту; повтор в течение 10 минут не
 * пишется (бесплатный KV — 1000 записей в сутки).
 */
export async function handlePayLead(request, env, { jsonResponse, sendTelegram, esc }) {
  const body = await boundedJson(request, 8192);
  await abuseBudget(request, env, 'payment-leads', { limit: 5, windowMs: 3600000, globalLimit: 200 });
  const email = String(body?.email || '').trim().toLowerCase();
  const tier = body?.tier;
  // Скрытое поле-ловушка: его заполняют только боты.
  if (body?.website) return jsonResponse({ ok: true, available: webPaymentsLive(env) });
  if (!EMAIL_RE.test(email)) return jsonResponse({ error: 'invalid email' }, 400);
  if (typeof tier !== 'string' || !Object.hasOwn(WEB_TARIFFS, tier)) return jsonResponse({ error: 'invalid tariff' }, 400);
  if (!env.INSTALLS) return jsonResponse({ error: 'storage unavailable' }, 503);
  const { tariff, error } = await quotedWebTariff(env, body, jsonResponse);
  if (error) return error;
  const key = 'pay_lead:' + email.slice(0, 200);
  const previous = await readJson(env, key);
  const now = Date.now();
  if (!(previous && previous.tier === tier && previous.priceRub === tariff.priceRub && now - Date.parse(previous.at) < REPEAT_MS)) {
    const lead = { email, tier, source: 'tarify', priceRub: tariff.priceRub, at: new Date(now).toISOString(),
      firstAt: previous?.firstAt || new Date(now).toISOString(), count: (previous?.count || 0) + 1,
      ipCountry: request.headers.get('cf-ipcountry') || null };
    await env.INSTALLS.put(key, JSON.stringify(lead), {
      metadata: { email: email.slice(0, 120), tier, method: 'sbp', source: 'tarify', at: lead.at, count: lead.count },
    });
    if (!previous && env.BOT_TOKEN && env.CHAT_ID) {
      try {
        await sendTelegram(env, [
          '💳 <b>Хотят оплатить</b> (страница тарифов, СБП ещё не подключена)',
          `📧 ${esc(email)}`,
          `📦 ${esc(tariff.title)} — ${tariff.priceRub} ₽`,
        ].join('\n'), key, { topic: 'purchases' });
      } catch (_) {}
    }
  }
  return jsonResponse({ ok: true, available: webPaymentsLive(env) });
}

/** GET /api/admin/pay-intents — кто выбирал оплату: в веб-версии и на странице тарифов (новые сверху). */
export async function listPayIntents(env) {
  const items = [];
  let cursor;
  do {
    const page = await env.INSTALLS.list({ prefix: 'pay_intent:', cursor });
    for (const key of page.keys) items.push({ userId: key.name.slice('pay_intent:'.length), ...(key.metadata || {}) });
    cursor = page.list_complete ? undefined : page.cursor;
  } while (cursor);
  do {
    const page = await env.INSTALLS.list({ prefix: 'pay_lead:', cursor });
    for (const key of page.keys) items.push({ userId: null, source: 'tarify', ...(key.metadata || {}) });
    cursor = page.list_complete ? undefined : page.cursor;
  } while (cursor);
  items.sort((a, b) => String(b.at || '').localeCompare(String(a.at || '')));
  return items;
}
