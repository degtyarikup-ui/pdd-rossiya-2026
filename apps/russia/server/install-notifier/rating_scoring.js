// Модуль расчёта единого рейтинга (Лиги + Сезоны + Игры + Учёба).
// Чистая логика без прямого I/O: используется внутри AccountState и в тестах.
// Все календарные границы (день, ISO-неделя, месяц сезона) считаются по МСК (UTC+3).

export const MSK_OFFSET_MS = 3 * 3600 * 1000;
export const COHORT_SIZE = 30;
export const MIN_COHORT_DEMOTE = 10;
export const MIN_COHORT_PROMOTE = 3;
export const MIN_COHORT_REWARDS = 5;

export const GAME_DAILY_CAP = 2500;
export const STUDY_DAILY_CAP = 2500;
export const MISTAKE_DAILY_LIMIT = 10;
export const MARATHON_DAILY_CAP = 300;
export const COMBO_DAY_BONUS = 150;
export const STREAK_STEP_BONUS = 15;
export const STREAK_MAX_STEPS = 10;
export const MAX_EXAM_AGE_MS = 36 * 3600 * 1000;
export const MISTAKE_COOLDOWN_MS = 24 * 3600 * 1000;

export const LEAGUES = Object.freeze([
  Object.freeze({ tier: 1, id: 'cadet', name: 'Курсант', metal: 'bronze', promoteTop: 10, demoteBottom: 0, safe: true }),
  Object.freeze({ tier: 2, id: 'driver', name: 'Водитель', metal: 'silver', promoteTop: 8, demoteBottom: 0, safe: true }),
  Object.freeze({ tier: 3, id: 'confident', name: 'Уверенный', metal: 'gold', promoteTop: 6, demoteBottom: 5, safe: false }),
  Object.freeze({ tier: 4, id: 'pro', name: 'Профи', metal: 'platinum', promoteTop: 5, demoteBottom: 5, safe: false }),
  Object.freeze({ tier: 5, id: 'instructor', name: 'Инструктор', metal: 'emerald', promoteTop: 3, demoteBottom: 6, safe: false }),
  Object.freeze({ tier: 6, id: 'legend', name: 'Легенда ПДД', metal: 'ruby', promoteTop: 0, demoteBottom: 7, safe: false }),
]);

export const GAME_MODE_MULTIPLIERS = Object.freeze({
  city: 1.0,
  crossroads: 1.0,
  violator: 1.0,
  parking: 1.0,
  regulator: 0.85,
  signs: 0.6,
  road_signs: 0.6,
});

const RUN_SLOT_MULTIPLIERS = [
  { upTo: 4, factor: 1.0 },
  { upTo: 8, factor: 0.5 },
  { upTo: 12, factor: 0.2 },
];

const EXAM_SLOT_MULTIPLIERS = [
  { upTo: 2, factor: 1.0 },
  { upTo: 3, factor: 0.25 },
];

const FUEL_REWARDS = Object.freeze({
  1: { first: 24, podium: 12 },
  2: { first: 24, podium: 12 },
  3: { first: 48, podium: 24 },
  4: { first: 0, podium: 48 },
});

const PREMIUM_WEEK_REWARDS = Object.freeze({
  4: { first: 1, podium: 0 },
  5: { first: 2, podium: 1 },
  6: { first: 3, podium: 2 },
});

export function leagueByTier(tier) {
  const index = Math.max(1, Math.min(LEAGUES.length, Math.trunc(Number(tier) || 1))) - 1;
  return LEAGUES[index];
}

function whole(value, max = Number.MAX_SAFE_INTEGER) {
  const num = Number(value);
  return Number.isFinite(num) ? Math.max(0, Math.min(max, Math.trunc(num))) : 0;
}

function parseStamp(value) {
  if (typeof value === 'number' && Number.isFinite(value)) return Math.max(0, Math.trunc(value));
  if (typeof value === 'string' && value) {
    const ms = Date.parse(value);
    if (Number.isFinite(ms)) return Math.max(0, ms);
  }
  return 0;
}

export function ratingDayKey(now = Date.now()) {
  return new Date(Number(now) + MSK_OFFSET_MS).toISOString().slice(0, 10);
}

export function ratingWeekKey(now = Date.now()) {
  const d = new Date(Number(now) + MSK_OFFSET_MS);
  const day = (d.getUTCDay() + 6) % 7;
  const thursday = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate() - day + 3));
  const yearStart = new Date(Date.UTC(thursday.getUTCFullYear(), 0, 1));
  const week = Math.ceil(((thursday - yearStart) / 86400000 + 1) / 7);
  return thursday.getUTCFullYear() + '-W' + String(week).padStart(2, '0');
}

export function ratingWeekBounds(weekKey) {
  const match = /^(\d{4})-W(\d{2})$/.exec(String(weekKey || ''));
  if (!match) return null;
  const year = Number(match[1]);
  const week = Number(match[2]);
  if (week < 1 || week > 53) return null;
  // ISO week 1 always contains January 4.
  const jan4 = new Date(Date.UTC(year, 0, 4));
  const jan4Day = (jan4.getUTCDay() + 6) % 7;
  const week1MondayUtc = Date.UTC(year, 0, 4 - jan4Day);
  const startMs = week1MondayUtc + (week - 1) * 7 * 86400000 - MSK_OFFSET_MS;
  const endMs = startMs + 7 * 86400000;
  if (ratingWeekKey(startMs) !== weekKey) return null;
  return { startMs, endMs, endsAt: new Date(endMs).toISOString() };
}

export function previousWeekKey(weekKey) {
  const bounds = ratingWeekBounds(weekKey);
  return bounds ? ratingWeekKey(bounds.startMs - 86400000) : null;
}

export function ratingSeasonKey(now = Date.now()) {
  return new Date(Number(now) + MSK_OFFSET_MS).toISOString().slice(0, 7);
}

export function ratingSeasonBounds(seasonKey) {
  const match = /^(\d{4})-(\d{2})$/.exec(String(seasonKey || ''));
  if (!match) return null;
  const year = Number(match[1]);
  const month = Number(match[2]);
  if (month < 1 || month > 12) return null;
  const startMs = Date.UTC(year, month - 1, 1) - MSK_OFFSET_MS;
  const endMs = Date.UTC(year, month, 1) - MSK_OFFSET_MS;
  return { startMs, endMs, endsAt: new Date(endMs).toISOString() };
}

export function previousSeasonKey(seasonKey) {
  const match = /^(\d{4})-(\d{2})$/.exec(String(seasonKey || ''));
  if (!match) return null;
  let year = Number(match[1]);
  let month = Number(match[2]) - 1;
  if (month === 0) { year -= 1; month = 12; }
  return `${year}-${String(month).padStart(2, '0')}`;
}

export function streakMultiplier(streakDays) {
  const days = whole(streakDays);
  if (days >= 14) return 1.3;
  if (days >= 7) return 1.2;
  if (days >= 3) return 1.1;
  return 1.0;
}

export function gameModeMultiplier(mode) {
  if (typeof mode !== 'string') return 0.85;
  const key = mode.trim().toLowerCase();
  return Object.hasOwn(GAME_MODE_MULTIPLIERS, key) ? GAME_MODE_MULTIPLIERS[key] : 0.85;
}

export function runSlotMultiplier(slotNumber) {
  const slot = whole(slotNumber);
  for (const tier of RUN_SLOT_MULTIPLIERS) {
    if (slot <= tier.upTo) return tier.factor;
  }
  return 0;
}

export function examSlotMultiplier(slotNumber) {
  const slot = whole(slotNumber);
  for (const tier of EXAM_SLOT_MULTIPLIERS) {
    if (slot <= tier.upTo) return tier.factor;
  }
  return 0;
}

export function cohortZones(leagueTier, totalPlayers) {
  const cfg = leagueByTier(leagueTier);
  const count = whole(totalPlayers);
  if (count <= 0) return { promoteCount: 0, demoteCount: 0 };
  let promoteCount = 0;
  if (cfg.promoteTop > 0 && count >= MIN_COHORT_PROMOTE) {
    promoteCount = count >= COHORT_SIZE
      ? cfg.promoteTop
      : Math.max(1, Math.round(cfg.promoteTop * count / COHORT_SIZE));
    promoteCount = Math.min(promoteCount, Math.max(1, count - 1));
  }
  let demoteCount = 0;
  if (!cfg.safe && cfg.demoteBottom > 0 && count >= MIN_COHORT_DEMOTE) {
    demoteCount = count >= COHORT_SIZE
      ? cfg.demoteBottom
      : Math.max(1, Math.round(cfg.demoteBottom * count / COHORT_SIZE));
    demoteCount = Math.min(demoteCount, Math.max(0, count - promoteCount - 1));
  }
  return { promoteCount, demoteCount };
}

export function weeklyOutcomeRewards(leagueTier, rank, totalPlayers, score = 0) {
  const cfg = leagueByTier(leagueTier);
  const count = whole(totalPlayers);
  const place = whole(rank);
  const earned = whole(score);
  if (place < 1 || place > count || earned <= 0) {
    return {
      outcome: 'stayed',
      newLeague: cfg.tier,
      medal: null,
      fuelBoostHours: 0,
      premiumDays: 0,
    };
  }
  const { promoteCount, demoteCount } = cohortZones(cfg.tier, count);
  let outcome = 'stayed';
  let newLeague = cfg.tier;
  if (promoteCount > 0 && place <= promoteCount && cfg.tier < LEAGUES.length) {
    outcome = 'promoted';
    newLeague = cfg.tier + 1;
  } else if (demoteCount > 0 && place > count - demoteCount && cfg.tier > 1) {
    outcome = 'demoted';
    newLeague = cfg.tier - 1;
  }

  let medal = null;
  let fuelBoostHours = 0;
  let premiumDays = 0;
  if (count >= MIN_COHORT_REWARDS && place <= 3) {
    medal = place === 1 ? 'gold' : place === 2 ? 'silver' : 'bronze';
    const fuel = FUEL_REWARDS[cfg.tier];
    if (fuel) fuelBoostHours = place === 1 ? fuel.first : fuel.podium;
    const prem = PREMIUM_WEEK_REWARDS[cfg.tier];
    if (prem) premiumDays = place === 1 ? prem.first : prem.podium;
  }

  return { outcome, newLeague, medal, fuelBoostHours, premiumDays };
}

export function softResetLeague(leagueTier) {
  const tier = leagueByTier(leagueTier).tier;
  if (tier >= 5) return 4;
  return tier;
}

export function seasonalRewards(rank) {
  const place = whole(rank);
  if (place < 1 || place > 100) return { badge: null, premiumDays: 0 };
  if (place <= 3) return { badge: 'top3', premiumDays: 7 };
  if (place <= 10) return { badge: 'top10', premiumDays: 5 };
  return { badge: 'top100', premiumDays: 0 };
}

export function unlockedGaragePaints(peakLeague, bestSeasonRank = null) {
  const peak = whole(peakLeague);
  const bestSeason = bestSeasonRank ? whole(bestSeasonRank) : 0;
  const paints = [];
  if (peak >= 3) paints.push('gold_metallic');
  if (peak >= 4) paints.push('carbon');
  if (peak >= 6 || (bestSeason > 0 && bestSeason <= 100)) paints.push('ruby');
  return paints;
}

function countPassedTickets(progress) {
  if (!progress || typeof progress !== 'object') return 0;
  let passed = 0;
  for (const suffix of ['Ab', 'Cd']) {
    const map = progress['ticketProgress' + suffix];
    if (!map || typeof map !== 'object') continue;
    for (const entry of Object.values(map)) {
      if (entry && whole(entry.totalAnswered) >= 20 && whole(entry.correctAnswers) >= 18) passed++;
    }
  }
  return passed;
}

export function seedLeague({ bestRank = null, progress = null } = {}) {
  const rank = whole(bestRank);
  if (rank >= 1 && rank <= 10) return 3;
  const bestScore = whole(progress?.game?.bestScore);
  if ((rank >= 11 && rank <= 100) || bestScore > 0 || countPassedTickets(progress) >= 10) {
    return 2;
  }
  return 1;
}

function examKey(suffix, exam) {
  const at = String(exam.completedAt ?? exam.date ?? '');
  const ticket = whole(exam.ticketNumber);
  return `${suffix}:${at}:${ticket}`;
}

function parseExams(rawList) {
  if (!Array.isArray(rawList)) return [];
  const out = [];
  for (const raw of rawList) {
    try {
      const obj = typeof raw === 'string' ? JSON.parse(raw) : raw;
      if (obj && typeof obj === 'object') out.push(obj);
    } catch (_) {}
  }
  return out;
}

function extractCreditedFromProgress(progress) {
  const questions = {};
  const tickets = {};
  const exams = {};
  if (progress && typeof progress === 'object') {
    for (const suffix of ['Ab', 'Cd']) {
      const qp = progress['questionProgress' + suffix];
      if (qp && typeof qp === 'object') {
        for (const [qid, rec] of Object.entries(qp)) {
          if (rec && rec.isCorrect === true) questions[`${suffix}:${qid}`] = 1;
        }
      }
      const tp = progress['ticketProgress' + suffix];
      if (tp && typeof tp === 'object') {
        for (const [tid, rec] of Object.entries(tp)) {
          if (!rec || typeof rec !== 'object') continue;
          const total = whole(rec.totalAnswered);
          const correct = whole(rec.correctAnswers);
          if (total >= 20 && correct >= 18) {
            tickets[`${suffix}:${tid}`] = correct >= 20 ? 250 : 120;
          }
        }
      }
      for (const ex of parseExams(progress['examResults' + suffix])) {
        exams[examKey(suffix, ex)] = 1;
      }
    }
  }
  return {
    questions,
    tickets,
    exams,
    marathonBlocks: Math.floor(whole(progress?.achievementStats?.marathonBest) / 20),
    mistakes: {},
    gameOps: [],
  };
}

export function initUserRating({ existingRating = null, existingProgress = null, bestRank = null, now = Date.now() } = {}) {
  const currentWeek = ratingWeekKey(now);
  const currentSeason = ratingSeasonKey(now);
  if (existingRating && typeof existingRating === 'object') {
    const medals = existingRating.medals || {};
    const credited = existingRating.credited || {};
    return {
      version: 1,
      league: leagueByTier(existingRating.league || 1).tier,
      peakLeague: Math.max(leagueByTier(existingRating.league || 1).tier, whole(existingRating.peakLeague, LEAGUES.length)),
      bestSeasonRank: existingRating.bestSeasonRank > 0 ? whole(existingRating.bestSeasonRank) : null,
      activeWeek: typeof existingRating.activeWeek === 'string' ? existingRating.activeWeek : null,
      activeCohort: typeof existingRating.activeCohort === 'string' ? existingRating.activeCohort : null,
      activeSeason: typeof existingRating.activeSeason === 'string' ? existingRating.activeSeason : null,
      weekScore: whole(existingRating.weekScore),
      seasonScore: whole(existingRating.seasonScore),
      settledWeeks: Array.isArray(existingRating.settledWeeks) ? existingRating.settledWeeks.slice(-12) : [],
      settledSeasons: Array.isArray(existingRating.settledSeasons) ? existingRating.settledSeasons.slice(-24) : [],
      medals: {
        gold: whole(medals.gold),
        silver: whole(medals.silver),
        bronze: whole(medals.bronze),
      },
      seasonHistory: Array.isArray(existingRating.seasonHistory) ? existingRating.seasonHistory.slice(-24) : [],
      fuelBoostUntil: typeof existingRating.fuelBoostUntil === 'string' ? existingRating.fuelBoostUntil : null,
      schoolGroupId: typeof existingRating.schoolGroupId === 'string' && existingRating.schoolGroupId ? existingRating.schoolGroupId : null,
      pendingResults: Array.isArray(existingRating.pendingResults) ? existingRating.pendingResults.slice(-10) : [],
      daily: normalizeDaily(existingRating.daily, ratingDayKey(now)),
      credited: {
        questions: { ...(credited.questions || {}) },
        tickets: { ...(credited.tickets || {}) },
        exams: { ...(credited.exams || {}) },
        mistakes: { ...(credited.mistakes || {}) },
        marathonBlocks: whole(credited.marathonBlocks),
        gameOps: Array.isArray(credited.gameOps) ? credited.gameOps.slice(-64) : [],
      },
    };
  }
  const initialLeague = seedLeague({ bestRank, progress: existingProgress });
  return {
    version: 1,
    league: initialLeague,
    peakLeague: initialLeague,
    bestSeasonRank: null,
    activeWeek: null,
    activeCohort: null,
    activeSeason: null,
    weekScore: 0,
    seasonScore: 0,
    settledWeeks: [],
    settledSeasons: [],
    medals: { gold: 0, silver: 0, bronze: 0 },
    seasonHistory: [],
    fuelBoostUntil: null,
    schoolGroupId: null,
    pendingResults: [],
    daily: normalizeDaily(null, ratingDayKey(now)),
    credited: existingProgress ? extractCreditedFromProgress(existingProgress) : {
      questions: {},
      tickets: {},
      exams: {},
      mistakes: {},
      marathonBlocks: 0,
      gameOps: [],
    },
    initializedAtWeek: currentWeek,
    initializedAtSeason: currentSeason,
  };
}

export function normalizeDaily(daily, dayKey) {
  if (!daily || typeof daily !== 'object' || daily.day !== dayKey) {
    return {
      day: dayKey,
      gameRuns: 0,
      runSlots: {},
      gamePoints: 0,
      studyPoints: 0,
      studyQuestions: 0,
      studyQualified: false,
      examsCount: 0,
      mistakeFixes: 0,
      marathonPoints: 0,
      comboDone: false,
      streakBonusDone: false,
      totalPoints: 0,
    };
  }
  return {
    day: dayKey,
    gameRuns: whole(daily.gameRuns),
    runSlots: daily.runSlots && typeof daily.runSlots === 'object' ? { ...daily.runSlots } : {},
    gamePoints: whole(daily.gamePoints),
    studyPoints: whole(daily.studyPoints),
    studyQuestions: whole(daily.studyQuestions),
    studyQualified: daily.studyQualified === true,
    examsCount: whole(daily.examsCount),
    mistakeFixes: whole(daily.mistakeFixes),
    marathonPoints: whole(daily.marathonPoints),
    comboDone: daily.comboDone === true,
    streakBonusDone: daily.streakBonusDone === true,
    totalPoints: whole(daily.totalPoints),
  };
}

function trimCredited(state, now) {
  // Keep mistake cooldowns for 48 hours and exam dedupe entries bounded to 200.
  for (const [key, ts] of Object.entries(state.credited.mistakes)) {
    if (now - whole(ts) > 2 * MISTAKE_COOLDOWN_MS) delete state.credited.mistakes[key];
  }
  const examKeys = Object.keys(state.credited.exams);
  if (examKeys.length > 200) {
    for (const k of examKeys.slice(0, examKeys.length - 200)) delete state.credited.exams[k];
  }
  const slotKeys = Object.keys(state.daily.runSlots);
  if (slotKeys.length > 64) {
    for (const k of slotKeys.slice(0, slotKeys.length - 64)) delete state.daily.runSlots[k];
  }
  if (Array.isArray(state.credited.gameOps) && state.credited.gameOps.length > 64) {
    state.credited.gameOps = state.credited.gameOps.slice(-64);
  }
}

function applyDailyHabitBonuses(state, streakDays) {
  let bonus = 0;
  let comboAwarded = 0;
  let streakAwarded = 0;
  const daily = state.daily;
  const hasActivity = daily.gamePoints > 0 || daily.studyPoints > 0;
  if (hasActivity && !daily.streakBonusDone && whole(streakDays) > 0) {
    streakAwarded = STREAK_STEP_BONUS * Math.min(whole(streakDays), STREAK_MAX_STEPS);
    daily.streakBonusDone = true;
    bonus += streakAwarded;
  }
  const studyGoalMet = daily.studyQualified === true || daily.studyQuestions >= 10;
  if (!daily.comboDone && studyGoalMet && daily.gamePoints > 0) {
    comboAwarded = COMBO_DAY_BONUS;
    daily.comboDone = true;
    bonus += comboAwarded;
  }
  daily.totalPoints += bonus;
  return { bonus, comboAwarded, streakAwarded };
}

export function awardLearningProgress(state, previousProgress, mergedProgress, now = Date.now()) {
  const day = ratingDayKey(now);
  state.daily = normalizeDaily(state.daily, day);
  const prev = previousProgress && typeof previousProgress === 'object' ? previousProgress : {};
  const next = mergedProgress && typeof mergedProgress === 'object' ? mergedProgress : {};
  const streakDays = whole(next.streak?.current);
  const mult = streakMultiplier(streakDays);

  let rawStudy = 0;
  const breakdown = { questions: 0, tickets: 0, mistakes: 0, exams: 0, marathon: 0 };

  for (const suffix of ['Ab', 'Cd']) {
    const prevQ = (prev['questionProgress' + suffix] && typeof prev['questionProgress' + suffix] === 'object')
      ? prev['questionProgress' + suffix] : {};
    const nextQ = (next['questionProgress' + suffix] && typeof next['questionProgress' + suffix] === 'object')
      ? next['questionProgress' + suffix] : {};
    for (const [qid, rec] of Object.entries(nextQ)) {
      if (!rec || typeof rec !== 'object' || rec.isCorrect !== true) continue;
      const key = `${suffix}:${qid}`;
      const wasCorrect = prevQ[qid]?.isCorrect === true;
      if (!state.credited.questions[key]) {
        state.credited.questions[key] = 1;
        state.daily.studyQuestions += 1;
        rawStudy += 15;
        breakdown.questions += 15;
      }
      const hadWrong = whole(rec.wrongAttempts) > 0 || whole(prevQ[qid]?.wrongAttempts) > 0;
      const lastFixAt = whole(state.credited.mistakes[key]);
      if (!wasCorrect && hadWrong && state.daily.mistakeFixes < MISTAKE_DAILY_LIMIT && (now - lastFixAt >= MISTAKE_COOLDOWN_MS)) {
        state.daily.mistakeFixes += 1;
        state.credited.mistakes[key] = now;
        rawStudy += 30;
        breakdown.mistakes += 30;
      }
    }

    const nextT = (next['ticketProgress' + suffix] && typeof next['ticketProgress' + suffix] === 'object')
      ? next['ticketProgress' + suffix] : {};
    for (const [tid, rec] of Object.entries(nextT)) {
      if (!rec || typeof rec !== 'object') continue;
      const total = whole(rec.totalAnswered);
      const correct = whole(rec.correctAnswers);
      if (total < 20 || correct < 18) continue;
      const key = `${suffix}:${tid}`;
      const target = correct >= 20 ? 250 : 120;
      const already = whole(state.credited.tickets[key]);
      if (target > already) {
        const diff = target - already;
        state.credited.tickets[key] = target;
        state.daily.studyQualified = true;
        rawStudy += diff;
        breakdown.tickets += diff;
      }
    }

    for (const ex of parseExams(next['examResults' + suffix])) {
      const key = examKey(suffix, ex);
      if (state.credited.exams[key]) continue;
      state.credited.exams[key] = 1;
      if (ex.passed !== true) continue;
      const stamp = parseStamp(ex.completedAt ?? ex.date);
      if (!stamp || now - stamp > MAX_EXAM_AGE_MS || stamp > now + 5 * 60000) continue;
      state.daily.examsCount += 1;
      const slotFactor = examSlotMultiplier(state.daily.examsCount);
      if (slotFactor <= 0) continue;
      const baseExam = whole(ex.wrongAnswers) === 0 ? 400 : 250;
      const pts = Math.round(baseExam * slotFactor);
      state.daily.studyQualified = true;
      rawStudy += pts;
      breakdown.exams += pts;
    }
  }

  const marathonBlocks = Math.floor(whole(next.achievementStats?.marathonBest) / 20);
  if (marathonBlocks > state.credited.marathonBlocks) {
    const newBlocks = marathonBlocks - state.credited.marathonBlocks;
    state.credited.marathonBlocks = marathonBlocks;
    const room = Math.max(0, MARATHON_DAILY_CAP - state.daily.marathonPoints);
    const pts = Math.min(room, newBlocks * 100);
    if (pts > 0) {
      state.daily.marathonPoints += pts;
      state.daily.studyQualified = true;
      rawStudy += pts;
      breakdown.marathon += pts;
    }
  }

  const scaledStudy = Math.round(rawStudy * mult);
  const studyRoom = Math.max(0, STUDY_DAILY_CAP - state.daily.studyPoints);
  const studyAwarded = Math.min(studyRoom, scaledStudy);
  state.daily.studyPoints += studyAwarded;
  state.daily.totalPoints += studyAwarded;

  const { bonus, comboAwarded, streakAwarded } = applyDailyHabitBonuses(state, streakDays);
  const awarded = studyAwarded + bonus;
  trimCredited(state, now);

  return {
    awarded,
    studyAwarded,
    comboAwarded,
    streakAwarded,
    breakdown,
    daily: dailySummary(state),
  };
}

export function awardGameRatingPoints(state, { runId, rawDelta, mode, streakDays = 0, opId, now = Date.now() } = {}) {
  const day = ratingDayKey(now);
  state.daily = normalizeDaily(state.daily, day);
  if (!Array.isArray(state.credited.gameOps)) state.credited.gameOps = [];
  const validOp = typeof opId === 'string' && opId ? opId : null;
  if (validOp && state.credited.gameOps.includes(validOp)) {
    return {
      awarded: 0,
      gameAwarded: 0,
      comboAwarded: 0,
      streakAwarded: 0,
      slot: null,
      slotMultiplier: 0,
      deduped: true,
      daily: dailySummary(state),
    };
  }
  const delta = whole(rawDelta);
  if (delta <= 0) {
    return {
      awarded: 0,
      gameAwarded: 0,
      comboAwarded: 0,
      streakAwarded: 0,
      slot: null,
      slotMultiplier: 0,
      daily: dailySummary(state),
    };
  }

  const key = typeof runId === 'string' && runId ? runId : `anon:${now}`;
  let slotInfo = state.daily.runSlots[key];
  if (!slotInfo) {
    state.daily.gameRuns += 1;
    const slot = state.daily.gameRuns;
    slotInfo = { slot, factor: runSlotMultiplier(slot) };
    state.daily.runSlots[key] = slotInfo;
  }

  const modeFactor = gameModeMultiplier(mode);
  const streakFactor = streakMultiplier(streakDays);
  const scaled = Math.round(delta * modeFactor * slotInfo.factor * streakFactor);
  const room = Math.max(0, GAME_DAILY_CAP - state.daily.gamePoints);
  const gameAwarded = Math.min(room, scaled);
  state.daily.gamePoints += gameAwarded;
  state.daily.totalPoints += gameAwarded;
  if (validOp) state.credited.gameOps.push(validOp);

  const { bonus, comboAwarded, streakAwarded } = applyDailyHabitBonuses(state, streakDays);
  const awarded = gameAwarded + bonus;
  trimCredited(state, now);

  return {
    awarded,
    gameAwarded,
    comboAwarded,
    streakAwarded,
    slot: slotInfo.slot,
    slotMultiplier: slotInfo.factor,
    modeMultiplier: modeFactor,
    daily: dailySummary(state),
  };
}

export function dailySummary(state) {
  const d = state.daily;
  return {
    day: d.day,
    totalPoints: d.totalPoints,
    gamePoints: d.gamePoints,
    gameDailyCap: GAME_DAILY_CAP,
    gameRunsToday: d.gameRuns,
    currentRunMultiplier: runSlotMultiplier(d.gameRuns + 1),
    studyPoints: d.studyPoints,
    studyDailyCap: STUDY_DAILY_CAP,
    studyQuestionsToday: d.studyQuestions || 0,
    studyQualifiedToday: d.studyQualified === true,
    examsToday: d.examsCount,
    mistakeFixesToday: d.mistakeFixes,
    mistakeDailyLimit: MISTAKE_DAILY_LIMIT,
    comboDone: d.comboDone,
    streakBonusDone: d.streakBonusDone,
  };
}
