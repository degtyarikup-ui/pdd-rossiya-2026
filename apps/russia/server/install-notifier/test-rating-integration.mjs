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

test('monthly season archive, soft reset, and Top-5 rewards exclude Premium grants', async t => {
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

  // Give the user 5 players in week so rewards activate, with Legend tier seeded directly in AccountState.
  await worker.fetch(request('/api/user/progress/sync', { userId: id, progress: {} }, tok), env);
  // Seed 5 more active players (ranks 2..5 at 250pts + rank 6 at 15pts) and play a game run for id.
  for (let i = 1; i <= 5; i++) {
    const pid = 'google_p' + i;
    await env.INSTALLS.put('user:' + pid, JSON.stringify(identity(pid)));
    const ptok = await session(env, pid);
    now += 1000;
    await worker.fetch(request('/api/user/progress/sync', {
      userId: pid,
      progress: i <= 4
        ? { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } }
        : { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } },
    }, ptok), env);
  }
  await worker.fetch(request('/api/game/run', { runId: 'legend-city' }, tok), env);
  now += 20000;
  const scoreRes = await (await worker.fetch(request('/api/game/score', { userId: id, runId: 'legend-city', score: 800, mode: 'city' }, tok), env)).json();
  assert.equal(scoreRes.ratingAwarded, 800);

  // Advance across month boundary (Jan 2027).
  const dec = ratingSeasonKey(now);
  now = ratingSeasonBounds(dec).endMs + 3600000;
  const tasks = [];
  await worker.scheduled({ cron: '0 19 * * *', scheduledTime: now }, env, { waitUntil: p => tasks.push(p) });
  await Promise.all(tasks);

  // Archive and Hall of Fame are published in KV.
  const hof = JSON.parse(await env.INSTALLS.get('hall_of_fame'));
  assert.equal(hof[0].season, dec);
  assert.equal(hof[0].podium[0].name, 'Fixture user');

  // Claiming season unlocks Top-3 badge and all 3 paints with zero Premium days; store entitlement stays intact.
  const tokJan = await session(env, id);
  const ovJan = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokJan), env)).json();
  const seasonResult = ovJan.pendingResults.find(r => r.kind === 'season' && r.rank === 1);
  assert.ok(seasonResult);
  assert.equal(seasonResult.premiumDays, 0);
  assert.equal(seasonResult.badge, 'top3');
  assert.deepEqual(seasonResult.unlockedPaints, ['gold_metallic', 'carbon', 'ruby']);
  assert.deepEqual(seasonResult.newPaints, ['gold_metallic', 'carbon', 'ruby']);
  assert.deepEqual(ovJan.unlockedPaints, ['gold_metallic', 'carbon', 'ruby']);
  const userAfter = JSON.parse(await accountRead(env, id, 'user:' + id));
  assert.equal(userAfter.entitlements.rating_reward, undefined);
  assert.equal(userAfter.premiumSource, 'appstore');
  assert.equal(userAfter.premiumExpiresAt, storeExpiry);

  // Rank 5 receives top5 badge + 2 paints (gold_metallic, carbon) and 0 Premium; rank 6 receives NO rewards.
  const tokJan5 = await session(env, 'google_p4');
  const ovJan5 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokJan5), env)).json();
  const res5 = ovJan5.pendingResults.find(r => r.kind === 'season');
  assert.ok(res5 && res5.rank === 5);
  assert.equal(res5.premiumDays, 0);
  assert.equal(res5.badge, 'top5');
  assert.deepEqual(res5.newPaints, ['gold_metallic', 'carbon']);
  assert.deepEqual(ovJan5.unlockedPaints, ['gold_metallic', 'carbon']);

  // In Jan 2027, p4 upgrades from #5 to #1 -> Feb settlement only reports ruby as newPaints.
  await worker.fetch(request('/api/game/run', { runId: 'jan-city' }, tokJan5), env);
  now += 30000;
  const janScoreRes = await (await worker.fetch(request('/api/game/score', { userId: 'google_p4', runId: 'jan-city', score: 900, mode: 'city' }, tokJan5), env)).json();
  assert.equal(janScoreRes.ratingAwarded, 900);
  now = ratingSeasonBounds('2027-01').endMs + 3600000;
  const febTasks = [];
  await worker.scheduled({ cron: '0 19 * * *', scheduledTime: now }, env, { waitUntil: p => febTasks.push(p) });
  await Promise.all(febTasks);
  const tokFeb5 = await session(env, 'google_p4');
  const ovFeb5 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokFeb5), env)).json();
  const febRes = ovFeb5.pendingResults.find(r => r.season === '2027-01');
  assert.ok(febRes && febRes.rank === 1);
  assert.deepEqual(febRes.newPaints, ['ruby']);
  assert.deepEqual(ovFeb5.unlockedPaints, ['gold_metallic', 'carbon', 'ruby']);

  const tokJan6 = await session(env, 'google_p5');
  const ovJan6 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokJan6), env)).json();
  const res6 = ovJan6.pendingResults.find(r => r.kind === 'season');
  assert.ok(res6 && res6.rank === 6);
  assert.equal(res6.premiumDays, 0);
  assert.equal(res6.badge, null);
  assert.deepEqual(ovJan6.unlockedPaints, []);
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

test('mid-week month soft-reset migrates transition week cohort to tier 4 without reversion', async t => {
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

  // Earn 250 pts on Nov 30 (enters 2026-W49 L5 cohort + 2026-11 season).
  await worker.fetch(request('/api/user/progress/sync', {
    userId: id,
    progress: { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } },
  }, tok), env);
  const ovNov = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok), env)).json();
  assert.equal(ovNov.league.tier, 5);
  assert.equal(ovNov.cohort.league, 5);
  assert.equal(ovNov.weekScore, 250);

  // Move to Tuesday Dec 1, 2026 12:00 MSK (still 2026-W49, new season 2026-12).
  now = Date.parse('2026-12-01T09:00:00Z');
  const tokDec = await session(env, id);
  const ovDec1 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokDec), env)).json();
  assert.equal(ovDec1.league.tier, 4);
  assert.equal(ovDec1.cohort.league, 4);
  assert.equal(ovDec1.weekScore, 250);
  assert.equal(ovDec1.cohort.me.score, 250);
  assert.ok(ovDec1.pendingResults.some(r => r.kind === 'season' && r.oldLeague === 5 && r.newLeague === 4));

  // Add another player and advance to Monday Dec 7 (2026-W50): user settles from tier 4 cohort cleanly.
  const other = 'google_p4';
  await env.INSTALLS.put('user:' + other, JSON.stringify(identity(other)));
  const tokOther = await session(env, other);
  await worker.fetch(request('/api/user/progress/sync', { userId: other, progress: {} }, tokOther), env);
  now = Date.parse('2026-12-07T09:00:00Z');
  const tokDec7 = await session(env, id);
  const ovDec7 = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokDec7), env)).json();
  assert.equal(ovDec7.league.tier, 4);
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

test('future legacy exam can earn once when eligible on an unchanged upload', async t => {
  let now = Date.parse('2026-12-07T10:00:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  const id = 'google_exam_clock';
  await env.INSTALLS.put('user:' + id, JSON.stringify(identity(id)));
  let token = await session(env, id);
  const exam = completedAt => JSON.stringify({
    ticketNumber: 0, passed: true, wrongAnswers: 0, correctAnswers: 20, completedAt,
  });
  const progress = {
    examResultsAb: [
      exam('2026-12-07T10:00:00.000Z'),
      exam('2026-12-07T13:00:00.000'),
      exam('2026-11-07T10:00:00.000Z'),
      exam('invalid'),
    ],
  };
  async function upload() {
    const response = await worker.fetch(request('/api/user/progress/sync', {userId: id, progress}, token), env);
    assert.equal(response.status, 200);
    return (await response.json()).ratingAwarded;
  }
  assert.equal(await upload(), 400);
  assert.equal(await upload(), 0);
  now += 3 * 3600 * 1000;
  token = await session(env, id);
  assert.equal(await upload(), 400);
  assert.equal(await upload(), 0);
  progress.ticketProgressAb = {'1': {answeredAt: now, totalAnswered: 20, correctAnswers: 18}};
  assert.equal(await upload(), 120);
  assert.equal(await upload(), 0);
  progress.ticketProgressAb['1'] = {answeredAt: now + 1, totalAnswered: 20, correctAnswers: 20};
  assert.equal(await upload(), 130);
  assert.equal(await upload(), 0);
});

test('upgrade from local time to UTC keeps the latest answer, exam credit and reset', async t => {
  const now = Date.parse('2026-12-30T12:03:00Z');
  t.mock.method(Date, 'now', () => now);
  const { env } = fullFixture();
  const userId = 'google_clock_upgrade';
  await env.INSTALLS.put('user:' + userId, JSON.stringify(identity(userId)));
  const token = await session(env, userId);
  async function sync(progress, legacyUtcOffsetMinutes) {
    const response = await worker.fetch(request('/api/user/progress/sync',
      { userId, progress, legacyUtcOffsetMinutes }, token), env);
    assert.equal(response.status, 200);
    return response.json();
  }
  const old = '2026-12-30T15:00:00.000';
  const exam = JSON.stringify({ completedAt: old, ticketNumber: 1, passed: true, wrongAnswers: 0 });
  const saved = {
    questionProgressAb: { q: { answeredAt: old, isCorrect: false }, r: { answeredAt: old } },
    ticketProgressCd: { '5': { answeredAt: old } },
    examResultsAb: [exam],
  };
  assert.equal((await sync(saved)).ratingAwarded, 0);
  const answeredAt = '2026-12-30T12:01:00.000Z';
  const update = { questionProgressAb: { q: { answeredAt, isCorrect: true } } };
  const upgraded = await sync(update, 180);
  assert.equal(upgraded.progress.questionProgressAb.q.answeredAt, answeredAt);
  assert.deepEqual(upgraded.progress.examResultsAb, [exam]);
  assert.equal(upgraded.ratingAwarded, 415);
  assert.equal((await sync(saved, 180)).ratingAwarded, 0);
  const resetAt = Date.parse('2026-12-30T12:02:00.000Z');
  for (const data of [await sync({resetAt}, 180), await sync(saved, 180)]) {
    assert.deepEqual(data.progress.questionProgressAb, {});
    assert.deepEqual(data.progress.ticketProgressCd, {});
    assert.deepEqual(data.progress.examResultsAb, []);
    assert.equal(data.ratingAwarded, 0);
  }
});
