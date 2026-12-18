import { accountRead, accountRpc } from './account_state.js';
import { accountTokenForUserId } from './store_account.js';
import { entitlementsOf } from './entitlements.js';

const token = t => typeof t?.appAccountToken === 'string' ? t.appAccountToken.toLowerCase() : '';
const production = t => t.environment === 'Production' && t.inAppOwnershipType === 'PURCHASED' &&
  Number.isSafeInteger(t.purchaseDate) && Number.isSafeInteger(t.expiresDate) &&
  t.expiresDate > t.purchaseDate && !t.revocationDate && /^\d{1,40}$/.test(t.transactionId);

// History is sorted by purchase time here, not the order Apple signs updates
// (an upgraded trial may be re-signed AFTER its paid replacement).
export function resubscriptionStart(history, current, previous, oldToken, newToken) {
  if (!production(current) || current.isUpgraded || token(current) !== newToken ||
      current.purchaseDate > Date.now() || current.expiresDate <= Date.now() ||
      !oldToken || !newToken || oldToken === newToken) return null;
  const rows = history.filter(t => t.originalTransactionId === current.originalTransactionId)
    .sort((a,b) => a.purchaseDate - b.purchaseDate);
  const last = rows.at(-1);
  if (!last || last.transactionId !== current.transactionId || last.productId !== current.productId ||
      last.purchaseDate !== current.purchaseDate || last.expiresDate !== current.expiresDate ||
      last.isUpgraded || token(last) !== newToken) return null;
  let i = rows.length - 1;
  while (i > 0 && token(rows[i-1]) === newToken) i--;
  const first = rows[i], prior = rows[i-1];
  if (!prior || first.transactionReason !== 'PURCHASE' || token(prior) !== oldToken ||
      prior.transactionId !== previous.transactionId || prior.productId !== previous.productId ||
      !production(prior) || prior.isUpgraded || prior.expiresDate >= first.purchaseDate) return null;
  // Reject missing dates, ambiguity and any older period still overlapping
  // the new purchase. A superseded trial within the NEW account is fine.
  for (const [index,t] of rows.entries()) {
    if (t.bundleId !== current.bundleId || t.environment !== 'Production' ||
        !Number.isSafeInteger(t.expiresDate) || !Number.isSafeInteger(t.purchaseDate) ||
        (index > 0 && t.purchaseDate <= rows[index-1].purchaseDate)) return null;
    if (index < i && t.expiresDate >= first.purchaseDate) return null;
    if (index >= i && (!production(t) || token(t) !== newToken)) return null;
  }
  return first.purchaseDate;
}

export async function checkResubscription(env, userId, oldId, current, history) {
  if (!env.ACCOUNTS || env.__ACCOUNT_ID !== userId || !oldId || oldId === userId || !production(current)) return null;
  const old = JSON.parse(await accountRead(env, oldId, 'user:' + oldId) || 'null');
  const target = JSON.parse(await env.INSTALLS.get('user:' + userId) || 'null');
  const previous = old?.verifiedPurchases?.appstore || old?.verifiedPurchase;
  const oldExpiry = Date.parse(entitlementsOf(old)?.appstore?.expiresAt);
  const targetEntry = entitlementsOf(target)?.appstore;
  if (old?.id !== oldId || target?.id !== userId || previous?.store !== 'appstore' ||
      previous.environment !== 'Production' || previous.refunded || previous.isTest ||
      !(oldExpiry < Date.now()) || (targetEntry && !(Date.parse(targetEntry.expiresAt) < Date.now()))) return null;
  const start = resubscriptionStart(history, current, previous,
    await accountTokenForUserId(oldId), await accountTokenForUserId(userId));
  return start && oldExpiry < start ? start : null;
}

// Private, short-lived operator request for an already rejected purchase.
// Only an identifier is accepted. AccountState re-reads Apple and runs the
// normal ownership checks. No public route, manual grant or profile KV write.
export async function reconcileAppleResubscription(env) {
  const job = JSON.parse(await env.INSTALLS.get('ops:apple-resubscription:v1') || 'null');
  if (!job || !env.ACCOUNTS || !/^(apple|yandex|google|telegram)_[a-zA-Z0-9._-]{1,160}$/.test(job.userId) ||
      !/^\d{1,40}$/.test(job.transactionId) || typeof job.productId !== 'string' ||
      !Number.isSafeInteger(job.until) || job.until <= Date.now() || job.until > Date.now()+900000) return;
  const result = await accountRpc(env, job.userId, '/_account/apple-resubscription',
    { transactionId: job.transactionId, productId: job.productId });
  if (!result?.ok) throw new Error('Apple resubscription not reconciled');
}
