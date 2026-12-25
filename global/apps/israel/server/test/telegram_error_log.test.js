import {test} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {classify, enqueueSpikes, errorCsv, errorDigest, exportHelp, spikeMessage} from '../telegram_error_log.js';

const hour = 3600000;
const end = Date.parse('2026-03-27T19:00:00Z'); // 22:00 in Jerusalem after the spring DST change.

function fixture(t) {
  const sql = new DatabaseSync(':memory:');
  t.after(() => sql.close());
  for (const name of ['0001_israel','0002_study','0003_admin','0004_telegram']) {
    sql.exec(readFileSync(new URL('../migrations/'+name+'.sql', import.meta.url), 'utf8'));
  }
  const db = {
    prepare(query) {
      const stmt = sql.prepare(query);
      return {bind: (...args) => ({
        first:() => stmt.get(...args),
        all:() => ({results:stmt.all(...args)}),
        run:() => stmt.run(...args),
      })};
    },
  };
  function group(fields, delivered, repeats=1, created=end-1) {
    sql.prepare("INSERT INTO il_tg_queue(kind,ref,created,repeats,delivered) VALUES('error',?,?,?,?)")
      .run(JSON.stringify(fields), created, repeats, delivered);
  }
  let sequence = 0;
  function event(device, created=end, ts=created, code='network:tls') {
    const data = JSON.stringify({ts,category:'auth',operation:'auth.session',code});
    sql.prepare("INSERT INTO il_events VALUES(?,'diagnostics',?,?,?)")
      .run('private-device-'+device, String(++sequence), data, created);
  }
  const spikes = () => sql.prepare("SELECT ref FROM il_tg_queue WHERE kind='spike'").all();
  return {db,group,event,spikes};
}

test('only device and network failures are quiet, never verification or configuration errors', () => {
  assert.equal(classify({operation:'auth.provider',code:'sign_in_failed:7'}),'auth_provider');
  assert.equal(classify({operation:'auth.provider',code:'apple_unknown'}),'auth_provider');
  assert.equal(classify({operation:'auth.session',code:'timeout:3x'}),'auth_server');
  assert.equal(classify({operation:'iap.init',code:'billing_unavailable'}),'store');
  assert.equal(classify({operation:'support.send',code:'network:tls'}),'app');
  assert.equal(classify({operation:'auth.provider',code:'sign_in_failed:10'}),null);
  assert.equal(classify({operation:'iap.products',code:'products_incomplete'}),null);
  assert.equal(classify({category:'server',operation:'auth.session',code:'timeout'}),null);
  for (const operation of ['premium.verify','iap.buy','iap.complete','iap.process','api.user.purchase']) {
    assert.equal(classify({operation,code:'timeout'}),null);
  }
});

test('CSV modes distinguish retention, delivery and background without exporting recovered logins', async t => {
  t.mock.method(Date, 'now', () => end);
  const {db,group} = fixture(t);
  group(['purchase','iap.buy','item_unavailable','googleplay','1.0.2+13','android'], end, 2);
  group(['auth','auth.session','network:tls'], 0, 3);
  group(['auth','auth.recovered','retry_ok:2x'], 0);
  group(['purchase','iap.products','products_incomplete'], null);
  group(['app','support.send','network'], 0, 1, end-25*hour);
  group(['server','support','unavailable'], end, 1, end-89*24*hour);
  group(['server','internal','unavailable'], end, 1, end-91*24*hour);
  for (const mode of ['day','day_full','all','all_full']) {
    assert.ok(exportHelp.includes('/export_'+mode));
    const csv = await errorCsv(db,mode);
    assert.ok(csv.startsWith('\uFEFFВремя (Иерусалим);'));
    assert.ok(csv.endsWith('\r\n'));
    assert.match(csv,/27\.03\.2026, 21:59:59;Ошибка;Да;purchase;iap.buy;item_unavailable;googleplay;android;1.0.2\+13;2/);
    assert.match(csv,/Предупреждение;В очереди;purchase;iap.products;products_incomplete/);
    assert.equal(csv.includes('Фон;Нет;auth;auth.session;network:tls'),mode.endsWith('_full'));
    assert.equal(csv.includes('support.send'),mode==='all_full');
    assert.equal(csv.includes('server;support;unavailable'),mode.startsWith('all'));
    assert.doesNotMatch(csv,/internal|recovered|retry_ok/);
  }
  await assert.rejects(errorCsv(db,'other'));
});

test('no arbitrary text, CSV formulas, PII or HTML in exported fields and digests', async t => {
  t.mock.method(Date, 'now', () => end);
  const {db,group} = fixture(t);
  group(['app','=formula()','+formula',' @attack','10;=formula','\t-danger'], 0);
  group(['<a>','person@example.test','123456789','x";\n=secret','1.2','text from client'], 0);
  group(['private','Alice.Smith','private_code','surname','token','user.name'], 0);
  const csv = await errorCsv(db,'all_full');
  assert.equal(csv.trimEnd().split('\r\n').length,4);
  const digest = await errorDigest(db,end);
  assert.doesNotMatch(csv+digest,/formula|attack|danger|<a>|person|123456789|secret|client|private|Alice|surname|user.name/);
});

test('digest follows the local reporting day and counts only suppressed groups with repeats', async t => {
  const {db,group} = fixture(t);
  group(['auth','auth.recovered','retry_ok:2x'], 0, 4);
  group(['auth','auth.session','network'], null);
  group(['auth','auth.session','network'], end);
  group(['auth','auth.session','network'], 0, 9, end-23*hour-1);
  group(['auth','auth.session','network'], 0, 9, end);
  assert.equal(await errorDigest(db,end),null);
  group(['auth','auth.session','network'], 0, 3, end-23*hour);
  group(['auth','auth.session','timeout'], 0, 2);
  group(['app','support.send','network:socket'], 0);
  const digest = await errorDigest(db,end);
  assert.match(digest,/за сутки — 6/);
  assert.match(digest,/при входе — 5/);
  assert.match(digest,/внутри приложения — 1/);
  assert.doesNotMatch(digest,/recovered|retry_ok/);
});

test('spikes count different installations, skip delayed uploads and enforce a three-hour cooldown', async t => {
  const {db,event,spikes} = fixture(t);
  for(let i=0; i<5; i++) event(i);
  event(0);
  event(6,end,end-hour);
  event(7,end-hour);
  event(8,end,end,'invalid_response');
  await enqueueSpikes(db,end,'auth_server');
  assert.equal(spikes().length,0);
  event(5,end,end,'timeout:2x');
  await Promise.all([enqueueSpikes(db,end,'auth_server'),enqueueSpikes(db,end,'auth_server')]);
  assert.equal(spikes().length,1);
  const report = spikes()[0].ref;
  assert.doesNotMatch(report,/device/);
  assert.match(spikeMessage(report),/<b>6<\/b>.*<b>7<\/b>/);
  for(let i=0; i<6; i++) event(i,end+3*hour-1);
  await enqueueSpikes(db,end+3*hour-1,'auth_server');
  assert.equal(spikes().length,1);
  await enqueueSpikes(db,end+3*hour,'auth_server');
  assert.equal(spikes().length,2);
});

test('spike threshold is four times the previous 24-hour mean, rounded up', async t => {
  const {db,event,spikes} = fixture(t);
  for(let i=1; i<=24; i++) {
    event(1,end-i*hour);
    event(2,end-i*hour);
  }
  event(3,end-3*hour);
  for(let i=0; i<8; i++) event(i);
  await enqueueSpikes(db,end,'auth_server');
  assert.equal(spikes().length,0);
  event(8);
  await enqueueSpikes(db,end,'auth_server');
  assert.equal(spikes().length,1);
});
