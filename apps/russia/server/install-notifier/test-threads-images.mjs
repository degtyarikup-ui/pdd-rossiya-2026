import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import { handleThreadsAdmin } from './threads.js';
import { serveNotificationImage, IMAGE_MAX_BYTES } from './notifications.js';

const jpeg = await readFile(new URL('../../web_landing/ru/assets/screenshots/shot-signs.jpg', import.meta.url));

function setup(status = 'queued') {
  const fields = { id: 'post', text: 'Вам налево?', status, scheduledAt: '2026-12-01T15:30:00.000Z', containerId: 'old' };
  const records = new Map([['threads_queue', { value: JSON.stringify([fields]) }]]);
  const env = { INSTALLS: {
    get: async key => records.get(key)?.value,
    put: async (key, value, options) => records.set(key, { value, ...options }),
    delete: async key => records.delete(key),
    getWithMetadata: async key => records.get(key) || { value: null },
  } };
  async function post(path, body, type = 'image/jpeg') {
    const url = new URL('/api/admin/threads/' + path, 'https://example.test');
    const request = new Request(url, { method: 'POST', headers: { 'content-type': type }, body });
    return handleThreadsAdmin(request, env, {}, url, { jsonResponse: (data, status = 200) => Response.json(data, { status }) });
  }
  const item = () => JSON.parse(records.get('threads_queue').value)[0];
  return { env, records, fields, item, post };
}

test('JPEG survives scheduling and retry, can be replaced and detached', async () => {
  const { post, env, fields, records, item } = setup('failed');
  const upload = await post('image/post', jpeg);
  assert.equal(upload.status, 200);
  const { imageUrl } = await upload.json();
  assert.equal(item().imageUrl, imageUrl);
  assert.equal(item().scheduledAt, fields.scheduledAt);
  assert.equal(item().containerId, null);
  const id = imageUrl.split('/').pop();
  assert.equal(records.get('ntimg:' + id).expirationTtl, undefined);
  const served = await serveNotificationImage(env, id);
  assert.equal(served.headers.get('content-type'), 'image/jpeg');
  assert.deepEqual(Buffer.from(await served.arrayBuffer()), jpeg);
  const replacement = await (await post('image/post', jpeg)).json();
  assert.equal(replacement.imageUrl, item().imageUrl);
  await post('update', JSON.stringify({ id: 'post', imageUrl: '' }), 'application/json');
  assert.equal(item().imageUrl, '');
});

test('in-flight or published posts and invalid images are left intact', async () => {
  for (const status of ['processing', 'published']) {
    const { post, records } = setup(status);
    assert.equal((await post('image/post', jpeg)).status, 409);
    assert.equal(records.size, 1);
  }
  const { post, records } = setup();
  assert.equal((await post('image/missing', jpeg)).status, 404);
  assert.equal((await post('image/post', 'invalid')).status, 400);
  assert.equal((await post('image/post', jpeg, 'image/png')).status, 415);
  assert.equal((await post('image/post', new Uint8Array(IMAGE_MAX_BYTES + 1))).status, 413);
  assert.equal(records.size, 1);
});
