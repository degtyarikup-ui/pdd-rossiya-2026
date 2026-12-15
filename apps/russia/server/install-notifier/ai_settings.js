// One private instance, separate from the daily quota counters. Plaintext
// credentials never cross the binding or enter KV, logs, or revision tokens.
import { getActiveAiModel, isSupportedAiModel, aiProvider } from './ai_models.js';
import { HttpFailure } from './request_security.js';

const encoder = new TextEncoder();
const recordKey = 'settings:v1';
const revisionConflict = 'Настройки уже изменились. Обновите страницу и повторите действие.';
const noVault = 'Хранилище ключей недоступно. Настройки не изменены.';
const b64 = bytes => btoa(String.fromCharCode(...bytes));
const bytes = text => Uint8Array.from(atob(text), c => c.charCodeAt(0));
export const hasVault = env => !!env.AI_QUOTAS && /^[a-f0-9]{64}$/.test(env.AI_KEY_ENCRYPTION_KEY || '');

async function cipher(env, provider, iv) {
  if (!hasVault(env)) throw new HttpFailure(503, noVault);
  const raw = Uint8Array.from(env.AI_KEY_ENCRYPTION_KEY.match(/../g), h => parseInt(h, 16));
  const key = await crypto.subtle.importKey('raw', raw, 'AES-GCM', false, ['encrypt', 'decrypt']);
  return [{ name: 'AES-GCM', iv, additionalData: encoder.encode('pdd:ru:ai:v1:' + provider) }, key];
}

export async function sealAiKey(env, provider, value) {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const data = await crypto.subtle.encrypt(...await cipher(env, provider, iv), encoder.encode(value));
  return { iv: b64(iv), ciphertext: b64(new Uint8Array(data)) };
}

function serverKey(env, provider) {
  return provider === 'openai' ? env.OPENAI_API_KEY : env.GEMINI_API_KEY || env.AI_API_KEY;
}

export function keySummary(env, settings) {
  return Object.fromEntries(['gemini', 'openai'].map(id => [id, {
    custom: !!settings.keys[id], server: !!serverKey(env, id),
  }]));
}

export async function resolveAiKey(env, settings, model) {
  const provider = aiProvider(model);
  const sealed = settings.keys[provider];
  if (!sealed) return serverKey(env, provider);
  try {
    const data = await crypto.subtle.decrypt(...await cipher(env, provider, bytes(sealed.iv)), bytes(sealed.ciphertext));
    return new TextDecoder().decode(data);
  } catch {
    // Never silently charge another project if decryption fails.
    throw new HttpFailure(503, noVault);
  }
}

export function validateAiKey(provider, value) {
  // Avoid sending an accidentally pasted credential to the wrong company.
  if (typeof value !== 'string' || value.length > 512 ||
      !(provider === 'openai' ? /^sk-[A-Za-z0-9_-]{16,}$/ : /^(?:AIza|AQ\.)[A-Za-z0-9_.-]{16,}$/).test(value)) {
    throw new HttpFailure(400, 'Проверьте формат API-ключа и выбранного провайдера.');
  }
}

export async function aiSettingsRequest(storage, request) {
  if (request.method === 'GET') return Response.json((await storage.get(recordKey)) ?? null);
  if (request.method !== 'PUT') return new Response(null, { status: 405 });
  const { revision, model, keys } = await request.json();
  if (!isSupportedAiModel(model) || !keys || Object.keys(keys).some(id => !['gemini', 'openai'].includes(id)
      || typeof keys[id]?.iv !== 'string' || typeof keys[id]?.ciphertext !== 'string')) {
    return new Response(null, { status: 400 });
  }
  const ok = await storage.transaction(async txn => {
    const last = await txn.get(recordKey);
    if (revision !== (last?.revision ?? 0)) return false;
    await txn.put(recordKey, { model, keys, revision: revision + 1 });
    return true;
  });
  return new Response(null, { status: ok ? 204 : 409 });
}

function settingsObject(env) {
  return env.AI_QUOTAS.get(env.AI_QUOTAS.idFromName('ai-settings-v1'));
}
const url = 'https://ai-quota/settings';
export async function readAiSettings(env) {
  if (env.AI_QUOTAS) {
    const response = await settingsObject(env).fetch(url, { method: 'GET' });
    if (!response.ok) throw new HttpFailure(503, noVault);
    const saved = await response.json();
    if (saved) {
      if (!isSupportedAiModel(saved.model) || !saved.keys || !Number.isSafeInteger(saved.revision)) throw new HttpFailure(503, noVault);
      return saved;
    }
  }
  // Keep the existing deployment's selection until the first atomic edit.
  return { model: await getActiveAiModel(env), keys: {}, revision: 0 };
}

export function checkAiRevision(settings, expected) {
  if (settings.revision !== expected) throw new HttpFailure(409, revisionConflict);
}
export async function writeAiSettings(env, settings) {
  if (!env.AI_QUOTAS) throw new HttpFailure(503, noVault);
  const response = await settingsObject(env).fetch(url, { method: 'PUT', body: JSON.stringify(settings) });
  if (response.status === 409) throw new HttpFailure(409, revisionConflict);
  if (!response.ok) throw new HttpFailure(503, noVault);
}
