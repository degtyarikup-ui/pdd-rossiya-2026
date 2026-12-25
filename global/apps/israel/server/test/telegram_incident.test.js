import test from 'node:test';
import assert from 'node:assert/strict';
import {incidentMessage} from '../telegram_incident.js';
import {diagnostic} from '../telegram_reports.js';

const winter = Date.parse('2026-01-15T20:03:04Z');
const summer = Date.parse('2026-07-15T22:03:04Z');

test('Apple sign-in uses the incident title and advice, with no profile or first-event repeat', () => {
  const info = {
    category:'auth', operation:'auth.provider', code:'apple_unknown', provider:'apple',
    platform:'iOS', appVersion:'1.0.1+11', title:'PRIVATE', text:'PRIVATE',
    userId:'PRIVATE', userName:'PRIVATE', userEmail:'PRIVATE', installation:'PRIVATE',
    context:{stage:'query',attempt:1},
  };
  assert.equal(incidentMessage(info,winter,1), [
    '🟠 <b>Не удалось войти в аккаунт</b>',
    '<b>Причина:</b> Apple не завершил вход: обычно на устройстве не выполнен вход в Apple ID или окно входа закрылось.',
    '→ Пользователю: войти в Apple ID в настройках iPhone или выбрать другой способ входа.',
    '',
    '🔑 Вход: Apple ID',
    '📱 iOS v1.0.1+11',
    '',
    'Приложение: <code>auth.provider</code>',
    'Код: <code>apple_unknown</code>',
    '🕒 15.01.2026, 22:03:04 · Израиль',
  ].join('\n'));
});

test('background tariff query shows bounded store counts and only subsequent repeats', () => {
  const info = {
    category:'purchase', operation:'iap.products', code:'products_incomplete',
    provider:'googleplay', platform:'android', appVersion:'1.0.2',
    context:{phase:'background',stage:'query',attempt:2,requestedCount:3,returnedCount:2,missingCount:1,
      token:'PRIVATE',missingIds:['PRIVATE'],frames:['PRIVATE']},
  };
  assert.equal(incidentMessage(info,summer,2), [
    '🟡 <b>Не все тарифы Premium загрузились</b>',
    '<b>Причина:</b> Магазин вернул только часть тарифов Premium. Загрузка недостающих тарифов будет повторена.',
    '→ Пользователю: снова открыть экран Premium для загрузки тарифов. Приложение также повторит загрузку автоматически.',
    '',
    '🧩 Сервис: Google Play',
    '📱 Android v1.0.2',
    'Загрузка: в фоне',
    'Этап: query · попытка 2',
    'Товары: запрошено 3, получено 2, не найдено 1',
    '',
    'Приложение: <code>iap.products</code>',
    'Код: <code>products_incomplete</code>',
    '🔁 Повторов с прошлого сообщения: 1',
    '🕒 16.07.2026, 01:03:04 · Израиль',
  ].join('\n'));
  const paywall = incidentMessage({...info, code:'storekit_no_response', provider:'appstore',platform:'iOS',
    context:{phase:'paywall',stage:'query',attempt:'3',requestedCount:2,returnedCount:0,missingCount:2}},summer);
  assert.match(paywall,/^🟠 <b>Не удалось загрузить тарифы Premium<\/b>/);
  assert.match(paywall,/🧩 Сервис: App Store\n📱 iOS v1\.0\.2\nЗагрузка: экран оплаты\nЭтап: query\nТовары: запрошено 2, получено 0, не найдено 2/);
});

test('unknown server event has no fabricated device, account or provider', () => {
  assert.equal(incidentMessage({category:'server',operation:'api',code:'unavailable'},winter), [
    '🟠 <b>Сбой сервера</b>',
    '<b>Причина:</b> Внутренняя ошибка сервера. Точная причина пока не определена.',
    '',
    'Сервер: <code>api</code>',
    'Код: <code>unavailable</code>',
    '🕒 15.01.2026, 22:03:04 · Израиль',
  ].join('\n'));
});

test('specific reason and action come before the generic operation advice', () => {
  const purchase = code => incidentMessage({category:'purchase',operation:'premium.verify',code},winter);
  assert.match(purchase('http_503'),/^🔴 <b>Не удалось подтвердить Premium<\/b>\n<b>Причина:<\/b> Внутренняя ошибка сервера/);
  assert.match(purchase('http_429'),/Сервис временно ограничил частоту запросов/);
  assert.match(purchase('network'),/→ Пользователю: проверить интернет/);
  assert.doesNotMatch(purchase('network'),/Выдать Premium/);
  const store = incidentMessage({category:'purchase',operation:'iap.buy',code:'storekit_duplicate_product_object'},winter);
  assert.match(store,/→ Пользователю: проверить интернет и вход в App Store/);
  const startup = code => incidentMessage({category:'app',operation:'startup.premium',code},winter);
  assert.match(startup('timeout'),/^🟡 /);
  assert.match(startup('operation_failed'),/^🟠 /);
});

test('diagnostic suffixes select only predefined text', () => {
  const auth = code => incidentMessage(diagnostic(JSON.stringify(['auth','auth.provider',code,'google'])),winter);
  assert.match(auth('sign_in_failed:7'),/Нет связи с сервисами Google\.\n→ Пользователю: проверить интернет и повторить\./);
  assert.match(auth('network:3x'),/Попыток входа: 3 /);
  assert.match(auth('network:tls'),/Не удалось связаться с сервером или внешним сервисом/);
});

test('Russian-only payment and sign-in alternatives are excluded from the advice', () => {
  for (const [category,operation,code] of [
    ['auth','auth.provider','gms_unavailable:1'],
    ['auth','auth.provider','sign_in_failed:10'],
    ['auth','auth.provider','sign_in_failed:12500'],
    ['purchase','iap.init','error'],
    ['purchase','iap.payment','billing_unavailable'],
    ['purchase','iap.buy','purchase_account_mismatch'],
    ['purchase','premium.verify','purchase_belongs_to_another_account'],
  ]) {
    assert.doesNotMatch(incidentMessage({category,operation,code},winter),/Яндекс|RuStore|СБП|Platega|Telegram/);
  }
});

test('invalid technical fields, markup and raw exception text never reach the message', () => {
  const raw = {
    title:'PRIVATE', text:'PRIVATE', code:'PRIVATE@example.invalid', operation:'<b>PRIVATE</b>',
    provider:'constructor', platform:'PRIVATE', appVersion:'1.0.2<PRIVATE>', userId:'PRIVATE',
    context:{phase:'PRIVATE',stage:'PRIVATE',attempt:-1,returnedCount:101,missingIds:['PRIVATE']},
  };
  const omitted = incidentMessage({...raw,category:'app'},winter);
  assert.doesNotMatch(omitted,/PRIVATE|<code>|📱|🔑|🧩|undefined|null|function/);
  const products = incidentMessage({...raw,category:'purchase',operation:'iap.products',platform:'ios'},winter);
  assert.doesNotMatch(products,/PRIVATE|Код:|Этап:|Товары:|Загрузка:|iOS v/);
  const inherited = incidentMessage({category:'constructor',operation:'constructor',code:'toString'},winter);
  assert.doesNotMatch(inherited,/function|native code|undefined/);
});
