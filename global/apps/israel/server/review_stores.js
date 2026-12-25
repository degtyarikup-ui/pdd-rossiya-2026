import { SignJWT, importPKCS8 } from 'jose';
import { googleToken } from './services.js';

export const STORE_NAMES = { apple: 'App Store', google: 'Google Play' };
export const REPLY_LIMITS = { apple: 3000, google: 350 };
const apple = 'https://api.appstoreconnect.apple.com';
const google =
  'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/online.pdddrive.israel';
const reviews = '/v1/apps/6849475542/customerReviews';

export class StoreError extends Error {
  constructor(status, code = 'store_request_failed') {
    super(code);
    this.status = status;
  }
}

async function jsonFetch(url, options) {
  let response;
  try {
    response = await fetch(url, { ...options, redirect: 'manual', signal: AbortSignal.timeout(15000) });
    if (response.ok) return await response.json();
  } catch (cause) {
    throw new StoreError(
      null,
      cause?.name === 'TimeoutError'
        ? 'store_timeout'
        : cause instanceof SyntaxError
          ? 'invalid_store_response'
          : 'store_connection',
    );
  }
  const error = new StoreError(response.status);
  error.retryAfter = response.headers.get('retry-after');
  await response.body?.cancel().catch(() => {});
  throw error;
}

export class ReviewStores {
  constructor(env) {
    this.env = env;
    this.tokens = {};
  }
  async auth(store) {
    if (this.tokens[store]?.expires > Date.now()) return this.tokens[store].value;
    let value;
    if (store === 'apple' && this.env.IL_REVIEW_APPLE) {
      const c = JSON.parse(this.env.IL_REVIEW_APPLE);
      value = await new SignJWT({})
        .setProtectedHeader({ alg: 'ES256', kid: c.keyId, typ: 'JWT' })
        .setIssuer(c.issuerId)
        .setAudience('appstoreconnect-v1')
        .setIssuedAt()
        .setExpirationTime('10m')
        .sign(await importPKCS8(c.privateKey, 'ES256'));
    } else if (store === 'google' && this.env.IL_PLAY) {
      value = await googleToken(this.env.IL_PLAY, 'androidpublisher');
    }
    if (!value) throw new StoreError(503, 'store_not_configured');
    this.tokens[store] = { value, expires: Date.now() + 8 * 60000 };
    return value;
  }
  async call(store, path, method = 'GET', body) {
    if (this.env.COUNTRY !== 'il' || !Object.hasOwn(STORE_NAMES, store)) throw new StoreError(403);
    const base = store === 'apple' ? apple : google;
    for (let attempt = 0; ; attempt++) {
      const token = await this.auth(store);
      try {
        return await jsonFetch(base + path, {
          method,
          headers: {
            Authorization: 'Bearer ' + token,
            'content-type': 'application/json',
          },
          ...(body ? { body: JSON.stringify(body) } : {}),
        });
      } catch (error) {
        if (error.status === 401) delete this.tokens[store];
        // A timed-out reply is reconciled by reading the store, never by repeating the POST.
        if (method !== 'GET' || attempt > 0 || error.retryAfter) throw error;
        if (error.status === 401) continue;
        if (error.message !== 'store_connection' && ![500, 502, 503, 504].includes(error.status)) throw error;
        await new Promise((resolve) => setTimeout(resolve, 500));
      }
    }
  }
  normalize(store, data, included = []) {
    if (store === 'apple') {
      const a = data.attributes;
      const id = data.relationships?.response?.data?.id;
      const response = included.find((x) => x.id === id)?.attributes;
      if (!data.id || !a || (id && !response)) throw new StoreError(502, 'invalid_store_response');
      return {
        store,
        id: data.id,
        author: a.reviewerNickname,
        rating: a.rating,
        text: [a.title, a.body].filter(Boolean).join('\n'),
        date: a.createdDate,
        response: response?.responseBody || '',
        responseStatus: response?.state || '',
      };
    }
    const user = data.comments?.find((c) => c.userComment)?.userComment;
    const response = data.comments?.find((c) => c.developerComment)?.developerComment;
    if (!user || !data.reviewId) throw new StoreError(502, 'invalid_store_response');
    return {
      store,
      id: data.reviewId,
      author: data.authorName,
      rating: user.starRating,
      text: user.originalText || user.text || '',
      date: new Date(Number(user.lastModified?.seconds || 0) * 1000).toISOString(),
      version: user.appVersionName || '',
      response: response?.text || '',
      responseStatus: response ? 'PUBLISHED' : '',
    };
  }
  async *list(store) {
    let next =
      store === 'apple' ? reviews + '?limit=200&sort=-createdDate&include=response' : '/reviews?maxResults=100';
    for (let page = 0; page < 50; page++) {
      const result = await this.call(store, next);
      const rows = store === 'apple' ? result.data : (result.reviews ?? []);
      if (!Array.isArray(rows)) throw new StoreError(502, 'invalid_store_response');
      for (const row of rows) yield this.normalize(store, row, result.included);
      if (store === 'apple') {
        if (!result.links?.next) return;
        const url = new URL(result.links.next);
        if (url.origin !== apple || url.pathname !== reviews) throw new StoreError(502, 'invalid_pagination');
        next = reviews + url.search;
      } else {
        const token = result.tokenPagination?.nextPageToken;
        if (!token) return;
        next = '/reviews?maxResults=100&token=' + encodeURIComponent(token);
      }
    }
    throw new StoreError(502, 'review_page_limit');
  }
  async get({ store, id }) {
    const row =
      store === 'apple'
        ? await this.call(store, '/v1/customerReviews/' + encodeURIComponent(id) + '?include=response')
        : await this.call(store, '/reviews/' + encodeURIComponent(id));
    const review = this.normalize(store, store === 'apple' ? row.data : row, row.included);
    if (review.id !== id) throw new StoreError(502, 'invalid_store_response');
    return review;
  }
  async publish({ store, id }, text) {
    if (store === 'apple') {
      const r = await this.call(store, '/v1/customerReviewResponses', 'POST', {
        data: {
          type: 'customerReviewResponses',
          attributes: { responseBody: text },
          relationships: { review: { data: { type: 'customerReviews', id } } },
        },
      });
      return r.data?.attributes?.state || 'PENDING_PUBLISH';
    }
    await this.call(store, '/reviews/' + encodeURIComponent(id) + ':reply', 'POST', { replyText: text });
    return 'PUBLISHED';
  }
}
