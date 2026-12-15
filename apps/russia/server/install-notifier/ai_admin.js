import { boundedJson, HttpFailure } from './request_security.js';
import { aiProvider, isSupportedAiModel } from './ai_models.js';
import { AI_FAILURE_REASONS } from './ai_request.js';
import { aiScopeRefusal, isExplicitCodeRequest, parseScopedAiReply } from './ai_scope.js';
import { generateAi } from './ai_providers.js';
import { hasVault, readAiSettings, checkAiRevision, writeAiSettings, resolveAiKey, sealAiKey, validateAiKey } from './ai_settings.js';

const json = (body, status = 200) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
const probe = 'Как называется знак 2.1 по ПДД России? Ответь одной фразой.';

export async function handleAiAdmin(request, env, action, recordUsage) {
  const input = await boundedJson(request, action === 'keys' ? 2048 : 24576);
  if (action !== 'keys' && Object.hasOwn(input, 'key')) throw new HttpFailure(400, 'Неверная операция с ключом.');
  if (input.model !== undefined && !isSupportedAiModel(input.model)) throw new HttpFailure(400, 'unsupported model');
  const state = await readAiSettings(env);
  const model = input.model ?? state.model;
  const provider = aiProvider(model);
  const testing = action === 'test';
  if (!testing && !input.model) throw new HttpFailure(400, 'unsupported model');
  if (!testing) checkAiRevision(state, input.revision);
  let key;
  if (action === 'keys') {
    if (!hasVault(env)) throw new HttpFailure(503, 'Сохранение ключей недоступно.');
    if (new URL(request.url).protocol !== 'https:' || input.provider !== provider ||
        !['save', 'remove'].includes(input.action)) throw new HttpFailure(400, 'Проверьте провайдера и соединение.');
    const active = provider === aiProvider(state.model);
    if (input.action === 'remove') {
      if (!state.keys[provider]) throw new HttpFailure(400, 'Нет сохранённого ключа.');
      delete state.keys[provider];
      if (!active) {
        await writeAiSettings(env, state);
        return json({ ok: true });
      }
      if (model !== state.model) throw new HttpFailure(409, 'Проверьте выбор текущей модели.');
      key = await resolveAiKey(env, state, model);
      if (!key) throw new HttpFailure(409, 'Сначала выберите другого провайдера для приложения.');
    } else {
      if (active && model !== state.model) throw new HttpFailure(409, 'Для замены ключа выберите текущую модель приложения.');
      key = typeof input.key === 'string' ? input.key.trim() : '';
      validateAiKey(provider, key);
    }
  } else {
    key = await resolveAiKey(env, state, model);
  }
  if (!key) throw new HttpFailure(400, AI_FAILURE_REASONS.ai_no_key);
  const prompt = testing ? input.prompt ?? probe : probe;
  if (typeof prompt !== 'string' || !prompt.trim()) throw new HttpFailure(400, 'invalid prompt');
  if (isExplicitCodeRequest(prompt)) return json({ ok: true, model, reply: aiScopeRefusal('ru'), scopeBlocked: true });
  const result = await generateAi(model, key, {
    locale: 'ru', questionText: '', answers: [], officialExplanation: '', messages: [], userMessage: prompt.slice(0, 4000),
  });
  if (result.usage) await recordUsage({ kind: 'ai', model, ...result.usage,
    requestKind: 'admin_test', userType: 'admin', userId: 'admin', userName: 'Администратор (тест)' });
  const parsed = parseScopedAiReply(result.reply, 'ru');
  const reason = result.reason || (!testing && parsed.scopeBlocked ? 'ai_invalid_reply' : '');
  if (reason) return json({ ok: false, model, error: 'ai_unavailable', reason,
    message: AI_FAILURE_REASONS[reason] }, testing ? 503 : 422);
  if (testing) return json({ ok: true, model, ...parsed });
  if (action === 'config') state.model = model;
  else if (input.action === 'save') state.keys[provider] = await sealAiKey(env, provider, key);
  await writeAiSettings(env, state);
  return json({ ok: true, model: state.model });
}
