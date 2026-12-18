import { boundedJson, equal, HttpFailure } from './request_security.js';

const LABELS = new Map([
  ['gateway', 'api.pdd-drive.app (Mnogoweb)'],
  ['primary', 'pdd-install-notifier.sergei-pdd.workers.dev'],
  ['probes', 'Globalping'],
]);

// Only the existing VPS heartbeat identity may submit these small counters.
// Never accept message text, URLs, probe identities, thread IDs or chat IDs.
export async function receiveRuApiMonitor(request, env, sendTelegram, now = Date.now()) {
  if (request.method !== 'POST' || !env.SITE_GATEWAY_IP || !env.PDD_VPS_HEALTH_PASSWORD ||
    request.headers.get('cf-connecting-ip') !== env.SITE_GATEWAY_IP ||
    !equal(request.headers.get('authorization'), 'Bearer ' + env.PDD_VPS_HEALTH_PASSWORD)) {
    return new Response(null, { status: 404 });
  }
  let body;
  try { body = await boundedJson(request, 1024); }
  catch (error) {
    if (error instanceof HttpFailure) return new Response(null, { status: error.status });
    throw error;
  }
  if (!env.BOT_TOKEN || !env.CHAT_ID || !env.TELEGRAM) return new Response(null, { status: 503 });
  if (body.kind === 'check' && Object.keys(body).length === 1) return new Response(null, { status: 204 });
  const { host, kind, since, at, total, failed } = body;
  const recovery = kind === 'recovered';
  const probes = host === 'probes';
  if (Object.keys(body).length !== 6 || !LABELS.has(host) || (!recovery && kind !== 'alert') ||
    ![since, at, total, failed].every(Number.isSafeInteger) || since <= 0 || since > at ||
    at > now + 60000 || at < now - 7 * 86400000 ||
    (probes ? total !== 0 || failed !== 0 :
      total < 3 || total > 5 || failed < 0 || failed > total || (recovery ? failed !== 0 : failed < 2))) {
    return new Response(null, { status: 400 });
  }
  const when = new Date(at + 3 * 3600000).toISOString().slice(0, 16).replace('T', ' ') + ' МСК';
  let text;
  if (probes) {
    text = recovery ? '🟢 <b>Проверки из российских сетей возобновились</b>' :
      '🟠 <b>Не хватает данных Globalping</b>\nТри проверки подряд дали недостаточно результатов. Доступность API по ним оценить нельзя.';
  } else {
    text = (recovery ? '🟢 <b>Проверки API снова проходят</b>' : '🔴 <b>Сбои доступа из российских сетей</b>') +
      '\n<code>' + LABELS.get(host) + '</code>\n' +
      (recovery ? 'Две проверки подряд прошли без ошибок. В последней проверено сетей — ' + total + '.' :
        'Два замера подряд со сбоями. В последнем проверка не прошла в ' + failed + ' из ' + total + ' сетей.') +
      '\nИсточник — российские узлы Globalping в сетях провайдеров.';
  }
  const response = await sendTelegram(env, text + '\n' + when, 'pdd-vps-ru:' + host + ':' + since + ':' + kind, { topic: 'errors' });
  return new Response(null, { status: response.ok ? 204 : 503 });
}
