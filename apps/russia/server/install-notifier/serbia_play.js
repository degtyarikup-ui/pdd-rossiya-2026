import { boundedJson, abuseBudget, HttpFailure } from './request_security.js';
import { activeGoogleSubscriptionStates, googleAccessToken, googleEntitlement } from './store_verification.js';

const products = new Set([
  'rs.pdd.pddapp.sub.week',
  'rs.pdd.pddapp.sub.3months.v2',
  'rs.pdd.pddapp.sub.3months.trial3d',
]);
const purchases = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/rs.pdd.pdd_app/purchases';
const inactiveStates = new Set([
  'SUBSCRIPTION_STATE_PENDING',
  'SUBSCRIPTION_STATE_PENDING_PURCHASE_CANCELED',
  'SUBSCRIPTION_STATE_PAUSED',
  'SUBSCRIPTION_STATE_ON_HOLD',
  'SUBSCRIPTION_STATE_EXPIRED',
]);

// Google Play owns the entitlement for this account-free app. A new install
// restores it by presenting its Play receipt to this same fixed-package lookup.
export async function verifySerbiaSubscription(request, env) {
  if (request.method !== 'POST') throw new HttpFailure(405, 'method not allowed', { Allow: 'POST' });
  const { productId, purchaseToken } = await boundedJson(request, 12 * 1024);
  if (!products.has(productId)) throw new HttpFailure(422, 'unknown product');
  if (typeof purchaseToken !== 'string' || purchaseToken.length > 8192 ||
      !purchaseToken || /\s/.test(purchaseToken) || /^\.+$/.test(purchaseToken)) {
    throw new HttpFailure(400, 'invalid purchase token');
  }
  await abuseBudget(request, env, 'serbia-play-verify', { limit: 30, windowMs: 60000, globalLimit: 300 });

  try {
    const access = await googleAccessToken(env);
    const headers = { Authorization: 'Bearer ' + access };
    const tokenPath = encodeURIComponent(purchaseToken);
    const response = await fetch(purchases + '/subscriptionsv2/tokens/' + tokenPath, {
      headers, signal: AbortSignal.timeout(8000),
    });
    if ([400, 404, 410].includes(response.status)) throw new HttpFailure(422, 'invalid purchase');
    if (!response.ok) throw new Error();
    const subscription = await response.json();
    if (!Array.isArray(subscription?.lineItems)) throw new Error();
    if (!subscription.lineItems.some(item => item?.productId === productId)) {
      throw new HttpFailure(422, 'wrong product');
    }

    let active = false;
    let expiresAt = null;
    if (activeGoogleSubscriptionStates.has(subscription.subscriptionState)) {
      ({ active, expiresAt } = googleEntitlement(subscription, productId));
    } else if (!inactiveStates.has(subscription.subscriptionState)) {
      throw new Error();
    }
    if (active && subscription.acknowledgementState !== 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED') {
      if (subscription.acknowledgementState !== 'ACKNOWLEDGEMENT_STATE_PENDING') throw new Error();
      const confirmation = await fetch(purchases + '/subscriptions/' + productId + '/tokens/' + tokenPath + ':acknowledge', {
        method: 'POST', headers: { ...headers, 'Content-Type': 'application/json' },
        body: '{}', signal: AbortSignal.timeout(8000),
      });
      // If two devices restore simultaneously, a retry reads the acknowledged
      // state. Never turn a failed or uncertain acknowledgement into a grant.
      if (!confirmation.ok) throw new Error();
    }
    return Response.json({ productId, active, expiresAt }, { headers: { 'Cache-Control': 'no-store' } });
  } catch (error) {
    if (error instanceof HttpFailure) throw error;
    throw new HttpFailure(503, 'store verification unavailable', { 'Retry-After': '5' });
  }
}
