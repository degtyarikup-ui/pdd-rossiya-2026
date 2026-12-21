// One projected receipt per verified charge, including renewals. There is no
// separate Lava counter in day:* or slot:* and no need to read private orders.
import { marketingSource } from './attribution.js';
import { premiumPurchaseEvent, validPremiumMoney } from './premium_analytics.js';
import { isTestOrder } from './payment_tests.js';

const PREFIX = 'payment_ledger:lava:';
export const LAVA_PLANS = {
  MONTHLY: ['monthly', '1 месяц'],
  PERIOD_90_DAYS: ['threeMonths', '3 месяца'],
  PERIOD_180_DAYS: ['sixMonths', '6 месяцев'],
};

export async function lavaReportFields(env, user, order, chargedAt) {
  if (isTestOrder(order) || isTestOrder({ email: user.email, isTest: user.isTest })) return { isTest: true };
  const source = marketingSource(order.context?.marketingSource || user.marketingSource);
  // Reporting must never prevent settlement. Use the same daily pseudonym
  // as other payment methods so one buyer across providers counts once.
  try {
    const { premiumBuyer } = await premiumPurchaseEvent(env, user, 'lava', order.context?.platform, chargedAt);
    return { marketingSource: source, premiumBuyer };
  } catch {
    return { marketingSource: source };
  }
}

export async function readLavaSales(env) {
  const sales = [], seen = new Set();
  let cursor;
  do {
    const page = await env.INSTALLS.list({ prefix: PREFIX, limit: 1000, ...(cursor ? { cursor } : {}) });
    if (!Array.isArray(page.keys) || (!page.list_complete && (!page.cursor || page.cursor === cursor))) {
      throw new Error('Lava payment directory incomplete');
    }
    const keys = page.keys.map(key => key.name).filter(name => name.startsWith(PREFIX));
    for (let i = 0; i < keys.length; i += 100) {
      const batch = keys.slice(i, i + 100);
      const values = await env.INSTALLS.get(batch, 'json');
      for (const key of batch) {
        if (seen.has(key)) continue;
        seen.add(key);
        const entry = values.get(key);
        if (!entry || entry.provider !== 'lava') throw new Error('Lava receipt unavailable');
        if (entry.awarded !== true || entry.refunded || entry.reversed || isTestOrder(entry)) continue;
        const time = Date.parse(entry.at);
        const money = { currency: entry.currency, milliunits: Math.round(entry.amount * 1000) };
        if (!Number.isFinite(time) || !validPremiumMoney(money) || !['USD', 'RUB'].includes(money.currency)) {
          throw new Error('Invalid Lava receipt');
        }
        const [plan, tier] = Object.hasOwn(LAVA_PLANS, entry.period) ? LAVA_PLANS[entry.period] : [];
        sales.push({ id: key.slice(PREFIX.length), time, money, plan, tier, renewal: entry.renewal === true,
          buyer: entry.premiumBuyer || null, source: marketingSource(entry.marketingSource) });
      }
    }
    cursor = page.list_complete ? null : page.cursor;
  } while (cursor);
  return sales;
}

// The Telegram date is the end of the 22:00–22:00 MSK interval. Admin
// reporting uses calendar days instead. Never persist these synthetic slots.
export function lavaReportSlot(sales, end) {
  const entries = sales.filter(sale => sale.time >= end - 86400000 && sale.time < end);
  return { purchases: entries.length, premiumPurchases: entries.map(sale =>
    ['lava', sale.source, sale.buyer, sale.money, sale.plan]) };
}
