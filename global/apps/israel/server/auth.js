import { registrationNotice } from './telegram_reports.js';
import { profileSettings } from './profile.js';
import { createRemoteJWKSet, jwtVerify, errors } from 'jose';
import { ApiError, digest, hex, json, requireThat, text } from './http.js';

const google = createRemoteJWKSet(new URL('https://www.googleapis.com/oauth2/v3/certs'));
const apple = createRemoteJWKSet(new URL('https://appleid.apple.com/auth/keys'));

async function identity(env, body) {
  const {provider, credential} = body;
  requireThat(typeof credential === 'string' && credential.length > 0);
  // Dedicated Play review account. Never accept an account selector or
  // profile attributes from the client. Unconfigured workers fail closed.
  if (provider === 'review') {
    requireThat(/^[0-9a-f]{64}$/.test(env.IL_REVIEW_HASH || '') &&
      /^[A-Za-z0-9]{32}$/.test(credential) &&
      await digest('il-play-review:' + credential) === env.IL_REVIEW_HASH,
      401, 'invalid_identity');
    return {id:'review_play_il',provider,name:'Play Review',email:''};
  }
  const isApple = provider === 'apple';
  requireThat(isApple || (provider === 'google' && env.IL_GOOGLE_AUDIENCE), 501, 'provider_not_configured');
  let payload;
  try {
    ({payload} = await jwtVerify(credential, isApple ? apple : google, {
      algorithms: ['RS256'],
      issuer: isApple ? 'https://appleid.apple.com' : ['accounts.google.com','https://accounts.google.com'],
      audience: isApple ? 'online.pdddrive.israel' : env.IL_GOOGLE_AUDIENCE,
      requiredClaims: ['sub', 'exp', 'iat'],
      maxTokenAge: '1h', clockTolerance: 30,
    }));
  } catch (err) {
    if (err instanceof errors.JOSEError && !(err instanceof errors.JWKSTimeout)) {
      throw new ApiError(401, 'invalid_identity');
    }
    throw new ApiError(503, 'provider_unavailable');
  }
  requireThat(typeof payload.sub === 'string' && /^[\w.-]{1,200}$/.test(payload.sub), 401);
  const email = [true,'true'].includes(payload.email_verified) ? text(payload.email, 256) : '';
  return {
    id: provider + '_' + payload.sub, provider, email,
    name: text(payload.name, 80) || text(body.name, 80),
  };
}

export async function login(env, body) {
  const profile = await identity(env, body);
  const db = env.IL_DB;
  const now = Date.now();
  const expires = now + 30 * 86400000;
  const token = 'il_' + hex(crypto.getRandomValues(new Uint8Array(32)));
  // D1 serializes the existence check and both inserts in the same transaction.
  // If session creation fails, the registration notice rolls back with it.
  const notice = registrationNotice(env, profile, body.appVersion, now);
  const result = await db.batch([
    ...(notice ? [notice] : []),
    db.prepare('INSERT OR IGNORE INTO il_accounts(id,profile,created,platform) VALUES(?,?,?,?)')
      .bind(profile.id, JSON.stringify(profile), now, text(body.platform,20)),
    db.prepare('INSERT INTO il_sessions(digest,account,expires) VALUES(?,?,?)')
      .bind(await digest(token), profile.id, expires),
    db.prepare('SELECT profile,created FROM il_accounts WHERE id=?').bind(profile.id),
  ]);
  const row = result.at(-1).results[0];
  const user = {...JSON.parse(row.profile), createdAt: new Date(row.created).toISOString()};
  return json({ok:true, token, expiresAt:new Date(expires).toISOString(), user,
    profile:await profileSettings(db,profile.id)});
}

export async function session(request, db) {
  const auth = request.headers.get('authorization') || '';
  requireThat(/^Bearer il_[a-f0-9]{64}$/.test(auth),401,'session_required');
  const hash = await digest(auth.slice(7));
  const account = await db.prepare(
    'SELECT account AS id,premium_until FROM il_sessions JOIN il_entitlements ON id=account WHERE digest=? AND expires>?'
  ).bind(hash,Date.now()).first();
  requireThat(account,401,'expired_session');
  return {...account, hash};
}
