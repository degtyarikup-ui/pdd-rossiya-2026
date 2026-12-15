import test from 'node:test';
import assert from 'node:assert/strict';
import {
  LEAGUES,
  COHORT_SIZE,
  GAME_DAILY_CAP,
  STUDY_DAILY_CAP,
  COMBO_DAY_BONUS,
  ratingDayKey,
  ratingWeekKey,
  ratingWeekBounds,
  previousWeekKey,
  ratingSeasonKey,
  ratingSeasonBounds,
  previousSeasonKey,
  cohortZones,
  weeklyOutcomeRewards,
  softResetLeague,
  seasonalRewards,
  unlockedGaragePaints,
  seedLeague,
  initUserRating,
  awardLearningProgress,
  awardGameRatingPoints,
} from './rating_scoring.js';

test('MSK day, ISO week, and month boundaries are consistent across transitions', () => {
  assert.equal(ratingDayKey(Date.parse('2026-12-06T20:59:59Z')), '2026-12-06');
  assert.equal(ratingDayKey(Date.parse('2026-12-06T21:00:00Z')), '2026-12-07');

  assert.equal(ratingSeasonKey(Date.parse('2026-12-31T20:59:59Z')), '2026-12');
  assert.equal(ratingSeasonKey(Date.parse('2026-12-31T21:00:00Z')), '2027-01');
  assert.equal(previousSeasonKey('2027-01'), '2026-12');

  const w53 = ratingWeekKey(Date.parse('2026-12-31T12:00:00Z'));
  const bounds = ratingWeekBounds(w53);
  assert.ok(bounds);
  assert.equal(ratingWeekKey(bounds.startMs), w53);
  assert.equal(ratingWeekKey(bounds.endMs - 1), w53);
  assert.notEqual(ratingWeekKey(bounds.endMs), w53);
  assert.equal(previousWeekKey(ratingWeekKey(bounds.endMs)), w53);

  const decBounds = ratingSeasonBounds('2026-12');
  assert.equal(decBounds.endsAt, '2026-12-31T21:00:00.000Z');
});

test('cohort zones and weekly outcomes enforce safe leagues and anti-abuse thresholds', () => {
  assert.equal(LEAGUES.length, 6);
  assert.deepEqual(cohortZones(1, COHORT_SIZE), { promoteCount: 10, demoteCount: 0 });
  assert.deepEqual(cohortZones(2, COHORT_SIZE), { promoteCount: 8, demoteCount: 0 });
  assert.deepEqual(cohortZones(3, COHORT_SIZE), { promoteCount: 6, demoteCount: 5 });
  assert.deepEqual(cohortZones(6, COHORT_SIZE), { promoteCount: 0, demoteCount: 7 });

  // Below 10 players: no demotion even in upper leagues.
  assert.equal(cohortZones(5, 9).demoteCount, 0);
  // Weekly cohorts move players between leagues with no weekly prizes (all prizes are Season Top-5 only).
  assert.equal(weeklyOutcomeRewards(6, 1, 4, 500).premiumDays, 0);
  assert.equal(weeklyOutcomeRewards(6, 1, 4, 500).medal, null);
  assert.equal(weeklyOutcomeRewards(6, 1, 4, 500).fuelBoostHours, 0);

  // Full 30-person cohort outcomes: promotion works, no medals/fuel/Premium are awarded.
  const firstPro = weeklyOutcomeRewards(4, 1, 30, 2000);
  assert.equal(firstPro.outcome, 'promoted');
  assert.equal(firstPro.newLeague, 5);
  assert.equal(firstPro.medal, null);
  assert.equal(firstPro.fuelBoostHours, 0);
  assert.equal(firstPro.premiumDays, 0);

  const bottomConfident = weeklyOutcomeRewards(3, 30, 30, 10);
  assert.equal(bottomConfident.outcome, 'demoted');
  assert.equal(bottomConfident.newLeague, 2);

  // Safe league never demotes.
  assert.equal(weeklyOutcomeRewards(2, 30, 30, 10).outcome, 'stayed');
  assert.equal(weeklyOutcomeRewards(2, 30, 30, 10).newLeague, 2);

  // Monthly boundaries no longer roll back leagues 5 and 6.
  assert.deepEqual([1, 2, 3, 4, 5, 6].map(softResetLeague), [1, 2, 3, 4, 5, 6]);
  assert.deepEqual(seasonalRewards(1), { badge: 'top3', premiumDays: 0 });
  assert.deepEqual(seasonalRewards(3), { badge: 'top3', premiumDays: 0 });
  assert.deepEqual(seasonalRewards(4), { badge: 'top5', premiumDays: 0 });
  assert.deepEqual(seasonalRewards(5), { badge: 'top5', premiumDays: 0 });
  assert.deepEqual(seasonalRewards(6), { badge: null, premiumDays: 0 });
  assert.deepEqual(seasonalRewards(100), { badge: null, premiumDays: 0 });
  // Garage paints unlock permanently by reaching leagues 4 (carbon), 5 (gold), 6 (ruby),
  // while preserving paints previously granted via legacy Top-5 season finishes.
  assert.deepEqual(unlockedGaragePaints(1, null), []);
  assert.deepEqual(unlockedGaragePaints(3, null), []);
  assert.deepEqual(unlockedGaragePaints(4, null), ['carbon']);
  assert.deepEqual(unlockedGaragePaints(5, null), ['gold_metallic', 'carbon']);
  assert.deepEqual(unlockedGaragePaints(6, null), ['gold_metallic', 'carbon', 'ruby']);
  assert.deepEqual(unlockedGaragePaints(3, 6), []);
  assert.deepEqual(unlockedGaragePaints(1, 5), ['gold_metallic', 'carbon']);
  assert.deepEqual(unlockedGaragePaints(1, 3), ['gold_metallic', 'carbon', 'ruby']);
});

test('seeding preserves old history without retroactive score dumps', () => {
  assert.equal(seedLeague({ bestRank: 5 }), 3);
  assert.equal(seedLeague({ bestRank: 45 }), 2);
  assert.equal(seedLeague({ progress: { game: { bestScore: 300 } } }), 2);
  assert.equal(seedLeague({}), 1);

  const now = Date.parse('2026-12-07T10:00:00Z');
  const oldProgress = {
    questionProgressAb: { q1: { isCorrect: true }, q2: { isCorrect: true } },
    ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } },
    examResultsAb: [JSON.stringify({ ticketNumber: 1, correctAnswers: 20, wrongAnswers: 0, passed: true, completedAt: new Date(now - 60000).toISOString() })],
  };
  const rating = initUserRating({ existingProgress: oldProgress, bestRank: 9, now });
  assert.equal(rating.league, 3);
  // Resyncing the already-seeded progress awards 0.
  const same = awardLearningProgress(rating, oldProgress, oldProgress, now);
  assert.equal(same.awarded, 0);

  // Answering one brand-new question awards +15.
  const updated = {
    ...oldProgress,
    questionProgressAb: { ...oldProgress.questionProgressAb, q3: { isCorrect: true } },
  };
  const next = awardLearningProgress(rating, oldProgress, updated, now);
  assert.equal(next.awarded, 15);
});

test('learning awards track ticket top-ups, mistake limits, exam slots, marathon, and study cap', () => {
  const now = Date.parse('2026-12-07T10:00:00Z');
  const rating = initUserRating({ now });

  // Ticket passed with 18/20 (+120), then improved to 20/20 (+130 top-up = 250 total).
  const p1 = { ticketProgressAb: { '1': { correctAnswers: 18, totalAnswered: 20 } } };
  assert.equal(awardLearningProgress(rating, {}, p1, now).studyAwarded, 120);
  const p2 = { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } };
  assert.equal(awardLearningProgress(rating, p1, p2, now).studyAwarded, 130);
  assert.equal(awardLearningProgress(rating, p2, p2, now).studyAwarded, 0);

  // Mistakes capped at 10 per day.
  const prevMistakes = {};
  const nextMistakes = {};
  for (let i = 0; i < 12; i++) {
    prevMistakes['m' + i] = { isCorrect: false, wrongAttempts: 1 };
    nextMistakes['m' + i] = { isCorrect: true, wrongAttempts: 1 };
    rating.credited.questions['Ab:m' + i] = 1; // isolate mistake reward
  }
  const mAward = awardLearningProgress(rating, { ...p2, questionProgressAb: prevMistakes }, { ...p2, questionProgressAb: nextMistakes }, now);
  assert.equal(mAward.breakdown.mistakes, 300);

  // Exams: 1st = 400 (100%), 2nd = 400 (100%), 3rd = 100 (25%), 4th = 0, stale >36h = 0.
  const exams = [
    { ticketNumber: 1, wrongAnswers: 0, passed: true, completedAt: new Date(now - 1000).toISOString() },
    { ticketNumber: 2, wrongAnswers: 0, passed: true, completedAt: new Date(now - 2000).toISOString() },
    { ticketNumber: 3, wrongAnswers: 0, passed: true, completedAt: new Date(now - 3000).toISOString() },
    { ticketNumber: 4, wrongAnswers: 0, passed: true, completedAt: new Date(now - 4000).toISOString() },
    { ticketNumber: 5, wrongAnswers: 0, passed: true, completedAt: new Date(now - 40 * 3600000).toISOString() },
  ];
  const eAward = awardLearningProgress(rating, p2, { ...p2, examResultsAb: exams }, now);
  assert.equal(eAward.breakdown.exams, 900);

  // Marathon capped at 300/day, total study capped at 2500/day.
  const mar = awardLearningProgress(rating, p2, { ...p2, achievementStats: { marathonBest: 400 } }, now);
  assert.equal(mar.breakdown.marathon, 300);
  assert.ok(rating.daily.studyPoints <= STUDY_DAILY_CAP);
});

test('game diminishing returns keep same run slot across ticks, weigh modes, and trigger combo bonus', () => {
  const now = Date.parse('2026-12-07T10:00:00Z');
  const rating = initUserRating({ now });

  // Incremental updates on the same Living City run stay at 100% slot 1.
  const r1a = awardGameRatingPoints(rating, { runId: 'city-1', rawDelta: 300, mode: 'city', streakDays: 0, now });
  const r1b = awardGameRatingPoints(rating, { runId: 'city-1', rawDelta: 200, mode: 'city', streakDays: 0, now: now + 5000 });
  assert.equal(r1a.gameAwarded, 300);
  assert.equal(r1b.gameAwarded, 200);
  assert.equal(rating.daily.gameRuns, 1);

  // Signs mode gets 0.6x weighting.
  const r2 = awardGameRatingPoints(rating, { runId: 'signs-2', rawDelta: 500, mode: 'signs', streakDays: 0, now });
  assert.equal(r2.gameAwarded, 300);

  // Fill slots 3 and 4 at 100%, then slot 5 drops to 50%.
  awardGameRatingPoints(rating, { runId: 'run-3', rawDelta: 100, mode: 'city', now });
  awardGameRatingPoints(rating, { runId: 'run-4', rawDelta: 100, mode: 'city', now });
  const r5 = awardGameRatingPoints(rating, { runId: 'run-5', rawDelta: 400, mode: 'city', now });
  assert.equal(r5.slot, 5);
  assert.equal(r5.slotMultiplier, 0.5);
  assert.equal(r5.gameAwarded, 200);

  // Slots 9..12 drop to 20%, slot 13 gives 0%.
  for (let i = 6; i <= 12; i++) {
    awardGameRatingPoints(rating, { runId: 'run-' + i, rawDelta: 100, mode: 'city', now });
  }
  const r13 = awardGameRatingPoints(rating, { runId: 'run-13', rawDelta: 1000, mode: 'city', now });
  assert.equal(r13.slot, 13);
  assert.equal(r13.gameAwarded, 0);

  // Study after game triggers Combo of the Day (+150) once.
  const study = awardLearningProgress(rating, {}, { ticketProgressAb: { '1': { correctAnswers: 20, totalAnswered: 20 } } }, now);
  assert.equal(study.comboAwarded, COMBO_DAY_BONUS);
  assert.ok(rating.daily.gamePoints <= GAME_DAILY_CAP);
});

test('Combo of the Day requires >= 10 study questions or completed ticket/exam/marathon, and opId deduplicates game awards', () => {
  const now = Date.parse('2026-12-08T10:00:00Z');
  const rating = initUserRating({ now });

  // Play a game run first.
  const g1 = awardGameRatingPoints(rating, { runId: 'run-a', rawDelta: 200, mode: 'city', opId: 'op-1', now });
  assert.equal(g1.gameAwarded, 200);
  // Duplicate opId must return 0 without adding a second time.
  const g1Dup = awardGameRatingPoints(rating, { runId: 'run-a', rawDelta: 200, mode: 'city', opId: 'op-1', now });
  assert.equal(g1Dup.awarded, 0);
  assert.equal(g1Dup.deduped, true);

  // Only 1 question (+15) does NOT satisfy study goal for Combo (+150).
  const p1 = { questionProgressAb: { q1: { isCorrect: true, answeredAt: now } } };
  const s1 = awardLearningProgress(rating, {}, p1, now);
  assert.equal(s1.studyAwarded, 15);
  assert.equal(s1.comboAwarded, 0);

  // Questions 2..9 still do not trigger Combo.
  const p9 = { questionProgressAb: { ...p1.questionProgressAb } };
  for (let i = 2; i <= 9; i++) p9.questionProgressAb['q' + i] = { isCorrect: true, answeredAt: now };
  const s9 = awardLearningProgress(rating, p1, p9, now);
  assert.equal(s9.comboAwarded, 0);

  // Question 10 unlocks Combo (+150).
  const p10 = { questionProgressAb: { ...p9.questionProgressAb, q10: { isCorrect: true, answeredAt: now } } };
  const s10 = awardLearningProgress(rating, p9, p10, now);
  assert.equal(s10.comboAwarded, COMBO_DAY_BONUS);
});

test('ISO 53-week year boundary (2026-W53 -> 2027-W01) keeps contiguous MSK week bounds', () => {
  const dec28 = Date.parse('2026-12-28T09:00:00Z'); // 12:00 MSK Mon -> 2026-W53
  const jan3Late = Date.parse('2027-01-03T20:59:59Z'); // 23:59:59 MSK Sun -> still 2026-W53
  const jan4Early = Date.parse('2027-01-03T21:00:00Z'); // 00:00:00 MSK Mon -> 2027-W01
  assert.equal(ratingWeekKey(dec28), '2026-W53');
  assert.equal(ratingWeekKey(jan3Late), '2026-W53');
  assert.equal(ratingWeekKey(jan4Early), '2027-W01');
  const b53 = ratingWeekBounds('2026-W53');
  assert.ok(b53);
  assert.equal(b53.endMs, jan4Early);
  assert.equal(previousWeekKey('2027-W01'), '2026-W53');
});
