// The bucket is private. No storage credentials, signed URLs or user supplied
// paths leave this module. Publish content-addressed objects before the index.
import { readSession } from './user_auth.js';
import { accountRead } from './account_state.js';
import { applyEntitlements } from './entitlements.js';
import { abuseBudget, boundedJson, HttpFailure } from './request_security.js';

const json = (body, status = 200) => Response.json(body, {
  status, headers: { 'Cache-Control': 'private, no-store' },
});
const cache = new WeakMap();
const hash = /^[a-f0-9]{64}$/;
async function catalog(bucket, category) {
  if (!cache.has(bucket)) cache.set(bucket, new Map());
  const byCategory = cache.get(bucket);
  const previous = byCategory.get(category);
  if (previous && previous.expires > Date.now()) return previous;
  const object = await bucket.get('ru/' + category + '/index.json');
  const map = new Map(), media = new Map();
  if (object) {
    if (object.size > 4000000) throw new Error('catalog size');
    const data = await object.json();
    if (data.schema !== 2 || data.country !== 'ru' || data.audioLocale !== 'ru' ||
        data.category !== category || !Array.isArray(data.lessons) || data.lessons.length > 1000) {
      throw new Error('catalog format');
    }
    for (const row of data.lessons) {
      const { questionId, contentRevision, sha256, format, bytes, startupBytes, captions } = row;
      if (map.has(questionId) || !hash.test(sha256) || !hash.test(contentRevision) ||
          format !== 'packed-v1' || !Number.isSafeInteger(bytes) || bytes > 12000000 ||
          !Number.isSafeInteger(startupBytes) || startupBytes < 1 || startupBytes > bytes ||
          !Array.isArray(captions)) throw new Error('invalid lesson');
      map.set(questionId, { questionId, contentRevision, sha256, format, bytes, startupBytes, captions });
      media.set(sha256, bytes);
    }
  }
  const result = { map, media, expires: Date.now() + 60000 };
  byCategory.set(category, result);
  return result;
}
async function access(request, env) {
  const session = await readSession(request, env);
  if (!session) throw new HttpFailure(401, 'authentication required');
  const id = session.user.id;
  const profile = await accountRead(env, id, 'user:' + id);
  if (!profile || !applyEntitlements(JSON.parse(profile)).isPremium) {
    throw new HttpFailure(403, 'premium_required');
  }
  return id;
}

export async function questionVideos(request, env) {
  const bucket = env.QUESTION_VIDEOS;
  const path = new URL(request.url).pathname;
  try {
    if (path === '/api/question-videos/session' && request.method === 'POST') {
      const { category, ids, preview } = await boundedJson(request, 8192);
      if (!['ab', 'cd'].includes(category) || !Array.isArray(ids) || ids.length < 1 || ids.length > 20 ||
          ids.some(id => typeof id !== 'string' || !/^[a-zA-Z0-9:_-]{1,100}$/.test(id))) {
        return json({ error: 'invalid questions' }, 400);
      }
      if (!bucket) return json({ lessons: [] });
      const identity = preview === true ? undefined : await access(request, env);
      await abuseBudget(request, env, 'question-video-index', {
        identity, limit: 120, windowMs: 60000, globalLimit: 40000,
      });
      const { map } = await catalog(bucket, category);
      const rows = [...new Set(ids)].map(id => map.get(id)).filter(Boolean);
      return json({ lessons: preview === true
        ? rows.map(({ questionId, contentRevision }) => ({ questionId, contentRevision }))
        : rows });
    }
    const match = /^\/api\/question-videos\/(ab|cd)\/([a-f0-9]{64})$/.exec(path);
    if (!bucket || !match || request.method !== 'GET') return json({ error: 'unavailable' }, 404);
    const identity = await access(request, env);
    await abuseBudget(request, env, 'question-video-stream', {
      identity, limit: 180, windowMs: 60000, globalLimit: 80000,
    });
    const [, category, digest] = match;
    const size = (await catalog(bucket, category)).media.get(digest);
    if (!size) return json({ error: 'unavailable' }, 404);
    const range = request.headers.get('Range');
    const parts = range && /^bytes=(\d+)-(\d*)$/.exec(range);
    const start = parts ? Number(parts[1]) : 0;
    const end = parts && parts[2] ? Math.min(size - 1, Number(parts[2])) : size - 1;
    if (range !== null && (!parts || start > end || start >= size)) {
      return new Response(null, { status: 416, headers: { 'Content-Range': 'bytes */' + size } });
    }
    const length = end - start + 1;
    const object = await bucket.get('ru/' + category + '/' + digest + '.mp4',
        range ? { range: { offset: start, length } } : {});
    if (!object || object.size !== size) return json({ error: 'unavailable' }, 404);
    return new Response(object.body, {
      status: range ? 206 : 200,
      headers: {
        'Content-Type': 'video/mp4', 'Content-Length': String(length),
        'Accept-Ranges': 'bytes', 'Cache-Control': 'private, no-store',
        'ETag': '"' + digest + '"', 'X-Content-Type-Options': 'nosniff',
        ...(range ? { 'Content-Range': 'bytes ' + start + '-' + end + '/' + size } : {}),
      },
    });
  } catch (error) {
    if (error instanceof HttpFailure) return error.response();
    return json({ error: 'video_service_unavailable' }, 503);
  }
}
