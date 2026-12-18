import {periods} from './periods.js';
export const COHORT_SIZE = 30;
export const MIN_COHORT_DEMOTE = 10;
export const MIN_COHORT_PROMOTE = 3;

export const STUDY_DAILY_CAP = 2500;
export const MISTAKE_DAILY_LIMIT = 10;
export const MARATHON_DAILY_CAP = 300;
export const STREAK_STEP_BONUS = 15;
export const STREAK_MAX_STEPS = 10;
export const MAX_EXAM_AGE_MS = 36 * 3600 * 1000;
export const MISTAKE_COOLDOWN_MS = 24 * 3600 * 1000;

export const LEAGUES = Object.freeze([
  Object.freeze({ tier: 1, id: 'cadet', metal: 'bronze', promoteTop: 10, demoteBottom: 0, safe: true }),
  Object.freeze({ tier: 2, id: 'driver', metal: 'silver', promoteTop: 8, demoteBottom: 0, safe: true }),
  Object.freeze({ tier: 3, id: 'confident', metal: 'gold', promoteTop: 6, demoteBottom: 5, safe: false }),
  Object.freeze({ tier: 4, id: 'pro', metal: 'platinum', promoteTop: 5, demoteBottom: 5, safe: false }),
  Object.freeze({ tier: 5, id: 'instructor', metal: 'emerald', promoteTop: 3, demoteBottom: 6, safe: false }),
  Object.freeze({ tier: 6, id: 'legend', metal: 'ruby', promoteTop: 0, demoteBottom: 7, safe: false }),
]);

const EXAM_SLOT_MULTIPLIERS = [
  { upTo: 2, factor: 1.0 },
  { upTo: 3, factor: 0.25 },
];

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

export function streakMultiplier(streakDays) {
  const days = whole(streakDays);
  if (days >= 14) return 1.3;
  if (days >= 7) return 1.2;
  if (days >= 3) return 1.1;
  return 1.0;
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

export function normalizeDaily(daily, dayKey) {
  if (!daily || typeof daily !== 'object' || daily.day !== dayKey) {
    return {
      day: dayKey,
      studyPoints: 0,
      studyQuestions: 0,
      studyQualified: false,
      examsCount: 0,
      mistakeFixes: 0,
      marathonPoints: 0,
      streakBonusDone: false,
      totalPoints: 0,
    };
  }
  return {
    day: dayKey,
    studyPoints: whole(daily.studyPoints),
    studyQuestions: whole(daily.studyQuestions),
    studyQualified: daily.studyQualified === true,
    examsCount: whole(daily.examsCount),
    mistakeFixes: whole(daily.mistakeFixes),
    marathonPoints: whole(daily.marathonPoints),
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
}

function applyDailyHabitBonuses(state, streakDays) {
  const daily = state.daily;
  let bonus = 0;
  if (daily.studyPoints && !daily.streakBonusDone && streakDays > 0) {
    bonus = STREAK_STEP_BONUS * Math.min(streakDays, STREAK_MAX_STEPS);
    daily.streakBonusDone = true;
    daily.totalPoints += bonus;
  }
  return bonus;
}

export function awardLearningProgress(state, previousProgress, mergedProgress, now = Date.now()) {
  const {day} = periods(now);
  state.daily = normalizeDaily(state.daily, day);
  const prev = previousProgress && typeof previousProgress === 'object' ? previousProgress : {};
  const next = mergedProgress && typeof mergedProgress === 'object' ? mergedProgress : {};
  const streakDays = whole(next.streak?.current);
  const mult = streakMultiplier(streakDays);

  let rawStudy = 0;
  const breakdown = { questions: 0, tickets: 0, mistakes: 0, exams: 0, marathon: 0 };

  for (const suffix of ['B','A','C1','C','D','1']) {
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
      if (total < 30 || correct < 26) continue;
      const key = `${suffix}:${tid}`;
      const target = correct >= 30 ? 250 : 120;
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

  const bonus = applyDailyHabitBonuses(state, streakDays);
  const awarded = studyAwarded + bonus;
  trimCredited(state, now);

  return {
    awarded,
    studyAwarded,
    streakAwarded: bonus,
    breakdown,
    daily: dailySummary(state),
  };
}
export function dailySummary(state) {
  const d = state.daily;
  return {
    day: d.day,
    totalPoints: d.totalPoints,
    studyPoints: d.studyPoints,
    studyDailyCap: STUDY_DAILY_CAP,
    studyQuestionsToday: d.studyQuestions || 0,
    studyQualifiedToday: d.studyQualified === true,
    examsToday: d.examsCount,
    mistakeFixesToday: d.mistakeFixes,
    mistakeDailyLimit: MISTAKE_DAILY_LIMIT,
    streakBonusDone: d.streakBonusDone,
  };
}
