import { reportRange } from './periods.js';
import { diagnosticStatus } from './diagnostics.js';

const local = new Intl.DateTimeFormat('ru-RU', {
  timeZone:'Asia/Jerusalem', day:'2-digit',month:'2-digit',hour:'2-digit',minute:'2-digit',hourCycle:'h23',
});
export const stamp = ms => local.format(ms) + ' · Израиль';

export async function enqueueDaily(db, now) {
  const range = reportRange(now);
  if (!range) return;
  const end = range.at(-1);
  await db.batch(['daily','premium'].map(kind => db.prepare(
    'INSERT OR IGNORE INTO il_tg_queue(kind,created,bucket) VALUES(?,?,?)'
  ).bind(kind,end,kind+'/'+end)));
}

const graph = values => {
  const max = Math.max(...values,1);
  return values.map(n => '▁▂▃▄▅▆▇█'[Math.round(7*n/max)]).join('');
};

export async function summary(db, end, premium) {
  const range = reportRange(end);
  const start = range.at(-2);
  const period = stamp(start).split(' ·')[0] + ' — ' + stamp(end);
  const sources = premium ? ['il_store','il_grants','il_redemptions','il_invites']
    : ["il_installs WHERE kind='new' AND", 'il_accounts', "il_events WHERE type='usage' AND",
       "il_events WHERE type='diagnostics' AND",'il_reports','il_store'];
  const rows = await db.batch(sources.map(src => {
    const from = src.includes(' WHERE ') ? src : src+' WHERE';
    const field = src.includes('usage') ? 'DISTINCT device' : '*';
    const columns = range.slice(1).map((_,i) =>
      'count('+field+') FILTER (WHERE created>=? AND created<?) d'+i);
    return db.prepare('SELECT '+columns.join(',')+' FROM '+from+' created>=? AND created<?')
      .bind(...range.slice(1).flatMap((to,i)=>[range[i],to]),range[0],end);
  }));
  const week = rows.map(r=>range.slice(1).map((_,i)=>r.results[0]['d'+i]));
  const labels = premium ? ['Новые покупки','Выдачи вручную','Промокоды','Приглашения']
    : ['Первые запуски','Новые аккаунты','Активные устройства','Диагностика','Жалобы на вопросы','Покупки'];
  const lines = labels.map((title,i)=>graph(week[i])+'   '+title+' · '+week[i].at(-1));
  if (premium) {
    const row = await db.prepare('SELECT count(*) n FROM il_entitlements WHERE premium_until>?').bind(end).first();
    lines.push('Активный Premium · '+row.n);
  }
  return [(premium?'⭐ Premium':'📊 Итоги за сутки')+' · ПДД Израиль',period,'',...lines,'',
    'Графики за 7 суток, число справа за последние сутки.'].join('\n');
}

// Keep arbitrary free text, email addresses, device IDs and credentials out of Telegram.
const technical = value => typeof value==='string' && /^[a-z][a-z0-9_.-]{0,53}$/i.test(value) &&
  !/\d{6}|[a-z0-9]{26}/i.test(value) ? value : '';
export const version = value => /^\d{1,3}(?:\.\d{1,3}){1,3}(?:\+\d{1,5})?$/.test(value) ? value : '';
export function diagnostic(ref) {
  const [category,operation,code,provider,app,platform] = JSON.parse(ref);
  const status = diagnosticStatus({category,operation,code});
  const text = [status.title,technical(operation),technical(code),
    technical(provider),technical(platform),version(app)].filter(Boolean).join(' · ');
  return {...status,text};
}

export async function errorExport(db, all) {
  const since = Date.now() - (all ? 90 : 1)*86400000;
  const {results} = await db.prepare(`SELECT created,ref,repeats FROM il_tg_queue
    WHERE created>=? AND kind='error' ORDER BY created DESC LIMIT 5000`).bind(since).all();
  const lines = ['Время (Иерусалим)\tГруппа ошибок\tСобытия'];
  for (const row of results) {
    const info = diagnostic(row.ref);
    if (info.level !== 'recovered') lines.push([stamp(row.created),info.text,row.repeats].join('\t'));
  }
  return lines.join('\n');
}
