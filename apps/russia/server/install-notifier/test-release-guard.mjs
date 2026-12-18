import test from 'node:test';
import assert from 'node:assert/strict';
import { checkRelease } from './release_guard.mjs';

const good = { head: '1'.repeat(40), main: '1'.repeat(40), dirty: '',
  active: [{ percentage: 100 }], tag: 'ru-1234abcd', contains: sha => sha === '1234abcd' };

test('the current main can release on top of a known live ancestor', () => {
  assert.equal(checkRelease(good), 'ru-111111111111');
});
test('dirty, divergent, untagged and concurrent releases fail closed', () => {
  for (const change of [
    { dirty: ' M worker.js' }, { main: '2'.repeat(40) }, { tag: undefined },
    { contains: () => false }, { active: [] }, { tag: 'other-1234abcd' },
    { active: [{ percentage: 90 }, { percentage: 10 }] },
  ]) assert.throws(() => checkRelease({ ...good, ...change }));
});
