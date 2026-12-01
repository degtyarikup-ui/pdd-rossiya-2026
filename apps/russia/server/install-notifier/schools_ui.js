// Operator control plane for driving schools: balances, pending FX/mismatch review, adjustments and payouts.
export const SCHOOLS_NAV_HTML = String.raw`
<button class="nav-item" data-feature="schools"><svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21h18M5 21V9l7-5 7 5v12M10 21v-5h4v5"/></svg><span>Автошколы</span></button>`;

export const SCHOOLS_VIEW_HTML = String.raw`
<div id="schools-view" style="display:none">
<style>
#schools-view [hidden]{display:none!important}
#schools-view{--sc-muted:#747B88;--sc-line:#EDF0F3;color:var(--text,#17191E)}
.sc-toolbar,.sc-actions{display:flex;align-items:center;gap:12px;flex-wrap:wrap}
.sc-toolbar{justify-content:space-between;margin-bottom:20px}
.sc-muted{color:var(--sc-muted);font-size:13px;line-height:1.5}
.sc-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:16px;margin-bottom:20px}
.sc-card{background:#fff;border-radius:22px;padding:22px;margin-bottom:18px}
.sc-kpis .sc-card{margin-bottom:0}
.sc-kpis strong{display:block;font-size:28px;font-weight:650;letter-spacing:-.8px;margin-top:10px;font-variant-numeric:tabular-nums}
.sc-kpis .sc-primary{background:#0574F8;color:#fff}
.sc-primary .sc-muted{color:#e6f0ff}
.sc-card-head{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:14px;flex-wrap:wrap}
.sc-card-head h3{margin:0;font-size:17px;font-weight:600}
.sc-table-wrap{overflow:auto}
.sc-table{width:100%;border-collapse:collapse;text-align:left;font-size:13px}
.sc-table th{font-weight:500;color:var(--sc-muted);padding:0 10px 12px;white-space:nowrap}
.sc-table td{padding:14px 10px;border-top:1px solid var(--sc-line);vertical-align:middle}
.sc-table th:first-child,.sc-table td:first-child{padding-left:0}
.sc-table th:last-child,.sc-table td:last-child{padding-right:0}
.sc-num{font-variant-numeric:tabular-nums;white-space:nowrap}
.sc-badge{display:inline-flex;align-items:center;border-radius:8px;padding:4px 9px;font-size:12px;font-weight:600;white-space:nowrap;background:#F0F2F5;color:#525B6B}
.sc-badge.new{background:#EAF2FF;color:#1259C3}
.sc-badge.in_progress{background:#EFEAFE;color:#543FA8}
.sc-badge.on_check,.sc-badge.pending{background:#FFF3DE;color:#985712}
.sc-badge.paid,.sc-badge.ok{background:#E6F6EE;color:#177D56}
.sc-badge.rejected{background:#FFEBE6;color:#AE2D1B}
.sc-row-actions{display:flex;gap:6px;flex-wrap:wrap;justify-content:flex-end}
.sc-row-actions .btn-action{font-size:12px;padding:6px 10px;white-space:nowrap}
.sc-empty{text-align:center;padding:28px 12px!important;color:var(--sc-muted)}
.sc-feedback{padding:12px 16px;border-radius:12px;background:#E6F6EE;color:#177D56;margin-bottom:16px;font-size:13px}
.sc-feedback.error{background:#FFF0EB;color:#AC422B}
.sc-neg{color:#B22E22;font-weight:600}
#schools-view dialog{margin:auto;border:0;border-radius:22px;padding:24px;width:min(480px,calc(100% - 28px));max-height:calc(100svh - 28px);overflow:auto;background:#fff;color:#17191E;box-sizing:border-box}
#schools-view dialog::backdrop{background:#17223655;backdrop-filter:blur(3px)}
.sc-dialog-title{margin:0 0 18px;font-size:20px;font-weight:600}
.sc-field{display:flex;flex-direction:column;gap:6px;margin-bottom:14px;font-size:13px}
.sc-field input,.sc-field select,.sc-field textarea{border:1px solid #E4E7EC;background:#fff;border-radius:10px;padding:10px 12px;font:inherit;color:inherit;width:100%;box-sizing:border-box}
.sc-dialog-error{background:#FFF0EB;color:#AC422B;border-radius:10px;padding:10px 12px;font-size:13px;margin:10px 0 0}
.sc-dialog-actions{display:flex;justify-content:flex-end;gap:8px;margin-top:18px;flex-wrap:wrap}
.sc-kv-list{display:grid;gap:8px;font-size:13px}
.sc-kv-row{display:flex;justify-content:space-between;gap:12px;padding:7px 0;border-bottom:1px solid var(--sc-line)}
.sc-kv-row span:first-child{color:var(--sc-muted)}
.sc-kv-row strong{text-align:right;overflow-wrap:anywhere}
@media(max-width:1000px){.sc-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:600px){
  .sc-kpis{grid-template-columns:1fr;gap:10px}
  .sc-card{padding:16px;border-radius:18px}
  .sc-table thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
  .sc-table,.sc-table tbody{display:block}
  .sc-table tr{display:grid;grid-template-columns:1fr 1fr;gap:8px 12px;border-top:1px solid var(--sc-line);padding:14px 0}
  .sc-table tr:first-child{border-top:0;padding-top:4px}
  .sc-table td{padding:0;border:0;min-width:0}
  .sc-table td[data-label]::before{content:attr(data-label);display:block;color:var(--sc-muted);font-size:11px;margin-bottom:2px}
  .sc-table td:first-child,.sc-table td:last-child,.sc-table td.sc-empty{grid-column:1/-1}
  .sc-row-actions{justify-content:flex-start}
}
</style>
<div class="sc-toolbar">
  <span class="sc-muted">Учёт 30% комиссии автошкол, сверка курсов и выплаты от 1 000 ₽</span>
  <div class="sc-actions">
    <span id="sc-state" class="admin-data-state" role="status"></span>
    <button class="btn-action" id="sc-refresh" type="button">Обновить</button>
    <button class="btn-action btn-primary" id="sc-open-adjust" type="button">+ Корректировка</button>
  </div>
</div>
<div id="sc-feedback" class="sc-feedback" role="status" hidden></div>

<div class="sc-kpis">
  <div class="sc-card sc-primary"><span class="sc-muted">Доступно школам</span><strong id="sc-kpi-available">—</strong></div>
  <div class="sc-card"><span class="sc-muted">Зарезервировано в заявках</span><strong id="sc-kpi-reserved">—</strong></div>
  <div class="sc-card"><span class="sc-muted">Ожидают сверки / заявки</span><strong id="sc-kpi-pending">—</strong></div>
  <div class="sc-card"><span class="sc-muted">Выплачено</span><strong id="sc-kpi-paid">—</strong></div>
</div>

<section class="sc-card" aria-label="Заявки на выплату">
  <div class="sc-card-head">
    <h3>Заявки на выплату</h3>
    <span class="sc-muted" id="sc-payouts-count"></span>
  </div>
  <div class="sc-table-wrap">
    <table class="sc-table">
      <thead><tr><th>Заявка</th><th>Школа</th><th>Сумма</th><th>Статус</th><th>Срок / Оплата</th><th aria-label="Действия"></th></tr></thead>
      <tbody id="sc-payouts-body"><tr><td colspan="6" class="sc-empty">Загрузка…</td></tr></tbody>
    </table>
  </div>
</section>

<section class="sc-card" aria-label="Покупки на проверке">
  <div class="sc-card-head">
    <h3>Покупки на проверке (курс ЦБ / сверка)</h3>
    <span class="sc-muted" id="sc-pending-count"></span>
  </div>
  <div class="sc-table-wrap">
    <table class="sc-table">
      <thead><tr><th>Операция</th><th>Канал / Дата</th><th>Школа</th><th>Исходная сумма</th><th>Причина</th><th aria-label="Действия"></th></tr></thead>
      <tbody id="sc-pending-body"><tr><td colspan="6" class="sc-empty">Загрузка…</td></tr></tbody>
    </table>
  </div>
</section>

<section class="sc-card" aria-label="Балансы автошкол">
  <div class="sc-card-head">
    <h3>Автошколы и балансы</h3>
    <span class="sc-muted" id="sc-schools-count"></span>
  </div>
  <div class="sc-table-wrap">
    <table class="sc-table">
      <thead><tr><th>Школа</th><th>Статус</th><th>Начислено нетто</th><th>Доступно</th><th>В заявках</th><th>Выплачено</th><th aria-label="Действия"></th></tr></thead>
      <tbody id="sc-schools-body"><tr><td colspan="7" class="sc-empty">Загрузка…</td></tr></tbody>
    </table>
  </div>
</section>

<dialog id="sc-account-dialog" aria-labelledby="sc-account-title">
  <h2 class="sc-dialog-title" id="sc-account-title">Реквизиты выплаты</h2>
  <div id="sc-account-details" class="sc-kv-list"></div>
  <div class="sc-dialog-actions"><button class="btn-action" id="sc-account-close" type="button">Закрыть</button></div>
</dialog>

<dialog id="sc-pay-dialog" aria-labelledby="sc-pay-title">
  <form id="sc-pay-form">
    <h2 class="sc-dialog-title" id="sc-pay-title">Отметить выплату</h2>
    <p class="sc-muted" id="sc-pay-summary"></p>
    <label class="sc-field">Номер платёжного поручения / референс *
      <input name="bankReference" required maxlength="120" placeholder="ПП-123456">
    </label>
    <label class="sc-field">Примечание оператора
      <input name="note" maxlength="250" placeholder="Опционально">
    </label>
    <p id="sc-pay-error" class="sc-dialog-error" role="alert" hidden></p>
    <div class="sc-dialog-actions">
      <button class="btn-action" type="button" data-sc-close>Отмена</button>
      <button class="btn-action btn-primary" type="submit">Подтвердить выплату</button>
    </div>
  </form>
</dialog>

<dialog id="sc-reject-dialog" aria-labelledby="sc-reject-title">
  <form id="sc-reject-form">
    <h2 class="sc-dialog-title" id="sc-reject-title">Отклонить заявку</h2>
    <p class="sc-muted" id="sc-reject-summary"></p>
    <label class="sc-field">Причина отклонения *
      <input name="note" required maxlength="250" placeholder="Например, неверные реквизиты">
    </label>
    <p id="sc-reject-error" class="sc-dialog-error" role="alert" hidden></p>
    <div class="sc-dialog-actions">
      <button class="btn-action" type="button" data-sc-close>Отмена</button>
      <button class="btn-action btn-primary" type="submit">Отклонить</button>
    </div>
  </form>
</dialog>

<dialog id="sc-resolve-dialog" aria-labelledby="sc-resolve-title">
  <form id="sc-resolve-form">
    <h2 class="sc-dialog-title" id="sc-resolve-title">Подтвердить сумму в рублях</h2>
    <p class="sc-muted" id="sc-resolve-summary"></p>
    <label class="sc-field">Чистая сумма покупки, ₽ *
      <input name="amountRub" required placeholder="370.00" inputmode="decimal">
    </label>
    <label class="sc-field">Комментарий сверки
      <input name="note" maxlength="250" placeholder="Подтверждено по выписке">
    </label>
    <p id="sc-resolve-error" class="sc-dialog-error" role="alert" hidden></p>
    <div class="sc-dialog-actions">
      <button class="btn-action" type="button" data-sc-close>Отмена</button>
      <button class="btn-action btn-primary" type="submit">Начислить 30%</button>
    </div>
  </form>
</dialog>

<dialog id="sc-adjust-dialog" aria-labelledby="sc-adjust-title">
  <form id="sc-adjust-form">
    <h2 class="sc-dialog-title" id="sc-adjust-title">Ручная корректировка баланса</h2>
    <label class="sc-field">Автошкола *
      <select name="schoolId" id="sc-adjust-school" required></select>
    </label>
    <label class="sc-field">Сумма комиссии, ₽ (может быть со знаком «-») *
      <input name="amountRub" required placeholder="500 или -300">
    </label>
    <label class="sc-field">Основание корректировки *
      <input name="reason" required maxlength="250" placeholder="Сверка реестра / компенсация">
    </label>
    <p id="sc-adjust-error" class="sc-dialog-error" role="alert" hidden></p>
    <div class="sc-dialog-actions">
      <button class="btn-action" type="button" data-sc-close>Отмена</button>
      <button class="btn-action btn-primary" type="submit">Провести</button>
    </div>
  </form>
</dialog>
</div>`;

export const SCHOOLS_CLIENT_JS = String.raw`
(function () {
  var dataState = null, loaded = false, reqId = 0;
  var activePayout = null, activePurchase = null;
  var payoutStatusLabels = {
    new: 'Новая', in_progress: 'В работе', on_check: 'На проверке',
    paid: 'Выплачена', rejected: 'Отклонена', canceled: 'Отменена'
  };
  var reasonLabels = {
    fx_unavailable: 'Нет курса ЦБ', missing_amount: 'Сумма неизвестна',
    mismatch: 'Несовпадение суммы', requires_refund: 'Требует возврата', manual_check: 'Ручная проверка'
  };
  function el(id) { return document.getElementById(id); }
  function esc(v) { return adminEsc(v); }
  function rub(kopecks) {
    var v = Math.round(Number(kopecks || 0));
    var sign = v < 0 ? '-' : '';
    var abs = Math.abs(v);
    var whole = Math.floor(abs / 100);
    var frac = abs % 100;
    var text = whole.toLocaleString('ru-RU');
    return sign + (frac ? text + ',' + String(frac).padStart(2, '0') : text) + ' ₽';
  }
  function parseSignedRubKopecks(raw) {
    var clean = String(raw || '').trim().replace(/\s+/g, '').replace(',', '.');
    if (!/^-?\d+(?:\.\d{1,2})?$/.test(clean)) return null;
    var neg = clean.startsWith('-');
    var unsigned = neg ? clean.slice(1) : clean;
    var parts = unsigned.split('.');
    var kop = Number(parts[0]) * 100 + Number((parts[1] || '').padEnd(2, '0'));
    return neg ? -kop : kop;
  }
  function fmtDate(iso) {
    return iso ? new Date(iso).toLocaleString('ru-RU', { timeZone: 'Europe/Moscow', day: '2-digit', month: '2-digit', year: '2-digit', hour: '2-digit', minute: '2-digit' }) : '—';
  }
  function fmtShortDate(iso) {
    return iso ? new Date(iso).toLocaleDateString('ru-RU', { timeZone: 'Europe/Moscow', day: '2-digit', month: '2-digit', year: '2-digit' }) : '—';
  }
  function showFeedback(text, isError) {
    var box = el('sc-feedback');
    box.textContent = text;
    box.classList.toggle('error', Boolean(isError));
    box.hidden = false;
  }
  async function postJson(url, body) {
    return adminFetchJson(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
  }
  async function load(force) {
    var id = ++reqId;
    el('sc-state').textContent = loaded ? 'Обновление…' : 'Загрузка…';
    try {
      await AdminData.load('/api/admin/schools', {
        view: 'schools-view',
        force: force === true,
        onData: function (data, meta) {
          if (id !== reqId) return;
          dataState = data;
          loaded = true;
          render();
          el('sc-state').textContent = meta && meta.refreshing ? 'Обновление…' : 'Обновлено ' + new Date().toLocaleTimeString('ru-RU', { hour: '2-digit', minute: '2-digit' });
        },
      });
    } catch (e) {
      if (id === reqId) {
        el('sc-state').textContent = '';
        if (!loaded) {
          el('sc-payouts-body').innerHTML = '<tr><td colspan="6" class="sc-empty">Не удалось загрузить данные. Нажмите «Обновить».</td></tr>';
        }
      }
    }
  }
  function render() {
    if (!dataState) return;
    var t = dataState.totals || {};
    el('sc-kpi-available').textContent = rub(t.available_kopecks);
    el('sc-kpi-reserved').textContent = rub(t.reserved_kopecks);
    el('sc-kpi-pending').textContent = (t.pending_purchases_count || 0) + ' / ' + (t.open_payouts_count || 0);
    el('sc-kpi-paid').textContent = rub(t.paid_kopecks);

    var payouts = dataState.payouts || [];
    el('sc-payouts-count').textContent = payouts.length ? payouts.length + ' шт.' : '';
    el('sc-payouts-body').innerHTML = payouts.length ? payouts.map(function (p) {
      var btns = '<button type="button" class="btn-action" data-sc-payout-account="' + p.id + '">Реквизиты</button>';
      if (p.status === 'new') {
        btns += '<button type="button" class="btn-action" data-sc-payout="take" data-id="' + p.id + '">В работу</button>';
      }
      if (p.status === 'new' || p.status === 'in_progress') {
        btns += '<button type="button" class="btn-action" data-sc-payout="check" data-id="' + p.id + '">На проверку</button>';
      }
      if (p.status === 'on_check') {
        btns += '<button type="button" class="btn-action" data-sc-payout="reopen" data-id="' + p.id + '">В работу</button>';
      }
      if (p.status === 'new' || p.status === 'in_progress' || p.status === 'on_check') {
        btns += '<button type="button" class="btn-action btn-primary" data-sc-payout-pay="' + p.id + '">Выплатить</button>';
        btns += '<button type="button" class="btn-action" data-sc-payout-reject="' + p.id + '">Отклонить</button>';
      }
      return '<tr>' +
        '<td><code>' + esc(p.public_code) + '</code><div class="sc-muted">' + fmtDate(p.created_at) + '</div></td>' +
        '<td><strong>' + esc(p.school_name) + '</strong><div class="sc-muted">' + esc(p.account && p.account.masked_summary || '') + '</div></td>' +
        '<td class="sc-num"><strong>' + rub(p.amount_kopecks) + '</strong></td>' +
        '<td><span class="sc-badge ' + esc(p.status) + '">' + esc(payoutStatusLabels[p.status] || p.status) + '</span>' + (p.operator_note ? '<div class="sc-muted">' + esc(p.operator_note) + '</div>' : '') + '</td>' +
        '<td>до ' + fmtShortDate(p.due_at) + (p.bank_reference ? '<div class="sc-muted">ПП: ' + esc(p.bank_reference) + '</div>' : '') + '</td>' +
        '<td><div class="sc-row-actions">' + btns + '</div></td></tr>';
    }).join('') : '<tr><td colspan="6" class="sc-empty">Заявок на выплату пока нет</td></tr>';

    var pending = dataState.pending_purchases || [];
    el('sc-pending-count').textContent = pending.length ? pending.length + ' шт.' : '';
    el('sc-pending-body').innerHTML = pending.length ? pending.map(function (o) {
      var orig = o.original_micros != null ? (Number(o.net_original_micros != null ? o.net_original_micros : o.original_micros) / 1000000).toFixed(2) + ' ' + esc(o.original_currency)
        : (o.net_kopecks || o.gross_kopecks ? rub(o.net_kopecks || o.gross_kopecks) : 'Неизвестно');
      var btns = '';
      if (o.original_currency && o.original_currency !== 'RUB') {
        btns += '<button type="button" class="btn-action" data-sc-purchase-fx="' + o.id + '">Курс ЦБ</button>';
      }
      if (o.channel === 'web' || o.channel === 'googleplay') {
        btns += '<button type="button" class="btn-action" data-sc-purchase-recheck="' + o.id + '">Сверить</button>';
      }
      btns += '<button type="button" class="btn-action btn-primary" data-sc-purchase-approve="' + o.id + '">Утвердить ₽</button>';
      btns += '<button type="button" class="btn-action" data-sc-purchase-reject="' + o.id + '">Отклонить</button>';
      return '<tr>' +
        '<td><code>' + esc(o.public_code) + '</code><div class="sc-muted">' + esc(o.external_id) + '</div></td>' +
        '<td><strong>' + esc(o.channel) + '</strong> · ' + esc(o.product_label) + '<div class="sc-muted">' + fmtDate(o.charged_at) + '</div></td>' +
        '<td>' + esc(o.school_name || 'Без автошколы') + '</td>' +
        '<td class="sc-num">' + orig + '</td>' +
        '<td><span class="sc-badge pending">' + esc(reasonLabels[o.review_reason] || o.review_reason || 'Проверка') + '</span></td>' +
        '<td><div class="sc-row-actions">' + btns + '</div></td></tr>';
    }).join('') : '<tr><td colspan="6" class="sc-empty">Операций на ручной проверке нет</td></tr>';

    var schools = dataState.schools || [];
    el('sc-schools-count').textContent = schools.length ? schools.length + ' шт.' : '';
    el('sc-schools-body').innerHTML = schools.length ? schools.map(function (s) {
      var availCls = s.available_kopecks < 0 ? 'sc-neg' : '';
      return '<tr>' +
        '<td><strong>' + esc(s.name) + '</strong><div class="sc-muted">Учеников с атрибуцией: ' + (s.learners_count || 0) + (s.reconciliation_ok ? ' · сверка OK' : ' · ⚠ расхождение') + '</div></td>' +
        '<td data-label="Статус"><span class="sc-badge ' + (s.active ? 'ok' : 'rejected') + '">' + (s.active ? 'Активна' : 'Отключена') + '</span></td>' +
        '<td data-label="Начислено нетто" class="sc-num">' + rub(s.confirmed_net_kopecks) + '</td>' +
        '<td data-label="Доступно" class="sc-num ' + availCls + '">' + rub(s.available_kopecks) + '</td>' +
        '<td data-label="В заявках" class="sc-num">' + rub(s.reserved_kopecks) + '</td>' +
        '<td data-label="Выплачено" class="sc-num">' + rub(s.paid_kopecks) + '</td>' +
        '<td><div class="sc-row-actions">' +
          '<button type="button" class="btn-action" data-sc-adjust-school="' + s.id + '">Корректировка</button>' +
          '<button type="button" class="btn-action" data-sc-toggle-school="' + s.id + '" data-next="' + (!s.active) + '">' + (s.active ? 'Приостановить' : 'Включить') + '</button>' +
        '</div></td></tr>';
    }).join('') : '<tr><td colspan="7" class="sc-empty">Автошколы ещё не зарегистрированы</td></tr>';

    var sel = el('sc-adjust-school');
    if (sel) {
      sel.innerHTML = schools.map(function (s) { return '<option value="' + s.id + '">' + esc(s.name) + '</option>'; }).join('');
    }
  }
  function openAccountDialog(payoutId) {
    var p = (dataState?.payouts || []).find(function (x) { return x.id === Number(payoutId); });
    if (!p || !p.account) return;
    var a = p.account;
    var rows = [
      ['Заявка', p.public_code],
      ['Форма', a.entity_label],
      ['Получатель', a.legal_name],
      ['ИНН', a.inn],
      ['КПП', a.kpp || '—'],
      ['Банк', a.bank_name],
      ['БИК', a.bik],
      ['Корр. счёт', a.corr_account || '—'],
      ['Расчётный счёт', a.settlement_account],
      ['Версия реквизитов', 'v' + a.version],
    ];
    el('sc-account-details').innerHTML = rows.map(function (r) {
      return '<div class="sc-kv-row"><span>' + esc(r[0]) + '</span><strong>' + esc(r[1]) + '</strong></div>';
    }).join('');
    el('sc-account-dialog').showModal();
  }
  function openAdjustDialog(schoolId) {
    var form = el('sc-adjust-form');
    form.reset();
    if (schoolId) el('sc-adjust-school').value = String(schoolId);
    el('sc-adjust-error').hidden = true;
    el('sc-adjust-dialog').showModal();
  }
  document.getElementById('schools-view').addEventListener('click', async function (e) {
    if (e.target.closest('[data-sc-close]')) {
      e.target.closest('dialog').close();
      return;
    }
    var btn = e.target.closest('button');
    if (!btn) return;
    if (btn.dataset.scPayoutAccount) return openAccountDialog(btn.dataset.scPayoutAccount);
    if (btn.dataset.scPayout) {
      btn.disabled = true;
      try {
        await postJson('/api/admin/schools/payout/action', { payoutId: Number(btn.dataset.id), action: btn.dataset.scPayout });
        showFeedback('Статус заявки обновлён');
        await load(true);
      } catch (err) {
        showFeedback(err.message, true);
      } finally { btn.disabled = false; }
      return;
    }
    if (btn.dataset.scPayoutPay) {
      activePayout = (dataState?.payouts || []).find(function (x) { return x.id === Number(btn.dataset.scPayoutPay); });
      if (!activePayout) return;
      el('sc-pay-form').reset();
      el('sc-pay-error').hidden = true;
      el('sc-pay-summary').textContent = activePayout.public_code + ' · ' + activePayout.school_name + ' · ' + rub(activePayout.amount_kopecks);
      el('sc-pay-dialog').showModal();
      return;
    }
    if (btn.dataset.scPayoutReject) {
      activePayout = (dataState?.payouts || []).find(function (x) { return x.id === Number(btn.dataset.scPayoutReject); });
      if (!activePayout) return;
      el('sc-reject-form').reset();
      el('sc-reject-error').hidden = true;
      el('sc-reject-summary').textContent = activePayout.public_code + ' · ' + activePayout.school_name + ' · ' + rub(activePayout.amount_kopecks);
      el('sc-reject-dialog').showModal();
      return;
    }
    if (btn.dataset.scPurchaseFx) {
      btn.disabled = true;
      try {
        await postJson('/api/admin/schools/purchase/recalculate-fx', { purchaseId: Number(btn.dataset.scPurchaseFx) });
        showFeedback('Курс ЦБ применён');
        await load(true);
      } catch (err) {
        showFeedback(err.message, true);
      } finally { btn.disabled = false; }
      return;
    }
    if (btn.dataset.scPurchaseRecheck) {
      btn.disabled = true;
      try {
        await postJson('/api/admin/schools/purchase/recheck', { purchaseId: Number(btn.dataset.scPurchaseRecheck) });
        showFeedback('Сверка с провайдером выполнена');
        await load(true);
      } catch (err) {
        showFeedback(err.message, true);
      } finally { btn.disabled = false; }
      return;
    }
    if (btn.dataset.scPurchaseApprove) {
      activePurchase = (dataState?.pending_purchases || []).find(function (x) { return x.id === Number(btn.dataset.scPurchaseApprove); });
      if (!activePurchase) return;
      el('sc-resolve-form').reset();
      el('sc-resolve-error').hidden = true;
      el('sc-resolve-summary').textContent = activePurchase.public_code + ' · ' + activePurchase.channel + ' · ' + activePurchase.external_id;
      if (activePurchase.net_kopecks || activePurchase.gross_kopecks) {
        el('sc-resolve-form').elements.amountRub.value = ((activePurchase.net_kopecks || activePurchase.gross_kopecks) / 100).toFixed(2);
      }
      el('sc-resolve-dialog').showModal();
      return;
    }
    if (btn.dataset.scPurchaseReject) {
      btn.disabled = true;
      try {
        await postJson('/api/admin/schools/purchase/resolve', {
          purchaseId: Number(btn.dataset.scPurchaseReject), decision: 'reject', note: 'Отклонено оператором'
        });
        showFeedback('Покупка отклонена');
        await load(true);
      } catch (err) {
        showFeedback(err.message, true);
      } finally { btn.disabled = false; }
      return;
    }
    if (btn.dataset.scAdjustSchool) return openAdjustDialog(btn.dataset.scAdjustSchool);
    if (btn.dataset.scToggleSchool) {
      btn.disabled = true;
      try {
        await postJson('/api/admin/schools/toggle-active', {
          schoolId: Number(btn.dataset.scToggleSchool), active: btn.dataset.next === 'true'
        });
        showFeedback('Статус школы обновлён');
        await load(true);
      } catch (err) {
        showFeedback(err.message, true);
      } finally { btn.disabled = false; }
    }
  });
  el('sc-refresh').onclick = function () { load(true); };
  el('sc-open-adjust').onclick = function () { openAdjustDialog(); };
  el('sc-account-close').onclick = function () { el('sc-account-dialog').close(); };
  el('sc-pay-form').onsubmit = async function (e) {
    e.preventDefault();
    if (!activePayout) return;
    var fd = new FormData(e.target);
    el('sc-pay-error').hidden = true;
    try {
      await postJson('/api/admin/schools/payout/action', {
        payoutId: activePayout.id, action: 'pay',
        bankReference: String(fd.get('bankReference') || '').trim(),
        note: String(fd.get('note') || '').trim()
      });
      el('sc-pay-dialog').close();
      showFeedback('Выплата отмечена как проведённая');
      await load(true);
    } catch (err) {
      el('sc-pay-error').textContent = err.message;
      el('sc-pay-error').hidden = false;
    }
  };
  el('sc-reject-form').onsubmit = async function (e) {
    e.preventDefault();
    if (!activePayout) return;
    var fd = new FormData(e.target);
    el('sc-reject-error').hidden = true;
    try {
      await postJson('/api/admin/schools/payout/action', {
        payoutId: activePayout.id, action: 'reject',
        note: String(fd.get('note') || '').trim()
      });
      el('sc-reject-dialog').close();
      showFeedback('Заявка отклонена, резерв освобождён');
      await load(true);
    } catch (err) {
      el('sc-reject-error').textContent = err.message;
      el('sc-reject-error').hidden = false;
    }
  };
  el('sc-resolve-form').onsubmit = async function (e) {
    e.preventDefault();
    if (!activePurchase) return;
    var fd = new FormData(e.target);
    var kop = parseSignedRubKopecks(fd.get('amountRub'));
    if (!kop || kop <= 0) {
      el('sc-resolve-error').textContent = 'Укажите положительную сумму в рублях (например 370.00).';
      el('sc-resolve-error').hidden = false;
      return;
    }
    el('sc-resolve-error').hidden = true;
    try {
      await postJson('/api/admin/schools/purchase/resolve', {
        purchaseId: activePurchase.id, decision: 'approve',
        netKopecks: kop, note: String(fd.get('note') || '').trim()
      });
      el('sc-resolve-dialog').close();
      showFeedback('Покупка подтверждена');
      await load(true);
    } catch (err) {
      el('sc-resolve-error').textContent = err.message;
      el('sc-resolve-error').hidden = false;
    }
  };
  el('sc-adjust-form').onsubmit = async function (e) {
    e.preventDefault();
    var fd = new FormData(e.target);
    var kop = parseSignedRubKopecks(fd.get('amountRub'));
    if (!kop) {
      el('sc-adjust-error').textContent = 'Укажите ненулевую сумму в рублях.';
      el('sc-adjust-error').hidden = false;
      return;
    }
    el('sc-adjust-error').hidden = true;
    try {
      await postJson('/api/admin/schools/adjust', {
        schoolId: Number(fd.get('schoolId')),
        amountKopecks: kop,
        reason: String(fd.get('reason') || '').trim(),
        idempotencyKey: 'admin-adj-' + crypto.randomUUID(),
      });
      el('sc-adjust-dialog').close();
      showFeedback('Корректировка проведена');
      await load(true);
    } catch (err) {
      el('sc-adjust-error').textContent = err.message;
      el('sc-adjust-error').hidden = false;
    }
  };
  window.loadSchools = load;
})();`;
