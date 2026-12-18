// Раздел «Видео» (Instagram + YouTube): одна чистая карточка без шума,
// иконки площадок вместо повторов текста и простое пакетное планирование по датам.
export const SOCIAL_VIEW_HTML = String.raw`
<div id="social-view" style="display:none;">
  <style>
    #social-view{color:#17191e}
    #social-view [hidden],#threads-view [hidden],.sc-modal [hidden]{display:none!important}
    #social-view .sc-panel{background:#fff;border-radius:20px;overflow:hidden}
    #social-view .sc-alert-bar{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 18px;background:#fff5e2;color:#b26804;font-size:12.5px;font-weight:580;border-bottom:1px solid #f7e4be}
    #social-view .sc-alert-bar.bad{background:#fdece8;color:#c9351e;border-bottom-color:#f9d5cc}
    #social-view .sc-alert-bar button{border:0;border-radius:8px;padding:4px 10px;background:#fff;color:inherit;font-size:12px;font-weight:620;cursor:pointer}
    #social-view .sc-bar{padding:13px 18px;border-bottom:1px solid #edf0f4;display:flex;align-items:center;gap:10px;flex-wrap:wrap}
    #social-view .sc-bar-right{margin-left:auto;display:flex;align-items:center;gap:8px;flex-wrap:wrap}
    #social-view .sc-tabs{display:inline-flex;gap:2px;background:#eff1f5;padding:3px;border-radius:10px}
    #social-view .sc-tab{border:0;border-radius:8px;padding:5.5px 12px;background:transparent;color:#555e6e;font-size:12px;font-weight:590;cursor:pointer;display:inline-flex;align-items:center;gap:5px;white-space:nowrap}
    #social-view .sc-tab:hover{color:#17191e}
    #social-view .sc-tab.active{background:#fff;color:#17191e;font-weight:640}
    #social-view .sc-tab span{opacity:.58;font-size:11px;font-variant-numeric:tabular-nums}
    #social-view .sc-tab[data-filter="failed"] span.has-err{opacity:1;color:#dc3e26;font-weight:700}
    #social-view #sc-folder-filter{height:34px;min-height:34px;padding:0 11px;border:0;border-radius:10px;background:#eff1f5;font-size:12.5px;font-weight:560;color:#17191e;max-width:210px;cursor:pointer}
    #social-view #sc-search{height:34px;min-height:34px;width:168px;max-width:100%;padding:0 11px;border:0;border-radius:10px;background:#eff1f5;font-size:12.5px;transition:width .16s ease}
    #social-view #sc-search:focus{width:210px;background:#e9eff8;outline:none}
    #social-view .sc-view-seg{display:inline-flex;gap:2px;background:#eff1f5;padding:3px;border-radius:10px}
    #social-view .sc-view-seg button{border:0;border-radius:7px;width:28px;height:28px;background:none;color:#828a99;cursor:pointer;display:grid;place-items:center;font-size:13px}
    #social-view .sc-view-seg button.active{background:#fff;color:#17191e}
    #social-view .sc-gear-btn{position:relative;width:34px;height:34px;min-height:34px;padding:0;border:0;border-radius:10px;background:#eff1f5;color:#555e6e;display:grid;place-items:center;cursor:pointer;flex-shrink:0}
    #social-view .sc-gear-btn:hover{background:#e6e9f0;color:#17191e}
    #social-view .sc-gear-dot{position:absolute;top:6px;right:6px;width:6.5px;height:6.5px;border-radius:50%;background:#dc3e26;display:none}
    #social-view .sc-gear-btn.warn .sc-gear-dot{display:block;background:#d9820b}
    #social-view .sc-gear-btn.bad .sc-gear-dot{display:block;background:#dc3e26}

    /* Quiet selection & batch-plan subbar */
    #social-view .sc-subbar{padding:8px 18px;border-bottom:1px solid #edf0f4;background:#fafbfd;display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap}
    #social-view .sc-sel-all{display:inline-flex;align-items:center;gap:8px;font-size:12.5px;font-weight:580;color:#555e6e;cursor:pointer;user-select:none}
    #social-view .sc-sel-all:hover{color:#17191e}
    #social-view .sc-sel-all input{width:15px;height:15px;margin:0;cursor:pointer}
    #social-view .sc-sub-right{display:flex;align-items:center;gap:8px}
    #social-view .sc-plan-btn{border:0;border-radius:9px;padding:5.5px 12px;min-height:30px;background:#ebf3ff;color:#0574f8;font-size:12px;font-weight:620;cursor:pointer;display:inline-flex;align-items:center;gap:6px;white-space:nowrap}
    #social-view .sc-plan-btn:hover:not(:disabled){background:#dceaff}
    #social-view .sc-plan-btn:disabled{opacity:.42;cursor:default}
    #social-view #sc-folder-note{padding:8px 18px;border-bottom:1px solid #edf0f4;font-size:12px;color:#828a99;background:#fafbfd}

    /* Ultra-clean Video List */
    #social-view .sc-list{display:flex;flex-direction:column}
    #social-view .sc-row{display:grid;grid-template-columns:20px 96px minmax(0,1fr) 74px 124px;align-items:center;gap:14px;padding:11px 18px;border-bottom:1px solid #edf0f4;cursor:pointer;transition:background .1s;background:#fff}
    #social-view .sc-row:last-child{border-bottom:0}
    #social-view .sc-row:hover{background:#f8fafd}
    #social-view .sc-row.sel{background:#ebf3ff}
    #social-view .sc-row.pub{opacity:.72}
    #social-view .sc-row.pub:hover{opacity:1}
    #social-view .sc-pick{width:15px;height:15px;margin:0;cursor:pointer}
    #social-view .sc-poster-slot{width:96px;display:flex;align-items:center;justify-content:center;flex-shrink:0}
    #social-view .sc-poster{position:relative;display:block;width:44px;aspect-ratio:9/16;border-radius:9px;overflow:hidden;background:#17191e;border:0;padding:0;cursor:pointer;flex-shrink:0}
    #social-view .sc-poster.landscape{width:96px;aspect-ratio:16/9}
    #social-view .sc-poster img{width:100%;height:100%;object-fit:cover;display:block}
    #social-view .sc-poster.landscape img{object-fit:contain;background:#17191e}
    #social-view .sc-poster .sc-play{position:absolute;inset:0;margin:auto;width:22px;height:22px;border-radius:50%;background:rgba(255,255,255,.88);color:#17191e;display:grid;place-items:center;opacity:0;transition:opacity .12s}
    #social-view .sc-row:hover .sc-play,#social-view .sc-card:hover .sc-play{opacity:1}
    #social-view .sc-poster .sc-fmt-tag{position:absolute;right:4px;bottom:4px;padding:1px 4px;border-radius:4px;background:rgba(23,25,30,.72);color:#fff;font-size:9px;font-weight:650;line-height:1.2}
    #social-view .sc-copy{min-width:0}
    #social-view .sc-title{font-size:13.5px;font-weight:600;color:#17191e;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
    #social-view .sc-file{font-size:12px;color:#747d8c;margin-top:2px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
    #social-view .sc-err-line{font-size:11.5px;color:#dc3e26;margin-top:4px;display:flex;align-items:center;gap:8px;flex-wrap:wrap}

    /* Platform icon squircles (ZERO repeated "Instagram / YouTube" text!) */
    #social-view .sc-badges{display:inline-flex;align-items:center;gap:6px;justify-content:flex-end}
    #social-view .sc-sq{position:relative;width:32px;height:32px;border:0;border-radius:9px;padding:0;display:grid;place-items:center;cursor:pointer;transition:transform .1s,background .12s,opacity .12s}
    #social-view .sc-sq:hover:not(:disabled){transform:translateY(-1px)}
    #social-view .sc-sq:disabled{cursor:default}
    #social-view .sc-sq svg{width:15px;height:15px;display:block}
    #social-view .sc-sq.ig.on{background:#fceaf2}
    #social-view .sc-sq.yt.on{background:#fdeceb}
    #social-view .sc-sq.off{background:#f3f5f8}
    #social-view .sc-sq.off svg{filter:grayscale(1);opacity:.25}
    #social-view .sc-sq.off:hover:not(:disabled){background:#eaedf3}
    #social-view .sc-sq.off:hover:not(:disabled) svg{opacity:.5}
    #social-view .sc-sq.done{background:#eff1f5}
    #social-view .sc-sq.done svg{filter:grayscale(1);opacity:.55}
    #social-view .sc-sq.bad{background:#fde7e2}
    #social-view .sc-sq.bad::after{content:'';position:absolute;top:4px;right:4px;width:6px;height:6px;border-radius:50%;background:#dc3e26}
    #social-view .sc-sq.proc{background:#fff5e2}

    /* Single crisp date pill */
    #social-view .sc-date-col{display:flex;justify-content:flex-end;align-items:center}
    #social-view .sc-date-pill{display:inline-flex;align-items:center;padding:5px 10px;border-radius:99px;font-size:12px;font-weight:600;white-space:nowrap;font-variant-numeric:tabular-nums;background:#eff1f5;color:#6e7787}
    #social-view .sc-date-pill.sched{background:#ebf3ff;color:#0574f8}
    #social-view .sc-row.sel .sc-date-pill.sched{background:#fff}
    #social-view .sc-date-pill.done{background:#eff1f5;color:#828a99}
    #social-view .sc-date-pill.bad{background:#fdece8;color:#dc3e26}
    #social-view .sc-date-pill.proc{background:#fff5e2;color:#c47608}

    /* Grid View */
    #social-view .sc-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(176px,1fr));gap:14px;padding:16px 18px}
    #social-view .sc-card{background:#f7f8fa;border-radius:16px;padding:10px;display:flex;flex-direction:column;gap:8px;cursor:pointer;transition:background .12s;min-width:0}
    #social-view .sc-card:hover{background:#eff2f7}
    #social-view .sc-card.sel{background:#ebf3ff}
    #social-view .sc-card-media{position:relative;display:flex;justify-content:center;align-items:center;background:#17191e;border-radius:11px;overflow:hidden;aspect-ratio:4/5}
    #social-view .sc-card-media .sc-poster{width:100%;height:100%;border-radius:0;aspect-ratio:auto}
    #social-view .sc-card-media .sc-poster.landscape{width:100%;aspect-ratio:16/9}
    #social-view .sc-card-top{position:absolute;top:8px;left:8px;right:8px;display:flex;align-items:center;justify-content:space-between;pointer-events:none}
    #social-view .sc-card-top>*{pointer-events:auto}
    #social-view .sc-card-chk{width:24px;height:24px;border-radius:7px;background:rgba(255,255,255,.92);display:grid;place-items:center}
    #social-view .sc-card-badges{display:inline-flex;gap:4px;padding:3px;border-radius:9px;background:rgba(255,255,255,.92)}
    #social-view .sc-card-badges .sc-sq{width:24px;height:24px;border-radius:6px}
    #social-view .sc-card-badges .sc-sq svg{width:13px;height:13px}
    #social-view .sc-card-foot{display:flex;align-items:center;justify-content:space-between;gap:6px}
    #social-view .sc-card .sc-title{font-size:12.5px}
    #social-view .sc-card .sc-date-pill{padding:3.5px 8px;font-size:11px}

    #social-view .sc-more{display:block;width:calc(100% - 36px);margin:14px auto;text-align:center}
    #social-view .sc-empty{padding:52px 20px;text-align:center;color:#828a99;font-size:13px}
    #social-view .sc-retry{min-height:26px;padding:3px 9px;font-size:11.5px;display:inline-flex;align-items:center;gap:5px}

    /* Floating Bulk Bar (primary = Запланировать!) */
    .sc-bulk-float{position:fixed;left:50%;bottom:22px;transform:translateX(-50%);background:#17191e;color:#fff;padding:8px 10px 8px 16px;border-radius:15px;display:none;align-items:center;gap:7px;box-shadow:0 16px 42px rgba(23,25,30,.28);z-index:10005;max-width:calc(100vw - 24px);flex-wrap:wrap}
    .sc-bulk-float.open{display:flex}
    .sc-bulk-float .sc-count{font-size:12.5px;font-weight:650;margin-right:4px;white-space:nowrap}
    .sc-bulk-float .btn-action{background:rgba(255,255,255,.13);color:#fff;min-height:32px;padding:5px 11px;font-size:12.5px;display:inline-flex;align-items:center;gap:6px}
    .sc-bulk-float .btn-action:hover{background:rgba(255,255,255,.22);color:#fff}
    .sc-bulk-float .btn-action.btn-primary{background:#0574f8;font-weight:630}
    .sc-bulk-float .btn-action.btn-primary:hover{background:#0063db}
    .sc-bulk-float .btn-action.sc-danger{background:rgba(220,62,38,.28);color:#ffb5a6}

    /* Modals (shared with Threads & Publications) */
    .sc-modal-bg{position:fixed;inset:0;background:rgba(23,25,30,.36);display:flex;align-items:center;justify-content:center;z-index:10040;padding:16px;backdrop-filter:blur(2px)}
    .sc-modal{background:#fff;border-radius:22px;padding:22px 24px;width:480px;max-width:100%;max-height:90vh;overflow:auto;box-shadow:0 24px 64px rgba(23,25,30,.22);color:#17191e}
    .sc-modal.wide{width:min(820px,100%)}
    .sc-modal .sc-dialog-title{margin:0 0 14px;font-size:18px;font-weight:650;letter-spacing:-.02em}
    .sc-modal .sc-dialog-error{color:#dc3e26;font-size:12.5px;margin-top:10px}
    .sc-modal .sc-dialog-error:empty{display:none}
    .sc-modal .sc-modal-foot{display:flex;gap:8px;justify-content:flex-end;margin-top:18px;flex-wrap:wrap;align-items:center}
    .sc-modal .sc-preview-content{display:grid;grid-template-columns:210px minmax(0,1fr);gap:20px;align-items:start}
    .sc-modal .sc-preview-media{min-width:0}
    .sc-modal .sc-targets{display:flex;gap:8px;flex-wrap:wrap}
    .sc-modal .sc-target{display:inline-flex;align-items:center;gap:8px;padding:8px 13px;border:0;border-radius:10px;background:#eff1f5;color:#555e6e;font-size:13px;font-weight:580;cursor:pointer}
    .sc-modal .sc-target[data-on="1"]{background:#ebf3ff;color:#0574f8;font-weight:630}
    .sc-modal .sc-target-check{width:15px;height:15px;border-radius:50%;background:#fff;display:grid;place-items:center;font-size:10px;color:transparent}
    .sc-modal .sc-target[data-on="1"] .sc-target-check{background:#0574f8;color:#fff}

    /* Periodic Schedule Wizard UI (shared by Videos & Threads) */
    .sc-plan-grid{display:grid;grid-template-columns:1fr 124px;gap:10px}
    .sc-step-pills{display:flex;gap:6px;flex-wrap:wrap;align-items:center}
    .sc-step-pill{border:0;border-radius:9px;padding:7px 11px;background:#eff1f5;color:#555e6e;font-size:12.5px;font-weight:580;cursor:pointer}
    .sc-step-pill:hover{background:#e6e9f0;color:#17191e}
    .sc-step-pill.active{background:#17191e;color:#fff;font-weight:620}
    .sc-step-custom-row{display:flex;align-items:center;gap:7px;margin-top:8px;font-size:12px;color:#828a99}
    .sc-step-custom{width:62px!important;min-height:30px!important;height:30px;padding:0 8px!important;text-align:center;font-weight:620;font-size:12.5px!important}
    .sc-plan-preview{margin-top:14px;padding:10px 13px;border-radius:12px;background:#ebf3ff;color:#0574f8;font-size:12.5px;font-weight:600;display:flex;align-items:center;gap:8px}
    .sc-set-tabs{display:inline-flex;gap:2px;background:#eff1f5;padding:3px;border-radius:10px;margin-bottom:16px}
    .sc-set-tabs button{border:0;border-radius:8px;padding:6px 13px;background:none;color:#555e6e;font-size:12.5px;font-weight:590;cursor:pointer}
    .sc-set-tabs button.active{background:#fff;color:#17191e;font-weight:640}
    .sc-switch{position:relative;display:inline-flex;align-items:center;gap:9px;font-size:13px;font-weight:600;color:#17191e;cursor:pointer}
    .sc-switch input{position:absolute;left:0;top:0;width:36px;height:20px;margin:0;opacity:0;cursor:pointer}
    .sc-switch input:focus-visible+span{outline:2px solid #0574f8;outline-offset:2px}
    .sc-switch span{width:36px;height:20px;border-radius:99px;background:#d7dce6;position:relative;transition:background .15s;flex-shrink:0}
    .sc-switch span::after{content:'';position:absolute;top:2px;left:2px;width:16px;height:16px;border-radius:50%;background:#fff;transition:transform .15s}
    .sc-switch input:checked+span{background:#0574f8}
    .sc-switch input:checked+span::after{transform:translateX(16px)}
    .sc-conn-row{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:9px 12px;border-radius:11px;background:#f4f5f7;font-size:12.5px}
    .sc-conn-left{display:flex;align-items:center;gap:8px;font-weight:600}
    .sc-conn-st{font-size:11.5px;font-weight:600;color:#828a99}
    .sc-conn-st.ok{color:#15966b}
    .sc-conn-st.bad{color:#dc3e26}

    @media(max-width:760px){
      #social-view .sc-bar{padding:11px 14px;gap:8px}
      #social-view .sc-bar-right{width:100%}
      #social-view #sc-search,#social-view #sc-search:focus{flex:1;width:auto}
      #social-view #sc-folder-filter{max-width:100%;flex:1}
      #social-view .sc-subbar{padding:8px 14px}
      #social-view .sc-row{grid-template-columns:20px 72px minmax(0,1fr);gap:6px 10px;padding:12px 14px;align-items:start}
      #social-view .sc-pick{grid-column:1;grid-row:1;margin-top:4px}
      #social-view .sc-poster-slot{grid-column:2;grid-row:1/span 3;width:72px}
      #social-view .sc-poster.landscape{width:72px}
      #social-view .sc-copy{grid-column:3;grid-row:1}
      #social-view .sc-badges{grid-column:3;grid-row:2;justify-content:flex-start}
      #social-view .sc-date-col{grid-column:3;grid-row:3;justify-content:flex-start}
      .sc-modal .sc-preview-content{grid-template-columns:minmax(0,1fr)}
      .sc-modal .sc-preview-media{max-width:170px;margin:auto}
    }
  </style>

  <div class="sc-panel">
    <div id="sc-alert-bar" class="sc-alert-bar" hidden></div>
    <div class="sc-bar">
      <div class="sc-tabs" role="tablist" aria-label="Статус видео">
        <button type="button" class="sc-tab active" role="tab" aria-selected="true" data-filter="queued">В очереди <span id="sc-n-q">0</span></button>
        <button type="button" class="sc-tab" role="tab" aria-selected="false" data-filter="published">Опубликовано <span id="sc-n-p">0</span></button>
        <button type="button" class="sc-tab" role="tab" aria-selected="false" data-filter="failed">Ошибки <span id="sc-n-f">0</span></button>
      </div>
      <select id="sc-folder-filter" aria-label="Папка на Диске"><option value="">Все папки</option></select>
      <div class="sc-bar-right">
        <input type="search" id="sc-search" placeholder="Найти видео…" aria-label="Найти видео">
        <div class="sc-view-seg" role="group" aria-label="Вид списка">
          <button type="button" class="active" data-sc-view="list" title="Список" aria-label="Список">☰</button>
          <button type="button" data-sc-view="grid" title="Плитка" aria-label="Плитка">⊞</button>
        </div>
        <button type="button" class="sc-gear-btn" id="sc-settings-btn" title="Настройки автопостинга и подключений" aria-label="Настройки видео">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.85 1 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>
          <i class="sc-gear-dot"></i>
        </button>
        <button type="button" class="btn-action btn-primary" id="sc-sync">Забрать с Диска</button>
      </div>
    </div>

    <div class="sc-subbar" id="sc-subbar">
      <label class="sc-sel-all">
        <input type="checkbox" id="sc-select-all">
        <span id="sc-select-all-label">Выбрать все</span>
      </label>
      <div class="sc-sub-right">
        <button type="button" class="sc-plan-btn" id="sc-plan">Запланировать…</button>
      </div>
    </div>
    <div id="sc-folder-note" hidden>Чтобы обновить папки роликов, нажмите «Забрать с Диска».</div>
    <div id="sc-list" class="sc-list"></div>
    <button type="button" class="btn-action sc-more" id="sc-more" hidden>Показать ещё</button>
  </div>

  <div id="sc-bulk" class="sc-bulk-float"></div>
</div>
`;

export const SOCIAL_CLIENT_JS = String.raw`
// ────────────────────── Видео (Instagram + YouTube) ──────────────────────
var scState = { accounts: [], posts: [], settings: {}, log: [] };
var scFilter = 'queued', scSelected = {}, scBusy = {}, scLimit = 24, scLastPickIdx = -1;
var scQuery = '', scFolderFilter = '', scFolderLabel = '', scChecks = {}, scViewMode = 'list';
var scLoadId = 0, scThumbRevision = Date.now();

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
  setTimeout(function () { b.remove(); }, bad ? 6500 : 3000);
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
function scDateLabel(iso, dateOnly) {
  if (!iso) return '';
  var s = scMsk(iso);
  var d = new Date(s.slice(0, 10) + 'T12:00:00Z');
  var day = d.toLocaleDateString('ru-RU', { day: 'numeric', month: 'short', timeZone: 'Europe/Moscow' }).replace(/\.$/, '');
  return dateOnly ? day : (day + ', ' + s.slice(11));
}
function scStepLabel(step) {
  var n = Math.max(1, parseInt(step, 10) || 1);
  if (n === 1) return 'каждый день';
  if (n === 2) return 'через день';
  if (n === 7) return 'раз в неделю';
  return 'раз в ' + n + ' дн.';
}
window.scFormatPlanRange = function (count, dateStr, timeStr, step) {
  if (!dateStr || !count) return '';
  var n = Math.max(1, parseInt(step, 10) || 1);
  var start = new Date(dateStr + 'T12:00:00Z');
  if (isNaN(start.getTime())) return '';
  var end = new Date(start.getTime() + (count - 1) * n * 86400000);
  var fmt = function (dt) { return dt.toLocaleDateString('ru-RU', { day: 'numeric', month: 'short', timeZone: 'UTC' }).replace(/\.$/, ''); };
  var range = count === 1 ? fmt(start) : (fmt(start) + ' → ' + fmt(end));
  return range + ' · ' + (count === 1 ? '' : scStepLabel(n) + ' · ') + (timeStr || '19:00') + ' МСК';
};

function scThumbUrl(p) { return '/s/t/' + encodeURIComponent(p.streamToken) + '?v=' + scThumbRevision; }
function scAccount() { return (scState.accounts || [])[0] || null; }
function scTargetsOf(p) { return Array.isArray(p.targets) && p.targets.length ? p.targets : ['instagram', 'youtube']; }
function scCanEditTargets(p) { return ['queued', 'failed'].indexOf(p.status) !== -1 && p.instagramStatus !== 'processing' && p.youtubeStatus !== 'processing'; }
function scPrettyName(fileName) { return String(fileName || '').replace(/\.[^.]+$/, '').replace(/^\d+_/, '').replace(/[_-]+/g, ' '); }

var SC_ICONS = {
  play: '<svg viewBox="0 0 24 24" fill="currentColor" width="11" height="11"><path d="M8 5v14l11-7z"/></svg>',
  ig: (typeof BRAND_SVGS !== 'undefined' && BRAND_SVGS && BRAND_SVGS.instagram) ? BRAND_SVGS.instagram : '<svg viewBox="0 0 24 24" fill="none" stroke="#DF2B76" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="3.6"/><circle cx="17.5" cy="6.5" r="1.1" fill="#DF2B76" stroke="none"/></svg>',
  yt: (typeof BRAND_SVGS !== 'undefined' && BRAND_SVGS && BRAND_SVGS.youtube) ? BRAND_SVGS.youtube : '<svg viewBox="0 0 24 24" fill="#E52D27"><rect x="2" y="5" width="20" height="14" rx="4"/><polygon points="10,9 15.5,12 10,15" fill="#fff"/></svg>',
  cal: '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 10h18"/></svg>'
};

async function loadSocial(force) {
  var id = ++scLoadId;
  function accept(data) {
    if (id !== scLoadId) return;
    scState = data;
    scThumbRevision = Math.max(Date.now(), scThumbRevision + 1);
    scRenderHealth();
    scRenderList();
  }
  try {
    if (window.AdminData) await AdminData.load('/api/admin/social/state', { view: 'social-view', force: force === true, onData: accept });
    else accept(await scApi('state'));
  } catch (e) { if (id === scLoadId) scToast('Не загрузилось: ' + e.message, true); }
}

function scHealthState() {
  var s = scState.settings || {}, a = scAccount();
  var driveOk = !!(a && a.driveFolderId && s.driveMode !== 'none');
  var igOk = !!(a && a.hasInstagramToken && a.instagramAccountId);
  var ytOk = !!(s.youtubeReady || (a && a.hasYoutubeRefreshToken));
  var missing = (!driveOk ? ['Диск'] : []).concat(!igOk && !ytOk ? ['соцсети'] : []);
  var paused = !!(a && a.active === false);
  return { driveOk: driveOk, igOk: igOk, ytOk: ytOk, missing: missing, paused: paused };
}

function scRenderHealth() {
  var h = scHealthState();
  var gear = document.getElementById('sc-settings-btn');
  var bar = document.getElementById('sc-alert-bar');
  gear.classList.remove('warn', 'bad');
  if (h.missing.length) {
    gear.classList.add('bad');
    bar.className = 'sc-alert-bar bad';
    bar.innerHTML = '<span>Нужно подключить ' + scEsc(h.missing.join(' и ')) + '</span><button type="button" id="sc-alert-open">Настроить</button>';
    bar.hidden = false;
    bar.querySelector('#sc-alert-open').onclick = function () { scOpenSettingsModal('conn'); };
  } else if (h.paused) {
    gear.classList.add('warn');
    bar.className = 'sc-alert-bar';
    bar.innerHTML = '<span>Автопубликация видео на паузе</span><button type="button" id="sc-alert-resume">Включить</button>';
    bar.hidden = false;
    bar.querySelector('#sc-alert-resume').onclick = async function () {
      var a = scAccount(); if (!a) return;
      this.disabled = true;
      try {
        await scApi('accounts', { account: { id: a.id, postTime: a.postTime || '19:00', targets: scTargetsOf(a), active: true } });
        scToast('Автопубликация включена');
        await loadSocial(true);
      } catch (e) { scToast(e.message, true); this.disabled = false; }
    };
  } else {
    bar.hidden = true;
  }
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

function scBadgeHtml(p, plat) {
  var targets = scTargetsOf(p);
  var isOn = targets.indexOf(plat) !== -1;
  var st = plat === 'instagram' ? p.instagramStatus : p.youtubeStatus;
  var name = plat === 'instagram' ? 'Instagram' : 'YouTube';
  var ico = plat === 'instagram' ? SC_ICONS.ig : SC_ICONS.yt;
  var cls = 'sc-sq ' + (plat === 'instagram' ? 'ig' : 'yt');
  var statusTxt = !isOn ? 'выключено' : st === 'published' ? 'опубликовано' : st === 'failed' ? 'ошибка' : st === 'processing' ? 'публикуется' : 'в очереди';
  if (!isOn) cls += ' off';
  else if (st === 'published') cls += ' done';
  else if (st === 'failed') cls += ' bad';
  else if (st === 'processing') cls += ' proc';
  else cls += ' on';
  var canToggle = scCanEditTargets(p) && st !== 'published' && st !== 'processing';
  var tip = name + ': ' + statusTxt + (canToggle ? (isOn ? ' (нажмите, чтобы выключить)' : ' (нажмите, чтобы включить)') : '');
  return '<button type="button" class="' + cls + '" data-sc-toggle="' + plat + '" data-sc-id="' + scEsc(p.id) + '" aria-label="' + scEsc(tip) + '" title="' + scEsc(tip) + '" aria-pressed="' + (isOn ? 'true' : 'false') + '"' + (canToggle ? '' : ' disabled') + '>' + ico + '</button>';
}

function scRetryButtons(p) {
  if (p.status !== 'failed') return '';
  var targets = scTargetsOf(p), out = [];
  if (targets.indexOf('instagram') !== -1 && p.instagramStatus !== 'published' && p.instagramStatus !== 'processing') {
    var uncertain = p.instagramNeedsReview && p.instagramReplacementAttempt && p.instagramReplacementAttempt.stage !== 'published';
    out.push('<button type="button" class="btn-action sc-retry" ' + (uncertain ? 'disabled' : 'onclick="scRetry(event, \'' + p.id + '\', \'instagram\')"') + '>'
      + SC_ICONS.ig + (uncertain ? 'Нужна проверка' : p.instagramNeedsReview ? 'Новая публикация' : 'Повторить') + '</button>');
  }
  if (targets.indexOf('youtube') !== -1 && p.youtubeStatus !== 'published' && p.youtubeStatus !== 'processing') {
    if (p.youtubeNeedsReview && p.youtubePermalink && /^https:\/\/(www\.)?youtube\.com\/(shorts\/|watch\?v=)[A-Za-z0-9_-]+$/.test(p.youtubePermalink.replace(/\/$/, ''))) {
      out.push('<a class="btn-action sc-retry" href="' + scEsc(p.youtubePermalink) + '" target="_blank" rel="noopener">' + SC_ICONS.yt + 'Проверить</a>');
      out.push('<button type="button" class="btn-action sc-retry" onclick="scRetry(event, \'' + p.id + '\', \'youtube\')">' + SC_ICONS.yt + 'Новая публикация</button>');
    } else out.push('<button type="button" class="btn-action sc-retry" onclick="scRetry(event, \'' + p.id + '\', \'youtube\')">' + SC_ICONS.yt + 'Повторить</button>');
  }
  return out.join('');
}

window.scRetry = async function (ev, id, platform) {
  ev.stopPropagation();
  var p = (scState.posts || []).find(function (x) { return x.id === id; });
  if (!p) return;
  var replaceYoutube = platform === 'youtube' && p.youtubeNeedsReview && p.youtubeVideoId;
  var replaceInstagram = platform === 'instagram' && p.instagramNeedsReview;
  if (replaceYoutube && !confirm('Проверить прежний ролик YouTube и создать новый, только если он недоступен?')) return;
  if (replaceInstagram && !confirm('Создать новую запись Instagram? YouTube повторно публиковаться не будет.')) return;
  var key = 'retry:' + id + ':' + platform; if (scBusy[key]) return; scBusy[key] = true;
  try {
    var path = replaceYoutube ? 'posts/replace-youtube' : replaceInstagram ? 'posts/replace-instagram' : 'posts/publish-platform';
    var res = await scApi(path, (replaceYoutube || replaceInstagram) ? { id: id, confirmReplacement: true } : { id: id, platform: platform });
    if (res.ok === false) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message || 'Повтор запущен');
    await loadSocial(true);
  } catch (e) { scToast('Повтор не запущен: ' + e.message, true); }
  finally { delete scBusy[key]; }
};

async function scQuickTogglePlatform(id, plat) {
  var p = (scState.posts || []).find(function (x) { return x.id === id; });
  if (!p || !scCanEditTargets(p)) return;
  var cur = scTargetsOf(p).slice();
  var idx = cur.indexOf(plat);
  if (idx !== -1) {
    if (cur.length <= 1) { scToast('Нужна хотя бы одна соцсеть', true); return; }
    cur.splice(idx, 1);
  } else {
    cur.push(plat);
  }
  cur = ['instagram', 'youtube'].filter(function (x) { return cur.indexOf(x) !== -1; });
  p.targets = cur;
  scRenderList();
  try {
    await scApi('posts/update', { id: id, targets: cur });
    scToast((plat === 'instagram' ? 'Instagram' : 'YouTube') + (idx !== -1 ? ' выключен' : ' включён'));
  } catch (e) {
    scToast('Не сохранилось: ' + e.message, true);
    await loadSocial(true);
  }
}

function scRenderList() {
  scRenderFolders();
  var scoped = (scState.posts || []).filter(scMatchesFolder);
  var failCnt = scoped.filter(function (p) { return p.status === 'failed'; }).length;
  document.getElementById('sc-n-q').textContent = scoped.filter(function (p) { return p.status === 'queued' || p.status === 'processing'; }).length;
  document.getElementById('sc-n-p').textContent = scoped.filter(function (p) { return p.status === 'published'; }).length;
  var fEl = document.getElementById('sc-n-f');
  fEl.textContent = failCnt;
  fEl.classList.toggle('has-err', failCnt > 0);

  var planPosts = scPlanPosts();
  var planBtn = document.getElementById('sc-plan');
  planBtn.disabled = !planPosts.length;
  planBtn.textContent = planPosts.length ? ('Запланировать · ' + planPosts.length) : 'Запланировать';
  planBtn.hidden = scFilter !== 'queued';

  var list = scPosts();
  var visibleIds = {};
  list.forEach(function (p) { visibleIds[p.id] = true; });
  Object.keys(scSelected).forEach(function (k) { if (!visibleIds[k]) delete scSelected[k]; });

  var box = document.getElementById('sc-list');
  var more = document.getElementById('sc-more');
  var sub = document.getElementById('sc-subbar');
  var selAll = document.getElementById('sc-select-all');
  var selLbl = document.getElementById('sc-select-all-label');

  sub.style.display = list.length ? 'flex' : 'none';
  selAll.checked = list.length > 0 && list.every(function (p) { return !!scSelected[p.id]; });
  selLbl.textContent = 'Выбрать все · ' + list.length;

  if (!list.length) {
    box.className = 'sc-list';
    box.innerHTML = '<div class="sc-empty">' + (scQuery || scFolderFilter ? 'Видео не найдены' : scFilter === 'queued' ? 'В очереди пусто — нажмите «Забрать с Диска»' : 'Пока пусто') + '</div>';
    more.hidden = true;
    scRenderBulk();
    return;
  }

  var shown = list.slice(0, scLimit);
  more.hidden = list.length <= shown.length;
  if (!more.hidden) more.textContent = 'Показать ещё (' + (list.length - shown.length) + ')';

  box.className = scViewMode === 'grid' ? 'sc-grid' : 'sc-list';
  box.innerHTML = shown.map(function (p, idx) {
    var sel = !!scSelected[p.id];
    var landscape = p.youtubeFormat === 'video' && scTargetsOf(p).indexOf('youtube') !== -1;
    var title = p.title || scPrettyName(p.fileName);
    var pillCls = p.status === 'published' ? 'done' : p.status === 'failed' ? 'bad' : p.status === 'processing' ? 'proc' : p.scheduledAt ? 'sched' : '';
    var pillTxt = p.status === 'published' ? (p.publishedAt ? scDateLabel(p.publishedAt, true) : 'Опубликовано')
      : p.status === 'failed' ? 'Ошибка'
      : p.status === 'processing' ? 'Публикуется…'
      : p.scheduledAt ? scDateLabel(p.scheduledAt, false) : 'Без даты';
    var badges = scBadgeHtml(p, 'instagram') + scBadgeHtml(p, 'youtube');
    var fmtTag = landscape ? '<span class="sc-fmt-tag">16:9</span>' : '';

    if (scViewMode === 'grid') {
      return '<article class="sc-card' + (sel ? ' sel' : '') + '" data-post="' + scEsc(p.id) + '" data-idx="' + idx + '">'
        + '<div class="sc-card-media">'
        + '<button type="button" class="sc-poster' + (landscape ? ' landscape' : '') + '" data-open="' + scEsc(p.id) + '" aria-label="Открыть">'
        + '<img src="' + scThumbUrl(p) + '" loading="lazy" alt="" onerror="this.style.visibility=\'hidden\'">'
        + '<span class="sc-play">' + SC_ICONS.play + '</span>' + fmtTag + '</button>'
        + '<div class="sc-card-top"><label class="sc-card-chk" onclick="event.stopPropagation()"><input type="checkbox" class="sc-pick" data-pick="' + scEsc(p.id) + '" data-idx="' + idx + '"' + (sel ? ' checked' : '') + '></label>'
        + '<div class="sc-card-badges" onclick="event.stopPropagation()">' + badges + '</div></div></div>'
        + '<div class="sc-title">' + scEsc(title) + '</div>'
        + '<div class="sc-card-foot"><span class="sc-date-pill ' + pillCls + '">' + scEsc(pillTxt) + '</span></div>'
        + '</article>';
    }

    var errLine = (p.error || p.status === 'failed')
      ? '<div class="sc-err-line" onclick="event.stopPropagation()">' + (p.error ? '<span>' + scEsc(p.error) + '</span>' : '') + scRetryButtons(p) + '</div>'
      : '';

    return '<article class="sc-row' + (sel ? ' sel' : '') + (p.status === 'published' ? ' pub' : '') + '" data-post="' + scEsc(p.id) + '" data-idx="' + idx + '">'
      + '<input type="checkbox" class="sc-pick" data-pick="' + scEsc(p.id) + '" data-idx="' + idx + '"' + (sel ? ' checked' : '') + ' onclick="event.stopPropagation()">'
      + '<div class="sc-poster-slot"><button type="button" class="sc-poster' + (landscape ? ' landscape' : '') + '" data-open="' + scEsc(p.id) + '" aria-label="Открыть видео">'
      + '<img src="' + scThumbUrl(p) + '" loading="lazy" alt="" onerror="this.style.visibility=\'hidden\'">'
      + '<span class="sc-play">' + SC_ICONS.play + '</span>' + fmtTag + '</button></div>'
      + '<div class="sc-copy"><div class="sc-title">' + scEsc(title) + '</div><div class="sc-file">' + scEsc(p.fileName) + '</div>' + errLine + '</div>'
      + '<div class="sc-badges" onclick="event.stopPropagation()">' + badges + '</div>'
      + '<div class="sc-date-col"><span class="sc-date-pill ' + pillCls + '">' + scEsc(pillTxt) + '</span></div>'
      + '</article>';
  }).join('');

  box.querySelectorAll('[data-pick]').forEach(function (cb) {
    cb.onclick = function (e) {
      e.stopPropagation();
      var idx = Number(cb.dataset.idx);
      if (e.shiftKey && scLastPickIdx >= 0 && scLastPickIdx !== idx) {
        var lo = Math.min(scLastPickIdx, idx), hi = Math.max(scLastPickIdx, idx);
        for (var i = lo; i <= hi; i++) if (shown[i]) scSelected[shown[i].id] = cb.checked;
        scRenderList();
      } else {
        scSelected[cb.dataset.pick] = cb.checked;
        cb.closest('[data-post]').classList.toggle('sel', cb.checked);
        scRenderBulk();
        selAll.checked = list.length > 0 && list.every(function (p) { return !!scSelected[p.id]; });
      }
      scLastPickIdx = idx;
    };
  });
  box.querySelectorAll('[data-sc-toggle]').forEach(function (btn) {
    btn.onclick = function (e) {
      e.stopPropagation();
      scQuickTogglePlatform(btn.dataset.scId, btn.dataset.scToggle);
    };
  });
  box.querySelectorAll('[data-post]').forEach(function (row) {
    row.onclick = function () { scPreview(row.dataset.post); };
  });
  box.querySelectorAll('[data-open]').forEach(function (btn) {
    btn.onclick = function (e) { e.stopPropagation(); scPreview(btn.dataset.open); };
  });
  scRenderBulk();
}

function scPicked() { return Object.keys(scSelected).filter(function (k) { return scSelected[k]; }); }
function scRenderBulk() {
  var ids = scPicked();
  var bar = document.getElementById('sc-bulk');
  if (!ids.length) { bar.classList.remove('open'); return; }
  var pub = scFilter === 'published';
  bar.innerHTML = '<span class="sc-count">Выбрано: ' + ids.length + '</span>'
    + (pub ? '<button type="button" class="btn-action btn-primary" onclick="scBulk(\'requeue\')">Вернуть в очередь</button>'
      : '<button type="button" class="btn-action btn-primary" id="sc-bulk-schedule" onclick="scBulkDate()">' + SC_ICONS.cal + 'Запланировать</button>'
        + '<button type="button" class="btn-action" id="sc-bulk-targets" onclick="scBulkTargets()">Площадки</button>'
        + '<button type="button" class="btn-action" onclick="scBulk(\'unschedule\')">Снять даты</button>'
        + '<button type="button" class="btn-action" onclick="scBulkPublishNow()">Выложить сейчас</button>')
    + '<button type="button" class="btn-action sc-danger" onclick="scBulk(\'delete\')">Удалить</button>'
    + '<button type="button" class="btn-action" onclick="scSelectAll(false)" aria-label="Снять выбор">×</button>';
  bar.classList.add('open');
}

window.scSelectAll = function (on) {
  scPosts().forEach(function (p) { if (on) scSelected[p.id] = true; else delete scSelected[p.id]; });
  scLastPickIdx = -1;
  scRenderList();
};

/* Shared Modal Helper (backwards-compatible with 2 args, optional 3rd opts object) */
function scModal(innerHtml, onSave, opts) {
  var o = opts || {};
  var prev = document.activeElement;
  var bg = document.createElement('div');
  bg.className = 'sc-modal-bg';
  bg.innerHTML = '<div class="sc-modal' + (o.wide ? ' wide' : '') + '" role="dialog" aria-modal="true">' + innerHtml
    + '<div class="sc-dialog-error" role="alert"></div>'
    + '<div class="sc-modal-foot">' + (o.extraFoot || '')
    + '<button type="button" class="btn-action" data-cancel>' + scEsc(o.cancelLabel || 'Отмена') + '</button>'
    + (o.hideOk ? '' : '<button type="button" class="btn-action btn-primary" data-ok>' + scEsc(o.okLabel || 'Сохранить') + '</button>')
    + '</div></div>';
  function close() { document.removeEventListener('keydown', onKey); bg.remove(); if (prev && prev.focus) prev.focus(); }
  function onKey(e) { if (e.key === 'Escape') close(); }
  bg.onclick = function (e) { if (e.target === bg) close(); };
  bg.querySelector('[data-cancel]').onclick = close;
  var okBtn = bg.querySelector('[data-ok]');
  if (okBtn) okBtn.onclick = async function () {
    okBtn.disabled = true;
    bg.querySelector('.sc-dialog-error').textContent = '';
    try { await onSave(bg); close(); }
    catch (e) { bg.querySelector('.sc-dialog-error').textContent = e.message; okBtn.disabled = false; }
  };
  document.addEventListener('keydown', onKey);
  document.body.appendChild(bg);
  var focusable = bg.querySelector('input:not([disabled]):not([type=hidden]),textarea:not([disabled]),select:not([disabled]),button:not([disabled])');
  if (focusable) focusable.focus();
  return bg;
}

function scTargetFields(targets, disabled) {
  var dis = disabled ? ' disabled' : '';
  return '<div class="sc-targets">'
    + '<button type="button" class="sc-target" data-target="instagram" data-on="' + (targets.indexOf('instagram') !== -1 ? '1' : '0') + '" aria-pressed="' + (targets.indexOf('instagram') !== -1 ? 'true' : 'false') + '"' + dis + '>' + SC_ICONS.ig + 'Instagram<span class="sc-target-check">✓</span></button>'
    + '<button type="button" class="sc-target" data-target="youtube" data-on="' + (targets.indexOf('youtube') !== -1 ? '1' : '0') + '" aria-pressed="' + (targets.indexOf('youtube') !== -1 ? 'true' : 'false') + '"' + dis + '>' + SC_ICONS.yt + 'YouTube<span class="sc-target-check">✓</span></button></div>';
}
function scBindTargets(box, onChange) {
  box.querySelectorAll('[data-target]').forEach(function (btn) {
    btn.onclick = function () {
      var on = this.dataset.on !== '1';
      this.dataset.on = on ? '1' : '0';
      this.setAttribute('aria-pressed', on ? 'true' : 'false');
      if (onChange) onChange();
    };
  });
}
function scReadTargets(box) { return Array.from(box.querySelectorAll('[data-target][data-on="1"]')).map(function (b) { return b.dataset.target; }); }

/* Periodic Schedule Wizard (used for BOTH Videos and Threads!) */
window.scOpenPlanWizard = function (cfg) {
  var count = cfg.count || 0;
  var tomorrow = new Date(Date.now() + 3 * 3600000 + 86400000).toISOString().slice(0, 10);
  var defaultTime = cfg.time || '19:00';
  var bg = scModal(
    '<h3 class="sc-dialog-title">' + scEsc(cfg.title) + '</h3>'
    + (cfg.subtitle ? '<div class="sc-hint" style="margin:-8px 0 14px;">' + scEsc(cfg.subtitle) + '</div>' : '')
    + '<div class="sc-plan-grid">'
    + '<div class="form-group"><label class="form-label" for="sc-m-date">Начать с</label><input type="date" id="sc-m-date" class="sc-input" value="' + tomorrow + '"></div>'
    + '<div class="form-group"><label class="form-label" for="sc-m-time">Время · МСК</label><input type="time" id="sc-m-time" class="sc-input" value="' + scEsc(defaultTime) + '"></div></div>'
    + '<div class="form-group" style="margin-top:14px;"><label class="form-label">Периодичность</label>'
    + '<div class="sc-step-pills" id="sc-step-pills">'
    + '<button type="button" class="sc-step-pill active" data-step="1">Каждый день</button>'
    + '<button type="button" class="sc-step-pill" data-step="2">Через день</button>'
    + '<button type="button" class="sc-step-pill" data-step="3">Раз в 3 дня</button>'
    + '<button type="button" class="sc-step-pill" data-step="7">Раз в неделю</button>'
    + '</div>'
    + '<label class="sc-step-custom-row"><span>Свой шаг: каждые</span><input type="number" id="sc-m-every" class="sc-input sc-step-custom" min="1" max="30" value="1" aria-label="Шаг в днях"><span>дн.</span></label>'
    + '</div>'
    + '<div class="sc-plan-preview" id="sc-plan-prev"></div>',
    async function (box) {
      var d = box.querySelector('#sc-m-date').value;
      var t = box.querySelector('#sc-m-time').value;
      var step = Math.max(1, parseInt(box.querySelector('#sc-m-every').value, 10) || 1);
      if (!d || !t) throw new Error('Укажите дату и время');
      await cfg.onApply({ startAt: d + 'T' + t, everyDays: step });
    },
    { okLabel: 'Запланировать' }
  );
  var dEl = bg.querySelector('#sc-m-date'), tEl = bg.querySelector('#sc-m-time'), eEl = bg.querySelector('#sc-m-every'), prevEl = bg.querySelector('#sc-plan-prev');
  function syncPreview() {
    var step = Math.max(1, parseInt(eEl.value, 10) || 1);
    bg.querySelectorAll('#sc-step-pills [data-step]').forEach(function (b) { b.classList.toggle('active', Number(b.dataset.step) === step); });
    prevEl.textContent = scFormatPlanRange(count, dEl.value, tEl.value, step);
  }
  bg.querySelectorAll('#sc-step-pills [data-step]').forEach(function (b) {
    b.onclick = function () { eEl.value = b.dataset.step; syncPreview(); };
  });
  dEl.oninput = syncPreview; tEl.oninput = syncPreview; eEl.oninput = syncPreview;
  syncPreview();
  return bg;
};

window.scBulk = async function (action) {
  var ids = scPicked(); if (!ids.length) return;
  if (action === 'delete' && !confirm('Удалить ' + ids.length + ' видео из списка?')) return;
  try {
    await scApi('posts/bulk', { ids: ids, action: action });
  } catch (error) {
    scToast('Действие не выполнено: ' + error.message, true);
    return;
  }
  scSelected = {}; scToast('Готово'); await loadSocial(true);
};

window.scBulkPublishNow = async function () {
  var ids = scPicked(); if (!ids.length) return;
  if (!confirm('Выложить ' + ids.length + ' видео прямо сейчас, не дожидаясь расписания?')) return;
  var started = 0;
  for (var i = 0; i < ids.length; i++) {
    try {
      var res = await scApi('posts/publish', { id: ids[i] });
      if (res.ok !== false) started++;
    } catch (e) { scToast(e.message, true); break; }
  }
  scSelected = {};
  if (started) scToast('Публикация запущена: ' + started);
  await loadSocial(true);
};

window.scBulkDate = function (customIds) {
  var ids = Array.isArray(customIds) ? customIds : scPicked();
  if (!ids.length) return;
  var a = scAccount();
  var subtitle = (scFolderFilter ? ('Папка: ' + scFolderLabel) : '') + (scQuery ? ((scFolderFilter ? ' · ' : '') + 'Поиск: «' + scQuery + '»') : '');
  window.scOpenPlanWizard({
    count: ids.length,
    title: 'Запланировать ' + ids.length + ' видео',
    subtitle: subtitle,
    time: (a && a.postTime) || '19:00',
    onApply: async function (plan) {
      var res = await scApi('posts/bulk', { ids: ids, action: 'schedule', startAt: plan.startAt, everyDays: plan.everyDays });
      scSelected = {};
      scToast('Запланировано видео: ' + (res.changed || ids.length));
      await loadSocial(true);
    }
  });
};

window.scBulkTargets = function () {
  var ids = scPicked(); if (!ids.length) return;
  var posts = (scState.posts || []).filter(function (p) { return ids.indexOf(p.id) !== -1; });
  var common = ['instagram', 'youtube'].filter(function (t) { return posts.every(function (p) { return scTargetsOf(p).indexOf(t) !== -1; }); });
  var bg = scModal(
    '<h3 class="sc-dialog-title">Площадки для ' + ids.length + ' видео</h3>'
    + scTargetFields(common.length ? common : ['instagram', 'youtube'], false),
    async function (box) {
      var targets = scReadTargets(box);
      if (!targets.length) throw new Error('Выберите хотя бы одну соцсеть');
      await scApi('posts/bulk', { ids: ids, action: 'targets', targets: targets });
      scSelected = {}; scToast('Площадки обновлены'); await loadSocial(true);
    }
  );
  scBindTargets(bg);
};

/* Clean Video Editor Modal */
window.scPreview = function (id) {
  var p = (scState.posts || []).find(function (x) { return x.id === id; }); if (!p) return;
  var when = p.scheduledAt ? scMsk(p.scheduledAt).replace(' ', 'T') : '';
  var editable = scCanEditTargets(p);
  var formatEditable = editable && p.youtubeStatus !== 'published' && !p.youtubeVideoId && !p.youtubeNeedsReview;
  var regularVideo = p.youtubeFormat === 'video';
  var links = '';
  if (p.instagramPermalink) links += '<a class="btn-action" href="' + scEsc(p.instagramPermalink) + '" target="_blank" rel="noopener">Instagram ↗</a> ';
  if (p.youtubePermalink) links += '<a class="btn-action" href="' + scEsc(p.youtubePermalink) + '" target="_blank" rel="noopener">YouTube ↗</a>';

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
    await scApi('posts/update', patch);
    await loadSocial(true);
  };

  var bg = scModal('<div class="sc-preview-content"><div class="sc-preview-media">'
    + '<video src="/s/v/' + scEsc(p.streamToken) + '" poster="' + scEsc(scThumbUrl(p)) + '" controls playsinline preload="none" style="width:100%;aspect-ratio:' + (regularVideo ? '16/9' : '9/16') + ';background:#17191E;border-radius:12px;object-fit:contain;"></video>'
    + (links ? '<div style="margin-top:10px;display:flex;gap:6px;flex-wrap:wrap;">' + links + '</div>' : '')
    + '</div><div>'
    + '<h3 class="sc-dialog-title">' + scEsc(p.title || scPrettyName(p.fileName)) + '</h3>'
    + '<div class="form-group"><label class="form-label">Площадки</label>' + scTargetFields(scTargetsOf(p), !editable) + '</div>'
    + '<div class="form-group sc-youtube-format" style="margin-top:10px;" hidden><label class="form-label" for="sc-m-youtube-format">Формат YouTube</label>'
    + '<select id="sc-m-youtube-format" class="sc-input"' + (formatEditable ? '' : ' disabled') + '><option value="shorts">Shorts (9:16)</option><option value="video"' + (regularVideo ? ' selected' : '') + '>Обычное видео (16:9)</option></select></div>'
    + '<div class="form-group" style="margin-top:12px;"><label class="form-label" for="sc-m-title">Заголовок YouTube</label><input id="sc-m-title" class="sc-input" value="' + scEsc(p.title || '') + '"></div>'
    + '<div class="form-group" style="margin-top:10px;"><label class="form-label" for="sc-m-cap2">Описание</label><textarea id="sc-m-cap2" class="sc-input" style="min-height:92px">' + scEsc(p.caption || '') + '</textarea></div>'
    + '<div class="form-group" style="margin-top:10px;"><label class="form-label" for="sc-m-tags">Теги YouTube</label><input id="sc-m-tags" class="sc-input" value="' + scEsc(p.youtubeTags || '') + '"></div>'
    + '<div class="form-group" style="margin-top:10px;"><label class="form-label" for="sc-m-when">Дата и время · МСК</label><input type="datetime-local" id="sc-m-when" class="sc-input" value="' + when + '"' + (!editable ? ' disabled' : '') + '></div>'
    + '</div></div>',
    async function (box) { await save(box); scToast('Сохранено'); },
    { wide: true, extraFoot: editable ? '<button type="button" class="btn-action" id="sc-preview-publish" style="margin-right:auto;">' + (p.status === 'failed' ? 'Повторить сейчас' : 'Выложить сейчас') + '</button>' : '' }
  );

  var formatField = bg.querySelector('.sc-youtube-format');
  function updateFormatVisibility() { formatField.hidden = scReadTargets(bg).indexOf('youtube') === -1 || !(formatEditable || p.youtubeFormat); }
  scBindTargets(bg, updateFormatVisibility);
  updateFormatVisibility();

  var pubBtn = bg.querySelector('#sc-preview-publish');
  if (pubBtn) pubBtn.onclick = async function () {
    this.disabled = true;
    try { await save(bg); await scPublishNow(id); }
    catch (e) { bg.querySelector('.sc-dialog-error').textContent = e.message; }
    finally { this.disabled = false; }
  };
};

window.scPublishNow = async function (id) {
  if (!confirm('Выложить видео прямо сейчас?')) return;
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

/* Clean Settings Modal (Autoposting defaults + Connections + Log) */
function scOpenSettingsModal(initialTab) {
  var a = scAccount() || {}, s = scState.settings || {}, h = scHealthState();
  var tab = initialTab === 'conn' ? 'conn' : 'auto';
  var log = (scState.log || []).slice(0, 15);
  var gIco = typeof BRAND_SVGS !== 'undefined' ? (BRAND_SVGS.google || '') : '';
  var bg = scModal(
    '<h3 class="sc-dialog-title">Настройки видео</h3>'
    + '<div class="sc-set-tabs" role="tablist">'
    + '<button type="button" class="' + (tab === 'auto' ? 'active' : '') + '" data-st-tab="auto">Автопостинг</button>'
    + '<button type="button" class="' + (tab === 'conn' ? 'active' : '') + '" data-st-tab="conn">Подключения и журнал</button>'
    + '</div>'
    + '<div id="sc-st-auto"' + (tab === 'auto' ? '' : ' hidden') + '>'
    + '<div class="form-group"><label class="sc-switch"><input type="checkbox" id="sc-active"' + (a.active !== false ? ' checked' : '') + '><span></span><b id="sc-active-label">' + (a.active !== false ? 'Автопубликация включена' : 'На паузе') + '</b></label></div>'
    + '<div class="form-group" style="margin-top:16px;"><label class="form-label">Площадки по умолчанию для новых видео</label>' + scTargetFields(scTargetsOf(a), false) + '</div>'
    + '<div class="form-group" style="margin-top:14px;"><label class="form-label" for="sc-time">Время по умолчанию · МСК</label><input type="time" id="sc-time" class="sc-input" value="' + scEsc(a.postTime || '19:00') + '" style="width:130px;"></div>'
    + '</div>'
    + '<div id="sc-st-conn"' + (tab === 'conn' ? '' : ' hidden') + '>'
    + '<div style="display:grid;gap:8px;margin-bottom:12px;">'
    + '<div class="sc-conn-row"><span class="sc-conn-left">' + gIco + 'Google Диск</span><span class="sc-conn-st ' + (h.driveOk ? 'ok' : 'bad') + '">' + (h.driveOk ? 'Подключён' : 'Не настроен') + '</span></div>'
    + '<div class="sc-conn-row"><span class="sc-conn-left">' + SC_ICONS.ig + 'Instagram</span><span class="sc-conn-st ' + (h.igOk ? 'ok' : 'bad') + '">' + (h.igOk ? 'Подключён' : 'Не настроен') + '</span></div>'
    + '<div class="sc-conn-row"><span class="sc-conn-left">' + SC_ICONS.yt + 'YouTube</span><span class="sc-conn-st ' + (h.ytOk ? 'ok' : 'bad') + '">' + (h.ytOk ? 'Подключён' : 'Не настроен') + '</span></div>'
    + '</div>'
    + '<div style="display:flex;align-items:center;gap:8px;margin-bottom:12px;"><button type="button" class="btn-action" id="sc-m-check">Проверить подключения</button></div>'
    + '<div id="sc-m-check-out" style="margin-bottom:12px;"></div>'
    + '<details style="margin-bottom:14px;"><summary style="font-size:12.5px;font-weight:600;color:#555e6e;cursor:pointer;padding:4px 0;">Ключи и папка Google Диска</summary>'
    + '<div style="display:grid;gap:10px;margin-top:10px;">'
    + '<div class="form-group"><label class="form-label">Папка Google Диска</label><input type="text" id="sc-folder" class="sc-input" value="' + scEsc(a.driveFolderId || '') + '" placeholder="ссылка на папку"></div>'
    + '<div class="form-group"><label class="form-label">Instagram токен</label><input type="password" id="sc-ig-token" class="sc-input" placeholder="' + (a.hasInstagramToken ? 'задан — пусто не меняет' : 'не задан') + '"></div>'
    + '<div class="form-group"><label class="form-label">Google Client ID</label><input type="text" id="sc-client-id" class="sc-input" value="' + scEsc(s.googleClientId || '') + '"></div>'
    + '<div class="form-group"><label class="form-label">Google Client Secret</label><input type="password" id="sc-client-secret" class="sc-input" placeholder="' + (s.hasGoogleClientSecret ? 'задан' : 'не задан') + '"></div>'
    + '<div class="form-group"><label class="form-label">Google Refresh Token</label><input type="password" id="sc-refresh-token" class="sc-input" placeholder="' + (s.hasGoogleRefreshToken ? 'задан' : 'не задан') + '"></div>'
    + '</div></details>'
    + '<details><summary style="font-size:12.5px;font-weight:600;color:#555e6e;cursor:pointer;padding:4px 0;">Журнал (' + log.length + ')</summary>'
    + '<div style="display:grid;gap:5px;margin-top:8px;font-size:12px;max-height:180px;overflow:auto;">'
    + (log.length ? log.map(function (e) {
      var c = e.level === 'error' ? '#dc3e26' : e.level === 'ok' ? '#15966b' : '#555e6e';
      return '<div style="display:flex;gap:8px;padding:4px 0;border-bottom:1px solid #edf0f4;"><span style="color:#828a99;white-space:nowrap;">' + scMskShort(e.ts) + '</span><span style="color:' + c + ';">' + scEsc(e.message) + '</span></div>';
    }).join('') : '<div style="color:#828a99;">Пока пусто</div>')
    + '</div></details>'
    + '</div>',
    async function (box) {
      var curTab = box.querySelector('[data-st-tab].active').dataset.stTab;
      if (curTab === 'auto') {
        if (!a.id) throw new Error('Сначала подключите папку Google Диска');
        var targets = scReadTargets(box);
        if (!targets.length) throw new Error('Выберите хотя бы одну соцсеть');
        var time = box.querySelector('#sc-time').value;
        if (!time) throw new Error('Укажите время');
        await scApi('accounts', { account: { id: a.id, postTime: time, targets: targets, active: box.querySelector('#sc-active').checked }, applyToQueued: true });
        scToast('Настройки сохранены');
      } else {
        var cid = box.querySelector('#sc-client-id').value, cs = box.querySelector('#sc-client-secret').value, rt = box.querySelector('#sc-refresh-token').value;
        var ig = box.querySelector('#sc-ig-token').value, folder = box.querySelector('#sc-folder').value;
        if (cid !== (s.googleClientId || '') || cs || rt) await scApi('settings', { googleClientId: cid, googleClientSecret: cs, googleRefreshToken: rt });
        if (ig || folder !== (a.driveFolderId || '')) await scApi('accounts', { account: { id: a.id, instagramToken: ig, driveFolderId: folder || a.driveFolderId || '' } });
        scToast('Подключения сохранены');
      }
      await loadSocial(true);
    }
  );
  scBindTargets(bg);
  bg.querySelector('#sc-active').onchange = function () {
    bg.querySelector('#sc-active-label').textContent = this.checked ? 'Автопубликация включена' : 'На паузе';
  };
  bg.querySelectorAll('[data-st-tab]').forEach(function (btn) {
    btn.onclick = function () {
      bg.querySelectorAll('[data-st-tab]').forEach(function (b) { b.classList.toggle('active', b === btn); });
      bg.querySelector('#sc-st-auto').hidden = btn.dataset.stTab !== 'auto';
      bg.querySelector('#sc-st-conn').hidden = btn.dataset.stTab !== 'conn';
    };
  });
  bg.querySelector('#sc-m-check').onclick = async function () {
    var out = bg.querySelector('#sc-m-check-out');
    out.innerHTML = '<span style="font-size:12px;color:#828a99;">Проверяю…</span>';
    try {
      var res = await scApi('check', {});
      out.innerHTML = (res.checks || []).map(function (c) {
        return '<div style="font-size:12px;padding:3px 0;color:' + (c.ok ? '#15966b' : '#dc3e26') + ';">' + (c.ok ? '✓ ' : '✕ ') + scEsc(c.name) + ' — <span style="color:#17191e;">' + scEsc(c.message) + '</span></div>';
      }).join('');
    } catch (e) { out.innerHTML = '<span style="font-size:12px;color:#dc3e26;">' + scEsc(e.message) + '</span>'; }
  };
}

document.getElementById('sc-settings-btn').onclick = function () { scOpenSettingsModal('auto'); };
document.getElementById('sc-select-all').onchange = function () { scSelectAll(this.checked); };
document.getElementById('sc-plan').onclick = function () {
  var ids = scPlanPosts().map(function (p) { return p.id; });
  if (!ids.length) { scToast('Очередь пуста'); return; }
  scBulkDate(ids);
};
document.getElementById('sc-search').oninput = function () { scQuery = this.value.trim().toLocaleLowerCase('ru'); scLimit = 24; scRenderList(); };
document.getElementById('sc-folder-filter').onchange = function () {
  scFolderFilter = this.value;
  scFolderLabel = this.selectedOptions[0].dataset.label || '';
  scSelected = {}; scLimit = 24; scLastPickIdx = -1; scRenderList();
};
document.getElementById('sc-more').onclick = function () { scLimit += 24; scRenderList(); };
document.getElementById('sc-sync').onclick = async function () {
  scToast('Смотрю папку на Диске…');
  try {
    var res = await scApi('sync', {});
    var added = (res.results || []).reduce(function (s, r) { return s + (r.added || 0); }, 0);
    var updatedFolders = (res.results || []).some(function (r) { return r.updatedFolders || r.folderCatalogChanged; });
    var bad = (res.results || []).filter(function (r) { return r.status === 'error'; });
    if (bad.length) scToast(bad[0].message, true);
    else scToast(added ? ('Добавлено видео: ' + added) : updatedFolders ? 'Список папок обновлён' : 'Новых видео нет');
    await loadSocial(true);
  } catch (e) { scToast('Ошибка: ' + e.message, true); }
};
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
    scFilter = tab.dataset.filter; scLimit = 24; scSelected = {}; scLastPickIdx = -1; scRenderList();
  };
});

VIEW_TITLES.social = 'Автопостинг';
document.querySelectorAll('.sidebar-menu .nav-item').forEach(function (btn) {
  btn.addEventListener('click', function () {
    var view = document.getElementById('social-view');
    if (btn.dataset.feature === 'social') { view.style.display = 'block'; loadSocial(); }
    else { view.style.display = 'none'; document.getElementById('sc-bulk').classList.remove('open'); }
  });
});
document.querySelectorAll('[data-pb-workspace]').forEach(function (btn) {
  btn.addEventListener('click', function () {
    if (btn.dataset.pbWorkspace !== 'videos') document.getElementById('sc-bulk').classList.remove('open');
  });
});
`;
