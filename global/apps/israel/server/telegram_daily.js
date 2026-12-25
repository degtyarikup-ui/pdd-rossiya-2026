import { defaults } from './config.js';
import { reportRange } from './periods.js';
import { renderDailyChart } from './telegram_chart.js';

export async function enqueueDaily(db, now) {
  const range = reportRange(now);
  if (!range) return;
  const end = range.at(-1);
  await db.batch(['daily','premium','error_digest'].map(kind => db.prepare(
    'INSERT OR IGNORE INTO il_tg_queue(kind,created,bucket) VALUES(?,?,?)'
  ).bind(kind,end,kind+'/'+end)));
}

const dayKey = new Intl.DateTimeFormat('sv-SE', {
  timeZone: 'Asia/Jerusalem', year: 'numeric', month: '2-digit', day: '2-digit',
});
const months = ['янв','фев','мар','апр','май','июн','июл','авг','сен','окт','ноя','дек'];
function period(range) {
  const date = ms => {
    const [, month, day] = dayKey.format(ms).split('-');
    return Number(day) + ' ' + months[Number(month) - 1];
  };
  return date(range.at(-2)) + ' 22:00 — ' + date(range.at(-1)) + ' 22:00 Иерусалим';
}

const number = n => String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ' ');

// One confirmed store receipt is one purchase. Refreshes change expiry, not
// created. The encrypted check can be gone after deletion of the account.
const purchases = `il_store s WHERE store IN ('appstore','googleplay')
  AND NOT EXISTS (SELECT 1 FROM il_receipt_checks c WHERE c.receipt=s.receipt AND c.mode='test')`;

// Use the actual seven local cutoffs, including 23/25-hour days. Bring only
// counters out of D1, never subjects, profiles, product IDs or raw events.
function series(db, range, source) {
  const columns = range.slice(1).map((_, i) =>
    'count(*) FILTER (WHERE created>=? AND created<?) d' + i);
  return db.prepare('SELECT ' + columns.join(',') + ' FROM ' + source + ' created>=? AND created<?')
    .bind(...range.slice(1).flatMap((to, i) => [range[i], to]), range[0], range.at(-1));
}

async function readReport(db, end, premium) {
  const range = reportRange(end);
  if (!range) throw new RangeError('Expected a 22:00 Jerusalem report cutoff');
  const queries = premium ? [
    series(db, range, purchases + " AND store='appstore' AND"),
    series(db, range, purchases + " AND store='googleplay' AND"),
    db.prepare(`SELECT
      count(DISTINCT subject) buyers,
      count(DISTINCT subject) FILTER (WHERE product=?3) monthly,
      count(DISTINCT subject) FILTER (WHERE product=?4) halfYear,
      count(*) FILTER (WHERE product NOT IN (?3,?4)) unknownPlans,
      (SELECT count(*) FROM il_grants WHERE created>=?1 AND created<?2) grants,
      (SELECT count(*) FROM il_redemptions WHERE created>=?1 AND created<?2) promos,
      (SELECT count(*) FROM il_invites WHERE created>=?1 AND created<?2) invites,
      (SELECT count(*) FROM il_accounts a WHERE a.created<?2 AND (a.premium_until>?2 OR EXISTS (
        SELECT 1 FROM il_receipt_checks c JOIN il_store i USING(receipt)
        WHERE c.account=a.id AND c.mode='production' AND i.created<?2 AND i.expires>?2
      ))) active
      FROM ${purchases} AND created>=?1 AND created<?2`).bind(
        range.at(-2), range.at(-1),
        defaults.offers.plans.find(plan => plan.months === 1).productId,
        defaults.offers.plans.find(plan => plan.months === 6).productId,
      ),
  ] : [
    series(db, range, "il_installs WHERE kind='new' AND"),
    series(db, range, "il_accounts WHERE id<>'review_play_il' AND"),
    db.prepare(`SELECT
      (SELECT count(*) FROM ${purchases} AND created>=?1 AND created<?2) sales,
      (SELECT count(*) FROM il_reports WHERE created>=?1 AND created<?2) reports,
      (SELECT count(DISTINCT device) FROM il_events WHERE type='usage' AND created>=?1 AND created<?2) devices,
      (SELECT count(*) FROM il_events WHERE type='diagnostics' AND created>=?1 AND created<?2) diagnostics`)
      .bind(range.at(-2), range.at(-1)),
  ];
  const [a, b, stats] = (await db.batch(queries)).map(r => r.results[0]);
  const [first, second] = premium ? ['appstore', 'googleplay'] : ['installs', 'registrations'];
  const points = range.slice(1).map((to, i) => ({
    date: dayKey.format(to), [first]: a['d' + i], [second]: b['d' + i],
  }));
  const data = { ...points.at(-1), ...stats };
  const text = premium ? premiumText(data, period(range)) : generalText(data, period(range));
  return { text, points };
}

function generalText(data, dates) {
  // The IL client records no marketing attribution. A device platform is
  // not an acquisition channel. AI quota totals use midnight, not 22:00.
  const source = (title, total) => total ? [
    '<b>' + title + '</b>', 'Без записанного источника: <b>' + number(total) + '</b>', '',
  ] : [];
  return [
    '📊 <b>Итоги за сутки</b>', '<i>' + dates + '</i>', '',
    '🌐 <b>Сайт</b>',
    'Просмотры: <b>—</b>',
    'Переходы в магазины: <b>—</b>', '',
    '📱 <b>Приложение</b>',
    'Первые запуски: <b>' + number(data.installs) + '</b>',
    'Новые аккаунты: <b>' + number(data.registrations) + '</b>',
    'Покупки Premium: <b>' + number(data.sales) + '</b>',
    'Активные устройства: <b>' + number(data.devices) + '</b>',
    'Диагностика: <b>' + number(data.diagnostics) + '</b>', '',
    ...source('Источники первых запусков', data.installs),
    ...source('Источники новых аккаунтов', data.registrations),
    '🚩 Жалобы: <b>' + number(data.reports) + '</b>',
    '🤖 ИИ-запросы: <b>—</b>',
    '<i>— нет данных</i>',
  ].join('\n');
}

function premiumText(data, dates) {
  const total = data.appstore + data.googleplay;
  const methods = [['App Store', data.appstore], ['Google Play', data.googleplay]];
  const plan = count => data.unknownPlans ? '—' : number(count);
  // IL stores the confirmed subscription, not the price paid or a currency.
  return [
    '<b>Premium за сутки</b>', '<i>' + dates + '</i>', '',
    '⭐ Покупатели: <b>' + number(data.buyers) + '</b>',
    ...(data.buyers === total ? [] : ['Подтверждённые покупки: <b>' + number(total) + '</b>']),
    '', '📅 <b>Какие тарифы купили</b>',
    'На месяц: <b>' + plan(data.monthly) + '</b>',
    'На 6 месяцев: <b>' + plan(data.halfYear) + '</b>',
    '', '💳 <b>Как оплатили</b>',
    ...methods.map(([label, count]) => label + ': <b>' + number(count) + '</b>'),
    ...(total ? ['', '📍 <b>Откуда пришли и как оплатили</b>',
      ...methods.filter(([, count]) => count).sort((a, b) => b[1] - a[1])
        .map(([label, count]) => 'Источник не записан → ' + label + ': <b>' + number(count) + '</b>'),
    ] : []),
    '', 'Выдачи вручную: <b>' + number(data.grants) + '</b>',
    'Промокоды: <b>' + number(data.promos) + '</b>',
    'Приглашения: <b>' + number(data.invites) + '</b>',
    'Активный Premium: <b>' + number(data.active) + '</b>',
    ...(data.unknownPlans ? ['<i>— нет данных</i>'] : []),
  ].join('\n');
}

export async function summary(db, end, premium) {
  return (await readReport(db, end, premium)).text;
}

export async function dailyReport(db, end, premium) {
  const { text, points } = await readReport(db, end, premium);
  try {
    return { text, photo: await renderDailyChart(points, { premium }) };
  } catch {
    // The text still goes out if a Worker cannot encode a PNG.
    return { text, photo: null };
  }
}
