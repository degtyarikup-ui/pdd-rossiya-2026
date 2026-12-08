import test from 'node:test';
import assert from 'node:assert/strict';
import { SocialPublisher, socialGuard, withSocialPublicationLease, YOUTUBE_UPLOAD_MAX_BYTES } from './social_guard.js';
import { resumableYoutubeUpload, YOUTUBE_UPLOAD_CHUNK_BYTES } from './youtube_upload.js';
import { publishPost } from './social.js';

function fixture(t, { changed=false, probe='partial' }={}) {
  const map=new Map();const storage={get:async k=>structuredClone(map.get(k)),put:async(k,v)=>map.set(k,structuredClone(v)),delete:async k=>map.delete(k)};
  let object=new SocialPublisher({storage}),initializations=0,downloads=0,uploads=0,probes=0;
  const sent=[];const env={SOCIAL_PUBLISHER_REQUIRED:'true',SOCIAL_PUBLISHER:{idFromName:s=>s,get:()=>({fetch:(u,o)=>object.fetch(new Request(u,o))})}};
  t.mock.method(globalThis,'fetch',async(u,options)=>{
    const range=options.headers['content-range'];
    if(range==='bytes */2000'){
      probes++;
      if(probe==='complete')return Response.json({id:'accepted123'});
      if(probe==='expired')return new Response('{}',{status:404});
      if(probe==='invalid')return new Response('',{status:308,headers:{range:'bytes=10-999'}});
      if(probe==='unavailable')return new Response('{}',{status:503});
      return new Response('',{status:308,headers:{range:'bytes=0-999'}});
    }
    uploads++;sent.push({range,length:options.body.byteLength});
    if(uploads===1)throw new TypeError('lost response');
    return Response.json({id:'accepted123'});
  });
  const run=()=>withSocialPublicationLease(env,'a',owned=>resumableYoutubeUpload(owned,{id:'p',accountId:'a',driveFileId:'drive'},async()=> 'fixture',async()=>{
    downloads++;return new Uint8Array(2000).fill(changed&&downloads>1?1:0).buffer;
  },async()=>{initializations++;return 'https://www.googleapis.com/upload/youtube/v3/videos?upload_id=fixture';}));
  return {run,restart:()=>object=new SocialPublisher({storage}),counts:()=>({initializations,downloads,uploads,probes}),sent};
}
test('interrupted YouTube resumes only missing bytes in the original session',async t=>{
  const f=fixture(t);await assert.rejects(f.run(),{code:'ERR_YT_PROCESSING'});f.restart();
  assert.equal((await f.run()).videoId,'accepted123');
  assert.deepEqual(f.counts(),{initializations:1,downloads:2,uploads:2,probes:1});
  assert.deepEqual(f.sent,[{range:'bytes 0-1999/2000',length:2000},{range:'bytes 1000-1999/2000',length:1000}]);
});
test('accepted YouTube upload with lost response is restored without downloading or sending bytes again',async t=>{
  const f=fixture(t,{probe:'complete'});await assert.rejects(f.run(),{code:'ERR_YT_PROCESSING'});f.restart();
  assert.equal((await f.run()).videoId,'accepted123');await f.run();
  assert.deepEqual(f.counts(),{initializations:1,downloads:1,uploads:1,probes:1});
});
for(const probe of ['expired','invalid','unavailable'])test('YouTube '+probe+' never starts a second session or guesses a byte offset',async t=>{
  const f=fixture(t,{probe});await assert.rejects(f.run());f.restart();await assert.rejects(f.run());
  assert.deepEqual(f.counts(),{initializations:1,downloads:1,uploads:1,probes:1});
});
test('changed source bytes cannot be mixed into an existing upload',async t=>{
  const f=fixture(t,{changed:true});await assert.rejects(f.run());f.restart();
  await assert.rejects(f.run(),{code:'ERR_YT_PUBLICATION_UNCONFIRMED'});assert.equal(f.counts().uploads,1);
});

function largeDriveFixture(t, {
  total = 104401420,
  md5 = '3c7c96ee8b78935b35bedeab120cb46c',
  media = { width: 1080, height: 1920, durationMillis: '58000' },
  youtubeFormat = 'shorts',
  failOnPut = 0,
  mutateMd5OnResume = false,
  mutateEtagOnChunk = 0,
  badContentRangeOnChunk = 0,
} = {}) {
  const map = new Map();
  const storage = {
    get: async k => structuredClone(map.get(k)),
    put: async (k, v) => map.set(k, structuredClone(v)),
    delete: async k => map.delete(k),
  };
  let guard = new SocialPublisher({ storage });
  const post = {
    id: 'p_large',
    accountId: 'a',
    driveFileId: 'drive-large',
    fileName: 'Билет 1 — вопрос 1. Вынужденная остановка.mp4',
    title: 'Игра для практики ПДД в описании профиля',
    youtubeFormat,
    targets: ['youtube'],
    status: 'failed',
    instagramStatus: 'published',
    youtubeStatus: 'failed',
  };
  const kv = new Map([
    ['social:posts', JSON.stringify([post])],
    ['social:accounts', JSON.stringify([{ id: 'a', name: 'ПДД Россия', targets: ['instagram', 'youtube'], youtubeTags: 'пдд, shorts' }])],
    ['social:settings', JSON.stringify({ googleClientId: 'fixture', googleClientSecret: 'fixture', googleRefreshToken: 'fixture-refresh' })],
    ['social:google_token:' + 'fixture-refresh'.slice(-12), JSON.stringify({ token: 'fixture-token', exp: Date.now() + 3600000 })],
  ]);
  const env = {
    SOCIAL_PUBLISHER_REQUIRED: 'true',
    SOCIAL_PUBLISHER: { idFromName: s => s, get: () => ({ fetch: (u, o) => guard.fetch(new Request(u, o)) }) },
    INSTALLS: { get: async k => kv.get(k) ?? null, put: async (k, v) => kv.set(k, v) },
  };
  const driveRanges = [];
  const ytChunks = [];
  let metaCalls = 0, initCalls = 0, putCalls = 0, probeCalls = 0, committedEnd = -1, initContentLength = null, initSnippet = null;
  t.mock.method(globalThis, 'fetch', async (input, options = {}) => {
    const url = new URL(input);
    if (url.pathname === '/drive/v3/files/drive-large' && url.searchParams.has('fields')) {
      metaCalls += 1;
      const currentMd5 = mutateMd5OnResume && metaCalls > 1 ? 'f'.repeat(32) : md5;
      return Response.json({ size: String(total), md5Checksum: currentMd5, videoMediaMetadata: media });
    }
    if (url.pathname === '/drive/v3/files/drive-large' && url.searchParams.get('alt') === 'media') {
      const rangeHeader = options.headers?.range || '';
      const m = rangeHeader.match(/^bytes=(\d+)-(\d+)$/);
      assert.ok(m, 'expected explicit Range header for large Drive file, got: ' + rangeHeader);
      const start = Number(m[1]), end = Number(m[2]);
      const len = end - start + 1;
      assert.ok(len <= YOUTUBE_UPLOAD_CHUNK_BYTES, 'chunk must stay within 8 MiB');
      driveRanges.push({ start, end, len });
      const etag = mutateEtagOnChunk && driveRanges.length === mutateEtagOnChunk ? '"rev-2"' : '"rev-1"';
      const contentRange = badContentRangeOnChunk && driveRanges.length === badContentRangeOnChunk
        ? `bytes ${start}-${end}/${total + 1}` : `bytes ${start}-${end}/${total}`;
      return new Response(new Uint8Array(len), {
        status: 206,
        headers: { 'content-type': 'video/mp4', 'content-range': contentRange, 'content-length': String(len), etag },
      });
    }
    if (url.pathname === '/upload/youtube/v3/videos' && options.method === 'POST') {
      initCalls += 1;
      initContentLength = Number(options.headers['x-upload-content-length']);
      initSnippet = JSON.parse(options.body).snippet;
      return new Response('', { headers: { location: 'https://www.googleapis.com/upload/youtube/v3/videos?upload_id=large-session' } });
    }
    if (url.href === 'https://www.googleapis.com/upload/youtube/v3/videos?upload_id=large-session') {
      const cr = options.headers['content-range'];
      if (cr === 'bytes */' + total) {
        probeCalls += 1;
        return new Response('', {
          status: 308,
          headers: committedEnd >= 0 ? { range: `bytes=0-${committedEnd}` } : {},
        });
      }
      putCalls += 1;
      const m = cr.match(/^bytes (\d+)-(\d+)\/(\d+)$/);
      assert.ok(m, 'valid Content-Range: ' + cr);
      const start = Number(m[1]), end = Number(m[2]), declaredTotal = Number(m[3]);
      assert.equal(declaredTotal, total);
      const bodyLen = options.body.byteLength;
      assert.equal(bodyLen, end - start + 1);
      if (end < total - 1) assert.equal(bodyLen % (256 * 1024), 0, 'non-final chunk must be multiple of 256 KiB');
      ytChunks.push({ start, end, len: bodyLen });
      if (failOnPut && putCalls === failOnPut) throw new TypeError('simulated mid-upload network drop');
      committedEnd = end;
      if (end === total - 1) return Response.json({ id: 'largeShort123' });
      return new Response('', { status: 308, headers: { range: `bytes=0-${committedEnd}` } });
    }
    throw new Error('Unexpected fetch: ' + url.href);
  });
  return {
    env,
    restart: () => { guard = new SocialPublisher({ storage }); },
    current: () => JSON.parse(kv.get('social:posts'))[0],
    stats: () => ({ metaCalls, initCalls, putCalls, probeCalls, driveRanges, ytChunks, initContentLength, initSnippet }),
  };
}

test('large >90 MiB YouTube Short uploads in 8 MiB resumable chunks without buffering the full file', async t => {
  const f = largeDriveFixture(t);
  const res = await publishPost(f.env, 'p_large', 'https://fixture.invalid', null, ['youtube'], { youtubeTimeBudgetMs: 60000 });
  assert.equal(res.status, 'ok');
  const post = f.current();
  assert.equal(post.status, 'published');
  assert.equal(post.youtubeStatus, 'published');
  assert.equal(post.youtubeVideoId, 'largeShort123');
  assert.equal(post.youtubePermalink, 'https://youtube.com/shorts/largeShort123');
  assert.equal(post.error, null);
  const s = f.stats();
  assert.equal(s.initCalls, 1);
  assert.equal(s.initContentLength, 104401420);
  assert.match(s.initSnippet.title, /#shorts$/);
  assert.equal(s.ytChunks.length, 13);
  assert.equal(s.driveRanges.length, 13);
  assert.equal(s.ytChunks.reduce((sum, c) => sum + c.len, 0), 104401420);
  assert.equal(s.ytChunks[0].start, 0);
  assert.equal(s.ytChunks.at(-1).end, 104401419);
});

test('interrupted large chunked upload resumes from YouTube confirmed byte offset across restart without re-downloading prior chunks', async t => {
  const f = largeDriveFixture(t, { total: 20 * 1024 * 1024 + 500, failOnPut: 2 });
  const first = await publishPost(f.env, 'p_large', 'https://fixture.invalid', null, ['youtube']);
  assert.equal(first.status, 'processing');
  assert.equal(f.current().status, 'processing');
  assert.equal(f.current().youtubeStatus, 'processing');
  assert.equal(f.current().youtubeNeedsReview, false);
  f.restart();
  const second = await publishPost(f.env, 'p_large', 'https://fixture.invalid', null, ['youtube']);
  assert.equal(second.status, 'ok');
  assert.equal(f.current().youtubeVideoId, 'largeShort123');
  const s = f.stats();
  assert.equal(s.initCalls, 1, 'never opens a second YouTube session');
  assert.equal(s.probeCalls, 1);
  // First run: chunk 0 (committed) + chunk 1 (dropped). Second run: chunk 1 + chunk 2 (final).
  assert.deepEqual(s.ytChunks.map(c => c.start), [0, 8 * 1024 * 1024, 8 * 1024 * 1024, 16 * 1024 * 1024]);
  assert.deepEqual(s.driveRanges.map(c => c.start), [0, 8 * 1024 * 1024, 8 * 1024 * 1024, 16 * 1024 * 1024]);
});

test('chunked upload pauses cleanly when invocation time budget expires and finishes on the next run', async t => {
  const f = largeDriveFixture(t, { total: 20 * 1024 * 1024 + 500 });
  const origNow = Date.now;
  let fakeNow = 1_700_000_000_000;
  t.mock.method(Date, 'now', () => { fakeNow += 15000; return fakeNow; });
  const first = await publishPost(f.env, 'p_large', 'https://fixture.invalid', null, ['youtube'], { youtubeTimeBudgetMs: 10000 });
  assert.equal(first.status, 'processing');
  assert.equal(f.stats().ytChunks.length, 1, 'stops after sending first chunk when time budget exceeded');
  Date.now = origNow;
  f.restart();
  const second = await publishPost(f.env, 'p_large', 'https://fixture.invalid', null, ['youtube'], { youtubeTimeBudgetMs: 60000 });
  assert.equal(second.status, 'ok');
  assert.equal(f.stats().initCalls, 1);
  assert.equal(f.stats().probeCalls, 1);
  assert.equal(f.stats().ytChunks.length, 3);
});

test('changed Drive md5Checksum on resume or changed ETag/Content-Range mid-upload stops upload for review', async t => {
  const mutated = largeDriveFixture(t, { total: 20 * 1024 * 1024, failOnPut: 2, mutateMd5OnResume: true });
  assert.equal((await publishPost(mutated.env, 'p_large', 'https://fixture.invalid', null, ['youtube'])).status, 'processing');
  mutated.restart();
  const failed = await publishPost(mutated.env, 'p_large', 'https://fixture.invalid', null, ['youtube']);
  assert.equal(failed.status, 'error');
  assert.equal(mutated.current().youtubeNeedsReview, true);
  assert.equal(mutated.stats().ytChunks.length, 2, 'must not send more bytes after md5 changed');
  t.mock.restoreAll();

  const etagChanged = largeDriveFixture(t, { total: 20 * 1024 * 1024, mutateEtagOnChunk: 2 });
  assert.equal((await publishPost(etagChanged.env, 'p_large', 'https://fixture.invalid', null, ['youtube'])).status, 'error');
  assert.equal(etagChanged.current().youtubeNeedsReview, true);
  assert.equal(etagChanged.stats().ytChunks.length, 1);
  t.mock.restoreAll();

  const rangeBad = largeDriveFixture(t, { total: 20 * 1024 * 1024, badContentRangeOnChunk: 1 });
  assert.equal((await publishPost(rangeBad.env, 'p_large', 'https://fixture.invalid', null, ['youtube'])).status, 'error');
  assert.equal(rangeBad.current().youtubeNeedsReview, true);
  assert.equal(rangeBad.stats().ytChunks.length, 0);
});

test('large file format mismatch and >2 GiB limit fail before downloading any video bytes', async t => {
  const badFormat = largeDriveFixture(t, { media: { width: 1920, height: 1080, durationMillis: '60000' }, youtubeFormat: 'shorts' });
  const r1 = await publishPost(badFormat.env, 'p_large', 'https://fixture.invalid', null, ['youtube']);
  assert.equal(r1.status, 'error');
  assert.match(r1.message, /Для Shorts нужно вертикальное/);
  assert.equal(badFormat.stats().driveRanges.length, 0);
  assert.equal(badFormat.stats().initCalls, 0);
  t.mock.restoreAll();

  const tooBig = largeDriveFixture(t, { total: YOUTUBE_UPLOAD_MAX_BYTES + 1 });
  const r2 = await publishPost(tooBig.env, 'p_large', 'https://fixture.invalid', null, ['youtube']);
  assert.equal(r2.status, 'error');
  assert.match(r2.message, /Файл больше 2 ГБ/);
  assert.equal(tooBig.stats().driveRanges.length, 0);
  assert.equal(tooBig.stats().initCalls, 0);
});

test('SocialPublisher validates md5 sessions up to 2 GiB and rejects oversized or malformed hashes', async () => {
  const map = new Map();
  const storage = { get: async k => structuredClone(map.get(k)), put: async (k, v) => map.set(k, structuredClone(v)), delete: async k => map.delete(k) };
  const guard = new SocialPublisher({ storage });
  const env = { SOCIAL_PUBLISHER_REQUIRED: 'true', SOCIAL_PUBLISHER: { idFromName: s => s, get: () => ({ fetch: (u, o) => guard.fetch(new Request(u, o)) }) } };
  await withSocialPublicationLease(env, 'a', async owned => {
    const key = 'youtube:large:initial';
    await socialGuard(owned, 'a', '/begin', { key, owner: owned.__SOCIAL_OWNER });
    const url = 'https://www.googleapis.com/upload/youtube/v3/videos?upload_id=ok';
    await assert.rejects(socialGuard(owned, 'a', '/session', { key, owner: owned.__SOCIAL_OWNER, session: { url, total: YOUTUBE_UPLOAD_MAX_BYTES + 1, md5: 'a'.repeat(32) } }));
    await assert.rejects(socialGuard(owned, 'a', '/session', { key, owner: owned.__SOCIAL_OWNER, session: { url, total: 104401420, md5: 'not-md5' } }));
    await assert.rejects(socialGuard(owned, 'a', '/session', { key, owner: owned.__SOCIAL_OWNER, session: { url, total: 104401420 } }));
    assert.deepEqual(await socialGuard(owned, 'a', '/session', { key, owner: owned.__SOCIAL_OWNER, session: { url, total: 104401420, md5: '3c7c96ee8b78935b35bedeab120cb46c' } }), { ok: true });
  });
});
