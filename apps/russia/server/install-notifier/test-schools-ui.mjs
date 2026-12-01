import test from 'node:test';
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { mkdir } from 'node:fs/promises';
import worker from './worker.js';
import { createAdminSession } from './admin_security.js';
import { fixture } from './fixture-account.mjs';

function makeStatefulPortal() {
  const schools = [
    {
      id: 1,
      name: 'Автошкола «Старт»',
      active: true,
      has_active_account: true,
      learners_count: 14,
      confirmed_net_kopecks: 311_000,
      available_kopecks: 211_000,
      reserved_kopecks: 100_000,
      paid_kopecks: 0,
      pending_review_count: 1,
      pending_review_kopecks: 11_100,
      reconciliation_ok: true,
    },
  ];
  const pendingPurchases = [
    {
      id: 501,
      public_code: 'TRX-FX01',
      channel: 'appstore',
      environment: 'production',
      external_id: '200000123456',
      country: 'US',
      product_id: 'premium_month',
      product_label: 'Премиум на 1 месяц',
      charged_at: '2026-12-01T09:00:00.000Z',
      school_id: 1,
      school_name: 'Автошкола «Старт»',
      original_currency: 'USD',
      original_micros: 4_990_000,
      net_original_micros: 4_990_000,
      fx_rate_micros: null,
      fx_date: '',
      gross_kopecks: 0,
      net_kopecks: 0,
      review_reason: 'fx_unavailable',
      review_note: '',
      refunded: false,
    },
  ];
  const payouts = [
    {
      id: 701,
      public_code: 'PAY-1000TEST',
      school_id: 1,
      school_name: 'Автошкола «Старт»',
      amount_kopecks: 100_000,
      status: 'new',
      due_at: '2026-12-15T15:00:00.000Z',
      created_at: '2026-12-01T10:00:00.000Z',
      paid_at: null,
      bank_reference: '',
      operator_name: '',
      operator_note: '',
      account: {
        version: 1,
        entity_type: 'ooo',
        entity_label: 'ООО',
        legal_name: 'ООО «Автошкола Старт»',
        inn: '7701234567',
        kpp: '770101001',
        bank_name: 'ПАО Сбербанк',
        bik: '044525225',
        corr_account: '30101810400000000225',
        settlement_account: '40702810900000001234',
        masked_summary: 'ПАО Сбербанк ·••1234',
      },
    },
  ];

  const recomputeTotals = () => {
    const s = schools[0];
    s.available_kopecks = s.confirmed_net_kopecks - s.reserved_kopecks - s.paid_kopecks;
    return {
      confirmed_net_kopecks: s.confirmed_net_kopecks,
      available_kopecks: s.available_kopecks,
      reserved_kopecks: s.reserved_kopecks,
      paid_kopecks: s.paid_kopecks,
      pending_purchases_count: pendingPurchases.length,
      open_payouts_count: payouts.filter(p => ['new', 'in_progress', 'on_check'].includes(p.status)).length,
    };
  };

  return {
    getByName() {
      return {
        async adminFinance(op, payloadJson) {
          const body = JSON.parse(payloadJson || '{}');
          if (op === 'overview') {
            return JSON.stringify({
              status: 200,
              body: { schools, pending_purchases: pendingPurchases, payouts, recent_entries: [], totals: recomputeTotals() },
            });
          }
          if (op === 'payout_take') {
            payouts[0].status = 'in_progress';
            return JSON.stringify({ status: 200, body: { id: 701, status: 'in_progress' } });
          }
          if (op === 'payout_pay') {
            if (!body.bankReference) return JSON.stringify({ status: 400, body: { error: 'bank_reference_required' } });
            payouts[0].status = 'paid';
            payouts[0].bank_reference = body.bankReference;
            schools[0].reserved_kopecks = 0;
            schools[0].paid_kopecks += payouts[0].amount_kopecks;
            return JSON.stringify({ status: 200, body: { id: 701, status: 'paid' } });
          }
          if (op === 'resolve_purchase') {
            const idx = pendingPurchases.findIndex(p => p.id === Number(body.purchaseId));
            if (idx === -1) return JSON.stringify({ status: 404, body: { error: 'purchase_not_found' } });
            pendingPurchases.splice(idx, 1);
            if (body.decision === 'approve') {
              schools[0].confirmed_net_kopecks += Math.round((Number(body.netKopecks) * 30 + 50) / 100);
            }
            return JSON.stringify({ status: 200, body: { ok: true } });
          }
          if (op === 'adjust_school') {
            schools[0].confirmed_net_kopecks += Number(body.amountKopecks);
            return JSON.stringify({ status: 200, body: { ok: true } });
          }
          if (op === 'toggle_school_active') {
            schools[0].active = Boolean(body.active);
            return JSON.stringify({ status: 200, body: { active: schools[0].active } });
          }
          return JSON.stringify({ status: 400, body: { error: 'unsupported' } });
        },
      };
    },
  };
}

test('Admin /admin#schools UI: skeleton, bank details modal, payout processing, pending resolve, adjust and mobile viewport', { timeout: 120000 }, async () => {
  const { env } = fixture();
  env.SCHOOL_PORTAL = makeStatefulPortal();
  const token = await createAdminSession(env);

  const server = createServer(async (req, res) => {
    try {
      const chunks = [];
      for await (const c of req) chunks.push(c);
      const reqUrl = new URL(req.url, 'http://' + req.headers.host);
      const response = await worker.fetch(
        new Request(reqUrl, {
          method: req.method,
          headers: new Headers(req.headers),
          ...(chunks.length ? { body: Buffer.concat(chunks) } : {}),
        }),
        env,
        { waitUntil: p => p.catch(() => {}) },
      );
      res.writeHead(response.status, Object.fromEntries(response.headers));
      res.end(Buffer.from(await response.arrayBuffer()));
    } catch (e) {
      res.writeHead(500);
      res.end(String(e));
    }
  });
  await new Promise(r => server.listen(0, '127.0.0.1', r));
  const url = 'http://127.0.0.1:' + server.address().port;

  const { chromium } = createRequire(import.meta.url)('playwright');
  const browser = await chromium.launch({
    headless: true,
    executablePath: process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  });

  try {
    const context = await browser.newContext({ viewport: { width: 1440, height: 1000 }, reducedMotion: 'reduce' });
    await context.addCookies([{ name: 'pdd_admin_token', value: token, url, httpOnly: true, sameSite: 'Lax' }]);
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', err => errors.push(err.message));
    await page.route('**/*', route => (new URL(route.request().url()).origin === url ? route.continue() : route.abort()));

    await page.goto(url + '/admin#schools');
    await page.locator('#sc-state').filter({ hasText: 'Обновлено' }).waitFor();
    assert.equal(await page.locator('#schools-view').isVisible(), true);
    assert.equal(await page.locator('#schools-view').getAttribute('data-load-state'), 'ready');

    // Open payout bank details modal
    await page.locator('[data-sc-payout-account="701"]').click();
    await page.locator('#sc-account-details').filter({ hasText: '40702810900000001234' }).waitFor();
    await page.locator('#sc-account-close').click();

    // Move payout to in_progress, then mark paid with bank reference
    await page.locator('[data-sc-payout="take"][data-id="701"]').click();
    await page.locator('#sc-payouts-body').filter({ hasText: 'В работе' }).waitFor();

    await page.locator('[data-sc-payout-pay="701"]').click();
    await page.locator('#sc-pay-form [name="bankReference"]').fill('ПП-99881');
    await page.locator('#sc-pay-form button[type="submit"]').click();
    await page.locator('#sc-pay-dialog').waitFor({ state: 'hidden' });
    await page.locator('#sc-payouts-body').filter({ hasText: 'Выплачена' }).waitFor();
    await page.locator('#sc-payouts-body').filter({ hasText: 'ПП-99881' }).waitFor();

    // Approve pending purchase in RUB (370.00 -> +111 RUB commission)
    await page.locator('[data-sc-purchase-approve="501"]').click();
    await page.locator('#sc-resolve-form [name="amountRub"]').fill('370.00');
    await page.locator('#sc-resolve-form button[type="submit"]').click();
    await page.locator('#sc-resolve-dialog').waitFor({ state: 'hidden' });
    await page.locator('#sc-pending-body').filter({ hasText: 'Операций на ручной проверке нет' }).waitFor();

    // Adjust school balance +500 RUB
    await page.locator('[data-sc-adjust-school="1"]').click();
    await page.locator('#sc-adjust-form [name="amountRub"]').fill('500');
    await page.locator('#sc-adjust-form [name="reason"]').fill('Тестовая премия');
    await page.locator('#sc-adjust-form button[type="submit"]').click();
    await page.locator('#sc-adjust-dialog').waitFor({ state: 'hidden' });

    // Mobile 390px overflow check (viewport and every table wrapper)
    await page.setViewportSize({ width: 390, height: 844 });
    const noHorizontalOverflow = await page.evaluate(() => {
      if (document.documentElement.scrollWidth > document.documentElement.clientWidth) return false;
      return Array.from(document.querySelectorAll('#schools-view .sc-table-wrap')).every(
        wrap => wrap.scrollWidth <= wrap.clientWidth,
      );
    });
    assert.equal(noHorizontalOverflow, true);

    await mkdir('../../output/schools-ui', { recursive: true });
    await page.screenshot({ path: '../../output/schools-ui/admin-schools-mobile.png', fullPage: true });
    assert.deepEqual(errors, []);
  } finally {
    await browser.close();
    server.closeAllConnections();
    server.close();
  }
});
