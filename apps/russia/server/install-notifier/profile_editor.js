import { abuseBudget, boundedJson, HttpFailure } from './request_security.js';
import { putUserRecord } from './user_store.js';

const invalid = () => { throw new HttpFailure(400, 'invalid profile'); };

// The client redraws a single square frame. Keep only the required PNG chunks,
// never camera metadata, animations, trailing bytes or caller-supplied URLs.
function avatarPng(encoded) {
  if (typeof encoded !== 'string' || encoded.length > 160 * 1024) invalid();
  let png;
  try { png = atob(encoded); } catch { invalid(); }
  if (!png.startsWith('\x89PNG\r\n\x1a\n')) invalid();
  const bytes = Uint8Array.from(png, c => c.charCodeAt(0));
  const view = new DataView(bytes.buffer);
  let clean = png.slice(0, 8), data = false;
  for (let pos = 8; pos + 12 <= bytes.length;) {
    const size = view.getUint32(pos), end = pos + size + 12;
    const type = png.slice(pos + 4, pos + 8);
    if (end > bytes.length) invalid();
    if (pos === 8) {
      if (type !== 'IHDR' || size !== 13 || view.getUint32(16) !== 160 || view.getUint32(20) !== 160
          || bytes[24] !== 8 || ![2, 6].includes(bytes[25]) || bytes[26] || bytes[27] || bytes[28]) invalid();
    } else if (type === 'IDAT') {
      data ||= size > 0;
    } else if (type === 'IEND') {
      if (!data || size || end !== bytes.length) invalid();
      return btoa(clean + png.slice(pos));
    } else if (/^[a-z]/.test(type)) {
      pos = end;
      continue;
    } else invalid();
    clean += png.slice(pos, end);
    pos = end;
  }
  invalid();
}

export async function profileSettings(env, user, knownAvatarId) {
  if (!user?.profileRevision) return null;
  const avatarId = user.avatarId || null;
  return {
    id: user.id, revision: user.profileRevision, nickname: user.nickname || null,
    useDefaultAvatar: user.useDefaultAvatar === true, avatarId,
    ...(avatarId && avatarId !== knownAvatarId ? { photo: await env.INSTALLS.get('avatar:' + avatarId) } : {}),
  };
}

export async function editProfile(request, env, identity) {
  const body = await boundedJson(request, 164 * 1024);
  if (body.id !== identity.id || (body.userId != null && body.userId !== identity.id)) {
    throw new HttpFailure(403, 'wrong account');
  }
  await abuseBudget(request, env, 'profile-edit', { identity: identity.id, limit: 15, globalLimit: 5000 });
  const { nickname, avatar } = body;
  if (nickname === undefined && avatar === undefined) invalid();
  if (nickname !== undefined && nickname !== null && (typeof nickname !== 'string'
      || !nickname.trim() || [...nickname.trim()].length > 30
      || /[\p{Cc}\p{Cs}\p{Zl}\p{Zp}\u202a-\u202e\u2066-\u2069<>]/u.test(nickname)
      || !/[^\s\p{Cf}\p{M}]/u.test(nickname))) invalid();
  if (avatar !== undefined && !['photo', 'cone', 'provider'].includes(avatar)) invalid();
  const photo = avatar === 'photo' ? avatarPng(body.photo) : null;
  const raw = await env.INSTALLS.get('user:' + identity.id);
  const user = raw ? JSON.parse(raw) : { ...identity };
  if (nickname !== undefined) user.nickname = nickname?.trim() || null;
  if (avatar !== undefined) {
    if (user.avatarId) await env.INSTALLS.delete('avatar:' + user.avatarId);
    user.useDefaultAvatar = avatar === 'cone';
    user.avatarId = photo ? crypto.randomUUID() : null;
    if (photo) await env.INSTALLS.put('avatar:' + user.avatarId, photo);
  }
  user.profileRevision = (user.profileRevision || 0) + 1;
  await putUserRecord(env, user);
  return user;
}

export async function serveAvatar(env, path) {
  const id = /^\/api\/avatars\/([a-f0-9-]{36})\.png$/.exec(path)?.[1];
  const photo = id && await env.INSTALLS.get('avatar:' + id);
  if (!photo) return new Response(null, { status: 404, headers: { 'Cache-Control': 'no-store' } });
  return new Response(Uint8Array.from(atob(photo), c => c.charCodeAt(0)), { headers: {
    'Content-Type': 'image/png', 'X-Content-Type-Options': 'nosniff',
    'Access-Control-Allow-Origin': '*', 'Cache-Control': 'public, max-age=300',
    'Content-Security-Policy': "default-src 'none'; sandbox",
  } });
}
