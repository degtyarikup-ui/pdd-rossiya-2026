import { loginGeneration } from './account_state.js';
// Авторизация через Telegram-бота (@pdda_bot): генерация одноразовой ссылки,
// приём команды /start через Webhook и подтверждение сессии для мобильного приложения.

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'content-type, x-install-secret, authorization',
  'Access-Control-Max-Age': '86400',
};

function reply(body, status = 200) {
  return Response.json(body, {
    status,
    headers: { 'Cache-Control': 'no-store', ...CORS_HEADERS },
  });
}

function escapeHtml(s) {
  return String(s ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

export function telegramAuthToken(env) {
  return env?.TELEGRAM_AUTH_BOT_TOKEN || env?.BOT_TOKEN || '';
}

export function telegramBotUsername(env) {
  return env?.TELEGRAM_BOT_USERNAME || 'pdda_bot';
}

const SESSION_SECONDS = 30 * 86400;

// Состояние входа (nonce) живёт в Durable Object: у KV согласованность
// «в конечном счёте» — подтверждение из вебхука доходило до опроса минутами.
// Без привязки TG_AUTH (тесты) используется KV.
export class TelegramAuthState {
  constructor(state) { this.state = state; }
  async fetch(request) {
    const body = await request.json();
    if (body.op === 'put') await this.state.storage.setAlarm(Date.now() + 300000);
    return this.state.storage.transaction(storage => this.operate(body, storage));
  }
  async alarm() { await this.state.storage.deleteAll(); }
  async operate({ op, entry }, storage) {
    const cur = await storage.get('e');
    const alive = cur && cur.expiresAt > Date.now() ? cur : null;
    if (op === 'complete') {
      if (!alive || !alive.verifier || alive.verifier !== entry?.verifier || alive.status !== 'confirmed') return Response.json({ entry: null });
      if (!alive.result) {
        alive.result = entry.result;
        await storage.put('e', alive);
      }
      return Response.json({ entry: alive });
    }
    if (op === 'put') {
      // A duplicate webhook cannot overwrite a confirmation or a saved result.
      if (alive?.status === 'confirmed') return Response.json({ ok: true });
      await storage.put('e', { ...entry, expiresAt: alive?.expiresAt || Date.now() + 300000 });
      return Response.json({ ok: true });
    }
    if (!alive && cur) await storage.delete('e');
    if (op === 'claim' && alive?.status === 'confirmed') await storage.delete('e');
    return Response.json({ entry: alive });
  }
}

function authStub(env, nonce) {
  return env.TG_AUTH.get(env.TG_AUTH.idFromName(nonce));
}
async function authOp(env, nonce, op, entry) {
  const r = await authStub(env, nonce).fetch('https://do/', { method: 'POST', body: JSON.stringify({ op, entry }) });
  return (await r.json()).entry || null;
}
async function authGet(env, nonce) {
  if (env.TG_AUTH) return authOp(env, nonce, 'get');
  const raw = await env.INSTALLS.get('tg_auth:' + nonce);
  try { return raw ? JSON.parse(raw) : null; } catch { return null; }
}
async function authPut(env, nonce, entry) {
  if (env.TG_AUTH) return authOp(env, nonce, 'put', entry);
  await env.INSTALLS.put('tg_auth:' + nonce, JSON.stringify(entry), { expirationTtl: 300 });
}
async function authClaim(env, nonce) {
  if (env.TG_AUTH) return authOp(env, nonce, 'claim');
  const entry = await authGet(env, nonce);
  if (entry?.status === 'confirmed') await env.INSTALLS.delete('tg_auth:' + nonce);
  return entry;
}

// Секрет вебхука Telegram (заголовок X-Telegram-Bot-Api-Secret-Token): без него
// любой, кто знает ключ приложения, мог подделать «нажатие Start» от чужого id.
export async function telegramWebhookSecret(env) {
  const base = env?.TELEGRAM_WEBHOOK_SECRET || env?.SESSION_SECRET;
  if (!base) return '';
  const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(base), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const sig = new Uint8Array(await crypto.subtle.sign('HMAC', key, new TextEncoder().encode('tg-webhook-v1')));
  return [...sig].map(b => b.toString(16).padStart(2, '0')).join('');
}

export async function telegramWebhookVerified(request, env) {
  const expected = await telegramWebhookSecret(env);
  const got = request.headers.get('x-telegram-bot-api-secret-token') || '';
  if (!expected || got.length !== expected.length) return false;
  let diff = 0;
  for (let i = 0; i < expected.length; i++) diff |= expected.charCodeAt(i) ^ got.charCodeAt(i);
  return diff === 0;
}

// Регистрирует вебхук с секретом (раз в сутки, при попытке входа).
async function ensureWebhookSecret(request, env) {
  const token = telegramAuthToken(env);
  const secret = await telegramWebhookSecret(env);
  if (!token || !secret || await env.INSTALLS.get('tg:webhook_secret_set')) return;
  const resp = await fetch(`https://api.telegram.org/bot${token}/setWebhook`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      url: `https://${new URL(request.url).host}/api/telegram/webhook`,
      allowed_updates: ['message', 'callback_query'],
      secret_token: secret,
    }),
    signal: AbortSignal.timeout(8000),
  }).catch(() => null);
  const data = await resp?.json().catch(() => ({}));
  if (data?.ok) await env.INSTALLS.put('tg:webhook_secret_set', '1', { expirationTtl: 86400 });
}

function loginPurpose(env) {
  return env.__LAVA_LOGIN ? 'lava' : env.__SBP_CHECKOUT ? 'sbp' : undefined;
}

/**
 * POST /api/auth/telegram/request
 * Генерирует одноразовый nonce и ссылки для перехода в бота.
 */
export async function handleTelegramAuthRequest(request, env, ctx) {
  if (request.method !== 'POST') return reply({ error: 'method_not_allowed' }, 405);
  if (!env.SHARED_SECRET || request.headers.get('x-install-secret') !== env.SHARED_SECRET) {
    return reply({ error: 'forbidden' }, 403);
  }
  if (!env.INSTALLS) {
    return reply({ error: 'storage_not_configured' }, 503);
  }

  let input = {};
  try { const raw = await request.text(); input = raw ? JSON.parse(raw) : {}; }
  catch { return reply({ error: 'invalid_json' }, 400); }
  const resumable = input?.protocolVersion === 2;
  if (resumable && !env.TG_AUTH) return reply({ error: 'storage_unavailable' }, 503);
  const verifier = resumable ? Array.from(crypto.getRandomValues(new Uint8Array(32)), b => b.toString(16).padStart(2, '0')).join('') : null;

  // Фоном: ответ приложению не должен ждать Telegram.
  const warm = env.__LAVA_LOGIN || env.__SBP_CHECKOUT ? Promise.resolve() : ensureWebhookSecret(request, env).catch(() => {});
  if (ctx?.waitUntil) ctx.waitUntil(warm);
  const nonce = 'auth_' + crypto.randomUUID().replace(/-/g, '');
  const username = telegramBotUsername(env);
  const purpose = loginPurpose(env);
  const pending = { status: 'pending', createdAt: Date.now(), ...(purpose ? { purpose } : {}), ...(verifier ? { verifier } : {}) };

  try {
    await authPut(env, nonce, pending); // 5 минут на подтверждение
  } catch (_) {
    try { await authPut(env, nonce, pending); } catch (e) {
      return reply({ error: 'storage_unavailable' }, 503);
    }
  }

  return reply({
    ok: true,
    nonce,
    botUsername: username,
    ...(verifier ? { protocolVersion: 2, verifier } : {}),
    botUrl: `https://t.me/${username}?start=${nonce}`,
    tgUrl: `tg://resolve?domain=${username}&start=${nonce}`,
  });
}

/**
 * POST /api/auth/telegram/check
 * Проверяет статус входа по nonce и выдаёт подписанную сессию при подтверждении.
 */
export async function handleTelegramAuthCheck(request, env, signSessionFn) {
  if (request.method !== 'POST') return reply({ error: 'method_not_allowed' }, 405);
  if (!env.SHARED_SECRET || request.headers.get('x-install-secret') !== env.SHARED_SECRET) {
    return reply({ error: 'forbidden' }, 403);
  }
  if (!env.INSTALLS) {
    return reply({ error: 'storage_not_configured' }, 503);
  }

  let body = {};
  try {
    body = await request.json();
  } catch (_) {
    return reply({ error: 'invalid_json' }, 400);
  }

  const nonce = String(body?.nonce || '').trim();
  if (!nonce || !nonce.startsWith('auth_') || nonce.length > 80) {
    return reply({ error: 'invalid_nonce' }, 400);
  }

  const entry = await authGet(env, nonce);
  if (!entry || entry.purpose !== loginPurpose(env)) return reply({ ok: false, status: 'expired' });
  // The bot link never contains the verifier. Only the initiating client can
  // retrieve the saved result after a lost response. Legacy claims stay one-use.
  if (entry.verifier && entry.verifier !== body.verifier) return reply({ error: 'forbidden' }, 403);
  if (entry.result) return reply(entry.result);

  if (entry?.status === 'pending') {
    return reply({ ok: false, status: 'pending' });
  }

  if (entry?.status === 'confirmed' && entry?.user?.id) {
    const user = entry.user;
    const expiresAt = Date.now() + (env.__LAVA_LOGIN || env.__SBP_CHECKOUT ? 3600 : SESSION_SECONDS) * 1000;
    const generation = (await loginGeneration(env, user.id)) || '';

    // Подписание сессии через переданную функцию или модуль user_auth
    const sign = signSessionFn || ((await import('./user_auth.js')).signSession);
    const token = await sign(env, { user, expiresAt, generation });
    if (!token) {
      return reply({ error: 'session_secret_not_configured' }, 503);
    }

    const result = { ok: true, status: 'confirmed', token, expiresAt: new Date(expiresAt).toISOString(), user };
    if (entry.verifier) {
      const saved = await authOp(env, nonce, 'complete', { verifier: body.verifier, result });
      return reply(saved?.result || { ok: false, status: 'expired' });
    }
    // Finish fallible reads/signing before consuming a legacy one-time claim.
    // Only the winner of the atomic claim may return its candidate session.
    if (!(await authClaim(env, nonce))) return reply({ ok: false, status: 'expired' });
    return reply(result);
  }

  return reply({ ok: false, status: 'invalid' });
}

/**
 * Обработка входящего сообщения от Telegram (webhook).
 * Если это команда /start login_... от пользователя в ЛС бота — подтверждаем вход.
 */
export async function processTelegramAuthMessage(msg, env, verified = false) {
  if (!msg) return false;
  const text = String(msg.text || '').trim();
  if (!text.startsWith('/start')) return false;

  // Игнорируем сообщения от ботов
  if (msg.from?.is_bot) return false;

  const param = text.replace(/^\/start\s*/, '').trim();
  const token = telegramAuthToken(env);

  // 1. Команда /start с кодом авторизации auth_...
  if (param.startsWith('auth_')) {
    // Подтверждать вход можно только запросом, подписанным секретом вебхука.
    if (!verified || msg.chat?.type !== 'private') return true;
    const entry = await authGet(env, param);

    if (entry?.status === 'pending') {
      const from = msg.from || {};
      const tgId = String(from.id || msg.chat?.id || '');
      if (!tgId) return false;

      const firstName = String(from.first_name || '').trim();
      const lastName = String(from.last_name || '').trim();
      const username = String(from.username || '').trim();
      const name = [firstName, lastName].filter(Boolean).join(' ') || username || 'Пользователь Telegram';

      const user = {
        id: 'telegram_' + tgId,
        name: name.slice(0, 120),
        email: '',
        avatarUrl: null,
        provider: 'telegram',
        createdAt: new Date().toISOString(),
      };

      await authPut(env, param, { ...entry, status: 'confirmed', user, confirmedAt: Date.now() });

      if (token) {
        await fetch(`https://api.telegram.org/bot${token}/sendMessage`, {
          method: 'POST',
          headers: { 'content-type': 'application/json' },
          body: JSON.stringify({
            chat_id: msg.chat.id,
            text: `✅ <b>Вход подтверждён!</b>\n\nВы успешно авторизовались в приложении <b>ПДД Россия 2027</b>.\n\nВернитесь в приложение — вход выполнится автоматически.`,
            parse_mode: 'HTML',
          }),
          signal: AbortSignal.timeout(5000),
        }).catch(() => null);
      }
      return true;
    }

    // Если код уже использован или истёк
    if (token) {
      await fetch(`https://api.telegram.org/bot${token}/sendMessage`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({
          chat_id: msg.chat.id,
          text: `⚠️ Срок действия ссылки для входа истёк или она уже была использована.\n\nПожалуйста, нажмите «Войти через Telegram» в приложении ещё раз.`,
          parse_mode: 'HTML',
        }),
        signal: AbortSignal.timeout(5000),
      }).catch(() => null);
    }
    return true;
  }

  // 2. Обычная команда /start без параметров в личном чате с ботом
  if (msg.chat?.type === 'private' && token) {
    await fetch(`https://api.telegram.org/bot${token}/sendMessage`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        chat_id: msg.chat.id,
        text: `👋 Здравствуйте, ${escapeHtml(msg.from?.first_name || 'водитель')}!\n\nЭто официальный бот приложения <b>ПДД Россия 2027</b>.\n\nЧтобы войти в свой аккаунт, откройте приложение на телефоне и нажмите <b>«Войти через Telegram»</b>.`,
        parse_mode: 'HTML',
      }),
      signal: AbortSignal.timeout(5000),
    }).catch(() => null);
    return true;
  }

  return false;
}
