import { storeRecheckWithPremium } from './diagnostic_context.js';
import { AI_FAILURE_REASONS } from './ai_request.js';
// Human-readable Telegram diagnostics. Technical identifiers remain unchanged
// for grouping and investigation; unknown failures are never guessed.
const ACTIONS = {
  'api.user.lava': ['Сбой оплаты или подписки Lava.top', 'Приложение не получило подтверждение операции.'],
  'api.lava.status': ['Не удалось проверить подписку Lava.top', 'Сайт не получил данные подписки.'],
  'api.lava.cancel': ['Нет подтверждения отмены Lava.top', 'Сайт не смог подтвердить отключение автопродления.'],
  'api.lava.create': ['Сбой при оформлении Lava.top', 'Не удалось завершить оформление подписки.'],
  'api.admin.ai.test': ['Не прошла проверка ИИ в админке', 'Тестовый запрос администратора не получил ответ модели.'],
  'api.user.progress.sync': ['Не удалось синхронизировать прогресс', 'Не удалось обновить облачную копию результатов обучения. Локальный прогресс сохраняется на устройстве.'],
  'api.user.progress': ['Не удалось загрузить прогресс', 'Приложение не смогло получить сохранённые результаты обучения из облака.'],
  'api.user.sync': ['Не удалось обновить профиль', 'Сервер не смог обработать обновление профиля пользователя.'],
  'api.user.premium': ['Не удалось проверить Premium', 'Приложение не смогло получить актуальный статус Premium с сервера.'],
  'api.user.store.status': ['Не удалось проверить доступность оплаты', 'Не удалось проверить, готова ли серверная проверка покупок.'],
  'api.user.purchase': ['Не удалось подтвердить покупку Premium', 'Сервер не смог подтвердить покупку и её привязку к аккаунту.'],
  'api.user.pay-intent': ['Не удалось начать оплату Premium', 'Не удалось создать платёж и получить ссылку на форму оплаты.'],
  'api.user.pay-check': ['Не удалось проверить оплату Premium', 'Проверка статуса платежа не завершилась.'],
  'api.pay.platega.callback': ['Сбой подтверждения оплаты', 'Не удалось обработать уведомление платёжного сервиса.'],
  'payment.check': ['Не удалось проверить оплату Premium', 'Сервер не смог завершить проверку платежа у Platega. Проверка будет повторяться при обращениях приложения.'],
  'auth.session': ['Не удалось войти в аккаунт', 'Сервер не смог подтвердить вход и выдать сессию приложению.'],
  'auth.provider': ['Не удалось войти в аккаунт', 'Сбой на этапе входа через внешний сервис.'],
  'auth.recovered': ['Вход удался не сразу', 'Вход в аккаунт прошёл, но приложению пришлось повторить запрос или переключиться на запасной адрес сервера.'],
  'auth.dialog': ['Ошибка окна входа', 'Во время входа в аккаунт возникла ошибка приложения.'],
  'google.web_button': ['Не удалось войти через Google', 'Ошибка входа через кнопку Google в веб-версии.'],
  'support.send': ['Не отправилось сообщение в поддержку', 'Приложение не смогло передать сообщение в чат техподдержки.'],
  'api.support.messages': ['Не удалось загрузить сообщения поддержки', 'Сервер не смог получить историю сообщений поддержки.'],
  'yandex.webview': ['Не открылась страница входа Яндекса', 'Приложение не смогло загрузить страницу входа.'],
  'yandex.callback': ['Не удалось завершить вход через Яндекс', 'Приложение не смогло обработать ответ после входа.'],
  'yandex.profile': ['Не удалось получить профиль Яндекса', 'Не удалось получить данные аккаунта после входа.'],
  'iap.init': ['Сбой подключения к магазину', 'Приложение не смогло подготовить оплату через магазин.'],
  'iap.products': ['Не удалось загрузить тарифы Premium', 'Магазин не вернул доступные товары или их цены.'],
  'iap.buy': ['Не удалось начать покупку Premium', 'Приложение не смогло запустить покупку через магазин.'],
  'iap.payment': ['Ошибка покупки Premium', 'Магазин сообщил об ошибке во время покупки.'],
  'iap.restore': ['Не удалось восстановить покупки', 'Восстановление ранее купленного Premium не завершилось.'],
  'iap.complete': ['Не удалось завершить обработку покупки', 'Покупка проверена, но магазин не получил подтверждение завершения обработки. Приложение повторит попытку.'],
  'iap.stream': ['Сбой получения статуса покупки', 'Приложение перестало получать корректные сообщения от магазина.'],
  'iap.process': ['Сбой обработки покупки', 'Приложение не смогло обработать сообщение магазина о покупке.'],
  'premium.verify': ['Не удалось подтвердить Premium', 'Приложение не смогло завершить проверку покупки на сервере.'],
  'web_payment.start': ['Не удалось начать оплату Premium', 'Приложение не смогло получить ссылку на оплату.'],
  'web_payment.check': ['Не удалось проверить оплату Premium', 'Приложение не смогло получить актуальный статус платежа.'],
  'web_payment.open': ['Не открылась страница оплаты', 'Ссылка на платёж получена, но открыть её не удалось.'],
  'startup.progress': ['Ошибка загрузки прогресса', 'При запуске приложения не удалось загрузить локальные результаты обучения.'],
  'startup.premium': ['Ошибка загрузки Premium', 'При запуске приложения не удалось загрузить состояние Premium.'],
  'startup.auth': ['Ошибка загрузки аккаунта', 'При запуске приложения не удалось восстановить состояние входа.'],
  'flutter.framework': ['Ошибка интерфейса приложения', 'Во время работы интерфейса возникло необработанное исключение.'],
  'dart.unhandled': ['Необработанная ошибка приложения', 'Одна из операций приложения завершилась неожиданной ошибкой.'],
  'narration.playback': ['Не проигралась озвучка вопроса', 'Плеер устройства не смог проиграть запись озвучки. Вопрос остался без голоса, обучение продолжается.'],
  'analytics.prepare': ['Сбой подготовки статистики', 'Не удалось подготовить накопленную аналитику к записи. События сохранены для повторной попытки.'],
  'analytics.flush': ['Сбой сохранения статистики', 'Не удалось записать накопленную аналитику. Буфер сохранён для повторной попытки.'],
  'notifications.push': ['Не удалось отправить push-уведомление', 'Отправка уведомления через Firebase не завершилась успешно.'],
  'cron.maintenance': ['Сбой фоновой задачи сервера', 'Одна из плановых серверных задач завершилась ошибкой.'],
  'cron.game_week': ['Сбой подведения итогов игры', 'Не удалось завершить обработку недельного рейтинга игры.'],
  'cron.daily_report': ['Сбой суточного отчёта', 'Не удалось завершить подготовку или отправку суточного отчёта.'],
};
const REASONS = {
  lava_provider_unavailable: 'Сервер не смог подтвердить результат по данным Lava.top.',
  ...AI_FAILURE_REASONS,
  network: 'Не удалось связаться с сервером или внешним сервисом.',
  gms_unavailable: 'На телефоне нет работающих сервисов Google Play: вход через Google невозможен.',
  network_error: 'Не удалось связаться с сервером или внешним сервисом.',
  provider_request_failed: 'Не удалось получить ответ от сервиса входа.',
  timeout: 'Ответ не получен за отведённое время.',
  retry_ok: 'Первая попытка не прошла из-за связи, повтор на основном адресе помог.',
  fallback_ok: 'Вход удался через запасной адрес после повтора. Причина неудачной попытки неизвестна.',
  provider_timeout: 'Сервис входа не ответил вовремя.',
  storage_quota: 'Серверное хранилище отклонило операцию из-за превышения лимита.',
  storage_rate_limited: 'Слишком частые записи в серверное хранилище. Запись временно отклонена.',
  durable_storage_timeout: 'Операция хранилища Durable Object превысила лимит времени, и Cloudflare перезапустила объект.',
  durable_memory_exhausted: 'SQLite-хранилище Cloudflare не смогло выделить память (SQLITE_NOMEM). Это не сообщение о потере данных или неверном входе.',
  durable_overloaded: 'Cloudflare отклонила запрос из-за перегрузки Durable Object.',
  durable_retryable: 'Cloudflare пометила сбой Durable Object как допускающий повтор запроса.',
  cloudflare_internal_error: 'Cloudflare вернула внутренний инфраструктурный сбой. Запрос временно не выполнен; это не ошибка пароля и не сообщение о потере данных.',
  support_read_unavailable: 'Хранилище сообщений поддержки вернуло ошибку или некорректный ответ.',
  storage_not_configured: 'На сервере не настроено хранилище.',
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
  store_verification_timeout: 'Apple или Google не ответили серверу за 25 секунд.',
  sdk_unavailable: 'Модуль входа Яндекса не запустился на устройстве.',
  no_presenter: 'Приложению негде было показать окно входа.',
  sign_in_in_progress: 'Предыдущее окно входа ещё не закрылось.',
  purchase_ownership_not_configured: 'На сервере не настроена привязка покупок к аккаунтам.',
  purchase_ownership_unavailable: 'Не удалось проверить привязку покупки к аккаунту.',
  purchase_belongs_to_another_account: 'Эта покупка уже привязана к другому аккаунту.',
  purchase_account_mismatch: 'Покупка на этом устройстве или в магазине относится к другому аккаунту.',
  legacy_purchase_owner_required: 'Старая покупка App Store без привязки к аккаунту требует подтверждения через поддержку.',
  purchase_owner_not_ready: 'Магазин повторно прислал чек, у которого пока нет привязки к аккаунту.',
  purchase_reference_not_ready: 'Магазин повторно прислал уведомление, но чек ещё не сохранён в аккаунте.',
  store_status_unavailable: 'Не удалось перечитать актуальный статус подписки в магазине.',
  unknown_product: 'Сервер не распознал купленный тариф.',
  wrong_product: 'Купленный товар не совпал с ожидаемым тарифом.',
  wrong_transaction: 'Данные покупки не прошли проверку.',
  wrong_subscription: 'Подписка не соответствует ожидаемому тарифу.',
  invalid_transaction: 'Магазин передал некорректный идентификатор покупки.',
  missing_purchase_token: 'Не получено подтверждение покупки от магазина.',
  payment_provider_unavailable: 'Платёжный сервис недоступен.',
  payment_provider_error: 'Платёжный сервис вернул некорректный ответ.',
  payment_provider_timeout: 'Platega не успела ответить на запрос сервера.',
  payment_provider_auth: 'Platega отклонила доступ кассы (HTTP 401/403).',
  payment_provider_rate_limited: 'Platega временно ограничила частоту запросов.',
  payment_provider_rejected: 'Platega отклонила запрос платежа.',
  payment_provider_invalid_response: 'Platega вернула ответ без корректных данных платежа.',
  payment_transaction_not_found: 'Platega не нашла транзакцию по сохранённому идентификатору.',
  page_not_opened: 'Устройство или браузер не смогли открыть ссылку.',
  delivery_unknown: 'Firebase не подтвердил результат отправки. Доставка пока неизвестна.',
  storage_error: 'Не удалось обратиться к защищённому хранилищу на устройстве.',
  developer_error: 'Магазин сообщил об ошибке настройки приложения.',
  playback_failed: 'Плеер устройства сообщил об ошибке воспроизведения.',
};
const GROUPS = { auth: ['Не удалось войти в аккаунт', 'Операция входа завершилась ошибкой.'], purchase: ['Ошибка Premium или оплаты', 'Операция с Premium завершилась ошибкой.'], app: ['Ошибка приложения', 'Одна из операций приложения завершилась ошибкой.'], infrastructure: ['Сбой сервера', 'Сервер не смог завершить операцию.'] };
export function incidentCopy(event) {
  // Код может нести метку через двоеточие (credential_rejected:<причина>) — текст берём по базовой части.
  const baseCode = String(event.code ?? '').split(':')[0];
  const action = event.operation === 'iap.products' && baseCode === 'products_incomplete'
    ? ['Не все тарифы Premium загрузились', 'Магазин вернул часть тарифов; доступный тариф можно купить после повторной проверки перед покупкой.']
    : (Object.hasOwn(ACTIONS, event.operation) ? ACTIONS[event.operation] : null);
  const [title, description] = action || (Object.hasOwn(GROUPS, event.category) ? GROUPS[event.category] : GROUPS.infrastructure);
  const http = event.status || Number(event.code?.match(/^http_(\d{3})$/)?.[1]);
  const reason = (Object.hasOwn(REASONS, baseCode) ? REASONS[baseCode] : null)
    || (http === 429 ? 'Сервис временно ограничил частоту запросов.' : null)
    || (http === 401 ? 'Сессия входа не подтверждена или истекла.' : null)
    || (http === 403 ? 'Сервис отклонил доступ к операции.' : null)
    || (http >= 500 || event.origin === 'server' ? 'Внутренняя ошибка сервера. Точная причина пока не определена.' : 'Ошибка приложения или его встроенного сервиса. Точная причина пока не определена.');
  return { title, description, reason };
}

// ── Срочность и «что делать» ────────────────────────────────────────────────
// Уровень показывает, насколько срочно реагировать, а шаги — что именно
// сделать пользователю и нам. Тексты статические, без данных пользователя.
const LEVELS = {
  critical: ['🔴', 'Срочно', 'требуется немедленная проверка'],
  high: ['🟠', 'Важно', 'у человека не получилось войти или оплатить'],
  low: ['🟡', 'Не срочно', 'не мешает пользователям, приложение работает'],
  info: ['🟢', 'Для сведения', 'ошибки у пользователя не было'],
};
const CRITICAL_OPERATIONS = new Set(['api.user.purchase', 'premium.verify', 'api.pay.platega.callback', 'payment.check', 'iap.process', 'iap.complete']);
const LOW_OPERATIONS = /^(analytics\.|notifications\.|api\.user\.progress|api\.user\.sync|cron\.(daily_report|maintenance)|startup\.progress)/;

const ADMIN_FIND = 'Найти человека: Админка → Пользователи → поиск по почте или ID аккаунта.';
const GIVE_PREMIUM = 'Если человек оплатил, а доступа нет: Админка → Пользователи → «Выдать Premium», затем разберитесь с причиной.';

// Метка причины входа (credential_rejected:<метка>): что она значит и что делать.
const CREDENTIAL_DETAILS = [
  [/^ERR_JWT_CLAIM_VALIDATION_FAILED:aud/, 'Токен выдан для другого приложения: не совпал получатель токена (aud).', 'Проверьте идентификаторы OAuth-клиентов в настройках воркера (Google — GOOGLE_CLIENT_IDS, Apple — APPLE_CLIENT_IDS). Если сбой только у одной сборки (RuStore, тестовая) — у неё другой клиент.'],
  [/^ERR_JWT_CLAIM_VALIDATION_FAILED:iss/, 'Токен выдан не тем издателем (iss).', 'Единичный случай — подделка или чужой токен, игнорируйте. Много — проверьте настройки провайдера.'],
  [/^ERR_JWT_CLAIM_VALIDATION_FAILED/, 'Не прошла проверка полей токена.', 'Единичный случай игнорируйте; если много — смотрите логи воркера (wrangler tail).'],
  [/^ERR_JWT_EXPIRED/, 'Токен просрочен.', 'Пользователю: войти заново и проверить дату и время на телефоне.'],
  [/^(ERR_JWS_SIGNATURE_VERIFICATION_FAILED|ERR_JWKS_NO_MATCHING_KEY)/, 'Подпись токена не подошла к ключам провайдера.', 'Единичный случай — подделка. Если много — ключи Google/Apple не доходят до воркера, проверьте статус сервиса.'],
  [/^(ERR_JWS_INVALID|ERR_JWT_INVALID)/, 'Токен повреждён или это не токен.', 'Обычно устаревшая сборка приложения или подбор. Единичные случаи игнорируйте.'],
  [/^google_tokeninfo_(\d+)/, 'Google отклонил токен входа (HTTP $1).', 'Токен истёк или отозван. Пользователю: войти ещё раз. Если у многих — проверьте тип токена и OAuth-клиент Android.'],
  [/^yandex_status_(\d+)/, 'Яндекс отклонил токен входа (HTTP $1).', 'Токен истёк или отозван, либо приложение Яндекс ID не принимает этот адрес возврата (oauth.yandex.ru → приложение → Redirect URI).'],
  [/^identity_subject/, 'Провайдер не вернул идентификатор аккаунта.', 'Пользователю: войти другим способом. Если у многих — сбой на стороне провайдера.'],
  [/^credential_format/, 'Токен входа пустой или слишком длинный.', 'Обычно устаревшая сборка. Единичные случаи игнорируйте.'],
];
// Коды Google Sign-In (sign_in_failed:<номер>).
const GOOGLE_SIGN_IN = {
  7: ['Нет связи с сервисами Google.', 'Пользователю: проверить интернет и повторить.'],
  8: ['Внутренний сбой сервисов Google.', 'Пользователю: повторить через минуту.'],
  10: ['Google не узнал подпись приложения: ключ подписи этой сборки не добавлен в OAuth-клиент Android.', 'Нам: добавить SHA-1 и SHA-256 ключа этой сборки в Google Cloud → OAuth-клиент Android. Типично для сборки RuStore и тестовых сборок.'],
  12500: ['Сервисы Google Play не смогли завершить вход.', 'Пользователю: обновить Сервисы Google Play, проверить, что на телефоне добавлен аккаунт Google (на телефонах без сервисов Google вход через Google недоступен — подойдёт Яндекс).'],
  12502: ['Вход через Google уже выполняется.', 'Пользователю: подождать и не нажимать повторно.'],
};

const NETWORK_STEPS = ['Пользователю: проверить интернет, попробовать другую сеть (Wi‑Fi или мобильный интернет) или VPN.', 'Нам: если таких сообщений много от одной страны или оператора — до сервера не достаёт маршрут; сверьтесь с сообщениями «Вход удался не сразу» (fallback_ok).'];
const DURABLE_CODES = new Set(['durable_storage_timeout', 'durable_overloaded', 'durable_retryable', 'durable_memory_exhausted', 'cloudflare_internal_error']);
const GUIDE_BY_CODE = {
  timeout: NETWORK_STEPS,
  support_read_unavailable: ['Нам: проверить этап чтения и HTTP-статус хранилища по ID диагностики.'],
  products_incomplete: ['Пользователю: снова открыть экран Premium для загрузки тарифов. Приложение также повторит загрузку автоматически.', 'Нам: сверьте недостающие ID и доступность каждого тарифа по странам в App Store Connect / Google Play Console, включая активный базовый план Google Play. Частичный каталог не означает недоступность всего магазина.'],
  storekit_no_response: ['Пользователю: проверить вход в App Store (Настройки → Apple ID → Медиаматериалы и покупки) и снова открыть экран Premium.', 'Нам: если у многих — проверьте в App Store Connect доступность подписок по странам (Подписки → Доступность) и статус «Готово к продаже».'],
  apple_unknown: ['Пользователю: войти в Apple ID в настройках iPhone или выбрать другой способ входа.', 'Нам: единичные случаи — норма; если у многих — проверьте Sign in with Apple в App Store Connect.'],
  network: NETWORK_STEPS,
  gms_unavailable: ['Пользователю: войти через Яндекс или Telegram (приложение уже подсказало это).', 'Нам: ничего не делать — так бывает на Huawei и телефонах без Google; номер после двоеточия — код ConnectionResult (1 — нет сервисов, 2 — нужно обновить, 3 — отключены).'],
  network_error: NETWORK_STEPS,
  provider_timeout: ['Пользователю: повторить через минуту.', 'Нам: сервис входа не ответил воркеру — обычно разовый сбой. Если повторяется, проверьте статус Google, Apple или Яндекса.'],
  provider_request_failed: ['Пользователю: повторить через минуту.', 'Нам: воркер не смог обратиться к сервису входа — обычно разовый сбой. Если повторяется, проверьте статус Google, Apple или Яндекса.'],
  app_key_rejected: ['Пользователю: обновить приложение из магазина.', 'Нам: у сборки нет ключа приложения или он старый. Если сообщений много — сверьте SHARED_SECRET воркера с ключом в сборке (secrets/install_notify_secret.txt).'],
  oauth_client_rejected: ['Нам: токен выдан не нашему OAuth-клиенту. Проверьте идентификаторы клиентов в настройках воркера: GOOGLE_CLIENT_IDS, GOOGLE_ANDROID_CLIENT_IDS, APPLE_CLIENT_IDS, YANDEX_CLIENT_ID.', 'Пользователю: войти другим способом.'],
  credential_expired: ['Пользователю: войти заново и проверить дату и время на телефоне.'],
  session_secret_not_configured: ['Нам: СРОЧНО — на воркере нет SESSION_SECRET, никто не сможет войти. wrangler secret put SESSION_SECRET.'],
  session_creation_failed: ['Нам: воркер не смог выдать сессию. Посмотрите логи воркера (wrangler tail) и квоты хранилища KV.'],
  storage_not_configured: ['Нам: к воркеру не подключено хранилище KV — проверьте wrangler.toml.'],
  storage_quota: ['Нам: исчерпан дневной лимит записи в хранилище KV (бесплатный план). Сброс в 00:00 UTC, либо перейти на платный план.'],
  storage_rate_limited: ['Нам: слишком частые записи в одно значение хранилища. Если повторяется — найдите, что пишет так часто (логи воркера).'],
  durable_storage_timeout: ['Нам: проверьте длительные операции хранилища и логи Durable Object в Cloudflare. Это лимит времени операции, а не дневная квота KV.'],
  durable_memory_exhausted: ['Нам: проверить логи SQLite и объём работы с хранилищем. Не повторять оплату или запись прогресса вслепую; прежние данные должны сохраняться.'],
  durable_overloaded: ['Нам: не повторяйте запрос немедленно — это усилит перегрузку. Уменьшите работу на запрос и частоту обращений к этому Durable Object; проверьте очередь и логи Cloudflare.'],
  durable_retryable: ['Нам: повтор допустим только для идемпотентной операции, с увеличивающейся паузой и новым Durable Object stub. Проверьте логи Cloudflare, если сбой повторяется.'],
  cloudflare_internal_error: ['Нам: сопоставить ID диагностики с reference в Cloudflare. Безопасное чтение можно повторить ограниченно; запись прогресса и оплату вслепую не повторять.'],
  missing_credential: ['Пользователю: войти ещё раз или другим способом.', 'Нам: если у многих — провайдер перестал возвращать токен, проверьте версию плагина входа.'],
  page_load_failed: ['Пользователю: проверить интернет и повторить; можно войти другим способом.'],
  invalid_response: ['Пользователю: перезапустить приложение и войти ещё раз. Проверить дату и время на телефоне.', 'Нам: если у многих — сервер вернул ответ в новом формате, проверьте совместимость версий.'],
  type_error: ['Нам: ошибка типа или пустого значения в коде (TypeError / CastError) — по стеку, версии и экрану найдите место и добавьте проверку.'],
  provider_rejected: ['Пользователю: войти ещё раз или другим способом.'],
  verification_unavailable: [GIVE_PREMIUM, 'Нам: проверка покупок на сервере недоступна — проверьте воркер и секреты магазинов (APPLE_IAP_*, GOOGLE_PLAY_SERVICE_ACCOUNT).'],
  store_verification_not_configured: ['Нам: СРОЧНО — на воркере не настроена проверка покупок (секреты APPLE_IAP_* или GOOGLE_PLAY_SERVICE_ACCOUNT). Покупки не будут подтверждаться.', GIVE_PREMIUM],
  store_verification_unavailable: [GIVE_PREMIUM, 'Нам: воркер не смог проверить чек у Apple/Google. Если повторяется — проверьте ключи магазина и статус сервиса.'],
  store_verification_timeout: [GIVE_PREMIUM, 'Пользователю: оставить приложение открытым — проверка повторится сама. Повторно не платить.', 'Нам: магазин отвечает медленно. Время каждой проверки — событие store_purchase_verify в логах воркера.'],
  sdk_unavailable: ['Пользователю: перезапустить приложение или войти другим способом.', 'Нам: если у многих — проверьте активацию YandexLoginSDK (client id, URL-схема в Info.plist).'],
  sign_in_in_progress: ['Пользователю: повторить вход. В версии после 2.2.7 повторное нажатие закрывает зависшее окно само.'],
  purchase_ownership_not_configured: ['Нам: на воркере не настроена привязка покупок к аккаунтам (Durable Object PURCHASE_CLAIMS).'],
  purchase_ownership_unavailable: [GIVE_PREMIUM, 'Нам: не удалось записать привязку покупки — посмотрите логи воркера.'],
  purchase_belongs_to_another_account: ['Пользователю: войти тем аккаунтом, с которого платил (Google, Яндекс или Apple — это разные аккаунты).', 'Нам: покупка уже привязана к другому аккаунту; перенос только вручную, после проверки владельца.'],
  purchase_account_mismatch: ['Пользователю: войти тем аккаунтом, с которого платил (Google, Яндекс или Apple — это разные аккаунты).', 'Нам: клиент остановил проверку покупки другого аккаунта; перенос только вручную, после проверки владельца.'],
  legacy_purchase_owner_required: ['Пользователю: не платить повторно, написать в поддержку и приложить чек Apple.', 'Нам: старая покупка без appAccountToken не привязывается автоматически; проверьте владельца и выдайте Premium вручную.'],
  unknown_product: ['Нам: сервер не знает купленный тариф — проверьте идентификаторы товаров (APPLE_PRODUCT_IDS / GOOGLE_PLAY_PRODUCT_IDS) и состав магазина.', GIVE_PREMIUM],
  wrong_product: [GIVE_PREMIUM, 'Нам: купленный товар не совпал с тарифом — сверьте идентификаторы товаров.'],
  wrong_transaction: [GIVE_PREMIUM, 'Нам: данные покупки не прошли проверку (другое приложение, окружение или подмена).'],
  wrong_subscription: [GIVE_PREMIUM, 'Нам: подписка не соответствует тарифу — сверьте идентификаторы товаров.'],
  invalid_transaction: ['Нам: магазин передал некорректный идентификатор покупки. Единичный случай — игнорируйте.'],
  missing_purchase_token: [GIVE_PREMIUM, 'Пользователю: нажать «Восстановить» на экране Premium.'],
  payment_provider_unavailable: ['Нам: платёжный сервис (Platega) недоступен. Проверьте https://my.platega.io и статус сервиса. Пользователям: попробовать позже.'],
  payment_provider_error: ['Нам: Platega вернула ошибку. Проверьте ключи PLATEGA_MERCHANT_ID / PLATEGA_SECRET, раздел «Методы приёма платежей» и баланс/состояние кассы на https://my.platega.io. Пользователю: попробовать позже.'],
  payment_provider_timeout: ['Нам: Platega не ответила вовремя. Если сообщения повторяются — проверьте статус сервиса и транзакцию в https://my.platega.io.'],
  payment_provider_auth: ['Нам: проверьте PLATEGA_MERCHANT_ID / PLATEGA_SECRET и доступность кассы в https://my.platega.io.'],
  payment_provider_rate_limited: ['Нам: Platega ограничила запросы. Подождите и проверьте, нет ли частых повторных проверок одной оплаты.'],
  payment_provider_rejected: ['Нам: проверьте сумму, валюту, метод СБП и состояние кассы в https://my.platega.io. HTTP-код провайдера указан ниже.'],
  payment_provider_invalid_response: ['Нам: проверьте статус Platega и совместимость формата ответа. Если оплата уже была — проверьте транзакцию в https://my.platega.io.'],
  payment_transaction_not_found: ['Нам: найдите заказ и транзакцию в https://my.platega.io. Если человек оплатил, а доступа нет — проверьте аккаунт и выдайте Premium вручную.'],
  page_not_opened: ['Пользователю: попробовать другой браузер или открыть оплату ещё раз. Платёж не создан или не оплачен — деньги не списаны.'],
  store_unavailable: ['Пользователю: проверить интернет, вход в App Store или Google Play и обновить магазин.'],
  billing_unavailable: ['Пользователю: проверить интернет и вход в магазин; в России Google Play оплату не принимает — там работает СБП.'],
  service_unavailable: ['Пользователю: повторить позже.', 'Нам: если у многих — проверьте статус сервиса магазина.'],
  item_unavailable: ['Нам: тариф недоступен в магазине — проверьте, что подписка «Готова к продаже» (App Store Connect / Google Play Console) и соглашения приняты.'],
  product_not_found: ['Нам: тарифа нет среди товаров магазина — проверьте идентификаторы подписок и что они «Готовы к продаже» в App Store Connect / Google Play Console. Пользователю: повторить позже.'],
  purchase_not_started: ['Пользователю: проверить вход в App Store или Google Play и попробовать снова.'],
  developer_error: ['Нам: магазин сообщил об ошибке настройки приложения — проверьте идентификатор приложения, подписку и подпись в консоли магазина.'],
  storage_error: ['Пользователю: перезапустить приложение. Если повторяется — переустановить (прогресс сохранён в облаке при входе).'],
  delivery_unknown: ['Нам: Firebase не подтвердил доставку — повторите отправку при необходимости.'],
};
// Операции без точного кода: общий совет по смыслу операции.
const GUIDE_BY_OPERATION = {
  'iap.products': ['Пользователю: проверить интернет и вход в App Store или Google Play, затем снова открыть экран Premium. Приложение само повторит загрузку цен.', 'Нам: если у многих — проверьте, что подписки «Готовы к продаже», а соглашения в App Store Connect / Google Play Console приняты.'],
  'iap.payment': ['Пользователю: проверить способ оплаты в App Store или Google Play (нет карты, карта отклонена, недостаточно средств) и попробовать снова. Apple Pay для покупок в приложении не нужен.', 'Нам: единичные случаи — обычные отказы банка, действий не требуется.'],
  'iap.buy': ['Пользователю: проверить вход в магазин и интернет, попробовать снова.'],
  'iap.init': ['Пользователю: проверить вход в App Store или Google Play. На телефонах без Google Play покупка недоступна — подойдёт СБП на сайте.'],
  'iap.restore': ['Пользователю: войти тем аккаунтом магазина, с которого покупал, и нажать «Восстановить» при хорошем интернете.', GIVE_PREMIUM],
  'iap.stream': ['Пользователю: перезапустить приложение.'],
  'iap.process': [GIVE_PREMIUM, 'Пользователю: перезапустить приложение и нажать «Восстановить».'],
  'iap.complete': ['Нам: покупка проверена и доступ выдан, магазин не получил подтверждение завершения — приложение повторит само. Действий не требуется, если не повторяется.'],
  'premium.verify': [GIVE_PREMIUM, 'Пользователю: нажать «Восстановить» на экране Premium при хорошем интернете. Повторно не платить.'],
  'web_payment.start': ['Пользователю: проверить интернет и повторить; можно оплатить в веб-версии pdd-drive.app/app.', 'Нам: если у многих — проверьте воркер и ключи Platega.'],
  'web_payment.check': ['Пользователю: подождать пару минут — доступ включится сам, повторно не платить. Если не включился — написать в поддержку.', 'Нам: проверьте платёж на https://my.platega.io (Транзакции) и выдайте Premium вручную, если оплата прошла.'],
  'web_payment.open': ['Пользователю: открыть оплату в другом браузере. Деньги не списаны.'],
  'api.user.pay-intent': ['Пользователю: повторить через минуту.', 'Нам: воркер не смог создать платёж — проверьте ключи Platega и состояние кассы.'],
  'api.user.pay-check': ['Нам: статус платежа не удалось проверить — оплата подтвердится при следующей проверке или по колбэку Platega. Если человек жалуется — проверьте платёж в кабинете Platega.'],
  'api.pay.platega.callback': ['Нам: колбэк Platega не обработан — проверьте платёж на https://my.platega.io и, если он оплачен, а доступа нет, выдайте Premium вручную.'],
  'payment.check': ['Нам: проверка платежа у Platega не завершилась, она повторится сама. Если человек жалуется — проверьте платёж в кабинете Platega.'],
  'api.user.purchase': [GIVE_PREMIUM],
  'api.user.store.status': ['Нам: проверка покупок на сервере недоступна — покупки не подтвердятся, пока не починим. Проверьте секреты магазинов на воркере.'],
  'api.user.premium': ['Пользователю: Premium покажется при следующей проверке; если нет — перезапустить приложение.'],
  'auth.dialog': ['Пользователю: закрыть окно входа и открыть снова.'],
  'google.web_button': ['Пользователю: попробовать другой браузер или войти через Яндекс/Apple. Сначала разрешите всплывающие окна.'],
  'yandex.webview': ['Пользователю: проверить интернет и повторить; можно войти через Google или Apple.'],
  'yandex.callback': ['Пользователю: повторить вход; можно войти через Google или Apple.'],
  'yandex.profile': ['Пользователю: повторить вход; можно войти через Google или Apple.'],
  'startup.premium': ['Пользователю: перезапустить приложение.'],
  'startup.auth': ['Пользователю: перезапустить приложение и войти ещё раз.'],
  'startup.progress': ['Пользователю: перезапустить приложение; прогресс при входе хранится и в облаке.'],
  'flutter.framework': ['Нам: сбой интерфейса — найдите экран по времени и версии, при повторе нужен фикс.'],
  'dart.unhandled': ['Нам: необработанная ошибка в коде — найдите операцию по времени и версии, при повторе нужен фикс.'],
  'narration.playback': ['Нам: единичные случаи — особенность устройства. Если повторяется на одной модели или версии Android — проверьте, проигрывается ли там запись в формате Opus и нужен ли запасной MP3.'],
  'notifications.push': ['Нам: проверьте FCM_SERVICE_ACCOUNT и токен устройства; единичные случаи — устаревшие токены.'],
  'analytics.prepare': ['Нам: события сохранены и уйдут при следующей попытке; если повторяется — логи воркера.'],
  'analytics.flush': ['Нам: события сохранены и уйдут при следующей попытке; если повторяется — проверьте лимит KV.'],
  'cron.maintenance': ['Нам: плановая задача упала — логи воркера (wrangler tail), при повторе нужен фикс.'],
  'cron.game_week': ['Нам: неделя рейтинга игры не закрылась — логи воркера; при необходимости закройте неделю вручную.'],
  'cron.daily_report': ['Нам: суточный отчёт не ушёл — логи воркера и настройки Telegram.'],
  'auth.recovered': ['Вход удался сам благодаря повтору или запасному адресу. Действий не требуется; если таких сообщений много — у части пользователей плохая связь с сервером.'],
};

// Коды StoreKit (storekit_…) без отдельной записи: понятная расшифровка.
const STOREKIT_STEPS = ['Пользователю: проверить интернет и вход в App Store (Настройки → Apple ID) и повторить.', 'Нам: если у многих — проверьте в App Store Connect, что подписки «Готовы к продаже», а соглашения приняты.'];

export function incidentGuide(event) {
  const operation = String(event.operation ?? '');
  const code = String(event.code ?? '');
  const [baseCode, ...rest] = code.split(':');
  const detail = rest.join(':');
  let level = 'high';
  if (operation === 'auth.recovered') level = 'info';
  else if (CRITICAL_OPERATIONS.has(operation)) level = storeRecheckWithPremium(event) ? 'low' : 'critical';
  else if (operation === 'iap.products' && event.context?.phase === 'background') level = 'low';
  else if (operation === 'startup.premium' && baseCode === 'timeout') level = 'low';
  else if (event.category === 'infrastructure' && /^cron\.game_week$/.test(operation)) level = 'high';
  else if (LOW_OPERATIONS.test(operation)) level = 'low';
  else if (event.category === 'app' && !/^(flutter|dart)\./.test(operation) && !/^(startup\.(premium|auth)|auth\.dialog)$/.test(operation)) level = 'low';
  // Нехватка настройки на сервере блокирует всех — это срочно независимо от операции.
  if (event.origin === 'server' && (baseCode === 'durable_memory_exhausted' ||
      (event.status >= 500 && ['api.store.google.notifications', 'api.store.apple.notifications', 'api.user.pay-check'].includes(operation)))) level = 'critical';
  if (['session_secret_not_configured', 'store_verification_not_configured'].includes(baseCode)) level = 'critical';

  const steps = [];
  const what = [];
  if (level === 'low' && storeRecheckWithPremium(event)) {
    const until = new Date(event.premiumActiveUntil).toLocaleDateString('ru-RU', { timeZone: 'Europe/Moscow' });
    what.push('В сохранённом серверном профиле Premium активен до ' + until + '. Завершение текущей операции и состояние доступа на устройстве нужно проверить.');
    steps.push('Повторно платить не нужно. Сверьте эту транзакцию, срок подписки и аккаунт; при отсутствии доступа помогите восстановить покупку.');
  }
  if (baseCode === 'lava_provider_unavailable' && event.origin === 'server') {
    if (detail === 'cancel') {
      level = 'critical';
      what.push('Отключение автопродления не подтверждено.');
      steps.push('Сверьте автопродление в Lava.top. Не считайте подписку отменённой до подтверждения.');
    } else {
      what.push(({ create: 'Оформление подписки.', checkout: 'Загрузка данных оплаты.', status: 'Проверка состояния подписки.' })[detail] || 'Операция с подпиской.');
      steps.push('Проверьте подписку и последний платёж в Lava.top. При списании не предлагайте платить повторно.');
    }
  }
  if (baseCode === 'credential_rejected' && detail) {
    const hit = CREDENTIAL_DETAILS.find(([re]) => re.test(detail));
    if (hit) {
      const status = detail.match(/_(\d+)$/)?.[1] ?? '';
      what.push(hit[1].replace('$1', status));
      steps.push(hit[2].replace('$1', status));
    }
  }
  const tries = detail.match(/^(\d+)x$/)?.[1];
  if (tries && ['timeout', 'network', 'network_error'].includes(baseCode)) {
    what.push('Попыток входа: ' + tries + ' (основной и запасной адрес) — ни одна не прошла.');
  } else if (tries && ['retry_ok', 'fallback_ok'].includes(baseCode)) {
    what.push('Попыток до успеха: ' + tries + '.');
  }
  if (baseCode === 'sign_in_failed' && /^\d+$/.test(detail)) {
    const known = GOOGLE_SIGN_IN[Number(detail)];
    if (known) { what.push(known[0]); steps.push(known[1]); }
  }
  if (event.category === 'infrastructure' && /^cron\./.test(operation) && detail) {
    what.push('Плановая задача: ' + detail + '.');
  }
  if (!steps.length) {
    const byCode = Object.hasOwn(GUIDE_BY_CODE, baseCode) ? GUIDE_BY_CODE[baseCode] : null;
    const byOperation = Object.hasOwn(GUIDE_BY_OPERATION, operation) ? GUIDE_BY_OPERATION[operation] : null;
    if (byCode) steps.push(...byCode);
    else if (/^storekit2?_/.test(baseCode)) steps.push(...STOREKIT_STEPS);
    else if (byOperation) steps.push(...byOperation);
  }
  if (DURABLE_CODES.has(baseCode) && event.category === 'purchase') {
    steps.push('Если человек уже оплатил, повторно не платить. Сверьте существующую транзакцию в магазине или Platega и её привязку к аккаунту.');
    if (CRITICAL_OPERATIONS.has(operation)) steps.push(GIVE_PREMIUM);
  }
  const [emoji, label, meaning] = LEVELS[level];
  return { level, emoji, label,
    meaning: storeRecheckWithPremium(event) && level === 'low'
      ? 'в серверном профиле есть Premium; текущая покупка требует проверки' : meaning,
    what: what[0] || null, steps: steps.slice(0, 3) };
}
const PROVIDERS = { google: 'Google', apple: 'Apple ID', yandex: 'Яндекс', telegram: 'Telegram', appstore: 'App Store', googleplay: 'Google Play', platega: 'СБП · Platega', firebase: 'Firebase' };
const PLATFORMS = { android: 'Android', ios: 'iOS', web: 'Веб', macos: 'macOS', windows: 'Windows', linux: 'Linux' };
export const providerLabel = value => Object.hasOwn(PROVIDERS, value) ? PROVIDERS[value] : 'Не определён';
// Приложение присылает TargetPlatform по имени enum: «iOS», «macOS» — без регистра не совпадали.
export const platformLabel = value => {
  const key = String(value ?? '').toLowerCase();
  return Object.hasOwn(PLATFORMS, key) ? PLATFORMS[key] : 'Не определена';
};
const STORES = { googlePlay: 'Google Play', rustore: 'RuStore', appStore: 'App Store' };
export const storeLabel = value => Object.hasOwn(STORES, value) ? STORES[value] : 'Не определён';
