import { test } from 'node:test';
import assert from 'node:assert/strict';
import { IsraelStoreReviews, reviewHash, reviewCard } from '../store_reviews.js';
import { ReviewStores, StoreError } from '../review_stores.js';
class Storage {
  data = new Map();
  alarm = null;
  async get(k) {
    return structuredClone(this.data.get(k));
  }
  async put(k, v) {
    if (typeof k === 'object') {
      for (const [key, value] of Object.entries(k)) await this.put(key, value);
    } else this.data.set(k, structuredClone(v));
  }
  async delete(k) {
    this.data.delete(k);
  }
  async list({ prefix = '', limit = Infinity } = {}) {
    return new Map(
      [...this.data]
        .filter(([k]) => k.startsWith(prefix))
        .sort()
        .slice(0, limit)
        .map(([k, v]) => [k, structuredClone(v)]),
    );
  }
  async getAlarm() {
    return this.alarm;
  }
  async setAlarm(v) {
    this.alarm = v;
  }
}
async function fixture(store = 'google') {
  const storage = new Storage(),
    calls = [],
    writes = [],
    env = {
      COUNTRY: 'il',
      IL_REVIEWS_ENABLED: 'true',
      IL_TELEGRAM: JSON.stringify({
        chat: -100123,
        token: '123456:' + crypto.randomUUID(),
        secret: 'a'.repeat(64),
        owner: 77,
        topics: {
          reviews: 42,
          errors: 3,
          purchases: 4,
          expenses: 5,
          subscriptions: 6,
          content: 7,
          reports: 9,
          registrations: 10,
        },
      }),
    };
  const hub = new IsraelStoreReviews({ storage }, env);
  const r = {
    hash: await reviewHash(store + ':one'),
    store,
    id: 'one',
    author: 'Tester',
    text: 'Needs an improvement',
    rating: 3,
    date: '2026-11-17T10:00:00.000Z',
    response: '',
    responseStatus: '',
    cardMessage: 50,
  };
  await storage.put('r:' + r.hash, r);
  await storage.put('m:50', r.hash);
  hub.privateForum = async () => true;
  hub.tg = async (method, body) => {
    calls.push({ method, body });
    if (method === 'getWebhookInfo')
      return {
        url: 'https://pdd-israel-api.sergei-pdd.workers.dev/api/telegram',
        allowed_updates: ['message', 'callback_query'],
      };
    if (method === 'getChatMember') return { status: 'administrator' };
    return { message_id: 100 + calls.length };
  };
  hub.stores = {
    get: async () => structuredClone(r),
    publish: async (review, text) => {
      writes.push({ review, text });
      return 'PUBLISHED';
    },
  };
  const update = (text = 'Спасибо!') => ({
    update_id: 1,
    message: {
      message_id: 60,
      chat: { id: -100123, type: 'supergroup' },
      message_thread_id: 42,
      from: { id: 77 },
      text,
      reply_to_message: { message_id: 50 },
    },
  });
  const draft = async () => {
    await hub.update(update());
    return [...(await storage.list({ prefix: 'd:' })).values()][0];
  };
  const confirm = (d, action = 'p', user = 77) => ({
    id: 'query',
    data: `rv:${action}:${d.id}`,
    from: { id: user },
    message: { message_id: d.previewMessage, chat: { id: -100123, type: 'supergroup' }, message_thread_id: 42 },
  });
  return { hub, storage, calls, writes, r, update, draft, confirm };
}
test('reply prepares only draft; repeated Telegram delivery and concurrent clicks publish once after restart', async () => {
  const f = await fixture();
  const d = await f.draft();
  assert.equal(f.writes.length, 0);
  await f.hub.update(f.update());
  assert.equal((await f.storage.list({ prefix: 'd:' })).size, 1);
  assert.match(
    f.calls.find((x) => x.method === 'sendMessage').body.reply_markup.inline_keyboard[0][0].callback_data,
    /^rv:p:/,
  );
  const restarted = new IsraelStoreReviews({ storage: f.storage }, f.hub.env);
  restarted.tg = f.hub.tg;
  restarted.privateForum = f.hub.privateForum;
  restarted.stores = f.hub.stores;
  await Promise.all(
    [1, 2].map(() =>
      restarted.fetch(
        new Request('https://reviews/update', {
          method: 'POST',
          body: JSON.stringify({ callback_query: f.confirm(d) }),
        }),
      ),
    ),
  );
  assert.equal(f.writes.length, 1);
  assert.equal((await f.storage.get('d:' + d.id)).status, 'published');
});
test('cancel never publishes and only draft author can confirm', async () => {
  const f = await fixture();
  const d = await f.draft();
  await f.hub.update({ callback_query: f.confirm(d, 'p', 88) });
  assert.equal(f.writes.length, 0);
  await f.hub.update({ callback_query: f.confirm(d, 'x') });
  await f.hub.update({ callback_query: f.confirm(d) });
  assert.equal(f.writes.length, 0);
  assert.equal((await f.storage.get('d:' + d.id)).status, 'cancelled');
});
test('wrong chat/topic, bot and non-admin cannot create or confirm public replies', async () => {
  const f = await fixture();
  for (const change of [{ chat: { id: 9 } }, { message_thread_id: 1 }, { from: { id: 77, is_bot: true } }]) {
    const u = f.update();
    Object.assign(u.message, change);
    await f.hub.update(u);
  }
  assert.equal((await f.storage.list({ prefix: 'd:' })).size, 0);
  f.hub.tg = async () => ({ status: 'member' });
  await f.hub.update(f.update());
  assert.equal((await f.storage.list({ prefix: 'd:' })).size, 0);
});
test('expired and stale drafts cannot overwrite changed user review or another operator response', async () => {
  for (const change of ['expired', 'review', 'response']) {
    const f = await fixture(),
      d = await f.draft();
    if (change === 'expired') {
      d.createdAt -= 86400001;
      await f.storage.put('d:' + d.id, d);
    } else {
      f.hub.stores.get = async () => ({
        ...f.r,
        ...(change === 'review' ? { rating: 1 } : { response: 'Someone else replied' }),
      });
    }
    await f.hub.update({ callback_query: f.confirm(d) });
    assert.equal(f.writes.length, 0);
    assert.equal((await f.storage.get('d:' + d.id)).status, change === 'expired' ? 'expired' : 'stale');
  }
});
test('ambiguous timeout never retries public write; definitive rejection is shown as failed', async () => {
  for (const error of [new Error('timeout'), new StoreError(403)]) {
    const f = await fixture(),
      d = await f.draft();
    f.hub.stores.publish = async () => {
      f.writes.push(1);
      throw error;
    };
    await f.hub.update({ callback_query: f.confirm(d) });
    await f.hub.update({ callback_query: f.confirm(d) });
    assert.equal(f.writes.length, 1);
    assert.equal((await f.storage.get('d:' + d.id)).status, error.status ? 'failed' : 'unknown');
  }
});
test('limits enforced before confirmation and untrusted review text cannot corrupt cards', async () => {
  const f = await fixture();
  await f.hub.update(f.update('a'.repeat(351)));
  assert.equal((await f.storage.list({ prefix: 'd:' })).size, 0);
  const card = reviewCard({ ...f.r, author: '<script>', text: '<&'.repeat(5000), response: '<&'.repeat(5000) });
  assert.ok(card.length < 4096);
  assert.ok(!card.includes('<script>'));
  assert.ok(card.includes('&lt;script&gt;'));
});
test('failed Telegram delivery stays in durable outbox and succeeds after restart', async () => {
  const f = await fixture();
  await f.storage.put('out:' + f.r.hash, { hash: f.r.hash });
  f.hub.tg = async () => {
    throw new Error('network');
  };
  await f.hub.alarm();
  assert.equal((await f.storage.list({ prefix: 'out:' })).size, 1);
  const next = new IsraelStoreReviews({ storage: f.storage }, f.hub.env);
  next.privateForum = async () => true;
  next.tg = async () => ({ message_id: 999 });
  await next.alarm();
  assert.equal((await f.storage.list({ prefix: 'out:' })).size, 0);
  assert.equal(await f.storage.get('m:999'), f.r.hash);
});
test('one failed poll is visible in status and retries at the next cron; alerts survive successful polls and restarts', async (t) => {
  const now = Date.UTC(2026, 11, 2, 12);
  t.mock.timers.enable({ apis: ['Date'], now });
  const f = await fixture();
  let fail = true;
  f.hub.stores.list = async function* (store) {
    if (store === 'apple' && fail) throw new StoreError(503);
    yield { ...f.r, store };
  };
  const warnings = () => f.calls.filter((call) => call.method === 'sendMessage');
  await f.hub.poll();
  assert.equal((await f.storage.get('stores')).apple.failures, 1);
  assert.equal(warnings().length, 0);
  t.mock.timers.tick(5 * 60000);
  await f.hub.poll();
  assert.equal(warnings().length, 1);
  const alertAt = (await f.storage.get('stores')).apple.alertAt;
  t.mock.timers.tick(5 * 60000);
  fail = false;
  await f.hub.poll();
  assert.equal((await f.storage.get('stores')).apple.ok, true);
  assert.equal((await f.storage.get('stores')).apple.alertAt, alertAt);
  const restarted = new IsraelStoreReviews({ storage: f.storage }, f.hub.env);
  restarted.tg = f.hub.tg;
  restarted.privateForum = f.hub.privateForum;
  restarted.stores = f.hub.stores;
  fail = true;
  t.mock.timers.tick(10 * 60000);
  await restarted.poll();
  t.mock.timers.tick(5 * 60000);
  await restarted.poll();
  assert.equal(warnings().length, 1);
  t.mock.timers.tick(6 * 3600000);
  await restarted.poll();
  assert.equal(warnings().length, 2);
});

test('a temporary store 503 is retried on read only; public replies are sent at most once', async (t) => {
  const client = new ReviewStores({ COUNTRY: 'il' });
  client.auth = async () => 'fixture';
  const methods = [];
  t.mock.method(globalThis, 'fetch', async (_url, opts) => {
    methods.push(opts.method);
    return methods.length === 2 ? Response.json({ reviews: [] }) : new Response(null, { status: 503 });
  });
  assert.deepEqual(await client.call('google', '/reviews'), { reviews: [] });
  await assert.rejects(client.publish({ store: 'google', id: '1' }, 'Спасибо'), { status: 503 });
  assert.deepEqual(methods, ['GET', 'GET', 'POST']);
});

test('one Telegram webhook, existing forum and secret, no drop of pending updates', async () => {
  const f = await fixture(),
    { hub } = f;
  const original = hub.tg;
  const url = 'https://pdd-israel-api.sergei-pdd.workers.dev/api/telegram';
  hub.tg = async (m, b) => (m === 'getWebhookInfo' ? { url, allowed_updates: ['message'] } : original(m, b));
  await hub.setup();
  assert.deepEqual(f.calls, [
    {
      method: 'setWebhook',
      body: { url, secret_token: hub.c.secret, allowed_updates: ['message', 'callback_query'] },
    },
  ]);
  hub.tg = async () => ({ url: 'https://example.invalid' });
  await assert.rejects(hub.setup(), /invalid_review_forum/);
  hub.privateForum = async () => false;
  await hub.update(f.update());
  assert.equal((await f.storage.list({ prefix: 'd:' })).size, 0);
});
test('new and updated reviews get one card in the designated topic, outdated cards lose reply access', async () => {
  const f = await fixture();
  f.hub.stores.list = async function* (store) {
    if (store === 'apple') throw new StoreError(401);
    yield { ...f.r, text: 'Changed' };
  };
  await f.hub.poll();
  assert.equal((await f.storage.get('stores')).apple.ok, false);
  assert.equal((await f.storage.get('stores')).google.count, 1);
  await f.hub.alarm();
  const sent = f.calls.filter((x) => x.method === 'sendMessage');
  assert.equal(sent.length, 1);
  assert.equal(sent[0].body.message_thread_id, 42);
  assert.equal(sent[0].body.protect_content, true);
  assert.match(sent[0].body.text, /Обновлённый отзыв · Google Play · ПДД Израиль/);
  assert.equal(await f.storage.get('m:50'), undefined);
  await f.storage.delete('stores');
  await f.hub.poll();
  assert.equal((await f.storage.list({ prefix: 'out:' })).size, 0);
  await f.hub.update({ ...f.update(), message: { ...f.update().message, text: '/reviews' } });
  assert.match(f.calls.at(-1).body.text, /✅ Google Play/);
});
test('reconcile lost store response by reading, and refresh the Telegram card without a second POST', async () => {
  const f = await fixture('apple'),
    d = await f.draft();
  f.hub.stores.publish = async () => {
    f.writes.push(1);
    throw new StoreError(null, 'store_timeout');
  };
  await f.hub.update({ callback_query: f.confirm(d) });
  f.hub.stores.list = async function* () {};
  f.hub.stores.get = async () => ({ ...f.r, response: d.text, responseStatus: 'PUBLISHED' });
  await f.hub.poll();
  await f.hub.alarm();
  assert.equal((await f.storage.get('d:' + d.id)).status, 'published');
  assert.equal(f.writes.length, 1);
  assert.equal(f.calls.at(-1).body.message_id, 50);
  assert.match(f.calls.at(-1).body.text, /Наш ответ/);
});
test('store paths pinned to Israel, read existing response, preserve Hebrew and publish expected payloads', async (t) => {
  const client = new ReviewStores({ COUNTRY: 'il' }),
    calls = [];
  client.auth = async () => 'local';
  const apple = {
    id: 'one',
    attributes: { title: 'Title', body: 'Body' },
    relationships: { response: { data: { id: 'resp' } } },
  };
  const included = [{ id: 'resp', attributes: { responseBody: 'Existing', state: 'PUBLISHED' } }];
  const google = {
    reviewId: 'two',
    comments: [{ userComment: { originalText: 'תודה', text: 'Спасибо', starRating: 5 } }],
  };
  t.mock.method(globalThis, 'fetch', async (url, options) => {
    assert.equal(options.redirect, 'manual');
    calls.push([url, options.method, options.body && JSON.parse(options.body)]);
    if (options.method === 'POST') return Response.json({ data: { attributes: { state: 'PENDING_PUBLISH' } } });
    if (url.includes('/apps/')) return Response.json({ data: [apple], included });
    if (url.includes('customerReviews')) return Response.json({ data: apple, included });
    return Response.json(url.includes('?') ? { reviews: [google] } : google);
  });
  for (const store of ['apple', 'google']) {
    const list = await Array.fromAsync(client.list(store));
    const current = await client.get(list[0]);
    assert.deepEqual(current, list[0]);
    if (store === 'apple') assert.equal(current.response, 'Existing');
    else assert.equal(current.text, 'תודה');
    assert.equal(await client.publish(current, 'Ответ'), store === 'apple' ? 'PENDING_PUBLISH' : 'PUBLISHED');
  }
  assert.match(calls[0][0], /\/apps\/6849475542\/customerReviews/);
  assert.equal(calls[2][0], 'https://api.appstoreconnect.apple.com/v1/customerReviewResponses');
  assert.equal(calls[2][2].data.relationships.review.data.id, 'one');
  assert.equal(calls[2][2].data.attributes.responseBody, 'Ответ');
  assert.deepEqual(calls[5], [
    'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/online.pdddrive.israel/reviews/two:reply',
    'POST',
    { replyText: 'Ответ' },
  ]);
  await assert.rejects(new ReviewStores({ COUNTRY: 'ru' }).get({ store: 'google', id: 'two' }), {
    status: 403,
  });
});
test('old preview or forwarded admin message cannot publish, even in correct forum', async () => {
  const f = await fixture();
  for (const props of [
    { forward_origin: {} },
    { sender_chat: {} },
    { via_bot: {} },
    { is_automatic_forward: true },
  ]) {
    const u = f.update();
    Object.assign(u.message, props);
    await f.hub.update(u);
  }
  assert.equal((await f.storage.list({ prefix: 'd:' })).size, 0);
  const d = await f.draft();
  const cb = f.confirm(d);
  cb.message.message_id++;
  await f.hub.update({ callback_query: cb });
  assert.equal(f.writes.length, 0);
});

test('a queued edit disables the obsolete card and a removed message does not block the outbox', async () => {
  const f = await fixture();
  await f.storage.put('out:' + f.r.hash, { hash: f.r.hash, refresh: true });
  await f.hub.update(f.update());
  assert.equal((await f.storage.list({ prefix: 'd:' })).size, 0);
  f.hub.tg = async () => {
    throw Object.assign(new Error('removed'), { code: 400 });
  };
  await f.hub.alarm();
  assert.equal((await f.storage.list({ prefix: 'out:' })).size, 0);
});
test('a previous private forum cannot send old cards to the replacement forum', async () => {
  const f = await fixture();
  const hub = new IsraelStoreReviews(
    { storage: f.storage, id: { equals: () => false } },
    { ...f.hub.env, IL_REVIEWS: { idFromName: (n) => n } },
  );
  await f.storage.put('out:' + f.r.hash, { hash: f.r.hash });
  hub.tg = f.hub.tg;
  await hub.alarm();
  assert.equal(f.calls.length, 0);
});
