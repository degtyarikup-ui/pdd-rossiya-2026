import { beginSocialWrite, completeSocialWrite, socialGuard, YOUTUBE_UPLOAD_MAX_BYTES } from './social_guard.js';

export const YOUTUBE_UPLOAD_CHUNK_BYTES = 8 * 1024 * 1024; // 8 MiB (32 * 256 KiB)
export const YOUTUBE_UPLOAD_TIME_BUDGET_MS = 18000;

export function youtubeUploadPending() {
  return Object.assign(new Error('YouTube продолжает загрузку; сохранённая сессия будет проверена автоматически'), { code: 'ERR_YT_PROCESSING' });
}
export function youtubeUploadUnconfirmed() {
  return Object.assign(new Error('Результат прежней загрузки YouTube не подтверждён. Новая загрузка остановлена до проверки'), { code: 'ERR_YT_PUBLICATION_UNCONFIRMED' });
}
export function youtubePermalink(post, id) {
  return 'https://youtube.com/' + (post.youtubeFormat === 'video' ? 'watch?v=' : 'shorts/') + id;
}
const youtubeUploadChecksum = async bytes => [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))]
  .map(v => v.toString(16).padStart(2, '0')).join('');

async function resolveUploadSource(loadSource, existingSession) {
  const loaded = await loadSource(existingSession);
  if (loaded instanceof ArrayBuffer || ArrayBuffer.isView(loaded)) {
    const view = loaded instanceof ArrayBuffer ? new Uint8Array(loaded)
      : new Uint8Array(loaded.buffer, loaded.byteOffset, loaded.byteLength);
    const total = view.byteLength;
    const sha256 = await youtubeUploadChecksum(view);
    return {
      total,
      sha256,
      readChunk: async (start, end) => (
        start === 0 && end === total - 1
          ? (loaded instanceof ArrayBuffer ? loaded : view.slice().buffer)
          : view.slice(start, end + 1).buffer
      ),
    };
  }
  if (!loaded || typeof loaded.readChunk !== 'function' || !Number.isSafeInteger(loaded.total)) {
    throw youtubeUploadUnconfirmed();
  }
  return loaded;
}

// Persist the session BEFORE sending bytes. Large files upload in 8 MiB chunks
// (a multiple of YouTube's 256 KiB granularity) within bounded Worker memory
// and wall-clock time. Pauses and timeouts resume via the provider's status
// probe, never a second videos.insert. The upload URL stays in the DO.
export async function resumableYoutubeUpload(env, post, getToken, loadSource, initialize, options = {}) {
  const result = id => ({ videoId: id, permalink: youtubePermalink(post, id) });
  let write = await beginSocialWrite(env, post, 'youtube', false, true);
  if (write.result?.state === 'done') return result(write.result.id);
  let session = write.result?.session, offset = 0, source;
  if (write.result?.state === 'pending' && !session) throw youtubeUploadUnconfirmed();
  if (!session && post.youtubeNeedsReview) throw youtubeUploadUnconfirmed();
  const token = await getToken();
  const pendingOrUnconfirmed = () => (env.SOCIAL_PUBLISHER ? youtubeUploadPending() : youtubeUploadUnconfirmed());
  const request = async (url, reqOptions) => {
    try {
      return await fetch(url, { ...reqOptions, redirect: 'manual', signal: AbortSignal.timeout(20000),
        headers: { authorization: 'Bearer ' + token, ...reqOptions.headers } });
    } catch (_) { throw pendingOrUnconfirmed(); }
  };
  const completed = async response => {
    let data;
    try { data = await response.json(); } catch (_) { throw pendingOrUnconfirmed(); }
    if (!response.ok || !/^[A-Za-z0-9_-]{1,100}$/.test(data?.id || '')) {
      if (response.status === 429 || response.status >= 500) throw pendingOrUnconfirmed();
      throw youtubeUploadUnconfirmed();
    }
    await completeSocialWrite(env, post, write, data.id);
    return result(data.id);
  };

  if (session) {
    const response = await request(session.url, { method: 'PUT', body: '',
      headers: { 'content-range': 'bytes */' + session.total } });
    if (response.status !== 308) return completed(response);
    const range = response.headers.get('range');
    await response.body?.cancel();
    const match = range?.match(/^bytes=0-(\d+)$/);
    if (range && !match) throw youtubeUploadUnconfirmed();
    offset = match ? Number(match[1]) + 1 : 0;
    if (!Number.isSafeInteger(offset) || offset < 0 || offset >= session.total) throw pendingOrUnconfirmed();
    source = await resolveUploadSource(loadSource, session);
    if (source.total !== session.total) throw youtubeUploadUnconfirmed();
    if (session.md5) {
      if (source.md5 !== session.md5) throw youtubeUploadUnconfirmed();
    } else if (session.sha256) {
      if (source.sha256 !== session.sha256) throw youtubeUploadUnconfirmed();
    } else {
      throw youtubeUploadUnconfirmed();
    }
  } else {
    source = await resolveUploadSource(loadSource, null);
    if (source.total < 1000 || source.total > YOUTUBE_UPLOAD_MAX_BYTES) {
      throw new Error('Размер ролика вне допустимых пределов загрузки');
    }
    const url = await initialize(token, source.total);
    write = await beginSocialWrite(env, post, 'youtube');
    if (write.result?.state === 'done') return result(write.result.id);
    session = {
      url,
      total: source.total,
      ...(source.md5 ? { md5: source.md5 } : {}),
      ...(source.sha256 ? { sha256: source.sha256 } : {}),
    };
    await socialGuard(env, post.accountId, '/session', { key: write.key, owner: env.__SOCIAL_OWNER, session });
  }

  const rawChunkSize = Number(options.chunkSize) || YOUTUBE_UPLOAD_CHUNK_BYTES;
  const chunkSize = rawChunkSize >= 256 * 1024 ? Math.floor(rawChunkSize / (256 * 1024)) * (256 * 1024) : rawChunkSize;
  const timeBudgetMs = options.timeBudgetMs ?? YOUTUBE_UPLOAD_TIME_BUDGET_MS;
  const startedAt = Date.now();
  let chunksSent = 0;

  while (offset < session.total) {
    if (chunksSent > 0 && timeBudgetMs > 0 && Date.now() - startedAt >= timeBudgetMs) {
      throw pendingOrUnconfirmed();
    }
    const end = Math.min(offset + chunkSize, session.total) - 1;
    const isFinal = end === session.total - 1;
    const chunk = await source.readChunk(offset, end);
    if (!chunk || chunk.byteLength !== end - offset + 1) throw youtubeUploadUnconfirmed();
    const response = await request(session.url, { method: 'PUT',
      headers: { 'content-type': 'video/mp4', 'content-range': `bytes ${offset}-${end}/${session.total}` },
      body: chunk });
    chunksSent += 1;
    if (response.status === 308) {
      const range = response.headers.get('range');
      await response.body?.cancel();
      if (!range) throw pendingOrUnconfirmed();
      const match = range.match(/^bytes=0-(\d+)$/);
      if (!match) throw youtubeUploadUnconfirmed();
      const nextOffset = Number(match[1]) + 1;
      if (!Number.isSafeInteger(nextOffset) || nextOffset <= offset || nextOffset >= session.total) {
        throw pendingOrUnconfirmed();
      }
      offset = nextOffset;
      continue;
    }
    if (!isFinal) {
      await response.body?.cancel();
      if (response.status === 429 || response.status >= 500) throw pendingOrUnconfirmed();
      throw youtubeUploadUnconfirmed();
    }
    return completed(response);
  }
  throw pendingOrUnconfirmed();
}
