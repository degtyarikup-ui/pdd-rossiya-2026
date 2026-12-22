import test from 'node:test';
import assert from 'node:assert/strict';
import { computeEconomyStats, DEFAULT_ECONOMY_CONFIG } from './economy_admin.js';
import { receiveVpsSnapshot, VPS_SNAPSHOT_KEY } from './ops_vps_monitor.js';

const start = Date.parse('2026-11-30T20:40:00Z');
const step = 15 * 60000;
const bill = { id: 7, service_id: 123, status: 1, type: 'Services', paid_date: '2026-12-01', amount_total: 3.56, curr: 'RUR' };
function fixture(extraExpenses = []) {
  const store = new Map([['economy_config', JSON.stringify({ ...DEFAULT_ECONOMY_CONFIG, domainEnabled: false,
    cloudflareEnabled: false, extraExpenses, manualRevenues: [{ id:'sale', title:'Sale', amount:100, currency:'RUB', store:'other', date:'2026-12-01' }] })]]);
  const env = { PDD_MNOGOWEB_SERVICE_ID:'123', PDD_VPS_HEALTH_PASSWORD:'test', SITE_GATEWAY_IP:'192.0.2.1',
    INSTALLS: {
      get: async (key,type) => type === 'json' ? JSON.parse(store.get(key) ?? null) : store.get(key) ?? null,
      put: async (key,v) => store.set(key,v), list: async () => ({keys:[],list_complete:true}),
    } };
  const push = async (index, amount, invoices = [], currency = 'RUR') => {
    const updatedAt = start + step * index;
    const balance = amount === null ? undefined : { updatedAt, amount, currency };
    return (await receiveVpsSnapshot(new Request('https://test.invalid/', {
      method: 'POST', headers: { Authorization:'Bearer test', 'cf-connecting-ip':env.SITE_GATEWAY_IP },
      body: JSON.stringify({ updatedAt, failures:[], billing:{updatedAt, invoices, balance} }),
    }), env, updatedAt)).status;
  };
  const stats = (period = 'month', index = 6) => computeEconomyStats(env, period,
    { now: start + index * step, fx:{rubPerUsd:80, rubPerUnit:{KZT:0.2}} });
  return { push, stats, store, env };
}

test('Moscow days, top-ups, retries and missing readings preserve one estimate per day without Telegram', async () => {
  const {push,stats} = fixture();
  assert.equal(await push(0,100),204);
  await push(1,99);
  await push(2,96);
  await push(2,96);
  await push(3,196);
  await push(4,null);
  await push(5,192);
  await push(3,196);
  await push(6,192);
  const result = await stats();
  assert.equal(result.expenses.totalRub,7);
  assert.equal(result.usd.expenses.totalUsd,0.09);
  assert.equal(result.usd.profit.operatingUsd,1.16);
  assert.equal(result.expenses.lines.length,2);
  assert.equal(result.mnogoweb.balance.amount,192);
  assert.equal((await stats('2026-11')).expenses.totalRub,1);
  assert.equal((await stats('all')).expenses.totalRub,8);
  assert.equal((await stats('30d')).expenses.totalRub,8);
});

test('late and corrected service invoices replace the covered amount, including exact manual matches', async () => {
  const manual = { id:'manual', date:bill.paid_date, title:'VPS Mnogoweb', frequency:'once', currency:'RUB', amount:3.56 };
  const {push,stats,store} = fixture([manual]);
  await push(1,50);
  await push(2,40);
  await push(3,40,[bill,bill]);
  const report = await stats();
  assert.equal(report.expenses.totalRub,10);
  assert.equal(report.expenses.lines.find(row=>row.estimated).amount,6.44);
  assert.equal(report.expenses.lines.find(row=>row.receipt).matchedManualId,manual.id);
  assert.equal(report.config.extraExpenses.length,1);
  await push(4,40,[{...bill,id:8,amount_total:6.44}]);
  await push(5,40,[]);
  store.delete(VPS_SNAPSHOT_KEY);
  const all = await stats('all',15);
  assert.equal(all.mnogoweb.stale,true);
  assert.equal(all.expenses.totalRub,10);
  assert.ok(all.expenses.lines.every(row=>!row.estimated));
  await push(16,40,[{...bill,id:8,amount_total:8.44}]);
  assert.equal((await stats('all',16)).expenses.totalRub,12);
});

test('rejects other services, balance credits and unpaid invoices, prevents cross-currency and long-gap deltas', async () => {
  const {push,stats} = fixture();
  for (const changes of [{service_id:11},{type:'Balance'},{status:0}]) assert.equal(await push(0,100,[{...bill,...changes}]),400);
  await push(1,100);
  await push(2,10,[],'KZT');
  await push(110,5,[],'KZT');
  await push(111,0,[],'KZT');
  const report = await stats('all',111);
  assert.equal(report.expenses.totalRub,1);
  assert.equal(report.usd.expenses.totalUsd,0.01);
  assert.equal(report.expenses.lines.length,1);
});

test('before first archive uses the service-filtered snapshot and never derives an expense from a lone balance', async () => {
  const {store,stats,env} = fixture();
  store.set(VPS_SNAPSHOT_KEY,JSON.stringify({billing:{updatedAt:start,invoices:[bill],balance:{updatedAt:start,currency:'RUR',amount:300}}}));
  const report = await stats();
  assert.equal(report.expenses.totalRub,3.56);
  assert.equal(report.mnogoweb.balance.currency,'RUB');
  delete env.PDD_MNOGOWEB_SERVICE_ID;
  assert.equal((await stats()).expenses.totalRub,0);
});
