import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { inflateSync } from 'node:zlib';
import { enqueueDaily, dailyReport, summary } from '../telegram_daily.js';
import { renderDailyChart } from '../telegram_chart.js';
import { reportRange } from '../periods.js';

function fixture(t) {
  const sql = new DatabaseSync(':memory:');
  t.after(() => sql.close());
  sql.exec('PRAGMA foreign_keys=ON');
  const migrations = new URL('../migrations/', import.meta.url);
  for (const name of readdirSync(migrations).filter(name => name.endsWith('.sql')).sort()) {
    sql.exec(readFileSync(new URL(name, migrations), 'utf8'));
  }
  const db = {
    prepare(query) {
      const stmt = sql.prepare(query);
      return { bind: (...args) => () => ({ results: stmt.all(...args) }) };
    },
    batch: queries => queries.map(query => query()),
  };
  return { db, sql };
}

const hour = 3600000;
const end = Date.parse('2026-03-27T19:00Z');
const [start] = reportRange(end).slice(-2);
const month = 'online.pdddrive.israel.sub.month';
const halfYear = 'online.pdddrive.israel.sub.6months';

function checkPng(photo) {
  assert.ok(photo instanceof Uint8Array && photo.length < 100000);
  const bytes = Buffer.from(photo);
  assert.equal(bytes.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
  assert.equal(bytes.readUInt32BE(16), 960);
  assert.equal(bytes.readUInt32BE(20), 520);
  const idat = [];
  for (let i = 8; i < bytes.length;) {
    const length = bytes.readUInt32BE(i);
    if (bytes.toString('ascii', i + 4, i + 8) === 'IDAT') idat.push(bytes.subarray(i + 8, i + 8 + length));
    i += length + 12;
  }
  return inflateSync(Buffer.concat(idat));
}

test('only one pair per local 22:00, including both clock changes', async t => {
  const { db, sql } = fixture(t);
  const autumn = Date.parse('2026-10-25T20:00Z');
  assert.equal(end - start, 23 * hour);
  assert.equal(autumn - reportRange(autumn).at(-2), 25 * hour);
  for (const cutoff of [end, autumn]) {
    for (const offset of [-hour, 0, 0, 30 * 60000, hour]) await enqueueDaily(db, cutoff + offset);
  }
  const rows = sql.prepare('SELECT kind,created,bucket FROM il_tg_queue ORDER BY id').all();
  assert.deepEqual(rows.map(r => [r.kind, r.created, r.bucket]),
    [end, autumn].flatMap(at => [['daily', at, 'daily/' + at], ['premium', at, 'premium/' + at], ['error_digest', at, 'error_digest/' + at]]));
});

test('general report follows local 22–22, excludes updates and preserves actual weekly totals', async t => {
  const { db, sql } = fixture(t);
  const add = sql.prepare('INSERT INTO il_installs(device,kind,created) VALUES(?,?,?)');
  add.run('a', 'new', start - 1);
  add.run('b', 'new', start);
  add.run('c', 'update', start);
  add.run('d', 'new', end - 1);
  add.run('e', 'new', end);
  sql.prepare('INSERT INTO il_accounts(id,profile,created) VALUES(?,?,?)').run('account', 'private', start);
  sql.prepare('INSERT INTO il_reports(id,question,message,created) VALUES(?,?,?,?)')
    .run('report', 'question', 'private <a>name@example.org</a>', end - 1);
  const event = sql.prepare('INSERT INTO il_events VALUES(?,?,?,?,?)');
  event.run('private-device', 'usage', 'a', '{}', start);
  event.run('private-device', 'usage', 'b', '{}', end - 1);
  event.run('private-device', 'diagnostics', 'c', '{"operation":"auth.recovered"}', end - 1);
  sql.exec("INSERT INTO il_ai VALUES('2026-03-27','private',42)");
  const { text, photo } = await dailyReport(db, end, false);
  assert.equal(text, await summary(db, end, false));
  assert.ok(text.length < 1024);
  assert.ok(text.startsWith('📊 <b>Итоги за сутки</b>\n<i>26 мар 22:00 — 27 мар 22:00 Иерусалим</i>\n\n'));
  assert.match(text, /📱 <b>Приложение<\/b>\nПервые запуски: <b>2<\/b>\nНовые аккаунты: <b>1<\/b>/);
  assert.match(text, /Покупки Premium: <b>0<\/b>/);
  assert.match(text, /Активные устройства: <b>1<\/b>\nДиагностика: <b>1<\/b>/);
  assert.match(text, /Жалобы: <b>1<\/b>\n🤖 ИИ-запросы: <b>—<\/b>/);
  assert.doesNotMatch(text, /@|private|МСК|42|[▁-█]/);
  const raw = checkPng(photo);
  assert.equal(raw.length, 961 * 520);
  const pixel = (x, y) => raw[y * 961 + x + 1];
  assert.equal(pixel(128 + 112 * 5, 420), 3);
  assert.equal(pixel(128 + 112 * 6, 335), 3);
  assert.equal(pixel(128 + 112 * 6 + 42, 420), 4);
  assert.equal(pixel(128 + 112 * 6 + 42, 335), 0);
});

test('premium groups real receipts by buyer, plan and store, never codes, grants or test receipts', async t => {
  const { db, sql } = fixture(t);
  const account = sql.prepare("INSERT INTO il_accounts(id,profile,created) VALUES(?,'{}',?)");
  account.run('buyer', start - 1);
  account.run('sandbox', start - 1);
  const sale = sql.prepare('INSERT INTO il_store VALUES(?,?,?,?,?,?)');
  const check = sql.prepare('INSERT INTO il_receipt_checks VALUES(?,?,?,?,?,?)');
  for (const [id, user, store, plan, at] of [
    ['old', 'buyer', 'appstore', month, start - 1],
    ['first', 'buyer', 'appstore', month, start],
    ['second', 'buyer', 'googleplay', month, end - 1000],
    ['third', 'buyer', 'googleplay', halfYear, end - 1],
    ['later', 'buyer', 'appstore', halfYear, end],
    ['test', 'sandbox', 'googleplay', halfYear, start],
  ]) {
    sale.run(id, user, store, plan, end + hour, at);
    check.run(id, user, 'private-proof', user === 'sandbox' ? 'test' : 'production', at, end);
  }
  sql.exec("UPDATE il_store SET expires=expires+3600000 WHERE receipt='old'");
  sql.prepare("INSERT INTO il_grants VALUES('grant','buyer',1,?)").run(start);
  sql.prepare("INSERT INTO il_promos VALUES('PRIVATE',3,1,1,?)").run(start);
  sql.prepare("INSERT INTO il_redemptions VALUES('PRIVATE','subject','buyer',?)").run(start);
  const { text, photo } = await dailyReport(db, end, true);
  assert.equal(text, await summary(db, end, true));
  assert.ok(text.length < 1024);
  assert.ok(text.startsWith('<b>Premium за сутки</b>\n<i>26 мар 22:00 — 27 мар 22:00 Иерусалим</i>'));
  assert.match(text, /⭐ Покупатели: <b>1<\/b>\nПодтверждённые покупки: <b>3<\/b>/);
  assert.match(text, /📅 <b>Какие тарифы купили<\/b>\nНа месяц: <b>1<\/b>\nНа 6 месяцев: <b>1<\/b>/);
  assert.match(text, /💳 <b>Как оплатили<\/b>\nApp Store: <b>1<\/b>\nGoogle Play: <b>2<\/b>/);
  assert.match(text, /Источник не записан → Google Play: <b>2<\/b>/);
  assert.match(text, /Выдачи вручную: <b>1<\/b>\nПромокоды: <b>1<\/b>/);
  assert.match(text, /Активный Premium: <b>1<\/b>/);
  assert.doesNotMatch(text, /Сумма|[$₽₪]|private|buyer|sandbox|МСК|RuStore|Lava|[▁-█]/i);
  assert.match(await summary(db, end, false), /Покупки Premium: <b>3<\/b>/);
  const raw = checkPng(photo);
  assert.equal(raw.length, 961 * 520);
  assert.equal(raw[420 * 961 + 128 + 112 * 6 + 1], 7);
  assert.equal(raw[335 * 961 + 128 + 112 * 6 + 42 + 1], 3);
});

test('no fabricated prices, marketing or tariff split with no data or a legacy plan', async t => {
  const { db, sql } = fixture(t);
  const text = await summary(db, end, true);
  assert.match(text, /Покупатели: <b>0<\/b>/);
  assert.doesNotMatch(text, /Источник|Сумма|Подтверждённые/);
  sql.prepare("INSERT INTO il_store VALUES('r','subject','appstore',?,?,?)")
    .run('<a>private</a>', end + hour, start);
  const legacy = await summary(db, end, true);
  assert.doesNotMatch(legacy, /private|subject|<a>/);
  assert.match(legacy, /На месяц: <b>—<\/b>\nНа 6 месяцев: <b>—<\/b>/);
  assert.match(legacy, /<i>— нет данных<\/i>/);
});

test('a failed PNG encoder still permits text delivery', async t => {
  const { db } = fixture(t);
  await assert.rejects(renderDailyChart([]), /seven days/);
  t.mock.method(globalThis, 'CompressionStream', function () { throw new Error('unavailable'); });
  for (const premium of [false, true]) {
    const { text, photo } = await dailyReport(db, end, premium);
    assert.equal(photo, null);
    assert.equal(text, await summary(db, end, premium));
  }
});
