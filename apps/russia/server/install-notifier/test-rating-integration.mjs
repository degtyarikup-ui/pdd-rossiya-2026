import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.js';
import { fixture, identity, request, session } from './fixture-account.mjs';
import { accountRead } from './account_state.js';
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

  // Advance to next week: cohort 1 finalizes, user 1 gets promoted to Водитель (tier 2) + 24h fuel boost!
  const w1 = ratingWeekKey(now);
  now = ratingWeekBounds(w1).endMs + 60000;
  const tok1W2 = await session(env, tokens[0].id);
  const ov1Next = await (await worker.fetch(request('/api/user/rating/overview', undefined, tok1W2), env)).json();
  assert.equal(ov1Next.league.tier, 2);
  assert.equal(ov1Next.pendingResults.length, 1);
  assert.equal(ov1Next.pendingResults[0].outcome, 'promoted');
  assert.ok(ov1Next.fuelBoostUntil);

  // Acknowledge pending results.
  const ack = await (await worker.fetch(request('/api/user/rating/ack', { ids: [ov1Next.pendingResults[0].id] }, tok1W2), env)).json();
  assert.equal(ack.pendingResults.length, 0);
});

test('monthly season archive, soft reset, and Premium reward extension preserve paid store expiry', async t => {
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
  // Seed 4 more active players and play a game run for id.
  for (let i = 1; i <= 4; i++) {
    const pid = 'google_p' + i;
    await env.INSTALLS.put('user:' + pid, JSON.stringify(identity(pid)));
    const ptok = await session(env, pid);
    await worker.fetch(request('/api/user/progress/sync', {
      userId: pid,
      progress: { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } },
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

  // Claiming season triggers 7-day Premium top-3 reward extending AFTER storeExpiry.
  const tokJan = await session(env, id);
  const ovJan = await (await worker.fetch(request('/api/user/rating/overview', undefined, tokJan), env)).json();
  assert.ok(ovJan.pendingResults.some(r => r.kind === 'season' && r.rank === 1 && r.premiumDays === 7));
  const userAfter = JSON.parse(await accountRead(env, id, 'user:' + id));
  assert.ok(userAfter.entitlements.rating_reward);
  assert.ok(Date.parse(userAfter.entitlements.rating_reward.expiresAt) > Date.parse(storeExpiry));
  assert.equal(userAfter.premiumSource, 'rating_reward');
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
