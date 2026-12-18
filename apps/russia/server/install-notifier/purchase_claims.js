// Strongly consistent ownership: two accounts cannot claim the same receipt
// concurrently (Workers KV is eventually consistent and is not a lock).
export class PurchaseClaims {
  constructor(state) { this.state = state; }
  async fetch(request) {
    if (request.method === 'GET') return Response.json({ userId: await this.state.storage.get('owner') || null });
    if (request.method !== 'POST') return new Response(null, { status: 405 });
    const { userId, expectedOwner, start, purchaseDate } = await request.json();
    const resubscribe = new URL(request.url).pathname === '/resubscribe';
    if (typeof userId !== 'string' || !userId) return new Response(null, { status: 400 });
    const allowed = await this.state.storage.transaction(async txn => {
      const owner = await txn.get('owner');
      const floor = await txn.get('resubscribedAt');
      if (resubscribe) {
        // Internal only, after proof from Apple. A concurrent claim or stale
        // proof cannot move ownership back to an earlier period.
        if (!owner || owner !== expectedOwner || owner === userId ||
            !Number.isSafeInteger(start) || start <= (floor || 0) || start > Date.now()) return false;
        await txn.put('resubscribedAt', start);
      } else if ((owner && owner !== userId) ||
                 (floor && !(Number.isSafeInteger(purchaseDate) && purchaseDate >= floor))) return false;
      await txn.put('owner', userId);
      return true;
    });
    return new Response(null, { status: allowed ? 204 : 403 });
  }
}
