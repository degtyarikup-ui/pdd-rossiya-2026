import { storeProducts, isTrialProduct } from './store_products.js';
import { accountTokenForUserId } from './store_account.js';
import { checkResubscription } from './apple_resubscription.js';
import { putUserRecord } from './user_store.js';
import { entitlementsOf, setEntitlement } from './entitlements.js';
import { SignJWT, importPKCS8, decodeJwt } from 'jose';
import { tokenHash } from './user_auth.js';

const packages = { ru: 'ru.pdd.pdd_app', by: 'by.pdd.pdd_app', rs: 'rs.pdd.pdd_app' };
const activeStates = new Set(['SUBSCRIPTION_STATE_ACTIVE', 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD', 'SUBSCRIPTION_STATE_CANCELED']);
export class StoreError extends Error {
  constructor(code, status = 503) { super(code); this.status = status; }
}
// Store checks run inside the account's serialized Durable Object queue. A
// slow Apple/Google answer must end with a definite 503 before the phone gives
// up waiting; otherwise its retry queues behind the abandoned request.
export const PURCHASE_VERIFY_DEADLINE_MS = 25000;
export const REFRESH_VERIFY_DEADLINE_MS = 6000;
export function withStoreDeadline(promise, ms) {
  let timer;
  const deadline = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new StoreError('store verification timeout')), ms);
  });
  return Promise.race([promise, deadline]).finally(() => clearTimeout(timer));
}
async function fetchJson(url, options = {}) {
  const response = await fetch(url, { ...options, signal: options.signal ?? AbortSignal.timeout(10000) });
  if (!response.ok) throw new StoreError('store verification unavailable', response.status === 404 || response.status === 410 ? 422 : 503);
  return response.json();
}
let googleAccess;
async function googleAccessToken(env) {
  if (!env.GOOGLE_PLAY_SERVICE_ACCOUNT) throw new StoreError('store verification not configured');
  const account = JSON.parse(env.GOOGLE_PLAY_SERVICE_ACCOUNT);
  if (googleAccess?.email === account.client_email && googleAccess.expires > Date.now()) return googleAccess.token;
  const key = await importPKCS8(account.private_key, 'RS256');
  const assertion = await new SignJWT({ scope: 'https://www.googleapis.com/auth/androidpublisher' })
    .setProtectedHeader({ alg: 'RS256' }).setIssuer(account.client_email)
    .setAudience('https://oauth2.googleapis.com/token').setIssuedAt().setExpirationTime('1h').sign(key);
  const data = await fetchJson('https://oauth2.googleapis.com/token', {
    method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }),
  });
  if (!data.access_token) throw new StoreError('store verification unavailable');
  googleAccess = { email: account.client_email, token: data.access_token, expires: Date.now() + Math.min(Number(data.expires_in) || 300, 3300) * 1000 };
  return data.access_token;
}

export async function googleOrderMoney(env, country, orderId) {
  return (await googleOrderDetails(env, country, orderId))?.money || null;
}

// Accounting metadata is separate from entitlement verification. In particular,
// subscription startTime is not the date of a later renewal order.
export async function googleOrderDetails(env, country, orderId) {
  const packageName = packages[country];
  if (!packageName || !/^GPA\.[\d.-]+$/.test(orderId || '')) return null;
  const token = await googleAccessToken(env);
  const response = await fetch(`https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${packageName}/orders/${encodeURIComponent(orderId)}`, {
    headers: { Authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(4000),
  });
  if (!response.ok) return null;
  const data = await response.json(), { total } = data;
  if (!total) return ['CANCELED', 'REFUNDED'].includes(data.state) ? { money: null,
    purchasedAt: data.orderHistory?.processedEvent?.eventTime || data.createTime || null,
    paid: false, refunded: data.state === 'REFUNDED' } : null;
  const money = { milliunits: Math.round(Number(total.units || 0) * 1000 + Number(total.nanos || 0) / 1e6), currency: total.currencyCode };
  if (data.state === 'PARTIALLY_REFUNDED') {
    const refunds = (data.orderHistory?.partialRefundEvents || []).filter(event => event.state === 'PROCESSED_SUCCESSFULLY');
    if (!refunds.length) return null;
    for (const event of refunds) {
      const total = event.refundDetails?.total;
      const refund = Math.round(Number(total?.units || 0) * 1000 + Number(total?.nanos || 0) / 1e6);
      if (!total || total.currencyCode !== money.currency || !Number.isSafeInteger(refund) || refund <= 0) return null;
      money.milliunits -= refund;
    }
  }
  return { money,
    purchasedAt: data.orderHistory?.processedEvent?.eventTime || data.createTime || null,
    refunded: data.state === 'REFUNDED' || (data.state === 'PARTIALLY_REFUNDED' && money.milliunits <= 0),
    paid: ['PROCESSED', 'PARTIALLY_REFUNDED', 'PENDING_REFUND'].includes(data.state) ? money.milliunits > 0
      : ['CANCELED', 'REFUNDED'].includes(data.state) ? false : null,
  };
}

export function googleEntitlement(data, productId, now = Date.now()) {
  const item = data.lineItems?.filter(i => i.productId === productId)
    .sort((a, b) => Date.parse(b.expiryTime) - Date.parse(a.expiryTime))[0];
  if (!item || !Number.isFinite(Date.parse(item.expiryTime))) throw new StoreError('wrong product', 422);
  const active = activeStates.has(data.subscriptionState) && Date.parse(item.expiryTime) > now;
  const orderId = item.latestSuccessfulOrderId || data.latestOrderId || null;
  return { active, expiresAt: new Date(item.expiryTime).toISOString(), orderId,
    renewal: /\.\.\d+$/.test(orderId || ''),
    autoRenewEnabled: data.subscriptionState === 'SUBSCRIPTION_STATE_CANCELED' ? false
      : typeof item.autoRenewingPlan?.autoRenewEnabled === 'boolean' ? item.autoRenewingPlan.autoRenewEnabled : item.prepaidPlan ? false : null };
}

function appleFreeTrial(transaction) {
  return transaction.offerDiscountType === 'FREE_TRIAL' ||
    (transaction.offerType === 1 && transaction.price === 0 && isTrialProduct(transaction.productId));
}

function applePaid(transaction) {
  if (appleFreeTrial(transaction)) return false;
  return transaction.price == null ? null : Number(transaction.price) > 0;
}

async function applePaymentNumber(host, headers, current) {
  const { bundleId, environment, originalTransactionId, transactionId, purchaseDate } = current;
  if (applePaid(current) !== true || !Number.isSafeInteger(purchaseDate) ||
      current.inAppOwnershipType === 'FAMILY_SHARED') return null;

  // Fetch only for new renewal logs. All pages share a deadline so an
  // unavailable history endpoint cannot hold up access or suppress the log.
  const signal = AbortSignal.timeout(3500);
  const url = new URL(`https://${host}/inApps/v2/history/${transactionId}`);
  url.searchParams.set('productType', 'AUTO_RENEWABLE');
  url.searchParams.set('endDate', String(purchaseDate + 1));
  const transactions = new Map();
  const revisions = new Set();
  try {
    for (;;) {
      const page = await fetchJson(url, { headers, signal });
      if (page.bundleId !== bundleId || page.environment !== environment ||
          !Array.isArray(page.signedTransactions) || typeof page.hasMore !== 'boolean') return null;
      for (const payload of page.signedTransactions) {
        const entry = decodeJwt(payload);
        if (entry.originalTransactionId !== originalTransactionId) continue;
        if (entry.bundleId !== bundleId || entry.environment !== environment ||
            !/^\d{1,40}$/.test(entry.transactionId) || !Number.isSafeInteger(entry.purchaseDate)) return null;
        transactions.set(entry.transactionId, entry);
      }
      if (!page.hasMore) break;
      if (!page.revision || typeof page.revision !== 'string' || revisions.has(page.revision)) return null;
      revisions.add(page.revision);
      url.searchParams.set('revision', page.revision);
    }
  } catch {
    return null;
  }

  if (!transactions.has(originalTransactionId)) return null;
  let number = 1; // The current charge is already verified by Get Transaction Info or subscription status.
  for (const entry of transactions.values()) {
    if (entry.transactionId === transactionId || entry.purchaseDate > purchaseDate ||
        entry.revocationDate || entry.inAppOwnershipType === 'FAMILY_SHARED') continue;
    const paid = applePaid(entry);
    if (paid === false) continue;
    if (paid === null || entry.purchaseDate === purchaseDate) return null;
    number++;
  }
  return number;
}

export async function verifyStorePurchase(body, env, userId, { refresh = false } = {}) {
  const { store, country } = body || {};
  let productId = body?.productId;
  if (!Object.hasOwn(packages, country) || !Object.hasOwn(storeProducts, store)) throw new StoreError('invalid store', 400);
  const products = env[store === 'googleplay' ? 'GOOGLE_PLAY_PRODUCT_IDS' : 'APPLE_PRODUCT_IDS'];
  const allowed = products ? String(products).split(',').map(s => s.trim()) : Object.keys(storeProducts[store]);
  // A retry can carry an obsolete client SKU after this account already
  // bound the exact Play receipt. Recheck the saved SKU against Play below.
  if (!allowed.includes(productId)) {
    if (store !== 'googleplay' || Object.hasOwn(storeProducts[store], productId) || typeof body.purchaseToken !== 'string' || !body.purchaseToken ||
        body.purchaseToken.length > 8192) throw new StoreError('unknown product', 422);
    const user = JSON.parse(await env.INSTALLS?.get('user:' + userId) || 'null');
    const saved = user?.verifiedPurchases?.googleplay || user?.verifiedPurchase;
    if (saved?.store !== store || saved.country !== country || saved.purchaseToken !== body.purchaseToken ||
        !allowed.includes(saved.productId)) throw new StoreError('unknown product', 422);
    productId = saved.productId;
  }
  if (store === 'googleplay') {
    const token = body.purchaseToken;
    if (typeof token !== 'string' || !token || token.length > 8192) throw new StoreError('missing purchase token', 400);
    const access = await googleAccessToken(env);
    const data = await fetchJson(`https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${packages[country]}/purchases/subscriptionsv2/tokens/${encodeURIComponent(token)}`, {
      headers: { Authorization: `Bearer ${access}` },
    });
    const account = data.externalAccountIdentifiers?.obfuscatedExternalAccountId;
    if (account && account !== await tokenHash(userId)) throw new StoreError('purchase belongs to another account', 403);
    // RTDN identifies the contract by token only. An earlier contract can
    // have a different plan. Only accept a SKU confirmed by Play and allowed
    // for this deployment. A client purchase still needs an exact match.
    if (refresh && !data.lineItems?.some(item => item.productId === productId)) {
      productId = data.lineItems?.filter(item => allowed.includes(item.productId))
        .sort((a, b) => Date.parse(b.expiryTime) - Date.parse(a.expiryTime))[0]?.productId;
      if (!productId) throw new StoreError('wrong product', 422);
    }
    const line = data.lineItems?.filter(item => item.productId === productId)
      .sort((a, b) => Date.parse(b.expiryTime) - Date.parse(a.expiryTime))[0];
    const isTest = data.testPurchase != null;
    const freeTrial = Boolean(line?.offerPhase?.freeTrial);
    const free = freeTrial || Boolean(line?.signupPromotion && !line.offerPhase);
    // A successful order and an explicit paid phase are needed. An active
    // entitlement on its own also includes free trials and test purchases.
    const paid = isTest || free ? false : line?.latestSuccessfulOrderId
      && (line.offerPhase?.basePrice || line.offerPhase?.introductoryPrice) ? true : null;
    const userCanceled = data.subscriptionState === 'SUBSCRIPTION_STATE_CANCELED' &&
      Boolean(data.canceledStateContext?.userInitiatedCancellation);
    const offerId = line?.offerDetails?.offerId;
    const trialOffer = isTrialProduct(productId) && offerId === 'trial-3-days';
    // Play numbers recurring orders from ..0. The initial order is paid
    // except for the known offer whose initial period is a free trial.
    const renewalIndex = Number(line?.latestSuccessfulOrderId?.match(/^GPA\.[\d-]+\.\.(\d+)$/)?.[1]);
    const paymentNumber = !isTest && !free && (!offerId || trialOffer)
      ? renewalIndex + (trialOffer ? 1 : 2) : NaN;
    return { ...googleEntitlement(data, productId), freeTrial, userCanceled,
      paymentNumber: Number.isSafeInteger(paymentNumber) ? paymentNumber : null,
      // Play keeps the selected acquisition offer on the subscription. ..0
      // identifies its first recurring order, including for pre-rollout trials.
      firstChargeAfterTrial: paid === true && trialOffer &&
        /\.\.0$/.test(line.latestSuccessfulOrderId),
      trialStartedAt: freeTrial ? data.startTime : null,
      canceledAt: userCanceled ? data.canceledStateContext.userInitiatedCancellation.cancelTime : null,
      key: `googleplay:${country}:${await tokenHash(token)}`,
      reference: { store, country, productId, purchaseToken: token,
        ...(/^[A-Z]{2}$/.test(data.regionCode) ? { storefront: data.regionCode } : {}),
        evidenceVersion: 1, environment: isTest ? 'Sandbox' : 'Production', isTest, paid,
        orderId: line?.latestSuccessfulOrderId || data.latestOrderId || null,
        // Expiry alone cannot distinguish a normal lapse from revocation.
        // Leave that evidence incomplete instead of claiming no refund.
        refunded: activeStates.has(data.subscriptionState) ? false : null } };
  }
  if (!env.APPLE_IAP_PRIVATE_KEY || !env.APPLE_IAP_KEY_ID || !env.APPLE_IAP_ISSUER_ID) throw new StoreError('store verification not configured');
  const transactionId = body.transactionId;
  if (typeof transactionId !== 'string' || !/^\d{1,40}$/.test(transactionId)) throw new StoreError('invalid transaction', 400);
  const bundleId = env.APPLE_IAP_BUNDLE_ID || 'ru.pdd.pddApp';
  const key = await importPKCS8(env.APPLE_IAP_PRIVATE_KEY, 'ES256');
  const token = await new SignJWT({ bid: bundleId }).setProtectedHeader({ alg: 'ES256', kid: env.APPLE_IAP_KEY_ID, typ: 'JWT' })
    .setIssuer(env.APPLE_IAP_ISSUER_ID).setAudience('appstoreconnect-v1').setIssuedAt().setExpirationTime('5m').sign(key);
  // Production first; a transaction unknown there is looked up in the
  // sandbox (App Review and TestFlight buy there), as Apple recommends.
  // The environment is decided by Apple's answer, never by the client.
  const productionHost = 'api.storekit.apple.com', sandboxHost = 'api.storekit-sandbox.apple.com';
  const url = host => `https://${host}/inApps/v1/transactions/${transactionId}`;
  const headers = { Authorization: `Bearer ${token}` };
  let response;
  let sandbox = env.APPLE_IAP_ENVIRONMENT === 'sandbox';
  if (sandbox) {
    response = await fetchJson(url(sandboxHost), { headers });
  } else {
    try {
      response = await fetchJson(url(productionHost), { headers });
    } catch (e) {
      if (!(e instanceof StoreError && e.status === 422)) throw e; // 404 from production
      response = await fetchJson(url(sandboxHost), { headers });
      sandbox = true;
    }
  }
  const host = sandbox ? sandboxHost : productionHost;
  // This JWS comes directly from Apple's authenticated HTTPS API, never the client.
  let data = decodeJwt(response.signedTransactionInfo);
  if (data.bundleId !== bundleId || data.productId !== productId || String(data.transactionId) !== transactionId ||
      data.environment !== (sandbox ? 'Sandbox' : 'Production') || !Number.isFinite(data.expiresDate) ||
      typeof data.originalTransactionId !== 'string' || !/^\d{1,40}$/.test(data.originalTransactionId)) throw new StoreError('wrong transaction', 422);
  if (data.appAccountToken && data.appAccountToken.toLowerCase() !== await accountTokenForUserId(userId)) throw new StoreError('purchase belongs to another account', 403);
  // A refund notification may name an older paid period while access comes
  // from the latest renewal. Preserve both authenticated transaction facts.
  const initialTransaction = data;
  let active = !data.revocationDate && data.expiresDate > Date.now();
  let expiresDate = data.expiresDate;
  let autoRenewEnabled = null;
  // A transaction describes one billing period. Its expiry never changes
  // on renewal, so refresh (and restoring an older period) must look up
  // the current subscription instead of repeatedly checking the old receipt.
  let confirmedCurrent = false;
  if (refresh || data.isUpgraded || (!data.revocationDate && !active)) {
    const statuses = await fetchJson(`https://${host}/inApps/v1/subscriptions/${transactionId}`, { headers });
    if (statuses.environment !== data.environment || statuses.bundleId !== bundleId || !Array.isArray(statuses.data)) {
      throw new StoreError('invalid subscription status');
    }
    const originalId = data.originalTransactionId;
    const candidates = statuses.data.flatMap(group => group.lastTransactions || [])
      .filter(item => item.originalTransactionId === originalId)
      .map(item => ({ ...item, transaction: decodeJwt(item.signedTransactionInfo) }))
      .sort((a, b) => b.transaction.expiresDate - a.transaction.expiresDate);
    const latest = candidates[0];
    if (!latest) throw new StoreError('subscription status unavailable');
    data = latest.transaction;
    if (data.bundleId !== bundleId || data.environment !== (sandbox ? 'Sandbox' : 'Production') ||
        data.originalTransactionId !== originalId || !allowed.includes(data.productId) ||
        !/^\d{1,40}$/.test(data.transactionId) || !Number.isFinite(data.expiresDate)) {
      throw new StoreError('wrong subscription', 422);
    }
    if (data.appAccountToken && data.appAccountToken.toLowerCase() !== await accountTokenForUserId(userId)) throw new StoreError('purchase belongs to another account', 403);
    expiresDate = data.expiresDate;
    if (latest.signedRenewalInfo) {
      const renewal = decodeJwt(latest.signedRenewalInfo);
      if (renewal.originalTransactionId !== originalId || renewal.environment !== data.environment) {
        throw new StoreError('wrong renewal', 422);
      }
      autoRenewEnabled = renewal.autoRenewStatus === 1 ? true : renewal.autoRenewStatus === 0 ? false : null;
      if (latest.status === 4 && Number.isFinite(renewal.gracePeriodExpiresDate)) expiresDate = Math.max(expiresDate, renewal.gracePeriodExpiresDate);
    }
    confirmedCurrent = latest.status === 1 && !sandbox && !data.isUpgraded;
    active = [1, 4].includes(latest.status) && !data.revocationDate && expiresDate > Date.now();
  }
  return { active, autoRenewEnabled, freeTrial: appleFreeTrial(data),
    firstChargeAfterTrial: initialTransaction.transactionId !== data.transactionId && appleFreeTrial(initialTransaction) &&
      initialTransaction.expiresDate === data.purchaseDate && data.transactionReason === 'RENEWAL',
    trialStartedAt: data.purchaseDate, userCanceled: active && autoRenewEnabled === false && !data.revocationDate,
    accountToken: data.appAccountToken || null, expiresAt: new Date(expiresDate).toISOString(),
    purchaseDate: data.purchaseDate, billingPeriodEndsAt: data.expiresDate,
    renewal: data.transactionReason === 'RENEWAL', orderId: String(data.transactionId), key: `appstore:${data.originalTransactionId}`,
    money: { milliunits: data.price, currency: data.currency },
    getPaymentNumber: () => applePaymentNumber(host, headers, data),
    // Only an authenticated, current production status may supply proof.
    resubscriptionProof: confirmedCurrent && active && data.appAccountToken ? async oldId => {
      const page = await fetchJson(`https://${host}/inApps/v2/history/${data.transactionId}?sort=DESCENDING`, { headers });
      if (page.environment !== 'Production' || page.bundleId !== bundleId ||
          page.hasMore !== false || !Array.isArray(page.signedTransactions)) return null;
      return checkResubscription(env, userId, oldId, data, page.signedTransactions.map(t => decodeJwt(t)));
    } : null,
    accountingTransactions: (initialTransaction.transactionId === data.transactionId ? [data] : [initialTransaction, data]).map(transaction => ({
      orderId: String(transaction.transactionId), purchaseDate: transaction.purchaseDate,
      money: { milliunits: transaction.price, currency: transaction.currency },
      reference: { store, country, productId: transaction.productId, transactionId: String(transaction.transactionId),
        isTest: transaction.environment !== 'Production', paid: applePaid(transaction),
        refunded: Boolean(transaction.revocationDate) },
    })),
    reference: { store, country, productId: data.productId, transactionId: String(data.transactionId),
      ...(/^[A-Z]{3}$/.test(data.storefront) ? { storefront: data.storefront } : {}),
      ...(Number.isFinite(data.purchaseDate) ? { purchasedAt: new Date(data.purchaseDate).toISOString() } : {}),
      ...(Number.isSafeInteger(data.price) && data.price > 0 && /^[A-Z]{3}$/.test(data.currency || '')
        ? { money: { milliunits: data.price, currency: data.currency } } : {}),
      evidenceVersion: 1, environment: data.environment, isTest: data.environment !== 'Production',
      paid: applePaid(data), refunded: Boolean(data.revocationDate) } };
}

export function legacyAppleClaimsOpen(env, now = Date.now()) {
  const until = Date.parse(env.APPLE_LEGACY_CLAIMS_UNTIL || '');
  return Number.isFinite(until) && now < until;
}

export async function claimPurchase(env, userId, verified) {
  if (!env.PURCHASE_CLAIMS) throw new StoreError('purchase ownership not configured');
  const stub = env.PURCHASE_CLAIMS.get(env.PURCHASE_CLAIMS.idFromName(verified.key));
  if (verified.reference?.store === 'appstore' && !verified.accountToken) {
    // Old receipts may restore only to an already recorded owner. A first
    // claimant is not proof of who started an unbound/pending StoreKit payment.
    const ownerResponse = await stub.fetch('https://purchase-claims/owner');
    const owner = ownerResponse.ok ? (await ownerResponse.json()).userId : null;
    if (owner && owner !== userId) throw new StoreError('purchase belongs to another account', 403);
    // Store builds before 2.2.4 cannot send appAccountToken at all. Until the
    // transition date they keep the previous first-claimant rule, otherwise
    // every new purchase from an old iPhone build would be left without Premium.
    if (!owner && !legacyAppleClaimsOpen(env)) throw new StoreError('legacy purchase owner required', 409);
  }
  const response = await stub.fetch('https://purchase-claims/claim', {
    method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ userId, purchaseDate: verified.purchaseDate }),
  });
  if (response.status === 403) {
    // Normal purchases never depend on history. Only a conflicting, token-bound
    // Apple receipt can enter this path. Timeouts must not mutate ownership.
    if (verified.reference?.store === 'appstore' && verified.reference.environment === 'Production' &&
        verified.accountToken && verified.active && env.ACCOUNTS && env.__ACCOUNT_ID === userId) {
      const proof = await withStoreDeadline(prepareResubscription(stub, env, userId, verified), 12000);
      if (proof && Date.parse(proof.current.expiresAt) > Date.now()) {
        const moved = await stub.fetch('https://purchase-claims/resubscribe', {
          method: 'POST', headers: { 'content-type': 'application/json' },
          body: JSON.stringify({ userId, expectedOwner: proof.oldId, start: proof.start }),
        });
        if (moved.ok) return proof.current;
        if (moved.status !== 403) throw new StoreError('purchase ownership unavailable');
      }
    }
    throw new StoreError('purchase belongs to another account', 403);
  }
  if (!response.ok) throw new StoreError('purchase ownership unavailable');
  return verified;
}

async function prepareResubscription(stub, env, userId, verified) {
  const owner = await stub.fetch('https://purchase-claims/owner');
  if (!owner.ok) throw new StoreError('purchase ownership unavailable');
  const oldId = (await owner.json()).userId;
  if (!oldId || oldId === userId) return null;
  const current = await verifyStorePurchase(verified.reference, env, userId, { refresh: true });
  if (current.key !== verified.key || current.orderId !== verified.orderId || !current.resubscriptionProof) return null;
  const start = await current.resubscriptionProof(oldId);
  return start ? { oldId, start, current } : null;
}

/** Срок источника-стора: неактивная (отозванная) покупка не даёт доступа даже с будущей датой. */
export function storeEntitlementExpiry(verified, now = Date.now()) {
  const end = Date.parse(verified.expiresAt);
  return new Date(verified.active ? end : Math.min(end, now)).toISOString();
}

// После этого срока истёкшая подписка больше не перепроверяется (у Apple
// повтор списания длится до 60 дней); новая покупка придёт через /purchase.
const REFRESH_AFTER_EXPIRY_MS = 60 * 86400000;

// Keep the longest verified Play contract as the legacy projection. Retain
// shorter concurrent contracts privately so a refund or lapse of the longest
// can reveal them again. No event is ever attributed to a different token.
export async function mergePlaySubscriptions(env, user, incoming, deadlineMs = REFRESH_VERIFY_DEADLINE_MS) {
  if (incoming.reference.store !== 'googleplay') return incoming;
  const saved = user.verifiedPurchases?.googleplay || user.verifiedPurchase;
  if (saved?.store !== 'googleplay' || !saved.purchaseToken) return incoming;
  const { parallel = [], ...main } = saved;
  const primary = { reference: main, expiresAt: entitlementsOf(user).googleplay?.expiresAt,
    autoRenewEnabled: saved.autoRenewEnabled ?? (user.verifiedPurchase?.store === 'googleplay' ? user.autoRenewEnabled : null) };
  const others = [primary, ...parallel].filter(row => row.reference.purchaseToken !== incoming.reference.purchaseToken);
  if (!others.length) return incoming;
  const deadline = Date.now() + deadlineMs;
  const checked = [];
  async function recheck(row) {
    try {
      const budget = deadline - Date.now();
      if (budget <= 0) throw new StoreError('store verification timeout');
      return await withStoreDeadline(verifyStorePurchase(row.reference, env, user.id, { refresh: true }), budget);
    } catch (error) {
      // A transient failure cannot shorten or extend the previously verified term.
      const invalid = error instanceof StoreError && [403, 422].includes(error.status);
      return { ...row, active: !invalid && Date.parse(row.expiresAt) > Date.now(), retryable: !invalid };
    }
  }
  // Bound the number of concurrent Play requests and share one deadline.
  let next = 0;
  await Promise.all(Array.from({ length: Math.min(2, others.length) }, async () => {
    while (next < others.length) {
      const index = next++;
      checked[index] = await recheck(others[index]);
    }
  }));
  const now = Date.now();
  const candidates = [incoming, ...checked];
  const active = candidates.filter(item => item.active && Date.parse(item.expiresAt) > now)
    .sort((a, b) => Date.parse(b.expiresAt) - Date.parse(a.expiresAt));
  // A renewal can fall due during an outage. Keep the receipt for the usual
  // retry window, but never count an unverified renewal as paid access.
  const pending = candidates.filter(item => item.retryable && Date.parse(item.expiresAt) <= now &&
    Date.parse(item.expiresAt) >= now - REFRESH_AFTER_EXPIRY_MS);
  let [best, ...remaining] = active;
  if (!best) {
    // Keep the current reference on a late, expired event unless its own
    // retry window has closed and it would prevent checking a newer receipt.
    best = main.purchaseToken !== incoming.reference.purchaseToken && checked[0]?.expiresAt ? checked[0] : incoming;
    if (pending.length && Date.parse(best.expiresAt) < now - REFRESH_AFTER_EXPIRY_MS) best = pending[0];
  }
  remaining.push(...pending.filter(item => item !== best));
  if (!remaining.length) return best;
  const contracts = remaining.map(({reference, expiresAt, autoRenewEnabled}) => ({reference, expiresAt, autoRenewEnabled}));
  return { ...best, reference: { ...best.reference, autoRenewEnabled: best.autoRenewEnabled, parallel: contracts },
    autoRenewEnabled: active.some(item => item.autoRenewEnabled) ? true : best.autoRenewEnabled };
}

export async function refreshStoreEntitlement(env, user, { deadlineMs = REFRESH_VERIFY_DEADLINE_MS, onVerified } = {}) {
  if (!user) return user;
  const references = { ...(user.verifiedPurchases || {}) };
  if (user.verifiedPurchase?.store && !references[user.verifiedPurchase.store]) references[user.verifiedPurchase.store] = user.verifiedPurchase;
  const verifiedAt = { ...(user.storeVerifiedAtByStore || {}) };
  let changed = false;
  const observations = [];
  for (const [store, reference] of Object.entries(references)) {
    if (Date.now() - (verifiedAt[store] || (user.verifiedPurchase?.store === store ? user.storeVerifiedAt : 0) || 0) < 300000) continue;
    const entry = entitlementsOf(user)[store];
    if (!entry || (entry.expiresAt && Date.now() - Date.parse(entry.expiresAt) > REFRESH_AFTER_EXPIRY_MS)) continue;
    const deadline = Date.now() + deadlineMs;
    try {
      // A status read keeps the saved entitlement rather than wait on the store.
      const verified = await withStoreDeadline(verifyStorePurchase(reference, env, user.id, { refresh: true }), deadlineMs);
      // An old profile may still have an expired reference. A tokenless
      // renewal must never reactivate it after a change of owner.
      if (store === 'appstore' && verified.active && !verified.accountToken && env.PURCHASE_CLAIMS) {
        const claims = env.PURCHASE_CLAIMS;
        const owner = await claims.get(claims.idFromName(verified.key)).fetch('https://purchase-claims/owner');
        if (!owner.ok) continue;
        const ownerId = (await owner.json()).userId;
        if (ownerId && ownerId !== user.id) continue;
      }
      const access = await mergePlaySubscriptions(env, user, verified, deadline - Date.now());
      setEntitlement(user, store, storeEntitlementExpiry(access));
      references[store] = access.reference;
      verifiedAt[store] = Date.now();
      user.verifiedPurchase = access.reference; // Compatible read projection.
      user.autoRenewEnabled = access.autoRenewEnabled;
      user.storeVerifiedAt = verifiedAt[store];
      changed = true;
      observations.push(verified);
    } catch (error) {
      const revoked = error instanceof StoreError && error.status === 422;
      if (store === 'googleplay' && reference.parallel?.length) {
        // A 404/410 or a timeout on the main token says nothing about
        // independent contracts. Retain only previously verified time when
        // a status is temporarily unavailable.
        const { parallel, ...main } = reference;
        const fallback = await mergePlaySubscriptions(env, user, {
          reference: main, active: !revoked && Date.parse(entry.expiresAt) > Date.now(),
          expiresAt: entry.expiresAt || new Date().toISOString(),
          autoRenewEnabled: revoked ? false : main.autoRenewEnabled,
          retryable: !revoked && !(error instanceof StoreError && error.status === 403),
        }, deadline - Date.now());
        setEntitlement(user, store, storeEntitlementExpiry(fallback));
        references[store] = user.verifiedPurchase = fallback.reference;
        user.autoRenewEnabled = fallback.autoRenewEnabled;
        verifiedAt[store] = user.storeVerifiedAt = Date.now();
        changed = true;
      } else if (revoked) {
        setEntitlement(user, store, storeEntitlementExpiry({ active: false, expiresAt: entry.expiresAt || new Date().toISOString() }));
        verifiedAt[store] = Date.now(); changed = true;
      }
    }
  }
  if (changed) {
    user.verifiedPurchases = references; user.storeVerifiedAtByStore = verifiedAt;
    await putUserRecord(env, user);
    // AccountState records analytics in its durable outbox. An accounting
    // failure must never replace a successfully verified access status.
    if (onVerified) for (const verified of observations) {
      try { await onVerified(verified); } catch (_) { /* Access is already saved. */ }
    }
  }
  return user;
}
