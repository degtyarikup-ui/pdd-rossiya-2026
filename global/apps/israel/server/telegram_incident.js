import {productContext} from './diagnostics.js';
import {technical, version} from './telegram_reports.js';

// Russian incident_copy.js and buildIncidentMessage, limited to Israeli events.
// Keep the diagnostic ID, profile, credentials and exception text out of messages.
const TITLES = {
  'auth.session': 'Не удалось войти в аккаунт',
  'auth.provider': 'Не удалось войти в аккаунт',
  'auth.recovered': 'Вход удался не сразу',
  'auth.dialog': 'Ошибка окна входа',
  'google.web_button': 'Не удалось войти через Google',
  'support.send': 'Не отправилось сообщение в поддержку',
  'iap.init': 'Сбой подключения к магазину',
  'iap.products': 'Не удалось загрузить тарифы Premium',
  'iap.buy': 'Не удалось начать покупку Premium',
  'iap.payment': 'Ошибка покупки Premium',
  'iap.restore': 'Не удалось восстановить покупки',
  'iap.complete': 'Не удалось завершить обработку покупки',
  'iap.stream': 'Сбой получения статуса покупки',
  'iap.process': 'Сбой обработки покупки',
  'premium.verify': 'Не удалось подтвердить Premium',
  'startup.progress': 'Ошибка загрузки прогресса',
  'startup.premium': 'Ошибка загрузки Premium',
  'startup.auth': 'Ошибка загрузки аккаунта',
  'flutter.framework': 'Ошибка интерфейса приложения',
  'dart.unhandled': 'Необработанная ошибка приложения',
};

const GROUPS = {auth:'Не удалось войти в аккаунт', purchase:'Ошибка Premium или оплаты',
  app:'Ошибка приложения', server:'Сбой сервера'};
const PROVIDERS = {google:'Google', apple:'Apple ID', appstore:'App Store', googleplay:'Google Play', firebase:'Firebase'};
const PLATFORMS = {android:'Android', ios:'iOS', web:'Веб', macos:'macOS', windows:'Windows', linux:'Linux'};
const PHASES = {background:'в фоне', paywall:'экран оплаты', purchase:'попытка покупки'};

const REASONS = {
  google_popup_failed_to_open: 'Окно Google не открылось. Разрешите всплывающие окна для сайта и повторите вход.',
  google_popup_unknown: 'Окно входа Google вернуло неизвестную ошибку.',
  google_oauth_failed: 'Google не подтвердил вход.',
  google_oauth_invalid_response: 'В ответе Google не хватает данных для входа.',
  google_sdk_unavailable: 'Не удалось загрузить компонент входа Google.',
  network: 'Не удалось связаться с сервером или внешним сервисом.',
  gms_unavailable: 'На телефоне нет работающих сервисов Google Play: вход через Google невозможен.',
  network_error: 'Не удалось связаться с сервером или внешним сервисом.',
  provider_request_failed: 'Не удалось получить ответ от сервиса входа.',
  timeout: 'Ответ не получен за отведённое время.',
  retry_ok: 'Вход завершился после повтора. Точная причина задержки неизвестна.',
  fallback_ok: 'Вход удался через запасной адрес после повтора. Причина неудачной попытки неизвестна.',
  provider_timeout: 'Сервис входа не ответил вовремя.',
  session_secret_not_configured: 'На сервере не настроен ключ выдачи сессий входа.',
  session_creation_failed: 'Сервер не смог создать сессию входа.',
  app_key_rejected: 'Сервер не принял ключ приложения.',
  oauth_client_rejected: 'Настройки приложения не совпали с настройками сервиса входа.',
  credential_expired: 'Подтверждение входа истекло. Нужно повторить вход.',
  credential_rejected: 'Сервис авторизации отклонил подтверждение входа.',
  missing_credential: 'Сервис входа не вернул подтверждение аккаунта.',
  provider_rejected: 'Сервис входа сообщил об отказе.',
  invalid_response: 'Получен ответ в неожиданном формате.',
  type_error: 'В приложении сработало обращение к несогласованному типу или пустому значению.',
  no_message: 'Сервер принял сообщение без ответа: вероятно, на сервере не установлена новая версия чата.',
  bad_response: 'Сервер ответил в неожиданном формате.',
  products_not_found: 'Магазин ответил без ошибки, но не вернул наш тариф Premium.',
  products_incomplete: 'Магазин вернул только часть тарифов Premium. Загрузка недостающих тарифов будет повторена.',
  storekit_no_response: 'App Store ответил без ошибки, но не вернул ни одного тарифа Premium.',
  storekit2_products_error: 'App Store не смог выдать тарифы: сбой StoreKit или связи с App Store.',
  apple_unknown: 'Apple не завершил вход: обычно на устройстве не выполнен вход в Apple ID или окно входа закрылось.',
  apple_failed: 'Apple сообщил о сбое входа.',
  apple_notHandled: 'Apple не обработал запрос на вход.',
  apple_notInteractive: 'Apple не смог показать окно входа.',
  apple_invalidResponse: 'Apple вернул ответ в неожиданном формате.',
  'channel-error': 'Модуль покупок в приложении не получил ответ от магазина.',
  'null-error': 'Модуль покупок в приложении получил пустой ответ от магазина.',
  page_load_failed: 'Страница входа не загрузилась.',
  sign_in_failed: 'Сервис входа сообщил об ошибке.',
  sign_in_required: 'Для продолжения нужно повторить вход.',
  store_unavailable: 'Магазин недоступен на этом устройстве.',
  billing_unavailable: 'Оплата через магазин сейчас недоступна.',
  service_unavailable: 'Внешний сервис временно недоступен.',
  item_unavailable: 'Выбранный тариф недоступен в магазине.',
  product_not_found: 'Выбранный тариф не найден среди товаров магазина.',
  purchase_not_started: 'Магазин не запустил покупку.',
  verification_unavailable: 'Проверка покупок на сервере сейчас недоступна.',
  store_verification_not_configured: 'На сервере не настроена проверка покупок магазина.',
  store_verification_unavailable: 'Сервер не смог проверить покупку у магазина.',
  no_presenter: 'Приложению негде было показать окно входа.',
  sign_in_in_progress: 'Предыдущее окно входа ещё не закрылось.',
  purchase_belongs_to_another_account: 'Эта покупка уже привязана к другому аккаунту.',
  purchase_account_mismatch: 'Покупка на этом устройстве или в магазине относится к другому аккаунту.',
  storage_error: 'Не удалось обратиться к защищённому хранилищу на устройстве.',
  developer_error: 'Магазин сообщил об ошибке настройки приложения.',
};

const NETWORK_STEP = 'Пользователю: проверить интернет, попробовать другую сеть (Wi‑Fi или мобильный интернет) или VPN.';
const STOREKIT_STEP = 'Пользователю: проверить интернет и вход в App Store (Настройки → Apple ID) и повторить.';
const GIVE_PREMIUM = 'Если человек оплатил, а доступа нет: Админка → Пользователи → «Выдать Premium», затем разберитесь с причиной.';
const GUIDE_BY_CODE = {
  timeout: NETWORK_STEP,
  products_incomplete: 'Пользователю: снова открыть экран Premium для загрузки тарифов. Приложение также повторит загрузку автоматически.',
  storekit_no_response: 'Пользователю: проверить вход в App Store (Настройки → Apple ID → Медиаматериалы и покупки) и снова открыть экран Premium.',
  apple_unknown: 'Пользователю: войти в Apple ID в настройках iPhone или выбрать другой способ входа.',
  network: NETWORK_STEP,
  network_error: NETWORK_STEP,
  provider_timeout: 'Пользователю: повторить через минуту.',
  provider_request_failed: 'Пользователю: повторить через минуту.',
  app_key_rejected: 'Пользователю: обновить приложение из магазина.',
  credential_expired: 'Пользователю: войти заново и проверить дату и время на телефоне.',
  missing_credential: 'Пользователю: войти ещё раз или другим способом.',
  page_load_failed: 'Пользователю: проверить интернет и повторить; можно войти другим способом.',
  invalid_response: 'Пользователю: перезапустить приложение и войти ещё раз. Проверить дату и время на телефоне.',
  type_error: 'Нам: ошибка типа или пустого значения в коде (TypeError / CastError) — по стеку, версии и экрану найдите место и добавьте проверку.',
  provider_rejected: 'Пользователю: войти ещё раз или другим способом.',
  verification_unavailable: GIVE_PREMIUM,
  store_verification_unavailable: GIVE_PREMIUM,
  purchase_belongs_to_another_account: 'Пользователю: войти тем аккаунтом, с которого платил.',
  purchase_account_mismatch: 'Пользователю: войти тем аккаунтом, с которого платил.',
  store_unavailable: 'Пользователю: проверить интернет, вход в App Store или Google Play и обновить магазин.',
  billing_unavailable: 'Пользователю: проверить интернет и вход в магазин.',
  service_unavailable: 'Пользователю: повторить позже.',
  item_unavailable: 'Нам: тариф недоступен в магазине — проверьте, что подписка «Готова к продаже» (App Store Connect / Google Play Console) и соглашения приняты.',
  product_not_found: 'Нам: тарифа нет среди товаров магазина — проверьте идентификаторы подписок и что они «Готовы к продаже» в App Store Connect / Google Play Console. Пользователю: повторить позже.',
  purchase_not_started: 'Пользователю: проверить вход в App Store или Google Play и попробовать снова.',
  developer_error: 'Нам: магазин сообщил об ошибке настройки приложения — проверьте идентификатор приложения, подписку и подпись в консоли магазина.',
  storage_error: 'Пользователю: перезапустить приложение. Если повторяется — переустановить (прогресс сохранён в облаке при входе).',
};
const GUIDE_BY_OPERATION = {
  'iap.products': 'Пользователю: проверить интернет и вход в App Store или Google Play, затем снова открыть экран Premium. Приложение само повторит загрузку цен.',
  'iap.payment': 'Пользователю: проверить способ оплаты в App Store или Google Play (нет карты, карта отклонена, недостаточно средств) и попробовать снова. Apple Pay для покупок в приложении не нужен.',
  'iap.buy': 'Пользователю: проверить вход в магазин и интернет, попробовать снова.',
  'iap.init': 'Пользователю: проверить вход в App Store или Google Play.',
  'iap.restore': 'Пользователю: войти тем аккаунтом магазина, с которого покупал, и нажать «Восстановить» при хорошем интернете.',
  'iap.stream': 'Пользователю: перезапустить приложение.',
  'iap.process': GIVE_PREMIUM,
  'iap.complete': 'Нам: покупка проверена и доступ выдан, магазин не получил подтверждение завершения — приложение повторит само. Действий не требуется, если не повторяется.',
  'premium.verify': GIVE_PREMIUM,
  'auth.dialog': 'Пользователю: закрыть окно входа и открыть снова.',
  'startup.premium': 'Пользователю: перезапустить приложение.',
  'startup.auth': 'Пользователю: перезапустить приложение и войти ещё раз.',
  'startup.progress': 'Пользователю: перезапустить приложение; прогресс при входе хранится и в облаке.',
  'flutter.framework': 'Нам: сбой интерфейса — найдите экран по времени и версии, при повторе нужен фикс.',
  'dart.unhandled': 'Нам: необработанная ошибка в коде — найдите операцию по времени и версии, при повторе нужен фикс.',
  'auth.recovered': 'Вход удался сам благодаря повтору или запасному адресу. Действий не требуется; если таких сообщений много — у части пользователей плохая связь с сервером.',
};
const GOOGLE_SIGN_IN = {
  7: ['Нет связи с сервисами Google.', 'Пользователю: проверить интернет и повторить.'],
  8: ['Внутренний сбой сервисов Google.', 'Пользователю: повторить через минуту.'],
  10: ['Google не узнал подпись приложения: ключ подписи этой сборки не добавлен в OAuth-клиент Android.', 'Нам: добавить SHA-1 и SHA-256 ключа этой сборки в Google Cloud → OAuth-клиент Android.'],
  12500: ['Сервисы Google Play не смогли завершить вход.', 'Пользователю: обновить Сервисы Google Play, проверить, что на телефоне добавлен аккаунт Google.'],
  12502: ['Вход через Google уже выполняется.', 'Пользователю: подождать и не нажимать повторно.'],
};

const lookup = (table, key) => Object.hasOwn(table, key) ? table[key] : '';
const escape = s => s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');

function urgency(category, operation, code, phase) {
  if (['session_secret_not_configured','store_verification_not_configured'].includes(code) ||
      ['premium.verify','iap.process','iap.complete'].includes(operation)) return '🔴';
  if (operation === 'auth.recovered') return '🟢';
  if ((operation === 'iap.products' && phase === 'background') ||
      (operation === 'startup.premium' && code === 'timeout') ||
      /^(analytics\.|notifications\.|startup\.progress)/.test(operation) ||
      (category === 'app' && !/^(flutter|dart)\./.test(operation) &&
        !/^(startup\.(premium|auth)|auth\.dialog)$/.test(operation))) return '🟡';
  return '🟠';
}

function fallbackReason(category, code) {
  const http = Number(code.match(/^http_(\d{3})$/)?.[1]);
  if (http === 429) return 'Сервис временно ограничил частоту запросов.';
  if (http === 401) return 'Сессия входа не подтверждена или истекла.';
  if (http === 403) return 'Сервис отклонил доступ к операции.';
  return http >= 500 || category === 'server'
    ? 'Внутренняя ошибка сервера. Точная причина пока не определена.'
    : 'Ошибка приложения или его встроенного сервиса. Точная причина пока не определена.';
}

// Only use bounded technical fields, including when an old queue entry lacks metadata.
export function incidentMessage(info, created, repeats = 1) {
  const {category} = info;
  const operation = technical(info.operation);
  const code = technical(info.code);
  const [base, ...rest] = code.split(':');
  const detail = rest.join(':');
  const context = category === 'purchase' && operation === 'iap.products'
    ? productContext(info.context) ?? {} : {};
  const title = operation === 'iap.products' && base === 'products_incomplete'
    ? 'Не все тарифы Premium загрузились'
    : lookup(TITLES, operation) || lookup(GROUPS, category) || GROUPS.app;
  const emoji = urgency(category, operation, base, context.phase);
  const google = base === 'sign_in_failed' && lookup(GOOGLE_SIGN_IN, detail);
  let reason = lookup(REASONS, base) || fallbackReason(category, code);
  const tries = detail.match(/^(\d+)x$/)?.[1];
  if (google) reason += ' ' + google[0];
  if (tries && ['timeout','network','network_error'].includes(base))
    reason += ' Попыток входа: ' + tries + ' (основной и запасной адрес) — ни одна не прошла.';
  if (tries && ['retry_ok','fallback_ok'].includes(base))
    reason += ' Попыток до успеха: ' + tries + '.';
  const step = (google && google[1]) || lookup(GUIDE_BY_CODE, base) ||
    (/^storekit2?_/.test(base) ? STOREKIT_STEP : lookup(GUIDE_BY_OPERATION, operation));
  const header = [emoji + ' <b>' + title + '</b>', '<b>Причина:</b> ' + reason];
  if (step) header.push('→ ' + step);

  const details = [];
  const provider = lookup(PROVIDERS, info.provider);
  const platform = lookup(PLATFORMS, technical(info.platform).toLowerCase());
  const app = version(info.appVersion);
  if (provider) details.push((['apple','google'].includes(info.provider) ? '🔑 Вход: ' : '🧩 Сервис: ') + provider);
  if (platform) details.push('📱 ' + platform + (app ? ' v' + escape(app) : ''));
  if (context.phase) details.push('Загрузка: ' + PHASES[context.phase]);
  if (context.stage) details.push('Этап: ' + context.stage + (context.attempt ? ' · попытка ' + context.attempt : ''));
  if (Number.isInteger(context.returnedCount))
    details.push(`Товары: запрошено ${context.requestedCount ?? '—'}, получено ${context.returnedCount}, не найдено ${context.missingCount ?? '—'}`);

  const footer = [];
  if (operation) footer.push((category === 'server' ? 'Сервер' : 'Приложение') + ': <code>' + escape(operation) + '</code>');
  if (code) footer.push('Код: <code>' + escape(code) + '</code>');
  // The queue counts the first event, while the message counts only repeats.
  if (Number.isSafeInteger(repeats) && repeats > 1) footer.push('🔁 Повторов с прошлого сообщения: ' + (repeats - 1));
  if (Number.isFinite(created))
    footer.push('🕒 ' + new Date(created).toLocaleString('ru-RU', {timeZone:'Asia/Jerusalem'}) + ' · Израиль');
  return [header, details, footer].filter(lines => lines.length).map(lines => lines.join('\n')).join('\n\n');
}
