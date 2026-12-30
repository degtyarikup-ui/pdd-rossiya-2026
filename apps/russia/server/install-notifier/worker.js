export { EconomyPayouts } from './economy_payouts.js';
import { pollStoreReviews, storeReviewsAdmin } from './store_reviews.js';
export { StoreReviews } from './store_reviews.js';
import { paywallButtons, adminOffers, checkSbpTrial, readCatalog, WEB_TARIFFS } from './premium_offers.js';
import { PAYWALL_NAV, PAYWALL_VIEW, PAYWALL_JS } from './paywall_ui.js';
import { OFFERS_NAV, OFFERS_VIEW, OFFERS_JS } from './premium_offers_ui.js';
import { PROMOCODES_NAV_HTML, PROMOCODES_VIEW_HTML, PROMOCODES_CLIENT_JS } from './promocodes_ui.js';
import { secureResponse } from './security_headers.js';
import { rankedRequest } from './ranked_runs.js';
export { RankedRuns } from './ranked_runs.js';
import { purgeSupport } from './support_access.js';
import { israelLoginPage, issueIsraelLogin, revokeIsraelLogin, proxyIsraelAdmin } from './admin_israel.js';
import { adminLogin, verifyAdminAuth, adminCookieToken, adminCsrfToken, ADMIN_SECURITY_CLIENT_JS } from './admin_security.js';
import { HttpFailure, boundedJson, abuseBudget } from './request_security.js';
export { SecurityState } from './request_security.js';
import { acceptNoticeMetrics, noticeMetricsForAdmin } from './notice_metrics.js';
import { storeProducts, isTrialProduct } from './store_products.js';
import { forwardLavaHeaders, lavaFailure, lavaHeaders, serverErrorContext } from './diagnostic_context.js';
import { reportSourceLabel, reportQuestionDetails } from './report_questions.js';
import { mergeProgress } from './progress_merge.js';
import { editProfile, profileSettings, serveAvatar } from './profile_editor.js';
import { gameProfile } from './game_profile.js';
import { awardGameScore, gameDailySummary, validGameRunId } from './game_scoring.js';
import { notificationRequest, readNotificationFeed, uploadNotificationImage, serveNotificationImage } from './notifications.js';
export { NotificationsState } from './notifications.js';
export { SchoolLoginGrant } from './school_login.js';
export { TelegramAuthState } from './telegram_auth.js';
import { NOTIFICATIONS_NAV_HTML, NOTIFICATIONS_VIEW_HTML, NOTIFICATIONS_CLIENT_JS } from './notifications_ui.js';
import { TASKS_NAV_HTML, TASKS_VIEW_HTML, TASKS_CLIENT_JS } from './tasks_ui.js';
import { handleTasksAdmin, maintainTaskLifecycle } from './tasks_admin.js';
import { ECONOMY_NAV_HTML, ECONOMY_VIEW_HTML, ECONOMY_CLIENT_JS } from './economy_ui.js';
import { getUsdRate } from './economy_fx.js';
import { getCloudflareBilling } from './economy_cloudflare.js';
import { handleEconomyAdmin } from './economy_admin.js';
import { monitorLavaCatalog } from './ops_lava_monitor.js';
import { recheckLavaPayment } from './ops_lava_recheck.js';
import { monitorPlatega } from './ops_platega_monitor.js';
import { receiveRuApiMonitor } from './ops_ru_api_monitor.js';
import { monitorPublicApi, monitorVps, receiveVpsSnapshot } from './ops_vps_monitor.js';
import { postNewExpenses } from './ops_expenses.js';
import { mapAdminReads } from './admin_reads.js';
import { observeSubscription } from './subscription_events.js';
import { premiumBanner, premiumContextLines, premiumDate, premiumPurchaseEntryLine } from './premium_message.js';
import { metadataFields, acquisitionFields, mergeAcquisition, attributionLines, installSourceLines, deviceLine, attributedDestination, marketingSource, siteSourceKey, SOURCE_LABELS } from './attribution.js';
import { storeReportSnapshot } from './store_reports.js';
import { renderDailyChart, pngBase64 } from './daily_chart.js';
import { getAdsConfig, filterAdsForClient } from './ads_config.js';
export { TrafficState } from './traffic_state.js';
export { TelegramQueue, resolveTopicThreadId, getTopicThreadId, telegramChatId } from './telegram_queue.js';
export { SocialPublisher } from './social_guard.js';
import { pollErrorCommands, sendErrorDigest, getTopicThreadId, requiresTelegramTopic, requiresOpsThread, telegramChatId } from './telegram_queue.js';
import { readTelegramTopics, setupTelegramTopics } from './telegram_topics.js';
import {
  handleSupportSendMessage,
  handleSupportGetMessages,
  handleSupportGetFile,
  handleTelegramWebhook,
  handleSupportSetupWebhook,
  handleSupportWebhookInfo,
} from './support_chat.js';
import { trafficRequest } from './traffic_state.js';
import { closeFinishedGameWeeks, bestGameRank, deleteGameBest } from './game_weeks.js';
export { RatingState } from './rating_state.js';
import {
  ratingRpc,
  readUserRating,
  saveUserRating,
  settleUserPeriods,
  dispatchRatingAward,
  closeFinishedRatingSeasons,
  deleteUserFromRating,
  buildRatingOverviewPayload,
} from './rating_state.js';
import {
  awardLearningProgress,
  awardGameRatingPoints,
  ratingWeekKey,
  ratingSeasonKey,
  unlockedGaragePaints,
  LEAGUES,
} from './rating_scoring.js';
export { PurchaseClaims } from './purchase_claims.js';
export { SupportThread } from './support_thread.js';
import { reconcileAppleResubscription } from './apple_resubscription.js';
import { verifyStorePurchase, mergePlaySubscriptions, claimPurchase, refreshStoreEntitlement, storeEntitlementExpiry, googleOrderMoney, googleOrderDetails, StoreError, withStoreDeadline, PURCHASE_VERIFY_DEADLINE_MS } from './store_verification.js';
import { setEntitlement, extendEntitlement, entitlementsOf, storeSubscriptions } from './entitlements.js';
import { accountTokenForUserId } from './store_account.js';
import { deleteAccountDocuments, executeAppleRevocation } from './apple_account.js';
import { handlePayIntent, handlePayCheck, handlePayLead, handlePlategaCallback, listPayIntents, webPaymentsLive, refreshPaymentOrder, PaymentError } from './payments.js';
import { accountLookupCode, handleAuth, authorizeUserRequest, revokeUserSessions, readSession, sessionAccountId } from './user_auth.js';
import { refreshProviderKeyCaches } from './provider_keys.js';
import { readAiRequest, AiRequestError, AI_PROVIDER_TIMEOUT_MS, AI_FAILURE_REASONS, aiHttpFailure } from './ai_request.js';
import { aiScopePrompt, aiScopeContents, AI_SCOPE_SCHEMA, aiScopeRefusal, isExplicitCodeRequest, parseScopedAiReply } from './ai_scope.js';
import { routeAccountRequest, accountRead, accountWrite, accountRpc } from './account_state.js';
export { AccountState } from './account_state.js';
export { AiQuotaState } from './ai_quota.js';
import { questionVideos } from './question_videos.js';
import { aiQuota } from './ai_quota.js';
import { privatePushTopic } from './notification_identity.js';
import { scanRetention } from './account_retention.js';
import { reconcilePayments, reconcileSubscriptions, ReconcilePageFailure } from './account_maintenance.js';
import { handleStoreNotification, appleNotificationToken } from './store_notifications.js';
import { handleTelegramAuthRequest, handleTelegramAuthCheck } from './telegram_auth.js';
import { handleClientIncident, deferIncident, errorCode, isIncidentReported, incidentReportedHeader } from './diagnostics.js';
import { APPLE_WEB_CALLBACK_PATH, handleAppleWebCallback } from './apple_web_callback.js';
import { readLavaSales, lavaReportSlot } from './lava_revenue.js';
import { premiumEventSource, isPaidPremiumEvent, premiumPurchaseEvent, recordPremiumPurchase, buildPremiumDailyMessage,
  premiumChartPoint, premiumChartSlots, premiumHistoryMissing, premiumNeedsFx, validPremiumMoney } from './premium_analytics.js';
import { recordPremiumDailyPurchase, recordPremiumTransaction, premiumRevenueSnapshot, premiumTransactionId, sanitizePremiumTransaction } from './premium_revenue_analytics.js';
import { handleSocialAdmin, handleVideoStream, handleVideoThumb, runAutoPost } from './social.js';
import { SOCIAL_VIEW_HTML, SOCIAL_CLIENT_JS } from './social_ui.js';
import { handleThreadsAdmin, runThreadsSchedule } from './threads.js';
import { THREADS_VIEW_HTML, THREADS_CLIENT_JS } from './threads_ui.js';
import { BLOG_VIEW_HTML, BLOG_CLIENT_JS } from './blog_ui.js';
import { PUBLICATIONS_VIEW_HTML, PUBLICATIONS_CLIENT_JS, enhancePublicationsHtml } from './publications_ui.js';
import { ADMIN_THEME_HTML, ADMIN_THEME_CLIENT_JS } from './admin_theme.js';
import { AI_VIEW_HTML, enhanceAiClientJs } from './ai_ui.js';
import { AI_MODELS, getActiveAiModel, isSupportedAiModel, aiModelPricing, aiModelName, aiGenerationConfig, aiReply, aiUsage } from './ai_models.js';
import { LINKS_VIEW_HTML, LINKS_CLIENT_JS } from './links_ui.js';
import { SUPPORT_NAV, SUPPORT_VIEW, SUPPORT_CLIENT } from './support_ui.js';
import { enhanceAdminHtml, enhanceAdminClientJs, ADMIN_UI_CLIENT_JS } from './admin_ui.js';
import { ADMIN_DATA_STYLES, ADMIN_DATA_CLIENT_JS } from './admin_data.js';
import { StatsBuffer } from './stats_buffer.js';
import { handleUsersAdmin, isPremiumActive } from './users_admin.js';
import { handlePromoClaim, handlePromoAdmin } from './promocodes.js';
import { handleGetReferral, handleClaimReferral } from './referrals.js';
import { putUserRecord, putUserActivity, listUserSummaries } from './user_store.js';
import { usersSnapshot } from './analytics_data.js';
import { acceptUsage, applyUsage, usageSnapshot } from './usage_analytics.js';
import { handleLinksAdmin } from './links_admin.js';
import { USERS_VIEW_HTML, USERS_CLIENT_JS } from './users_ui.js';
import { ANALYTICS_VIEW_HTML, ANALYTICS_CLIENT_JS } from './analytics_ui.js';
import { BRAND_SVGS_CLIENT_JS } from './brand_icons.js';

// Durable Object буфера статистики (см. trackStats / flushBufferedStats).
export { StatsBuffer };
import { DEFAULT_BLOG_ARTICLES } from './blog_catalog.js';
import { handlePublicBlogSchedule } from './blog_schedule.js';

// Cloudflare Worker: уведомления о новых установках ПДД-приложения в Telegram
// + ежемесячная сводка (1-го числа). Токен бота — в секрете воркера (BOT_TOKEN),
// в приложение не попадает.
//
// Секреты (wrangler secret put <ИМЯ>):
//   BOT_TOKEN     — токен бота от @BotFather
//   CHAT_ID       — id чата/группы
//   SHARED_SECRET — (опц.) защита эндпоинта; если задан — приложение шлёт его
//                   в заголовке x-install-secret.
// KV (namespace INSTALLS): счётчик #N, дедуп по install_id, помесячные счётчики.
// Cron (см. wrangler.toml, "0 6 1 * *"): 1-го числа в 09:00 МСК — итоги месяца.

const FLAGS = { ru: '🇷🇺', by: '🇧🇾', rs: '🇷🇸' };

// CORS: веб-версия шлёт запрос из браузера с другого домена (pdd-drive.ru →
// воркер). Без этих заголовков браузер блокирует cross-origin POST.
const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'content-type, x-install-secret, authorization, x-support-secret, x-admin-csrf, x-pdd-checkout',
  'Access-Control-Expose-Headers': 'Retry-After, x-auth-diagnostic-id',
  'Access-Control-Max-Age': '86400',
};

function esc(s) {
  return String(s ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');
}

// Боты/краулеры/сканеры/HTTP-библиотеки по User-Agent. Применяется ТОЛЬКО к
// вебу — у приложения UA от Dart (dart:io), его фильтровать нельзя.
const BOT_UA_RE =
  /bot|crawl|spider|slurp|headless|phantom|puppeteer|playwright|selenium|webdriver|lighthouse|pagespeed|gtmetrix|pingdom|uptime|statuscake|monitor|preview|scan|python-requests|python-urllib|curl\/|wget|go-http|okhttp|java\/|apache-httpclient|axios|node-fetch|libwww|httpx|facebookexternalhit|whatsapp|discord|slack|twitter|linkedin|bingpreview|yandex|petal|ahrefs|semrush|mj12|dotbot|dataforseo|censys|masscan|zgrab|nuclei|google/i;

function isWebRequest(body) {
  return body.source === 'Web' || body.platform === 'web';
}

// Семейство ОС по UA-заголовку запроса.
function uaOsFamily(ua) {
  if (/android/i.test(ua)) return 'android';
  if (/iphone|ipad|ipod/i.test(ua)) return 'ios';
  if (/windows/i.test(ua)) return 'windows';
  if (/mac os x/i.test(ua)) return 'mac';
  if (/x11|linux/i.test(ua)) return 'linux';
  return '';
}

// Семейство ОС по navigator.platform (приходит в поле os веб-клиента).
function platformOsFamily(p) {
  p = String(p || '').toLowerCase();
  if (p.includes('iphone') || p.includes('ipad')) return 'ios';
  if (p.includes('armv') || p.includes('aarch') || p.includes('android')) return 'android';
  if (p.includes('win')) return 'windows';
  if (p.includes('mac')) return 'mac';
  if (p.includes('linux')) return 'linux';
  return '';
}

function looksLikeBot(request, body) {
  const ua = request.headers.get('user-agent') || '';
  if (ua.length < 15) return true; // «браузер» без нормального UA — почти всегда бот
  if (BOT_UA_RE.test(ua)) return true;
  if (body.webdriver === true) return true;
  // Десктопный Linux (X11; Linux x86_64) — для мобильной РФ-аудитории это почти
  // всегда headless-краулер, маскирующийся под обычный Chrome (реальные юзеры —
  // телефоны Android/iOS; Windows/Mac-десктоп при этом НЕ трогаем).
  if (/x11|linux x86_64/i.test(ua)) return true;
  // Рассогласование ОС в UA-заголовке и в navigator.platform — верный признак
  // спуфинга (боты подделывают их по-разному: напр. UA=Windows, platform=Linux).
  const uaOs = uaOsFamily(ua);
  const navOs = platformOsFamily(body.os);
  if (uaOs && navOs && uaOs !== navOs) return true;
  return false;
}

// Временный диагностический лог последних веб-UA (для проверки фильтра).
async function logUa(env, ua, bot) {
  if (!env.INSTALLS) return;
  try {
    const raw = await env.INSTALLS.get('ualog');
    const arr = raw ? JSON.parse(raw) : [];
    arr.push({ ua: String(ua).slice(0, 220), bot });
    while (arr.length > 25) arr.shift();
    await env.INSTALLS.put('ualog', JSON.stringify(arr));
  } catch (_) {}
}

function jsonResponse(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json', ...CORS_HEADERS, ...extraHeaders },
  });
}

// Ключ дня по московскому времени: "YYYY-MM-DD".
function mskDayKey(d) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Europe/Moscow',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(d || new Date());
  const y = parts.find((p) => p.type === 'year').value;
  const m = parts.find((p) => p.type === 'month').value;
  const day = parts.find((p) => p.type === 'day').value;
  return `${y}-${m}-${day}`;
}

function mskTime(d) {
  return new Intl.DateTimeFormat('ru-RU', {
    timeZone: 'Europe/Moscow',
    dateStyle: 'short',
    timeStyle: 'short',
  }).format(d);
}

// Регион из locale ("ru-RU" → "RU", "en-US" → "US"); без региона — весь locale.
function regionFromLocale(locale) {
  if (!locale) return null;
  const parts = String(locale).split(/[-_]/);
  return parts.length > 1 ? parts[parts.length - 1].toUpperCase() : String(locale);
}

// Осмысленный источник для показа: настоящие магазины (Google Play, RuStore,
// App Store, TestFlight и т.п.) — показываем. Технические установщики (сырой
// пакет com.android.shell = adb, com.apple.testflight и пр.), 'unknown',
// sideload, 'Web' — скрываем (это либо шум разработки, либо роль уже у иконки).
function displaySource(source) {
  if (!source) return null;
  if (source === 'Web' || source === 'unknown') return null;
  if (source.includes('.')) return null; // сырой пакет-установщик (com.*.*)
  const low = source.toLowerCase();
  if (low.includes('sideload') || low.includes('неизвест')) return null;
  return source;
}

// Магазин по пакету-установщику. Клиент уже пытается это отобразить, но его
// таблица регистрозависима (реальный installerStore — 'com.apple.testflight'),
// поэтому нормализуем ещё и на сервере — чинится без пересборки приложения.
const STORE_BY_PACKAGE = {
  'com.android.vending': 'Google Play',
  'ru.vk.store': 'RuStore',
  'com.apple.appstore': 'App Store',
  'com.apple.testflight': 'TestFlight',
};
const KNOWN_STORE_NAMES = new Set(
  Object.values(STORE_BY_PACKAGE).map((s) => s.toLowerCase()),
);

function getMskHour(d) {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'Europe/Moscow',
    hour: 'numeric',
    hour12: false,
  }).formatToParts(d);
  return parseInt(parts.find((p) => p.type === 'hour').value, 10);
}

function getSlotInfo(d = new Date()) {
  const hour = getMskHour(d);
  // Ночной слот: с 22:00 вчера до 09:59 сегодня (отчет в 10:00 МСК)
  // Дневной слот: с 10:00 сегодня до 21:59 сегодня (отчет в 22:00 МСК)
  if (hour >= 22) {
    // После 22:00 начинается ночной слот следующего дня
    const tomorrow = new Date(d.getTime() + 24 * 3600 * 1000);
    return { slotType: 'night', slotDate: mskDayKey(tomorrow) };
  } else if (hour < 10) {
    return { slotType: 'night', slotDate: mskDayKey(d) };
  } else {
    return { slotType: 'day', slotDate: mskDayKey(d) };
  }
}

function emptySlotData() {
  return {
    installs: 0,
    installsByStore: {
      'RuStore': 0,
      'Google Play': 0,
      'App Store': 0,
    },
    views: 0,
    viewsBySource: {},
    clicks: 0,
    clicksByStore: {
      'RuStore': 0,
      'Google Play': 0,
      'App Store': 0,
    },
    aiRequests: 0,
    aiCostUsd: 0,
    registrations: 0,
  };
}

async function getSlotData(env, slotDate, slotType) {
  if (!env.INSTALLS) return emptySlotData();
  const key = `slot:${slotDate}:${slotType}`;
  try {
    const raw = await env.INSTALLS.get(key);
    if (raw) return JSON.parse(raw);
  } catch (_) {}
  return emptySlotData();
}

// Применяет событие к данным 12-часового слота (для отчётов в Telegram).
// Чистая функция: ничего не читает и не пишет в KV — запись делает
// flushBufferedStats одним махом для всей пачки событий.
function applyEventToSlot(slotData, event) {
  if (!slotData.installsByStore) slotData = emptySlotData();

  if (['purchase', 'report'].includes(event.type)) {
    if (event.type === 'purchase' && !isPaidPremiumEvent(event)) return slotData;
    const key = event.type === 'purchase' ? 'purchases' : 'reports';
    slotData[key] = (slotData[key] || 0) + 1;
    if (event.type === 'purchase') recordPremiumPurchase(slotData, event);
    return slotData;
  }
  if (event.type === 'registration') {
    slotData.registrations = (slotData.registrations || 0) + 1;
    const channel = marketingSource(event.marketingSource);
    if (channel !== 'unknown') {
      slotData.registrationsByMarketingSource ||= {};
      slotData.registrationsByMarketingSource[channel] = (slotData.registrationsByMarketingSource[channel] || 0) + 1;
    }
    if (event.marketingSource === 'threads') slotData.threadsRegistrations = (slotData.threadsRegistrations || 0) + 1;
    return slotData;
  }
  if (event.type === 'install' && event.kind === 'unclassified') {
    slotData.unclassified = (slotData.unclassified || 0) + 1;
    return slotData;
  }
  // Давний пользователь после обновления — не установка (и в отчёте тоже).
  if (event.type === 'install' && event.kind === 'returning') {
    slotData.returning = (slotData.returning || 0) + 1;
    return slotData;
  }

  if (event.type === 'view') {
    slotData.views++;
    const source = siteSourceKey(event.source);
    slotData.viewsBySource ||= {};
    slotData.viewsBySource[source] = (slotData.viewsBySource[source] || 0) + 1;
  } else if (event.type === 'click') {
    slotData.clicks++;
    if (event.source === 'threads') slotData.threadsClicks = (slotData.threadsClicks || 0) + 1;
    const tgt = String(event.target || '').toLowerCase();
    if (tgt.includes('rustore')) {
      slotData.clicksByStore['RuStore'] = (slotData.clicksByStore['RuStore'] || 0) + 1;
    } else if (tgt.includes('gplay') || tgt.includes('google')) {
      slotData.clicksByStore['Google Play'] = (slotData.clicksByStore['Google Play'] || 0) + 1;
    } else if (tgt.includes('appstore') || tgt.includes('apple')) {
      slotData.clicksByStore['App Store'] = (slotData.clicksByStore['App Store'] || 0) + 1;
    } else {
      const storeName = event.target || 'Другое';
      slotData.clicksByStore[storeName] = (slotData.clicksByStore[storeName] || 0) + 1;
    }
  } else if (event.type === 'install') {
    slotData.installs++;
    const channel = marketingSource(event.marketingSource);
    slotData.installsByMarketingSource ||= {};
    slotData.installsByMarketingSource[channel] = (slotData.installsByMarketingSource[channel] || 0) + 1;
    const store = String(event.source || '').trim();
    const plat = String(event.platform || '').toLowerCase();
    if (store === 'RuStore') {
      slotData.installsByStore['RuStore'] = (slotData.installsByStore['RuStore'] || 0) + 1;
    } else if (store === 'Google Play') {
      slotData.installsByStore['Google Play'] = (slotData.installsByStore['Google Play'] || 0) + 1;
    } else if (store === 'App Store' || plat === 'ios') {
      slotData.installsByStore['App Store'] = (slotData.installsByStore['App Store'] || 0) + 1;
    } else if (store === 'Web') {
      slotData.installsByStore['Web'] = (slotData.installsByStore['Web'] || 0) + 1;
    } else {
      slotData.installsByStore[store] = (slotData.installsByStore[store] || 0) + 1;
    }
  }

  return slotData;
}


function formatCostUsd(num) {
  const n = Number(num) || 0;
  if (n === 0) return '$0.00';
  if (n < 0.01) return '$' + n.toFixed(4);
  return '$' + n.toFixed(2);
}

function formatNumberWithSpaces(num) {
  if (num === null || num === undefined) return '0';
  return String(num).replace(/\B(?=(\d{3})+(?!\d))/g, ' ');
}

function mergeSlotData(a, b) {
  const sum = (x, y) => {
    const out = { ...(x || {}) };
    for (const [k, v] of Object.entries(y || {})) out[k] = (out[k] || 0) + (v || 0);
    return out;
  };
  return {
    installs: (a.installs || 0) + (b.installs || 0),
    installsByStore: sum(a.installsByStore, b.installsByStore),
    installsByMarketingSource: sum(a.installsByMarketingSource, b.installsByMarketingSource),
    views: (a.views || 0) + (b.views || 0),
    viewsBySource: sum(a.viewsBySource, b.viewsBySource),
    clicks: (a.clicks || 0) + (b.clicks || 0),
    clicksByStore: sum(a.clicksByStore, b.clicksByStore),
    aiRequests: (a.aiRequests || 0) + (b.aiRequests || 0),
    aiCostUsd: (a.aiCostUsd || 0) + (b.aiCostUsd || 0),
    registrations: (a.registrations || 0) + (b.registrations || 0),
    registrationsByMarketingSource: sum(a.registrationsByMarketingSource, b.registrationsByMarketingSource),
    threadsViews: (a.threadsViews || 0) + (b.threadsViews || 0),
    threadsClicks: (a.threadsClicks || 0) + (b.threadsClicks || 0),
    threadsRegistrations: (a.threadsRegistrations || 0) + (b.threadsRegistrations || 0),
    purchases: (a.purchases || 0) + (b.purchases || 0),
    reports: (a.reports || 0) + (b.reports || 0),
  };
}

// Новые метрики появились в production в этот момент; отсутствие истории не равно нулю.
const EXTRA_METRICS_STARTED_AT = Date.parse('2026-10-03T21:03:13.125Z');
export function dailyReportEnd(now = new Date()) {
  const end = new Date(now);
  end.setUTCHours(19, 0, 0, 0);
  if (end > now) end.setUTCDate(end.getUTCDate() - 1);
  return end;
}
// Суточный отчёт: ночной слот (22:00 вчера – 10:00) + дневной (10:00 – 22:00).
async function buildDailyReport(env, now = new Date(), lavaSales) {
  const end = dailyReportEnd(now);
  const date = mskDayKey(end);
  const data = mergeSlotData(
    await getSlotData(env, date, 'night'),
    await getSlotData(env, date, 'day'),
  );
  data.purchases += lavaReportSlot(lavaSales ?? await readLavaSales(env), end.getTime()).purchases;
  let grandTotal = 0;
  let registeredTotal = 0;
  try {
    grandTotal = await readCounter(env, 'counter');
    registeredTotal = await readCounter(env, 'counter:registered_users');
  } catch (_) {}
  return buildDailyReportMessage({ data, grandTotal, registeredTotal, end });
}

export async function dailyChartPoints(env, now = new Date()) {
  return Promise.all(Array.from({ length: 7 }, async (_, i) => {
    const date = mskDayKey(new Date(dailyReportEnd(now).getTime() - (6 - i) * 86400000));
    const nightRaw = await env.INSTALLS.get(`slot:${date}:night`);
    const dayRaw = await env.INSTALLS.get(`slot:${date}:day`);
    const data = mergeSlotData(nightRaw ? JSON.parse(nightRaw) : emptySlotData(), dayRaw ? JSON.parse(dayRaw) : emptySlotData());
    return { date, available: nightRaw != null || dayRaw != null, installs: data.installs, registrations: data.registrations };
  }));
}
export async function sendDailyReport(env, now = new Date(), dedupKey = null, lavaSales) {
  const text = await buildDailyReport(env, now, lavaSales);
  if (!env.TELEGRAM) return sendTelegram(env, text, dedupKey);
  let photoBase64;
  try { photoBase64 = pngBase64(await renderDailyChart(await dailyChartPoints(env, now))); }
  catch (_) { console.error('Daily chart unavailable; sending text'); return sendTelegram(env, text, dedupKey); }
  const caption = text.length <= 1024 ? text : `📊 Сводка ПДД · ${mskDayKey(dailyReportEnd(now))}\nУстановки и регистрации за 7 суток (22:00–22:00 МСК). Нет данных обозначено N/A. Полный отчёт ниже.`;
  const messages = [{ text: caption, photoBase64 }];
  if (caption !== text) messages.push({ text });
  const stub = env.TELEGRAM.get(env.TELEGRAM.idFromName(String(env.CHAT_ID)));
  return stub.fetch('https://telegram/enqueue', { method: 'POST', body: JSON.stringify({ messages, dedupKey }) });
}

async function readPremiumSlots(env, date) {
  return Promise.all(['night', 'day'].map(async slot => {
    const raw = await env.INSTALLS.get(`slot:${date}:${slot}`);
    return raw ? JSON.parse(raw) : null;
  }));
}

async function sendPremiumDailyReport(env, end, lavaSales) {
  const date = mskDayKey(end);
  const dates = Array.from({ length: 7 }, (_, i) => mskDayKey(new Date(end.getTime() - (6 - i) * 86400000)));
  const week = await Promise.all(dates.map(day => day === date ? readPremiumSlots(env, day) : readPremiumSlots(env, day).catch(() => [])));
  let chartWeek = week;
  if (week.some(premiumHistoryMissing)) {
    try {
      const history = JSON.parse(await env.INSTALLS.get('premium:chart_history'));
      chartWeek = week.map((slots, i) => premiumChartSlots(slots, history?.[dates[i]]));
    } catch (_) { /* Missing historical prices are rendered as unavailable. */ }
  }
  // Restore old slot prices before appending the independent Lava ledger.
  const withLava = (slots, i) => {
    const extra = lavaReportSlot(lavaSales, end.getTime() - (6 - i) * 86400000);
    return extra.purchases ? [...slots, extra] : slots;
  };
  chartWeek = chartWeek.map(withLava);
  const today = withLava(week.at(-1), 6);
  const rate = chartWeek.some(premiumNeedsFx) || premiumNeedsFx(today)
    ? await getUsdRate(env, { now: end.getTime(), allCurrencies: true }).catch(() => null)
    : null;
  const fx = rate?.requestedDay === date ? rate : null;
  const text = buildPremiumDailyMessage(today, dailyReportPeriod(end), fx);
  const dedupKey = 'premium-daily:' + date;
  if (!env.TELEGRAM) return sendTelegram(env, text, dedupKey);

  let messages = [{ text }];
  try {
    const points = chartWeek.map((slots, i) => premiumChartPoint(dates[i], slots, fx));
    const photoBase64 = pngBase64(await renderDailyChart(points, { premium: true }));
    messages = text.length <= 1024 ? [{ text, photoBase64 }] : [
      { text: `⭐ Premium · ${dailyReportPeriod(end)}`, photoBase64 }, { text },
    ];
  } catch (_) { console.error('Premium daily chart unavailable; sending text'); }
  const stub = env.TELEGRAM.get(env.TELEGRAM.idFromName(String(telegramChatId(env))));
  return stub.fetch('https://telegram/enqueue', { method: 'POST', body: JSON.stringify({ messages, dedupKey }) });
}

export async function finishPendingDailyReport(env) {
  const raw = await env.INSTALLS.get('tg:daily_pending');
  if (!raw) return;
  const { scheduledTime } = JSON.parse(raw);
  if (!await flushStatsBuffer(env)) return; // Backlog is durable; five-minute cron retries.
  const now = new Date(scheduledTime);
  const lavaSales = await readLavaSales(env);
  const response = await sendDailyReport(env, now, 'daily:' + mskDayKey(now), lavaSales);
  if (!response.ok) throw new Error('daily report queue unavailable');
  const premiumResponse = await sendPremiumDailyReport(env, dailyReportEnd(now), lavaSales);
  if (!premiumResponse.ok) throw new Error('premium daily report queue unavailable');
  await env.INSTALLS.delete('tg:daily_pending');
}

function dailyReportPeriod(end) {
  const start = new Date(end.getTime() - 86400000);
  const months = ['янв', 'фев', 'мар', 'апр', 'май', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];
  const date = d => `${d.getUTCDate()} ${months[d.getUTCMonth()]}`;
  return `${date(start)} 22:00 — ${date(end)} 22:00 МСК`;
}

export function buildDailyReportMessage({ data, end = dailyReportEnd() }) {
  const n = value => value == null ? '—' : formatNumberWithSpaces(value);
  const stores = ['App Store', 'Google Play', 'RuStore'];
  const clicks = stores.reduce((sum, k) => sum + (data?.clicksByStore?.[k] || 0), 0);
  const completeExtra = end.getTime() - 86400000 >= EXTRA_METRICS_STARTED_AT;
  const viewSources = { ...data?.viewsBySource };
  // Older slots counted Threads both separately and inside social_other.
  const legacyThreads = Math.min(data?.threadsViews || 0, viewSources.social_other || 0);
  if (legacyThreads) {
    viewSources.threads = (viewSources.threads || 0) + legacyThreads;
    viewSources.social_other -= legacyThreads;
  }
  // Launches recorded before this breakdown have no channel counter at all.
  // New events always increment a channel, including "unknown".
  const launchSources = { ...data?.installsByMarketingSource };
  const detailedLaunches = Object.values(launchSources).reduce((sum, count) => sum + count, 0);
  launchSources.beforeBreakdown = (data?.installs || 0) - detailedLaunches;
  function sourceLines(title, counts, total, labels = SOURCE_LABELS) {
    if (!(total > 0)) return [];
    const rows = Object.entries(counts || {})
      .filter(([key, value]) => key !== 'unknown' && Object.hasOwn(labels, key) && Number.isSafeInteger(value) && value > 0)
      .sort((a, b) => b[1] - a[1]);
    const unknown = total - rows.reduce((sum, [, count]) => sum + count, 0);
    const lines = rows.map(([key, value]) => `${labels[key]}: <b>${n(value)}</b>`);
    if (unknown > 0) lines.push(`Без записанного источника: <b>${n(unknown)}</b>`);
    return [`<b>${title}</b>`, ...lines, ''];
  }
  return [
    '📊 <b>Итоги за сутки</b>',
    `<i>${dailyReportPeriod(end)}</i>`,
    '',
    '🌐 <b>Сайт</b>',
    `Просмотры: <b>${n(data?.views)}</b>`,
    `Переходы в магазины: <b>${n(clicks)}</b>`,
    '',
    '📱 <b>Приложение</b>',
    `Первые запуски: <b>${n(data?.installs)}</b>`,
    `Новые аккаунты: <b>${n(data?.registrations)}</b>`,
    `Покупки Premium: <b>${n(completeExtra ? data?.purchases : null)}</b>`,
    '',
    ...sourceLines('Источники просмотров сайта', viewSources, data?.views,
      { ...SOURCE_LABELS, dzen: 'Дзен', social_other: 'Прочие (без детализации)' }),
    ...sourceLines('Источники первых запусков', launchSources, data?.installs,
      { ...SOURCE_LABELS, beforeBreakdown: 'До начала разбивки' }),
    ...sourceLines('Источники новых аккаунтов', data?.registrationsByMarketingSource, data?.registrations),
    `🚩 Жалобы: <b>${n(completeExtra ? data?.reports : null)}</b>`,
    `🤖 ИИ-запросы: <b>${n(data?.aiRequests)}</b>`,
    '<i>— нет данных</i>',
  ].join('\n');
}

/// Возвращает имя магазина или null, если установка НЕ из магазина
/// (adb, sideload, эмулятор, Firebase Test Lab).
function normalizeStore(source, platform = '') {
  const p = String(platform || '').toLowerCase();
  const s = String(source || '').trim();
  const low = s.toLowerCase();

  // На iOS в нативном приложении PackageInfo не всегда возвращает installerStore (приходит null или Sideload/неизвестно).
  // Все реальные iOS устройства (iPhone/iPad) устанавливают приложение из App Store (или TestFlight).
  if (p === 'ios' || p === 'apple' || p === 'iphone' || p === 'ipad') {
    if (low.includes('testflight')) return 'TestFlight';
    return 'App Store';
  }

  if (!source) return null;
  if (STORE_BY_PACKAGE[low]) return STORE_BY_PACKAGE[low];
  if (KNOWN_STORE_NAMES.has(low)) return s;
  if (low.includes('rustore') || low.includes('vk.store')) return 'RuStore';
  if (low.includes('google play') || low.includes('gplay') || low.includes('vending')) return 'Google Play';
  if (low.includes('app store') || low.includes('appstore') || low.includes('apple')) return 'App Store';

  return null;
}

// Эмуляторы и тестовые стенды по имени устройства.
function looksLikeEmulator(device) {
  return /sdk_gphone|emulator|generic|android sdk|simulator/i.test(
    String(device || ''),
  );
}

// Иконка по платформе входа: 🍎 iOS, 🤖 Android, 🌐 веб-версия.
function deviceEmoji(b) {
  const p = String(b.platform || '').toLowerCase();
  if (p === 'ios') return '🍎';
  if (p === 'android') return '🤖';
  if (p === 'web') return '🌐';
  if (b.source === 'Web') return '🌐'; // запасной вариант, если platform не пришла
  return '📱';
}

export function buildMessage(b, num) {
  const flag = FLAGS[b.country] || '🌍';
  const who = num != null
    ? `<b>Пользователь #${num}</b>`
    : b.install_id
      ? `<code>${esc(String(b.install_id).slice(0, 8))}</code>`
      : '';
  // Иконка = платформа входа (iOS/Android/веб). «Обновившиеся» до сюда не доходят.
  const header = `${deviceEmoji(b)} ${flag} ${who}`.trim();

  // Источник показываем только осмысленный (магазин). Технические установщики
  // (adb/TestFlight и пр.) и 'Web' скрываем — платформу уже показывает иконка.
  const parts = [];
  const src = displaySource(b.source);
  if (src) parts.push(src);
  if (b.device) parts.push(b.device);
  if (b.os) parts.push(b.os);
  const deviceLine = parts.map(esc).join(' • ');
  const region = regionFromLocale(b.locale);

  const lines = [
    header,
    '',
    deviceLine ? `- ${deviceLine}` : null,
    b.version ? `- v${esc(b.version)}` : null,
    region ? `- ${esc(region)}` : null,
    '',
    `🕓 ${mskTime(new Date())} MSK`,
  ].filter((l) => l !== null);

  return lines.join('\n');
}

export function displayUserEmail(raw) {
  const email = String(raw || '').trim().slice(0, 320);
  if (!email) return '—';
  const privateAddress = /@(privaterelay\.appleid\.com|private\.icloud\.com)$/i.test(email);
  return esc(email) + (privateAddress ? ' (защищённый адрес Apple)' : '');
}

function deviceLocaleLabel(locale) {
  try {
    const region = new Intl.Locale(locale.replace(/_/g, '-')).region;
    if (/^[A-Z]{2}$/.test(region || '')) {
      return String.fromCodePoint(127397 + region.charCodeAt(0), 127397 + region.charCodeAt(1));
    }
  } catch (_) {}
  return esc(locale);
}

export function buildUserRegistrationMessage(user, totalCount) {
  const countryCode = String(user.country || user.app || 'ru').toLowerCase();
  const flag = FLAGS[countryCode] || (countryCode === 'rs' ? '🇷🇸' : '🇷🇺');

  let providerStr = '—';
  const p = String(user.provider || '').toLowerCase();
  if (p === 'yandex') providerStr = '🟡 Яндекс';
  else if (p === 'google') providerStr = '🌐 Google';
  else if (p === 'apple') providerStr = '🍏 Apple ID';
  else if (p === 'vk') providerStr = '🔵 ВКонтакте';
  else if (p === 'email') providerStr = '✉️ Email';
  else if (p) providerStr = esc(user.provider);

  const name = user.name ? esc(user.name) : '—';
  const email = displayUserEmail(user.email);
  const platform = user.platform ? String(user.platform).toLowerCase() : null;
  const version = user.appVersion ? esc(user.appVersion) : null;

  const platformEmoji = platform === 'ios' ? '🍎 iOS' : platform === 'android' ? '🤖 Android' : platform === 'web' ? '🌐 Web' : null;
  const platformMeta = [platformEmoji, version ? `v${version}` : null].filter(Boolean).join(' • ');

  const meta = metadataFields(user);
  const region = [user.ipCountry, user.ipRegion, user.ipCity].filter(Boolean).map(esc).join(' · ');
  const identity = [
    `${flag} <b>${name}</b>`,
    totalCount ? `Всего с аккаунтом: #${formatNumberWithSpaces(totalCount)}` : null,
  ];
  const acquisition = [
    `• <b>Email:</b> ${email}`,
    `• <b>Вход:</b> ${providerStr}`,
    `• <b>Платформа:</b> ${platformMeta || '—'}`,
    ...installSourceLines(meta, esc),
    meta.marketingMedium ? `• <b>Канал:</b> ${esc(meta.marketingMedium)}` : null,
  ];
  const device = [
    deviceLine(meta, esc),
    meta.locale ? `• <b>Язык устройства:</b> ${deviceLocaleLabel(meta.locale)}` : null,
    user.id ? `• <b>ID:</b> <code>${esc(String(user.id).slice(0, 120))}</code>` : null,
    region ? `• <b>Регион:</b> ${region}` : null,
  ];
  return [identity, acquisition, device].map(lines => lines.filter(Boolean).join('\n')).filter(Boolean).join('\n\n');
}

export function buildPremiumPurchaseMessage(p) {
  const name = p.name ? esc(p.name) : 'Пользователь';
  const email = displayUserEmail(p.email);

  let storeStr = 'In-App Purchase';
  const s = String(p.store || '').toLowerCase();
  if (s.includes('rustore')) storeStr = '🛒 RuStore';
  else if (s.includes('gplay') || s.includes('google')) storeStr = '▶️ Google Play';
  else if (s.includes('appstore') || s.includes('apple')) storeStr = '🍏 App Store';
  else if (s.includes('admin')) storeStr = '🎁 Выдача админом';
  else if (s.includes('web') || s.includes('yookassa')) storeStr = '💳 ЮKassa / Web';
  else if (p.store) storeStr = esc(p.store);

  let tierStr = (p.tierName ? esc(p.tierName) : null) || esc(WEB_TARIFFS[p.tier]?.title || p.tier || 'Премиум');
  if (p.price) {
    tierStr += ` • <b>${esc(p.price)}</b>`;
  }

  const renewal = p.renewal && !p.trialConversion && p.paymentNumber !== 1;
  // The first payment starts the subscription. The second payment is its first renewal.
  const renewalNumber = renewal && Number.isSafeInteger(p.paymentNumber) && p.paymentNumber >= 2
    ? p.paymentNumber - 1 : 0;
  // Keep the Telegram message within its size limit even for unusually large order numbers.
  const checks = Math.min(renewalNumber, 1000);
  const banner = renewalNumber
    ? '✅'.repeat(checks) + '⭐'.repeat(Math.max(0, 3 - checks)) + (renewalNumber > checks ? '…' : '')
    : renewal ? '🔄' : premiumBanner(p.tier);
  const lines = [
    banner,
    p.trialConversion ? '<b>💳 Первая оплата после пробного периода</b>'
      : renewalNumber ? `<b>${renewalNumber}-е продление Premium</b>`
      : renewal ? '<b>Продление Premium</b>' : '<b>Покупка Premium</b>',
    '',
    Number.isFinite(p.purchaseDate) ? `• <b>Дата оплаты:</b> ${premiumDate(p.purchaseDate)}` : null,
    `• <b>Тариф:</b> ${tierStr}`,
    `• <b>Пользователь:</b> ${name}`,
    p.accountCode ? `• <b>Код аккаунта:</b> <code>${esc(p.accountCode)}</code>` : null,
    `• <b>Email:</b> ${email}`,
    `• <b>Оплата:</b> ${storeStr}`,
    `• <b>Автопродление:</b> ${p.autoRenewEnabled === true ? 'да' : p.autoRenewEnabled === false ? 'нет' : 'неизвестно'}`, '',
    p.renewal ? null : premiumPurchaseEntryLine(p.purchaseEntry),
    ...premiumContextLines(p, esc),
    p.id ? `• <b>ID аккаунта:</b> <code>${esc(String(p.id).slice(0, 120))}</code>` : null,
    p.expiresAt ? `• <b>Действует до:</b> ${premiumDate(p.expiresAt)}` : '• <b>Действует:</b> Навсегда',
    '',
    p.orderId ? `• <b>Транзакция:</b> <code>${esc(p.orderId)}</code>` : null,
    '',
    `🕓 Уведомление: ${premiumDate(new Date())}`,
  ].filter((l) => l !== null);

  return lines.join('\n');
}

async function trackStoreRevenue(env, user, verified) {
  if (verified.accountingTransactions) {
    let tracked = false;
    for (const transaction of verified.accountingTransactions) {
      if (await trackStoreRevenue(env, user, transaction)) tracked = true;
    }
    return tracked;
  }
  const reference = verified.reference;
  if (!verified.orderId || !['appstore', 'googleplay'].includes(reference?.store) || reference.isTest) return;
  const id = await premiumTransactionId(reference.store, verified.orderId);
  const checkedAt = new Date().toISOString();
  const purchasedAt = Number.isFinite(verified.purchaseDate) ? new Date(verified.purchaseDate).toISOString() : null;
  if (reference.store === 'appstore' && !purchasedAt) return false;
  const revenue = { id, method: reference.store, app: user.app || 'ru', purchasedAt, checkedAt,
    confirmedAt: checkedAt, paid: reference.paid === true, isTest: false, refunded: reference.refunded === true,
    ...(validPremiumMoney(verified.money) ? { money: verified.money } : {}),
  };
  // A changed status/price is a new observation of the same transaction, not
  // a second sale. Unchanged status refreshes deduplicate permanently in STATS.
  const state = [revenue.paid, revenue.refunded, revenue.money?.currency || '', revenue.money?.milliunits || ''].join(':');
  await trackStats(env, null, { kind: 'premium-revenue', id: 'premium-ledger:' + id + ':' + state, ts: Date.now(), revenue,
    ...(reference.store === 'googleplay' ? { googleRevenueOrder: { id: verified.orderId, country: reference.country } } : {}),
  });
  return true;
}

const PURCHASE_NOTICE_TTL_SECONDS = 30 * 86400;

async function refreshUserStoreEntitlement(env, user) {
  return refreshStoreEntitlement(env, user, { onVerified: async verified => {
    const trialConversion = await observeSubscription(env, user, verified, sendTelegram);
    const paidRenewal = verified.reference.store === 'appstore' && verified.renewal && verified.reference.paid === true;
    if (trialConversion || paidRenewal) await logStorePurchase(env, user, verified, { trialConversion });
    else await trackStoreRevenue(env, user, verified);
  } });
}

async function logStorePurchase(env, user, verified, details = {}) {
  const revenueTracked = details.revenueTracked || await trackStoreRevenue(env, user, verified);
  const { store, productId, isTest, paid, refunded } = verified.reference;
  if (!verified.active || isTest || paid === false || refunded || (isTrialProduct(productId) && paid !== true)) return;
  // Restores also reach this path. Grace can preserve access after the paid period ends.
  if (store === 'appstore') {
    const now = Date.now();
    const age = now - verified.purchaseDate;
    if (paid !== true || !Number.isFinite(verified.purchaseDate) || age < 0 || verified.billingPeriodEndsAt <= now) return;
    // Ordinary notification markers expire. An older receipt can still grant access
    // and update revenue, but a restore cannot prove it was never announced.
    if (!details.trialConversion && age >= PURCHASE_NOTICE_TTL_SECONDS * 1000) return;
  }
  const plan = storeProducts[store]?.[productId];
  const tier = plan || details.tier;
  const purchaseId = verified.orderId || `${user.id}_${details.tier || productId}_${(verified.expiresAt || '').slice(0, 10)}`;
  const key = 'notified_purch:' + purchaseId;
  if (await env.INSTALLS.get(key)) return;
  const platform = store === 'appstore' ? 'ios' : 'android';
  if (env.BOT_TOKEN && env.CHAT_ID) {
    let price = details.price;
    if (store === 'appstore') {
      const money = verified.money;
      price = validPremiumMoney(money)
        ? new Intl.NumberFormat('ru-RU', { style: 'currency', currency: money.currency }).format(money.milliunits / 1000)
        : null;
    }
    const paymentNumber = verified.renewal && !details.trialConversion
      ? verified.paymentNumber ?? await verified.getPaymentNumber?.()
      : null;
    const msg = buildPremiumPurchaseMessage({ ...user, ...details, tier, store, platform, price, purchaseDate: verified.purchaseDate,
      purchaseEntry: details.purchaseEntry,
      expiresAt: verified.expiresAt, orderId: verified.orderId, renewal: verified.renewal, paymentNumber,
      autoRenewEnabled: verified.autoRenewEnabled, accountCode: await accountLookupCode(user.id) });
    const notification = await sendTelegram(env, msg, key, { topic: 'purchases' });
    if (!notification.ok) throw new Error('purchase notification queue unavailable');
  }
  // Delayed Apple notifications and recovered renewals belong to the report
  // slot of the charge; the footer of the Telegram message shows delivery time.
  const ts = store === 'appstore' && Number.isFinite(verified.purchaseDate) ? verified.purchaseDate : Date.now();
  const event = await premiumPurchaseEvent(env, user, store, platform, ts, verified.reference);
  event.premiumPaid = verified.reference.paid === true;
  event.premiumLedgerTracked = revenueTracked === true;
  if (plan) event.premiumPlan = plan;
  if (verified.money) event.premiumMoney = verified.money;
  const googleOrder = store === 'googleplay' && verified.orderId && !event.premiumReportExcluded
    ? { id: verified.orderId, country: verified.reference.country } : null;
  await trackStats(env, null, { id: key, kind: 'analytics', ts, event, ...(googleOrder ? { googleOrder } : {}) });
  await env.INSTALLS.put(key, '1', details.trialConversion ? {} : { expirationTtl: PURCHASE_NOTICE_TTL_SECONDS });
}

export function buildPremiumGrantMessage(user, grant) {
  const formatExpiry = value => value ? new Date(value).toLocaleString('ru-RU', {
    timeZone: 'Europe/Moscow', day: '2-digit', month: '2-digit', year: 'numeric',
    hour: '2-digit', minute: '2-digit',
  }) + ' МСК' : 'Навсегда';
  const mode = grant.mode === 'lifetime' ? 'Навсегда'
    : grant.mode === 'until' ? 'До выбранной даты'
    : grant.mode === 'set' ? `От сегодня: ${grant.days} дн.` : `Продление: +${grant.days} дн.`;
  return [
    '🎁 <b>Ручная выдача Premium</b>',
    '',
    `• <b>Пользователь:</b> ${esc(user.name || 'Пользователь')}`,
    `• <b>Email:</b> ${displayUserEmail(user.email)}`,
    `• <b>ID:</b> <code>${esc(String(user.id).slice(0, 120))}</code>`,
    `• <b>Режим:</b> ${mode}`,
    `• <b>Выдан вручную:</b> ${formatExpiry(grant.until)}`,
    `• <b>Итоговый доступ:</b> ${formatExpiry(user.premiumExpiresAt)}`,
    grant.comment ? `• <b>Комментарий:</b> ${esc(grant.comment)}` : null,
    `• <b>Уведомление в приложении:</b> ${grant.notify ? 'Да' : 'Нет'}`,
    '',
    `🕓 ${mskTime(new Date())} MSK`,
  ].filter(line => line !== null).join('\n');
}

// ───────────────────── Жалобы на вопросы из приложения ─────────────────────
// Пользователь пишет текст прямо в приложении (кнопка-флажок в карточке
// вопроса), клиент шлёт сюда {kind:'report', ...}. Раньше это был mailto —
// но почтовый клиент есть не у всех, и до отправки доходили единицы.

export function buildReportMessage(b, user = null) {
  const question = reportQuestionDetails(b);
  const flag = FLAGS[b.country] || '🌍';
  const meta = [];
  if (b.ticket) meta.push(`билет ${esc(b.ticket)}`);
  if (b.topic) meta.push(esc(b.topic));
  if (b.mode && b.mode !== 'city') meta.push(esc(b.mode));

  const lines = [
    '🚩🚩🚩🚩🚩🚩🚩🚩',
    `🚩 ${flag} <b>Жалоба на вопрос</b>`,
    reportSourceLabel(b),
    '',
    esc(String(b.message || '').slice(0, 1500)),
    '',
    user ? `• <b>Пользователь:</b> ${esc(String(user.name || 'Имя не указано').slice(0, 120))}`
      : '• <b>Отправитель:</b> Гость (без подтверждённого входа)',
    user ? `• <b>Email:</b> ${displayUserEmail(user.email)}` : null,
    user ? `• <b>ID аккаунта:</b> <code>${esc(String(user.id).slice(0, 200))}</code>` : null,
    '',
    meta.length ? `- ${meta.join(' • ')}` : null,
    b.question_id ? `- <code>${esc(b.question_id)}</code>` : null,
    // Текст вопроса — чтобы найти его глазами, не лазая в JSON по id.
    b.question_text ? `- «${esc(String(b.question_text).slice(0, 600))}»` : null,
    question ? `• <b>Верный ответ:</b> ${esc(question.correctAnswer.slice(0, 900))}`
      : '• <b>Верный ответ:</b> не найден в серверной базе',
    b.version ? `- v${esc(b.version)} • ${esc(b.platform || '')}` : null,
    ...attributionLines(b, esc),
    b.install_id ? `• <b>Установка ID:</b> <code>${esc(String(b.install_id).slice(0, 64))}</code>` : null,
    '',
    `🕓 ${mskTime(new Date())} MSK`,
  ].filter((l) => l !== null);

  return lines.join('\n');
}

/// Простой антиспам: не больше N жалоб с одного устройства в сутки.
/// Без этого один недовольный человек (или бот, узнавший адрес воркера)
/// зальёт чат сотнями сообщений.
// Крон автопостинга (см. wrangler.toml). Раз в пять минут, а не раз в час:
// он же доводит до конца публикации, которые Cloudflare оборвал на полпути.
const HOURLY_CRON = '*/5 * * * *';
const CRON_TASKS = new Set(['task_lifecycle', 'cloudflare_billing', 'economy_fx', 'game_week', 'rating_season', 'provider_keys', 'reconcile', 'subscription_topic', 'autopost', 'threads', 'notifications', 'daily_report', 'reviews', 'error_digest', 'vps_monitor', 'public_api', 'lava_catalog', 'lava_recheck', 'platega_monitor', 'expense_notifications']);
// Marks which scheduled task failed; the error itself is passed on unchanged.
const cronTask = (task, work) => Promise.resolve().then(() => (typeof work === 'function' ? work() : work)).catch(error => {
  if (error && typeof error === 'object') { try { error.cronTask = task; } catch (_) {} }
  throw error;
});
const WEEKLY_CRON = '5 21 * * SUN';
// Крону неоткуда взять свой адрес, а Instagram скачивает ролик именно по нему.
// Актуальное значение сохраняется в KV при каждом открытии админки.
const DEFAULT_WORKER_ORIGIN = 'https://pdd-install-notifier.sergei-pdd.workers.dev';

const REPORTS_PER_DAY = 10;

async function reportAllowed(env, installId) {
  if (!env.INSTALLS || !installId) return true;
  const day = new Date().toISOString().slice(0, 10);
  const key = `rep:${installId}:${day}`;
  const used = parseInt((await env.INSTALLS.get(key)) || '0', 10);
  if (used >= REPORTS_PER_DAY) return false;
  // Ключ живёт двое суток — счётчик сам исчезает, чистить не нужно.
  await env.INSTALLS.put(key, String(used + 1), { expirationTtl: 172800 });
  return true;
}

export function buildMonthlyMessage(monthKey, s) {
  const lines = [
    `📊 <b>Итоги месяца: ${monthKey}</b>`,
    `🆕 Новых установок: ${s.fresh}`,
  ];
  if (s.sources && s.sources.length) {
    lines.push('', '<b>Откуда пришли:</b>');
    for (const src of s.sources) {
      lines.push(`🏬 ${esc(src.name)}: ${src.count}`);
    }
  }
  lines.push('', `∑ Всего пользователей за всё время: ${s.grandTotal}`);
  return lines.join('\n');
}

async function readCounter(env, key) {
  if (env.TRAFFIC) return trafficRequest(env, key, 'read');
  return parseInt((await env.INSTALLS.get(key)) || '0', 10);
}

async function kvIncr(env, key) {
  if (env.TRAFFIC) return trafficRequest(env, key, 'increment');
  const cur = parseInt((await env.INSTALLS.get(key)) || '0', 10);
  const next = cur + 1;
  await env.INSTALLS.put(key, String(next));
  return next;
}

function detectAppCode(data = {}) {
  const country = String(data.country || '').toLowerCase();
  const packageName = String(data.package || '').toLowerCase();
  const appName = String(data.app || '').toLowerCase();
  const path = String(data.path || '').toLowerCase();
  const target = String(data.target || '').toLowerCase();
  if (country === 'rs' || packageName === 'rs.pdd.pdd_app' || appName === 'rs' ||
      appName.includes('srb') || appName.includes('serb') || path.includes('rs.') || target.startsWith('rs-')) {
    return 'rs';
  }
  if (country === 'by' || packageName === 'by.pdd.pdd_app' || appName === 'by' ||
      appName.includes('беларус') || appName.includes('belarus') || target.startsWith('by-')) {
    return 'by';
  }
  return 'ru';
}

// Build 41 fixed first-launch classification. An old "update" is ambiguous:
// keep it out of new installations instead of guessing that it is new.
const RELIABLE_INSTALL_KIND_BUILD = 41;
function installKind(body) {
  if (body?.kind !== 'update') return 'new';
  const build = parseInt(String(body?.version || '').split('+')[1], 10);
  return build >= RELIABLE_INSTALL_KIND_BUILD ? 'returning' : 'unclassified';
}

async function assignNumber(env, installId, app = 'ru', analytics = null) {
  if (!env.INSTALLS) return { value: null, isNew: true };
  const counterKey = app === 'ru' ? 'counter' : `counter:${app}`;
  const prefix = app === 'ru' ? 'id:' : `id:${app}:`;
  if (env.TRAFFIC) return trafficRequest(env, counterKey, 'install', { installId, legacyKey: prefix + installId, analytics });
  if (installId) {
    const existing = await env.INSTALLS.get(prefix + installId);
    if (existing !== null) return { value: existing === 'returning' ? null : parseInt(existing, 10), isNew: false };
  }
  const next = analytics?.kind === 'returning' || analytics?.kind === 'unclassified'
    ? null : await kvIncr(env, counterKey);
  if (installId) await env.INSTALLS.put(prefix + installId, next === null ? 'returning' : String(next));
  return { value: next, isNew: true };
}

// ───────────────────────── Отзывы из сторов ─────────────────────────
// RuStore отдаёт отзывы прямо в публичной странице приложения — в разметке
// JSON-LD (schema.org Review). Ключей/токенов не требуется.
const RUSTORE_APP_URL = 'https://www.rustore.ru/catalog/app/ru.pdd.pdd_app';

/// Достаёт из HTML все JSON-LD блоки и собирает из них отзывы.
function extractJsonLdReviews(html) {
  const out = [];
  const re = /<script[^>]+type="application\/ld\+json"[^>]*>([\s\S]*?)<\/script>/gi;
  let m;
  while ((m = re.exec(html)) !== null) {
    let data;
    try {
      data = JSON.parse(m[1]);
    } catch {
      continue;
    }
    // Рекурсивно ищем массивы review в любой глубине документа.
    const walk = (node) => {
      if (!node || typeof node !== 'object') return;
      if (Array.isArray(node)) return node.forEach(walk);
      if (Array.isArray(node.review)) {
        for (const r of node.review) {
          if (r && r.reviewBody) {
            out.push({
              author: r.author?.name || 'Аноним',
              text: String(r.reviewBody),
              date: r.datePublished || '',
              rating: Number(r.reviewRating?.ratingValue) || null,
            });
          }
        }
      }
      for (const v of Object.values(node)) walk(v);
    };
    walk(data);
  }
  return out;
}

function reviewKey(store, r) {
  // Автор + дата — стабильный идентификатор: правка отзыва меняет дату,
  // и такой отзыв придёт снова (это желаемое поведение).
  return `rev:${store}:${r.author}:${r.date}`.slice(0, 400);
}

function buildReviewMessage(store, storeIcon, r) {
  const stars = r.rating
    ? '⭐️'.repeat(r.rating) + '☆'.repeat(Math.max(0, 5 - r.rating))
    : '';
  const when = r.date
    ? new Intl.DateTimeFormat('ru-RU', {
        timeZone: 'Europe/Moscow',
        dateStyle: 'short',
      }).format(new Date(r.date))
    : '';
  return [
    `${storeIcon} <b>Новый отзыв — ${esc(store)}</b>`,
    stars ? `${stars}` : null,
    '',
    `<b>${esc(r.author)}</b>${when ? ` · ${when}` : ''}`,
    esc(r.text),
  ]
    .filter((l) => l !== null)
    .join('\n');
}

/// Проверяет новые отзывы и шлёт их в чат. Дедуп — по ключу в KV.
async function pollReviews(env) {
  if (env.STORE_REVIEWS_ENABLED) return pollStoreReviews(env);
  if (!env.INSTALLS) return;
  let html;
  try {
    const r = await fetch(RUSTORE_APP_URL, {
      headers: {
        'user-agent':
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36',
        'accept-language': 'ru-RU,ru;q=0.9',
      },
    });
    if (!r.ok) return;
    html = await r.text();
  } catch {
    return;
  }

  const reviews = extractJsonLdReviews(html);
  for (const rev of reviews.slice(0, 20)) {
    const key = reviewKey('rustore', rev);
    if ((await env.INSTALLS.get(key)) !== null) continue; // уже отправляли
    await env.INSTALLS.put(key, '1');
    await sendTelegram(env, buildReviewMessage('RuStore', '🛒', rev));
  }
}

export async function sendTelegram(env, text, dedupKey = null, options = {}) {
  if (env.__DURABLE_EFFECTS) {
    env.__DURABLE_EFFECTS.push({ kind: 'telegram', text, dedupKey, options });
    return Response.json({ ok: true, deferred: true });
  }
  if (env.__AFTER_ACCOUNT_COMMIT) {
    env.__AFTER_ACCOUNT_COMMIT.push(() => sendTelegram({ ...env, __AFTER_ACCOUNT_COMMIT: null }, text, dedupKey, options));
    return Response.json({ ok: true, deferred: true });
  }
  let dedup = dedupKey;
  let opts = options;
  if (dedupKey && typeof dedupKey === 'object' && !Array.isArray(dedupKey)) {
    opts = dedupKey;
    dedup = opts.dedupKey || null;
  }
  const topic = opts.topic || null;
  const explicitThreadId = opts.threadId ?? opts.message_thread_id ?? null;

  const chatId = telegramChatId(env);
  if (env.TELEGRAM) {
    const stub = env.TELEGRAM.get(env.TELEGRAM.idFromName(String(chatId)));
    return stub.fetch('https://telegram/enqueue', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        text,
        dedupKey: dedup,
        topic,
        ...(opts.errorGroupKey ? { errorGroupKey: opts.errorGroupKey } : {}),
        threadId: explicitThreadId,
        ...(opts.photoUrl ? { messages: [
          { text },
          { text: '🖼 Иллюстрация к жалобе на вопрос', photoUrl: opts.photoUrl },
        ] } : {}),
      }),
    });
  }
  const url = `https://api.telegram.org/bot${env.BOT_TOKEN}/sendMessage`;
  const resolvedThread = explicitThreadId ? Number(explicitThreadId) : await getTopicThreadId(env, topic);
  if (!resolvedThread && requiresOpsThread(dedup)) return new Response('topic unavailable', { status: 503 });
  if (requiresTelegramTopic(topic) && !resolvedThread) {
    return new Response(topic === 'subscriptions' ? 'subscription topic unavailable' : 'expense topic unavailable', { status: 503 });
  }
  const payload = {
    chat_id: chatId,
    text,
    parse_mode: 'HTML',
    disable_web_page_preview: true,
  };
  if (resolvedThread) payload.message_thread_id = resolvedThread;
  const response = await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(payload),
    signal: AbortSignal.timeout(10000),
  });
  if (response.ok && opts.photoUrl) {
    // The report text is already delivered; a failed image must not make the
    // client retry and duplicate the complaint. Normal delivery uses the queue.
    try {
      await fetch(`https://api.telegram.org/bot${env.BOT_TOKEN}/sendPhoto`, {
        method: 'POST', headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ chat_id: chatId, photo: opts.photoUrl,
          caption: '🖼 Иллюстрация к жалобе на вопрос',
          ...(resolvedThread ? { message_thread_id: resolvedThread } : {}) }),
        signal: AbortSignal.timeout(10000),
      });
    } catch (_) { /* Preserve the successful text delivery. */ }
  }
  return response;
}


async function getBlogArticles(env) {
  if (env.INSTALLS) {
    try {
      const stored = await env.INSTALLS.get('blog_articles');
      if (stored) return JSON.parse(stored);
    } catch (_) {}
  }
  // Админские операции меняют элементы массива. Возвращаем копии, чтобы
  // состояние по умолчанию не мутировало между запросами одного isolate.
  return DEFAULT_BLOG_ARTICLES.map(article => ({ ...article }));
}

const DEFAULT_REELS = [
  {
    "id": "reel_pdd1_01_02_bilet01_mozhno-li-vam-ostanovitsya",
    "title": "Билет 1, Вопрос 3",
    "description": "",
    "videoUrl": "assets/videos/02_bilet01_mozhno-li-vam-ostanovitsya.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 3,
    "likesCount": 15,
    "savesCount": 4,
    "sharesCount": 2,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_01_02_zapreshchayushchie_1",
    "title": "Запрещающие знаки",
    "description": "",
    "videoUrl": "assets/videos/02_zapreshchayushchie_1.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Запрещающие знаки",
    "likesCount": 20,
    "savesCount": 6,
    "sharesCount": 3,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_02_03_bilet02_mozhno-li-vam-vypolnit",
    "title": "Билет 2, Вопрос 9",
    "description": "",
    "videoUrl": "assets/videos/03_bilet02_mozhno-li-vam-vypolnit.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 9,
    "likesCount": 22,
    "savesCount": 7,
    "sharesCount": 7,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_02_03_osobyh-predpisaniy_1",
    "title": "Знаки особых предписаний",
    "description": "",
    "videoUrl": "assets/videos/03_osobyh-predpisaniy_1.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки особых предписаний",
    "likesCount": 29,
    "savesCount": 10,
    "sharesCount": 9,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_03_04_bilet03_kto-iz-voditeley-narushil",
    "title": "Билет 3, Вопрос 12",
    "description": "",
    "videoUrl": "assets/videos/04_bilet03_kto-iz-voditeley-narushil.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 3,
    "targetQuestion": 12,
    "likesCount": 29,
    "savesCount": 10,
    "sharesCount": 12,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_03_04_servisa_1",
    "title": "Знаки сервиса",
    "description": "",
    "videoUrl": "assets/videos/04_servisa_1.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки сервиса",
    "likesCount": 38,
    "savesCount": 14,
    "sharesCount": 15,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_04_05_bilet02_skolko-polos-dlya-dvizheniya",
    "title": "Билет 2, Вопрос 1",
    "description": "",
    "videoUrl": "assets/videos/05_bilet02_skolko-polos-dlya-dvizheniya.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 1,
    "likesCount": 36,
    "savesCount": 13,
    "sharesCount": 17,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_04_05_predpisyvayushchie_1",
    "title": "Предписывающие знаки",
    "description": "",
    "videoUrl": "assets/videos/05_predpisyvayushchie_1.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предписывающие знаки",
    "likesCount": 47,
    "savesCount": 18,
    "sharesCount": 21,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_05_06_bilet01_razreshen-li-vam-povorot",
    "title": "Билет 1, Вопрос 2",
    "description": "",
    "videoUrl": "assets/videos/06_bilet01_razreshen-li-vam-povorot.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 2,
    "likesCount": 43,
    "savesCount": 16,
    "sharesCount": 22,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_05_06_informacionnye_1",
    "title": "Информационные знаки",
    "description": "",
    "videoUrl": "assets/videos/06_informacionnye_1.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Информационные знаки",
    "likesCount": 56,
    "savesCount": 22,
    "sharesCount": 27,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_06_07_bilet01_vy-namereny-proehat-perekrestok",
    "title": "Билет 1, Вопрос 14",
    "description": "",
    "videoUrl": "assets/videos/07_bilet01_vy-namereny-proehat-perekrestok.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 14,
    "likesCount": 50,
    "savesCount": 19,
    "sharesCount": 2,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_06_07_prioriteta_1",
    "title": "Знаки приоритета",
    "description": "",
    "videoUrl": "assets/videos/07_prioriteta_1.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки приоритета",
    "likesCount": 65,
    "savesCount": 26,
    "sharesCount": 3,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_07_08_bilet01_s-kakoy-skorostyu-vy",
    "title": "Билет 1, Вопрос 10",
    "description": "",
    "videoUrl": "assets/videos/08_bilet01_s-kakoy-skorostyu-vy.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 10,
    "likesCount": 57,
    "savesCount": 22,
    "sharesCount": 7,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_07_08_preduprezhdayushchie_2",
    "title": "Предупреждающие знаки",
    "description": "",
    "videoUrl": "assets/videos/08_preduprezhdayushchie_2.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предупреждающие знаки",
    "likesCount": 74,
    "savesCount": 30,
    "sharesCount": 9,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_08_09_bilet01_kak-vam-sleduet-postupit",
    "title": "Билет 1, Вопрос 8",
    "description": "",
    "videoUrl": "assets/videos/09_bilet01_kak-vam-sleduet-postupit.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 8,
    "likesCount": 64,
    "savesCount": 25,
    "sharesCount": 12,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_08_09_zapreshchayushchie_2",
    "title": "Запрещающие знаки",
    "description": "",
    "videoUrl": "assets/videos/09_zapreshchayushchie_2.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Запрещающие знаки",
    "likesCount": 83,
    "savesCount": 34,
    "sharesCount": 15,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_09_10_bilet01_v-kakom-sluchae-voditelyu",
    "title": "Билет 1, Вопрос 1",
    "description": "",
    "videoUrl": "assets/videos/10_bilet01_v-kakom-sluchae-voditelyu.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 1,
    "likesCount": 71,
    "savesCount": 28,
    "sharesCount": 17,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_09_10_osobyh-predpisaniy_2",
    "title": "Знаки особых предписаний",
    "description": "",
    "videoUrl": "assets/videos/10_osobyh-predpisaniy_2.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки особых предписаний",
    "likesCount": 92,
    "savesCount": 38,
    "sharesCount": 21,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_10_11_bilet01_po-kakoy-traektorii-vam",
    "title": "Билет 1, Вопрос 9",
    "description": "",
    "videoUrl": "assets/videos/11_bilet01_po-kakoy-traektorii-vam.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 9,
    "likesCount": 78,
    "savesCount": 31,
    "sharesCount": 22,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_10_11_servisa_2",
    "title": "Знаки сервиса",
    "description": "",
    "videoUrl": "assets/videos/11_servisa_2.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки сервиса",
    "likesCount": 101,
    "savesCount": 7,
    "sharesCount": 27,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_11_12_bilet01_s-kakoy-maksimalnoy-skorostyu",
    "title": "Билет 1, Вопрос 16",
    "description": "",
    "videoUrl": "assets/videos/12_bilet01_s-kakoy-maksimalnoy-skorostyu.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 16,
    "likesCount": 85,
    "savesCount": 4,
    "sharesCount": 2,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_11_12_predpisyvayushchie_2",
    "title": "Предписывающие знаки",
    "description": "",
    "videoUrl": "assets/videos/12_predpisyvayushchie_2.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предписывающие знаки",
    "likesCount": 110,
    "savesCount": 11,
    "sharesCount": 3,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_12_13_bilet01_vy-namereny-povernut-nalevo",
    "title": "Билет 1, Вопрос 5",
    "description": "",
    "videoUrl": "assets/videos/13_bilet01_vy-namereny-povernut-nalevo.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 5,
    "likesCount": 92,
    "savesCount": 7,
    "sharesCount": 7,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_12_13_informacionnye_2",
    "title": "Информационные знаки",
    "description": "",
    "videoUrl": "assets/videos/13_informacionnye_2.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Информационные знаки",
    "likesCount": 24,
    "savesCount": 15,
    "sharesCount": 9,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_13_14_bilet01_mozhno-li-voditelyu-legkovogo",
    "title": "Билет 1, Вопрос 11",
    "description": "",
    "videoUrl": "assets/videos/14_bilet01_mozhno-li-voditelyu-legkovogo.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 11,
    "likesCount": 99,
    "savesCount": 10,
    "sharesCount": 12,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_13_14_preduprezhdayushchie_3",
    "title": "Предупреждающие знаки",
    "description": "",
    "videoUrl": "assets/videos/14_preduprezhdayushchie_3.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предупреждающие знаки",
    "likesCount": 33,
    "savesCount": 19,
    "sharesCount": 15,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_14_15_bilet01_komu-vy-obyazany-ustupit",
    "title": "Билет 1, Вопрос 15",
    "description": "",
    "videoUrl": "assets/videos/15_bilet01_komu-vy-obyazany-ustupit.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 15,
    "likesCount": 21,
    "savesCount": 13,
    "sharesCount": 17,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_14_15_zapreshchayushchie_3",
    "title": "Запрещающие знаки",
    "description": "",
    "videoUrl": "assets/videos/15_zapreshchayushchie_3.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Запрещающие знаки",
    "likesCount": 42,
    "savesCount": 23,
    "sharesCount": 21,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_15_16_bilet01_pri-povorote-napravo-vy",
    "title": "Билет 1, Вопрос 8",
    "description": "",
    "videoUrl": "assets/videos/16_bilet01_pri-povorote-napravo-vy.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 8,
    "likesCount": 28,
    "savesCount": 16,
    "sharesCount": 22,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_15_16_preduprezhdayushchie_4",
    "title": "Предупреждающие знаки",
    "description": "",
    "videoUrl": "assets/videos/16_preduprezhdayushchie_4.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предупреждающие знаки",
    "likesCount": 51,
    "savesCount": 27,
    "sharesCount": 27,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_16_17_bilet01_kakie-iz-ukazannyh-znakov",
    "title": "Билет 1, Вопрос 4",
    "description": "",
    "videoUrl": "assets/videos/17_bilet01_kakie-iz-ukazannyh-znakov.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 1,
    "targetQuestion": 4,
    "likesCount": 35,
    "savesCount": 19,
    "sharesCount": 2,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_16_17_osobyh-predpisaniy_3",
    "title": "Знаки особых предписаний",
    "description": "",
    "videoUrl": "assets/videos/17_osobyh-predpisaniy_3.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки особых предписаний",
    "likesCount": 60,
    "savesCount": 31,
    "sharesCount": 3,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_17_18_bilet02_razreshaetsya-li-voditelyu-vypolnit",
    "title": "Билет 2, Вопрос 16",
    "description": "",
    "videoUrl": "assets/videos/18_bilet02_razreshaetsya-li-voditelyu-vypolnit.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 16,
    "likesCount": 42,
    "savesCount": 22,
    "sharesCount": 7,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_17_18_servisa_3",
    "title": "Знаки сервиса",
    "description": "",
    "videoUrl": "assets/videos/18_servisa_3.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки сервиса",
    "likesCount": 69,
    "savesCount": 35,
    "sharesCount": 9,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_18_19_bilet02_dvigayas-po-levoy-polose",
    "title": "Билет 2, Вопрос 1",
    "description": "",
    "videoUrl": "assets/videos/19_bilet02_dvigayas-po-levoy-polose.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 1,
    "likesCount": 49,
    "savesCount": 25,
    "sharesCount": 12,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_18_19_predpisyvayushchie_3",
    "title": "Предписывающие знаки",
    "description": "",
    "videoUrl": "assets/videos/19_predpisyvayushchie_3.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предписывающие знаки",
    "likesCount": 78,
    "savesCount": 39,
    "sharesCount": 15,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_19_20_bilet02_podnyataya-vverh-ruka-voditelya",
    "title": "Билет 2, Вопрос 7",
    "description": "",
    "videoUrl": "assets/videos/20_bilet02_podnyataya-vverh-ruka-voditelya.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 7,
    "likesCount": 56,
    "savesCount": 28,
    "sharesCount": 17,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_19_20_informacionnye_3",
    "title": "Информационные знаки",
    "description": "",
    "videoUrl": "assets/videos/20_informacionnye_3.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Информационные знаки",
    "likesCount": 87,
    "savesCount": 8,
    "sharesCount": 21,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_20_21_bilet02_razresheno-li-vam-proizvesti",
    "title": "Билет 2, Вопрос 3",
    "description": "",
    "videoUrl": "assets/videos/21_bilet02_razresheno-li-vam-proizvesti.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 3,
    "likesCount": 63,
    "savesCount": 31,
    "sharesCount": 22,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_20_21_zapreshchayushchie_4",
    "title": "Запрещающие знаки",
    "description": "",
    "videoUrl": "assets/videos/21_zapreshchayushchie_4.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Запрещающие знаки",
    "likesCount": 96,
    "savesCount": 12,
    "sharesCount": 27,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_21_22_bilet02_vy-namereny-povernut-nalevo",
    "title": "Билет 2, Вопрос 13",
    "description": "",
    "videoUrl": "assets/videos/22_bilet02_vy-namereny-povernut-nalevo.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 13,
    "likesCount": 70,
    "savesCount": 4,
    "sharesCount": 2,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_21_22_preduprezhdayushchie_5",
    "title": "Предупреждающие знаки",
    "description": "",
    "videoUrl": "assets/videos/22_preduprezhdayushchie_5.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предупреждающие знаки",
    "likesCount": 105,
    "savesCount": 16,
    "sharesCount": 3,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_22_23_bilet02_obyazan-li-voditel-motocikla",
    "title": "Билет 2, Вопрос 15",
    "description": "",
    "videoUrl": "assets/videos/23_bilet02_obyazan-li-voditel-motocikla.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 15,
    "likesCount": 77,
    "savesCount": 7,
    "sharesCount": 7,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_22_23_zapreshchayushchie_5",
    "title": "Запрещающие знаки",
    "description": "",
    "videoUrl": "assets/videos/23_zapreshchayushchie_5.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Запрещающие знаки",
    "likesCount": 114,
    "savesCount": 20,
    "sharesCount": 9,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_23_24_bilet02_v-kakom-sluchae-vy",
    "title": "Билет 2, Вопрос 10",
    "description": "",
    "videoUrl": "assets/videos/24_bilet02_v-kakom-sluchae-vy.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 10,
    "likesCount": 84,
    "savesCount": 10,
    "sharesCount": 12,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_23_24_osobyh-predpisaniy_4",
    "title": "Знаки особых предписаний",
    "description": "",
    "videoUrl": "assets/videos/24_osobyh-predpisaniy_4.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки особых предписаний",
    "likesCount": 28,
    "savesCount": 24,
    "sharesCount": 15,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_24_25_bilet02_chto-zaprescheno-v-zone",
    "title": "Билет 2, Вопрос 4",
    "description": "",
    "videoUrl": "assets/videos/25_bilet02_chto-zaprescheno-v-zone.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 4,
    "likesCount": 91,
    "savesCount": 13,
    "sharesCount": 17,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_24_25_servisa_4",
    "title": "Знаки сервиса",
    "description": "",
    "videoUrl": "assets/videos/25_servisa_4.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки сервиса",
    "likesCount": 37,
    "savesCount": 28,
    "sharesCount": 21,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_25_26_bilet02_razreshen-li-vam-vyezd",
    "title": "Билет 2, Вопрос 3",
    "description": "",
    "videoUrl": "assets/videos/26_bilet02_razreshen-li-vam-vyezd.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 3,
    "likesCount": 98,
    "savesCount": 16,
    "sharesCount": 22,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_25_26_preduprezhdayushchie_6",
    "title": "Предупреждающие знаки",
    "description": "",
    "videoUrl": "assets/videos/26_preduprezhdayushchie_6.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предупреждающие знаки",
    "likesCount": 46,
    "savesCount": 32,
    "sharesCount": 27,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_26_27_bilet02_razresheno-li-vam-obognat",
    "title": "Билет 2, Вопрос 11",
    "description": "",
    "videoUrl": "assets/videos/27_bilet02_razresheno-li-vam-obognat.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 11,
    "likesCount": 20,
    "savesCount": 19,
    "sharesCount": 2,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_26_27_zapreshchayushchie_6",
    "title": "Запрещающие знаки",
    "description": "",
    "videoUrl": "assets/videos/27_zapreshchayushchie_6.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Запрещающие знаки",
    "likesCount": 55,
    "savesCount": 36,
    "sharesCount": 3,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_27_28_bilet02_mozhno-li-vam-vehat",
    "title": "Билет 2, Вопрос 2",
    "description": "",
    "videoUrl": "assets/videos/28_bilet02_mozhno-li-vam-vehat.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 2,
    "likesCount": 27,
    "savesCount": 22,
    "sharesCount": 7,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_27_28_osobyh-predpisaniy_5",
    "title": "Знаки особых предписаний",
    "description": "",
    "videoUrl": "assets/videos/28_osobyh-predpisaniy_5.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Знаки особых предписаний",
    "likesCount": 64,
    "savesCount": 40,
    "sharesCount": 9,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_28_29_bilet02_razreshaetsya-li-vam-ostanovitsya",
    "title": "Билет 2, Вопрос 3",
    "description": "",
    "videoUrl": "assets/videos/29_bilet02_razreshaetsya-li-vam-ostanovitsya.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 2,
    "targetQuestion": 3,
    "likesCount": 34,
    "savesCount": 25,
    "sharesCount": 12,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_28_29_preduprezhdayushchie_7",
    "title": "Предупреждающие знаки",
    "description": "",
    "videoUrl": "assets/videos/29_preduprezhdayushchie_7.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Предупреждающие знаки",
    "likesCount": 73,
    "savesCount": 9,
    "sharesCount": 15,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd1_29_30_bilet03_vyezzhaya-s-gruntovoy-dorogi",
    "title": "Билет 3, Вопрос 1",
    "description": "",
    "videoUrl": "assets/videos/30_bilet03_vyezzhaya-s-gruntovoy-dorogi.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "ticket",
    "targetTicket": 3,
    "targetQuestion": 1,
    "likesCount": 41,
    "savesCount": 28,
    "sharesCount": 17,
    "createdAt": "2026-08-20T10:00:00.000Z"
  },
  {
    "id": "reel_pdd2_29_30_zapreshchayushchie_7",
    "title": "Запрещающие знаки",
    "description": "",
    "videoUrl": "assets/videos/30_zapreshchayushchie_7.mp4",
    "thumbnailUrl": "",
    "author": "ПДД 2027",
    "country": "ru",
    "targetType": "signs",
    "targetSignCategory": "Запрещающие знаки",
    "likesCount": 82,
    "savesCount": 13,
    "sharesCount": 21,
    "createdAt": "2026-08-20T10:00:00.000Z"
  }
];

async function getReelsManifest(env) {
  if (env.INSTALLS) {
    try {
      const stored = await env.INSTALLS.get('reels_manifest');
      if (stored) return JSON.parse(stored);
    } catch (_) {}
  }
  return DEFAULT_REELS;
}

function htmlResponse(html) {
  // Страница админки: не встраивается в чужие сайты (кликджекинг),
  // не кэшируется и не отдаёт адрес в Referer внешним ресурсам.
  return new Response(html, { status: 200, headers: {
    'content-type': 'text/html;charset=UTF-8',
    'X-Frame-Options': 'DENY',
    'Content-Security-Policy': "frame-ancestors 'none'",
    'Cache-Control': 'no-store',
    'Referrer-Policy': 'same-origin',
    'X-Content-Type-Options': 'nosniff',
  } });
}

// Application-key comparison; administrative sessions and limits live in admin_security.js.
function safeEquals(a, b) {
  const left = new TextEncoder().encode(String(a || '')), right = new TextEncoder().encode(String(b || ''));
  let diff = left.length ^ right.length;
  for (let i = 0; i < Math.max(left.length, right.length); i++) diff |= (left[i] || 0) ^ (right[i] || 0);
  return diff === 0 && left.length > 0;
}

// ────────────────────── Аналитика соцсетей и кликов ──────────────────────

const ARTICLE_SLUG_RE = /^[a-z0-9][a-z0-9-]{1,120}$/;

// Проверка ключа приложения: прислали — обязан совпасть; не прислали —
// пускаем только пока в админке («ИИ») открыт проход для старых сборок.
// Признаки накрутки регистраций: синтетический gmail вида имяфамилия.12345@,
// или UA не приложения (curl/python/браузерные скрипты) без ключа.
// Такие профили сохраняются с пометкой suspect, но не считаются и не шлются в Telegram.
const SYNTHETIC_EMAIL_RE = /^[a-z]+\.\d{5}@gmail\.com$/i;
function isSuspectRegistration(request, user) {
  const ua = request.headers.get('user-agent') || '';
  const hasKey = !!request.headers.get('x-install-secret');
  if (SYNTHETIC_EMAIL_RE.test(String(user.email || '').trim())) return true;
  if (!hasKey && (ua.length < 10 || /python|curl\/|wget|go-http|axios|node-fetch|httpx|java\//i.test(ua))) return true;
  return false;
}


// ────────────────────── Game leaderboard helpers ──────────────────────
// ISO week (Monday-based) in UTC+3, the players' main time zone.
function gameWeekKey(now = new Date()) {
  const d = new Date(now.getTime() + 3 * 3600 * 1000);
  const day = (d.getUTCDay() + 6) % 7;
  const thursday = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate() - day + 3));
  const yearStart = new Date(Date.UTC(thursday.getUTCFullYear(), 0, 1));
  const week = Math.ceil(((thursday - yearStart) / 86400000 + 1) / 7);
  return thursday.getUTCFullYear() + '-W' + String(week).padStart(2, '0');
}
function gameWeekEnd(now = new Date()) {
  const d = new Date(now.getTime() + 3 * 3600 * 1000);
  const day = (d.getUTCDay() + 6) % 7;
  const monday = Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate() - day);
  return new Date(monday + 7 * 86400000 - 3 * 3600 * 1000).toISOString();
}
async function readGameBoard(env, week) {
  if (env.TRAFFIC) return trafficRequest(env, 'game_lb:' + week, 'read');
  try { const raw = await env.INSTALLS.get('game_lb:' + week); return raw ? JSON.parse(raw) : {}; } catch (_) { return {}; }
}
async function deleteGamePlayer(env, week, userId) {
  if (env.TRAFFIC) return trafficRequest(env, 'game_lb:' + week, 'delete', { userId });
  const board = await readGameBoard(env, week);
  if (board[userId]) {
    delete board[userId];
    await env.INSTALLS.put('game_lb:' + week, JSON.stringify(board), { expirationTtl: 21 * 86400 });
  }
}
function rankGameBoard(doc) {
  return Object.entries(doc).map(([userId, e]) => ({ userId, ...e }))
    .sort((a, b) => b.score - a.score || (a.updatedAt < b.updatedAt ? -1 : 1));
}

async function appKeyAllowed(request, env) {
  if (!env.SHARED_SECRET) return false;
  const got = request.headers.get('x-install-secret');
  if (got && safeEquals(got, env.SHARED_SECRET)) return true;
  // Переходный режим (галочка в админке, раздел «ИИ»): сборки без ключа или
  // с прежним ключом (после его смены) пропускаются, пока галочка включена.
  if (!env.INSTALLS) return false;
  return (await env.INSTALLS.get('ai_legacy_open')) === 'on';
}

// Slug статьи блога из пути страницы, либо null.
function articleSlugFromPath(path) {
  const m = /^\/blog\/([^/]+)\/?$/.exec(String(path || ''));
  return m && ARTICLE_SLUG_RE.test(m[1]) ? m[1] : null;
}

// ────────────────────── Буфер статистики ──────────────────────
//
// Бесплатный тариф KV даёт 1000 записей в сутки. Раньше каждый просмотр
// страницы делал 4–5 put (дневная статистика, слот, счётчики, просмотры
// статьи), и ~200 посетителей исчерпывали лимит. Теперь события не пишутся
// сразу, а складываются в Durable Object (StatsBuffer) и раз в 10 минут
// применяются к KV пачкой: сколько бы событий ни пришло, на пачку уходит
// по одному put на затронутый день, слот и статью. Ключи и формат данных в
// KV не изменились — админка и отчёты читают их как раньше.
//
// Событие буфера: { kind: 'analytics', ts, event }
//                 { kind: 'ai', ts, model, promptTokens, candidateTokens }

// Поля событий аналитики приходят с публичных /api/track и /go: чистим их до
// записи. Значения становятся ключами объектов дня (__proto__ ломал бы
// счётчики), выводятся в админке и не должны раздувать день в KV.
const ANALYTICS_TOKEN_RE = /^[A-Za-z0-9._-]{1,64}$/;
const ANALYTICS_RESERVED = new Set(['__proto__', 'constructor', 'prototype', 'hasOwnProperty', 'toString', 'valueOf']);
function analyticsToken(value, fallback) {
  if (value == null || value === '') return fallback;
  const text = String(value).trim();
  return ANALYTICS_TOKEN_RE.test(text) && !ANALYTICS_RESERVED.has(text) ? text : fallback;
}
export function sanitizeAnalyticsEvent(event) {
  const e = event && typeof event === 'object' ? event : {};
  const out = {
    type: ['view', 'click', 'install', 'registration', 'purchase', 'report'].includes(e.type) ? e.type : 'view',
    kind: ['returning', 'unclassified'].includes(e.kind) ? e.kind : '',
    source: ['App Store', 'Google Play', 'RuStore', 'Web'].includes(e.source)
      ? e.source : analyticsToken(e.source, 'direct').toLowerCase(),
    campaign: analyticsToken(e.campaign, ''),
    ...acquisitionFields(e),
    medium: analyticsToken(e.medium, ''),
    content: analyticsToken(e.content, ''),
    target: analyticsToken(e.target, ''),
    platform: analyticsToken(e.platform, 'unknown').toLowerCase(),
    country: /^[A-Za-z]{2}$/.test(String(e.country || '')) ? String(e.country).toUpperCase() : '',
    app: analyticsToken(e.app, ''),
    package: analyticsToken(e.package, ''),
    path: String(e.path || '').replace(/[^A-Za-z0-9._~\/-]/g, '').slice(0, 120),
  };
  if (e.type === 'purchase') {
    out.purchaseSource = premiumEventSource(e);
    if (typeof e.premiumPaid === 'boolean') out.premiumPaid = e.premiumPaid;
    if (e.premiumLedgerTracked === true) out.premiumLedgerTracked = true;
    if (e.premiumReportExcluded === true) out.premiumReportExcluded = true;
    if (typeof e.premiumBuyer === 'string' && /^[a-f0-9]{64}$/.test(e.premiumBuyer)) out.premiumBuyer = e.premiumBuyer;
    if (validPremiumMoney(e.premiumMoney)) {
      out.premiumMoney = { milliunits: e.premiumMoney.milliunits, currency: e.premiumMoney.currency };
    }
    if (Object.hasOwn(WEB_TARIFFS, e.premiumPlan)) out.premiumPlan = e.premiumPlan;
  }
  for (const key of Object.keys(out)) if (out[key] === '') delete out[key];
  return out;
}

async function trackStats(env, ctx, item) {
  if (env.__DURABLE_EFFECTS) { env.__DURABLE_EFFECTS.push({ kind: 'stats', item }); return; }
  if (env.__AFTER_ACCOUNT_COMMIT) {
    env.__AFTER_ACCOUNT_COMMIT.push(() => trackStats({ ...env, __AFTER_ACCOUNT_COMMIT: null }, null, item));
    return;
  }
  if (!env.INSTALLS) return;
  if (item.googleRevenueOrder) {
    const { googleRevenueOrder, ...stats } = item;
    const details = await googleOrderDetails(env, googleRevenueOrder.country, googleRevenueOrder.id);
    if (!details || typeof details.paid !== 'boolean' || (details.paid && !details.refunded && !validPremiumMoney(details.money)) || !Number.isFinite(Date.parse(details.purchasedAt || ''))) {
      // AccountState retains this effect and retries it; a temporary Orders API
      // failure must not permanently lose the renewal's actual price/date.
      throw new Error('store revenue metadata unavailable');
    }
    item = { ...stats, revenue: { ...stats.revenue, ...details, checkedAt: new Date().toISOString() } };
  }
  if (item.googleOrder) {
    const { googleOrder, ...stats } = item;
    const premiumMoney = await googleOrderMoney(env, googleOrder.country, googleOrder.id).catch(() => null);
    item = { ...stats, event: { ...stats.event, premiumMoney } };
  }
  if (item && item.kind === 'analytics') item.event = sanitizeAnalyticsEvent(item.event);
  if (item?.kind === 'premium-revenue') {
    item.revenue = sanitizePremiumTransaction(item.revenue);
    if (!item.revenue) throw new Error('invalid store revenue metadata');
    const revenue = item.revenue;
    // Fingerprint the enriched Orders response, so a later refund or corrected
    // amount is accepted even if the subscription reference itself is unchanged.
    item.id = 'premium-ledger:' + revenue.id + ':' + [revenue.paid, revenue.refunded, revenue.money?.currency || '', revenue.money?.milliunits || '', revenue.purchasedAt].join(':');
  }
  item.ts = item.ts || Date.now();
  if (env.STATS) {
    const stub = env.STATS.get(env.STATS.idFromName('main'));
    const enqueue = stub.fetch('https://stats/enqueue', {
      method: 'POST', body: JSON.stringify(item), headers: { 'content-type': 'application/json' },
    }).then(response => {
      if (!response.ok) throw new Error('analytics enqueue failed: ' + response.status);
    });
    // Registrations pass no ctx: they must still use the same serialized buffer.
    // Never fall back to parallel KV increments on a queue failure.
    if (ctx && typeof ctx.waitUntil === 'function') ctx.waitUntil(enqueue);
    else await enqueue;
    return;
  }
  // Без Durable Object (локальные тесты) пишем сразу.
  await flushBufferedStats(env, [item]);
}

async function trackStatsBatch(env, items) {
  // Usage IDs make a lost acceptance response safe to resend. One request per
  // client batch avoids up to 50 queued DO invocations for a single API call.
  const response = await env.STATS.get(env.STATS.idFromName('main')).fetch('https://stats/enqueue-batch', {
    method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(items),
  });
  // During rollout a new Worker can still reach the previous StatsBuffer.
  // Only an explicit 404 permits the legacy path; never retry an ambiguous batch.
  if (response.status === 404) {
    for (const item of items) await trackStats(env, null, item);
    return;
  }
  if (!response.ok) throw new Error('analytics batch enqueue failed');
}

// Сбрасывает накопленный буфер в KV перед отчётом, чтобы в нём были все события.
async function flushStatsBuffer(env) {
  if (!env.STATS) return true;
  try {
    const stub = env.STATS.get(env.STATS.idFromName('main'));
    const response = await stub.fetch('https://stats/flush', { method: 'POST' });
    return response.status === 200;
  } catch (_) { return false; }
}

function newDayData(dayKey) {
  return {
    date: dayKey,
    views: 0,
    clicks: 0,
    installs: 0,
    sources: {},
    targets: {},
    campaigns: {},
    platforms: {},
    countries: {},
    apps: {
      ru: { views: 0, clicks: 0, installs: 0, sources: {}, targets: {}, campaigns: {}, platforms: {}, countries: {} },
      by: { views: 0, clicks: 0, installs: 0, sources: {}, targets: {}, campaigns: {}, platforms: {}, countries: {} },
      rs: { views: 0, clicks: 0, installs: 0, sources: {}, targets: {}, campaigns: {}, platforms: {}, countries: {} },
    },
  };
}

// Данные дня из KV в актуальном формате (старые записи без apps — дополняем).
function normalizeDayData(dayData, dayKey) {
  if (!dayData) return newDayData(dayKey);
  if (!dayData.apps) {
    dayData.apps = {
      ru: {
        views: dayData.views || 0,
        clicks: dayData.clicks || 0,
        installs: dayData.installs || 0,
        sources: { ...(dayData.sources || {}) },
        targets: { ...(dayData.targets || {}) },
        campaigns: { ...(dayData.campaigns || {}) },
        platforms: { ...(dayData.platforms || {}) },
        countries: { ...(dayData.countries || {}) },
      },
      by: { views: 0, clicks: 0, installs: 0, sources: {}, targets: {}, campaigns: {}, platforms: {}, countries: {} },
      rs: { views: 0, clicks: 0, installs: 0, sources: {}, targets: {}, campaigns: {}, platforms: {}, countries: {} },
    };
  }
  return dayData;
}

// Применяет событие к данным дня. Чистая функция, без обращений к KV.
function applyEventToDay(dayData, event) {
  if (['purchase', 'report'].includes(event.type)) {
    if (event.type === 'purchase' && !isPaidPremiumEvent(event)) return;
    const key = event.type === 'purchase' ? 'purchases' : 'reports';
    dayData[key] = (dayData[key] || 0) + 1;
    if (event.type === 'purchase') recordPremiumDailyPurchase(dayData, event);
    return;
  }
  if (event.type === 'registration') {
    dayData.registrations = (dayData.registrations || 0) + 1;
    return;
  }
  const app = detectAppCode(event);

  const src = event.source || 'direct';
  const target = event.target || 'none';
  const camp = event.campaign && event.campaign !== 'none' ? event.campaign : null;
  const plat = event.platform || 'unknown';
  const country = (event.country || app).toUpperCase();

  // Общие счетчики
  if (!dayData.sources[src]) dayData.sources[src] = { views: 0, clicks: 0, installs: 0 };
  if (!dayData.platforms[plat]) dayData.platforms[plat] = 0;
  if (!dayData.countries[country]) dayData.countries[country] = 0;
  if (camp && !dayData.campaigns[camp]) dayData.campaigns[camp] = { source: src, views: 0, clicks: 0, installs: 0 };

  // Счетчики конкретного приложения (ru / rs)
  if (!dayData.apps[app]) {
    dayData.apps[app] = { views: 0, clicks: 0, installs: 0, sources: {}, targets: {}, campaigns: {}, platforms: {}, countries: {} };
  }
  const a = dayData.apps[app];
  if (!a.sources[src]) a.sources[src] = { views: 0, clicks: 0, installs: 0 };
  if (!a.platforms[plat]) a.platforms[plat] = 0;
  if (!a.countries[country]) a.countries[country] = 0;
  if (camp && !a.campaigns[camp]) a.campaigns[camp] = { source: src, views: 0, clicks: 0, installs: 0 };

  if (event.type === 'view') {
    dayData.views++;
    dayData.sources[src].views++;
    dayData.platforms[plat]++;
    dayData.countries[country]++;
    if (camp) dayData.campaigns[camp].views++;

    a.views++;
    a.sources[src].views++;
    a.platforms[plat]++;
    a.countries[country]++;
    if (camp) a.campaigns[camp].views++;

  } else if (event.type === 'click') {
    dayData.clicks++;
    dayData.sources[src].clicks++;
    dayData.targets[target] = (dayData.targets[target] || 0) + 1;
    if (camp) dayData.campaigns[camp].clicks++;

    a.clicks++;
    a.sources[src].clicks++;
    a.targets[target] = (a.targets[target] || 0) + 1;
    if (camp) a.campaigns[camp].clicks++;

  } else if (event.type === 'install' && event.kind === 'unclassified') {
    dayData.unclassified = (dayData.unclassified || 0) + 1;
    a.unclassified = (a.unclassified || 0) + 1;
  } else if (event.type === 'install' && event.kind === 'returning') {
    dayData.returning = (dayData.returning || 0) + 1;
    a.returning = (a.returning || 0) + 1;
  } else if (event.type === 'install') {
    dayData.installs++;
    dayData.sources[src].installs++;
    if (camp) dayData.campaigns[camp].installs++;

    a.installs++;
    a.sources[src].installs++;
    if (camp) a.campaigns[camp].installs++;
  }

}

function liveFeedEntry(event, now) {
  const app = detectAppCode(event);
  const src = event.source || 'direct';
  const plat = event.platform || 'unknown';
  const country = (event.country || app).toUpperCase();
  return {
        id: Math.random().toString(36).substring(2, 9),
        time: now.toISOString(),
        app: app,
        type: event.type,
        source: src,
        campaign: event.campaign || '',
        target: event.target || '',
        platform: plat,
        country: country,
        path: event.path || '',
  };
}

// Загружает ключ KV один раз на пачку и кэширует (в т.ч. для повторной записи).
async function cachedKv(env, cache, key, parse) {
  if (cache.has(key)) return cache.get(key);
  const raw = await env.INSTALLS.get(key);
  let value = raw ? JSON.parse(raw) : null;
  value = parse(value);
  cache.set(key, value);
  return value;
}

function buildAiLogEntry(item) {
  const ts = Number(item.ts) || Date.now();
  const pricing = aiModelPricing(item.model, ts);
  const promptTokens = Number(item.promptTokens) || 0;
  const candidateTokens = Number(item.candidateTokens) || 0;
  const costUsd = ((promptTokens * pricing.inputPerM) + (candidateTokens * pricing.outputPerM)) / 1000000;
  return {
    ts,
    model: String(item.model || ''),
    promptTokens,
    candidateTokens,
    totalTokens: promptTokens + candidateTokens,
    costUsd: Number(costUsd.toFixed(6)),
    userType: item.userType || (item.userId ? 'account' : 'unknown'),
    ...(item.userId ? { userId: String(item.userId).slice(0, 120) } : {}),
    ...(item.userName ? { userName: String(item.userName).slice(0, 120) } : {}),
    ...(item.userEmail ? { userEmail: String(item.userEmail).slice(0, 120) } : {}),
    ...(item.provider ? { provider: String(item.provider).slice(0, 32) } : {}),
    ...(item.installationId ? { installationId: String(item.installationId).slice(0, 32) } : {}),
    ...(typeof item.isPremium === 'boolean' ? { isPremium: item.isPremium } : {}),
    ...(item.requestKind ? { requestKind: String(item.requestKind).slice(0, 24) } : {}),
  };
}

async function readPendingAiItems(env) {
  if (!env.STATS) return [];
  try {
    const resp = await env.STATS.get(env.STATS.idFromName('main')).fetch('https://stats/pending-ai');
    if (!resp.ok) return [];
    const data = await resp.json();
    return Array.isArray(data?.items) ? data.items : [];
  } catch (_) { return []; }
}

// Применяет пачку событий буфера к KV. На каждый затронутый ключ — ровно
// один put. Бросает исключение, если запись не удалась: буфер тогда
// сохранит события и повторит позже.
export async function flushBufferedStats(env, items, persistBatch = null) {
  if (!env.INSTALLS || !items.length) return;
  const writes = [];
  if (persistBatch) {
    const kv = env.INSTALLS;
    env = { ...env, INSTALLS: {
      get: key => kv.get(key),
      put: async (key, value, options) => { writes.push({ key, value, options }); },
    } };
  }
  const days = new Map();
  const slots = new Map();
  const noticeMetrics = new Map();
  const viewsBySlug = new Map();
  const feed = [];
  const ai = { req: 0, prompt: 0, candidate: 0, cost: 0, todayReq: new Map(), logs: [] };

  const dayOf = (now) => cachedKv(env, days, `day:${mskDayKey(now)}`, (v) => normalizeDayData(v, mskDayKey(now)));
  const slotOf = (now) => {
    const { slotType, slotDate } = getSlotInfo(now);
    return cachedKv(env, slots, `slot:${slotDate}:${slotType}`, (v) => (v && v.installsByStore ? v : emptySlotData()));
  };

  for (const item of items) {
    const now = new Date(item.ts || Date.now());
    if (item.kind === 'premium-revenue') {
      recordPremiumTransaction(await dayOf(new Date(item.revenue.purchasedAt)), item.revenue);
    } else if (item.kind === 'analytics' && item.event) {
      const event = item.event;
      if (event.type === 'purchase' && !isPaidPremiumEvent(event)) continue;
      applyEventToDay(await dayOf(now), event);
      const slotKey = `slot:${getSlotInfo(now).slotDate}:${getSlotInfo(now).slotType}`;
      slots.set(slotKey, applyEventToSlot(await slotOf(now), event));
      if (event.type === 'view') {
        const slug = articleSlugFromPath(event.path);
        if (slug) viewsBySlug.set(slug, (viewsBySlug.get(slug) || 0) + 1);
      }
      // Live Feed — только клики/установки/кампании (экономия KV).
      if (event.type !== 'registration' && !(event.type === 'install' && ['returning', 'unclassified'].includes(event.kind)) && (event.type !== 'view' || event.campaign)) feed.push(liveFeedEntry(event, now));
    } else if (item.kind === 'notice' && /^[a-f0-9-]{36}$/.test(item.campaignId) && ['view', 'click', 'buyer'].includes(item.event)) {
      const key = 'notice_metrics:' + item.campaignId;
      const counts = await cachedKv(env, noticeMetrics, key, value => value || { view: 0, click: 0 });
      counts[item.event] = (counts[item.event] || 0) + 1;
    } else if (item.kind === 'usage') {
      applyUsage(await dayOf(now), item);
    } else if (item.kind === 'ai') {
      const entry = buildAiLogEntry(item);
      const pricing = aiModelPricing(item.model, entry.ts);
      const pTokens = entry.promptTokens;
      const cTokens = entry.candidateTokens;
      const costUsd = ((pTokens * pricing.inputPerM) + (cTokens * pricing.outputPerM)) / 1000000;
      ai.req++;
      ai.prompt += pTokens;
      ai.candidate += cTokens;
      ai.cost += costUsd;
      const dayKey = mskDayKey(now);
      ai.todayReq.set(dayKey, (ai.todayReq.get(dayKey) || 0) + 1);
      const slotData = await slotOf(now);
      slotData.aiRequests = (slotData.aiRequests || 0) + 1;
      slotData.aiCostUsd = (slotData.aiCostUsd || 0) + costUsd;
      const dayData = await dayOf(now);
      dayData.aiRequests = (dayData.aiRequests || 0) + 1;
      dayData.aiCostUsd = (dayData.aiCostUsd || 0) + costUsd;
      ai.logs.push(entry);
    }
  }

  const puts = [];
  for (const [key, counts] of noticeMetrics) puts.push(env.INSTALLS.put(key, JSON.stringify(counts)));
  for (const [key, dayData] of days) puts.push(env.INSTALLS.put(key, JSON.stringify(dayData)));
  // Храним данные слота 7 дней
  for (const [key, slotData] of slots) {
    puts.push(env.INSTALLS.put(key, JSON.stringify(slotData), { expirationTtl: 7 * 24 * 3600 }));
  }

  // Реальные просмотры статей блога: один счётчик на slug. KV не атомарен,
  // при одновременных сбросах единицы могут потеряться — для блога это допустимо.
  for (const [slug, n] of viewsBySlug) {
    const key = `views:${slug}`;
    const cur = parseInt(await env.INSTALLS.get(key), 10) || 0;
    puts.push(env.INSTALLS.put(key, String(cur + n)));
  }

  // Последние 100 событий (Live Feed), новые — в начало.
  if (feed.length) {
    const rawEvents = await env.INSTALLS.get('recent_events');
    let events = rawEvents ? JSON.parse(rawEvents) : [];
    events = feed.reverse().concat(events).slice(0, 100);
    puts.push(env.INSTALLS.put('recent_events', JSON.stringify(events)));
  }

  if (ai.req) {
    const totalReq = (parseInt(await env.INSTALLS.get('ai_stats_total_req') || '0', 10)) + ai.req;
    const totalPrompt = (parseInt(await env.INSTALLS.get('ai_stats_prompt_tokens') || '0', 10)) + ai.prompt;
    const totalCandidate = (parseInt(await env.INSTALLS.get('ai_stats_candidate_tokens') || '0', 10)) + ai.candidate;
    const currentCost = parseFloat((await env.INSTALLS.get('ai_stats_cost_usd')) || '0.18');
    let prevLogs = [];
    try {
      const rawLogs = await env.INSTALLS.get('ai_stats_logs');
      if (rawLogs) {
        const parsedLogs = JSON.parse(rawLogs);
        if (Array.isArray(parsedLogs)) prevLogs = parsedLogs;
      }
    } catch (_) {}
    const nextLogs = ai.logs.slice().sort((a, b) => (b.ts || 0) - (a.ts || 0)).concat(prevLogs).slice(0, 300);
    puts.push(
      env.INSTALLS.put('ai_stats_total_req', String(totalReq)),
      env.INSTALLS.put('ai_stats_prompt_tokens', String(totalPrompt)),
      env.INSTALLS.put('ai_stats_candidate_tokens', String(totalCandidate)),
      env.INSTALLS.put('ai_stats_cost_usd', (currentCost + ai.cost).toFixed(6)),
      env.INSTALLS.put('ai_stats_logs', JSON.stringify(nextLogs)),
    );
    for (const [dayKey, n] of ai.todayReq) {
      const key = 'ai_stats_today_req_' + dayKey;
      const todayReq = (parseInt(await env.INSTALLS.get(key) || '0', 10)) + n;
      puts.push(env.INSTALLS.put(key, String(todayReq), { expirationTtl: 86400 * 30 }));
    }
  }

  await Promise.all(puts);
  if (persistBatch) await persistBatch(writes);
}


function analyticsBlockForApp(dayData, appFilter) {
  if (!dayData) return null;
  if (appFilter === 'all') return dayData;
  if (dayData.apps && dayData.apps[appFilter]) return dayData.apps[appFilter];
  // До разделения аналитики все события сохранялись как российские.
  if (appFilter === 'ru' && !dayData.apps) return dayData;
  return null;
}

// Прошедшие дни уже не меняются (сброс буфера раз в час дописывает максимум
// во вчерашний день), поэтому держим их в памяти изолята: панель обновляется
// раз в минуту и без кэша читала бы до 180 ключей за раз.
const pastDayCaches = new WeakMap();
async function readDayData(env, dateKey) {
  let pastDayCache = pastDayCaches.get(env.INSTALLS);
  if (!pastDayCache) {
    pastDayCache = new Map();
    pastDayCaches.set(env.INSTALLS, pastDayCache);
  }
  const today = mskDayKey(new Date());
  const yesterday = mskDayKey(new Date(Date.now() - 86400000));
  const frozen = dateKey !== today && dateKey !== yesterday;
  if (frozen && pastDayCache.has(dateKey)) return pastDayCache.get(dateKey);
  let data = null;
  try {
    const raw = await env.INSTALLS.get(`day:${dateKey}`);
    if (raw) data = JSON.parse(raw);
  } catch (_) {}
  if (frozen) {
    if (pastDayCache.size > 800) pastDayCache.clear();
    pastDayCache.set(dateKey, data);
  }
  return data;
}

function installsByStore(block) {
  const out = {};
  for (const [name, counts] of Object.entries(block?.sources || {})) {
    if (counts && counts.installs) out[name] = counts.installs;
  }
  return out;
}

async function getStatsForPeriod(env, daysCount = 7, appFilter = 'all') {
  const emptyRes = {
    totals: { views: 0, clicks: 0, installs: 0, grandTotal: 0, ctr: '0.0', cr: '0.0' },
    previous: { views: 0, clicks: 0, installs: 0 },
    timeline: [],
    sources: [],
    targets: [],
    campaigns: [],
    recent: []
  };
  if (!env.INSTALLS) return emptyRes;

  try {
    const timeline = [];
    const usageDays = [];
    const now = new Date();
    const dateKeys = [];

    for (let i = daysCount - 1; i >= 0; i--) {
      const d = new Date(now.getTime() - i * 24 * 60 * 60 * 1000);
      dateKeys.push(mskDayKey(d));
    }

    // Read both comparison periods with bounded concurrency. Sequential KV
    // round trips made a cold 90-day dashboard wait for 180 network reads.
    const allKeys = [];
    for (let i = daysCount * 2 - 1; i >= 0; i--) {
      allKeys.push(mskDayKey(new Date(now.getTime() - i * 86400000)));
    }
    const dayValues = await mapAdminReads(allKeys, key => readDayData(env, key));
    const periodDays = new Map(allKeys.map((key, index) => [key, dayValues[index]]));

    let totalViews = 0;
    let totalClicks = 0;
    let totalInstalls = 0;
    const sourcesMap = {};
    const targetsMap = {};
    const campaignsMap = {};
    const platformsMap = {};
    const countriesMap = {};

    let totalReturning = 0;
    const appsMap = {};
    for (const dateKey of dateKeys) {
      const dayData = periodDays.get(dateKey);
      usageDays.push({ date: dateKey, data: dayData });
      const block = analyticsBlockForApp(dayData, appFilter);

      const views = block ? block.views || 0 : 0;
      const clicks = block ? block.clicks || 0 : 0;
      const installs = block ? block.installs || 0 : 0;

      totalViews += views;
      totalClicks += clicks;
      totalInstalls += installs;

      for (const [code, appBlock] of Object.entries(dayData?.apps || {})) {
        if (!appsMap[code]) appsMap[code] = { views: 0, clicks: 0, installs: 0, returning: 0 };
        appsMap[code].views += appBlock.views || 0;
        appsMap[code].clicks += appBlock.clicks || 0;
        appsMap[code].installs += appBlock.installs || 0;
        appsMap[code].returning += appBlock.returning || 0;
      }
      const returning = block ? block.returning || 0 : 0;
      totalReturning += returning;
      timeline.push({ date: dateKey, views, clicks, installs, returning, stores: installsByStore(block) });

      if (block) {
        if (block.sources) {
          for (const [src, counts] of Object.entries(block.sources)) {
            if (!sourcesMap[src]) sourcesMap[src] = { views: 0, clicks: 0, installs: 0 };
            sourcesMap[src].views += counts.views || 0;
            sourcesMap[src].clicks += counts.clicks || 0;
            sourcesMap[src].installs += counts.installs || 0;
          }
        }
        if (block.targets) {
          for (const [tgt, count] of Object.entries(block.targets)) {
            targetsMap[tgt] = (targetsMap[tgt] || 0) + count;
          }
        }
        if (block.campaigns) {
          for (const [cmp, counts] of Object.entries(block.campaigns)) {
            if (!campaignsMap[cmp]) {
              campaignsMap[cmp] = { name: cmp, source: counts.source || 'direct', views: 0, clicks: 0, installs: 0 };
            }
            campaignsMap[cmp].views += counts.views || 0;
            campaignsMap[cmp].clicks += counts.clicks || 0;
            campaignsMap[cmp].installs += counts.installs || 0;
          }
        }
        if (block.platforms) {
          for (const [plat, count] of Object.entries(block.platforms)) {
            platformsMap[plat] = (platformsMap[plat] || 0) + count;
          }
        }
        if (block.countries) {
          for (const [cnt, count] of Object.entries(block.countries)) {
            countriesMap[cnt] = (countriesMap[cnt] || 0) + count;
          }
        }
      }
    }

    let previousViews = 0;
    let previousClicks = 0;
    let previousInstalls = 0;
    let previousReturning = 0;
    const previousStores = {};
    const previousSources = {};
    const previousCampaigns = {};
    for (let i = daysCount * 2 - 1; i >= daysCount; i--) {
      const d = new Date(now.getTime() - i * 24 * 60 * 60 * 1000);
      const dayData = periodDays.get(mskDayKey(d));
      const block = analyticsBlockForApp(dayData, appFilter);
      if (!block) continue;
      previousViews += block.views || 0;
      previousClicks += block.clicks || 0;
      previousInstalls += block.installs || 0;
      previousReturning += block.returning || 0;
      for (const [store, n] of Object.entries(installsByStore(block))) previousStores[store] = (previousStores[store] || 0) + n;
      for (const [cmp, counts] of Object.entries(block.campaigns || {})) {
        if (!previousCampaigns[cmp]) previousCampaigns[cmp] = { views: 0, clicks: 0 };
        previousCampaigns[cmp].views += counts.views || 0;
        previousCampaigns[cmp].clicks += counts.clicks || 0;
      }
      for (const [src, counts] of Object.entries(block.sources || {})) {
        if (!previousSources[src]) previousSources[src] = { views: 0, clicks: 0 };
        previousSources[src].views += counts.views || 0;
        previousSources[src].clicks += counts.clicks || 0;
      }
    }

    const [grandTotalRu, grandTotalBy, grandTotalRs, rawEvents, storeReports, premiumPurchases] = await Promise.all([
      readCounter(env, 'counter'),
      readCounter(env, 'counter:by'),
      readCounter(env, 'counter:rs'),
      env.INSTALLS.get('recent_events').catch(() => null),
      storeReportSnapshot(env, dateKeys, appFilter),
      premiumRevenueSnapshot(env, usageDays, appFilter, now.getTime()).catch(() => ({ available: false })),
    ]);
    const grandTotalAll = grandTotalRu + grandTotalBy + grandTotalRs;
    const grandTotal = appFilter === 'rs' ? grandTotalRs
      : appFilter === 'by' ? grandTotalBy
      : appFilter === 'ru' ? grandTotalRu
      : grandTotalAll;

    const sources = Object.entries(sourcesMap).map(([name, data]) => {
      const ctr = data.views > 0 ? ((data.clicks / data.views) * 100).toFixed(1) : '0.0';
      const cr = data.clicks > 0 ? ((data.installs / data.clicks) * 100).toFixed(1) : '0.0';
      return { name, ...data, ctr: Number(ctr), cr: Number(cr) };
    });
    sources.sort((a, b) => b.clicks - a.clicks || b.views - a.views);

    const targets = Object.entries(targetsMap).map(([name, clicks]) => ({ name, clicks }));
    targets.sort((a, b) => b.clicks - a.clicks);

    const campaigns = Object.entries(campaignsMap).map(([name, data]) => {
      const ctr = data.views > 0 ? ((data.clicks / data.views) * 100).toFixed(1) : '0.0';
      return { ...data, ctr: Number(ctr) };
    });
    campaigns.sort((a, b) => b.clicks - a.clicks || b.views - a.views);

    let recent = [];
    try {
      if (rawEvents) {
        const allRecent = JSON.parse(rawEvents);
        recent = allRecent.filter((e) => appFilter === 'all' || (e.app || 'ru') === appFilter);
      }
    } catch (_) {}

    const ctr = totalViews > 0 ? ((totalClicks / totalViews) * 100).toFixed(1) : '0.0';
    const cr = totalClicks > 0 ? ((totalInstalls / totalClicks) * 100).toFixed(1) : '0.0';

    return {
      totals: {
        views: totalViews,
        clicks: totalClicks,
        installs: totalInstalls,
        returning: totalReturning,
        grandTotal,
        ctr: Number(ctr),
        cr: Number(cr),
      },
      previous: {
        views: previousViews,
        clicks: previousClicks,
        installs: previousInstalls,
        returning: previousReturning,
        stores: previousStores,
        sources: previousSources,
        campaigns: previousCampaigns,
      },
      timeline,
      usage: usageSnapshot(usageDays, appFilter),
      storeReports,
      premiumPurchases,
      sources,
      targets,
      campaigns,
      platforms: platformsMap,
      apps: appsMap,
      countries: countriesMap,
      recent: recent.slice(0, 50),
    };
  } catch (err) {
    console.error('getStatsForPeriod failed:', err);
    return emptyRes;
  }
}

async function publishToThreads(post, env) {
  // Placeholder for Threads publishing
  throw new Error('Threads publishing not configured');
}

const ADMIN_HTML_HEAD = "<!DOCTYPE html>\n<html lang=\"ru\">\n<head>\n  <meta charset=\"UTF-8\">\n  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n  <title>ПДД Аналитика — Панель управления</title>\n  <link rel=\"icon\" href=\"https://pdd-drive.app/assets/favicon.png\">\n  <script src=\"https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js\"></script>\n  <style>\n    :root {\n      --bg: #F8F8FA;\n      --sidebar-bg: #FFFFFF;\n      --card-bg: #FFFFFF;\n      --card-border: transparent;\n      --text: #121212;\n      --text-muted: #8E92A0;\n      --text-light: #6B7280;\n      --primary: #0574F8;\n      --primary-hover: #0463D6;\n      --primary-subtle: #E8F2FE;\n      --success: #2BC280;\n      --success-subtle: #E8F8F0;\n      --danger: #ED4621;\n      --danger-subtle: #FFECE8;\n      --surface-gray: #EFF0F4;\n      --surface-hover: #E5E7EB;\n      --font: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;\n    }\n    * { box-sizing: border-box; margin: 0; padding: 0; font-family: var(--font); -webkit-font-smoothing: antialiased; }\n    body { background: var(--bg); color: var(--text); min-height: 100vh; overflow-x: hidden; display: flex; }\n\n    /* Layout structure */\n    .admin-wrapper { display: flex; width: 100vw; min-height: 100vh; }\n    \n    /* Sidebar */\n    .sidebar {\n      width: 250px;\n      background: var(--sidebar-bg);\n      border: none;\n      display: flex;\n      flex-direction: column;\n      flex-shrink: 0;\n      position: sticky;\n      top: 0;\n      height: 100vh;\n      z-index: 50;\n    }\n    .sidebar-brand {\n      padding: 22px 20px;\n      display: flex;\n      align-items: center;\n      gap: 12px;\n      border: none;\n    }\n    .sidebar-brand img { width: 34px; height: 34px; border-radius: 10px; }\n    .brand-text, .sidebar-brand-title { font-size: 15px; font-weight: 800; color: var(--text); line-height: 1.2; letter-spacing: -0.3px; }\n    .brand-badge, .sidebar-brand-badge {\n      display: inline-flex;\n      align-items: center;\n      gap: 4px;\n      padding: 2px 7px;\n      background: var(--success-subtle);\n      color: var(--success);\n      font-size: 10.5px;\n      font-weight: 700;\n      border-radius: 6px;\n      border: none;\n      margin-left: auto;\n    }\n    .live-dot { width: 5px; height: 5px; background: var(--success); border-radius: 50%; display: inline-block; }\n    \n    .sidebar-menu { padding: 12px; display: flex; flex-direction: column; gap: 4px; flex: 1; overflow-y: auto; }\n    .nav-item {\n      display: flex;\n      align-items: center;\n      gap: 12px;\n      padding: 11px 14px;\n      border-radius: 12px;\n      font-size: 13.5px;\n      font-weight: 600;\n      color: var(--text-muted);\n      cursor: pointer;\n      border: none;\n      background: transparent;\n      transition: all 0.15s ease;\n      text-decoration: none;\n      width: 100%;\n      text-align: left;\n    }\n    .nav-item:hover { background: var(--surface-gray); color: var(--text); }\n    .nav-item.active { background: var(--primary-subtle); color: var(--primary); font-weight: 700; }\n    .nav-item svg { flex-shrink: 0; }\n\n    .sidebar-footer { padding: 16px; border: none; margin-top: auto; display: flex; flex-direction: column; gap: 10px; }\n    .project-select-label { font-size: 11px; font-weight: 700; color: var(--text-muted); text-transform: uppercase; letter-spacing: 0.4px; margin-bottom: 4px; }\n    .sidebar-select, .app-selector {\n      width: 100%;\n      background: var(--surface-gray);\n      border: none;\n      color: var(--text);\n      padding: 9px 12px;\n      border-radius: 10px;\n      font-size: 12.5px;\n      font-weight: 600;\n      outline: none;\n      cursor: pointer;\n    }\n    .btn-logout {\n      display: flex;\n      align-items: center;\n      justify-content: center;\n      gap: 8px;\n      width: 100%;\n      padding: 10px 12px;\n      background: var(--surface-gray);\n      color: var(--text);\n      border: none;\n      border-radius: 10px;\n      font-size: 13px;\n      font-weight: 600;\n      cursor: pointer;\n      transition: all 0.15s;\n    }\n    .btn-logout:hover { background: var(--danger-subtle); color: var(--danger); }\n\n    /* Main Content Area */\n    .main-area, .content { flex: 1; padding: 28px 36px; max-width: 1440px; margin: 0 auto; width: 100%; min-width: 0; }\n    .top-bar, .header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 24px; min-height: 42px; }\n    .view-title, .page-title { font-size: 22px; font-weight: 800; letter-spacing: -0.5px; color: var(--text); }\n    \n    .top-actions { display: flex; align-items: center; gap: 10px; }\n    .segmented { display: flex; background: var(--surface-gray); padding: 4px; border-radius: 12px; border: none; gap: 2px; }\n    .segmented button {\n      border: none;\n      background: transparent;\n      padding: 6px 14px;\n      border-radius: 9px;\n      font-size: 12.5px;\n      font-weight: 600;\n      color: var(--text-muted);\n      cursor: pointer;\n      transition: all 0.15s;\n    }\n    .segmented button.active { background: var(--primary); color: #ffffff; font-weight: 700; }\n    .btn-icon {\n      width: 36px;\n      height: 36px;\n      border-radius: 10px;\n      border: none;\n      background: var(--surface-gray);\n      display: flex;\n      align-items: center;\n      justify-content: center;\n      color: var(--text-muted);\n      cursor: pointer;\n      transition: all 0.15s;\n    }\n    .btn-icon:hover { background: var(--surface-hover); color: var(--text); }\n    \n    .btn-action {\n      padding: 7px 14px;\n      border: none;\n      background: var(--surface-gray);\n      color: var(--text);\n      border-radius: 10px;\n      font-size: 12.5px;\n      font-weight: 600;\n      cursor: pointer;\n      display: inline-flex;\n      align-items: center;\n      gap: 6px;\n      transition: all 0.15s;\n    }\n    .btn-action:hover { background: var(--surface-hover); color: var(--text); }\n    .btn-primary { background: var(--primary); color: #ffffff; border: none; font-weight: 600; }\n    .btn-primary:hover { background: var(--primary-hover); color: #ffffff; }\n    .btn-danger { background: var(--danger-subtle); color: var(--danger); border: none; }\n    .btn-danger:hover { background: var(--danger); color: #ffffff; }\n\n    /* KPI Grid */\n    .kpi-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 16px; margin-bottom: 22px; }\n    .kpi-card { background: var(--card-bg); border: none; border-radius: 18px; padding: 20px 22px; }\n    .kpi-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }\n    .kpi-label { font-size: 11.5px; font-weight: 700; text-transform: uppercase; color: var(--text-muted); letter-spacing: 0.5px; }\n    .kpi-value { font-size: 28px; font-weight: 800; letter-spacing: -0.5px; color: var(--text); margin-bottom: 4px; }\n    .kpi-footer { font-size: 12px; color: var(--text-muted); display: flex; align-items: center; gap: 6px; }\n    .kpi-badge { display: inline-flex; padding: 3px 8px; border-radius: 6px; font-weight: 700; font-size: 11px; border: none; }\n    .badge-blue { background: var(--primary-subtle); color: var(--primary); }\n    .badge-green { background: var(--success-subtle); color: var(--success); }\n\n    /* Chart Cards */\n    .grid-2-1 { display: grid; grid-template-columns: 2fr 1fr; gap: 18px; margin-bottom: 22px; }\n    .grid-1-1 { display: grid; grid-template-columns: 1fr 1fr; gap: 18px; margin-bottom: 22px; }\n    @media (max-width: 1000px) { .grid-2-1, .grid-1-1 { grid-template-columns: 1fr; } }\n\n    .card { background: var(--card-bg); border: none; border-radius: 18px; padding: 22px 24px; margin-bottom: 22px; }\n    .card-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 18px; }\n    .card-title { font-size: 15px; font-weight: 700; color: var(--text); display: flex; align-items: center; gap: 8px; }\n    .chart-box { position: relative; height: 260px; width: 100%; }\n\n    /* Tables */\n    table { width: 100%; border-collapse: separate; border-spacing: 0; text-align: left; font-size: 13px; }\n    th {\n      color: var(--text-muted);\n      font-size: 11px;\n      font-weight: 700;\n      text-transform: uppercase;\n      letter-spacing: 0.5px;\n      padding: 12px 14px;\n      background: var(--bg);\n      border: none;\n    }\n    th:first-child { border-top-left-radius: 10px; border-bottom-left-radius: 10px; }\n    th:last-child { border-top-right-radius: 10px; border-bottom-right-radius: 10px; }\n    td { padding: 14px 14px; border: none; border-bottom: 1px solid #F4F5F8; color: var(--text); vertical-align: middle; }\n    tr:last-child td { border-bottom: none; }\n    tbody tr:hover { background: #FAFAFC; }\n\n    .code-badge { font-family: ui-monospace, monospace; font-size: 11.5px; color: var(--primary); background: var(--primary-subtle); padding: 3px 8px; border-radius: 6px; border: none; font-weight: 600; }\n    .tag-badge { display: inline-flex; padding: 3px 8px; border-radius: 6px; font-size: 11.5px; font-weight: 600; background: var(--surface-gray); color: var(--text-light); border: none; }\n\n    /* Forms & Inputs */\n    input, select, textarea, .form-input, .form-textarea {\n      border: none;\n      background: var(--surface-gray);\n      color: var(--text);\n      border-radius: 10px;\n      outline: none;\n      padding: 9px 12px;\n      font-size: 13px;\n      font-family: inherit;\n    }\n    input:focus, select:focus, textarea:focus, .form-input:focus, .form-textarea:focus { background: var(--primary-subtle); }\n    .form-group { display: flex; flex-direction: column; gap: 6px; }\n    .form-label { font-size: 11.5px; font-weight: 700; text-transform: uppercase; color: var(--text-muted); letter-spacing: 0.4px; }\n\n    /* Login Modal */\n    #login-overlay { position: fixed; inset: 0; background: rgba(15, 23, 42, 0.4); backdrop-filter: blur(8px); display: flex; align-items: center; justify-content: center; z-index: 9999; padding: 20px; }\n    .login-box { background: #ffffff; border: none; border-radius: 20px; padding: 36px 32px; width: 100%; max-width: 380px; text-align: center; box-shadow: 0 20px 40px rgba(0,0,0,0.08); }\n    .login-box img { width: 56px; height: 56px; border-radius: 14px; margin-bottom: 14px; }\n    .login-box h2 { font-size: 20px; font-weight: 800; margin-bottom: 6px; color: var(--text); }\n    .login-box p { font-size: 13px; color: var(--text-muted); margin-bottom: 20px; }\n    .login-box input { width: 100%; background: var(--surface-gray); border: none; color: var(--text); padding: 12px; border-radius: 12px; font-size: 15px; margin-bottom: 14px; text-align: center; letter-spacing: 2px; }\n    .login-box input:focus { outline: none; background: var(--primary-subtle); }\n    .login-box button { width: 100%; padding: 12px; font-size: 13.5px; font-weight: 700; border-radius: 12px; }\n    .login-err-msg { color: var(--danger); font-size: 12px; margin-top: 10px; display: none; }\n  </style>\n</head>\n<body>\n\n<!-- Login Modal -->\n<div id=\"login-overlay\">\n  <div class=\"login-box\">\n    <img src=\"https://pdd-drive.app/assets/icon-192.png\" alt=\"PDD Logo\">\n    <h2>Вход в панель</h2>\n    <p>Введите ключ доступа к аналитике</p>\n    <div>\n      <input type=\"text\" id=\"login-pwd\" placeholder=\"••••••••••••\" autofocus autocomplete=\"off\" autocorrect=\"off\" autocapitalize=\"off\" spellcheck=\"false\" style=\"-webkit-text-security: disc; text-security: disc;\">\n      <button type=\"button\" id=\"login-submit-btn\" class=\"btn-action btn-primary\" style=\"width:100%; justify-content:center;\">Войти</button>\n      <div id=\"login-err\" class=\"login-err-msg\">Неверный ключ доступа</div>\n    </div>\n  </div>\n</div>\n\n<!-- Main App Wrapper -->\n<div class=\"admin-wrapper\" id=\"app\" style=\"display:none;\">\n\n  <!-- Sidebar -->\n  <aside class=\"sidebar\">\n    <div class=\"sidebar-brand\">\n      <img src=\"https://pdd-drive.app/assets/icon-192.png\" alt=\"PDD\">\n      <div>\n        <div class=\"brand-text\">ПДД Аналитика</div>\n      </div>\n      <span class=\"brand-badge\"><span class=\"live-dot\"></span>LIVE</span>\n    </div>\n\n    <nav class=\"sidebar-menu\">\n      <button class=\"nav-item active\" data-feature=\"analytics\">\n        <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><line x1=\"18\" y1=\"20\" x2=\"18\" y2=\"10\"/><line x1=\"12\" y1=\"20\" x2=\"12\" y2=\"4\"/><line x1=\"6\" y1=\"20\" x2=\"6\" y2=\"14\"/></svg>\n        <span>Аналитика</span>\n      </button>\n      <button class=\"nav-item\" data-feature=\"links\">\n        <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71\"/><path d=\"M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71\"/></svg>\n        <span>Генератор ссылок</span>\n      </button>\n      <button class=\"nav-item\" data-feature=\"blog\">\n        <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M4 19.5A2.5 2.5 0 0 1 6.5 17H20\"/><path d=\"M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z\"/></svg>\n        <span>Статьи блога</span>\n      </button>\n                  <button class=\"nav-item\" data-feature=\"users\">\n        <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2\"/><circle cx=\"9\" cy=\"7\" r=\"4\"/><path d=\"M23 21v-2a4 4 0 0 0-3-3.87\"/><path d=\"M16 3.13a4 4 0 0 1 0 7.75\"/></svg>\n        <span>Пользователи</span>\n      </button>\n      <button class=\"nav-item\" data-feature=\"ai\">\n        <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><rect x=\"3\" y=\"11\" width=\"18\" height=\"10\" rx=\"2\"/><circle cx=\"12\" cy=\"5\" r=\"2\"/><path d=\"M12 7v4\"/><line x1=\"8\" y1=\"16\" x2=\"8.01\" y2=\"16\"/><line x1=\"16\" y1=\"16\" x2=\"16.01\" y2=\"16\"/></svg>\n        <span>Управление ИИ</span>\n      </button>\n<button class=\"nav-item\" data-feature=\"threads\">\n        <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z\"/></svg>\n        <span>Threads постер</span>\n      </button>\n    </nav>\n\n    <div class=\"sidebar-footer\">\n      <div>\n        <div class=\"project-select-label\">Проект</div>\n        <select id=\"sidebar-app-select\" class=\"sidebar-select\">\n          <option value=\"ru\">Россия (RU)</option>\n        </select>\n      </div>\n      <button class=\"btn-logout\" id=\"logout-btn\">\n        <svg viewBox=\"0 0 24 24\" width=\"16\" height=\"16\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4\"/><polyline points=\"16 17 21 12 16 7\"/><line x1=\"21\" y1=\"12\" x2=\"9\" y2=\"12\"/></svg>\n        <span>Выйти</span>\n      </button>\n    </div>\n  </aside>\n\n  <!-- Main Area -->\n  <main class=\"main-area\">\n\n    <!-- Top bar -->\n    <header class=\"top-bar\">\n      <h1 class=\"view-title\" id=\"current-view-title\">Аналитика продукта</h1>\n      <div class=\"top-actions\" id=\"top-period-actions\">\n        <div class=\"segmented\" id=\"period-buttons\">\n          <button class=\"active\" data-days=\"7\">7 дней</button>\n          <button data-days=\"1\">Сегодня</button>\n          <button data-days=\"30\">30 дней</button>\n          <button data-days=\"90\">90 дней</button>\n        </div>\n        <button class=\"btn-icon\" id=\"refresh-btn\" title=\"Обновить\">\n          <svg viewBox=\"0 0 24 24\" width=\"15\" height=\"15\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><polyline points=\"23 4 23 10 17 10\"/><polyline points=\"1 20 1 14 7 14\"/><path d=\"M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 0 0 20.49 15\"/></svg>\n        </button>\n      </div>\n    </header>\n\n    <!-- 1. ANALYTICS VIEW -->\n    <div id=\"analytics-view\">\n      <!-- KPI Cards -->\n      <div class=\"kpi-grid\">\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Установки приложения</span>\n          </div>\n          <div class=\"kpi-value\" id=\"m-installs\">0</div>\n          <div class=\"kpi-footer\">\n            <span>За всё время: <b id=\"m-grand\" style=\"color:var(--text);font-weight:700;\">0</b></span>\n          </div>\n        </div>\n\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Визиты лендинга</span>\n          </div>\n          <div class=\"kpi-value\" id=\"m-views\">0</div>\n        </div>\n\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Клики в сторы</span>\n            <span class=\"kpi-badge badge-blue\" id=\"m-ctr\">CTR: 0%</span>\n          </div>\n          <div class=\"kpi-value\" id=\"m-clicks\">0</div>\n        </div>\n\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Конверсия лендинга</span>\n            <span class=\"kpi-badge badge-green\">CR %</span>\n          </div>\n          <div class=\"kpi-value\" id=\"m-cr\">0.0%</div>\n        </div>\n      </div>\n\n      <!-- Charts Row 1: App Growth & Store Distribution -->\n      <div class=\"grid-2-1\">\n        <div class=\"card\">\n          <div class=\"card-head\">\n            <div class=\"card-title\">\n              <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><rect x=\"5\" y=\"2\" width=\"14\" height=\"20\" rx=\"2\" ry=\"2\"/><line x1=\"12\" y1=\"18\" x2=\"12.01\" y2=\"18\"/></svg>\n              <span>Динамика установок приложения</span>\n            </div>\n          </div>\n          <div class=\"chart-box\">\n            <canvas id=\"chart-installs\"></canvas>\n          </div>\n        </div>\n\n        <div class=\"card\">\n          <div class=\"card-head\">\n            <div class=\"card-title\">\n              <span>Платформы и магазины</span>\n            </div>\n          </div>\n          <div class=\"chart-box\">\n            <canvas id=\"chart-targets\"></canvas>\n          </div>\n        </div>\n      </div>\n\n      <!-- Charts Row 2: Web Marketing Funnel & Traffic Sources -->\n      <div class=\"grid-2-1\">\n        <div class=\"card\">\n          <div class=\"card-head\">\n            <div class=\"card-title\">\n              <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><line x1=\"18\" y1=\"20\" x2=\"18\" y2=\"10\"/><line x1=\"12\" y1=\"20\" x2=\"12\" y2=\"4\"/><line x1=\"6\" y1=\"20\" x2=\"6\" y2=\"14\"/></svg>\n              <span>Воронка веб-маркетинга (Визиты и Клики)</span>\n            </div>\n          </div>\n          <div class=\"chart-box\">\n            <canvas id=\"chart-web-funnel\"></canvas>\n          </div>\n        </div>\n\n        <div class=\"card\">\n          <div class=\"card-head\">\n            <div class=\"card-title\">\n              <span>Источники трафика</span>\n            </div>\n          </div>\n          <div class=\"chart-box\">\n            <canvas id=\"chart-sources\"></canvas>\n          </div>\n        </div>\n      </div>\n\n      <!-- Tables: Social channels & Live feed -->\n      <div class=\"grid-1-1\">\n        <div class=\"card\">\n          <div class=\"card-head\">\n            <div class=\"card-title\">\n              <span>Эффективность каналов и соцсетей</span>\n            </div>\n          </div>\n          <table>\n            <thead>\n              <tr>\n                <th>Источник</th>\n                <th>Визиты</th>\n                <th>Клики</th>\n                <th>CTR</th>\n                <th>Установки</th>\n              </tr>\n            </thead>\n            <tbody id=\"table-sources\">\n              <tr><td colspan=\"5\" style=\"text-align:center;color:var(--text-muted);\">Загрузка...</td></tr>\n            </tbody>\n          </table>\n        </div>\n\n        <div class=\"card\">\n          <div class=\"card-head\">\n            <div class=\"card-title\">\n              <span>Живая лента событий</span>\n            </div>\n          </div>\n          <table>\n            <thead>\n              <tr>\n                <th>Время</th>\n                <th>Событие</th>\n                <th>Источник</th>\n                <th>Кампания</th>\n                <th>Страна</th>\n              </tr>\n            </thead>\n            <tbody id=\"table-live\">\n              <tr><td colspan=\"5\" style=\"text-align:center;color:var(--text-muted);\">Ожидание событий...</td></tr>\n            </tbody>\n          </table>\n        </div>\n      </div>\n    </div>\n\n    <!-- 2. LINKS GENERATOR VIEW -->\n    <div id=\"links-view\" style=\"display:none;\">\n      <div class=\"card\" style=\"margin-bottom: 22px;\">\n        <div class=\"card-head\">\n          <div class=\"card-title\">\n            <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71\"/><path d=\"M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71\"/></svg>\n            <span>Генератор UTM-ссылок для соцсетей и кампаний</span>\n          </div>\n        </div>\n        <p style=\"font-size:13px; color:var(--text-muted); margin-bottom:18px; line-height:1.5;\">\n          Создавайте отслеживаемые ссылки для шапок профиля (bio), описаний видео, Shorts и постов. Переходы будут точно атрибутированы в аналитике.\n        </p>\n\n        <div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap:14px; margin-bottom:16px;\">\n          <div>\n            <label style=\"display:block; font-size:11.5px; font-weight:600; text-transform:uppercase; color:var(--text-muted); margin-bottom:6px;\">Целевая страница</label>\n            <select id=\"gen-page\" class=\"sidebar-select\">\n              <optgroup label=\"Россия (RU)\">\n                <option value=\"https://pdd-drive.app/links/\">Таплинк со всеми кнопками (/links/)</option>\n                <option value=\"https://pdd-drive.app/\">Главный сайт (/)</option>\n                <option value=\"https://pdd-drive.app/go/rustore/\">RuStore</option>\n                <option value=\"https://pdd-drive.app/go/gplay/\">Google Play</option>\n                <option value=\"https://pdd-drive.app/go/appstore/\">App Store</option>\n                <option value=\"https://pdd-drive.app/go/web/\">Веб-версия</option>\n              </optgroup>\n              <optgroup label=\"Сербия (RS)\">\n                <option value=\"https://pdd-drive.app/go/rs-gplay/\">Google Play (Сербия)</option>\n                <option value=\"https://rs.pdd-drive.online/\">Лендинг Сербии (rs.pdd-drive.online)</option>\n              </optgroup>\n            </select>\n          </div>\n          <div>\n            <label style=\"display:block; font-size:11.5px; font-weight:600; text-transform:uppercase; color:var(--text-muted); margin-bottom:6px;\">Соцсеть / Канал</label>\n            <select id=\"gen-source\" class=\"sidebar-select\">\n              <option value=\"yt\">YouTube (Shorts / Видео)</option>\n              <option value=\"tt\">TikTok</option>\n              <option value=\"ig\">Instagram (Reels / Bio)</option>\n              <option value=\"tg\">Telegram</option>\n              <option value=\"vk\">ВКонтакте</option>\n            </select>\n          </div>\n          <div>\n            <label style=\"display:block; font-size:11.5px; font-weight:600; text-transform:uppercase; color:var(--text-muted); margin-bottom:6px;\">Название кампании</label>\n            <input type=\"text\" id=\"gen-camp\" placeholder=\"напр: bio, quiz_promo, post12\" style=\"width:100%; background:#ffffff; border:1px solid var(--card-border); border-radius:8px; color:var(--text); padding:8px 12px; font-size:13px;\" />\n          </div>\n        </div>\n\n        <div style=\"display:flex; align-items:center; gap:12px; background:#f8fafc; border:1px solid var(--card-border); padding:10px 14px; border-radius:10px;\">\n          <div id=\"gen-output\" class=\"code-badge\" style=\"flex:1; font-size:13px; padding:4px 8px; word-break:break-all;\">https://pdd-drive.app/links/?ref=yt</div>\n          <button id=\"copy-link-btn\" class=\"btn-action btn-primary\">\n            <span>Скопировать</span>\n          </button>\n        </div>\n      </div>\n\n      <!-- Campaign details table -->\n      <div class=\"card\">\n        <div class=\"card-head\">\n          <div class=\"card-title\">\n            <span>Кампании и источники</span>\n          </div>\n        </div>\n        <table>\n          <thead>\n            <tr>\n              <th>Кампания</th>\n              <th>Соцсеть</th>\n              <th>Визиты</th>\n              <th>Клики</th>\n              <th>CTR</th>\n            </tr>\n          </thead>\n          <tbody id=\"table-campaigns\">\n            <tr><td colspan=\"5\" style=\"text-align:center;color:var(--text-muted);\">Нет данных по кампаниям</td></tr>\n          </tbody>\n        </table>\n      </div>\n    </div>\n\n    <!-- 3. BLOG VIEW -->\n    <div id=\"blog-view\" style=\"display:none;\">\n      <div class=\"card\">\n        <div class=\"card-head\">\n          <div class=\"card-title\">\n            <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M4 19.5A2.5 2.5 0 0 1 6.5 17H20\"/><path d=\"M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z\"/></svg>\n            <span>Запланированные публикации статей (<span id=\"blog-count\">0</span>)</span>\n          </div>\n          <div style=\"display:flex; gap:8px;\">\n            <button class=\"btn-action\" id=\"reset-blog-btn\" style=\"color:var(--danger); border-color:#fecaca;\">Сбросить</button>\n            <button class=\"btn-action\" id=\"refresh-blog-btn\">Обновить</button>\n          </div>\n        </div>\n        <div id=\"blog-articles-container\" style=\"display:grid; gap:12px;\">\n          <div style=\"color:var(--text-muted);text-align:center;padding:20px;\">Загрузка...</div>\n        </div>\n      </div>\n    </div>\n\n        \n    <!-- 4. USERS MANAGEMENT VIEW -->\n    <div id=\"users-view\" style=\"display:none;\">\n      <div class=\"card\" style=\"margin-bottom: 22px;\">\n        <div class=\"card-head\">\n          <div class=\"card-title\">\n            <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\"><path d=\"M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2\"/><circle cx=\"9\" cy=\"7\" r=\"4\"/><path d=\"M23 21v-2a4 4 0 0 0-3-3.87\"/><path d=\"M16 3.13a4 4 0 0 1 0 7.75\"/></svg>\n            <span>Пользователи и Премиум-доступ (<span id=\"users-count\">0</span>)</span>\n          </div>\n          <button class=\"btn-action\" id=\"refresh-users-btn\">Обновить</button>\n        </div>\n        <div style=\"overflow-x:auto;\">\n          <table>\n            <thead>\n              <tr>\n                <th>Пользователь</th>\n                <th>Провайдер</th>\n                <th>Статус</th>\n                <th>Действует до</th>\n                <th>Последний вход</th>\n                <th>Версия</th>\n                <th>Действия</th>\n              </tr>\n            </thead>\n            <tbody id=\"table-users\">\n              <tr><td colspan=\"7\" style=\"text-align:center;color:var(--text-muted);padding:24px;\">Загрузка...</td></tr>\n            </tbody>\n          </table>\n        </div>\n      </div>\n    </div>\n\n    <!-- 5. AI MANAGEMENT VIEW -->\n    <div id=\"ai-view\" style=\"display:none;\">\n      <!-- AI KPI Cards -->\n      <div class=\"kpi-grid\">\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Всего запросов к ИИ</span>\n          </div>\n          <div class=\"kpi-value\" id=\"ai-m-total\">0</div>\n          <div class=\"kpi-footer\">\n            <span>Сегодня: <b id=\"ai-m-today\" style=\"color:var(--text);font-weight:700;\">0</b></span>\n          </div>\n        </div>\n\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Расходы на ИИ</span>\n            <span class=\"kpi-badge badge-green\" id=\"ai-m-cost-rub\">~0.00 ₽</span>\n          </div>\n          <div class=\"kpi-value\" id=\"ai-m-cost-usd\">$0.00000</div>\n          <div class=\"kpi-footer\">\n            <span>По тарифам Google Gemini</span>\n          </div>\n        </div>\n\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Использовано токенов</span>\n            <span class=\"kpi-badge badge-blue\" id=\"ai-m-tokens-total\">0</span>\n          </div>\n          <div class=\"kpi-value\" id=\"ai-m-tokens-k\">0k</div>\n          <div class=\"kpi-footer\">\n            <span>Вход: <b id=\"ai-m-tokens-prompt\">0</b> · Выход: <b id=\"ai-m-tokens-cand\">0</b></span>\n          </div>\n        </div>\n\n        <div class=\"kpi-card\">\n          <div class=\"kpi-head\">\n            <span class=\"kpi-label\">Активная модель</span>\n            <span class=\"kpi-badge badge-green\">АКТИВНА</span>\n          </div>\n          <div class=\"kpi-value\" style=\"font-size:18px;\" id=\"ai-m-model\">Gemini 3.6 Flash</div>\n          <div class=\"kpi-footer\">\n            <span>Статус: <b style=\"color:#2BC280;\">Подключено (API)</b></span>\n          </div>\n        </div>\n      </div>\n\n      <!-- AI Model Selector Card -->\n      <div class=\"card\" style=\"margin-bottom: 22px;\">\n        <div class=\"card-head\">\n          <div class=\"card-title\">\n            <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\"><rect x=\"3\" y=\"11\" width=\"18\" height=\"10\" rx=\"2\"/><circle cx=\"12\" cy=\"5\" r=\"2\"/><path d=\"M12 7v4\"/></svg>\n            <span>Выбор и настройка модели искусственного интеллекта</span>\n          </div>\n          <button class=\"btn-action btn-primary\" id=\"save-ai-model-btn\">\n            <svg viewBox=\"0 0 24 24\" width=\"15\" height=\"15\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\"><path d=\"M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z\"/><polyline points=\"17 21 17 13 7 13 7 21\"/><polyline points=\"7 3 7 8 15 8\"/></svg>\n            <span>Применить модель</span>\n          </button>\n        </div>\n        <p style=\"font-size:13px; color:var(--text-muted); margin-bottom:16px; line-height:1.5;\">\n          Если текущая модель отвечает медленно или испытывает сбои, вы можете мгновенно переключиться на резервную модель. Настройка применяется сразу для всех пользователей приложения без пересборки.\n        </p>\n\n        <div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap:16px;\">\n          <div>\n            <label class=\"form-label\" style=\"margin-bottom:6px;\">Основная модель генерации</label>\n            <select id=\"ai-model-select\" class=\"sidebar-select\" style=\"padding:10px 12px; font-size:13.5px; font-weight:600;\">\n              <option value=\"gemini-3.6-flash\">Gemini 3.6 Flash (Хит, супер-быстрый — $0.10/1M)</option>\n              <option value=\"gemini-2.5-flash\">Gemini 2.5 Flash ($0.10/1M)</option>\n              <option value=\"gemini-1.5-flash\">Gemini 1.5 Flash (Эконом — $0.075/1M)</option>\n              <option value=\"gemini-2.5-pro\">Gemini 2.5 Pro (Глубокое мышление — $1.25/1M)</option>\n            </select>\n          </div>\n          <div style=\"background:#EFF0F4; border:none; border-radius:12px; padding:14px 18px; display:flex; flex-direction:column; justify-content:center;\">\n            <div style=\"font-size:12px; font-weight:700; color:var(--text); margin-bottom:4px;\">Тарификация Google AI Studio</div>\n            <div style=\"font-size:12px; color:var(--text-muted); line-height:1.4;\">Первые 15 запросов в минуту бесплатны навсегда. Далее от $0.10 за 1 миллион токенов.</div>\n          </div>\n        </div>\n      </div>\n\n      <!-- Live Playground / Tester -->\n      <div class=\"card\">\n        <div class=\"card-head\">\n          <div class=\"card-title\">\n            <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\"><path d=\"M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z\"/></svg>\n            <span>Тестирование ИИ в реальном времени (Live Playground)</span>\n          </div>\n        </div>\n        <div style=\"display:flex; gap:10px; margin-bottom:14px;\">\n          <input type=\"text\" id=\"ai-test-prompt\" class=\"form-input\" placeholder=\"Введите вопрос для проверки ИИ...\" value=\"Разрешен ли разворот на пешеходном переходе?\" style=\"font-size:13.5px; width:100%;\">\n          <button class=\"btn-action btn-primary\" id=\"ai-test-send-btn\" style=\"flex-shrink:0;\">Отправить</button>\n        </div>\n        <div id=\"ai-test-result-box\" style=\"background:#EFF0F4; border:none; border-radius:12px; padding:16px; font-size:13.5px; line-height:1.55; color:var(--text); min-height:80px; white-space:pre-wrap;\">Здесь отобразится ответ нейросети...</div>\n      </div>\n    </div>\n<div id=\"threads-view\" style=\"display:none;\">\n      <div class=\"card\">\n        <div class=\"card-head\">\n          <div class=\"card-title\">\n            <svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z\"/></svg>\n            <span>Очередь постов в Threads</span>\n          </div>\n          <button class=\"btn-action\" id=\"refresh-threads-btn\">Обновить</button>\n        </div>\n        <div id=\"threads-queue-container\" style=\"display:grid; gap:14px;\">\n          <div style=\"color:var(--text-muted);text-align:center;padding:20px;\">Загрузка очереди...</div>\n        </div>\n      </div>\n    </div>\n\n  </main>\n</div>\n";

const ADMIN_CLIENT_JS = "\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 State \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nlet currentFeature = 'analytics';\nlet currentDays = 7;\nlet currentApp = 'all'; // 'all' | 'ru' | 'rs'\nlet cachedBlogArticles = [];\n\nlet chartInstalls = null;\nlet chartTargets = null;\nlet chartWebFunnel = null;\nlet chartSources = null;\n\n// Brand SVG Icons\nvar BRAND_SVGS = window.BRAND_SVGS || {\n  google: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" style=\"flex-shrink:0;\"><path fill=\"#4285F4\" d=\"M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z\"/><path fill=\"#34A853\" d=\"M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z\"/><path fill=\"#FBBC05\" d=\"M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z\"/><path fill=\"#EA4335\" d=\"M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z\"/></svg>',\n  gplay: '<svg viewBox=\"0 0 512 512\" width=\"14\" height=\"14\" style=\"flex-shrink:0;\"><path fill=\"#4285F4\" d=\"M82.2 28.1C73.8 37 69 49.9 69 65.8v380.4c0 15.9 4.8 28.8 13.2 37.7l1.9 1.8 214.3-214.3v-5L84.1 26.3l-1.9 1.8z\"/><path fill=\"#FFBA00\" d=\"M369.3 328.7l-70.9-70.9v-5l70.9-70.9 2 1.1 84.1 47.8c24 13.6 24 35.9 0 49.5l-84.1 47.8-2 1.1z\"/><path fill=\"#FF3A44\" d=\"M298.4 257.8L82.2 474c7.9 8.4 21 9.4 35.7 1.1l253.4-144-72.9-73.3z\"/><path fill=\"#00E676\" d=\"M298.4 252.8l72.9-73.3L117.9 35.5C103.2 27.2 90.1 28.2 82.2 36.6L298.4 252.8z\"/></svg>',\n  rustore: '<svg viewBox=\"0 0 100 100\" width=\"14\" height=\"14\" style=\"flex-shrink:0;\"><path d=\"M57.8 61.6C55.1 61 53.2 58.5 53.2 55.8V23.2c0-3.1 3-5.4 6.1-4.7L78.6 23.4c2.7.7 4.6 3.1 4.6 5.8v32.6c0 3.1-3 5.4-6.1 4.7L57.8 61.6zM21.4 76.6C18.7 76 16.8 73.5 16.8 70.8V38.2c0-3.1 3-5.4 6.1-4.7L42.2 38.4c2.7.7 4.6 3.1 4.6 5.8v32.6c0 3.1-3 5.4-6.1 4.7L21.4 76.6z\" fill=\"#0077ff\"/></svg>',\n  appstore: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"#0284c7\" style=\"flex-shrink:0;\"><path d=\"M18.7 19.5c-.8 1.2-1.7 2.4-3 2.4-1.4 0-1.8-.8-3.4-.8-1.6 0-2.1.8-3.4.8-1.3 0-2.3-1.3-3.1-2.5C4.2 17 3 13.6 3 10.4c0-5.1 3.3-7.8 6.5-7.8 1.7 0 3.3 1.2 4.3 1.2 1 0 2.9-1.5 4.9-1.3.8 0 3.2.3 4.7 2.5-3.9 2.3-3.3 7.5.7 9.1-.8 2-1.9 4-3.4 5.4zM15.9 2.6c.8-1 1.3-2.3 1.2-3.6-1.1.1-2.5.7-3.3 1.7-.7.8-1.4 2.2-1.2 3.5 1.3.1 2.5-.6 3.3-1.6z\"/></svg>',\n  web: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"none\" stroke=\"#8b5cf6\" stroke-width=\"2\" style=\"flex-shrink:0;\"><circle cx=\"12\" cy=\"12\" r=\"10\"/><line x1=\"2\" y1=\"12\" x2=\"22\" y2=\"12\"/><path d=\"M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1 4-10z\"/></svg>',\n  youtube: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"#ef4444\" style=\"flex-shrink:0;\"><path d=\"M23.5 6.2a3 3 0 0 0-2.1-2.1C19.5 3.5 12 3.5 12 3.5s-7.5 0-9.4.5A3 3 0 0 0 .5 6.2 31.8 31.8 0 0 0 0 12a31.8 31.8 0 0 0 .5 5.8 3 3 0 0 0 2.1 2.1c1.9.5 9.4.5 9.4.5s7.5 0 9.4-.5a3 3 0 0 0 2.1-2.1A31.8 31.8 0 0 0 24 12a31.8 31.8 0 0 0-.5-5.8zM9.5 15.6V8.4l6.3 3.6-6.3 3.6z\"/></svg>',\n  instagram: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"#ec4899\" style=\"flex-shrink:0;\"><path d=\"M12 2.2c3.2 0 3.6 0 4.9.1 3.3.1 4.8 1.7 4.9 4.9.1 1.3.1 1.7.1 4.8s0 3.6-.1 4.9c-.1 3.2-1.7 4.8-4.9 4.9-1.3.1-1.7.1-4.9.1s-3.6 0-4.9-.1c-3.2-.1-4.8-1.7-4.9-4.9-.1-1.3-.1-1.7-.1-4.9s0-3.6.1-4.9c.1-3.2 1.7-4.8 4.9-4.9 1.3-.1 1.7-.1 4.9-.1zm0-2.2C8.7 0 8.3 0 7 .1 2.7.3.3 2.7.1 7 0 8.3 0 8.7 0 12s0 3.7.1 5c.2 4.3 2.6 6.7 6.9 6.9 1.3.1 1.7.1 5 .1s3.7 0 5-.1c4.3-.2 6.7-2.6 6.9-6.9.1-1.3.1-1.7.1-5s0-3.7-.1-5C23.8 2.7 21.4.3 17.1.1 15.8 0 15.4 0 12 0zm0 5.8a6.2 6.2 0 1 0 0 12.4 6.2 6.2 0 0 0 0-12.4zm0 10.2a4 4 0 1 1 0-8 4 4 0 0 1 0 8zm6.4-11.8a1.4 1.4 0 1 0 0 2.8 1.4 1.4 0 0 0 0-2.8z\"/></svg>',\n  tiktok: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" style=\"flex-shrink:0;\"><path fill=\"#06b6d4\" d=\"M12.5.02c1.31-.02 2.61-.01 3.91-.02.08 1.53.63 3.09 1.75 4.17 1.12 1.11 2.7 1.62 4.24 1.79v4.03c-1.44-.05-2.89-.35-4.2-.97-.57-.26-1.1-.59-1.62-.93-.01 2.92.01 5.84-.02 8.75-.08 1.4-.54 2.79-1.35 3.94-1.31 1.92-3.58 3.17-5.91 3.21-1.43.08-2.86-.31-4.08-1.03-2.02-1.19-3.44-3.37-3.65-5.71-.02-.5-.03-1-.01-1.49.18-1.9 1.12-3.72 2.58-4.96 1.66-1.44 3.98-2.13 6.15-1.72.02 1.48-.04 2.96-.04 4.44-.99-.32-2.15-.23-3.02.37-.63.41-1.11 1.04-1.36 1.75-.21.51-.15 1.07-.14 1.61.24 1.64 1.82 3.02 3.5 2.87 1.12-.01 2.19-.66 2.77-1.61.19-.33.4-.67.41-1.06.1-1.79.06-3.57.07-5.36.01-4.03-.01-8.05.02-12.07z\"/><path fill=\"#ef4444\" d=\"M13.4.62c1.31-.02 2.61-.01 3.91-.02.08 1.53.63 3.09 1.75 4.17 1.12 1.11 2.7 1.62 4.24 1.79v4.03c-1.44-.05-2.89-.35-4.2-.97-.57-.26-1.1-.59-1.62-.93-.01 2.92.01 5.84-.02 8.75-.08 1.4-.54 2.79-1.35 3.94-1.31 1.92-3.58 3.17-5.91 3.21-1.43.08-2.86-.31-4.08-1.03-2.02-1.19-3.44-3.37-3.65-5.71-.02-.5-.03-1-.01-1.49.18-1.9 1.12-3.72 2.58-4.96 1.66-1.44 3.98-2.13 6.15-1.72.02 1.48-.04 2.96-.04 4.44-.99-.32-2.15-.23-3.02.37-.63.41-1.11 1.04-1.36 1.75-.21.51-.15 1.07-.14 1.61.24 1.64 1.82 3.02 3.5 2.87 1.12-.01 2.19-.66 2.77-1.61.19-.33.4-.67.41-1.06.1-1.79.06-3.57.07-5.36.01-4.03-.01-8.05.02-12.07z\"/><path fill=\"#0f172a\" d=\"M12.95.32c1.31-.02 2.61-.01 3.91-.02.08 1.53.63 3.09 1.75 4.17 1.12 1.11 2.7 1.62 4.24 1.79v4.03c-1.44-.05-2.89-.35-4.2-.97-.57-.26-1.1-.59-1.62-.93-.01 2.92.01 5.84-.02 8.75-.08 1.4-.54 2.79-1.35 3.94-1.31 1.92-3.58 3.17-5.91 3.21-1.43.08-2.86-.31-4.08-1.03-2.02-1.19-3.44-3.37-3.65-5.71-.02-.5-.03-1-.01-1.49.18-1.9 1.12-3.72 2.58-4.96 1.66-1.44 3.98-2.13 6.15-1.72.02 1.48-.04 2.96-.04 4.44-.99-.32-2.15-.23-3.02.37-.63.41-1.11 1.04-1.36 1.75-.21.51-.15 1.07-.14 1.61.24 1.64 1.82 3.02 3.5 2.87 1.12-.01 2.19-.66 2.77-1.61.19-.33.4-.67.41-1.06.1-1.79.06-3.57.07-5.36.01-4.03-.01-8.05.02-12.07z\"/></svg>',\n  telegram: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"#229ed9\" style=\"flex-shrink:0;\"><path d=\"M12 0C5.4 0 0 5.4 0 12s5.4 12 12 12 12-5.4 12-12S18.6 0 12 0zm5.9 8.2l-2 9.3c-.1.7-.5.8-1.1.5l-3-2.2-1.4 1.4c-.2.2-.3.3-.6.3l.2-3.1 5.6-5c.2-.2-.1-.3-.4-.1l-6.9 4.3-3-.9c-.6-.2-.7-.6.1-1l11.6-4.5c.5-.2 1 .1.8.9z\"/></svg>',\n  vk: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"#0077ff\" style=\"flex-shrink:0;\"><path d=\"M15.7 0H8.3C3 0 0 3 0 8.3v7.4C0 21 3 24 8.3 24h7.4c5.3 0 8.3-3 8.3-8.3V8.3C24 3 21 0 15.7 0zm3.7 17h-1.6c-.6 0-.8-.5-1.9-1.6-1-1-1.5-1.2-1.7-1.2-.4 0-.5.1-.5.6v1.5c0 .4-.1.7-1.2.7-1.8 0-3.7-1.1-5.1-3.1C5.3 12.5 4.7 10.3 4.7 9.8c0-.2.1-.5.6-.5h1.6c.5 0 .6.2.8.7.9 2.5 2.3 4.7 2.9 4.7.2 0 .3-.1.3-.7V11.4c-.1-1.2-.7-1.3-.7-1.7 0-.2.2-.4.4-.4h2.6c.4 0 .5.2.5.6v3.5c0 .4.2.5.3.5.2 0 .4-.1.8-.6 1.3-1.5 2.2-3.7 2.2-3.7.1-.3.3-.5.8-.5h1.6c.5 0 .6.3.5.6-.2 1-2.3 4-2.4 4.1-.3.4-.3.6 0 1 .3.3.1.3 1.6 1.8 1.1 1.1 2 2.1 2.2 2.5.2.4-.1.6-.6.6z\"/></svg>',\n  yandex: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"#f59e0b\" style=\"flex-shrink:0;\"><path d=\"M12 0C5.373 0 0 5.373 0 12s5.373 12 12 12 12-5.373 12-12S18.627 0 12 0zm3.627 18.707h-2.52L9.27 13.067l-1.36 1.48v4.16H5.733V5.293h2.177v7.507l4.987-7.507h2.64l-4.52 6.547 4.61 6.867z\"/></svg>',\n  direct: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"none\" stroke=\"#64748b\" stroke-width=\"2\" style=\"flex-shrink:0;\"><circle cx=\"12\" cy=\"12\" r=\"10\"/><line x1=\"2\" y1=\"12\" x2=\"22\" y2=\"12\"/><path d=\"M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1 4-10z\"/></svg>',\n  other: '<svg viewBox=\"0 0 24 24\" width=\"14\" height=\"14\" fill=\"none\" stroke=\"#64748b\" stroke-width=\"2\" style=\"flex-shrink:0;\"><circle cx=\"12\" cy=\"12\" r=\"10\"/><path d=\"M12 8v8M8 12h8\"/></svg>'\n};\n\n// Brand configuration maps\nconst STORE_CONFIG = {\n  appstore: { name: 'App Store', color: '#0284c7', icon: BRAND_SVGS.appstore },\n  gplay: { name: 'Google Play', color: '#10b981', icon: BRAND_SVGS.gplay },\n  rustore: { name: 'RuStore', color: '#0077ff', icon: BRAND_SVGS.rustore },\n  web: { name: '\u0412\u0435\u0431-\u0432\u0435\u0440\u0441\u0438\u044f', color: '#8b5cf6', icon: BRAND_SVGS.web }\n};\n\nconst SOURCE_CONFIG = {\n  youtube: { name: 'YouTube', color: '#ef4444', icon: BRAND_SVGS.youtube },\n  instagram: { name: 'Instagram', color: '#ec4899', icon: BRAND_SVGS.instagram },\n  tiktok: { name: 'TikTok', color: '#06b6d4', icon: BRAND_SVGS.tiktok },\n  telegram: { name: 'Telegram', color: '#229ed9', icon: BRAND_SVGS.telegram },\n  vk: { name: '\u0412\u041a\u043e\u043d\u0442\u0430\u043a\u0442\u0435', color: '#0077ff', icon: BRAND_SVGS.vk },\n  yandex: { name: '\u042f\u043d\u0434\u0435\u043a\u0441', color: '#f59e0b', icon: BRAND_SVGS.yandex },\n  direct: { name: '\u041f\u0440\u044f\u043c\u043e\u0439 \u043f\u0435\u0440\u0435\u0445\u043e\u0434', color: '#64748b', icon: BRAND_SVGS.direct },\n  organic_gplay: { name: 'Google Play', color: '#10b981', icon: BRAND_SVGS.gplay },\n  organic_rustore: { name: 'RuStore', color: '#0077ff', icon: BRAND_SVGS.rustore },\n  organic_appstore: { name: 'App Store', color: '#0284c7', icon: BRAND_SVGS.appstore },\n  other: { name: '\u041f\u0440\u043e\u0447\u0435\u0435', color: '#94a3b8', icon: BRAND_SVGS.other }\n};\n\nfunction normalizeStore(raw) {\n  const s = String(raw || '').toLowerCase().trim();\n  if (s.includes('rustore') || s.includes('vk.store')) return 'rustore';\n  if (s.includes('gplay') || s.includes('google') || s.includes('vending') || s.includes('android')) return 'gplay';\n  if (s.includes('appstore') || s.includes('apple') || s.includes('ios')) return 'appstore';\n  if (s.includes('web')) return 'web';\n  return null;\n}\n\nfunction normalizeSource(raw) {\n  const s = String(raw || '').toLowerCase().trim();\n  if (s === 'yt' || s.includes('youtube')) return 'youtube';\n  if (s === 'ig' || s.includes('instagram')) return 'instagram';\n  if (s === 'tt' || s.includes('tiktok')) return 'tiktok';\n  if (s === 'tg' || s.includes('telegram')) return 'telegram';\n  if (s === 'vk' || s.includes('vkontakte')) return 'vk';\n  if (s.includes('yandex') || s.includes('ya.ru')) return 'yandex';\n  if (s.includes('rustore')) return 'organic_rustore';\n  if (s.includes('google play') || s.includes('gplay') || s.includes('vending')) return 'organic_gplay';\n  if (s.includes('app store') || s.includes('apple')) return 'organic_appstore';\n  if (s.includes('galaxy') || s.includes('samsung')) return 'organic_gplay';\n  if (s === 'google' || s.includes('google.') || s.includes('google_search')) return 'google';\n  if (s === 'direct' || !s) return 'direct';\n  return 'other';\n}\n\nfunction formatEventTime(isoString) {\n  if (!isoString) return '-';\n  try {\n    const d = new Date(isoString);\n    if (isNaN(d.getTime())) return isoString;\n    return new Intl.DateTimeFormat('ru-RU', {\n      day: '2-digit',\n      month: '2-digit',\n      hour: '2-digit',\n      minute: '2-digit',\n      second: '2-digit',\n      timeZone: 'Europe/Moscow'\n    }).format(d).replace(',', '');\n  } catch (_) {\n    return isoString;\n  }\n}\n\nfunction getCountryFlag(code) {\n  if (!code || typeof code !== 'string') return '\ud83c\udf10';\n  const c = code.trim().toUpperCase();\n  if (c === 'RU') return '\ud83c\uddf7\ud83c\uddfa';\n  if (c === 'RS') return '\ud83c\uddf7\ud83c\uddf8';\n  if (c === 'BY') return '\ud83c\udde7\ud83c\uddfe';\n  if (c === 'KZ') return '\ud83c\uddf0\ud83c\uddff';\n  if (c === 'UA') return '\ud83c\uddfa\ud83c\udde6';\n  if (c === 'US') return '\ud83c\uddfa\ud83c\uddf8';\n  if (c.length === 2) {\n    const codePoints = c.split('').map(char => 127397 + char.charCodeAt(0));\n    return String.fromCodePoint(...codePoints);\n  }\n  return '\ud83c\udf10';\n}\n\nfunction formatCountryBadge(code) {\n  const c = String(code || 'RU').toUpperCase();\n  const flag = getCountryFlag(c);\n  return '<span class=\"tag-badge\" style=\"display:inline-flex;align-items:center;gap:5px;font-size:11.5px;font-weight:600;\"><span style=\"font-size:13px;line-height:1;\">' + flag + '</span> ' + c + '</span>';\n}\n\nfunction formatBrandBadge(srcRaw) {\n  const key = normalizeSource(srcRaw);\n  const conf = SOURCE_CONFIG[key] || { name: srcRaw || '\u041f\u0440\u044f\u043c\u043e\u0439', color: '#64748b', icon: BRAND_SVGS.other };\n  return '<span style=\"display:inline-flex;align-items:center;gap:7px;font-weight:600;white-space:nowrap;color:var(--text);\">'\n    + conf.icon\n    + '<span>' + conf.name + '</span>'\n    + '</span>';\n}\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 Sidebar Navigation \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\n\nconst VIEW_TITLES = {\n  analytics: '\u0410\u043d\u0430\u043b\u0438\u0442\u0438\u043a\u0430 \u043f\u0440\u043e\u0434\u0443\u043a\u0442\u0430',\n  links: '\u0413\u0435\u043d\u0435\u0440\u0430\u0442\u043e\u0440 \u0441\u0441\u044b\u043b\u043e\u043a \u0438 \u043a\u0430\u043c\u043f\u0430\u043d\u0438\u0438',\n  blog: '\u0421\u0442\u0430\u0442\u044c\u0438 \u0431\u043b\u043e\u0433\u0430',\n  users: '\u041f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u0438 \u0438 \u041f\u0440\u0435\u043c\u0438\u0443\u043c-\u0434\u043e\u0441\u0442\u0443\u043f',\n  ai: '\u0423\u043f\u0440\u0430\u0432\u043b\u0435\u043d\u0438\u0435 \u0438\u0441\u043a\u0443\u0441\u0441\u0442\u0432\u0435\u043d\u043d\u044b\u043c \u0438\u043d\u0442\u0435\u043b\u043b\u0435\u043a\u0442\u043e\u043c',\n  threads: 'Threads \u0430\u0432\u0442\u043e\u043f\u043e\u0441\u0442\u0435\u0440'\n};\n\ndocument.querySelectorAll('.sidebar-menu .nav-item').forEach(btn => {\n  btn.addEventListener('click', () => {\n    document.querySelectorAll('.sidebar-menu .nav-item').forEach(b => b.classList.remove('active'));\n    btn.classList.add('active');\n    currentFeature = btn.dataset.feature;\n    \n    document.getElementById('current-view-title').innerText = VIEW_TITLES[currentFeature] || '\u041f\u0430\u043d\u0435\u043b\u044c \u0443\u043f\u0440\u0430\u0432\u043b\u0435\u043d\u0438\u044f';\n\n    // Show period selector ONLY on Analytics tab\n    const topPeriodActions = document.getElementById('top-period-actions');\n    if (topPeriodActions) {\n      topPeriodActions.style.display = (currentFeature === 'analytics') ? 'flex' : 'none';\n    }\n\n    const allViews = ['analytics-view', 'links-view', 'blog-view', 'threads-view', 'users-view', 'ai-view'];\n    allViews.forEach(vid => {\n      const el = document.getElementById(vid);\n      if (el) {\n        el.style.display = (vid === currentFeature + '-view') ? 'block' : 'none';\n      }\n    });\n\n    if (currentFeature === 'analytics') checkAuthAndLoad();\n    else if (currentFeature === 'links') { checkAuthAndLoad(); updateGeneratedLink(); }\n    else if (currentFeature === 'blog') loadBlogArticles();\n    else if (currentFeature === 'threads') loadThreadsQueue();\n    else if (currentFeature === 'users') loadUsersList();\n    else if (currentFeature === 'ai') loadAiStats();\n  });\n});\n\n// App / Project Selector\ndocument.getElementById('sidebar-app-select').addEventListener('change', (e) => {\n  currentApp = e.target.value;\n  checkAuthAndLoad();\n});\n\n// Period Selector\ndocument.querySelectorAll('#period-buttons button').forEach(btn => {\n  btn.addEventListener('click', () => {\n    document.querySelectorAll('#period-buttons button').forEach(b => b.classList.remove('active'));\n    btn.classList.add('active');\n    currentDays = parseInt(btn.dataset.days, 10);\n    checkAuthAndLoad();\n  });\n});\n\ndocument.getElementById('refresh-btn').addEventListener('click', checkAuthAndLoad);\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 Auth \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nasync function checkAuthAndLoad() {\n  try {\n    const r = await fetch('/api/admin/stats?days=' + currentDays + '&app=' + currentApp);\n    if (r.status === 401 || r.status === 403) {\n      document.getElementById('login-overlay').style.display = 'flex';\n      document.getElementById('app').style.display = 'none';\n      return;\n    }\n    if (!r.ok) return;\n    const data = await r.json();\n    document.getElementById('login-overlay').style.display = 'none';\n    document.getElementById('app').style.display = 'flex';\n    renderDashboard(data);\n  } catch (err) {\n    console.error('checkAuthAndLoad error:', err);\n  }\n}\n\nasync function handleLoginSubmit() {\n  const pwd = (document.getElementById('login-pwd').value || '').trim();\n  const errDiv = document.getElementById('login-err');\n  errDiv.style.display = 'none';\n  if (!pwd) {\n    errDiv.style.display = 'block';\n    return;\n  }\n  try {\n    const r = await fetch('/api/admin/login', {\n      method: 'POST',\n      headers: { 'content-type': 'application/json' },\n      body: JSON.stringify({ password: pwd })\n    });\n    if (!r.ok) {\n      errDiv.style.display = 'block';\n      return;\n    }\n    document.getElementById('login-overlay').style.display = 'none';\n    document.getElementById('app').style.display = 'flex';\n    checkAuthAndLoad();\n  } catch (_) {\n    errDiv.style.display = 'block';\n  }\n}\n\ndocument.getElementById('login-submit-btn').addEventListener('click', handleLoginSubmit);\ndocument.getElementById('login-pwd').addEventListener('keydown', (e) => {\n  if (e.key === 'Enter') handleLoginSubmit();\n});\n\ndocument.getElementById('logout-btn').addEventListener('click', async () => {\n  await fetch('/api/admin/logout', { method: 'POST' });\n  location.reload();\n});\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 Dashboard Analytics Rendering \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nfunction renderDashboard(data) {\n  // 1. KPI Cards\n  document.getElementById('m-installs').innerText = (data.totals.installs || 0).toLocaleString();\n  document.getElementById('m-grand').innerText = (data.totals.grandTotal || 0).toLocaleString();\n  document.getElementById('m-views').innerText = (data.totals.views || 0).toLocaleString();\n  document.getElementById('m-clicks').innerText = (data.totals.clicks || 0).toLocaleString();\n  \n  // Real Landing CR = Clicks / Views\n  const views = data.totals.views || 0;\n  const clicks = data.totals.clicks || 0;\n  const landingCr = views > 0 ? ((clicks / views) * 100).toFixed(1) : '0.0';\n  document.getElementById('m-ctr').innerText = 'CTR: ' + landingCr + '%';\n  document.getElementById('m-cr').innerText = landingCr + '%';\n\n  const labels = data.timeline.map(t => {\n    const p = t.date.split('-');\n    return p[2] + '.' + p[1];\n  });\n\n  // 2. Chart: App Installs Growth (Line with soft emerald gradient, NO LEGEND)\n  const ctxInstalls = document.getElementById('chart-installs').getContext('2d');\n  const gradInstalls = ctxInstalls.createLinearGradient(0, 0, 0, 240);\n  gradInstalls.addColorStop(0, 'rgba(16, 185, 129, 0.18)');\n  gradInstalls.addColorStop(1, 'rgba(16, 185, 129, 0.0)');\n\n  if (chartInstalls) chartInstalls.destroy();\n  chartInstalls = new Chart(ctxInstalls, {\n    type: 'line',\n    data: {\n      labels,\n      datasets: [{\n        label: '\u0423\u0441\u0442\u0430\u043d\u043e\u0432\u043a\u0438 \u043f\u0440\u0438\u043b\u043e\u0436\u0435\u043d\u0438\u044f',\n        data: data.timeline.map(t => t.installs),\n        borderColor: '#10b981',\n        backgroundColor: gradInstalls,\n        borderWidth: 2.5,\n        tension: 0.3,\n        fill: true,\n        pointRadius: 3.5,\n        pointHoverRadius: 6,\n        pointBackgroundColor: '#10b981'\n      }]\n    },\n    options: getChartOptions(false)\n  });\n\n  // 3. Chart: Platforms & Stores (Filtered & Mapped to Official Brand Colors)\n  const storeAgg = {};\n  (data.targets || []).forEach(t => {\n    const key = normalizeStore(t.name);\n    if (key) {\n      storeAgg[key] = (storeAgg[key] || 0) + (t.clicks || 0);\n    }\n  });\n\n  const storeKeys = Object.keys(storeAgg).length ? Object.keys(storeAgg) : ['appstore', 'gplay', 'rustore'];\n  const storeLabels = storeKeys.map(k => STORE_CONFIG[k] ? STORE_CONFIG[k].name : k);\n  const storeValues = storeKeys.map(k => storeAgg[k] || 0);\n  const storeColors = storeKeys.map(k => STORE_CONFIG[k] ? STORE_CONFIG[k].color : '#64748b');\n\n  const ctxTargets = document.getElementById('chart-targets').getContext('2d');\n  if (chartTargets) chartTargets.destroy();\n  chartTargets = new Chart(ctxTargets, {\n    type: 'doughnut',\n    data: {\n      labels: storeLabels,\n      datasets: [{\n        data: storeValues.some(v => v > 0) ? storeValues : [1, 1, 1],\n        backgroundColor: storeColors,\n        borderWidth: 2,\n        borderColor: '#ffffff',\n        hoverOffset: 4\n      }]\n    },\n    options: getDoughnutOptions()\n  });\n\n  // 4. Chart: Web Marketing Funnel (Views vs Clicks)\n  const ctxWeb = document.getElementById('chart-web-funnel').getContext('2d');\n  const gradViews = ctxWeb.createLinearGradient(0, 0, 0, 240);\n  gradViews.addColorStop(0, 'rgba(2, 132, 199, 0.15)');\n  gradViews.addColorStop(1, 'rgba(2, 132, 199, 0.0)');\n\n  if (chartWebFunnel) chartWebFunnel.destroy();\n  chartWebFunnel = new Chart(ctxWeb, {\n    type: 'line',\n    data: {\n      labels,\n      datasets: [\n        {\n          label: '\u0412\u0438\u0437\u0438\u0442\u044b \u043b\u0435\u043d\u0434\u0438\u043d\u0433\u0430',\n          data: data.timeline.map(t => t.views),\n          borderColor: '#0284c7',\n          backgroundColor: gradViews,\n          borderWidth: 2,\n          tension: 0.3,\n          fill: true,\n          pointRadius: 3,\n          pointBackgroundColor: '#0284c7'\n        },\n        {\n          label: '\u041a\u043b\u0438\u043a\u0438 \u0432 \u0441\u0442\u043e\u0440\u044b',\n          data: data.timeline.map(t => t.clicks),\n          borderColor: '#ef4444',\n          backgroundColor: 'transparent',\n          borderWidth: 2,\n          tension: 0.3,\n          pointRadius: 3,\n          pointBackgroundColor: '#ef4444'\n        }\n      ]\n    },\n    options: getChartOptions(true)\n  });\n\n  // 5. Chart: Traffic Sources (Aggregated & Colored with Official Social Brand Colors)\n  const sourceAgg = {};\n  (data.sources || []).forEach(s => {\n    const key = normalizeSource(s.name);\n    const count = s.views || s.clicks || s.installs || 0;\n    if (count > 0) {\n      sourceAgg[key] = (sourceAgg[key] || 0) + count;\n    }\n  });\n\n  const sourceKeys = Object.keys(sourceAgg).length ? Object.keys(sourceAgg) : ['direct'];\n  const srcLabels = sourceKeys.map(k => SOURCE_CONFIG[k] ? SOURCE_CONFIG[k].name : k);\n  const srcValues = sourceKeys.map(k => sourceAgg[k] || 0);\n  const srcColors = sourceKeys.map(k => SOURCE_CONFIG[k] ? SOURCE_CONFIG[k].color : '#64748b');\n\n  const ctxSources = document.getElementById('chart-sources').getContext('2d');\n  if (chartSources) chartSources.destroy();\n  chartSources = new Chart(ctxSources, {\n    type: 'doughnut',\n    data: {\n      labels: srcLabels,\n      datasets: [{\n        data: srcValues.some(v => v > 0) ? srcValues : [1],\n        backgroundColor: srcColors,\n        borderWidth: 2,\n        borderColor: '#ffffff',\n        hoverOffset: 4\n      }]\n    },\n    options: getDoughnutOptions()\n  });\n\n  // 6. Table: Channels / Sources (Aggregated with Brand Logos)\n  const tbodySources = document.getElementById('table-sources');\n  const sourceGroups = {};\n  (data.sources || []).forEach(s => {\n    const key = normalizeSource(s.name);\n    if (!sourceGroups[key]) {\n      sourceGroups[key] = { name: s.name, views: 0, clicks: 0, installs: 0 };\n    }\n    sourceGroups[key].views += s.views || 0;\n    sourceGroups[key].clicks += s.clicks || 0;\n    sourceGroups[key].installs += s.installs || 0;\n  });\n\n  const sourceGroupList = Object.entries(sourceGroups).map(([k, d]) => {\n    const ctr = d.views > 0 ? ((d.clicks / d.views) * 100).toFixed(1) : '0.0';\n    return { key: k, ...d, ctr };\n  });\n  sourceGroupList.sort((a, b) => b.clicks - a.clicks || b.views - a.views || b.installs - a.installs);\n\n  if (!sourceGroupList.length) {\n    tbodySources.innerHTML = '<tr><td colspan=\"5\" style=\"text-align:center;color:var(--text-muted);\">\u041d\u0435\u0442 \u0434\u0430\u043d\u043d\u044b\u0445 \u0437\u0430 \u043f\u0435\u0440\u0438\u043e\u0434</td></tr>';\n  } else {\n    tbodySources.innerHTML = sourceGroupList.map(s => {\n      return '<tr>'\n        + '<td>' + formatBrandBadge(s.key) + '</td>'\n        + '<td>' + s.views + '</td>'\n        + '<td>' + s.clicks + '</td>'\n        + '<td><span class=\"tag-badge\">' + s.ctr + '%</span></td>'\n        + '<td><span style=\"color:#059669;font-weight:600;\">' + s.installs + '</span></td>'\n        + '</tr>';\n    }).join('');\n  }\n\n  // 7. Table: Campaigns\n  const tbodyCamp = document.getElementById('table-campaigns');\n  if (!data.campaigns || !data.campaigns.length) {\n    tbodyCamp.innerHTML = '<tr><td colspan=\"5\" style=\"text-align:center;color:var(--text-muted);\">\u041d\u0435\u0442 \u0434\u0430\u043d\u043d\u044b\u0445 \u043f\u043e \u043a\u0430\u043c\u043f\u0430\u043d\u0438\u044f\u043c</td></tr>';\n  } else {\n    tbodyCamp.innerHTML = data.campaigns.map(c => {\n      return '<tr>'\n        + '<td><span class=\"code-badge\">' + c.name + '</span></td>'\n        + '<td>' + formatBrandBadge(c.source) + '</td>'\n        + '<td>' + c.views + '</td>'\n        + '<td>' + c.clicks + '</td>'\n        + '<td><span class=\"tag-badge\">' + c.ctr + '%</span></td>'\n        + '</tr>';\n    }).join('');\n  }\n\n  // 8. Table: Live Feed (Clean Timestamps, Brand Logos & Flags)\n  const tbodyLive = document.getElementById('table-live');\n  const liveEvents = data.recent || data.recentEvents || [];\n  if (!liveEvents.length) {\n    tbodyLive.innerHTML = '<tr><td colspan=\"5\" style=\"text-align:center;color:var(--text-muted);\">\u041e\u0436\u0438\u0434\u0430\u043d\u0438\u0435 \u0441\u043e\u0431\u044b\u0442\u0438\u0439...</td></tr>';\n  } else {\n    tbodyLive.innerHTML = liveEvents.slice(0, 20).map(ev => {\n      const typeBadge = ev.type === 'install' \n        ? '<span class=\"kpi-badge badge-green\">\u0423\u0441\u0442\u0430\u043d\u043e\u0432\u043a\u0430</span>' \n        : ev.type === 'click' \n        ? '<span class=\"kpi-badge badge-blue\">\u041a\u043b\u0438\u043a \u0432 \u0441\u0442\u043e\u0440</span>' \n        : '<span class=\"tag-badge\">\u0412\u0438\u0437\u0438\u0442</span>';\n      \n      const formattedTime = formatEventTime(ev.time || ev.createdAt);\n      const brandBadge = formatBrandBadge(ev.source);\n      const countryBadge = formatCountryBadge(ev.country || 'RU');\n\n      return '<tr>'\n        + '<td style=\"color:var(--text-muted);font-family:monospace;font-size:11.5px;white-space:nowrap;\">' + formattedTime + '</td>'\n        + '<td>' + typeBadge + '</td>'\n        + '<td>' + brandBadge + '</td>'\n        + '<td>' + (ev.campaign ? '<span class=\"code-badge\">' + ev.campaign + '</span>' : '-') + '</td>'\n        + '<td>' + countryBadge + '</td>'\n        + '</tr>';\n    }).join('');\n  }\n}\n\nfunction getChartOptions(showLegend = true) {\n  return {\n    responsive: true,\n    maintainAspectRatio: false,\n    interaction: { mode: 'index', intersect: false },\n    plugins: {\n      legend: {\n        display: showLegend,\n        labels: { color: '#475569', boxWidth: 10, usePointStyle: true, font: { size: 11.5 } }\n      },\n      tooltip: {\n        backgroundColor: '#0f172a',\n        titleColor: '#ffffff',\n        bodyColor: '#cbd5e1',\n        borderColor: '#334155',\n        borderWidth: 1,\n        padding: 10,\n        cornerRadius: 8\n      }\n    },\n    scales: {\n      x: { grid: { color: 'rgba(0,0,0,0.04)' }, ticks: { color: '#64748b', font: { size: 11 } } },\n      y: { grid: { color: 'rgba(0,0,0,0.04)' }, ticks: { color: '#64748b', font: { size: 11 } }, beginAtZero: true }\n    }\n  };\n}\n\nfunction getDoughnutOptions() {\n  return {\n    responsive: true,\n    maintainAspectRatio: false,\n    plugins: {\n      legend: { position: 'bottom', labels: { color: '#475569', boxWidth: 10, usePointStyle: true, font: { size: 11 } } }\n    },\n    cutout: '72%'\n  };\n}\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 Link Generator Module \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nfunction updateGeneratedLink() {\n  const page = document.getElementById('gen-page').value;\n  const src = document.getElementById('gen-source').value;\n  const camp = document.getElementById('gen-camp').value.trim().replace(/\\s+/g, '_');\n  let refValue = src;\n  if (camp) refValue += '_' + camp;\n  const finalUrl = page + '?ref=' + encodeURIComponent(refValue);\n  document.getElementById('gen-output').innerText = finalUrl;\n}\n\ndocument.getElementById('gen-page').addEventListener('change', updateGeneratedLink);\ndocument.getElementById('gen-source').addEventListener('change', updateGeneratedLink);\ndocument.getElementById('gen-camp').addEventListener('input', updateGeneratedLink);\n\ndocument.getElementById('copy-link-btn').addEventListener('click', () => {\n  const url = document.getElementById('gen-output').innerText;\n  navigator.clipboard.writeText(url).then(() => {\n    const btn = document.getElementById('copy-link-btn');\n    btn.innerText = '\u0421\u043a\u043e\u043f\u0438\u0440\u043e\u0432\u0430\u043d\u043e!';\n    setTimeout(() => { btn.innerText = '\u0421\u043a\u043e\u043f\u0438\u0440\u043e\u0432\u0430\u0442\u044c'; }, 1800);\n  });\n});\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 Blog Articles Module \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nasync function loadBlogArticles() {\n  const container = document.getElementById('blog-articles-container');\n  const countEl = document.getElementById('blog-count');\n  container.innerHTML = '<div style=\"color:var(--text-muted);text-align:center;padding:20px;\">\u0417\u0430\u0433\u0440\u0443\u0437\u043a\u0430...</div>';\n  try {\n    const res = await fetch('/api/admin/blog/future');\n    if (res.status === 401) { checkAuthAndLoad(); return; }\n    cachedBlogArticles = await res.json();\n    countEl.innerText = cachedBlogArticles.length;\n    if (!cachedBlogArticles.length) {\n      container.innerHTML = '<div style=\"color:var(--text-muted);text-align:center;padding:30px;background:#f8fafc;border-radius:8px;border:1px dashed var(--card-border);\">\u0412\u0441\u0435 \u0441\u0442\u0430\u0442\u044c\u0438 \u0443\u0436\u0435 \u043e\u043f\u0443\u0431\u043b\u0438\u043a\u043e\u0432\u0430\u043d\u044b</div>';\n      return;\n    }\n    container.innerHTML = cachedBlogArticles.map(function(a, idx) {\n      var coverUrl = a.cover ? 'https://pdd-drive.app/blog/' + a.slug + '/' + a.cover + '?v=20260823_v3' : 'https://pdd-drive.app/assets/og-image.png';\n      var isFirst = idx === 0;\n      var isLast = idx === cachedBlogArticles.length - 1;\n      var upDisabled = isFirst ? ' disabled style=\"opacity:0.3;cursor:not-allowed;\"' : '';\n      var downDisabled = isLast ? ' disabled style=\"opacity:0.3;cursor:not-allowed;\"' : '';\n      return '<div style=\"background:#ffffff;border:1px solid var(--card-border);border-radius:10px;padding:14px 16px;display:flex;gap:16px;align-items:center;flex-wrap:wrap;box-shadow:0 1px 2px rgba(0,0,0,0.03);\">'\n        + '<div style=\"width:140px;height:78px;border-radius:6px;overflow:hidden;background:#f1f5f9;flex-shrink:0;border:1px solid var(--card-border);\">'\n        + '<img src=\"' + coverUrl + '\" alt=\"\" style=\"width:100%;height:100%;object-fit:cover;\" onerror=\"this.onerror=null;this.src=\\'https://pdd-drive.app/assets/og-image.png\\';\" />'\n        + '</div>'\n        + '<div style=\"flex:1;min-width:240px;\">'\n        + '<div style=\"font-size:14.5px;font-weight:700;color:var(--text);margin-bottom:4px;\">' + a.title + '</div>'\n        + '<div style=\"font-size:11.5px;color:var(--text-muted);margin-bottom:8px;\">' + (a.description || '') + '</div>'\n        + '<div style=\"display:flex;align-items:center;gap:10px;flex-wrap:wrap;\">'\n        + '<input type=\"date\" id=\"date-' + a.slug + '\" value=\"' + a.datePublished + '\" data-slug=\"' + a.slug + '\" onchange=\"updateArticleDate(this.dataset.slug)\" style=\"background:#f8fafc;border:1px solid var(--card-border);border-radius:6px;color:var(--primary);padding:3px 6px;font-size:12px;font-weight:600;outline:none;\" />'\n        + '<span style=\"font-size:11px;color:var(--text-muted);\">' + a.slug + ' \u00b7 ' + (a.readingMinutes || 5) + ' \u043c\u0438\u043d.</span>'\n        + '</div>'\n        + '</div>'\n        + '<div style=\"display:flex;gap:6px;align-items:center;flex-shrink:0;\">'\n        + '<button class=\"btn-icon\" style=\"width:30px;height:30px;\" title=\"\u0412\u0432\u0435\u0440\u0445\" onclick=\"swapArticle(' + idx + ', ' + (idx-1) + ')\"' + upDisabled + '>\u25b2</button>'\n        + '<button class=\"btn-icon\" style=\"width:30px;height:30px;\" title=\"\u0412\u043d\u0438\u0437\" onclick=\"swapArticle(' + idx + ', ' + (idx+1) + ')\"' + downDisabled + '>\u25bc</button>'\n        + '<button class=\"btn-action\" style=\"padding:4px 8px;font-size:11.5px;color:var(--danger);border-color:#fecaca;\" data-slug=\"' + a.slug + '\" onclick=\"deleteBlogArticle(this.dataset.slug)\">\u0423\u0434\u0430\u043b\u0438\u0442\u044c</button>'\n        + '</div>'\n        + '</div>';\n    }).join('');\n  } catch (err) {\n    container.innerHTML = '<div style=\"color:var(--danger);text-align:center;padding:20px;\">\u041e\u0448\u0438\u0431\u043a\u0430: ' + err.message + '</div>';\n  }\n}\n\nwindow.updateArticleDate = async function(slug) {\n  var newDate = document.getElementById('date-' + slug).value;\n  if (!newDate) return;\n  await fetch('/api/admin/blog/' + slug, { method: 'PUT', headers: {'content-type':'application/json'}, body: JSON.stringify({ datePublished: newDate }) });\n  loadBlogArticles();\n};\n\nwindow.swapArticle = async function(idx1, idx2) {\n  if (idx1 < 0 || idx2 < 0 || idx1 >= cachedBlogArticles.length || idx2 >= cachedBlogArticles.length) return;\n  var a1 = cachedBlogArticles[idx1], a2 = cachedBlogArticles[idx2];\n  await fetch('/api/admin/blog/' + a1.slug, { method: 'PUT', headers: {'content-type':'application/json'}, body: JSON.stringify({ datePublished: a2.datePublished }) });\n  await fetch('/api/admin/blog/' + a2.slug, { method: 'PUT', headers: {'content-type':'application/json'}, body: JSON.stringify({ datePublished: a1.datePublished }) });\n  loadBlogArticles();\n};\n\nwindow.deleteBlogArticle = async function(slug) {\n  if (confirm('\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u0441\u0442\u0430\u0442\u044c\u044e \u0438\u0437 \u043f\u0443\u0431\u043b\u0438\u043a\u0430\u0446\u0438\u0439?')) {\n    await fetch('/api/admin/blog/' + slug, { method: 'DELETE' });\n    loadBlogArticles();\n  }\n};\n\ndocument.getElementById('refresh-blog-btn').addEventListener('click', loadBlogArticles);\ndocument.getElementById('reset-blog-btn').addEventListener('click', async () => {\n  if (confirm('\u0421\u0431\u0440\u043e\u0441\u0438\u0442\u044c \u0441\u043f\u0438\u0441\u043e\u043a \u0441\u0442\u0430\u0442\u0435\u0439 \u043a \u0438\u0441\u0445\u043e\u0434\u043d\u043e\u043c\u0443 \u0441\u043e\u0441\u0442\u043e\u044f\u043d\u0438\u044e?')) {\n    await fetch('/api/admin/blog/reset', { method: 'POST' });\n    loadBlogArticles();\n  }\n});\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 Threads Module \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nasync function loadThreadsQueue() {\n  const container = document.getElementById('threads-queue-container');\n  container.innerHTML = '<div style=\"color:var(--text-muted);text-align:center;padding:20px;\">\u0417\u0430\u0433\u0440\u0443\u0437\u043a\u0430...</div>';\n  try {\n    const res = await fetch('/api/admin/threads');\n    if (res.status === 401) { checkAuthAndLoad(); return; }\n    const queue = await res.json();\n    if (!queue.length) {\n      container.innerHTML = '<div style=\"color:var(--text-muted);text-align:center;padding:30px;background:#f8fafc;border-radius:8px;border:1px dashed var(--card-border);\">\u041e\u0447\u0435\u0440\u0435\u0434\u044c \u043f\u043e\u0441\u0442\u043e\u0432 \u043f\u0443\u0441\u0442\u0430</div>';\n      return;\n    }\n    container.innerHTML = queue.map(p => {\n      return '<div style=\"background:#ffffff;border:1px solid var(--card-border);border-radius:10px;padding:16px;box-shadow:0 1px 2px rgba(0,0,0,0.03);\">'\n        + '<div style=\"display:flex;justify-content:space-between;margin-bottom:8px;font-size:11.5px;color:var(--text-muted);\">'\n        + '<span>\u0414\u0430\u0442\u0430: ' + (p.scheduledDate || '\u0411\u0435\u0437 \u0434\u0430\u0442\u044b') + '</span>'\n        + '<span class=\"tag-badge\">' + (p.status || 'pending') + '</span>'\n        + '</div>'\n        + '<textarea id=\"text-' + p.id + '\" style=\"width:100%;min-height:70px;background:#f8fafc;border:1px solid var(--card-border);border-radius:6px;color:var(--text);padding:8px 10px;font-family:inherit;font-size:12.5px;margin-bottom:8px;\">' + (p.text || '') + '</textarea>'\n        + '<input type=\"text\" id=\"img-' + p.id + '\" value=\"' + (p.imageUrl || '') + '\" placeholder=\"Image URL\" style=\"width:100%;background:#f8fafc;border:1px solid var(--card-border);border-radius:6px;color:var(--text);padding:6px 10px;font-size:11.5px;margin-bottom:10px;\" />'\n        + '<div style=\"display:flex;gap:8px;\">'\n        + '<button class=\"btn-action\" data-id=\"' + p.id + '\" onclick=\"savePost(this.dataset.id)\">\u0421\u043e\u0445\u0440\u0430\u043d\u0438\u0442\u044c</button>'\n        + '<button class=\"btn-action\" style=\"color:var(--danger);border-color:#fecaca;\" data-id=\"' + p.id + '\" onclick=\"deletePost(this.dataset.id)\">\u0423\u0434\u0430\u043b\u0438\u0442\u044c</button>'\n        + '<button class=\"btn-action btn-primary\" data-id=\"' + p.id + '\" onclick=\"publishPostNow(this.dataset.id)\">\u041e\u043f\u0443\u0431\u043b\u0438\u043a\u043e\u0432\u0430\u0442\u044c</button>'\n        + '</div></div>';\n    }).join('');\n  } catch (err) {\n    container.innerHTML = '<div style=\"color:var(--danger);text-align:center;padding:20px;\">\u041e\u0448\u0438\u0431\u043a\u0430: ' + err.message + '</div>';\n  }\n}\n\nwindow.savePost = async (id) => {\n  const text = document.getElementById('text-' + id).value;\n  const imageUrl = document.getElementById('img-' + id).value;\n  await fetch('/api/admin/threads/' + id, { method: 'PUT', headers: {'content-type':'application/json'}, body: JSON.stringify({ text, imageUrl }) });\n  loadThreadsQueue();\n};\nwindow.deletePost = async (id) => {\n  if(confirm('\u0422\u043e\u0447\u043d\u043e \u0443\u0434\u0430\u043b\u0438\u0442\u044c?')) {\n    await fetch('/api/admin/threads/' + id, { method: 'DELETE' });\n    loadThreadsQueue();\n  }\n};\nwindow.publishPostNow = async (id) => {\n  const textEl = document.getElementById('text-' + id);\n  const text = textEl ? textEl.value : '';\n\n  const overlay = document.createElement('div');\n  overlay.style.cssText = 'position:fixed;inset:0;background:rgba(15,23,42,0.5);backdrop-filter:blur(6px);display:flex;align-items:center;justify-content:center;z-index:9999;padding:20px;';\n  const escapedId = id;\n  overlay.innerHTML = [\n    '<div style=\"background:#ffffff;border:1px solid var(--card-border);border-radius:14px;padding:24px;width:100%;max-width:500px;box-shadow:0 20px 40px rgba(0,0,0,0.15);\">',\n      '<div style=\"font-size:16px;font-weight:700;margin-bottom:12px;color:var(--text);\">\u041f\u0443\u0431\u043b\u0438\u043a\u0430\u0446\u0438\u044f \u043f\u043e\u0441\u0442\u0430</div>',\n      '<textarea id=\"publish-modal-text\" style=\"width:100%;background:#f8fafc;border:1px solid var(--card-border);color:var(--text);padding:12px;border-radius:8px;font-size:13px;resize:vertical;min-height:120px;margin-bottom:14px;\"></textarea>',\n      '<div style=\"display:flex;gap:8px;flex-wrap:wrap;\">',\n        '<button id=\"pm-copy-btn\" class=\"btn-action btn-primary\">\u0421\u043a\u043e\u043f\u0438\u0440\u043e\u0432\u0430\u0442\u044c \u0442\u0435\u043a\u0441\u0442</button>',\n        '<button id=\"pm-tg-btn\" class=\"btn-action\" style=\"color:#059669;border-color:#a7f3d0;\">\u041e\u0442\u043f\u0440\u0430\u0432\u0438\u0442\u044c \u0432 Telegram</button>',\n        '<button id=\"pm-close-btn\" class=\"btn-action\">\u0417\u0430\u043a\u0440\u044b\u0442\u044c</button>',\n      '</div>',\n    '</div>'\n  ].join('');\n  document.body.appendChild(overlay);\n\n  document.getElementById('publish-modal-text').value = text;\n\n  document.getElementById('pm-copy-btn').onclick = function() {\n    const ta = document.getElementById('publish-modal-text');\n    ta.select();\n    navigator.clipboard.writeText(ta.value);\n    this.textContent = '\u0421\u043a\u043e\u043f\u0438\u0440\u043e\u0432\u0430\u043d\u043e!';\n    setTimeout(() => { this.textContent = '\u0421\u043a\u043e\u043f\u0438\u0440\u043e\u0432\u0430\u0442\u044c \u0442\u0435\u043a\u0441\u0442'; }, 2000);\n  };\n\n  document.getElementById('pm-tg-btn').onclick = async function() {\n    this.textContent = '\u041e\u0442\u043f\u0440\u0430\u0432\u043b\u044f\u044e...';\n    try {\n      const res = await fetch('/api/admin/threads/' + escapedId + '/publish', { method: 'POST' });\n      const j = await res.json();\n      this.textContent = j.ok ? '\u041e\u0442\u043f\u0440\u0430\u0432\u043b\u0435\u043d\u043e \u0432 Telegram!' : ('\u041e\u0448\u0438\u0431\u043a\u0430: ' + (j.error || ''));\n    } catch(e) {\n      this.textContent = '\u041e\u0448\u0438\u0431\u043a\u0430 \u0441\u0435\u0442\u0438';\n    }\n  };\n\n  document.getElementById('pm-close-btn').onclick = function() {\n    overlay.remove();\n    loadThreadsQueue();\n  };\n};\n\ndocument.getElementById('refresh-threads-btn').addEventListener('click', loadThreadsQueue);\n\n// Initial load\ncheckAuthAndLoad();\nsetInterval(checkAuthAndLoad, 30000);\n\n\n\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 Users & Premium Management \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nasync function loadUsersList() {\n  const tbody = document.getElementById('table-users');\n  const countEl = document.getElementById('users-count');\n  if (!tbody) return;\n  tbody.innerHTML = '<tr><td colspan=\"7\" style=\"text-align:center;color:var(--text-muted);padding:24px;\">\u0417\u0430\u0433\u0440\u0443\u0437\u043a\u0430 \u043f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u0435\u0439...</td></tr>';\n\n  try {\n    const res = await fetch('/api/admin/users');\n    if (res.status === 401 || res.status === 403) {\n      checkAuthAndLoad();\n      return;\n    }\n    const data = await res.json();\n    const users = data.users || [];\n    if (countEl) countEl.innerText = users.length;\n\n    if (!users.length) {\n      tbody.innerHTML = '<tr><td colspan=\"7\" style=\"text-align:center;color:var(--text-muted);padding:32px;\">\u041f\u043e\u043a\u0430 \u043d\u0435\u0442 \u0437\u0430\u0440\u0435\u0433\u0438\u0441\u0442\u0440\u0438\u0440\u043e\u0432\u0430\u043d\u043d\u044b\u0445 \u043f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u0435\u0439 \u0432 \u0431\u0430\u0437\u0435</td></tr>';\n      return;\n    }\n\n    tbody.innerHTML = users.map(u => {\n      const isPrem = u.isPremium === true;\n      const isExp = u.premiumExpiresAt && new Date(u.premiumExpiresAt) < new Date();\n      const isLifetime = isPrem && !u.premiumExpiresAt;\n      const activePrem = isPrem && !isExp;\n\n      // Solid brand badges with NO borders\n      const statusBadge = activePrem\n        ? (isLifetime \n            ? '<span style=\"display:inline-flex;align-items:center;padding:4px 10px;border-radius:8px;background:#2BC280;color:#ffffff;font-weight:700;font-size:11.5px;letter-spacing:0.3px;\">PRO \u041d\u0430\u0432\u0441\u0435\u0433\u0434\u0430</span>'\n            : '<span style=\"display:inline-flex;align-items:center;padding:4px 10px;border-radius:8px;background:#2BC280;color:#ffffff;font-weight:700;font-size:11.5px;letter-spacing:0.3px;\">PRO</span>')\n        : (isPrem && isExp\n            ? '<span style=\"display:inline-flex;align-items:center;padding:4px 10px;border-radius:8px;background:#FFECE8;color:#ED4621;font-weight:600;font-size:11.5px;\">\u0418\u0441\u0442\u0451\u043a</span>'\n            : '<span style=\"display:inline-flex;align-items:center;padding:4px 10px;border-radius:8px;background:#EFF0F4;color:#6B7280;font-weight:600;font-size:11.5px;\">\u0411\u0435\u0441\u043f\u043b\u0430\u0442\u043d\u044b\u0439</span>');\n\n      let expiresText = '-';\n      if (activePrem) {\n        if (isLifetime) {\n          expiresText = '<span style=\"color:#2BC280;font-weight:700;\">\u0411\u0435\u0441\u0441\u0440\u043e\u0447\u043d\u043e</span>';\n        } else if (u.premiumExpiresAt) {\n          expiresText = formatEventTime(u.premiumExpiresAt);\n        }\n      }\n\n      const provider = String(u.provider || 'guest').toLowerCase();\n      const provBadge = provider.includes('google')\n        ? '<span style=\"display:inline-flex;align-items:center;gap:6px;font-weight:600;font-size:12.5px;\">' + BRAND_SVGS.google + ' Google</span>'\n        : provider.includes('apple')\n        ? '<span style=\"display:inline-flex;align-items:center;gap:6px;font-weight:600;font-size:12.5px;\">' + BRAND_SVGS.appstore + ' Apple ID</span>'\n        : provider.includes('yandex')\n        ? '<span style=\"display:inline-flex;align-items:center;gap:6px;font-weight:600;font-size:12.5px;\">' + BRAND_SVGS.yandex + ' \u042f\u043d\u0434\u0435\u043a\u0441</span>'\n        : '<span style=\"color:var(--text-muted);font-size:12.5px;\">\u0413\u043e\u0441\u0442\u044c</span>';\n\n      const lastSeen = formatEventTime(u.lastSeenAt || u.createdAt);\n      const avatarHtml = u.avatarUrl\n        ? '<img src=\"' + u.avatarUrl + '\" style=\"width:32px;height:32px;border-radius:50%;object-fit:cover;\" onerror=\"this.style.display=\\'none\\'\" />'\n        : '<div style=\"width:32px;height:32px;border-radius:50%;background:#EFF0F4;color:#475569;display:flex;align-items:center;justify-content:center;font-weight:700;font-size:12px;\">' + (u.name ? u.name.charAt(0).toUpperCase() : 'U') + '</div>';\n\n      const versionBadge = u.appVersion\n        ? (u.platform === 'ios' ? '\ud83c\udf4e ' : u.platform === 'android' ? '\ud83e\udd16 ' : '') + 'v' + u.appVersion\n        : '\u2014';\n\n      const escapedName = (u.name || '\u041f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u044c').replace(/'/g, \"\\\\'\");\n      const grantBtn = activePrem\n        ? '<button class=\"btn-action\" style=\"padding:5px 10px;font-size:11.5px;color:var(--primary);background:var(--primary-subtle);border-radius:8px;\" onclick=\"showGrantModal(\\'' + u.id + '\\', \\'' + escapedName + '\\')\">\u041f\u0440\u043e\u0434\u043b\u0438\u0442\u044c PRO</button>'\n        : '<button class=\"btn-action btn-primary\" style=\"padding:5px 10px;font-size:11.5px;border-radius:8px;\" onclick=\"showGrantModal(\\'' + u.id + '\\', \\'' + escapedName + '\\')\">\u0412\u044b\u0434\u0430\u0442\u044c PRO</button>';\n\n      const revokeBtn = activePrem\n        ? '<button class=\"btn-action\" style=\"padding:5px 10px;font-size:11.5px;color:var(--danger);background:var(--danger-subtle);border-radius:8px;margin-left:6px;\" onclick=\"revokeUserPremium(\\'' + u.id + '\\')\">\u041e\u0442\u043e\u0437\u0432\u0430\u0442\u044c</button>'\n        : '';\n\n      const deleteBtn = '<button class=\"btn-action btn-danger\" style=\"padding:5px 8px;font-size:11.5px;border-radius:8px;margin-left:6px;display:inline-flex;align-items:center;justify-content:center;\" title=\"\u0423\u0434\u0430\u043b\u0438\u0442\u044c \u0430\u043a\u043a\u0430\u0443\u043d\u0442\" onclick=\"deleteUserAccount(\\'' + u.id + '\\', \\'' + escapedName + '\\')\"><svg viewBox=\"0 0 24 24\" width=\"13\" height=\"13\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" style=\"flex-shrink:0;\"><polyline points=\"3 6 5 6 21 6\"></polyline><path d=\"M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2\"></path></svg></button>';\n\n      return '<tr>'\n        + '<td>'\n          + '<div style=\"display:flex;align-items:center;gap:10px;\">'\n            + avatarHtml\n            + '<div>'\n              + '<div style=\"font-weight:700;font-size:13px;color:var(--text);\">' + (u.name || '\u041f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u044c') + '</div>'\n              + '<div style=\"font-size:11.5px;color:var(--text-muted);font-family:monospace;\">' + (u.email || u.id) + '</div>'\n            + '</div>'\n          + '</div>'\n        + '</td>'\n        + '<td>' + provBadge + '</td>'\n        + '<td>' + statusBadge + '</td>'\n        + '<td>' + expiresText + '</td>'\n        + '<td style=\"color:var(--text-muted);font-size:12px;\">' + lastSeen + '</td>'\n        + '<td style=\"color:var(--text-muted);font-size:11.5px;font-family:monospace;\">' + versionBadge + '</td>'\n        + '<td><div style=\"display:flex;align-items:center;\">' + grantBtn + revokeBtn + deleteBtn + '</div></td>'\n        + '</tr>';\n    }).join('');\n  } catch (err) {\n    tbody.innerHTML = '<tr><td colspan=\"7\" style=\"text-align:center;color:var(--danger);padding:24px;\">\u041e\u0448\u0438\u0431\u043a\u0430 \u0437\u0430\u0433\u0440\u0443\u0437\u043a\u0438: ' + err.message + '</td></tr>';\n  }\n}\n\nwindow.showGrantModal = function(userId, userName) {\n  const overlay = document.createElement('div');\n  overlay.style.cssText = 'position:fixed;inset:0;background:rgba(15,23,42,0.4);backdrop-filter:blur(8px);display:flex;align-items:center;justify-content:center;z-index:9999;padding:20px;';\n  overlay.innerHTML = [\n    '<div style=\"background:#ffffff;border:none;border-radius:18px;padding:26px;width:100%;max-width:440px;box-shadow:0 20px 40px rgba(0,0,0,0.12);\">' ,\n      '<div style=\"font-size:17px;font-weight:800;margin-bottom:6px;color:var(--text);letter-spacing:-0.3px;\">\u0412\u044b\u0434\u0430\u0442\u044c Premium \u0434\u043e\u0441\u0442\u0443\u043f</div>' ,\n      '<div style=\"font-size:13px;color:var(--text-muted);margin-bottom:18px;\">\u041f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u044c: <b>' + userName + '</b></div>' ,\n      '<div style=\"margin-bottom:20px;\">' ,\n        '<label style=\"display:block;font-size:11.5px;font-weight:700;text-transform:uppercase;margin-bottom:8px;color:var(--text-muted);letter-spacing:0.4px;\">\u0414\u043b\u0438\u0442\u0435\u043b\u044c\u043d\u043e\u0441\u0442\u044c \u043f\u043e\u0434\u043f\u0438\u0441\u043a\u0438:</label>' ,\n        '<select id=\"grant-duration\" style=\"width:100%;background:var(--surface-gray);border:none;border-radius:12px;padding:11px 14px;font-size:13.5px;color:var(--text);outline:none;font-weight:600;\">' ,\n          '<option value=\"7\">1 \u043d\u0435\u0434\u0435\u043b\u044f (7 \u0434\u043d\u0435\u0439)</option>' ,\n          '<option value=\"30\" selected>1 \u043c\u0435\u0441\u044f\u0446 (30 \u0434\u043d\u0435\u0439)</option>' ,\n          '<option value=\"90\">3 \u043c\u0435\u0441\u044f\u0446\u0430 (90 \u0434\u043d\u0435\u0439)</option>' ,\n          '<option value=\"365\">1 \u0433\u043e\u0434 (365 \u0434\u043d\u0435\u0439)</option>' ,\n          '<option value=\"lifetime\">\u0411\u0435\u0441\u0441\u0440\u043e\u0447\u043d\u043e (\u041d\u0430\u0432\u0441\u0435\u0433\u0434\u0430)</option>' ,\n        '</select>' ,\n      '</div>' ,\n      '<div style=\"display:flex;gap:10px;justify-content:flex-end;\">' ,\n        '<button id=\"grant-cancel-btn\" class=\"btn-action\" style=\"padding:9px 16px;border-radius:10px;\">\u041e\u0442\u043c\u0435\u043d\u0430</button>' ,\n        '<button id=\"grant-confirm-btn\" class=\"btn-action btn-primary\" style=\"padding:9px 18px;border-radius:10px;font-weight:700;\">\u0410\u043a\u0442\u0438\u0432\u0438\u0440\u043e\u0432\u0430\u0442\u044c PRO</button>' ,\n      '</div>' ,\n    '</div>'\n  ].join('');\n  document.body.appendChild(overlay);\n\n  document.getElementById('grant-cancel-btn').onclick = () => overlay.remove();\n  document.getElementById('grant-confirm-btn').onclick = async function() {\n    const val = document.getElementById('grant-duration').value;\n    const isLifetime = val === 'lifetime';\n    const days = isLifetime ? null : parseInt(val, 10);\n    this.innerText = '\u0421\u043e\u0445\u0440\u0430\u043d\u0435\u043d\u0438\u0435...';\n    this.disabled = true;\n    try {\n      const res = await fetch('/api/admin/users/grant-premium', {\n        method: 'POST',\n        headers: { 'content-type': 'application/json' },\n        body: JSON.stringify({ userId, days, isLifetime })\n      });\n      const data = await res.json();\n      if (data.ok) {\n        overlay.remove();\n        loadUsersList();\n      } else {\n        alert('\u041e\u0448\u0438\u0431\u043a\u0430: ' + (data.error || '\u041d\u0435 \u0443\u0434\u0430\u043b\u043e\u0441\u044c \u0430\u043a\u0442\u0438\u0432\u0438\u0440\u043e\u0432\u0430\u0442\u044c'));\n        this.innerText = '\u0410\u043a\u0442\u0438\u0432\u0438\u0440\u043e\u0432\u0430\u0442\u044c PRO';\n        this.disabled = false;\n      }\n    } catch(e) {\n      alert('\u041e\u0448\u0438\u0431\u043a\u0430 \u0441\u0435\u0442\u0438: ' + e);\n      this.innerText = '\u0410\u043a\u0442\u0438\u0432\u0438\u0440\u043e\u0432\u0430\u0442\u044c PRO';\n      this.disabled = false;\n    }\n  };\n};\n\nwindow.revokeUserPremium = async function(userId) {\n  if (!confirm('\u0412\u044b \u0442\u043e\u0447\u043d\u043e \u0445\u043e\u0442\u0438\u0442\u0435 \u043e\u0442\u043e\u0437\u0432\u0430\u0442\u044c Premium-\u0434\u043e\u0441\u0442\u0443\u043f \u0443 \u044d\u0442\u043e\u0433\u043e \u043f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u044f?')) return;\n  try {\n    const res = await fetch('/api/admin/users/revoke-premium', {\n      method: 'POST',\n      headers: { 'content-type': 'application/json' },\n      body: JSON.stringify({ userId })\n    });\n    const data = await res.json();\n    if (data.ok) {\n      loadUsersList();\n    } else {\n      alert('\u041e\u0448\u0438\u0431\u043a\u0430: ' + (data.error || '\u041d\u0435 \u0443\u0434\u0430\u043b\u043e\u0441\u044c \u043e\u0442\u043e\u0437\u0432\u0430\u0442\u044c'));\n    }\n  } catch(e) {\n    alert('\u041e\u0448\u0438\u0431\u043a\u0430 \u0441\u0435\u0442\u0438: ' + e);\n  }\n};\n\nwindow.deleteUserAccount = async function(userId, userName) {\n  if (!confirm('\u0412\u044b \u0443\u0432\u0435\u0440\u0435\u043d\u044b, \u0447\u0442\u043e \u0445\u043e\u0442\u0438\u0442\u0435 \u043d\u0430\u0432\u0441\u0435\u0433\u0434\u0430 \u0443\u0434\u0430\u043b\u0438\u0442\u044c \u0430\u043a\u043a\u0430\u0443\u043d\u0442 \u043f\u043e\u043b\u044c\u0437\u043e\u0432\u0430\u0442\u0435\u043b\u044f \"' + userName + '\" \u0438\u0437 \u0431\u0430\u0437\u044b?')) return;\n  try {\n    const res = await fetch('/api/admin/users/delete', {\n      method: 'POST',\n      headers: { 'content-type': 'application/json' },\n      body: JSON.stringify({ userId })\n    });\n    const data = await res.json();\n    if (data.ok) {\n      loadUsersList();\n    } else {\n      alert('\u041e\u0448\u0438\u0431\u043a\u0430: ' + (data.error || '\u041d\u0435 \u0443\u0434\u0430\u043b\u043e\u0441\u044c \u0443\u0434\u0430\u043b\u0438\u0442\u044c \u0430\u043a\u043a\u0430\u0443\u043d\u0442'));\n    }\n  } catch(e) {\n    alert('\u041e\u0448\u0438\u0431\u043a\u0430 \u0441\u0435\u0442\u0438: ' + e);\n  }\n};\n\nconst refreshUsersBtn = document.getElementById('refresh-users-btn');\nif (refreshUsersBtn) {\n  refreshUsersBtn.addEventListener('click', loadUsersList);\n}\n\n// \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500 AI Management \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\nasync function loadAiStats() {\n  try {\n    const res = await fetch('/api/admin/ai/stats');\n    if (res.status === 401) { checkAuthAndLoad(); return; }\n    const data = await res.json();\n    const s = data.stats || {};\n    \n    document.getElementById('ai-m-total').innerText = (s.totalRequests || 0).toLocaleString();\n    document.getElementById('ai-m-today').innerText = (s.todayRequests || 0).toLocaleString();\n    document.getElementById('ai-m-cost-usd').innerText = '$' + (s.costUsd || 0).toFixed(5);\n    document.getElementById('ai-m-cost-rub').innerText = '~' + (s.costRub || 0) + ' \u20bd';\n    document.getElementById('ai-m-tokens-total').innerText = (s.totalTokens || 0).toLocaleString();\n    document.getElementById('ai-m-tokens-k').innerText = Math.round((s.totalTokens || 0) / 1000) + 'k';\n    document.getElementById('ai-m-tokens-prompt').innerText = (s.promptTokens || 0).toLocaleString();\n    document.getElementById('ai-m-tokens-cand').innerText = (s.candidateTokens || 0).toLocaleString();\n    \n    const activeModel = s.activeModel || 'gemini-3.6-flash';\n    document.getElementById('ai-m-model').innerText = activeModel;\n    const sel = document.getElementById('ai-model-select');\n    if (sel) sel.value = activeModel;\n  } catch (err) {\n    console.error('loadAiStats error:', err);\n  }\n}\n\nconst saveAiBtn = document.getElementById('save-ai-model-btn');\nif (saveAiBtn) {\n  saveAiBtn.addEventListener('click', async () => {\n    const sel = document.getElementById('ai-model-select');\n    const model = sel ? sel.value : 'gemini-3.6-flash';\n    saveAiBtn.innerText = '\u0421\u043e\u0445\u0440\u0430\u043d\u0435\u043d\u0438\u0435...';\n    try {\n      const res = await fetch('/api/admin/ai/config', {\n        method: 'POST',\n        headers: { 'content-type': 'application/json' },\n        body: JSON.stringify({ model })\n      });\n      const data = await res.json();\n      if (data.ok) {\n        saveAiBtn.innerText = '\u041f\u0440\u0438\u043c\u0435\u043d\u0435\u043d\u043e!';\n        setTimeout(() => { saveAiBtn.innerText = '\u041f\u0440\u0438\u043c\u0435\u043d\u0438\u0442\u044c \u043c\u043e\u0434\u0435\u043b\u044c'; }, 2000);\n        loadAiStats();\n      } else {\n        alert('\u041e\u0448\u0438\u0431\u043a\u0430 \u0441\u043e\u0445\u0440\u0430\u043d\u0435\u043d\u0438\u044f: ' + (data.error || ''));\n        saveAiBtn.innerText = '\u041f\u0440\u0438\u043c\u0435\u043d\u0438\u0442\u044c \u043c\u043e\u0434\u0435\u043b\u044c';\n      }\n    } catch (e) {\n      alert('\u041e\u0448\u0438\u0431\u043a\u0430 \u0441\u0435\u0442\u0438: ' + e);\n      saveAiBtn.innerText = '\u041f\u0440\u0438\u043c\u0435\u043d\u0438\u0442\u044c \u043c\u043e\u0434\u0435\u043b\u044c';\n    }\n  });\n}\n\nconst aiSendBtn = document.getElementById('ai-test-send-btn');\nif (aiSendBtn) {\n  aiSendBtn.addEventListener('click', async () => {\n    const promptInput = document.getElementById('ai-test-prompt');\n    const resBox = document.getElementById('ai-test-result-box');\n    const prompt = promptInput ? promptInput.value.trim() : '';\n    if (!prompt) return;\n    \n    aiSendBtn.innerText = '\u0414\u0443\u043c\u0430\u0435\u0442...';\n    aiSendBtn.disabled = true;\n    resBox.innerText = '\u0417\u0430\u043f\u0440\u043e\u0441 \u043e\u0431\u0440\u0430\u0431\u0430\u0442\u044b\u0432\u0430\u0435\u0442\u0441\u044f \u043c\u043e\u0434\u0435\u043b\u044c\u044e...';\n    \n    try {\n      const res = await fetch('/api/admin/ai/test', {\n        method: 'POST',\n        headers: { 'content-type': 'application/json' },\n        body: JSON.stringify({ prompt })\n      });\n      const data = await res.json();\n      resBox.innerText = data.reply || JSON.stringify(data);\n    } catch (e) {\n      resBox.innerText = '\u041e\u0448\u0438\u0431\u043a\u0430: ' + e;\n    } finally {\n      aiSendBtn.innerText = '\u041e\u0442\u043f\u0440\u0430\u0432\u0438\u0442\u044c';\n      aiSendBtn.disabled = false;\n    }\n  });\n}";

function renderAdminPage(israel = false) {
  // Раздел «Автопостинг» подставляем здесь, а не внутри ADMIN_HTML_HEAD:
  // тот собран одной экранированной строкой, править её руками нельзя.
  // Старый раздел Threads вырезаем целиком и подставляем новый: он тоже собран
  // внутри экранированной строки, руками её не правят. Блок лежит последним
  // перед </main>, поэтому режем по границам, а не регулярным выражением —
  // так не останется висящих закрывающих тегов.
  const oldStart = ADMIN_HTML_HEAD.indexOf('<div id="threads-view"');
  const oldEnd = ADMIN_HTML_HEAD.indexOf('\n\n  </main>');
  const withoutOldThreads = (oldStart !== -1 && oldEnd > oldStart)
    ? ADMIN_HTML_HEAD.slice(0, oldStart) + ADMIN_HTML_HEAD.slice(oldEnd)
    : ADMIN_HTML_HEAD;

  // Вместе с разметкой убираем и обращения к ней из старого скрипта: без этого
  // он падает на первом же getElementById и не доходит до загрузки данных.
  const clientJs = enhanceAdminClientJs(enhanceAiClientJs(ADMIN_CLIENT_JS
    .replace("document.getElementById('refresh-threads-btn').addEventListener('click', loadThreadsQueue);", '')
    .replace("else if (currentFeature === 'threads') loadThreadsQueue();", '')
    // Аналитика должна узнавать площадки, которых не было в первой версии.
    .replace(
      "if (s === 'vk' || s.includes('vkontakte')) return 'vk';",
      "if (s === 'vk' || s.includes('vkontakte')) return 'vk';\n  if (s === 'th' || s.includes('threads')) return 'threads';\n  if (s.includes('dzen') || s.includes('zen.yandex')) return 'dzen';"
    )
    .replace(
      "telegram: { name: 'Telegram', color: '#229ed9', icon: BRAND_SVGS.telegram },",
      "telegram: { name: 'Telegram', color: '#229ed9', icon: BRAND_SVGS.telegram },\n  threads: { name: 'Threads', color: '#000000', icon: BRAND_SVGS.threads },\n  dzen: { name: 'Дзен', color: '#000000', icon: BRAND_SVGS.dzen },"
    )));

  // Раздел «Ссылки» — целиком из links_ui.js.
  const linksStart = withoutOldThreads.indexOf('<!-- 2. LINKS GENERATOR VIEW -->');
  const linksEnd = withoutOldThreads.indexOf('<!-- 3. BLOG VIEW -->');
  const withSourceInput = (linksStart !== -1 && linksEnd > linksStart)
    ? withoutOldThreads.slice(0, linksStart) + LINKS_VIEW_HTML.trim() + '\n\n    ' + withoutOldThreads.slice(linksEnd)
    : withoutOldThreads;

  // Блог — самостоятельный модуль внутри общего раздела публикаций.
  const blogStart = withSourceInput.indexOf('<!-- 3. BLOG VIEW -->');
  const blogEnd = withSourceInput.indexOf('<!-- 4. USERS MANAGEMENT VIEW -->');
  const withBlog = (blogStart !== -1 && blogEnd > blogStart)
    ? withSourceInput.slice(0, blogStart) + BLOG_VIEW_HTML.trim() + '\n\n    ' + withSourceInput.slice(blogEnd)
    : withSourceInput;

  // Раздел «Пользователи» тоже заменяем целиком (users_ui.js): старую таблицу
  // и её скрипт вырезаем по границам соседних разделов.
  const usersStart = withBlog.indexOf('<div id="users-view"');
  const usersEnd = withBlog.indexOf('<!-- 5. AI MANAGEMENT VIEW -->');
  const withUsers = (usersStart !== -1 && usersEnd > usersStart)
    ? withBlog.slice(0, usersStart) + USERS_VIEW_HTML.trim() + '\n\n    ' + withBlog.slice(usersEnd)
    : withBlog;

  // Аналитику — тоже целиком (analytics_ui.js), вместе с Chart.js: новые
  // графики рисуются своим SVG.
  const analyticsStart = withUsers.indexOf('<!-- 1. ANALYTICS VIEW -->');
  const analyticsEnd = withUsers.indexOf('<!-- 2. LINKS GENERATOR VIEW -->');
  const withAnalytics = (analyticsStart !== -1 && analyticsEnd > analyticsStart)
    ? withUsers.slice(0, analyticsStart) + ANALYTICS_VIEW_HTML.trim() + '\n\n    ' + withUsers.slice(analyticsEnd)
    : withUsers;
  const withoutChartJs = withAnalytics.replace(/<script src="https:\/\/cdn\.jsdelivr\.net\/npm\/chart\.js[^"]*"><\/script>\s*/, '');

  // Модель и проверка ответа — отдельная компактная разметка с прежними ID.
  const aiStart = withoutChartJs.indexOf('<!-- 5. AI MANAGEMENT VIEW -->');
  const aiEnd = withoutChartJs.indexOf('\n\n  </main>', aiStart);
  const withAi = (aiStart !== -1 && aiEnd > aiStart)
    ? withoutChartJs.slice(0, aiStart) + AI_VIEW_HTML.trim() + withoutChartJs.slice(aiEnd)
    : withoutChartJs;

  const html = enhanceAdminHtml(enhancePublicationsHtml(withAi
    .replace('<button class="nav-item" data-feature="links">', TASKS_NAV_HTML + '\n      <button class="nav-item" data-feature="links">')
    .replace('</nav>', OFFERS_NAV + PAYWALL_NAV + PROMOCODES_NAV_HTML + ECONOMY_NAV_HTML + '\n      ' + NOTIFICATIONS_NAV_HTML + (israel ? SUPPORT_NAV : '') + '    </nav>')
    .replace('\n\n  </main>', '\n' + OFFERS_VIEW + PAYWALL_VIEW + PROMOCODES_VIEW_HTML + TASKS_VIEW_HTML + '\n' + ECONOMY_VIEW_HTML + '\n' + NOTIFICATIONS_VIEW_HTML + (israel ? SUPPORT_VIEW : '') + '\n' + SOCIAL_VIEW_HTML + '\n' + THREADS_VIEW_HTML + '\n' + PUBLICATIONS_VIEW_HTML + '\n  </main>')));
  return html + ADMIN_THEME_HTML + ADMIN_DATA_STYLES + "<script>" + ADMIN_SECURITY_CLIENT_JS + ADMIN_DATA_CLIENT_JS + BRAND_SVGS_CLIENT_JS + clientJs + ANALYTICS_CLIENT_JS + USERS_CLIENT_JS + SOCIAL_CLIENT_JS + THREADS_CLIENT_JS + LINKS_CLIENT_JS + ECONOMY_CLIENT_JS + NOTIFICATIONS_CLIENT_JS + TASKS_CLIENT_JS + BLOG_CLIENT_JS + PUBLICATIONS_CLIENT_JS + PROMOCODES_CLIENT_JS + OFFERS_JS + PAYWALL_JS + (israel ? SUPPORT_CLIENT : '') + ADMIN_UI_CLIENT_JS + ADMIN_THEME_CLIENT_JS + "</script></body></html>";
}


// ────────────────────── AI Model Pricing & Analytics ──────────────────────
async function getAiAnalyticsStats(env) {
  const activeModelPromise = getActiveAiModel(env);
  const pendingPromise = readPendingAiItems(env);
  const today = mskDayKey(new Date());
  let totalRequests = 0;
  let todayRequests = 0;
  let promptTokens = 0;
  let candidateTokens = 0;
  let costUsd = 0.18; // Baseline from Google AI Studio spend

  if (env.INSTALLS) {
    try {
      const values = await Promise.allSettled([
        'ai_stats_total_req', 'ai_stats_today_req_' + today,
        'ai_stats_prompt_tokens', 'ai_stats_candidate_tokens', 'ai_stats_cost_usd',
      ].map(key => env.INSTALLS.get(key)));
      // Keep the existing partial fallback when a read fails, while issuing
      // independent reads together instead of waiting on five round trips.
      const value = index => {
        if (values[index].status === 'rejected') throw values[index].reason;
        return values[index].value;
      };
      totalRequests = parseInt(value(0) || '0', 10);
      todayRequests = parseInt(value(1) || '0', 10);
      promptTokens = parseInt(value(2) || '0', 10);
      candidateTokens = parseInt(value(3) || '0', 10);
      const rawCost = value(4);
      if (rawCost !== null) {
        costUsd = parseFloat(rawCost);
      }
    } catch (_) {}
  }

  const pendingItems = await pendingPromise;
  for (const item of pendingItems) {
    const entry = buildAiLogEntry(item);
    totalRequests += 1;
    if (mskDayKey(new Date(entry.ts)) === today) todayRequests += 1;
    promptTokens += entry.promptTokens;
    candidateTokens += entry.candidateTokens;
    costUsd += entry.costUsd;
  }

  const activeModel = await activeModelPromise;
  const totalTokens = promptTokens + candidateTokens;
  const costRub = (costUsd * 92.5).toFixed(2);

  const availableModels = Object.entries(AI_MODELS).map(([id, model]) => {
    const pricing = aiModelPricing(id);
    return { id, name: model.name, description: model.description,
      inputPrice: '$' + pricing.inputPerM + ' / 1M',
      outputPrice: '$' + pricing.outputPerM + ' / 1M', active: id === activeModel };
  });

  return {
    ok: true,
    stats: {
      totalRequests,
      todayRequests,
      promptTokens,
      candidateTokens,
      totalTokens,
      costUsd: Number(costUsd.toFixed(5)),
      costRub: Number(costRub),
      activeModel,
      activeModelName: AI_MODELS[activeModel]?.name || activeModel,
      availableModels
    }
  };
}

async function getAiAnalyticsLogs(env) {
  const [rawLogs, pendingItems] = await Promise.all([
    env.INSTALLS ? env.INSTALLS.get('ai_stats_logs').catch(() => null) : null,
    readPendingAiItems(env),
  ]);
  let logs = [];
  if (rawLogs) {
    try {
      const parsed = JSON.parse(rawLogs);
      if (Array.isArray(parsed)) logs = parsed;
    } catch (_) {}
  }
  const pendingLogs = pendingItems.map(buildAiLogEntry).sort((a, b) => (b.ts || 0) - (a.ts || 0));
  const merged = pendingLogs.concat(logs).slice(0, 300);
  return {
    ok: true,
    logs: merged.map(entry => ({
      ...entry,
      modelName: aiModelName(entry?.model),
    })),
  };
}

// ────────────────────── Full Cloud Progress Sync Helpers ──────────────────────
// ────────────────────── User Profile & Premium Security ──────────────────────
function publicUser(user) {
  if (!user) return null;
  const { verifiedPurchase, verifiedPurchases, storeVerifiedAt, storeVerifiedAtByStore, ...profile } = user;
  return profile;
}

async function saveUserProfile(env, user) {
  if (!env.INSTALLS || !user || !user.id) return user;
  const kvKey = 'user:' + user.id;
  // A failed/corrupt read must never replace paid entitlements with a new
  // profile. Only a successful null read proves this is a new account.
  const raw = await env.INSTALLS.get(kvKey);
  let existing = raw ? JSON.parse(raw) : null;

  const deletion = JSON.parse(await env.INSTALLS.get('account_deleted:' + user.id) || 'null');
  if (deletion && Date.parse(user.createdAt || '') <= deletion.at) throw new Error('account deleted');
  existing = await refreshUserStoreEntitlement(env, existing);
  // SECURITY: Subscriptions are strictly server-authoritative!
  let isPremium = existing ? (existing.isPremium || false) : false;
  let premiumExpiresAt = existing ? (existing.premiumExpiresAt || null) : null;
  let premiumSource = existing ? (existing.premiumSource || null) : null;

  if (isPremium && premiumExpiresAt && new Date(premiumExpiresAt) < new Date()) {
    isPremium = false;
  }

  const merged = {
    id: user.id,
    name: user.name || (existing ? existing.name : 'Пользователь'),
    email: user.email || (existing ? existing.email : null),
    avatarUrl: user.avatarUrl !== undefined ? user.avatarUrl : (existing ? existing.avatarUrl : null),
    nickname: existing?.nickname,
    avatarId: existing?.avatarId,
    profileRevision: existing?.profileRevision,
    useDefaultAvatar: !existing?.profileRevision && typeof user.useDefaultAvatar === 'boolean'
      ? user.useDefaultAvatar : existing?.useDefaultAvatar === true,
    provider: user.provider || (existing ? existing.provider : 'guest'),
    country: user.country || (existing ? existing.country : 'RU'),
    app: user.app || (existing ? existing.app : 'ru'),
    platform: user.platform || (existing ? existing.platform : null),
    appVersion: user.appVersion || (existing ? existing.appVersion : null),
    createdAt: (existing && existing.createdAt) ? existing.createdAt : (user.createdAt || new Date().toISOString()),
    activity: existing?.activity || null,
    versionObservations: existing?.versionObservations || null,
    lastSeenAt: new Date().toISOString(),
    ...metadataFields({ ...existing, ...user }),
    ...mergeAcquisition(existing, user),
    isPremium,
    premiumExpiresAt,
    premiumSource,
    entitlements: existing?.entitlements || undefined,
    // Оплаты на сайте (защита от повторного начисления и снятие срока при
    // возврате денег) и дата покупки — синхронизация профиля их не трогает.
    webPayments: existing?.webPayments || undefined,
    purchasedAt: existing?.purchasedAt || undefined,
    autoRenewEnabled: existing?.autoRenewEnabled ?? null,
    verifiedPurchase: existing?.verifiedPurchase || null,
    verifiedPurchases: existing?.verifiedPurchases || null,
    storeVerifiedAtByStore: existing?.storeVerifiedAtByStore || null,
    storeVerifiedAt: existing?.storeVerifiedAt || null,
    grantedAt: existing ? existing.grantedAt : (user.grantedAt || null),
    grantNotice: existing?.grantNotice || null,
    pushToken: user.pushToken !== undefined ? user.pushToken : (existing ? existing.pushToken : null),
    ipCountry: user.ipCountry || (existing ? existing.ipCountry : null),
    userAgent: user.userAgent || (existing ? existing.userAgent : null),
    suspect: user.suspect === true || (existing ? existing.suspect === true : false),
    referralCode: existing?.referralCode || undefined,
    referralCount: existing?.referralCount || undefined,
    referralDaysEarned: existing?.referralDaysEarned || undefined,
    referredBy: existing?.referredBy || undefined,
    referralCodeUsed: existing?.referralCodeUsed || undefined,
    referralClaimedAt: existing?.referralClaimedAt || undefined,
    referrals: existing?.referrals || undefined,
  };

  await putUserRecord(env, merged);

  if (merged.email) {
    const emailKey = 'user_email:' + merged.email.toLowerCase().trim();
    // The email lookup is an admin projection, never part of account authority.
    // AccountState queues and coalesces it with the primary commit.
    if (env.__ACCOUNT_ID || await env.INSTALLS.get(emailKey) !== merged.id) await env.INSTALLS.put(emailKey, merged.id);
  }

  if (env.TRAFFIC && merged.provider && merged.provider !== 'guest' && !merged.suspect) {
    if (env.__DURABLE_EFFECTS) {
      const { verifiedPurchase, verifiedPurchases, webPayments, ...registrationUser } = merged;
      env.__DURABLE_EFFECTS.push({ kind: 'registration', user: registrationUser });
      return merged;
    }
    try {
      await trafficRequest(env, 'counter:registered_users', 'install', {
        installId: merged.id, legacyKey: 'notified_reg:' + merged.id, registrationUser: merged,
      });
    } catch (_) { console.error('Profile saved; registration outbox unavailable'); }
    return merged;
  }

  // Count registrations for analytics and daily summaries without individual alerts.
  if (merged.provider && merged.provider !== 'guest' && !merged.suspect) {
    const notifKey = 'notified_reg:' + merged.id;
    try {
      const alreadyNotified = await env.INSTALLS.get(notifKey);
      if (!alreadyNotified) {
        await kvIncr(env, 'counter:registered_users');
        await trackStats(env, null, { kind: 'analytics', event: {
          type: 'registration',
          marketingSource: merged.marketingSource,
          app: merged.app,
          platform: merged.platform,
        } });
        await env.INSTALLS.put(notifKey, '1');
      }
    } catch (e) {
      console.error('Registration analytics error:', e);
    }
  }

  return merged;
}

// Сводки пользователей для аналитики: list() в KV тоже лимитирован
// (1000 в сутки на бесплатном тарифе), поэтому не чаще раза в 5 минут.
const userSummaryCaches = new WeakMap();

async function getAllUsers(env) {
  // The Worker can only complete KV and DO I/O within the originating request.
  return env.INSTALLS ? listUserSummaries(env) : [];
}

async function cachedUserSummaries(env) {
  if (!env.INSTALLS) return [];
  const cached = userSummaryCaches.get(env.INSTALLS);
  if (cached && Date.now() - cached.at < 5 * 60 * 1000) return cached.users;
  const users = await getAllUsers(env);
  userSummaryCaches.set(env.INSTALLS, { at: Date.now(), users });
  return users;
}

async function refreshRatingProfile(env, updatedUser, rating) {
  if (!env.RATING || !updatedUser) return;
  if (rating === undefined) rating = JSON.parse(await env.INSTALLS.get('user_rating:' + updatedUser.id));
  if (!rating) return;
  const now = Date.now();
  const profile = { name: updatedUser.name || 'Игрок', ...gameProfile(updatedUser, now) };
  const cw = ratingWeekKey(now);
  const cs = ratingSeasonKey(now);
  if (rating.activeWeek === cw && rating.activeCohort) {
    await ratingRpc(env, 'cohort:' + rating.activeCohort, 'refresh-profile', { userId: updatedUser.id, profile, now });
  }
  if (rating.activeSeason === cs) {
    await ratingRpc(env, 'season:' + cs, 'refresh-profile', { userId: updatedUser.id, profile, league: rating.league, now });
  }
  if (rating.schoolGroupId) {
    await ratingRpc(env, 'school:' + rating.schoolGroupId, 'upsert', {
      userId: updatedUser.id, profile, league: rating.league,
      week: cw, weekScore: rating.activeWeek === cw ? (rating.weekScore || 0) : 0,
      season: cs, seasonScore: rating.activeSeason === cs ? (rating.seasonScore || 0) : 0, now,
    });
  }
}

// Browser checkout has its own one-hour session. The origin is a browser
// boundary only. Identity, revocation and payment ownership are still verified
// by the regular handlers, including inside the serialized account request.
const checkoutRoutes = new Set([
  'POST /api/auth/session', 'POST /api/auth/logout',
  'POST /api/auth/telegram/request', 'POST /api/auth/telegram/check',
  'POST /api/user/sync', 'GET /api/user/status',
  'POST /api/user/pay-intent', 'POST /api/user/pay-check',
]);

function checkoutScope(request, env) {
  if (request.headers.get('x-pdd-checkout') !== 'sbp' || request.method === 'OPTIONS') return env;
  const path = new URL(request.url).pathname;
  if (!checkoutRoutes.has(request.method + ' ' + path) ||
      !['https://pdd-drive.app', 'https://pdd-drive.ru'].includes(request.headers.get('origin')) ||
      (request.method === 'POST' && !/^application\/json\b/i.test(request.headers.get('content-type') || '')) ||
      !env.SESSION_SECRET || !env.SHARED_SECRET) return null;
  return { ...env, __SBP_CHECKOUT: true };
}

async function checkoutRequest(request, env, route) {
  if (request.method === 'GET' || route === '/api/auth/logout') return request;
  const login = route.startsWith('/api/auth/') && route !== '/api/auth/logout';
  if (login) {
    const polling = route.endsWith('/check');
    await abuseBudget(request, env, polling ? 'sbp-tg-check' : 'sbp-login',
      { limit: polling ? 180 : 20, globalLimit: polling ? 18000 : 1200, windowMs: 300000 });
  }
  const data = await boundedJson(request, route === '/api/auth/session' ? 24576 : 8192);
  let body = data;
  if (route === '/api/auth/session') {
    if (!['google', 'apple', 'yandex'].includes(data.provider)) throw new HttpFailure(400, 'invalid provider');
    body = { provider: data.provider, credential: data.credential, authorizationCode: data.authorizationCode, platform: 'web' };
  } else if (route === '/api/auth/telegram/request') {
    body = { protocolVersion: 2 };
  } else if (route === '/api/auth/telegram/check') {
    if (!/^auth_[a-f0-9]{32}$/.test(data.nonce) || !/^[a-f0-9]{64}$/.test(data.verifier)) throw new HttpFailure(400, 'invalid');
    body = { nonce: data.nonce, verifier: data.verifier };
  } else if (route === '/api/user/sync') {
    body = { id: data.id, platform: 'web', app: 'ru', country: 'ru' };
  } else if (route === '/api/user/pay-intent') {
    if (typeof data.tier !== 'string' || !Object.hasOwn(WEB_TARIFFS, data.tier) || data.catalogVersion !== 1) throw new HttpFailure(400, 'invalid quote');
    body = { ...data, client: 'web', checkout: 'sbp' };
  }
  const headers = new Headers(request.headers);
  headers.delete('content-length');
  headers.set('x-install-secret', env.SHARED_SECRET);
  return new Request(request.url, { method: 'POST', headers, body: JSON.stringify(body) });
}

const workerHandlers = {
  async fetch(request, env, ctx, trace = {}) {
    const route = new URL(request.url).pathname;
    if (env.__SBP_CHECKOUT) {
      try { request = await checkoutRequest(request, env, route); }
      catch (error) {
        if (error instanceof HttpFailure) return error.response();
        throw error;
      }
    }
    if (request.method === 'GET' && ['/api/lava/return/android', '/api/lava/return/ios'].includes(route)) {
      const { mobileReturn } = await import('./lava_mobile.js');
      return mobileReturn(route.endsWith('/android'));
    }
    if (route.startsWith('/api/lava/')) {
      const { lavaWeb, lavaAvailability } = await import('./lava_web.js');
      if (route === '/api/lava/available' && request.method === 'GET') return lavaAvailability(env);
      return lavaWeb(request, env, route.slice('/api/lava/'.length));
    }
    // Preflight от браузера (веб-версия) — отвечаем с CORS-заголовками.
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }
    const url = new URL(request.url);

    if (url.pathname === '/_internal/vps-ru-api') return receiveRuApiMonitor(request, env, sendTelegram);
    if (url.pathname === '/_internal/vps-ops') return receiveVpsSnapshot(request, env);
    if (url.pathname === '/api/store/apple/notifications') return handleStoreNotification(request, env, 'appstore');
    if (url.pathname === '/api/store/google/notifications') return handleStoreNotification(request, env, 'googleplay');
    if (url.pathname === '/api/admin/store-webhooks' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const token = await appleNotificationToken(env);
      return jsonResponse({ appleCallbackUrl: token ? url.origin + '/api/store/apple/notifications?token=' + token : null,
        googleCallbackUrl: url.origin + '/api/store/google/notifications', googleConfigured: Boolean(env.GOOGLE_RTDN_AUDIENCE && env.GOOGLE_RTDN_SERVICE_ACCOUNT_EMAIL) }, 200, { 'Cache-Control': 'no-store' });
    }

    if (url.pathname === APPLE_WEB_CALLBACK_PATH) return handleAppleWebCallback(request);

    if (url.pathname === '/api/diagnostics' && request.method === 'POST') {
      const response = await handleClientIncident(request, env);
      for (const [key, value] of Object.entries(CORS_HEADERS)) response.headers.set(key, value);
      return response;
    }

    // ────────────────────── app-ads.txt (IAB / Yandex Verification) ──────────────────────
    if (url.pathname === '/app-ads.txt') {
      const appAdsContent = `# app-ads.txt for PDD Russia 2027 (ru.pdd.pdd_app)\n# Yandex Advertising Network (РСЯ)\nyandex.ru, 19816566, DIRECT, f08c47fec0942fa0\nyandex.ru, 19816566, DIRECT\n`;
      return new Response(appAdsContent, {
        status: 200,
        headers: {
          'content-type': 'text/plain; charset=utf-8',
          'Access-Control-Allow-Origin': '*',
          'Cache-Control': 'public, max-age=3600',
        },
      });
    }

    // ────────────────────── Admin Routes (any method) ──────────────────────
    if (url.pathname === '/admin' || url.pathname === '/admin/') {
      return htmlResponse(renderAdminPage(url.searchParams.get('country') === 'il'));
    }

    if (url.pathname === '/admin/israel' && request.method === 'GET') return israelLoginPage(request);
    if (url.pathname === '/api/admin/israel' && request.method === 'POST') return issueIsraelLogin(request, env);
    if (url.pathname === '/api/admin/login' && request.method === 'POST') return adminLogin(request, env);

    // Keep the Russian admin shell and switch only the backing data source.
    // Session and login routes stay on Russia. Every other admin request with
    // country=il is authenticated here before the private service binding is
    // called, so the Israel Worker never receives a Russian cookie or password.
    if (url.pathname.startsWith('/api/admin/') && url.searchParams.get('country') === 'il' &&
        !['/api/admin/session', '/api/admin/login', '/api/admin/logout'].includes(url.pathname)) {
      return proxyIsraelAdmin(request, env, url);
    }

    if (url.pathname === '/api/admin/logout' && request.method === 'POST') {
      const sessionToken = adminCookieToken(request);
      if (sessionToken && env.INSTALLS && await verifyAdminAuth(request, env)) {
        await env.INSTALLS.delete('admin_session:' + sessionToken);
        try { await revokeIsraelLogin(env, sessionToken); }
        catch { return jsonResponse({ ok:false, error:'israel_logout_unconfirmed' }, 503, {
          'Set-Cookie':'pdd_admin_token=; Path=/; Max-Age=0; HttpOnly; Secure; SameSite=Lax',
        }); }
      }
      return jsonResponse({ ok: true }, 200, {
        'Set-Cookie': 'pdd_admin_token=; Path=/; Max-Age=0; HttpOnly; Secure; SameSite=Lax',
      });
    }

    if (url.pathname === '/api/notifications/events' && request.method === 'POST') {
      if (!env.SHARED_SECRET || !safeEquals(request.headers.get('x-install-secret') || '', env.SHARED_SECRET)) return jsonResponse({ error: 'unauthorized' }, 401);
      return acceptNoticeMetrics(request, env, { trackStats, notificationRequest, readSession });
    }

    if (url.pathname === '/api/usage' && request.method === 'POST') {
      if (!env.SHARED_SECRET || !safeEquals(request.headers.get('x-install-secret') || '', env.SHARED_SECRET)) {
        return jsonResponse({ error: 'unauthorized' }, 401);
      }
      return acceptUsage(request, env, { jsonResponse, trackStatsBatch });
    }

    if (url.pathname === '/api/admin/session' && request.method === 'GET') {
      const ok = await verifyAdminAuth(request, env);
      return jsonResponse(ok ? { ok: true, csrfToken: adminCookieToken(request) ? await adminCsrfToken(env, adminCookieToken(request)) : null } : { error: 'unauthorized' }, ok ? 200 : 401, { 'Cache-Control': 'no-store' });
    }

    if (url.pathname === '/api/admin/stats' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const days = parseInt(url.searchParams.get('days') || '7', 10);
      const appFilter = url.searchParams.get('app') || 'all';
      const period = Math.min(Math.max(days, 1), 365);
      const headers = { 'Cache-Control': 'no-store' };
      const part = url.searchParams.get('part');
      if (part === 'overview') return jsonResponse(await getStatsForPeriod(env, period, appFilter), 200, headers);
      const usersJob = cachedUserSummaries(env)
        .then(list => usersSnapshot(list, period, appFilter, mskDayKey))
        .catch(e => { console.error('users snapshot failed', e); return null; });
      if (part === 'accounts') {
        const users = await usersJob;
        return users ? jsonResponse({ users }, 200, headers)
          : jsonResponse({ error: 'Не удалось загрузить сводку аккаунтов' }, 503, headers);
      }
      const [stats, users] = await Promise.all([getStatsForPeriod(env, period, appFilter), usersJob]);
      if (users) stats.users = users;
      return jsonResponse(stats, 200, headers);
    }

    // ────────────────────── Автопостинг (Instagram + YouTube) ──────────────────────
    if (url.pathname.startsWith('/api/admin/social/')) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      try {
        const socialResponse = await handleSocialAdmin(request, env, ctx, url, {
          jsonResponse,
          notify: (text, options = {}) => sendTelegram(env, text, null, { ...options, topic: 'errors' }),
        });
        return socialResponse || jsonResponse({ error: 'not found' }, 404);
      } catch (error) {
        // A rejected stale edit protects newer publication state. Keep that
        // expected conflict distinct from a server outage; never replay it.
        if (error?.code === 'ERR_SOCIAL_QUEUE_CONFLICT') return jsonResponse({
          error: 'Очередь изменилась во время операции. Нажмите «Обновить», проверьте статусы роликов и повторите действие при необходимости.',
          code: 'social_queue_conflict',
        }, 409);
        throw error;
      }
    }

    // Публичная ссылка на ролик: по ней Instagram скачивает видео с Диска.
    // Токен случайный и привязан к конкретному ролику в очереди.
    if (url.pathname.startsWith('/s/v/') && (request.method === 'GET' || request.method === 'HEAD')) {
      return handleVideoStream(env, request, url.pathname.slice('/s/v/'.length));
    }

    // Обложка ролика для админки — открыта по тому же одноразовому токену.
    if (url.pathname.startsWith('/s/t/') && request.method === 'GET') {
      return handleVideoThumb(env, request, url.pathname.slice('/s/t/'.length));
    }

    if (url.pathname === '/api/threads/import' && request.method === 'POST') {
      // Ключ приложения зашит в сборки и секретом не является — импорт в
      // очередь, которую показывает админка, только с паролем админа (Bearer).
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'forbidden' }, 403);
      let body; try { body = await request.json(); } catch { return jsonResponse({ error: 'bad json'}, 400); }
      const posts = (Array.isArray(body?.posts) ? body.posts : [])
        .filter(p => p && typeof p.text === 'string' && p.text.trim())
        .slice(0, 500)
        .map(p => ({ text: p.text.slice(0, 500), scheduledDate: typeof p.scheduledDate === 'string' ? p.scheduledDate.slice(0, 32) : null }));
      let queue = [];
      try { queue = JSON.parse(await env.INSTALLS.get('threads_queue')) || []; } catch {}
      queue = queue.concat(posts);
      await env.INSTALLS.put('threads_queue', JSON.stringify(queue));
      return jsonResponse({ ok: true, imported: posts.length });
    }

    // Новый раздел Threads: свои маршруты обрабатываем раньше старых.
    if (url.pathname.startsWith('/api/admin/threads/')) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const threadsResponse = await handleThreadsAdmin(request, env, ctx, url, {
        jsonResponse,
        notify: (text) => sendTelegram(env, text),
      });
      if (threadsResponse) return threadsResponse;
    }

    if (url.pathname.startsWith('/api/admin/threads')) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      let queue = [];
      try { queue = JSON.parse(await env.INSTALLS.get('threads_queue')) || []; } catch {}

      if (url.pathname === '/api/admin/threads' && request.method === 'GET') {
        queue.sort((a,b) => new Date(a.scheduledDate).getTime() - new Date(b.scheduledDate).getTime());
        return jsonResponse(queue);
      }

      const match = url.pathname.match(/\/api\/admin\/threads\/([a-zA-Z0-9_-]+)(?:\/publish)?/);
      if (match) {
        const id = match[1];
        const isPublish = url.pathname.endsWith('/publish');
        const idx = queue.findIndex(p => p.id === id);
        if (idx === -1) return jsonResponse({ error: 'not found' }, 404);

        if (request.method === 'DELETE') {
          queue.splice(idx, 1);
          await env.INSTALLS.put('threads_queue', JSON.stringify(queue));
          return jsonResponse({ ok: true });
        }

        if (request.method === 'PUT') {
          let body = await request.json();
          queue[idx] = { ...queue[idx], ...body };
          await env.INSTALLS.put('threads_queue', JSON.stringify(queue));
          return jsonResponse({ ok: true });
        }

        if (request.method === 'POST' && isPublish) {
          try {
            const post = queue[idx];
            const tgText = [
              `📢 <b>Threads — Пост на публикацию</b>`,
              `📅 ${post.scheduledDate}`,
              ``,
              esc(post.text || ''),
              post.imageUrl ? `\n🖼 ${esc(post.imageUrl)}` : '',
              ``,
              `<i>Скопируйте текст и опубликуйте вручную в Threads</i>`
            ].filter(l => l !== null).join('\n');
            await sendTelegram(env, tgText);
            queue[idx].status = 'sent_to_tg';
            await env.INSTALLS.put('threads_queue', JSON.stringify(queue));
            return jsonResponse({ ok: true });
          } catch (e) {
            return jsonResponse({ error: e.message }, 500);
          }
        }
      }
    }


    // ────────────────────── Blog Management API ──────────────────────
    if (url.pathname === '/api/blog/schedule') return handlePublicBlogSchedule(request, env);

    if (url.pathname === '/api/admin/blog' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      return jsonResponse(await getBlogArticles(env));
    }

    if (url.pathname === '/api/admin/blog/future' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const articles = await getBlogArticles(env);
      const today = new Date().toISOString().slice(0, 10);
      const future = articles.filter(a => (a.datePublished || '') > today);
      future.sort((a, b) => (a.datePublished || '').localeCompare(b.datePublished || ''));
      return jsonResponse(future);
    }

    if (url.pathname === '/api/admin/blog/reset' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      if (env.INSTALLS) await env.INSTALLS.put('blog_articles', JSON.stringify(DEFAULT_BLOG_ARTICLES));
      return jsonResponse({ ok: true });
    }

    if (url.pathname === '/api/admin/blog/reorder' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      let body = {};
      try { body = await request.json(); } catch (_) {}
      const changes = Array.isArray(body.changes) ? body.changes : [];
      if (changes.length !== 2) return jsonResponse({ error: 'invalid changes' }, 400);

      const articles = await getBlogArticles(env);
      for (const change of changes) {
        if (!change || typeof change.slug !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(change.datePublished || '')) {
          return jsonResponse({ error: 'invalid article change' }, 400);
        }
        const article = articles.find(item => item.slug === change.slug);
        if (!article) return jsonResponse({ error: 'article not found' }, 404);
        article.datePublished = change.datePublished;
      }
      if (env.INSTALLS) await env.INSTALLS.put('blog_articles', JSON.stringify(articles));
      return jsonResponse({ ok: true });
    }

    if (url.pathname.startsWith('/api/admin/blog/')) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const slug = url.pathname.replace('/api/admin/blog/', '').replace(/\/$/, '');
      let articles = await getBlogArticles(env);
      const idx = articles.findIndex(a => a.slug === slug);
      if (idx === -1) return jsonResponse({ error: 'not found' }, 404);

      if (request.method === 'DELETE') {
        articles.splice(idx, 1);
        if (env.INSTALLS) await env.INSTALLS.put('blog_articles', JSON.stringify(articles));
        return jsonResponse({ ok: true });
      }

      if (request.method === 'PUT') {
        let body = {};
        try { body = await request.json(); } catch (_) {}
        // Меняются только существующие строковые поля статьи; slug — её ключ.
        const patch = {};
        for (const [key, value] of Object.entries(body || {})) {
          if (key === 'slug' || !(key in articles[idx]) || typeof value !== 'string') continue;
          if (key === 'datePublished' && !/^\d{4}-\d{2}-\d{2}$/.test(value)) return jsonResponse({ error: 'invalid date' }, 400);
          patch[key] = value.slice(0, 2000);
        }
        articles[idx] = { ...articles[idx], ...patch };
        if (env.INSTALLS) await env.INSTALLS.put('blog_articles', JSON.stringify(articles));
        return jsonResponse({ ok: true, article: articles[idx] });
      }
    }

    // ────────────────────── Reels (Video Feed) API ──────────────────────
    if (url.pathname === '/admin/reels' || url.pathname === '/admin/reels/') {
      return htmlResponse(renderAdminPage());
    }

    if (url.pathname === '/api/reels' && request.method === 'GET') {
      const country = (url.searchParams.get('country') || 'all').toLowerCase();
      const allReels = await getReelsManifest(env);
      const filtered = allReels.filter(r => {
        if (!r.country || r.country === 'all') return true;
        return r.country.toLowerCase() === country;
      });
      return jsonResponse({ ok: true, count: filtered.length, reels: filtered }, 200, {
        'Cache-Control': 'public, max-age=60, s-maxage=300'
      });
    }

    if (url.pathname === '/api/admin/reels' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const reels = await getReelsManifest(env);
      return jsonResponse(reels);
    }

    if (url.pathname === '/api/admin/reels' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      let body = {};
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'bad json' }, 400); }
      let reels = await getReelsManifest(env);
      
      if (body.id) {
        const idx = reels.findIndex(r => r.id === body.id);
        if (idx !== -1) {
          reels[idx] = { ...reels[idx], ...body, updatedAt: new Date().toISOString() };
        } else {
          reels.unshift({ ...body, createdAt: body.createdAt || new Date().toISOString() });
        }
      } else {
        const newId = 'reel_' + Date.now().toString(36) + '_' + Math.random().toString(36).slice(2, 6);
        reels.unshift({
          id: newId,
          ...body,
          likesCount: body.likesCount || 0,
          createdAt: new Date().toISOString()
        });
      }
      if (env.INSTALLS) await env.INSTALLS.put('reels_manifest', JSON.stringify(reels));
      return jsonResponse({ ok: true, reels });
    }

    if (url.pathname.startsWith('/api/admin/reels/') && request.method === 'DELETE') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const id = url.pathname.replace('/api/admin/reels/', '').replace(/\/$/, '');
      let reels = await getReelsManifest(env);
      reels = reels.filter(r => r.id !== id);
      if (env.INSTALLS) await env.INSTALLS.put('reels_manifest', JSON.stringify(reels));
      return jsonResponse({ ok: true, reels });
    }


    // ────────────────────── Direct Store Redirects (/go/:store) ──────────────────────
    
    if (url.pathname.startsWith('/api/admin/tasks')) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      return handleTasksAdmin(request, env, url);
    }

    if (url.pathname.startsWith('/api/admin/economy')) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      return handleEconomyAdmin(request, env, url, { listUserSummaries: getAllUsers });
    }

    if (url.pathname === '/api/admin/app-updates') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      if (request.method === 'GET') return notificationRequest(env, '/updates/admin');
      if (request.method === 'POST') {
        let body;
        try { body = await request.json(); } catch { return jsonResponse({ error: 'invalid json' }, 400); }
        return notificationRequest(env, '/updates/save', 'POST', body);
      }
      return jsonResponse({ error: 'method not allowed' }, 405);
    }
    if (url.pathname === '/api/app-update' && request.method === 'GET') {
      const response = await notificationRequest(env, '/updates?app=' + encodeURIComponent(url.searchParams.get('app') || '') + '&platform=' + encodeURIComponent(url.searchParams.get('platform') || ''));
      const headers = new Headers(response.headers);
      for (const [key, value] of Object.entries(CORS_HEADERS)) headers.set(key, value);
      return new Response(response.body, { status: response.status, headers });
    }

    if (url.pathname.startsWith('/api/admin/notifications')) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const action = url.pathname.slice('/api/admin/notifications'.length);
      if (action === '/image' && request.method === 'POST') return uploadNotificationImage(request, env, url.origin);
      if ((action === '' && request.method === 'GET') || (['/config','/publish','/toggle','/delete'].includes(action) && request.method === 'POST')) {
        if (request.method === 'GET') return noticeMetricsForAdmin(env, await notificationRequest(env, '/admin'));
        let body;
        try { body = await request.json(); } catch { return jsonResponse({ error: 'invalid json' }, 400); }
        if (action === '/publish' && body.target) {
          const target = String(body.target).trim().toLowerCase();
          const targetId = target.includes('@') ? await env.INSTALLS.get('user_email:' + target) : target;
          const raw = targetId ? await accountRead(env, targetId, 'user:' + targetId) : null;
          if (!raw) return jsonResponse({ error: 'target account not found' }, 404);
          const targetUser = JSON.parse(raw);
          if (target !== targetUser.id.toLowerCase() && target !== String(targetUser.email || '').toLowerCase()) return jsonResponse({ error: 'target account not found' }, 404);
          body.targetTopic = await privatePushTopic(env, targetId);
        }
        return notificationRequest(env, action, 'POST', body);
      }
      return jsonResponse({ error: 'not found' }, 404);
    }
    if (url.pathname.startsWith('/api/notifications/image/') && ['GET', 'HEAD'].includes(request.method)) {
      const image = await serveNotificationImage(env, url.pathname.slice('/api/notifications/image/'.length));
      return request.method === 'HEAD' ? new Response(null, { status: image.status, headers: image.headers }) : image;
    }
    if (url.pathname === '/api/notifications' && request.method === 'GET') {
      trace.stage = 'notice_session';
      const noticeSession = await readSession(request, env, { includeProfile: true });
      const noticeProfile = noticeSession?.profile;
      const noticePremium = noticeProfile ? isPremiumActive(JSON.parse(noticeProfile)) : false;
      const { response, feed } = await readNotificationFeed(
        env,
        '/client?app=' + encodeURIComponent(url.searchParams.get('app') || '') +
        '&platform=' + encodeURIComponent(url.searchParams.get('platform') || '') +
        '&userId=' + encodeURIComponent(noticeSession?.user?.id || '') +
        '&email=' + encodeURIComponent(noticeSession?.user?.email || '') +
        '&premiumActive=' + (noticePremium ? '1' : '0') +
        '&imageBanners=' + encodeURIComponent(url.searchParams.get('imageBanners') || '') +
        '&imagePopups=' + encodeURIComponent(url.searchParams.get('imagePopups') || '') +
        '&paywallButton=' + encodeURIComponent(url.searchParams.get('paywallButton') || '') +
        '&profileBanners=' + encodeURIComponent(url.searchParams.get('profileBanners') || '') +
        '&inbox=' + encodeURIComponent(url.searchParams.get('inbox') || '') +
        '&store=' + encodeURIComponent(url.searchParams.get('store') || ''),
        trace
      );
      // Responses from a Durable Object fetch have immutable headers.
      const headers = new Headers(response.headers);
      for (const [key, value] of Object.entries(CORS_HEADERS)) headers.set(key, value);
      if (!response.ok) return new Response(response.body, { status: response.status, headers });
      trace.stage = 'notice_topic';
      feed.pushTopics = noticeSession ? [await privatePushTopic(env, noticeSession.user.id)] : [];
      // jsonResponse adds CORS itself; Headers keys are lowercase, so passing
      // them again would duplicate the values ("*, *") and browsers reject it.
      const extraHeaders = Object.fromEntries([...headers].filter(([key]) =>
        !key.startsWith('access-control-') && key !== 'content-type' && key !== 'content-length'));
      return jsonResponse(feed, response.status, extraHeaders);
    }

    // ────────────────────── Ads API Endpoints ──────────────────────
    if (url.pathname === '/api/ads/config' && request.method === 'GET') {
      const platform = (url.searchParams.get('platform') || 'all').toLowerCase();
      const store = (url.searchParams.get('store') || 'all').toLowerCase();
      
      const config = await getAdsConfig(env);
      const filtered = filterAdsForClient(config, platform, store);
      return jsonResponse(filtered, 200, {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'GET, OPTIONS',
        'Cache-Control': 'public, max-age=60, s-maxage=300'
      });
    }

    if (url.pathname === '/api/admin/ads' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const config = await getAdsConfig(env);
      return jsonResponse(config);
    }

    if (url.pathname === '/api/admin/ads' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      let body = {};
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'bad json' }, 400); }
      if (env.INSTALLS) await env.INSTALLS.put('ADS_CONFIG', JSON.stringify(body));
      return jsonResponse({ ok: true, config: body });
    }

    if (url.pathname === '/api/auth/telegram/request' && request.method === 'POST') {
      return handleTelegramAuthRequest(request, env, ctx);
    }
    if (url.pathname === '/api/auth/telegram/check' && request.method === 'POST') {
      return handleTelegramAuthCheck(request, env);
    }

    const authResponse = await handleAuth(request, env, undefined, event => deferIncident(ctx, env, event));
    if (authResponse) {
      for (const [key, value] of Object.entries(CORS_HEADERS)) authResponse.headers.set(key, value);
      return authResponse;
    }
    if (url.pathname === '/api/paywall-buttons' || url.pathname === '/api/admin/paywall-buttons') {
      if (url.pathname === '/api/paywall-buttons') {
        if (request.method !== 'GET') return jsonResponse({ error: 'method_not_allowed' }, 405);
      } else if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const result = await paywallButtons(request, env);
      return jsonResponse(await result.json(), result.status, { 'Cache-Control': 'no-store' });
    }
    if (['/api/admin/premium-offers', '/api/admin/premium-offers/sbp-trial'].includes(url.pathname)) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      if (url.pathname.endsWith('/sbp-trial')) return checkSbpTrial(request, env);
      return adminOffers(request, env);
    }
    if (url.pathname === '/api/admin/promocodes') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      return handlePromoAdmin(request, env);
    }
    if (['/api/user/referral/claim', '/api/user/promo/claim'].includes(url.pathname) && request.method === 'POST') {
      const session = await readSession(request, env);
      if (!session) return jsonResponse({ error: 'unauthorized' }, 401, { 'Cache-Control': 'no-store' });
      if (!await appKeyAllowed(request, env)) return jsonResponse({ error: 'forbidden' }, 403, { 'Cache-Control': 'no-store' });
      return (url.pathname === '/api/user/promo/claim' ? handlePromoClaim : handleClaimReferral)(request, env, session.user, jsonResponse);
    }
    if (url.pathname.startsWith('/api/avatars/') && request.method === 'GET') {
      return serveAvatar(env, url.pathname);
    }
    // Bound the upload before JSON parsing. The general authorization helper
    // clones POST bodies, so check the session and owner here for this route.
    if (url.pathname === '/api/user/profile' && request.method === 'POST') {
      const session = await readSession(request, env);
      if (!session) return jsonResponse({ error: 'unauthorized' }, 401);
      if (!await appKeyAllowed(request, env)) return jsonResponse({ error: 'forbidden' }, 403);
      try {
        const user = await editProfile(request, env, session.user);
        if (env.__DURABLE_EFFECTS) env.__DURABLE_EFFECTS.push({ kind: 'rating-profile', userId: user.id });
        else await refreshRatingProfile(env, user);
        return jsonResponse({ ok: true, profile: await profileSettings(env, user) }, 200, { 'Cache-Control': 'no-store' });
      } catch (error) {
        if (error instanceof HttpFailure) return error.response();
        throw error;
      }
    }
    const authorization = await authorizeUserRequest(request, env);
    if (authorization.response) {
      for (const [key, value] of Object.entries(CORS_HEADERS)) authorization.response.headers.set(key, value);
      return authorization.response;
    }
    const authenticatedUser = authorization.session?.user;
    if (url.pathname === '/api/user/store/account-token' && request.method === 'GET') return jsonResponse({ ok: true, accountToken: await accountTokenForUserId(authenticatedUser.id) }, 200, { 'Cache-Control': 'no-store' });
    if (url.pathname === '/api/user/store/status' && request.method === 'GET') {
      const store = url.searchParams.get('store');
      const configured = Boolean(env.PURCHASE_CLAIMS) && (store === 'googleplay'
        ? Boolean(env.GOOGLE_PLAY_SERVICE_ACCOUNT)
        : store === 'appstore' && Boolean(env.APPLE_IAP_PRIVATE_KEY && env.APPLE_IAP_KEY_ID && env.APPLE_IAP_ISSUER_ID));
      return jsonResponse({ ok: true, configured }, 200, { 'Cache-Control': 'no-store' });
    }


    // ────────────────────── User Cloud Progress Sync API ──────────────────────
    if (url.pathname.startsWith('/api/user/') && request.method === 'POST') {
      if (!await appKeyAllowed(request, env)) return jsonResponse({ error: 'forbidden' }, 403);
    }

    if (url.pathname === '/api/user/progress/sync' && request.method === 'POST') {
      let body;
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
      const { userId, progress, appVersion, platform } = body || {};
      if (!userId || !env.INSTALLS) return jsonResponse({ error: 'missing userId' }, 400);

      const kvKey = 'user_progress:' + userId;
      // An unavailable authoritative store is not an empty account. Propagate
      // I/O failures instead of merging a snapshot over supposedly absent data.
      const raw = await env.INSTALLS.get(kvKey);
      const existing = raw ? JSON.parse(raw) : null;

      const merged = mergeProgress(existing, progress, body.legacyUtcOffsetMinutes);
      if (appVersion) merged.appVersion = appVersion;
      if (platform) merged.platform = platform;
      merged.lastSeenAt = new Date().toISOString();
      // A retry or unchanged snapshot must not rewrite KV just to bump timestamps.
      const content = ({ updatedAt, lastSeenAt, ...value }) => JSON.stringify(value);
      if (!existing || content(existing) !== content(merged)) {
        await env.INSTALLS.put(kvKey, JSON.stringify(merged));
      } else {
        merged.updatedAt = existing.updatedAt;
        if (Date.parse(merged.lastSeenAt) - Date.parse(existing.lastSeenAt || '') >= 5 * 60000
            || !existing.lastSeenAt) await env.INSTALLS.put(kvKey, JSON.stringify(merged));
        else merged.lastSeenAt = existing.lastSeenAt;
      }

      // Also update user profile with appVersion, platform, and lastSeenAt
      let ratingUser = null;
      if (env.INSTALLS) {
        try {
          const userKey = 'user:' + userId;
          const rawUser = await env.INSTALLS.get(userKey);
          if (rawUser) {
            ratingUser = JSON.parse(rawUser);
            await putUserActivity(env, ratingUser, {
              appVersion, platform, lastSeenAt: new Date().toISOString(),
            });
          }
        } catch (_) {}
      }

      let ratingAwarded = 0;
      let unlockedPaints = [];
      let hasPendingResults = false;
      try {
        const now = Date.now();
        const effectiveUser = ratingUser || { id: userId, name: authenticatedUser?.name || 'Игрок' };
        const { rating, isNew } = await readUserRating(env, userId, { existingProgress: existing, now });
        const settled = await settleUserPeriods(env, userId, effectiveUser, rating, now);
        const checkAwards = !existing || content(existing) !== content(merged) ||
          (rating.retryExamAt > 0 && rating.retryExamAt <= now);
        const beforeRating = checkAwards && !isNew && !settled.ratingChanged ? JSON.stringify(rating) : null;
        const award = checkAwards ? awardLearningProgress(rating, existing, merged, now, body.legacyUtcOffsetMinutes) : { awarded: 0 };
        const ratingMutated = beforeRating !== null && JSON.stringify(rating) !== beforeRating;
        if (award.awarded > 0 && env.RATING) {
          const opId = crypto.randomUUID();
          try {
            await dispatchRatingAward(env, userId, effectiveUser, rating, award.awarded, now, { opId });
          } catch (_) {
            if (env.__DURABLE_EFFECTS) {
              env.__DURABLE_EFFECTS.push({
                kind: 'rating-award',
                opId,
                userId,
                profile: { name: effectiveUser.name || authenticatedUser?.name || 'Игрок', ...gameProfile(effectiveUser, now) },
                league: rating.league,
                schoolGroupId: rating.schoolGroupId,
                week: ratingWeekKey(now),
                season: ratingSeasonKey(now),
                weekScore: rating.weekScore,
                seasonScore: rating.seasonScore,
                awarded: award.awarded,
                now,
              });
            }
          }
        }
        if (isNew || settled.ratingChanged || award.awarded > 0 || ratingMutated) {
          await saveUserRating(env, userId, rating);
        }
        if (settled.userChanged && ratingUser) {
          await putUserRecord(env, ratingUser);
        }
        ratingAwarded = award.awarded || 0;
        unlockedPaints = unlockedGaragePaints(rating.peakLeague, rating.bestSeasonRank);
        hasPendingResults = (rating.pendingResults || []).length > 0;
      } catch (_) {}

      return jsonResponse({
        ok: true,
        progress: merged,
        serverUpdatedAt: merged.updatedAt,
        ratingAwarded,
        unlockedPaints,
        hasPendingResults,
      });
    }

    if (url.pathname === '/api/user/progress' && request.method === 'GET') {
      const userId = url.searchParams.get('userId');
      if (!userId || !env.INSTALLS) return jsonResponse({ error: 'missing userId' }, 400);

      const kvKey = 'user_progress:' + userId;
      const raw = await env.INSTALLS.get(kvKey);
      const progress = raw ? JSON.parse(raw) : null;

      return jsonResponse({
        ok: true,
        progress: progress || {}
      });
    }

    // ────────────────────── Game leaderboard (weekly) ──────────────────────
    // One KV document per ISO week: { [userId]: { name, score, runs, best, updatedAt } }.
    // Scores are summed over the week; the board shows the top 100.
    if (url.pathname === '/api/game/run' && request.method === 'POST') {
      if (!await appKeyAllowed(request, env)) return jsonResponse({ error: 'forbidden' }, 403);
      const body = await boundedJson(request, 8192);
      return jsonResponse(await rankedRequest(env, authenticatedUser.id, 'start', body));
    }
    if (url.pathname === '/api/game/score' && request.method === 'POST') {
      if (!(await appKeyAllowed(request, env))) return jsonResponse({ error: 'forbidden' }, 403);
      let body;
      try { body = await boundedJson(request, 8192); } catch (error) { if (error instanceof HttpFailure) throw error; return jsonResponse({ error: 'invalid json' }, 400); }
      const userId = authenticatedUser.id;
      if (!userId || !env.INSTALLS) return jsonResponse({ error: 'missing userId' }, 400);
      if (body?.runId !== undefined && !validGameRunId(body.runId)) return jsonResponse({ error: 'invalid runId' }, 400);
      const gameMode = typeof body?.mode === 'string' ? body.mode : null;
      const now = Date.now();
      const week = gameWeekKey(new Date(now));
      const verified = await rankedRequest(env, authenticatedUser.id, 'verify', { ...body, week });
      if (!verified.ranked) return jsonResponse({ ok: true, ranked: false, reason: verified.reason });
      body = { ...verified.score, name: authenticatedUser.name };
      let payload;
      if (env.TRAFFIC) {
        const { board: doc, ...award } = await trafficRequest(env, 'game_lb:' + week, 'score', { userId, score: body });
        const ranked = rankGameBoard(doc);
        const me = ranked.findIndex(r => r.userId === userId);
        payload = { ok: true, week, rank: me + 1, total: ranked.length, weekScore: doc[userId].score, ...award };
      } else {
        const doc = await readGameBoard(env, week);
        const { entry, ...award } = awardGameScore(doc[userId], body, now);
        doc[userId] = entry;
        await env.INSTALLS.put('game_lb:' + week, JSON.stringify(doc), { expirationTtl: 60 * 60 * 24 * 21 });
        const ranked = rankGameBoard(doc);
        const me = ranked.findIndex(r => r.userId === userId);
        payload = { ok: true, week, rank: me + 1, total: ranked.length, weekScore: entry.score, ...award };
      }
      if (env.ACCOUNTS && env.RATING && payload.credited > 0) {
        const opId = `${week}:${userId}:${body.runId || 'anon'}:${payload.weekScore}:${payload.credited}`;
        const ratingBody = {
          opId,
          runId: body.runId,
          rawDelta: payload.credited,
          mode: gameMode,
          name: authenticatedUser.name,
          now,
        };
        for (let attempt = 0; attempt < 2; attempt++) {
          try {
            const ratingRes = await accountRpc(env, userId, '/_account/rating-game', ratingBody);
            if (ratingRes?.ok) {
              const ratingData = await ratingRes.json();
              payload.ratingAwarded = ratingData.ratingAwarded || 0;
              if (ratingData.rating) payload.rating = ratingData.rating;
            }
            break;
          } catch (_) {
            if (attempt === 1) break;
          }
        }
      }
      return jsonResponse(payload);
    }
    if (url.pathname === '/api/game/leaderboard' && request.method === 'GET') {
      if (!env.INSTALLS) return jsonResponse({ ok: true, week: gameWeekKey(), top: [], me: null });
      const week = gameWeekKey();
      const userId = url.searchParams.get('userId') || '';
      const doc = await readGameBoard(env, week);
      const ranked = rankGameBoard(doc);
      const meIndex = userId ? ranked.findIndex(r => r.userId === userId) : -1;
      const publicRow = async (r, rank) => {
        let user = null;
        try { user = JSON.parse(await env.INSTALLS.get('user:' + r.userId)); } catch (_) {}
        return { rank, name: r.name, score: r.score, runs: r.runs,
          isMe: r.userId === userId, ...gameProfile(user) };
      };
      const top = await Promise.all(ranked.slice(0, 100).map((r,i) => publicRow(r,i+1)));
      const me = meIndex < 0 ? null : meIndex < top.length ? { ...top[meIndex] } : await publicRow(ranked[meIndex],meIndex+1);
      if (me) {
        const summary = env.TRAFFIC
          ? await trafficRequest(env, 'game_lb:' + week, 'score-summary', { userId })
          : gameDailySummary(doc[userId]);
        Object.assign(me, summary);
      }
      return jsonResponse({ ok: true, week, endsAt: gameWeekEnd(), total: ranked.length, top, me },
        200, { 'Cache-Control': 'no-store' });
    }

    // Лучшее место игрока за все закрытые недели (ачивка «Покоритель рейтинга»).
    if (url.pathname === '/api/game/best' && request.method === 'GET') {
      if (!(await appKeyAllowed(request, env))) return jsonResponse({ error: 'forbidden' }, 403);
      const userId = String(url.searchParams.get('userId') || '').slice(0, 120);
      if (!userId) return jsonResponse({ error: 'missing userId' }, 400);
      return jsonResponse({ ok: true, bestRank: await bestGameRank(env, userId) }, 200, { 'Cache-Control': 'no-store' });
    }

    // ────────────────────── Leagues & Seasons Rating API ──────────────────────
    if (url.pathname === '/api/user/rating/overview' && request.method === 'GET') {
      const userId = authenticatedUser.id;
      if (!userId || !env.INSTALLS) return jsonResponse({ error: 'missing userId' }, 400);
      const now = Date.now();
      const rawUser = await env.INSTALLS.get('user:' + userId);
      const userRecord = rawUser ? JSON.parse(rawUser) : {
        id: userId,
        name: authenticatedUser.name || 'Игрок',
        provider: authenticatedUser.provider || userId.split('_')[0],
        createdAt: new Date(now).toISOString(),
      };
      const rawProgress = await env.INSTALLS.get('user_progress:' + userId);
      const existingProgress = rawProgress ? JSON.parse(rawProgress) : null;
      const { rating, isNew } = await readUserRating(env, userId, { existingProgress, now });
      const settled = await settleUserPeriods(env, userId, userRecord, rating, now);

      if (env.SCHOOL_PORTAL && !rating.schoolGroupId) {
        try {
          const portal = env.SCHOOL_PORTAL.getByName('schools-v1');
          const res = JSON.parse(await portal.studentGroup(userId, 'mine', '{}'));
          const gid = res?.status === 200 ? res.body?.current?.id || null : null;
          if (gid) {
            rating.schoolGroupId = gid;
            settled.ratingChanged = true;
            if (env.RATING) {
              await ratingRpc(env, 'school:' + gid, 'upsert', {
                userId,
                profile: { name: userRecord.name || 'Игрок', ...gameProfile(userRecord, now) },
                league: rating.league,
                week: ratingWeekKey(now),
                weekScore: rating.activeWeek === ratingWeekKey(now) ? rating.weekScore : 0,
                season: ratingSeasonKey(now),
                seasonScore: rating.activeSeason === ratingSeasonKey(now) ? rating.seasonScore : 0,
                now,
              }).catch(() => {});
            }
          }
        } catch (_) {}
      }

      if (isNew || settled.ratingChanged) await saveUserRating(env, userId, rating);
      if (settled.userChanged) await putUserRecord(env, userRecord);

      let cohort = null;
      const currentWeek = ratingWeekKey(now);
      if (env.RATING && rating.activeWeek === currentWeek && rating.activeCohort) {
        cohort = await ratingRpc(env, 'cohort:' + rating.activeCohort, 'read', { userId, now }).catch(() => null);
      }
      return jsonResponse(buildRatingOverviewPayload({
        rating,
        cohort,
        schoolGroup: rating.schoolGroupId ? { id: rating.schoolGroupId } : null,
        now,
      }), 200, { 'Cache-Control': 'no-store' });
    }

    if (url.pathname === '/api/user/rating/season' && request.method === 'GET') {
      const userId = authenticatedUser.id;
      const now = Date.now();
      const currentSeason = ratingSeasonKey(now);
      const requested = String(url.searchParams.get('month') || currentSeason);
      const month = /^\d{4}-\d{2}$/.test(requested) ? requested : currentSeason;

      let hallOfFame = [];
      try {
        const rawHof = await env.INSTALLS?.get('hall_of_fame');
        const parsedHof = rawHof ? JSON.parse(rawHof) : [];
        if (Array.isArray(parsedHof)) hallOfFame = parsedHof;
      } catch (_) {}

      let board = null;
      let fromArchive = false;
      if (month !== currentSeason && env.INSTALLS) {
        try {
          const rawArch = await env.INSTALLS.get('season_archive:' + month);
          if (rawArch) {
            board = JSON.parse(rawArch);
            fromArchive = true;
          }
        } catch (_) {}
      }
      if (!board && env.RATING) {
        board = await ratingRpc(env, 'season:' + month, 'read', { userId, now }).catch(() => null);
      }
      if (board && fromArchive && !board.me && env.INSTALLS) {
        try {
          const rawRating = await env.INSTALLS.get('user_rating:' + userId);
          const rating = rawRating ? JSON.parse(rawRating) : null;
          const history = Array.isArray(rating?.seasonHistory)
            ? rating.seasonHistory.find(item => item?.season === month)
            : null;
          if (history && history.rank > 0) {
            const rawUser = await env.INSTALLS.get('user:' + userId);
            const userRecord = rawUser ? JSON.parse(rawUser) : null;
            const myRow = {
              rank: history.rank,
              name: userRecord?.name || authenticatedUser.name || 'Игрок',
              score: history.score || 0,
              league: rating.league || 1,
              isMe: true,
              ...(userRecord ? gameProfile(userRecord, now) : {}),
            };
            board.me = myRow;
            if (Array.isArray(board.top)) {
              board.top = board.top.map(r => (r && r.rank === history.rank ? { ...r, isMe: true } : r));
            }
          }
        } catch (_) {}
      }
      if (!board) {
        board = { season: month, endsAt: null, total: 0, finalized: month !== currentSeason, top: [], me: null };
      }
      return jsonResponse({
        ok: true,
        ...board,
        leagues: LEAGUES,
        hallOfFame,
      }, 200, { 'Cache-Control': 'no-store' });
    }

    if (url.pathname === '/api/user/rating/school' && request.method === 'GET') {
      const userId = authenticatedUser.id;
      const now = Date.now();
      const mode = url.searchParams.get('mode') === 'season' ? 'season' : 'week';
      const rawUser = await env.INSTALLS?.get('user:' + userId);
      const userRecord = rawUser ? JSON.parse(rawUser) : { id: userId, name: authenticatedUser.name || 'Игрок' };
      const rawProgress = await env.INSTALLS?.get('user_progress:' + userId);
      const { rating, isNew } = await readUserRating(env, userId, {
        existingProgress: rawProgress ? JSON.parse(rawProgress) : null,
        now,
      });

      let groupInfo = rating.schoolGroupId ? { id: rating.schoolGroupId } : null;
      if (env.SCHOOL_PORTAL) {
        try {
          const portal = env.SCHOOL_PORTAL.getByName('schools-v1');
          const res = JSON.parse(await portal.studentGroup(userId, 'mine', '{}'));
          if (res?.status === 200) {
            const currentGroup = res.body?.current || null;
            const nextId = currentGroup?.id || null;
            if (rating.schoolGroupId && rating.schoolGroupId !== nextId && env.RATING) {
              await ratingRpc(env, 'school:' + rating.schoolGroupId, 'delete', { userId }).catch(() => {});
            }
            if (rating.schoolGroupId !== nextId) {
              rating.schoolGroupId = nextId;
              await saveUserRating(env, userId, rating);
            } else if (isNew) {
              await saveUserRating(env, userId, rating);
            }
            groupInfo = currentGroup;
          }
        } catch (_) {}
      }
      if (!groupInfo?.id) {
        return jsonResponse({ ok: true, inGroup: false, group: null, mode, total: 0, top: [], me: null }, 200, { 'Cache-Control': 'no-store' });
      }
      const currentWeek = ratingWeekKey(now);
      const currentSeason = ratingSeasonKey(now);
      if (env.RATING) {
        await ratingRpc(env, 'school:' + groupInfo.id, 'upsert', {
          userId,
          profile: { name: userRecord.name || authenticatedUser.name || 'Игрок', ...gameProfile(userRecord, now) },
          league: rating.league,
          week: currentWeek,
          weekScore: rating.activeWeek === currentWeek ? rating.weekScore : 0,
          season: currentSeason,
          seasonScore: rating.activeSeason === currentSeason ? rating.seasonScore : 0,
          now,
        }).catch(() => {});
      }
      const board = env.RATING
        ? await ratingRpc(env, 'school:' + groupInfo.id, 'read', { userId, week: currentWeek, season: currentSeason, mode, now }).catch(() => null)
        : null;
      return jsonResponse({
        ok: true,
        inGroup: true,
        group: groupInfo,
        mode,
        total: board?.total || 0,
        top: board?.top || [],
        me: board?.me || null,
      }, 200, { 'Cache-Control': 'no-store' });
    }

    if (url.pathname === '/api/user/rating/ack' && request.method === 'POST') {
      const userId = authenticatedUser.id;
      let body = {};
      try { body = await boundedJson(request, 8192); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
      const { rating } = await readUserRating(env, userId);
      const ids = Array.isArray(body?.ids) ? new Set(body.ids.map(String)) : null;
      rating.pendingResults = ids
        ? (rating.pendingResults || []).filter(item => !ids.has(String(item.id)))
        : [];
      await saveUserRating(env, userId, rating);
      return jsonResponse({ ok: true, pendingResults: rating.pendingResults });
    }

    // ────────────────────── User Profile & Sync API ──────────────────────
    // ────────────────────── User self-deletion ──────────────────────
    // "Удалить аккаунт и данные" in the app: profile, synced progress and
    // the current week's game score are removed at once (Play data-deletion
    // requirement). Only the app key is required — the id comes from the
    // signed-in session on the device.
    if (url.pathname === '/api/user/delete' && request.method === 'POST') {
      let body;
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
      const userId = String(body?.userId || '').trim();
      if (!userId || !env.INSTALLS) return jsonResponse({ error: 'missing userId' }, 400);
      let existingRating = null;
      try {
        const rawRating = await env.INSTALLS.get('user_rating:' + userId);
        existingRating = rawRating ? JSON.parse(rawRating) : null;
      } catch (_) {}
      await revokeUserSessions(env, userId);
      const deletionResult = await deleteAccountDocuments(env, userId);
      if (existingRating && env.RATING) {
        try { await deleteUserFromRating(env, userId, existingRating); }
        catch (_) {
          if (env.__DURABLE_EFFECTS) env.__DURABLE_EFFECTS.push({ kind: 'rating-delete', userId, rating: existingRating });
        }
      }
      try {
        const week = gameWeekKey();
        await deleteGamePlayer(env, week, userId);
        await deleteGameBest(env, userId);
      } catch (_) {}
      try {
        const rawList = await env.INSTALLS.get('users_list');
        const userIds = rawList ? JSON.parse(rawList) : null;
        if (Array.isArray(userIds) && userIds.includes(userId)) {
          await env.INSTALLS.put('users_list', JSON.stringify(userIds.filter(id => id !== userId)));
        }
      } catch (_) {}
      return jsonResponse({ ok: true, deleted: userId, ...deletionResult });
    }

    // Keep existing management separate from the opt-in native checkout.
    if (url.pathname === '/api/user/lava' && request.method === 'POST') {
      const data = await boundedJson(request, 4096);
      if (data.action === 'checkout' || data.action === 'create') {
        const { mobileCheckout } = await import('./lava_mobile.js');
        const result = await mobileCheckout(request, env, authenticatedUser, data);
        if (result.status === 502) result.headers.set('x-pdd-lava-step', data.action);
        return result;
      }
      if (!['status', 'cancel'].includes(data.action)) return jsonResponse({ error: 'unknown' }, 400);
      const { lavaAction } = await import('./lava.js');
      const res = await lavaAction(env, authenticatedUser, data.action === 'cancel' ? 'cancel' : 'manage', data);
      const result = forwardLavaHeaders(res, jsonResponse(await res.json(), res.status, { 'Cache-Control': 'no-store' }));
      if (res.status === 502) result.headers.set('x-pdd-lava-step', data.action);
      return result;
    }
    // Оплата на сайте (СБП через Platega, см. payments.js): выбор тарифа
    // и создание платежа; проверка статуса после возврата с формы оплаты.
    if (url.pathname === '/api/user/pay-intent' && request.method === 'POST') {
      return handlePayIntent(request, env, authenticatedUser, { jsonResponse, sendTelegram, esc, trackStats });
    }
    if (url.pathname === '/api/user/pay-check' && request.method === 'POST') {
      return handlePayCheck(request, env, authenticatedUser, { jsonResponse, sendTelegram, esc, trackStats });
    }

    if (url.pathname === '/api/user/sync' && request.method === 'POST') {
      let body;
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
      if (!body || !body.id) {
        return jsonResponse({ error: 'missing user id' }, 400);
      }
      const avatarChoice = body.useDefaultAvatar;
      body = { ...body, ...authenticatedUser };
      if (typeof avatarChoice === 'boolean') body.useDefaultAvatar = avatarChoice;
      body.ipCountry = request.headers.get('cf-ipcountry') || null;
      body.ipCity = request.cf?.city || '';
      body.ipRegion = request.cf?.region || '';
      body.userAgent = String(request.headers.get('user-agent') || '').slice(0, 200);
      body.suspect = isSuspectRegistration(request, body);
      const updatedUser = await saveUserProfile(env, body);
      await refreshRatingProfile(env, updatedUser).catch(() => {});
      // Only capable clients opt in. A missing thumbnail must not block
      // entitlement sync or enlarge responses for older installations.
      const profile = Object.hasOwn(body, 'knownAvatarId')
        ? await profileSettings(env, updatedUser, body.knownAvatarId).catch(() => null) : null;
      return jsonResponse({
        ok: true,
        user: publicUser(updatedUser),
        ...(profile ? { profile } : {}),
        isPremium: updatedUser ? updatedUser.isPremium : false,
        premiumExpiresAt: updatedUser ? updatedUser.premiumExpiresAt : null,
        premiumSource: updatedUser ? updatedUser.premiumSource : null,
        storeSubscriptions: storeSubscriptions(updatedUser),
        grantNotice: updatedUser ? (updatedUser.grantNotice || null) : null
      });
    }

    // ────────────────────── User Purchase API ──────────────────────
    if (url.pathname === '/api/user/purchase' && request.method === 'POST') {
      let body;
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
      let verified;
      const verifyStartedAt = Date.now();
      try {
        verified = await withStoreDeadline(verifyStorePurchase(body, env, authenticatedUser.id), PURCHASE_VERIFY_DEADLINE_MS);
        verified = await claimPurchase(env, authenticatedUser.id, verified);
      } catch (error) {
        const status = error instanceof StoreError ? error.status : 503;
        // Timing only, no account or receipt: shows a slow store in Workers Logs.
        console.log(JSON.stringify({ event: 'store_purchase_verify', store: body?.store, status, elapsedMs: Date.now() - verifyStartedAt }));
        return jsonResponse({ error: error instanceof StoreError ? error.message : 'store verification unavailable' }, status);
      }
      console.log(JSON.stringify({ event: 'store_purchase_verify', store: body?.store, status: 200, elapsedMs: Date.now() - verifyStartedAt }));
      body = { ...body, userId: authenticatedUser.id, name: authenticatedUser.name,
        email: authenticatedUser.email, provider: authenticatedUser.provider };
      const { userId, name, email, provider, tier, tierName, price, store, platform, appVersion, country, app } = body;


      const targetId = userId || (email ? ('email_' + email) : `purchase_${Date.now()}`);
      if (!env.INSTALLS) return jsonResponse({ error: 'server error' }, 500);

      const kvKey = 'user:' + targetId;
      const raw = await env.INSTALLS.get(kvKey);
      let user = raw ? JSON.parse(raw) : null;

      if (!user) {
        user = {
          id: targetId,
          name: name || 'Пользователь',
          email: email || null,
          provider: provider || 'guest',
          country: country || 'RU',
          app: app || 'ru',
          createdAt: new Date().toISOString()
        };
      }

      // Срок стора — отдельно от сайта и админки: итог берёт самый дальний.
      const access = await mergePlaySubscriptions(env, user, verified);
      setEntitlement(user, store, storeEntitlementExpiry(access));
      user.verifiedPurchase = access.reference;
      user.verifiedPurchases = { ...(user.verifiedPurchases || {}), [store]: access.reference };
      user.storeVerifiedAtByStore = { ...(user.storeVerifiedAtByStore || {}), [store]: Date.now() };
      user.autoRenewEnabled = access.autoRenewEnabled;
      user.storeVerifiedAt = Date.now();
      if (store !== 'appstore' && !verified.reference.isTest && !verified.reference.refunded && verified.reference.paid !== false &&
          (!isTrialProduct(verified.reference.productId) || verified.reference.paid === true)) {
        user.purchasedAt = new Date().toISOString();
      } else if (store === 'appstore' && !verified.reference.isTest && verified.reference.paid !== false && !verified.reference.refunded &&
          Number.isFinite(verified.purchaseDate) && verified.purchaseDate > (Date.parse(user.purchasedAt) || 0)) {
        user.purchasedAt = new Date(verified.purchaseDate).toISOString();
      }
      if (platform) user.platform = platform;
      if (appVersion) user.appVersion = appVersion;

      await putUserRecord(env, user);
      if (user.email) {
        await env.INSTALLS.put('user_email:' + user.email.toLowerCase().trim(), user.id);
      }

      try {
        const trialConversion = await observeSubscription(env, user, verified, sendTelegram);
        await logStorePurchase(env, user, verified, { tier, tierName, price, trialConversion, purchaseEntry: body.purchaseEntry });
      } catch (_) { console.error('Purchase saved; notification unavailable'); }

      return jsonResponse({
        ok: true,
        user: publicUser(user),
        isPremium: user.isPremium,
        premiumExpiresAt: user.premiumExpiresAt,
        premiumSource: user.premiumSource,
        storeSubscriptions: storeSubscriptions(user)
      });
    }

    if (url.pathname === '/api/user/status' && request.method === 'GET') {
      const email = url.searchParams.get('email');
      if (email && email.toLowerCase().trim() !== authenticatedUser.email.toLowerCase().trim()) {
        return jsonResponse({ error: 'wrong account' }, 403);
      }
      const targetId = authenticatedUser.id;
      let raw = null;
      if (env.INSTALLS) raw = await env.INSTALLS.get('user:' + targetId);
      if (!raw) return jsonResponse({ ok: false, error: 'user not found', isPremium: false }, 404);
      const user = await refreshUserStoreEntitlement(env, JSON.parse(raw));
      return jsonResponse({
        ok: true,
        user: publicUser(user),
        isPremium: Boolean(user.isPremium) && (!user.premiumExpiresAt || Date.parse(user.premiumExpiresAt) > Date.now()),
        premiumExpiresAt: user.premiumExpiresAt || null,
        premiumSource: user.premiumSource || null,
        storeSubscriptions: storeSubscriptions(user),
        grantNotice: user.grantNotice || null
      });
    }

    if (url.pathname === '/api/user/referral' && request.method === 'GET') {
      return handleGetReferral(env, authenticatedUser, jsonResponse);
    }

    if (url.pathname === '/api/pay/catalog' && request.method === 'GET') {
      const headers = { 'Cache-Control': 'no-store' };
      try { return jsonResponse(await readCatalog(env), 200, headers); }
      catch { return jsonResponse({ error: 'catalog_unavailable' }, 503, headers); }
    }
    if ((url.pathname === '/api/pay/status' || url.pathname === '/api/pay/globalping-status') && request.method === 'GET') {
      return jsonResponse({ ok: true, available: webPaymentsLive(env), methods: ['sbp'] }, 200, { 'Cache-Control': 'no-store' });
    }
    if (url.pathname === '/api/pay/lead' && request.method === 'POST') {
      return handlePayLead(request, env, { jsonResponse, sendTelegram, esc });
    }
    if (url.pathname === '/api/pay/platega/callback' && request.method === 'POST') {
      return handlePlategaCallback(request, env, { jsonResponse, sendTelegram, esc, trackStats });
    }

    if (url.pathname === '/api/admin/reports/send' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      await flushStatsBuffer(env);
      const queued = await sendDailyReport(env);
      return jsonResponse({ ok: queued.ok }, queued.ok ? 200 : 502);
    }
    if (url.pathname.startsWith('/api/admin/reviews/') && ['GET', 'POST'].includes(request.method)) {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const action = url.pathname.split('/').pop();
      if ((action === 'status' && request.method === 'GET') || (['setup', 'poll'].includes(action) && request.method === 'POST')) return storeReviewsAdmin(request, env, action);
    }
    if (url.pathname === '/api/admin/reviews/check' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      await pollReviews(env); return jsonResponse({ ok: true });
    }

    if (url.pathname === '/api/admin/pay-intents' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      if (!env.INSTALLS) return jsonResponse({ error: 'storage unavailable' }, 503);
      return jsonResponse({ ok: true, intents: await listPayIntents(env) });
    }

    if (url.pathname === '/api/admin/telegram/topics' && request.method === 'GET') {
      const isAuthorized = await verifyAdminAuth(request, env);
      if (!isAuthorized) return jsonResponse({ error: 'unauthorized' }, 401);
      return jsonResponse({ ok: true, topics: await readTelegramTopics(env) });
    }

    if (url.pathname === '/api/admin/telegram/setup-topics' && request.method === 'POST') {
      const isAuthorized = await verifyAdminAuth(request, env);
      if (!isAuthorized) return jsonResponse({ error: 'unauthorized' }, 401);
      // The chat's durable queue serializes setup as well as delivery, so
      // concurrent setup requests cannot create duplicate forum topics.
      const response = env.TELEGRAM
        ? await env.TELEGRAM.get(env.TELEGRAM.idFromName(telegramChatId(env))).fetch('https://telegram/setup-topics', {
          method: 'POST', headers: { 'content-type': 'application/json' }, body: await request.text(),
        })
        : await setupTelegramTopics(request, env, sendTelegram);
      return jsonResponse(await response.json(), response.status);
    }

    // ────────────────────── Support Chat API ──────────────────────
    if (url.pathname === '/api/support/send' && request.method === 'POST') {
      return handleSupportSendMessage(request, env);
    }

    if (url.pathname === '/api/support/messages' && request.method === 'GET') {
      return handleSupportGetMessages(request, env);
    }

    if (url.pathname === '/api/support/file' && request.method === 'GET') {
      return handleSupportGetFile(request, env);
    }

    if (url.pathname === '/api/telegram/webhook') {
      return handleTelegramWebhook(request, env);
    }

    if (url.pathname === '/api/admin/support/setup-webhook' && request.method === 'POST') {
      const isAuthorized = await verifyAdminAuth(request, env);
      if (!isAuthorized) return jsonResponse({ error: 'unauthorized' }, 401);
      return handleSupportSetupWebhook(request, env);
    }

    if (url.pathname === '/api/admin/support/webhook-info' && request.method === 'GET') {
      const isAuthorized = await verifyAdminAuth(request, env);
      if (!isAuthorized) return jsonResponse({ error: 'unauthorized' }, 401);
      return handleSupportWebhookInfo(request, env);
    }

    if (url.pathname === '/api/admin/links') {
      return handleLinksAdmin(request, env, url, { verifyAdminAuth, jsonResponse });
    }

    // ────────────────────── Admin Users API ──────────────────────
    if (url.pathname.startsWith('/api/admin/users')) {
      const usersResponse = await handleUsersAdmin(request, env, url, {
        verifyAdminAuth, getAllUsers, revokeUserSessions, readGameBoard, deleteGamePlayer, gameWeekKey, jsonResponse,
        sendTelegram, buildPremiumGrantMessage, esc, trackStats,
      });
      if (usersResponse) return usersResponse;
    }

    if (url.pathname.startsWith('/api/question-videos/')) return questionVideos(request, env);

    if (url.pathname === '/api/ai/status' && request.method === 'GET') {
      const access = await aiQuota(request, env, {}, false);
      return access.response || jsonResponse(access.quota, 200, { 'Cache-Control': 'no-store' });
    }

    // ────────────────────── AI Assistant & Chat API ──────────────────────
    if (url.pathname === '/api/ai/chat' && request.method === 'POST') {
      let body;
      try { body = await readAiRequest(request); }
      catch (error) { return jsonResponse({ error: error instanceof AiRequestError ? error.message : 'invalid json' }, error instanceof AiRequestError ? error.status : 400); }
      const { questionText, officialExplanation, messages, userMessage } = body;

      // Эндпоинт ходит в Gemini по нашему ключу, то есть за наши деньги.
      // Свежие сборки приложения подписывают запрос заголовком x-install-secret
      // (значение задаётся секретом SHARED_SECRET и --dart-define при сборке).
      //
      // Версии, выпущенные до появления ключа, подписывать нечем, поэтому им
      // оставлен узкий проход: только разбор конкретного вопроса, без
      // свободного чата и с дневным потолком по адресу. Как только обновление
      // разойдётся по магазинам, проход выключается тумблером в разделе «ИИ»
      // (ai_legacy_open = off) — и посторонним не остаётся ничего.
      const appAuthorized = Boolean(env.SHARED_SECRET) &&
        safeEquals(request.headers.get('x-install-secret') || '', env.SHARED_SECRET);

      if (!appAuthorized) return jsonResponse({ error: 'forbidden' }, 403);
      const access = await aiQuota(request, env, body);
      if (access.response) {
        for (const [key, value] of Object.entries(CORS_HEADERS)) access.response.headers.set(key, value);
        return access.response;
      }

      const latestMessage = userMessage || [...messages].reverse().find(message => message.isUser)?.text || questionText;
      if (isExplicitCodeRequest(latestMessage)) {
        // Existing app versions display successful replies only when generated
        // is true. scopeBlocked identifies this server-owned refusal separately.
        return jsonResponse({ ok: true, reply: aiScopeRefusal(body.locale), generated: true, scopeBlocked: true, ...access.quota });
      }
      const systemPrompt = aiScopePrompt(body.locale);

      let reply = '';
      const geminiKey = env.GEMINI_API_KEY || env.AI_API_KEY;
      const activeModel = await getActiveAiModel(env);

      if (geminiKey) {
        try {
          const contents = aiScopeContents(body);

          const geminiResp = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${activeModel}:generateContent`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json', 'x-goog-api-key': geminiKey },
            signal: AbortSignal.timeout(AI_PROVIDER_TIMEOUT_MS),
            body: JSON.stringify({
              systemInstruction: {
                parts: [{ text: systemPrompt }]
              },
              contents,
              generationConfig: { ...aiGenerationConfig(activeModel), responseMimeType: 'application/json', responseSchema: AI_SCOPE_SCHEMA }
            })
          });

          const data = await geminiResp.json();
          if (geminiResp.ok) {
            reply = aiReply(data);
            if (data?.usageMetadata) {
              await trackStats(env, ctx, {
                kind: 'ai',
                model: activeModel,
                ...aiUsage(data),
                requestKind: (userMessage || messages.length) ? 'chat' : 'explain',
                ...(access.actor ? {
                  userType: access.actor.userType,
                  ...(access.actor.userId ? { userId: access.actor.userId } : {}),
                  ...(access.actor.userName ? { userName: access.actor.userName } : {}),
                  ...(access.actor.userEmail ? { userEmail: access.actor.userEmail } : {}),
                  ...(access.actor.provider ? { provider: access.actor.provider } : {}),
                  ...(access.actor.installationId ? { installationId: access.actor.installationId } : {}),
                  isPremium: access.actor.isPremium,
                } : {}),
              });
            }
          } else {
            console.error('Gemini API error', geminiResp.status, aiHttpFailure(geminiResp.status, data?.error));
          }
        } catch (e) {
          console.error('Gemini request failed', e?.name === 'TimeoutError' ? 'ai_timeout' : 'ai_unavailable');
        }
      }

      if (!reply) {
        if (!userMessage && !messages.length && officialExplanation) return jsonResponse({ ok: true, reply: officialExplanation, generated: false, aiUnavailable: true, ...access.quota });
        return jsonResponse({ error: 'ai_unavailable', generated: false, ...access.quota }, 503, { 'Retry-After': '10' });
      }

      return jsonResponse({
        ok: true,
        ...parseScopedAiReply(reply, body.locale),
        generated: true,
        model: activeModel,
        ...access.quota
      });
    }

    // ────────────────────── AI Admin API Endpoints ──────────────────────
    if (url.pathname === '/api/admin/ai/legacy' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      let cfg = {}; try { cfg = await request.json(); } catch (_) {}
      await env.INSTALLS.put('ai_legacy_open', cfg.open === false ? 'off' : 'on');
      return jsonResponse({ ok: true, open: cfg.open !== false });
    }

    if (url.pathname === '/api/admin/ai/legacy' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const flag = await env.INSTALLS.get('ai_legacy_open');
      return jsonResponse({ open: flag !== 'off', hasAppKey: Boolean(env.SHARED_SECRET) });
    }

    if (url.pathname === '/api/admin/ai/stats' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const data = await getAiAnalyticsStats(env);
      return jsonResponse(data);
    }

    if (url.pathname === '/api/admin/ai/logs' && request.method === 'GET') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const data = await getAiAnalyticsLogs(env);
      return jsonResponse(data);
    }

    if (url.pathname === '/api/admin/ai/logs/flush' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      const flushed = await flushStatsBuffer(env);
      return jsonResponse({ ok: true, flushed });
    }

    if (url.pathname === '/api/admin/ai/config' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      let body;
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'invalid json' }, 400); }
      const model = String(body.model || '').trim();
      if (!model || !isSupportedAiModel(model)) {
        return jsonResponse({ error: 'unsupported model' }, 400);
      }
      if (env.INSTALLS) {
        await env.INSTALLS.put('ai_config_model', model);
      }
      return jsonResponse({ ok: true, model });
    }

    if (url.pathname === '/api/admin/ai/test' && request.method === 'POST') {
      if (!await verifyAdminAuth(request, env)) return jsonResponse({ error: 'unauthorized' }, 401);
      let body;
      try { body = await request.json(); } catch (_) { return jsonResponse({ error: 'bad json' }, 400); }
      if (!body || typeof body !== 'object' || Array.isArray(body) || (body.prompt != null && typeof body.prompt !== 'string')) return jsonResponse({ error: 'invalid prompt' }, 400);
      const prompt = (body.prompt || 'Объясни в 2 строках знак 3.20 Обгон запрещен').slice(0, 4000);
      if (body.model !== undefined && !isSupportedAiModel(body.model)) return jsonResponse({ error: 'unsupported model' }, 400);
      const activeModel = body.model || await getActiveAiModel(env);
      const geminiKey = env.GEMINI_API_KEY || env.AI_API_KEY;
      if (!geminiKey) return jsonResponse({ error: 'no gemini key configured in env' }, 400);
      if (isExplicitCodeRequest(prompt)) return jsonResponse({ ok: true, model: activeModel, reply: aiScopeRefusal('ru'), scopeBlocked: true });

      const failed = reason => jsonResponse({ ok: false, model: activeModel, error: 'ai_unavailable',
        reason, message: AI_FAILURE_REASONS[reason] }, 503);

      try {
        const geminiResp = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${activeModel}:generateContent`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'x-goog-api-key': geminiKey },
          signal: AbortSignal.timeout(AI_PROVIDER_TIMEOUT_MS),
          body: JSON.stringify({
            systemInstruction: { parts: [{ text: aiScopePrompt('ru') }] },
            contents: aiScopeContents({ questionText: '', answers: [], officialExplanation: '', messages: [], userMessage: prompt }),
            generationConfig: { ...aiGenerationConfig(activeModel), responseMimeType: 'application/json', responseSchema: AI_SCOPE_SCHEMA }
          })
        });
        if (!geminiResp.ok) {
          const data = await geminiResp.json().catch(() => null);
          return failed(aiHttpFailure(geminiResp.status, data?.error));
        }
        const data = await geminiResp.json();
        if (data?.usageMetadata) {
          await trackStats(env, ctx, {
            kind: 'ai',
            model: activeModel,
            ...aiUsage(data),
            requestKind: 'admin_test',
            userType: 'admin',
            userId: 'admin',
            userName: 'Администратор (тест)',
          });
        }
        const reply = aiReply(data);
        if (!reply) return failed('ai_invalid_reply');
        return jsonResponse({ ok: true, model: activeModel, ...parseScopedAiReply(reply, 'ru') });
      } catch (error) {
        if (error?.name === 'TimeoutError') return failed('ai_timeout');
        if (error instanceof SyntaxError) return failed('ai_invalid_reply');
        return jsonResponse({ ok: false, model: activeModel, error: 'ai_unavailable' }, 503);
      }
    }

    if (url.pathname.startsWith('/go/')) {
      const storeKey = url.pathname.replace('/go/', '').toLowerCase().replace(/\/$/, '');
      const isSerbia = storeKey === 'rs-gplay' || storeKey === 'rs' || storeKey === 'rs-web';
      const isBelarus = storeKey === 'by-gplay' || storeKey === 'by' || storeKey === 'by-web';
      const app = isSerbia ? 'rs' : isBelarus ? 'by' : 'ru';
      const storeUrls = {
        rustore: 'https://www.rustore.ru/catalog/app/ru.pdd.pdd_app',
        gplay: 'https://play.google.com/store/apps/details?id=ru.pdd.pdd_app',
        googleplay: 'https://play.google.com/store/apps/details?id=ru.pdd.pdd_app',
        'rs-gplay': 'https://play.google.com/store/apps/details?id=rs.pdd.pdd_app',
        rs: 'https://play.google.com/store/apps/details?id=rs.pdd.pdd_app',
        'by-gplay': 'https://play.google.com/store/apps/details?id=by.pdd.pdd_app',
        by: 'https://play.google.com/store/apps/details?id=by.pdd.pdd_app',
        appstore: 'https://apps.apple.com/ru/app/id6792369533',
        apple: 'https://apps.apple.com/ru/app/id6792369533',
        web: 'https://pdd-drive.app/app/',
        'by-web': 'https://pdd-drive.online/',
        'rs-web': 'https://rs.pdd-drive.online/'
      };
      const destination = storeUrls[storeKey] || (isSerbia
        ? 'https://rs.pdd-drive.online/'
        : isBelarus ? 'https://pdd-drive.online/' : 'https://pdd-drive.app/links/');

      const rawRef = url.searchParams.get('ref') || '';
      let source = 'direct';
      let campaign = url.searchParams.get('utm_campaign') || '';
      if (url.searchParams.has('utm_source') && !rawRef) {
        source = marketingSource(url.searchParams.get('utm_source'));
      } else if (rawRef) {
        const parts = rawRef.split('_');
        const code = parts[0].toLowerCase();
        if (code === 'yt' || code === 'youtube') source = 'youtube';
        else if (code === 'tt' || code === 'tiktok') source = 'tiktok';
        else if (code === 'ig' || code === 'instagram') source = 'instagram';
        else if (code === 'tg' || code === 'telegram') source = 'telegram';
        else if (code === 'vk') source = 'vk';
        else source = marketingSource(code);
        if (parts.length > 1 && !campaign) campaign = parts.slice(1).join('_');
      }

      const userAgent = request.headers.get('user-agent') || '';
      const platform = /iphone|ipad|ipod/i.test(userAgent) ? 'ios' : /android/i.test(userAgent) ? 'android' : 'desktop';
      const country = request.headers.get('cf-ipcountry') || app.toUpperCase();

      const targetName = (storeKey === 'googleplay' || storeKey === 'gplay' || storeKey === 'rs-gplay' || storeKey === 'rs' || storeKey === 'by-gplay' || storeKey === 'by')
        ? 'gplay'
        : (storeKey === 'apple' || storeKey === 'appstore') ? 'appstore'
        : (storeKey === 'web' || storeKey === 'rs-web' || storeKey === 'by-web') ? 'web'
        : storeKey;

      if (!looksLikeBot(request, { userAgent })) {
        await trackStats(env, ctx, { kind: 'analytics', event: {
          type: 'click',
          app,
          source,
          campaign,
          medium: url.searchParams.get('utm_medium'),
          content: url.searchParams.get('utm_content'),
          landingPage: url.searchParams.get('landing_page'),
          referrerHost: url.searchParams.get('referrer_host'),
          target: targetName,
          platform,
          country
        } });
      }

      return Response.redirect(attributedDestination(destination, source, campaign, {
        marketingMedium: url.searchParams.get('utm_medium'),
        marketingContent: url.searchParams.get('utm_content'),
        landingPage: url.searchParams.get('landing_page'),
        referrerHost: url.searchParams.get('referrer_host'),
      }), 302);
    }

    // ────────────────────── Landing Analytics API (/api/track) ──────────────────────
    
    if (url.pathname === '/api/track' && request.method === 'POST') {
      let body;
      try { body = await request.json(); } catch (_) {
        return jsonResponse({ error: 'invalid json' }, 400);
      }
      if (!['view', 'click'].includes(body.type)) return jsonResponse({ error: 'invalid event type' }, 400);


      if (looksLikeBot(request, body)) {
        return jsonResponse({ ok: true, bot: true });
      }

      const country = request.headers.get('cf-ipcountry') || 'RU';
      body.country = country;

      await trackStats(env, ctx, { kind: 'analytics', event: body });
      return jsonResponse({ ok: true });
    }

    if (url.pathname === '/api/views' && request.method === 'GET') {
      const slugs = String(url.searchParams.get('slugs') || '')
        .split(',').map(s => s.trim()).filter(s => ARTICLE_SLUG_RE.test(s)).slice(0, 50);
      const out = {};
      if (env.INSTALLS && slugs.length) {
        const vals = await Promise.all(slugs.map(s => env.INSTALLS.get(`views:${s}`)));
        slugs.forEach((s, i) => { out[s] = parseInt(vals[i], 10) || 0; });
      }
      return jsonResponse(out, 200, {
        'Access-Control-Allow-Methods': 'GET, OPTIONS',
        'Cache-Control': 'public, max-age=60',
      });
    }

    // ────────────────────── Original GET/POST routes ──────────────────────
    if (request.method === 'GET') {
      // Ручной прогон проверки отзывов
      // Отчёт и опрос отзывов — служебные: раньше их мог дёрнуть кто угодно
      // (чтение всей статистики, спам в Telegram). Только с паролем админа.
      if ((url.searchParams.has('reviews') || url.searchParams.has('report'))
          && !await verifyAdminAuth(request, env)) {
        return jsonResponse({ error: 'unauthorized' }, 401);
      }
      if (url.searchParams.get('reviews') === 'check' || url.searchParams.get('send') === 'true') return jsonResponse({ error: 'use authenticated POST' }, 405);

      // Предпросмотр или ручной запуск суточного отчёта
      const reportParam = url.searchParams.get('report');
      if (reportParam === 'daily' || reportParam === 'evening') {
        const msg = await buildDailyReport(env);

        return new Response(msg, {
          status: 200,
          headers: { 'content-type': 'text/plain; charset=utf-8' },
        });
      }

      return new Response('pdd-install-notifier: ok', { status: 200 });
    }
    if (request.method !== 'POST') {
      return jsonResponse({ error: 'method not allowed' }, 405);
    }
    if (!env.BOT_TOKEN || !env.CHAT_ID) {
      return jsonResponse({ error: 'server not configured' }, 500);
    }
    // Ключ приложения (SHARED_SECRET) появился позже, чем вышли первые версии.
    // Поэтому: прислали ключ — он обязан быть верным; не прислали — пускаем,
    // пока в разделе «ИИ» включено «пускать приложения без ключа». Иначе
    // установленные сборки разом перестали бы слать пинги и жалобы.
    if (env.SHARED_SECRET) {
      const got = request.headers.get('x-install-secret');
      if (got) {
        if (!safeEquals(got, env.SHARED_SECRET)) {
          return jsonResponse({ error: 'forbidden' }, 403);
        }
      } else {
        const legacyOpen = env.INSTALLS ? (await env.INSTALLS.get('ai_legacy_open')) !== 'off' : true;
        if (!legacyOpen) {
          return jsonResponse({ error: 'forbidden' }, 403);
        }
      }
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return jsonResponse({ error: 'invalid json' }, 400);
    }

    // Жалоба на вопрос. Обрабатываем ПЕРВОЙ, до всех фильтров установок
    if (body.kind === 'report') {
      const text = String(body.message || '').trim();
      if (!text) return jsonResponse({ error: 'empty message' }, 400);

      if (!(await reportAllowed(env, body.install_id))) {
        return jsonResponse({ ok: true, throttled: true });
      }

      // Identity comes only from a verified session and the server profile.
      // Old clients and guests may still report without an Authorization header.
      let reporter = null;
      try {
        const session = await readSession(request, env);
        if (session?.user?.id) {
          reporter = session.user;
          const raw = await env.INSTALLS.get('user:' + reporter.id);
          const stored = raw ? JSON.parse(raw) : null;
          if (stored?.id === reporter.id) reporter = { ...reporter, ...stored };
        }
      } catch (_) { /* Account lookup must not prevent sending a complaint. */ }
      const tg = await sendTelegram(env, buildReportMessage(body, reporter), null, { topic: 'reports', photoUrl: reportQuestionDetails(body)?.photoUrl });
      if (!tg.ok) {
        const detail = await tg.text();
        return jsonResponse({ error: 'telegram failed', detail }, 502);
      }
      await trackStats(env, ctx, { kind: 'analytics', event: { type: 'report', app: detectAppCode(body), platform: body.platform } });
      return jsonResponse({ ok: true, reported: true });
    }

    // Updates and ambiguous old first launches are recorded separately and
    // never increment new-installation counters. IDs deduplicate every category.

    // Веб-пинги
    if (isWebRequest(body)) {
      return jsonResponse({ ok: true, web: true, ignored: true });
    }

    // Считаем ТОЛЬКО установки из настоящих магазинов
    const store = normalizeStore(body.source, body.platform);
    if (!store || looksLikeEmulator(body.device)) {
      return jsonResponse({ ok: true, ignored: true, reason: 'not-a-store-install' });
    }
    body.source = store;
    if (typeof body.install_id !== 'string' || !body.install_id || body.install_id.length > 256) {
      return jsonResponse({ error: 'missing or invalid install_id' }, 400);
    }

    const appCode = detectAppCode(body);

    const installEvent = sanitizeAnalyticsEvent({
      type: 'install', kind: installKind(body), app: appCode, source: store,
      ...acquisitionFields(body), campaign: body.marketingCampaign,
      platform: body.platform || 'android', country: body.country || appCode,
    });
    const number = await assignNumber(env, body.install_id, appCode, installEvent);

    // Повтор того же install_id — номер уже выдан, в чат не дублируем.
    if (!number.isNew) {
      return jsonResponse({ ok: true, duplicate: true, number: number.value });
    }

    // TrafficState commits the analytics outbox with the number atomically.
    if (env.INSTALLS && !env.TRAFFIC) {
      await trackStats(env, ctx, { kind: 'analytics', event: {
        type: 'install',
        kind: installKind(body),
        app: appCode,
        source: store,
        ...acquisitionFields(body),
        campaign: body.marketingCampaign,
        platform: body.platform || 'android',
        country: body.country || appCode,
      } });
    }

    // Мгновенная отправка в Telegram отключена в пользу суточной сводки (22:00 МСК)
    return jsonResponse({ ok: true, number: number.value });
  },

  // Суточная сводка — крон в 22:00 МСК (19:00 UTC)
  async scheduled(event, env, ctx) {
    if (!env.INSTALLS) return;
    if (new Date(event.scheduledTime || Date.now()).getUTCMinutes() === 0) {
      if (event.cron === HOURLY_CRON) {
        ctx.waitUntil(cronTask('task_lifecycle', () => maintainTaskLifecycle(env, event.scheduledTime || Date.now())));
      }
      ctx.waitUntil(cronTask('cloudflare_billing', () => getCloudflareBilling(env)));
      ctx.waitUntil(cronTask('economy_fx', () => getUsdRate(env)));
    }

    // Закрытие недельного рейтинга (итоговые места → ачивка «Покоритель
    // рейтинга»): раз в неделю, в пн 00:05 МСК, и страховкой в суточный запуск.
    if (event.cron !== HOURLY_CRON) {
      ctx.waitUntil(cronTask('game_week', () => closeFinishedGameWeeks(env, gameWeekKey, readGameBoard, rankGameBoard)));
      ctx.waitUntil(cronTask('rating_season', () => closeFinishedRatingSeasons(env, event.scheduledTime || Date.now())));
      if (event.cron === WEEKLY_CRON) return;
    }

    // Триггер автопостинга: проверяет расписание и продолжает оборвавшиеся
    // публикации (у Instagram уходит несколько минут только на кодирование).
    if (event.cron === HOURLY_CRON) {
      const notify = (text, key, options) => sendTelegram(env, text, key, options);
      ctx.waitUntil(cronTask('apple_resubscription', () => reconcileAppleResubscription(env)));
      ctx.waitUntil(cronTask('lava_recheck', () => recheckLavaPayment(env)));
      ctx.waitUntil(cronTask('vps_monitor', () => monitorVps(env, notify)));
      ctx.waitUntil(cronTask('public_api', () => monitorPublicApi(env, notify)));
      ctx.waitUntil(cronTask('lava_catalog', () => monitorLavaCatalog(env, notify, event.scheduledTime || Date.now())));
      const ensureExpenseTopic = () => env.TELEGRAM.get(env.TELEGRAM.idFromName(telegramChatId(env))).fetch('https://telegram/expense-topic');
      ctx.waitUntil(cronTask('expense_notifications', () => postNewExpenses(env, notify, ensureExpenseTopic, { now: event.scheduledTime || Date.now() })));
      if (env.STORE_REVIEWS_ENABLED) ctx.waitUntil(cronTask('reviews', () => pollStoreReviews(env)));
      // Keep fresh public signing keys available across isolates before login.
      ctx.waitUntil(cronTask('provider_keys', () => refreshProviderKeyCaches(env).then(results => {
        for (const [provider, result] of Object.entries(results)) {
          console.log(JSON.stringify({ event: 'auth_keys_refresh', provider,
            ok: result.ok, ...(result.code ? { code: result.code } : {}) }));
        }
      })));
      // Separate failure reporting, same sequential load on KV and AccountState.
      // Observe both outcomes of the first task without replaying any mutations.
      const payments = cronTask('reconcile', () => reconcilePayments(env));
      const subscriptions = () => cronTask('reconcile', () => reconcileSubscriptions(env));
      ctx.waitUntil(payments);
      ctx.waitUntil(payments.then(subscriptions, subscriptions));
      // An alert failure must not block subscriptions or replay account work.
      ctx.waitUntil(payments.then(scan => cronTask('platega_monitor',
        () => monitorPlatega(env, notify, scan, event.scheduledTime || Date.now())), () => {}));
      ctx.waitUntil(cronTask('retention', scanRetention(env)));
      if (env.TELEGRAM && env.BOT_TOKEN && env.CHAT_ID) {
        const queue = env.TELEGRAM.get(env.TELEGRAM.idFromName(telegramChatId(env)));
        ctx.waitUntil(cronTask('subscription_topic', () => queue.fetch('https://telegram/subscription-topic').then(response => {
          if (!response.ok) throw new Error('subscription topic unavailable');
        })));
      }
      let origin = DEFAULT_WORKER_ORIGIN;
      try {
        const settings = JSON.parse(await env.INSTALLS.get('social:settings'));
        if (settings && settings.workerOrigin) origin = settings.workerOrigin;
      } catch (_) {}
      ctx.waitUntil(cronTask('autopost', () => runAutoPost(env, origin, (text, options = {}) => sendTelegram(env, text, null, { ...options, topic: 'errors' }))));
      ctx.waitUntil(cronTask('threads', () => runThreadsSchedule(env, (text) => sendTelegram(env, text))));
      if (env.NOTIFICATIONS) {
        ctx.waitUntil(cronTask('notifications', () =>
          env.NOTIFICATIONS.get(env.NOTIFICATIONS.idFromName('admin-notifications'))
            .fetch('https://notifications/alarm')
            .then(response => { if (!response.ok) throw new Error('notifications task failed'); })
        ));
      }
      if (env.BOT_TOKEN && env.CHAT_ID) ctx.waitUntil(cronTask('daily_report', () => finishPendingDailyReport(env)));
      return;
    }

    if (!env.BOT_TOKEN || !env.CHAT_ID) return;

    ctx.waitUntil(cronTask('reviews', () => pollReviews(env)));
    // Фоновые сбои за сутки (связь или устройство человека) — одной строкой в подчат ошибок.
    ctx.waitUntil(cronTask('error_digest', () => sendErrorDigest(env)));

    // If stats are still draining, preserve this report and retry from the
    // existing five-minute cron instead of publishing incomplete totals.
    await env.INSTALLS.put('tg:daily_pending', JSON.stringify({ scheduledTime: event.scheduledTime || Date.now() }));
    await finishPendingDailyReport(env);
  },
};

export async function executeAccountEffect(effect, env) {
  if (effect.kind === 'rating-profile') {
    return refreshRatingProfile(env, effect.user, effect.rating);
  }
  if (effect.kind === 'retention-cleanup') {
    const { userId, week, rating } = effect;
    if (rating) {
      for (const [prefix, target] of [['cohort:', rating.activeCohort], ['season:', rating.activeSeason], ['school:', rating.schoolGroupId]]) {
        if (target) await ratingRpc(env, prefix + target, 'delete', { userId });
      }
    }
    await deleteGamePlayer(env, week, userId);
    await deleteGameBest(env, userId);
    const users = JSON.parse(await env.INSTALLS.get('users_list') || 'null');
    if (Array.isArray(users) && users.includes(userId)) {
      await env.INSTALLS.put('users_list', JSON.stringify(users.filter(value => value !== userId)));
    }
    return;
  }
  if (effect.kind === 'support-delete') return purgeSupport(env, effect.userId, effect.deletedAt);
  if (effect.kind === 'apple-revoke') return executeAppleRevocation(env, effect.authorization);
  if (effect.kind === 'telegram') {
    const response = await sendTelegram(env, effect.text, effect.dedupKey, effect.options);
    if (!response.ok) throw new Error('telegram queue unavailable');
  } else if (effect.kind === 'stats') await trackStats(env, null, effect.item);
  else if (effect.kind === 'registration') await trafficRequest(env, 'counter:registered_users', 'install', {
    installId: effect.user.id, legacyKey: 'notified_reg:' + effect.user.id, registrationUser: effect.user,
  });
  else if (effect.kind === 'rating-award') {
    if (!env.RATING) return null;
    const alloc = await ratingRpc(env, `dir:${effect.week}:${effect.league}`, 'allocate', { userId: effect.userId, now: effect.now });
    const cohortRes = await ratingRpc(env, 'cohort:' + alloc.cohortId, 'award', {
      userId: effect.userId,
      profile: effect.profile,
      delta: effect.awarded,
      opId: effect.opId,
      now: effect.now,
    });
    if (!cohortRes?.expired) {
      const seasonRes = await ratingRpc(env, 'season:' + effect.season, 'award', {
        userId: effect.userId,
        profile: effect.profile,
        league: effect.league,
        delta: effect.awarded,
        opId: effect.opId,
        now: effect.now,
      });
      if (effect.schoolGroupId) {
        await ratingRpc(env, 'school:' + effect.schoolGroupId, 'upsert', {
          userId: effect.userId, profile: effect.profile, league: effect.league,
          week: effect.week, weekScore: cohortRes.score ?? effect.weekScore ?? 0,
          season: effect.season, seasonScore: seasonRes?.score ?? effect.seasonScore ?? 0, now: effect.now,
        });
      }
      return {
        week: effect.week,
        cohortId: alloc.cohortId,
        season: effect.season,
        weekScore: cohortRes.score ?? effect.weekScore ?? 0,
        seasonScore: seasonRes?.score ?? effect.seasonScore ?? 0,
      };
    }
    return null;
  }
  else if (effect.kind === 'rating-delete') await deleteUserFromRating(env, effect.userId, effect.rating);
  else throw new Error('unknown account effect');
}

export async function handleAccountRating(path, request, env) {
  const userId = env.__ACCOUNT_ID;
  const body = await request.json().catch(() => ({}));
  const now = Number.isFinite(body.now) ? Number(body.now) : Date.now();
  const rawUser = await env.INSTALLS.get('user:' + userId);
  const userRecord = rawUser ? JSON.parse(rawUser) : {
    id: userId,
    name: body.name || body.profile?.name || 'Игрок',
    provider: userId.split('_')[0],
    createdAt: new Date(now).toISOString(),
  };
  const rawProgress = await env.INSTALLS.get('user_progress:' + userId);
  const progress = rawProgress ? JSON.parse(rawProgress) : null;
  const { rating, isNew } = await readUserRating(env, userId, { existingProgress: progress, now });

  if (path === '/_account/rating-school') {
    const nextGroupId = body.group?.id || null;
    const prevGroupId = rating.schoolGroupId;
    if (prevGroupId && prevGroupId !== nextGroupId && env.RATING) {
      await ratingRpc(env, 'school:' + prevGroupId, 'delete', { userId }).catch(() => {});
    }
    rating.schoolGroupId = nextGroupId;
    if (nextGroupId && env.RATING) {
      const cw = ratingWeekKey(now);
      const cs = ratingSeasonKey(now);
      await ratingRpc(env, 'school:' + nextGroupId, 'upsert', {
        userId,
        profile: { name: userRecord.name || body.profile?.name || 'Игрок', ...gameProfile(userRecord, now) },
        league: rating.league,
        week: cw,
        weekScore: rating.activeWeek === cw ? rating.weekScore : 0,
        season: cs,
        seasonScore: rating.activeSeason === cs ? rating.seasonScore : 0,
        now,
      }).catch(() => {});
    }
    if (isNew || prevGroupId !== nextGroupId) await saveUserRating(env, userId, rating);
    return jsonResponse({ ok: true, schoolGroupId: rating.schoolGroupId });
  }

  if (path === '/_account/rating-game') {
    const settled = await settleUserPeriods(env, userId, userRecord, rating, now);
    const opId = typeof body.opId === 'string' && body.opId ? body.opId : crypto.randomUUID();
    const award = awardGameRatingPoints(rating, {
      opId,
      runId: body.runId,
      rawDelta: body.rawDelta,
      mode: body.mode,
      streakDays: progress?.streak?.current || 0,
      now,
    });
    if (award.awarded > 0 && env.RATING) {
      try {
        await dispatchRatingAward(env, userId, userRecord, rating, award.awarded, now, { opId });
      } catch (_) {
        if (env.__DURABLE_EFFECTS) {
          env.__DURABLE_EFFECTS.push({
            kind: 'rating-award',
            opId,
            userId,
            profile: { name: userRecord.name || 'Игрок', ...gameProfile(userRecord, now) },
            league: rating.league,
            schoolGroupId: rating.schoolGroupId,
            week: ratingWeekKey(now),
            season: ratingSeasonKey(now),
            weekScore: rating.weekScore,
            seasonScore: rating.seasonScore,
            awarded: award.awarded,
            now,
          });
        }
      }
    }
    if (isNew || settled.ratingChanged || award.awarded > 0 || (body.opId && !award.deduped)) {
      await saveUserRating(env, userId, rating);
    }
    if (settled.userChanged) await putUserRecord(env, userRecord);
    return jsonResponse({
      ok: true,
      ratingAwarded: award.awarded,
      rating: buildRatingOverviewPayload({ rating, cohort: null, schoolGroup: null, now }),
    });
  }

  return jsonResponse({ error: 'not found' }, 404);
}

// Only invoked over the private Durable Object binding after account routing.
export async function handleAccountHttp(request, env) {
  env = checkoutScope(request, env);
  if (!env) return jsonResponse({ error: 'forbidden' }, 403);
  return workerHandlers.fetch(request, env, { waitUntil: () => {
    // Account effects must be persisted in the primary transaction. Starting a
    // storage repair in this event (even via waitUntil) can break its output gate.
    throw new Error('account background work requires durable outbox');
  } });
}
// Called only inside AccountState. External cleanup starts after the deletion commits.
export async function eraseInactiveAccount(env, userId, rating) {
  await revokeUserSessions(env, userId);
  await deleteAccountDocuments(env, userId, { deferApple: true });
  env.__DURABLE_EFFECTS.push({ kind: 'retention-cleanup', userId, week: gameWeekKey(),
    rating: rating && { activeCohort: rating.activeCohort, activeSeason: rating.activeSeason, schoolGroupId: rating.schoolGroupId } });
}

export async function handleAccountMaintenance(path, request, env) {
  if (path === '/_account/apple-resubscription') {
    const { transactionId, productId } = await request.json();
    const user = JSON.parse(await env.INSTALLS.get('user:' + env.__ACCOUNT_ID) || 'null');
    if (!user || user.id !== env.__ACCOUNT_ID) return jsonResponse({ error: 'missing profile' }, 410);
    const ref = { store: 'appstore', country: 'ru', productId, transactionId };
    const verified = await withStoreDeadline(verifyStorePurchase(ref, env, user.id, { refresh: true }), PURCHASE_VERIFY_DEADLINE_MS);
    if (!verified.resubscriptionProof || verified.orderId !== transactionId || verified.reference.paid !== true ||
        verified.accountToken.toLowerCase() !== await accountTokenForUserId(user.id)) {
      return jsonResponse({ error: 'unconfirmed purchase' }, 403);
    }
    const entry = entitlementsOf(user).appstore;
    if (user.verifiedPurchases?.appstore?.transactionId === transactionId &&
        entry?.expiresAt === verified.expiresAt) return jsonResponse({ ok: true });
    if (entry && !(Date.parse(entry.expiresAt) < Date.now())) return jsonResponse({ error: 'active subscription' }, 409);
    const claims = env.PURCHASE_CLAIMS;
    const lookup = await claims.get(claims.idFromName(verified.key)).fetch('https://purchase-claims/owner');
    if (!lookup.ok || !(await lookup.json()).userId) return jsonResponse({ error: 'missing owner' }, 409);
    const current = await claimPurchase(env, user.id, verified);
    if (current.orderId !== transactionId || !current.active || current.reference.paid !== true) {
      return jsonResponse({ error: 'purchase changed' }, 409);
    }
    setEntitlement(user, 'appstore', storeEntitlementExpiry(current));
    user.verifiedPurchases = { ...user.verifiedPurchases, appstore: current.reference };
    user.verifiedPurchase = current.reference;
    user.storeVerifiedAt = Date.now();
    user.storeVerifiedAtByStore = { ...user.storeVerifiedAtByStore, appstore: user.storeVerifiedAt };
    user.autoRenewEnabled = current.autoRenewEnabled;
    if (current.purchaseDate > (Date.parse(user.purchasedAt) || 0)) user.purchasedAt = new Date(current.purchaseDate).toISOString();
    await putUserRecord(env, user);
    const trialConversion = await observeSubscription(env, user, current, sendTelegram);
    await logStorePurchase(env, user, current, { trialConversion });
  } else if (path === '/_account/iap-event') {
    const { reference, key, renewalEvent } = await request.json();
    const raw = await env.INSTALLS.get('user:' + env.__ACCOUNT_ID);
    if (!raw) return jsonResponse({ error: 'account deleted' }, 410);
    const user = JSON.parse(raw);
    const verified = await withStoreDeadline(verifyStorePurchase(reference, env, user.id, { refresh: true }), PURCHASE_VERIFY_DEADLINE_MS);
    if (verified.key !== key) return jsonResponse({ error: 'wrong subscription' }, 403);
    const ownerResponse = await env.PURCHASE_CLAIMS.get(env.PURCHASE_CLAIMS.idFromName(key)).fetch('https://purchase-claims/owner');
    if (!ownerResponse.ok || (await ownerResponse.json()).userId !== user.id) return jsonResponse({ error: 'wrong account' }, 403);
    const access = await mergePlaySubscriptions(env, user, verified);
    setEntitlement(user, reference.store, storeEntitlementExpiry(access));
    user.verifiedPurchases = { ...(user.verifiedPurchases || {}), [reference.store]: access.reference };
    user.storeVerifiedAtByStore = { ...(user.storeVerifiedAtByStore || {}), [reference.store]: Date.now() };
    user.verifiedPurchase = access.reference; user.storeVerifiedAt = Date.now(); user.autoRenewEnabled = access.autoRenewEnabled;
    await putUserRecord(env, user);
    const trialConversion = await observeSubscription(env, user, verified, sendTelegram);
    const revenueTracked = await trackStoreRevenue(env, user, verified);
    if (trialConversion || (renewalEvent && verified.orderId &&
        (reference.store === 'googleplay' || (verified.renewal && reference.transactionId === verified.orderId)))) {
      await logStorePurchase(env, user, { ...verified, renewal: true }, { revenueTracked, trialConversion });
    }
  } else if (path === '/_account/refresh') {
    const raw = await env.INSTALLS.get('user:' + env.__ACCOUNT_ID);
    if (raw) await refreshUserStoreEntitlement(env, JSON.parse(raw));
  } else {
    const { orderId, retryStatus } = await request.json();
    const raw = await env.INSTALLS.get('pay_order:' + orderId);
    if (raw) {
      const order = JSON.parse(raw);
      if (order.userId !== env.__ACCOUNT_ID) return jsonResponse({ error: 'wrong account' }, 403);
      const paymentProbe = { allowRetry: retryStatus === true };
      try {
        await refreshPaymentOrder(env, order, { jsonResponse, sendTelegram, esc, trackStats, paymentProbe });
      } catch (error) {
        // A 5xx keeps AccountState's rollback semantics. Never convert a
        // storage failure or a payload/ownership mismatch into success.
        if (!(error instanceof PaymentError) || !error.diagnosticCode) throw error;
        return jsonResponse({ ok: false }, 503, {
          'x-pdd-sbp-check': 'deferred', 'x-pdd-sbp-retried': paymentProbe.retried ? '1' : '0',
        });
      }
      return jsonResponse({ ok: true }, 200, {
        'x-pdd-sbp-check': paymentProbe.deferred ? 'deferred' : paymentProbe.checked ? 'checked' : 'skipped',
        'x-pdd-sbp-retried': paymentProbe.retried ? '1' : '0',
      });
    }
  }
  return jsonResponse({ ok: true });
}

// Capture response failures and unexpected exceptions without reading request
// credentials, URLs with query parameters, receipts, or exception messages.
export default {
  async fetch(request, env, ctx) {
    const path = new URL(request.url).pathname;
    env = checkoutScope(request, env);
    if (!env) return jsonResponse({ error: 'forbidden' }, 403);
    const operation = /^\/api\/[a-z/-]{1,100}$/.test(path) ? path.slice(1).replaceAll('/', '.') : 'worker.request';
    const notify = async (status, code, context = {}) => {
      if (path === '/api/diagnostics') return;
      let session = null;
      try { session = await readSession(request, env); } catch (_) {}
      if (status < 500 && !session) return;
      const diagnosticId = crypto.randomUUID();
      const category = /purchase|pay-|platega/.test(path) || path === '/api/user/lava' ||
        ['/api/lava/create', '/api/lava/status', '/api/lava/cancel'].includes(path) ? 'purchase' : 'infrastructure';
      return deferIncident(ctx, env, { origin: 'server', category, operation, status, code, userId: session?.user?.id, user: session?.user, diagnosticId, context });
    };
    // Identity lookup and Telegram delivery can hit the same failed storage.
    // Keep the entire reporting chain alive without delaying the API response.
    const reportFailure = (status, code, context) => {
      const task = notify(status, code, context);
      if (ctx?.waitUntil) { ctx.waitUntil(task); return; }
      return task;
    };
    const trace = {};
    try {
      const response = await routeAccountRequest(request, env, { sessionAccountId, verifyAdminAuth }) || await workerHandlers.fetch(request, env, ctx, trace);
      if (!isIncidentReported(response) && path !== '/api/auth/session' && (response.status >= 500 || (path === '/api/user/purchase' && [400, 403, 409, 422].includes(response.status)))) {
        let code = 'http_' + response.status;
        try {
          const details = await response.clone().json();
          const reason = details.error;
          if (response.status === 502 && reason === 'provider_unavailable') {
            // The account object sets the marker only after parsing an allowed
            // operation. Never re-read a payment request or copy response data.
            const step = path === '/api/user/lava' ? response.headers.get('x-pdd-lava-step')
              : path.match(/^\/api\/lava\/(create|status|cancel)$/)?.[1];
            if (['checkout', 'create', 'status', 'cancel'].includes(step)) code = 'lava_provider_unavailable:' + step;
            const stage = response.headers.get('x-pdd-lava-stage');
            if (step && ['lava_catalog', 'lava_verify'].includes(stage)) {
              trace.stage = stage;
              Object.assign(trace, lavaFailure(response.headers.get('x-pdd-lava-reason'), Number(response.headers.get('x-pdd-lava-status'))));
            }
          }
          if (path === '/api/admin/ai/test' && reason === 'ai_unavailable' && Object.hasOwn(AI_FAILURE_REASONS, details.reason)) code = details.reason;
          const allowed = ['purchase owner not ready', 'purchase reference not ready', 'store status unavailable', 'store verification unavailable', 'store verification timeout', 'store verification not configured', 'purchase ownership not configured', 'purchase ownership unavailable', 'purchase belongs to another account', 'legacy purchase owner required', 'unknown product', 'wrong product', 'wrong transaction', 'wrong subscription', 'invalid transaction', 'missing purchase token', 'payment provider unavailable', 'payment provider error'];
          if (allowed.includes(reason)) code = reason.replaceAll(' ', '_');
        } catch (_) {}
        await reportFailure(response.status, code, trace);
      }
      const result = await secureResponse(request, response);
      result.headers.delete(incidentReportedHeader);
      result.headers.delete('x-pdd-lava-step');
      for (const key of lavaHeaders) result.headers.delete(key);
      return result;
    } catch (error) {
      if (error instanceof HttpFailure) return secureResponse(request, error.response());
      const code = errorCode(error), context = { ...serverErrorContext(error), ...trace };
      const status = ['durable_storage_timeout', 'durable_overloaded', 'durable_retryable', 'durable_memory_exhausted', 'cloudflare_internal_error', 'support_read_unavailable'].includes(code) ? 503 : 500;
      console.error('Worker request failed', JSON.stringify({ operation, code, ...context }));
      await reportFailure(status, code, context);
      return secureResponse(request, jsonResponse({ error: 'server unavailable' }, status,
        status === 503 && (request.method === 'GET' || (request.method === 'POST' && path === '/api/user/progress/sync'))
          ? { 'Retry-After': ['durable_overloaded', 'durable_memory_exhausted', 'cloudflare_internal_error'].includes(code) ? '5' : '1' } : {}));
    }
  },
  async scheduled(event, env, ctx) {
    const notify = error => {
      const reconcile = error instanceof ReconcilePageFailure;
      const cause = reconcile ? error.cause : error;
      const task = reconcile ? 'reconcile:' + error.stage : error?.cronTask;
      const code = errorCode(cause) + (reconcile || CRON_TASKS.has(task) ? ':' + task : '');
      const operation = event.cron === HOURLY_CRON ? 'maintenance' : event.cron === WEEKLY_CRON ? 'game_week' : 'daily_report';
      return deferIncident(ctx, env, { category: 'infrastructure', operation: 'cron.' + operation, code, context: serverErrorContext(cause) });
    };
    const guardedContext = { waitUntil: task => ctx.waitUntil(Promise.resolve(task).catch(notify)) };
    // Команды выгрузки журнала ошибок из Telegram (/export_day, /export_all).
    ctx.waitUntil(pollErrorCommands(env)
      .then(result => { if (result && !result.ok) console.error('Command poll failed', result.status || result.reason); })
      .catch(error => console.error('Command poll unavailable', errorCode(error))));
    try { await workerHandlers.scheduled(event, env, guardedContext); }
    catch (error) { await notify(error); }
  },
};
