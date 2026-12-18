const STATE = 'pdd:platega:scan:v1';
const MIN_GAP = 3 * 60000, MAX_GAP = 8 * 60000;

// Do not reorder account mutations or give historic refund checks the
// entire retry budget. A lost RPC response may already have spent a retry.
export class PaymentScan {
  #budget = { confirmed: 1, other: 2 };
  #firstFailure;
  total = 0;
  checked = 0;
  deferred = 0;
  provider = 0;
  unconfirmed = 0;
  oldest = null;

  canRetry(order) {
    return this.#budget[order.status === 'confirmed' ? 'confirmed' : 'other'] > 0;
  }

  record(key, order, response) {
    this.total++;
    const check = response?.headers?.get('x-pdd-sbp-check');
    const retried = response?.headers?.get('x-pdd-sbp-retried');
    if (order && (retried === '1' || (!response?.ok && retried !== '0'))) {
      this.#budget[order.status === 'confirmed' ? 'confirmed' : 'other']--;
    }
    if (response?.ok && check !== 'deferred') {
      if (check === 'checked') this.checked++;
      return;
    }
    this.#firstFailure ??= key;
    this.deferred++;
    if (check === 'deferred') this.provider++;
    if (['pending', 'creating', 'creation_unknown'].includes(order?.status)) {
      this.unconfirmed++;
      const at = Date.parse(order.createdAt);
      if (Number.isFinite(at)) this.oldest = Math.min(this.oldest ?? at, at);
    }
  }

  // A single permanently broken order is not a service-wide problem.
  // Only keep a short-lived fingerprint when this page has just one failure.
  async sample() {
    let single = null;
    if (this.deferred === 1) {
      const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(this.#firstFailure));
      single = [...new Uint8Array(bytes, 0, 12)].map(x => x.toString(16).padStart(2, '0')).join('');
    }
    return { ...this, single };
  }
}

function summary(counts, now) {
  const age = counts.oldest == null ? '' : ' · самому старому ' +
    Math.max(0, Math.floor((now - counts.oldest) / 60000)) + ' мин';
  return 'Отложено ' + counts.deferred + ' из ' + counts.total + ' записей (' +
    Math.round(100 * counts.deferred / counts.total) + '%). Ошибок чтения у Platega — ' + counts.provider +
    '.\nСреди отложенных без подтверждения по данным обхода — ' + counts.unconfirmed + age + '.';
}

export async function monitorPlatega(env, notify, scan, now = Date.now()) {
  if (!scan || (!scan.checked && !scan.deferred)) return;
  if (scan.deferred) console.warn('SBP reconciliation deferred', summary(scan, now));
  if (!env.INSTALLS || !env.BOT_TOKEN || !env.CHAT_ID) return;
  const last = await env.INSTALLS.get(STATE, 'json');
  const gap = now - last?.at;
  if (gap < MIN_GAP) return;
  const save = state => env.INSTALLS.put(STATE, JSON.stringify({ ...state, at: now }),
    state.alerted ? {} : { expirationTtl: 900 });
  const send = async (message, key) => {
    const response = await notify(message, 'platega_alert:' + key + ':' + last.since, { topic: 'errors' });
    if (!response?.ok) throw new Error('SBP monitoring unavailable');
  };

  if (last?.alerted) {
    if (scan.deferred) {
      if (last.clean) await save({ alerted: true, since: last.since });
      return;
    }
    // Only an actual successful provider status read qualifies. No-op
    // account calls, empty pages and cooldowns cannot resolve an alert.
    if (!last.clean || gap > MAX_GAP) {
      await save({ alerted: true, since: last.since, clean: true });
      return;
    }
    await send('🟢 <b>Фоновая сверка СБП снова проходит</b>\n' +
      'Два обхода подряд со статусами от Platega и без отложенных проверок. Итог прошлых оплат нужно сверять отдельно.', 'recovered');
    await env.INSTALLS.delete(STATE);
    return;
  }
  if (!scan.deferred) {
    if (last) await env.INSTALLS.delete(STATE);
    return;
  }
  const current = await scan.sample();
  if (!last || gap > MAX_GAP || (current.single && current.single === last.single)) {
    await save({ ...current, since: now });
    return;
  }
  const counts = {};
  for (const key of ['total', 'deferred', 'provider', 'unconfirmed']) counts[key] = current[key] + last[key];
  counts.oldest = [current.oldest, last.oldest].filter(Number.isFinite).sort((a, b) => a - b)[0];
  await send('⚠️ <b>Задержка фоновой сверки СБП</b>\n' +
    'Два обхода подряд с ошибками по разным заказам. ' + summary(counts, now) +
    '\nПроверьте статусы в Platega и журнал сверки. Списание по этим ошибкам определить нельзя.', 'deferred');
  await save({ alerted: true, since: last.since });
}
