import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { fixture, identity, request, session } from './fixture-account.mjs';
import { accountWrite } from './account_state.js';

const digest = 'a'.repeat(64);
const id = '123:v:ticket_9_15';
const listing = '/api/question-videos/session';
const video = '/api/question-videos/ab/' + digest;
const query = { category: 'ab', ids: [id, '123', id] };
function setup() {
  const { env } = fixture();
  const gets = [];
  const entry = { questionId: id, contentRevision: 'c'.repeat(64), format: 'packed-v1',
    bytes: 6000, startupBytes: 1024, sha256: digest, captions: [] };
  env.QUESTION_VIDEOS = { get: async (key, options) => {
    gets.push(key);
    if (key === 'ru/ab/index.json') return { size: 1024, json: async () => ({
      schema: 2, country: 'ru', category: 'ab', audioLocale: 'ru', lessons: [entry],
    }) };
    if (key !== 'ru/ab/' + digest + '.mp4') return null;
    return { size: entry.bytes, body: new Uint8Array(options.range?.length || entry.bytes).fill(9) };
  }};
  const send = (...args) => worker.fetch(request(...args),env);
  return { env, send, gets, entry };
}
test('Public preview exposes only published IDs and revisions, never a different variant or captions', async () => {
  const { send, gets, entry } = setup();
  assert.deepEqual(await (await send(listing, {...query, preview:true})).json(),
    {lessons:[{questionId:id, contentRevision:entry.contentRevision}]});
  assert.equal((await send(listing, {...query,ids:Array(21).fill(id)})).status,400);
  assert.equal((await send(listing, {...query,category:'../'})).status,400);
  assert.equal((await send(listing, {...query,isPremium:true})).status,401);
  assert.equal((await send(video)).status,401);
  assert.deepEqual(gets,['ru/ab/index.json']);
});
test('Private clips use verified access, byte ranges, catalog and revocation', async () => {
  const { env, send, gets, entry } = setup();
  const token = await session(env);
  const grant = async enabled => accountWrite(env,'google_123','user:google_123',
    JSON.stringify({...identity(),entitlements:enabled?{admin_grant:{expiresAt:null}}:{}}));
  await grant(false);
  assert.equal((await send(listing,query,token)).status,403);
  assert.equal((await send(video,undefined,token)).status,403);
  assert.deepEqual(gets,[]);
  await grant(true);
  assert.deepEqual(await (await send(listing,query,token)).json(),{lessons:[entry]});
  const get = range => send(video,undefined,token, range?{range}:{});
  const full = await get();
  assert.equal(full.status,200);
  assert.equal((await full.arrayBuffer()).byteLength,6000);
  const partial = await get('bytes=512-');
  assert.equal(partial.status,206);
  assert.equal(partial.headers.get('content-range'),'bytes 512-5999/6000');
  assert.equal((await partial.arrayBuffer()).byteLength,5488);
  assert.equal((await get('bytes=6000-')).status,416);
  assert.equal((await get('bytes=50-10')).status,416);
  assert.equal((await send(video.replace(digest,'f'.repeat(64)),undefined,token)).status,404);
  await grant(false);
  assert.equal((await get()).status,403);
});
