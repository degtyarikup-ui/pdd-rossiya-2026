import { AI_MODELS, AI_DEFAULT_MODEL } from './ai_models.js';

// Раздел «ИИ»: разметка и клиент поверх исторической оболочки админки.
export const AI_VIEW_HTML = String.raw`
<div id="ai-view" style="display:none;">
<style>
.ai-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:16px;margin-bottom:18px}
.ai-kpi,.ai-card{min-width:0;background:#fff;border:0;border-radius:20px;padding:24px;box-shadow:none}
.ai-kpi{display:flex;flex-direction:column;gap:16px;min-height:166px}
.ai-kpi-label{font-size:12px;font-weight:500;color:var(--text-muted,#747B88);line-height:1.4}
.ai-kpi-value{font-size:36px;line-height:1.1;letter-spacing:-1.4px;font-weight:550;color:var(--text,#17191E);font-variant-numeric:tabular-nums;overflow-wrap:anywhere}
.ai-kpi-model{font-size:23px;line-height:1.25;letter-spacing:-.6px}
.ai-kpi-footer{font-size:11px;line-height:1.7;color:var(--text-muted,#747B88);margin-top:auto;display:flex;flex-wrap:wrap;gap:4px 10px}
.ai-kpi-footer b{font-weight:550;color:var(--text,#17191E);font-variant-numeric:tabular-nums}
.ai-kpi-highlight{background:#0574F8}.ai-kpi-highlight .ai-kpi-value,.ai-kpi-highlight .ai-kpi-footer b{color:white}.ai-kpi-highlight .ai-kpi-label,.ai-kpi-highlight .ai-kpi-footer{color:#d4e8ff}
.ai-workspace{display:grid;grid-template-columns:minmax(280px,.7fr) minmax(0,1.3fr);gap:18px;align-items:start}
.ai-card-head{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:24px}
.ai-card-title{font-size:16px;font-weight:650;letter-spacing:-.35px;color:var(--text,#17191E);margin:0}
.ai-field{display:flex;flex-direction:column;gap:10px;min-width:0}
.ai-field-label{font-size:12px;font-weight:500;color:var(--text-muted,#747B88)}
.ai-input{width:100%;min-width:0;border:0;border-radius:12px;background:#F4F5F7;padding:13px 14px;font-size:13px;line-height:1.5;color:var(--text,#17191E);outline-color:#0574F8;box-sizing:border-box}
.ai-model-actions{display:flex;justify-content:flex-end;margin-top:18px}
.ai-test-inputs{display:flex;gap:10px;align-items:end;margin-bottom:20px}.ai-test-inputs .ai-field{flex:1}.ai-test-inputs button{flex-shrink:0;min-height:45px}
.ai-response{background:#F4F5F7;border:0;border-radius:14px;padding:18px;font-size:13px;line-height:1.7;color:var(--text,#17191E);min-height:128px;max-height:560px;overflow:auto;white-space:pre-wrap;overflow-wrap:anywhere}
.ai-scope{font-size:11px;color:var(--text-muted,#747B88);margin-top:18px;line-height:1.6}.ai-scope summary{cursor:pointer;width:fit-content;list-style:none;display:flex;gap:8px;align-items:center}.ai-scope summary::-webkit-details-marker{display:none}.ai-scope summary:after{content:'+';font-size:16px;line-height:1}.ai-scope[open] summary:after{content:'−'}.ai-scope p{margin:10px 0 0;max-width:320px}
.ai-input:focus-visible,.ai-scope summary:focus-visible{outline:2px solid #0574F8;outline-offset:3px}
.ai-logs-card{margin-top:18px}
.ai-logs-head{display:flex;align-items:flex-start;justify-content:space-between;gap:16px;flex-wrap:wrap;margin-bottom:18px}
.ai-logs-sub{font-size:12px;color:var(--text-muted,#747B88);margin-top:4px;line-height:1.45}
.ai-logs-controls{display:flex;align-items:center;gap:10px;flex-wrap:wrap;flex:1;justify-content:flex-end;min-width:260px}
.ai-logs-search{width:min(260px,100%);min-height:36px;padding:8px 12px}
.ai-logs-select{width:auto;min-width:170px;max-width:240px;min-height:36px;padding:8px 12px}
.ai-logs-table-wrap{overflow-x:auto}
.ai-logs-table{width:100%;border-collapse:collapse;text-align:left;font-size:13px}
.ai-logs-table th{font-size:11px;font-weight:550;text-transform:uppercase;letter-spacing:.4px;color:var(--text-muted,#747B88);padding:0 12px 12px;white-space:nowrap}
.ai-logs-table td{padding:14px 12px;border-top:1px solid #EDF0F3;vertical-align:middle}
.ai-logs-table th:first-child,.ai-logs-table td:first-child{padding-left:0}
.ai-logs-table th:last-child,.ai-logs-table td:last-child{padding-right:0}
.ai-logs-table th.num,.ai-logs-table td.num{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}
.ai-log-time{white-space:nowrap;color:var(--text-muted,#747B88);font-size:12.5px;font-variant-numeric:tabular-nums}
.ai-log-user{color:inherit;text-decoration:none;display:inline-flex;flex-direction:column;gap:2px;min-width:0}
.ai-log-user:hover .ai-log-user-name{color:#0574F8}
.ai-log-user-name{font-weight:600;color:var(--text,#17191E);overflow-wrap:anywhere;display:inline-flex;align-items:center;gap:6px;flex-wrap:wrap}
.ai-log-user-sub{font-size:11.5px;color:var(--text-muted,#747B88);overflow-wrap:anywhere}
.ai-log-badge{display:inline-flex;align-items:center;padding:2px 6px;border-radius:6px;font-size:10px;font-weight:600;background:#F0F2F5;color:#5D6675;vertical-align:middle}
.ai-log-badge.pro{background:#E8F8F0;color:#159461}
.ai-log-badge.kind{background:#E8F1FF;color:#0574F8}
.ai-log-model{display:inline-block;padding:4px 9px;border-radius:8px;background:#F4F5F7;color:var(--text,#17191E);font-size:12px;font-weight:550;white-space:nowrap}
.ai-log-tokens{font-weight:600;color:var(--text,#17191E)}
.ai-log-tokens-sub{font-size:11px;color:var(--text-muted,#747B88);margin-top:2px}
.ai-log-cost{font-weight:650;color:var(--text,#17191E)}
.ai-logs-empty{text-align:center;padding:34px 12px!important;color:var(--text-muted,#747B88);font-size:13px}
.ai-logs-foot{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-top:16px;flex-wrap:wrap}
.ai-logs-pager{display:flex;gap:8px;align-items:center}
@media(max-width:1120px){.ai-kpi{padding:20px}.ai-kpi-value{font-size:32px}.ai-kpi-model{font-size:21px}.ai-workspace{grid-template-columns:1fr}.ai-model-actions{justify-content:flex-start}}
@media(max-width:900px){.ai-kpis{grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}}
@media(max-width:760px){
 .ai-logs-controls{justify-content:stretch;min-width:0;width:100%}
 .ai-logs-search,.ai-logs-select{flex:1 1 180px;max-width:none;width:100%}
 .ai-logs-table thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
 .ai-logs-table,.ai-logs-table tbody{display:block}
 .ai-logs-table tr{display:grid;grid-template-columns:1fr 1fr;gap:10px 12px;padding:14px 0;border-top:1px solid #EDF0F3}
 .ai-logs-table td{padding:0;border:0;min-width:0}
 .ai-logs-table td.num{text-align:left}
 .ai-logs-table td:nth-child(2){grid-column:1/-1}
 .ai-logs-table td[data-label]:before{content:attr(data-label);display:block;font-size:10px;font-weight:550;text-transform:uppercase;letter-spacing:.35px;color:var(--text-muted,#747B88);margin-bottom:3px}
}
@media(max-width:640px){.ai-kpi,.ai-card{padding:20px;border-radius:18px}.ai-test-inputs{flex-direction:column;align-items:stretch}.ai-test-inputs button{align-self:flex-start}.ai-test-inputs .ai-field{width:100%}.ai-kpi-value{font-size:30px}.ai-kpi-model{font-size:21px}.ai-card-head{margin-bottom:20px}}
@media(max-width:420px){.ai-kpis{grid-template-columns:1fr}.ai-kpi{min-height:145px}.ai-model-actions button,.ai-test-inputs button{width:100%;justify-content:center}.ai-model-actions{display:block}}
</style>
<div class="ai-kpis">
 <div class="ai-kpi ai-kpi-highlight">
  <span class="ai-kpi-label">Запросы к ИИ</span>
  <div class="ai-kpi-value" id="ai-m-total">0</div>
  <div class="ai-kpi-footer"><span>Сегодня <b id="ai-m-today">0</b></span></div>
 </div>
 <div class="ai-kpi">
  <span class="ai-kpi-label">Расходы</span>
  <div class="ai-kpi-value" id="ai-m-cost-usd">$0.00000</div>
  <div class="ai-kpi-footer"><span>USD · по токенам</span></div>
 </div>
 <div class="ai-kpi">
  <span class="ai-kpi-label">Токены</span>
  <div class="ai-kpi-value" id="ai-m-tokens-k">0k</div>
  <div class="ai-kpi-footer"><span>Всего <b id="ai-m-tokens-total">0</b></span><span>Вход <b id="ai-m-tokens-prompt">0</b></span><span>Выход <b id="ai-m-tokens-cand">0</b></span></div>
 </div>
 <div class="ai-kpi">
  <div style="display:flex;align-items:center;justify-content:space-between">
   <span class="ai-kpi-label">Текущая модель</span>
   <span style="display:inline-flex;align-items:center;opacity:0.9" title="Google Gemini">
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none"><path d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z" fill="#4285F4"/><path d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" fill="#34A853"/><path d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z" fill="#FBBC05"/><path d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z" fill="#EA4335"/></svg>
   </span>
  </div>
  <div class="ai-kpi-value ai-kpi-model" id="ai-m-model">—</div>
  <div class="ai-kpi-footer"><span>Провайдер: <b>Google AI Studio</b></span></div>
 </div>
</div>
<div class="ai-workspace">
 <section class="ai-card" aria-labelledby="ai-model-title">
  <div class="ai-card-head">
   <h2 class="ai-card-title" id="ai-model-title" style="display:flex;align-items:center;gap:8px">
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none"><path d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z" fill="#4285F4"/><path d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" fill="#34A853"/><path d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z" fill="#FBBC05"/><path d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z" fill="#EA4335"/></svg>
    Google Gemini
   </h2>
   <span style="font-size:11px;font-weight:600;color:var(--text-muted);background:#F4F5F7;padding:4px 9px;border-radius:8px">Google AI</span>
  </div>
  <div class="ai-field">
   <label class="ai-field-label" for="ai-model-select">Модель для разбора вопросов</label>
   <select id="ai-model-select" class="ai-input">
    ${Object.entries(AI_MODELS).map(([id, model]) => `<option value="${id}">${model.name}</option>`).join('\n    ')}
   </select>
   <div class="ai-scope" id="ai-model-description" aria-live="polite">${AI_MODELS[AI_DEFAULT_MODEL].description}</div>
  </div>
  <div class="ai-model-actions"><button type="button" class="btn-action btn-primary" id="save-ai-model-btn">Применить модель</button></div>
  <details class="ai-scope admin-disclosure"><summary>Область применения</summary><p>Выбранная модель применяется сразу для всех пользователей приложения.</p></details>
 </section>
 <section class="ai-card" aria-labelledby="ai-test-title">
  <div class="ai-card-head"><h2 class="ai-card-title" id="ai-test-title">Проверка ответа</h2></div>
  <div class="ai-test-inputs">
   <div class="ai-field"><label class="ai-field-label" for="ai-test-prompt">Вопрос</label><input type="text" id="ai-test-prompt" class="ai-input" placeholder="Вопрос по ПДД" value="Разрешен ли разворот на пешеходном переходе?"></div>
   <button type="button" class="btn-action btn-primary" id="ai-test-send-btn">Проверить модель</button>
  </div>
  <div id="ai-test-result-box" class="ai-response" role="status" aria-live="polite">Проверка использует выбранную модель. Для всех пользователей она изменится после нажатия «Применить модель».</div>
 </section>
</div>
<section class="ai-card ai-logs-card" aria-labelledby="ai-logs-title">
 <div class="ai-logs-head">
  <div>
   <h2 class="ai-card-title" id="ai-logs-title">Лог расходов</h2>
   <div class="ai-logs-sub" id="ai-logs-summary">Последние 300 запросов по пользователям и моделям</div>
  </div>
  <div class="ai-logs-controls">
   <input type="search" id="ai-logs-search" class="ai-input ai-logs-search" placeholder="Пользователь, email или модель" aria-label="Поиск в логе расходов">
   <select id="ai-logs-model" class="ai-input ai-logs-select" aria-label="Фильтр по модели">
    <option value="all">Все модели</option>
    ${Object.entries(AI_MODELS).map(([id, model]) => `<option value="${id}">${model.name}</option>`).join('\n    ')}
   </select>
   <button type="button" class="btn-action" id="ai-logs-refresh">Обновить</button>
  </div>
 </div>
 <div class="ai-logs-table-wrap">
  <table class="ai-logs-table">
   <thead>
    <tr>
     <th>Время · МСК</th>
     <th>Пользователь</th>
     <th>Модель</th>
     <th class="num">Токены</th>
     <th class="num">Расход</th>
    </tr>
   </thead>
   <tbody id="ai-logs-body">
    <tr><td colspan="5" class="ai-logs-empty">Загрузка журнала расходов…</td></tr>
   </tbody>
  </table>
 </div>
 <div class="ai-logs-foot">
  <span id="ai-logs-count" class="ai-logs-sub"></span>
  <div class="ai-logs-pager">
   <button type="button" class="btn-action" id="ai-logs-prev" aria-label="Предыдущая страница" disabled>←</button>
   <button type="button" class="btn-action" id="ai-logs-next" aria-label="Следующая страница" disabled>→</button>
  </div>
 </div>
</section>
</div>
`;

export const AI_CLIENT_JS = String.raw`
let aiAvailableModels = [];
let aiLogs = [];
let aiLogsLoaded = false;
let aiLogsPage = 0;
let aiLoadId = 0, aiLogsLoadId = 0, aiModelDirty = false;
function aiEsc(value) {
  return String(value == null ? '' : value).replace(/[&<>"']/g, function(ch) {
    return ch === '&' ? '&amp;' : ch === '<' ? '&lt;' : ch === '>' ? '&gt;' : ch === '"' ? '&quot;' : '&#39;';
  });
}
function formatAiCost(usd) {
  var n = Number(usd) || 0;
  if (n > 0 && n < 0.00001) return '$' + n.toFixed(6);
  return '$' + n.toFixed(5);
}
function formatAiLogDate(ts) {
  if (!ts) return '—';
  var d = new Date(ts);
  if (!Number.isFinite(d.getTime())) return '—';
  return d.toLocaleString('ru-RU', {
    timeZone: 'Europe/Moscow', day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit'
  });
}
function aiSyncModelFilterOptions() {
  var select = document.getElementById('ai-logs-model');
  if (!select) return;
  var current = select.value || 'all';
  var seen = Object.create(null);
  var options = [['all', 'Все модели']];
  aiAvailableModels.forEach(function(m) {
    if (m && m.id && !seen[m.id]) { seen[m.id] = true; options.push([m.id, m.name || m.id]); }
  });
  aiLogs.forEach(function(entry) {
    var id = entry && entry.model;
    if (id && !seen[id]) { seen[id] = true; options.push([id, entry.modelName || id]); }
  });
  select.innerHTML = options.map(function(pair) {
    return '<option value="' + aiEsc(pair[0]) + '">' + aiEsc(pair[1]) + '</option>';
  }).join('');
  select.value = seen[current] || current === 'all' ? current : 'all';
}
function aiRenderLogs() {
  var body = document.getElementById('ai-logs-body');
  var summary = document.getElementById('ai-logs-summary');
  var countEl = document.getElementById('ai-logs-count');
  var prevBtn = document.getElementById('ai-logs-prev');
  var nextBtn = document.getElementById('ai-logs-next');
  if (!body) return;
  var query = (document.getElementById('ai-logs-search')?.value || '').trim().toLowerCase();
  var modelFilter = document.getElementById('ai-logs-model')?.value || 'all';
  var filtered = aiLogs.filter(function(entry) {
    if (modelFilter !== 'all' && entry.model !== modelFilter) return false;
    if (!query) return true;
    var hay = [
      entry.userName, entry.userEmail, entry.userId, entry.installationId,
      entry.modelName, entry.model, entry.provider
    ].filter(Boolean).join(' ').toLowerCase();
    return hay.indexOf(query) !== -1;
  });
  var totalCost = filtered.reduce(function(sum, e) { return sum + (Number(e.costUsd) || 0); }, 0);
  var totalTokens = filtered.reduce(function(sum, e) { return sum + (Number(e.totalTokens) || 0); }, 0);
  if (summary) {
    summary.textContent = filtered.length
      ? 'Записей: ' + filtered.length.toLocaleString('ru-RU') + ' · ' + formatAiCost(totalCost) + ' · ' + totalTokens.toLocaleString('ru-RU') + ' токенов'
      : 'Последние 300 запросов по пользователям и моделям';
  }
  var pageSize = 20;
  var maxPage = Math.max(0, Math.ceil(filtered.length / pageSize) - 1);
  if (aiLogsPage > maxPage) aiLogsPage = maxPage;
  var slice = filtered.slice(aiLogsPage * pageSize, aiLogsPage * pageSize + pageSize);
  var kindLabels = { chat: 'Чат', explain: 'Разбор', admin_test: 'Тест' };
  body.innerHTML = slice.length ? slice.map(function(entry) {
    var kind = entry.requestKind && kindLabels[entry.requestKind]
      ? '<span class="ai-log-badge kind">' + aiEsc(kindLabels[entry.requestKind]) + '</span>' : '';
    var pro = entry.isPremium ? '<span class="ai-log-badge pro">PRO</span>' : '';
    var title = entry.userName || (entry.userType === 'guest' ? 'Гость' : entry.userType === 'admin' ? 'Администратор (тест)' : entry.userId || 'Неизвестный пользователь');
    var subParts = [];
    if (entry.userEmail) subParts.push(entry.userEmail);
    else if (entry.userId && entry.userId !== 'admin' && entry.userId !== title) subParts.push(entry.userId);
    else if (entry.installationId) subParts.push('установка ' + entry.installationId.slice(0, 8) + '…');
    else if (entry.userType === 'admin') subParts.push('Проверка ответа в админке');
    if (entry.provider) subParts.push(entry.provider);
    var subHtml = subParts.length ? '<span class="ai-log-user-sub">' + aiEsc(subParts.join(' · ')) + '</span>' : '';
    var canLink = entry.userType === 'account' && entry.userId;
    var userHtml = canLink
      ? '<a class="ai-log-user" href="#users/' + encodeURIComponent(entry.userId) + '" data-user="' + aiEsc(entry.userId) + '"><span class="ai-log-user-name">' + aiEsc(title) + pro + kind + '</span>' + subHtml + '</a>'
      : '<div class="ai-log-user"><span class="ai-log-user-name">' + aiEsc(title) + pro + kind + '</span>' + subHtml + '</div>';
    var promptT = Number(entry.promptTokens) || 0;
    var candT = Number(entry.candidateTokens) || 0;
    var totalT = Number(entry.totalTokens) || (promptT + candT);
    return '<tr>'
      + '<td class="ai-log-time" data-label="Время · МСК">' + aiEsc(formatAiLogDate(entry.ts)) + '</td>'
      + '<td data-label="Пользователь">' + userHtml + '</td>'
      + '<td data-label="Модель"><span class="ai-log-model">' + aiEsc(entry.modelName || entry.model || '—') + '</span></td>'
      + '<td class="num" data-label="Токены"><div class="ai-log-tokens">' + totalT.toLocaleString('ru-RU') + '</div><div class="ai-log-tokens-sub">' + promptT.toLocaleString('ru-RU') + ' вх · ' + candT.toLocaleString('ru-RU') + ' вых</div></td>'
      + '<td class="num" data-label="Расход"><span class="ai-log-cost">' + aiEsc(formatAiCost(entry.costUsd)) + '</span></td>'
      + '</tr>';
  }).join('') : '<tr><td colspan="5" class="ai-logs-empty">' + (aiLogsLoaded ? (query || modelFilter !== 'all' ? 'Ничего не найдено по фильтру' : 'Запросов в логе пока нет') : 'Загрузка журнала расходов…') + '</td></tr>';
  if (countEl) {
    countEl.textContent = filtered.length
      ? (aiLogsPage * pageSize + 1) + '–' + Math.min((aiLogsPage + 1) * pageSize, filtered.length) + ' из ' + filtered.length.toLocaleString('ru-RU')
      : '0 записей';
  }
  if (prevBtn) prevBtn.disabled = aiLogsPage === 0;
  if (nextBtn) nextBtn.disabled = (aiLogsPage + 1) * pageSize >= filtered.length;
}
async function loadAiLogs(force) {
  var id = ++aiLogsLoadId;
  var accept = function(data) {
    if (id !== aiLogsLoadId) return;
    if (!data || !data.ok) throw new Error('Не удалось загрузить лог расходов');
    aiLogs = Array.isArray(data.logs) ? data.logs : [];
    aiLogsLoaded = true;
    aiSyncModelFilterOptions();
    aiRenderLogs();
  };
  try {
    if (window.AdminData) await AdminData.load('/api/admin/ai/logs', { view: 'ai-view', force: force === true, onData: accept });
    else {
      var res = await fetch('/api/admin/ai/logs');
      if (res.status === 401) { checkAuthAndLoad(); return; }
      var data = await res.json();
      if (!res.ok) throw new Error('Не удалось загрузить лог расходов');
      accept(data);
    }
  } catch (err) {
    console.error('loadAiLogs error:', err);
    if (!aiLogsLoaded) {
      var body = document.getElementById('ai-logs-body');
      if (body) body.innerHTML = '<tr><td colspan="5" class="ai-logs-empty">Не удалось загрузить лог расходов</td></tr>';
    }
  }
}
function updateAiModelDescription() {
  const model = aiAvailableModels.find(m => m.id === document.getElementById('ai-model-select').value);
  document.getElementById('ai-model-description').textContent = model
    ? model.description + '. Вход: ' + model.inputPrice + ', выход (включая размышления): ' + model.outputPrice + ' токенов.' : '';
}
async function loadAiStats(force) {
  const id = ++aiLoadId;
  loadAiLogs(force);
  const accept = (data) => {
    if (id !== aiLoadId) return;
    if (!data.ok) throw new Error('Не удалось загрузить настройки ИИ');
    const s = data.stats;
    document.getElementById('ai-m-total').innerText = (s.totalRequests || 0).toLocaleString();
    document.getElementById('ai-m-today').innerText = (s.todayRequests || 0).toLocaleString();
    document.getElementById('ai-m-cost-usd').innerText = '$' + (s.costUsd || 0).toFixed(5);
    document.getElementById('ai-m-tokens-total').innerText = (s.totalTokens || 0).toLocaleString();
    document.getElementById('ai-m-tokens-k').innerText = Math.round((s.totalTokens || 0) / 1000) + 'k';
    document.getElementById('ai-m-tokens-prompt').innerText = (s.promptTokens || 0).toLocaleString();
    document.getElementById('ai-m-tokens-cand').innerText = (s.candidateTokens || 0).toLocaleString();
    document.getElementById('ai-m-model').innerText = s.activeModelName || s.activeModel;
    aiAvailableModels = s.availableModels || [];
    if (!aiModelDirty) document.getElementById('ai-model-select').value = s.activeModel;
    updateAiModelDescription();
    aiSyncModelFilterOptions();
  };
  try {
    if (window.AdminData) await AdminData.load('/api/admin/ai/stats', {view:'ai-view', force:force===true, onData:accept});
    else {
      const res=await fetch('/api/admin/ai/stats');
      if(res.status===401){checkAuthAndLoad();return;}
      const data=await res.json();if(!res.ok)throw new Error('Не удалось загрузить настройки ИИ');accept(data);
    }
  } catch (err) { console.error('loadAiStats error:', err); }
}
document.getElementById('ai-logs-search').addEventListener('input', function() { aiLogsPage = 0; aiRenderLogs(); });
document.getElementById('ai-logs-model').addEventListener('change', function() { aiLogsPage = 0; aiRenderLogs(); });
document.getElementById('ai-logs-prev').addEventListener('click', function() { if (aiLogsPage > 0) { aiLogsPage--; aiRenderLogs(); } });
document.getElementById('ai-logs-next').addEventListener('click', function() { aiLogsPage++; aiRenderLogs(); });
document.getElementById('ai-logs-refresh').addEventListener('click', async function() {
  this.disabled = true;
  this.innerText = 'Обновление...';
  try {
    await fetch('/api/admin/ai/logs/flush', { method: 'POST' }).catch(function() {});
    await loadAiStats(true);
  } finally {
    this.disabled = false;
    this.innerText = 'Обновить';
  }
});
document.getElementById('ai-logs-body').addEventListener('click', function(e) {
  var link = e.target.closest('a[data-user]');
  if (!link) return;
  e.preventDefault();
  var userId = link.getAttribute('data-user');
  var usersNav = document.querySelector('.sidebar-menu .nav-item[data-feature="users"]');
  if (usersNav) usersNav.click();
  if (typeof uvOpen === 'function' && userId) { uvOpen(userId); window.scrollTo(0, 0); }
  else location.hash = link.getAttribute('href');
});
document.getElementById('ai-model-select').addEventListener('change', function(){aiModelDirty=true;updateAiModelDescription();});
document.getElementById('save-ai-model-btn').addEventListener('click', async function() {
  this.disabled = true;
  this.innerText = 'Сохранение...';
  try {
    const res = await fetch('/api/admin/ai/config', {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ model: document.getElementById('ai-model-select').value })
    });
    const data = await res.json();
    if (!res.ok || !data.ok) throw new Error(data.error || 'Не удалось сохранить модель');
    aiModelDirty=false; await loadAiStats(true);
    this.innerText = 'Применено!';
  } catch (error) {
    alert('Ошибка сохранения: ' + error.message);
  } finally {
    this.disabled = false;
    setTimeout(() => { this.innerText = 'Применить модель'; }, 2000);
  }
});
document.getElementById('ai-test-send-btn').addEventListener('click', async function() {
  const prompt = document.getElementById('ai-test-prompt').value.trim();
  if (!prompt) return;
  const model = document.getElementById('ai-model-select').value;
  const name = aiAvailableModels.find(m => m.id === model)?.name || model;
  const box = document.getElementById('ai-test-result-box');
  this.disabled = true;
  this.innerText = 'Думает...';
  box.innerText = 'Проверяем ' + name + '…';
  try {
    const res = await fetch('/api/admin/ai/test', {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ prompt, model })
    });
    const data = await res.json();
    if (!res.ok || !data.ok) throw new Error(data.error === 'ai_unavailable'
      ? data.message || 'Модель сейчас недоступна или не успела ответить. Попробуйте ещё раз.'
      : data.error || 'Не удалось получить ответ');
    box.innerText = name + '\n\n' + data.reply;
    loadAiStats(true);
  } catch (error) { box.innerText = 'Ошибка: ' + error.message; }
  finally { this.disabled = false; this.innerText = 'Проверить модель'; }
});
`;

export function enhanceAiClientJs(source) {
  const start = source.indexOf('async function loadAiStats()');
  if (start === -1) throw new Error('Legacy AI client boundary missing');
  return source.slice(0, start) + AI_CLIENT_JS;
}
