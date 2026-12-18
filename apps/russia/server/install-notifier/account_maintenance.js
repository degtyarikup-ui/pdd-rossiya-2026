import { accountRpc } from './account_state.js';
import { PaymentScan } from './ops_platega_monitor.js';

// The caller classifies the original cause. Only these internal stage labels
// are exported to the incident log; KV keys and provider errors stay private.
export class ReconcilePageFailure extends Error {
  constructor(scope, stage, cause) {
    super('Account maintenance page failed', { cause });
    this.stage = scope + '.' + stage;
  }
}

async function page(env, scope, prefix, operation, select, scan) {
  const cursorKey = 'reconcile:' + scope + ':cursor';
  let stage = 'read_cursor';
  try {
    const cursor = await env.INSTALLS.get(cursorKey) || undefined;
    stage = 'list';
    const batch = await env.INSTALLS.list({ prefix, limit: 25, cursor });
    for (const entry of batch.keys || []) {
      let itemStage = 'read_item', value;
      try {
        const raw = await env.INSTALLS.get(entry.name);
        itemStage = 'decode_item';
        value = raw ? JSON.parse(raw) : null;
        const job = value && select(value);
        if (!job) continue;
        itemStage = 'account';
        if (scan) job.retryStatus = scan.canRetry(value);
        const response = await accountRpc(env, job.userId, operation, job);
        if (scan) scan.record(entry.name, value, response);
        else if (!response?.ok) throw new Error('account reconciliation unavailable');
      } catch {
        if (scan) scan.record(entry.name, value, null);
        else console.error('Account maintenance item deferred', scope, itemStage);
      }
    }
    if (batch.list_complete === false && batch.cursor) {
      stage = 'save_cursor';
      await env.INSTALLS.put(cursorKey, batch.cursor);
    } else {
      stage = 'clear_cursor';
      await env.INSTALLS.delete(cursorKey);
    }
  } catch (cause) {
    throw new ReconcilePageFailure(scope, stage, cause);
  }
}

export async function reconcilePayments(env) {
  if (!env.ACCOUNTS || !env.INSTALLS) return;
  const scan = new PaymentScan();
  // KV only discovers candidate keys; authoritative mutations live in AccountState.
  await page(env, 'payments', 'pay_order:', '/_account/reconcile', order => {
    const age = Date.now() - Date.parse(order.createdAt || order.confirmedAt);
    const unresolved = order.status === 'creation_unknown' && (order.txId || age <= 86400000);
    if (!order.userId || !(age < 180 * 86400000) ||
        (!unresolved && !['pending', 'confirmed', 'creating'].includes(order.status))) return null;
    return { userId: order.userId, orderId: order.orderId };
  }, scan);
  return scan;
}

export async function reconcileSubscriptions(env) {
  if (!env.ACCOUNTS || !env.INSTALLS) return;
  await page(env, 'subscriptions', 'user:', '/_account/refresh', user =>
    user.id && (user.verifiedPurchase || user.verifiedPurchases) ? { userId: user.id } : null);
}
