// Единый редакционный план: 2D-адаптивный календарь, очередь без даты,
// перетягивание дат и быстрый редактор публикаций на месте.
import { PUBLICATIONS_DATA_CLIENT_JS } from './publications_data.js';

export const PUBLICATIONS_VIEW_HTML = String.raw`
<section id="publications-view" style="display:none">
<style>
#publications-view,.pb-drawer-backdrop,.pb-toast,.pb-day-pop,.pb-peek,.pb-unsched-drop{
  --pb-line:#EDF0F4;--pb-muted:#828A99;--pb-ink:#17191E;--pb-ink-2:#555E6E;
  --pb-blue:#0574F8;--pb-blue-hover:#0063DB;--pb-blue-soft:#EBF3FF;
  --pb-bg:#F4F5F7;--pb-gray:#EFF1F5;--pb-gray-hover:#E6E9F0;
  --pb-green:#15966B;--pb-green-soft:#E8F7EF;
  --pb-red:#DC3E26;--pb-red-soft:#FDECE8;
  --pb-amber:#C47608;--pb-amber-soft:#FFF5E2;
  --fill-blog:#0574F8;--fill-threads:#1B1D23;--fill-instagram:#DF2B76;--fill-youtube:#E52D27;
  --fill-dual:linear-gradient(100deg,#DF2B76 0%,#E5382B 100%);
  --fill-pub:#EEF0F4;--fill-fail:#FDE7E2;
}
#publications-view{font-size:13.5px;line-height:1.45;color:var(--pb-ink);min-width:0}
#publications-view [hidden]{display:none!important}
#publications-view button{font-family:inherit}

/* Topbar row: workspace tabs + compact global actions */
.pb-tabs{display:flex;align-items:center;justify-content:space-between;gap:12px;margin:-4px 0 14px;flex-wrap:wrap;flex:0 0 auto}
.pb-tab-group{display:inline-flex;align-items:center;gap:3px;background:#E8EBF1;padding:3.5px;border-radius:13px;overflow:auto;max-width:100%}
.pb-tab-group button{display:inline-flex;align-items:center;gap:6px;background:none;border:0;border-radius:10px;padding:7px 14px;font:inherit;white-space:nowrap;color:var(--pb-ink-2);cursor:pointer;transition:background .13s,color .13s}
.pb-tab-group button:hover{color:var(--pb-ink)}
.pb-tab-group button.active{background:#fff;color:var(--pb-ink)}
.pb-tab-cnt{font-size:11px;font-weight:600;color:var(--pb-muted);font-variant-numeric:tabular-nums}
.pb-tab-group button.active .pb-tab-cnt{color:var(--pb-blue)}
.pb-top-actions{display:flex;align-items:center;gap:8px;margin-left:auto;flex-wrap:wrap}
.pb-load-state{font-size:11.5px;color:var(--pb-muted);font-variant-numeric:tabular-nums;white-space:nowrap}
.pb-err-chip{display:inline-flex;align-items:center;gap:6px;height:34px;padding:0 12px;border:0;border-radius:10px;background:var(--pb-red-soft);color:var(--pb-red);font-size:12.5px;font-weight:620;cursor:pointer}
.pb-err-chip:hover{filter:brightness(.95)}
.pb-err-chip i{width:6px;height:6px;border-radius:50%;background:var(--pb-red);display:inline-block}
.pb-dd-wrap{position:relative}
.pb-dd-menu{position:absolute;right:0;top:calc(100% + 6px);min-width:228px;background:#fff;border-radius:15px;padding:6px;box-shadow:0 14px 40px rgba(23,25,30,.15);z-index:80;display:none;flex-direction:column;gap:2px}
.pb-dd-menu.open{display:flex}
.pb-dd-item{display:flex;align-items:center;gap:10px;width:100%;padding:9px 11px;border:0;border-radius:10px;background:none;font-size:13px;font-weight:550;color:var(--pb-ink);text-align:left;cursor:pointer}
.pb-dd-item:hover{background:var(--pb-bg)}
.pb-dd-item small{margin-left:auto;font-size:11px;color:var(--pb-muted);font-weight:450}
.pb-icon-btn{border:0;border-radius:10px;background:var(--pb-gray);height:34px;width:34px;color:var(--pb-ink-2);cursor:pointer;font-size:17px;line-height:1;display:inline-flex;align-items:center;justify-content:center;flex-shrink:0;transition:background .12s,color .12s}
.pb-icon-btn:hover:not(:disabled){background:var(--pb-gray-hover);color:var(--pb-ink)}
.pb-icon-btn:disabled{opacity:.38;cursor:default}

/* Plan workspace shell (flex-stretches vertically & horizontally!) */
#pb-plan-workspace{display:flex;flex-direction:column;flex:1;min-height:0;min-width:0}
.pb-feedback{padding:11px 15px;background:var(--pb-amber-soft);color:var(--pb-amber);border:0;border-radius:12px;margin-bottom:10px;font-size:12px;flex:0 0 auto}
.pb-feedback:empty{display:none}
.pb-panel{border:0;border-radius:20px;background:#fff;overflow:hidden;display:flex;flex-direction:column;flex:1;min-height:0;min-width:0}

/* Calendar toolbar */
.pb-cal-bar{display:flex;flex-direction:column;gap:10px;padding:13px 16px 11px;border-bottom:1px solid var(--pb-line);flex:0 0 auto}
.pb-cal-row{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap}
.pb-month-nav{display:flex;align-items:center;gap:8px}
.pb-month-title{font-size:17px;font-weight:660;letter-spacing:-.022em;min-width:138px;text-align:center;font-variant-numeric:tabular-nums}
.pb-month-title::first-letter{text-transform:uppercase}
.pb-nav-arrow{width:30px;height:30px;border:0;border-radius:9px;background:var(--pb-gray);color:var(--pb-ink-2);font-size:17px;line-height:1;display:grid;place-items:center;cursor:pointer}
.pb-nav-arrow:hover{background:var(--pb-gray-hover);color:var(--pb-ink)}
.pb-cal-right{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
.pb-search-box{position:relative;display:inline-flex;align-items:center}
.pb-search-box svg{position:absolute;left:10px;width:14px;height:14px;color:var(--pb-muted);pointer-events:none}
.pb-search{height:34px;min-height:34px!important;width:172px;padding:0 11px 0 30px;border:0;border-radius:10px;background:var(--pb-gray);font:inherit;font-size:12.5px!important;color:var(--pb-ink);transition:width .16s ease,background .12s}
.pb-search:focus{width:214px;background:#E9EFF8;outline:none}
.pb-view-toggle{display:inline-flex;gap:2px;background:var(--pb-gray);border-radius:10px;padding:3px}
.pb-view-toggle button{border:0;border-radius:8px;padding:5.5px 12px;background:none;color:var(--pb-ink-2);font-size:12px;font-weight:590;cursor:pointer;white-space:nowrap}
.pb-view-toggle button:hover{color:var(--pb-ink)}
.pb-view-toggle button.active{background:#fff;color:var(--pb-ink);font-weight:640}
.pb-backlog-btn{display:inline-flex;align-items:center;gap:6px;height:34px;padding:0 11px;border:0;border-radius:10px;background:var(--pb-gray);color:var(--pb-ink-2);font-size:12.5px;font-weight:590;cursor:pointer;white-space:nowrap;transition:background .12s,color .12s}
.pb-backlog-btn:hover{background:var(--pb-gray-hover);color:var(--pb-ink)}
.pb-backlog-btn.active{background:var(--pb-blue-soft);color:var(--pb-blue)}
.pb-backlog-cnt{min-width:18px;height:18px;padding:0 5px;border-radius:99px;background:rgba(23,25,30,.08);font-size:11px;font-weight:660;display:inline-grid;place-items:center;font-variant-numeric:tabular-nums}
.pb-backlog-btn.active .pb-backlog-cnt{background:var(--pb-blue);color:#fff}

/* Brand channel filters */
.pb-channels{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.pb-channel{display:inline-flex;align-items:center;gap:6px;height:30px;padding:0 11px;border:0;border-radius:9px;background:var(--pb-gray);color:var(--pb-ink-2);font-size:12px;font-weight:580;cursor:pointer;transition:background .12s,color .12s}
.pb-channel:hover{background:var(--pb-gray-hover);color:var(--pb-ink)}
.pb-channel.active{color:#fff;font-weight:610}
.pb-channel.active[data-pb-channel="all"]{background:var(--pb-ink)}
.pb-channel.active[data-pb-channel="blog"]{background:var(--fill-blog)}
.pb-channel.active[data-pb-channel="threads"]{background:var(--fill-threads)}
.pb-channel.active[data-pb-channel="instagram"]{background:var(--fill-instagram)}
.pb-channel.active[data-pb-channel="youtube"]{background:var(--fill-youtube)}
.pb-channel.pb-err-filter{background:var(--pb-red);color:#fff}
.pb-channel.pb-add-ch{background:transparent;color:var(--pb-muted);padding:0 9px}
.pb-channel.pb-add-ch:hover{background:var(--pb-blue-soft);color:var(--pb-blue)}

/* Stage: Calendar + Collapsible Backlog Rail */
.pb-cal-stage{display:flex;flex:1;min-height:0;min-width:0;position:relative;overflow:hidden}
.pb-cal-main{display:flex;flex-direction:column;flex:1;min-height:0;min-width:0}
#pb-plan-content{display:flex;flex-direction:column;flex:1;min-height:0;min-width:0}
.pb-cal-wrap{display:flex;flex-direction:column;flex:1;min-height:0;min-width:0}

/* 2D Responsive Month Grid */
.pb-weekdays{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));border-bottom:1px solid var(--pb-line);background:#FAFBFD;flex:0 0 auto}
.pb-weekdays span{padding:8px 10px;font-size:11px;font-weight:620;color:var(--pb-muted);text-transform:uppercase;letter-spacing:.04em}
.pb-weekdays span.wknd{color:#A2AAB8}
.pb-calendar{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));grid-template-rows:repeat(var(--pb-weeks,5),minmax(0,1fr));flex:1;min-height:0;min-width:0}
.pb-day{min-height:112px;min-width:0;border-right:1px solid var(--pb-line);border-bottom:1px solid var(--pb-line);padding:clamp(4px,.7vh,8px) clamp(4px,.5vw,7px);display:flex;flex-direction:column;gap:3.5px;overflow:hidden;position:relative;transition:background .12s;container-type:inline-size;container-name:pb-day}
.main-area.pb-cal-viewport .pb-day{min-height:0}
.pb-day:nth-child(7n){border-right:0}
.pb-day.outside{background:#FAFBFD}
.pb-day.outside .pb-day-num{color:#B8BFCC}
.pb-day.today{background:#F6FAFF}
.pb-day.drag-over{background:#E8F2FF!important;box-shadow:inset 0 0 0 2px var(--pb-blue)}
.pb-day-top{display:flex;justify-content:space-between;align-items:center;padding:0 2px;flex:0 0 auto;min-height:24px}
.pb-day-num{display:inline-flex;align-items:center;justify-content:center;gap:3px;min-width:23px;height:23px;padding:0 5px;border-radius:99px;font-size:11.5px;font-weight:610;color:var(--pb-ink-2);font-variant-numeric:tabular-nums;border:0;background:none}
.pb-day.today .pb-day-num{background:var(--pb-blue);color:#fff;font-weight:680}
.pb-day-add{width:21px;height:21px;border:0;border-radius:6px;background:none;color:var(--pb-muted);font-size:15px;display:grid;place-items:center;cursor:pointer;opacity:0;transition:opacity .12s,background .12s,color .12s}
.pb-day:hover .pb-day-add,.pb-day-add:focus-visible{opacity:1}
.pb-day-add:hover{background:var(--pb-blue-soft);color:var(--pb-blue)}
.pb-day-pills{display:flex;flex-direction:column;gap:3px;min-height:0;min-width:0;flex:1}

/* Single-line solid-brand pills (pure fill, zero borders, zero side stripe) */
.pb-pill{display:flex;align-items:center;gap:5px;width:100%;height:clamp(21px,2.45vh,26px);padding:0 4px 0 6.5px;border:0;border-radius:7px;color:#fff;text-align:left;cursor:grab;min-width:0;flex-shrink:0;transition:transform .1s,filter .12s,opacity .12s;font:inherit}
.pb-pill:hover{filter:brightness(1.06);transform:translateY(-1px);z-index:2}
.pb-pill:active{cursor:grabbing;transform:none}
.pb-pill.dragging{opacity:.3;transform:scale(.97)}
.pb-pill.ch-blog{background:var(--fill-blog)}
.pb-pill.ch-threads{background:var(--fill-threads)}
.pb-pill.ch-instagram{background:var(--fill-instagram)}
.pb-pill.ch-youtube{background:var(--fill-youtube)}
.pb-pill.ch-dual{background:var(--fill-dual)}
.pb-pill.is-published{background:var(--fill-pub)!important;color:#878E9C;opacity:.78;cursor:pointer}
.pb-pill.is-published:hover{filter:none;opacity:1;background:#E5E8EE!important;color:var(--pb-ink-2)}
.pb-pill.is-failed{background:var(--fill-fail)!important;color:#BD2D16}
.pb-pill.is-failed:hover{filter:none;background:#FBDAD2!important}
.pb-pill.is-processing{background:var(--pb-amber-soft)!important;color:var(--pb-amber)}
.pb-pill-icons{display:inline-flex;align-items:center;gap:2.5px;flex-shrink:0}
.pb-pill-icons svg{width:12.5px;height:12.5px;display:block}
.pb-pill.ch-dual .pb-pill-icons svg{width:11px;height:11px}
.pb-pill-title{flex:1;min-width:0;font-size:11.3px;font-weight:560;line-height:1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;letter-spacing:-.005em}
.pb-pill-time{flex-shrink:0;padding:2.5px 4.5px;border-radius:5px;background:rgba(255,255,255,.21);color:rgba(255,255,255,.95);font-size:9.8px;font-weight:650;line-height:1;font-variant-numeric:tabular-nums;letter-spacing:-.01em}
.pb-pill.is-published .pb-pill-time{background:rgba(23,25,30,.06);color:#8D94A2}
.pb-pill.is-failed .pb-pill-time{background:var(--pb-red);color:#fff}
.pb-pill.is-processing .pb-pill-time{background:rgba(196,118,8,.16);color:var(--pb-amber)}
.pb-more{border:0;background:none;color:var(--pb-muted);font-size:10.5px;font-weight:620;text-align:left;padding:1px 5px;border-radius:5px;cursor:pointer;flex-shrink:0}
.pb-more:hover{background:var(--pb-gray);color:var(--pb-ink)}

/* Container queries: adapt pill density as day columns compress horizontally */
@container pb-day (max-width:130px){
  .pb-pill-time{display:none}
  .pb-pill.is-failed .pb-pill-time{display:inline-block}
  .pb-pill{padding:0 5px;gap:4px}
}
@container pb-day (max-width:92px){
  .pb-pill-title{font-size:10.5px}
  .pb-pill-icons svg{width:11px;height:11px}
}

/* Mobile dots inside compact 7-col grid + selected day panel */
.pb-mob-dots{display:none;flex-wrap:wrap;gap:3px;padding:1px 2px}
.pb-mob-dot{width:8px;height:8px;border-radius:50%;flex-shrink:0}
.pb-mob-day-panel{display:none;border-top:1px solid var(--pb-line);padding:14px 16px;background:#FAFBFD;flex-direction:column;gap:8px}
.pb-mob-day-head{display:flex;align-items:center;justify-content:space-between;font-size:13px;font-weight:640}
.pb-mob-day-head span:first-child::first-letter{text-transform:uppercase}

/* Backlog side rail */
.pb-backlog-rail{width:264px;flex:0 0 264px;border-left:1px solid var(--pb-line);background:#FAFBFD;display:flex;flex-direction:column;min-height:0;transition:background .12s}
.pb-backlog-rail.drag-over{background:#EBF3FF;box-shadow:inset 0 0 0 2px var(--pb-blue)}
.pb-backlog-head{padding:11px 13px;border-bottom:1px solid var(--pb-line);display:flex;align-items:center;justify-content:space-between;flex:0 0 auto}
.pb-backlog-head h3{font-size:13px;font-weight:650;margin:0}
.pb-backlog-list{padding:9px;display:flex;flex-direction:column;gap:6px;overflow-y:auto;flex:1;min-height:0}
.pb-backlog-item{width:100%;border:0;border-radius:10px;padding:8px 10px;background:#fff;display:flex;align-items:center;gap:8px;cursor:grab;text-align:left;transition:transform .1s,background .12s;font:inherit}
.pb-backlog-item:hover{background:var(--pb-blue-soft);transform:translateY(-1px)}
.pb-backlog-title{flex:1;min-width:0;font-size:12.2px;font-weight:560;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--pb-ink)}

/* Floating unschedule drop bar */
.pb-unsched-drop{position:fixed;left:50%;bottom:24px;transform:translateX(-50%) translateY(20px);padding:11px 20px;border-radius:14px;background:var(--pb-ink);color:#fff;font-size:13px;font-weight:600;display:flex;align-items:center;gap:8px;box-shadow:0 14px 40px rgba(23,25,30,.24);opacity:0;pointer-events:none;transition:opacity .15s,transform .15s,background .12s;z-index:10020}
.pb-unsched-drop.visible{opacity:1;pointer-events:auto;transform:translateX(-50%) translateY(0)}
.pb-unsched-drop.drag-over{background:var(--pb-blue);transform:translateX(-50%) scale(1.04)}

/* Hover quick-peek tooltip */
.pb-peek{position:fixed;z-index:10030;max-width:292px;background:var(--pb-ink);color:#fff;padding:9px 12px;border-radius:11px;font-size:12px;line-height:1.4;pointer-events:none;box-shadow:0 12px 32px rgba(23,25,30,.24);opacity:0;transition:opacity .12s}
.pb-peek.show{opacity:1}
.pb-peek-meta{display:flex;align-items:center;gap:6px;font-size:10.5px;color:rgba(255,255,255,.65);margin-bottom:3px;font-weight:560}
.pb-peek-err{margin-top:4px;font-size:11px;color:#FF9A87}

/* Day overflow popover */
.pb-day-pop{position:fixed;z-index:10025;width:286px;max-width:calc(100vw - 24px);background:#fff;border-radius:16px;box-shadow:0 18px 48px rgba(23,25,30,.18);padding:12px;display:none;flex-direction:column;gap:5px}
.pb-day-pop.open{display:flex}
.pb-day-pop-head{display:flex;align-items:center;justify-content:space-between;padding:2px 4px 7px;border-bottom:1px solid var(--pb-line);font-size:13px;font-weight:650;margin-bottom:2px}
.pb-day-pop-head span:first-child::first-letter{text-transform:uppercase}

/* Agenda List View */
.pb-list-scroll{overflow-y:auto;flex:1;min-height:0}
.pb-date-heading{padding:10px 20px;background:#FAFBFD;border-bottom:1px solid var(--pb-line);font-size:12px;font-weight:620;display:flex;justify-content:space-between;color:var(--pb-ink-2)}
.pb-date-heading span:first-child::first-letter{text-transform:uppercase}
.pb-date-heading span:last-child{font-variant-numeric:tabular-nums;color:var(--pb-muted)}
.pb-plan-row{display:grid;grid-template-columns:56px minmax(0,1fr) 174px 128px 18px;align-items:center;gap:14px;padding:12px 20px;border-bottom:1px solid var(--pb-line);cursor:pointer;transition:background .1s}
.pb-plan-row:hover{background:#F8FAFD}
.pb-plan-row.is-published{opacity:.64}
.pb-plan-row.is-published:hover{opacity:1}
.pb-thumb{width:56px;height:40px;border-radius:8px;background:var(--pb-gray);object-fit:cover;display:flex;align-items:center;justify-content:center;color:var(--pb-muted);flex-shrink:0}
.pb-row-title{font-size:13.5px;font-weight:600;color:var(--pb-ink);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.pb-row-meta{font-size:11.5px;color:var(--pb-muted);margin-top:2px}
.pb-row-platforms{display:flex;gap:5px;flex-wrap:wrap;align-items:center}
.pb-platform-tag{display:inline-flex;align-items:center;gap:5px;font-size:11.5px;font-weight:560;color:var(--pb-ink-2);padding:3.5px 8px;border-radius:7px;background:var(--pb-gray);white-space:nowrap}
.pb-status{display:inline-flex;align-items:center;gap:5px;border-radius:99px;padding:4px 9px;font-size:11.5px;font-weight:600;background:var(--pb-gray);color:var(--pb-ink-2);white-space:nowrap;justify-self:start}
.pb-status.scheduled{color:var(--pb-blue);background:var(--pb-blue-soft)}
.pb-status.published,.pb-status.dated{color:var(--pb-muted);background:var(--pb-gray)}
.pb-status.failed,.pb-status.overdue{color:var(--pb-red);background:var(--pb-red-soft)}
.pb-status.processing{color:var(--pb-amber);background:var(--pb-amber-soft)}
.pb-row-arrow{color:#B0B7C5;font-size:18px}
.pb-empty{padding:54px 24px;text-align:center;color:var(--pb-muted);font-size:13px;line-height:1.7}
.pb-empty strong{display:block;color:var(--pb-ink);font-size:15px;font-weight:600;margin-bottom:4px}
.pb-list-foot{display:flex;justify-content:center;gap:12px;align-items:center;padding:16px;color:var(--pb-muted);font-size:12px}

/* Unified Slide-Over Inspector Drawer */
.pb-drawer-backdrop{position:fixed;inset:0;background:rgba(23,25,30,.28);z-index:10010;display:flex;justify-content:flex-end;backdrop-filter:blur(2px)}
.pb-drawer{background:#fff;color:var(--pb-ink);width:452px;max-width:100vw;height:100%;display:flex;flex-direction:column;box-shadow:-12px 0 42px rgba(23,25,30,.14);padding:0}
.pb-drawer-head{padding:16px 20px;border-bottom:1px solid var(--pb-line);display:flex;justify-content:space-between;align-items:center;gap:10px;flex:0 0 auto}
.pb-drawer-head-left{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.pb-drawer-body{flex:1;overflow-y:auto;padding:18px 20px;display:flex;flex-direction:column;gap:15px}
.pb-drawer-footer{padding:13px 20px;border-top:1px solid var(--pb-line);background:#FAFBFD;display:flex;align-items:center;gap:8px;flex:0 0 auto;flex-wrap:wrap}
.pb-drawer h4{font-size:17.5px!important;letter-spacing:-.02em;font-weight:650!important;line-height:1.35;margin:0}
.pb-drawer-preview{width:100%;max-height:190px;object-fit:cover;border-radius:14px;background:#14171F}
.pb-detail-text{white-space:pre-wrap;color:var(--pb-ink-2);line-height:1.55;font-size:13px;max-height:180px;overflow:auto}
.pb-field{display:flex;flex-direction:column;gap:6px;font-size:11.5px;font-weight:600;color:var(--pb-ink-2)}
.pb-field-top{display:flex;align-items:center;justify-content:space-between;gap:8px}
.pb-field input,.pb-field textarea,.pb-field select{background:var(--pb-gray);border:0;padding:9px 12px;border-radius:10px;font:inherit;font-size:13px;font-weight:450;color:var(--pb-ink);min-height:38px;width:100%;box-sizing:border-box}
.pb-field textarea{min-height:92px;resize:vertical;line-height:1.5}
.pb-field input:focus,.pb-field textarea:focus,.pb-field select:focus{background:#E9EFF8;outline:none}
.pb-date-grid{display:grid;grid-template-columns:1fr 118px;gap:8px}
.pb-qdates{display:flex;gap:5px;flex-wrap:wrap}
.pb-qchip{border:0;border-radius:7px;padding:5px 9px;background:var(--pb-gray);color:var(--pb-ink-2);font-size:11.5px;font-weight:560;cursor:pointer}
.pb-qchip:hover{background:var(--pb-blue-soft);color:var(--pb-blue)}
.pb-targets{display:flex;gap:8px;flex-wrap:wrap}
.pb-target{display:inline-flex;align-items:center;gap:7px;padding:8px 12px;border:0;border-radius:10px;background:var(--pb-gray);color:var(--pb-ink-2);font-size:12.5px;font-weight:580;cursor:pointer}
.pb-target.on{background:var(--pb-blue-soft);color:var(--pb-blue);font-weight:620}
.pb-target-dot{width:15px;height:15px;border-radius:50%;background:#fff;display:grid;place-items:center;font-size:10px;color:transparent}
.pb-target.on .pb-target-dot{background:var(--pb-blue);color:#fff}
.pb-th-img{display:flex;align-items:center;gap:10px;flex-wrap:wrap}
.pb-th-img img{display:block;max-width:140px;max-height:84px;border-radius:10px;object-fit:cover;background:var(--pb-gray)}
.pb-drawer-errbox{padding:11px 13px;border-radius:12px;background:var(--pb-red-soft);color:var(--pb-red);font-size:12.5px;display:flex;flex-direction:column;gap:8px}
.pb-drawer-error{color:var(--pb-red);font-size:12px}
.pb-drawer-error:empty{display:none}
.pb-del-btn{margin-left:auto;width:34px;height:34px;border:0;border-radius:10px;background:none;color:var(--pb-muted);display:grid;place-items:center;cursor:pointer}
.pb-del-btn:hover{background:var(--pb-red-soft);color:var(--pb-red)}

/* Undo Toast */
.pb-toast{position:fixed;right:22px;bottom:22px;z-index:10050;background:var(--pb-ink);color:#fff;padding:11px 14px;border-radius:13px;font-size:13px;font-weight:560;display:flex;align-items:center;gap:12px;box-shadow:0 12px 32px rgba(23,25,30,.24)}
.pb-toast.bad{background:var(--pb-red)}
.pb-toast-undo{border:0;background:none;color:#7BB7FF;font-size:13px;font-weight:650;padding:2px 6px;border-radius:6px;cursor:pointer}
.pb-toast-undo:hover{background:rgba(255,255,255,.12)}

/* Channels modal grid */
.pb-ch-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}
.pb-ch-card{display:flex;align-items:center;gap:10px;padding:11px 12px;border-radius:12px;background:var(--pb-bg)}
.pb-ch-card.soon{opacity:.68}
.pb-ch-card strong{display:block;font-size:13px;font-weight:600}
.pb-ch-card small{font-size:11px;color:var(--pb-muted)}

/* Responsive: Tablet & Mobile (Zero Horizontal Overflow!) */
@media(max-width:1160px){
  .pb-backlog-rail{position:absolute;right:0;top:0;bottom:0;z-index:25;box-shadow:-8px 0 28px rgba(23,25,30,.12)}
  .pb-plan-row{grid-template-columns:52px minmax(0,1fr) 138px 112px 16px;gap:12px}
}
@media(max-width:760px){
  .pb-tabs{margin:0 0 12px;gap:8px}
  .pb-tab-group button{padding:6.5px 11px;font-size:12px}
  .pb-load-state{display:none}
  .pb-cal-bar{padding:11px 12px 10px;gap:8px}
  .pb-month-title{min-width:124px;font-size:15px}
  .pb-search-box{flex:1;min-width:120px}
  .pb-search,.pb-search:focus{width:100%}
  .pb-cal-right{width:100%}
  .pb-weekdays span{padding:7px 2px;text-align:center;font-size:10px}
  .pb-calendar{grid-template-rows:none}
  .pb-day{min-height:58px;padding:5px 3px;gap:4px;cursor:pointer}
  .pb-day.mob-sel{background:var(--pb-blue-soft);box-shadow:inset 0 0 0 1.5px var(--pb-blue)}
  .pb-day-top{justify-content:center;min-height:22px}
  .pb-day-add,.pb-day-pills,.pb-more,.pb-day-mon{display:none!important}
  .pb-mob-dots{display:flex;justify-content:center}
  .pb-mob-day-panel{display:flex}
  .pb-plan-row{grid-template-columns:48px minmax(0,1fr) 16px;gap:6px 10px;padding:12px 14px}
  .pb-thumb{width:48px;height:38px;align-self:start}
  .pb-row-platforms{grid-column:2;grid-row:2}
  .pb-plan-row>.pb-status{grid-column:2;grid-row:3}
  .pb-row-arrow{grid-column:3;grid-row:1}
  .pb-ch-grid{grid-template-columns:1fr}
}
@media(prefers-reduced-motion:reduce){#publications-view *{transition:none!important}}
</style>

<div class="pb-tabs" data-admin-keep>
  <div class="pb-tab-group" role="tablist" aria-label="Публикации">
    <button type="button" role="tab" data-pb-workspace="plan" class="active">План</button>
    <button type="button" role="tab" data-pb-workspace="blog">Блог <span class="pb-tab-cnt" id="pb-cnt-blog"></span></button>
    <button type="button" role="tab" data-pb-workspace="threads">Threads <span class="pb-tab-cnt" id="pb-cnt-threads"></span></button>
    <button type="button" role="tab" data-pb-workspace="videos">Видео <span class="pb-tab-cnt" id="pb-cnt-videos"></span></button>
  </div>
  <div class="pb-top-actions">
    <button type="button" class="pb-err-chip" id="pb-err-chip" hidden></button>
    <span id="pb-updated" class="pb-load-state" aria-live="polite">МСК</span>
    <button type="button" class="pb-icon-btn" id="pb-refresh" title="Обновить" aria-label="Обновить">
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-2.64-6.36"/><polyline points="21 3 21 9 15 9"/></svg>
    </button>
    <div class="pb-dd-wrap" id="pb-create-wrap">
      <button type="button" class="btn-action btn-primary" id="pb-create-btn">+ Создать</button>
      <div class="pb-dd-menu" id="pb-create-menu">
        <button type="button" class="pb-dd-item" data-pb-create="threads-one"><span id="pb-dd-th1"></span>Пост в Threads <small>текст</small></button>
        <button type="button" class="pb-dd-item" data-pb-create="threads-batch"><span id="pb-dd-th2"></span>Пакет постов Threads <small>списком</small></button>
        <button type="button" class="pb-dd-item" data-pb-create="video-sync"><span id="pb-dd-yt"></span>Забрать видео с Диска <small>IG · YT</small></button>
        <button type="button" class="pb-dd-item" data-pb-create="channels"><span style="width:14px;text-align:center;color:var(--pb-blue);font-weight:700">+</span>Подключить канал <small>TG · VK</small></button>
      </div>
    </div>
  </div>
</div>

<div id="pb-plan-workspace" role="tabpanel">
  <div id="pb-feedback" class="pb-feedback" role="status"></div>
  <div class="pb-panel">
    <div class="pb-cal-bar">
      <div class="pb-cal-row">
        <div class="pb-month-nav">
          <button type="button" class="pb-nav-arrow" id="pb-prev" aria-label="Предыдущий месяц">‹</button>
          <div class="pb-month-title" id="pb-month"></div>
          <button type="button" class="pb-nav-arrow" id="pb-next" aria-label="Следующий месяц">›</button>
        </div>
        <div class="pb-cal-right">
          <div class="pb-search-box">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>
            <input type="search" class="pb-search" id="pb-search" placeholder="Найти..." aria-label="Поиск публикаций">
          </div>
          <div class="pb-view-toggle" aria-label="Вид плана">
            <button type="button" data-pb-mode="calendar" class="active" aria-pressed="true">Календарь</button>
            <button type="button" data-pb-mode="list" aria-pressed="false">Список</button>
          </div>
          <button type="button" class="pb-backlog-btn" id="pb-backlog-toggle" aria-pressed="false">
            <span>Без даты</span>
            <span class="pb-backlog-cnt" id="pb-backlog-cnt">0</span>
          </button>
        </div>
      </div>
      <div class="pb-cal-row">
        <div class="pb-channels" id="pb-channels"></div>
      </div>
    </div>
    <div class="pb-cal-stage">
      <div class="pb-cal-main">
        <div id="pb-plan-content" aria-live="polite"></div>
      </div>
      <aside class="pb-backlog-rail" id="pb-backlog-rail" hidden>
        <div class="pb-backlog-head">
          <h3>Без даты</h3>
          <button type="button" class="pb-icon-btn" id="pb-backlog-close" style="width:26px;height:26px;font-size:15px;" aria-label="Скрыть">×</button>
        </div>
        <div class="pb-backlog-list" id="pb-backlog-list"></div>
      </aside>
    </div>
  </div>
</div>
<div id="pb-workspace-mount" role="tabpanel"></div>
<div class="pb-peek" id="pb-peek"></div>
<div class="pb-day-pop" id="pb-day-pop"></div>
<div class="pb-unsched-drop" id="pb-unsched-drop">Перетяните сюда, чтобы снять дату</div>
</section>`;

export function enhancePublicationsHtml(html) {
  return html
    .replace(/<button class="nav-item" data-feature="blog">[\s\S]*?<\/button>/, '<button class="nav-item" data-feature="publications"><svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 11h18M8 15h2M14 15h2"/></svg><span>Публикации</span></button>')
    .replace(/<button class="nav-item" data-feature="threads">[\s\S]*?<\/button>/, '')
    .replace(/<button class="nav-item" data-feature="social">[\s\S]*?<\/button>/, '');
}

const CLIENT = String.raw`
var PB_DAY=publicationDay, PB_NORMALIZE=normalizePublications, PB_FILTER=filterPublications, PB_MSK_TO_ISO=publicationMskToIso;
var pbState={blog:[],threads:{posts:[],settings:{}},social:{posts:[],accounts:[]}}, pbItems=[], pbLoaded=false, pbLoading=false;
var pbWorkspace='plan', pbMode=(localStorage.getItem('pdd-publications-mode-v2')==='list'?'list':'calendar');
var pbChannel='all', pbOnlyFailed=false, pbBacklogOpen=false, pbPage=0, pbMonth=PB_DAY(Date.now()).slice(0,7);
var pbMobDay=PB_DAY(Date.now()), pbOpenId='', pbLoadId=0, pbDragId=null, pbMaxPerCell=4, pbResizeObs=null, pbPeekTimer=null;
var PB_CHANNELS={blog:{name:'Блог',color:'#0574F8'},threads:{name:'Threads',color:'#1B1D23'},instagram:{name:'Instagram',color:'#DF2B76'},youtube:{name:'YouTube',color:'#E52D27'}};
var PB_STATUS={scheduled:'Запланировано',queued:'Без даты',processing:'Публикуется',published:'Опубликовано',failed:'Ошибка',draft:'Черновик',dated:'Опубликовано'};
var PB_TH_PATH='M333.317 244.095C331.913 243.422 330.487 242.774 329.042 242.154C326.526 195.789 301.191 169.245 258.651 168.973C258.459 168.972 258.267 168.972 258.074 168.972C232.63 168.972 211.468 179.833 198.443 199.596L221.839 215.645C231.569 200.883 246.839 197.736 258.085 197.736C272.481 197.826 283.051 201.899 289.891 209.84C294.87 215.622 298.199 223.612 299.848 233.696C287.429 231.585 273.999 230.936 259.641 231.759C219.196 234.089 193.195 257.677 194.942 290.454C195.828 307.08 204.11 321.383 218.263 330.727C230.229 338.626 245.64 342.488 261.657 341.614C282.809 340.454 299.403 332.384 310.98 317.628C319.771 306.421 325.332 291.899 327.787 273.601C337.868 279.684 345.339 287.69 349.465 297.314C356.48 313.673 356.89 340.556 334.954 362.473C315.735 381.673 292.634 389.979 257.72 390.236C218.992 389.949 189.702 377.528 170.659 353.319C152.826 330.651 143.61 297.908 143.267 256C143.61 214.092 152.826 181.349 170.659 158.68C189.702 134.471 218.991 122.051 257.72 121.764C296.729 122.054 326.529 134.533 346.301 158.859C355.996 170.788 363.306 185.789 368.125 203.28L395.541 195.965C389.7 174.436 380.509 155.884 368.002 140.498C342.654 109.311 305.582 93.3313 257.815 93H257.624C209.955 93.3302 173.297 109.371 148.671 140.676C126.757 168.534 115.453 207.296 115.073 255.885L115.072 256L115.073 256.115C115.453 304.703 126.757 343.466 148.671 371.324C173.297 402.629 209.955 418.671 257.624 419H257.815C300.196 418.706 330.069 407.61 354.679 383.023C386.876 350.856 385.907 310.535 375.295 285.783C367.681 268.033 353.166 253.616 333.317 244.095ZM260.143 312.892C242.417 313.89 224.001 305.934 223.093 288.892C222.42 276.256 232.086 262.157 261.231 260.477C264.569 260.285 267.844 260.19 271.062 260.19C281.648 260.19 291.552 261.219 300.556 263.187C297.198 305.129 277.498 311.94 260.143 312.892Z';
var PB_YT_PATH='M23.498 6.186a3.016 3.016 0 0 0-2.122-2.136C19.505 3.545 12 3.545 12 3.545s-7.505 0-9.377.505A3.017 3.017 0 0 0 .502 6.186C0 8.07 0 12 0 12s0 3.93.502 5.814a3.016 3.016 0 0 0 2.122 2.136c1.871.505 9.376.505 9.376.505s7.505 0 9.377-.505a3.015 3.015 0 0 0 2.122-2.136C24 15.93 24 12 24 12s0-3.93-.502-5.814z M9.545 15.568V8.432L15.818 12l-6.273 3.568z';
var PB_IG_PATH='M7.03.084c-1.277.06-2.149.264-2.911.563-.789.308-1.458.72-2.123 1.388C1.331 2.703.921 3.372.616 4.162.32 4.926.12 5.799.064 7.076.008 8.354-.005 8.764.001 12.023c.006 3.259.021 3.667.083 4.947.061 1.277.264 2.148.563 2.911.308.789.72 1.457 1.388 2.123.668.665 1.337 1.074 2.129 1.38.763.295 1.636.496 2.913.552 1.277.056 1.688.069 4.946.063 3.258-.006 3.668-.021 4.948-.081 1.28-.061 2.147-.265 2.91-.563.789-.309 1.458-.72 2.123-1.388.665-.668 1.074-1.338 1.379-2.128.296-.763.497-1.636.552-2.912.056-1.281.069-1.69.063-4.948-.006-3.258-.021-3.667-.082-4.947-.061-1.28-.264-2.149-.563-2.912-.308-.789-.72-1.457-1.388-2.123C21.298 1.33 20.628.921 19.838.617 19.074.321 18.202.12 16.924.065 15.647.009 15.236-.005 11.977.001 8.718.008 8.31.022 7.03.084m.14 21.693c-1.17-.051-1.805-.245-2.229-.408-.561-.216-.96-.477-1.382-.895-.422-.418-.681-.819-.9-1.378-.164-.423-.362-1.058-.417-2.228-.06-1.265-.072-1.644-.079-4.848-.007-3.204.005-3.583.061-4.848.05-1.169.246-1.805.408-2.228.216-.561.476-.96.895-1.382.419-.422.818-.681 1.378-.9.423-.165 1.058-.361 2.227-.417 1.266-.06 1.645-.072 4.848-.079 3.203-.007 3.584.005 4.85.061 1.169.051 1.805.245 2.228.408.561.216.96.475 1.382.895.422.419.682.818.901 1.379.165.422.362 1.056.417 2.226.06 1.266.074 1.645.08 4.848.006 3.203-.006 3.583-.061 4.848-.051 1.17-.245 1.806-.408 2.229-.216.56-.476.96-.895 1.381-.419.422-.818.681-1.378.9-.422.165-1.058.362-2.226.417-1.266.06-1.645.072-4.849.079-3.205.007-3.583-.006-4.848-.061M16.953 5.586a1.44 1.44 0 1 0 1.437-1.442 1.44 1.44 0 0 0-1.437 1.442M5.839 12.012a6.16 6.16 0 1 0 6.173-6.174 6.16 6.16 0 0 0-6.173 6.174M8 12.008a4 4 0 1 1 4.008 3.992A4 4 0 0 1 8 12.008';

function pbEsc(v){return adminEsc(v);}
function pbIcon(k,tone){
  if(tone==='white'||tone==='mono'||tone==='error'){
    var col=tone==='white'?'#FFFFFF':tone==='error'?'#BD2D16':'#969DAA';
    if(k==='blog')return '<svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="'+col+'" stroke-width="2.2" stroke-linecap="round"><circle cx="12" cy="12" r="9.5"/><path d="M2.5 12h19M12 2.5a14 14 0 0 1 3.6 9.5A14 14 0 0 1 12 21.5 14 14 0 0 1 8.4 12 14 14 0 0 1 12 2.5Z"/></svg>';
    if(k==='threads')return '<svg viewBox="115 90 285 330" width="13" height="13" fill="'+col+'"><path d="'+PB_TH_PATH+'"/></svg>';
    if(k==='instagram')return '<svg viewBox="0 0 24 24" width="13" height="13" fill="'+col+'"><path d="'+PB_IG_PATH+'"/></svg>';
    if(k==='youtube')return '<svg viewBox="0 0 24 24" width="13" height="13" fill="'+col+'"><path fill-rule="evenodd" clip-rule="evenodd" d="'+PB_YT_PATH+'"/></svg>';
  }
  if(k==='blog')return '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="#0574F8" stroke-width="2.1" stroke-linecap="round"><circle cx="12" cy="12" r="9.5"/><path d="M2.5 12h19M12 2.5a14 14 0 0 1 3.6 9.5A14 14 0 0 1 12 21.5 14 14 0 0 1 8.4 12 14 14 0 0 1 12 2.5Z"/></svg>';
  if(typeof BRAND_SVGS!=='undefined'&&BRAND_SVGS&&BRAND_SVGS[k])return BRAND_SVGS[k];
  var c=PB_CHANNELS[k];
  return '<i style="width:7px;height:7px;border-radius:50%;display:inline-block;background:'+(c?c.color:'#747b88')+'"></i>';
}
function pbDate(date,full){return new Date(date+'T12:00:00Z').toLocaleDateString('ru-RU',{day:'numeric',month:full?'long':'short',weekday:full?'long':undefined,timeZone:'Europe/Moscow'});}
function pbAddDays(iso,delta){var d=new Date(iso+'T12:00:00Z');d.setUTCDate(d.getUTCDate()+delta);return d.toISOString().slice(0,10);}
function pbIsDone(item){return item.status==='published'||item.status==='dated';}
function pbIsBad(item){return item.status==='failed'||item.overdue;}
function pbCanMove(item){return item.sourceType==='blog'||['published','processing','dated'].indexOf(item.status)===-1;}
function pbPillClass(item){
  var cls='pb-pill';
  if(pbIsBad(item))return cls+' is-failed';
  if(pbIsDone(item))return cls+' is-published';
  if(item.status==='processing')return cls+' is-processing';
  if(item.channels.length>1)return cls+' ch-dual';
  return cls+' ch-'+(item.channels[0]||'blog');
}
function pbDotColor(item){
  if(pbIsBad(item))return '#DC3E26';
  if(pbIsDone(item))return '#C6CCD7';
  if(item.channels.length>1)return '#DF2B76';
  var c=PB_CHANNELS[item.channels[0]];
  return c?c.color:'#0574F8';
}
function pbTags(item,mono){
  return item.channels.map(function(k){
    var c=PB_CHANNELS[k], st=(item.channelStatuses||{})[k];
    return '<span class="pb-platform-tag" title="'+pbEsc(PB_STATUS[st]||c.name)+'">'+pbIcon(k,mono?'mono':'color')+'<span>'+c.name+(st==='failed'?' !':'')+'</span></span>';
  }).join('');
}
function pbStatus(item){
  var label=item.overdue?'Дата прошла':PB_STATUS[item.status]||item.status;
  return '<span class="pb-status '+(item.overdue?'overdue':item.status)+'">'+pbEsc(label)+'</span>';
}
function pbToast(msg,opts){
  var o=opts||{};
  document.querySelectorAll('.pb-toast').forEach(function(n){n.remove();});
  var el=document.createElement('div');el.className='pb-toast'+(o.bad?' bad':'');
  el.innerHTML='<span>'+pbEsc(msg)+'</span>'+(o.undo?'<button type="button" class="pb-toast-undo">Отменить</button>':'');
  document.body.appendChild(el);
  if(o.undo){el.querySelector('.pb-toast-undo').onclick=function(){el.remove();o.undo();};}
  setTimeout(function(){if(el.isConnected)el.remove();},o.undo?5500:3000);
}
function pbSyncViewport(){
  var main=document.querySelector('.main-area');
  if(!main)return;
  var active=currentFeature==='publications'&&pbWorkspace==='plan'&&pbMode==='calendar';
  main.classList.toggle('pb-cal-viewport',active);
}
function pbRouteWorkspace(){var route=location.hash.slice(1).split('/');return route[0]==='publications'&&['blog','threads','videos'].indexOf(route[1])!==-1?route[1]:'plan';}

window.pubOpen=function(workspace,updateHistory){
  pbWorkspace=['plan','blog','threads','videos'].indexOf(workspace)!==-1?workspace:'plan';
  document.getElementById('publications-view').style.display=currentFeature==='publications'?'block':'none';
  document.getElementById('current-view-title').textContent='Публикации';
  document.getElementById('pb-plan-workspace').hidden=pbWorkspace!=='plan';
  document.getElementById('pb-workspace-mount').hidden=pbWorkspace==='plan';
  var cw=document.getElementById('pb-create-wrap');if(cw)cw.hidden=pbWorkspace!=='plan';
  ['blog','threads','social'].forEach(function(k){var el=document.getElementById(k+'-view');if(el)el.style.display=(pbWorkspace===(k==='social'?'videos':k))?'block':'none';});
  document.querySelectorAll('[data-pb-workspace]').forEach(function(btn){var active=btn.dataset.pbWorkspace===pbWorkspace;btn.classList.toggle('active',active);btn.setAttribute('aria-selected',String(active));btn.tabIndex=active?0:-1;});
  pbSyncViewport();
  if(updateHistory){var hash='#publications'+(pbWorkspace==='plan'?'':'/'+pbWorkspace);if(location.hash!==hash)history.pushState(null,'',hash);}
  if(pbWorkspace==='plan'){if(pbLoaded)pbRender();loadPublications();}
  else if(pbWorkspace==='blog')loadBlogArticles();
  else if(pbWorkspace==='threads')loadThreads();
  else loadSocial();
};

async function loadPublications(force){
  var id=++pbLoadId;pbLoading=true;
  var ref=document.getElementById('pb-refresh');if(ref)ref.disabled=true;
  var urls=['/api/admin/blog','/api/admin/threads/state','/api/admin/social/state'],names=['Блог','Threads','Видео'],keys=['blog','threads','social'];
  var results=await Promise.allSettled(urls.map(async function(url,index){
    function accept(data){if(id!==pbLoadId)return;pbState[keys[index]]=data;pbLoaded=true;pbItems=PB_NORMALIZE(pbState);pbRender();}
    if(window.AdminData)return AdminData.load(url,{view:'pb-plan-workspace',force:force===true,onData:accept});
    var res=await fetch(url,{signal:AbortSignal.timeout(15000)});if(res.status===401||res.status===403){checkAuthAndLoad();throw new Error('Нужно войти в админку');}var data=await res.json();if(!res.ok)throw new Error(data.error||'Ошибка '+res.status);accept(data);return data;
  }));
  if(id!==pbLoadId)return;
  var errors=[];results.forEach(function(r,i){if(r.status==='rejected')errors.push(names[i]+': '+r.reason.message);});
  pbLoading=false;if(ref)ref.disabled=false;
  document.getElementById('pb-feedback').textContent=errors.length?'Не удалось обновить '+errors.join('; ')+'.':'';
  document.getElementById('pb-updated').textContent=errors.length?'Частично':'МСК · '+new Date().toLocaleTimeString('ru-RU',{hour:'2-digit',minute:'2-digit'});
  pbRender();
}

function pbUpdateBadges(){
  var today=PB_DAY(Date.now());
  var blogUp=pbItems.filter(function(i){return i.sourceType==='blog'&&i.date&&i.date>=today&&i.status!=='draft';}).length;
  var thQ=pbItems.filter(function(i){return i.sourceType==='threads'&&i.status!=='published';}).length;
  var vidQ=pbItems.filter(function(i){return i.sourceType==='social'&&i.status!=='published';}).length;
  var errs=pbItems.filter(pbIsBad).length;
  var undated=pbItems.filter(function(i){return !i.date&&['queued','draft'].indexOf(i.status)!==-1;}).length;
  document.getElementById('pb-cnt-blog').textContent=pbLoaded?blogUp:'';
  document.getElementById('pb-cnt-threads').textContent=pbLoaded?thQ:'';
  document.getElementById('pb-cnt-videos').textContent=pbLoaded?vidQ:'';
  document.getElementById('pb-backlog-cnt').textContent=undated;
  var errBtn=document.getElementById('pb-err-chip');
  if(errs>0){errBtn.hidden=false;errBtn.innerHTML='<i></i>'+errs+' '+(errs===1?'ошибка':errs<5?'ошибки':'ошибок');}
  else{errBtn.hidden=true;}
}

function pbFiltered(){
  var q=document.getElementById('pb-search').value.trim();
  var list=PB_FILTER(pbItems,{channel:pbChannel,query:q});
  if(pbOnlyFailed)list=list.filter(pbIsBad);
  return list;
}

function pbRender(){
  if(!document.getElementById('publications-view'))return;
  pbSyncViewport();
  pbUpdateBadges();
  document.getElementById('pb-month').textContent=new Date(pbMonth+'-15T12:00:00Z').toLocaleDateString('ru-RU',{month:'long',year:'numeric',timeZone:'Europe/Moscow'}).replace(/\s*г\.?$/i,'');
  var chHtml=['all','blog','threads','instagram','youtube'].map(function(k){
    var active=pbChannel===k&&!pbOnlyFailed;
    var name=k==='all'?'Все':PB_CHANNELS[k].name;
    var ico=k==='all'?'':pbIcon(k,active?'white':'color');
    return '<button type="button" class="pb-channel'+(active?' active':'')+'" data-pb-channel="'+k+'" aria-pressed="'+active+'">'+ico+'<span>'+name+'</span></button>';
  }).join('');
  if(pbOnlyFailed)chHtml+='<button type="button" class="pb-channel pb-err-filter" data-pb-clear-err>Ошибки ×</button>';
  chHtml+='<button type="button" class="pb-channel pb-add-ch" data-pb-add-ch title="Подключить канал">+ Канал</button>';
  document.getElementById('pb-channels').innerHTML=chHtml;
  document.querySelectorAll('[data-pb-mode]').forEach(function(b){var on=b.dataset.pbMode===pbMode;b.classList.toggle('active',on);b.setAttribute('aria-pressed',String(on));});
  var rail=document.getElementById('pb-backlog-rail'), bBtn=document.getElementById('pb-backlog-toggle');
  rail.hidden=!pbBacklogOpen;bBtn.classList.toggle('active',pbBacklogOpen);bBtn.setAttribute('aria-pressed',String(pbBacklogOpen));
  if(pbBacklogOpen)pbRenderBacklog();
  if(!pbLoaded){if(!pbLoading)document.getElementById('pb-plan-content').innerHTML='<div class="pb-empty"><strong>План не загрузился</strong>Нажмите кнопку обновления, чтобы повторить.</div>';return;}
  var items=pbFiltered();
  if(pbMode==='calendar')pbCalendar(items);else pbList(items);
}

function pbPillHtml(item){
  var tone=pbIsDone(item)?'mono':pbIsBad(item)?'error':'white';
  var icons=item.channels.map(function(k){return pbIcon(k,tone);}).join('');
  var timeBadge=pbIsBad(item)?'<span class="pb-pill-time">!</span>':item.status==='processing'?'<span class="pb-pill-time">…</span>':(item.time?'<span class="pb-pill-time">'+pbEsc(item.time)+'</span>':'');
  var drag=pbCanMove(item)?' draggable="true"':'';
  return '<button type="button" class="'+pbPillClass(item)+'"'+drag+' data-pb-item="'+pbEsc(item.id)+'"><span class="pb-pill-icons">'+icons+'</span><span class="pb-pill-title">'+pbEsc(item.title)+'</span>'+timeBadge+'</button>';
}

function pbCalendar(items){
  var first=new Date(pbMonth+'-01T12:00:00Z'),offset=(first.getUTCDay()+6)%7;
  var daysCount=new Date(Date.UTC(first.getUTCFullYear(),first.getUTCMonth()+1,0)).getUTCDate();
  var weeks=Math.ceil((offset+daysCount)/7), cells=weeks*7;
  var startIso=pbAddDays(pbMonth+'-01',-offset), today=PB_DAY(Date.now());
  if(!pbMobDay||pbMobDay.slice(0,7)!==pbMonth)pbMobDay=today.slice(0,7)===pbMonth?today:pbMonth+'-01';
  var html='<div class="pb-cal-wrap"><div class="pb-weekdays">'+['Пн','Вт','Ср','Чт','Пт','Сб','Вс'].map(function(d,i){return '<span'+(i>=5?' class="wknd"':'')+'>'+d+'</span>';}).join('')+'</div><div class="pb-calendar" id="pb-cal-grid" style="--pb-weeks:'+weeks+'" data-weeks="'+weeks+'">';
  for(var n=0;n<cells;n++){
    var date=pbAddDays(startIso,n), outside=date.slice(0,7)!==pbMonth, isToday=date===today, isSel=date===pbMobDay;
    var dayItems=items.filter(function(i){return i.date===date;}).sort(function(a,b){return String(a.time||'').localeCompare(String(b.time||''));});
    var limit=dayItems.length<=pbMaxPerCell?dayItems.length:Math.max(1,pbMaxPerCell-1);
    var shown=dayItems.slice(0,limit), more=dayItems.length-shown.length;
    var dayNum=Number(date.slice(8));
    var numHtml=dayNum===1?(String(dayNum)+'<span class="pb-day-mon"> '+pbEsc(pbDate(date,false).split(' ')[1].replace(/\.$/,''))+'</span>'):String(dayNum);
    html+='<div class="pb-day'+(outside?' outside':'')+(isToday?' today':'')+(isSel?' mob-sel':'')+'" data-pb-drop="'+date+'">'
      +'<div class="pb-day-top"><span class="pb-day-num">'+numHtml+'</span><button type="button" class="pb-day-add" data-pb-add-day="'+date+'" aria-label="Добавить на '+pbEsc(pbDate(date,false))+'" title="Добавить на '+pbEsc(pbDate(date,false))+'">+</button></div>'
      +'<div class="pb-day-pills">'+shown.map(pbPillHtml).join('')+(more>0?'<button type="button" class="pb-more" data-pb-more="'+date+'">+'+more+' ещё</button>':'')+'</div>'
      +'<div class="pb-mob-dots">'+dayItems.slice(0,6).map(function(i){return '<i class="pb-mob-dot" style="background:'+pbDotColor(i)+'"></i>';}).join('')+'</div>'
      +'</div>';
  }
  html+='</div>';
  var mobItems=items.filter(function(i){return i.date===pbMobDay;}).sort(function(a,b){return String(a.time||'').localeCompare(String(b.time||''));});
  html+='<div class="pb-mob-day-panel"><div class="pb-mob-day-head"><span>'+pbEsc(pbDate(pbMobDay,true))+'</span><button type="button" class="btn-action" data-pb-add-day="'+pbMobDay+'" style="min-height:28px;padding:4px 10px;">+ Добавить</button></div>'
    +(mobItems.length?mobItems.map(pbPillHtml).join(''):'<div style="font-size:12px;color:var(--pb-muted);">В этот день публикаций нет</div>')+'</div></div>';
  document.getElementById('pb-plan-content').innerHTML=html;
  pbBindCalendarDnd();
  pbObserveGrid();
}

function pbCalcCellCapacity(grid){
  if(!grid||window.innerWidth<=760||!grid.isConnected)return;
  var weeks=Number(grid.dataset.weeks)||5;
  var rowH=grid.clientHeight/weeks;
  if(!rowH||rowH<44)return;
  var padY=Math.max(4,Math.min(8,window.innerHeight*0.007))*2;
  var pillH=Math.max(21,Math.min(26,window.innerHeight*0.0245));
  var avail=rowH-27.5-padY;
  var nextMax=Math.max(1,Math.min(8,Math.floor((avail+3)/(pillH+3))));
  if(nextMax!==pbMaxPerCell){pbMaxPerCell=nextMax;pbCalendar(pbFiltered());}
}
function pbObserveGrid(){
  if(pbResizeObs){pbResizeObs.disconnect();pbResizeObs=null;}
  var grid=document.getElementById('pb-cal-grid');
  if(!grid||typeof ResizeObserver==='undefined')return;
  pbResizeObs=new ResizeObserver(function(){pbCalcCellCapacity(grid);});
  pbResizeObs.observe(grid);
  requestAnimationFrame(function(){pbCalcCellCapacity(grid);});
}

function pbRenderBacklog(){
  var undated=pbItems.filter(function(i){return !i.date&&['queued','draft'].indexOf(i.status)!==-1;});
  var box=document.getElementById('pb-backlog-list');
  if(!undated.length){box.innerHTML='<div class="pb-empty" style="padding:32px 12px;"><strong>Пусто</strong>Все публикации расставлены.</div>';return;}
  box.innerHTML=undated.map(function(i){
    var drag=pbCanMove(i)?' draggable="true"':'';
    return '<button type="button" class="pb-backlog-item"'+drag+' data-pb-item="'+pbEsc(i.id)+'"><span class="pb-pill-icons">'+i.channels.map(function(k){return pbIcon(k,'color');}).join('')+'</span><span class="pb-backlog-title">'+pbEsc(i.title)+'</span></button>';
  }).join('');
  pbBindDragItems(box);
}

function pbRow(item){
  var done=pbIsDone(item);
  var fallback=pbIcon(item.channels[0]||'blog',done?'mono':'color');
  return '<div class="pb-plan-row'+(done?' is-published':'')+'" tabindex="0" role="button" data-pb-item="'+pbEsc(item.id)+'">'
    +(item.thumbnail?'<img class="pb-thumb" src="'+pbEsc(item.thumbnail)+'" alt="" loading="lazy" onerror="this.onerror=null;this.src=\'https://pdd-drive.app/assets/og-image.png\';">':'<span class="pb-thumb" aria-hidden="true">'+fallback+'</span>')
    +'<div style="min-width:0;"><div class="pb-row-title">'+pbEsc(item.title)+'</div><div class="pb-row-meta">'+pbEsc(item.time?item.time+' МСК':item.date?'Дата статьи':'Без даты')+'</div></div>'
    +'<div class="pb-row-platforms">'+pbTags(item,done)+'</div>'+pbStatus(item)+'<span class="pb-row-arrow" aria-hidden="true">›</span></div>';
}

function pbList(items){
  var el=document.getElementById('pb-plan-content');
  var inMonth=items.filter(function(i){return pbOnlyFailed?true:(!i.date||i.date.slice(0,7)===pbMonth);});
  if(!inMonth.length){el.innerHTML='<div class="pb-empty"><strong>В этом месяце публикаций нет</strong>Смените месяц или фильтр площадок.</div>';return;}
  var sorted=inMonth.slice().sort(function(a,b){return String(a.date||'9999').localeCompare(String(b.date||'9999'))||String(a.time||'').localeCompare(String(b.time||''));});
  var pages=Math.ceil(sorted.length/40);pbPage=Math.min(pbPage,pages-1);
  var page=sorted.slice(pbPage*40,(pbPage+1)*40), html='<div class="pb-list-scroll">', prev='';
  page.forEach(function(item){
    var d=item.date||'undated';
    if(prev!==d){var cnt=sorted.filter(function(x){return (x.date||'undated')===d;}).length;html+='<div class="pb-date-heading"><span>'+pbEsc(d==='undated'?'Без даты':pbDate(d,true))+'</span><span>'+cnt+'</span></div>';prev=d;}
    html+=pbRow(item);
  });
  if(pages>1)html+='<div class="pb-list-foot"><span>'+(pbPage*40+1)+'–'+Math.min(sorted.length,(pbPage+1)*40)+' из '+sorted.length+'</span><button type="button" class="pb-icon-btn" data-pb-page="-1" '+(pbPage?'':'disabled')+'>‹</button><button type="button" class="pb-icon-btn" data-pb-page="1" '+(pbPage===pages-1?'disabled':'')+'>›</button></div>';
  html+='</div>';el.innerHTML=html;
}

/* Hover peek tooltip */
function pbShowPeek(item,anchor){
  clearTimeout(pbPeekTimer);
  if(window.innerWidth<=760)return;
  pbPeekTimer=setTimeout(function(){
    var tip=document.getElementById('pb-peek');if(!tip||!anchor.isConnected)return;
    var chTxt=item.channels.map(function(k){return PB_CHANNELS[k].name;}).join(' + ');
    var stTxt=pbIsDone(item)?'Опубликовано':pbIsBad(item)?'Ошибка':(item.time?item.time+' МСК':'Дата статьи');
    tip.innerHTML='<div class="pb-peek-meta"><span>'+pbEsc(chTxt)+'</span><span>·</span><span>'+pbEsc(stTxt)+'</span></div><div>'+pbEsc(item.title)+'</div>'+(item.error?'<div class="pb-peek-err">'+pbEsc(item.error)+'</div>':'');
    var r=anchor.getBoundingClientRect(), above=r.top>100;
    tip.style.left=Math.min(Math.max(8,r.left),window.innerWidth-304)+'px';
    tip.style.top=(above?r.top-8:r.bottom+8)+'px';
    tip.style.transform=above?'translateY(-100%)':'none';
    tip.classList.add('show');
  },220);
}
function pbHidePeek(){clearTimeout(pbPeekTimer);var tip=document.getElementById('pb-peek');if(tip)tip.classList.remove('show');}

/* Drag & Drop rescheduling backed by real APIs */
function pbDefaultTime(item){
  if(item.time)return item.time;
  if(item.sourceType==='threads')return (pbState.threads&&pbState.threads.settings&&pbState.threads.settings.postTime)||'18:30';
  var acc=(pbState.social&&pbState.social.accounts||[])[0];
  return (acc&&acc.postTime)||'19:00';
}
async function pbApplyDateMove(item,newDate,newTime,isUndo){
  var prevDate=item.date, prevScheduledAt=item.scheduledAt;
  try{
    if(item.sourceType==='blog'){
      if(!newDate){pbToast('У статьи блога должна быть дата',{bad:true});return;}
      await adminFetchJson('/api/admin/blog/'+encodeURIComponent(item.sourceId),{method:'PUT',headers:{'content-type':'application/json'},body:JSON.stringify({datePublished:newDate})});
    }else{
      var iso=null;
      if(newDate){
        var tm=newTime||pbDefaultTime(item);
        iso=PB_MSK_TO_ISO(newDate+'T'+tm);
        if(!iso)throw new Error('Некорректная дата');
        if(!isUndo&&iso<=new Date().toISOString()){pbToast('Выберите дату в будущем',{bad:true});return;}
      }
      if(item.sourceType==='threads')await thApi('update',{id:item.sourceId,scheduledAt:iso});
      else await scApi('posts/update',{id:item.sourceId,scheduledAt:iso});
    }
    await loadPublications(true);
    if(!isUndo){
      pbToast(newDate?('Перенесено на '+pbDate(newDate,false)):'Перенесено в «Без даты»',{
        undo:function(){
          var fresh=pbItems.find(function(x){return x.id===item.id;})||item;
          if(fresh.sourceType==='blog'&&prevDate)pbApplyDateMove(fresh,prevDate,null,true);
          else if(fresh.sourceType!=='blog')pbRestoreIso(fresh,prevScheduledAt);
        }
      });
    }
  }catch(e){pbToast('Не удалось перенести: '+e.message,{bad:true});}
}
async function pbRestoreIso(item,iso){
  try{
    if(item.sourceType==='threads')await thApi('update',{id:item.sourceId,scheduledAt:iso||null});
    else await scApi('posts/update',{id:item.sourceId,scheduledAt:iso||null});
    await loadPublications(true);pbToast('Возвращено обратно');
  }catch(e){pbToast('Ошибка отмены: '+e.message,{bad:true});}
}

function pbBindDragItems(root){
  root.querySelectorAll('[data-pb-item]').forEach(function(el){
    var item=pbItems.find(function(x){return x.id===el.dataset.pbItem;});if(!item)return;
    el.addEventListener('mouseenter',function(){pbShowPeek(item,el);});
    el.addEventListener('mouseleave',pbHidePeek);
    if(el.getAttribute('draggable')==='true'){
      el.addEventListener('dragstart',function(e){
        pbHidePeek();pbDragId=item.id;el.classList.add('dragging');
        e.dataTransfer.effectAllowed='move';e.dataTransfer.setData('text/plain',item.id);
        if(item.date&&item.sourceType!=='blog'&&!pbBacklogOpen)document.getElementById('pb-unsched-drop').classList.add('visible');
      });
      el.addEventListener('dragend',function(){
        el.classList.remove('dragging');pbDragId=null;
        document.querySelectorAll('.pb-day.drag-over,.pb-backlog-rail.drag-over,.pb-unsched-drop.drag-over').forEach(function(n){n.classList.remove('drag-over');});
        document.getElementById('pb-unsched-drop').classList.remove('visible');
      });
    }
  });
}
function pbBindCalendarDnd(){
  var grid=document.getElementById('pb-cal-grid');if(!grid)return;
  pbBindDragItems(grid);
  grid.querySelectorAll('[data-pb-drop]').forEach(function(cell){
    cell.addEventListener('dragover',function(e){if(!pbDragId)return;e.preventDefault();cell.classList.add('drag-over');});
    cell.addEventListener('dragleave',function(e){if(!cell.contains(e.relatedTarget))cell.classList.remove('drag-over');});
    cell.addEventListener('drop',function(e){
      e.preventDefault();cell.classList.remove('drag-over');
      var id=pbDragId||e.dataTransfer.getData('text/plain');
      var item=pbItems.find(function(x){return x.id===id;});
      if(item&&item.date!==cell.dataset.pbDrop)pbApplyDateMove(item,cell.dataset.pbDrop,item.time,false);
    });
  });
}

/* Day overflow popover */
function pbOpenDayPop(date,anchor){
  pbHidePeek();
  var pop=document.getElementById('pb-day-pop');
  var dayItems=pbFiltered().filter(function(i){return i.date===date;}).sort(function(a,b){return String(a.time||'').localeCompare(String(b.time||''));});
  pop.innerHTML='<div class="pb-day-pop-head"><span>'+pbEsc(pbDate(date,true))+'</span><button type="button" class="pb-icon-btn" id="pb-pop-x" style="width:24px;height:24px;font-size:15px;">×</button></div>'+dayItems.map(pbPillHtml).join('');
  var r=anchor.getBoundingClientRect();
  pop.style.left=Math.min(Math.max(12,r.left),window.innerWidth-298)+'px';
  pop.style.top=Math.min(r.bottom+6,window.innerHeight-240)+'px';
  pop.classList.add('open');
  pop.querySelector('#pb-pop-x').onclick=function(){pop.classList.remove('open');};
  pbBindDragItems(pop);
  pop.querySelectorAll('[data-pb-item]').forEach(function(el){el.onclick=function(){pop.classList.remove('open');pbOpenDrawer(el.dataset.pbItem);};});
}

/* Quick add on a specific calendar day */
function pbOpenQuickAdd(date){
  var undated=pbItems.filter(function(i){return !i.date&&['queued','draft'].indexOf(i.status)!==-1&&pbCanMove(i);});
  var defTime=(pbState.threads&&pbState.threads.settings&&pbState.threads.settings.postTime)||'18:30';
  var bg=scModal(
    '<h3 class="sc-dialog-title">'+pbEsc(pbDate(date,true))+'</h3>'
    +'<div class="pb-field"><div class="pb-field-top"><span>Новый пост в Threads</span><span>'+pbEsc(defTime)+' МСК</span></div><textarea id="pb-qa-text" placeholder="Текст поста…"></textarea></div>'
    +(undated.length?'<div class="pb-field" style="margin-top:14px;"><span>Или поставить из очереди «Без даты»</span><div style="display:flex;flex-direction:column;gap:6px;margin-top:2px;">'+undated.slice(0,5).map(function(i){return '<button type="button" class="pb-backlog-item" style="background:var(--pb-gray);" data-pb-pick-u="'+pbEsc(i.id)+'"><span class="pb-pill-icons">'+i.channels.map(function(k){return pbIcon(k,'color');}).join('')+'</span><span class="pb-backlog-title">'+pbEsc(i.title)+'</span></button>';}).join('')+'</div></div>':''),
    async function(box){
      var txt=box.querySelector('#pb-qa-text').value.trim();
      if(!txt)throw new Error('Введите текст поста');
      var iso=PB_MSK_TO_ISO(date+'T'+defTime);
      if(!iso||iso<=new Date().toISOString())throw new Error('Для нового поста выберите время в будущем');
      var res=await thApi('add',{text:txt,scheduledAt:iso});
      if(res.ok===false)throw new Error(res.message||'Не удалось добавить');
      pbToast('Пост запланирован на '+pbDate(date,false));
      await loadPublications(true);
    }
  );
  bg.querySelectorAll('[data-pb-pick-u]').forEach(function(btn){
    btn.onclick=function(){
      var item=pbItems.find(function(x){return x.id===btn.dataset.pbPickU;});
      bg.remove();
      if(item)pbApplyDateMove(item,date,null,false);
    };
  });
}

function pbOpenChannelsModal(){
  var bg=scModal(
    '<h3 class="sc-dialog-title">Каналы публикаций</h3>'
    +'<div class="pb-ch-grid">'
    +'<div class="pb-ch-card">'+pbIcon('blog','color')+'<div><strong>Блог сайта</strong><small style="color:var(--pb-green);">Активен</small></div></div>'
    +'<div class="pb-ch-card">'+pbIcon('threads','color')+'<div><strong>Threads</strong><small style="color:var(--pb-green);">Активен</small></div></div>'
    +'<div class="pb-ch-card">'+pbIcon('instagram','color')+'<div><strong>Instagram</strong><small style="color:var(--pb-green);">Активен</small></div></div>'
    +'<div class="pb-ch-card">'+pbIcon('youtube','color')+'<div><strong>YouTube</strong><small style="color:var(--pb-green);">Активен</small></div></div>'
    +'<div class="pb-ch-card soon">'+pbIcon('telegram','color')+'<div><strong>Telegram</strong><small>Подключим позже</small></div></div>'
    +'<div class="pb-ch-card soon">'+pbIcon('vk','color')+'<div><strong>VK</strong><small>Подключим позже</small></div></div>'
    +'<div class="pb-ch-card soon">'+pbIcon('tiktok','color')+'<div><strong>TikTok</strong><small>Подключим позже</small></div></div>'
    +'<div class="pb-ch-card soon">'+pbIcon('dzen','color')+'<div><strong>Дзен</strong><small>Подключим позже</small></div></div>'
    +'</div>',
    async function(){return true;}
  );
  var ok=bg.querySelector('[data-ok]');if(ok)ok.style.display='none';
}

/* Unified Slide-Over Inspector Drawer (Inline Edit for Blog, Threads & Videos!) */
function pbCloseDrawer(){var el=document.getElementById('pb-drawer-bg');if(el)el.remove();pbOpenId='';if(window.__pbPreviousFocus&&window.__pbPreviousFocus.isConnected)window.__pbPreviousFocus.focus();}
function pbOpenDrawer(id){
  var item=pbItems.find(function(i){return i.id===id;});if(!item)return;
  pbCloseDrawer();pbHidePeek();window.__pbPreviousFocus=document.activeElement;pbOpenId=id;
  var bg=document.createElement('div');bg.id='pb-drawer-bg';bg.className='pb-drawer-backdrop';
  var editable=pbCanMove(item), today=PB_DAY(Date.now());
  var rawSocial=item.sourceType==='social'?((pbState.social&&pbState.social.posts||[]).find(function(p){return String(p.id)===item.sourceId;})||{}):null;
  var rawThreads=item.sourceType==='threads'?((pbState.threads&&pbState.threads.posts||[]).find(function(p){return String(p.id)===item.sourceId;})||{}):null;

  var media='';
  if(item.previewUrl)media='<video class="pb-drawer-preview" style="max-height:240px;object-fit:contain;" controls playsinline preload="none" src="'+pbEsc(item.previewUrl)+'"'+(item.thumbnail?' poster="'+pbEsc(item.thumbnail)+'"':'')+'></video>';
  else if(item.thumbnail&&item.sourceType!=='threads')media='<img class="pb-drawer-preview" src="'+pbEsc(item.thumbnail)+'" alt="" onerror="this.style.display=\'none\'">';

  var errBox='';
  if(item.error||item.paused){
    var retryHtml='';
    if(item.sourceType==='social'&&rawSocial&&item.status==='failed'){
      if(item.channels.indexOf('instagram')!==-1&&rawSocial.instagramStatus!=='published'&&rawSocial.instagramStatus!=='processing'){
        retryHtml+='<button type="button" class="btn-action btn-primary" data-pb-retry="instagram">'+(rawSocial.instagramNeedsReview?'Новая публикация IG':'Повторить Instagram')+'</button>';
      }
      if(item.channels.indexOf('youtube')!==-1&&rawSocial.youtubeStatus!=='published'&&rawSocial.youtubeStatus!=='processing'){
        retryHtml+='<button type="button" class="btn-action btn-primary" data-pb-retry="youtube">'+(rawSocial.youtubeNeedsReview?'Новая публикация YT':'Повторить YouTube')+'</button>';
      }
    }
    errBox='<div class="pb-drawer-errbox">'+(item.error?'<div>'+pbEsc(item.error)+'</div>':'')+(item.paused?'<div>Автопубликация канала на паузе.</div>':'')+(retryHtml?'<div style="display:flex;gap:8px;flex-wrap:wrap;">'+retryHtml+'</div>':'')+'</div>';
  }

  var thImgUrl=rawThreads&&typeof rawThreads.imageUrl==='string'&&rawThreads.imageUrl.toLowerCase().startsWith('https://')?rawThreads.imageUrl:'';
  function thImgHtml(src,busy){
    var safe=src?pbEsc(src):'';
    var prev=safe?'<a href="'+safe+'" target="_blank" rel="noopener"><img src="'+safe+'" alt="Картинка поста"></a>':'';
    if(!editable)return prev||'<span style="font-size:12px;color:var(--pb-muted);">Без картинки</span>';
    var dis=busy?' disabled':'';
    return prev+'<input hidden type="file" accept="image/jpeg,image/png,image/webp" id="pb-th-file">'
      +'<button type="button" class="btn-action" id="pb-th-choose"'+dis+'>'+(busy?'Сохраняю…':safe?'Заменить картинку':'Прикрепить картинку')+'</button>'
      +(safe?'<button type="button" class="btn-action" id="pb-th-rmimg"'+dis+'>Убрать</button>':'');
  }

  var fields='';
  if(item.sourceType==='blog'){
    fields='<h4>'+pbEsc(item.title)+'</h4>'
      +(item.text?'<div class="pb-detail-text">'+pbEsc(item.text)+'</div>':'')
      +'<div style="display:flex;gap:10px;align-items:center;font-size:12px;color:var(--pb-muted);flex-wrap:wrap;">'
      +(item.readingMinutes?'<span>'+item.readingMinutes+' мин</span><span>·</span>':'')
      +'<span>18:00 МСК · pdd-drive.app</span>'
      +(item.permalink?'<span>·</span><a href="'+pbEsc(item.permalink)+'" target="_blank" rel="noopener" style="color:var(--pb-blue);text-decoration:none;font-weight:580;">Открыть ↗</a>':'')
      +'</div>'
      +'<label class="pb-field"><span>Дата статьи · МСК</span><input id="pb-d-date" type="date" value="'+pbEsc(item.date||'')+'" required></label>'
      +'<div class="pb-qdates"><button type="button" class="pb-qchip" data-qd="0">Сегодня</button><button type="button" class="pb-qchip" data-qd="1">Завтра</button><button type="button" class="pb-qchip" data-qd="3">+3 дня</button><button type="button" class="pb-qchip" data-qd="7">+неделя</button></div>';
  }else if(item.sourceType==='threads'){
    fields='<div class="pb-field"><div class="pb-field-top"><span>Текст поста'+(item.accountName?' · @'+pbEsc(item.accountName):'')+'</span><span id="pb-d-chars" style="font-variant-numeric:tabular-nums;">'+item.text.length+' / 500</span></div>'
      +'<textarea id="pb-d-text" rows="6"'+(editable?'':' disabled')+'>'+pbEsc(item.text)+'</textarea></div>'
      +'<div class="pb-field"><span>Картинка</span><div class="pb-th-img" id="pb-th-imgbox">'+thImgHtml(thImgUrl,false)+'</div></div>'
      +'<div class="pb-field"><span>Дата и время · МСК</span><div class="pb-date-grid"><input id="pb-d-date" type="date" value="'+pbEsc(item.date||'')+'"'+(editable?'':' disabled')+'><input id="pb-d-time" type="time" value="'+pbEsc(item.time||pbDefaultTime(item))+'"'+(editable?'':' disabled')+'></div></div>'
      +(editable?'<div class="pb-qdates"><button type="button" class="pb-qchip" data-qd="0">Сегодня</button><button type="button" class="pb-qchip" data-qd="1">Завтра</button><button type="button" class="pb-qchip" data-qd="2">+2 дня</button>'+(item.date?'<button type="button" class="pb-qchip" data-qd="clear">Снять дату</button>':'')+'</div>':'');
  }else{
    var hasIg=item.channels.indexOf('instagram')!==-1, hasYt=item.channels.indexOf('youtube')!==-1;
    var fmtEditable=editable&&rawSocial&&rawSocial.youtubeStatus!=='published'&&!rawSocial.youtubeVideoId&&!rawSocial.youtubeNeedsReview;
    var ytFmt=(rawSocial&&rawSocial.youtubeFormat)==='video'?'video':'shorts';
    fields='<div class="pb-field"><div class="pb-field-top"><span>Площадки</span><span style="font-weight:450;color:var(--pb-muted);">'+pbEsc(item.fileName||'')+'</span></div>'
      +'<div class="pb-targets"><button type="button" class="pb-target'+(hasIg?' on':'')+'" data-pb-ch="instagram"'+(editable?'':' disabled')+'>'+pbIcon('instagram','color')+'Instagram<span class="pb-target-dot">✓</span></button>'
      +'<button type="button" class="pb-target'+(hasYt?' on':'')+'" data-pb-ch="youtube"'+(editable?'':' disabled')+'>'+pbIcon('youtube','color')+'YouTube<span class="pb-target-dot">✓</span></button></div></div>'
      +'<div class="pb-field" id="pb-d-fmt-wrap"'+(hasYt?'':' hidden')+'><span>Формат YouTube</span><select id="pb-d-fmt"'+(fmtEditable?'':' disabled')+'><option value="shorts"'+(ytFmt!=='video'?' selected':'')+'>Shorts (9:16)</option><option value="video"'+(ytFmt==='video'?' selected':'')+'>Обычное видео (16:9)</option></select></div>'
      +'<label class="pb-field"><span>Заголовок YouTube</span><input id="pb-d-title" value="'+pbEsc((rawSocial&&rawSocial.title)||item.title)+'"'+(editable?'':' disabled')+'></label>'
      +'<label class="pb-field"><span>Описание / подпись</span><textarea id="pb-d-text" rows="4"'+(editable?'':' disabled')+'>'+pbEsc(item.text)+'</textarea></label>'
      +'<label class="pb-field"><span>Теги YouTube</span><input id="pb-d-tags" value="'+pbEsc((rawSocial&&rawSocial.youtubeTags)||'')+'" placeholder="через запятую"'+(editable?'':' disabled')+'></label>'
      +'<div class="pb-field"><span>Дата и время · МСК</span><div class="pb-date-grid"><input id="pb-d-date" type="date" value="'+pbEsc(item.date||'')+'"'+(editable?'':' disabled')+'><input id="pb-d-time" type="time" value="'+pbEsc(item.time||pbDefaultTime(item))+'"'+(editable?'':' disabled')+'></div></div>'
      +(editable?'<div class="pb-qdates"><button type="button" class="pb-qchip" data-qd="0">Сегодня</button><button type="button" class="pb-qchip" data-qd="1">Завтра</button><button type="button" class="pb-qchip" data-qd="2">+2 дня</button>'+(item.date?'<button type="button" class="pb-qchip" data-qd="clear">Снять дату</button>':'')+'</div>':'');
  }

  var links='';
  if(item.sourceType==='social'&&item.permalinks){
    if(item.permalinks.instagram)links+='<a class="btn-action" href="'+pbEsc(item.permalinks.instagram)+'" target="_blank" rel="noopener">Instagram ↗</a>';
    if(item.permalinks.youtube)links+='<a class="btn-action" href="'+pbEsc(item.permalinks.youtube)+'" target="_blank" rel="noopener">YouTube ↗</a>';
  }else if(item.sourceType==='threads'&&item.permalink){
    links='<a class="btn-action" href="'+pbEsc(item.permalink)+'" target="_blank" rel="noopener">Открыть ↗</a>';
  }

  bg.innerHTML='<aside class="pb-drawer" role="dialog" aria-modal="true" aria-label="Редактирование публикации">'
    +'<div class="pb-drawer-head"><div class="pb-drawer-head-left">'+pbTags(item,false)+pbStatus(item)+'</div><button type="button" class="pb-icon-btn" id="pb-drawer-close" aria-label="Закрыть">×</button></div>'
    +'<form id="pb-drawer-form" style="display:flex;flex-direction:column;flex:1;min-height:0;">'
    +'<div class="pb-drawer-body">'+errBox+media+fields+'<div class="pb-drawer-error" id="pb-d-err" role="alert"></div></div>'
    +'<div class="pb-drawer-footer">'
    +(editable?'<button type="submit" class="btn-action btn-primary" id="pb-d-save">Сохранить</button>':'')
    +(editable&&item.sourceType!=='blog'?'<button type="button" class="btn-action" id="pb-d-pub">'+(item.status==='failed'?'Повторить':'Опубликовать сейчас')+'</button>':'')
    +links
    +'<button type="button" class="pb-del-btn" id="pb-d-del" title="Удалить" aria-label="Удалить"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/><path d="M10 11v6M14 11v6"/></svg></button>'
    +'</div></form></aside>';

  document.body.appendChild(bg);
  bg.addEventListener('click',function(e){if(e.target===bg)pbCloseDrawer();});
  bg.querySelector('#pb-drawer-close').onclick=pbCloseDrawer;

  var txtEl=bg.querySelector('#pb-d-text'), chEl=bg.querySelector('#pb-d-chars');
  if(txtEl&&chEl)txtEl.oninput=function(){chEl.textContent=txtEl.value.length+' / 500';};

  function bindThImg(){
    var box=bg.querySelector('#pb-th-imgbox');
    if(!box||!editable||item.sourceType!=='threads')return;
    var ch=box.querySelector('#pb-th-choose'), fi=box.querySelector('#pb-th-file'), rm=box.querySelector('#pb-th-rmimg');
    if(ch&&fi)ch.onclick=function(){fi.click();};
    if(fi)fi.onchange=async function(){
      if(!fi.files[0]||!window.thUploadImage)return;
      box.innerHTML=thImgHtml(thImgUrl,true);
      try{
        thImgUrl=await window.thUploadImage(item.sourceId,fi.files[0]);
        pbToast('Картинка прикреплена');
        loadPublications(true);
      }catch(ex){bg.querySelector('#pb-d-err').textContent='Картинка не загрузилась: '+ex.message;}
      box.innerHTML=thImgHtml(thImgUrl,false);bindThImg();
    };
    if(rm)rm.onclick=async function(){
      if(!window.thUploadImage)return;
      box.innerHTML=thImgHtml(thImgUrl,true);
      try{
        await window.thUploadImage(item.sourceId,null);
        thImgUrl='';
        pbToast('Картинка убрана');
        loadPublications(true);
      }catch(ex){bg.querySelector('#pb-d-err').textContent='Не удалось убрать картинку: '+ex.message;}
      box.innerHTML=thImgHtml(thImgUrl,false);bindThImg();
    };
  }
  bindThImg();

  bg.querySelectorAll('[data-qd]').forEach(function(btn){
    btn.onclick=function(){
      var di=bg.querySelector('#pb-d-date');if(!di)return;
      di.value=btn.dataset.qd==='clear'?'':pbAddDays(today,Number(btn.dataset.qd));
    };
  });

  bg.querySelectorAll('[data-pb-ch]').forEach(function(btn){
    btn.onclick=function(){
      btn.classList.toggle('on');
      var fw=bg.querySelector('#pb-d-fmt-wrap');
      var ytOn=!!bg.querySelector('[data-pb-ch="youtube"].on');
      if(fw)fw.hidden=!ytOn;
    };
  });

  async function saveChanges(){
    var err=bg.querySelector('#pb-d-err');err.textContent='';
    var dVal=(bg.querySelector('#pb-d-date')||{}).value||'';
    var tVal=(bg.querySelector('#pb-d-time')||{}).value||pbDefaultTime(item);
    if(item.sourceType==='blog'){
      if(!dVal){err.textContent='Укажите дату статьи';return false;}
      await adminFetchJson('/api/admin/blog/'+encodeURIComponent(item.sourceId),{method:'PUT',headers:{'content-type':'application/json'},body:JSON.stringify({datePublished:dVal})});
      return true;
    }
    var iso=null;
    if(dVal){
      iso=PB_MSK_TO_ISO(dVal+'T'+tVal);
      if(!iso){err.textContent='Укажите корректную дату и время';return false;}
      if(iso<=new Date().toISOString()&&iso!==item.scheduledAt){err.textContent='Выберите время в будущем';return false;}
    }
    if(item.sourceType==='threads'){
      await thApi('update',{id:item.sourceId,text:bg.querySelector('#pb-d-text').value,scheduledAt:iso});
      return true;
    }
    var targets=Array.from(bg.querySelectorAll('[data-pb-ch].on')).map(function(n){return n.dataset.pbCh;});
    if(!targets.length){err.textContent='Выберите хотя бы одну соцсеть';return false;}
    var patch={id:item.sourceId,title:bg.querySelector('#pb-d-title').value,caption:bg.querySelector('#pb-d-text').value,youtubeTags:bg.querySelector('#pb-d-tags').value,targets:targets,scheduledAt:iso};
    var fmtSel=bg.querySelector('#pb-d-fmt');
    if(fmtSel&&!fmtSel.disabled&&targets.indexOf('youtube')!==-1)patch.youtubeFormat=fmtSel.value;
    await scApi('posts/update',patch);
    return true;
  }

  bg.querySelector('#pb-drawer-form').onsubmit=async function(e){
    e.preventDefault();
    var btn=bg.querySelector('#pb-d-save');if(!btn||btn.disabled)return;
    btn.disabled=true;btn.textContent='Сохранение…';
    try{
      if(await saveChanges()){pbCloseDrawer();pbToast('Сохранено');await loadPublications(true);}
      else{btn.disabled=false;btn.textContent='Сохранить';}
    }catch(ex){bg.querySelector('#pb-d-err').textContent='Ошибка: '+ex.message;btn.disabled=false;btn.textContent='Сохранить';}
  };

  var pubBtn=bg.querySelector('#pb-d-pub');
  if(pubBtn)pubBtn.onclick=async function(){
    if(!confirm('Опубликовать прямо сейчас?'))return;
    pubBtn.disabled=true;
    try{
      if(!await saveChanges()){pubBtn.disabled=false;return;}
      var res=item.sourceType==='threads'?await thApi('publish-now',{ids:[item.sourceId]}):await scApi('posts/publish',{id:item.sourceId});
      if(res.ok===false)throw new Error(res.message||res.error||'Не удалось запустить');
      pbCloseDrawer();pbToast(res.message||'Публикация запущена');await loadPublications(true);
    }catch(ex){bg.querySelector('#pb-d-err').textContent=ex.message;pubBtn.disabled=false;}
  };

  bg.querySelectorAll('[data-pb-retry]').forEach(function(btn){
    btn.onclick=async function(){
      var plat=btn.dataset.pbRetry;
      var isYtRep=plat==='youtube'&&rawSocial&&rawSocial.youtubeNeedsReview&&rawSocial.youtubeVideoId;
      var isIgRep=plat==='instagram'&&rawSocial&&rawSocial.instagramNeedsReview;
      if(isYtRep&&!confirm('Проверить прежний ролик YouTube и создать новый, если недоступен?'))return;
      if(isIgRep&&!confirm('Создать новую запись Instagram? YouTube повторно публиковаться не будет.'))return;
      btn.disabled=true;
      try{
        var path=isYtRep?'posts/replace-youtube':isIgRep?'posts/replace-instagram':'posts/publish-platform';
        var res=await scApi(path,(isYtRep||isIgRep)?{id:item.sourceId,confirmReplacement:true}:{id:item.sourceId,platform:plat});
        if(res.ok===false)throw new Error(res.message||res.error||'Не удалось');
        pbCloseDrawer();pbToast(res.message||'Повтор запущен');await loadPublications(true);
      }catch(ex){bg.querySelector('#pb-d-err').textContent=ex.message;btn.disabled=false;}
    };
  });

  bg.querySelector('#pb-d-del').onclick=async function(){
    if(!confirm('Убрать публикацию из плана?'))return;
    try{
      if(item.sourceType==='blog')await adminFetchJson('/api/admin/blog/'+encodeURIComponent(item.sourceId),{method:'DELETE'});
      else if(item.sourceType==='threads')await thApi('bulk',{ids:[item.sourceId],action:'delete'});
      else await scApi('posts/bulk',{ids:[item.sourceId],action:'delete'});
      pbCloseDrawer();pbToast('Удалено');await loadPublications(true);
    }catch(ex){bg.querySelector('#pb-d-err').textContent=ex.message;}
  };
  bg.querySelector('#pb-drawer-close').focus();
}

(function(){
  var mount=document.getElementById('pb-workspace-mount');
  ['blog','threads','social'].forEach(function(k){var el=document.getElementById(k+'-view');if(el)mount.appendChild(el);});
  VIEW_TITLES.publications='Публикации';
  document.getElementById('pb-dd-th1').innerHTML=pbIcon('threads','color');
  document.getElementById('pb-dd-th2').innerHTML=pbIcon('threads','color');
  document.getElementById('pb-dd-yt').innerHTML=pbIcon('youtube','color');

  document.querySelectorAll('.sidebar-menu .nav-item').forEach(function(btn){
    btn.addEventListener('click',function(){
      var active=btn.dataset.feature==='publications';
      document.getElementById('publications-view').style.display=active?'block':'none';
      if(active)pubOpen(pbRouteWorkspace(),false);
      else{pbCloseDrawer();pbHidePeek();pbSyncViewport();}
    });
  });
  document.querySelectorAll('[data-pb-workspace]').forEach(function(btn){
    btn.onclick=function(){pubOpen(btn.dataset.pbWorkspace,true);};
    btn.onkeydown=function(e){if(['ArrowLeft','ArrowRight'].indexOf(e.key)===-1)return;e.preventDefault();var all=Array.from(document.querySelectorAll('[data-pb-workspace]')),idx=all.indexOf(btn);var next=all[(idx+(e.key==='ArrowRight'?1:-1)+all.length)%all.length];next.click();next.focus();};
  });
  document.querySelectorAll('[data-pb-mode]').forEach(function(btn){
    btn.onclick=function(){pbMode=btn.dataset.pbMode;pbPage=0;localStorage.setItem('pdd-publications-mode-v2',pbMode);pbRender();};
  });
  document.getElementById('pb-refresh').onclick=function(){
    if(pbWorkspace==='plan')loadPublications(true);
    else if(pbWorkspace==='blog')loadBlogArticles(true);
    else if(pbWorkspace==='threads')loadThreads(true);
    else loadSocial(true);
  };
  document.getElementById('pb-err-chip').onclick=function(){pbOnlyFailed=!pbOnlyFailed;if(pbOnlyFailed)pbChannel='all';if(pbWorkspace!=='plan')pubOpen('plan',true);else pbRender();};
  document.getElementById('pb-search').oninput=function(){pbPage=0;pbRender();};
  document.getElementById('pb-backlog-toggle').onclick=function(){pbBacklogOpen=!pbBacklogOpen;pbRender();};
  document.getElementById('pb-backlog-close').onclick=function(){pbBacklogOpen=false;pbRender();};

  var cMenu=document.getElementById('pb-create-menu');
  document.getElementById('pb-create-btn').onclick=function(e){e.stopPropagation();cMenu.classList.toggle('open');};
  cMenu.onclick=function(e){
    var b=e.target.closest('[data-pb-create]');if(!b)return;
    cMenu.classList.remove('open');
    var a=b.dataset.pbCreate;
    if(a==='threads-one')pbOpenQuickAdd(pbAddDays(PB_DAY(Date.now()),1));
    else if(a==='threads-batch'){var addBtn=document.getElementById('th-add');if(addBtn)addBtn.click();}
    else if(a==='video-sync'){var syncBtn=document.getElementById('sc-sync');if(syncBtn)syncBtn.click();}
    else if(a==='channels')pbOpenChannelsModal();
  };

  document.getElementById('pb-channels').onclick=function(e){
    var ch=e.target.closest('[data-pb-channel]');
    if(ch){pbChannel=ch.dataset.pbChannel;pbOnlyFailed=false;pbPage=0;pbRender();return;}
    if(e.target.closest('[data-pb-clear-err]')){pbOnlyFailed=false;pbRender();return;}
    if(e.target.closest('[data-pb-add-ch]'))pbOpenChannelsModal();
  };

  function shiftMonth(delta){var d=new Date(pbMonth+'-15T12:00:00Z');d.setUTCMonth(d.getUTCMonth()+delta);pbMonth=d.toISOString().slice(0,7);pbPage=0;pbRender();}
  document.getElementById('pb-prev').onclick=function(){shiftMonth(-1);};
  document.getElementById('pb-next').onclick=function(){shiftMonth(1);};

  var content=document.getElementById('pb-plan-content');
  content.onclick=function(e){
    var item=e.target.closest('[data-pb-item]');if(item){pbOpenDrawer(item.dataset.pbItem);return;}
    var add=e.target.closest('[data-pb-add-day]');if(add){pbOpenQuickAdd(add.dataset.pbAddDay);return;}
    var more=e.target.closest('[data-pb-more]');if(more){pbOpenDayPop(more.dataset.pbMore,more);return;}
    var page=e.target.closest('[data-pb-page]');if(page){pbPage+=Number(page.dataset.pbPage);pbRender();return;}
    var day=e.target.closest('[data-pb-drop]');
    if(day&&window.innerWidth<=760){pbMobDay=day.dataset.pbDrop;pbCalendar(pbFiltered());}
  };
  content.onkeydown=function(e){if((e.key==='Enter'||e.key===' ')&&e.target.matches('[data-pb-item][role="button"]')){e.preventDefault();pbOpenDrawer(e.target.dataset.pbItem);}};

  /* Backlog & Unschedule dropzones */
  ['pb-backlog-rail','pb-unsched-drop'].forEach(function(id){
    var z=document.getElementById(id);
    z.addEventListener('dragover',function(e){if(!pbDragId)return;e.preventDefault();z.classList.add('drag-over');});
    z.addEventListener('dragleave',function(e){if(!z.contains(e.relatedTarget))z.classList.remove('drag-over');});
    z.addEventListener('drop',function(e){
      e.preventDefault();z.classList.remove('drag-over');
      var pid=pbDragId||e.dataTransfer.getData('text/plain');
      var item=pbItems.find(function(x){return x.id===pid;});
      if(item&&item.date)pbApplyDateMove(item,null,null,false);
    });
  });

  document.getElementById('pb-backlog-list').onclick=function(e){var it=e.target.closest('[data-pb-item]');if(it)pbOpenDrawer(it.dataset.pbItem);};
  document.addEventListener('click',function(e){
    if(!e.target.closest('.pb-dd-wrap'))cMenu.classList.remove('open');
    if(!e.target.closest('#pb-day-pop')&&!e.target.closest('[data-pb-more]'))document.getElementById('pb-day-pop').classList.remove('open');
  });
  document.addEventListener('keydown',function(e){
    if(e.key==='Escape'){pbCloseDrawer();pbHidePeek();cMenu.classList.remove('open');document.getElementById('pb-day-pop').classList.remove('open');}
  });
  document.addEventListener('pdd:publications-changed',function(){pbLoaded=false;if(currentFeature==='publications'&&pbWorkspace==='plan')loadPublications(true);});
  function route(){if(location.hash.split('/')[0]==='#publications'&&currentFeature==='publications')pubOpen(pbRouteWorkspace(),false);}
  window.addEventListener('popstate',route);window.addEventListener('hashchange',route);
})();
`;
export const PUBLICATIONS_CLIENT_JS = PUBLICATIONS_DATA_CLIENT_JS + '\n' + CLIENT;
