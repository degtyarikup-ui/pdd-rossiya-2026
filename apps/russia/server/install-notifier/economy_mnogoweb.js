// Only normalized billing from the authenticated, service-filtered VPS heartbeat.
// The provider returns a rolling window of at most 100 invoices.
export const VPS_SNAPSHOT_KEY = 'pdd:vps:snapshot:v1';
const ledgerKey = env => 'economy_mnogoweb_v1:' + env.PDD_MNOGOWEB_SERVICE_ID;
const round = n => cents(n) / 100;
const currencyCode = code => code === 'RUR' ? 'RUB' : code;

const cents = amount => Math.round((amount + Number.EPSILON) * 100);
const moscowDay = time => new Date(time + 10800000).toISOString().slice(0, 10);

function mergeBilling(previous, billing) {
  if (!billing || previous?.updatedAt >= billing.updatedAt) return previous;
  const byId = new Map((previous?.invoices || []).map(row => [row.id, row]));
  for (const row of billing.invoices) {
    byId.set(row.id, { id: row.id, date: row.paid_date, amount: round(row.amount_total), currency: currencyCode(row.curr) });
  }
  const balance = billing.balance && (!previous?.balance || billing.balance.updatedAt > previous.balance.updatedAt)
    ? { ...billing.balance, currency: currencyCode(billing.balance.currency) } : previous?.balance;
  // Aggregate decreases between consecutive readings, even if there was
  // a top-up earlier that day. Never compare across currencies or a long outage.
  const drops = { ...previous?.drops };
  const before = previous?.balance;
  if (before && balance.updatedAt > before.updatedAt && balance.currency === before.currency
    && balance.updatedAt - before.updatedAt <= 26 * 3600000) {
    const delta = cents(before.amount) - cents(balance.amount);
    if (delta > 0) {
      const date = moscowDay(balance.updatedAt);
      const key = date + ':' + balance.currency;
      drops[key] = { date, currency: balance.currency, minor: (drops[key]?.minor || 0) + delta };
    }
  }
  return { updatedAt: billing.updatedAt, invoices: [...byId.values()], balance, drops };
}

export async function archiveMnogoweb(env, billing) {
  const key = ledgerKey(env);
  const previous = await env.INSTALLS.get(key, 'json');
  const next = mergeBilling(previous, billing);
  if (next !== previous) await env.INSTALLS.put(key, JSON.stringify(next));
}

export async function readMnogoweb(env, now) {
  if (!/^\d+$/.test(env.PDD_MNOGOWEB_SERVICE_ID || '')) return { configured: false, invoices: [] };
  // The first report after deployment can precede the first heartbeat.
  let data = await env.INSTALLS.get(ledgerKey(env), 'json');
  if (!data) {
    const snapshot = await env.INSTALLS.get(VPS_SNAPSHOT_KEY, 'json');
    if (snapshot?.billing && (!snapshot.serviceId || snapshot.serviceId === env.PDD_MNOGOWEB_SERVICE_ID)) {
      data = mergeBilling(null, snapshot.billing);
    }
  }
  if (!data) throw Object.assign(new Error('Нет данных Mnogoweb'), { code: 'mnogoweb_unavailable' });
  return { ...data, configured: true, stale: now - data.updatedAt > 3600000 };
}

export function mnogowebExpenses(data, manual, fx, from, to) {
  const replaced = new Set();
  // Reconcile at report time: late invoices replace the corresponding
  // estimate even if they arrive after the reporting month has ended.
  const paid = new Map();
  const charges = [...data.invoices];
  for (const row of data.invoices) {
    const key = row.date + ':' + row.currency;
    paid.set(key, (paid.get(key) || 0) + cents(row.amount));
  }
  for (const [key, drop] of Object.entries(data.drops || {})) {
    const covered = paid.get(key) || 0;
    if (drop.minor > covered) charges.push({
      id: 'balance:' + key, date: drop.date, currency: drop.currency, amount: (drop.minor - covered) / 100,
      estimated: true, decrease: drop.minor / 100, covered: covered / 100,
    });
  }
  const lines = charges.map(invoice => {
    const { date, currency, amount } = invoice;
    const rate = currency === 'RUB' ? 1 : currency === 'USD' ? fx.rubPerUsd : fx.rubPerUnit?.[currency];
    if (!(rate > 0)) throw Object.assign(new Error('Нет курса Mnogoweb'), { code: 'mnogoweb_unavailable' });
    const matches = row => row.date === date && row.currency === currency && round(row.amount) === amount;
    const candidates = manual.filter(row => row.frequency === 'once' && row.category === 'expense'
      && /mnogoweb|многовеб/i.test(row.title) && matches(row));
    const match = candidates.length === 1 && charges.filter(matches).length === 1 ? candidates[0] : null;
    if (match) replaced.add(match.id);
    const amountRub = round(amount * rate);
    const included = date >= from && date <= to;
    return { ...invoice, id: 'mnogoweb:' + invoice.id, receipt: invoice.estimated ? null : String(invoice.id),
      title: invoice.estimated ? 'Mnogoweb · расход за день' : 'Mnogoweb · счёт №' + invoice.id, frequency: 'once', category: 'expense',
      imported: true, source: 'mnogoweb', basis: invoice.estimated ? 'balance' : 'invoice', matchedManualId: match?.id || null,
      amountRub, periodRub: included ? amountRub : 0, monthlyRub: 0, occurrences: included ? 1 : 0 };
  });
  return { lines, replaced };
}
