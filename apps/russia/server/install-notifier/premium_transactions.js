import { validPremiumMoney } from './premium_analytics.js';

export const PREMIUM_HISTORY_KEY = 'premium:revenue_history:v1';
const STORE_METHODS = new Set(['appstore', 'googleplay', 'rustore']);

export async function premiumTransactionId(method, transactionId) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(method + ':' + transactionId));
  return [...new Uint8Array(digest)].map(byte => byte.toString(16).padStart(2, '0')).join('');
}

export function sanitizePremiumTransaction(value) {
  if (!value || !/^[a-f0-9]{64}$/.test(value.id || '') || !STORE_METHODS.has(value.method)) return null;
  const purchasedAt = Date.parse(value.purchasedAt || ''), checkedAt = Date.parse(value.checkedAt || '');
  if (!Number.isFinite(purchasedAt) || !Number.isFinite(checkedAt)) return null;
  return { id: value.id, method: value.method, app: ['ru', 'by', 'rs'].includes(value.app) ? value.app : 'ru',
    purchasedAt: new Date(purchasedAt).toISOString(), checkedAt: new Date(checkedAt).toISOString(),
    ...(Number.isFinite(Date.parse(value.confirmedAt || '')) ? { confirmedAt: new Date(value.confirmedAt).toISOString() } : {}),
    paid: value.paid === true, isTest: value.isTest === true, refunded: value.refunded === true,
    ...(validPremiumMoney(value.money) ? { money: { milliunits: value.money.milliunits, currency: value.money.currency } } : {}),
  };
}


export async function readPremiumHistory(env) {
  const raw = await env.INSTALLS.get(PREMIUM_HISTORY_KEY);
  if (raw == null) return null;
  const history = JSON.parse(raw);
  if (history?.version !== 1 || !Array.isArray(history.transactions)) throw new Error('invalid premium history');
  return history;
}

export function mergePremiumTransaction(transactions, value) {
  const transaction = sanitizePremiumTransaction(value);
  if (!transaction) throw new Error('invalid premium history transaction');
  const existing = transactions.get(transaction.id);
  if (!existing || existing.checkedAt <= transaction.checkedAt) transactions.set(transaction.id, transaction);
}

export function mergePremiumDay(transactions, data) {
  for (const aggregate of Object.values(data?.premiumRevenue?.apps || {})) {
    for (const value of Object.values(aggregate.transactions || {})) mergePremiumTransaction(transactions, value);
  }
}
