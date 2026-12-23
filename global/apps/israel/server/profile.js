import { ApiError, json, requireThat } from './http.js';

const invalid = () => { throw new ApiError(400, 'invalid_profile'); };

// The client redraws a single square frame. Keep only the required PNG chunks,
// never camera metadata, animations, trailing bytes or caller-supplied URLs.
function avatarPng(encoded) {
  if (typeof encoded !== 'string' || encoded.length > 175000) invalid();
  let png;
  try { png = atob(encoded); } catch { invalid(); }
  if (png.length > 128 * 1024 || !png.startsWith('\x89PNG\r\n\x1a\n')) invalid();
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

export async function profileSettings(db, id, knownAvatarId) {
  const row = await db.prepare(
    'SELECT revision,nickname,use_default,avatar_id,CASE WHEN avatar_id IS NOT ? THEN photo END AS photo FROM il_profiles WHERE account=?'
  ).bind(typeof knownAvatarId === 'string' ? knownAvatarId : null, id).first();
  if (!row) return null;
  return {id, revision:row.revision, nickname:row.nickname, useDefaultAvatar:!!row.use_default,
    avatarId:row.avatar_id, ...(row.photo ? {photo:row.photo} : {})};
}

export async function editProfile(db, user, body) {
  const {nickname, avatar, id} = body;
  requireThat(id === user.id, 403, 'wrong_account');
  if (nickname === undefined && avatar === undefined) invalid();
  if (nickname !== undefined && nickname !== null && (typeof nickname !== 'string'
      || !nickname.trim() || [...nickname.trim()].length > 30
      || /[\p{Cc}\p{Cs}\p{Zl}\p{Zp}\u202a-\u202e\u2066-\u2069<>]/u.test(nickname)
      || !/[^\s\p{Cf}\p{M}]/u.test(nickname))) invalid();
  if (avatar !== undefined && !['photo','default','provider'].includes(avatar)) invalid();
  if (body.photo !== undefined && avatar !== 'photo') invalid();
  const photo = avatar === 'photo' && body.photo !== undefined ? avatarPng(body.photo) : null;
  const replace = avatar !== undefined && (avatar !== 'photo' || photo !== null);
  // Change only fields sent by this device. Concurrent nickname and avatar
  // updates compose, and an expired session cannot create a new record.
  const result = await db.prepare(`
    INSERT INTO il_profiles(account,revision,nickname,use_default,avatar_id,photo)
    SELECT ?,1,?,COALESCE(?,json_extract(profile,'$.useDefaultAvatar'),0),?,?
    FROM il_accounts WHERE id=? AND EXISTS
      (SELECT 1 FROM il_sessions WHERE digest=? AND account=? AND expires>?)
    ON CONFLICT(account) DO UPDATE SET
      revision=il_profiles.revision+1,
      nickname=CASE WHEN ? THEN excluded.nickname ELSE il_profiles.nickname END,
      use_default=CASE WHEN ? THEN excluded.use_default ELSE il_profiles.use_default END,
      avatar_id=CASE WHEN ? THEN excluded.avatar_id ELSE il_profiles.avatar_id END,
      photo=CASE WHEN ? THEN excluded.photo ELSE il_profiles.photo END
  `).bind(id,nickname?.trim() || null,replace ? Number(avatar==='default') : null,
    photo ? crypto.randomUUID() : null,photo,id,user.hash,id,Date.now(),
    Number(nickname!==undefined),Number(replace),Number(replace),Number(replace)).run();
  requireThat(result.meta.changes>0,401,'expired_session');
  return json({ok:true,profile:await profileSettings(db,id)});
}

export async function avatarResponse(db, path) {
  const id = /^\/api\/avatars\/([a-f0-9-]{36})\.png$/.exec(path)?.[1];
  const row = id && await db.prepare('SELECT photo FROM il_profiles WHERE avatar_id=?').bind(id).first();
  if (!row?.photo) return new Response(null,{status:404,headers:{'Cache-Control':'no-store'}});
  return new Response(Uint8Array.from(atob(row.photo),c=>c.charCodeAt(0)),{headers:{
    'Content-Type':'image/png', 'Cache-Control':'no-store',
    'X-Content-Type-Options':'nosniff', 'Content-Security-Policy':"default-src 'none'; sandbox",
  }});
}
