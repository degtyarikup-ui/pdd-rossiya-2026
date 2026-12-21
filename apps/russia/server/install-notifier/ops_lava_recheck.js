import { accountRpc } from './account_state.js';

// Private, expiring support job. Only the account's existing pending order is
// eligible. Never accept a provider ID, receipt, amount or expiry from KV.
export async function recheckLavaPayment(env) {
  if (!env.ACCOUNTS || !env.LAVA_API_KEY) return;
  const job = await env.INSTALLS.get('ops:lava-recheck:v1', 'json');
  if (!job || typeof job.userId !== 'string' || !/^(apple|yandex|google|telegram)_[a-zA-Z0-9._-]{1,160}$/.test(job.userId) ||
      typeof job.requestId !== 'string' || !/^[0-9a-f]{32}$/.test(job.requestId) ||
      !Number.isSafeInteger(job.until) || job.until <= Date.now() || job.until > Date.now() + 900000) return;
  const key = 'ops:lava-result:' + job.requestId;
  if (await env.INSTALLS.get(key)) return;
  const response = await accountRpc(env, job.userId, '/_account/lava-recheck');
  const result = response?.ok && (await response.json())?.result;
  if (!result || !['unverified', 'skipped', 'paid', 'pending', 'failed'].includes(result.state))
    throw new Error('Lava recheck unavailable');
  // Write after the AccountState commit. No profile or contract data in KV.
  const summary = { state: result.state };
  if (result.state === 'unverified') {
    summary.status = result.status;
    summary.reason = result.reason;
  }
  await env.INSTALLS.put(key, JSON.stringify(summary), { expirationTtl: 1800 });
}
