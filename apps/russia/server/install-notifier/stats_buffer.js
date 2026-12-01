// Analytics are accepted into durable storage before batching into KV.
// A persisted write plan makes partial KV failures safe to retry: counters
// are replaced with the same totals, rather than incremented a second time.
import { flushBufferedStats } from './worker.js';
import { reportIncident, errorCode } from './diagnostics.js';

const FLUSH_MS = 5 * 60 * 1000;
const RETRY_MS = 65 * 1000; // KV permits only one write/second/key.
const BATCH_SIZE = 200;

export class StatsBuffer {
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
    return this.serial(async () => {
      const url = new URL(request.url);
      if (url.pathname === '/pending-ai' && request.method === 'GET') {
        const entries = await this.state.storage.list({ prefix: 'q:', limit: 500 });
        const items = [];
        for (const item of entries.values()) {
          if (item?.kind === 'ai') items.push(item);
        }
        return Response.json({ items });
      }
      if (request.method !== 'POST') return new Response('not found', { status: 404 });
      if (url.pathname === '/enqueue' || url.pathname === '/enqueue-batch') {
        let body;
        try { body = await request.json(); } catch (_) { return new Response('bad json', { status: 400 }); }
        const batch = url.pathname === '/enqueue-batch';
        if (batch && (!Array.isArray(body) || !body.length || body.length > 50
          || body.some(item => item?.kind !== 'usage' || typeof item.id !== 'string' || item.id.length > 200))) {
          return new Response('bad batch', { status: 400 });
        }
        const items = [], seen = new Set();
        for (const item of batch ? body : [body]) {
          if (item.id && (seen.has(item.id) || await this.state.storage.get('seen:' + item.id))) continue;
          if (item.id) seen.add(item.id);
          items.push(item);
        }
        if (!items.length) return new Response('duplicate');
        const alarmAt = await this.state.storage.getAlarm();
        // Old deployments flushed hourly; shorten their persisted alarm too.
        if (alarmAt === null || alarmAt > Date.now() + FLUSH_MS) {
          await this.state.storage.setAlarm(Date.now() + FLUSH_MS);
        }
        await this.state.storage.transaction(async txn => {
          for (const item of items) {
            const key = `q:${String(item.ts || Date.now()).padStart(13, '0')}:${crypto.randomUUID()}`;
            await txn.put(key, item);
            if (item.id) await txn.put('seen:' + item.id, true);
          }
        });
        return new Response('ok');
      }
      if (url.pathname === '/flush') {
        const complete = await this.flush();
        return new Response(complete ? 'ok' : 'pending', { status: complete ? 200 : 202 });
      }
      return new Response('not found', { status: 404 });
    });
  }
  alarm() { return this.serial(() => this.flush()); }

  async flush() {
    // Persist a plan BEFORE the first KV write. Keep it until all writes and
    // queue cleanup succeed. Durable shadows avoid KV's stale cached reads.
    let pending = await this.state.storage.get('pending');
    const lastWrite = await this.state.storage.get('lastWrite') || 0;
    if (Date.now() - lastWrite < RETRY_MS) {
      await this.state.storage.setAlarm(lastWrite + RETRY_MS);
      return false;
    }
    try {
      if (!pending) {
        const entries = await this.state.storage.list({ prefix: 'q:', limit: BATCH_SIZE });
        if (!entries.size) return true;
        const kv = this.env.INSTALLS;
        const env = { ...this.env, INSTALLS: {
          get: async key => (await this.state.storage.get('shadow:' + key)) ?? kv.get(key),
        } };
        await flushBufferedStats(env, [...entries.values()], async writes => {
          pending = { keys: [...entries.keys()], writes };
          await this.state.storage.put('pending', pending);
        });
      }
    } catch (error) {
      console.error('StatsBuffer prepare failed; events retained');
      await reportIncident(this.env, { category: 'infrastructure', operation: 'analytics.prepare', code: errorCode(error) });
      await this.state.storage.setAlarm(Date.now() + RETRY_MS);
      return false;
    }
    // If this invocation dies during KV writes, an alarm resumes the plan.
    await this.state.storage.setAlarm(Date.now() + RETRY_MS);
    try {
      // Finish all started writes before returning a failure.
      const results = await Promise.allSettled(pending.writes.map(w => this.env.INSTALLS.put(w.key, w.value, w.options)));
      const failure = results.find(r => r.status === 'rejected');
      if (failure) throw failure.reason;
      await this.state.storage.transaction(async txn => {
        for (const w of pending.writes) await txn.put('shadow:' + w.key, w.value);
        await txn.put('lastWrite', Date.now());
        for (let i = 0; i < pending.keys.length; i += 128) await txn.delete(pending.keys.slice(i, i + 128));
        await txn.delete('pending');
      });
    } catch (error) {
      console.error('StatsBuffer flush failed; persisted batch will retry');
      await reportIncident(this.env, { category: 'infrastructure', operation: 'analytics.flush', code: errorCode(error) });
      await this.state.storage.setAlarm(Date.now() + RETRY_MS);
      return false;
    }
    const rest = await this.state.storage.list({ prefix: 'q:', limit: 1 });
    if (rest.size) await this.state.storage.setAlarm(Date.now() + RETRY_MS);
    else await this.state.storage.deleteAlarm();
    return !rest.size;
  }
}
