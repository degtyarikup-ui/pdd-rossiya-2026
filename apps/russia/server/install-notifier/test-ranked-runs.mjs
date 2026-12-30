import test from 'node:test';
import assert from 'node:assert/strict';
import { RankedRuns } from './ranked_runs.js';
import { MemoryStorage } from './fixture-account.mjs';
const call = (object, path, body) => object.fetch(new Request('https://ranking/' + path, { method: 'POST', body: JSON.stringify(body) }));
test('invented runs earn nothing; registered runs obey one server clock across IDs and retries', async t => {
  let now = Date.now(); t.mock.method(Date, 'now', () => now);
  const object = new RankedRuns({ storage: new MemoryStorage() });
  for (let i = 0; i < 20; i++) {
    const r = await call(object, 'verify', { runId: 'invented-' + i, score: 1500, week: '2026-W45' });
    assert.equal((await r.json()).ranked, false);
  }
  await call(object, 'start', { runId: 'registered-one' });
  await call(object, 'start', { runId: 'registered-two' });
  assert.equal((await call(object, 'verify', { runId: 'registered-one', score: 1500, week: '2026-W45' })).status, 429);
  now += 60000;
  const first = await call(object, 'verify', { runId: 'registered-one', score: 1500, delta: 9999999, week: '2026-W45' });
  assert.equal((await first.json()).score.delta, 1500);
  assert.equal((await call(object, 'verify', { runId: 'registered-two', score: 1500, week: '2026-W45' })).status, 429);
  const retry = await call(object, 'verify', { runId: 'registered-one', score: 1500, week: '2026-W45' });
  assert.equal((await retry.json()).score.delta, 1500);
  const nextWeek = await call(object, 'verify', { runId: 'registered-one', score: 1500, delta: 1500, week: '2026-W46' });
  assert.equal((await nextWeek.json()).score.delta, 0, 'client cannot reopen prior-week points');
});
test('Godot rounds share their session allowance and expired sessions cannot be restored by client timestamps', async t => {
  let now = Date.now(); t.mock.method(Date, 'now', () => now);
  const storage = new MemoryStorage(), object = new RankedRuns({ storage });
  await call(object, 'start', { runId: 'godot-session' });
  now += 30000;
  const first = await call(object, 'verify', { runId: 'godot-session-1', runScore: 500, week: '2026-W45' });
  assert.equal((await first.json()).score.delta, 500);
  const second = await call(object, 'verify', { runId: 'godot-session-2', runScore: 500, week: '2026-W45' });
  assert.equal((await second.json()).score.delta, 500);
  now += 25 * 3600000;
  assert.equal((await (await call(object, 'verify', { runId: 'godot-session-1', runScore: 600, startedAt: now - 100000, week: '2026-W45' })).json()).ranked, false);
});
test('old and new Drive packs use the same verified round and do not reopen a score', async t => {
  let now = Date.now();
  t.mock.method(Date, 'now', () => now);
  const object = new RankedRuns({ storage: new MemoryStorage() });
  const verify = async (runId, mode = 'drive') => (await call(object, 'verify', {
    runId, mode, score: 1500, week: '2026-W48',
  })).json();
  await call(object, 'start', { runId: 'registered-drive' });
  now += 40000;
  assert.equal((await verify('missing:1')).ranked, false);
  assert.equal((await verify('registered-drive:1', 'parking')).ranked, false);
  const old = await verify('registered-drive:1');
  assert.equal(old.score.runId, 'registered-drive-1');
  assert.deepEqual(await verify('registered-drive-1'), old);
  const retry = await call(object, 'verify', {
    runId: 'registered-drive-2', mode: 'drive', score: 1500, week: '2026-W48',
  });
  assert.equal(retry.status, 429);
  assert.equal(retry.headers.get('Retry-After'), '38');
  now += 38000;
  assert.equal((await verify('registered-drive-2')).score.delta, 1500);
  now += 86400000;
  assert.equal((await verify('registered-drive:1')).ranked, false);
});
