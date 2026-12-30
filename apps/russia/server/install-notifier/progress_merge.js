// Driving game: counters only grow, the garage is a union of cars, the
// chosen car is whatever the device reports last.
function mergeGame(existing, incoming) {
  const ex = existing || {}, inc = incoming || {};
  const seen = new Set(), cars = [];
  for (const car of [...(Array.isArray(ex.garageCars) ? ex.garageCars : []), ...(Array.isArray(inc.garageCars) ? inc.garageCars : [])]) {
    if (!car || typeof car.id !== 'string' || typeof car.paint !== 'string') continue;
    const key = car.id + ':' + car.paint;
    if (!seen.has(key)) { seen.add(key); cars.push({ id: car.id, paint: car.paint }); }
  }
  const num = v => (typeof v === 'number' && isFinite(v) ? v : 0);
  return {
    bestScore: Math.max(num(ex.bestScore), num(inc.bestScore)),
    garageCars: cars,
    garageCorrect: Math.max(num(ex.garageCorrect), num(inc.garageCorrect)),
    garageUnlocks: Math.max(num(ex.garageUnlocks), num(inc.garageUnlocks)),
    vehicle: inc.vehicle || ex.vehicle || null,
    vehiclePaint: inc.vehiclePaint || ex.vehiclePaint || null,
  };
}


const object = value => value && typeof value === 'object' && !Array.isArray(value) ? value : {};
const strings = value => Array.isArray(value) ? value.filter(x => typeof x === 'string') : [];
// Pre-UTC clients used local ISO strings. The upgrading client supplies the
// offset it uses on import. Missing/invalid hints retain the historical Worker
// behavior. Never rewrite exam strings: they are also stable reward keys.
export function parseProgressTime(value, legacyUtcOffsetMinutes = 0) {
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?$/.test(value)) return Date.parse(value);
  const offset = Number.isInteger(legacyUtcOffsetMinutes) &&
    legacyUtcOffsetMinutes >= -720 && legacyUtcOffsetMinutes <= 840 ? legacyUtcOffsetMinutes : 0;
  return Date.parse(value + 'Z') - offset * 60000;
}
const time = value => typeof value === 'number' && Number.isFinite(value)
  ? Math.max(0, Math.min(Number.MAX_SAFE_INTEGER, Math.trunc(value)))
  : typeof value === 'string' ? Math.max(0, parseProgressTime(value) || 0) : 0;

// A local day can be yesterday or tomorrow UTC. Keep a one-day margin on
// either side of the app's 30-day chart. Each app run owns a random counter.
// Replaying a snapshot takes the maximum for that counter, never the sum.
function mergeAnswerDays(left, right, reset, today) {
  const days = {};
  for (const source of [left, right]) {
    for (const [date, writers] of Object.entries(object(source))) {
      if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) continue;
      const start = Date.parse(date + 'T00:00:00Z');
      if (!Number.isFinite(start) || new Date(start).toISOString().slice(0, 10) !== date) continue;
      const age = (today - start) / 86400000;
      if (age < -1 || age > 30) continue;
      for (const [id, raw] of Object.entries(object(writers))) {
        if (!/^(?:[a-f0-9]{24}|v1[0-9]{10,16})$/.test(id)) continue;
        const {count, firstAt} = object(raw);
        if (!Number.isSafeInteger(count) || count < 1 || count > 100000 ||
            !Number.isSafeInteger(firstAt) || firstAt <= reset) continue;
        const bucket = days[date] ??= {};
        const old = bucket[id];
        if (!old || firstAt > old.firstAt || (firstAt === old.firstAt && count > old.count)) {
          bucket[id] = {count, firstAt};
        }
      }
    }
  }
  for (const bucket of Object.values(days)) {
    const ids = Object.keys(bucket);
    if (ids.length > 128) {
      ids.sort((a, b) => bucket[b].firstAt - bucket[a].firstAt || (a < b ? -1 : a > b ? 1 : 0));
      for (const id of ids.slice(128)) delete bucket[id];
    }
  }
  return days;
}

function mergeDailyAnswers(ex, inc) {
  const a = object(ex.dailyAnswers), b = object(inc.dailyAnswers);
  // An older app can still reset progress without knowing about this field.
  const resetAt = Math.max(time(a.resetAt ?? ex.resetAt), time(b.resetAt ?? inc.resetAt));
  const today = Math.floor(Date.now() / 86400000) * 86400000;
  return {
    resetAt,
    ab: mergeAnswerDays(a.ab, b.ab, resetAt, today),
    cd: mergeAnswerDays(a.cd, b.cd, resetAt, today),
  };
}

// Same merge contract as progress_snapshot.dart: the last answer wins;
// explicit removals and resets survive delayed replies and older devices.
export function mergeProgress(existing, incoming, legacyUtcOffsetMinutes = 0) {
  const studyTime = value => typeof value === 'string'
    ? Math.max(0, parseProgressTime(value, legacyUtcOffsetMinutes) || 0) : time(value);
  const ex = object(existing), inc = object(incoming);
  const reset = Math.max(time(ex.resetAt), time(inc.resetAt));
  const records = (field, favorite = false) => {
    const result = {};
    for (const source of [ex, inc]) for (const [id, raw] of Object.entries(object(source[field]))) {
      const value = object(raw);
      if (raw !== value || ['__proto__','constructor','prototype'].includes(id)) continue;
      const stamp = studyTime(value[favorite ? 'updatedAt' : 'answeredAt']);
      if (reset && stamp <= reset) continue;
      const old = result[id];
      const oldStamp = studyTime(old?.[favorite ? 'updatedAt' : 'answeredAt']);
      if (!old || stamp > oldStamp || (stamp === oldStamp &&
          (favorite ? value.present === false : time(value.attemptsCount) >= time(old.attemptsCount)))) {
        result[id] = value;
      }
    }
    return result;
  };
  const out = {resetAt: reset};
  if (ex.dailyAnswers || inc.dailyAnswers) out.dailyAnswers = mergeDailyAnswers(ex, inc);
  for (const suffix of ['Ab','Cd']) {
    for (const prefix of ['questionProgress','ticketProgress']) out[prefix+suffix] = records(prefix+suffix);
    const states = records('favoriteStates'+suffix, true);
    const favorites = new Set(reset ? [] : [...strings(ex['favorites'+suffix]), ...strings(inc['favorites'+suffix])]);
    for (const [id, state] of Object.entries(states)) {
      if (state.present === true) favorites.add(id);
      else if (state.present === false) favorites.delete(id);
    }
    out['favorites'+suffix] = [...favorites];
    out['favoriteStates'+suffix] = states;
    const exams = new Set();
    for (const raw of [...(Array.isArray(ex['examResults'+suffix]) ? ex['examResults'+suffix] : []), ...(Array.isArray(inc['examResults'+suffix]) ? inc['examResults'+suffix] : [])]) {
      const entry = typeof raw === 'string' ? raw : JSON.stringify(raw);
      try {
        const exam = JSON.parse(entry);
        if (exam && typeof exam === 'object' && (!reset || studyTime(exam.completedAt ?? exam.date) > reset)) exams.add(entry);
      } catch { /* Invalid history entry. */ }
    }
    out['examResults'+suffix] = [...exams];
  }
  const a = time(ex.resetAt) < reset ? {} : object(ex.streak);
  const b = time(inc.resetAt) < reset ? {} : object(inc.streak);
  const days = [...new Set([...strings(a.activeDays), ...strings(b.activeDays)])].sort();
  const latest = time(a.lastActiveDate) > time(b.lastActiveDate) ? a : b;
  out.streak = {
    current: Math.max(time(a.current), time(b.current)), longest: Math.max(time(a.longest), time(b.longest)),
    lastActiveDate: latest.lastActiveDate ?? null, startDate: latest.startDate ?? null, activeDays: days.slice(-60),
  };
  out.settings = {...object(ex.settings), ...object(inc.settings)};
  out.game = mergeGame(ex.game, inc.game);
  out.miniGames = mergeMiniGames(ex.miniGames, inc.miniGames);
  out.achievementStats = mergeAchievementStats(
    time(ex.resetAt) < reset ? {} : ex.achievementStats,
    time(inc.resetAt) < reset ? {} : inc.achievementStats);
  out.updatedAt = new Date().toISOString();
  return out;
}

// Numeric mini-game fields, all merged by maximum. Same list as
// miniGameCounters in lib/data/models/progress_snapshot.dart.
const swipeGame = ['bestScore','maxCombo','totalSolved','totalSwiped','trainingCount'];
export const MINI_GAME_COUNTERS = {
  regulator: swipeGame, signs: swipeGame, crossroads: swipeGame,
  // level1…level25: stars of the «Парковка» levels (0–3), the best result of each.
  parking: ['bestScore','maxCombo','totalSolved','trainingCount',
    ...Array.from({ length: 25 }, (_, i) => `level${i + 1}`)],
  drive: ['bestScore','maxCombo','totalSolved','trainingCount'],
  violator: ['bestScore','maxCombo','totalViolatorsCaught','totalSolved','gamesPlayed'],
  roadSigns: ['bestScore','maxCombo','totalAnswered','totalCorrect'],
};
const MAX_SIGNS_VIEWED = 1000;

export function mergeMiniGames(a, b) {
  const out = {};
  for (const [game, keys] of Object.entries(MINI_GAME_COUNTERS)) {
    out[game] = {};
    for (const key of keys) {
      out[game][key] = Math.max(time(object(object(a)[game])[key]), time(object(object(b)[game])[key]));
    }
  }
  return out;
}

// Achievement counters: numbers only grow, viewed signs are a union and the
// last early/night day is the later date. A reset clears them like the streak.
export function mergeAchievementStats(a, b) {
  const x = object(a), y = object(b);
  const later = key => {
    const p = typeof x[key] === 'string' ? x[key] : null;
    const q = typeof y[key] === 'string' ? y[key] : null;
    return p === null ? q : q === null ? p : (p >= q ? p : q);
  };
  const out = {};
  for (const key of ['marathonBest','earlyDays','nightDays','comebacks']) out[key] = Math.max(time(x[key]), time(y[key]));
  out.earlyLast = later('earlyLast');
  out.nightLast = later('nightLast');
  out.signsViewed = [...new Set([...strings(x.signsViewed), ...strings(y.signsViewed)])].sort().slice(0, MAX_SIGNS_VIEWED);
  return out;
}
