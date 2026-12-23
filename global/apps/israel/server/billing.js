import { SignJWT, importPKCS8, decodeJwt, CompactEncrypt, compactDecrypt } from 'jose';
import { requireThat, json, digest, hex } from './http.js';
import { googleToken } from './services.js';
import { billingMode, defaults } from './config.js';
import { openReviewPass, sealReviewPass } from './review_pass.js';

const pkg = 'online.pdddrive.israel';
const products = new Set(defaults.offers.plans.map((plan) => plan.productId));
const hour = 3600000;
const missingAppleTransaction = Symbol('missingAppleTransaction');

export function ready(env, store) {
  return billingMode(env, store) !== 'off' && configured(env, store);
}

export function configured(env, store) {
  return /^[0-9a-f]{64}$/.test(env.IL_RECEIPT_KEY || '') &&
    (store === 'googleplay' ? !!env.IL_PLAY : store === 'appstore' && !!env.IL_APPSTORE);
}

export async function accountToken(id) {
  const value = hex(await crypto.subtle.digest('SHA-1', new TextEncoder().encode(pkg + ':' + id)));
  return (
    value.slice(0, 8) +
    '-' +
    value.slice(8, 12) +
    '-5' +
    value.slice(13, 16) +
    '-8' +
    value.slice(17, 20) +
    '-' +
    value.slice(20, 32)
  );
}
function key(env) {
  return Uint8Array.from(env.IL_RECEIPT_KEY.match(/../g), (v) => parseInt(v, 16));
}

async function storeGet(url, jwt, trySandbox = false) {
  const response = await fetch(url, {
    headers: { Authorization: 'Bearer ' + jwt },
    redirect: 'manual', signal: AbortSignal.timeout(15000),
  });
  if (trySandbox && response.status === 404 &&
      (await response.json().catch(() => null))?.errorCode === 4040010) return missingAppleTransaction;
  requireThat(response.ok, response.status === 404 ? 400 : 503, 'verification_failed');
  return response.json();
}

async function play(env, id, product, proof, renewal) {
  requireThat(typeof proof === 'string' && /^[\w.:-]{10,4096}$/.test(proof));
  const token = await googleToken(env.IL_PLAY, 'androidpublisher');
  const data = await storeGet('https://androidpublisher.googleapis.com/androidpublisher/v3/applications/' +
    pkg + '/purchases/subscriptionsv2/tokens/' + encodeURIComponent(proof), token);
  const sandbox = data.testPurchase != null;
  const test = billingMode(env,'googleplay') === 'test';
  // License testers use the same Play app and channel as paying users.
  // Only a fresh checkout or restore can receive a device-only test pass.
  requireThat(test ? sandbox : !sandbox || !renewal, 400, 'wrong_environment');
  requireThat(data.externalAccountIdentifiers?.obfuscatedExternalAccountId === await digest(id),
    403, 'wrong_owner');
  const item = data.lineItems?.find((row) => row.productId === product);
  const basePlan = product === pkg+'.sub.month' ? 'monthly' : 'six-months';
  requireThat(item?.offerDetails?.basePlanId === basePlan && data.subscriptionState, 400, 'invalid_product');
  const active = ['ACTIVE', 'IN_GRACE_PERIOD', 'CANCELED']
    .some((s) => data.subscriptionState === 'SUBSCRIPTION_STATE_' + s);
  return {
    receipt: await digest('googleplay:' + proof),
    sandbox,
    expires: active ? Date.parse(item.expiryTime) : 0,
    product,
  };
}

async function apple(env, id, product, proof, renewal) {
  requireThat(typeof proof === 'string' && /^\d{1,30}$/.test(proof));
  const credentials = JSON.parse(env.IL_APPSTORE);
  const jwt = await new SignJWT({ bid: pkg })
    .setProtectedHeader({ alg: 'ES256', kid: credentials.keyId, typ: 'JWT' })
    .setIssuer(credentials.issuer).setAudience('appstoreconnect-v1')
    .setIssuedAt().setExpirationTime('5m').sign(await importPKCS8(credentials.privateKey, 'ES256'));
  const path = '/inApps/v1/subscriptions/' + proof;
  let test = billingMode(env, 'appstore') === 'test';
  let data;
  if (!test) {
    data = await storeGet('https://api.storekit.apple.com' + path, jwt, !renewal);
    // A production build may run in TestFlight or App Review. Never retry
    // production renewals, authentication failures or outages in Sandbox.
    test = data === missingAppleTransaction;
  }
  if (test) data = await storeGet('https://api.storekit-sandbox.apple.com' + path, jwt);
  requireThat(data?.environment === (test ? 'Sandbox' : 'Production') && data.bundleId === pkg &&
    (data.appAppleId == null || String(data.appAppleId) === '6849475542'));
  const owner = await accountToken(id);
  // Read signed payloads exclusively from the authenticated Apple API response.
  // A client cannot submit a JWS. Status includes the most recent renewal.
  const rows = data.data?.flatMap((g) => g.lastTransactions || []) || [];
  for (const row of rows) {
    const tx = decodeJwt(row.signedTransactionInfo);
    if (tx.environment !== data.environment || tx.bundleId !== pkg ||
        !tx.originalTransactionId || tx.originalTransactionId !== row.originalTransactionId ||
        !products.has(tx.productId) || (!renewal && tx.productId !== product)) continue;
    requireThat(tx.appAccountToken?.toLowerCase() === owner, 403, 'wrong_owner');
    let expires = tx.expiresDate;
    if (row.status === 4 && row.signedRenewalInfo) {
      const info = decodeJwt(row.signedRenewalInfo);
      requireThat(info.originalTransactionId === tx.originalTransactionId && info.environment === data.environment);
      expires = info.gracePeriodExpiresDate;
    }
    if (![1, 4].includes(row.status) || tx.revocationDate || tx.isUpgraded) expires = 0;
    return {receipt: await digest('appstore:' + tx.originalTransactionId), expires, product: tx.productId, sandbox: test};
  }
  requireThat(false, 400, 'invalid_product');
}

async function verify(env, id, store, product, proof, renewal = false) {
  requireThat(ready(env, store), 503, 'verification_unavailable');
  requireThat(products.has(product), 400, 'invalid_product');
  const result = store === 'googleplay' ? await play(env, id, product, proof, renewal) :
    await apple(env, id, product, proof, renewal);
  requireThat(Number.isSafeInteger(result.expires) && result.expires >= 0, 503, 'invalid_expiry');
  return result;
}

function nextCheck(now, expires) {
  return Math.min(now + 6 * hour, Math.max(now + 5 * 60000, expires - 10 * 60000));
}

export async function purchase(env, user, body) {
  const { id } = user;
  const { store, productId } = body;
  const proof = store === 'appstore' ? body.transactionId : body.purchaseToken;
  const checked = Date.now();
  const { receipt, expires, product, sandbox } = await verify(env, id, store, productId, proof);
  requireThat(expires > Date.now(), 400, 'inactive');
  const mode = billingMode(env, store);
  if (sandbox && mode === 'production') {
    const sandboxPass = await sealReviewPass(env, user, { store, proof, product, expires, checked });
    return json({ok:true, isPremium:true, premiumSource:store, sandboxPass,
      premiumExpiresAt:new Date(Math.max(expires,user.premium_until)).toISOString()});
  }
  const subject = await digest('store:' + id);
  const db = env.IL_DB;
  // A store token permits future status queries. Keep only an authenticated,
  // encrypted copy linked to this account until expiry or account deletion.
  const encrypted = await new CompactEncrypt(new TextEncoder().encode(proof))
    .setProtectedHeader({ alg: 'dir', enc: 'A256GCM' }).encrypt(key(env));
  const [, , status] = await db.batch([
    db.prepare(`INSERT INTO il_store VALUES(?,?,?,?,?,?)
      ON CONFLICT(receipt) DO UPDATE SET expires=excluded.expires,product=excluded.product
      WHERE subject=excluded.subject AND NOT EXISTS (
        SELECT 1 FROM il_receipt_checks WHERE receipt=? AND checked>?)`)
      .bind(receipt, subject, store, product, expires, checked, receipt, checked),
    db.prepare(`INSERT INTO il_receipt_checks(receipt,account,proof,mode,checked,due)
      SELECT receipt,?,?,?,?,? FROM il_store WHERE receipt=? AND subject=?
      ON CONFLICT(receipt) DO UPDATE SET proof=excluded.proof,checked=excluded.checked,due=excluded.due,mode=excluded.mode
      WHERE account=excluded.account AND checked<=excluded.checked`)
      .bind(id, encrypted, mode, checked, nextCheck(checked, expires), receipt, subject),
    db.prepare(`SELECT premium_until FROM il_entitlements JOIN il_receipt_checks ON account=id
      JOIN il_store USING(receipt) WHERE receipt=? AND subject=? AND id=? AND expires>?`)
      .bind(receipt, subject, id, checked),
  ]);
  requireThat(status.results.length, 409, 'wrong_owner');
  return json({ ok: true, isPremium: true, premiumSource: store,
    premiumExpiresAt: new Date(status.results[0].premium_until).toISOString() });
}

export async function subscriptionStatus(request, env, user, profile = null) {
  const now = Date.now();
  let expiry = user.premium_until;
  const paid = expiry > now && await env.IL_DB.prepare(
    'SELECT store FROM il_receipt_checks JOIN il_store USING(receipt) WHERE account=? AND expires>? ORDER BY expires DESC LIMIT 1'
  ).bind(user.id, now).first();
  let premiumSource = paid?.store ?? null;
  let sandboxPass;
  const pass = await openReviewPass(request, env, user);
  if (pass) {
    let expires = pass.expires;
    sandboxPass = pass.token;
    if (expires <= now || pass.checked + 60000 <= now) {
      try {
        const testEnv = pass.store === 'appstore' ? {...env, IL_APPSTORE_MODE:'test'} : {...env, IL_PLAY_MODE:'test'};
        const check = await verify(testEnv, user.id, pass.store, pass.product, pass.proof, true);
        expires = check.expires;
        if (expires > now) sandboxPass = await sealReviewPass(env, user, {
          store:pass.store, proof:pass.proof, product:check.product, expires, checked:now,
        });
      } catch (error) {
        if (error.status < 500) expires = 0;
        else if (expires <= now) throw error;
      }
    }
    if (expires > now) {
      expiry = Math.max(expiry, expires);
      premiumSource ??= pass.store;
    } else sandboxPass = undefined;
  }
  return json({ok:true,isPremium:expiry > now,premiumSource,sandboxPass,...(profile ? {profile} : {}),
    premiumExpiresAt:expiry ? new Date(expiry).toISOString() : null});
}

export async function refreshReceipts(env, now) {
  if (!ready(env, 'googleplay') && !ready(env, 'appstore')) return;
  const db = env.IL_DB;
  const { results } = await db.prepare(`SELECT receipt,account,proof,checked,store,product,expires
    FROM il_receipt_checks JOIN il_store USING(receipt)
    WHERE ((store='appstore' AND mode=?) OR (store='googleplay' AND mode=?))
      AND due<=? ORDER BY due LIMIT 12`)
    .bind(billingMode(env,'appstore'), billingMode(env,'googleplay'), now).all();
  for (const row of results) {
    if (!ready(env, row.store)) continue;
    const { receipt, account, checked } = row;
    try {
      const { plaintext } = await compactDecrypt(row.proof, key(env), {
        keyManagementAlgorithms: ['dir'], contentEncryptionAlgorithms: ['A256GCM'],
      });
      const state = await verify(env, account, row.store, row.product, new TextDecoder().decode(plaintext), true);
      if (state.receipt !== receipt) throw new Error('receipt_changed');
      const expired = state.expires <= now;
      // Compare-and-swap prevents an old poll from overwriting a newer restore.
      await db.batch([
        db.prepare(`UPDATE il_store SET expires=?,product=? WHERE receipt=? AND EXISTS
          (SELECT 1 FROM il_receipt_checks WHERE receipt=? AND checked=?)`)
          .bind(state.expires, state.product, receipt, receipt, checked),
        expired && row.expires < now - 72 * hour
          ? db.prepare('DELETE FROM il_receipt_checks WHERE receipt=? AND checked=?').bind(receipt, checked)
          : db.prepare('UPDATE il_receipt_checks SET checked=?,due=? WHERE receipt=? AND checked=?')
            .bind(now, expired ? now + 6 * hour : nextCheck(now, state.expires), receipt, checked),
      ]);
    } catch {
      // A store outage never extends or revokes previously confirmed access.
      await db.prepare('UPDATE il_receipt_checks SET due=? WHERE receipt=? AND checked=?')
        .bind(now + 15 * 60000, receipt, checked).run();
      console.warn('Subscription check postponed', row.store);
    }
  }
}
