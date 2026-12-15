import { aiGenerationConfig, aiProvider, aiReply, aiUsage } from './ai_models.js';
import { AI_PROVIDER_TIMEOUT_MS, aiHttpFailure } from './ai_request.js';
import { aiScopeContents, aiScopePrompt, AI_SCOPE_SCHEMA, parseScopedAiReply } from './ai_scope.js';

const schema = {
  type: 'object', additionalProperties: false, required: AI_SCOPE_SCHEMA.required,
  properties: { scope: { type: 'string', enum: AI_SCOPE_SCHEMA.properties.scope.enum }, reply: { type: 'string' } },
};

function openAiReply(data) {
  if (data?.status !== 'completed' || !Array.isArray(data.output)) return '';
  return data.output.filter(part => part?.type === 'message' && part.role === 'assistant')
    .flatMap(part => part.content || []).filter(item => item?.type === 'output_text' && typeof item.text === 'string')
    .map(item => item.text).join('').trim();
}

function openAiUsage(data) {
  const count = value => Number.isSafeInteger(value) && value >= 0 ? value : 0;
  // Responses output_tokens already includes reasoning.
  return { promptTokens: count(data.usage.input_tokens), candidateTokens: count(data.usage.output_tokens) };
}

export async function generateAi(model, key, body) {
  const openai = aiProvider(model) === 'openai';
  if (!key) return { reason: 'ai_no_key' };
  const contents = aiScopeContents(body);
  const instructions = aiScopePrompt(body.locale);
  const endpoint = openai ? 'https://api.openai.com/v1/responses'
    : 'https://generativelanguage.googleapis.com/v1beta/models/' + model + ':generateContent';
  const headers = openai ? { Authorization: 'Bearer ' + key } : { 'x-goog-api-key': key };
  const payload = openai ? {
    model, store: false, instructions, input: contents[0].parts[0].text, max_output_tokens: 2048,
    reasoning: { effort: 'low' }, text: { format: { type: 'json_schema', name: 'pdd_answer', strict: true, schema } },
  } : {
    systemInstruction: { parts: [{ text: instructions }] }, contents,
    generationConfig: { ...aiGenerationConfig(model), responseMimeType: 'application/json', responseSchema: AI_SCOPE_SCHEMA },
  };
  try {
    const response = await fetch(endpoint, {
      method: 'POST', redirect: 'manual', headers: { 'Content-Type': 'application/json', ...headers },
      signal: AbortSignal.timeout(AI_PROVIDER_TIMEOUT_MS), body: JSON.stringify(payload),
    });
    // workerd supports only manual/follow. Never forward credentials on redirects.
    if (response.status >= 300 && response.status < 400) return { reason: 'ai_request_rejected' };
    const data = await response.json().catch(error => {
      if (error?.name === 'TimeoutError') throw error;
      return null;
    });
    if (!response.ok) return { reason: aiHttpFailure(response.status, data?.error) };
    const usage = openai ? data?.usage && openAiUsage(data) : data?.usageMetadata && aiUsage(data);
    const reply = openai ? openAiReply(data) : aiReply(data);
    if (!reply || parseScopedAiReply(reply, body.locale).reply.includes(key)) return { reason: 'ai_invalid_reply', usage };
    return { reply, usage };
  } catch (error) {
    // Provider errors may contain authentication headers or parts of user data.
    return { reason: error?.name === 'TimeoutError' ? 'ai_timeout' : 'ai_upstream_unavailable' };
  }
}
