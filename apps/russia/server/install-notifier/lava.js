// Lava.top author 1302072511. Only the subscription shown on this author's
// Premium page is eligible. Never accept an offer, price or contract from a URL.
import { setEntitlement, entitlementsOf } from './entitlements.js';
import { putUserRecord } from './user_store.js';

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
const rub = (price, order) => price?.currency === 'RUB' && price.amount === order.amount;
const normalize = s => String(s || '').trim().toLowerCase();
const validEmail = s => s.length <= 254 && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(s) && !s.endsWith('.local');

class ProviderError extends Error {
  constructor(code = 0, reason = 'invalid_response') { super('Lava unavailable'); this.code = code; this.reason = reason; }
}
function requireMatch(ok) { if (!ok) throw new ProviderError(); }

async function api(env, path, method = 'GET', body) {
  if (!env.LAVA_API_KEY?.trim()) throw new ProviderError();
  let res;
  const signal = AbortSignal.timeout(path === 'v3/invoice' ? 25000 : 7500);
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
  if (!res.ok) throw new ProviderError(res.status, 'http');
  if (method === 'DELETE') { requireMatch(res.status === 204); return; }
  try { return await res.json(); } catch { throw new ProviderError(); }
}

// Resolve the current price from the authenticated seller catalog, including
// longer periods which Lava omits by default. Never substitute another offer.
export async function lavaPlans(env) {
  const result = await api(env, 'v2/products?productTypes=SUBSCRIPTION&showAllSubscriptionPeriods=true');
  // Some seller catalogs return the product directly in items[]. Other
  // responses wrap it in items[].data. Apply the same identity checks to both.
  requireMatch(Array.isArray(result?.items));
  const products = result.items.map(item => item?.data ?? item).filter(p => p?.id === PRODUCT);
  requireMatch(products.length === 1 && products[0].type === 'SUBSCRIPTION' && Array.isArray(products[0].offers));
  const offers = products[0].offers.filter(o => o?.id === OFFER);
  requireMatch(offers.length === 1);
  const [offer] = offers;
  requireMatch(Array.isArray(offer?.prices));
  const plans = [];
  for (const period of PERIODS) {
    const prices = offer.prices.filter(p => p?.currency === 'RUB' && p.periodicity === period);
    if (!prices.length) continue;
    const amount = prices[0].amount;
    requireMatch(prices.length === 1 && Number.isFinite(amount) && amount > 0 && Math.round(amount * 100) / 100 === amount);
    plans.push({ period, amount });
  }
  requireMatch(plans.length);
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

function view(order, attempt) {
  const { state, period, amount, expiresAt, renewing, reference } = order;
  return { state, period, amount, expiresAt, renewing, reference,
    ...(state === 'creating' ? { retryAfterMs: Math.max(0, order.next - Date.now()) } : {}),
    ...(state === 'pending' && !order.processing ? { paymentUrl: order.url } : {}),
    ...(state === 'pending' && !order.processing && order.attempt && order.attempt === attempt ? { resume: true } : {}) };
}

async function create(env, data, plans) {
  const plan = plans.find(p => p.period === data.period);
  const email = normalize(data.email);
  if (!plan || plan.amount !== data.amount) return reply({ error: 'price_changed' }, 409);
  if (!validEmail(email) || data.consent !== true) return reply({ error: 'invalid_consent' }, 400);
  const order = { ...plan, email, created: Date.now(), consentAt: new Date().toISOString(), reference: crypto.randomUUID(),
    state: 'creating', next: Date.now() + MIN };
  if (typeof data.attempt === 'string' && /^[a-f0-9]{64}$/.test(data.attempt)) order.attempt = data.attempt;
  await save(env, order);
  // Persist before the non-idempotent call. Even a lost response can never
  // result in an automatic second invoice for this account.
  await env.__ACCOUNT_CHECKPOINT();
  try {
    const invoice = await api(env, 'v3/invoice', 'POST', {
      email, offerId: OFFER, currency: 'RUB', periodicity: plan.period, buyerLanguage: 'RU',
      clientUtm: { utm_source: 'pdd', utm_content: order.reference },
      successful_return_url: RETURN, failure_return_url: RETURN, cancel_return_url: RETURN,
    });
    if (!UUID.test(invoice?.id)) throw new ProviderError(0, 'invoice_id');
    if (!rub(invoice.amountTotal, order)) throw new ProviderError(0, 'invoice_amount');
    order.url = paymentLink(invoice.paymentUrl);
    if (!order.url) throw new ProviderError(0, 'payment_url');
    order.contract = invoice.id;
    order.state = 'pending';
    order.next = Date.now() + 20000;
  } catch (e) {
    if (!(e instanceof ProviderError)) throw e;
    console.warn('lava_invoice_unavailable', { status: e.code, reason: e.reason });
    if ([400, 401, 403, 404, 422, 429].includes(e.code)) {
      await env.INSTALLS.delete(privateKey(env));
      return reply({ error: 'invoice_rejected' }, 422);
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
  return age < 10 * MIN ? MIN : age < DAY ? 15 * MIN : age < 7 * DAY ? 6 * 60 * MIN : DAY;
}

async function settlement(env, order, user) {
  if (order.state === 'creating') {
    if (Date.now() >= order.next) await env.INSTALLS.delete(privateKey(env));
    return;
  }
  if (order.state === 'pending') {
    const bill = await api(env, 'v2/invoices/' + order.contract);
    requireMatch(bill?.id === order.contract && bill.type === 'SUBSCRIPTION_FIRST_INVOICE');
    if (bill.status === 'FAILED') {
      order.state = 'failed';
      delete order.url;
      delete order.email;
      order.next = null;
      return;
    }
    if (['NEW', 'IN_PROGRESS'].includes(bill.status)) {
      order.processing = bill.status === 'IN_PROGRESS';
      order.next = Date.now() + pollingDelay(order);
      return;
    }
    requireMatch(bill.status === 'COMPLETED' && rub(bill.receipt, order) && normalize(bill.buyer?.email) === order.email);
  }
  const sub = await api(env, 'v1/subscriptions/' + order.contract);
  requireMatch(sub?.id === order.contract && sub.periodicity === order.period &&
    normalize(sub.buyer?.email) === order.email && sub.status === 'COMPLETED' &&
    rub(sub.receipt, order) && ['ACTIVE', 'CANCELLED', 'FAILED'].includes(sub.subscriptionStatus));
  const until = Date.parse(sub.expiredAt);
  requireMatch(Number.isFinite(until) && until > order.created - MIN);
  const payments = (sub.recurrentPayments || []).filter(p => p.status === 'COMPLETED');
  const charges = [{ id: sub.id, datetime: sub.datetime }, ...payments];
  const paid = charges.map(p => Date.parse(p.datetime));
  requireMatch(payments.every(p => rub(p, order)) && charges.every(p => UUID.test(p.id)) &&
    paid.every(t => Number.isFinite(t) && t >= order.created - 10 * MIN && t <= Date.now() + 10 * MIN));
  const latest = charges[paid.indexOf(Math.max(...paid))];
  const end = new Date(until).toISOString();
  const last = Date.parse(order.expiresAt || '');
  // An absolute expiry from the provider, never now + N days. A later
  // period needs a new successful debit, not just a date in a retry window.
  if (!order.expiresAt || until > last) {
    const key = 'payment_ledger:lava:' + latest.id;
    const previous = await read(env, key);
    requireMatch(!previous && (!order.expiresAt || Date.parse(latest.datetime) > order.lastPaid));
    const current = entitlementsOf(user).lava;
    if (!current || (current.expiresAt && Date.parse(current.expiresAt) < until)) setEntitlement(user, 'lava', end);
    order.lastPaid = Date.parse(latest.datetime);
    if (!(Date.parse(user.purchasedAt) >= order.lastPaid)) user.purchasedAt = new Date(order.lastPaid).toISOString();
    await putUserRecord(env, user);
    await env.INSTALLS.put(key, JSON.stringify({ provider: 'lava', amount: order.amount, period: order.period,
      renewal: latest.id !== sub.id, at: latest.datetime, expiresAt: end, awarded: true }));
    order.expiresAt = end;
  }
  delete order.url;
  order.state = 'paid';
  order.renewing = !order.cancelled && sub.subscriptionStatus === 'ACTIVE' && !sub.cancelledAt && !sub.terminatedAt;
  if (!order.renewing) order.cancelled = true;
  // Check near renewal even with no browser open. A failed debit never adds
  // time. Keep checking during the provider's retry window.
  const remaining = Date.parse(order.expiresAt) - Date.now();
  order.next = order.renewing
    ? Date.now() + (remaining > 0 ? Math.min(DAY, remaining + 15000) : remaining > -2 * DAY ? 5 * MIN : DAY)
    : null;
}

async function stop(env, order) {
  const query = new URLSearchParams({ contractId: order.contract, email: order.email });
  await api(env, 'v1/subscriptions?' + query, 'DELETE');
  order.cancelled = true;
  order.renewing = false;
  // One final read catches a debit that settled concurrently with the DELETE.
  order.next = Date.now() + MIN;
}

export async function syncLava(env) {
  const order = await read(env, privateKey(env));
  if (!order?.next || order.next > Date.now()) return;
  const user = await read(env, 'user:' + env.__ACCOUNT_ID);
  try {
    if (order.deleting) {
      // Deletion cannot strand a paid renewal. Only reconcile the old
      // contract for cancellation, never credit a re-created profile.
      if (order.state === 'pending') {
        const bill = await api(env, 'v2/invoices/' + order.contract);
        requireMatch(bill.id === order.contract && ['FAILED', 'COMPLETED'].includes(bill.status));
        if (bill.status === 'COMPLETED') await stop(env, order);
      } else await stop(env, order);
      await env.INSTALLS.delete(privateKey(env));
      return;
    }
    requireMatch(user?.id === env.__ACCOUNT_ID);
    await settlement(env, order, user);
    if (order.state === 'creating') return;
  } catch (err) {
    if (!(err instanceof ProviderError)) throw err;
    order.failures = Math.min((order.failures || 0) + 1, 8);
    order.next = Date.now() + Math.min(6 * 60, 2 ** order.failures) * MIN;
    console.warn('lava_recheck', { status: err.code, attempts: order.failures });
    await save(env, order);
    return;
  }
  delete order.failures;
  await save(env, order);
}

export async function deleteLava(env) {
  if (!env.__ACCOUNT_ID) return;
  const order = await read(env, privateKey(env));
  if (!order) return;
  if (order.renewing || order.state === 'pending') {
    // Leave only the fields necessary to stop billing; an alarm retries on
    // provider outages independently of the deleted account.
    await save(env, { deleting: true, state: order.state, email: order.email, contract: order.contract, next: Date.now() });
  } else await env.INSTALLS.delete(privateKey(env));
}

export async function lavaAction(env, identity, action, data) {
  if (!env.__ACCOUNT_CHECKPOINT || identity?.id !== env.__ACCOUNT_ID || !env.LAVA_API_KEY?.trim()) return reply({ state: 'unavailable' });
  const user = await read(env, 'user:' + identity.id);
  if (!user || user.id !== identity.id) return reply({ state: 'missing' });
  let order = await read(env, privateKey(env));
  if (order?.deleting) return reply({ state: 'review' });
  if (action === 'manage' && order?.state !== 'paid') return reply({ state: 'none' });
  try {
    if (action === 'cancel') {
      if (!order || order.state !== 'paid' || order.reference !== data.reference) return reply({ error: 'stale' }, 409);
      if (order.renewing) {
        await stop(env, order);
        await save(env, order);
      }
      return reply(view(order));
    }
    // A delayed alarm must not strand a checkout that never received a URL.
    if (order?.state === 'creating' && order.next <= Date.now()) {
      await env.INSTALLS.delete(privateKey(env));
      order = null;
    }
    if (order?.next && !order.cancelled && order.state !== 'creating') {
      await settlement(env, order, user);
      await save(env, order);
    }
    if (action === 'manage') return reply(view(order));
    if (order && (order.state === 'pending' || order.state === 'creating' || order.renewing ||
      Date.parse(order.expiresAt) > Date.now())) return reply(view(order, action === 'status' ? data.attempt : undefined));
    // A Lava contract starts immediately. Do not overlap or replace paid time.
    if (Object.values(entitlementsOf(user)).some(e => e && (e.expiresAt == null || Date.parse(e.expiresAt) > Date.now()))) {
      return reply({ state: 'existing', expiresAt: user.premiumExpiresAt });
    }
    const plans = await lavaPlans(env);
    if (action === 'create') return await create(env, data, plans);
    return reply({ state: 'ready', plans, failed: order?.state === 'failed' });
  } catch (err) {
    if (!(err instanceof ProviderError)) throw err;
    return reply({ error: 'provider_unavailable' }, 502);
  }
}
