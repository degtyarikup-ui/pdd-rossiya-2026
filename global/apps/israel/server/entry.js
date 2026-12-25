import { WorkerEntrypoint } from 'cloudflare:workers';
import { issueSwitch, revokeSwitch } from './admin_switch.js';
import { admin } from './admin.js';
import { adminVersion } from './admin_auth.js';
export { IsraelStoreReviews } from './store_reviews.js';
export { default } from './worker.js';

// Named binding only. The public fetch handler cannot call either method.
export class IsraelAdmin extends WorkerEntrypoint {
  issue(source, expires) { return issueSwitch(this.env, source, expires); }
  revoke(source) { return revokeSwitch(this.env, source); }

  // The Russian admin shell calls this private method after authenticating the
  // operator on its own Worker. The Israel Worker owns the data and executes
  // the same admin routes as its native panel. Nothing is exposed publicly.
  async adminRpc(path, method = 'GET', body = null, query = '') {
    if (typeof path !== 'string' || !/^[a-z0-9/_-]{1,120}$/.test(path)) throw new Error('invalid admin route');
    if (!['GET', 'POST'].includes(method)) throw new Error('invalid admin method');
    const originalPath = path;
    const root = path.split('/')[0];
    if (['stats', 'ai', 'economy', 'users', 'notifications', 'promocodes', 'offers', 'paywall', 'premium-offers', 'paywall-buttons', 'tasks', 'links', 'publications', 'blog', 'threads', 'social', 'support', 'reports', 'telegram'].includes(root)) {
      if (root === 'stats') path = 'analytics';
      else if (root === 'premium-offers') path = 'offers';
      else if (root === 'paywall-buttons') path = 'paywall';
      else if (['ai', 'economy', 'users', 'notifications', 'promocodes', 'offers', 'paywall', 'tasks', 'links', 'publications', 'support', 'reports'].includes(root)) path = root;
      else if (['blog', 'threads', 'social'].includes(root)) path = 'publications';
    }
    const now = Date.now();
    const token = [...crypto.getRandomValues(new Uint8Array(32))].map(b => b.toString(16).padStart(2, '0')).join('');
    const version = await adminVersion(this.env);
    const key = await (async () => {
      const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token));
      return [...new Uint8Array(bytes)].map(b => b.toString(16).padStart(2, '0')).join('');
    })();
    await this.env.IL_DB.prepare('INSERT INTO il_admin_sessions VALUES(?,?,?,?)').bind(key, version, now, now).run();
    try {
      const headers = new Headers({
        origin: 'https://pdd-israel-api.sergei-pdd.workers.dev',
        cookie: '__Host-il_admin=' + token,
        'x-admin-csrf': await (async () => {
          const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode('il-csrf:' + token));
          return [...new Uint8Array(bytes)].map(b => b.toString(16).padStart(2, '0')).join('');
        })(),
      });
      if (body != null) {
        let decoded = null;
        try { decoded = JSON.parse(new TextDecoder().decode(body)); } catch (_) {}
        if (originalPath === 'users/grant-premium' && decoded) {
          decoded = { ...decoded, account: decoded.userId, grant: crypto.randomUUID(), days: decoded.isLifetime ? 365 : decoded.days };
        }
        if (originalPath === 'links' && decoded) {
          decoded = { title: decoded.campaign || 'Ссылка', detail: decoded.page || 'https://pdd-drive.app/', state: 'active' };
        }
        if (originalPath === 'notifications/config' && decoded) {
          decoded = { action: 'settings', popupEnabled: decoded.popupEnabled, streakEnabled: decoded.streakEnabled, pushEnabled: decoded.pushEnabled };
        } else if (['notifications', 'notifications/publish'].includes(originalPath) && decoded && !decoded.action?.match(/^(settings|stop|delete|push)$/)) {
          const end = decoded.persistent ? null : Number(decoded.expiresAt || 0);
          const days = end ? Math.max(1, Math.min(90, Math.ceil((end - Date.now()) / 86400000))) : 7;
          decoded = {
            language: decoded.language || '*',
            kind: decoded.kind === 'push' ? 'banner' : (decoded.inAppKind || decoded.kind || 'news'),
            title: decoded.title || '', body: decoded.body || '',
            destination: decoded.action || 'none', days,
          };
        }
        if (originalPath === 'notifications/delete' && decoded) decoded = { ...decoded, action: 'delete' };
        if (originalPath === 'notifications/toggle' && decoded) decoded = { ...decoded, action: 'stop', enabled: decoded.enabled };
        if (decoded) body = new TextEncoder().encode(JSON.stringify(decoded));
        headers.set('content-type', 'application/json');
      }
      const url = 'https://pdd-israel-api.sergei-pdd.workers.dev/api/admin/' + path + (query ? '?' + query : '');
      const request = new Request(url, { method, headers, body: body == null ? undefined : body });
      let response = await admin(request, this.env, new URL(url));
      if (response.ok && method === 'GET') {
        const type = response.headers.get('content-type') || '';
        if (type.includes('application/json')) {
          let data = await response.json();
          if (path === 'analytics') {
            const points = data.series?.[0] || [], registrations = data.series?.[2] || [];
            const accounts = Number(data.totals?.accounts || 0), active1 = Number(data.totals?.daily || 0), active7 = Number(data.totals?.weekly || 0);
            const installs = (data.series?.[1] || []).reduce((n, point) => n + Number(point.total || 0), 0);
            const timeline = points.map((p, i) => ({
              date: p.date, installs: p.total || 0, views: 0, clicks: 0,
              stores: {}, active: p.total || 0,
            }));
            data.timeline = timeline;
            data.totals = { ...(data.totals || {}), accounts, premium: Number(data.totals?.premium || 0), installs, grandTotal: installs, views: 0, clicks: 0 };
            data.users = {
              registered: accounts, active1, active7, premium: Number(data.totals?.premium || 0),
              registrations: registrations.reduce((n, p) => n + (p.total || 0), 0),
              registrationsByDay: Object.fromEntries(registrations.map(p => [p.date, p.total || 0])),
              authProviders: [], acquisition: {}, byCountry: [],
            };
            data.sources = []; data.targets = []; data.platforms = []; data.countries = [];
            data.usage = { activity: { days: timeline.map(p => ({ date: p.date, total: p.active, android: 0, ios: 0 })), periodTotal: timeline.reduce((n,p) => n+p.active,0) }, features: {}, timeline };
            data.storeReports = [];
          } else if (path === 'users') {
            data.users = (data.rows || []).map(row => ({
              id: row.id, name: row.name || 'Пользователь', email: row.email || '',
              provider: 'guest', createdAt: row.created ? new Date(row.created).toISOString() : null,
              lastSeenAt: row.created ? new Date(row.created).toISOString() : null,
              isPremium: Number(row.premium_until || 0) > Date.now(),
              premiumExpiresAt: row.premium_until ? new Date(row.premium_until).toISOString() : null,
            }));
            if (originalPath === 'users/detail') data = { ok: true, user: data.users[0] || null, admin: null, progress: null, weeklyGame: null };
          } else if (path === 'tasks') {
            data.tasks = (data.rows || []).map(row => ({
              id: row.id, text: row.title, detail: row.detail, status: ({ todo: 'idea', doing: 'in_progress', done: 'released', archive: 'archived' })[row.state] || 'idea',
              createdAt: row.updated, updatedAt: row.updated, attachments: [], assignee: '', priority: 'normal',
            }));
          } else if (path === 'links') {
            data.links = (data.rows || []).map(row => ({ id: row.id, campaign: row.title, source: 'il', page: row.detail, createdAt: row.updated }));
          } else if (path === 'publications') {
            if (originalPath === 'blog') data = { articles: [] };
            else if (originalPath.startsWith('threads')) data = { queue: [] };
            else data = { items: [] };
          } else if (path === 'ai') {
            const total = (data.rows || []).reduce((n, row) => n + Number(row.n || 0), 0);
            if (originalPath === 'ai/stats') data.stats = { totalRequests: total, todayRequests: Number(data.rows?.[0]?.n || 0), totalTokens: 0, promptTokens: 0, candidateTokens: 0, costUsd: 0, costRub: 0, activeModel: data.config?.model || 'il-ai' };
            if (originalPath === 'ai/logs') data.logs = data.rows || [];
          } else if (path === 'economy') {
            if (originalPath === 'economy/platega') data = { ok: true, configured: false, balances: [] };
            else if (originalPath === 'economy/stats') data = { ok: true, period: 'month', revenue: {}, expenses: {}, profit: {}, fx: { rubPerUsd: 1, effectiveDate: new Date().toISOString().slice(0, 10), stale: true }, periodInfo: {}, withdrawalSummary: {}, cloudflare: {}, config: {}, usd: { targetMonthlyProfitUsd: 0 } };
          } else if (path === 'offers') {
            const config = data.config || {};
            data = { settings: { revision: Date.now(), sbpMode: 'standard', draftPriceRub: 0, promotionPriceRub: 0, nativeQuarter: { appstore: 'standard', googleplay: 'standard' }, storeTrials: { appstore: false, googleplay: false } }, catalog: { tariffs: { threeMonths: { priceRub: Number(config.priceRub || 0) } } } };
          } else if (path === 'paywall') {
            const config = data.config || {};
            data = { standard: config.standard || { enabled: true, action: 'plans', label: 'Premium' }, lava: config.lava || { enabled: false, action: 'plans', label: 'Premium', url: '' }, appstore: { enabled: true, action: 'plans', label: 'Premium' }, googleplay: { enabled: true, action: 'plans', label: 'Premium' } };
          } else if (path === 'notifications') {
            data.pushConfigured = !!data.fcm;
            data.messages = (data.rows || []).map(row => ({
              ...JSON.parse(row.payload || '{}'), id: row.id, createdAt: row.start_ms,
              expiresAt: row.end_ms, sent: row.sent, views: row.views || 0, clicks: row.clicks || 0,
            }));
          } else if (path === 'promocodes') {
            data.codes = (data.rows || []).map(row => ({ code: row.code, days: row.days, uses: Number(row.used || 0), maxUses: row.quota ?? null, enabled: Boolean(row.enabled), createdAt: row.created ? new Date(row.created).toISOString() : null, startsAt: null, expiresAt: null, title: '', notes: '', revision: 1 }));
          }
          response = Response.json(data, { status: response.status, headers: response.headers });
        }
      }
      return { status: response.status, headers: [...response.headers], body: new Uint8Array(await response.arrayBuffer()) };
    } finally {
      await this.env.IL_DB.prepare('DELETE FROM il_admin_sessions WHERE key=?').bind(key).run();
    }
  }
}
