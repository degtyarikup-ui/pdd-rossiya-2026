// Usage is stored alongside existing day counters: no extra KV writes per event.
export const USAGE_FROM = '2026-10-08';
export const USAGE_COLLECTION_FROM = {
  marathon: '2026-10-27', road_signs: '2026-10-27',
  violator: '2026-11-04', mistakes: '2026-11-04', favorites: '2026-11-04',
  drive: '2026-12-22',
};
// Hidden or retired modes can still arrive alongside current modes in an offline batch.
export const USAGE_FEATURES = ['tickets', 'topics', 'exam', 'marathon', 'mistakes', 'favorites', 'feed', 'game', 'sign_swiper', 'traffic_controller', 'roundabout', 'crossroads', 'road_signs', 'parking', 'violator', 'drive'];
const USAGE_EVENTS = [...USAGE_FEATURES, 'app_open'];
const DAY = 86400000;

export async function acceptUsage(request, env, { jsonResponse, trackStatsBatch }, now = Date.now()) {
  if (!env.INSTALLS || !env.STATS) return jsonResponse({ error: 'storage unavailable' }, 503);
  let body;
  try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'bad json' }, 400); }
  // Existing Flutter clients send TargetPlatform.iOS.name as "iOS".
  const platform = body?.platform === 'iOS' ? 'ios' : body?.platform;
  if (!/^[a-f0-9]{32}$/.test(body?.installId || '') || !Array.isArray(body?.events)
    || !body.events.length || body.events.length > 50
    || !['android', 'ios', 'web'].includes(platform)) return jsonResponse({ error: 'bad usage batch' }, 400);
  if (body.events.some(e => !e || !/^[a-f0-9]{32}$/.test(e.id || '') || !USAGE_EVENTS.includes(e.feature)
    || !Number.isSafeInteger(e.ts) || e.ts < now - 90 * DAY || e.ts > now + 5 * 60000
    || new Date(e.ts + 3 * 3600000).toISOString().slice(0, 10) < USAGE_FROM)) {
    return jsonResponse({ error: 'bad usage event' }, 400);
  }
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode('usage:' + body.installId));
  const installation = [...new Uint8Array(digest)].map(b => b.toString(16).padStart(2, '0')).join('').slice(0, 32);
  // Await durable acceptance. A partially accepted batch is safe to resend.
  await trackStatsBatch(env, body.events.map(event => ({
    id: 'usage:' + installation + ':' + event.id, kind: 'usage', ts: event.ts,
    feature: event.feature, installation, platform,
  })));
  return jsonResponse({ ok: true });
}

export function applyUsage(day, item) {
  if (!USAGE_EVENTS.includes(item.feature) || !/^[a-f0-9]{32}$/.test(item.installation || '')) return;
  // One installation per Moscow day, whether signed in or anonymous.
  // App opens use the same durable outbox and batched KV write as mode starts.
  const activity = day.activity ||= {};
  activity[item.installation] = ['android', 'ios', 'web'].includes(item.platform) ? item.platform : 'unknown';
  if (item.feature === 'app_open') return;
  const features = day.usage ||= {};
  const feature = features[item.feature] ||= { starts: 0, installations: {} };
  feature.starts++;
  feature.installations[item.installation] = true;
}

// Only aggregates leave the admin API. Unique installations are a union over
// the selected period, never a sum of daily uniques.
export function usageSnapshot(days, app = 'all') {
  const totals = Object.fromEntries(USAGE_FEATURES.map(key => [key, { starts: 0, ids: new Set() }]));
  const timeline = days.map(({ date, data }) => {
    const features = {};
    for (const key of USAGE_FEATURES) {
      const available = date >= (USAGE_COLLECTION_FROM[key] || USAGE_FROM);
      const feature = ['all', 'ru'].includes(app) ? data?.usage?.[key] : null;
      const ids = Object.keys(feature?.installations || {});
      totals[key].starts += feature?.starts || 0;
      for (const id of ids) totals[key].ids.add(id);
      features[key] = { starts: available ? feature?.starts || 0 : null, installations: available ? ids.length : null };
    }
    return { date, features };
  });
  const activeInstallations = new Set();
  const activity = { from: USAGE_FROM, days: days.map(({ date, data }) => {
    if (date < USAGE_FROM) return { date, total: null };
    const installations = new Map();
    if (['all', 'ru'].includes(app)) {
      // Historical mode starts already include guests. Union the IDs instead
      // of adding feature totals or account activity (both would double count).
      for (const feature of USAGE_FEATURES) {
        for (const id of Object.keys(data?.usage?.[feature]?.installations || {})) installations.set(id, 'unknown');
      }
      for (const [id, platform] of Object.entries(data?.activity || {})) installations.set(id, platform);
    }
    for (const id of installations.keys()) activeInstallations.add(id);
    const row = { date, total: installations.size, android: 0, ios: 0, web: 0, unknown: 0 };
    for (const platform of installations.values()) row[['android', 'ios', 'web'].includes(platform) ? platform : 'unknown']++;
    return row;
  }) };
  activity.periodTotal = activity.days.some(day => day.total != null) ? activeInstallations.size : null;
  return { from: USAGE_FROM, activity, collectionFrom: Object.fromEntries(USAGE_FEATURES.map(key => [key, USAGE_COLLECTION_FROM[key] || USAGE_FROM])), timeline, features: Object.fromEntries(USAGE_FEATURES.map(key => [key, {
    starts: totals[key].starts, installations: totals[key].ids.size,
  }])) };
}
