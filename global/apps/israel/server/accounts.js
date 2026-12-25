import { editProfile, profileSettings } from './profile.js';
import {ready,purchase,accountToken,subscriptionStatus} from './billing.js';
import {promotion} from './config.js';
import { awardLearningProgress } from './scoring.js';
import { periods } from './periods.js';
import { rating, currentLeague } from './rating.js';
import { referral, claim } from './referrals.js';
import { ApiError, isObject, json, requireThat } from './http.js';
import { mergeProgress } from './progress.js';
import { session } from './auth.js';

async function unpack(bytes) {
  if (!bytes) return {};
  const stream = new Response(new Uint8Array(bytes)).body.pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream).json();
}

// Compare revisions inside the write. A simultaneous phone sync must never
// overwrite another device's newer answers or resurrect a deleted account.
async function sync(db, account, incoming) {
  for (let n = 0; n < 4; n++) {
    const row = await db.prepare('SELECT snapshot,revision FROM il_accounts WHERE id=?').bind(account.id).first();
    requireThat(row,401);
    const saved = await unpack(row.snapshot);
    const before = saved.progress ?? saved;
    if (!incoming) return json({ok:true,progress:before});
    const progress = mergeProgress(before, incoming);
    const now = Date.now();
    const {week,season} = periods(now);
    const league = await currentLeague(db,account.id,week);
    const state = saved.state ?? {credited:{questions:{},tickets:{},exams:{},mistakes:{},marathonBlocks:0}};
    const {awarded} = awardLearningProgress(state,before,progress,now);
    const award = JSON.stringify({week,season,points:awarded,daily:state.daily});
    const serialized = new TextEncoder().encode(JSON.stringify({progress,state}));
    requireThat(serialized.length <= 8000000,413,'snapshot_too_large');
    const stream = new Response(serialized).body.pipeThrough(new CompressionStream('gzip'));
    const snapshot = await new Response(stream).arrayBuffer();
    requireThat(snapshot.byteLength <= 1900000,413,'snapshot_too_large');
    const result = await db.prepare(
      'UPDATE il_accounts SET snapshot=?,award=?,last_week=CASE WHEN ?>0 THEN ? ELSE last_week END,revision=revision+1 WHERE id=? AND revision=? AND EXISTS (SELECT 1 FROM il_sessions WHERE digest=? AND account=? AND expires>?)'
    ).bind(snapshot,award,awarded,week,account.id,row.revision,account.hash,account.id,Date.now()).run();
    // D1 may include the two il_credit trigger writes in this count.
    // Zero alone means our conditional update lost the revision race.
    if (result.meta.changes > 0) return json({ok:true,progress,ratingAwarded:awarded,hasPendingResults:!!league.pending});
  }
  throw new ApiError(503,'sync_retry');
}

export async function accountRequest(request, env, route, body, query) {
  const db=env.IL_DB;
  const user = await session(request,db);
  for (const id of [body.id,body.userId,query.get('userId')]) {
    requireThat(id == null || id === user.id,403,'wrong_account');
  }
  switch (route) {
    case 'POST /api/user/profile': return editProfile(db,user,body);
    case 'GET /api/user/store/account-token':return json({accountToken:await accountToken(user.id)});
    case 'GET /api/user/store/status':return json({configured:ready(env,query.get('store'))});
    case 'POST /api/user/purchase':return purchase(env,user,body);
    case 'GET /api/user/rating/overview':
    case 'GET /api/user/rating/season':
    case 'POST /api/user/rating/ack':
      return rating(db,user.id,route,query,body);
    case 'GET /api/user/referral':
      return referral(db,user.id);
    case 'POST /api/user/promo/claim':
      return await promotion(db,user.id,body.code) || claim(db,user.id,body.code);
    case 'POST /api/auth/logout':
      await db.prepare('DELETE FROM il_sessions WHERE digest=?').bind(user.hash).run();
      return json({ok:true});
    case 'POST /api/user/delete':
      requireThat(body.userId === user.id);
      await db.batch([
        db.prepare('DELETE FROM il_messages WHERE client=?').bind(user.id),
        db.prepare("DELETE FROM il_tg_queue WHERE kind='registration' AND delivered IS NULL AND json_extract(ref,'$.account')=?").bind(user.id),
        db.prepare('DELETE FROM il_accounts WHERE id=?').bind(user.id),
      ]);
      return json({ok:true,deleted:user.id,appleRevocation:'manual_required'});
    case 'POST /api/user/progress/sync':
      requireThat(isObject(body.progress) && body.userId === user.id);
      return sync(db,user,body.progress);
    case 'GET /api/user/progress':
      return sync(db,user,null);
    case 'POST /api/user/sync':
    case 'GET /api/user/status': {
      if (typeof body.useDefaultAvatar === 'boolean') {
        await db.prepare("UPDATE il_accounts SET profile=json_set(profile,'$.useDefaultAvatar',json(?)) WHERE id=?")
          .bind(JSON.stringify(body.useDefaultAvatar),user.id).run();
      }
      return subscriptionStatus(request, env, user, route==='POST /api/user/sync'
        ? await profileSettings(db,user.id,body.knownAvatarId) : null);
    }
    default: throw new ApiError(501,'service_not_configured');
  }
}
