// The account Durable Object is the authority for profile, progress, purchase
// ledger and deletion/session generation. KV is a retryable read projection.
// Every existing account writer runs inside one globally addressed DO request;
// all local documents commit in one storage transaction after the handler ends.
import { durableRequest } from './durable_request.js';
const ACCOUNT_PREFIXES = ['retention:', 'lava:', 'user:', 'user_progress:', 'user_rating:', 'user_admin:', 'pay_intent:', 'auth_generation:', 'account_deleted:', 'apple_auth:', 'referral_used:'];
const scoped = (key, id) => ACCOUNT_PREFIXES.some(prefix => key === prefix + id) || key.startsWith('avatar:') || key.startsWith('pay_order:') || key.startsWith('payment_ledger:') || key.startsWith('pay_tx:') || key.startsWith('notified_purch:') || key.startsWith('revoked_session:' + id + ':') || key.startsWith('referral_receipt:' + id + ':') || key.startsWith('promo_receipt:' + id + ':');
const json = (body, status = 200) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
const parse = raw => { try { return raw ? JSON.parse(raw) : null; } catch { return null; } };
const noProjection = key => key.startsWith('retention:') || key.startsWith('lava:') || key.startsWith('apple_auth:') || key.startsWith('user_rating:') || key.startsWith('referral_receipt:') || key.startsWith('referral_used:') || key.startsWith('promo_receipt:');
const MAINTENANCE_PAGE = 25;
// Only a local native allocation failure can poison this object's storage.
// A failure forwarded by another DO must not reset an otherwise healthy account.
const localSqliteMemoryFailure = error => error?.remote !== true
  && /\bSQLITE_NOMEM\b/.test(String(error?.message || ''));

// After a rollback to the KV-only Worker, KV holds newer writes than this DO.
// Raising ACCOUNT_STATE_EPOCH makes older projected documents re-import from KV
// instead of overwriting it. Private DO-only documents keep their value.
const accountEpoch = env => String(env.ACCOUNT_STATE_EPOCH || '1');
const stale = (env, record) => Boolean(record) && !noProjection(record.key) && String(record.epoch || '1') !== accountEpoch(env);

export function accountStateRequired(env) { return env.ACCOUNT_STATE_REQUIRED === 'true'; }
export async function accountRpc(env, id, path, body) {
  if (!env.ACCOUNTS) {
    if (accountStateRequired(env)) throw new Error('account storage not configured');
    return null; // Isolated pre-migration fixtures only; production requires it.
  }
  const retryableRead = ['/_account/read', '/_account/read-many', '/_directory/find'].includes(path);
  return durableRequest(env.ACCOUNTS, env.ACCOUNTS.idFromName(id), stub => stub.fetch('https://account.internal' + path, {
    method: 'POST', headers: { 'content-type': 'application/json', 'x-account-id': id }, body: JSON.stringify(body || {}),
  }), { retryableRead, operation: path.slice(2).replaceAll('/', '.') });
}
export async function accountRead(env, id, key) {
  if (env.__ACCOUNT_ID === id || !env.ACCOUNTS) return env.INSTALLS?.get(key);
  const response = await accountRpc(env, id, '/_account/read', { key });
  if (!response?.ok) throw new Error('account storage unavailable');
  return (await response.json()).value;
}
export async function loginGeneration(env, id) {
  if (!env.ACCOUNT_RETENTION || env.ACCOUNT_RETENTION === 'off') return accountRead(env, id, 'auth_generation:' + id);
  return (await accountReadMany(env, id, ['auth_generation:' + id], { login: true }))[0];
}

// Session generation and individual revocation must be checked together, with
// no cache window in which a logged-out or deleted account keeps access.
export async function accountReadMany(env, id, keys, options = {}) {
  if (env.__ACCOUNT_ID === id) {
    const values = await Promise.all(keys.map(key => env.INSTALLS?.get(key, options)));
    await env.__VISIT?.(keys, values, options);
    return values;
  }
  if (!env.ACCOUNTS) return Promise.all(keys.map(key => env.INSTALLS?.get(key)));
  const response = await accountRpc(env, id, '/_account/read-many', { keys, options });
  const body = response?.ok ? await response.json() : null;
  if (Array.isArray(body?.values) && body.values.length === keys.length
      && body.values.every(value => value === null || typeof value === 'string')) return body.values;
  // During a deployment, a new Worker may reach an older AccountState. The
  // old HTTP router either returns 404 or treats this private POST as an ignored
  // installation. Fall back only for those explicit legacy responses; malformed
  // data and storage failures must never authorize a session as "not revoked".
  if (response?.status === 404 || (body?.ok === true && body.ignored === true
      && body.reason === 'not-a-store-install')) return Promise.all(keys.map(key => accountRead(env, id, key)));
  throw new Error('account storage unavailable');
}
export async function accountWrite(env, id, key, value, options = {}) {
  if (env.__ACCOUNT_ID === id || !env.ACCOUNTS) return value == null ? env.INSTALLS.delete(key) : env.INSTALLS.put(key, value, options);
  const response = await accountRpc(env, id, '/_account/write', { key, value, options });
  if (!response?.ok) throw new Error('account storage unavailable');
}
export async function paymentOwner(env, orderId, txId) {
  if (env.ACCOUNTS) {
    const response = await accountRpc(env, 'payment-directory', '/_directory/find', { orderId, txId });
    if (!response.ok) throw new Error('payment directory unavailable');
    const owner = (await response.json()).userId;
    if (owner) return owner;
  }
  if (!env.INSTALLS) return null;
  const id = orderId || (txId ? await env.INSTALLS.get('pay_tx:' + txId) : null);
  return parse(id ? await env.INSTALLS.get('pay_order:' + id) : null)?.userId || null;
}
export async function routeAccountRequest(request, env, { sessionAccountId, verifyAdminAuth }) {
  if (env.__ACCOUNT_ID || !env.ACCOUNTS) {
    if (!env.__ACCOUNT_ID && accountStateRequired(env) && !env.ACCOUNTS) return json({ error: 'account storage unavailable' }, 503);
    return null;
  }
  const url = new URL(request.url), path = url.pathname;
  // A separate coordinator calls accounts one at a time without holding an account lock.
  if (['/api/user/referral/claim', '/api/user/promo/claim'].includes(path) && request.method === 'POST') return null;
  let id = null, callbackOrder = null;
  if (path.startsWith('/api/user/')) id = await sessionAccountId(request, env);
  else if (path.startsWith('/api/admin/users/') && await verifyAdminAuth(request, env)) {
    id = String((request.method === 'GET' ? url.searchParams.get('id') : (await request.clone().json().catch(() => null))?.userId) || '').trim();
  } else if (path === '/api/pay/platega/callback' && request.method === 'POST') {
    // Do not allocate account objects or reveal a payment index to strangers.
    if (!env.PLATEGA_SECRET || request.headers.get('x-secret') !== env.PLATEGA_SECRET || request.headers.get('x-merchantid') !== env.PLATEGA_MERCHANT_ID) return null;
    const body = await request.clone().json().catch(() => null);
    callbackOrder = body?.payload;
    id = await paymentOwner(env, callbackOrder, body?.id);
    if (!id && typeof body?.id === 'string' && body.id.length <= 128) {
      const { readPaymentTransaction } = await import('./payments.js');
      let tx; try { tx = await readPaymentTransaction(env, body.id); }
      catch { return json({ error: 'payment index not ready' }, 503); }
      callbackOrder = typeof tx.payload === 'string' ? tx.payload : null;
      id = await paymentOwner(env, callbackOrder, body.id);
    }
    if (!id) return json({ error: 'payment index not ready' }, 503);
  }
  if (!id) return null;
  if (typeof id !== 'string' || id.length > 220) return json({ error: 'invalid account' }, 400);
  const headers = new Headers(request.headers); headers.set('x-account-id', id);
  headers.delete('x-account-order'); if (callbackOrder) headers.set('x-account-order', callbackOrder);
  // Reads may recover from a reset. A write can already have committed before
  // its response is lost, so never repeat it without a request-id contract.
  const retryableRead = request.method === 'GET' && ['/api/user/status', '/api/user/progress',
    '/api/user/store/status', '/api/user/store/account-token', '/api/user/referral',
    '/api/user/rating/season', '/api/user/rating/school'].includes(path);
  return durableRequest(env.ACCOUNTS, env.ACCOUNTS.idFromName(id),
    stub => stub.fetch(new Request(request, { headers })), {
      retryableRead, operation: retryableRead ? path.slice(1).replaceAll('/', '.') : 'account.request',
    });
}

export class AccountState {
  constructor(state, env) { this.state = state; this.env = env; this.tail = Promise.resolve(); }
  // Keep only completion in the long-lived queue, never the last profile or
  // progress Response. The caller still receives the original result/error.
  serial(fn) {
    const result = this.tail.then(fn).catch(error => {
      if (localSqliteMemoryFailure(error) && typeof this.state.abort === 'function') {
        // Reset only volatile execution state. Never delete storage, change the
        // account ID/epoch, re-import KV or replay the failed operation here.
        console.error('account_storage_reset', { reason: 'SQLITE_NOMEM' });
        this.state.abort('AccountState reset after local SQLITE_NOMEM');
      }
      throw error;
    });
    this.tail = result.then(() => {}, () => {});
    return result;
  }
  async fetch(request) {
    const result = await this.serial(() => this.handle(request));
    // Promo reservations are serialized; downstream account work is not.
    return typeof result === 'function' ? result() : result;
  }
  async alarm() { const result = await this.serial(async () => {
    // Alarms have a finite automatic retry budget. Save another wake-up before
    // touching any maintenance data, including list(), so a quiet account can
    // recover even after a long downstream outage or an object restart.
    await this.state.storage.setAlarm(Date.now() + 65000);
    if (await this.state.storage.get('promo-catalog')) {
      const { retryPromos } = await import('./promocodes.js');
      return retryPromos(this.state.storage, this.env, fn => this.serial(fn));
    }
    const job = await this.state.storage.get('referral-job');
    if (job && !job.done) {
      const { retryReferralClaim } = await import('./referrals.js');
      await retryReferralClaim(this.state.storage, this.env, job);
      return;
    }
    let lava = await this.state.storage.get('lava-due');
    if (lava && lava.at <= Date.now()) {
      // Already inside this account's serial queue. Reuse the same transactional
      // document handler directly without taking a second lock.
      await this.handle(new Request('https://account.internal/_account/lava-sync', {
        method: 'POST', headers: { 'x-account-id': lava.id },
      }));
      lava = await this.state.storage.get('lava-due');
    }
    const expiry = await this.expireRecords();
    const pending = await this.flush();
    const next = Math.min(expiry, lava?.at || Infinity, pending ? Date.now() + 65000 : Infinity);
    if (Number.isFinite(next)) await this.state.storage.setAlarm(next);
    else await this.state.storage.deleteAlarm();
  }); return typeof result === 'function' ? result() : result; }
  async scheduleExpiry(at) {
    const current = await this.state.storage.getAlarm?.();
    // Never postpone an already due alarm: a steady stream of account writes
    // must not keep pushing its pending projection into the future.
    if (!current || at < current) await this.state.storage.setAlarm(at);
  }
  async expireRecords() {
    let next = Infinity;
    let start;
    for (;;) {
      const records = await this.state.storage.list({ prefix: 'doc:', limit: MAINTENANCE_PAGE, ...(start ? { start } : {}) });
      for (const record of records.values()) if (!stale(this.env, record)) {
        const revocation = record.key.startsWith('revoked_session:');
        const expiry = record.expiresAt || (revocation && record.value !== null ? Number(record.value) : 0);
        const legacyNegative = revocation && record.value === null && !expiry;
        if (legacyNegative || (expiry && expiry <= Date.now())) {
          await this.state.storage.transaction(async txn => {
            // Expired revocations need no permanent tombstone: the original
            // credential has already expired. Other account/financial deletion
            // markers remain authoritative and must never be removed here.
            if (revocation) await txn.delete('doc:' + record.key);
            else await this.persistRecord(txn, { key: record.key, value: null, options: {} });
            if (!noProjection(record.key)) await txn.put('projection:' + record.key, {
              key: record.key, ...(revocation ? { deleted: true, epoch: accountEpoch(this.env) } : {}),
            });
          });
        } else if (expiry) next = Math.min(next, expiry);
      }
      if (records.size < MAINTENANCE_PAGE) break;
      start = [...records.keys()].at(-1) + '\u0000';
    }
    return next;
  }
  async loadRecord(key) {
    const record = await this.state.storage.get('doc:' + key);
    if (!record?.chunks) return record;
    const parts = []; let size = 0;
    for (let i = 0; i < record.chunks; i++) {
      const encoded = await this.state.storage.get('chunk:' + key + ':' + i);
      if (typeof encoded !== 'string') throw new Error('account document incomplete');
      const bytes = Uint8Array.from(atob(encoded), char => char.charCodeAt(0)); parts.push(bytes); size += bytes.length;
    }
    const bytes = new Uint8Array(size); let offset = 0;
    for (const part of parts) { bytes.set(part, offset); offset += part.length; }
    return { key, value: new TextDecoder().decode(bytes), options: record.options || {}, expiresAt: record.expiresAt, epoch: record.epoch };
  }
  async persistRecord(txn, record) {
    record = { ...record, epoch: accountEpoch(this.env) };
    const previous = await txn.get('doc:' + record.key);
    const bytes = record.value == null ? null : new TextEncoder().encode(record.value);
    let chunks = 0;
    if (bytes && bytes.length > 60000) {
      chunks = Math.ceil(bytes.length / 49152);
      for (let i = 0; i < chunks; i++) {
        const part = bytes.subarray(i * 49152, (i + 1) * 49152);
        await txn.put('chunk:' + record.key + ':' + i, btoa(String.fromCharCode(...part)));
      }
      await txn.put('doc:' + record.key, { key: record.key, chunks, options: record.options, expiresAt: record.expiresAt, epoch: record.epoch });
    } else await txn.put('doc:' + record.key, record);
    for (let i = chunks; i < (previous?.chunks || 0); i++) await txn.delete('chunk:' + record.key + ':' + i);
  }
  async flushIndexes() {
    const indexes = await this.state.storage.list({ prefix: 'index:', limit: MAINTENANCE_PAGE });
    for (const [key, order] of indexes) {
      try {
        const response = await accountRpc(this.env, 'payment-directory', '/_directory/register', order);
        if (!response?.ok) throw new Error('payment directory unavailable');
        await this.state.storage.delete(key);
      } catch (error) { if (localSqliteMemoryFailure(error)) throw error; return false; }
    }
    return indexes.size < MAINTENANCE_PAGE;
  }
  async flush() {
    let pendingWork = !await this.flushIndexes();
    const outbox = await this.state.storage.list({ prefix: 'effect:', limit: 25 });
    let retryEffects = false;
    for (const [key, effect] of outbox) {
      try {
        const { executeAccountEffect } = await import('./worker.js');
        // Never remove a new profile's game state when an old cleanup retries.
        if (effect.kind === 'retention-cleanup' && (await this.loadRecord('user:' + effect.userId))?.value != null) {
          await this.state.storage.delete(key);
          continue;
        }
        // A delayed refresh must use the latest committed identity, even
        // when another edit or account deletion overtakes the alarm.
        if (effect.kind === 'rating-profile') {
          effect.user = parse((await this.loadRecord('user:' + effect.userId))?.value);
          effect.rating = parse((await this.loadRecord('user_rating:' + effect.userId))?.value);
        }
        const effectResult = await executeAccountEffect(effect, this.env);
        if (effect.kind === 'rating-award' && effectResult?.cohortId) {
          const rec = await this.loadRecord('user_rating:' + effect.userId);
          if (rec?.value) {
            const parsed = parse(rec.value);
            if (parsed) {
              const settledWeeks = Array.isArray(parsed.settledWeeks) ? parsed.settledWeeks : [];
              const settledSeasons = Array.isArray(parsed.settledSeasons) ? parsed.settledSeasons : [];
              const canUpdateWeek = !settledWeeks.includes(effectResult.week)
                && (!parsed.activeWeek || parsed.activeWeek === effectResult.week);
              const canUpdateSeason = !settledSeasons.includes(effectResult.season)
                && (!parsed.activeSeason || parsed.activeSeason === effectResult.season);
              if (canUpdateWeek) {
                parsed.activeWeek = effectResult.week;
                parsed.activeCohort = effectResult.cohortId;
                parsed.weekScore = Math.max(parsed.weekScore || 0, effectResult.weekScore || 0);
              }
              if (canUpdateSeason) {
                parsed.activeSeason = effectResult.season;
                parsed.seasonScore = Math.max(parsed.seasonScore || 0, effectResult.seasonScore || 0);
              }
              if (canUpdateWeek || canUpdateSeason) {
                await this.state.storage.transaction(txn => this.persistRecord(txn, {
                  key: 'user_rating:' + effect.userId, value: JSON.stringify(parsed), options: {},
                }));
              }
            }
          }
        }
        await this.state.storage.delete(key);
      } catch (error) { if (localSqliteMemoryFailure(error)) throw error; retryEffects = true; }
    }
    if (retryEffects || outbox.size === 25) pendingWork = true;
    const pending = await this.state.storage.list({ prefix: 'projection:', limit: MAINTENANCE_PAGE });
    for (const [key, pendingRecord] of pending) {
      try {
        if (pendingRecord.projectionOnly) {
          if (String(pendingRecord.epoch) === accountEpoch(this.env)) {
            const current = await this.env.INSTALLS.get(pendingRecord.key);
            if (pendingRecord.value !== null) {
              if (current !== pendingRecord.value) await this.env.INSTALLS.put(pendingRecord.key, pendingRecord.value);
            } else if (current === pendingRecord.ownerId) await this.env.INSTALLS.delete(pendingRecord.key);
          }
          await this.state.storage.delete(key); continue;
        }
        if (pendingRecord.deleted) {
          if (String(pendingRecord.epoch) === accountEpoch(this.env)) await this.env.INSTALLS.delete(pendingRecord.key);
          await this.state.storage.delete(key); continue;
        }
        const record = await this.loadRecord(pendingRecord.key);
        if (!record || stale(this.env, record)) { await this.state.storage.delete(key); continue; }
        if (record.value == null) await this.env.INSTALLS.delete(record.key);
        else await this.env.INSTALLS.put(record.key, record.value, record.options);
        if (record.key.startsWith('avatar:') && record.value == null) await this.state.storage.delete('doc:' + record.key);
        await this.state.storage.delete(key);
      } catch (error) { if (localSqliteMemoryFailure(error)) throw error; pendingWork = true; break; }
    }
    return pendingWork || pending.size === MAINTENANCE_PAGE;
  }
  async handle(request) {
    const path = new URL(request.url).pathname;
    if (path === '/_offers/catalog') {
      const { offersState } = await import('./premium_offers.js');
      return offersState(this.state.storage, await request.json());
    }
    if (path === '/_promo/catalog') {
      const { promoCatalog } = await import('./promocodes.js');
      return promoCatalog(this.state.storage, this.env, await request.json(), fn => this.serial(fn));
    }
    if (path.startsWith('/_directory/')) return this.directory(request, path);
    if (path === '/_referral/code' || path === '/_referral/claim') {
      const { referralDirectory, referralClaim } = await import('./referrals.js');
      const body = await request.json();
      return (path === '/_referral/code' ? referralDirectory : referralClaim)(this.state.storage, this.env, body);
    }
    const id = request.headers.get('x-account-id');
    if (!id || id.length > 220) return json({ error: 'invalid account' }, 400);
    const owner = await this.state.storage.get('account-id');
    if (owner && owner !== id) return json({ error: 'wrong account' }, 403);
    if (!owner) await this.state.storage.put('account-id', id);
    const writes = new Map(), projections = new Map(), durableEffects = [];
    const get = async (key, options) => {
      if (!scoped(key, id)) return this.env.INSTALLS.get(key, options);
      const revocation = key.startsWith('revoked_session:' + id + ':');
      let record = writes.get(key) || await this.loadRecord(key);
      if (!writes.has(key) && stale(this.env, record)) record = null;
      if (!record) {
        let value = null;
        if (!noProjection(key)) value = await this.env.INSTALLS.get(key);
        // A maintenance scan must not fill cold accounts with copies or negative cache rows.
        if (path === '/_account/retention') return value;
        record = { key, value, options: {} };
        if (revocation) {
          const expiry = value === null ? options?.sessionExpiresAt : Number(value);
          // Hintless legacy/private reads must not create another permanent
          // negative entry. Positive revocations still remain authoritative.
          if (value === null && (!Number.isFinite(expiry) || expiry <= 0)) return null;
          if (Number.isFinite(expiry) && expiry > 0) {
            record.expiresAt = expiry;
            await this.scheduleExpiry(expiry);
          }
        }
        await this.state.storage.transaction(txn => this.persistRecord(txn, record));
      }
      if (revocation && !writes.has(key)) {
        // Only readSession supplies this hint, after validating the signed or
        // legacy credential. It bounds negative cache entries without adding a
        // KV read to every authenticated request. A logout still overwrites the
        // same authoritative document immediately.
        const expiry = record.value === null ? options?.sessionExpiresAt : Number(record.value);
        if (Number.isFinite(expiry) && expiry > 0 && record.expiresAt !== expiry) {
          record = { ...record, expiresAt: expiry };
          await this.scheduleExpiry(expiry);
          await this.state.storage.transaction(txn => this.persistRecord(txn, record));
        }
      }
      if (record.expiresAt && record.expiresAt <= Date.now()) return null;
      return options === 'json' || options?.type === 'json' ? parse(record.value) : record.value;
    };
    const put = async (key, value, options = {}) => {
      if (key.startsWith('user_email:')) {
        projections.set(key, { key, value: String(value), projectionOnly: true, ownerId: id, epoch: accountEpoch(this.env) }); return;
      }
      if (!scoped(key, id)) return this.env.INSTALLS.put(key, value, options);
      const expiresAt = options.expiration ? options.expiration * 1000 : options.expirationTtl ? Date.now() + options.expirationTtl * 1000 : undefined;
      writes.set(key, { key, value: String(value), options, expiresAt });
    };
    const del = async key => {
      if (key.startsWith('user_email:')) {
        projections.set(key, { key, value: null, projectionOnly: true, ownerId: id, epoch: accountEpoch(this.env) }); return;
      }
      if (!scoped(key, id)) return this.env.INSTALLS.delete(key);
      writes.set(key, { key, value: null, options: {} });
    };
    const installs = new Proxy(this.env.INSTALLS, { get: (target, key) => key === 'get' ? get : key === 'put' ? put : key === 'delete' ? del : typeof target[key] === 'function' ? target[key].bind(target) : target[key] });
    const commit = async () => {
      if (!writes.size && !projections.size && !durableEffects.length) return;
      // Persist recovery before the primary commit. A process death immediately
      // after commit must not strand a quiet account's outbox without an alarm.
      // A failed transaction can leave a harmless no-op alarm behind.
      const subscription = writes.get('lava:' + id);
      const due = subscription && parse(subscription.value)?.next;
      const expiry = Math.min(Date.now() + 65000, due || Infinity,
        ...[...writes.values()].map(record => record.expiresAt || Infinity));
      await this.scheduleExpiry(expiry);
      await this.state.storage.transaction(async txn => {
        if (subscription) {
          if (due) await txn.put('lava-due', { id, at: due });
          else await txn.delete('lava-due');
        }
        if (writes.has('account_deleted:' + id)) {
          await txn.delete('retention-visit');
          await txn.delete('doc:retention:' + id);
        }
        for (const record of writes.values()) {
          await this.persistRecord(txn, record);
          if (!noProjection(record.key)) await txn.put('projection:' + record.key, { key: record.key });
          if (record.key.startsWith('pay_order:') && record.value) await txn.put('index:' + record.key, parse(record.value));
        }
        for (const effect of durableEffects) await txn.put('effect:' + crypto.randomUUID(), effect);
        for (const projection of projections.values()) await txn.put('projection:' + projection.key, projection);
      });
      durableEffects.length = 0;
      writes.clear();
      projections.clear();
    };
    const checkpoint = async () => {
      await commit();
      // Payment creation requires the ownership directory, but never unrelated
      // KV projections, Telegram or analytics. An uncertain POST is not retried.
      if (!await this.flushIndexes()) throw new Error('payment directory unavailable');
    };
    const env = { ...this.env, INSTALLS: installs, __ACCOUNT_ID: id, __DURABLE_EFFECTS: durableEffects, __ACCOUNT_CHECKPOINT: checkpoint };
    // Reuse the existing signed-session check. No extra RPC or KV write per visit.
    env.__VISIT = async (keys, values, options) => {
      if (!['audit', 'notify', 'enforce'].includes(env.ACCOUNT_RETENTION) || keys[0] !== 'auth_generation:' + id) return;
      const now = Date.now();
      if (!options?.login && !(options?.sessionExpiresAt > now && options.sessionGeneration === (values[0] || '')
          && keys[1]?.startsWith('revoked_session:' + id + ':') && !(Number(values[1]) > now))) return;
      // Round upwards so repeated requests within an hour cannot shorten retention.
      const until = Math.ceil(now / 3600000) * 3600000;
      if ((await this.state.storage.get('retention-visit') ?? 0) < until) {
        await this.state.storage.transaction(async txn => {
          await txn.put('retention-visit', until);
          if (await txn.get('doc:retention:' + id)) await txn.delete('doc:retention:' + id);
        });
      }
    };
    let response;
    if (path === '/_account/retention') {
      const { reviewAccount } = await import('./account_retention.js');
      const { eraseInactiveAccount } = await import('./worker.js');
      const { allowNotice } = await request.json();
      response = json(await reviewAccount(env, this.state.storage, eraseInactiveAccount, allowNotice === true));
    } else if (path === '/_account/lava') {
      const { lavaAccount } = await import('./lava_web.js');
      response = await lavaAccount(request, env);
    } else if (path === '/_account/lava-sync' || path === '/_account/lava-recheck') {
      const { syncLava } = await import('./lava.js');
      const result = await syncLava(env, path === '/_account/lava-recheck');
      response = json({ ok: true, result });
    } else if (path === '/_account/read-many') {
      const { keys, options } = await request.json();
      if (!Array.isArray(keys) || !keys.length || keys.length > 8
          || keys.some(key => typeof key !== 'string' || !scoped(key, id))) return json({ error: 'invalid keys' }, 400);
      const values = await Promise.all(keys.map(key => get(key, options)));
      await env.__VISIT(keys, values, options);
      response = json({ values });
    } else if (path === '/_account/read' || path === '/_account/write') {
      const body = await request.json();
      if (!scoped(body.key || '', id)) return json({ error: 'invalid key' }, 400);
      // Maintenance must not replace answers saved since its snapshot was read.
      // Check inside this account's serialized request, before staging any write.
      if (path.endsWith('/write') && Object.hasOwn(body, 'expectedValue')
          && body.expectedValue !== await get(body.key)) return json({ error: 'account document changed' }, 409);
      if (path.endsWith('/write')) { if (body.value == null) await del(body.key); else await put(body.key, body.value, body.options || {}); }
      response = json({ ok: true, value: await get(body.key) });
    } else if (path === '/_account/apple-retain') {
      const { user, body } = await request.json();
      if (user?.id !== id) return json({ error: 'wrong account' }, 403);
      const { retainAppleAuthorization } = await import('./apple_account.js');
      await retainAppleAuthorization(env, user, body);
      response = json({ ok: true });
    } else if (path === '/_account/metadata') {
      const user = parse(await get('user:' + id));
      let summary = null;
      if (user) {
        const { userSummary } = await import('./user_store.js');
        summary = userSummary(user);
        await put('user:' + id, JSON.stringify(user), { metadata: summary });
      }
      response = json({ ok: true, summary });
    } else if (path === '/_account/promo') {
      const { promoAccountStep } = await import('./promocodes.js');
      response = await promoAccountStep(request, env);
    } else if (['/_account/referral-check', '/_account/referral-inviter', '/_account/referral-reward', '/_account/referral-complete'].includes(path)) {
      const { referralAccountStep } = await import('./referrals.js');
      response = await referralAccountStep(path, request, env);
    } else if (path === '/_account/rating-game' || path === '/_account/rating-school') {
      const handlers = await import('./worker.js');
      response = await handlers.handleAccountRating(path, request, env);
    } else {
      const handlers = await import('./worker.js');
      response = path === '/_account/reconcile' || path === '/_account/refresh' || path === '/_account/iap-event' || path === '/_account/apple-resubscription'
        ? await handlers.handleAccountMaintenance(path, request, env)
        : await handlers.handleAccountHttp(request, env);
    }
    if (response.status < 500) {
      await commit();
      // No storage or repair work after commit: even a caught native storage
      // failure can invalidate the HTTP response through the DO output gate.
      // Durable effects and KV projections run in the separate alarm event.
    }
    return response;
  }
  async directory(request, path) {
    const body = await request.json();
    if (path === '/_directory/register') {
      if (!body.orderId || !body.userId) return json({ error: 'invalid order' }, 400);
      await this.state.storage.transaction(async txn => {
        const old = await txn.get('order:' + body.orderId);
        if (old && old.userId !== body.userId) throw new Error('payment ownership conflict');
        await txn.put('order:' + body.orderId, { userId: body.userId, orderId: body.orderId, status: body.status, createdAt: body.createdAt });
        if (body.txId) await txn.put('tx:' + body.txId, body.userId);
      });
      return json({ ok: true });
    }
    if (path === '/_directory/find') {
      const order = body.orderId ? await this.state.storage.get('order:' + body.orderId) : null;
      return json({ userId: order?.userId || (body.txId ? await this.state.storage.get('tx:' + body.txId) : null) || null });
    }
    return json({ error: 'not found' }, 404);
  }
}
