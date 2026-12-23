import {json,requireThat} from './http.js';
import {periods} from './periods.js';
import {cohortZones, leagueByTier, normalizeDaily, dailySummary} from './scoring.js';

async function board(db,id,period,tier) {
  const {results} = await db.prepare(`
    WITH ranking AS (
      SELECT account, points AS score, account=? AS isMe,
        row_number() OVER (ORDER BY points DESC,account) AS rank,
        count(*) OVER () AS total
      FROM il_scores WHERE period=? AND league=?
    )
    SELECT score,isMe,rank,total,COALESCE(p.nickname,json_extract(profile,'$.name')) AS name, p.avatar_id,
           il_accounts.league AS league
    FROM ranking JOIN il_accounts ON ranking.account=il_accounts.id
    LEFT JOIN il_profiles p ON p.account=il_accounts.id
    WHERE rank<=30 OR isMe ORDER BY rank`).bind(id,period,tier).all();
  const total = results[0]?.total || 0;
  const entries = results.map(({isMe,score,rank,name,league,avatar_id})=>({
    isMe:Boolean(isMe),score,rank,name,league,
    ...(avatar_id ? {avatarUrl:'https://pdd-israel-api.sergei-pdd.workers.dev/api/avatars/'+avatar_id+'.png'} : {})
  }));
  return {total,me:entries.find(r=>r.isMe) || null,top:entries.slice(0,30)};
}

// Roll over only once, on the first request of the next active week.
export async function currentLeague(db,id,week) {
  const row = await db.prepare('SELECT league,last_week,pending,award FROM il_accounts WHERE id=?').bind(id).first();
  requireThat(row,401);
  if (!row.last_week || row.last_week >= week) return row;
  const result = await board(db,id,row.last_week,row.league);
  const {promoteCount,demoteCount} = cohortZones(row.league,result.total);
  const rank = result.me?.rank;
  const delta = !rank ? 0 : rank <= promoteCount ? 1 : rank > result.total-demoteCount ? -1 : 0;
  const pending = {id:row.last_week,week:row.last_week,kind:'week',rank,total:result.total,
    score:result.me?.score || 0,oldLeague:row.league,newLeague:row.league+delta,
    outcome:delta===0?'stayed':delta>0?'promoted':'demoted'};
  await db.prepare('UPDATE il_accounts SET league=?,last_week=NULL,pending=? WHERE id=? AND last_week=?')
    .bind(pending.newLeague,JSON.stringify(pending),id,row.last_week).run();
  return db.prepare('SELECT league,pending,award FROM il_accounts WHERE id=?').bind(id).first();
}

export async function rating(db,id,route,query,body) {
  const dates = periods(Date.now());
  const state = await currentLeague(db,id,dates.week);
  if (route === 'POST /api/user/rating/ack') {
    requireThat(Array.isArray(body.ids));
    if (state.pending && body.ids.includes(JSON.parse(state.pending).id)) {
      await db.prepare('UPDATE il_accounts SET pending=NULL WHERE id=? AND pending=?').bind(id,state.pending).run();
    }
    return json({ok:true});
  }
  if (route === 'GET /api/user/rating/season') {
    const season = query.get('month') || dates.season;
    requireThat(/^\d{4}-(0[1-9]|1[012])$/.test(season) && season <= dates.season);
    return json({ok:true,season,finalized:season<dates.season,
      endsAt:season===dates.season?dates.seasonEndsAt:null,...await board(db,id,season,0)});
  }
  const weekly = await board(db,id,dates.week,state.league);
  const monthly = await db.prepare('SELECT points FROM il_scores WHERE period=? AND account=?').bind(dates.season,id).first();
  const daily = normalizeDaily(JSON.parse(state.award)?.daily,dates.day);
  return json({ok:true,...dates,league:leagueByTier(state.league),
    daily:dailySummary({daily}),pendingResults:state.pending?[JSON.parse(state.pending)]:[],
    weekScore:weekly.me?.score || 0,seasonScore:monthly?.points || 0,
    cohort:{...weekly,league:state.league,week:dates.week,endsAt:dates.weekEndsAt,zones:cohortZones(state.league,weekly.total)}});
}
