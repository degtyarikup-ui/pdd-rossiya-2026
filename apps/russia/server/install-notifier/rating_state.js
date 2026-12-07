import { durableRequest } from './durable_request.js';
import { gameProfile } from './game_profile.js';
import { extendEntitlement } from './entitlements.js';
import {
  COHORT_SIZE,
  ratingDayKey,
  ratingWeekKey,
  ratingWeekBounds,
  ratingSeasonKey,
  ratingSeasonBounds,
  previousSeasonKey,
  cohortZones,
  weeklyOutcomeRewards,
  softResetLeague,
  seasonalRewards,
  unlockedGaragePaints,
  initUserRating,
  normalizeDaily,
  awardLearningProgress,
  awardGameRatingPoints,
  dailySummary,
  leagueByTier,
} from './rating_scoring.js';

const SEASON_KV_THROTTLE_MS = 5 * 60 * 1000;
const RESERVED_KEYS = new Set(['__proto__', 'constructor', 'prototype']);

function validUserId(id) {
  return typeof id === 'string' && id.length > 0 && id.length <= 220 && !RESERVED_KEYS.has(id);
}

function sortMembers(members) {
  return Object.entries(members || {})
    .map(([userId, entry]) => ({ userId, ...entry }))
    .sort((a, b) => (b.score || 0) - (a.score || 0) || (a.updatedAt < b.updatedAt ? -1 : a.updatedAt > b.updatedAt ? 1 : a.userId < b.userId ? -1 : 1));
}

function sanitizeProfile(profile) {
  const src = profile && typeof profile === 'object' ? profile : {};
  return {
    name: String(src.name || 'Игрок').trim().slice(0, 40) || 'Игрок',
    isPremium: src.isPremium === true,
    avatarUrl: typeof src.avatarUrl === 'string' && /^https:\/\//i.test(src.avatarUrl) ? src.avatarUrl : null,
  };
}

function publicRow(row, rank, viewerId) {
  return {
    rank,
    name: row.name || 'Игрок',
    score: Math.max(0, Math.trunc(Number(row.score) || 0)),
    league: Number(row.league) || 1,
    isMe: row.userId === viewerId,
    isPremium: row.isPremium === true,
    avatarUrl: row.avatarUrl || null,
  };
}

function parseMeta(key) {
  let m = /^dir:(\d{4}-W\d{2}):([1-6])$/.exec(key);
  if (m) return { kind: 'dir', week: m[1], league: Number(m[2]) };
  m = /^cohort:(\d{4}-W\d{2}):L([1-6]):(\d{4,6})$/.exec(key);
  if (m) return { kind: 'cohort', week: m[1], league: Number(m[2]), seq: Number(m[3]) };
  m = /^season:(\d{4}-\d{2})$/.exec(key);
  if (m) return { kind: 'season', season: m[1] };
  m = /^school:([A-Za-z0-9_-]{1,80})$/.exec(key);
  if (m) return { kind: 'school', groupId: m[1] };
  return null;
}

export class RatingState {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.tail = Promise.resolve();
  }

  serial(fn) {
    const result = this.tail.then(fn);
    this.tail = result.then(() => {}, () => {});
    return result;
  }

  fetch(request) {
    return this.serial(() => this.handle(request));
  }

  async handle(request) {
    const url = new URL(request.url);
    const op = url.pathname.slice(1);
    const body = await request.json().catch(() => ({}));
    const key = String(body.key || '');
    const meta = parseMeta(key);
    if (!meta) return Response.json({ error: 'invalid rating key' }, { status: 400 });

    const savedKey = await this.state.storage.get('key');
    if (savedKey && savedKey !== key) return Response.json({ error: 'wrong object' }, { status: 400 });
    if (!savedKey) await this.state.storage.put('key', key);

    const now = Number.isFinite(body.now) ? Number(body.now) : Date.now();
    if (meta.kind === 'dir') return this.handleDir(meta, op, body);
    if (meta.kind === 'cohort') return this.handleCohort(key, meta, op, body, now);
    if (meta.kind === 'season') return this.handleSeason(key, meta, op, body, now);
    if (meta.kind === 'school') return this.handleSchool(op, body, now);
    return Response.json({ error: 'not found' }, { status: 404 });
  }

  async handleDir(meta, op, body) {
    if (op !== 'allocate') return Response.json({ error: 'not found' }, { status: 404 });
    const userId = body.userId;
    if (!validUserId(userId)) return Response.json({ error: 'invalid userId' }, { status: 400 });
    const doc = (await this.state.storage.get('dir')) || { seq: 1, count: 0, users: {} };
    if (doc.users[userId]) return Response.json({ cohortId: doc.users[userId], existing: true });
    if (doc.count >= COHORT_SIZE) {
      doc.seq += 1;
      doc.count = 0;
    }
    const cohortId = `${meta.week}:L${meta.league}:${String(doc.seq).padStart(4, '0')}`;
    doc.users[userId] = cohortId;
    doc.count += 1;
    await this.state.storage.put('dir', doc);
    return Response.json({ cohortId, existing: false });
  }

  async loadCohort(meta) {
    const bounds = ratingWeekBounds(meta.week);
    const stored = await this.state.storage.get('cohort');
    if (stored) return stored;
    return {
      week: meta.week,
      league: meta.league,
      endMs: bounds ? bounds.endMs : 0,
      endsAt: bounds ? bounds.endsAt : null,
      finalized: false,
      finalizedAt: null,
      members: {},
      results: {},
      claimed: {},
    };
  }

  finalizeCohortInPlace(cohort, now) {
    if (cohort.finalized || !cohort.endMs || now < cohort.endMs) return false;
    const ranked = sortMembers(cohort.members);
    const total = ranked.length;
    const results = {};
    ranked.forEach((row, idx) => {
      const rank = idx + 1;
      results[row.userId] = {
        rank,
        total,
        score: Math.max(0, Math.trunc(Number(row.score) || 0)),
        ...weeklyOutcomeRewards(cohort.league, rank, total, row.score),
      };
    });
    cohort.results = results;
    cohort.finalized = true;
    cohort.finalizedAt = new Date(now).toISOString();
    return true;
  }

  async handleCohort(_key, meta, op, body, now) {
    const cohort = await this.loadCohort(meta);
    if (op === 'award') {
      const userId = body.userId;
      if (!validUserId(userId)) return Response.json({ error: 'invalid userId' }, { status: 400 });
      if (cohort.finalized || (cohort.endMs && now >= cohort.endMs)) return Response.json({ expired: true });
      const opId = typeof body.opId === 'string' && body.opId ? body.opId : null;
      const opKey = 'ops:' + userId;
      const ops = opId ? ((await this.state.storage.get(opKey)) || []) : null;
      if (opId && Array.isArray(ops) && ops.includes(opId)) {
        const ranked = sortMembers(cohort.members);
        const rank = ranked.findIndex(r => r.userId === userId) + 1;
        return Response.json({
          expired: false,
          deduped: true,
          rank,
          total: ranked.length,
          score: cohort.members[userId]?.score || 0,
          zones: cohortZones(meta.league, ranked.length),
        });
      }
      const profile = sanitizeProfile(body.profile);
      const prev = cohort.members[userId] || { score: 0, updatedAt: '' };
      const delta = Math.max(0, Math.trunc(Number(body.delta) || 0));
      const score = prev.score + delta;
      cohort.members[userId] = {
        ...profile,
        league: meta.league,
        score,
        updatedAt: delta > 0 || !prev.updatedAt ? new Date(now).toISOString() : prev.updatedAt,
      };
      if (opId) {
        await this.state.storage.put({
          cohort,
          [opKey]: [...(Array.isArray(ops) ? ops : []), opId].slice(-32),
        });
      } else {
        await this.state.storage.put('cohort', cohort);
      }
      const ranked = sortMembers(cohort.members);
      const rank = ranked.findIndex(r => r.userId === userId) + 1;
      return Response.json({
        expired: false,
        rank,
        total: ranked.length,
        score,
        zones: cohortZones(meta.league, ranked.length),
      });
    }
    if (op === 'refresh-profile') {
      const userId = body.userId;
      if (validUserId(userId) && cohort.members[userId] && !cohort.finalized) {
        cohort.members[userId] = { ...cohort.members[userId], ...sanitizeProfile(body.profile) };
        await this.state.storage.put('cohort', cohort);
      }
      return Response.json({ ok: true });
    }
    if (op === 'read') {
      const changed = this.finalizeCohortInPlace(cohort, now);
      if (changed) await this.state.storage.put('cohort', cohort);
      const ranked = sortMembers(cohort.members);
      const viewerId = body.userId || '';
      const meIndex = viewerId ? ranked.findIndex(r => r.userId === viewerId) : -1;
      const top = ranked.map((r, i) => publicRow({ ...r, league: meta.league }, i + 1, viewerId));
      return Response.json({
        week: cohort.week,
        league: cohort.league,
        endsAt: cohort.endsAt,
        total: ranked.length,
        finalized: cohort.finalized,
        zones: cohortZones(cohort.league, ranked.length),
        top,
        me: meIndex >= 0 ? top[meIndex] : null,
      });
    }
    if (op === 'claim') {
      const userId = body.userId;
      if (!validUserId(userId)) return Response.json({ error: 'invalid userId' }, { status: 400 });
      if (cohort.endMs && now < cohort.endMs) return Response.json({ ready: false });
      const changed = this.finalizeCohortInPlace(cohort, Math.max(now, cohort.endMs));
      const res = cohort.results[userId] || null;
      const alreadyClaimed = cohort.claimed[userId] === true;
      if (res && !alreadyClaimed) cohort.claimed[userId] = true;
      if (changed || (res && !alreadyClaimed)) await this.state.storage.put('cohort', cohort);
      if (!res) return Response.json({ ready: true, found: false });
      return Response.json({
        ready: true,
        found: true,
        alreadyClaimed,
        week: cohort.week,
        oldLeague: cohort.league,
        ...res,
      });
    }
    if (op === 'delete') {
      const userId = body.userId;
      if (validUserId(userId)) {
        if (Object.hasOwn(cohort.members, userId)) {
          delete cohort.members[userId];
          delete cohort.results[userId];
          delete cohort.claimed[userId];
          await this.state.storage.put('cohort', cohort);
        }
        await this.state.storage.delete('ops:' + userId);
      }
      return Response.json({ ok: true });
    }
    return Response.json({ error: 'not found' }, { status: 404 });
  }

  async loadSeason(meta) {
    const bounds = ratingSeasonBounds(meta.season);
    const stored = await this.state.storage.get('season');
    if (stored) return stored;
    return {
      season: meta.season,
      endMs: bounds ? bounds.endMs : 0,
      endsAt: bounds ? bounds.endsAt : null,
      finalized: false,
      finalizedAt: null,
      lastKvSyncAt: 0,
      members: {},
      ranks: {},
      claimed: {},
    };
  }

  async syncSeasonKv(seasonDoc, force = false, now = Date.now()) {
    if (!this.env?.INSTALLS) return;
    if (!force && now - (seasonDoc.lastKvSyncAt || 0) < SEASON_KV_THROTTLE_MS) return;
    const ranked = sortMembers(seasonDoc.members);
    const top = ranked.slice(0, 100).map((r, i) => publicRow(r, i + 1, ''));
    const payload = {
      season: seasonDoc.season,
      endsAt: seasonDoc.endsAt,
      total: ranked.length,
      finalized: seasonDoc.finalized,
      top,
      updatedAt: new Date(now).toISOString(),
    };
    await this.env.INSTALLS.put('season_top:' + seasonDoc.season, JSON.stringify(payload));
    seasonDoc.lastKvSyncAt = now;
  }

  async finalizeSeasonInPlace(seasonDoc, now) {
    if (seasonDoc.finalized || !seasonDoc.endMs || now < seasonDoc.endMs) return false;
    const ranked = sortMembers(seasonDoc.members);
    const ranks = {};
    ranked.forEach((row, idx) => {
      ranks[row.userId] = {
        rank: idx + 1,
        score: Math.max(0, Math.trunc(Number(row.score) || 0)),
        league: Number(row.league) || 1,
      };
    });
    seasonDoc.ranks = ranks;
    seasonDoc.finalized = true;
    seasonDoc.finalizedAt = new Date(now).toISOString();
    await this.syncSeasonKv(seasonDoc, true, now);
    if (this.env?.INSTALLS) {
      const top100 = ranked.slice(0, 100).map((r, i) => publicRow(r, i + 1, ''));
      const archive = {
        season: seasonDoc.season,
        total: ranked.length,
        finalizedAt: seasonDoc.finalizedAt,
        top: top100,
      };
      await this.env.INSTALLS.put('season_archive:' + seasonDoc.season, JSON.stringify(archive));
      let hof = [];
      try {
        const raw = await this.env.INSTALLS.get('hall_of_fame');
        const parsed = raw ? JSON.parse(raw) : [];
        if (Array.isArray(parsed)) hof = parsed.filter(item => item && item.season !== seasonDoc.season);
      } catch (_) {}
      hof.unshift({
        season: seasonDoc.season,
        total: ranked.length,
        podium: top100.slice(0, 3),
      });
      hof.sort((a, b) => String(b?.season || '').localeCompare(String(a?.season || '')));
      await this.env.INSTALLS.put('hall_of_fame', JSON.stringify(hof.slice(0, 12)));
    }
    return true;
  }

  async handleSeason(_key, meta, op, body, now) {
    const seasonDoc = await this.loadSeason(meta);
    if (op === 'award') {
      const userId = body.userId;
      if (!validUserId(userId)) return Response.json({ error: 'invalid userId' }, { status: 400 });
      if (seasonDoc.finalized || (seasonDoc.endMs && now >= seasonDoc.endMs)) return Response.json({ expired: true });
      const opId = typeof body.opId === 'string' && body.opId ? body.opId : null;
      const opKey = 'ops:' + userId;
      const ops = opId ? ((await this.state.storage.get(opKey)) || []) : null;
      if (opId && Array.isArray(ops) && ops.includes(opId)) {
        return Response.json({ expired: false, deduped: true, score: seasonDoc.members[userId]?.score || 0 });
      }
      const profile = sanitizeProfile(body.profile);
      const prev = seasonDoc.members[userId] || { score: 0, updatedAt: '' };
      const delta = Math.max(0, Math.trunc(Number(body.delta) || 0));
      const score = prev.score + delta;
      seasonDoc.members[userId] = {
        ...profile,
        league: Number(body.league) || prev.league || 1,
        score,
        updatedAt: delta > 0 || !prev.updatedAt ? new Date(now).toISOString() : prev.updatedAt,
      };
      if (!(await this.state.storage.getAlarm?.())) {
        await this.state.storage.setAlarm?.(now + SEASON_KV_THROTTLE_MS);
      }
      if (opId) {
        await this.state.storage.put({
          season: seasonDoc,
          [opKey]: [...(Array.isArray(ops) ? ops : []), opId].slice(-32),
        });
      } else {
        await this.state.storage.put('season', seasonDoc);
      }
      return Response.json({ expired: false, score });
    }
    if (op === 'refresh-profile') {
      const userId = body.userId;
      if (validUserId(userId) && seasonDoc.members[userId] && !seasonDoc.finalized) {
        seasonDoc.members[userId] = {
          ...seasonDoc.members[userId],
          ...sanitizeProfile(body.profile),
          ...(body.league ? { league: Number(body.league) } : {}),
        };
        await this.state.storage.put('season', seasonDoc);
      }
      return Response.json({ ok: true });
    }
    if (op === 'read') {
      const changed = await this.finalizeSeasonInPlace(seasonDoc, now);
      if (changed) await this.state.storage.put('season', seasonDoc);
      const ranked = sortMembers(seasonDoc.members);
      const viewerId = body.userId || '';
      const meIndex = viewerId ? ranked.findIndex(r => r.userId === viewerId) : -1;
      const top = ranked.slice(0, 100).map((r, i) => publicRow(r, i + 1, viewerId));
      const me = meIndex < 0 ? null : meIndex < top.length ? { ...top[meIndex] } : publicRow(ranked[meIndex], meIndex + 1, viewerId);
      return Response.json({
        season: seasonDoc.season,
        endsAt: seasonDoc.endsAt,
        total: ranked.length,
        finalized: seasonDoc.finalized,
        top,
        me,
      });
    }
    if (op === 'finalize') {
      const changed = await this.finalizeSeasonInPlace(seasonDoc, now);
      if (changed) await this.state.storage.put('season', seasonDoc);
      return Response.json({ ok: true, season: seasonDoc.season, finalized: seasonDoc.finalized, total: Object.keys(seasonDoc.members).length });
    }
    if (op === 'claim') {
      const userId = body.userId;
      if (!validUserId(userId)) return Response.json({ error: 'invalid userId' }, { status: 400 });
      if (seasonDoc.endMs && now < seasonDoc.endMs) return Response.json({ ready: false });
      const changed = await this.finalizeSeasonInPlace(seasonDoc, Math.max(now, seasonDoc.endMs));
      const entry = seasonDoc.ranks[userId] || null;
      const alreadyClaimed = seasonDoc.claimed[userId] === true;
      if (entry && !alreadyClaimed) seasonDoc.claimed[userId] = true;
      if (changed || (entry && !alreadyClaimed)) await this.state.storage.put('season', seasonDoc);
      if (!entry) return Response.json({ ready: true, found: false });
      return Response.json({
        ready: true,
        found: true,
        alreadyClaimed,
        season: seasonDoc.season,
        rank: entry.rank,
        total: Object.keys(seasonDoc.ranks).length,
        score: entry.score,
        ...seasonalRewards(entry.rank),
      });
    }
    if (op === 'delete') {
      const userId = body.userId;
      if (validUserId(userId)) {
        if (Object.hasOwn(seasonDoc.members, userId)) {
          delete seasonDoc.members[userId];
          delete seasonDoc.ranks[userId];
          delete seasonDoc.claimed[userId];
          await this.state.storage.put('season', seasonDoc);
        }
        await this.state.storage.delete('ops:' + userId);
      }
      return Response.json({ ok: true });
    }
    return Response.json({ error: 'not found' }, { status: 404 });
  }

  async handleSchool(op, body, now) {
    const doc = (await this.state.storage.get('school')) || { members: {} };
    if (op === 'upsert') {
      const userId = body.userId;
      if (!validUserId(userId)) return Response.json({ error: 'invalid userId' }, { status: 400 });
      const prev = doc.members[userId] || {};
      const profile = sanitizeProfile(body.profile);
      doc.members[userId] = {
        ...profile,
        league: Number(body.league) || prev.league || 1,
        week: body.week || prev.week || null,
        weekScore: body.week ? Math.max(0, Math.trunc(Number(body.weekScore) || 0)) : (prev.weekScore || 0),
        season: body.season || prev.season || null,
        seasonScore: body.season ? Math.max(0, Math.trunc(Number(body.seasonScore) || 0)) : (prev.seasonScore || 0),
        updatedAt: new Date(now).toISOString(),
      };
      await this.state.storage.put('school', doc);
      return Response.json({ ok: true });
    }
    if (op === 'read') {
      const week = body.week || ratingWeekKey(now);
      const season = body.season || ratingSeasonKey(now);
      const mode = body.mode === 'season' ? 'season' : 'week';
      const viewerId = body.userId || '';
      const rows = Object.entries(doc.members)
        .map(([userId, m]) => ({
          userId,
          name: m.name || 'Игрок',
          avatarUrl: m.avatarUrl || null,
          isPremium: m.isPremium === true,
          league: Number(m.league) || 1,
          score: mode === 'season'
            ? (m.season === season ? Math.max(0, Math.trunc(Number(m.seasonScore) || 0)) : 0)
            : (m.week === week ? Math.max(0, Math.trunc(Number(m.weekScore) || 0)) : 0),
          updatedAt: m.updatedAt || '',
        }))
        .sort((a, b) => b.score - a.score || (a.updatedAt < b.updatedAt ? -1 : a.updatedAt > b.updatedAt ? 1 : a.userId < b.userId ? -1 : 1));
      const top = rows.map((r, i) => publicRow(r, i + 1, viewerId));
      const me = viewerId ? top.find(r => r.isMe) || null : null;
      return Response.json({ mode, week, season, total: top.length, top, me });
    }
    if (op === 'delete') {
      const userId = body.userId;
      if (validUserId(userId) && Object.hasOwn(doc.members, userId)) {
        delete doc.members[userId];
        await this.state.storage.put('school', doc);
      }
      return Response.json({ ok: true });
    }
    return Response.json({ error: 'not found' }, { status: 404 });
  }

  async alarm() {
    return this.serial(async () => {
      const key = await this.state.storage.get('key');
      const meta = parseMeta(key || '');
      if (meta?.kind === 'season') {
        const seasonDoc = await this.state.storage.get('season');
        if (seasonDoc) {
          await this.syncSeasonKv(seasonDoc, true, Date.now());
          await this.state.storage.put('season', seasonDoc);
        }
      }
    });
  }
}

export async function ratingRpc(env, key, op, body = {}) {
  if (!env?.RATING) return null;
  const retryableRead = op === 'read';
  const response = await durableRequest(
    env.RATING,
    env.RATING.idFromName(key),
    stub => stub.fetch('https://rating/' + op, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ ...body, key }),
    }),
    { retryableRead, operation: 'rating.' + op }
  );
  if (!response.ok) throw new Error('rating storage unavailable: ' + response.status);
  return response.json();
}

export async function readUserRating(env, userId, { existingProgress = null, now = Date.now() } = {}) {
  const raw = await env.INSTALLS.get('user_rating:' + userId);
  const parsed = raw ? JSON.parse(raw) : null;
  if (parsed) return { rating: initUserRating({ existingRating: parsed, now }), isNew: false };
  let bestRank = null;
  try {
    const rawBest = await env.INSTALLS.get('game_best');
    const bestDoc = rawBest ? JSON.parse(rawBest) : null;
    if (bestDoc && Number.isInteger(bestDoc[userId])) bestRank = bestDoc[userId];
  } catch (_) {}
  return {
    rating: initUserRating({ existingProgress, bestRank, now }),
    isNew: true,
  };
}

export async function saveUserRating(env, userId, rating) {
  await env.INSTALLS.put('user_rating:' + userId, JSON.stringify(rating));
}

function applyFuelBoost(rating, hours, now) {
  if (!hours || hours <= 0) return;
  const base = rating.fuelBoostUntil && Date.parse(rating.fuelBoostUntil) > now
    ? Date.parse(rating.fuelBoostUntil)
    : now;
  rating.fuelBoostUntil = new Date(base + hours * 3600000).toISOString();
}

export async function settleUserPeriods(env, userId, userRecord, rating, now = Date.now()) {
  let ratingChanged = false;
  let userChanged = false;
  const currentWeek = ratingWeekKey(now);
  const currentSeason = ratingSeasonKey(now);
  if (!Array.isArray(rating.settledWeeks)) rating.settledWeeks = [];
  if (!Array.isArray(rating.settledSeasons)) rating.settledSeasons = [];

  let cohortSoftResetApplied = false;

  const settleWeek = async () => {
    if (!rating.activeWeek || rating.activeWeek === currentWeek) return true;
    const bounds = ratingWeekBounds(rating.activeWeek);
    if (bounds && now < bounds.endMs) return true;
    let claimed = null;
    let claimFailed = false;
    if (env.RATING && rating.activeCohort) {
      try {
        claimed = await ratingRpc(env, 'cohort:' + rating.activeCohort, 'claim', { userId, now });
      } catch (_) {
        claimFailed = true;
      }
    }
    if (claimFailed || (claimed && claimed.ready === false)) return false;
    const weekKey = rating.activeWeek;
    const alreadySettled = rating.settledWeeks.includes(weekKey);
    if (claimed?.found && !alreadySettled) {
      const oldLeague = rating.league;
      const outcome = claimed.outcome || 'stayed';
      const nextLeague = cohortSoftResetApplied
        ? (outcome === 'promoted'
            ? Math.min(6, oldLeague + 1)
            : outcome === 'demoted'
            ? Math.max(1, oldLeague - 1)
            : oldLeague)
        : (claimed.newLeague || oldLeague);
      rating.league = nextLeague;
      rating.peakLeague = Math.max(rating.peakLeague, nextLeague);
      if (claimed.medal === 'gold') rating.medals.gold += 1;
      else if (claimed.medal === 'silver') rating.medals.silver += 1;
      else if (claimed.medal === 'bronze') rating.medals.bronze += 1;
      if (claimed.fuelBoostHours > 0) applyFuelBoost(rating, claimed.fuelBoostHours, now);
      if (claimed.premiumDays > 0 && userRecord) {
        extendEntitlement(userRecord, 'rating_reward', claimed.premiumDays, now);
        userChanged = true;
      }
      const resultId = `week:${weekKey}`;
      if (!rating.pendingResults.some(item => item?.id === resultId)) {
        rating.pendingResults.push({
          id: resultId,
          kind: 'week',
          week: weekKey,
          oldLeague,
          newLeague: nextLeague,
          outcome,
          rank: claimed.rank,
          total: claimed.total,
          score: claimed.score,
          medal: claimed.medal || null,
          fuelBoostHours: claimed.fuelBoostHours || 0,
          premiumDays: claimed.premiumDays || 0,
          unlockedPaints: unlockedGaragePaints(rating.peakLeague, rating.bestSeasonRank),
        });
      }
    }
    if (!alreadySettled) rating.settledWeeks = [...rating.settledWeeks, weekKey].slice(-12);
    rating.activeWeek = null;
    rating.activeCohort = null;
    rating.weekScore = 0;
    ratingChanged = true;
    return true;
  };

  const settleSeason = async () => {
    if (!rating.activeSeason || rating.activeSeason === currentSeason) return true;
    const sBounds = ratingSeasonBounds(rating.activeSeason);
    if (sBounds && now < sBounds.endMs) return true;
    let claimed = null;
    let claimFailed = false;
    if (env.RATING) {
      try {
        claimed = await ratingRpc(env, 'season:' + rating.activeSeason, 'claim', { userId, now });
      } catch (_) {
        claimFailed = true;
      }
    }
    if (claimFailed || (claimed && claimed.ready === false)) return false;
    const seasonKey = rating.activeSeason;
    const alreadySettled = rating.settledSeasons.includes(seasonKey);
    if (!alreadySettled) {
      const oldLeague = rating.league;
      const resetLeague = softResetLeague(oldLeague);
      if (resetLeague !== oldLeague && rating.activeCohort) {
        if (rating.activeWeek === currentWeek) {
          const cohortMeta = parseMeta('cohort:' + rating.activeCohort);
          if (cohortMeta && cohortMeta.league !== resetLeague) {
            const oldCohort = rating.activeCohort;
            if (rating.weekScore > 0 && env.RATING) {
              let migrated = false;
              try {
                const alloc = await ratingRpc(env, `dir:${currentWeek}:${resetLeague}`, 'allocate', { userId, now });
                const migrateProfile = {
                  name: userRecord?.name || 'Игрок',
                  ...gameProfile(userRecord, now),
                };
                const moveRes = await ratingRpc(env, 'cohort:' + alloc.cohortId, 'award', {
                  userId,
                  profile: migrateProfile,
                  delta: rating.weekScore,
                  opId: `softreset:${seasonKey}:${oldCohort}`,
                  now,
                });
                if (moveRes && !moveRes.expired) {
                  rating.activeCohort = alloc.cohortId;
                  migrated = true;
                }
              } catch (_) {
                return false;
              }
              if (migrated) {
                await ratingRpc(env, 'cohort:' + oldCohort, 'delete', { userId, now }).catch(() => {});
              }
            } else {
              rating.activeCohort = null;
              if (env.RATING) {
                await ratingRpc(env, 'cohort:' + oldCohort, 'delete', { userId, now }).catch(() => {});
              }
            }
          }
        } else if (rating.activeWeek && sBounds) {
          const awBounds = ratingWeekBounds(rating.activeWeek);
          if (awBounds && awBounds.startMs < sBounds.endMs && awBounds.endMs > sBounds.endMs) {
            cohortSoftResetApplied = true;
          }
        }
      }
      rating.league = resetLeague;
      const resultId = `season:${seasonKey}`;
      if (claimed?.found) {
        if (claimed.rank > 0 && (!rating.bestSeasonRank || claimed.rank < rating.bestSeasonRank)) {
          rating.bestSeasonRank = claimed.rank;
        }
        if (claimed.premiumDays > 0 && userRecord) {
          extendEntitlement(userRecord, 'rating_reward', claimed.premiumDays, now);
          userChanged = true;
        }
        if (!rating.seasonHistory.some(item => item?.season === seasonKey)) {
          rating.seasonHistory.push({
            season: seasonKey,
            rank: claimed.rank,
            total: claimed.total,
            score: claimed.score,
            badge: claimed.badge || null,
          });
          if (rating.seasonHistory.length > 24) rating.seasonHistory = rating.seasonHistory.slice(-24);
        }
        if (!rating.pendingResults.some(item => item?.id === resultId)) {
          rating.pendingResults.push({
            id: resultId,
            kind: 'season',
            season: seasonKey,
            rank: claimed.rank,
            total: claimed.total,
            score: claimed.score,
            badge: claimed.badge || null,
            premiumDays: claimed.premiumDays || 0,
            oldLeague,
            newLeague: resetLeague,
            unlockedPaints: unlockedGaragePaints(rating.peakLeague, rating.bestSeasonRank),
          });
        }
      } else if (oldLeague !== resetLeague && !rating.pendingResults.some(item => item?.id === resultId)) {
        rating.pendingResults.push({
          id: resultId,
          kind: 'season',
          season: seasonKey,
          rank: null,
          total: 0,
          score: 0,
          badge: null,
          premiumDays: 0,
          oldLeague,
          newLeague: resetLeague,
          unlockedPaints: unlockedGaragePaints(rating.peakLeague, rating.bestSeasonRank),
        });
      }
      if (rating.pendingResults.length > 10) rating.pendingResults = rating.pendingResults.slice(-10);
      rating.settledSeasons = [...rating.settledSeasons, seasonKey].slice(-24);
    }
    rating.activeSeason = null;
    rating.seasonScore = 0;
    ratingChanged = true;
    return true;
  };

  const wBounds = rating.activeWeek && rating.activeWeek !== currentWeek
    ? ratingWeekBounds(rating.activeWeek)
    : null;
  const sBounds = rating.activeSeason && rating.activeSeason !== currentSeason
    ? ratingSeasonBounds(rating.activeSeason)
    : null;
  const weekExpired = Boolean(rating.activeWeek && rating.activeWeek !== currentWeek && (!wBounds || now >= wBounds.endMs));
  const seasonExpired = Boolean(rating.activeSeason && rating.activeSeason !== currentSeason && (!sBounds || now >= sBounds.endMs));
  const settleSeasonFirst = weekExpired && seasonExpired && sBounds && wBounds && sBounds.endMs <= wBounds.endMs;

  if (settleSeasonFirst) {
    if (await settleSeason()) {
      await settleWeek();
    }
  } else {
    if (await settleWeek()) {
      await settleSeason();
    }
  }

  return { ratingChanged, userChanged };
}

export async function dispatchRatingAward(env, userId, userRecord, rating, awarded, now = Date.now(), { opId } = {}) {
  if (!env?.RATING || awarded <= 0) return null;
  const awardOpId = opId || crypto.randomUUID();
  const currentWeek = ratingWeekKey(now);
  const currentSeason = ratingSeasonKey(now);
  const profile = {
    name: userRecord?.name || 'Игрок',
    ...gameProfile(userRecord, now),
  };

  const cohortMeta = rating.activeCohort ? parseMeta('cohort:' + rating.activeCohort) : null;
  if (!cohortMeta || cohortMeta.week !== currentWeek || cohortMeta.league !== rating.league || rating.activeWeek !== currentWeek) {
    const alloc = await ratingRpc(env, `dir:${currentWeek}:${rating.league}`, 'allocate', { userId, now });
    rating.activeWeek = currentWeek;
    rating.activeCohort = alloc.cohortId;
  }
  rating.activeSeason = currentSeason;

  const cohortRes = await ratingRpc(env, 'cohort:' + rating.activeCohort, 'award', {
    userId, profile, delta: awarded, opId: awardOpId, now,
  });
  if (cohortRes?.expired) return null;
  if (Number.isFinite(cohortRes?.score)) rating.weekScore = cohortRes.score;

  const seasonRes = await ratingRpc(env, 'season:' + currentSeason, 'award', {
    userId, profile, league: rating.league, delta: awarded, opId: awardOpId, now,
  });
  if (seasonRes && !seasonRes.expired && Number.isFinite(seasonRes.score)) {
    rating.seasonScore = seasonRes.score;
  }

  if (rating.schoolGroupId) {
    await ratingRpc(env, 'school:' + rating.schoolGroupId, 'upsert', {
      userId,
      profile,
      league: rating.league,
      week: currentWeek,
      weekScore: rating.weekScore,
      season: currentSeason,
      seasonScore: rating.seasonScore,
      now,
    }).catch(() => {});
  }

  return {
    week: currentWeek,
    season: currentSeason,
    league: rating.league,
    cohortRank: cohortRes?.rank ?? null,
    cohortTotal: cohortRes?.total ?? null,
    weekScore: rating.weekScore,
    seasonScore: rating.seasonScore,
  };
}

export async function closeFinishedRatingSeasons(env, now = Date.now()) {
  if (!env?.RATING || !env?.INSTALLS) return false;
  const prev = previousSeasonKey(ratingSeasonKey(now));
  if (!prev) return false;
  const marker = 'season_final:' + prev;
  if (await env.INSTALLS.get(marker)) return false;
  const bounds = ratingSeasonBounds(prev);
  if (!bounds || now < bounds.endMs) return false;
  const result = await ratingRpc(env, 'season:' + prev, 'finalize', { now });
  if (result?.finalized) {
    await env.INSTALLS.put(marker, JSON.stringify({ season: prev, total: result.total, finalizedAt: new Date(now).toISOString() }));
    return true;
  }
  return false;
}

export async function deleteUserFromRating(env, userId, rating) {
  if (!env?.RATING || !rating) return;
  const tasks = [];
  if (rating.activeCohort) tasks.push(ratingRpc(env, 'cohort:' + rating.activeCohort, 'delete', { userId }).catch(() => {}));
  if (rating.activeSeason) tasks.push(ratingRpc(env, 'season:' + rating.activeSeason, 'delete', { userId }).catch(() => {}));
  if (rating.schoolGroupId) tasks.push(ratingRpc(env, 'school:' + rating.schoolGroupId, 'delete', { userId }).catch(() => {}));
  await Promise.all(tasks);
}

export function buildRatingOverviewPayload({ rating, cohort, schoolGroup, now = Date.now() }) {
  const currentWeek = ratingWeekKey(now);
  const currentSeason = ratingSeasonKey(now);
  const wBounds = ratingWeekBounds(currentWeek);
  const sBounds = ratingSeasonBounds(currentSeason);
  const cfg = leagueByTier(rating.league);
  return {
    ok: true,
    week: currentWeek,
    weekEndsAt: wBounds?.endsAt || null,
    season: currentSeason,
    seasonEndsAt: sBounds?.endsAt || null,
    league: {
      tier: cfg.tier,
      id: cfg.id,
      name: cfg.name,
      metal: cfg.metal,
      safe: cfg.safe,
    },
    peakLeague: rating.peakLeague,
    bestSeasonRank: rating.bestSeasonRank,
    weekScore: rating.activeWeek === currentWeek ? rating.weekScore : 0,
    seasonScore: rating.activeSeason === currentSeason ? rating.seasonScore : 0,
    medals: rating.medals,
    unlockedPaints: unlockedGaragePaints(rating.peakLeague, rating.bestSeasonRank),
    fuelBoostUntil: rating.fuelBoostUntil && Date.parse(rating.fuelBoostUntil) > now ? rating.fuelBoostUntil : null,
    daily: dailySummary({ ...rating, daily: normalizeDaily(rating.daily, ratingDayKey(now)) }),
    cohort: cohort || {
      week: currentWeek,
      league: cfg.tier,
      endsAt: wBounds?.endsAt || null,
      total: 0,
      finalized: false,
      zones: { promoteCount: 0, demoteCount: 0 },
      top: [],
      me: null,
    },
    schoolGroup: schoolGroup || null,
    seasonHistory: rating.seasonHistory || [],
    pendingResults: rating.pendingResults || [],
  };
}
