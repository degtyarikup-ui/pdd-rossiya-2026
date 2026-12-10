import { getCloudflareBilling, cloudflareExpenseLines } from './economy_cloudflare.js';
import { getEconomyConfig } from './economy_admin.js';

const STATE_KEY = 'pdd:expense-notifications:v1';
const MNOGOWEB_BILLS = 'https://vps30847.mnogoweb.in/_internal/vps-billing';
const isDate = value => typeof value === 'string' && /^[1-9]\d{3}-\d{2}-\d{2}$/.test(value);
const moscowDay = time => new Date(time + 3 * 3600000).toISOString().slice(0, 10);
const hasMnogoweb = env => Boolean(env.PDD_VPS_BILLING_PASSWORD && /^\d+$/.test(env.PDD_MNOGOWEB_SERVICE_ID || ''));

async function getMnogowebBills(env, fetcher) {
  if (!hasMnogoweb(env)) return [];
  const response = await fetcher(MNOGOWEB_BILLS, {
    headers: { Authorization: 'Basic ' + btoa('pdd-billing:' + env.PDD_VPS_BILLING_PASSWORD) },
    redirect: 'error',
    signal: AbortSignal.timeout(8000),
  });
  if (!response.ok) throw new Error('Mnogoweb billing unavailable');
  const data = await response.json();
  if (data?.status !== true || !Array.isArray(data.response?.invoices)) throw new Error('Mnogoweb billing unavailable');
  return data.response.invoices.filter(invoice =>
    invoice.status === 1 && invoice.type === 'Services' && String(invoice.service_id) === env.PDD_MNOGOWEB_SERVICE_ID &&
    Number.isSafeInteger(invoice.id) && isDate(invoice.paid_date) && Number.isFinite(invoice.amount_total) &&
    invoice.amount_total > 0 && ['RUR', 'RUB', 'USD', 'EUR', 'BYN', 'KZT'].includes(invoice.curr)
  ).map(invoice => ({
    id: 'mnogoweb:' + invoice.id,
    title: 'Mnogoweb · оплачен счёт VPS',
    date: invoice.paid_date,
    amount: invoice.amount_total,
    currency: invoice.curr === 'RUR' ? 'RUB' : invoice.curr,
  }));
}

export async function postNewExpenses(env, notify, ensureTopic, { now = Date.now(), fetcher = fetch } = {}) {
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
    getMnogowebBills(env, fetcher),
  ]);
  const billing = cloudflare.status === 'fulfilled' ? cloudflare.value : null;
  const expenses = config.status === 'fulfilled' ? config.value.extraExpenses : [];
  const { lines, replaced } = cloudflareExpenseLines(billing || {}, expenses, 1, firstDate, today);
  const entries = [
    ...lines.map(item => ({ ...item, title: 'Cloudflare · счёт аккаунта' })),
    ...(mnogoweb.status === 'fulfilled' ? mnogoweb.value : []),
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
      const amount = new Intl.NumberFormat('ru-RU', { style: 'currency', currency: entry.currency }).format(entry.amount);
      const response = await notify(
        '💳 <b>' + escape(entry.title) + '</b>\n' + amount + ' · ' + entry.date.split('-').reverse().join('.'),
        'pdd-expense:' + entry.id,
        { topic: 'expenses' },
      );
      if (!response.ok) throw new Error('Expense notification unavailable');
      seen[entry.id] = true;
      changed = true;
    }
  } finally {
    if (!record || changed || providerChanged) await save();
  }
  if ([config, cloudflare, mnogoweb].some(source => source.status === 'rejected')) throw new Error('An expense source is unavailable');
}
