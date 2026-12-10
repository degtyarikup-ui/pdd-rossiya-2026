import { boundedJson, equal } from './request_security.js';

const STATE_KEY = 'pdd:vps:monitor:v1';
export const VPS_SNAPSHOT_KEY = 'pdd:vps:snapshot:v1';
const MAX_AGE = 7 * 60000;
const LABELS = {
  nginx: 'Nginx остановлен',
  site: 'Страница политики возвратов не открывается',
  payment_api: 'API СБП не отвечает',
  payments_disabled: 'API сообщает, что СБП недоступна',
  sync: 'Автообновление сайта завершилось с ошибкой',
  disk: 'Диск заполнен на 85% или больше',
  certificate: 'До окончания сертификата меньше 14 дней или таймер продления отключён',
  stale: 'VPS перестал присылать результаты проверок',
};
const LOCAL_CHECKS = new Set(['nginx', 'site', 'payment_api', 'payments_disabled', 'sync', 'disk', 'certificate']);

const currencies = new Set(['RUR', 'RUB', 'USD', 'EUR', 'BYN', 'KZT']);
const validInvoice = row => Number.isSafeInteger(row?.id) && /^\d+$/.test(String(row.service_id))
  && /^[1-9]\d{3}-\d{2}-\d{2}$/.test(row.paid_date || '') && Number.isFinite(row.amount_total)
  && row.amount_total > 0 && row.status === 1 && row.type === 'Services' && currencies.has(row.curr);
const validBalance = (balance, now) => Number.isSafeInteger(balance?.updatedAt) && balance.updatedAt <= now + 60000
  && Number.isFinite(balance.amount) && currencies.has(balance.currency);

export async function receiveVpsSnapshot(request, env, now = Date.now()) {
  if (request.method !== 'POST' || !env.PDD_VPS_HEALTH_PASSWORD || !env.SITE_GATEWAY_IP || !env.INSTALLS
    || request.headers.get('cf-connecting-ip') !== env.SITE_GATEWAY_IP
    || !equal(request.headers.get('authorization'), 'Bearer ' + env.PDD_VPS_HEALTH_PASSWORD)) return new Response(null, { status: 404 });

  const body = await boundedJson(request, 32000);
  const updatedAt = body.updatedAt;
  if (!Number.isSafeInteger(updatedAt) || updatedAt > now + 60000 || now - updatedAt > MAX_AGE
    || !Array.isArray(body.failures) || body.failures.length > LOCAL_CHECKS.size
    || body.failures.some(check => !LOCAL_CHECKS.has(check))) return new Response(null, { status: 400 });
  const billing = body.billing;
  if (billing != null && (!Number.isSafeInteger(billing.updatedAt) || billing.updatedAt > now + 60000
    || !Array.isArray(billing.invoices) || billing.invoices.length > 100
    || billing.invoices.some(row => !validInvoice(row) || String(row.service_id) !== env.PDD_MNOGOWEB_SERVICE_ID)
    || (billing.balance != null && !validBalance(billing.balance, now)))) {
    return new Response(null, { status: 400 });
  }
  await env.INSTALLS.put(VPS_SNAPSHOT_KEY, JSON.stringify({
    updatedAt,
    failures: [...new Set(body.failures)].sort(),
    billing: billing ? {
      updatedAt: billing.updatedAt,
      invoices: billing.invoices.map(({ id, paid_date, amount_total, curr }) => ({ id, paid_date, amount_total, curr })),
      ...(billing.balance ? { balance: {
        updatedAt: billing.balance.updatedAt, amount: billing.balance.amount, currency: billing.balance.currency,
      } } : {}),
    } : null,
  }));
  return new Response(null, { status: 204 });
}

export async function monitorVps(env, notify, now = Date.now()) {
  if (!env.PDD_VPS_HEALTH_PASSWORD || !env.BOT_TOKEN || !env.CHAT_ID || !env.INSTALLS) return;

  const [previous, snapshot] = await Promise.all([
    env.INSTALLS.get(STATE_KEY, 'json'),
    env.INSTALLS.get(VPS_SNAPSHOT_KEY, 'json'),
  ]);
  const checks = snapshot && now - snapshot.updatedAt <= MAX_AGE ? snapshot.failures : ['stale'];
  const send = async (text, key) => {
    const response = await notify(text, key, { topic: 'errors' });
    if (!response.ok) throw new Error('VPS notification unavailable');
  };
  const save = state => env.INSTALLS.put(STATE_KEY, JSON.stringify(state));

  if (!checks.length) {
    if (previous?.alerted) {
      await send('🟢 <b>VPS ПДД восстановился</b>\nСайт и API прошли проверку.', 'pdd-vps-recovered:' + previous.since);
    } else if (!previous?.ready) {
      await send('🟢 <b>Мониторинг VPS ПДД подключён</b>\nСайт и API доступны. Проверки каждые 5 минут.', 'pdd-vps-monitor-enabled');
    }
    if (previous?.since || !previous?.ready) await save({ ready: true });
    return;
  }

  if (previous?.alerted) return;
  const signature = checks.join(',');
  if (previous?.signature !== signature || now - previous.since > 12 * 60000) {
    await save({ ready: previous?.ready === true, signature, since: now });
    return;
  }
  if (now - previous.since < 3 * 60000) return;

  await send('🔴 <b>Проблема на VPS ПДД</b>\n' + checks.map(check => '• ' + LABELS[check]).join('\n'), 'pdd-vps-alert:' + previous.since);
  await save({ ...previous, alerted: true });
}
