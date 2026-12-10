const STATE_KEY = 'pdd:vps:monitor:v1';
const HEALTH_URL = 'https://vps30847.mnogoweb.in/_internal/vps-health';
const MAX_AGE = 7 * 60000;
const LABELS = {
  nginx: 'Nginx остановлен',
  site: 'Страница политики возвратов не открывается',
  payment_api: 'API СБП не отвечает',
  payments_disabled: 'API сообщает, что СБП недоступна',
  sync: 'Автообновление сайта завершилось с ошибкой',
  disk: 'Диск заполнен на 85% или больше',
  certificate: 'До окончания сертификата меньше 14 дней или таймер продления отключён',
  unreachable: 'Нет ответа от VPS из внешней сети',
  access: 'VPS отклонил авторизацию проверки',
  stale: 'VPS перестал обновлять результаты локальных проверок',
  invalid: 'VPS вернул некорректный результат проверки',
};
const LOCAL_CHECKS = new Set(['nginx', 'site', 'payment_api', 'payments_disabled', 'sync', 'disk', 'certificate']);

async function readChecks(password, now, fetcher) {
  try {
    const response = await fetcher(HEALTH_URL, {
      headers: { Authorization: 'Basic ' + btoa('pdd-monitor:' + password) },
      redirect: 'error',
      signal: AbortSignal.timeout(8000),
    });
    if (response.status === 401 || response.status === 403) return ['access'];
    if (!response.ok) return ['unreachable'];
    const snapshot = await response.json();
    if (!Number.isSafeInteger(snapshot?.updatedAt) || !Array.isArray(snapshot.failures)
      || snapshot.failures.length > LOCAL_CHECKS.size || snapshot.failures.some(check => !LOCAL_CHECKS.has(check))) return ['invalid'];
    if (snapshot.updatedAt > now + 60000 || now - snapshot.updatedAt > MAX_AGE) return ['stale'];
    return [...new Set(snapshot.failures)].sort();
  } catch {
    return ['unreachable'];
  }
}

export async function monitorVps(env, notify, now = Date.now(), fetcher = fetch) {
  if (!env.PDD_VPS_HEALTH_PASSWORD || !env.BOT_TOKEN || !env.CHAT_ID || !env.INSTALLS) return;

  const [previous, checks] = await Promise.all([
    env.INSTALLS.get(STATE_KEY, 'json'),
    readChecks(env.PDD_VPS_HEALTH_PASSWORD, now, fetcher),
  ]);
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
