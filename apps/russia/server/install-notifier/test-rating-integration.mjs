import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { fixture, identity, request, session } from './fixture-account.mjs';
import { accountRead, accountWrite } from './account_state.js';
import { COHORT_SIZE, ratingWeekKey, ratingWeekBounds, ratingSeasonKey, ratingSeasonBounds } from './rating_scoring.js';
import { RankedRuns } from './ranked_runs.js';
import { TrafficState } from './traffic_state.js';

function fullFixture(nowRef) {
  const base = fixture();
  const env = base.env;
  const rankedStates = new Map();
  const rankedObjects = new Map();
  env.RANKED_RUNS = {
    idFromName: id => id,
    get: id => ({
      fetch: (url, options) => {
        if (!rankedStates.has(id)) rankedStates.set(id, new (base.quotaStorage.constructor)());
        if (!rankedObjects.has(id)) rankedObjects.set(id, new RankedRuns({ storage: rankedStates.get(id) }));
        return rankedObjects.get(id).fetch(new Request(url, options));
      },
    }),
  };
  const trafficStates = new Map();
  const trafficObjects = new Map();
  env.TRAFFIC = {
    idFromName: id => id,
    get: id => ({
      fetch: (url, options) => {
        if (!trafficStates.has(id)) {
          const storage = new base.states.constructor();
          // Use MemoryStorage compatible methods from base fixture:
          const mem = new (base.quotaStorage.constructor)();
          trafficStates.set(id, mem);
        }
        if (!trafficObjects.has(id)) trafficObjects.set(id, new TrafficState({ storage: trafficStates.get(id) }, env));
        return trafficObjects.get(id).fetch(new Request(url, options));
      },
    }),
  };
  return { ...base, env, nowRef };
}

test('rating endpoints require authentication and isolate user accounts', async () => {
  const { env } = fixture();
  const token = await session(env, 'google_123');
  for (const [path, body] of [
    ['/api/user/rating/overview', undefined],
    ['/api/user/rating/season', undefined],
    ['/api/user/rating/school', undefined],
    ['/api/user/rating/ack', { ids: [] }],
  ]) {
    assert.equal((await worker.fetch(request(path, body), env)).status, 401, path);
    const okRes = await worker.fetch(request(path, body, token), env);
    assert.equal(okRes.status, 200, path);
  }
});

test('lazy cohort join splits 31 active players across 2 cohorts and preserves skipped week', async t => {
  let now = Date.parse('2026-12-07T10:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();

  // Create 31 users who each earn points via progress sync.
  const tokens = [];
  for (let i = 1; i <= COHORT_SIZE + 1; i++) {
    const id = 'google_u' + i;
    await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
    const tok = await session(env, id);
    tokens.push({ id, tok });
    const res = await worker.fetch(request('/api/user/progress/sync', {
      userId: id,
      progress: {
        ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } },
        questionProgressAb: { q1: { isCorrect: true, answeredAt: now } },
      },
    }, tok), env);
    assert.equal(res.status, 200);
    const data = await res.json();
    assert.equal(data.ratingAwarded, 265);
  }

  const ov1 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokens[0].tok), env)).json();
  const ov31 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokens[30].tok), env)).json();
  assert.equal(ov1.cohort.total, COHORT_SIZE);
  assert.equal(ov31.cohort.total, 1);
  assert.equal(ov1.league.tier, 1);

  // User 32 never earned points in Week 1 -> starts Week 2 still in League 1 with no phantom cohort.
  const u32 = 'google_u32';
  await env.INSTALLS.put('user:' + u32, JSON.stringify(identity(u32)));
  const tok32 = await session(env, u32);
  const ov32w1 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok32), env)).json();
  assert.equal(ov32w1.cohort.total, 0);

  // Advance to next week: cohort 1 finalizes, user 1 gets promoted to Водитель (tier 2) with NO weekly prizes.
  const w1 = ratingWeekKey(now);
  now = ratingWeekBounds(w1).endMs + 60000;
  const tok1W2 = await session(env, tokens[0].id);
  const ov1Next = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok1W2), env)).json();
  assert.equal(ov1Next.league.tier, 2);
  assert.equal(ov1Next.pendingResults.length, 1);
  assert.equal(ov1Next.pendingResults[0].outcome, 'promoted');
  assert.equal(ov1Next.pendingResults[0].medal, null);
  assert.equal(ov1Next.pendingResults[0].fuelBoostHours, 0);
  assert.equal(ov1Next.pendingResults[0].premiumDays, 0);
  assert.deepEqual(ov1Next.unlockedPaints, []);
  assert.equal(ov1Next.fuelBoostUntil, null);

  // Acknowledge pending results.
  const ack = await (await worker.fetch(request('/api/user/rating/ack', { ids: [ov1Next.pendingResults[0].id] }, tok1W2), env)).json();
  assert.equal(ack.pendingResults.length, 0);
});

test('weekly promotion unlocks league Garage paints (4->carbon, 5->gold, 6->ruby) without Premium grants or season popups', async t => {
  let now = Date.parse('2026-12-28T10:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  const id = 'google_legend';
  const storeExpiry = '2027-06-01T00:00:00.000Z';
  await env.INSTALLS.put('user:' + id, JSON.stringify({
    ...identity(id),
    entitlements: { appstore: { expiresAt: storeExpiry } },
    isPremium: true,
    premiumSource: 'appstore',
    premiumExpiresAt: storeExpiry,
  }));
  const tok = await session(env, id);

  // Start user in League 3 (Уверенный) alongside 4 rivals in League 3.
  await worker.fetch(request('/api/user/progress/sync', { userId: id, progress: {} }, tok), env);
  const seeded = JSON.parse(await accountRead(env, id, 'user_rating:' + id));
  seeded.league = 3;
  seeded.peakLeague = 3;
  await accountWrite(env, id, 'user_rating:' + id, JSON.stringify(seeded));

  for (let i = 1; i <= 4; i++) {
    const pid = 'google_p' + i;
    await env.INSTALLS.put('user:' + pid, JSON.stringify(identity(pid)));
    const ptok = await session(env, pid);
    await worker.fetch(request('/api/user/progress/sync', { userId: pid, progress: {} }, ptok), env);
    const ps = JSON.parse(await accountRead(env, pid, 'user_rating:' + pid));
    ps.league = 3;
    ps.peakLeague = 3;
    await accountWrite(env, pid, 'user_rating:' + pid, JSON.stringify(ps));
    now += 1000;
    await worker.fetch(request('/api/user/progress/sync', {
      userId: pid,
      progress: { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } },
    }, ptok), env);
  }
  await worker.fetch(request('/api/game/run', { runId: 'legend-city' }, tok), env);
  now += 20000;
  const scoreRes = await (await worker.fetch(request('/api/game/score', { userId: id, runId: 'legend-city', score: 800, mode: 'city' }, tok), env)).json();
  assert.equal(scoreRes.ratingAwarded, 800);

  // Advance across month boundary (Jan 2027) while week 2026-W53 is still running:
  // no season popup, no league rollback, store Premium entitlement untouched.
  const dec = ratingSeasonKey(now);
  now = ratingSeasonBounds(dec).endMs + 3600000;
  const tasks = [];
  await worker.scheduled({ cron: '0 19 * * *', scheduledTime: now }, env, { waitUntil: p => tasks.push(p) });
  await Promise.all(tasks);

  const hof = JSON.parse(await env.INSTALLS.get('hall_of_fame'));
  assert.equal(hof[0].season, dec);

  const tokJan = await session(env, id);
  const ovJan = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokJan), env)).json();
  assert.equal(ovJan.pendingResults.some(r => r.kind === 'season'), false);
  assert.equal(ovJan.league.tier, 3);
  assert.deepEqual(ovJan.unlockedPaints, []);

  // Now finish week 2026-W53 -> user promotes from League 3 to League 4 (Профи) and unlocks carbon!
  const w53 = ratingWeekKey(Date.parse('2026-12-28T10:00:00Z'));
  now = ratingWeekBounds(w53).endMs + 60000;
  const tokW2 = await session(env, id);
  const ovW2 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokW2), env)).json();
  assert.equal(ovW2.league.tier, 4);
  assert.equal(ovW2.peakLeague, 4);
  assert.deepEqual(ovW2.unlockedPaints, ['carbon']);
  const weekRes = ovW2.pendingResults.find(r => r.kind === 'week');
  assert.ok(weekRes);
  assert.equal(weekRes.outcome, 'promoted');
  assert.equal(weekRes.newLeague, 4);
  assert.equal(weekRes.premiumDays, 0);
  assert.deepEqual(weekRes.newPaints, ['carbon']);
  assert.deepEqual(weekRes.unlockedPaints, ['carbon']);

  const userAfter = JSON.parse(await accountRead(env, id, 'user:' + id));
  assert.equal(userAfter.entitlements.rating_reward, undefined);
  assert.equal(userAfter.premiumSource, 'appstore');
  assert.equal(userAfter.premiumExpiresAt, storeExpiry);

  // Promote again 4 -> 5 in next week -> newPaints only contains gold_metallic (delta).
  await worker.fetch(request('/api/game/run', { runId: 'pro-city' }, tokW2), env);
  now += 20000;
  await worker.fetch(request('/api/game/score', { userId: id, runId: 'pro-city', score: 600, mode: 'city' }, tokW2), env);
  for (let i = 1; i <= 4; i++) {
    const rid = 'google_l4_new_' + i;
    await env.INSTALLS.put('user:' + rid, JSON.stringify(identity(rid)));
    const rtok = await session(env, rid);
    await worker.fetch(request('/api/user/progress/sync', { userId: rid, progress: {} }, rtok), env);
    const rs = JSON.parse(await accountRead(env, rid, 'user_rating:' + rid));
    rs.league = 4;
    rs.peakLeague = 4;
    await accountWrite(env, rid, 'user_rating:' + rid, JSON.stringify(rs));
    await worker.fetch(request('/api/user/progress/sync', {
      userId: rid,
      progress: { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } },
    }, rtok), env);
  }
  const wNext = ratingWeekKey(now);
  now = ratingWeekBounds(wNext).endMs + 60000;
  const tokW3 = await session(env, id);
  const ovW3 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokW3), env)).json();
  assert.equal(ovW3.league.tier, 5);
  assert.deepEqual(ovW3.unlockedPaints, ['gold_metallic', 'carbon']);
  const weekRes2 = ovW3.pendingResults.find(r => r.week === wNext);
  assert.ok(weekRes2);
  assert.deepEqual(weekRes2.newPaints, ['gold_metallic']);
});

test('school group rating reflects classmates and user deletion removes rating traces', async t => {
  let now = Date.parse('2026-12-07T12:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  const group = { id: 'grp_42', name: 'Вечерняя', school: 'Вираж', instructor: 'Ирина' };
  const memberships = new Map();
  env.SCHOOL_PORTAL = {
    getByName: () => ({
      async studentGroup(userId, op) {
        if (op === 'join') memberships.set(userId, group);
        if (op === 'leave') memberships.delete(userId);
        return JSON.stringify({ status: 200, body: { current: memberships.get(userId) || null, version: '1:in' } });
      },
    }),
  };

  const u1 = 'google_s1', u2 = 'google_s2';
  await env.INSTALLS.put('user:' + u1, JSON.stringify({ ...identity(u1), name: 'Анна' }));
  await env.INSTALLS.put('user:' + u2, JSON.stringify({ ...identity(u2), name: 'Борис' }));
  const t1 = await session(env, u1);
  const t2 = await session(env, u2);

  await worker.fetch(request('/api/auth/schools/group/join', { invite: 'CODE', name: 'Анна', version: '0', consentVersion: 'v1' }, t1), env);
  await worker.fetch(request('/api/auth/schools/group/join', { invite: 'CODE', name: 'Борис', version: '0', consentVersion: 'v1' }, t2), env);

  await worker.fetch(request('/api/user/progress/sync', {
    userId: u1,
    progress: { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } },
  }, t1), env);
  await worker.fetch(request('/api/user/progress/sync', {
    userId: u2,
    progress: { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } },
  }, t2), env);

  const schoolBoard = await (await worker.fetch(request('/api/user/rating/school', undefined, t1), env)).json();
  assert.equal(schoolBoard.inGroup, true);
  assert.equal(schoolBoard.total, 2);
  assert.equal(schoolBoard.top[0].name, 'Анна');
  assert.equal(schoolBoard.top[0].score, 250);
  assert.equal(schoolBoard.top[1].name, 'Борис');
  assert.equal(schoolBoard.top[1].score, 15);

  // Deleting u1 removes u1 from school board, cohort, and season.
  const del = await worker.fetch(request('/api/user/delete', { userId: u1 }, t1), env);
  assert.equal(del.status, 200);
  const afterDel = await (await worker.fetch(request('/api/user/rating/school', undefined, t2), env)).json();
  assert.equal(afterDel.total, 1);
  assert.equal(afterDel.top[0].name, 'Борис');
});

test('rating-award durable effect retries cleanly via AccountState alarm when RATING fails temporarily', async t => {
  const now = Date.parse('2026-12-07T14:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env, objects } = fullFixture();
  const id = 'google_retry';
  await env.INSTALLS.put('user:' + id, JSON.stringify({ ...identity(id), name: 'Ольга' }));
  const tok = await session(env, id);

  const realRating = env.RATING;
  let failRating = true;
  env.RATING = {
    idFromName: k => realRating.idFromName(k),
    get: k => ({
      fetch: (url, opts) => failRating ? Promise.reject(new Error('rating down')) : realRating.get(k).fetch(url, opts),
    }),
  };

  const syncRes = await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } },
  }, tok), env);
  assert.equal(syncRes.status, 200);
  assert.equal((await syncRes.json()).ratingAwarded, 250);

  // Restore RATING and flush AccountState alarm outbox.
  failRating = false;
  await objects.get(id).alarm();

  const ov = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok), env)).json();
  assert.equal(ov.weekScore, 250);
  assert.equal(ov.seasonScore, 250);
  assert.equal(ov.cohort.total, 1);
});

test('partial dispatch failure (cohort succeeded, season failed) does not double-count cohort on alarm flush', async t => {
  const now = Date.parse('2026-12-07T14:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env, objects } = fullFixture();
  const id = 'google_partial';
  await env.INSTALLS.put('user:' + id, JSON.stringify({ ...identity(id), name: 'Игорь' }));
  const tok = await session(env, id);

  const realRating = env.RATING;
  let failSeasonAward = true;
  env.RATING = {
    idFromName: k => realRating.idFromName(k),
    get: k => ({
      fetch: async (url, opts) => {
        const body = opts?.body ? JSON.parse(opts.body) : {};
        if (failSeasonAward && url.endsWith('/award') && String(body.key || '').startsWith('season:')) {
          throw new Error('season down');
        }
        return realRating.get(k).fetch(url, opts);
      },
    }),
  };

  const syncRes = await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } },
  }, tok), env);
  assert.equal(syncRes.status, 200);
  assert.equal((await syncRes.json()).ratingAwarded, 250);

  failSeasonAward = false;
  await objects.get(id).alarm();

  const ov = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok), env)).json();
  assert.equal(ov.weekScore, 250);
  assert.equal(ov.cohort.me.score, 250);
  assert.equal(ov.seasonScore, 250);
});

test('late rating-award flush cannot overwrite an already settled week or newer week', async t => {
  let now = Date.parse('2026-12-07T14:00:00Z'); // Week 2026-W50
  t.mock.method(Date, 'now', () => now);
  const { env, objects } = fullFixture();
  const id = 'google_late';
  await env.INSTALLS.put('user:' + id, JSON.stringify({ ...identity(id), name: 'Нина' }));
  const tok = await session(env, id);

  // Establish W50 cohort first with 15 pts.
  await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } },
  }, tok), env);

  // Queue another award when RATING is down in W50.
  const realRating = env.RATING;
  let failRating = true;
  env.RATING = {
    idFromName: k => realRating.idFromName(k),
    get: k => ({
      fetch: (url, opts) => failRating ? Promise.reject(new Error('down')) : realRating.get(k).fetch(url, opts),
    }),
  };
  await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: {
      questionProgressAb: { q1: { isCorrect: true, answeredAt: now } },
      ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } },
    },
  }, tok), env);

  // Advance to W51 and settle W50 cleanly while RATING is back up.
  failRating = false;
  now += 7 * 86400000;
  const tokW51 = await session(env, id);
  const settledOv = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokW51), env)).json();
  assert.equal(settledOv.weekScore, 0);

  // Now run alarm to flush the stale W50 effect: must NOT restore W50 as activeWeek or mutate finalized W50 cohort.
  await objects.get(id).alarm();
  const afterFlushOv = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokW51), env)).json();
  assert.equal(afterFlushOv.week, ratingWeekKey(now));
  assert.equal(afterFlushOv.weekScore, 0);
  assert.equal(afterFlushOv.cohort.total, 0);
});

test('mid-week month boundary preserves League 5 cohort and score without forced rollback', async t => {
  // Monday Nov 30, 2026 12:00 MSK (Week 2026-W49, Season 2026-11).
  let now = Date.parse('2026-11-30T09:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  const id = 'google_midweek';
  await env.INSTALLS.put('user:' + id, JSON.stringify({ ...identity(id), name: 'Марк' }));
  const tok = await session(env, id);

  // Initialize user_rating in AccountState at League 5 (Инструктор).
  await worker.fetch(request('/api/user/progress/sync', { userId: id, progress: {} }, tok), env);
  const seeded = JSON.parse(await accountRead(env, id, 'user_rating:' + id));
  seeded.league = 5;
  seeded.peakLeague = 5;
  await accountWrite(env, id, 'user_rating:' + id, JSON.stringify(seeded));

  // Earn 250 pts on Nov 30 (enters 2026-W49 L5 cohort).
  await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } },
  }, tok), env);
  const ovNov = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok), env)).json();
  assert.equal(ovNov.league.tier, 5);
  assert.equal(ovNov.cohort.league, 5);
  assert.equal(ovNov.weekScore, 250);

  // Move to Tuesday Dec 1, 2026 12:00 MSK (still 2026-W49): League 5 & cohort remain intact with no season popup.
  now = Date.parse('2026-12-01T09:00:00Z');
  const tokDec = await session(env, id);
  const ovDec1 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokDec), env)).json();
  assert.equal(ovDec1.league.tier, 5);
  assert.equal(ovDec1.cohort.league, 5);
  assert.equal(ovDec1.weekScore, 250);
  assert.equal(ovDec1.cohort.me.score, 250);
  assert.equal(ovDec1.pendingResults.some(r => r.kind === 'season'), false);

  // Advance to Monday Dec 7 (2026-W50): user stays cleanly in League 5.
  now = Date.parse('2026-12-07T09:00:00Z');
  const tokDec7 = await session(env, id);
  const ovDec7 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokDec7), env)).json();
  assert.equal(ovDec7.league.tier, 5);
});

test('transient RATING outage during claim preserves settlement rewards and admin delete cleans boards', async t => {
  let now = Date.parse('2026-12-07T12:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  env.ADMIN_PASSWORD = 'pw';

  // Seed 5 users so weekly cohort rewards & promotions apply cleanly.
  const tokens = [];
  for (let i = 0; i < 5; i++) {
    const id = 'google_adm_' + i;
    await env.INSTALLS.put('user:' + id, JSON.stringify({ ...identity(id), name: 'U' + i }));
    const tok = await session(env, id);
    await worker.fetch(request('/api/user/progress/sync', {
      userId: id,
      progress: i === 0
        ? { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } }
        : { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } },
    }, tok), env);
    tokens.push({ id, tok });
  }

  // Advance to next week; simulate RATING outage on first overview -> rewards must NOT be dropped.
  now += 7 * 86400000;
  const realRating = env.RATING;
  let failClaim = true;
  env.RATING = {
    idFromName: k => realRating.idFromName(k),
    get: k => ({
      fetch: (url, opts) => failClaim && url.endsWith('/claim')
        ? Promise.reject(new Error('claim unavailable'))
        : realRating.get(k).fetch(url, opts),
    }),
  };
  const tok0 = await session(env, tokens[0].id);
  const stalled = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok0), env)).json();
  assert.equal(stalled.pendingResults.length, 0);

  // Once RATING recovers, next overview claims the full promotion once (no weekly medals).
  failClaim = false;
  const recovered = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok0), env)).json();
  assert.equal(recovered.league.tier, 2);
  assert.equal(recovered.medals.gold, 0);
  assert.equal(recovered.pendingResults[0].medal, null);
  assert.equal(recovered.pendingResults[0].premiumDays, 0);

  // Earn points in W2, then delete user via admin API: season leaderboard drops user cleanly.
  await worker.fetch(request('/api/user/progress/sync', {
    userId: tokens[0].id,
    progress: { ticketProgressAb: { '2': { correctAnswers: 20, totalAnswered: 20 } } },
  }, tok0), env);
  const delAdmin = await worker.fetch(new Request('https://test.local/api/admin/users/delete', {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: 'Bearer pw' },
    body: JSON.stringify({ userId: tokens[0].id }),
  }), env);
  assert.equal(delAdmin.status, 200);

  const tok1 = await session(env, tokens[1].id);
  const season = await (await worker.fetch(request('/api/user/rating/season', undefined, tok1), env)).json();
  assert.equal(season.top.some(r => r.name === 'U0'), false);
});

test('delayed login across Dec 1 + Dec 7 preserves post-reset Dec 7 promotion and archive highlights me', async t => {
  // Monday Nov 30, 2026 12:00 MSK: Week 2026-W49 (ends Dec 7), Season 2026-11 (ends Dec 1).
  let now = Date.parse('2026-11-30T09:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  const id = 'google_promo_dec';
  await env.INSTALLS.put('user:' + id, JSON.stringify({ ...identity(id), name: 'Егор' }));
  const tok = await session(env, id);

  // Put user in League 4 (Профи) + 4 rivals in L4 on Nov 30.
  await worker.fetch(request('/api/user/progress/sync', { userId: id, progress: {} }, tok), env);
  const seeded = JSON.parse(await accountRead(env, id, 'user_rating:' + id));
  seeded.league = 4;
  seeded.peakLeague = 4;
  await accountWrite(env, id, 'user_rating:' + id, JSON.stringify(seeded));
  await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } },
  }, tok), env);

  for (let i = 0; i < 4; i++) {
    const rid = 'google_l4_r' + i;
    await env.INSTALLS.put('user:' + rid, JSON.stringify({ ...identity(rid), name: 'R' + i }));
    const rtok = await session(env, rid);
    await worker.fetch(request('/api/user/progress/sync', { userId: rid, progress: {} }, rtok), env);
    const rs = JSON.parse(await accountRead(env, rid, 'user_rating:' + rid));
    rs.league = 4;
    rs.peakLeague = 4;
    await accountWrite(env, rid, 'user_rating:' + rid, JSON.stringify(rs));
    await worker.fetch(request('/api/user/progress/sync', {
      userId: rid,
      progress: { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } },
    }, rtok), env);
  }

  // Skip Dec 1..Dec 6 completely; wake up Dec 10 (after BOTH 2026-11 and 2026-W49 ended).
  now = Date.parse('2026-12-10T09:00:00Z');
  const tasks = [];
  await worker.scheduled({ cron: '0 19 * * *', scheduledTime: now }, env, { waitUntil: p => tasks.push(p) });
  await Promise.all(tasks);

  const tokDec10 = await session(env, id);
  const ov = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokDec10), env)).json();
  // Season 2026-11 settled BEFORE Week 2026-W49, so L4 -> L5 Dec 7 promotion is preserved!
  assert.equal(ov.league.tier, 5);
  assert.equal(ov.peakLeague, 5);

  // Archived Nov 2026 season board must annotate `me` and `isMe: true` for this user.
  const arch = await (await worker.fetch(request('/api/user/rating/season?month=2026-11', undefined, tokDec10), env)).json();
  assert.ok(arch.me);
  assert.equal(arch.me.isMe, true);
  assert.equal(arch.top.some(r => r.isMe === true && r.rank === arch.me.rank), true);
});

test('tickets solved after hitting study daily cap cannot double-award points the next day', async t => {
  let now = Date.parse('2026-12-08T10:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  const id = 'google_cap_persist';
  await env.INSTALLS.put('user:' + id, JSON.stringify({ ...identity(id), name: 'Кап' }));
  const tok = await session(env, id);

  // Fill the 2,500/day study cap using 10 flawless tickets (10 * 250 = 2,500).
  const day1Tickets = {};
  for (let i = 1; i <= 10; i++) {
    day1Tickets[String(i)] = { correctAnswers: 20, totalAnswered: 20 };
  }
  const res1 = await (await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { ticketProgressAb: day1Tickets },
  }, tok), env)).json();
  assert.equal(res1.ratingAwarded, 2500);

  // Solve ticket 11 on the SAME day -> capped at 0 today, yet credited must still be persisted!
  const withTicket11 = { ...day1Tickets, '11': { correctAnswers: 20, totalAnswered: 20 } };
  const resSameDay = await (await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { ticketProgressAb: withTicket11 },
  }, tok), env)).json();
  assert.equal(resSameDay.ratingAwarded, 0);

  // Next day: solving ONLY one new question (+15) must NOT re-credit ticket 11 (+250).
  now += 24 * 3600000;
  const tokDay2 = await session(env, id);
  const resNextDay = await (await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: {
      ticketProgressAb: withTicket11,
      questionProgressAb: { q_next: { isCorrect: true, answeredAt: now } },
    },
  }, tokDay2), env)).json();
  assert.equal(resNextDay.ratingAwarded, 15);
});
