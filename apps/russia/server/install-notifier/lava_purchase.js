import { metadataFields } from './attribution.js';
import { premiumBanner, premiumContextLines, premiumDate } from './premium_message.js';
import { accountLookupCode, tokenHash } from './user_auth.js';

const plans = {
  MONTHLY: ['monthly', '1 месяц'],
  PERIOD_90_DAYS: ['threeMonths', '3 месяца'],
  PERIOD_180_DAYS: ['sixMonths', '6 месяцев'],
};

// Only retain fields used in the purchase notice. A later login may change
// the platform, and a recurring charge has no new checkout device.
export function lavaCheckoutContext(platform, user) {
  if (!['android', 'ios', 'web'].includes(platform)) return {};
  if (user.platform !== platform) return { platform };
  const { device, os, locale, installStore, marketingSource, marketingCampaign, marketingMedium } = metadataFields(user);
  return { platform, device, os, locale, installStore, marketingSource, marketingCampaign, marketingMedium,
    appVersion: String(user.appVersion || '').slice(0, 40), metadataSource: 'profile' };
}

function esc(value) {
  const clean = String(value ?? '').replace(/[\u0000-\u001f\u007f\u2028-\u202e]/g, ' ').trim();
  const html = clean.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
  // Keep each field bounded even for highly escaped user input.
  return html.length <= 300 ? html : '…';
}

// One outbox item per newly awarded ledger entry. No Telegram I/O here.
export async function lavaPurchaseEffect(user, order, charge) {
  const renewal = charge.id !== order.contract;
  const [tier, title] = plans[order.period];
  const usd = order.currency === 'USD';
  const price = order.amount.toLocaleString('ru-RU', {
    minimumFractionDigits: usd ? 2 : 0, maximumFractionDigits: 2,
  }) + (usd ? ' $' : ' ₽');
  const code = await accountLookupCode(user.id);
  const context = order.context || (order.mobileCard ? {} : { platform: 'web' });
  const text = [
    premiumBanner(tier, renewal),
    '<b>' + (renewal ? 'Автопродление Premium' : 'Покупка Premium') + '</b> (Lava.top)', '',
    '• <b>Тариф:</b> ' + title + ' • <b>' + price + '</b>',
    '• <b>Пользователь:</b> ' + (esc(user.name) || 'Без имени'),
    code ? '• <b>Код аккаунта:</b> <code>' + esc(code) + '</code>' : null,
    '• <b>Email:</b> ' + (esc(user.email) || 'Не указан'),
    '• <b>Оплата:</b> Lava.top · ' + (usd ? 'USD' : 'RUB'),
    '• <b>Автопродление:</b> ' + (order.renewing ? 'включено' : 'отключено'), '',
    ...premiumContextLines(context, esc),
    context.metadataSource === 'profile' ? '• <b>Данные устройства:</b> из профиля при оформлении' : null,
    '• <b>ID аккаунта:</b> <code>' + esc(user.id) + '</code>',
    '• <b>Действует до (Lava.top):</b> ' + premiumDate(order.expiresAt), '',
    '• <b>Чек:</b> ' + (esc(order.email) || 'Не указан'),
    '• <b>Заказ:</b> <code>' + esc(order.reference) + '</code>',
    '• <b>Транзакция:</b> <code>' + esc(charge.id) + '</code>',
    '', '🕓 ' + premiumDate(charge.datetime),
  ].filter(line => line !== null).join('\n');
  return { kind: 'telegram', options: { topic: 'purchases' }, dedupKey: 'lava_paid:' + charge.id, text };
}

// Only a verified transition or a successful DELETE reaches this outbox.
// No Telegram I/O or raw payment identifiers, even in the deduplication key.
export async function recordLavaRenewalChange(env, order, reason) {
  if (!canNotify(env)) return;
  const title = {
    request: '🔕 Автопродление Lava.top отключено по запросу через ПДД',
    external: '🔕 Автопродление отключено по данным Lava.top',
    deletion: '🔕 Автопродление Lava.top отключено при удалении аккаунта',
    failed: '⚠️ Не удалось продлить подписку Lava.top',
    terminated: 'Подписка прекращена по данным Lava.top',
  }[reason];
  try {
    const code = reason === 'deletion' ? null : await accountLookupCode(env.__ACCOUNT_ID);
    const text = [
      '<b>' + title + '</b>',
      code && 'Код аккаунта <code>' + code + '</code>',
      plans[order.period] && 'Тариф на ' + plans[order.period][1],
      order.expiresAt && 'Оплаченный период до ' + premiumDate(order.expiresAt),
    ].filter(Boolean).join('\n');
    const dedupKey = 'lava_renewal_change:' + await tokenHash(order.contract);
    env.__DURABLE_EFFECTS.push({ kind: 'telegram', options: { topic: 'subscriptions' }, dedupKey, text });
  } catch {
    // Formatting a notice must never invalidate a provider-confirmed change.
    console.warn('lava_renewal_notice_unavailable');
  }
}

function canNotify(env) {
  return env.__DURABLE_EFFECTS && env.TELEGRAM && env.BOT_TOKEN && env.CHAT_ID;
}

function enqueueAlert(env, key, text) {
  env.__DURABLE_EFFECTS.push({ kind: 'telegram', options: { topic: 'errors' }, dedupKey: 'lava_alert:' + key, text });
}

// These technical failures reach the client as "creating" or a generic refusal.
// Deduplicate across accounts in the shared queue, without including buyer data.
export function recordLavaInvoiceError(env, error) {
  if (!canNotify(env)) return;
  const key = error.code >= 500 && error.code < 600 ? '5xx' : error.code || error.reason;
  const reason = {
    401: 'Проверьте API-ключ Lava.top (HTTP 401).',
    403: 'Проверьте права API-ключа Lava.top (HTTP 403).',
    429: 'Lava.top ограничила частоту запросов (HTTP 429).',
    '5xx': 'Сбой на стороне Lava.top (HTTP ' + error.code + ').',
    timeout: 'Истекло время ожидания ответа Lava.top.',
    network: 'Нет связи с Lava.top.',
    invoice_id: 'В ответе нет корректного номера счёта.',
    invalid_response: 'Не удалось прочитать ответ Lava.top.',
    payment_url: 'В ответе нет допустимой ссылки на оплату.',
    invoice_amount: 'Сумма или валюта счёта расходится с тарифом.',
  }[key];
  if (reason) enqueueAlert(env, 'invoice:' + key + ':' + Math.floor(Date.now() / 1800000),
    '⚠️ <b>Не удалось подготовить счёт Lava.top</b>\n' + reason);
}

// Alert state lives only on the private Lava document and is committed with
// the outbox. A historical failure count alone cannot produce a recovery.
export function recordLavaSyncFailure(env, order, error) {
  if (!canNotify(env) || order.failures !== 3 || order.syncAlert) return;
  order.syncAlert = crypto.randomUUID();
  const stage = order.deleting ? 'отключение продления при удалении аккаунта' : 'сверка оплаты и подписки';
  const reason = error.code ? 'HTTP ' + error.code : error.reason === 'timeout' ? 'таймаут'
    : error.reason === 'network' ? 'ошибка сети' : 'данные не прошли проверку';
  enqueueAlert(env, 'sync:' + order.syncAlert, '⚠️ <b>Три сбоя сверки Lava.top подряд</b>\n' +
    'Этап — ' + stage + '. Последняя ошибка — ' + reason + '.\nПроверка ' + order.syncAlert.slice(0, 8));
}

export function recordLavaSyncRecovery(env, order) {
  if (typeof order.syncAlert !== 'string' || !/^[a-f0-9-]{36}$/.test(order.syncAlert)) return;
  if (canNotify(env)) enqueueAlert(env, 'recovered:' + order.syncAlert,
    '✅ <b>Сверка Lava.top снова работает</b>\nПроверка ' + order.syncAlert.slice(0, 8));
  delete order.syncAlert;
}
