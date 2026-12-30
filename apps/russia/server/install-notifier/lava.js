// Lava.top author 1302072511. Only the subscription shown on this author's
// Premium page is eligible. Never accept an offer, price or contract from a URL.
import { setEntitlement, entitlementsOf, storeSubscriptions } from './entitlements.js';
import { putUserRecord } from './user_store.js';
import { lavaReportFields } from './lava_revenue.js';
import { lavaFailure } from './diagnostic_context.js';
import { lavaCheckoutContext, lavaPurchaseEffect, recordLavaRenewalChange, recordLavaInvoiceError,
  recordLavaSyncFailure, recordLavaSyncRecovery } from './lava_purchase.js';

const PRODUCT = '8007ac7b-877d-4fd7-98ec-9640879d3b82';
const OFFER = '09890044-38eb-44f2-bf02-45ff275000d8';
const RETURN = 'https://pdd-drive.app/lava/';
const UUID = /^[\da-f]{8}(?:-[\da-f]{4}){3}-[\da-f]{12}$/i;
const PERIODS = ['MONTHLY', 'PERIOD_90_DAYS', 'PERIOD_180_DAYS'];
const MIN = 60000, DAY = 1440 * MIN;
const reply = (body, status = 200) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
const read = async (env, key) => JSON.parse(await env.INSTALLS.get(key) || 'null');
const privateKey = env => 'lava:' + env.__ACCOUNT_ID;
const save = (env, order) => env.INSTALLS.put(privateKey(env), JSON.stringify(order));
const matchesPrice = (price, order) => price?.currency === (order.currency || 'RUB') && price.amount === order.amount;
const normalize = s => String(s || '').trim().toLowerCase();
const validEmail = s => s.length <= 254 && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(s) && !s.endsWith('.local');

class ProviderError extends Error {
  constructor(code = 0, reason = 'invalid_response') { super('Lava unavailable'); this.code = code; this.reason = reason; }
}
function requireMatch(ok, reason) { if (!ok) throw new ProviderError(0, reason); }

// Only fixed stage codes may leave this module. Never log a contract, buyer,
// payment URL or even the provider's error text.
async function readContract(env, order, stage, until) {
  const path = stage === 'invoice' ? 'v2/invoices/' : 'v1/subscriptions/';
  try {
    return await api(env, path + order.contract, { until });
  } catch (error) {
    if (error instanceof ProviderError) error.reason = stage + '_' + error.reason;
    throw error;
  }
}

const temporaryStatus = status => [500, 502, 503, 504].includes(status);
function readSignal(ms, until) {
  const remaining = Math.min(ms, until - Date.now());
  if (remaining <= 0) throw new ProviderError(0, 'timeout');
  return AbortSignal.timeout(remaining);
}

async function api(env, path, { method = 'GET', body, catalog, until = Infinity } = {}) {
  if (!env.LAVA_API_KEY?.trim()) throw new ProviderError();
  // Never replay invoice creation or cancellation. A foreground contract GET
  // reserves part of its budget for a fresh connection after a stalled read.
  if (method !== 'GET') {
    return requestLava(env, path, method, body, AbortSignal.timeout(method === 'POST' ? 25000 : 7500));
  }
  const interactive = Number.isFinite(until);
  const signal = catalog?.signal ?? readSignal(interactive ? 4000 : 7500, until);
  try {
    return await requestLava(env, path, method, body, signal);
  } catch (error) {
    if (!(error instanceof ProviderError) || catalog?.retried || error.retryAfter) throw error;
    if ((catalog || interactive) && error.reason === 'timeout') {
      const retry = readSignal(3000, until);
      if (catalog) { catalog.retried = true; catalog.signal = retry; }
      return requestLava(env, path, method, body, retry);
    }
    if (signal.aborted || !(error.reason === 'network' || temporaryStatus(error.code))) throw error;
    if (catalog) catalog.retried = true;
    await new Promise(resolve => setTimeout(resolve, 200));
    if (signal.aborted) throw error;
    try {
      return await requestLava(env, path, method, body, signal);
    } catch (second) {
      // A busy catalog can reject both closely spaced requests. Allow one
      // spaced read only for two fast 5xx responses, within the same deadline.
      if (!catalog || !temporaryStatus(error.code) || !(second instanceof ProviderError) ||
          !temporaryStatus(second.code) || second.retryAfter || signal.aborted) throw second;
      await new Promise(resolve => setTimeout(resolve, 800));
      if (signal.aborted) throw second;
      return requestLava(env, path, method, body, signal);
    }
  }
}

async function requestLava(env, path, method, body, signal) {
  let res;
  try {
    res = await fetch('https://gate.lava.top/api/' + path, {
      // workerd accepts only manual or follow. A redirect is a failed API
      // call below and must never take the merchant key to another host.
      method, redirect: 'manual', signal,
      headers: { 'X-Api-Key': env.LAVA_API_KEY.trim(), Accept: 'application/json',
        ...(body ? { 'Content-Type': 'application/json' } : {}) },
      body: body ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new ProviderError(0, signal.aborted ? 'timeout' : 'network');
  }
  if (!res.ok) {
    // Do not log error text: validation replies may repeat personal data.
    let reason = 'http';
    if (path === 'v3/invoice' && res.status === 400) {
      const details = await res.json().catch(() => null);
      const fields = Object.keys(details?.details || {}).map(k => k.toLowerCase());
      const field = ['email', 'offerid', 'periodicity', 'currency', 'paymentprovider',
        'paymentmethod', 'successful_return_url', 'failure_return_url', 'cancel_return_url'].find(k => fields.includes(k));
      if (field) reason = 'invalid_' + field;
    }
    const error = new ProviderError(res.status, reason);
    error.retryAfter = res.headers.has('retry-after');
    if (!res.bodyUsed) await res.body?.cancel().catch(() => {});
    throw error;
  }
  if (method === 'DELETE') { requireMatch(res.status === 204); return; }
  try { return await res.json(); } catch (error) {
    // Headers can arrive before a connection drops. Malformed JSON on a
    // healthy connection is a schema failure, not a retryable network error.
    throw new ProviderError(0, signal.aborted ? 'timeout' : error instanceof SyntaxError ? 'invalid_response' : 'network');
  }
}

// Resolve the current price from the authenticated seller catalog, including
// longer periods which Lava omits by default. Never substitute another offer.
async function offerPrices(env, until = Infinity) {
  const base = 'v2/products?productTypes=SUBSCRIPTION&showAllSubscriptionPeriods=true';
  const catalog = { signal: readSignal(7500, until), retried: false };
  let path = base, before = Infinity;
  for (let page = 0; page < 5; page++) {
    const result = await api(env, path, { catalog, until });
    requireMatch(Array.isArray(result?.items), 'catalog_format');
    const products = result.items.map(item => item?.data ?? item).filter(p => p?.id === PRODUCT);
    if (products.length) {
      requireMatch(products.length === 1 && products[0].type === 'SUBSCRIPTION' && Array.isArray(products[0].offers), 'catalog_product');
      const offers = products[0].offers.filter(o => o?.id === OFFER);
      requireMatch(offers.length === 1 && Array.isArray(offers[0].prices), 'catalog_offer');
      return offers[0].prices;
    }
    requireMatch(result.nextPage, 'catalog_missing');
    // Never send the API key to a URL provided by the response. Only use
    // a strictly decreasing time cursor and reapply the original filters.
    let next;
    try { next = new URL(result.nextPage); } catch { throw new ProviderError(0, 'catalog_page'); }
    const cursor = next.searchParams.get('beforeCreatedAt');
    requireMatch(next.origin === 'https://gate.lava.top' && next.pathname === '/api/v2/products' &&
      !next.username && !next.password && cursor?.length <= 40 && Date.parse(cursor) < before, 'catalog_page');
    before = Date.parse(cursor);
    path = base + '&beforeCreatedAt=' + encodeURIComponent(cursor);
  }
  throw new ProviderError(0, 'catalog_page');
}

export async function lavaPlans(env, cards = false) {
  const catalog = await offerPrices(env);
  const plans = [];
  for (const currency of cards ? ['RUB', 'USD'] : ['RUB']) {
    for (const period of PERIODS) {
      const prices = catalog.filter(p => p?.currency === currency && p.periodicity === period);
      if (!prices.length) continue;
      const amount = prices[0].amount;
      requireMatch(prices.length === 1 && Number.isFinite(amount) && amount > 0 && Math.round(amount * 100) / 100 === amount, 'catalog_price');
      plans.push({ period, amount, ...(cards ? { currency } : {}) });
    }
  }
  requireMatch(plans.length, 'catalog_empty');
  return plans;
}

function paymentLink(raw) {
  try {
    const url = new URL(raw);
    if (url.protocol === 'https:' && !url.username && !url.password && !url.port &&
        (url.hostname === 'lava.top' || url.hostname.endsWith('.lava.top'))) return url.href;
  } catch { /* Do not expose unexpected redirects. */ }
  return null;
}

function view(order, attempt, mobile = false) {
  // The RUB card form already has IN_PROGRESS before card entry. Reuse
  // only the same verified URL. Never create a replacement on a status read.
  const canOpen = order.state === 'pending' && order.url && (!order.processing ||
    (mobile && order.mobileCard && Date.now() - order.created < DAY));
  const { state, period, amount, expiresAt, renewing, reference } = order;
  return { state, period, amount, expiresAt, renewing: order.previous?.renewing || renewing, reference,
    ...(order.currency ? { currency: order.currency } : {}),
    ...(order.discounted ? { discounted:true } : {}),
    ...(state === 'creating' ? { retryAfterMs: Math.max(0, order.next - Date.now()) } : {}),
    ...(canOpen ? { paymentUrl: order.url } : {}),
    ...(canOpen && order.attempt && order.attempt === attempt ? { resume: true } : {}) };
}

async function create(env, user, data, plans, returnUrl, previous) {
  const currency = data.currency ?? 'RUB';
  const plan = plans.find(p => p.period === data.period && (p.currency || 'RUB') === currency);
  const email = normalize(data.email);
  if (!plan || plan.amount !== data.amount) return reply({ error: 'price_changed' }, 409);
  if (!validEmail(email) || data.consent !== true) return reply({ error: 'invalid_consent' }, 400);
  const promoCode = typeof data.promoCode === 'string' ? data.promoCode.trim().toUpperCase() : '';
  if (data.promoCode !== undefined && !/^[A-Z0-9_-]{3,36}$/.test(promoCode))
    return reply({ error: 'promo_rejected' }, 422);
  const order = { ...plan, email, created: Date.now(), consentAt: new Date().toISOString(), reference: crypto.randomUUID(),
    state: 'creating', next: Date.now() + MIN };
  // Only the authenticated app route supplies a server-selected mobile return URL.
  if (returnUrl !== RETURN) order.mobileCard = true;
  order.context = lavaCheckoutContext(order.mobileCard ? data.platform : 'web', user);
  if (previous) order.previous = previous;
  if (typeof data.attempt === 'string' && /^[a-f0-9]{64}$/.test(data.attempt)) order.attempt = data.attempt;
  await save(env, order);
  // Persist before the non-idempotent call. Even a lost response can never
  // result in an automatic second invoice for this account.
  await env.__ACCOUNT_CHECKPOINT();
  try {
    const invoice = await api(env, 'v3/invoice', { method: 'POST', body: {
      email, offerId: OFFER, currency, periodicity: plan.period,
      ...(promoCode ? { promoCode } : {}),
      // USD uses Lava's default international card acquirer.
      ...(currency === 'USD' ? { paymentMethod: 'CARD' }
        : order.mobileCard ? { paymentProvider: 'SMART_GLOCAL', paymentMethod: 'CARD' }
        : { clientUtm: { utm_source: 'pdd', utm_content: order.reference } }),
      buyerLanguage: 'RU',
      successful_return_url: returnUrl, failure_return_url: returnUrl, cancel_return_url: returnUrl,
    } });
    if (!UUID.test(invoice?.id)) throw new ProviderError(0, 'invoice_id');
    // Only the merchant API can set the discounted price. Keep enforcing the
    // exact same price on the invoice, subscription and each renewal.
    if (promoCode) {
      const total = invoice.amountTotal;
      if (total?.currency !== currency || !Number.isFinite(total.amount) ||
          total.amount <= 0 || total.amount >= plan.amount ||
          Math.round(total.amount * 100) / 100 !== total.amount) {
        await restore(env, order);
        return reply({ error:'promo_rejected' }, 422);
      }
      order.listAmount = plan.amount;
      order.amount = total.amount;
      order.discounted = true;
    }
    if (!matchesPrice(invoice.amountTotal, order)) throw new ProviderError(0, 'invoice_amount');
    order.url = paymentLink(invoice.paymentUrl);
    if (!order.url) throw new ProviderError(0, 'payment_url');
    order.contract = invoice.id;
    order.state = 'pending';
    order.next = Date.now() + 10000;
  } catch (e) {
    if (!(e instanceof ProviderError)) throw e;
    console.warn('lava_invoice_unavailable', { status: e.code, reason: e.reason });
    recordLavaInvoiceError(env, e);
    if ([400, 401, 403, 404, 422, 429].includes(e.code)) {
      await restore(env, order);
      const promoRejected = promoCode && [400, 404, 422].includes(e.code) && e.reason !== 'invalid_email';
      return reply({ error: promoRejected ? 'promo_rejected' : 'invoice_rejected' }, 422);
    }
    // The URL has never left this server, so no buyer could have opened
    // this attempt. Keep a cooling-off window and require a fresh explicit click.
    order.next = Date.now() + 10000;
    await save(env, order);
    return reply(view(order));
  }
  await save(env, order);
  return reply({ ...view(order), created: true });
}

function pollingDelay(order) {
  const age = Date.now() - order.created;
  if (age < 2 * MIN) return 15000;
  return age < 10 * MIN ? MIN : age < DAY ? 15 * MIN : age < 7 * DAY ? 6 * 60 * MIN : DAY;
}

async function restore(env, order) {
  if (order.previous) await save(env, order.previous);
  else await env.INSTALLS.delete(privateKey(env));
  return order.previous || null;
}

// One explicit currency change can leave two provider URLs outstanding.
// Keep both contracts under the same account lock. A late payment on either
// one wins over an unpaid invoice. Never offer a third link.
async function settlement(env, order, user, until = Infinity) {
  if (order.state === 'creating') return settleOne(env, order, user);
  if (!order.previous) {
    await settleOne(env, order, user, until);
    recordLavaSyncRecovery(env, order);
    return;
  }
  const previous = order.previous;
  // Either URL may have been paid. Check both even if the first GET failed.
  // Never swallow storage errors or offer another URL after a partial check.
  let failed, failure;
  for (const item of [order, previous]) {
    try {
      // Keep time for the other currency even if this endpoint stalls.
      const deadline = item === order && Number.isFinite(until) ? until - 4000 : until;
      await settleOne(env, item, user, deadline);
    } catch (err) {
      if (!(err instanceof ProviderError)) throw err;
      if (failed) throw failure;
      failed = item;
      failure = err;
    }
  }
  if (failed) {
    const verified = failed === order ? previous : order;
    if (verified.state !== 'paid') throw failure;
    failed.next = Date.now() + 2 * MIN;
    console.warn('lava_partial_recheck', { status: failure.code, reason: failure.reason });
  } else {
    recordLavaSyncRecovery(env, order);
    recordLavaSyncRecovery(env, previous);
  }
  delete order.previous;
  if (order.state === 'failed' || (previous.state === 'paid' && (order.state !== 'paid' || failed === order))) {
    const other = { ...order };
    for (const key of Object.keys(order)) delete order[key];
    Object.assign(order, previous);
    if (other.state !== 'failed') order.previous = other;
  } else if (previous.state !== 'failed') {
    order.previous = previous;
  }
  if (order.previous) {
    if (order.state === 'paid' && order.previous.state === 'paid') {
      console.warn('lava_duplicate_settlement');
    }
    order.next = Math.min(order.next || Infinity, order.previous.next || Infinity);
    if (!Number.isFinite(order.next)) order.next = null;
  }
}

// A subscription read and the original charge may disagree on periodicity.
// Compare only the same contract in the merchant's subscription register.
// Never infer a term from the amount alone or expose the raw provider value.
function periodCode(value) {
  if (value == null) return 'missing';
  if (typeof value !== 'string') return 'invalid';
  // Limit diagnostics to period tokens. An arbitrary API string may contain PII.
  return /^(?:PERIOD[_-]?)?(?:MONTHLY|ONE_TIME|YEAR|YEARLY|ANNUAL|QUARTER(?:LY)?|SEMI_ANNUAL|HALF_YEARLY|(?:30|90|180)[_-]?DAYS?|(?:THREE|SIX|3|6)[_-]?MONTHS?|P(?:3M|6M|90D|180D))$/i.test(value)
    ? value.toUpperCase() : 'unknown';
}

// Some long subscriptions use a different enum in both read APIs than the
// one the seller catalog and invoice creation use. A conflicting known plan
// must never be reinterpreted, even if its price happens to match.
function possibleLongTerm(value, period) {
  if (typeof value !== 'string' || !/^[a-zA-Z0-9_-]{1,48}$/.test(value)) return false;
  const token = value.toUpperCase().replace(/[_-]/g, '').replace(/^(PERIOD|EVERY|P)/, '');
  if (period === 'PERIOD_90_DAYS') return /^(?:90(?:D|DAYS?)?|(?:3|THREE)(?:M|MONTHS?|MONTHLY)|QUARTER(?:LY)?)$/.test(token);
  if (period === 'PERIOD_180_DAYS') return /^(?:180(?:D|DAYS?)?|(?:6|SIX)(?:M|MONTHS?|MONTHLY)|HALFYEAR(?:LY)?|SEMIANNUAL(?:LY)?)$/.test(token);
  return false;
}

async function verifyPeriod(env, order, sub, until) {
  if (sub.periodicity === order.period) return 'subscription';
  const reported = periodCode(sub.periodicity);
  // Reuse a verified mapping only on this same paid contract. The charge,
  // currency, owner and all renewal receipts are still checked on every read.
  if (order.state === 'paid' && order.verifiedPeriodToken === sub.periodicity &&
      possibleLongTerm(sub.periodicity, order.period)) return 'catalog';
  const at = Date.parse(sub.datetime);
  const query = new URLSearchParams({
    beginDate: new Date(at - 10 * MIN).toISOString(),
    endDate: new Date(at + 10 * MIN).toISOString(),
    currencies: order.currency || 'RUB',
    size: '100',
  });
  const result = await api(env, 'v1/subscriptions?' + query, { until });
  const matches = Array.isArray(result?.items) ? result.items.filter(item => item?.id === order.contract) : [];
  const entry = matches.length === 1 ? matches[0] : null;
  const registered = entry ? periodCode(entry.periodicity) : 'absent';
  console.warn('lava_period_check', { expected: periodCode(order.period), reported, registered,
    expiry: sub.expiredAt == null ? 'missing' : 'provided' });
  requireMatch(entry && entry.status === 'COMPLETED' &&
    entry.subscriptionStatus === sub.subscriptionStatus && matchesPrice(entry.receipt, order) &&
    normalize(entry.buyer?.email) === order.email && Date.parse(entry.datetime) === at,
    'subscription_register_' + reported + '_' + registered);
  if (entry.periodicity === order.period) return 'register';
  requireMatch(entry.periodicity === sub.periodicity && possibleLongTerm(sub.periodicity, order.period),
    'subscription_period_' + reported + '_' + registered);
  const amount = order.discounted ? order.listAmount : order.amount;
  requireMatch(Number.isFinite(amount) && amount >= order.amount, 'subscription_quote');
  const prices = (await offerPrices(env, until)).filter(p => p?.currency === (order.currency || 'RUB'));
  const samePrice = prices.filter(p => p.amount === amount);
  requireMatch(samePrice.length === 1 && samePrice[0].periodicity === order.period &&
    prices.filter(p => p.periodicity === order.period).length === 1, 'subscription_catalog');
  return 'catalog';
}

async function settleOne(env, order, user, deadline = Infinity) {
  if (order.state === 'creating') {
    if (Date.now() >= order.next) await restore(env, order);
    return;
  }
  let invoiceEmail;
  if (order.state === 'pending') {
    const bill = await readContract(env, order, 'invoice', deadline);
    requireMatch(bill?.id === order.contract, 'invoice_id');
    requireMatch(bill.type === 'SUBSCRIPTION_FIRST_INVOICE', 'invoice_type');
    if (bill.status === 'FAILED') {
      order.state = 'failed';
      delete order.url;
      delete order.email;
      order.next = null;
      return;
    }
    if (['NEW', 'IN_PROGRESS'].includes(bill.status)) {
      order.processing = bill.status === 'IN_PROGRESS';
      const due = Date.now() + pollingDelay(order);
      // Polling from a phone must not keep postponing the durable alarm.
      order.next = Number.isFinite(deadline) ? Math.min(order.next || Infinity, due) : due;
      return;
    }
    requireMatch(bill.status === 'COMPLETED', 'invoice_status');
    requireMatch(matchesPrice(bill.receipt, order), 'invoice_price');
    invoiceEmail = normalize(bill.buyer?.email);
    requireMatch(validEmail(invoiceEmail), 'invoice_buyer');
  }
  const sub = await readContract(env, order, 'subscription', deadline);
  requireMatch(sub?.id === order.contract, 'subscription_id');
  requireMatch(sub.status === 'COMPLETED', 'subscription_status');
  requireMatch(matchesPrice(sub.receipt, order), 'subscription_price');
  requireMatch(['ACTIVE', 'CANCELLED', 'FAILED'].includes(sub.subscriptionStatus), 'subscription_state');
  const buyer = normalize(sub.buyer?.email);
  requireMatch(!invoiceEmail || invoiceEmail === buyer, 'buyers_disagree');
  requireMatch(buyer === order.email, 'buyer_changed');
  requireMatch(Array.isArray(sub.recurrentPayments ?? []), 'renewal_list');
  const payments = (sub.recurrentPayments ?? []).filter(p => p?.status === 'COMPLETED');
  const charges = [{ id: sub.id, datetime: sub.datetime }, ...payments];
  const paid = charges.map(p => Date.parse(p.datetime));
  requireMatch(payments.every(p => matchesPrice(p, order)), 'renewal_price');
  requireMatch(charges.every(p => UUID.test(p.id)), 'charge_id');
  requireMatch(paid.every(Number.isFinite), 'charge_time');
  requireMatch(paid.every(t => t >= order.created - 10 * MIN), 'charge_early');
  requireMatch(paid.every(t => t <= Date.now() + 10 * MIN), 'charge_future');
  const periodSource = await verifyPeriod(env, order, sub, deadline);
  const latest = charges[paid.indexOf(Math.max(...paid))];
  // Lava omits the nullable expiredAt on live ACTIVE subscriptions.
  // Anchor access to the verified charge even on a delayed first sync.
  // A failed renewal, a retry or a later expiry alone cannot extend access.
  const chargedAt = Date.parse(latest.datetime);
  const days = { MONTHLY: 30, PERIOD_90_DAYS: 90, PERIOD_180_DAYS: 180 }[order.period];
  const until = sub.expiredAt == null ? chargedAt + days * DAY : Date.parse(sub.expiredAt);
  requireMatch(Number.isFinite(until) && until > order.created - MIN, 'subscription_expiry');
  if (periodSource === 'catalog') {
    requireMatch(Math.abs(until - chargedAt - days * DAY) <= DAY, 'subscription_term_conflict');
    order.verifiedPeriodToken = sub.periodicity;
  }
  const end = new Date(until).toISOString();
  const last = Date.parse(order.expiresAt || '');
  const awarded = !order.expiresAt || (until > last && chargedAt > order.lastPaid);
  if (awarded) {
    const key = 'payment_ledger:lava:' + latest.id;
    const previous = await read(env, key);
    requireMatch(!previous, 'charge_recorded');
    const current = entitlementsOf(user).lava;
    if (!current || (current.expiresAt && Date.parse(current.expiresAt) < until)) setEntitlement(user, 'lava', end);
    order.lastPaid = chargedAt;
    if (!(Date.parse(user.purchasedAt) >= order.lastPaid)) user.purchasedAt = new Date(order.lastPaid).toISOString();
    await putUserRecord(env, user);
    await env.INSTALLS.put(key, JSON.stringify({ provider: 'lava', amount: order.amount, currency: order.currency || 'RUB', period: order.period,
      ...await lavaReportFields(env, user, order, chargedAt),
      renewal: latest.id !== sub.id, at: latest.datetime, verifiedAt: new Date().toISOString(), expiresAt: end, awarded: true,
      ...(periodSource === 'subscription' ? {} : { periodSource, reportedPeriod: periodCode(sub.periodicity) }) }));
    order.expiresAt = end;
  }
  delete order.url;
  const wasRenewing = order.state === 'paid' && order.renewing === true && !order.cancelled;
  order.state = 'paid';
  order.renewing = !order.cancelled && sub.subscriptionStatus === 'ACTIVE' && !sub.cancelledAt && !sub.terminatedAt;
  if (!order.renewing) order.cancelled = true;
  if (awarded && env.__DURABLE_EFFECTS && env.BOT_TOKEN && env.CHAT_ID) {
    env.__DURABLE_EFFECTS.push(await lavaPurchaseEffect(user, order, latest));
  }
  // A failed debit can still be retried. Only the subscription itself
  // changing from active to FAILED confirms a failed renewal.
  if (wasRenewing && !order.renewing) {
    const confirmed = at => typeof at === 'string' && Date.parse(at) >= order.created - 10 * MIN &&
      Date.parse(at) <= Date.now() + 10 * MIN;
    if (sub.subscriptionStatus === 'FAILED') await recordLavaRenewalChange(env, order, 'failed');
    else if (sub.subscriptionStatus === 'CANCELLED' || confirmed(sub.cancelledAt))
      await recordLavaRenewalChange(env, order, 'external');
    else if (confirmed(sub.terminatedAt)) await recordLavaRenewalChange(env, order, 'terminated');
  }
  // Check near renewal even with no browser open. A failed debit never adds
  // time. Keep checking during the provider's retry window.
  const remaining = Date.parse(order.expiresAt) - Date.now();
  order.next = order.renewing
    ? Date.now() + (remaining > 0 ? Math.min(DAY, remaining + 15000) : remaining > -2 * DAY ? 5 * MIN : DAY)
    : null;
}

async function stop(env, order, reason = 'request') {
  const query = new URLSearchParams({ contractId: order.contract, email: order.email });
  await api(env, 'v1/subscriptions?' + query, { method: 'DELETE' });
  order.cancelled = true;
  order.renewing = false;
  // One final read catches a debit that settled concurrently with the DELETE.
  order.next = Date.now() + MIN;
  await recordLavaRenewalChange(env, order, reason);
}

export async function syncLava(env, recheck = false) {
  const order = await read(env, privateKey(env));
  if (recheck) {
    // Ops can only expedite an already scheduled checkout. No creation,
    // cancellation, deletion, manual entitlement or caller-supplied contract.
    if (!order?.next || order.deleting || order.state !== 'pending') return { state: 'skipped' };
  } else if (!order?.next || order.next > Date.now()) return;
  const user = await read(env, 'user:' + env.__ACCOUNT_ID);
  try {
    if (order.deleting) {
      // Deletion cannot strand a paid renewal. Only reconcile the old
      // contract for cancellation, never credit a re-created profile.
      let checked = false;
      for (const item of [order, order.previous]) {
        if (!item || item.cancelled || item.state === 'creating') continue;
        if (item.state === 'pending') {
          const bill = await api(env, 'v2/invoices/' + item.contract);
          requireMatch(bill.id === item.contract && ['FAILED', 'COMPLETED'].includes(bill.status));
          if (bill.status === 'FAILED') { checked = true; continue; }
        }
        await stop(env, item, 'deletion');
        checked = true;
        await save(env, order);
      }
      if (checked) recordLavaSyncRecovery(env, order);
      await env.INSTALLS.delete(privateKey(env));
      return;
    }
    requireMatch(user?.id === env.__ACCOUNT_ID, 'account_missing');
    await settlement(env, order, user);
    if (order.state === 'creating') return;
  } catch (err) {
    if (!(err instanceof ProviderError)) throw err;
    order.failures = Math.min((order.failures || 0) + 1, 8);
    const recent = order.state === 'pending' && Date.now() - order.created < 60 * MIN;
    const delay = recent ? Math.min(120, 5 * 2 ** (order.failures - 1)) * 1000 : 2 ** order.failures * MIN;
    order.next = Math.min(recheck ? order.next : Infinity, Date.now() + delay);
    console.warn('lava_recheck', { status: err.code, attempts: order.failures, reason: err.reason });
    recordLavaSyncFailure(env, order, err);
    await save(env, order);
    return { state: 'unverified', reason: err.reason, status: err.code };
  }
  delete order.failures;
  await save(env, order);
  return { state: order.state };
}

export async function deleteLava(env) {
  if (!env.__ACCOUNT_ID) return;
  const order = await read(env, privateKey(env));
  if (!order) return;
  if (order.renewing || order.state === 'pending' || order.previous) {
    // Leave only the fields necessary to stop billing; an alarm retries on
    // provider outages independently of the deleted account.
    const minimal = ({ state, email, contract, cancelled }) => ({ state, email, contract, cancelled });
    await save(env, { deleting: true, ...minimal(order), previous: order.previous && minimal(order.previous), next: Date.now() });
  } else await env.INSTALLS.delete(privateKey(env));
}

export async function lavaAction(env, identity, action, data, returnUrl = RETURN) {
  if (!env.__ACCOUNT_CHECKPOINT || identity?.id !== env.__ACCOUNT_ID || !env.LAVA_API_KEY?.trim()) return reply({ state: 'unavailable' });
  const user = await read(env, 'user:' + identity.id);
  if (!user || user.id !== identity.id) return reply({ state: 'missing' });
  let order = await read(env, privateKey(env));
  if (order?.deleting) return reply({ state: 'review' });
  if (action === 'manage' && order?.state !== 'paid') return reply({ state: 'none' });
  let stage = 'lava_verify';
  try {
    if (action === 'cancel') {
      if (!order || order.state !== 'paid' || order.reference !== data.reference) return reply({ error: 'stale' }, 409);
      if (order.previous?.renewing) {
        await stop(env, order.previous);
        await save(env, order);
      }
      if (order.renewing) {
        await stop(env, order);
        await save(env, order);
      }
      return reply(view(order));
    }
    // A delayed alarm must not strand a checkout that never received a URL.
    if (order?.state === 'creating' && order.next <= Date.now()) {
      order = await restore(env, order);
    }
    // Mobile checkout is waiting for access, not a renewal-management view.
    // An alarm may already have committed this exact charge. Never require
    // another provider round trip to acknowledge that same, still valid term.
    const cards = returnUrl !== RETURN && data.cardCurrencies === true;
    const confirmed = action === 'status' && cards && order?.state === 'paid' &&
        !order.previous && order.next > Date.now() && Date.parse(order.expiresAt) > Date.now() &&
        Date.parse(entitlementsOf(user).lava?.expiresAt) >= Date.parse(order.expiresAt);
    if (!confirmed && order?.next && (!order.cancelled || order.previous) && order.state !== 'creating') {
      const verifying = order.state === 'pending' && action === 'status';
      const started = Date.now();
      try {
        await settlement(env, order, user, started + 10500);
      } catch (error) {
        // A 502 rolls back staged writes. Bring forward only the saved pending
        // order's alarm, never persist a partially checked contract or grant.
        if (verifying && error instanceof ProviderError && !error.retryAfter &&
            (temporaryStatus(error.code) || /(?:^|_)(network|timeout)$/.test(error.reason))) {
          const saved = await read(env, privateKey(env));
          const next = Date.now() + 5000;
          if (saved?.state === 'pending' && saved.next > next && saved.reference === order.reference) {
            await save(env, { ...saved, next });
            await env.__ACCOUNT_CHECKPOINT();
          }
        }
        throw error;
      }
      delete order.failures;
      await save(env, order);
      if (verifying && order.state === 'paid') {
        console.log('lava_checkout_verified', { elapsedMs: Date.now() - started,
          invoiceAgeMs: Date.now() - order.created, chargeAgeMs: Date.now() - order.lastPaid });
      }
    }
    if (action === 'manage') return reply(view(order));
    // The account handler commits before releasing this response. Only return
    // an inline grant for an exact match, otherwise keep the full status read.
    if (cards && data.includeAccess === true && order?.state === 'paid' &&
        user.isPremium === true && user.premiumSource === 'lava' && Date.parse(order.expiresAt) > Date.now() &&
        user.premiumExpiresAt === order.expiresAt && entitlementsOf(user).lava?.expiresAt === order.expiresAt) {
      return reply({ ...view(order), access: { ok: true, userId: user.id, isPremium: true,
        premiumSource: 'lava', premiumExpiresAt: order.expiresAt, storeSubscriptions: storeSubscriptions(user) } });
    }
    // Legacy checkout clients render all prices as RUB. Don't expose a USD
    // checkout or a misleading price to them. Management still supports DELETE.
    if (!cards && order?.currency === 'USD') {
      if (order.state === 'pending') return reply({ state: 'pending' });
      if (order.state === 'paid' && (order.renewing || Date.parse(order.expiresAt) > Date.now()))
        return reply({ state: 'existing', expiresAt: order.expiresAt });
    }
    if (cards && order?.state === 'pending' && order.mobileCard && !order.previous) {
      if (data.switchFrom === order.reference) {
        stage = 'lava_catalog';
        const alternative = (await lavaPlans(env, true)).filter(p => p.currency !== (order.currency || 'RUB'));
        if (action === 'status') return reply({ state: 'ready', plans: alternative, switchFrom: order.reference });
        if (action === 'create' && data.currency && data.attempt !== order.attempt) {
          if (Object.values(entitlementsOf(user)).some(e => e && (e.expiresAt == null || Date.parse(e.expiresAt) > Date.now())))
            return reply({ state: 'existing', expiresAt: user.premiumExpiresAt });
          return await create(env, user, data, alternative, returnUrl, order);
        }
      }
      return reply({ ...view(order, action === 'status' ? data.attempt : undefined, true), canSwitch: true });
    }
    if (order && (order.state === 'pending' || order.state === 'creating' || order.renewing || order.previous?.renewing ||
      Date.parse(order.expiresAt) > Date.now())) return reply(view(order,
        action === 'status' ? data.attempt : undefined, returnUrl !== RETURN));
    // A Lava contract starts immediately. Do not overlap or replace paid time.
    if (Object.values(entitlementsOf(user)).some(e => e && (e.expiresAt == null || Date.parse(e.expiresAt) > Date.now()))) {
      return reply({ state: 'existing', expiresAt: user.premiumExpiresAt });
    }
    if (action === 'create' && data.switchFrom) return reply({ error: 'price_changed' }, 409);
    stage = 'lava_catalog';
    const plans = await lavaPlans(env, cards);
    if (action === 'create') return await create(env, user, data, plans, returnUrl);
    return reply({ state: 'ready', plans, failed: order?.state === 'failed' });
  } catch (err) {
    if (!(err instanceof ProviderError)) throw err;
    console.warn('lava_checkout_unavailable', { status: err.code, reason: err.reason });
    const response = reply({ error: 'provider_unavailable' }, 502);
    const failure = lavaFailure(err.reason, err.code);
    response.headers.set('x-pdd-lava-stage', stage);
    response.headers.set('x-pdd-lava-reason', failure.lavaReason);
    if (failure.lavaStatus) response.headers.set('x-pdd-lava-status', String(failure.lavaStatus));
    return response;
  }
}
