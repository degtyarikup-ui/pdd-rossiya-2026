import { metadataFields } from './attribution.js';
import { premiumBanner, premiumContextLines, premiumDate } from './premium_message.js';
import { accountLookupCode } from './user_auth.js';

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
