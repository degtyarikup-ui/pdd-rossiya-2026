import { getCloudflareBilling, cloudflareExpenseLines } from './economy_cloudflare.js';
import { getEconomyConfig } from './economy_admin.js';
import { VPS_SNAPSHOT_KEY } from './ops_vps_monitor.js';

const STATE_KEY = 'pdd:expense-notifications:v1';
const HOUR = 3600000;
const DAY = 24 * HOUR;
const BALANCE_MAX_AGE = 30 * 60000;
const isDate = value => typeof value === 'string' && /^[1-9]\d{3}-\d{2}-\d{2}$/.test(value);
const moscowIso = time => new Date(time + 3 * HOUR).toISOString();
const moscowDay = time => moscowIso(time).slice(0, 10);
const formatDate = value => value.split('-').reverse().join('.');
const currencyCode = value => value === 'RUR' ? 'RUB' : value;
const formatAmount = (amount, currency) => new Intl.NumberFormat('ru-RU', {
  style: 'currency', currency: currencyCode(currency),
}).format(amount);
const hasMnogoweb = env => /^\d+$/.test(env.PDD_MNOGOWEB_SERVICE_ID || '');

async function getMnogowebBilling(env, now) {
  if (!hasMnogoweb(env)) return null;
  const snapshot = await env.INSTALLS.get(VPS_SNAPSHOT_KEY, 'json');
  if (!snapshot?.billing || now - snapshot.billing.updatedAt > HOUR) throw new Error('Mnogoweb billing unavailable');
  return snapshot.billing;
}

function vpsDailyReport(billing, now, firstDate, seen) {
  const date = moscowDay(now - DAY);
  const key = 'mnogoweb:daily:' + date;
  const balance = billing?.balance;
  if (moscowIso(now).slice(11, 16) < '22:00' || date < firstDate || seen[key]
    || !balance || now - balance.updatedAt > BALANCE_MAX_AGE) return null;

  const invoiceKeys = new Set();
  const totals = new Map();
  for (const invoice of billing.invoices) {
    const invoiceKey = 'mnogoweb:accounted:' + invoice.id;
    if (invoice.paid_date < firstDate || invoice.paid_date > date || seen[invoiceKey] || invoiceKeys.has(invoiceKey)) continue;
    invoiceKeys.add(invoiceKey);
    const currency = currencyCode(invoice.curr);
    const group = invoice.paid_date + ':' + currency;
    const sum = totals.get(group) ?? 0;
    totals.set(group, sum + Math.round(invoice.amount_total * 100));
  }
  const lines = ['💳 <b>VPS Mnogoweb за ' + formatDate(date) + '</b>'];
  if (![...totals.keys()].some(group => group.startsWith(date))) lines.push('В API нет оплаченных счетов VPS за этот день.');
  for (const group of [...totals.keys()].sort().reverse()) {
    const [paidDate, currency] = group.split(':');
    const label = paidDate === date ? 'Оплаченные счета' : 'Счета за ' + formatDate(paidDate);
    lines.push(label + ': ' + formatAmount(totals.get(group) / 100, currency));
  }
  lines.push('Баланс Mnogoweb: ' + formatAmount(balance.amount, balance.currency) + ' на ' + moscowIso(balance.updatedAt).slice(11, 16) + ' МСК');
  return { keys: [key, ...invoiceKeys], text: lines.join('\n') };
}

export async function postNewExpenses(env, notify, ensureTopic, { now = Date.now() } = {}) {
  if (env.PDD_EXPENSE_NOTIFICATIONS !== 'true' || !env.INSTALLS || !env.TELEGRAM || !env.BOT_TOKEN || !env.CHAT_ID) return;
  const record = await env.INSTALLS.get(STATE_KEY, 'json');
  const mnogowebEnabled = hasMnogoweb(env);
  const providerChanged = mnogowebEnabled !== Boolean(record?.mnogowebEnabled);
  if (record && !providerChanged && new Date(now).getUTCMinutes() % 15 !== 0) return;
  const startedAt = record?.startedAt ?? now;
  const firstDate = moscowDay(startedAt);
  const today = moscowDay(now);
  const seen = record?.seen || {};
  const save = () => env.INSTALLS.put(STATE_KEY, JSON.stringify({ startedAt, seen, mnogowebEnabled }));

  if (!record) {
    const topic = await ensureTopic();
    if (!topic.ok) throw new Error('Expense topic unavailable');
  }

  const [config, cloudflare, mnogoweb] = await Promise.allSettled([
    getEconomyConfig(env),
    getCloudflareBilling(env, { now }),
    getMnogowebBilling(env, now),
  ]);
  const billing = cloudflare.status === 'fulfilled' ? cloudflare.value : null;
  const expenses = config.status === 'fulfilled' ? config.value.extraExpenses : [];
  const { lines, replaced } = cloudflareExpenseLines(billing || {}, expenses, 1, firstDate, today);
  const entries = [
    ...lines.map(item => ({ ...item, title: 'Cloudflare · счёт аккаунта' })),
    ...expenses.filter(item =>
      item.frequency === 'once' && Date.parse(item.createdAt) >= startedAt && !replaced.has(item.id)
    ).map(item => ({ ...item, id: 'manual:' + item.id })),
  ];
  const pending = entries.filter(item => item.amount > 0 && isDate(item.date) && item.date >= firstDate && item.date <= today && !seen[item.id])
    .sort((a, b) => a.date.localeCompare(b.date));
  const escape = value => String(value).replace(/[&<>]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' })[c]);
  let changed = false;
  try {
    for (const entry of pending.slice(0, 20)) {
      const response = await notify(
        '💳 <b>' + escape(entry.title) + '</b>\n' + formatAmount(entry.amount, entry.currency) + ' · ' + formatDate(entry.date),
        'pdd-expense:' + entry.id,
        { topic: 'expenses' },
      );
      if (!response.ok) throw new Error('Expense notification unavailable');
      seen[entry.id] = true;
      changed = true;
    }
    const daily = vpsDailyReport(mnogoweb.status === 'fulfilled' ? mnogoweb.value : null, now, firstDate, seen);
    if (daily) {
      const response = await notify(daily.text, 'pdd-expense:' + daily.keys[0], { topic: 'expenses' });
      if (!response.ok) throw new Error('VPS expense summary unavailable');
      for (const key of daily.keys) seen[key] = true;
      changed = true;
    }
  } finally {
    if (!record || changed || providerChanged) await save();
  }
  if ([config, cloudflare, mnogoweb].some(source => source.status === 'rejected')) throw new Error('An expense source is unavailable');
}
