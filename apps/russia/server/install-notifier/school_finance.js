import { accountRead, paymentOwner } from './account_state.js';
import { getUsdRate } from './economy_fx.js';
import { readPaymentTransaction } from './payments.js';
import { googleOrderDetails } from './store_verification.js';
import { abuseBudget } from './request_security.js';

const MOSCOW_OFFSET_MS = 3 * 3600 * 1000;
const MICROS_PER_UNIT = 1_000_000;

export function moscowDay(ts) {
  const ms = typeof ts === 'number' ? ts : Date.parse(String(ts || ''));
  const safeMs = Number.isFinite(ms) ? ms : Date.now();
  return new Date(safeMs + MOSCOW_OFFSET_MS).toISOString().slice(0, 10);
}

export function validMoney(money) {
  return Boolean(
    money &&
      typeof money === 'object' &&
      typeof money.currency === 'string' &&
      /^[A-Z]{3}$/.test(money.currency.toUpperCase()) &&
      Number.isFinite(Number(money.milliunits)) &&
      Number(money.milliunits) >= 0,
  );
}

export function formatRubFromKopecks(kopecks) {
  const kop = Math.round(Number(kopecks || 0));
  const abs = Math.abs(kop);
  const rub = Math.floor(abs / 100);
  const rem = abs % 100;
  const grouped = rub.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ' ');
  const sign = kop < 0 ? '-' : '';
  return rem === 0
    ? `${sign}${grouped} ₽`
    : `${sign}${grouped},${String(rem).padStart(2, '0')} ₽`;
}

export async function fetchCbrRateMicros(env, currency, reportDay, deps = {}) {
  const code = String(currency || 'RUB').trim().toUpperCase();
  if (code === 'RUB') {
    return { fxRateMicros: MICROS_PER_UNIT, fxDate: reportDay || '' };
  }
  try {
    const fx = await (deps.getUsdRate || getUsdRate)(env, {
      reportDay,
      allCurrencies: true,
      ...(deps.fx ? { fx: deps.fx } : {}),
      ...(deps.fxFetch ? { fxFetch: deps.fxFetch } : {}),
    });
    const rate = Number(fx?.rubPerUnit?.[code]);
    if (!Number.isFinite(rate) || rate <= 0) return null;
    return {
      fxRateMicros: Math.round(rate * MICROS_PER_UNIT),
      fxDate: String(fx.effectiveDate || reportDay || ''),
    };
  } catch (_) {
    return null;
  }
}

export function buildPlategaSchoolPurchase(order, status, details = null) {
  if (!order?.orderId || !order?.userId) return null;
  const expectedKopecks = Math.max(0, Math.round(Number(order.amount || 0) * 100));
  if (status === 'confirmed') {
    return {
      channel: 'web',
      environment: 'production',
      externalId: order.orderId,
      accountId: order.userId,
      productId: order.tier || 'premium',
      chargedAt: order.confirmedAt || order.createdAt || new Date().toISOString(),
      occurredAt: order.confirmedAt || new Date().toISOString(),
      paid: true,
      refunded: false,
      originalCurrency: 'RUB',
      grossKopecks: expectedKopecks,
      netKopecks: expectedKopecks,
    };
  }
  if (status === 'chargebacked') {
    return {
      channel: 'web',
      environment: 'production',
      externalId: order.orderId,
      accountId: order.userId,
      productId: order.tier || 'premium',
      chargedAt: order.confirmedAt || order.createdAt || new Date().toISOString(),
      occurredAt: new Date().toISOString(),
      paid: false,
      refunded: true,
      originalCurrency: 'RUB',
    };
  }
  if (status === 'mismatch' || status === 'requires_refund') {
    const paidRub = Number(details?.amount);
    const netKopecks =
      Number.isFinite(paidRub) && paidRub >= 0
        ? Math.round(paidRub * 100)
        : expectedKopecks;
    return {
      channel: 'web',
      environment: 'production',
      externalId: order.orderId,
      accountId: order.userId,
      productId: order.tier || 'premium',
      chargedAt: order.createdAt || new Date().toISOString(),
      occurredAt: new Date().toISOString(),
      paid: null,
      refunded: false,
      needsReview: true,
      reviewReason: status,
      originalCurrency: 'RUB',
      grossKopecks: expectedKopecks,
      netKopecks,
    };
  }
  return null;
}

export function buildStoreSchoolPurchase(user, verified) {
  const ref = verified?.reference;
  if (!user?.id || !verified?.orderId || !['appstore', 'googleplay'].includes(ref?.store)) {
    return null;
  }
  const isTest = Boolean(ref.isTest) || ref.environment === 'Sandbox';
  const environment = isTest ? 'sandbox' : 'production';
  const purchasedAt = Number.isFinite(verified.purchaseDate)
    ? new Date(verified.purchaseDate).toISOString()
    : null;
  if (ref.store === 'googleplay') {
    return {
      channel: 'googleplay',
      environment,
      externalId: String(verified.orderId),
      accountId: user.id,
      productId: ref.productId || '',
      country: ref.country || 'ru',
      chargedAt: purchasedAt || new Date().toISOString(),
      occurredAt: new Date().toISOString(),
      isTest,
      paid: ref.paid === true ? true : ref.paid === false ? false : null,
      refunded: ref.refunded === true,
      ...(isTest
        ? {}
        : {
            googleOrder: {
              id: String(verified.orderId),
              country: ref.country || 'ru',
            },
          }),
    };
  }
  if (!purchasedAt && ref.refunded !== true) return null;
  const money = validMoney(verified.money) ? verified.money : null;
  const micros = money ? Math.round(Number(money.milliunits) * 1000) : null;
  return {
    channel: 'appstore',
    environment,
    externalId: String(verified.orderId),
    accountId: user.id,
    productId: ref.productId || '',
    country: ref.country || '',
    chargedAt: purchasedAt || new Date().toISOString(),
    occurredAt: new Date().toISOString(),
    isTest,
    paid: ref.paid === true ? true : ref.paid === false ? false : null,
    refunded: ref.refunded === true,
    ...(money
      ? {
          originalCurrency: money.currency.toUpperCase(),
          originalMicros: micros,
          netOriginalMicros: micros,
        }
      : {}),
  };
}

export async function queueSchoolPurchase(env, payload, deps = {}) {
  if (!payload || !payload.externalId || !env?.SCHOOL_PORTAL) return;
  if (env.__DURABLE_EFFECTS) {
    env.__DURABLE_EFFECTS.push({ kind: 'school-purchase', payload });
    return;
  }
  if (env.__AFTER_ACCOUNT_COMMIT) {
    env.__AFTER_ACCOUNT_COMMIT.push(() =>
      queueSchoolPurchase({ ...env, __AFTER_ACCOUNT_COMMIT: null }, payload, deps),
    );
    return;
  }
  try {
    await executeSchoolPurchaseEffect({ payload }, env, deps);
  } catch (_) {}
}

export async function queueSchoolStorePurchase(env, user, verified, deps = {}) {
  const payload = buildStoreSchoolPurchase(user, verified);
  if (!payload || payload.isTest) return false;
  await queueSchoolPurchase(env, payload, deps);
  return true;
}

async function callSchoolPortal(env, method, ...args) {
  const portal = env?.SCHOOL_PORTAL?.getByName?.('schools-v1');
  if (!portal || typeof portal[method] !== 'function') {
    throw new Error('school portal unavailable');
  }
  const raw = await portal[method](...args);
  const parsed = typeof raw === 'string' ? JSON.parse(raw) : raw;
  if (!parsed || typeof parsed !== 'object' || Number(parsed.status) >= 500) {
    throw new Error('school portal error');
  }
  return parsed;
}

export async function executeSchoolPurchaseEffect(effect, env, deps = {}) {
  const payload = { ...(effect?.payload || {}) };
  if (payload.googleOrder) {
    const details = await (deps.googleOrderDetails || googleOrderDetails)(
      env,
      payload.googleOrder.country,
      payload.googleOrder.id,
    );
    if (!details) {
      throw new Error('school purchase metadata unavailable');
    }
    delete payload.googleOrder;
    if (details.purchasedAt) payload.chargedAt = details.purchasedAt;
    payload.refunded = details.refunded === true;
    payload.paid = details.paid === true ? true : details.paid === false ? false : null;
    if (details.paid === null && !payload.refunded) {
      payload.needsReview = true;
      payload.reviewReason = payload.reviewReason || 'missing_amount';
    }
    if (validMoney(details.money)) {
      const micros = Math.round(Number(details.money.milliunits) * 1000);
      payload.originalCurrency = details.money.currency.toUpperCase();
      payload.originalMicros = micros;
      payload.netOriginalMicros = micros;
    }
  }

  const currency = String(payload.originalCurrency || 'RUB').toUpperCase();
  if (currency !== 'RUB' && !payload.fxRateMicros && !payload.refunded && !payload.isTest) {
    const rate = await fetchCbrRateMicros(env, currency, moscowDay(payload.chargedAt), deps);
    if (rate) {
      payload.fxRateMicros = rate.fxRateMicros;
      payload.fxDate = rate.fxDate;
    }
  }

  const result = await callSchoolPortal(env, 'recordPurchase', JSON.stringify(payload));
  if (result.status >= 400) {
    throw new Error(result.body?.error || 'school portal rejected purchase');
  }
  return result.body;
}

export function buildPayoutNoticeTelegram(notice, esc) {
  const safe = typeof esc === 'function' ? esc : s => String(s ?? '');
  const due = notice.due_at
    ? new Date(notice.due_at).toLocaleDateString('ru-RU', { timeZone: 'Europe/Moscow' })
    : '—';
  // Strictly anonymized for Telegram: never include bank details or student PII.
  return [
    '🏦 <b>Новая заявка на выплату автошколе</b>',
    `• Заявка: <code>${safe(notice.payout_code)}</code>`,
    `• Школа: <b>${safe(notice.school_name)}</b>`,
    `• Сумма: <b>${safe(formatRubFromKopecks(notice.amount_kopecks))}</b>`,
    `• Срок до: ${safe(due)}`,
  ].join('\n');
}

export async function flushSchoolPayoutNotices(env, deps = {}) {
  if (!env?.SCHOOL_PORTAL || !env.BOT_TOKEN || !env.CHAT_ID || !deps.sendTelegram) {
    return { ok: true, skipped: true, sent: 0 };
  }
  const { body: notices } = await callSchoolPortal(env, 'pendingPayoutNotices');
  if (!Array.isArray(notices) || !notices.length) {
    return { ok: true, sent: 0 };
  }
  const acks = [];
  let sent = 0;
  for (const notice of notices) {
    try {
      const msg = buildPayoutNoticeTelegram(notice, deps.esc);
      const response = await deps.sendTelegram(
        env,
        msg,
        'school_payout:' + notice.payout_code,
        { topic: 'schools' },
      );
      if (response?.ok) {
        sent++;
        acks.push({ notice_id: notice.notice_id, ok: true });
      } else {
        acks.push({
          notice_id: notice.notice_id,
          ok: false,
          error: `http_${response?.status || 'unavailable'}`,
        });
      }
    } catch (error) {
      acks.push({
        notice_id: notice.notice_id,
        ok: false,
        error: String(error?.message || 'telegram_failed').slice(0, 200),
      });
    }
  }
  if (acks.length) {
    await callSchoolPortal(env, 'ackPayoutNotices', JSON.stringify(acks));
  }
  return { ok: true, sent, total: notices.length };
}

export async function handleSchoolPayoutPing(request, env, deps = {}) {
  if (request.method !== 'POST') {
    return Response.json({ error: 'method_not_allowed' }, { status: 405 });
  }
  await abuseBudget(request, env, 'school-payout-ping', {
    limit: 30,
    windowMs: 60000,
    globalLimit: 300,
  });
  const result = await flushSchoolPayoutNotices(env, deps);
  return Response.json(result, { headers: { 'Cache-Control': 'no-store' } });
}

export async function handleAdminSchools(request, env, deps = {}) {
  const json = (body, status = 200) =>
    Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
  if (!env?.SCHOOL_PORTAL) {
    return json({ error: 'school portal unavailable' }, 503);
  }
  const url = new URL(request.url);
  const path = url.pathname;

  if (path === '/api/admin/schools' && request.method === 'GET') {
    const result = await callSchoolPortal(env, 'adminFinance', 'overview', '{}');
    return json(result.body, result.status);
  }

  if (request.method !== 'POST') {
    return json({ error: 'method_not_allowed' }, 405);
  }

  let body;
  try {
    body = await request.json();
  } catch (_) {
    return json({ error: 'invalid json' }, 400);
  }
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    return json({ error: 'invalid request' }, 400);
  }

  if (path === '/api/admin/schools/adjust') {
    const result = await callSchoolPortal(
      env,
      'adminFinance',
      'adjust_school',
      JSON.stringify({ ...body, operatorName: 'admin' }),
    );
    return json(result.body, result.status);
  }

  if (path === '/api/admin/schools/toggle-active') {
    const result = await callSchoolPortal(
      env,
      'adminFinance',
      'toggle_school_active',
      JSON.stringify({ ...body, operatorName: 'admin' }),
    );
    return json(result.body, result.status);
  }

  if (path === '/api/admin/schools/payout/action') {
    const opMap = {
      take: 'payout_take',
      check: 'payout_check',
      reopen: 'payout_reopen',
      pay: 'payout_pay',
      reject: 'payout_reject',
    };
    const op = opMap[body.action];
    if (!op) return json({ error: 'invalid action' }, 400);
    const result = await callSchoolPortal(
      env,
      'adminFinance',
      op,
      JSON.stringify({ ...body, operatorName: 'admin' }),
    );
    return json(result.body, result.status);
  }

  if (path === '/api/admin/schools/purchase/resolve') {
    const result = await callSchoolPortal(
      env,
      'adminFinance',
      'resolve_purchase',
      JSON.stringify({ ...body, operatorName: 'admin' }),
    );
    return json(result.body, result.status);
  }

  if (path === '/api/admin/schools/purchase/recalculate-fx') {
    const overview = (await callSchoolPortal(env, 'adminFinance', 'overview', '{}')).body;
    const order = (overview?.pending_purchases || []).find(
      item => Number(item.id) === Number(body.purchaseId),
    );
    const currency = (body.originalCurrency || order?.original_currency || '').toUpperCase();
    const day = moscowDay(body.chargedAt || order?.charged_at);
    if (!currency || currency === 'RUB') {
      return json({ error: 'Операция уже в рублях' }, 400);
    }
    const rate = await fetchCbrRateMicros(env, currency, day, deps);
    if (!rate) {
      return json({ error: `Курс ЦБ для ${currency} на ${day} пока недоступен` }, 503);
    }
    const result = await callSchoolPortal(
      env,
      'adminFinance',
      'recalculate_fx',
      JSON.stringify({
        purchaseId: body.purchaseId,
        fxRateMicros: rate.fxRateMicros,
        fxDate: rate.fxDate,
        operatorName: 'admin',
      }),
    );
    return json(result.body, result.status);
  }

  if (path === '/api/admin/schools/purchase/recheck') {
    const overview = (await callSchoolPortal(env, 'adminFinance', 'overview', '{}')).body;
    const order = (overview?.pending_purchases || []).find(
      item => Number(item.id) === Number(body.purchaseId),
    );
    if (!order) return json({ error: 'Покупка не найдена в очереди проверки' }, 404);
    if (order.channel === 'googleplay') {
      const result = await executeSchoolPurchaseEffect(
        {
          payload: {
            channel: 'googleplay',
            environment: order.environment,
            externalId: order.external_id,
            productId: order.product_id,
            country: order.country || 'ru',
            chargedAt: order.charged_at,
            googleOrder: { id: order.external_id, country: order.country || 'ru' },
          },
        },
        env,
        deps,
      );
      return json({ ok: true, purchase: result });
    }
    if (order.channel === 'web') {
      let savedOrder = null;
      const ownerId = await paymentOwner(env, order.external_id, null).catch(() => null);
      if (ownerId) {
        const rawOrder = await accountRead(env, ownerId, 'pay_order:' + order.external_id).catch(() => null);
        try { savedOrder = rawOrder ? JSON.parse(rawOrder) : null; } catch (_) {}
      }
      if (!savedOrder && env.INSTALLS) {
        savedOrder = await env.INSTALLS.get('pay_order:' + order.external_id, 'json');
      }
      if (!savedOrder?.txId) {
        return json({ error: 'У заказа нет txId для сверки с Platega' }, 409);
      }
      const tx = await (deps.readPaymentTransaction || readPaymentTransaction)(env, savedOrder.txId);
      const status = String(tx?.status || '').toUpperCase();
      if (status === 'CHARGEBACKED') {
        const result = await executeSchoolPurchaseEffect(
          { payload: buildPlategaSchoolPurchase(savedOrder, 'chargebacked') },
          env,
          deps,
        );
        return json({ ok: true, purchase: result });
      }
      if (status === 'CONFIRMED') {
        const expected = Number(savedOrder.amount);
        const actual = Number(tx?.paymentDetails?.amount);
        const sameCurrency = String(tx?.paymentDetails?.currency || '').toUpperCase() === savedOrder.currency;
        if (sameCurrency && actual >= expected && actual <= expected * 1.15) {
          const result = await executeSchoolPurchaseEffect(
            { payload: buildPlategaSchoolPurchase(savedOrder, 'confirmed') },
            env,
            deps,
          );
          return json({ ok: true, purchase: result });
        }
        return json({ error: `Сумма у Platega (${actual} ${tx?.paymentDetails?.currency || ''}) не совпадает с тарифом (${expected} ${savedOrder.currency})` }, 409);
      }
      return json({ error: `Текущий статус у Platega: ${status || 'неизвестен'}` }, 409);
    }
    return json({ error: 'Автосверка для этого канала недоступна' }, 400);
  }

  return json({ error: 'not found' }, 404);
}
