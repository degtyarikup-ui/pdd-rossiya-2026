import { reportRefreshButton, reportUpdatedLabel } from './admin_report_controls.js';
import { BRAND_SVGS, PLATEGA_LOGO } from './brand_icons.js';
import { splitProfit } from './economy_shares.js';

// Экономика: итог периода и единый журнал с отдельным учётом переводов и комиссий.
export const ECONOMY_NAV_HTML = String.raw`
<button class="nav-item" data-feature="economy"><svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M12 2v20M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg><span>Экономика</span></button>`;

export const ECONOMY_VIEW_HTML = String.raw`
<div id="economy-view" style="display:none">
<style>
#economy-view{color:var(--text,#17191E);--ec-muted:#747B88;--ec-line:#EDF0F3;--ec-soft:#F4F6F9;--ec-blue:#0574F8;--ec-red:#C54C35}
#economy-view [hidden]{display:none!important}#economy-view button{cursor:pointer}#economy-view button:disabled{cursor:default}#economy-view .admin-refresh-button:disabled{cursor:progress}
.ec-toolbar,.ec-actions,.ec-head,.ec-pager{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap}.ec-actions{justify-content:flex-end;gap:8px}.ec-toolbar{margin-bottom:16px}.ec-period-note{font-size:11px;color:var(--ec-muted);margin:0 0 15px}.ec-seg{display:flex;gap:3px;padding:4px;background:#E9ECF1;border-radius:11px;width:fit-content;max-width:100%}
#economy-view .ec-seg button{border:0;padding:8px 12px;min-height:34px;border-radius:8px;background:transparent;color:var(--ec-muted);font-size:11.5px;font-weight:550;white-space:nowrap}#economy-view .ec-seg button.active{background:#17191E;color:white}
#economy-view .ec-card{background:#fff;border-radius:20px;padding:23px 24px;min-width:0}.ec-kpi-label{font-size:13px;color:var(--ec-muted);font-weight:500}.ec-value{font-variant-numeric:tabular-nums;overflow-wrap:anywhere}.ec-caption{font-size:11px;color:var(--ec-muted);line-height:1.5}.ec-caption:empty{display:none}
.ec-head{margin-bottom:18px;min-height:34px}.ec-head h2{font-size:15px;letter-spacing:-.3px;font-weight:600;margin:0}.ec-head-title{display:flex;align-items:center;gap:8px}.ec-head-title .ec-caption{font-variant-numeric:tabular-nums}
.ec-ledger-tools{display:flex;gap:10px;align-items:center;margin-bottom:18px}.ec-search{width:100%;min-width:0;flex:1;padding:9px 12px}.ec-ledger-tools select{padding:9px 11px;max-width:160px}.ec-check{display:flex;align-items:center;gap:6px;font-size:11px;color:var(--ec-muted);white-space:nowrap}.ec-check input{margin:0}
.ec-table-wrap{max-width:100%;overflow:auto}.ec-table{border-collapse:collapse;width:100%;font-size:12px;line-height:1.5}#economy-view .ec-table th{font-size:10px;color:#89919F;font-weight:500;letter-spacing:.3px;text-align:left;padding:0 12px 11px 0;white-space:nowrap}#economy-view .ec-table td{border-top:1px solid var(--ec-line);padding:14px 12px 14px 0;vertical-align:middle;font-weight:450}#economy-view .ec-table th:last-child,#economy-view .ec-table td:last-child{padding-right:0}.ec-table .ec-money{text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums;font-weight:550}.ec-table .ec-date{font-size:11px;color:var(--ec-muted);white-space:nowrap;width:100px}.ec-table .ec-cell-action{width:32px;text-align:right}.ec-name{min-width:120px;max-width:420px;overflow-wrap:anywhere}.ec-sub{display:block;color:var(--ec-muted);font-size:10.5px;font-weight:400;margin-top:3px}.ec-kind{font-size:11px;color:var(--ec-muted);white-space:nowrap}.ec-money.income{color:#16865F}.ec-money.commission,.ec-money.expense{color:#444C59}
#economy-view .ec-row-title{border:0;background:none;padding:0;color:inherit;font-size:12px;font-weight:550;text-align:left;line-height:1.5;max-width:100%;overflow-wrap:anywhere}#economy-view .ec-row-title:hover{color:var(--ec-blue)}.ec-badge{display:inline-block;font-size:10px;color:#8791A0;font-weight:400;margin-left:6px}.ec-badge.test{color:#A66A12}#economy-view .ec-edit{display:inline-flex;align-items:center;justify-content:center;border:0;background:#F3F5F8;color:#717D90;width:32px;height:32px;border-radius:9px;padding:7px;flex-shrink:0}#economy-view .ec-edit:hover{background:#E8F1FF;color:var(--ec-blue)}.ec-edit svg{width:14px;height:14px}.ec-empty{text-align:center;padding:36px 12px!important;color:var(--ec-muted);font-size:12px}.ec-pager{margin-top:15px;font-size:11px;color:var(--ec-muted)}.ec-pager .ec-actions{gap:6px}
/* A shared operation colour in the overview and the journal. */
#ec-receipts-body tr,.ec-recent-row{--ec-operation:#137A54;--ec-operation-bg:#E8F5EE}
#economy-view [data-row-kind="expense"],#economy-view [data-row-kind="development"]{--ec-operation:#B44337;--ec-operation-bg:#FCEEEA}
#economy-view [data-row-kind="withdrawal"]{--ec-operation:#1D60B4;--ec-operation-bg:#EAF2FF}
#economy-view [data-row-kind="commission"]{--ec-operation:#94620B;--ec-operation-bg:#FFF3DC}
.ec-source-logo{display:inline-flex;width:14px;height:14px;vertical-align:-3px;margin-right:4px;align-items:center;justify-content:center}.ec-source-logo svg,.ec-source-logo img{display:block;width:14px;height:14px}
.ec-operation{display:flex;align-items:center;gap:12px;min-width:0}.ec-operation-text{min-width:0;flex:1}.ec-operation-icon{display:inline-flex;align-items:center;justify-content:center;flex:0 0 36px;width:36px;height:36px;border-radius:11px;background:var(--ec-operation-bg);color:var(--ec-operation)}.ec-operation-icon svg{width:19px;height:19px}
#ec-receipts-body .ec-row-title{font-size:13px;font-weight:650}#ec-receipts-body .ec-sub{font-size:11px;margin-top:4px}
.ec-type-badge{display:inline-flex;align-items:center;white-space:nowrap;padding:5px 9px;border-radius:7px;background:var(--ec-operation-bg);color:var(--ec-operation);font-size:11px;font-weight:600;line-height:1.35}
#economy-view #ec-receipts-body .ec-money{font-size:14px;font-weight:650;color:var(--ec-operation)}#ec-receipts-body .ec-money .ec-sub{font-size:10.5px;font-weight:450}
#ec-receipts-body tr:hover{background:#FAFBFD}#ec-receipts-body .ec-row-title:focus-visible{outline:2px solid var(--ec-blue);outline-offset:4px;border-radius:3px}
.ec-disclosure{background:#fff;border-radius:18px;margin-top:14px}.ec-disclosure>summary{display:flex;align-items:center;gap:12px;list-style:none;cursor:pointer;padding:18px 24px;font-size:12px;font-weight:550}.ec-disclosure>summary::-webkit-details-marker{display:none}.ec-disclosure>summary:after{content:'+';margin-left:auto;color:#89919F;font-size:18px;font-weight:400}.ec-disclosure[open]>summary:after{content:'−'}.ec-disclosure-body{padding:0 24px 22px}.ec-register-tools{display:flex;justify-content:space-between;gap:12px;align-items:center;margin:0 0 14px}.ec-register-tools select{padding:8px 12px}.ec-register-note{font-size:11px;color:var(--ec-muted);margin-top:13px}.ec-planner-grid{display:grid;grid-template-columns:1fr 1fr;gap:24px}.ec-planner-grid>div+div{border-left:1px solid var(--ec-line);padding-left:24px}.ec-plan-title{font-size:12px;font-weight:550;margin-bottom:10px}.ec-plan-amount{font-size:25px;font-weight:580;letter-spacing:-.7px;margin-bottom:8px}.ec-plan-controls{display:grid;grid-template-columns:1fr 1fr;gap:12px}.ec-plan-numbers{display:grid;grid-template-columns:1fr 1fr;gap:14px;margin-top:16px}.ec-plan-numbers strong{display:block;font-size:18px;font-weight:570;margin-top:4px;color:#343B49}.ec-plan-controls label{font-size:11px;color:var(--ec-muted);display:flex;flex-direction:column;gap:6px}.ec-plan-controls input{padding:9px 12px;box-sizing:border-box;width:100%}
.ec-platega-balances{display:grid;grid-template-columns:repeat(auto-fit,minmax(140px,1fr));gap:12px}.ec-platega-balance{padding:14px 16px;background:var(--ec-soft);border-radius:12px}.ec-platega-balance strong{display:block;font-size:21px;font-weight:570;letter-spacing:-.4px;margin:4px 0;font-variant-numeric:tabular-nums}.ec-platega-status{font-size:11px;color:var(--ec-muted);min-width:0}.ec-platega-status.error{color:var(--ec-red)}.ec-feedback{display:flex;align-items:center;justify-content:space-between;gap:12px;background:#E9F6EF;color:#16774F;font-size:12px;padding:12px 16px;margin-bottom:15px;border-radius:12px}.ec-feedback.error{background:#FCEDE8;color:#B1432D}.ec-feedback button{border:0;background:none;color:inherit;font-size:18px;padding:0;line-height:1}
#ec-dialog{margin:auto;padding:0;border:0;border-radius:22px;width:min(460px,calc(100% - 32px));max-height:calc(100svh - 32px);overflow:auto;color:#17191E;background:#fff;box-shadow:0 20px 80px #17223622}#ec-dialog::backdrop{background:#17223655;backdrop-filter:blur(3px)}#ec-form{padding:26px}#ec-dialog h2{font-size:21px;font-weight:600;letter-spacing:-.6px;margin:0 0 21px}.ec-form-grid{display:grid;grid-template-columns:1fr 1fr;gap:15px}.ec-field{display:flex;flex-direction:column;gap:7px;font-size:11px;font-weight:500;color:#6D7583;min-width:0}.ec-field.full{grid-column:1/-1}.ec-field input,.ec-field select{width:100%;box-sizing:border-box;padding:11px 12px;font-weight:450}.ec-form-check{display:flex;align-items:center;gap:8px;grid-column:1/-1;font-size:12px;color:#555E6E}.ec-form-preview{grid-column:1/-1;background:var(--ec-soft);border-radius:11px;padding:13px;font-size:12px;color:var(--ec-muted);line-height:1.65}.ec-share-fields,.ec-share-add,.ec-fund-field{grid-column:1/-1}.ec-fund-field:has(input[type="hidden"]){display:none}.ec-share-add{justify-self:start}.ec-share-fields{display:grid;gap:14px}.ec-share-row{display:grid;grid-template-columns:minmax(0,1fr) 72px auto;align-items:end;gap:8px}.ec-preview-line>span{min-width:0;overflow-wrap:anywhere}.ec-preview-line> b{white-space:nowrap}.ec-preview-line{display:flex;align-items:center;justify-content:space-between;gap:10px}.ec-form-preview b{font-weight:600;color:#343B49;font-variant-numeric:tabular-nums}.ec-form-actions{display:flex;align-items:center;justify-content:flex-end;gap:8px;flex-wrap:wrap;margin-top:23px}.ec-form-actions #ec-delete{margin-right:auto}.ec-form-error{font-size:12px;color:#B1432D;background:#FCEDE8;padding:11px 12px;border-radius:10px;margin-top:16px}.ec-form-note{font-size:11px;color:var(--ec-muted);margin:13px 0 0;line-height:1.5}.ec-settings-extra{grid-column:1/-1;border-top:1px solid var(--ec-line);padding-top:12px}.ec-settings-extra summary{cursor:pointer;font-size:12px;font-weight:500;color:#555E6E}.ec-settings-extra .ec-form-grid{margin-top:16px}.ec-detail-list{grid-column:1/-1;margin:0;display:grid;grid-template-columns:1fr auto;gap:12px 18px;font-size:12px}.ec-detail-list dt{color:var(--ec-muted)}.ec-detail-list dd{margin:0;text-align:right;overflow-wrap:anywhere;min-width:0;max-width:240px}.ec-detail-list .ec-wide{grid-column:1/-1;text-align:left}.ec-detail-copy{font:inherit;background:var(--ec-soft);border:0;padding:8px 10px;border-radius:8px;max-width:100%;overflow-wrap:anywhere;color:#576476;text-align:left}
@media(max-width:900px){.ec-planner-grid{grid-template-columns:1fr}.ec-planner-grid>div+div{border-left:0;border-top:1px solid var(--ec-line);padding:20px 0 0}}
@media(max-width:600px){#economy-view .ec-card{padding:18px}.ec-ledger-tools{flex-wrap:wrap;gap:9px}.ec-search{flex-basis:100%}.ec-ledger-tools select{flex:1;max-width:none}.ec-disclosure>summary{padding:18px}.ec-disclosure-body{padding:0 18px 20px}
 #economy-view .ec-table,#economy-view .ec-table tbody{display:block}#economy-view .ec-table thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}#economy-view .ec-table tr{display:grid;grid-template-columns:minmax(0,1fr) auto 28px;gap:5px 9px;padding:14px 0;border-top:1px solid var(--ec-line);align-items:center}#economy-view .ec-table td{border:0;padding:0;min-width:0}#economy-view .ec-table .ec-name{min-width:0;max-width:none;grid-column:1;grid-row:1}#economy-view .ec-table .ec-date{grid-column:1;grid-row:2;font-size:10.5px;width:auto}#economy-view .ec-table .ec-kind{grid-column:1;grid-row:3;font-size:10px}#economy-view .ec-table .ec-money{grid-column:2;grid-row:1/3;white-space:normal;overflow-wrap:anywhere;max-width:112px;font-size:12px}#economy-view .ec-table .ec-cell-action{grid-column:3;grid-row:1/3;width:auto}#economy-view .ec-table .ec-empty{grid-column:1/-1}.ec-table .ec-edit{width:28px!important;height:30px!important}#ec-form{padding:22px}.ec-detail-list dd{max-width:180px}}
@media(max-width:600px){.ec-operation{gap:8px;align-items:flex-start}.ec-operation-icon{flex-basis:28px;width:28px;height:28px;border-radius:9px;margin-top:1px}.ec-operation-icon svg{width:17px;height:17px}#ec-receipts-body .ec-row-title{font-size:12px}#ec-receipts-body .ec-sub{font-size:10px}#economy-view #ec-receipts-body .ec-date,#economy-view #ec-receipts-body .ec-kind{padding-left:36px}#economy-view #ec-receipts-body .ec-money{font-size:13px}.ec-type-badge{font-size:10px;padding:3px 7px}}
@media(max-width:370px){.ec-form-grid{gap:14px 10px}}
#economy-view [data-row-kind="payout"]{--ec-operation:#67429A;--ec-operation-bg:#F3EDFA}
.ec-toolbar{margin-bottom:18px}.ec-toolbar .ec-actions{flex-wrap:wrap;min-width:0;margin-left:auto}
#economy-view .ec-navigation{padding:4px;border-radius:12px}
#economy-view .ec-navigation button{font-size:13px;padding:8px 14px}
#ec-data-state{display:inline-flex}
#ec-month-switcher{align-items:stretch;position:relative;flex:none}
#ec-month-switcher .ec-month-step{display:grid;place-items:center;padding-inline:7px;min-width:28px}
.ec-month-step svg{width:14px;height:14px;fill:none;stroke:currentColor;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round}
#ec-month-switcher .ec-month-step:hover:enabled{color:var(--text);background:rgba(255,255,255,.6)}
#ec-month-switcher .ec-month-step:disabled{opacity:.35}
#ec-period-menu{position:relative}#ec-period-compact{display:none}
#ec-period-menu summary,#ec-breakdown summary{list-style:none;cursor:pointer}
#ec-period-menu summary::-webkit-details-marker,#ec-breakdown summary::-webkit-details-marker{display:none}
#ec-period-menu summary{display:flex;align-items:center;justify-content:center;gap:8px;padding:7px 10px;background:#fff;border-radius:9px;font-size:var(--admin-type-control,11.5px);font-weight:var(--admin-weight-semibold,650);line-height:1.25;white-space:nowrap}
#ec-period-menu summary i,#ec-breakdown>summary::after{content:'';width:6px;height:6px;border:solid currentColor;border-width:0 1.5px 1.5px 0;transform:translateY(-2px) rotate(45deg)}
#ec-period-menu[open] summary i,#ec-breakdown[open]>summary::after{transform:translateY(2px) rotate(225deg)}
.ec-period-options{position:absolute;top:calc(100% + 6px);right:0;z-index:5;width:210px;max-width:calc(100vw - 40px);padding:8px;background:white;border:1px solid var(--ec-line);border-radius:14px;box-shadow:0 10px 30px #1f293714}
#ec-period-tabs{display:grid}#ec-period-tabs button{border:0;background:none;text-align:left;padding:10px;border-radius:8px;font:inherit;font-size:13px;color:inherit}
#ec-period-tabs button.active,#ec-period-tabs button:hover{background:var(--ec-soft)}
.ec-period-options label{display:block;border-top:1px solid var(--ec-line);padding:10px 2px 6px;margin-top:6px;font-size:11px;color:var(--ec-muted)}
#ec-report-month{width:100%;box-sizing:border-box;font:inherit;font-size:13px;padding:8px;border:1px solid var(--ec-line);border-radius:8px;background:white}
#ec-period-note{margin:8px 2px 2px}
#economy-view .ec-summary{padding:0;overflow:hidden}
.ec-summary .ec-kpis{display:grid;grid-template-columns:1.15fr 1fr 1fr;align-items:center;margin:0;gap:0;padding:clamp(20px,2.2vw,36px);min-height:130px;box-sizing:border-box}
.ec-summary .ec-value{font-size:clamp(24px,2.1vw,34px);line-height:1.1;font-weight:580;letter-spacing:-.045em;margin:8px 0 0}
.ec-summary .ec-net .ec-value{color:var(--ec-blue);font-size:clamp(34px,3.4vw,54px)}
.ec-summary .ec-net.is-loss .ec-value{color:var(--ec-red)}.ec-summary .ec-net .ec-caption{margin-top:6px}
.ec-summary .ec-metric{min-width:0;padding-left:clamp(16px,2.6vw,40px);border-left:1px solid var(--ec-line)}
#ec-breakdown{border-top:1px solid var(--ec-line);padding:0 clamp(18px,2.2vw,36px)}
#ec-breakdown>summary{display:flex;align-items:center;gap:9px;min-height:44px;font-size:var(--admin-type-control,12px);font-weight:var(--admin-weight-semibold,600);color:#525c6b}
.ec-breakdown-grid{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.2fr);gap:clamp(18px,2.6vw,40px);padding:8px 0 18px}
.ec-breakdown-grid>section+section{border-left:1px solid var(--ec-line);padding-left:clamp(18px,2.6vw,40px)}
.ec-breakdown-grid h3{font-size:var(--admin-type-body,13px);font-weight:var(--admin-weight-semibold,600);margin:0 0 8px}
.ec-breakdown-list{list-style:none;margin:0;padding:0}.ec-breakdown-list>li+li{border-top:1px solid var(--ec-line)}
#economy-view .ec-breakdown-row{display:grid;grid-template-columns:minmax(0,1fr) auto;align-items:center;gap:10px;width:100%;box-sizing:border-box;padding:9px 0;min-height:40px;border:0;background:none;text-align:left;color:inherit;font:inherit;font-size:var(--admin-type-body,13px);line-height:var(--admin-leading-body,1.4)}
#economy-view #ec-costs-sub .ec-breakdown-row{grid-template-columns:minmax(0,1fr) auto 10px}
.ec-breakdown-name{display:flex;align-items:center;gap:9px;min-width:0;overflow-wrap:anywhere}.ec-breakdown-name>span:last-child{min-width:0}
.ec-breakdown-row .ec-source-logo{width:26px;height:26px;flex:0 0 26px;margin:0;border-radius:7px;background:var(--ec-soft)}
.ec-breakdown-row .ec-source-logo :is(svg,img){width:15px;height:15px}
.ec-breakdown-row .ec-caption{display:block;margin-top:2px}.ec-breakdown-amount{font-weight:var(--admin-weight-semibold,600);font-variant-numeric:tabular-nums;white-space:nowrap}
.ec-breakdown-amount.is-zero{color:var(--ec-muted);font-weight:500}
#economy-view :is(button,summary).ec-breakdown-row:hover .ec-breakdown-title{color:var(--ec-blue)}
#ec-costs-sub :is(button,summary).ec-breakdown-row::after{content:'';width:5px;height:5px;border:solid currentColor;border-width:0 1.5px 1.5px 0;transform:rotate(-45deg);color:var(--ec-muted)}
#ec-costs-sub details[open]>summary.ec-breakdown-row::after{transform:translateY(-2px) rotate(45deg)}
.ec-breakdown-invoices{margin:0 0 7px 12px;border-left:1px solid var(--ec-line);padding-left:12px}
.ec-breakdown-footer{display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:10px;padding:12px 0 16px;border-top:1px solid var(--ec-line)}
.ec-overview-grid{display:grid;grid-template-columns:minmax(0,1.5fr) minmax(0,1fr);gap:16px;align-items:start;margin-top:16px}
#economy-view .ec-link{font:inherit;font-size:12px;font-weight:550;border:0;background:transparent;color:var(--ec-blue);padding:6px 0}
#economy-view .ec-link span{margin-left:4px}
.ec-overview-side{min-width:0}.ec-overview-side .ec-planner-grid{grid-template-columns:1fr}.ec-overview-side .ec-planner-grid>div+div{border-left:0;border-top:1px solid var(--ec-line);padding:16px 0 0}
.ec-overview-grid .ec-head{margin-bottom:10px;gap:6px}
#economy-view .ec-recent-row,.ec-preview-balance{display:flex;align-items:center;gap:12px;width:100%;min-width:0;box-sizing:border-box;border:0;border-top:1px solid var(--ec-line);background:transparent;text-align:left;color:inherit;font:inherit;padding:12px 0}
#economy-view .ec-recent-row:hover{background:var(--ec-soft)}
.ec-recent-text{min-width:0;flex:1;overflow-wrap:anywhere}.ec-recent-text strong,.ec-recent-text small{display:block}
.ec-recent-text strong,.ec-preview-balance{font-weight:540;font-size:13px}.ec-recent-text small{color:var(--ec-muted);font-size:11px;margin-top:3px}
.ec-recent-money,.ec-preview-balance b{margin-left:auto;font-size:14px;font-weight:600;font-variant-numeric:tabular-nums;white-space:nowrap}
.ec-recent-row .ec-operation-icon{width:32px;height:32px;flex-basis:32px}.ec-overview-empty{font-size:13px;color:var(--ec-muted);padding:12px 0}
#ec-balance-preview .ec-total{font-size:clamp(24px,2vw,32px);font-weight:600;letter-spacing:-.04em;line-height:1.2;margin:6px 0 16px}.ec-preview-balance span{min-width:0;overflow-wrap:anywhere;font-weight:450}
#ec-shares{container-type:inline-size}
.ec-share-table{width:100%;border-collapse:collapse;font-size:var(--admin-type-body);line-height:var(--admin-leading-body);font-variant-numeric:tabular-nums}
.ec-share-table :is(th,td){border:0;padding:12px 0 12px clamp(12px,2vw,32px);text-align:right;vertical-align:middle}
.ec-share-table thead th{padding-top:0;padding-bottom:4px;color:var(--text-muted);font-size:var(--admin-type-caption);font-weight:var(--admin-weight-medium);text-transform:none;letter-spacing:normal}
.ec-share-table :is(th,td):first-child{text-align:left;padding-left:0}
.ec-share-table tbody th{color:inherit;text-transform:none;letter-spacing:normal}
.ec-share-name{display:flex;align-items:baseline;flex-wrap:wrap;gap:2px 8px}
.ec-share-name h3{margin:0;font-size:var(--admin-type-title);font-weight:var(--admin-weight-semibold);overflow-wrap:anywhere}
.ec-share-name span{color:var(--text-muted);font-size:var(--admin-type-caption);font-weight:normal}
.ec-share-table td{overflow-wrap:anywhere}
.ec-share-table .ec-share-balance{font-weight:var(--admin-weight-semibold)}
.ec-share-table .ec-share-na{color:var(--text-muted)}
.ec-share-negative{color:#ED4621}
.ec-share-caption{display:none}
.ec-shares-actions{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:8px 12px;margin-top:12px}
@container(max-width:640px){
 .ec-share-table,.ec-share-table tbody{display:block}
 .ec-share-table thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
 .ec-share-table tr{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));align-items:baseline;gap:10px 6px;padding:12px 0}
 .ec-share-table tbody tr:first-child{padding-top:0}
 .ec-share-table :is(th,td){padding:0;text-align:start;min-width:0}
 .ec-share-table tbody th{grid-column:1/-1;grid-row:1}
 .ec-share-table td{grid-column:span 2}
 .ec-share-table tr:has(.ec-share-action button) th{grid-column:1/4}
 .ec-share-table .ec-share-action{grid-column:4/7;grid-row:1;text-align:right}
 .ec-share-table .ec-share-action button{max-width:100%}
 .ec-share-caption{display:block;color:var(--text-muted);font-size:var(--admin-type-caption);font-weight:normal}
 .ec-share-table .ec-share-na,.ec-share-table .ec-share-action:empty{display:none}
 .ec-share-table .ec-allocation-only th{grid-column:1/5}
 .ec-share-table .ec-allocation-only td:first-of-type{grid-column:5/7;grid-row:1;text-align:right}
 .ec-shares-actions{margin-top:8px}
}
@media(max-width:760px){.ec-overview-grid{grid-template-columns:1fr}.ec-toolbar{align-items:flex-start}.ec-breakdown-grid{grid-template-columns:1fr;gap:16px}.ec-breakdown-grid>section+section{border-left:0;border-top:1px solid var(--ec-line);padding:14px 0 0}}
@media(max-width:650px){
 .ec-toolbar{gap:10px}.ec-toolbar .ec-actions{width:100%;justify-content:flex-start}.ec-navigation{width:100%}#economy-view .ec-navigation button{font-size:12px;padding-inline:6px;flex:1}
 #ec-data-state{flex:0 0 100%;min-height:18px;padding:0}#ec-month-switcher .ec-month-step{min-width:24px;padding-inline:4px}#ec-period-menu{min-width:0}#ec-period-menu summary{padding-inline:6px}#ec-period-menu .ec-period-options{left:-26px;right:auto}
 .ec-toolbar #ec-add-operation{margin-left:auto}.ec-summary .ec-kpis{grid-template-columns:1fr 1fr;gap:16px;padding:18px}
 .ec-summary .ec-net{display:block;grid-column:1/-1}.ec-summary .ec-metric{border-left:0;padding:12px 0 0;border-top:1px solid var(--ec-line)}
 .ec-summary .ec-metric .ec-value{font-size:24px}
 .ec-overview-grid{gap:12px;margin-top:12px}
 .ec-ledger-tools select{min-width:0;width:0}
}
@media(max-width:380px){
 .ec-toolbar .ec-actions{display:grid;grid-template-columns:minmax(0,1fr) 36px auto;gap:5px;align-items:center}
 #ec-data-state{grid-column:1/-1}
 #ec-month-switcher{justify-self:start;max-width:100%;padding:3px;gap:1px}
 #ec-month-switcher .ec-month-step{flex:none;width:24px;min-width:24px;padding-inline:0}
 #ec-period-menu summary{gap:4px;padding-inline:4px;min-height:30px;box-sizing:border-box}
 #ec-period-label{display:none}#ec-period-compact{display:inline}
 .ec-toolbar #ec-add-operation{padding-inline:8px;white-space:nowrap}
}
</style>
<div class="ec-toolbar">
 <div class="ec-seg ec-navigation" id="ec-navigation" role="group" aria-label="Раздел экономики">
  <button type="button" data-ec-view="overview" aria-controls="ec-overview" class="active" aria-pressed="true">Обзор</button>
  <button type="button" data-ec-view="ledger" aria-controls="ec-ledger" aria-pressed="false">Операции</button>
  <button type="button" data-ec-view="shares" aria-controls="ec-shares" aria-pressed="false">Доли и выплаты</button>
 </div>
 <div class="ec-actions">
  <span class="admin-data-state loading" id="ec-data-state" role="status">Загрузка…</span>
  <div id="ec-month-switcher" class="segmented" role="group" aria-label="Отчётный период">
  <button type="button" class="ec-month-step" id="ec-month-prev" aria-label="Предыдущий месяц" title="Предыдущий месяц"><svg aria-hidden="true" viewBox="0 0 24 24"><path d="m14 6-6 6 6 6"/></svg></button>
  <details id="ec-period-menu"><summary aria-label="Выбрать период"><span id="ec-period-label">Этот месяц</span><span id="ec-period-compact" aria-hidden="true">Этот месяц</span><i aria-hidden="true"></i></summary>
   <div class="ec-period-options"><div id="ec-period-tabs" role="group" aria-label="Период">
    <button type="button" data-period="month" class="active" aria-pressed="true">Этот месяц</button>
    <button type="button" data-period="30d" aria-pressed="false">30 дней</button>
    <button type="button" data-period="all" aria-pressed="false">Всё время</button>
   </div><label for="ec-report-month">Отчётный месяц</label><input type="month" id="ec-report-month" min="2000-01"><p id="ec-period-note" class="ec-caption"></p></div>
  </details>
  <button type="button" class="ec-month-step" id="ec-month-next" aria-label="Следующий месяц" title="Следующий месяц" disabled><svg aria-hidden="true" viewBox="0 0 24 24"><path d="m10 6 6 6-6 6"/></svg></button>
  </div>
  ${reportRefreshButton('ec-refresh', 'Обновить данные')}
  <button type="button" class="btn-action btn-primary" id="ec-add-operation" disabled>+ Операция</button>
 </div>
</div>
<div id="ec-feedback" class="ec-feedback" role="status" hidden><span></span><button type="button" aria-label="Закрыть сообщение">×</button></div>
<section id="ec-overview" aria-label="Обзор экономики">
 <div class="ec-summary ec-card">
  <div class="ec-kpis" aria-label="Итоги периода">
   <div class="ec-net" id="ec-net-card"><div class="ec-kpi-label" id="ec-net-label">Прибыль</div><div class="ec-value" id="ec-net-val">—</div><div class="ec-caption" id="ec-net-sub"></div></div>
   <div class="ec-metric"><div class="ec-kpi-label">Доход</div><div class="ec-value" id="ec-gross-val">—</div><div class="ec-caption" id="ec-unpriced" hidden></div></div>
   <div class="ec-metric"><div class="ec-kpi-label">Расходы</div><div class="ec-value" id="ec-costs-val">—</div></div>
  </div>
  <details id="ec-breakdown"><summary>Детали расчёта</summary><div class="ec-breakdown-grid">
   <section aria-labelledby="ec-breakdown-income"><h3 id="ec-breakdown-income">Источники дохода</h3><ul class="ec-breakdown-list" id="ec-gross-sub"></ul></section>
   <section aria-labelledby="ec-breakdown-expenses"><h3 id="ec-breakdown-expenses">Расходы и комиссии</h3><ul class="ec-breakdown-list" id="ec-costs-sub"></ul><button type="button" class="ec-link" id="ec-all-expenses" data-open-expenses="expense" hidden>Все расходы <span aria-hidden="true">→</span></button></section>
  </div><div class="ec-breakdown-footer"><span class="ec-caption" id="ec-fx-status"></span><button type="button" class="btn-action" id="ec-settings" disabled>Настройки расчёта</button></div></details>
 </div>
 <div class="ec-overview-grid">
  <section class="ec-card" aria-labelledby="ec-recent-heading"><div class="ec-head"><h2 id="ec-recent-heading">Последние операции</h2><button type="button" class="ec-link" data-open-view="ledger">В журнал <span aria-hidden="true">→</span></button></div><div id="ec-recent-list"></div></section>
  <div class="ec-overview-side"><section class="ec-card" aria-labelledby="ec-balance-heading"><div class="ec-head"><h2 id="ec-balance-heading">К выплате партнёрам</h2><button type="button" class="ec-link" data-open-view="shares">Все доли <span aria-hidden="true">→</span></button></div><div id="ec-balance-preview"></div></section>
<details class="ec-disclosure" id="ec-planning"><summary>Планирование</summary><div class="ec-disclosure-body ec-planner-grid">
 <div><div class="ec-plan-title">Окупить регулярные расходы</div><div class="ec-plan-amount" id="ec-plan-cost">—</div><div class="ec-caption" id="ec-plan-fee"></div><div class="ec-plan-numbers"><span class="ec-caption">Неделя<strong id="ec-be-week">—</strong></span><span class="ec-caption">3 месяца<strong id="ec-be-quarter">—</strong></span></div></div>
 <div><div class="ec-plan-title">Прибыль к распределению</div><div class="ec-plan-controls"><label>Цель, $ / мес<input type="number" id="ec-plan-target" min="0" max="100000000" step="10" value="500"></label><label>Средний платёж, $<input type="number" id="ec-plan-average" min="0.01" max="1000000" step="0.01" value="2"></label></div><div class="ec-plan-numbers"><span class="ec-caption">Нужен доход<strong id="ec-plan-revenue">—</strong></span><span class="ec-caption">Продаж в месяц<strong id="ec-plan-sales">—</strong></span></div></div>
</div></details>
 </div></div>
</section>
<section id="ec-ledger" aria-label="Журнал операций" hidden>
<section class="ec-card" aria-labelledby="ec-income-title">
 <div class="ec-head"><div class="ec-head-title"><h2 id="ec-income-title">Операции</h2><span class="ec-caption" id="ec-receipts-count"></span></div><span class="ec-caption" id="ec-withdrawn-total"></span></div>
<div class="ec-ledger-tools"><input type="search" class="ec-search" id="ec-search" placeholder="Поиск операций" aria-label="Поиск операций"><select id="ec-receipt-mode" aria-label="Вид операций"><option value="all">Все операции</option><option value="income">Поступления</option><option value="expense">Расходы</option><option value="withdrawal">Выводы</option><option value="payout">Выплаты долей</option><option value="development">Расходы фонда</option><option value="commission">Комиссии</option></select><select id="ec-store-filter" aria-label="Источник операции"><option value="all">Все источники</option><option value="web">СБП · Platega</option><option value="lava">Lava.top</option><option value="appstore">App Store</option><option value="googleplay">Google Play</option><option value="rustore">RuStore</option><option value="mnogoweb">Mnogoweb</option><option value="other">Другие</option></select></div>
 <div class="ec-table-wrap"><table class="ec-table"><thead><tr><th>Дата</th><th>Операция</th><th>Тип</th><th class="ec-money">Сумма</th><th aria-label="Действия"></th></tr></thead><tbody id="ec-receipts-body"><tr><td colspan="5" class="ec-empty">Загрузка операций…</td></tr></tbody></table></div>
 <div class="ec-pager"><span id="ec-page-info"></span><div class="ec-actions"><button type="button" class="btn-action" id="ec-prev" aria-label="Предыдущая страница" disabled>←</button><button type="button" class="btn-action" id="ec-next" aria-label="Следующая страница" disabled>→</button></div></div>
</section>
<details class="ec-disclosure" id="ec-expense-register"><summary>Регулярные расходы и архив <span class="ec-caption" id="ec-monthly-cost"></span></summary><div class="ec-disclosure-body">
 <div class="ec-register-tools"><select id="ec-expense-filter" aria-label="Вид расходов"><option value="all">Все записи</option><option value="recurring">Регулярные</option><option value="once">Разовые</option></select><button type="button" class="btn-action" id="ec-add-expense" disabled>+ Расход</button></div>
 <div class="ec-table-wrap"><table class="ec-table"><thead><tr><th>Дата</th><th>Статья</th><th>Повторение</th><th class="ec-money">Сумма</th><th aria-label="Действия"></th></tr></thead><tbody id="ec-expenses-body"></tbody></table></div>
 <div class="ec-register-note" id="ec-ai-note" hidden></div>
</div></details>
<details class="ec-disclosure" id="ec-platega-panel"><summary>Platega <span class="ec-caption">Баланс сейчас</span></summary><div class="ec-disclosure-body"><div class="ec-head"><span class="ec-platega-status" id="ec-platega-status" role="status"></span><button type="button" class="btn-action" id="ec-platega-refresh">Обновить баланс</button></div><div class="ec-platega-balances" id="ec-platega-body"></div></div></details>
<details class="ec-disclosure" id="ec-mnogoweb-panel" hidden><summary>Mnogoweb · VPS <span class="ec-caption" id="ec-mnogoweb-balance"></span></summary><div class="ec-disclosure-body"><div class="ec-register-note" id="ec-mnogoweb-note"></div></div></details>
<details class="ec-disclosure" id="ec-cloudflare-panel" hidden><summary>Cloudflare <span class="ec-caption" id="ec-cloudflare-summary"></span></summary><div class="ec-disclosure-body"><div class="ec-head"><span class="ec-platega-status" id="ec-cloudflare-status" role="status"></span><button type="button" class="btn-action" id="ec-cloudflare-refresh">Синхронизировать</button></div><div id="ec-cloudflare-body"></div></div></details>
</section>
<section id="ec-shares" class="ec-card" aria-label="Доли и выплаты" hidden>
 <table class="ec-share-table" aria-label="Доли и выплаты"><thead><tr>
  <th scope="col">Доля</th><th scope="col">Начислено</th><th scope="col" data-settlements>Выплачено</th><th scope="col" data-settlements>Остаток</th><th scope="col" data-settlements aria-label="Действие"></th>
 </tr></thead><tbody id="ec-allocation-list"></tbody></table>
 <p id="ec-settlements-status" class="ec-caption" hidden>Данные о выплатах недоступны</p>
 <div class="ec-shares-actions"><button type="button" class="ec-link" data-payout-history>История выплат</button><button type="button" class="btn-action" id="ec-edit-shares" disabled>Изменить доли</button></div>
</section>
<dialog id="ec-dialog" aria-labelledby="ec-dialog-title"><form id="ec-form"><h2 id="ec-dialog-title"></h2><div class="ec-form-grid" id="ec-fields"></div><p class="ec-form-note" id="ec-form-note" hidden></p><div class="ec-form-error" id="ec-form-error" role="alert" hidden></div><div class="ec-form-actions"><button type="button" class="btn-action btn-danger" id="ec-delete" hidden>Удалить</button><button type="button" class="btn-action" id="ec-cancel">Отмена</button><button type="submit" class="btn-action btn-primary" id="ec-submit">Сохранить</button></div></form></dialog>
</div>`;

export const ECONOMY_CLIENT_JS = String.raw`
(function() {
 'use strict';
 var splitProfit=${splitProfit.toString()};
 var sourceLogos=${JSON.stringify({lava:BRAND_SVGS.lava,appstore:BRAND_SVGS.apple,googleplay:BRAND_SVGS.gplay,rustore:BRAND_SVGS.rustore,web:'<img src="data:image/svg+xml,'+encodeURIComponent(PLATEGA_LOGO)+'" alt="">'})};
 function sourceLogo(key){return sourceLogos[key]?'<span class="ec-source-logo" aria-hidden="true">'+sourceLogos[key]+'</span>':'';}
 ${reportUpdatedLabel.toString()}
 var lastUpdatedAt=null,periodRequest=null;
 var stats=null,period='month',receiptMode='all',page=0,requestId=0,loading=null,dialogContext=null,saving=false,returnFocus=null,journal=[],plategaData=null,plategaLoading=false;
 var feedbackTimer=null;
 var stores={web:'СБП · Platega',lava:'Lava.top',appstore:'App Store',googleplay:'Google Play',rustore:'RuStore',other:'Другое'};
 var frequencies={once:'Без повторения',monthly:'Ежемесячно',yearly:'Ежегодно'};
 var operationTypes={revenue:'Поступление',expense:'Расход',withdrawal:'Вывод',payout:'Выплата доли',development:'Расход фонда',commission:'Комиссия'};
 var kindLabels={income:'Поступление',expense:'Расход',withdrawal:'Вывод',payout:'Выплата доли',development:'Расход фонда',commission:'Комиссия'};
 var operationIconPaths={
  payout:'<circle cx="9" cy="7" r="3"/><path d="M3 19v-2a6 6 0 0 1 9-5m1 5h8m-3-3 3 3-3 3"/>',
  income:'<path d="m17 7-10 10M7 7v10h10"/>',
  expense:'<path d="M7 17 17 7M7 7h10v10"/>',
  withdrawal:'<path d="M4 4v16m4-8h12m-5-5 5 5-5 5"/>',
  commission:'<path d="m7 17 10-10"/><circle cx="7.5" cy="7.5" r="2.5"/><circle cx="16.5" cy="16.5" r="2.5"/>'
 };
 function operationIcon(kind){return '<span class="ec-operation-icon" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" focusable="false">'+operationIconPaths[kind==='development'?'expense':kind]+'</svg></span>';}
 var editIcon='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m16 3 5 5-12 12-6 1 1-6Z M14 5l5 5"/></svg>';
 var infoIcon='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7v1"/></svg>';
 function el(id){return document.getElementById(id);}
 function esc(value){return String(value==null?'':value).replace(/[&<>"']/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c];});}
 function num(value){return Number(value||0).toLocaleString('ru-RU',{maximumFractionDigits:2});}
 function usd(value){var amount=Number(value||0);return (amount<0?'−':'')+'$'+Math.abs(amount).toLocaleString('ru-RU',{minimumFractionDigits:2,maximumFractionDigits:2});}
 function money(value,currency){return currency==='USD'?usd(value):currency==='RUB'?num(value)+' ₽':new Intl.NumberFormat('ru-RU',{style:'currency',currency:currency}).format(value);}
 function pct(value){return num(value)+'%';}
 function set(id,value){var node=el(id);if(node)node.textContent=value;}
 function today(){return new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Moscow'}).format(new Date());}
 function dateText(value,year){var date=new Date(value);return Number.isFinite(date.getTime())?date.toLocaleDateString('ru-RU',{timeZone:'Europe/Moscow',day:'numeric',month:'short',year:year?'numeric':undefined}):'—';}
 function monthText(month){return new Intl.DateTimeFormat('ru-RU',{month:'long',year:'numeric',timeZone:'UTC'}).format(new Date(month+'-01T12:00:00Z'));}
 function field(name){return el('ec-form').elements.namedItem(name);}
 function feedback(message,error){
  var banner=el('ec-feedback');clearTimeout(feedbackTimer);
  banner.hidden=false;banner.classList.toggle('error',!!error);banner.querySelector('span').textContent=message;
  if(!error)feedbackTimer=setTimeout(function(){banner.hidden=true;},5000);
 }
 function activate(container,attribute,value){el(container).querySelectorAll('button').forEach(function(button){var active=button.getAttribute(attribute)===value;button.classList.toggle('active',active);button.setAttribute('aria-pressed',String(active));});}
 function enableActions(){['ec-settings','ec-edit-shares','ec-add-operation','ec-add-expense'].forEach(function(id){el(id).disabled=!stats||saving||stats.period!==period||(id==='ec-edit-shares'&&stats.selectedMonth&&stats.selectedMonth!==today().slice(0,7));});}
 async function loadEconomy(force){
  if(location.hash.split('/')[0]==='#economy'){
   var route=location.hash.split('/')[1];
   showEconomyView(route==='ledger'||route==='shares'?route:'overview',false,false);
  }
  if(loading&&periodRequest?.period===period)return loading;
  periodRequest?.controller.abort();
  var id=++requestId,selectedPeriod=period,controller=new AbortController();
  periodRequest={period:period,controller:controller};
  var refresh=el('ec-refresh'),status=el('ec-data-state');
  function setStatus(state,text){status.className='admin-data-state '+state;status.textContent=text;}
  function updatingLabel(){
   if(stats&&stats.period!==selectedPeriod){
    if(window.AdminData)return 'Загружаем отчёт…';
    var displayed=stats.selectedMonth?monthText(stats.selectedMonth):stats.period==='all'?'всё время':'30 дней';
    return 'Показан отчёт за '+displayed+' · загрузка…';
   }
   return lastUpdatedAt?'Данные на '+reportUpdatedLabel(lastUpdatedAt)+' · обновление…':'Загрузка…';
  }
  refresh.disabled=true;refresh.setAttribute('aria-busy','true');
  setStatus('loading',updatingLabel());enableActions();
  function accept(data,meta){
   if(id!==requestId||selectedPeriod!==period)return;if(!data.ok)throw new Error(data.error||'Не удалось загрузить данные');
   var first=!stats;stats=Object.assign({},data,data.usd);if(first){el('ec-plan-target').value=data.usd.targetMonthlyProfitUsd;el('ec-plan-average').value=Number((190/stats.fx.rubPerUsd).toFixed(2));}
   render();enableActions();lastUpdatedAt=meta?.updatedAt||Date.now();
   setStatus(meta?.refreshing?'loading':'ready',meta?.refreshing?updatingLabel():'Обновлено '+reportUpdatedLabel(lastUpdatedAt));
  }
  var task=(async function(){
   try{
    var url='/api/admin/economy/stats?period='+selectedPeriod;
    if(window.AdminData)await AdminData.load(url,{
     view:'economy-view',force:force===true,onData:accept,signal:controller.signal,hasData:stats?.period===selectedPeriod,
     onRetry:function(){period=selectedPeriod;updatePeriodControls();return loadEconomy(true);},replaceViewRequest:true
    });
    else{var response=await fetch(url,{signal:controller.signal});if(response.status===401){if(typeof checkAuthAndLoad==='function')checkAuthAndLoad();throw new Error('Войдите в админку заново');}var data=await response.json();if(!response.ok)throw new Error(data.error||'Не удалось загрузить данные');accept(data,{});}
    return true;
   }catch(error){
    if(id!==requestId)return;
    if(stats&&stats.period!==period){period=stats.period;updatePeriodControls();enableActions();}
    setStatus('error',lastUpdatedAt?'Данные на '+reportUpdatedLabel(lastUpdatedAt):'Нет обновления');
    if(!window.AdminData){
     feedback(error.message+(stats?' · показаны предыдущие данные':''),true);
     if(!stats)el('ec-receipts-body').innerHTML='<tr><td colspan="5" class="ec-empty">Нажмите «Обновить», чтобы повторить</td></tr>';
    }
    return false;
   }
   finally{if(id===requestId){loading=null;periodRequest=null;refresh.disabled=false;refresh.setAttribute('aria-busy','false');}}
  })();loading=task;return task;
 }
 async function loadPlatega(force){
  if(plategaLoading)return;plategaLoading=true;el('ec-platega-refresh').disabled=true;el('ec-platega-status').classList.remove('error');set('ec-platega-status',plategaData?'Обновление…':'Загрузка…');
  function accept(data){
   if(!data.ok)throw new Error(data.error||'Не удалось загрузить баланс');plategaData=data;
   if(!data.configured){set('ec-platega-status','Platega не подключена');el('ec-platega-body').innerHTML='';return;}
   set('ec-platega-status','Обновлено '+new Date(data.updatedAt||Date.now()).toLocaleString('ru-RU',{timeZone:'Europe/Moscow',day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'}));
   var balances=(data.balances||[]).filter(function(item){return Number.isFinite(Number(item.amount));});
   el('ec-platega-body').innerHTML=balances.length?balances.map(function(item){return '<div class="ec-platega-balance"><span class="ec-caption">'+esc(item.currency==='RUB'?'Рублёвый баланс':item.currency==='USDT'?'Доступно к выводу · USDT':item.currency)+'</span><strong>'+(item.currency==='RUB'?money(item.amount,'RUB'):item.currency==='USD'?usd(item.amount):esc(num(item.amount)))+'</strong>'+(item.frozenBalance>0?'<span class="ec-caption">В обработке '+esc(num(item.frozenBalance))+'</span>':'')+'</div>';}).join(''):'<div class="ec-caption">Балансы не получены</div>';
  }
  try{
   if(window.AdminData)await AdminData.load('/api/admin/economy/platega',{view:'ec-platega-body',ttl:15000,force:force===true,onData:accept});
   else{var response=await fetch('/api/admin/economy/platega'),data=await response.json();if(!response.ok)throw new Error(data.error||'Не удалось загрузить баланс');accept(data);}
  }catch(error){el('ec-platega-status').classList.add('error');set('ec-platega-status',(plategaData?.configured?'Показан предыдущий баланс. ':'')+(error.message||'Не удалось загрузить баланс'));}
  finally{plategaLoading=false;el('ec-platega-refresh').disabled=false;}
 }
 function render(){
  var rev=stats.revenue,exp=stats.expenses,profit=stats.profit;
  set('ec-gross-val',usd(rev.grossUsd));set('ec-costs-val',usd(exp.totalUsd));set('ec-net-val',usd(profit.operatingUsd));
  var loss=profit.operatingUsd<0;el('ec-net-card').classList.toggle('is-loss',loss);set('ec-net-label',loss?'Убыток':'Прибыль');set('ec-net-sub',loss?'К распределению '+usd(0):rev.estimatesIncludedInGross?'Оценка после расходов':'После расходов и комиссий');
  updatePeriodControls();
  renderShares();
  set('ec-fx-status',(stats.fx.stale?'Курс не обновлён · ':'')+'ЦБ '+dateText(stats.fx.effectiveDate,true)+' · $1 = '+Number(stats.fx.rubPerUsd).toLocaleString('ru-RU',{maximumFractionDigits:4})+' ₽');
  var range=stats.periodInfo||{};set('ec-period-note',range.from?dateText(range.from,true)+' — '+dateText(range.to,true):'');
  el('ec-unpriced').hidden=!rev.unpricedStorePurchases;set('ec-unpriced','Без суммы в итогах: '+num(rev.unpricedStorePurchases));
  set('ec-withdrawn-total',stats.withdrawalSummary?.count?'Выведено '+usd(stats.withdrawalSummary.receivedUsd):'');
  set('ec-monthly-cost',usd(exp.monthlyUsd)+' / мес');
  el('ec-ai-note').hidden=!exp.ai?.available;set('ec-ai-note','Gemini: '+usd(exp.ai?.usd)+(exp.ai?.includedInTotal?' · учтено в расходах':' за всё время · вне итога периода'));
  journal=buildJournal();renderBreakdown();renderOverview();renderReceipts();renderExpenses();renderMnogoweb();renderCloudflare();updatePlanner();
 }
 function breakdownRow(item){
  var tag=item.tag||(item.action?'button':'div');
  return '<'+tag+' class="ec-breakdown-row"'+(tag==='button'?' type="button" '+item.action:'')+'><span class="ec-breakdown-name">'+
   (item.logo?sourceLogo(item.logo):'')+'<span><span class="ec-breakdown-title">'+esc(item.title)+'</span>'+
   (item.note?'<small class="ec-caption">'+esc(item.note)+'</small>':'')+'</span></span><span class="ec-breakdown-amount'+
   (item.amount?'':' is-zero')+'">'+usd(item.amount)+'</span></'+tag+'>';
 }
 function renderBreakdown(){
  var rev=stats.revenue,exp=stats.expenses;
  var income=[{title:'Platega',logo:'web',amount:rev.webUsd},
   {title:stores.appstore,logo:'appstore',amount:rev.appstoreUsd},{title:stores.googleplay,logo:'googleplay',amount:rev.gplayUsd}];
  if(rev.lavaUsd)income.splice(1,0,{title:stores.lava,logo:'lava',amount:rev.lavaUsd,note:'До комиссии Lava.top'});
  if(rev.rustoreUsd)income.push({title:stores.rustore,logo:'rustore',amount:rev.rustoreUsd});
  if(rev.otherUsd)income.push({title:stores.other,amount:rev.otherUsd});
  el('ec-gross-sub').innerHTML=income.map(function(item){return '<li>'+breakdownRow(item)+'</li>';}).join('');

  var expenses=journal.filter(function(row){return (row.kind==='expense'||row.kind==='commission')&&row.amountUsd>0;});
  var cloudflare={title:'Cloudflare',amount:0},cloudflareHtml;
  if(exp.cloudflare.basis==='invoice'){
   var invoices=exp.lines.filter(function(line){return line.imported&&line.source==='cloudflare'&&line.occurrences;});
   cloudflare.amount=invoices.reduce(function(total,line){return total+line.periodUsd;},0);
   cloudflare.note=invoices.length?'Закрытые счета · весь аккаунт':'За период нет закрытых счетов';
   if(invoices.length===1){
    cloudflare.note=dateText(invoices[0].date,false)+' · счёт всего аккаунта';
    cloudflare.action='data-detail-key="expense:'+esc(invoices[0].id)+'"';
   }
   if(stats.cloudflare.stale)cloudflare.note+=' · прежние данные';
   if(invoices.length>1){
    cloudflare.tag='summary';
    cloudflareHtml='<details id="ec-breakdown-invoices">'+breakdownRow(cloudflare)+'<ul class="ec-breakdown-list ec-breakdown-invoices">'+
     invoices.map(function(line){return '<li>'+breakdownRow({title:'Счёт '+(line.receipt||line.date),note:dateText(line.date,false),
      amount:line.periodUsd,action:'data-detail-key="expense:'+esc(line.id)+'"'})+'</li>';}).join('')+'</ul></details>';
   }
  }else{
   cloudflare.note=exp.cloudflare.enabled?'Бюджет за период':'Бюджет отключён';
   var budget=expenses.find(function(row){return row.original.source==='cloudflare';});
   if(budget){cloudflare.amount=budget.amountUsd;cloudflare.action=rowAction(budget);}
  }
  var rows=['<li>'+(cloudflareHtml||breakdownRow(cloudflare))+'</li>'];
  if(stats.mnogoweb?.configured){
   var hosting=expenses.filter(function(row){return row.sourceKey==='mnogoweb';});
   var estimated=hosting.filter(function(row){return row.original.estimated;});
   var note=estimated.length?'По балансу ≈ '+usd(estimated.reduce(function(total,row){return total+row.amountUsd;},0)):hosting.length?'Оплаченные счета VPS':'За период нет расходов';
   if(stats.mnogoweb.stale||!stats.mnogoweb.balance||Date.now()-stats.mnogoweb.balance.updatedAt>3600000)note+=' · данные устарели';
   rows.push('<li>'+breakdownRow({title:'Mnogoweb',note:note,amount:hosting.reduce(function(total,row){return total+row.amountUsd;},0),
    action:'data-open-expenses="expense" data-expense-source="mnogoweb"'})+'</li>');
  }
  if(exp.paymentFeesUsd>0){
   rows.push('<li>'+breakdownRow({title:'Комиссия Platega',logo:'web',note:pct(stats.config.paymentFeePercent)+' с платежей',
    amount:exp.paymentFeesUsd,action:'data-open-expenses="commission" data-expense-source="web"'})+'</li>');
  }
  var otherExpenses=expenses.filter(function(row){return row.original.source!=='cloudflare'&&row.sourceKey!=='mnogoweb'&&!row.key.startsWith('payment-fee:');});
  otherExpenses.slice(0,4).forEach(function(row){
   var note=row.dateLabel?row.sub||row.dateLabel:dateText(row.date,false);
   if(row.key.startsWith('withdrawal-fee:'))note+=' · '+row.sub;
   rows.push('<li>'+breakdownRow({title:row.title,note:note,amount:row.amountUsd,action:rowAction(row)})+'</li>');
  });
  var invoicesOpen=el('ec-breakdown-invoices')?.open;
  el('ec-costs-sub').innerHTML=rows.join('');
  if(invoicesOpen&&el('ec-breakdown-invoices'))el('ec-breakdown-invoices').open=true;
  el('ec-all-expenses').hidden=otherExpenses.length<=4;
 }
 function renderShares(){
  var monthly=Array.isArray(stats.settlements),shares=monthly?stats.settlements:stats.profitShares;
  el('ec-settlements-status').hidden=monthly||!stats.selectedMonth;
  el('ec-shares').querySelectorAll('[data-settlements]').forEach(function(header){header.hidden=!monthly;});
  var activeIds=new Set(stats.profitShares.map(function(share){return share.id;}));
  el('ec-allocation-list').innerHTML=shares.map(function(share){
   var fund=share.id.startsWith('fund-');
   var row='<th scope="row"><div class="ec-share-name"><h3>'+esc(share.name)+'</h3><span>'+pct(share.percent)+'</span></div></th>'+
    '<td><span class="ec-share-caption" aria-hidden="true">Начислено</span>'+usd(share.payoutUsd)+'</td>';
   if(monthly){
    var negative=share.remainingUsd<0;
    var balance=usd(Math.abs(share.remainingUsd));
    if(negative)balance='<span class="ec-share-negative">-'+balance+'</span>';
    var action='';
    if(activeIds.has(share.id)){
     action=fund?'<button type="button" class="ec-link" data-fund-expense="'+esc(share.id)+'">Внести расход</button>':
      '<button type="button" class="ec-link ec-pay-partner" data-pay-partner="'+esc(share.id)+'" aria-label="'+esc('Внести выплату · '+share.name)+'">Внести выплату</button>';
    }
    row+='<td><span class="ec-share-caption" aria-hidden="true">'+(fund?'Потрачено':'Выплачено')+'</span>'+usd(share.paidUsd)+'</td>'+
     '<td class="ec-share-balance"><span class="ec-share-caption" aria-hidden="true">Остаток</span>'+balance+'</td><td class="ec-share-action">'+action+'</td>';
   }
   return '<tr class="ec-allocation-item'+(monthly?'':' ec-allocation-only')+'">'+row+'</tr>';
  }).join('');
 }
 function renderMnogoweb(){
  var info=stats.mnogoweb;
  el('ec-mnogoweb-panel').hidden=!info?.configured;
  if(!info?.configured)return;
  var time=function(at){return new Date(at).toLocaleString('ru-RU',{timeZone:'Europe/Moscow',day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'})+' МСК';};
  var balance=info.balance;
  set('ec-mnogoweb-balance',balance?'Баланс '+money(balance.amount,balance.currency)+' на '+time(balance.updatedAt):'Баланс недоступен');
  set('ec-mnogoweb-note',(info.stale?'Последнее обновление ':'Обновлено ')+time(info.updatedAt)+'. Снижения баланса за день суммируются по МСК. Оплаченные счета за ту же дату заменяют оценку в пределах своей суммы. Пополнения в расходы не входят.');
 }
 function renderCloudflare(){
  var cf=stats.cloudflare;el('ec-cloudflare-panel').hidden=!cf?.configured;if(!cf?.configured)return;
  set('ec-cloudflare-summary',cf.stale?'Не обновлено · показаны прежние счета':'По счетам · весь аккаунт');
  set('ec-cloudflare-status',cf.stale?cf.error:'Обновлено '+new Date(cf.updatedAt).toLocaleString('ru-RU',{timeZone:'Europe/Moscow',day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'}));el('ec-cloudflare-status').classList.toggle('error',!!cf.stale);
  var invoices=cf.invoices||[],periodLines=(stats.expenses.lines||[]).filter(function(line){return line.imported&&line.source==='cloudflare'&&line.occurrences;});
  var html='<div class="ec-platega-balances"><div class="ec-platega-balance"><span class="ec-caption">Счета за выбранный период</span><strong>'+usd(periodLines.reduce(function(sum,line){return sum+line.periodUsd;},0))+'</strong><span class="ec-caption">'+num(periodLines.length)+' счетов · в расходах</span></div><div class="ec-platega-balance"><span class="ec-caption">Потребление сверх тарифа</span><strong>'+(cf.usage?money(cf.usage.usd,'USD'):'—')+'</strong><span class="ec-caption">'+(cf.usage?.from?esc(dateText(cf.usage.from,true))+' — '+esc(dateText(cf.usage.to,true)):'Данные недоступны')+' · вне итога</span></div><div class="ec-platega-balance"><span class="ec-caption">Тарифы аккаунта</span><strong>'+(cf.subscriptions?money(cf.subscriptions.reduce(function(sum,item){return sum+item.usd;},0),'USD')+' / мес':'—')+'</strong><span class="ec-caption">Фиксированная часть</span></div></div>';
  html+='<p class="ec-register-note">Счета всего аккаунта, включая другие проекты. В прибыли — закрытые счета по дате выставления. Доллары — по курсу ЦБ, указанному над журналом.</p>';
  if(cf.pending)html+='<p class="ec-register-note">Не включено записей другого типа или статуса: '+num(cf.pending)+'.</p>';
  if(cf.usage?.services?.length)html+='<div class="ec-register-note">'+cf.usage.services.map(function(item){return esc(item.name)+': '+money(item.usd,'USD');}).join(' · ')+'</div>';
  el('ec-cloudflare-body').innerHTML=html;
 }
 async function syncCloudflare(){
  el('ec-cloudflare-refresh').disabled=true;set('ec-cloudflare-status','Синхронизация…');
  try{var result=await mutate('cloudflare/sync',{});if(result.stale)throw new Error(result.error);await loadEconomy(true);}
  catch(error){set('ec-cloudflare-status',error.message);el('ec-cloudflare-status').classList.add('error');}
  finally{el('ec-cloudflare-refresh').disabled=false;}
 }
 function expenseSource(line){
  return line.source==='mnogoweb'?'Mnogoweb · VPS':line.imported?'Cloudflare · весь аккаунт':'Проект';
 }
 function buildJournal(){
  var range=stats.periodInfo||{},rows=[];
  (stats.receipts||[]).forEach(function(receipt){
   var manual=(stats.config.manualRevenues||[]).find(function(item){return item.id===receipt.id;});
   rows.push({key:'receipt:'+receipt.id,id:receipt.id,kind:receipt.includedInRevenue||receipt.isTest||receipt.type==='store'?'income':'withdrawal',date:receipt.date,title:receipt.customer||receipt.title||'Поступление',sourceKey:receipt.storeKey,source:stores[receipt.storeKey]||receipt.store,amountUsd:receipt.amountUsd,amount:manual?.amount,currency:manual?.currency,sub:receipt.type==='store'?(receipt.includedInRevenue?'По чеку магазина':'Нет суммы в USD'):receipt.type==='estimate'?'По тарифу, до комиссии':receipt.isTest?(receipt.includedInRevenue?'Тест · учтён':'Тест · не учтён'):!receipt.includedInRevenue?'Выплата магазина · доход уже учтён':'',search:[receipt.email,receipt.txId,receipt.tier].join(' '),feeUsd:receipt.feeUsd,isTest:receipt.isTest,editKind:manual?'revenue':null,original:receipt});
   if(receipt.feeUsd>0)rows.push({key:'payment-fee:'+receipt.id,kind:'commission',date:receipt.date,title:'Комиссия Platega',sourceKey:receipt.storeKey,source:stores[receipt.storeKey],amountUsd:receipt.feeUsd,sub:receipt.customer||receipt.title||'Поступление',search:[receipt.email,receipt.txId].join(' '),original:{},hiddenInAll:true});
  });
  (stats.expenses.lines||[]).filter(function(line){return line.periodUsd>0||(line.source==='mnogoweb'&&line.periodRub>0);}).forEach(function(line){
   var recurring=line.frequency!=='once';rows.push({key:'expense:'+line.id,id:line.id,kind:line.category==='commission'?'commission':'expense',date:recurring?range.to:line.date,dateLabel:recurring?'За период':null,title:line.title,sourceKey:line.source==='mnogoweb'?'mnogoweb':'other',source:expenseSource(line),amountUsd:line.periodUsd,amount:!recurring?line.amount:null,currency:line.currency,sub:line.estimated?'Оценка по балансу':line.imported?'Счёт · API':line.builtin?'Бюджет':recurring?frequencies[line.frequency]+(line.occurrences>1?' · '+num(line.occurrences)+' списаний':''):'',editKind:line.imported?null:line.builtin?'builtin':line.category==='commission'?'commission':'expense',original:line});
  });
  (stats.payouts||[]).forEach(function(item){
   rows.push({key:'payout:'+item.id,id:item.id,kind:'payout',date:item.date,title:item.partnerName,sourceKey:'other',source:monthText(item.month),amountUsd:item.amount,editKind:'payout',original:item});
  });
  (stats.development||[]).forEach(function(item){
   rows.push({key:'development:'+item.id,id:item.id,kind:'development',date:item.date,title:item.title,sourceKey:'other',source:item.partnerName,amountUsd:item.amount,editKind:'development',original:item});
  });
  (stats.withdrawals||[]).forEach(function(item){
   var received=item.feeMode==='included'?item.amount-item.fee:item.amount;
   rows.push({key:'withdrawal:'+item.id,id:item.id,kind:'withdrawal',date:item.date,title:item.title||'Вывод средств',sourceKey:item.store,source:stores[item.store]||'Другое',amountUsd:item.receivedUsd,amount:received,currency:item.currency,feeUsd:item.feeUsd,sub:item.fee>0?'':'Без комиссии',editKind:'withdrawal',original:item});
   if(item.feeUsd>0)rows.push({key:'withdrawal-fee:'+item.id,id:item.id,kind:'commission',date:item.date,title:'Комиссия за вывод',sourceKey:item.store,source:stores[item.store]||'Другое',amountUsd:item.feeUsd,amount:item.fee,currency:item.currency,sub:item.title||'Вывод средств',editKind:'withdrawal',original:item,hiddenInAll:true});
  });
  if(stats.expenses.ai?.includedInTotal&&stats.expenses.ai.periodUsd>0)rows.push({key:'ai',kind:'expense',date:range.to,dateLabel:'За всё время',title:'Gemini',sourceKey:'other',source:'Проект',amountUsd:stats.expenses.ai.periodUsd,sub:'',original:{}});
  return rows.sort(function(a,b){return Date.parse(b.date)-Date.parse(a.date)||a.key.localeCompare(b.key);});
 }
 function rowAction(row){return row.editKind?'data-edit-kind="'+esc(row.editKind)+'" data-id="'+esc(row.id)+'"':'data-detail-key="'+esc(row.key)+'"';}
 function signedAmount(row){
  if(row.original?.type==='store'&&row.amountUsd==null)return row.original.amount==null?'—':money(row.original.amount,row.original.currency);
  var sign=row.kind==='income'?'+':row.kind==='development'||row.kind==='expense'||row.kind==='commission'?'−':'';
  return sign+usd(row.amountUsd);
 }
 function renderOverview(){
  var recent=journal.filter(function(row){return !row.isTest&&!row.hiddenInAll&&!row.dateLabel;}).slice(0,4);
  el('ec-recent-list').innerHTML=recent.length?recent.map(function(row){
   var when=dateText(row.date,false);
   return '<button type="button" class="ec-recent-row" data-row-kind="'+row.kind+'" '+rowAction(row)+'>'+operationIcon(row.kind)+
    '<span class="ec-recent-text"><strong>'+esc(row.title)+'</strong><small>'+esc(kindLabels[row.kind]+' · '+when)+'</small></span><span class="ec-recent-money">'+signedAmount(row)+'</span></button>';
  }).join(''):'<div class="ec-overview-empty">За этот период операций нет</div>';
  var monthly=Array.isArray(stats.settlements);
  var shares=monthly?stats.settlements.filter(function(share){return !share.id.startsWith('fund-')&&share.remainingUsd>0;}):stats.profitShares.filter(function(share){return share.payoutUsd>0;});
  set('ec-balance-heading',monthly?'К выплате партнёрам':'Распределение прибыли');
  var value=function(share){return monthly?share.remainingUsd:share.payoutUsd;};
  var total=shares.reduce(function(sum,share){return sum+Math.round(value(share)*100);},0)/100;
  var rows=shares.slice(0,3).map(function(share){
   return '<div class="ec-preview-balance"><span>'+esc(share.name)+'</span><b>'+usd(value(share))+'</b></div>';
  }).join('');
  el('ec-balance-preview').innerHTML='<div class="ec-total">'+usd(total)+'</div>'+rows;
 }
 function showEconomyView(name,focusTab,writeRoute){
  var hash=name==='overview'?'#economy':'#economy/'+name;
  if(writeRoute!==false&&location.hash!==hash)history.pushState(null,'',hash);
  var navigation=el('ec-navigation');
  navigation.querySelectorAll('[data-ec-view]').forEach(function(button){
   var active=button.dataset.ecView===name;
   el('ec-'+button.dataset.ecView).hidden=!active;
   button.classList.toggle('active',active);button.setAttribute('aria-pressed',String(active));
   if(active&&focusTab)button.focus();
  });
 }
 function monthStep(offset){
  var current=today().slice(0,7),calendar=period==='month'?current:period;
  if(calendar==='30d'||calendar==='all'){
   if(offset>0)return current;
   calendar=current;
  }
  var date=new Date(calendar+'-01T00:00:00Z');
  date.setUTCMonth(date.getUTCMonth()+offset);
  return date.toISOString().slice(0,7);
 }
 function updatePeriodControls(){
  var current=today().slice(0,7),month=period==='month'?current:period;
  var label=period==='all'?'Всё время':period==='30d'?'30 дней':monthText(month).replace(/\s*г\.$/,'');
  set('ec-period-label',label.charAt(0).toUpperCase()+label.slice(1));
  var compact=period==='all'||period==='30d'?label:new Intl.DateTimeFormat('ru-RU',{month:'short',year:'numeric',timeZone:'UTC'}).format(new Date(month+'-01T00:00:00Z')).replace(/\s*г\.$/,'');
  set('ec-period-compact',compact.charAt(0).toUpperCase()+compact.slice(1));
  el('ec-report-month').max=current;el('ec-report-month').value=period==='all'||period==='30d'?'':month;
  el('ec-period-menu').querySelector('summary').setAttribute('aria-label','Выбрать период, '+label);
  el('ec-month-prev').disabled=monthStep(-1)<'2000-01';el('ec-month-next').disabled=monthStep(1)>current;
  activate('ec-period-tabs','data-period',period);
 }
 function selectPeriod(value){
  var menu=el('ec-period-menu');
  if(menu.open){menu.open=false;menu.querySelector('summary').focus();}
  if(value===today().slice(0,7))value='month';
  if(value===period)return;
  period=value;page=0;updatePeriodControls();
  loadEconomy(false);
 }
 function renderReceipts(){
  if(!stats)return;
  var query=el('ec-search').value.trim().toLowerCase(),source=el('ec-store-filter').value;
  var rows=journal.filter(function(row){return !row.isTest&&(source==='all'||source===row.sourceKey)&&(receiptMode==='all'?!row.hiddenInAll:receiptMode==='expense'?row.kind==='expense'||row.kind==='commission':row.kind===receiptMode)&&(!query||[row.title,row.sub,row.source,row.id,row.search].join(' ').toLowerCase().includes(query));});
  var size=10,pages=Math.max(1,Math.ceil(rows.length/size));page=Math.min(page,pages-1);set('ec-receipts-count',num(rows.length));
  el('ec-receipts-body').innerHTML=rows.length?rows.slice(page*size,(page+1)*size).map(function(row){
   var sub=[row.source,row.sub].filter(Boolean).join(' · ');
   return '<tr data-row-kind="'+row.kind+'"><td class="ec-date">'+esc(row.dateLabel||dateText(row.date,true))+'</td><td class="ec-name"><div class="ec-operation">'+operationIcon(row.kind)+'<div class="ec-operation-text"><button type="button" class="ec-row-title" '+rowAction(row)+'>'+esc(row.title)+'</button><span class="ec-sub">'+sourceLogo(row.sourceKey)+esc(sub)+'</span></div></div></td><td class="ec-kind"><span class="ec-type-badge">'+kindLabels[row.kind]+'</span></td><td class="ec-money '+row.kind+'">'+signedAmount(row)+(row.feeUsd>0?'<span class="ec-sub">Комиссия −'+usd(row.feeUsd)+'</span>':'')+(row.currency==='RUB'&&row.amount!=null?'<span class="ec-sub">'+money(row.amount,'RUB')+'</span>':'')+'</td><td class="ec-cell-action"><button type="button" class="ec-edit" '+rowAction(row)+' aria-label="'+esc((row.editKind?'Редактировать ':'Подробнее: ')+row.title)+'" title="'+(row.editKind?'Редактировать':'Подробнее')+'">'+(row.editKind?editIcon:infoIcon)+'</button></td></tr>';
  }).join(''):'<tr><td colspan="5" class="ec-empty">'+(query||source!=='all'?'Ничего не найдено':'За этот период операций нет')+'</td></tr>';
  set('ec-page-info',rows.length?(page*size+1)+'–'+Math.min((page+1)*size,rows.length)+' из '+rows.length:'');el('ec-prev').disabled=page===0;el('ec-next').disabled=page>=pages-1;
 }
 function renderExpenses(){
  if(!stats)return;var filter=el('ec-expense-filter').value;
  var lines=(stats.expenses.lines||[]).filter(function(line){return filter==='all'||(filter==='once'?line.frequency==='once':line.frequency!=='once');});
  el('ec-expenses-body').innerHTML=lines.length?lines.map(function(line){var kind=line.builtin?'builtin':line.category==='commission'?'commission':'expense',amount=usd(line.amountUsd),action=line.imported?'data-detail-key="expense:'+esc(line.id)+'"':'data-edit-kind="'+kind+'" data-id="'+esc(line.id)+'"';return '<tr><td class="ec-date">'+(line.builtin?'Бюджет':esc(dateText(line.date,true)))+'</td><td class="ec-name"><button type="button" class="ec-row-title" '+action+'>'+esc(line.title)+'</button>'+(line.imported?'<span class="ec-sub">'+expenseSource(line)+(line.estimated?' · Оценка по балансу':' · API')+'</span>':line.endDate?'<span class="ec-sub">До '+esc(dateText(line.endDate,true))+'</span>':'')+'</td><td class="ec-kind">'+(line.frequency==='once'?'Разовый':frequencies[line.frequency])+'</td><td class="ec-money">'+amount+'</td><td class="ec-cell-action"><button type="button" class="ec-edit" '+action+' aria-label="'+(line.imported?'Подробнее: ':'Редактировать ')+esc(line.title)+'">'+(line.imported?infoIcon:editIcon)+'</button></td></tr>';}).join(''):'<tr><td colspan="5" class="ec-empty">Расходов пока нет</td></tr>';
 }
 function updatePlanner(){
  if(!stats)return;var monthly=Number(stats.expenses.monthlyUsd)||0,target=Math.max(0,Number(el('ec-plan-target').value)||0),average=Math.max(0.01,Number(el('ec-plan-average').value)||1),feeFactor=1-stats.config.paymentFeePercent/100;
  var possible=feeFactor>0,required=possible?(monthly+target)/feeFactor:0;
  set('ec-plan-cost',usd(monthly)+' / мес');set('ec-plan-fee','С учётом комиссии Platega '+pct(stats.config.paymentFeePercent));
  set('ec-be-week',feeFactor>0?num(Math.ceil(monthly/(stats.tariffs.weeklyUsd*feeFactor)))+' продаж':'—');set('ec-be-quarter',feeFactor>0&&stats.tariffs.quarterlyUsd>0?num(Math.ceil(monthly/(stats.tariffs.quarterlyUsd*feeFactor)))+' продаж':'—');
  set('ec-plan-revenue',possible?usd(Math.ceil(required)):'—');set('ec-plan-sales',possible?num(Math.ceil(required/average)):'—');
 }
 function input(name,label,value,options){options=options||{};return '<label class="ec-field '+(options.full?'full':'')+'"><span>'+esc(label)+'</span><input name="'+name+'" type="'+(options.type||'number')+'" value="'+esc(value)+'" '+(options.required===false?'':'required')+' '+(options.type==='text'?'maxlength="160"':(options.type==='date'||options.type==='month')?(options.max?'max="'+esc(options.max)+'"':''):'min="'+(options.min??0)+'" max="'+(options.max??100000000)+'" step="'+(options.step||'0.01')+'"')+'></label>';}
 function select(name,label,value,choices,full){return '<label class="ec-field '+(full?'full':'')+'"><span>'+esc(label)+'</span><select name="'+name+'">'+Object.keys(choices).map(function(key){return '<option value="'+esc(key)+'" '+(key===value?'selected':'')+'>'+esc(choices[key])+'</option>';}).join('')+'</select></label>';}
 function formNote(note){el('ec-form-note').hidden=!note;set('ec-form-note',note);}
 function payoutChoices(month){
  var versions=(stats.payoutPartners||[]).filter(function(version){return version.from<=month;});
  var partners=versions.at(-1)?.partners||[],choices=Object.fromEntries(partners.map(function(partner){return [partner.id,partner.name];}));
  var original=dialogContext.item;
  if(original.id&&original.month===month&&!choices[original.partnerId])choices[original.partnerId]=original.partnerName;
  return choices;
 }
 function partnerField(month,partnerId){
  var choices=payoutChoices(month);
  return select('partnerId','Партнёр',partnerId||'',Object.assign({'':'Выберите партнёра'},choices)).replace('<select ', '<select required ');
 }
 function developmentFundField(month,id){
  var scheme=(stats.payoutPartners||[]).filter(function(version){return version.from<=month;}).at(-1);
  var funds=(scheme?.funds||[]).slice(),original=dialogContext.item;
  if(original.id&&original.month===month&&!funds.some(function(fund){return fund.id===original.partnerId;}))funds.push({id:original.partnerId,name:original.partnerName});
  if(funds.length===1)return '<input type="hidden" name="partnerId" value="'+esc(funds[0].id)+'">';
  var choices=Object.fromEntries(funds.map(function(fund){return [fund.id,fund.name];}));
  return select('partnerId','Фонд',id||'',Object.assign({'':funds.length?'Выберите фонд':'За этот месяц фонда нет'},choices),true).replace('<select ','<select required ');
 }
 function operationFields(kind,item){
  var cfg=stats.config,expense=kind==='expense'||kind==='commission',currency=item.currency||'USD';
  var typeField=select('operationType','Тип операции',kind,operationTypes,true);
  if(kind==='development'){
   var direct=dialogContext.direct,selected=stats.selectedMonth,current=today();
   var paidOn=item.date??(selected&&selected!==current.slice(0,7)?'':current);
   var month=paidOn.slice(0,7)||selected||current.slice(0,7);
   return (direct?'':typeField)+input('title','Что оплатили',item.title||'',{type:'text',full:true})+
    input('amount','Сумма, $',item.amount??'',{min:0.01})+input('date','Дата оплаты',paidOn,{type:'date',max:current})+
    '<div class="ec-fund-field">'+developmentFundField(month,item.partnerId)+'</div><div class="ec-form-preview" id="ec-form-preview" hidden></div>';
  }
  if(kind==='payout'){
   var month=item.month||stats.selectedMonth||today().slice(0,7);
   return typeField+partnerField(month,item.partnerId)+input('month','За месяц',month,{type:'month',max:today().slice(0,7)})+
    input('amount','Сумма, $',item.amount??'',{min:0.01})+input('date','Дата выплаты',item.date||today(),{type:'date',max:today()})+'<div class="ec-form-preview" id="ec-form-preview" hidden></div>';
  }
  var html=typeField+input('amount',kind==='withdrawal'?'Сумма вывода':'Сумма',item.amount??item.amountUsd??'',{min:0.01})+select('currency','Валюта',currency,{USD:'Доллары · $',RUB:'Рубли · ₽'});
  if(kind==='withdrawal')html+=input('fee','Комиссия',item.fee??0)+select('feeMode','Как списана',item.feeMode||'additional',{additional:'Сверх суммы',included:'Из суммы вывода'});
  html+=input('date',expense?'Дата платежа':'Дата',(item.date||today()).slice(0,10),{type:'date',max:expense?undefined:today()});
  if(expense)html+=select('frequency','Повторение',item.frequency||'once',frequencies);
  else html+=select('store',kind==='withdrawal'?'Откуда':'Источник',item.store||(kind==='withdrawal'?'web':'other'),stores);
  html+=input('title',kind==='withdrawal'?'Название (необязательно)':'Название',item.title||'',{type:'text',full:true,required:kind!=='withdrawal'});
  if(expense)html+=input('endDate','Повторять до',item.endDate||'',{type:'date',required:false,full:true});
  html+='<div class="ec-form-preview" id="ec-form-preview"></div>';
  return html;
 }
 function showForm(kind,item){
  if(!stats||saving||stats.period!==period)return;item=item||{};returnFocus=document.activeElement;dialogContext={kind:kind,id:item.id||null,confirmDelete:false,item:item,createId:crypto.randomUUID(),direct:kind==='development'&&!!item.partnerId};var html='',heading='',note='';
  if(Object.hasOwn(operationTypes,kind)){heading=dialogContext.direct?(item.id?'Изменить расход фонда':'Расход на развитие'):item.id?'Изменить операцию':'Новая операция';html=operationFields(kind,item);}
  else if(kind==='shares'){
   heading='Изменить доли';
   html='<div class="ec-share-fields" id="ec-share-fields">'+stats.profitShares.map(shareFields).join('')+'</div><button type="button" class="btn-action ec-share-add" id="ec-add-share">Добавить долю</button><div class="ec-form-preview" id="ec-form-preview"></div>';
   note='Сумма долей должна быть 100%.';
  }
  else if(kind==='settings'){
   heading='Настройки экономики';var cfg=stats.config;
   html=input('paymentFeePercent','Комиссия Platega, %',cfg.paymentFeePercent??8,{max:100})+'<details class="ec-settings-extra"><summary>Бюджет инфраструктуры</summary><div class="ec-form-grid">'+(stats.cloudflare?.configured?'<input type="hidden" name="cloudflareMonthlyUsd" value="'+esc(cfg.cloudflareMonthlyUsd)+'"><p class="ec-form-note">Cloudflare: счета через API. Бюджет не используется.</p>':input('cloudflareMonthlyUsd','Cloudflare, $ / мес',cfg.cloudflareMonthlyUsd))+input('domainMonthlyRub','Домен, ₽ / мес',cfg.domainMonthlyRub)+'<label class="ec-form-check"><input type="checkbox" name="cloudflareEnabled" '+(stats.cloudflare?.configured?'disabled ':'')+(cfg.cloudflareEnabled!==false?'checked':'')+'>Учитывать Cloudflare</label><label class="ec-form-check"><input type="checkbox" name="domainEnabled" '+(cfg.domainEnabled!==false?'checked':'')+'>Учитывать домен</label><p class="ec-form-note" style="grid-column:1/-1;margin:0">Бюджет распределяется по дням. При учёте реальных списаний отключите его.</p></div></details>';
   note='Валюта расчётов — USD. Рубли конвертируются по текущему официальному курсу ЦБ.';
  }else if(kind==='builtin'){
   heading=item.title;html=input('amount',item.currency==='USD'?'Бюджет, $ / мес':'Бюджет, ₽ / мес',item.amount,{full:true})+'<div class="ec-form-preview">В выбранном периоде <b>'+usd(item.periodUsd)+'</b></div>';note='Бюджет распределяется по дням месяца.';
  }
  set('ec-dialog-title',heading);el('ec-fields').innerHTML=html;el('ec-form-error').hidden=true;formNote(note);el('ec-delete').hidden=!item.id;set('ec-delete',kind==='builtin'?'Отключить':'Удалить');el('ec-submit').hidden=false;set('ec-submit',item.id||kind==='shares'||kind==='settings'?'Сохранить':'Добавить');set('ec-cancel','Отмена');if(item.id&&field('operationType'))field('operationType').disabled=true;updateFormPreview();el('ec-dialog').showModal();
 }
 function shareFields(share){
  return '<div class="ec-share-row" data-partner-id="'+esc(share.id||'')+'">'+input('shareName','Название',share.name,{type:'text'})+input('sharePercent','Доля, %',share.percent,{max:100})+'<button type="button" class="btn-action btn-danger" data-remove-share>Удалить</button></div>';
 }
 function readShares(){
  return Array.from(el('ec-share-fields').children,function(row){
   var value=row.querySelector('[name="sharePercent"]').value;
   return {id:row.dataset.partnerId||undefined,name:row.querySelector('[name="shareName"]').value.trim(),percent:value===''?NaN:Number(value)};
  });
 }
 function shareTotal(shares){
  return shares.reduce(function(sum,share){return sum+Math.round((share.percent||0)*100);},0);
 }
 function updateFormPreview(){
  if(!dialogContext)return;var kind=dialogContext.kind;
  if(kind==='shares'){
   var shares=readShares(),total=shareTotal(shares),valid=total===10000&&shares.every(function(share){return share.name&&Number.isFinite(share.percent)&&share.percent>=0&&share.percent<=100&&share.percent===Math.round(share.percent*100)/100;});
   var html=previewLine('Итого',pct(total/100));
   if(valid){
    var amounts=splitProfit(shares,stats.profit.operatingUsd);
    html+=shares.map(function(share,i){return previewLine(share.name,usd(amounts[i]));}).join('');
   }
   el('ec-form-preview').innerHTML=html;return;
  }
  if(kind==='payout'||kind==='development'){
   var fund=kind==='development',original=dialogContext.item,month=fund?field('date').value.slice(0,7):field('month').value,id=field('partnerId').value;
   var row=month===stats.selectedMonth&&stats.settlements?.find(function(share){return share.id===id;});
   var preview=el('ec-form-preview');
   preview.hidden=!row;
   if(row){
    var before=Math.round(row.remainingUsd*100)+(original.id&&original.month===month&&original.partnerId===id?Math.round(original.amount*100):0);
    var after=(before-Math.round(Number(field('amount').value||0)*100))/100;
    preview.innerHTML=previewLine(fund?(after<0?'Перерасход фонда':'Останется в фонде'):(after<0?'Переплата после выплаты':'Останется после выплаты'),usd(Math.abs(after)));
   }
   formNote('');return;
  }
  if(!Object.hasOwn(operationTypes,kind))return;
  var amount=Number(field('amount').value)||0,currency=field('currency').value,expense=kind==='expense'||kind==='commission',rate=stats.fx.rubPerUsd,dollars=currency==='USD'?amount:amount/rate,note='';
  if(expense){var once=field('frequency').value==='once';field('endDate').closest('label').hidden=once;field('endDate').disabled=once;field('endDate').min=field('date').value;field('date').closest('label').querySelector('span').textContent=once?'Дата платежа':'Первый платёж';el('ec-form-preview').innerHTML=previewLine(once?'В расходах':field('frequency').value==='yearly'?'Каждый год':'Каждый месяц',usd(dollars));if(currency==='RUB')note='Автоматически по курсу ЦБ: $1 = '+num(rate)+' ₽.';}
  if(kind==='withdrawal'){
   var fee=Number(field('fee').value)||0,included=field('feeMode').value==='included',received=included?amount-fee:amount,debited=included?amount:amount+fee;
   el('ec-form-preview').innerHTML=previewLine('Получено',money(received,currency))+previewLine('Списано',money(debited,currency))+previewLine('В расходах только комиссия',usd(currency==='USD'?fee:fee/rate));
   field('fee').max=included?amount:100000000;
  }
  if(kind==='revenue'){
   var store=field('store').value,isPayout=['appstore','googleplay','rustore'].includes(store),fee=store==='web'?dollars*stats.config.paymentFeePercent/100:0;
   el('ec-form-preview').innerHTML=isPayout?previewLine('Выплата магазина',usd(dollars)):previewLine('В доходе',usd(dollars))+(fee?previewLine('Комиссия '+pct(stats.config.paymentFeePercent),usd(fee)):'');
   note=isPayout?'Продажи уже учтены. Выплата сохранится без повторного дохода.':'';
  }
  formNote(note);
 }
 function previewLine(label,value){return '<div class="ec-preview-line"><span>'+esc(label)+'</span><b>'+esc(value)+'</b></div>';}
 function formDraft(){var result={};['title','date','amount','currency','fee','feeMode','store','frequency','endDate','month','partnerId'].forEach(function(name){var node=field(name);if(node)result[name]=node.value;});return result;}
 function detailLine(label,value,raw){return '<dt>'+esc(label)+'</dt><dd>'+ (raw?value:esc(value))+'</dd>';}
 function showDetails(key){
  var row=journal.find(function(item){return item.key===key;});if(!row){var invoice=(stats.expenses.lines||[]).find(function(line){return line.imported&&'expense:'+line.id===key;});if(invoice)row={title:invoice.title,amountUsd:invoice.amountUsd,date:invoice.date,source:expenseSource(invoice),original:invoice};}if(!row||saving)return;
  returnFocus=document.activeElement;dialogContext={kind:'detail'};set('ec-dialog-title',row.title);var receipt=row.original||{},html=detailLine('Сумма',row.amountUsd==null?'—':usd(row.amountUsd))+detailLine('Дата',row.dateLabel||(row.date&&row.date.includes('T')?new Date(row.date).toLocaleString('ru-RU',{timeZone:'Europe/Moscow',day:'numeric',month:'long',year:'numeric',hour:'2-digit',minute:'2-digit'})+' МСК':dateText(row.date,true)))+detailLine('Источник',row.source);
  if(receipt.amount!=null||receipt.amountRub!=null)html+=detailLine('Исходная сумма',money(receipt.amount??receipt.amountRub,receipt.currency||'RUB'));
  if(receipt.source==='mnogoweb'&&receipt.estimated){
   html+=detailLine('Учёт','Оценка по балансу за день, МСК')+detailLine('Снижение баланса',money(receipt.decrease,receipt.currency));
   if(receipt.covered)html+=detailLine('Уже учтено по счетам',money(receipt.covered,receipt.currency));
   html+=detailLine('Курс ЦБ','$1 = '+num(stats.fx.rubPerUsd)+' ₽');
   if(receipt.matchedManualId)html+=detailLine('Сверка','Заменяет совпадающую ручную запись');
  }else if(receipt.imported)html+=detailLine('Счёт',receipt.receipt||receipt.id)+detailLine('В валюте счёта',money(receipt.amount,receipt.currency))+detailLine('Курс ЦБ','$1 = '+num(stats.fx.rubPerUsd)+' ₽')+detailLine('Учёт',receipt.source==='mnogoweb'?'Оплаченный счёт VPS':'Закрытый счёт · весь аккаунт')+(receipt.matchedManualId?detailLine('Сверка','Заменяет совпадающую ручную запись'): '');
  if(receipt.storeKey==='lava'&&receipt.type==='payment')html+=detailLine('Учёт','Подтверждено Lava.top, до комиссии');
  if(receipt.type==='store'){
   html+=detailLine('Учёт',receipt.includedInRevenue?'По чеку магазина, до комиссии':'Сумма в USD неизвестна');
   if(receipt.verifiedAt)html+=detailLine('Проверка чека',new Date(receipt.verifiedAt).toLocaleString('ru-RU',{timeZone:'Europe/Moscow',dateStyle:'short',timeStyle:'short'})+' МСК');
  }
  if(receipt.type==='estimate')html+=detailLine('Учёт','По тарифу, до комиссии');
  if(receipt.email)html+=detailLine('Email',receipt.email);
  if(receipt.tier)html+=detailLine('Тариф',receipt.tier);
  if(receipt.feeUsd>0)html+=detailLine('Комиссия '+pct(receipt.paymentFeePercent??stats.config.paymentFeePercent),usd(receipt.feeUsd))+detailLine('После комиссии',usd(receipt.netUsd));
  if(receipt.isTest)html+=detailLine('Тестовая оплата',receipt.includedInRevenue?'Включена в доход':'Исключена из дохода');
  if(receipt.txId)html+='<dt class="ec-wide">Номер заказа</dt><dd class="ec-wide"><button type="button" class="ec-detail-copy" data-copy="'+esc(receipt.txId)+'" title="Скопировать номер заказа">'+esc(receipt.txId)+'</button></dd>';
  el('ec-fields').innerHTML='<dl class="ec-detail-list">'+html+'</dl>';formNote(key==='payment-fees'?'Рассчитывается автоматически по каждому платежу СБП.':receipt.type==='estimate'?'Сумма по тарифу. Комиссии и выплаты магазина могут отличаться.':'');el('ec-form-error').hidden=true;el('ec-delete').hidden=true;el('ec-submit').hidden=true;set('ec-cancel','Закрыть');el('ec-dialog').showModal();
 }
 function closeForm(){if(saving)return;el('ec-dialog').close();dialogContext=null;if(returnFocus?.isConnected)returnFocus.focus();}
 async function mutate(path,body){var response=await fetch('/api/admin/economy/'+path,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});var data;try{data=await response.json();}catch(_){throw new Error('Не удалось получить ответ сервера');}if(!response.ok||!data.ok)throw new Error(data.error||'Не удалось сохранить');return data;}
 async function submitForm(event,deleting){
  if(event)event.preventDefault();if(saving||!dialogContext||dialogContext.kind==='detail')return;
  var context=dialogContext,kind=context.kind,body={},path='',expense=kind==='expense'||kind==='commission',group=kind==='development'?'development':kind==='payout'?'payouts':expense||kind==='builtin'?'expenses':kind==='withdrawal'?'withdrawals':'revenues';
  if(deleting===true){path=group+'/delete';body.id=context.id;if(kind==='payout'||kind==='development')body.revision=context.item.revision;}
  else{
   if(!el('ec-form').reportValidity())return;
   if(kind==='payout'||kind==='development'){
    body={id:context.id||context.createId,revision:context.item.revision,partnerId:field('partnerId').value,date:field('date').value,amount:Number(field('amount').value)};
    if(kind==='development'){body.title=field('title').value.trim();}else{body.month=field('month').value;}
    path=group+'/'+(context.id?'update':'add');
   }else if(Object.hasOwn(operationTypes,kind)){
    body={title:field('title').value.trim(),amount:Number(field('amount').value),currency:field('currency').value,date:field('date').value};
    if(expense){body.frequency=field('frequency').value;body.endDate=body.frequency==='once'?null:field('endDate').value||null;body.category=kind==='commission'?'commission':'expense';}
    else{body.store=field('store').value;}
    if(kind==='withdrawal'){body.fee=Number(field('fee').value);body.feeMode=field('feeMode').value;}
    path=group+'/'+(context.id?'update':'add');if(context.id)body.id=context.id;
   }else if(kind==='shares'){
    body={profitShares:readShares()};
    if(body.profitShares.some(function(share){return !share.name;})){formError('Укажите название каждой доли');return;}
    if(shareTotal(body.profitShares)!==10000){formError('Сумма долей должна быть 100%');return;}
    path='settings';
   }
   else if(kind==='builtin'){body[context.item.source==='cloudflare'?'cloudflareMonthlyUsd':'domainMonthlyRub']=Number(field('amount').value);path='settings';}
   else{body={paymentFeePercent:Number(field('paymentFeePercent').value),cloudflareMonthlyUsd:Number(field('cloudflareMonthlyUsd').value),domainMonthlyRub:Number(field('domainMonthlyRub').value),cloudflareEnabled:field('cloudflareEnabled').checked,domainEnabled:field('domainEnabled').checked};path='settings';}
  }
  saving=true;enableActions();el('ec-form-error').hidden=true;var submitLabel=el('ec-submit').textContent,controls=Array.from(el('ec-form').querySelectorAll('button,input,select')).map(function(node){var state={node:node,disabled:node.disabled};node.disabled=true;return state;});set('ec-submit',deleting?'Удаление…':'Сохранение…');
  try{await mutate(path,body);saving=false;closeForm();saving=true;feedback(deleting?(kind==='builtin'?'Бюджет отключён':'Операция удалена'):'Сохранено');await loadEconomy(true);}
  catch(error){formError(error.message);}
  finally{saving=false;enableActions();controls.forEach(function(state){state.node.disabled=state.disabled;});set('ec-submit',submitLabel);if(!dialogContext&&!returnFocus?.isConnected)el('ec-add-operation').focus();}
 }
 function formError(message){el('ec-form-error').hidden=false;set('ec-form-error',message);}
 function openRow(event){var button=event.target.closest('button');if(!button||!stats)return;if(button.dataset.detailKey)return showDetails(button.dataset.detailKey);var kind=button.dataset.editKind,id=button.dataset.id;if(!kind)return;var list=kind==='development'?stats.development:kind==='payout'?stats.payouts:kind==='builtin'?stats.expenses.lines:kind==='revenue'?stats.config.manualRevenues:kind==='withdrawal'?stats.config.withdrawals:stats.config.extraExpenses;var item=(list||[]).find(function(row){return row.id===id;});if(item)showForm(kind,item);}
 function init(){
  if(!el('economy-view'))return;window.loadEconomy=loadEconomy;
  updatePeriodControls();
  el('ec-month-prev').onclick=function(){selectPeriod(monthStep(-1));};
  el('ec-month-next').onclick=function(){selectPeriod(monthStep(1));};
  el('ec-report-month').onchange=function(){if(this.value&&this.validity.valid)selectPeriod(this.value===today().slice(0,7)?'month':this.value);};
  var periodMenu=el('ec-period-menu');
  periodMenu.addEventListener('keydown',function(event){if(event.key==='Escape'&&periodMenu.open){periodMenu.open=false;periodMenu.querySelector('summary').focus();}});
  document.addEventListener('click',function(event){if(periodMenu.open&&!periodMenu.contains(event.target))periodMenu.open=false;});
  el('ec-navigation').onclick=function(event){var button=event.target.closest('[data-ec-view]');if(button)showEconomyView(button.dataset.ecView,false);};
  el('ec-overview').addEventListener('click',function(event){
   var button=event.target.closest('[data-open-view]');if(!button)return;
   if(button.dataset.openView==='ledger')openLedger('all');else showEconomyView('shares',true);
  });
  function openLedger(type,source){
   el('ec-search').value='';el('ec-store-filter').value=source||'all';el('ec-receipt-mode').value=type;
   receiptMode=type;page=0;renderReceipts();showEconomyView('ledger',true);
  }
  el('ec-breakdown').addEventListener('click',function(event){
   var button=event.target.closest('[data-open-expenses]');
   if(button)openLedger(button.dataset.openExpenses,button.dataset.expenseSource);
   else openRow(event);
  });
  el('ec-recent-list').addEventListener('click',openRow);
  el('ec-shares').querySelector('[data-payout-history]').onclick=function(){openLedger('payout');};
  el('ec-allocation-list').onclick=function(event){
   var fund=event.target.closest('[data-fund-expense]');
   if(fund){showForm('development',{partnerId:fund.dataset.fundExpense});return;}
   var button=event.target.closest('[data-pay-partner]');if(!button)return;
   var share=stats.settlements.find(function(row){return row.id===button.dataset.payPartner;});
   showForm('payout',{partnerId:share.id,month:stats.selectedMonth,amount:share.remainingUsd>0?share.remainingUsd:''});
  };
  el('ec-period-tabs').addEventListener('click',function(event){var button=event.target.closest('[data-period]');if(button)selectPeriod(button.dataset.period);});
  el('ec-refresh').onclick=function(){loadEconomy(true);};el('ec-settings').onclick=function(){showForm('settings');};el('ec-edit-shares').onclick=function(){showForm('shares');};el('ec-add-operation').onclick=function(){showForm('expense');};el('ec-add-expense').onclick=function(){showForm('expense');};
  el('ec-receipt-mode').onchange=function(){receiptMode=this.value;page=0;renderReceipts();};
  el('ec-expense-filter').addEventListener('change',renderExpenses);
  el('ec-platega-panel').addEventListener('toggle',function(){if(this.open)loadPlatega(false);});el('ec-platega-refresh').onclick=function(){loadPlatega(true);};el('ec-cloudflare-refresh').onclick=syncCloudflare;
  ['ec-search','ec-store-filter'].forEach(function(id){el(id).addEventListener(id==='ec-search'?'input':'change',function(){page=0;renderReceipts();});});
  el('ec-prev').onclick=function(){page--;renderReceipts();};el('ec-next').onclick=function(){page++;renderReceipts();};el('ec-receipts-body').addEventListener('click',openRow);el('ec-expenses-body').addEventListener('click',openRow);
  el('ec-feedback').querySelector('button').onclick=function(){el('ec-feedback').hidden=true;};['ec-plan-target','ec-plan-average'].forEach(function(id){el(id).addEventListener('input',updatePlanner);});
  el('ec-form').addEventListener('input',function(event){if(event.target.name!=='operationType')updateFormPreview();});
  el('ec-form').addEventListener('change',function(event){
   if(event.target.name==='date'&&dialogContext.kind==='development'){
    var choice=field('partnerId');choice.closest('.ec-fund-field').innerHTML=developmentFundField(event.target.value.slice(0,7),choice.value);
   }
   if(event.target.name==='month'&&dialogContext.kind==='payout'){
    var partner=field('partnerId');partner.closest('label').outerHTML=partnerField(event.target.value,partner.value);
   }
   if(event.target.name==='operationType'&&!dialogContext.id){var draft=formDraft(),kind=event.target.value;dialogContext.kind=kind;if((kind==='payout'||kind==='development')&&draft.currency==='RUB')draft.amount='';if(kind==='withdrawal'&&!draft.title&&draft.amount==='')draft.currency='USD';el('ec-fields').innerHTML=operationFields(kind,draft);field('operationType').focus();}
   updateFormPreview();
  });
  el('ec-form').addEventListener('submit',submitForm);el('ec-cancel').onclick=closeForm;
  el('ec-delete').onclick=function(){if(!dialogContext.confirmDelete){dialogContext.confirmDelete=true;set('ec-delete',dialogContext.kind==='builtin'?'Подтвердить отключение':'Подтвердить удаление');return;}submitForm(null,true);};
  el('ec-fields').addEventListener('click',function(event){
   var button=event.target.closest('#ec-add-share,[data-remove-share]');if(!button||saving)return;
   var rows=el('ec-share-fields');
   if(button.id==='ec-add-share'){
    rows.insertAdjacentHTML('beforeend',shareFields({name:'',percent:0}));
    rows.lastElementChild.querySelector('input').focus();
   }else{
    var row=button.closest('.ec-share-row'),next=row.nextElementSibling||row.previousElementSibling;
    row.remove();
    (next?.querySelector('[data-remove-share]')||el('ec-add-share')).focus();
   }
   el('ec-form-error').hidden=true;updateFormPreview();
  });
  el('ec-fields').addEventListener('click',async function(event){var button=event.target.closest('[data-copy]');if(!button)return;try{await navigator.clipboard.writeText(button.dataset.copy);set('ec-form-note','Номер заказа скопирован');el('ec-form-note').hidden=false;}catch(_){formError('Не удалось скопировать номер заказа');}});
  el('ec-dialog').addEventListener('cancel',function(event){event.preventDefault();closeForm();});
  el('ec-dialog').addEventListener('click',function(event){if(event.target===el('ec-dialog')){var rect=el('ec-dialog').getBoundingClientRect();if(event.clientX<rect.left||event.clientX>rect.right||event.clientY<rect.top||event.clientY>rect.bottom)closeForm();}});
  if(location.hash.split('/')[0]==='#economy'||localStorage.getItem('pdd-admin-feature')==='economy')loadEconomy();
 }
 window.loadEconomy=loadEconomy;if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init);else init();
})();`;
