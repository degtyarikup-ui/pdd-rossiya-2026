// Only read the merchant catalog. A successful check is not evidence that
// a payment, renewal or Premium grant succeeded.
const STATE_KEY = 'pdd:lava:monitor:v1';
const INTERVAL = 15 * 60000;

async function catalogFailure(env) {
  if (!env.LAVA_API_KEY?.trim()) return 'У сервера нет ключа для чтения каталога.';
  const { lavaPlans } = await import('./lava.js');
  try {
    // Same authenticated GET and checks as checkout. No customer or invoice.
    const plans = await lavaPlans(env, true);
    if (!plans.some(p => p.currency === 'RUB')) return 'Нет рублёвых тарифов.';
    if (env.LAVA_MOBILE_DIGEST && !plans.some(p => p.currency === 'USD')) return 'Нет долларовых тарифов для оплаты в приложении.';
    return null;
  } catch (error) {
    if (error?.code === 401 || error?.code === 403) return 'Lava.top отклонила доступ к каталогу. Проверьте ключ и права.';
    if (Number.isInteger(error?.code) && error.code >= 300 && error.code <= 599) return 'Каталог вернул HTTP ' + error.code + '.';
    if (error?.reason === 'timeout') return 'Истекло время ожидания каталога.';
    if (error?.reason === 'network') return 'Нет связи с каталогом.';
    return 'Не удалось проверить товар, стоимость или периоды подписки.';
  }
}

export async function monitorLavaCatalog(env, notify, now) {
  if (!env.INSTALLS || !env.BOT_TOKEN || !env.CHAT_ID || !env.TELEGRAM ||
      !(env.LAVA_API_KEY || env.LAVA_MOBILE_DIGEST) || now % INTERVAL >= 60000) return;
  const previous = await env.INSTALLS.get(STATE_KEY, 'json');
  if (previous && now - previous.since < INTERVAL - 60000) return;
  const failure = await catalogFailure(env);
  if (!failure && !previous) return;
  if (failure && previous?.alerted) return;
  if (failure && (!previous || now - previous.since > INTERVAL + 60000)) {
    await env.INSTALLS.put(STATE_KEY, JSON.stringify({ since: now }));
    return;
  }
  if (failure || previous.alerted) {
    const text = failure
      ? '🔴 <b>Проблема с тарифами Lava.top</b>\nДве проверки подряд не прошли. ' + failure +
        '\nПроверьте доступность тарифов в кабинете Lava.top. Состояние платежей проверяется отдельно.'
      : '🟢 <b>Каталог Lava.top снова доступен</b>\nСервер получил и проверил тарифы подписки.';
    const key = 'lava_alert:catalog:' + (failure ? 'failed:' : 'ok:') + previous.since;
    const result = await notify(text, key, { topic: 'errors' });
    if (!result.ok) throw new Error('Lava catalog notification unavailable');
  }
  if (failure) await env.INSTALLS.put(STATE_KEY, JSON.stringify({ ...previous, alerted: true }));
  else await env.INSTALLS.delete(STATE_KEY);
}
