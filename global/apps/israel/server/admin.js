import { authenticate } from './admin_auth.js';
import { billingMode, defaults, setting, save } from './config.js';
import { requireThat, readBody, json, text, ApiError } from './http.js';
import { configured } from './billing.js';
import { sendPush } from './services.js';
import { periods, analyticsRange } from './periods.js';
import { telegramStatus, reviewRequest } from './telegram.js';
import { setTelegramAvatar } from './telegram_avatar.js';
import { panel } from './panel.js';
import { diagnosticStatus } from './diagnostics.js';

const dayMs = 86400000;
const work = ['tasks', 'links', 'publications'];
function integer(n, min, max) {
  requireThat(Number.isSafeInteger(+n) && +n >= min && +n <= max);
  return +n;
}
function field(s, length) {
  requireThat(typeof s === 'string' && s.trim() && s.length <= length);
  return s.trim();
}
function url(s) {
  requireThat(
    /^https:\/\/[^\s\\]+$/.test(s) && URL.canParse(s) && !new URL(s).username && !new URL(s).password,
  );
  return s;
}
async function rows(db, sql, ...args) {
  return (
    await db
      .prepare(sql)
      .bind(...args)
      .all()
  ).results;
}
async function analytics(db, days) {
  const now = Date.now(),
    { keys, start } = analyticsRange(now, days);
  const [totals, activity, installs, users, features, sales] = await db.batch([
    db
      .prepare(
        `SELECT (SELECT count(*) FROM il_accounts) accounts,
      (SELECT count(*) FROM il_entitlements WHERE premium_until>?) premium,
      (SELECT count(DISTINCT device) FROM il_events WHERE type='usage' AND created>=?) daily,
      (SELECT count(DISTINCT device) FROM il_events WHERE type='usage' AND created>=?) weekly`,
      )
      .bind(now, now - dayMs, now - 7 * dayMs),
    ...["il_events WHERE type='usage' AND", "il_installs WHERE kind='new' AND", 'il_accounts WHERE'].map(
      (from, i) =>
        db
          .prepare(
            'SELECT CAST(created/3600000 AS INTEGER) h,' +
              (i === 0 ? "json_extract(data,'$.platform') platform,device" : 'platform,count(*) n') +
              ' FROM ' +
              from +
              ' created>=? GROUP BY h,platform' +
              (i === 0 ? ',device' : '') +
              ' LIMIT 60000',
          )
          .bind(start),
    ),
    db
      .prepare(
        "SELECT json_extract(data,'$.feature') name,count(*) n FROM il_events WHERE type='usage' AND created>=? GROUP BY name",
      )
      .bind(start),
    db
      .prepare('SELECT store,product,count(*) n FROM il_store WHERE created>=? GROUP BY store,product')
      .bind(start),
  ]);
  const cache = new Map();
  const series = [activity, installs, users].map((data, i) => {
    requireThat(data.results.length < 60000, 503, 'range_too_large');
    const points = keys.map((date) => ({ date, total: 0, android: 0, ios: 0 })),
      seen = new Set();
    for (const r of data.results) {
      if (!cache.has(r.h)) cache.set(r.h, keys.indexOf(periods(r.h * 3600000).day));
      const point = points[cache.get(r.h)];
      if (!point) continue;
      if (!i) {
        const k = point.date + r.device;
        if (seen.has(k)) continue;
        seen.add(k);
      }
      point.total += r.n || 1;
      if (['android', 'ios'].includes(r.platform)) point[r.platform] += r.n || 1;
    }
    return points;
  });
  return { totals: totals.results[0], series, features: features.results, sales: sales.results };
}

async function read(env, path, q) {
  const db = env.IL_DB;
  if (path === 'analytics') return analytics(db, integer(q.get('days') || 7, 1, 90));
  if (work.includes(path))
    return {
      rows: await rows(db, 'SELECT * FROM il_work WHERE section=? ORDER BY updated DESC LIMIT 300', path),
    };
  if (path === 'users') {
    const search = '%' + text(q.get('q'), 120) + '%';
    return {
      rows: await rows(
        db,
        `SELECT id,json_extract(profile,'$.name') name,json_extract(profile,'$.email') email,created,premium_until,revision FROM il_entitlements WHERE id LIKE ? OR profile LIKE ? ORDER BY created DESC LIMIT 51 OFFSET ?`,
        search,
        search,
        integer(q.get('offset') || 0, 0, 1e7),
      ),
    };
  }
  if (path === 'support') {
    const threads = await rows(
      db,
      `WITH tickets AS MATERIALIZED (SELECT ref,id FROM il_tg_queue WHERE kind='support'),
      latest AS (
        SELECT m.client,m.id,m.ts FROM il_messages m
        WHERE m.rowid=(SELECT rowid FROM il_messages WHERE client=m.client ORDER BY ts DESC,rowid DESC LIMIT 1)
        ORDER BY m.ts DESC LIMIT 200
      )
      SELECT m.client,substr(m.text,1,140) text,m.sender,m.ts,m.mime,m.kind,t.topic,
        (SELECT language FROM il_messages WHERE client=m.client AND sender='user' ORDER BY ts DESC,rowid DESC LIMIT 1) language,
        q.id ticket
      FROM latest l JOIN il_messages m ON m.id=l.id
      LEFT JOIN il_tg_threads t ON t.client=m.client
      LEFT JOIN tickets q ON q.ref=(SELECT id FROM il_messages WHERE client=m.client ORDER BY ts,rowid LIMIT 1)
      ORDER BY m.ts DESC`,
    );
    const topic = q.get('topic');
    requireThat(!topic || /^\d{1,14}$/.test(topic));
    const client = topic ? (await db.prepare('SELECT client FROM il_tg_threads WHERE topic=?')
      .bind(Number(topic)).first())?.client || '' : q.get('client') || threads[0]?.client || '';
    const messages = client
      ? await rows(
          db,
          'SELECT id,sender,text,mime,ts,kind FROM il_messages WHERE client=? ORDER BY ts DESC,rowid DESC LIMIT 200',
          client,
        )
      : [];
    return { threads, client, messages: messages.reverse() };
  }
  if (path === 'reports')
    return { rows: await rows(db, 'SELECT * FROM il_reports ORDER BY done,created DESC LIMIT 300') };
  if (path === 'promocodes')
    return {
      rows: await rows(
        db,
        'SELECT p.*,(SELECT count(*) FROM il_redemptions r WHERE r.code=p.code) used FROM il_promos p ORDER BY p.created DESC LIMIT 500',
      ),
    };
  if (path === 'notifications')
    return {
      config: await setting(db, 'notices'),
      fcm: !!env.IL_FCM,
      rows: await rows(
        db,
        `SELECT b.*, coalesce(m.views,0) views, coalesce(m.clicks,0) clicks
      FROM il_broadcasts b LEFT JOIN (
        SELECT json_extract(data,'$.campaignId') campaign,
          sum(json_extract(data,'$.event')='view') views, sum(json_extract(data,'$.event')='click') clicks
        FROM il_events WHERE type='notifications' GROUP BY campaign
      ) m ON m.campaign=b.id ORDER BY b.start_ms DESC LIMIT 100`,
      ),
    };
  if (path === 'ai')
    return {
      config: await setting(db, 'ai'),
      connected: !!env.IL_AI,
      rows: await rows(db, 'SELECT day,sum(calls) n FROM il_ai GROUP BY day ORDER BY day DESC LIMIT 30'),
    };
  if (path === 'offers' || path === 'paywall')
    return {
      config: path === 'offers' ? defaults.offers : await setting(db, path),
      mode: env.IL_BILLING_MODE || 'off',
      appleMode: billingMode(env,'appstore'),
      googleMode: billingMode(env,'googleplay'),
      apple: configured(env, 'appstore'),
      google: configured(env, 'googleplay'),
    };
  if (path === 'economy')
    return {
      rows: await rows(
        db,
        'SELECT store,product,created,expires FROM il_store ORDER BY created DESC LIMIT 100',
      ),
      expenses: await rows(db, 'SELECT title,minor,currency,created FROM il_expenses ORDER BY created DESC LIMIT 100'),
      grants: await rows(db, 'SELECT created,days,account FROM il_grants ORDER BY created DESC LIMIT 100'),
    };
  if (path === 'diagnostics')
    return {
      telegram: await telegramStatus(env, q.get('webhook') === '1'),
      google: !!env.IL_GOOGLE_AUDIENCE,
      fcm: !!env.IL_FCM,
      ai: !!env.IL_AI,
      rows: (await rows(
        db,
        "SELECT created,data FROM il_events WHERE type='diagnostics' ORDER BY created DESC LIMIT 100",
      )).map(row => ({...row, ...diagnosticStatus(JSON.parse(row.data))})),
    };
  throw new ApiError(404, 'not_found');
}

async function mutate(env, path, b) {
  const db = env.IL_DB,
    now = Date.now(),
    id = crypto.randomUUID();
  const run = (sql, ...args) =>
    db
      .prepare(sql)
      .bind(...args)
      .run();
  if (work.includes(path)) {
    const states = {
      tasks: ['todo', 'doing', 'done', 'archive'],
      links: ['active', 'archive'],
      publications: ['draft', 'approved', 'archive'],
    }[path];
    requireThat(states.includes(b.state));
    const detail = path === 'links' ? url(field(b.detail, 1600)) : text(b.detail, 10000);
    if (b.id) {
      const result = await run(
        'UPDATE il_work SET title=?,detail=?,state=?,updated=? WHERE section=? AND id=? AND updated=?',
        field(b.title, 160),
        detail,
        b.state,
        now,
        path,
        b.id,
        Number(b.updated),
      );
      requireThat(result.meta.changes, 409, 'stale');
    } else
      await run(
        'INSERT INTO il_work(id,section,title,detail,state,updated) VALUES(?,?,?,?,?,?)',
        id,
        path,
        field(b.title, 160),
        detail,
        b.state,
        now,
      );
  } else if (path === 'economy') {
    requireThat(/^[a-f0-9-]{36}$/.test(b.expense) && ['ILS','USD','EUR'].includes(b.currency));
    const amount = field(b.amount, 12).replace(',', '.');
    requireThat(/^\d{1,8}(?:\.\d{1,2})?$/.test(amount));
    const minor = integer(Math.round(Number(amount)*100), 1, 9999999999);
    await run('INSERT OR IGNORE INTO il_expenses VALUES(?,?,?,?,?)',
      b.expense, field(b.title, 100), minor, b.currency, now);
  } else if (path === 'users') {
    requireThat(typeof b.grant === 'string' && /^[a-f0-9-]{36}$/.test(b.grant));
    requireThat(typeof b.account === 'string' && b.account.length <= 240);
    await run(
      'INSERT OR IGNORE INTO il_grants VALUES(?,?,?,?)',
      b.grant,
      field(b.account, 240),
      integer(b.days, 1, 365),
      now,
    );
  } else if (path === 'support') {
    const closed = b.close === true;
    const result = await run(
      `INSERT INTO il_messages(id,client,text,ts,sender,kind)
      SELECT ?,?,?,?,'support',? WHERE
        (SELECT coalesce(kind,'') FROM il_messages WHERE client=? ORDER BY ts DESC,rowid DESC LIMIT 1) != 'closed'`,
      id,
      field(b.client, 250),
      closed ? '' : field(b.text, 5000),
      now,
      closed ? 'closed' : null,
      b.client,
    );
    requireThat(result.meta.changes, 404);
  } else if (path === 'reports') {
    await run('UPDATE il_reports SET done=? WHERE id=?', b.done ? 1 : 0, b.id);
  } else if (path === 'promocodes') {
    const code = field(b.code, 32).toUpperCase();
    requireThat(/^[A-Z0-9]{3,32}$/.test(code));
    if (b.toggle) await run('UPDATE il_promos SET enabled=? WHERE code=?', b.enabled ? 1 : 0, code);
    else {
      const result = await run(
        'INSERT OR IGNORE INTO il_promos SELECT ?,?,?,1,? WHERE NOT EXISTS(SELECT 1 FROM il_referrals WHERE code=?)',
        code,
        integer(b.days, 1, 365),
        integer(b.quota, 1, 100000),
        now,
        code,
      );
      requireThat(result.meta.changes, 409, 'duplicate_code');
    }
  } else if (path === 'ai') {
    await save(db, path, {
      enabled: !!b.enabled,
      guest: integer(b.guest, 0, 50),
      premium: integer(b.premium, 0, 200),
      cap: integer(b.cap, 1, 2000),
    });
  } else if (path === 'paywall') {
    const enabled = !!b.link;
    await save(db, path, {
      revision: now,
      standard: { enabled: true, action: 'plans', label: text(b.first, 36) },
      lava: {
        enabled,
        action: enabled ? 'link' : 'plans',
        label: enabled ? field(b.second, 36) : '',
        url: enabled ? url(field(b.link, 2048)) : '',
      },
    });
  } else if (path === 'notifications') {
    if (b.action === 'settings') {
      requireThat(!b.pushEnabled || env.IL_FCM);
      await save(db, 'notices', {
        popupEnabled: !!b.popupEnabled,
        streakEnabled: !!b.streakEnabled,
        pushEnabled: !!b.pushEnabled,
      });
    } else if (b.action === 'stop') {
      await run('UPDATE il_broadcasts SET end_ms=min(end_ms,?) WHERE id=?', now, b.id);
    } else if (b.action === 'delete') {
      await run('DELETE FROM il_broadcasts WHERE id=?', b.id);
    } else if (b.action === 'push') {
      requireThat((await setting(db, 'notices')).pushEnabled && b.confirm === 'il');
      const row = await db
        .prepare(
          'UPDATE il_broadcasts SET sent=? WHERE id=? AND sent IS NULL AND start_ms<=? AND end_ms>? RETURNING *',
        )
        .bind(now, b.id, now, now)
        .first();
      requireThat(row, 409, 'already_sent');
      try {
        await sendPush(env, row);
      } catch (error) {
        if (error instanceof ApiError) await run('UPDATE il_broadcasts SET sent=NULL WHERE id=?', b.id);
        throw error;
      }
    } else {
      requireThat(
        ['he', 'ru', 'en', '*'].includes(b.language) &&
          ['popup', 'banner', 'news', 'profile', 'paywall'].includes(b.kind),
      );
      requireThat(
        ['none', 'support', 'premium', 'feed', 'tickets', 'topics', 'settings'].includes(b.destination),
      );
      const payload = {
        kind: b.kind,
        title: field(b.title, 100),
        body: field(b.body, 500),
        action: b.destination,
      };
      await run(
        'INSERT INTO il_broadcasts(id,language,payload,start_ms,end_ms) VALUES(?,?,?,?,?)',
        id,
        b.language,
        JSON.stringify(payload),
        now,
        now + integer(b.days, 1, 90) * dayMs,
      );
    }
  } else if (path === 'fcm-check') {
    await sendPush(
      env,
      { id, language: '*', payload: JSON.stringify({ title: 'Validation', body: 'No delivery' }) },
      true,
    );
  } else throw new ApiError(404, 'not_found');
  return json({ ok: true });
}

export async function admin(request, env, url) {
  if (url.pathname === '/admin') return panel();
  const path = url.pathname.slice('/api/admin/'.length);
  const auth = await authenticate(request, env, path);
  if (auth) return auth;
  if (path === 'reviews/status' || path === 'reviews/poll') {
    const poll = path === 'reviews/poll';
    requireThat(request.method === (poll ? 'POST' : 'GET'), 405);
    return reviewRequest(env, poll ? 'poll' : 'status');
  }
  if (path === 'telegram/avatar') {
    requireThat(request.method === 'GET', 405);
    try { return json(await setTelegramAvatar(env)); }
    catch (error) { return json({ ok: false, error: error?.message || 'telegram_avatar_failed' }, 502); }
  }
  if (request.method === 'POST') return mutate(env, path, await readBody(request, 32768));
  if (path === 'photo') {
    const data = await rows(
      env.IL_DB,
      'SELECT mime,bytes FROM il_messages JOIN il_images ON message=id WHERE id=? ORDER BY part',
      url.searchParams.get('id'),
    );
    requireThat(data.length, 404);
    return new Response(new Blob(data.map((r) => new Uint8Array(r.bytes))), {
      headers: {
        'Content-Type': data[0].mime,
        'X-Content-Type-Options': 'nosniff',
        'Cache-Control': 'no-store',
      },
    });
  }
  return json({ ok: true, ...(await read(env, path, url.searchParams)) });
}
