import { accountRpc } from './account_state.js';

export const WEB_TARIFFS = {
  weekly: { days: 7, priceRub: 99, title: '1 неделя' },
  monthly: { days: 30, priceRub: 145, title: '1 месяц' },
  sixMonths: { days: 180, priceRub: 690, title: '6 месяцев' },
  threeMonths: { days: 90, priceRub: 290, title: '3 месяца' },
};

const STANDARD_QUARTER = 370;
const MODES = ['legacy', 'standard', 'promotion'];
const STORES = ['appstore', 'googleplay'];
const defaults = {
  revision: 0, sbpMode: 'legacy', draftPriceRub: 290, promotionPriceRub: 290,
  storeTrials: { appstore: false, googleplay: false },
  nativeQuarter: { appstore: 'legacy', googleplay: 'legacy' },
};

function catalog(settings) {
  const priceRub = { legacy: WEB_TARIFFS.threeMonths.priceRub, standard: STANDARD_QUARTER,
    promotion: settings.promotionPriceRub }[settings.sbpMode];
  return { version: 1, tariffs: { ...WEB_TARIFFS,
    threeMonths: { ...WEB_TARIFFS.threeMonths, priceRub } },
    nativeQuarter: settings.nativeQuarter, storeTrials: settings.storeTrials };
}

const json = (body, status = 200) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
const invalid = () => json({ error: 'invalid_offer' }, 400);

// This catalog has its own Durable Object and revision. A change to the
// buttons cannot invalidate a price edit, or vice versa.
const buttonKey = 'paywall-buttons';
const mobileStores = ['googleplay', 'rustore', 'appstore'];
const slots = ['standard', 'lava'];
const buttonIcons = new Set(['card', 'wallet', 'star', 'bolt', 'none']);
export const paywallLabels = { standard: 'Оформить подписку', lava: 'Оформить подписку в РФ' };

// Previous editors stored an empty string even when the field showed a caption.
// Resolve it identically for the editor and every mobile client, without a write on GET.
function withButtonLabels(saved) {
  const result = { revision: saved?.revision ?? 0 };
  if (typeof saved?.routeAndroidSbp === 'boolean') result.routeAndroidSbp = saved.routeAndroidSbp;
  if (saved?.health) result.health = saved.health;
  for (const key of slots) {
    const item = saved?.[key] ?? { enabled: true };
    result[key] = { ...item, label: item.label?.trim() || paywallLabels[key] };
  }
  return result;
}

function button(value) {
  if (typeof value?.enabled !== 'boolean' || typeof value.label !== 'string' ||
      value.label.length > 36 || /[\x00-\x1f\x7f\u2028-\u202e\u2066-\u2069]/.test(value.label)) return null;
  const label = value.label.trim();
  if (!/[\p{L}\p{N}]/u.test(label)) return null;
  return { enabled: value.enabled, label };
}

function destination(target, value, previous) {
  // A legacy editor can still save the label without resetting the destination.
  const item = value.action === undefined ? previous : value;
  if (item.action === undefined) return true;
  if (!['plans','lava','platega','link'].includes(item.action)) return false;
  target.action = item.action;
  if (item.action !== 'link') return true;
  try {
    if (typeof item.url !== 'string' || item.url.length > 2048 ||
        !/^https:\/\//i.test(item.url) || /[\s\\\x00-\x1f]/.test(item.url)) return false;
    const url = new URL(item.url);
    if (url.username || url.password || !url.hostname || url.href.length > 2048) return false;
    target.url = url.href;
    return true;
  } catch { return false; }
}

function supportsStore(action, store) {
  return action !== 'plans' || store !== 'rustore';
}

// Only replace a visible Lava destination after store filtering. A dedicated
// Platega slot takes precedence over a duplicate fallback in either position.
function buttonsForStore(settings, store) {
  const result = { revision: settings.revision };
  for (const key of slots) {
    const item = settings[key];
    const action = item.action ?? (key === 'standard' ? 'plans' : 'lava');
    const enabled = item.enabled && supportsStore(action, store) &&
      (!item.stores || item.stores.includes(store));
    const { fallback, ...primary } = item;
    result[key] = { ...primary, action, enabled };
  }
  if (settings.health?.active) {
    let hasSbp = slots.some(k => result[k].enabled && result[k].action === 'platega');
    for (const key of slots) {
      const current = result[key], fallback = settings[key].fallback;
      if (!current.enabled || current.action !== 'lava' || !fallback) continue;
      result[key] = { ...current, ...fallback, enabled: !hasSbp };
      hasSbp = true;
    }
  }
  return result;
}

const hasReserve = settings => slots.some(key => settings[key]?.enabled && settings[key].fallback?.action === 'platega');
const sbpReady = env => Boolean(env.PLATEGA_MERCHANT_ID && env.PLATEGA_SECRET);

// Upgrade pre-switch settings only when RuStore already uses Lava with an
// explicit SBP backup. A saved false is permanent, including after old edits.
function upgradeAndroid(settings) {
  if (settings.routeAndroidSbp !== undefined || !settings.revision ||
      settings.standard?.action !== 'plans' || settings.lava?.action !== 'lava' ||
      !settings.lava.enabled || settings.lava.fallback?.action !== 'platega') return false;
  return !settings.lava.stores || settings.lava.stores.includes('rustore');
}

// Only the internal scheduled job can submit observations. AccountState
// serializes these with edits. Keep the editor revision independent from
// automatic switches so a recovery cannot invalidate a draft or be undone by it.
async function observeCatalog(storage, { at, ok, platega, confirmed, androidPage }) {
  if (!Number.isSafeInteger(at) || at <= 0 || typeof ok !== 'boolean' || typeof platega !== 'boolean')
    return json({ error: 'invalid_sample' }, 400);
  const saved = await storage.get(buttonKey) ?? {};
  const previous = saved.health;
  if (previous && at - previous.at < 240000) return json({ ignored: true });
  const interval = hasReserve(saved) || saved.routeAndroidSbp ? 5 : 15;
  const consecutive = previous && previous.ok === ok && at - previous.at <= (interval + 1) * 60000;
  const down = consecutive ? !ok : previous?.down ?? (!ok && confirmed === true);
  const active = down && platega;
  const changes = (previous?.changes ?? 0) + Number(active !== (previous?.active ?? false));
  const health = { at, ok, down, active, changes, platega };
  if (typeof androidPage === 'boolean') health.androidPage = androidPage;
  // Re-evaluate under the same lock as manual saves. Invalidate stale tabs
  // once on upgrade, and leave the editor revision alone on ordinary probes.
  if (androidPage === true && ok && !down && platega && upgradeAndroid(saved)) {
    saved.routeAndroidSbp = true;
    saved.revision++;
  }
  await storage.put(buttonKey, { ...saved, health });
  return json({ ok: true });
}

export async function paywallMonitorPolicy(env) {
  const response = await readButtonSettings(env);
  if (!response.ok) throw new Error('buttons_unavailable');
  const settings = await response.json();
  return { reserve: hasReserve(settings), android: !!settings.routeAndroidSbp || upgradeAndroid(settings) };
}

export async function recordPaywallProbe(env, at, ok, confirmed, androidPage) {
  const response = await accountRpc(env, buttonKey, '/_offers/catalog', {
    operation: 'catalog_probe', at, ok, platega: sbpReady(env), confirmed, androidPage,
  });
  if (!response?.ok) throw new Error('catalog_probe_unavailable');
}

async function buttonsState(storage, change, platega) {
  const current = withButtonLabels(await storage.get(buttonKey));
  if (change === undefined) return json(current);
  const next = { revision: current.revision + 1 };
  if (current.health) next.health = current.health;
  if (change?.revision !== current.revision) return json({ error: 'buttons_changed' }, 409);
  // Older admin tabs do not know this option. Only an explicit false resets it.
  const route = change.routeAndroidSbp === undefined ? current.routeAndroidSbp : change.routeAndroidSbp;
  if (route !== undefined && typeof route !== 'boolean') return json({ error: 'invalid_buttons' }, 400);
  if (route !== undefined) next.routeAndroidSbp = route;
  for (const key of slots) {
    const input = change[key];
    const item = button(input);
    if (!item) return json({ error: 'invalid_buttons' }, 400);
    if (!destination(item, input, current[key])) return json({ error: 'invalid_destination' }, 400);
    const icon = input.icon === undefined ? current[key].icon : input.icon;
    if (icon !== undefined && !buttonIcons.has(icon)) return json({ error: 'invalid_icon' }, 400);
    if (icon !== undefined || key === 'lava') item.icon = icon ?? 'card';

    const isLava = (item.action ?? (key === 'lava' ? 'lava' : 'plans')) === 'lava';
    const fallback = input.fallback === undefined && isLava ? current[key].fallback : input.fallback;
    if (fallback != null) {
      const caption = button({ enabled: true, label: fallback.label });
      if (!isLava || fallback.action !== 'platega' || !caption || fallback.url !== undefined)
        return json({ error: 'invalid_fallback' }, 400);
      if (!platega) return json({ error: 'platega_unavailable' }, 400);
      item.fallback = { action: 'platega', label: caption.label, icon: 'wallet' };
    }

    // An older admin tab may edit a caption without sending store visibility.
    const stores = input.stores === undefined ? current[key].stores : input.stores;
    if (stores !== undefined) {
      const action = item.action ?? (key === 'standard' ? 'plans' : 'lava');
      if (!Array.isArray(stores) || !stores.length || stores.length > mobileStores.length ||
          new Set(stores).size !== stores.length ||
          !stores.every(store => mobileStores.includes(store) && supportsStore(action, store))) {
        return json({ error: 'invalid_stores' }, 400);
      }
      item.stores = mobileStores.filter(store => stores.includes(store));
    }
    next[key] = item;
  }
  if (!next.standard.enabled && !next.lava.enabled) return json({ error: 'invalid_buttons' }, 400);
  for (const store of mobileStores) {
    const scoped = buttonsForStore(next, store);
    if (!scoped.standard.enabled && !scoped.lava.enabled) return json({ error: 'missing_store', store }, 400);
  }
  await storage.put(buttonKey, next);
  return json(next);
}

async function readButtonSettings(env) {
  return await accountRpc(env, buttonKey, '/_offers/catalog', { operation: 'buttons' }) ||
    json({ error: 'buttons_unavailable' }, 503);
}

// Shared with the admin preview. Old clients can silently reroute native plans
// to SBP, so send just one provider, preferring the original second slot.
export function legacyPayment({ standard, lava }, outage) {
  const providers = ['lava', 'platega'];
  const firstIsOnlyProvider = standard.enabled && providers.includes(standard.action) &&
    !providers.includes(lava.action ?? 'lava');
  const source = !lava.enabled || firstIsOnlyProvider ? standard : lava;
  // Keep the previous Lava-only compatibility mode if neither slot is a provider.
  const action = source.action === 'platega' ? 'platega' : 'lava';
  if (action === 'lava' && outage && source.fallback) return source.fallback;
  return { action, label: source.label, icon: source.icon ?? (source === lava ? 'card' : 'none') };
}

function legacyButtons(settings) {
  return {
    // Advance past the cached Lava-only response without editing the draft.
    revision: settings.revision + 2,
    standard: { enabled: false, action: 'plans', label: settings.standard.label },
    lava: { enabled: true, ...legacyPayment(settings, settings.health?.active) },
  };
}

// Some Android versions call pay-intent directly without loading the buttons.
// Offer the subscription page only when the RUB catalog is known to work.
// Otherwise retain the original one-off payment for this legacy client.
export async function redirectAndroidSbp(env, body, now = Date.now()) {
  if (!env.LAVA_API_KEY?.trim() || !env.ACCOUNTS) return false;
  let settings;
  try {
    const response = await readButtonSettings(env);
    if (!response.ok) return false;
    settings = await response.json();
  } catch { return false; }
  if (!settings?.routeAndroidSbp) return false;
  const health = settings.health;
  if (!health?.ok || health.down || health.androidPage !== true || !Number.isSafeInteger(health.at) ||
      now - health.at > 11 * 60000 || health.at > now + 60000) return false;
  // Use only this checkout's metadata, never the last device in the profile.
  const source = body.store || body.installStore || body.source;
  const store = ['rustore', 'RuStore', 'ru.vk.store'].includes(source) ? 'rustore'
    : ['googleplay', 'play', 'Google Play', 'com.android.vending'].includes(source) ? 'googleplay' : null;
  const buttons = store ? buttonsForStore(settings, store) : legacyButtons(settings);
  const visible = action => slots.some(key => buttons[key].enabled && buttons[key].action === action);
  return visible('lava') && !visible('platega');
}

export async function readPaywallButtons(env, store) {
  if (store !== null && !mobileStores.includes(store)) return json({ error: 'invalid_store' }, 400);
  const response = await readButtonSettings(env);
  if (!response.ok) return response;
  const settings = await response.json();
  // Both client generations ignore equal revisions. Invalidate cached empty
  // labels once, keeping the admin revision unchanged for concurrent edits.
  settings.revision += 1 + (settings.health?.changes ?? 0);
  return json(store === null ? legacyButtons(settings) : buttonsForStore(settings, store));
}

export async function paywallButtons(request, env) {
  if (request.method === 'GET') {
    const url = new URL(request.url);
    return url.pathname === '/api/paywall-buttons'
      ? readPaywallButtons(env, url.searchParams.get('store'))
      : readButtonSettings(env);
  }
  const body = { operation: 'buttons', platega: sbpReady(env) };
  if (request.method === 'POST') {
    try { body.change = await request.json(); }
    catch { return json({ error: 'invalid_buttons' }, 400); }
  } else return json({ error: 'method_not_allowed' }, 405);
  return await accountRpc(env, buttonKey, '/_offers/catalog', body) || json({ error: 'buttons_unavailable' }, 503);
}

// A single, separately addressed instance of the existing AccountState class serializes
// both price reads and writes. No KV propagation delay and no rollout migration.
export async function offersState(storage, body) {
  if (body?.operation === 'catalog_probe') return observeCatalog(storage, body);
  if (body?.operation === 'buttons') return buttonsState(storage, body.change, body.platega);
  const current = await storage.get('premium-offers') || defaults;
  if (body?.operation === 'read') return json({ settings: current, catalog: catalog(current) });
  if (body?.revision !== current.revision) return json({ error: 'offers_changed' }, 409);
  const next = { ...current, revision: current.revision + 1 };
  switch (body.operation) {
    case 'save_promotion':
      if (!Number.isSafeInteger(body.priceRub) || body.priceRub <= 0 || body.priceRub >= STANDARD_QUARTER) return invalid();
      next.draftPriceRub = body.priceRub;
      break;
    case 'activate_sbp':
      if (!MODES.includes(body.mode)) return invalid();
      next.sbpMode = body.mode;
      if (body.mode === 'promotion') next.promotionPriceRub = current.draftPriceRub;
      break;
    case 'set_store':
      if (!STORES.includes(body.store) || !MODES.includes(body.mode) || typeof body.trial !== 'boolean') return invalid();
      next.storeTrials = { ...current.storeTrials, [body.store]: body.trial };
      next.nativeQuarter = { ...current.nativeQuarter, [body.store]: body.mode };
      break;
    default:
      return invalid();
  }
  await storage.put('premium-offers', next);
  return json({ settings: next, catalog: catalog(next) });
}

const rpc = (env, body) => accountRpc(env, 'premium-offers', '/_offers/catalog', body);

export async function readCatalog(env) {
  const result = await rpc(env, { operation: 'read' });
  if (!result?.ok) throw new Error('catalog_unavailable');
  const data = await result.json();
  if (data.catalog?.version !== 1) throw new Error('catalog_unavailable');
  return data.catalog;
}

export async function adminOffers(request, env) {
  if (request.method === 'GET') return await rpc(env, { operation: 'read' }) || json({ error: 'catalog_unavailable' }, 503);
  if (request.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);
  let body;
  try { body = await request.json(); } catch { return invalid(); }
  if (!['save_promotion', 'activate_sbp', 'set_store'].includes(body?.operation)) return invalid();
  return await rpc(env, body) || json({ error: 'catalog_unavailable' }, 503);
}

// This merchant-specific check does not create a payment or change the catalog.
export async function checkSbpTrial(request, env) {
  if (request.method !== 'GET') return json({ error: 'method_not_allowed' }, 405);
  const unavailable = (reason, providerStatus) => json({ error: 'sbp_trial_unavailable', reason,
    ...(providerStatus ? { providerStatus } : {}) }, 503);
  if (!env.PLATEGA_MERCHANT_ID || !env.PLATEGA_SECRET) return unavailable('not_configured');
  let response;
  try {
    response = await fetch('https://app.platega.io/subscription/trial-supported', {
      // workerd supports manual and follow. Inspect non-200 responses here to
      // keep merchant credentials on this exact URL when the provider redirects.
      method: 'GET', redirect: 'manual', signal: AbortSignal.timeout(5000),
      headers: { Accept: 'application/json', 'X-MerchantId': env.PLATEGA_MERCHANT_ID, 'X-Secret': env.PLATEGA_SECRET },
    });
  } catch { return unavailable('network'); }
  if (response.status !== 200) return unavailable('provider_http', response.status);
  try {
    const { trialSupported, maxTrialPeriodDays, minTrialAmount } = await response.json();
    const kopecks = Math.round(minTrialAmount * 100);
    if (typeof trialSupported !== 'boolean' ||
        !Number.isSafeInteger(maxTrialPeriodDays) || maxTrialPeriodDays < 0 || maxTrialPeriodDays > 2147483647 ||
        typeof minTrialAmount !== 'number' || minTrialAmount < 0 ||
        !Number.isSafeInteger(kopecks) || kopecks / 100 !== minTrialAmount) return unavailable('invalid_response');
    return json({ trialSupported, maxTrialPeriodDays, minTrialAmount });
  } catch { return unavailable('invalid_response'); }
}

// Old binaries displayed a fixed amount before they called the Worker. They never
// consume the rotating catalog, even after an operator activates a new price.
export async function quotedWebTariff(env, body, jsonResponse) {
  if (!Object.hasOwn(body, 'catalogVersion') && !Object.hasOwn(body, 'expectedPriceRub')) {
    if (!['weekly', 'threeMonths'].includes(body.tier)) {
      return { error: jsonResponse({ error: 'invalid_quote' }, 400) };
    }
    return { tariff: WEB_TARIFFS[body.tier] };
  }
  if (body.catalogVersion !== 1 || !Number.isSafeInteger(body.expectedPriceRub)) {
    return { error: jsonResponse({ error: 'invalid_quote' }, 400) };
  }
  let current;
  try { current = await readCatalog(env); }
  catch { return { error: jsonResponse({ error: 'catalog_unavailable' }, 503) }; }
  const tariff = current.tariffs[body.tier];
  if (tariff.priceRub !== body.expectedPriceRub) {
    return { error: jsonResponse({ error: 'price_changed', code: 'price_changed', catalog: current }, 409) };
  }
  return { tariff };
}
