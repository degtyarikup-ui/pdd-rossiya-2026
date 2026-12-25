import {reportRange} from './periods.js';
import {diagnostic} from './telegram_reports.js';

const HOUR = 3600000;
const DAY = 24 * HOUR;
const localTime = new Intl.DateTimeFormat('ru-RU', {
  timeZone:'Asia/Jerusalem', year:'numeric', month:'2-digit', day:'2-digit',
  hour:'2-digit', minute:'2-digit', second:'2-digit', hourCycle:'h23',
});

export const exportHelp = [
  '🗂 <b>Журнал ошибок Израиля</b>',
  '/export_day — за последние сутки',
  '/export_all — за последние 90 дней',
  '',
  '<b>Включая фоновые сбои</b>',
  '/export_day_full — за последние сутки',
  '/export_all_full — за последние 90 дней',
  '',
  'До 5000 последних групп. Время по Иерусалиму. Успешные повторы входа исключены.',
  'Команды доступны владельцу в теме «Ошибки и падения».',
].join('\n');

// Use the same bounded operation/code pairs in the delivery policy and in D1.
// In particular, a network error during purchase verification is never muted.
const network = [
  'network', 'network_error', 'timeout', 'network:http', 'network:socket', 'network:tls',
  ...Array.from({length:9}, (_, i) => ['network:'+(i+1)+'x', 'timeout:'+(i+1)+'x']).flat(),
];
const families = {
  auth_server: {
    title:'Нет связи с сервером при входе',
    operations:['auth.session','telegram.request','telegram.check'], codes:network,
  },
  auth_provider: {
    title:'Окно входа не открылось или закрылось без результата',
    operations:['auth.provider'],
    codes:[...network, 'apple_unknown', 'sign_in_failed', 'sign_in_failed:7',
      'sign_in_failed:8', 'sign_in_failed:12502', 'gms_unavailable',
      ...Array.from({length:26}, (_, i) => 'gms_unavailable:'+i)],
  },
  auth_web: {
    title:'Нет связи при входе через Google',
    operations:['google.web_button'], codes:network,
  },
  store: {
    title:'Магазин не ответил или недоступен на устройстве',
    operations:['iap.init','iap.products'],
    codes:[...network, 'store_unavailable','billing_unavailable','service_unavailable','storekit2_products_error'],
  },
  app: {
    title:'Нет связи внутри приложения',
    operations:['flutter.framework','dart.unhandled','support.send','startup.inbox'], codes:network,
  },
  narration: {
    title:'Не воспроизводится озвучка',
    operations:['narration.playback'], codes:['playback_failed'],
  },
};

export function classify(info) {
  if (info.category === 'server' || info.level === 'recovered') return null;
  for (const [key, rule] of Object.entries(families)) {
    if (rule.operations.includes(info.operation) && rule.codes.includes(info.code)) return key;
  }
  return null;
}

// The outbox groups repeats, so count installations in the original event
// stream. Only aggregate numbers leave D1. Delayed uploads are not live alarms.
const events = `FROM il_events WHERE type='diagnostics' AND created>=? AND created<?
  AND json_extract(data,'$.category')!='server' AND json_type(data,'$.ts')='integer'
  AND json_extract(data,'$.operation') IN (SELECT value FROM json_each(?))
  AND json_extract(data,'$.code') IN (SELECT value FROM json_each(?))
  AND json_extract(data,'$.ts')>?`;

export async function enqueueSpikes(db, now, family) {
  if (!Object.hasOwn(families, family)) return;
  const rule = families[family];
  const filter = [JSON.stringify(rule.operations), JSON.stringify(rule.codes)];
  const bucket = 'spike/'+family+'/';
  const since = now - 3 * HOUR;
  if (await db.prepare(`SELECT 1 FROM il_tg_queue WHERE kind='spike'
    AND bucket GLOB ? AND created>? LIMIT 1`).bind(bucket+'*', since).first()) return;
  const {devices, total} = await db.prepare(`SELECT count(DISTINCT device) devices, count(*) total ${events}`)
    .bind(now-HOUR+1, now+1, ...filter, now-HOUR).first();
  if (devices < 6) return;
  // Compare the rolling hour with 24 complete server hours, including hours
  // with no events. This larger read is only needed above the six-device floor.
  const hour = Math.floor(now/HOUR)*HOUR;
  const {previous} = await db.prepare(`SELECT coalesce(sum(n),0) previous FROM (
    SELECT count(DISTINCT device) n ${events} AND json_extract(data,'$.ts')>created-3600000
    GROUP BY created/3600000)`)
    .bind(hour-DAY, hour, ...filter, hour-DAY-HOUR).first();
  if (devices < Math.ceil(previous / 24 * 4)) return;
  await db.prepare(`INSERT INTO il_tg_queue(kind,ref,created,bucket)
    SELECT 'spike',?,?,? WHERE NOT EXISTS (SELECT 1 FROM il_tg_queue
    WHERE kind='spike' AND bucket GLOB ? AND created>?)`)
    .bind(JSON.stringify([family,devices,total,previous]), now, bucket+now, bucket+'*', since).run();
}

// A repeat within the same ten-minute group updates a delivered row. Look
// back one group plus the cron interval so the sixth device is not missed.
export async function checkRepeatedSpikes(db, now) {
  const {results} = await db.prepare(`SELECT DISTINCT ref FROM il_tg_queue
    WHERE created>=? AND kind='error' AND repeats>1 AND delivered=0`)
    .bind(now-15*60000).all();
  const families = new Set(results.map(row => classify(diagnostic(row.ref))).filter(Boolean));
  for (const family of families) await enqueueSpikes(db,now,family);
}

export function spikeMessage(ref) {
  const [family, devices, total, previous] = JSON.parse(ref);
  if (!Object.hasOwn(families, family) ||
      ![devices,total,previous].every(n => Number.isSafeInteger(n) && n >= 0)) {
    throw new Error('Invalid spike');
  }
  return [
    '📈 <b>Всплеск ошибок</b>',
    families[family].title,
    'За час — <b>'+devices+'</b> устройств, событий — <b>'+total+'</b>.',
    'В среднем за час в предыдущие сутки — '+(previous/24).toLocaleString('ru-RU',{maximumFractionDigits:1})+' устройств.',
    'Подробности в /export_day_full. Следующее оповещение об этом сбое — не раньше чем через 3 часа.',
  ].join('\n');
}

export async function errorDigest(db, end) {
  const start = reportRange(end)?.at(-2) ?? end-DAY;
  const {results} = await db.prepare(`SELECT ref, sum(repeats) n FROM il_tg_queue
    WHERE kind='error' AND delivered=0 AND created>=? AND created<? GROUP BY ref`)
    .bind(start, end).all();
  const counts = new Map();
  let total = 0;
  for (const row of results) {
    const info = diagnostic(row.ref);
    if (info.level === 'recovered') continue;
    const title = families[classify(info)]?.title ?? 'Другие ошибки без отдельного уведомления';
    counts.set(title, (counts.get(title) || 0) + row.n);
    total += row.n;
  }
  if (!total) return null;
  return [
    '🗂 <b>Фоновые сбои за сутки — '+total+'</b>',
    '<i>'+localTime.format(start)+' — '+localTime.format(end)+' · Иерусалим</i>',
    '',
    ...[...counts].sort((a,b) => b[1]-a[1]).map(([title,n]) => '• '+title+' — '+n),
    '',
    'Все группы ошибок за последние сутки — /export_day_full',
  ].join('\n');
}

function csvCell(value) {
  let text = String(value ?? '');
  if (/^\s*[=+@-]|^[\t\r\n]/.test(text)) text = "'"+text;
  return /[";\r\n]/.test(text) ? '"'+text.replaceAll('"','""')+'"' : text;
}

// A short nickname can also pass a technical identifier regexp. Restrict the
// exported fields to known sources and codes, even for older client versions.
const operations = new Set([
  ...Object.values(families).flatMap(family => family.operations),
  'auth.dialog','startup.auth','startup.premium','startup.progress',
  'premium.verify','iap.buy','iap.complete','iap.owner','iap.payment','iap.process','iap.restore','iap.stream',
  'web_payment.start','web_payment.open','web_payment.check',
  'auth','ai','purchase','support','internal','api',
]);
const codes = new Set([
  ...Object.values(families).flatMap(family => family.codes),
  'apple_failed','apple_invalidResponse','apple_notHandled','apple_notInteractive','apple_busy','apple_no_window',
  'missing_credential','sign_in_required','invalid_response','sdk_error','operation_failed','unavailable',
  'error','channel-error','null-error','developer_error','storage_error','session_missing','account_changed',
  'purchase_error','item_unavailable','purchase_account_mismatch','purchase_in_progress','purchase_not_started',
  'purchase_belongs_to_another_account','verification_unavailable','product_not_found',
  'products_incomplete','products_ineligible','products_not_found','storekit_no_response',
]);
const sdkCode = /^(?:http_[1-5]\d\d(?::(?:storage|delivery))?|sign_in_failed:\d{1,5}|apple_(?:ak|as)_-?\d{1,5}|(?:play|storekit2?)_[a-z0-9_]+|exception_[A-Za-z_]+(?:Error|Exception))$/;

export async function errorCsv(db, mode) {
  if (!['day','all','day_full','all_full'].includes(mode)) throw new Error('Invalid export mode');
  const full = mode.endsWith('_full');
  const now = Date.now();
  const {results} = await db.prepare(`SELECT created,ref,repeats,delivered FROM il_tg_queue
    WHERE kind='error' AND created>=? AND created<=? ORDER BY created DESC,id DESC LIMIT 5000`)
    .bind(now-(mode.startsWith('day') ? 1 : 90)*DAY, now).all();
  const lines = ['Время (Иерусалим);Срочность;Ушло в чат;Раздел;Операция;Код;Провайдер;Платформа;Версия приложения;События'];
  for (const row of results.reverse()) {
    // Only use the filtered technical fields. Never export raw ref or client text.
    const info = diagnostic(row.ref);
    if (info.level === 'recovered') continue;
    const background = classify(info);
    if (background && !full) continue;
    const level = background ? 'Фон' : info.level === 'warning' ? 'Предупреждение' : 'Ошибка';
    const sent = row.delivered === null ? 'В очереди' : row.delivered > 0 ? 'Да' : 'Нет';
    lines.push([localTime.format(row.created), level, sent,
      ['app','auth','purchase','server'].includes(info.category) ? info.category : '',
      operations.has(info.operation) ? info.operation : '',
      codes.has(info.code) || sdkCode.test(info.code) ? info.code : '',
      ['apple','google','telegram','appstore','googleplay'].includes(info.provider) ? info.provider : '',
      /^(?:android|ios|web|macos|linux|windows)$/i.test(info.platform) ? info.platform : '',
      info.appVersion, row.repeats].map(csvCell).join(';'));
  }
  return '\uFEFF'+lines.join('\r\n')+'\r\n';
}
