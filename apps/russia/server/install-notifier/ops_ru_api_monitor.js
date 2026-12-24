import { boundedJson, equal, HttpFailure } from './request_security.js';

const LABELS = new Map([
  ['gateway', 'api.pdd-drive.app (Mnogoweb)'],
  ['primary', 'pdd-install-notifier.sergei-pdd.workers.dev'],
  ['probes', 'Globalping'],
]);

function validPair(pair, host, total, failed) {
  if (!Number.isSafeInteger(total) || !Number.isSafeInteger(failed) ||
    !pair || typeof pair !== 'object' || Array.isArray(pair) || Object.keys(pair).length !== 7) return false;
  const { total: matched, bothFailed, gatewayOnlyFailed, primaryOnlyFailed,
    peerTotal, peerFailed, peerCleanSamples } = pair;
  if (![matched, bothFailed, gatewayOnlyFailed, primaryOnlyFailed, peerTotal, peerFailed, peerCleanSamples]
    .every(n => Number.isSafeInteger(n) && n >= 0 && n <= 5)) return false;
  const ownOnly = host === 'gateway' ? gatewayOnlyFailed : primaryOnlyFailed;
  const peerOnly = host === 'gateway' ? primaryOnlyFailed : gatewayOnlyFailed;
  // Unmatched networks must be able to account for every remaining failure.
  const ownRest = failed - bothFailed - ownOnly;
  const peerRest = peerFailed - bothFailed - peerOnly;
  const peerClean = matched === total && matched === peerTotal && peerFailed === 0;
  return bothFailed + ownOnly + peerOnly <= matched &&
    ownRest >= 0 && ownRest <= total - matched && peerRest >= 0 && peerRest <= peerTotal - matched &&
    (peerClean ? peerCleanSamples === 1 || peerCleanSamples === 2 : peerCleanSamples === 0);
}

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
  const { host, kind, since, at, total, failed, paired, cleanSamples } = body;
  const recovery = kind === 'recovered';
  const probes = host === 'probes';
  // Six fields are the original contract, including already queued alerts.
  const extended = (!probes && !recovery && validPair(paired, host, total, failed)) ||
    (host === 'primary' && recovery && cleanSamples === 4);
  if (Object.keys(body).length !== (extended ? 7 : 6) || !LABELS.has(host) || (!recovery && kind !== 'alert') ||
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
    const isolated = paired?.peerCleanSamples === 2;
    const peer = LABELS.get(host === 'gateway' ? 'primary' : 'gateway');
    const streak = cleanSamples === 4 ? 'Четыре проверки' : 'Две проверки';
    text = (recovery ? '🟢 <b>Проверки маршрута API снова проходят</b>' :
      isolated ? '🟠 <b>Сбои на одном маршруте API</b>' : '🔴 <b>Сбои доступа из российских сетей</b>') +
      '\n<code>' + LABELS.get(host) + '</code>\n' +
      (recovery ? streak + ' подряд прошли без ошибок. В последней проверено сетей — ' + total + '.' :
        'Два замера подряд со сбоями. В последнем проверка не прошла в ' + failed + ' из ' + total + ' сетей.');
    if (isolated) {
      text += '\nВ обоих замерах <code>' + peer + '</code> ответил во всех проверенных сетях.';
    } else if (paired) {
      text += '\nСетей с результатами по обоим маршрутам — ' + paired.total +
        '. Из них со сбоем обоих маршрутов — ' + paired.bothFailed + '.';
      if (paired.total !== total || paired.total !== paired.peerTotal) text += ' Сравнение неполное.';
    }
    text += '\nИсточник — российские узлы Globalping в сетях провайдеров.';
  }
  const response = await sendTelegram(env, text + '\n' + when, 'pdd-vps-ru:' + host + ':' + since + ':' + kind, { topic: 'errors' });
  return new Response(null, { status: response.ok ? 204 : 503 });
}
