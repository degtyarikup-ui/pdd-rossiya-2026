// Israel copy of the PDD admin design system. No cross-site scripts or styles.
import { mount } from './panel_client.js';
const base = String.raw`
:root{
 --bg:#F4F5F7;--sidebar-bg:#FFFFFF;--card-bg:#FFFFFF;--card-border:transparent;
 --text:#17191E;--text-muted:#636D7B;--text-light:#555E6E;
 --primary:#0574F8;--primary-hover:#0065DE;--primary-subtle:#E8F1FF;
 --success:#15966B;--success-subtle:#E9F6EF;--danger:#D44C31;--danger-subtle:#FCEDE8;
 --surface-gray:#F1F3F6;--surface-hover:#E8ECF1;
 --admin-radius:20px;--admin-gap:16px;--admin-divider:#EDF0F3;
 --admin-type-page:clamp(24px,2.3vw,30px);
 --admin-type-dialog:clamp(20px,1.8vw,24px);
 --admin-type-section:18px;--admin-type-title:16px;
 --admin-type-body:14px;--admin-type-control:13px;--admin-type-caption:12px;
 --admin-type-metric:clamp(26px,2.4vw,34px);
 --admin-weight-medium:500;--admin-weight-semibold:600;
 --admin-leading-title:1.3;--admin-leading-body:1.5;
 --font:-apple-system,BlinkMacSystemFont,'Segoe UI',Inter,Roboto,sans-serif;
 color-scheme:light
}
body{display:block;overflow-x:visible;background:var(--bg);margin:0;color:var(--text);font-size:var(--admin-type-body);line-height:var(--admin-leading-body);font-family:var(--font);font-feature-settings:"cv11","ss01";min-height:100svh}
button,input,select,textarea{font-family:inherit}button,a,input,select,textarea{-webkit-tap-highlight-color:transparent}
button{letter-spacing:0}button:disabled{cursor:default;opacity:.45}button:focus-visible,a:focus-visible,summary:focus-visible,input:focus-visible,select:focus-visible,textarea:focus-visible{outline:2px solid #0574F8;outline-offset:3px}
.admin-wrapper {
 display:flex;
 width:100%;
 min-height:100dvh;
 margin:0;
 background:var(--bg);
 isolation:isolate;
}
.sidebar {
 width:clamp(184px,15vw,218px);
 flex:0 0 auto;
 align-self:flex-start;
 position:sticky;
 top:0;
 height:100dvh;
 background:var(--sidebar-bg);
 transition:width .18s ease;
}
.sidebar-brand{padding:26px 20px 28px;gap:8px;min-height:86px}.brand-info{gap:10px}.brand-info img{height:29px;width:29px;border-radius:8px;box-shadow:none}.admin-brand-name{font-size:15px;font-weight:650;letter-spacing:-.4px;white-space:nowrap;color:var(--text)}
.sidebar-toggle-btn{width:26px;height:26px;border:0;border-radius:50%;color:#9198A5}.sidebar-toggle-btn:hover{background:var(--surface-gray);border:0}
.sidebar-menu{gap:5px;padding:0 14px;flex:1;min-height:0;overflow-y:auto}.nav-item{width:100%;border:0;border-radius:12px;min-height:42px;padding:11px 14px;gap:11px;font-size:12.5px;font-weight:550;line-height:1.3;color:#7B8290;background:transparent;text-align:left}.nav-item svg{width:17px;height:17px;stroke-width:1.7;flex-shrink:0}.nav-item:hover{background:#F4F5F7;color:#17191E}.nav-item.active{background:#17191E;color:#fff;font-weight:600}.nav-item[data-feature="users"]{margin-top:18px}
.sidebar-footer{padding:16px 14px 20px}.btn-logout{justify-content:flex-start;background:transparent;color:#747B88;border-radius:11px;font-size:12px;font-weight:550;padding:10px 14px}.btn-logout:hover{background:#F4F5F7;color:#17191E}.sidebar.collapsed{width:68px}.sidebar.collapsed .admin-brand-name{display:none}.sidebar.collapsed .sidebar-brand{padding:22px 8px 18px}.sidebar.collapsed .brand-info img{width:30px!important;height:30px!important;box-shadow:none!important;border-radius:8px!important}.sidebar.collapsed .sidebar-toggle-btn{background:transparent!important;border:0!important;border-radius:50%!important}.sidebar.collapsed .nav-item{border-radius:12px;width:44px;height:44px}.sidebar.collapsed .nav-item[data-feature="users"]{margin-top:14px}.sidebar.collapsed .sidebar-footer{padding:16px 8px}.sidebar.collapsed .btn-logout{border-radius:12px}
.main-area,.content{width:100%;max-width:none;min-width:0;margin:0;padding:clamp(18px,1.8vw,30px) clamp(12px,2vw,32px) clamp(24px,2.5vw,40px);background:var(--bg)}
.top-bar,.header{min-height:44px;margin-bottom:clamp(16px,1.5vw,24px);gap:12px 20px;align-items:center;flex-wrap:wrap}.view-title,.page-title{font-size:29px;font-weight:580;line-height:1.2;letter-spacing:-1.1px}.top-actions{gap:8px;max-width:100%;margin-left:auto}.admin-data-state{font-size:11px;padding:0 8px;color:var(--text-muted);font-weight:450}.admin-data-state::before{width:5px;height:5px}.segmented{padding:4px;border-radius:12px;background:#E9ECF1}.segmented button{padding:7px 12px;font-size:11.5px;border-radius:9px;font-weight:550}.segmented button.active{background:#fff;color:var(--text);font-weight:650}.btn-icon{height:36px;width:36px;background:#fff;border-radius:11px;color:#6B7381}.btn-icon:hover{background:#E8ECF1}
.btn-action,.uv-btn,.uv-icon-btn{border:0;border-radius:10px;background:#F0F2F5;color:#343B49;font-size:12px;font-weight:550;min-height:34px;padding:8px 13px;line-height:1.25;box-shadow:none;transition:background .15s}.btn-action:hover,.uv-btn:hover,.uv-icon-btn:hover{background:#E6EAF0;color:#17191E}.btn-action.btn-primary,.btn-action.primary,.uv-btn.primary{background:var(--primary);color:#fff;font-weight:600}.btn-action.btn-primary:hover,.btn-action.primary:hover,.uv-btn.primary:hover{background:var(--primary-hover);color:#fff}.btn-action.btn-danger,.uv-btn.danger{background:var(--danger-subtle);color:var(--danger)}
.card,.an-card,.nt-card,.uv-card,.kpi-card,.tasks-kpi-card,.tasks-toolbar,.task-item,.task-card,.tasks-column,.tasks-kanban-col,.ln-card{border:0!important;box-shadow:none!important;border-radius:var(--admin-radius);background:#fff;min-width:0}
.card{padding:22px 24px;margin-bottom:16px}.card-head{gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:18px}.card-title{font-size:15px;font-weight:600;letter-spacing:-.25px;line-height:1.35;gap:8px}.card-title svg{width:16px;height:16px;stroke-width:1.6;color:#747B88}.kpi-card{padding:20px 22px}.kpi-grid{gap:16px;margin-bottom:16px}.kpi-value,.kpi-val{font-size:32px;font-weight:580;letter-spacing:-1px;line-height:1.2}.kpi-label,.kpi-head{font-size:12px;text-transform:none;letter-spacing:0;font-weight:500;color:var(--text-muted)}
.form-label{font-size:11px;font-weight:550;text-transform:none;letter-spacing:0;color:#6D7583;margin-bottom:6px}.form-group{min-width:0}input:not([type="checkbox"]):not([type="radio"]):not([type="color"]):not([type="range"]),select,textarea{border:0;border-radius:10px;background:#F3F5F8;color:#242A35;min-height:36px;font-size:var(--admin-type-body);box-shadow:none}input:focus,select:focus,textarea:focus{background:#EEF2F8}.sc-input{border:0!important}.an-search{border:0;background:#F3F5F8}.an-clear{border:0;background:#F0F2F5}
input[type="checkbox"],input[type="radio"]{accent-color:#0574F8;box-shadow:none}.an-table,.ln-table,table{font-size:12.5px}.an-table th,table th{font-size:10px;font-weight:550;letter-spacing:.45px;color:var(--text-muted);text-transform:uppercase;background:transparent}.an-table td,table td{font-weight:500;padding-top:13px;padding-bottom:13px;border-color:var(--admin-divider)}.an-table-name{font-weight:550}.an-tabs,.uv-seg,.sc-tabs{gap:3px}.an-tabs,.uv-seg{background:#F0F2F6;border-radius:10px;padding:3px}.an-tabs button,.uv-seg button{border-radius:8px;padding:6px 11px;font-weight:550;font-size:11px}.an-tabs button.active,.uv-seg button.active{background:#fff;color:#242A35;box-shadow:none}.an-help summary{border:0;background:#F3F5F8;color:#8A92A0;font-size:10px}.an-help>div{border:0;box-shadow:0 10px 36px #17223618;border-radius:12px;color:#5E6878}.an-pagination button{border:0;background:#F0F2F5;border-radius:8px}.an-pagination span{font-size:11px}

  .country-tabs{display:flex;flex:none;gap:3px;background:#F1F3F6;border-radius:12px;padding:4px;margin:0 14px 17px}
  .country-tabs>*{flex:1;min-width:0;text-align:center;color:#636D7B;font:600 12px/30px var(--font);border-radius:9px;text-decoration:none}
  .country-tabs a:hover{color:#0574F8;background:#E8ECF1}
  .country-tabs [aria-current]{color:#17191E;background:white;box-shadow:0 1px 3px #17191E12}
  @media(min-width:901px){.sidebar.collapsed .country-tabs{display:none}}
  @media(max-width:900px){.country-tabs{grid-column:1 / -1;margin-bottom:10px}}
`;
const css = `
*{box-sizing:border-box}
[hidden]{display:none!important}
button,a{cursor:pointer;color:inherit;font:inherit;text-decoration:none}
button{background:#f0f2f5;border:none;font-size:13px;font-weight:550;border-radius:11px;min-height:38px;padding:8px 15px}
button:hover{background:#e4e9ef}
button.primary{background:var(--primary);color:white}
button.primary:hover{background:var(--primary-hover)}
button:disabled{opacity:.5}
.sidebar,.sidebar-menu{display:flex;flex-direction:column}
.sidebar-brand,.brand-info,.nav-item,.top-bar,.row,.btn-logout,.country-tabs,.periods{display:flex;align-items:center}
.brand-info{font-size:15px;font-weight:620;white-space:nowrap}
.logo{display:inline-grid;place-items:center;font:800 24px/1 Arial;color:white;background:#0574f8;width:30px;height:30px;border-radius:9px;transform:rotate(-6deg)}
.sidebar-brand,.top-bar,.between{justify-content:space-between}
.sidebar-toggle-btn{min-height:26px;padding:0;background:transparent;font-size:21px}
.nav-item{color:#798393;white-space:nowrap;font-weight:520;font-size:13px}
.nav-item:hover{background:var(--surface-gray);color:var(--text)}
.nav-item.active{background:var(--text);color:#fff}
.sidebar-footer button{gap:10px}
.sidebar-menu svg{width:17px;height:17px;flex:none}
.nav-item[data-id=users],.nav-item[data-id=support]{margin-top:13px}
h1,h2,h3,p{margin:0}
h1{font-size:clamp(24px,2vw,30px);letter-spacing:-1px;font-weight:620;line-height:1.25}
h2{font-size:17px;font-weight:600;letter-spacing:-.4px;margin-bottom:18px}
h3{font-size:14px;font-weight:580}
.row{gap:10px;flex-wrap:wrap}
.top-bar{display:flex}
.periods{border-radius:12px;padding:4px;background:#E8ECF1}
.periods button{background:transparent;min-height:30px;padding:6px 12px;color:#636D7B}
.periods button.active{background:white;color:#17191E;border-radius:8px}
.refresh{font-size:19px;padding:0;width:38px;background:white}
small,.muted,label{color:var(--text-muted);font-size:12px}
.stamp:before{content:"";width:6px;height:6px;background:#15966b;border-radius:50%;display:inline-block;margin-right:6px}
.grid{display:grid;gap:16px;grid-template-columns:repeat(3,minmax(0,1fr));margin-bottom:16px}
.kpis{grid-template-columns:repeat(4,minmax(0,1fr))}
.surface{background:white;padding:22px 24px;border-radius:20px;min-width:0;overflow-wrap:anywhere}
.stack>*+*{margin-top:16px}
.kpi small{display:block;font-size:13px}
.kpi b{display:block;font-size:clamp(25px,2.4vw,34px);font-weight:580;line-height:1.24;margin-top:14px;letter-spacing:-.9px}
.blue{background:#0574f8;color:#fff}.blue small{color:#fff}
.tick{margin:5px 0 16px}
.stats{display:flex;justify-content:space-between;gap:6px}
.stats b{display:block;font-size:clamp(19px,1.65vw,28px);letter-spacing:-.6px;font-weight:600}
.plot{width:100%;height:165px;display:block;margin-top:24px;overflow:visible}
.legend{display:flex;flex-wrap:wrap;gap:14px;font-size:11px;color:#687484;margin-top:10px}
.legend i{width:8px;height:8px;border-radius:8px;margin-right:6px;display:inline-block}
.labels{display:flex;justify-content:space-between;font-size:11px;color:#687484;margin-top:12px}
.bar{background:#e8f1ff;display:block;border-radius:6px;height:12px;overflow:hidden}.bar i{display:block;background:var(--primary);height:100%}
.barrow{display:grid;grid-template-columns:125px 1fr 65px;gap:14px;align-items:center;margin:16px 0}.barrow b{text-align:right}
p{line-height:1.65}.empty{padding:24px 0;text-align:center;color:#697485}
.wrap{overflow:auto}table{width:100%;border-collapse:collapse;text-align:left}td,th{padding:14px 10px;vertical-align:top;border-bottom:1px solid #edf0f3;min-width:80px;overflow-wrap:anywhere;max-width:390px}
label{display:flex;flex-direction:column;gap:7px;font-weight:550;min-width:0;flex:1}
form{display:grid;gap:14px}
input:not([type=checkbox]),textarea,select{display:block;width:100%;padding:12px 14px!important;font-size:14px!important;min-width:0;border-radius:12px;border:none;background:#f1f3f6}
textarea{resize:vertical;min-height:105px}
label.check{flex-direction:row;align-items:center}
.check input{width:18px;height:18px}
.tag{border-radius:9px;padding:5px 10px;background:#eaf6ef;color:#137752;font-size:12px;font-weight:550}
.tag.gray{color:#636d7b;background:#f1f3f6}
.split{display:grid;grid-template-columns:minmax(255px,1fr) minmax(0,2fr);gap:16px}
#login{max-width:400px;padding:32px;margin:clamp(24px,15vh,180px) auto 0;width:calc(100% - 28px);gap:18px}
#login h1{font-size:23px}
#login p,#login summary{font-size:14px;color:var(--text-muted)}
#login summary{cursor:pointer}
#login details{border-top:1px solid var(--admin-divider);padding-top:16px}
#login details label{margin:16px 0 10px}
#login button{width:100%}
#sso{display:block;background:var(--primary);text-align:center;border-radius:11px;padding:12px;color:white;font-size:14px;font-weight:600}
#sso:hover{background:var(--primary-hover)}
#login-error:empty{display:none}
#login-error{color:var(--danger)}
#login .link{font-size:13px;text-align:center}
#error{background:#fff0ef;color:#ad371c;padding:12px 15px;border-radius:12px;margin-bottom:14px}
.chat{max-height:52vh;overflow:auto;display:flex;flex-direction:column;gap:12px;margin-bottom:20px}
.bubble{background:#f4f5f7;padding:14px;border-radius:16px;max-width:85%;align-self:flex-start;white-space:pre-wrap}
.bubble.mine{background:#e8f1ff;align-self:flex-end}.bubble img{max-width:100%;max-height:300px}
.thread{display:block;width:100%;text-align:left;margin-top:8px;padding:12px;overflow:hidden;white-space:nowrap;text-overflow:ellipsis}
.thread.active{background:#e8f1ff;color:#0565d6}
.link{color:var(--primary);text-decoration:underline}
@media(min-width:901px){.sidebar.collapsed{width:76px}.collapsed .nav-item span,.collapsed .brand-info,.collapsed .btn-logout span{display:none}.collapsed .sidebar-brand,.collapsed .nav-item{justify-content:center}.collapsed .sidebar-toggle-btn{transform:rotate(180deg)}}
@media(max-width:1200px){.surface{padding:18px}.grid:not(.kpis){grid-template-columns:1fr}.kpis{grid-template-columns:1fr 1fr}}
@media(max-width:900px){.admin-wrapper{display:block}.sidebar,.sidebar.collapsed{transition:none;width:100%;height:auto;position:static;display:grid;grid-template-columns:minmax(0,1fr) auto;align-items:center}.sidebar-brand{min-height:0;padding:14px 18px}.sidebar-toggle-btn{display:none}.sidebar-footer{grid-column:2;grid-row:1;padding:8px 12px}.sidebar-menu{grid-column:span 2;flex-direction:row;overflow:auto;padding-bottom:12px;align-items:center}.sidebar-menu .nav-item{margin:0;flex:none;width:auto}.stamp{display:none}.main-area{padding:20px 14px}.split{grid-template-columns:1fr}.periods button{padding:6px 8px;font-size:12px}.surface{padding:16px}.grid{gap:10px}.kpi small{font-size:12px}.kpi b{margin-top:8px}.barrow{grid-template-columns:88px 1fr 48px}.row label{flex-basis:160px}}
`;
export function panel() {
  const nonce = crypto.randomUUID();
  const html = `<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Израиль · PDD Drive</title><style>${base}${css}</style></head>
  <body><form class="surface" id="login" method="post" hidden><div class="row"><span class="logo">ל</span><h1>PDD Drive · Израиль</h1></div>
  <p>Если вы уже вошли в панель России, повторно вводить пароль не потребуется.</p>
  <a id="sso" href="https://pdd-install-notifier.sergei-pdd.workers.dev/admin/israel#analytics" rel="noreferrer">Войти через панель России</a>
  <details id="reserve"><summary>Войти с отдельным паролем Израиля</summary>
  <label>Пароль Израиля<input type="password" required autocomplete="current-password" name="password"></label>
  <button type="submit">Войти только в Израиль</button></details><small id="login-error" role="alert"></small>
  <a href="https://pdd-install-notifier.sergei-pdd.workers.dev/admin#analytics" class="link" rel="noreferrer">Перейти в панель России</a></form>
  <div class="admin-wrapper" id="app" hidden><aside class="sidebar"><div class="sidebar-brand"><div class="brand-info"><span class="logo">ל</span>PDD Drive</div>
  <button class="sidebar-toggle-btn" id="toggle" aria-label="Свернуть меню">‹</button></div>
  <div class="country-tabs" role="group" aria-label="Страна"><a id="ru" rel="noreferrer" referrerpolicy="no-referrer" href="https://pdd-install-notifier.sergei-pdd.workers.dev/admin#analytics">Россия</a><span aria-current="page">Израиль</span></div>
  <nav class="sidebar-menu"></nav>
  <div class="sidebar-footer"><button class="btn-logout" id="logout" aria-label="Выйти из Израиля" title="Для выхода из обеих панелей выйдите из России">↪ <span>Выйти из Израиля</span></button></div></aside>
  <main class="main-area"><header class="top-bar"><h1></h1><div class="row"><small class="stamp"></small><div class="periods"></div><button class="refresh" title="Обновить" aria-label="Обновить">⟳</button></div></header>
  <div id="error" role="alert" hidden></div><div id="body"></div></main></div>
  <script nonce="${nonce}">(${mount.toString()})();</script></body></html>`;
  return new Response(html, {
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'no-store',
      'X-Frame-Options': 'DENY',
      'Referrer-Policy': 'no-referrer',
      'X-Content-Type-Options': 'nosniff',
      'Content-Security-Policy':
        "default-src 'none'; connect-src 'self'; img-src 'self'; script-src 'nonce-" +
        nonce +
        "'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'",
    },
  });
}
