// Раздел «Видео» (Instagram + YouTube) в админке: компактная полоса подключений
// и расписания, библиотека со списком и плиткой, массовые действия и редактор.
export const SOCIAL_NAV_HTML = `
      <button class="nav-item" data-feature="social">
        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="23 7 16 12 23 17 23 7"/><rect x="1" y="5" width="15" height="14" rx="2" ry="2"/></svg>
        <span>Автопостинг</span>
      </button>
`;

export const SOCIAL_VIEW_HTML = String.raw`
<div id="social-view" style="display:none;">
  <style>
    .sc-chip{display:inline-flex;align-items:center;gap:6px;padding:5px 10px;border-radius:8px;font-size:12px;font-weight:600;background:#eff1f5;color:#555e6e}
    .sc-chip.ok{background:#e8f7ef;color:#15966b}.sc-chip.bad{background:#fdece8;color:#dc3e26}
    .sc-input{background:#eff1f5;border:0;border-radius:10px;padding:8px 11px;font-size:13px;color:#17191e;font-family:inherit}
    .sc-input:focus{background:#e9eff8;outline:none}
    .sc-hint{font-size:12px;color:#828a99}
    .sc-ico{width:14px;height:14px;flex-shrink:0}
    .sc-pill{display:inline-flex;align-items:center;gap:4px;padding:3px 8px;border-radius:7px;font-size:11px;font-weight:600;background:#eff1f5;color:#555e6e;text-decoration:none}
    .sc-pill.ok{background:#e8f7ef;color:#15966b}.sc-pill.bad{background:#fdece8;color:#dc3e26}
    .sc-modal-bg{position:fixed;inset:0;background:rgba(23,25,30,.36);backdrop-filter:blur(2px);z-index:10040;display:flex;align-items:center;justify-content:center;padding:20px}
    .sc-modal{background:#fff;border:0;border-radius:22px;padding:24px;width:100%;max-width:470px;box-shadow:0 24px 64px rgba(23,25,30,.22);max-height:90vh;overflow:auto;color:#17191e}
    .sc-modal.wide{max-width:800px}
    .sc-modal textarea.sc-input,.sc-modal select.sc-input,.sc-modal input.sc-input{background:#eff1f5;border:0;border-radius:10px;padding:9px 12px;width:100%;box-sizing:border-box}
    .sc-modal .sc-dialog-title{margin:0 0 16px;font-size:17.5px;font-weight:660;letter-spacing:-.02em}
    .sc-modal .sc-targets{display:flex;gap:8px;flex-wrap:wrap}
    .sc-modal .sc-youtube-format{margin-top:12px}
    .sc-modal .sc-youtube-format[hidden]{display:none}
    .sc-modal .sc-dialog-error{color:#dc3e26;font-size:12px;margin-top:10px}
    .sc-modal .sc-dialog-error:empty{display:none}
    .sc-modal .sc-preview-content{display:grid;grid-template-columns:210px minmax(0,1fr);gap:22px}

    /* Compact single-surface control strip */
    #social-view{color:#17191e}
    #social-view .btn-action{display:inline-flex;align-items:center;gap:6px}
    #social-view .sc-strip{background:#fff;border-radius:16px;padding:12px 16px;margin-bottom:14px;display:flex;flex-direction:column;gap:10px}
    #social-view .sc-strip-row{display:flex;align-items:center;gap:10px;flex-wrap:wrap}
    #social-view .sc-div{width:1px;height:20px;background:#edf0f4;flex-shrink:0}
    #social-view .sc-connections-grid{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
    #social-view .sc-connection{display:inline-flex;align-items:center;gap:7px;background:#f4f5f7;border-radius:9px;padding:5px 10px;min-width:0}
    #social-view .sc-connection-logo{width:18px;height:18px;display:grid;place-items:center;flex-shrink:0}
    #social-view .sc-connection-logo svg{width:15px;height:15px;display:block}
    #social-view .sc-connection strong{font-size:12px;font-weight:590;color:#17191e}
    #social-view .sc-connection small{display:inline-flex;align-items:center;gap:4px;font-size:11px;color:#828a99}
    #social-view .sc-connection small::before{content:'';width:6px;height:6px;border-radius:50%;background:currentColor}
    #social-view .sc-connection small.ok{color:#15966b}
    #social-view .sc-connection small.bad{color:#dc3e26}
    #social-view .sc-strip-actions{margin-left:auto;display:flex;align-items:center;gap:7px;flex-wrap:wrap}
    #sc-check-result:empty{display:none}
    #sc-check-result:not(:empty){padding-top:8px;border-top:1px solid #edf0f4}
    #sc-conn{padding-top:12px;border-top:1px solid #edf0f4}

    /* Inline schedule controls inside strip */
    #social-view .sc-targets{display:inline-flex;gap:6px;flex-wrap:wrap}
    .sc-target{display:inline-flex;align-items:center;gap:6px;border:0;border-radius:9px;padding:6px 10px;background:#eff1f5;color:#555e6e;font-size:12px;font-weight:580;cursor:pointer;min-height:32px}
    .sc-target svg{width:15px;height:15px;display:block;flex-shrink:0}
    .sc-target-check{width:14px;height:14px;border-radius:50%;background:#fff;color:transparent;font-size:9px;display:grid;place-items:center}
    .sc-target[aria-pressed="true"]{background:#ebf3ff;color:#0574f8;font-weight:620}
    .sc-target[aria-pressed="true"] .sc-target-check{background:#0574f8;color:#fff}
    #social-view #sc-time{width:96px;min-height:32px;height:32px;padding:0 9px;font-size:12px;font-weight:600}
    #social-view .sc-save-group{display:inline-flex;align-items:center;gap:8px}
    .sc-switch{display:inline-flex;align-items:center;gap:7px;cursor:pointer}
    .sc-switch input{position:absolute;opacity:0;width:1px;height:1px}
    .sc-switch>span{width:30px;height:18px;background:#d2d8e2;border-radius:99px;padding:2.5px;box-sizing:border-box;display:inline-flex;align-items:center}
    .sc-switch>span::before{content:'';width:13px;height:13px;background:#fff;border-radius:50%;transition:transform .15s}
    .sc-switch input:checked+span{background:#0574f8}
    .sc-switch input:checked+span::before{transform:translateX(12px)}
    .sc-switch b{font-size:12px;font-weight:580;color:#17191e}

    /* Clean Library Panel */
    #social-view .sc-library{background:#fff;border-radius:20px;overflow:hidden;padding:0!important}
    #social-view .sc-lib-bar{padding:13px 18px;border-bottom:1px solid #edf0f4;display:flex;align-items:center;gap:10px;flex-wrap:wrap}
    #social-view .sc-tabs{display:inline-flex;gap:2px;background:#eff1f5;padding:3px;border-radius:10px;flex-wrap:wrap}
    #social-view .sc-tab{border:0;border-radius:8px;padding:5.5px 12px;background:none;color:#555e6e;font-size:12px;font-weight:590;cursor:pointer;white-space:nowrap}
    #social-view .sc-tab.active{background:#fff;color:#17191e;font-weight:640}
    #social-view .sc-tabs span{opacity:.6;margin-left:4px;font-size:11px;font-variant-numeric:tabular-nums}
    #social-view .sc-lib-right{margin-left:auto;display:flex;align-items:center;gap:8px;flex-wrap:wrap}
    #social-view #sc-search{width:190px;max-width:100%;height:34px;min-height:34px;padding:0 12px;font-size:12.5px}
    #social-view #sc-folder-filter{width:205px;max-width:100%;height:34px;min-height:34px;padding:0 10px;font-size:12.5px}
    #social-view .sc-view-seg{display:inline-flex;gap:2px;background:#eff1f5;padding:3px;border-radius:9px}
    #social-view .sc-view-seg button{border:0;border-radius:7px;padding:4px 9px;background:none;color:#555e6e;font-size:12px;font-weight:600;cursor:pointer}
    #social-view .sc-view-seg button.active{background:#fff;color:#17191e}
    #social-view .sc-bulk-wrap{padding:8px 18px;border-bottom:1px solid #edf0f4;background:#fafbfd}
    #social-view .sc-bulk{display:flex;gap:7px;align-items:center;flex-wrap:wrap;padding:0;margin:0;background:transparent;border-radius:0}
    #social-view .sc-bulk.has-sel{background:#ebf3ff;padding:8px 10px;border-radius:11px}
    #social-view .sc-bulk .btn-action{min-height:30px;padding:5px 10px;font-size:12px;white-space:nowrap}
    #social-view .sc-count{font-size:12.5px;font-weight:650;color:#0574f8;padding:0 4px;white-space:nowrap}
    #social-view .sc-bulk [data-extra]{position:relative;margin-left:auto}
    .sc-menu{position:absolute;right:0;top:36px;z-index:20;min-width:186px;padding:6px;border-radius:13px;background:#fff;box-shadow:0 12px 36px rgba(23,25,30,.16);display:grid;gap:3px}
    .sc-menu .btn-action{justify-content:flex-start}
    .sc-bulk .sc-danger{color:#dc3e26}
    .sc-bulk .sc-danger:hover{background:#fdece8;color:#dc3e26}
    #sc-folder-note{padding:8px 18px 0}
    #sc-found{font-size:11.5px;color:#828a99}

    /* Video rows (list mode) */
    #social-view .sc-video-list{display:block}
    #social-view .sc-card{display:grid;grid-template-columns:20px 128px minmax(140px,1fr) minmax(176px,.58fr) 136px 34px;align-items:center;gap:16px;padding:11px 18px;border-radius:0!important;background:transparent;transition:background .1s}
    #social-view .sc-card+.sc-card{border-top:1px solid #edf0f4!important}
    #social-view .sc-card:hover{background:#f8fafd}
    #social-view .sc-card.sel{background:#ebf3ff}
    #social-view .sc-pick{position:static;width:16px;height:16px;margin:0;accent-color:#0574f8;cursor:pointer}
    #social-view .sc-poster-slot{width:128px;display:flex;align-items:center;justify-content:center;flex-shrink:0}
    #social-view .sc-poster{position:relative;border:0;padding:0;width:42px;aspect-ratio:9/16;border-radius:8px;background:#14171f;cursor:pointer;display:flex;align-items:center;justify-content:center;overflow:hidden;flex-shrink:0}
    #social-view .sc-card.sc-landscape .sc-poster{width:128px;aspect-ratio:16/9}
    #social-view .sc-poster img{width:100%;height:100%;object-fit:cover;display:block}
    #social-view .sc-landscape .sc-poster img{object-fit:contain}
    #social-view .sc-play{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;background:rgba(10,12,18,.15)}
    #social-view .sc-play span{width:22px;height:22px;border-radius:50%;background:rgba(255,255,255,.92);display:flex;align-items:center;justify-content:center;color:#17191e}
    #social-view .sc-body{padding:0;min-width:0}
    #social-view .sc-title{display:block;border:0;padding:0;background:transparent;color:#17191e;text-align:left;font-size:13.5px;font-weight:600;line-height:1.35;cursor:pointer;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;max-width:100%}
    #social-view .sc-title:hover{color:#0574f8}
    #social-view .sc-file{margin-top:3px;font-size:11.5px;color:#828a99;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
    #social-view .sc-platforms{display:grid;gap:5px;justify-content:start}
    #social-view .sc-platform{display:flex;align-items:center;gap:6px;font-size:11.5px;color:#828a99}
    #social-view .sc-platform svg{width:14px;height:14px;flex-shrink:0}
    #social-view .sc-platform span{min-width:62px;color:#17191e;font-weight:540}
    #social-view .sc-platform small{font-size:11px}
    #social-view .sc-platform.off{opacity:.42}
    #social-view .sc-platform.ok small{color:#15966b}
    #social-view .sc-platform.bad small{color:#dc3e26}
    #social-view .sc-date strong{display:block;font-size:12px;font-weight:600;color:#17191e;font-variant-numeric:tabular-nums}
    #social-view .sc-date small{display:block;color:#828a99;font-size:11px;margin-top:2px}
    #social-view .sc-edit{width:32px;height:32px;padding:0;justify-content:center;border-radius:8px}
    #social-view .sc-err{margin-top:5px;font-size:11px;line-height:1.35;color:#dc3e26;background:#fdece8;border-radius:7px;padding:5px 8px;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}
    #social-view .sc-retries{display:flex;gap:6px;margin-top:6px;flex-wrap:wrap}
    #social-view .sc-retries .btn-action{min-height:26px;padding:3px 9px;font-size:11px}
    #social-view .sc-empty{color:#828a99;text-align:center;padding:48px 20px;font-size:13px}
    #social-view .sc-more{display:block;margin:14px auto 18px}
    #social-view .sc-more[hidden]{display:none}

    /* Optional Grid View mode */
    #social-view .sc-video-list.is-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(200px,1fr));gap:14px;padding:16px 18px}
    #social-view .sc-video-list.is-grid .sc-card{display:flex;flex-direction:column;align-items:stretch;gap:9px;padding:10px;border-radius:14px!important;background:#f7f8fa;border-top:0!important;position:relative}
    #social-view .sc-video-list.is-grid .sc-card:hover{background:#eff1f5}
    #social-view .sc-video-list.is-grid .sc-card.sel{background:#ebf3ff;box-shadow:0 0 0 2px #0574f8!important}
    #social-view .sc-video-list.is-grid .sc-pick{position:absolute;top:16px;left:16px;z-index:3}
    #social-view .sc-video-list.is-grid .sc-poster-slot{width:100%}
    #social-view .sc-video-list.is-grid .sc-poster{width:100%;aspect-ratio:9/12}
    #social-view .sc-video-list.is-grid .sc-card.sc-landscape .sc-poster{width:100%;aspect-ratio:16/9}
    #social-view .sc-video-list.is-grid .sc-edit{display:none}

    @media(max-width:1100px){
      #social-view .sc-card{grid-template-columns:20px 104px minmax(110px,1fr) 168px 30px;gap:12px}
      #social-view .sc-poster-slot{width:104px;grid-row:1/3}
      #social-view .sc-card.sc-landscape .sc-poster{width:104px}
      #social-view .sc-card>.sc-pick{grid-row:1/3}
      #social-view .sc-date{grid-column:3/5;grid-row:2;display:flex;align-items:center;gap:8px}
      #social-view .sc-date small{margin:0}
      #social-view .sc-edit{grid-column:5;grid-row:1/3}
    }
    @media(max-width:760px){
      #social-view .sc-strip{padding:11px 12px}
      #social-view .sc-div{display:none}
      #social-view .sc-strip-actions{margin-left:0;width:100%}
      #social-view .sc-lib-bar{padding:11px 14px}
      #social-view .sc-lib-right{margin-left:0;width:100%}
      #social-view #sc-search,#social-view #sc-folder-filter{flex:1 1 130px;width:auto}
      #social-view .sc-bulk-wrap{padding:8px 14px}
      #social-view .sc-card{grid-template-columns:18px 96px minmax(0,1fr) 28px;gap:8px 10px;padding:12px 10px}
      #social-view .sc-poster-slot{width:96px;grid-row:1/4}
      #social-view .sc-poster{width:46px}
      #social-view .sc-card.sc-landscape .sc-poster{width:96px;aspect-ratio:16/9}
      #social-view .sc-card>.sc-pick{grid-row:1/4}
      #social-view .sc-platforms{grid-column:3;grid-row:2;gap:3px}
      #social-view .sc-platform{font-size:10.5px}
      #social-view .sc-date{grid-column:3;grid-row:3;display:block}
      #social-view .sc-edit{grid-column:4;grid-row:1/4}
      #social-view .sc-file{display:none}
      .sc-modal .sc-preview-content{grid-template-columns:minmax(0,1fr)}
      .sc-modal .sc-preview-media{max-width:160px;margin:auto}
    }
  </style>

  <!-- Compact balanced 2-row strip: Connections + Schedule -->
  <div class="sc-strip">
    <div class="sc-strip-row">
      <div id="sc-status" class="sc-connections-grid"></div>
      <div class="sc-strip-actions">
        <button type="button" class="btn-action" id="sc-check" style="min-height:31px;padding:5px 10px;">Проверить</button>
        <button type="button" class="btn-action" id="sc-log-btn" style="min-height:31px;padding:5px 10px;">Журнал</button>
        <button type="button" class="btn-action" id="sc-toggle-conn" aria-expanded="false" aria-controls="sc-conn" style="min-height:31px;padding:5px 10px;" title="Настроить подключения">⚙</button>
        <button type="button" class="btn-action btn-primary" id="sc-sync" style="min-height:31px;padding:5px 12px;">Забрать с Диска</button>
      </div>
    </div>
    <div class="sc-strip-row" style="padding-top:9px;border-top:1px solid #edf0f4;">
      <label class="sc-switch"><input type="checkbox" id="sc-active"><span></span><b id="sc-active-label">Включена</b></label>
      <div class="sc-targets" role="group" aria-label="Соцсети очереди">
        <button type="button" class="sc-target" id="sc-t-ig" data-on="0" aria-pressed="false">Instagram<span class="sc-target-check">✓</span></button>
        <button type="button" class="sc-target" id="sc-t-yt" data-on="0" aria-pressed="false">YouTube<span class="sc-target-check">✓</span></button>
      </div>
      <input type="time" id="sc-time" class="sc-input" aria-label="Время при назначении дат" required>
      <div class="sc-save-group">
        <button type="button" class="btn-action btn-primary" id="sc-save-schedule" style="min-height:31px;padding:5px 11px;" disabled>Сохранить</button>
        <span id="sc-save-state" class="sc-hint" role="status"></span>
      </div>
      <div class="sc-strip-actions">
        <button type="button" class="btn-action" id="sc-plan" style="min-height:31px;padding:5px 11px;">Расставить даты…</button>
      </div>
    </div>

    <div id="sc-next" class="sc-hint" style="display:none;"></div>
    <div id="sc-check-result" aria-live="polite"></div>

    <div id="sc-conn" style="display:none;">
      <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:10px;">
        <div class="form-group"><label class="form-label">Google Client ID</label><input type="text" id="sc-client-id" class="sc-input"></div>
        <div class="form-group"><label class="form-label">Client Secret</label><input type="password" id="sc-client-secret" class="sc-input"></div>
        <div class="form-group"><label class="form-label">Refresh token</label><input type="password" id="sc-refresh-token" class="sc-input"></div>
        <div class="form-group"><label class="form-label">Instagram токен</label><input type="password" id="sc-ig-token" class="sc-input"></div>
        <div class="form-group"><label class="form-label">Папка Google Диска</label><input type="text" id="sc-folder" class="sc-input" placeholder="ссылка на папку"></div>
      </div>
      <div style="display:flex;gap:8px;margin-top:10px;align-items:center;">
        <button type="button" class="btn-action btn-primary" id="sc-save-conn">Сохранить</button>
        <span class="sc-hint">Пустые поля сохраняют текущие значения</span>
      </div>
    </div>
  </div>

  <!-- Clean Library Panel -->
  <div class="card sc-library">
    <div class="sc-lib-bar">
      <div class="sc-tabs" role="tablist" aria-label="Статус видео">
        <button type="button" class="sc-tab active" role="tab" aria-selected="true" data-filter="queued">В очереди <span id="sc-n-q">0</span></button>
        <button type="button" class="sc-tab" role="tab" aria-selected="false" data-filter="published">Опубликовано <span id="sc-n-p">0</span></button>
        <button type="button" class="sc-tab" role="tab" aria-selected="false" data-filter="failed">Ошибки <span id="sc-n-f">0</span></button>
      </div>
      <select id="sc-folder-filter" class="sc-input" aria-label="Папка на Диске"><option value="">Все папки</option></select>
      <div class="sc-lib-right">
        <span class="sc-hint" id="sc-found" role="status"></span>
        <input type="search" id="sc-search" class="sc-input" placeholder="Найти видео…" aria-label="Найти видео">
        <div class="sc-view-seg" role="group" aria-label="Вид списка">
          <button type="button" class="active" data-sc-view="list" title="Список">☰</button>
          <button type="button" data-sc-view="grid" title="Плитка">⊞</button>
        </div>
        <button type="button" class="btn-action" id="sc-refresh" aria-label="Обновить видео" style="min-height:32px;padding:5px 10px;">Обновить</button>
      </div>
    </div>
    <div class="sc-hint" id="sc-folder-note" hidden>Чтобы обновить папки роликов, нажмите «Забрать с Диска».</div>
    <div class="sc-bulk-wrap" id="sc-bulk-wrap" style="display:none;"><div id="sc-bulk" class="sc-bulk"></div></div>
    <div id="sc-list" class="sc-video-list"></div>
    <button type="button" class="btn-action sc-more" id="sc-more" hidden>Показать ещё</button>
  </div>
</div>
`;

export const SOCIAL_CLIENT_JS = String.raw`
// ────────────────────── Автопостинг (Instagram + YouTube) ──────────────────────
var scState = { accounts: [], posts: [], settings: {}, log: [] };
var scFilter = 'queued', scSelected = {}, scBusy = {}, scScheduleDirty = false, scLimit = 24;
var scQuery = '', scFolderFilter = '', scFolderLabel = '', scChecks = {}, scViewMode = 'list';

function scEsc(v) {
  return String(v == null ? '' : v)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

function scToast(msg, bad) {
  var b = document.createElement('div');
  b.style.cssText = 'position:fixed;right:20px;bottom:20px;z-index:10050;padding:11px 15px;border-radius:12px;'
    + 'font-size:13px;font-weight:600;color:#fff;max-width:400px;box-shadow:0 12px 32px rgba(0,0,0,0.2);background:'
    + (bad ? 'var(--danger)' : '#17191e');
  b.textContent = msg;
  document.body.appendChild(b);
  setTimeout(function () { b.remove(); }, bad ? 7000 : 3000);
}

async function scApi(path, body) {
  var opts = body ? { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) } : {};
  var res = await fetch('/api/admin/social/' + path, opts);
  if (res.status === 401) { checkAuthAndLoad(); throw new Error('нужно войти заново'); }
  var data = await res.json().catch(function () { return {}; });
  if (!res.ok) throw new Error(data.error || ('ошибка сервера ' + res.status));
  if (body) document.dispatchEvent(new CustomEvent('pdd:publications-changed'));
  return data;
}

function scMsk(iso) {
  if (!iso) return null;
  var d = new Date(new Date(iso).getTime() + 3 * 3600000);
  return d.toISOString().slice(0, 16).replace('T', ' ');
}
function scMskShort(iso) {
  var s = scMsk(iso);
  if (!s) return '';
  return s.slice(8, 10) + '.' + s.slice(5, 7) + ' ' + s.slice(11);
}

var scLoadId = 0, scConnectionDirty = false, scThumbRevision = Date.now();
function scThumbUrl(p) { return '/s/t/' + encodeURIComponent(p.streamToken) + '?v=' + scThumbRevision; }
async function loadSocial(force) {
  var id = ++scLoadId;
  function accept(data) {
    if (id !== scLoadId) return;
    scState = data; scThumbRevision = Math.max(Date.now(), scThumbRevision + 1);
    scRenderStatus(); scRenderSchedule(); scRenderList();
  }
  try {
    if (window.AdminData) await AdminData.load('/api/admin/social/state', { view: 'social-view', force: force === true, onData: accept });
    else accept(await scApi('state'));
  } catch (e) { if (id === scLoadId) scToast('Не загрузилось: ' + e.message, true); }
}
function scAccount() { return (scState.accounts || [])[0] || null; }

function scRenderStatus() {
  var s = scState.settings || {};
  var a = scAccount();
  var configured = { drive: !!(a && a.driveFolderId && s.driveMode !== 'none'), instagram: !!(a && a.hasInstagramToken && a.instagramAccountId), youtube: !!(s.youtubeReady || (a && a.hasYoutubeRefreshToken)) };
  var names = { drive: 'Диск', instagram: 'Instagram', youtube: 'YouTube' };
  document.getElementById('sc-status').innerHTML = ['drive', 'instagram', 'youtube'].map(function (key) {
    var check = scChecks[key];
    var label = check ? (check.ok ? 'ок' : 'ошибка') : (configured[key] ? 'ок' : 'выкл');
    var cls = check ? (check.ok ? 'ok' : 'bad') : (configured[key] ? 'ok' : '');
    var icon = typeof BRAND_SVGS !== 'undefined' ? BRAND_SVGS[key === 'drive' ? 'google' : key] : '';
    if (!icon && key === 'instagram') icon = SC_ICONS.ig;
    return '<div class="sc-connection"><span class="sc-connection-logo">' + (icon || '') + '</span><strong>' + names[key] + '</strong><small class="' + cls + '">' + label + '</small></div>';
  }).join('');

  var idEl = document.getElementById('sc-client-id');
  if (!scConnectionDirty && document.activeElement !== idEl) idEl.value = s.googleClientId || '';
  document.getElementById('sc-client-secret').placeholder = s.hasGoogleClientSecret ? 'задан' : 'не задан';
  document.getElementById('sc-refresh-token').placeholder = s.hasGoogleRefreshToken ? 'задан' : 'не задан';
  document.getElementById('sc-ig-token').placeholder = (a && a.hasInstagramToken) ? 'задан' : 'не задан';
  var f = document.getElementById('sc-folder');
  if (a && document.activeElement !== f && !f.value) f.value = a.driveFolderId || '';
}

function scRenderSchedule() {
  var a = scAccount();
  if (!a) return;
  if (!scScheduleDirty) {
    document.getElementById('sc-time').value = a.postTime || '19:00';
    document.getElementById('sc-active').checked = a.active !== false;
    scSetToggle('sc-t-ig', (a.targets || []).indexOf('instagram') !== -1);
    scSetToggle('sc-t-yt', (a.targets || []).indexOf('youtube') !== -1);
  }
  document.getElementById('sc-active-label').textContent = document.getElementById('sc-active').checked ? 'Автопостинг' : 'На паузе';
  var queued = (scState.posts || []).filter(function (p) { return p.status === 'queued'; });
  var scheduled = queued.filter(function (p) { return p.scheduledAt; }).sort(function (x, y) { return x.scheduledAt.localeCompare(y.scheduledAt); });
  document.getElementById('sc-next').textContent = a.active === false ? 'Автопубликация на паузе' : scheduled.length ? 'Ближайшая дата · ' + scMskShort(scheduled[0].scheduledAt) + ' МСК' : 'Без даты · ожидают планирования';
}

function scSetToggle(id, on) {
  var el = document.getElementById(id);
  el.dataset.on = on ? '1' : '0';
  el.setAttribute('aria-pressed', on ? 'true' : 'false');
  el.classList.toggle('active', !!on);
}

function scTargetsOf(p) {
  var a = (scState.accounts || []).find(function (a) { return a.id === p.accountId; }) || scAccount() || {};
  return p.targets && p.targets.length ? p.targets : (a.targets || ['instagram', 'youtube']);
}
function scCanEditTargets(p) { return ['queued', 'failed'].indexOf(p.status) !== -1 && p.instagramStatus !== 'processing' && p.youtubeStatus !== 'processing'; }
function scScheduleChanged() {
  scScheduleDirty = true;
  document.getElementById('sc-save-schedule').disabled = false;
  document.getElementById('sc-save-state').textContent = 'Есть изменения';
  scRenderSchedule();
}

function scMatchesFolder(p) {
  var folders = p.driveFolders || [];
  if (scFolderFilter === '__unknown') return !folders.length;
  return !scFolderFilter || folders.some(function (folder) { return folder.id === scFolderFilter; });
}
function scMatchesSearch(p) {
  return !scQuery || (String(p.title || '') + ' ' + String(p.fileName || '')).toLocaleLowerCase('ru').indexOf(scQuery) !== -1;
}
function scPlanPosts() {
  return (scState.posts || []).filter(function (p) { return p.status === 'queued' && scMatchesFolder(p) && scMatchesSearch(p); });
}
function scRenderFolders() {
  var options = new Map(), unknown = 0;
  (scState.driveFolders || []).forEach(function (folder) { options.set(folder.id, { label: folder.path || 'Основная папка', count: 0 }); });
  (scState.posts || []).forEach(function (p) {
    var folders = p.driveFolders || [];
    if (!folders.length) { unknown += 1; return; }
    folders.forEach(function (folder, i) {
      var label = i === 0 ? 'Основная папка' : folders.slice(1, i + 1).map(function (f) { return f.name; }).join(' / ');
      var option = options.get(folder.id) || { label: label, count: 0 };
      option.count += 1;
      options.set(folder.id, option);
    });
  });
  if (unknown) options.set('__unknown', { label: 'Папка не определена', count: unknown });
  if (scFolderFilter && !options.has(scFolderFilter)) options.set(scFolderFilter, { label: scFolderLabel, count: 0 });
  var select = document.getElementById('sc-folder-filter');
  select.innerHTML = '<option value="">Все папки</option>' + Array.from(options.entries()).sort(function (a, b) {
    return a[1].label.localeCompare(b[1].label, 'ru', { numeric: true });
  }).map(function (entry) {
    return '<option value="' + scEsc(entry[0]) + '" data-label="' + scEsc(entry[1].label) + '">' + scEsc(entry[1].label) + ' · ' + entry[1].count + '</option>';
  }).join('');
  select.value = scFolderFilter;
  if (scFolderFilter) scFolderLabel = options.get(scFolderFilter).label;
  document.getElementById('sc-folder-note').hidden = !unknown;
}

function scPosts() {
  var weight = { processing: 0, failed: 1, queued: 2, published: 3 };
  return (scState.posts || []).filter(function (p) {
    if (!scMatchesFolder(p) || !scMatchesSearch(p)) return false;
    if (scFilter === 'queued') return p.status === 'queued' || p.status === 'processing';
    if (scFilter === 'published') return p.status === 'published';
    return p.status === 'failed';
  }).sort(function (a, b) {
    var wa = weight[a.status] != null ? weight[a.status] : 4;
    var wb = weight[b.status] != null ? weight[b.status] : 4;
    if (wa !== wb) return wa - wb;
    if (a.scheduledAt && b.scheduledAt) return a.scheduledAt.localeCompare(b.scheduledAt);
    return String(a.fileName).localeCompare(String(b.fileName), 'ru', { numeric: true });
  });
}

var SC_ICONS = {
  play: '<svg class="sc-ico" viewBox="0 0 24 24" fill="currentColor" width="12" height="12"><path d="M8 5v14l11-7z"/></svg>',
  clock: '<svg class="sc-ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><polyline points="12 7 12 12 15 14"/></svg>',
  check: '<svg class="sc-ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>',
  alert: '<svg class="sc-ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M12 9v4"/><path d="M12 17h.01"/><circle cx="12" cy="12" r="9"/></svg>',
  ig: (typeof BRAND_SVGS !== 'undefined' && BRAND_SVGS && BRAND_SVGS.instagram) ? BRAND_SVGS.instagram : '<svg class="sc-ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="3.6"/><circle cx="17.5" cy="6.5" r="1.1" fill="currentColor" stroke="none"/></svg>',
  yt: (typeof BRAND_SVGS !== 'undefined' && BRAND_SVGS && BRAND_SVGS.youtube) ? BRAND_SVGS.youtube : '<svg class="sc-ico" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="2" y="5" width="20" height="14" rx="4"/><polygon points="11,9.2 15,12 11,14.8" fill="currentColor" stroke="none"/></svg>'
};

function scPrettyName(fileName) { return String(fileName || '').replace(/\.[^.]+$/, '').replace(/^\d+_/, '').replace(/[_-]+/g, ' '); }

function scRetryButtons(p) {
  if (p.status === 'published' || p.status === 'processing' || p.status !== 'failed') return '';
  var targets = scTargetsOf(p), out = [];
  if (targets.indexOf('instagram') !== -1 && p.instagramStatus !== 'published' && p.instagramStatus !== 'processing') {
    var uncertain = p.instagramNeedsReview && p.instagramReplacementAttempt && p.instagramReplacementAttempt.stage !== 'published';
    out.push('<button type="button" class="btn-action sc-retry" ' + (uncertain ? 'disabled' : 'onclick="scRetry(event, \'' + p.id + '\', \'instagram\')"') + '>'
      + SC_ICONS.ig + (uncertain ? 'Нужна проверка попытки' : p.instagramNeedsReview ? 'Новая публикация' : 'Повторить') + '</button>');
  }
  if (targets.indexOf('youtube') !== -1 && p.youtubeStatus !== 'published' && p.youtubeStatus !== 'processing') {
    if (p.youtubeNeedsReview && p.youtubePermalink && /^https:\/\/(www\.)?youtube\.com\/(shorts\/|watch\?v=)[A-Za-z0-9_-]+$/.test(p.youtubePermalink.replace(/\/$/, ''))) {
      out.push('<a class="btn-action sc-retry" href="' + scEsc(p.youtubePermalink) + '" target="_blank" rel="noopener">' + SC_ICONS.yt + 'Проверить публикацию</a>');
      out.push('<button type="button" class="btn-action sc-retry" onclick="scRetry(event, \'' + p.id + '\', \'youtube\')">' + SC_ICONS.yt + 'Новая публикация</button>');
    } else out.push('<button type="button" class="btn-action sc-retry" onclick="scRetry(event, \'' + p.id + '\', \'youtube\')">' + SC_ICONS.yt + 'Повторить</button>');
  }
  return out.length ? '<div class="sc-retries">' + out.join('') + '</div>' : '';
}

window.scRetry = async function (ev, id, platform) {
  ev.stopPropagation();
  var key = id + ':' + platform; if (scBusy[key]) return;
  var post = (scState.posts || []).find(function (p) { return p.id === id; });
  var youtubeReplacement = platform === 'youtube' && post && post.youtubeNeedsReview === true && post.youtubeVideoId;
  var replacement = platform === 'instagram' && post && post.instagramNeedsReview === true;
  if (youtubeReplacement && !confirm('Проверить прежний ролик YouTube и создать новый, если он недоступен? Instagram повторно публиковаться не будет.')) return;
  if (replacement && !confirm('Создать новую запись Instagram для «' + post.fileName + '»? Сервер сначала проверит, что прежний ролик недоступен. YouTube повторно публиковаться не будет.')) return;
  scBusy[key] = true;
  if (ev.currentTarget) ev.currentTarget.disabled = true;
  try {
    var res = await scApi(youtubeReplacement ? 'posts/replace-youtube' : replacement ? 'posts/replace-instagram' : 'posts/publish-platform', (replacement || youtubeReplacement) ? { id: id, confirmReplacement: true } : { id: id, platform: platform });
    if (res.ok === false) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message || 'Запустил');
    await loadSocial(true);
  } catch (e) { scToast('Не удалось запустить: ' + e.message, true); return; }
  finally { delete scBusy[key]; if (ev.currentTarget && ev.currentTarget.isConnected) ev.currentTarget.disabled = false; }
  var ticks = 0;
  var timer = setInterval(async function () {
    ticks += 1; await loadSocial(true);
    var p = (scState.posts || []).find(function (x) { return x.id === id; });
    if (ticks > 40 || !p || p.status !== 'processing') clearInterval(timer);
  }, 15000);
};

function scRenderList() {
  scRenderFolders();
  var all = (scState.posts || []).filter(scMatchesFolder);
  document.getElementById('sc-n-q').textContent = all.filter(function (p) { return p.status === 'queued' || p.status === 'processing'; }).length;
  document.getElementById('sc-n-p').textContent = all.filter(function (p) { return p.status === 'published'; }).length;
  document.getElementById('sc-n-f').textContent = all.filter(function (p) { return p.status === 'failed'; }).length;

  var list = scPosts(), box = document.getElementById('sc-list');
  box.classList.toggle('is-grid', scViewMode === 'grid');
  document.getElementById('sc-found').textContent = scQuery || scFolderFilter ? 'Найдено: ' + list.length : '';
  var plan = document.getElementById('sc-plan'), planned = scPlanPosts();
  plan.textContent = 'Расставить даты · ' + planned.length + '…';
  plan.disabled = !planned.length;
  document.getElementById('sc-more').hidden = list.length <= scLimit;
  var visibleIds = list.map(function (p) { return p.id; });
  Object.keys(scSelected).forEach(function (id) { if (visibleIds.indexOf(id) === -1) delete scSelected[id]; });

  if (!list.length) {
    box.innerHTML = '<div class="sc-empty">' + (scQuery || scFolderFilter ? 'Видео не найдены' : scFilter === 'queued' ? 'В очереди пока нет видео' : scFilter === 'failed' ? 'Все публикации без ошибок' : 'Опубликованных видео пока нет') + '</div>';
    scRenderBulk();
    return;
  }

  box.innerHTML = list.slice(0, scLimit).map(function (p) {
    var targets = scTargetsOf(p);
    var platforms = ['instagram', 'youtube'].map(function (t) {
      var chosen = targets.indexOf(t) !== -1;
      var st = t === 'instagram' ? p.instagramStatus : p.youtubeStatus;
      var text = !chosen ? 'Не выбрано' : st === 'published' ? 'Опубликовано' : st === 'failed' ? 'Ошибка' : st === 'processing' ? 'Публикуется' : 'В очереди';
      var cls = !chosen ? ' off' : st === 'published' ? ' ok' : st === 'failed' ? ' bad' : '';
      return '<div class="sc-platform' + cls + '">' + (t === 'instagram' ? SC_ICONS.ig : SC_ICONS.yt) + '<span>' + (t === 'instagram' ? 'Instagram' : 'YouTube') + '</span><small>' + text + '</small></div>';
    }).join('');
    var a = (scState.accounts || []).find(function (x) { return x.id === p.accountId; }) || {};
    var date = p.status === 'published' ? (p.publishedAt ? scMskShort(p.publishedAt) : 'Опубликовано') : p.status === 'processing' ? 'Публикуется…' : p.status === 'failed' ? 'Нужен повтор' : p.scheduledAt ? scMskShort(p.scheduledAt) : 'Без даты';
    var sub = p.status === 'published' ? 'Опубликовано · МСК' : p.scheduledAt ? 'По дате · МСК' : a.active === false ? 'Автопубликация на паузе' : 'Ожидает планирования';
    return '<article class="sc-card' + (p.youtubeFormat === 'video' ? ' sc-landscape' : '') + (scSelected[p.id] ? ' sel' : '') + '" data-post="' + scEsc(p.id) + '">'
      + '<input type="checkbox" class="sc-pick" data-pick="' + scEsc(p.id) + '" aria-label="Выбрать ' + scEsc(p.title || scPrettyName(p.fileName)) + '"' + (scSelected[p.id] ? ' checked' : '') + '>'
      + '<div class="sc-poster-slot"><button type="button" class="sc-poster" data-preview="' + scEsc(p.id) + '" aria-label="Смотреть ' + scEsc(p.title || scPrettyName(p.fileName)) + '">'
      + '<img src="' + scEsc(scThumbUrl(p)) + '" loading="lazy" alt="" onerror="this.style.display=\'none\'">'
      + '<div class="sc-play"><span>' + SC_ICONS.play + '</span></div></button></div>'
      + '<div class="sc-body"><button type="button" class="sc-title" data-preview="' + scEsc(p.id) + '">' + scEsc(p.title || scPrettyName(p.fileName)) + '</button>'
      + '<div class="sc-file" title="' + scEsc(p.fileName) + '">' + scEsc(p.fileName) + '</div>'
      + (p.error ? '<div class="sc-err" title="' + scEsc(p.error) + '">' + scEsc(p.error) + '</div>' : '')
      + scRetryButtons(p) + '</div><div class="sc-platforms">' + platforms + '</div>'
      + '<div class="sc-date"><strong>' + scEsc(date) + '</strong><small>' + sub + '</small></div>'
      + '<button type="button" class="btn-action sc-edit" data-preview="' + scEsc(p.id) + '" aria-label="Открыть настройки ' + scEsc(p.title || scPrettyName(p.fileName)) + '">↗</button></article>';
  }).join('');

  box.querySelectorAll('[data-preview]').forEach(function (el) { el.onclick = function () { scPreview(el.dataset.preview); }; });
  box.querySelectorAll('[data-pick]').forEach(function (cb) {
    cb.onclick = function (e) { e.stopPropagation(); };
    cb.onchange = function () {
      scSelected[cb.dataset.pick] = cb.checked;
      cb.closest('.sc-card').classList.toggle('sel', cb.checked);
      scRenderBulk();
    };
  });
  scRenderBulk();
}

function scSelectAll(on) { scPosts().forEach(function (p) { scSelected[p.id] = on; }); scRenderList(); }
function scPicked() { return Object.keys(scSelected).filter(function (k) { return scSelected[k]; }); }
function scBtnIcon(path) { return '<svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' + path + '</svg>'; }
var SC_BTN = {
  send: '<polygon points="22 2 15 22 11 13 2 9 22 2"/>',
  cal: '<rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/>',
  pick: '<polyline points="9 11 12 14 22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/>'
};

function scRenderBulk() {
  var ids = scPicked(), wrap = document.getElementById('sc-bulk-wrap'), bar = document.getElementById('sc-bulk'), total = scPosts().length;
  wrap.style.display = total ? 'block' : 'none';
  if (!ids.length) {
    bar.classList.remove('has-sel');
    bar.innerHTML = '<button type="button" class="btn-action" onclick="scSelectAll(true)">' + scBtnIcon(SC_BTN.pick) + 'Выбрать все · ' + total + '</button>';
    return;
  }
  var published = scFilter === 'published';
  bar.classList.add('has-sel');
  bar.innerHTML = '<span class="sc-count">Выбрано · ' + ids.length + '</span>'
    + (published ? '' : '<button type="button" class="btn-action btn-primary" onclick="scPublishSelected()">' + scBtnIcon(SC_BTN.send) + 'Опубликовать</button>')
    + (published ? '' : '<button type="button" class="btn-action" id="sc-bulk-targets">Соцсети</button><button type="button" class="btn-action" onclick="scBulkDate()">' + scBtnIcon(SC_BTN.cal) + 'Дата</button>')
    + '<button type="button" class="btn-action" onclick="scBulkCaption()">Описание</button>'
    + '<details data-extra><summary class="btn-action">Ещё…</summary><div class="sc-menu">'
    + (published ? '<button type="button" class="btn-action" data-bulk="requeue">Вернуть в очередь</button>' : '<button type="button" class="btn-action" data-bulk="mark">Уже опубликовано</button><button type="button" class="btn-action" data-bulk="unschedule">Снять даты</button>')
    + '<button type="button" class="btn-action sc-danger" data-bulk="delete">Убрать из списка</button></div></details>'
    + '<button type="button" class="btn-action" onclick="scSelectAll(false)" aria-label="Снять выбор">×</button>';
  if (!published) bar.querySelector('#sc-bulk-targets').onclick = function () { scEditTargets(ids); };
  bar.querySelectorAll('[data-bulk]').forEach(function (el) { el.onclick = function () { scBulk(el.dataset.bulk); }; });
}

window.scPublishSelected = async function () {
  if (scScheduleDirty) { scToast('Сначала сохраните настройки соцсетей', true); document.getElementById('sc-save-schedule').focus(); return; }
  var ids = scPicked(); if (!ids.length) return;
  if (!confirm(ids.length === 1 ? 'Опубликовать ролик прямо сейчас?' : 'Опубликовать ' + ids.length + ' роликов? Уйдут по очереди, не больше пяти за раз.')) return;
  if (scBusy.publishSelected) return; scBusy.publishSelected = true;
  try {
    var res = await scApi('posts/publish-now', { ids: ids });
    if (!res.ok) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message + (res.skipped ? ' (остальные ' + res.skipped + ' — следующим заходом)' : ''));
    scSelected = {}; await loadSocial(true);
  } catch (e) { scToast('Публикация не запущена: ' + e.message, true); return; }
  finally { scBusy.publishSelected = false; }
  var ticks = 0;
  var timer = setInterval(async function () {
    ticks += 1; await loadSocial(true);
    var busy = (scState.posts || []).some(function (p) { return p.status === 'processing'; });
    if (!busy || ticks > 60) clearInterval(timer);
  }, 15000);
};

window.scBulk = async function (action) {
  var ids = scPicked(); if (!ids.length) return;
  if (action === 'delete' && !confirm('Убрать ' + ids.length + ' роликов из очереди? Файлы на Диске останутся.')) return;
  try { await scApi('posts/bulk', { ids: ids, action: action }); scSelected = {}; scToast('Готово'); await loadSocial(true); }
  catch (e) { scToast('Действие не выполнено: ' + e.message, true); }
};

window.scSetDate = async function (input) {
  var value = input.value ? input.value + ':00.000Z' : null;
  var iso = value ? new Date(new Date(value).getTime() - 3 * 3600000).toISOString() : null;
  await scApi('posts/update', { id: input.dataset.id, scheduledAt: iso });
  await loadSocial(true);
};

function scModal(html, onOk) {
  var previous = document.activeElement;
  var bg = document.createElement('div');
  bg.className = 'sc-modal-bg';
  bg.innerHTML = '<div class="sc-modal" role="dialog" aria-modal="true" tabindex="-1">' + html
    + '<div class="sc-dialog-error" role="alert"></div><div style="display:flex;gap:8px;margin-top:18px;justify-content:flex-end;">'
    + '<button type="button" class="btn-action" data-x>Закрыть</button><button type="button" class="btn-action btn-primary" data-ok>Сохранить</button></div></div>';
  var modal = bg.querySelector('.sc-modal');
  var title = modal.querySelector('.sc-dialog-title');
  if (title) { title.id = 'sc-dialog-title'; modal.setAttribute('aria-labelledby', title.id); }
  else modal.setAttribute('aria-label', 'Настройки видео');
  document.body.appendChild(bg);
  var close = function () { bg.querySelectorAll('video').forEach(function (v) { v.pause(); }); bg.remove(); if (previous && previous.isConnected) previous.focus(); };
  bg.querySelector('[data-x]').onclick = close;
  bg.addEventListener('click', function (e) { if (e.target === bg) close(); });
  bg.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') { e.preventDefault(); close(); }
    if (e.key !== 'Tab') return;
    var nodes = Array.from(modal.querySelectorAll('button:not(:disabled), input:not(:disabled), textarea:not(:disabled), select:not(:disabled), a[href]')).filter(function (n) { return n.offsetParent !== null; });
    if (!nodes.length) { e.preventDefault(); return; }
    if (e.shiftKey && (document.activeElement === nodes[0] || document.activeElement === modal)) { e.preventDefault(); nodes[nodes.length - 1].focus(); }
    else if (!e.shiftKey && document.activeElement === nodes[nodes.length - 1]) { e.preventDefault(); nodes[0].focus(); }
  });
  bg.querySelector('[data-ok]').onclick = async function () {
    var btn = this; btn.disabled = true;
    try { if (await onOk(bg) !== false) close(); }
    catch (e) { bg.querySelector('.sc-dialog-error').textContent = e.message; }
    finally { btn.disabled = false; }
  };
  modal.focus();
  return bg;
}

function scTargetFields(targets, disabled) {
  return '<div class="sc-targets" role="group" aria-label="Соцсети ролика">' + ['instagram', 'youtube'].map(function (t) {
    return '<button class="sc-target" type="button" data-target="' + t + '" aria-pressed="' + (targets.indexOf(t) !== -1 ? 'true' : 'false') + '"' + (disabled ? ' disabled' : '') + '>'
      + (t === 'instagram' ? SC_ICONS.ig + 'Instagram' : SC_ICONS.yt + 'YouTube') + '<span class="sc-target-check">✓</span></button>';
  }).join('') + '</div>';
}
function scBindTargets(bg, onChange) {
  bg.querySelectorAll('[data-target]').forEach(function (el) {
    el.onclick = function () { el.setAttribute('aria-pressed', el.getAttribute('aria-pressed') === 'true' ? 'false' : 'true'); if (onChange) onChange(); };
  });
}
function scReadTargets(bg) { return Array.from(bg.querySelectorAll('[data-target][aria-pressed="true"]')).map(function (el) { return el.dataset.target; }); }

window.scEditTargets = function (ids) {
  var posts = (scState.posts || []).filter(function (p) { return ids.indexOf(p.id) !== -1 && scCanEditTargets(p); });
  if (!posts.length) { scToast('Площадки уже публикуемых роликов изменить нельзя', true); return; }
  var common = scTargetsOf(posts[0]);
  var bg = scModal('<h3 class="sc-dialog-title">Соцсети · ' + posts.length + '</h3>' + scTargetFields(common, false), async function (box) {
    var targets = scReadTargets(box);
    if (!targets.length) throw new Error('Выберите хотя бы одну соцсеть');
    var res = await scApi('posts/bulk', { ids: posts.map(function (p) { return p.id; }), action: 'targets', targets: targets });
    scToast('Соцсети сохранены · ' + res.changed);
    await loadSocial(true);
  });
  scBindTargets(bg);
};

window.scBulkDate = function (chosenIds) {
  var ids = chosenIds || scPicked();
  var now = new Date(Date.now() + 3 * 3600000 + 86400000).toISOString().slice(0, 10);
  var time = (scAccount() || {}).postTime || '19:00';
  scModal(
    '<h3 class="sc-dialog-title">Расставить ' + ids.length + ' роликов</h3>'
    + (scFolderFilter ? '<div class="sc-hint" style="margin-bottom:12px;">Папка: ' + scEsc(scFolderLabel) + '</div>' : '')
    + '<div style="display:flex;gap:10px;flex-wrap:wrap;">'
    + '<div class="form-group"><label class="form-label">С какого дня</label><input type="date" id="sc-m-date" class="sc-input" value="' + now + '"></div>'
    + '<div class="form-group"><label class="form-label">Во сколько (МСК)</label><input type="time" id="sc-m-time" class="sc-input" value="' + time + '"></div>'
    + '<div class="form-group"><label class="form-label">Раз в N дней</label><input type="number" id="sc-m-every" class="sc-input" min="1" max="30" value="1" style="width:80px;"></div></div>',
    async function (bg) {
      var d = bg.querySelector('#sc-m-date').value, t = bg.querySelector('#sc-m-time').value, every = bg.querySelector('#sc-m-every').value;
      if (!d || !t) throw new Error('Укажите дату и время');
      var res = await scApi('posts/bulk', { ids: ids, action: 'schedule', startAt: d + 'T' + t, everyDays: every });
      scSelected = {}; scToast('Расставлено: ' + (res.changed || 0)); await loadSocial(true);
    }
  );
};

window.scBulkCaption = function () {
  var ids = scPicked(), acc = scAccount() || {};
  scModal(
    '<h3 class="sc-dialog-title">Описание для ' + ids.length + ' роликов</h3>'
    + '<div class="form-group"><label class="form-label">Заголовок YouTube</label><input type="text" id="sc-m-tpl" class="sc-input" value="' + scEsc(acc.titleTemplate || '{title}') + '"></div>'
    + '<div class="form-group" style="margin-top:12px;"><label class="form-label">Описание</label><textarea id="sc-m-cap" class="sc-input" style="min-height:150px;">' + scEsc(acc.captionTemplate || '') + '</textarea></div>'
    + '<label style="display:flex;gap:8px;align-items:center;margin-top:10px;font-size:12.5px;cursor:pointer;"><input type="checkbox" id="sc-m-tpl-save" checked> Запомнить как шаблон</label>',
    async function (box) {
      var caption = box.querySelector('#sc-m-cap').value, titleTpl = box.querySelector('#sc-m-tpl').value;
      await scApi('posts/bulk', { ids: ids, action: 'caption', caption: caption, titleTemplate: titleTpl });
      if (box.querySelector('#sc-m-tpl-save').checked && acc.id) await scApi('accounts', { account: { id: acc.id, captionTemplate: caption, titleTemplate: titleTpl } });
      scSelected = {}; scToast('Описание обновлено у ' + ids.length + ' роликов'); await loadSocial(true);
    }
  );
};

window.scPreview = function (id) {
  var p = (scState.posts || []).find(function (x) { return x.id === id; }); if (!p) return;
  var editable = scCanEditTargets(p);
  var formatEditable = editable && p.youtubeStatus !== 'published' && !p.youtubeVideoId && !p.youtubeNeedsReview;
  var regularVideo = p.youtubeFormat === 'video';
  var when = p.scheduledAt ? scMsk(p.scheduledAt).replace(' ', 'T') : '';
  var links = '';
  if (p.instagramPermalink && p.instagramPermalink.startsWith('https://')) links += '<a href="' + scEsc(p.instagramPermalink) + '" target="_blank" rel="noopener" class="sc-pill ok">Instagram ↗</a> ';
  if (p.youtubePermalink && p.youtubePermalink.startsWith('https://')) links += '<a href="' + scEsc(p.youtubePermalink) + '" target="_blank" rel="noopener" class="sc-pill ok">YouTube ↗</a>';
  var save = async function (box) {
    var w = box.querySelector('#sc-m-when').value;
    var patch = { id: id, title: box.querySelector('#sc-m-title').value, caption: box.querySelector('#sc-m-cap2').value, youtubeTags: box.querySelector('#sc-m-tags').value };
    if (editable) {
      patch.targets = scReadTargets(box);
      if (!patch.targets.length) throw new Error('Выберите хотя бы одну соцсеть');
      if (formatEditable && patch.targets.indexOf('youtube') !== -1) {
        var format = box.querySelector('#sc-m-youtube-format').value;
        if (format !== p.youtubeFormat) patch.youtubeFormat = format;
      }
      patch.scheduledAt = w ? new Date(new Date(w + ':00.000Z').getTime() - 3 * 3600000).toISOString() : null;
    }
    await scApi('posts/update', patch); await loadSocial(true);
  };
  var bg = scModal('<div class="sc-preview-content"><div class="sc-preview-media">'
    + '<video src="/s/v/' + scEsc(p.streamToken) + '" poster="' + scEsc(scThumbUrl(p)) + '" controls playsinline preload="none" style="width:100%;aspect-ratio:' + (regularVideo ? '16/9' : '9/16') + ';background:#17191E;border-radius:12px;object-fit:contain;"></video>'
    + '<div style="margin-top:10px">' + links + '</div></div><div>'
    + '<h3 class="sc-dialog-title">' + scEsc(p.title || scPrettyName(p.fileName)) + '</h3>'
    + '<div class="form-group"><label class="form-label">Соцсети</label>' + scTargetFields(scTargetsOf(p), !editable) + '</div>'
    + '<div class="form-group sc-youtube-format" hidden><label class="form-label" for="sc-m-youtube-format">Формат YouTube</label>'
    + '<select id="sc-m-youtube-format" class="sc-input"' + (formatEditable ? '' : ' disabled') + '><option value="shorts">Shorts</option><option value="video"' + (regularVideo ? ' selected' : '') + '>Обычное видео</option></select></div>'
    + '<div class="form-group" style="margin-top:14px"><label class="form-label" for="sc-m-title">Заголовок YouTube</label><input id="sc-m-title" class="sc-input" value="' + scEsc(p.title || '') + '"></div>'
    + '<div class="form-group" style="margin-top:10px"><label class="form-label" for="sc-m-cap2">Описание</label><textarea id="sc-m-cap2" class="sc-input" style="min-height:100px">' + scEsc(p.caption || '') + '</textarea></div>'
    + '<div class="form-group" style="margin-top:10px"><label class="form-label" for="sc-m-tags">Теги YouTube</label><input id="sc-m-tags" class="sc-input" value="' + scEsc(p.youtubeTags || '') + '"></div>'
    + '<div class="form-group" style="margin-top:10px"><label class="form-label" for="sc-m-when">Дата и время · МСК</label><input type="datetime-local" id="sc-m-when" class="sc-input" value="' + when + '"' + (!editable ? ' disabled' : '') + '></div>'
    + (editable ? '<div style="margin-top:14px"><button type="button" class="btn-action btn-primary" id="sc-preview-publish">' + (p.status === 'failed' ? 'Повторить публикацию' : 'Опубликовать сейчас') + '</button></div>' : '')
    + '</div></div>', async function (box) { await save(box); scToast('Сохранено'); });
  bg.querySelector('.sc-modal').classList.add('wide');
  var formatField = bg.querySelector('.sc-youtube-format');
  function updateFormatVisibility() { formatField.hidden = scReadTargets(bg).indexOf('youtube') === -1 || !(formatEditable || p.youtubeFormat); }
  scBindTargets(bg, updateFormatVisibility); updateFormatVisibility();
  if (editable) bg.querySelector('#sc-preview-publish').onclick = async function () {
    this.disabled = true;
    try { await save(bg); await scPublishNow(id); }
    catch (e) { bg.querySelector('.sc-dialog-error').textContent = e.message; }
    finally { this.disabled = false; }
  };
};

window.scOne = async function (id, action) {
  await scApi('posts/bulk', { ids: [id], action: action });
  document.querySelectorAll('.sc-modal-bg').forEach(function (m) { m.remove(); });
  scToast('Готово'); await loadSocial(true);
};

window.scPublishNow = async function (id) {
  if (scScheduleDirty) { scToast('Сначала сохраните настройки соцсетей', true); return; }
  if (!confirm('Опубликовать прямо сейчас?')) return;
  var key = 'publish:' + id; if (scBusy[key]) return; scBusy[key] = true;
  try {
    var res = await scApi('posts/publish', { id: id });
    if (res.ok === false) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message || 'Публикация запущена');
    document.querySelectorAll('.sc-modal-bg').forEach(function (m) { m.remove(); });
    await loadSocial(true);
  } catch (e) { scToast('Публикация не запущена: ' + e.message, true); return; }
  finally { delete scBusy[key]; }
  var ticks = 0;
  var timer = setInterval(async function () {
    ticks += 1; await loadSocial(true);
    var p = (scState.posts || []).find(function (x) { return x.id === id; });
    if (ticks > 40 || !p || p.status !== 'processing') clearInterval(timer);
  }, 15000);
};

function scOpenLogModal() {
  var log = (scState.log || []).slice(0, 20);
  var bg = scModal(
    '<h3 class="sc-dialog-title">Журнал видео · ' + scEsc(scState.serverTimeMsk || 'МСК') + '</h3>'
    + '<div style="display:grid;gap:6px;font-size:12.5px;">'
    + (log.length ? log.map(function (e) {
      var color = e.level === 'error' ? '#dc3e26' : (e.level === 'ok' ? '#15966b' : '#555e6e');
      return '<div style="display:flex;gap:10px;padding:6px 0;border-bottom:1px solid #edf0f4;"><span class="sc-hint" style="white-space:nowrap;">' + scMskShort(e.ts) + '</span><span style="color:' + color + ';">' + scEsc(e.message) + '</span></div>';
    }).join('') : '<div class="sc-hint">Пока пусто</div>')
    + '</div>',
    async function () { return true; }
  );
  var ok = bg.querySelector('[data-ok]'); if (ok) ok.style.display = 'none';
}

document.getElementById('sc-log-btn').onclick = scOpenLogModal;
document.getElementById('sc-toggle-conn').onclick = function () {
  var c = document.getElementById('sc-conn');
  c.style.display = c.style.display === 'none' ? 'block' : 'none';
  this.setAttribute('aria-expanded', c.style.display !== 'none' ? 'true' : 'false');
};
document.getElementById('sc-save-conn').onclick = async function () {
  try {
    var ig = document.getElementById('sc-ig-token').value, folder = document.getElementById('sc-folder').value;
    await scApi('settings', { googleClientId: document.getElementById('sc-client-id').value, googleClientSecret: document.getElementById('sc-client-secret').value, googleRefreshToken: document.getElementById('sc-refresh-token').value });
    var a = scAccount();
    if (ig || folder) await scApi('accounts', { account: { id: a && a.id, instagramToken: ig, driveFolderId: folder || (a && a.driveFolderId) || '' } });
    ['sc-client-secret', 'sc-refresh-token', 'sc-ig-token'].forEach(function (id) { document.getElementById(id).value = ''; });
    scConnectionDirty = false; scToast('Сохранено'); await loadSocial(true);
  } catch (e) { scToast('Ошибка: ' + e.message, true); }
};
document.getElementById('sc-check').onclick = async function () {
  this.disabled = true;
  var box = document.getElementById('sc-check-result'); box.innerHTML = '<span class="sc-hint">Проверяю…</span>';
  try {
    var res = await scApi('check', {});
    (res.checks || []).forEach(function (c) { var key = c.name.indexOf('Instagram') === 0 ? 'instagram' : c.name.indexOf('YouTube') === 0 ? 'youtube' : c.name.indexOf('Папка') === 0 ? 'drive' : null; if (key) scChecks[key] = c; });
    scRenderStatus();
    box.innerHTML = (res.checks || []).map(function (c) {
      return '<div style="font-size:12px;padding:4px 0;color:' + (c.ok ? '#15966b' : '#dc3e26') + ';">' + (c.ok ? '✓ ' : '✕ ') + scEsc(c.name) + ' — <span style="color:#17191e;">' + scEsc(c.message) + '</span></div>';
    }).join('');
  } catch (e) { box.innerHTML = '<span style="color:#dc3e26;font-size:12px;">' + scEsc(e.message) + '</span>'; }
  finally { this.disabled = false; }
};
document.getElementById('sc-save-schedule').onclick = async function () {
  var a = scAccount(); if (!a) { scToast('Сначала подключите папку с видео', true); return; }
  var targets = [];
  if (document.getElementById('sc-t-ig').dataset.on === '1') targets.push('instagram');
  if (document.getElementById('sc-t-yt').dataset.on === '1') targets.push('youtube');
  if (!targets.length) { scToast('Выберите хотя бы одну соцсеть', true); return; }
  var time = document.getElementById('sc-time'); if (!time.reportValidity()) return;
  this.disabled = true;
  try {
    await scApi('accounts', { account: { id: a.id, postTime: time.value, targets: targets, active: document.getElementById('sc-active').checked }, applyToQueued: true });
    scScheduleDirty = false; document.getElementById('sc-save-state').textContent = 'Сохранено';
    scToast('Настройки сохранены'); await loadSocial(true);
  } catch (e) { scToast('Не удалось сохранить: ' + e.message, true); this.disabled = false; }
};
document.getElementById('sc-plan').onclick = function () {
  var ids = scPlanPosts().map(function (p) { return p.id; });
  if (!ids.length) { scToast('Очередь пуста'); return; }
  scBulkDate(ids);
};
['sc-t-ig', 'sc-t-yt'].forEach(function (id) {
  var el = document.getElementById(id);
  el.insertAdjacentHTML('afterbegin', id === 'sc-t-ig' ? SC_ICONS.ig : SC_ICONS.yt);
  el.onclick = function () { scSetToggle(id, this.dataset.on !== '1'); scScheduleChanged(); };
});
document.getElementById('sc-time').oninput = scScheduleChanged;
document.getElementById('sc-active').onchange = scScheduleChanged;
document.getElementById('sc-search').oninput = function () { scQuery = this.value.trim().toLocaleLowerCase('ru'); scLimit = 24; scRenderList(); };
document.getElementById('sc-folder-filter').onchange = function () {
  scFolderFilter = this.value; scFolderLabel = this.selectedOptions[0].dataset.label || '';
  scSelected = {}; scLimit = 24; scRenderList();
};
document.getElementById('sc-more').onclick = function () { scLimit += 24; scRenderList(); };
document.getElementById('sc-sync').onclick = async function () {
  scToast('Смотрю папку…');
  try {
    var res = await scApi('sync', {});
    var added = (res.results || []).reduce(function (s, r) { return s + (r.added || 0); }, 0);
    var updatedFolders = (res.results || []).some(function (r) { return r.updatedFolders || r.folderCatalogChanged; });
    var bad = (res.results || []).filter(function (r) { return r.status === 'error'; });
    if (bad.length) scToast(bad[0].message, true);
    else scToast(added ? ('Добавлено: ' + added) : updatedFolders ? 'Список папок обновлён' : 'Новых роликов нет');
    await loadSocial(true);
  } catch (e) { scToast('Ошибка: ' + e.message, true); }
};
document.getElementById('sc-refresh').onclick = function () { loadSocial(true); };
document.getElementById('sc-client-id').addEventListener('input', function () { scConnectionDirty = true; });
document.querySelectorAll('#social-view [data-sc-view]').forEach(function (btn) {
  btn.onclick = function () {
    document.querySelectorAll('#social-view [data-sc-view]').forEach(function (b) { b.classList.toggle('active', b === btn); });
    scViewMode = btn.dataset.scView; scRenderList();
  };
});
document.querySelectorAll('#social-view .sc-tabs .sc-tab').forEach(function (tab) {
  tab.onclick = function () {
    document.querySelectorAll('#social-view .sc-tabs .sc-tab').forEach(function (t) { t.classList.remove('active'); t.setAttribute('aria-selected', 'false'); });
    tab.classList.add('active'); tab.setAttribute('aria-selected', 'true');
    scFilter = tab.dataset.filter; scLimit = 24; scSelected = {}; scRenderList();
  };
});

VIEW_TITLES.social = 'Автопостинг';
document.querySelectorAll('.sidebar-menu .nav-item').forEach(function (btn) {
  btn.addEventListener('click', function () {
    var view = document.getElementById('social-view');
    if (btn.dataset.feature === 'social') { view.style.display = 'block'; loadSocial(); }
    else { view.style.display = 'none'; }
  });
});
`;
