import { diagnosticStatus } from './diagnostics.js';

const local = new Intl.DateTimeFormat('ru-RU', {
  timeZone:'Asia/Jerusalem', day:'2-digit',month:'2-digit',hour:'2-digit',minute:'2-digit',hourCycle:'h23',
});
export const stamp = ms => local.format(ms) + ' · Израиль';

// Technical diagnostics must not contain free text, email, device IDs or credentials.
export const technical = value => typeof value==='string' && /^[a-z][a-z0-9_.:-]{0,53}$/i.test(value) &&
  !/\d{6}|[a-z0-9]{26}/i.test(value) ? value : '';
export const version = value => typeof value === 'string' && /^\d{1,3}(?:\.\d{1,3}){1,3}(?:\+\d{1,5})?$/.test(value) ? value : '';
export function diagnostic(ref) {
  const [category,operation,code,provider,app,platform] = JSON.parse(ref);
  const status = diagnosticStatus({category,operation,code});
  const text = [status.title,technical(operation),technical(code),
    technical(provider),technical(platform),version(app)].filter(Boolean).join(' · ');
  return {...status,text, category:technical(category), operation:technical(operation),
    code:technical(code), provider:technical(provider), platform:technical(platform), appVersion:version(app)};
}

// Called only after the identity provider has authenticated the user. The
// account pointer is temporary. Never copy a profile or credential into D1's log.
export function registrationNotice(env, profile, appVersion, created) {
  if (env.COUNTRY !== 'il' || env.IL_TELEGRAM_REGISTRATIONS !== 'true' || !env.IL_TELEGRAM ||
      !['google','apple'].includes(profile.provider)) return null;
  return env.IL_DB.prepare(`INSERT INTO il_tg_queue(kind,ref,created)
    SELECT 'registration',json_object('account',?1,'version',?2,'total',
      (SELECT count(*) FROM il_accounts) + 1 -
        EXISTS(SELECT 1 FROM il_accounts WHERE id='review_play_il')),?3
    WHERE NOT EXISTS (SELECT 1 FROM il_accounts WHERE id=?1)`)
    .bind(profile.id,version(appVersion),created);
}

const escape = value => String(value ?? '').replace(/[\p{Cc}\u202a-\u202e\u2066-\u2069]/gu,' ').trim()
  .replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');

export async function registrationMessage(db, event) {
  const {account, total, version:app} = JSON.parse(event.ref);
  // A pending notification must never resolve to a re-created account.
  const row = await db.prepare('SELECT profile,platform FROM il_accounts WHERE id=? AND created=?')
    .bind(account,event.created).first();
  if (!row) return null;
  const user = JSON.parse(row.profile);
  if (user.id!==account || !['google','apple'].includes(user.provider)) return null;
  const provider = user.provider==='google' ? '🌐 Google' : '🍏 Apple ID';
  const platform = {ios:'🍎 iOS',android:'🤖 Android',web:'🌐 Web'};
  const key = row.platform?.toLowerCase();
  const meta = [Object.hasOwn(platform,key) ? platform[key] : '', version(app) && 'v'+app]
    .filter(Boolean).join(' • ');
  const email = escape(user.email) || '—';
  const relay = /@(privaterelay\.appleid\.com|private\.icloud\.com)$/i.test(email);
  return [
    '🇮🇱 <b>'+(escape(user.name) || '—')+'</b>',
    'Всего с аккаунтом: #'+String(total).replace(/\B(?=(\d{3})+(?!\d))/g,' '),
    '',
    '• <b>Email:</b> '+email+(relay?' (защищённый адрес Apple)':''),
    '• <b>Вход:</b> '+provider,
    '• <b>Платформа:</b> '+(meta || '—'),
    '',
    '• <b>ID:</b> <code>'+escape(account.slice(0,120))+'</code>',
  ].join('\n');
}

export function purchaseMessage(event) {
  const [store, product] = event.ref.split('/');
  const method = store==='appstore' ? '🍏 App Store' : store==='googleplay' ? '▶️ Google Play' : '—';
  const term = product.endsWith('.6months')?'6 месяцев':product.endsWith('.month')?'1 месяц':'—';
  // The Israeli receipt feed confirms a longer entitlement, not a new debit.
  const renewal = event.kind==='renew';
  return [
    renewal?'🔄':'⭐⭐⭐',
    renewal?'<b>Продление Premium</b>':'<b>Покупка Premium</b>',
    '',
    '• <b>Тариф:</b> '+term,
    '• <b>Оплата:</b> '+method,
    '',
    '🕓 Уведомление: '+stamp(event.created),
  ].join('\n');
}

export function reportMessage(report, created) {
  const number = /^[A-Za-z_-]{0,6}\d{1,6}$/.test(report.question) ? report.question : '';
  const language = ['he','en','ru'].includes(report.language) ? report.language.toUpperCase() : '';
  return [
    '🚩🚩🚩🚩🚩🚩🚩🚩',
    '🚩 🇮🇱 <b>Жалоба на вопрос</b>',
    '',
    number ? '- <code>'+number+'</code>' : null,
    report.category ? '• <b>Категория:</b> '+escape(report.category) : null,
    language ? '• <b>Язык:</b> '+language : null,
    version(report.version) ? '- v'+report.version : null,
    '',
    '🕓 '+stamp(created),
  ].filter(line=>line!==null).join('\n');
}
