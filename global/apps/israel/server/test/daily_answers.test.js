import assert from 'node:assert/strict';
import test from 'node:test';
import { mergeProgress } from '../progress.js';

const categories = ['b', 'a', 'c1', 'c', 'd', 'tractor'];
const id1 = 'a'.repeat(24);
const id2 = 'b'.repeat(24);
const clock = Date.now();
const date = offset => new Date(clock + offset*86400000).toISOString().slice(0,10);
const today = date(0);
function history(writer, firstAt, count) {
  return {dailyAnswers:Object.fromEntries(categories.map(category =>
    [category, {[today]:{[writer]:{firstAt, count}}}]))};
}

test('Israel merges daily activity from offline phones once for all categories', () => {
  const original = history(id1, clock-2, 2);
  const phone = history(id1, clock-2, 5);
  const tablet = history(id2, clock-1, 4);
  const combined = mergeProgress(mergeProgress(original,tablet),phone);
  const retry = mergeProgress(mergeProgress(combined,tablet),original);
  assert.deepEqual(retry.dailyAnswers, combined.dailyAnswers);
  assert.deepEqual(Object.keys(retry.dailyAnswers).sort(), [...categories, 'resetAt'].sort());
  for (const category of categories) {
    assert.deepEqual(retry.dailyAnswers[category][today],{
      [id1]:{firstAt:clock-2,count:5}, [id2]:{firstAt:clock-1,count:4},
    });
  }
  const olderClient = mergeProgress(retry,{questionProgressC1:{}});
  assert.deepEqual(olderClient.dailyAnswers, combined.dailyAnswers);
  const reset = mergeProgress(olderClient, {resetAt:clock-1});
  const delayed = mergeProgress(reset, retry);
  for (const category of categories) assert.deepEqual(delayed.dailyAnswers[category], {});
  const later = mergeProgress(delayed, history(id1, clock, 1));
  assert.equal(later.dailyAnswers.tractor[today][id1].count,1);
});

test('Daily activity rejects malformed data, stale days and unknown categories', () => {
  const ok = {count:3,firstAt:clock};
  const invalid = {count:-4,firstAt:clock};
  const source = {dailyAnswers:{unknown:1,b:{
    [date(-31)]:{[id1]:ok},[date(2)]:{[id1]:ok},
    [today]:{[id1]:ok,[id2]:invalid,not_an_id:ok},
    'not-a-date':{[id1]:ok},
  }}};
  const {dailyAnswers} = mergeProgress({},source);
  assert.deepEqual(dailyAnswers.b, {[today]:{[id1]:ok}});
  assert.equal(dailyAnswers.unknown,undefined);
});
