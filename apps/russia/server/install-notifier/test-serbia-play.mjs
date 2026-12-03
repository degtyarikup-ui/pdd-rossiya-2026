import test from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPair, exportPKCS8 } from 'jose';
import worker from './worker.js';

const endpoint = 'https://test.invalid/api/serbia/google-play/verify';
const base = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/rs.pdd.pdd_app/purchases';
const products = ['rs.pdd.pddapp.sub.week', 'rs.pdd.pddapp.sub.3months.v2', 'rs.pdd.pddapp.sub.3months.trial3d'];
const purchaseToken = 'fixture-token/with+url_chars';
const encoded = encodeURIComponent(purchaseToken);
const { privateKey } = await generateKeyPair('RS256', { extractable: true });
const credentials = JSON.stringify({ client_email: 'serbia@example.invalid', private_key: await exportPKCS8(privateKey) });
const verifiedAt = new Date(Date.now() + 86400000).toISOString();
const request = (productId = products[0], fields = {}) => new Request(endpoint, { method: 'POST',
  headers: { 'content-type': 'application/json' }, body: JSON.stringify({ purchaseToken, productId, ...fields }) });
function subscription(productId = products[0], patches = {}) {
  return { subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE', acknowledgementState: 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED',
    lineItems: [{ productId, expiryTime: verifiedAt }], ...patches };
}
function fixture(t, reply) {
  const calls = [];
  t.mock.method(globalThis, 'fetch', async (url, opts) => {
    if (url === 'https://oauth2.googleapis.com/token') return Response.json({ access_token: 'fixture' });
    calls.push({ url, opts });
    return reply(url, opts);
  });
  return { calls, env: { GOOGLE_PLAY_SERVICE_ACCOUNT: credentials } };
}

test('verifies each Serbia product, acknowledges purchases once, restores without an app account', async t => {
  let sku, acknowledged;
  const { calls, env } = fixture(t, (url, opts) => {
    assert.equal(opts.headers.Authorization, 'Bearer fixture');
    if (opts.method === 'POST') {
      assert.equal(url, base + '/subscriptions/' + sku + '/tokens/' + encoded + ':acknowledge');
      assert.deepEqual(JSON.parse(opts.body), {});
      acknowledged = true;
      return new Response(null, { status: 204 });
    }
    assert.equal(url, base + '/subscriptionsv2/tokens/' + encoded);
    return Response.json(subscription(sku, { acknowledgementState: acknowledged
      ? 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED' : 'ACKNOWLEDGEMENT_STATE_PENDING' }));
  });
  for (sku of products) {
    acknowledged = false;
    for (let i = 0; i < 2; i++) {
      const result = await worker.fetch(request(sku, { country: 'ru', userId: 'ignored', packageName: 'ru.pdd.pdd_app' }), env);
      assert.equal(result.status, 200);
      assert.equal(result.headers.get('cache-control'), 'no-store');
      assert.deepEqual(await result.json(), { productId: sku, active: true, expiresAt: verifiedAt });
    }
  }
  assert.equal(calls.filter(call => call.opts.method === 'POST').length, 3);
});

test('grace and cancellation keep access through the verified expiry only', async t => {
  let state, expiry;
  const { env } = fixture(t, () => Response.json(subscription(products[0], {
    subscriptionState: state, lineItems: [{ productId: products[0], expiryTime: expiry }],
  })));
  for (state of ['SUBSCRIPTION_STATE_IN_GRACE_PERIOD', 'SUBSCRIPTION_STATE_CANCELED']) {
    for (expiry of [verifiedAt, new Date(Date.now() - 60000).toISOString()]) {
      const response = await worker.fetch(request(), env);
      assert.equal(response.status, 200);
      assert.deepEqual(await response.json(), { active: expiry === verifiedAt, expiresAt: expiry, productId: products[0] });
    }
  }
});

test('pending, failed or suspended payments cannot activate Premium or trigger acknowledgement', async t => {
  let state;
  const { env, calls } = fixture(t, () => Response.json(subscription(products[0], {
    subscriptionState: state, lineItems: [{ productId: products[0] }], acknowledgementState: 'ACKNOWLEDGEMENT_STATE_PENDING',
  })));
  for (state of ['PENDING', 'PENDING_PURCHASE_CANCELED', 'EXPIRED', 'ON_HOLD', 'PAUSED'].map(s => 'SUBSCRIPTION_STATE_' + s)) {
    const response = await worker.fetch(request(), env);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { active: false, expiresAt: null, productId: products[0] });
  }
  assert.equal(calls.length, 5);
});

test('wrong SKU, foreign receipts, malformed bodies and excessive size fail closed', async t => {
  const { env, calls } = fixture(t, () => Response.json(subscription(products[1])));
  assert.equal((await worker.fetch(request('ru.pdd.pddapp.sub.week'), env)).status, 422);
  assert.equal((await worker.fetch(request(products[0], { purchaseToken: '..' }), env)).status, 400);
  assert.equal((await worker.fetch(new Request(endpoint), env)).status, 405);
  const large = request(products[0], { purchaseToken: 'x'.repeat(13000) });
  assert.equal((await worker.fetch(large, env)).status, 413);
  assert.equal(calls.length, 0);
  assert.equal((await worker.fetch(request(), env)).status, 422);
  assert.equal(calls.length, 1);
});

test('Google invalidates missing purchases while store and permission failures stay retryable', async t => {
  let status;
  const { env } = fixture(t, () => new Response(null, { status }));
  for (status of [400, 404, 410, 401, 403, 429, 500]) {
    const result = await worker.fetch(request(), env);
    assert.equal(result.status, [400, 404, 410].includes(status) ? 422 : 503);
    assert.doesNotMatch(await result.text(), /fixture/);
  }
  assert.equal((await worker.fetch(request(), {})).status, 503);
});

test('malformed Google data and failed acknowledgements are retryable and never extend access', async t => {
  let google;
  const { env } = fixture(t, (_, opts) => opts.method === 'POST'
    ? new Response(null, { status: 409 }) : Response.json(google));
  for (google of [null, subscription(products[0], { subscriptionState: 'UNKNOWN' }),
    subscription(products[0], { lineItems: [{ productId: products[0], expiryTime: '' }] }),
    subscription(products[0], { acknowledgementState: undefined }),
    subscription(products[0], { acknowledgementState: 'ACKNOWLEDGEMENT_STATE_PENDING' })]) {
    const result = await worker.fetch(request(), env);
    assert.equal(result.status, 503);
  }
  google = subscription();
  assert.equal((await (await worker.fetch(request(), env)).json()).active, true);
});

test('throttled requests do not reach Google', async t => {
  const { env, calls } = fixture(t, () => Response.json(subscription()));
  env.SECURITY = { idFromName: name => name, get: () => ({ fetch: async (_, opts) => {
    assert.equal(JSON.parse(opts.body).scope, 'serbia-play-verify');
    assert.doesNotMatch(opts.body, /fixture-token/);
    return new Response(null, { status: 429, headers: { 'Retry-After': '20' } });
  } }) };
  const response = await worker.fetch(request(), env);
  assert.equal(response.status, 429);
  assert.equal(response.headers.get('retry-after'), '20');
  assert.equal(calls.length, 0);
});
