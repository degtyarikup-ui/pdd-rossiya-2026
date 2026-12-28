import { paywallMonitorPolicy, recordPaywallProbe } from './premium_offers.js';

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
    if (error?.reason === 'catalog_missing') return 'В каталоге нет настроенного продукта Premium.';
    if (error?.reason === 'catalog_offer') return 'Не найдено однозначное предложение Premium с ценами.';
    if (error?.reason === 'catalog_page') return 'Не удалось прочитать следующую страницу каталога.';
    if (error?.reason === 'catalog_price') return 'У тарифа неоднозначная или некорректная цена.';
    return 'Не удалось проверить товар, стоимость или периоды подписки.';
  }
}

// Probing the public page is separate from the provider API. A broken landing
// page affects only the browser handoff on older Android, not native checkout.
async function androidCheckoutPage() {
  try {
    const page = await fetch('https://pdd-drive.app/lava/', {
      method: 'GET', redirect: 'manual', signal: AbortSignal.timeout(5000),
      headers: { Accept: 'text/html', 'Cache-Control': 'no-cache' },
      cf: { cacheTtlByStatus: { '100-599': -1 } },
    });
    if (page.status !== 200 || !/^text\/html\b/i.test(page.headers.get('content-type') || '')) {
      await page.body?.cancel();
      return false;
    }
    const html = await page.text();
    return html.includes('id="checkout"') && html.includes('checkout.js');
  } catch { return false; }
}

export async function monitorLavaCatalog(env, notify, now) {
  // Reuse the existing cron and authenticated catalog GET. The five-minute
  // route decision must survive unavailable Telegram or failed alert delivery.
  if (!env.LAVA_API_KEY && !env.LAVA_MOBILE_DIGEST) return;
  const quarter = now % INTERVAL < 60000;
  const policy = env.ACCOUNTS && await paywallMonitorPolicy(env);
  const monitored = policy?.reserve || policy?.android;
  if (!monitored && !quarter) return;
  const alerts = quarter && env.INSTALLS && env.BOT_TOKEN && env.CHAT_ID && env.TELEGRAM;
  let previous, alertError;
  if (alerts) {
    try { previous = await env.INSTALLS.get(STATE_KEY, 'json'); }
    catch (error) { alertError = error; }
  }
  const duplicate = previous && now - previous.since < INTERVAL - 60000;
  if (!monitored && duplicate) return;
  const [failure, androidPage] = await Promise.all([
    catalogFailure(env), policy?.android ? androidCheckoutPage() : undefined,
  ]);
  if (env.ACCOUNTS) await recordPaywallProbe(env, now, !failure, previous?.alerted === true, androidPage);
  if (policy?.android) console.log(JSON.stringify({
    event: 'lava_android_probe', page: androidPage, catalog: !failure,
  }));
  if (alertError) throw alertError; // Never overwrite an unread alert state.
  if (!alerts || duplicate) return;
  if (!failure && !previous) return;
  if (failure && previous?.alerted) {
    // Preserve the current safe diagnosis even for outages which started
    // before this version. Do not re-alert or reset the outage clock.
    if (previous.failure !== failure) await env.INSTALLS.put(STATE_KEY, JSON.stringify({ ...previous, failure, changedAt: now }));
    return;
  }
  if (failure && (!previous || now - previous.since > INTERVAL + 60000)) {
    await env.INSTALLS.put(STATE_KEY, JSON.stringify({ since: now, failure }));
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
  if (failure) await env.INSTALLS.put(STATE_KEY, JSON.stringify({ ...previous, failure, alerted: true }));
  else await env.INSTALLS.delete(STATE_KEY);
}
