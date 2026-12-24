// Only bounded technical enums, counts and app source locations cross the
// diagnostic boundary. Never retain raw SDK messages, URLs or stack traces.
import { storeProducts } from './store_products.js';
const products = new Set(Object.values(storeProducts).flatMap(Object.keys));

// These values come from an account object, never from a client diagnostic
// or a vendor's response body. Keep Lava separate from Platega and support.
const lavaReasons = new Set(['network', 'timeout', 'http', 'invalid_response', 'catalog_format',
  'catalog_product', 'catalog_missing', 'catalog_offer', 'catalog_page', 'catalog_price', 'catalog_empty']);
export function lavaFailure(reason, status) {
  const kind = typeof reason === 'string' ? reason.replace(/^(invoice|subscription)_/, '') : '';
  return {
    lavaReason: lavaReasons.has(kind) ? kind : 'invalid_response',
    ...(Number.isInteger(status) && status >= 300 && status <= 599 ? { lavaStatus: status } : {}),
  };
}

export function incidentContext(incident) {
  const context = sanitizeDiagnosticContext(incident.context);
  if (incident.origin === 'server' && incident.code?.startsWith('lava_provider_unavailable:') &&
      incident.context?.lavaReason && ['lava_catalog', 'lava_verify'].includes(context.stage)) {
    Object.assign(context, lavaFailure(incident.context.lavaReason, incident.context.lavaStatus));
  }
  return context;
}

export const lavaHeaders = ['x-pdd-lava-stage', 'x-pdd-lava-reason', 'x-pdd-lava-status'];
export function forwardLavaHeaders(source, target) {
  if (source.status === 502) {
    for (const key of lavaHeaders) if (source.headers.has(key)) target.headers.set(key, source.headers.get(key));
  }
  return target;
}

export function sanitizeDiagnosticContext(value) {
  const input = value && typeof value === 'object' && !Array.isArray(value) ? value : {};
  const result = {};
  for (const [key, allowed] of Object.entries({
    phase: ['background', 'paywall', 'purchase', 'store_action'],
    stage: ['availability', 'query', 'framework', 'framework_image', 'unhandled', 'server', 'telegram_request', 'telegram_check', 'provider', 'session',
      'notice_session', 'notice_feed', 'notice_decode', 'notice_topic', 'lava_catalog', 'lava_verify'],
    sdkSource: ['app_store', 'google_play'],
    firstRoute: ['gateway', 'worker'],
    successfulRoute: ['gateway', 'worker'],
    errorType: ['Error', 'TypeError', 'RangeError', 'ReferenceError', 'SyntaxError'],
    supportStage: ['list', 'seed'],
  })) if (allowed.includes(input[key])) result[key] = input[key];
  for (const key of ['attempt', 'requestedCount', 'returnedCount', 'missingCount']) {
    if (Number.isInteger(input[key]) && input[key] >= 0 && input[key] <= 100) result[key] = input[key];
  }
  for (const key of ['retryable', 'overloaded']) if (typeof input[key] === 'boolean') result[key] = input[key];
  if (Number.isInteger(input.upstreamStatus) && input.upstreamStatus >= 400 && input.upstreamStatus <= 599) result.upstreamStatus = input.upstreamStatus;
  if (Number.isInteger(input.httpStatus) && input.httpStatus >= 400 && input.httpStatus <= 599) result.httpStatus = input.httpStatus;
  if (typeof input.sdkCodeHash === 'string' && /^[a-f0-9]{16}$/.test(input.sdkCodeHash)) result.sdkCodeHash = input.sdkCodeHash;
  if (Array.isArray(input.missingIds)) result.missingIds = [...new Set(input.missingIds.filter(v => products.has(v)))].slice(0, 5);
  if (Array.isArray(input.frames)) result.frames = input.frames.filter(v => typeof v === 'string' && v.length <= 160 && /^(?:package:(?:pdd_app|flutter)\/(?:[a-zA-Z0-9_]+\/)*[a-zA-Z0-9_]+\.dart(?::\d{1,6}(?::\d{1,5})?)?|[a-zA-Z0-9_-]{1,48}\.m?js:\d{1,6}:\d{1,5})$/.test(v)).slice(0, 6);
  return result;
}

export function diagnosticOs(value) {
  return typeof value === 'string' && /^(?:Android|iOS) [\d.]{1,16}(?: \(SDK \d{1,3}\))?$/.test(value) ? value : null;
}

// The saved server profile has a future Premium expiry. This can lower urgency,
// but does not prove a background replay, delivery of this transaction, or the
// device's current access. Keep these incidents visible.
const STORE_CHECKS = new Set(['premium.verify', 'iap.process', 'iap.complete']);
export function storeRecheckWithPremium(event) {
  const at = Number.isFinite(event.receivedAt) ? event.receivedAt : event.ts;
  return STORE_CHECKS.has(event.operation) && Date.parse(event.premiumActiveUntil) > at;
}

export function diagnosticNotificationPolicy(event) {
  // A recovered sign-in is a successful outcome; it remains in the CSV.
  if (event.operation === 'auth.recovered') return { notify: false, windowMs: 600000 };
  // The purchase endpoint independently reports this exact rejection.
  if (event.origin === 'client' && event.operation === 'premium.verify' &&
      event.code === 'purchase_belongs_to_another_account') return { notify: false, windowMs: 600000 };
  // Repeated background StoreKit replays for the same rejected account notify
  // once every 12 hours per user instead of waking on every app launch.
  if (event.category === 'purchase' &&
      ['purchase_belongs_to_another_account', 'legacy_purchase_owner_required'].includes(event.code)) {
    return { notify: true, windowMs: 12 * 3600000 };
  }
  const expectedSlowStartup = event.operation === 'startup.premium' && event.code === 'timeout';
  // Old clients cannot tell prefetch from paywall. Keep their first warning,
  // but group repetition for an hour. Foreground reports keep a 10 min window.
  const productPrefetch = event.operation === 'iap.products' && !['paywall', 'purchase'].includes(event.context?.phase);
  const urgentPayment = event.category === 'purchase' && !expectedSlowStartup && !productPrefetch && !storeRecheckWithPremium(event);
  return { notify: true, windowMs: urgentPayment ? 600000 : 3600000 };
}

// Strip server stack locations down to module basename and line/column only.
export function serverErrorContext(error) {
  const frames = [...String(error?.stack || '').matchAll(/(?:^|[\s(/])([a-zA-Z0-9_-]{1,48}\.m?js:\d{1,6}:\d{1,5})(?=[)\s]|$)/g)].map(match => match[1]);
  return sanitizeDiagnosticContext({ stage: 'server', errorType: error?.name, frames,
    retryable: error?.retryable, overloaded: error?.overloaded,
    supportStage: error?.supportStage, upstreamStatus: error?.upstreamStatus });
}
