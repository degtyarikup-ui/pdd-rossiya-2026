// The per-subject AccountState serializes exchanges and account deletion.
// Revisions prevent a stale device from replacing newer progress. A conflict
// returns the current replica so the client can merge and retry.
const metaKey = 'rs-progress';
const chunkKey = i => 'rs-progress:' + i;
const chunkSize = 16000;
const object = value => value !== null && typeof value === 'object' && !Array.isArray(value);
const counter = value => Number.isSafeInteger(value) && value >= 0;
const json = (body, status = 200) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
function validSnapshot(snapshot) {
  if (!object(snapshot) || !counter(snapshot.epoch) || !object(snapshot.fields)) return false;
  const entries = Object.entries(snapshot.fields);
  return entries.length <= 40000 && entries.every(([key, cell]) => {
    if (key.length > 256 || !Array.isArray(cell) || cell.length !== 2 || !counter(cell[0])) return false;
    const value = cell[1], slash = key.indexOf('/');
    if (slash < 0) {
      if (key === 'longest') return counter(value);
      if (key === 'session') return value === null || object(value);
      return key === 'feed' && (value === null || typeof value === 'string' || object(value));
    }
    const id = key.slice(slash + 1);
    if (!id) return false;
    switch (key.slice(0, slash)) {
      case 'q': return object(value) && typeof value.isCorrect === 'boolean';
      case 'attempt': return id.includes('/') && Array.isArray(value) && value.length === 3 && value.every(counter);
      case 'ticket': case 'exam': return object(value);
      case 'fav': return typeof value === 'boolean';
      case 'day': return /^\d{4}-\d{2}-\d{2}$/.test(id) && value === true;
      case 'score': case 'combo': return counter(value);
      case 'setting': return id === 'themeMode' ? ['system', 'dark', 'light'].includes(value) :
        ['hapticsEnabled','soundEnabled','confirmAnswerEnabled','voiceEnabled'].includes(id) && typeof value === 'boolean';
      case 'history': return Array.isArray(value) && value.length === 3 && typeof value[0] === 'boolean' &&
        typeof value[1] === 'boolean' && counter(value[2]);
      default: return false;
    }
  });
}
export async function exchangeSerbiaProgress(storage, input) {
  if (!object(input) || !counter(input.revision) ||
      (Object.hasOwn(input, 'snapshot') && !validSnapshot(input.snapshot))) {
    return json({ error: 'invalid progress' }, 400);
  }
  const meta = await storage.get(metaKey) || { revision: 0, chunks: 0 };
  if (input.revision !== meta.revision) {
    const pieces = await Promise.all(Array.from({ length: meta.chunks }, (_, i) => storage.get(chunkKey(i))));
    return json({ revision: meta.revision, snapshot: pieces.length ? JSON.parse(pieces.join('')) : { epoch: 0, fields: {} } });
  }
  if (!input.snapshot) return json({ revision: meta.revision });
  const raw = JSON.stringify(input.snapshot);
  const chunks = Math.ceil(raw.length / chunkSize);
  const revision = meta.revision + 1;
  await storage.transaction(async tx => {
    for (let i = 0; i < chunks; i++) await tx.put(chunkKey(i), raw.slice(i * chunkSize, (i + 1) * chunkSize));
    for (let i = chunks; i < meta.chunks; i++) await tx.delete(chunkKey(i));
    await tx.put(metaKey, { revision, chunks });
  });
  return json({ revision });
}
export async function deleteSerbiaAccount(storage, accountKey) {
  await storage.transaction(async tx => {
    const meta = await tx.get(metaKey);
    for (let i = 0; i < (meta?.chunks || 0); i++) await tx.delete(chunkKey(i));
    await tx.delete([accountKey, metaKey]);
  });
}
