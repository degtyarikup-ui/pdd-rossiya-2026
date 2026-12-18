export class ApiError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
  }
}

export function requireThat(ok, status = 400, code = 'invalid_request') {
  if (!ok) throw new ApiError(status, code);
}
export const json = (data, status = 200) => Response.json(data, {
  status, headers: {
    'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff',
    'Content-Type': 'application/json; charset=utf-8',
    ...(status === 429 ? {'Retry-After':'60'} : {}),
  },
});
export const text = (s, n) => typeof s === 'string' ? s.trim().slice(0, n) : '';
export const isObject = obj => obj && typeof obj === 'object' && !Array.isArray(obj);
export const hex = bytes => Array.from(new Uint8Array(bytes), v => v.toString(16).padStart(2,'0')).join('');
export const digest = async s => hex(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s)));

export async function readBody(request, max) {
  requireThat(request.headers.get('content-type')?.split(';')[0].trim() === 'application/json', 415);
  requireThat(request.body);
  requireThat(Number(request.headers.get('content-length') || 0) <= max, 413);
  let size = 0;
  const stream = request.body.pipeThrough(new TransformStream({
    transform(chunk, controller) {
      size += chunk.length;
      requireThat(size <= max, 413);
      controller.enqueue(chunk);
    }
  }));
  let data;
  try { data = await new Response(stream).json(); }
  catch (e) { throw e instanceof ApiError ? e : new ApiError(400, 'invalid_json'); }
  requireThat(isObject(data));
  return data;
}
