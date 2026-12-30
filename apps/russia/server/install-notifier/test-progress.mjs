import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {mergeProgress} from './progress_merge.js';
const cases = JSON.parse(readFileSync(new URL('../../test/fixtures/progress_merge.json', import.meta.url)));
for (const row of cases) test(row.name, () => {
  const merged = mergeProgress(row.local,row.remote);
  for (const [key,value] of Object.entries(row.expected)) assert.deepEqual(merged[key],value,key);
});
test('reset never removes earned cars and rejects prototype record IDs', () => {
  const merged = mergeProgress({game:{bestScore:500,garageCars:[{id:'sedan',paint:'red'}]},
    questionProgressAb:JSON.parse('{"__proto__":{"answeredAt":100}}')},{resetAt:20});
  assert.equal(merged.game.bestScore,500);
  assert.equal(merged.game.garageCars.length,1);
  assert.equal(Object.getPrototypeOf(merged.questionProgressAb),Object.prototype);
  assert.equal(Object.hasOwn(merged.questionProgressAb,'__proto__'),false);
});

test('daily answers converge across independent devices, retries, stale replies and reset', () => {
  const today = new Date().toISOString().slice(0, 10);
  const a = 'a'.repeat(24), b = 'b'.repeat(24);
  const initial = {dailyAnswers: {ab: {[today]: {
    [a]: {count: 3, firstAt: 5000}, [b]: {count: 4, firstAt: 6000},
  }}, cd: {[today]: {[a]: {count: 7, firstAt: 7000}}}}};
  const offline = {dailyAnswers: {ab: {[today]: {
    [a]: {count: 5, firstAt: 5000}, [b]: {count: 1, firstAt: 6000},
  }}}};
  const combined = mergeProgress(initial, offline);
  const merged = combined.dailyAnswers;
  assert.deepEqual(merged, mergeProgress(offline, initial).dailyAnswers);
  assert.deepEqual(merged, mergeProgress(combined, offline).dailyAnswers);
  assert.deepEqual(merged, mergeProgress(combined, {}).dailyAnswers);
  assert.equal(merged.ab[today][a].count, 5);
  assert.equal(merged.ab[today][b].count, 4);
  assert.equal(merged.cd[today][a].count, 7);
  const reset = mergeProgress(combined, {resetAt: 5500});
  assert.deepEqual(reset.dailyAnswers.ab[today], {[b]: {count: 4, firstAt: 6000}});
  assert.deepEqual(mergeProgress(reset, initial).dailyAnswers, reset.dailyAnswers);
  const fresh = {dailyAnswers: {resetAt: 8000, ab: {[today]: {[a]: {count: 1, firstAt: 9000}}}}};
  assert.deepEqual(mergeProgress(initial, fresh).dailyAnswers, {...fresh.dailyAnswers, cd: {}});
  assert.deepEqual(mergeProgress(fresh, initial).dailyAnswers, {...fresh.dailyAnswers, cd: {}});
});

test('daily history bounds payloads and ignores invalid days, writer IDs and counts', () => {
  const day = n => new Date(Date.now() - n * 86400000).toISOString().slice(0,10);
  const valid = {count: 2, firstAt: 7000};
  const dayData = {'v11795000000000': valid, bad: valid, constructor: valid,
    ['x'.repeat(24)]: valid, ['b'.repeat(24)]: {count: -1, firstAt: 2000},
    ['c'.repeat(24)]: {count: 2.5, firstAt: 2000}};
  const many = Object.fromEntries(Array.from({length:153}, (_, i) =>
    [i.toString(16).padStart(24, '0'), {count: 1, firstAt: i + 1}]));
  const {dailyAnswers} = mergeProgress(null, {dailyAnswers: {ab: {
    [day(0)]: dayData, [day(31)]: dayData, [day(-2)]: dayData, invalid: dayData,
  }, cd: {[day(0)]: many}}});
  assert.deepEqual(dailyAnswers.ab, {[day(0)]: {v11795000000000: valid}});
  assert.equal(Object.keys(dailyAnswers.cd[day(0)]).length, 128);
});

test('preserves independent question identity markers through partial and old uploads', () => {
  const progress = {
    questionProgressCd: {q: {answeredAt: 100, identityVersion: 2, isCorrect: true}},
    favoriteStatesCd: {q: {updatedAt: 100, identityVersion: 2, present: true}},
  };
  const merged = mergeProgress(progress, {favoritesCd: ['q']});
  assert.deepEqual(merged.questionProgressCd, progress.questionProgressCd);
  assert.deepEqual(merged.favoriteStatesCd, progress.favoriteStatesCd);
});

test('drive records and counters merge by maximum independently', () => {
  const a = {miniGames: {drive: {bestScore: 1240, trainingCount: 3}}};
  const b = {miniGames: {drive: {bestScore: 1010, maxCombo: 5, totalSolved: 110}}};
  const expected = {bestScore: 1240, maxCombo: 5, totalSolved: 110, trainingCount: 3};
  assert.deepEqual(mergeProgress(a,b).miniGames.drive, expected);
  assert.deepEqual(mergeProgress(b,a).miniGames.drive, expected);
});

test('legacy timestamps keep Worker UTC ordering, explicit offsets retain their instant', () => {
  const resetAt = Date.parse('2026-12-30T12:00:00.000Z');
  const rows = {
    legacy: {answeredAt:'2026-12-30T12:00:01.000'},
    utc: {answeredAt:'2026-12-30T12:00:02.000Z'},
    before: {answeredAt:'2026-12-30T14:59:00.000+03:00'},
    after: {answeredAt:'2026-12-30T07:01:00.000-05:00'},
  };
  const result = mergeProgress({resetAt}, {questionProgressAb:rows});
  assert.deepEqual(Object.keys(result.questionProgressAb), ['legacy','utc','after']);
});

test('legacy offset is bounded and only applies to dates without an offset', () => {
  const resetAt = Date.parse('2026-12-30T12:00:00Z');
  const old = { questionProgressAb: {
    local: { answeredAt: '2026-12-30T07:01:00.123' },
    instant: { answeredAt: '2026-12-30T11:59:00.000Z' },
    numeric: { answeredAt: resetAt + 1 },
    explicit: { answeredAt: '2026-12-30T14:59:00.000+03:00' },
  } };
  const surviving = offset => Object.keys(mergeProgress(old, {resetAt}, offset).questionProgressAb);
  assert.deepEqual(surviving(-300), ['local','numeric']);
  for (const bad of [undefined, null, '-300', -1000, -300.25, 900]) assert.deepEqual(surviving(bad), ['numeric']);
});
