import { archiveMnogoweb, VPS_SNAPSHOT_KEY } from './economy_mnogoweb.js';
import { boundedJson, equal, HttpFailure } from './request_security.js';

const STATE_KEY = 'pdd:vps:monitor:v1';
const PUBLIC_API_KEY = 'pdd:vps:public-api:v1';
const API_STATUS = 'https://api.pdd-drive.app/api/pay/status';
export { VPS_SNAPSHOT_KEY };
const MAX_AGE = 7 * 60000;
// A five-minute cron can run a little late. Replaying the same trigger or
// skipping an entire interval must not turn one observation into two.
const MIN_INTERVAL = 3 * 60000;
const MAX_INTERVAL = 8 * 60000;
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
  const snapshot = {
    updatedAt, serviceId: env.PDD_MNOGOWEB_SERVICE_ID,
    failures: [...new Set(body.failures)].sort(),
    billing: billing ? {
      updatedAt: billing.updatedAt,
      invoices: billing.invoices.map(({ id, paid_date, amount_total, curr }) => ({ id, paid_date, amount_total, curr })),
      ...(billing.balance ? { balance: {
        updatedAt: billing.balance.updatedAt, amount: billing.balance.amount, currency: billing.balance.currency,
      } } : {}),
    } : null,
  };
  await env.INSTALLS.put(VPS_SNAPSHOT_KEY, JSON.stringify(snapshot));
  if (snapshot.billing && env.PDD_MNOGOWEB_SERVICE_ID) await archiveMnogoweb(env, snapshot.billing);
  return new Response(null, { status: 204 });
}

const monitoringEnabled = env => env.PDD_VPS_HEALTH_PASSWORD && env.BOT_TOKEN && env.CHAT_ID && env.INSTALLS;

async function sendAlert(notify, text, key) {
  const response = await notify(text, key, { topic: 'errors' });
  if (!response.ok) throw new Error('VPS notification unavailable');
}

async function probePublicApi(fetcher) {
  const signal = AbortSignal.timeout(7000);
  try {
    // The gateway proxies this read-only route back to the Worker. No headers
    // from the incoming request, tokens, payment creation or redirect following.
    const response = await fetcher(API_STATUS, {
      method: 'GET', redirect: 'manual', signal,
      headers: { 'Cache-Control': 'no-cache, no-store', Accept: 'application/json' },
      cf: { cacheTtlByStatus: { '100-599': -1 } },
    });
    if (response.status !== 200) {
      await response.body?.cancel().catch(() => {});
      return 'HTTP ' + response.status;
    }
    const body = await boundedJson(response, 4096);
    // "available" is a payment setting. A disabled method is still a valid
    // API response, already checked separately by the VPS heartbeat.
    return body.ok === true && typeof body.available === 'boolean' ? null : 'неверный формат ответа';
  } catch (error) {
    const code = error?.cause?.code || error?.code;
    if (signal.aborted || error?.name === 'TimeoutError' || code === 'ETIMEDOUT') return 'таймаут';
    if (error instanceof HttpFailure) return 'неверный формат ответа';
    // Cloudflare can also return a generic network failure. Only identify TLS
    // from an explicit handshake/certificate error, never echo raw messages.
    if (/^(?:ERR_TLS_|ERR_SSL_|CERT_|UNABLE_TO_VERIFY_LEAF_SIGNATURE$)/.test(code)
      || /\b(?:TLS|SSL) handshake (?:failed|error)\b/i.test(error?.message)) return 'ошибка TLS';
    return 'ошибка сети';
  }
}

// Independent from the VPS loopback check. This measures the route from
// Cloudflare only, not availability for every mobile network.
export async function monitorPublicApi(env, notify, now = Date.now(), fetcher = fetch) {
  if (!monitoringEnabled(env) || !env.SITE_GATEWAY_IP) return;
  const previous = await env.INSTALLS.get(PUBLIC_API_KEY, 'json');
  if (previous && now - previous.since < MIN_INTERVAL) return;
  const failure = await probePublicApi(fetcher);
  if (!failure) {
    if (!previous) return;
    if (previous.alerted) {
      await sendAlert(notify, '🟢 <b>api.pdd-drive.app снова отвечает</b>\nВнешняя проверка из Cloudflare прошла.',
        'pdd-vps-public-recovered:' + previous.since);
    }
    await env.INSTALLS.delete(PUBLIC_API_KEY);
    return;
  }
  if (previous?.alerted) return;
  if (!previous || now - previous.since > MAX_INTERVAL) {
    await env.INSTALLS.put(PUBLIC_API_KEY, JSON.stringify({ since: now }));
    return;
  }
  await sendAlert(notify, '🔴 <b>Сбой доступа к api.pdd-drive.app</b>\n' +
    'Две внешние проверки из Cloudflare подряд не прошли. Последняя причина — ' + failure + '.\n' +
    'Проверьте запасной адрес через сеть оператора и доступность VPS Mnogoweb.',
    'pdd-vps-public-alert:' + previous.since);
  await env.INSTALLS.put(PUBLIC_API_KEY, JSON.stringify({ since: previous.since, alerted: true }));
}

export async function monitorVps(env, notify, now = Date.now()) {
  if (!monitoringEnabled(env)) return;

  const [previous, snapshot] = await Promise.all([
    env.INSTALLS.get(STATE_KEY, 'json'),
    env.INSTALLS.get(VPS_SNAPSHOT_KEY, 'json'),
  ]);
  const fresh = snapshot && now - snapshot.updatedAt <= MAX_AGE;
  const checks = fresh ? snapshot.failures : ['stale'];
  // Two cron runs may see the same snapshot, or a lagging KV replica.
  // Missing heartbeats are measured by cron time, not snapshot time.
  if (fresh && previous?.sampleAt >= snapshot.updatedAt) return;
  const save = state => env.INSTALLS.put(STATE_KEY, JSON.stringify(state));

  if (!checks.length) {
    if (previous?.alerted) {
      await sendAlert(notify, '🟢 <b>VPS ПДД восстановился</b>\nЛокальные проверки на VPS прошли.', 'pdd-vps-recovered:' + previous.since);
    } else if (!previous?.ready) {
      await sendAlert(notify, '🟢 <b>Мониторинг VPS ПДД подключён</b>\nЛокальные проверки на VPS проходят. Контроль каждые 5 минут.', 'pdd-vps-monitor-enabled');
    }
    if (previous?.since != null || !previous?.ready) await save({ ready: true, sampleAt: snapshot.updatedAt });
    return;
  }

  // A persistent disk warning must not mask a new outage. Confirm each
  // symptom independently, then report it once until full recovery.
  const signature = checks.join(',');
  const last = previous?.signature?.split(',') || [];
  const reported = previous?.reported || (previous?.alerted ? last : []);
  if (signature === previous?.signature && checks.every(check => reported.includes(check))) return;
  const elapsed = now - (previous?.checkedAt ?? previous?.since);
  if (elapsed < MIN_INTERVAL) return;
  const confirmed = elapsed <= MAX_INTERVAL && (!fresh || previous?.sampleAt != null)
    ? checks.filter(check => last.includes(check) && !reported.includes(check)) : [];
  const since = previous?.alerted || confirmed.length ? previous.since : now;
  if (confirmed.length) {
    const suffix = previous?.alerted ? ':' + confirmed.join(',') : '';
    await sendAlert(notify, '🔴 <b>Проблема на VPS ПДД</b>\n' + confirmed.map(check => '• ' + LABELS[check]).join('\n'),
      'pdd-vps-alert:' + since + suffix);
  }
  await save({ ready: previous?.ready === true, signature, since, checkedAt: now,
    sampleAt: fresh ? snapshot.updatedAt : null, alerted: previous?.alerted || confirmed.length > 0,
    reported: [...reported, ...confirmed] });
}
