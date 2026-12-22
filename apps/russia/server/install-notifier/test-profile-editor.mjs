import { crc32, deflateSync } from 'node:zlib';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { setEntitlement } from './entitlements.js';
import worker from './worker.js';
import { accountRead } from './account_state.js';
import { fixture, identity, request, session } from './fixture-account.mjs';
import { gameProfile } from './game_profile.js';

const id = 'google_123';
// Generate an anonymous square RGBA fixture with real PNG checksums.
function chunk(type, bytes) {
  const data = Buffer.alloc(12 + bytes.length);
  data.writeUInt32BE(bytes.length);
  data.write(type, 4);
  bytes.copy(data, 8);
  data.writeUInt32BE(crc32(data.subarray(4, -4)), data.length - 4);
  return data;
}
const photo = Buffer.concat([
  Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
  chunk('IHDR', Buffer.from([0, 0, 0, 160, 0, 0, 0, 160, 8, 6, 0, 0, 0])),
  chunk('IDAT', deflateSync(Buffer.alloc(160 * (1 + 160 * 4)))),
  chunk('IEND', Buffer.alloc(0)),
]).toString('base64');
const post = (env, token, patch) => worker.fetch(request('/api/user/profile', { id, ...patch }, token), env);
const sync = (env, token, changes) => worker.fetch(request('/api/user/sync', { id, knownAvatarId: null, ...changes }, token), env).then(r => r.json());

test('a custom profile survives login, restart and stale clients without replacing provider data', async () => {
  const { env, objects, restart } = fixture();
  const token = await session(env);
  const user = { ...identity(), avatarUrl: 'https://example.org/provider.png' };
  setEntitlement(user, 'admin_grant', '2099-01-01T00:00:00Z');
  await env.INSTALLS.put('user:' + id, JSON.stringify(user));
  const result = await (await post(env, token, { nickname: '  Жүргізуші 🚗 ', avatar: 'photo', photo, email: 'bad', entitlements: {} })).json();
  assert.equal(result.profile.nickname, 'Жүргізуші 🚗');
  assert.equal(result.profile.photo, photo);
  const { avatarId } = result.profile;
  restart(id);
  const next = await sync(env, await session(env), { useDefaultAvatar: true, nickname: 'wrong', avatarId: 'wrong' });
  assert.deepEqual(next.profile, result.profile);
  assert.equal(next.user.name, user.name);
  assert.equal(next.user.email, user.email);
  assert.equal(next.isPremium, true);
  const publicRow = gameProfile(next.user);
  assert.equal(publicRow.name, result.profile.nickname);
  assert.equal(publicRow.avatarUrl.includes(id), false);
  assert.equal((await sync(env, token, { knownAvatarId: avatarId })).profile.photo, undefined);
  await objects.get(id).alarm();
  const getPhoto = () => worker.fetch(new Request(publicRow.avatarUrl), env);
  const image = await getPhoto();
  assert.equal(image.headers.get('content-type'), 'image/png');
  assert.equal(Buffer.from(await image.arrayBuffer()).toString('base64'), photo);
  const rename = await (await post(env, token, { nickname: 'Маша' })).json();
  assert.equal(rename.profile.avatarId, avatarId);
  await post(env, token, { avatar: 'cone' });
  const cone = await sync(env, token);
  assert.equal(cone.profile.nickname, 'Маша');
  assert.equal(gameProfile(cone.user).avatarUrl, null);
  await objects.get(id).alarm();
  assert.equal((await getPhoto()).status, 404);
  await post(env, token, { nickname: null, avatar: 'provider' });
  const restored = await sync(env, token);
  assert.equal(restored.profile.nickname, null);
  assert.equal(gameProfile(restored.user).avatarUrl, user.avatarUrl);
});

test('invalid, oversized, unauthenticated and cross-account submissions do not edit a profile', async () => {
  const { env } = fixture();
  const token = await session(env);
  assert.equal((await post(env, null, { nickname: 'Anon' })).status, 401);
  assert.equal((await post(env, token, { id: 'other', nickname: 'Wrong' })).status, 403);
  for (const patch of [{}, { nickname: ' ' }, { nickname: '\u200b' }, { nickname: 'x\ny' }, { nickname: '😀'.repeat(31) },
    { nickname: 'x', avatar: 'photo', photo: 'https://example.org' }, { avatar: 'invalid' }]) {
    assert.equal((await post(env, token, patch)).status, 400);
  }
  assert.equal((await post(env, token, { avatar: 'photo', photo: 'a'.repeat(170000) })).status, 413);
  assert.equal(await accountRead(env, id, 'user:' + id), null);
});

test('account deletion removes the uploaded avatar and invalidates the session', async () => {
  const { env, objects } = fixture();
  const token = await session(env);
  const { profile } = await (await post(env, token, { avatar: 'photo', photo })).json();
  const key = 'avatar:' + profile.avatarId;
  await objects.get(id).alarm();
  assert.equal(await env.INSTALLS.get(key), photo);
  assert.equal((await worker.fetch(request('/api/user/delete', { userId: id }, token), env)).status, 200);
  assert.equal((await post(env, token, { nickname: 'Old' })).status, 401);
  await objects.get(id).alarm();
  assert.equal(await env.INSTALLS.get(key), null);
});
