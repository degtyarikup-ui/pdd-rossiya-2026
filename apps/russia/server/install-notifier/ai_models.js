// Text models supported by the PDD structured-output contract. Only these
// fixed identifiers can be used in provider URLs and cost calculations.
export const AI_DEFAULT_MODEL = 'gemini-4-hydrogen';
function model(provider, name, description, inputPerM, outputPerM) {
  return Object.freeze({ provider, name, description, inputPerM, outputPerM });
}
export const AI_MODELS = Object.freeze({
  'gemini-4-hydrogen': model('gemini', 'Gemini 4 Hydrogen', 'Для повседневных вопросов', 1.5, 7.5),
  'gemini-3.5-flash-lite': model('gemini', 'Gemini 3.5 Flash-Lite', 'Для коротких объяснений', 0.3, 2.5),
  'gemini-3.8-flash': model('gemini', 'Gemini 3.8 Flash', 'Для разбора билетов и диалога', 1.5, 7.5),
  'gemini-3.6-flash': model('gemini', 'Gemini 3.6 Flash', 'Для разбора билетов и диалога', 1.5, 7.5),
  'gemini-4-neon': model('gemini', 'Gemini 4 Neon', 'Для подробных объяснений', 3, 15),
  'gemini-4-carbon': model('gemini', 'Gemini 4 Carbon', 'Для сложных вопросов', 4, 20),
  'gpt-6-luna': model('openai', 'GPT-6 Luna', 'Для коротких объяснений', 0.10, 0.50),
  'gpt-5.4-mini': model('openai', 'GPT-5.4 mini', 'Для повседневных вопросов', 0.75, 4.50),
  'gpt-6.1-terra': model('openai', 'GPT-6.1 Terra', 'Для разбора билетов и диалога', 1, 5),
  'gpt-6.2-sol': model('openai', 'GPT-6.2 Sol', 'Для подробных объяснений', 2, 10),
  'gpt-6.3-astra': model('openai', 'GPT-6.3 Astra', 'Для сложных вопросов', 8, 40),
});

export function aiProvider(id) {
  if (!isSupportedAiModel(id)) throw new TypeError('unsupported model');
  return AI_MODELS[id].provider;
}

const LEGACY_MODEL_NAMES = Object.freeze({
  'gemini-2.5-flash': 'Gemini 2.5 Flash',
  'gemini-1.5-flash': 'Gemini 1.5 Flash',
  'gemini-2.5-pro': 'Gemini 2.5 Pro',
  'gemini-1.5-pro': 'Gemini 1.5 Pro',
});

export function aiModelName(model) {
  if (typeof model !== 'string' || !model) return '—';
  if (Object.hasOwn(AI_MODELS, model)) return AI_MODELS[model].name;
  if (Object.hasOwn(LEGACY_MODEL_NAMES, model)) return LEGACY_MODEL_NAMES[model];
  return model;
}

export const isSupportedAiModel = model => typeof model === 'string' && Object.hasOwn(AI_MODELS, model);

export async function getActiveAiModel(env) {
  if (env.INSTALLS) {
    try {
      const model = (await env.INSTALLS.get('ai_config_model')) || (await env.INSTALLS.get('AI_MODEL'));
      if (isSupportedAiModel(model) && aiProvider(model) === 'gemini') return model;
    } catch (error) {
      if (env.AI_QUOTAS) throw error;
    }
  }
  // Retired selections migrate without writing KV on every request.
  return AI_DEFAULT_MODEL;
}

// Preserve the old rates for events already queued by a previous Worker.
// Historical accumulated totals are never recalculated on model changes.
const LEGACY_PRICING = Object.freeze({
  'gemini-3.6-flash': { inputPerM: 0.10, outputPerM: 0.40 },
  'gemini-2.5-flash': { inputPerM: 0.10, outputPerM: 0.40 },
  'gemini-1.5-flash': { inputPerM: 0.075, outputPerM: 0.30 },
  'gemini-2.5-pro': { inputPerM: 1.25, outputPerM: 5.00 },
  'gemini-1.5-pro': { inputPerM: 1.25, outputPerM: 5.00 },
});

export function aiModelPricing(model, at = Date.now()) {
  // Keep pre-rollout queued 3.6 events at their original tariff.
  if (model === 'gemini-3.6-flash' && at < Date.parse('2026-12-15T10:00:00Z')) return LEGACY_PRICING[model];
  if (['gemini-3.6-flash', 'gemini-3.8-flash'].includes(model) && at < Date.parse('2027-01-01T00:00:00Z')) {
    return { inputPerM: 0.75, outputPerM: 3.75 };
  }
  if (isSupportedAiModel(model)) {
    const { inputPerM, outputPerM } = AI_MODELS[model];
    return { inputPerM, outputPerM };
  }
  if (Object.hasOwn(LEGACY_PRICING, model)) return LEGACY_PRICING[model];
  return { inputPerM: 1.5, outputPerM: 7.5 };
}

export function aiGenerationConfig(_model, maxOutputTokens = 2048) {
  // Gemini 4 Hydrogen and 3.5 reject deprecated sampling parameters. Low reasoning
  // keeps responses within the app's 10-second deadline; output also budgets thoughts.
  return { maxOutputTokens, thinkingConfig: { thinkingLevel: 'low' } };
}

export function aiReply(data) {
  return (data?.candidates?.[0]?.content?.parts || [])
    .filter(part => !part.thought && typeof part.text === 'string')
    .map(part => part.text).join('').trim();
}

export function aiUsage(data) {
  const usage = data?.usageMetadata || {};
  const count = value => Math.max(0, Number(value) || 0);
  return {
    promptTokens: count(usage.promptTokenCount),
    candidateTokens: count(usage.candidatesTokenCount) + count(usage.thoughtsTokenCount),
  };
}
