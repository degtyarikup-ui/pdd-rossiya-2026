import { retentionEmail } from './retention_email.js';
import { accountRpc } from './account_state.js';
import { verifyStorePurchase, withStoreDeadline } from './store_verification.js';
import { appleAuthConfigured } from './apple_account.js';
import { tokenHash } from './user_auth.js';

const DAY = 86400000;
const WARNING = 30 * DAY;
const REPORT = 'maintenance:retention:v1';
const object = v => v && typeof v === 'object' && !Array.isArray(v);
const timestamp = value => typeof value === 'string' && /^\d{4}-\d\d-\d\dT/.test(value)
  ? Date.parse(value) : NaN;

export function retentionMode(env) {
  return ['audit', 'notify', 'enforce'].includes(env.ACCOUNT_RETENTION) ? env.ACCOUNT_RETENTION : 'off';
}

// Keep the time of day, clamping 31 August + 6 months to the last day of February.
function months(time, count) {
  const d = new Date(time);
  const day = d.getUTCDate();
  d.setUTCMonth(d.getUTCMonth() + count, 1);
  const last = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 0)).getUTCDate();
  d.setUTCDate(Math.min(day, last));
  return d.getTime();
}

function meaningful(value) {
  if (Array.isArray(value)) return value.length > 0;
  if (object(value)) return Object.values(value).some(meaningful);
  return Boolean(value);
}

// Sync creates a document even for a first launch with zero counters.
function hasProgress(progress, rating) {
  if (rating && (rating.peakLeague > 1 || rating.seasonHistory?.length
      || [rating.weekScore, rating.seasonScore, rating.bestSeasonRank, rating.medals,
        rating.credited, rating.pendingResults].some(meaningful))) return true;
  if (!progress) return false;
  return Object.entries(progress).some(([key, value]) => {
    if (['appVersion', 'platform', 'lastSeenAt', 'updatedAt', 'settings'].includes(key)) return false;
    if (key === 'game' && object(value)) {
      const { vehicle, vehiclePaint, ...earned } = value;
      return meaningful(earned);
    }
    if (/^(questionProgress|ticketProgress|favoriteStates)/.test(key) && object(value)) return Object.keys(value).length > 0;
    return meaningful(value);
  });
}

export function retentionPlan({ user, progress, rating, school, ledger, visit = 0, now }) {
  if (user?.app !== 'ru' || !['google','apple','yandex','telegram'].includes(user.provider)
      || !user.id?.startsWith(user.provider + '_') || !object(school)) return null;
  if (school.active !== false || (school.endedAt !== null && !Number.isFinite(timestamp(school.endedAt)))) return null;
  const seen = Math.max(timestamp(user.createdAt), timestamp(user.lastSeenAt), visit,
    ...[progress?.lastSeenAt, progress?.updatedAt].filter(v => v != null).map(timestamp));
  if (!Number.isFinite(seen) || seen > now || (progress != null && !object(progress))
      || (rating != null && !object(rating))) return null;
  if (['gplay','google_play','play','app_store','apple','rustore'].includes(user.premiumSource)) return null;
  if (user.autoRenewEnabled || (user.isPremium && user.premiumExpiresAt == null)) return null;
  if (user.purchasedAt != null && !(timestamp(user.purchasedAt) <= now)) return null;
  if (user.entitlements != null && !object(user.entitlements)) return null;
  const sources = user.entitlements || {};
  const expires = [...Object.values(sources).map(entry => timestamp(entry?.expiresAt))];
  if (user.premiumExpiresAt != null) expires.push(timestamp(user.premiumExpiresAt));
  if (expires.some(t => !Number.isFinite(t) || t > now)) return null;
  const paid = ledger || user.purchasedAt || user.verifiedPurchase || Object.keys(user.verifiedPurchases || {}).length
    || Object.keys(user.webPayments || {}).length || [...Object.keys(sources), user.premiumSource]
      .some(source => ['appstore','googleplay','web','lava','sbp','gplay','google_play','play','app_store','apple','rustore'].includes(source));
  const trained = school.endedAt !== null;
  const kind = paid ? 'paid' : trained ? 'school' : hasProgress(progress, rating)
    || user.referralCount || user.referredBy || user.grantedAt || Object.keys(sources).length ? 'free' : 'empty';
  let due = kind === 'empty' ? seen + WARNING : months(seen, paid ? 12 : 6);
  if (trained) due = Math.max(due, months(timestamp(school.endedAt), 6));
  return { kind, due, seen, warnAt: kind === 'empty' ? due : due - WARNING };
}

async function readDocument(env, key) {
  const raw = await env.INSTALLS.get(key);
  if (raw === null) return null;
  const value = JSON.parse(raw);
  if (!object(value)) throw new Error('invalid account document');
  return value;
}

async function checkPayments(env, storage, user) {
  const id = user.id;
  const lava = await readDocument(env, 'lava:' + id);
  if (lava && (lava.previous || lava.renewing || lava.next || lava.deleting || !['failed', 'paid'].includes(lava.state))) return null;
  if (lava?.state === 'paid' && !(timestamp(lava.expiresAt) <= Date.now())) return null;
  const receipts = Object.keys(user.webPayments || {});
  if (receipts.length > 25) return null;
  // A legacy profile may still hold the only copy of a payment.
  for (const orderId of receipts) {
    if (!(await readDocument(env, 'payment_ledger:' + orderId))?.awarded) return null;
  }
  const intent = await readDocument(env, 'pay_intent:' + id);
  // Cover both the current intent (including migrated KV orders) and superseded orders.
  const orders = await storage.list({ prefix: 'doc:pay_order:', limit: 26 });
  if (orders.size > 25) return null;
  const keys = new Set([...orders.keys()].map(k => k.slice(4)));
  if (intent?.lastOrder) {
    if (!intent.lastOrder.orderId) return null;
    keys.add('pay_order:' + intent.lastOrder.orderId);
  }
  let paid = lava?.state === 'paid' || (await storage.list({ prefix: 'doc:payment_ledger:', limit: 1 })).size > 0;
  for (const key of keys) {
    const order = await readDocument(env, key);
    if (order?.userId !== id || !['failed','create_failed','canceled','confirmed','chargebacked'].includes(order.status)) return null;
    if (['confirmed', 'chargebacked'].includes(order.status)) paid = true;
  }
  return { paid };
}

async function storesInactive(env, user) {
  const refs = { ...user.verifiedPurchases };
  if (user.verifiedPurchase) refs[user.verifiedPurchase.store] ??= user.verifiedPurchase;
  for (const store of ['googleplay', 'appstore']) {
    if ((user.entitlements?.[store] || user.premiumSource === store) && !refs[store]) return false;
  }
  for (const [store, ref] of Object.entries(refs)) {
    // Wait for reconciliation of any other outstanding Play contracts.
    if (ref?.parallel?.length) return false;
    if (!['appstore','googleplay'].includes(store) || ref?.store !== store || ref.country !== 'ru') return false;
    const result = await withStoreDeadline(verifyStorePurchase(ref, env, user.id, { refresh: true }), 6000);
    if (result.active !== false || result.autoRenewEnabled !== false || !(timestamp(result.expiresAt) <= Date.now())) return false;
  }
  return true;
}

function contact(user) {
  if (user.provider === 'telegram') return /^telegram_[1-9]\d{0,18}$/.test(user.id) ? user.id.slice(9) : null;
  return typeof user.email === 'string' && user.email.length <= 254 && /^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]+$/.test(user.email)
    ? user.email : null;
}

async function sendWarning(env, user, to) {
  const provider = { apple: 'Apple', google: 'Google', yandex: 'Яндекс', telegram: 'Telegram' }[user.provider];
  const text = 'Вы давно не заходили в «ПДД Россия». Через 30 дней мы сможем удалить ваш аккаунт и сохранённый на сервере прогресс. '
    + 'Чтобы сохранить их, откройте приложение с подключением к интернету и войдите в тот же аккаунт через ' + provider
    + '. Если вы уже вошли, дождитесь синхронизации. Никаких кодов или платёжных данных присылать не нужно.';
  if (user.provider === 'telegram') {
    const token = env.TELEGRAM_AUTH_BOT_TOKEN || env.BOT_TOKEN;
    if (!token) return false;
    const res = await fetch('https://api.telegram.org/bot' + token + '/sendMessage', {
      method: 'POST', headers: { 'content-type': 'application/json' }, signal: AbortSignal.timeout(6000),
      body: JSON.stringify({ chat_id: to, text }),
    });
    return res.ok && (await res.json()).ok === true;
  }
  if (!env.RETENTION_EMAIL || !env.RETENTION_FROM) return false;
  const res = await env.RETENTION_EMAIL.send({ from: { email: env.RETENTION_FROM, name: 'ПДД Россия' }, to,
    ...retentionEmail(provider) });
  return Boolean(res?.messageId);
}

// Only invoked via the private binding, inside the account's serial queue.
// The cursor and KV metadata never grant permission to erase a profile.
export async function reviewAccount(env, storage, erase, allowNotice) {
  const mode = retentionMode(env);
  const id = env.__ACCOUNT_ID;
  if (mode === 'off' || !id || !env.SCHOOL_PORTAL) return { status: 'blocked' };
  const key = 'retention:' + id;
  const notice = await readDocument(env, key);
  const blocked = async () => {
    if (notice && mode !== 'audit') await env.INSTALLS.delete(key);
    return { status: 'blocked' };
  };
  const user = await readDocument(env, 'user:' + id);
  if (!user || user.id !== id || user.app !== 'ru') return blocked();
  const visit = await storage.get('retention-visit') ?? 0;
  const now = Date.now();
  if (Math.max(visit, timestamp(user.lastSeenAt)) > now - WARNING) return blocked();
  const progress = await readDocument(env, 'user_progress:' + id);
  const rating = await readDocument(env, 'user_rating:' + id);
  const payments = await checkPayments(env, storage, user);
  if (!payments) return blocked();
  const portal = env.SCHOOL_PORTAL.getByName('schools-v1');
  const result = JSON.parse(await portal.studentGroup(id, 'retention', '{}'));
  if (result?.status !== 200) throw new Error('school status unavailable');
  const plan = retentionPlan({ user, progress, rating, school: result.body, ledger: payments.paid, visit, now });
  if (!plan || now < plan.warnAt) return blocked();
  const summary = { kind: plan.kind, bytes: new TextEncoder().encode(JSON.stringify([user, progress, rating])).length };
  const to = contact(user);
  if (!to) return { ...await blocked(), ...summary, status: 'unreachable' };
  if (mode === 'audit') return { ...summary, status: 'candidate' };
  const fingerprint = await tokenHash(JSON.stringify([1, env.ACCOUNT_STATE_EPOCH, id, user.createdAt, to, plan, result.body.endedAt]));
  const sent = notice?.fingerprint === fingerprint && Number.isSafeInteger(notice.sentAt)
    && notice.sentAt >= plan.warnAt && notice.sentAt <= now;
  if (sent && (mode !== 'enforce' || now < Math.max(plan.due, notice.sentAt + WARNING))) {
    return { ...summary, status: 'waiting' };
  }
  if (!sent && !allowNotice) return { ...summary, status: 'deferred' };
  if (user.provider === 'apple' && (!appleAuthConfigured(env) || !(await readDocument(env, 'apple_auth:' + id))?.refreshToken)) return blocked();
  if (!await storesInactive(env, user)) return blocked();
  if (!sent) {
    if (notice?.fingerprint === fingerprint && notice.retryAt > now) return { ...summary, status: 'unreachable' };
    // Persist the attempt before sending so an interrupted response cannot cause a burst of duplicates.
    const retryAt = now + 7 * DAY;
    await env.INSTALLS.put(key, JSON.stringify({ fingerprint, retryAt }));
    await env.__ACCOUNT_CHECKPOINT();
    let ok = false;
    try { ok = await sendWarning(env, user, to); } catch { /* Do not log addresses or provider payloads. */ }
    if (ok) await env.INSTALLS.put(key, JSON.stringify({ fingerprint, sentAt: Date.now() }));
    return { ...summary, attempted: true, status: ok ? 'warned' : 'unreachable' };
  }
  await erase(env, id, rating);
  return { ...summary, status: 'deleted' };
}

export async function retentionReport(env) {
  const mode = retentionMode(env);
  if (mode === 'off') return null;
  const state = await readDocument(env, REPORT);
  return { mode, current: state?.mode === mode ? state.current : null, previous: state?.previous || null };
}

function emptyReport() {
  return { started: Date.now(), scanned: 0, candidate: 0, warned: 0, waiting: 0,
    deleted: 0, errors: 0, blocked: 0, unreachable: 0, deferred: 0,
    empty: 0, free: 0, school: 0, paid: 0, bytes: 0, removedBytes: 0 };
}

export async function scanRetention(env) {
  const mode = retentionMode(env);
  if (mode === 'off' || !env.ACCOUNTS || !env.INSTALLS) return;
  const state = await readDocument(env, REPORT);
  const resume = state?.mode === mode && state.cursor;
  const current = resume ? state.current : emptyReport();
  const page = await env.INSTALLS.list({ prefix: 'user:', limit: 25, cursor: resume || undefined });
  let notifications = 0;
  for (const { name, metadata } of page.keys) {
    current.scanned++;
    if ((metadata?.app && metadata.app !== 'ru') || timestamp(metadata?.lastSeenAt) > Date.now() - WARNING) continue;
    try {
      const response = await accountRpc(env, name.slice(5), '/_account/retention', { allowNotice: notifications < 2 });
      const result = response?.ok && await response.json();
      if (!['candidate','warned','waiting','deleted','blocked','unreachable','deferred'].includes(result?.status)) throw new Error();
      if (result.attempted) notifications++;
      current[result.status]++;
      if (['free','school','empty','paid'].includes(result.kind)) {
        current[result.kind]++;
        if (result.status === 'deleted') current.removedBytes += result.bytes;
        else current.bytes += result.bytes;
      }
    } catch { current.errors++; }
  }
  const more = page.list_complete === false && page.cursor;
  await env.INSTALLS.put(REPORT, JSON.stringify({ mode, cursor: more || null, current: more ? current : null,
    previous: more ? state?.previous || null : { ...current, finished: Date.now(), mode } }));
}
