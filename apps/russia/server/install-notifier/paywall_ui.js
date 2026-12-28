import { BRAND_ICON_PATHS, BRAND_SVGS } from './brand_icons.js';
import { legacyPayment, paywallLabels } from './premium_offers.js';
import { preview } from './paywall_preview.js';

const icon = path => `<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${path}"/></svg>`;
const card = icon('M4 5h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2ZM2 10h20M6 15h3');
const sheet = icon('M4 10v10h16V10M5 4h14l3 5a3.34 3.34 0 0 1-6.67 0 3.34 3.34 0 0 1-6.66 0A3.34 3.34 0 0 1 2 9ZM10 20v-6h4v6');
const reset = icon('M4 4v6h6M4 10a8 8 0 1 1 1 7');

const choices = [
  ['card', 'Карта', card],
  ['wallet', 'Кошелёк', icon('M19 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2H5a2 2 0 0 1-2-2M21 11h-5a3 3 0 0 0 0 6h5m-5-3h.2')],
  ['star', 'Звезда', icon('m12 2 3 6.5 7 1-5 5 1.2 7L12 18l-6.2 3.5L7 14.5l-5-5 7-1Z')],
  ['bolt', 'Молния', icon('M14 2 5 14h6l-1 8 9-12h-6z')],
  ['none', 'Без иконки', ''],
];
const stores = [['googleplay', 'Google Play'], ['rustore', 'RuStore'], ['appstore', 'App Store']];
const storeLogo = key => key === 'appstore'
  ? `<svg aria-hidden="true" class="brand-svg pb-appstore" viewBox="-5 -5 34 34"><path fill="white" d="${BRAND_ICON_PATHS.appstore}"/></svg>`
  : BRAND_SVGS[key];

const device = ([store, title]) => `
  <figure class="pb-device" data-store="${store}">
    <figcaption>${storeLogo(store)}${title}</figcaption>
    <div class="pb-phone">
      <div class="pb-controls">
        <div class="pb-action" data-slot="standard"><span></span></div>
        <div class="pb-action" data-slot="lava"><span></span></div>
      </div>
    </div>
  </figure>`;

const picker = key => choices.map(([id, name, svg]) => `
  <label title="${name}">
    <input type="radio" name="${key}Icon" value="${id}" aria-label="${name}" ${id === (key === 'standard' ? 'none' : 'card') ? 'checked' : ''}>
    <span>${svg || name}</span>
  </label>`).join('');

export const PAYWALL_NAV = `<button class="nav-item" data-feature="paywall">${card}<span>Кнопки оплаты</span></button>`;
const row = (id, name, symbol, label) => `
<div class="pb-row">
  <div class="pb-head">
    <div class="pb-destination">
      <i id="pb-${id}-glyph">${symbol}</i>
      <select id="pb-${id}-action" aria-label="Действие кнопки ${id === 'standard' ? 1 : 2}">
        <option value="plans">Оплата в магазине</option>
        <option value="lava" ${id === 'lava' ? 'selected' : ''}>Lava.top</option>
        <option value="platega">Platega · СБП</option>
        <option value="link">Своя ссылка</option>
      </select>
      ${icon('m7 10 5 5 5-5')}
    </div>
    <input id="pb-${id}-on" type="checkbox" role="switch" aria-label="Показывать · ${name}" checked>
  </div>
  <input id="pb-${id}-url" type="url" autocomplete="off" placeholder="https://" maxlength="2048" aria-label="Ссылка кнопки ${id === 'standard' ? 1 : 2}" hidden disabled>
  <div class="pb-input">
    <input type="text" id="pb-${id}" required maxlength="36" autocomplete="off" placeholder="Подпись кнопки" value="${label}" aria-label="Подпись · ${name}">
    <button type="button" id="pb-${id}-reset" aria-label="Вернуть подпись · ${name}" title="Вернуть подпись" hidden>${reset}</button>
  </div>
  <div class="pb-options">
    <span>Иконка</span>
    <div class="pb-icons" role="radiogroup" aria-label="Иконка кнопки ${id === 'standard' ? 1 : 2}">${picker(id)}</div>
    <span>Магазины</span>
    <div class="pb-stores" role="group" aria-label="Магазины кнопки ${id === 'standard' ? 1 : 2}">
      ${stores.map(([key, title]) => `<label><input type="checkbox" name="${id}Stores" value="${key}" checked><span>${storeLogo(key)}${title}</span></label>`).join('')}
    </div>
  </div>
  <div class="pb-reserve" id="pb-${id}-reserve" hidden>
    <div class="pb-route">
      <label for="pb-${id}-fallback">При сбое Lava.top</label>
      <div class="pb-destination">
        <select id="pb-${id}-fallback" aria-label="Резерв кнопки ${id === 'standard' ? 1 : 2}">
          <option value="">Без резерва</option>
          <option value="platega">Platega · СБП</option>
        </select>${icon('m7 10 5 5 5-5')}
      </div>
    </div>
    <div class="pb-secondary" id="pb-${id}-secondary" hidden>
      <label for="pb-${id}-caption">Подпись для СБП</label>
      <input type="text" id="pb-${id}-caption" maxlength="36" autocomplete="off" value="Оплатить через СБП" disabled>
    </div>
  </div>
</div>`;

export const PAYWALL_VIEW = `
<section id="paywall-view" style="display:none">
<style>
#paywall-view{container:paywall / inline-size}
#paywall-view [hidden]{display:none!important}
.pb-layout{display:grid;grid-template-columns:minmax(0,568px) minmax(305px,346px);align-items:start;gap:clamp(20px,3vw,48px)}
#paywall-view .card{padding:24px;margin:0}
.pb-row+.pb-row,.pb-footer{border-top:1px solid var(--admin-divider);margin-top:22px;padding-top:22px}
.pb-head,.pb-head label,.pb-footer,.pb-action,.pb-head i,.pb-input button{display:flex;align-items:center;gap:12px}
.pb-head,.pb-footer{justify-content:space-between}
.pb-destination{position:relative;display:flex;align-items:center;gap:6px;min-width:0}
#paywall-view select{appearance:none;min-width:0;max-width:100%;width:auto;font:inherit;font-size:16px;font-weight:650;padding:8px 22px 8px 6px;border:0;border-radius:8px;background:var(--card-bg);color:var(--text);cursor:pointer}
#paywall-view select:hover{background:var(--surface-gray)}
#paywall-view select:focus-visible{outline:3px solid #0574f855}
.pb-destination>svg{position:absolute;right:1px;color:var(--text-muted);pointer-events:none}
#paywall-view input[type=url]{margin-top:12px}
#paywall-view input[type=url]:user-invalid{border-color:var(--danger)}
#paywall-view .pb-head i{flex:none}
.pb-head i{width:36px;height:36px;justify-content:center;background:var(--primary-subtle);color:var(--primary);border-radius:11px}
.pb-row:has(input[role=switch]:not(:checked)) .pb-head i{background:var(--surface-gray);color:var(--text-muted)}
#paywall-view input[role=switch]{appearance:none;flex:none;width:44px;height:26px;padding:3px;border-radius:20px;border:0;margin:0;cursor:pointer;background:#b5bbc5;transition:background .15s}
#paywall-view input[role=switch]:checked{background:var(--primary)}
.pb-head input:before{content:'';display:block;width:20px;height:20px;background:#fff;box-shadow:0 1px 4px #0002;border-radius:50%;transition:transform .15s}
.pb-head input:checked:before{transform:translateX(18px)}
#paywall-view input:focus-visible,#paywall-view button:focus-visible{outline:3px solid #0574f855;outline-offset:2px}
.pb-input{position:relative;margin-top:12px}
#paywall-view :is(input[type=text],input[type=url]){width:100%;min-height:48px;box-sizing:border-box;padding:10px 46px 10px 14px;border:1px solid var(--admin-divider);background:var(--surface-gray);border-radius:12px;font:inherit;font-size:15px;color:var(--text)}
#paywall-view :is(input[type=text],input[type=url]):focus{background:var(--card-bg);border-color:var(--primary)}
.pb-input button{position:absolute;right:4px;top:4px;width:40px;height:40px;justify-content:center;background:transparent;color:var(--text-muted);cursor:pointer;border:0;border-radius:10px}
.pb-input button:hover{color:var(--primary);background:var(--primary-subtle)}
.pb-input svg{width:17px}
.pb-reserve{margin-top:16px;padding:12px 14px;border-radius:14px;background:var(--surface-gray)}
.pb-route,.pb-health{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:8px}
#paywall-view .pb-reserve label{font-size:14px;font-weight:550;color:var(--text);margin:0}
#paywall-view .pb-reserve select{font-size:14px;padding-left:12px;padding-right:30px}
.pb-reserve .pb-destination>svg{right:6px}
.pb-secondary{display:grid;gap:6px;margin-top:10px}
#paywall-view .pb-secondary input[type=text]{background:var(--card-bg);padding-right:12px;min-height:42px}
.pb-health{grid-column:1/-1;width:100%;box-sizing:border-box;border-radius:14px;background:var(--card-bg);padding:12px 16px;font-size:13px;color:var(--text-muted)}
.pb-health strong{display:block;color:var(--text);font-size:14px;margin-bottom:4px}
.pb-health strong:before{content:'';display:inline-block;width:8px;height:8px;background:var(--text-muted);border-radius:50%;margin-right:7px}
.pb-health[data-state=down] strong:before{background:#f29919}
.pb-health[data-state=up] strong:before{background:#21b571}
#paywall-view .pb-health select{font-size:13px;padding:9px 30px 9px 12px;background:var(--surface-gray)}
.pb-health .pb-destination>svg{right:6px}
.pb-help{margin:14px 0 0;font-size:13px;line-height:1.45;color:var(--text-muted)}
.pb-footer{font-size:13px;color:var(--text-muted)}
#pb-save,#pb-retry{font:inherit;font-weight:600;padding:0 20px;min-height:44px;border:0;border-radius:12px;background:var(--primary);color:white;cursor:pointer}
#pb-save:disabled{cursor:default;background:var(--surface-gray);color:var(--text-muted)}
#pb-status[data-error]{color:var(--danger)}
#pb-retry{color:var(--primary);background:transparent;padding:0 4px}
.pb-phone{position:relative;box-sizing:border-box;width:100%;max-width:272px;aspect-ratio:390/844;border:clamp(6px,2.95cqi,8px) solid #14171c;border-radius:16% / 7.4%;background:#0574f8 url("${preview}") center top/100% auto no-repeat;overflow:hidden;box-shadow:0 10px 24px #13233e22;justify-self:center}
.pb-device{display:grid;justify-items:center;gap:16px;min-width:0;width:100%;margin:0;container-type:inline-size}
.pb-device figcaption{display:none;align-items:center;gap:9px;color:var(--text);font-size:16px;font-weight:650}
.pb-device:not(.pb-current){display:none}
#paywall-view .pb-device figcaption .brand-svg{width:26px;height:26px}
.pb-appstore{border-radius:23%;background:linear-gradient(#18c3ff,#0865f9)}
#paywall-view :is(.pb-store-tabs,.pb-stores) .brand-svg{width:17px;height:17px;flex:none}
.pb-controls{position:absolute;bottom:0;left:0;right:0;display:grid;gap:min(2.6cqi,7px);padding:3.6% 5% 9%;background:#0574f8}
.pb-action{background:white;color:#0574f8;font-size:clamp(10px,4.23cqi,11.5px);font-weight:600;line-height:1.2;gap:min(2.2cqi,6px);min-height:min(13.25cqi,36px);box-sizing:border-box;padding:2.5% 3%;justify-content:center;border-radius:8px;text-align:center;overflow-wrap:anywhere}
.pb-action svg{width:min(5.5cqi,15px);height:min(5.5cqi,15px);flex:none}
.pb-options{display:grid;grid-template-columns:86px minmax(0,1fr);gap:12px 8px;align-items:center;margin-top:16px}
.pb-options>span{font-size:13px;font-weight:550;color:var(--text-muted)}
.pb-icons,.pb-stores,.pb-store-tabs{display:flex;gap:6px;flex-wrap:wrap}
#paywall-view :is(.pb-icons,.pb-stores,.pb-store-tabs) label{position:relative;display:block;cursor:pointer;margin:0}
#paywall-view :is(.pb-icons,.pb-stores,.pb-store-tabs) input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:pointer;margin:0}
#paywall-view :is(.pb-icons,.pb-stores,.pb-store-tabs) span{display:flex;align-items:center;justify-content:center;height:38px;min-width:38px;box-sizing:border-box;color:var(--text-muted);background:var(--surface-gray);border-radius:10px;font-size:13px;font-weight:550;white-space:nowrap}
.pb-icons label:last-child span,.pb-stores span{padding:0 10px;gap:6px}
.pb-stores input:disabled+span .brand-svg{filter:grayscale(1)}
#paywall-view .pb-options label:hover span{background:var(--surface-hover)}
#paywall-view .pb-options input:checked:not(:disabled)+span{color:var(--primary);background:var(--primary-subtle);box-shadow:inset 0 0 0 1.5px currentColor}
#paywall-view .pb-options input:disabled{cursor:not-allowed}
#paywall-view .pb-options input:disabled+span{opacity:.55}
#paywall-view :is(.pb-options,.pb-store-tabs) input:focus-visible+span{outline:3px solid #0574f855;outline-offset:2px}
.pb-preview{display:grid;align-items:start;justify-items:center;gap:14px;width:100%;max-width:346px;justify-self:center;min-width:0}
.pb-store-tabs{display:grid;grid-template-columns:1.12fr .92fr 1fr;gap:2px;width:100%;background:#e7eaf0;border-radius:13px;padding:4px;box-sizing:border-box}
#paywall-view .pb-store-tabs span{height:36px;gap:6px;background:transparent}
#paywall-view .pb-store-tabs input:checked+span{background:var(--card-bg);color:var(--text);box-shadow:0 1px 4px #17284418}
.pb-legacy{grid-column:1/-1;font-size:13px;color:var(--text-muted);text-align:center}
#paywall-view .pb-row:has(input[role=switch]:not(:checked)) .pb-options{opacity:.7}
#paywall-view fieldset{margin:0;border:0;padding:0;min-width:0}
@container paywall (min-width:1080px){
  .pb-layout{grid-template-columns:min(39%,568px) minmax(0,880px);gap:clamp(24px,3cqi,48px)}
  .pb-preview{max-width:none;grid-template-columns:repeat(3,minmax(0,1fr));column-gap:clamp(14px,1.8cqi,32px);row-gap:20px}
  .pb-store-tabs{display:none}
  .pb-device:not(.pb-current){display:grid}
  .pb-device figcaption{display:flex}
}
@container paywall (min-width:1080px) and (max-width:1240px){
  #paywall-view .card{padding:18px}
  .pb-options{grid-template-columns:70px minmax(0,1fr);gap:10px 6px}
  .pb-stores span{padding:0 7px;gap:4px}
  #paywall-view .pb-stores span{font-size:12px}
}
@container paywall (max-width:870px){
  .pb-layout{grid-template-columns:minmax(0,568px)}
  #paywall-view .card{padding:18px}
  .pb-footer{gap:6px;flex-wrap:wrap}
}
@container paywall (max-width:480px){
  .pb-options{grid-template-columns:minmax(0,1fr);gap:8px}
  .pb-options>.pb-icons{margin-bottom:4px}
  .pb-stores span{padding:0 7px;gap:4px}
  #paywall-view :is(.pb-store-tabs,.pb-stores) span{font-size:12px;gap:4px}
  #paywall-view :is(.pb-store-tabs,.pb-stores) .brand-svg{width:15px;height:15px}
  .pb-stores{gap:4px}
}
@container paywall (max-width:350px){
  #paywall-view select{font-size:14px}
  .pb-head,.pb-destination,.pb-icons{gap:4px}
  #paywall-view .pb-icons span{min-width:34px}
  .pb-icons label:last-child span{padding:0 7px}
  .pb-stores{display:grid;grid-template-columns:1.12fr .92fr 1fr}
  #paywall-view .pb-stores span{flex-direction:column;gap:3px;height:54px;font-size:11px;padding:0 2px}
  #paywall-view .pb-store-tabs span{font-size:11px}
}
</style>
<div class="pb-layout">
  <template id="pb-symbols"><i data-key="plans">${sheet}</i><i data-key="lava">${card}</i><i data-key="platega">${icon('M3 8h17m-4-4 4 4-4 4M21 16H4m4-4-4 4 4 4')}</i><i data-key="link">${icon('m9 15 6-6M8 10l-3 3a4 4 0 1 0 6 6l3-3m2-2 3-3a4 4 0 1 0-6-6l-3 3')}</i></template>
  <form class="card" id="pb-form">
    <fieldset disabled>
      ${row('standard','Оплата в магазине',sheet,paywallLabels.standard)}
      ${row('lava','Lava.top',card,paywallLabels.lava)}
      <p class="pb-help" id="pb-help" hidden>Проверяем Lava.top каждые 5 минут. После двух сбоев включаем СБП, после двух успешных проверок возвращаем Lava.top. Если кнопка СБП уже есть, показываем её один раз.</p>
      <div class="pb-reserve">
        <div class="pb-head">
          <label for="pb-android-sbp">Lava.top в старых версиях Android</label>
          <input id="pb-android-sbp" type="checkbox" role="switch" aria-describedby="pb-android-info">
        </div>
        <p class="pb-help" id="pb-android-info">Для прямых запросов СБП откроем выбор подписки Lava.top. При сбое или включённой кнопке Platega оставим СБП. Открытые заказы сохранятся.</p>
        <p class="pb-help" id="pb-android-check" hidden></p>
      </div>
    </fieldset>
    <div class="pb-footer"><span id="pb-status" role="status"></span><button id="pb-retry" type="button" hidden>Обновить</button><button type="submit" id="pb-save" disabled>Сохранить</button></div>
  </form>
  <div class="pb-preview">
    <div class="pb-health" id="pb-health" hidden>
      <div aria-live="polite"><strong id="pb-route-name"></strong><span id="pb-probe"></span></div>
      <div class="pb-destination">
        <select id="pb-mode" aria-label="Предпросмотр оплаты">
          <option value="live">Сейчас</option>
          <option value="down">При сбое Lava.top</option>
          <option value="up">Когда Lava.top работает</option>
        </select>${icon('m7 10 5 5 5-5')}
      </div>
    </div>
    <div class="pb-store-tabs" role="radiogroup" aria-label="Магазин для предпросмотра">
      ${stores.map(([key, title]) => `<label><input type="radio" name="pb-preview-store" value="${key}" ${key === 'googleplay' ? 'checked' : ''}><span>${storeLogo(key)}${title}</span></label>`).join('')}
    </div>
    ${stores.map(device).join('')}
    <div class="pb-legacy" hidden>Старые версии · <span id="pb-legacy-provider"></span><span id="pb-legacy-label"></span></div>
  </div>
</div></section>`;

export const PAYWALL_JS = String.raw`
;(() => {
  const el = id => document.getElementById('pb-' + id);
  const keys = ['standard','lava'], form = el('form'), fields = form.querySelector('fieldset');
  const save = el('save'), retry = el('retry'), status = el('status');
  const tabs = document.querySelectorAll('[name=pb-preview-store]');
  const stores = Object.fromEntries([...tabs].map(tab => [tab.value, tab.nextElementSibling.textContent]));
  const devices = document.querySelectorAll('#paywall-view .pb-device');
  function showSelectedStore() {
    const current = [...tabs].find(tab => tab.checked).value;
    for (const device of devices) device.classList.toggle('pb-current', device.dataset.store === current);
  }
  const storeOptions = key => form.elements[key+'Stores'];
  const initial = {standard:'plans',lava:'lava'};
  const legacyPayment = ${legacyPayment.toString()};
  function destination(key) {
    const action = el(key+'-action').value, input = el(key), url = el(key+'-url');
    el(key+'-reserve').hidden = action !== 'lava';
    url.disabled = url.hidden = action !== 'link';
    url.required = !url.hidden;
    el(key+'-glyph').replaceChildren(el('symbols').content.querySelector('[data-key="'+action+'"] svg').cloneNode(true));
    for (const option of storeOptions(key)) {
      option.disabled = action === 'plans' && option.value === 'rustore';
      if (option.disabled) option.checked = false;
      option.parentElement.title = option.disabled ? 'Встроенная оплата RuStore не подключена' : '';
    }
    const n = key === 'standard' ? 1 : 2;
    input.setAttribute('aria-label','Подпись кнопки '+n);
    el(key+'-on').setAttribute('aria-label','Показывать кнопку '+n);
    el(key+'-reset').setAttribute('aria-label','Вернуть подпись кнопки '+n);
  }
  function validLink(text) {
    try {
      const url = new URL(text);
      return /^https:\/\//i.test(text) && !/[\s\\]/.test(text) && !url.username && !url.password && url.hostname && url.href.length <= 2048;
    } catch { return false; }
  }
  let saved, baseline, busy = false, dirty = false;
  function message(text, error = false) {
    status.textContent = text;
    status.toggleAttribute('data-error', error);
  }
  function draft() {
    const next = { revision: saved?.revision, routeAndroidSbp: el('android-sbp').checked };
    for (const key of keys) {
      const label = el(key).value.trim();
      const action = el(key+'-action').value;
      next[key] = {
        action, enabled: el(key+'-on').checked, label,
        icon: form.elements[key+'Icon'].value,
        stores: [...storeOptions(key)].filter(opt => opt.checked && !opt.disabled).map(opt => opt.value),
      };
      next[key].fallback = action === 'lava' && el(key+'-fallback').value === 'platega'
        ? { action:'platega', label:el(key+'-caption').value.trim() } : null;
      if (action === 'link') next[key].url = el(key+'-url').value.trim();
    }
    return next;
  }
  function render() {
    const value = draft();
    const configured = keys.some(k => value[k].enabled && value[k].fallback);
    const health = saved?.health;
    const check = el('android-check');
    check.hidden = !value.routeAndroidSbp;
    check.textContent = !saved?.routeAndroidSbp || health?.androidPage === undefined
      ? 'До первой проверки страницы доступна оплата через СБП.'
      : !health.ok || health.down || !health.androidPage || Date.now() - health.at > 11 * 60000
        ? 'Доступность Lava.top не подтверждена. Сохраняем СБП.'
        : 'Страница и тарифы Lava.top доступны.';
    const outage = configured && (el('mode').value === 'down' || (el('mode').value === 'live' && health?.active));
    el('health').hidden = el('help').hidden = !configured;
    el('health').dataset.state = !health ? '' : health.down || !health.ok ? 'down' : 'up';
    el('route-name').textContent = !health ? 'Ожидаем проверку Lava.top'
      : health.down ? (health.active ? 'Включён резерв · Platega' : 'Резерв недоступен')
      : health.ok ? 'Lava.top доступна' : 'Первый сбой Lava.top';
    el('probe').textContent = !health ? 'Резерв включится после подтверждения сбоя'
      : (health.down && health.ok ? 'Проверяем восстановление · ' : 'Проверка · ') +
        new Date(health.at).toLocaleString('ru-RU', {timeZone:'Europe/Moscow',day:'2-digit',month:'2-digit',hour:'2-digit',minute:'2-digit'}) + ' МСК';
    if (el('mode').value !== 'live') {
      el('health').dataset.state = outage ? 'down' : 'up';
      el('route-name').textContent = outage ? 'Предпросмотр резерва' : 'Предпросмотр основных кнопок';
      el('probe').textContent = 'Этот режим виден только в админке';
    }
    const visible = (k, store) => value[k].enabled && value[k].stores.includes(store);
    dirty = !!saved && JSON.stringify(value) !== baseline;
    for (const key of keys) {
      const { enabled, label } = value[key], input = el(key);
      const { action, url } = value[key];
      el(key+'-url').setCustomValidity(action === 'link' && !validLink(url) ? 'Введите HTTPS-ссылку без логина и пароля' : '');
      const caption = el(key+'-caption');
      caption.disabled = el(key+'-secondary').hidden = !value[key].fallback;
      caption.required = !caption.disabled;
      const reserve = outage && value[key].fallback;
      const selected = form.querySelector('[name='+key+'Icon]'+(reserve ? '[value=wallet]' : ':checked')+' + span svg');
      for (const device of devices) {
        const store = device.dataset.store;
        const view = device.querySelector('[data-slot="'+key+'"]');
        const duplicate = reserve && keys.some(k => visible(k, store) &&
          (value[k].action === 'platega' || (k === 'standard' && key === 'lava' && value[k].fallback)));
        view.hidden = !visible(key, store) || !!duplicate;
        view.querySelector('svg')?.remove();
        if (selected) view.prepend(selected.cloneNode(true));
        view.querySelector('span').textContent = reserve ? reserve.label : label;
      }
      el(key+'-reset').hidden = input.value === input.defaultValue;
    }
    const legacy = legacyPayment(value, outage);
    el('legacy-provider').parentElement.hidden = !saved;
    el('legacy-provider').textContent = legacy.action === 'platega' ? 'Platega · СБП' : 'Lava.top';
    el('legacy-label').textContent = legacy.label ? ' · «' + legacy.label + '»' : '';
    const invalid = keys.find(key => !/[\p{L}\p{N}]/u.test(value[key].label));
    const invalidReserve = keys.find(k => value[k].fallback && !/[\p{L}\p{N}]/u.test(value[k].fallback.label));
    const empty = keys.find(key => !value[key].stores.length);
    const missing = Object.keys(stores).filter(id => !keys.some(key =>
      value[key].enabled && value[key].stores.includes(id)));
    if (dirty && retry.hidden && !busy) {
      if (invalid) message('Укажите подпись кнопки ' + (keys.indexOf(invalid) + 1), true);
      else if (invalidReserve) message('Укажите подпись для СБП', true);
      else if (empty) message('Выберите магазин для кнопки ' + (keys.indexOf(empty) + 1), true);
      else if (missing.length) message('Добавьте способ оплаты для ' + missing.map(id => stores[id]).join(', '), true);
    }
    save.disabled = busy || !dirty || !retry.hidden || !!invalid || !!invalidReserve || !!empty || !!missing.length;
  }
  for (const key of keys) {
    const toggle = el(key+'-on'), input = el(key);
    el(key+'-action').onchange = () => {
      message('');
      destination(key);
      render();
      if (!el(key+'-url').hidden) el(key+'-url').focus();
    };
    el(key+'-fallback').onchange = () => { message(''); render(); };
    el(key+'-caption').oninput = () => { message(''); render(); };
    el(key+'-url').oninput = () => { message(''); render(); };
    toggle.onchange = () => {
      if (keys.every(k => !el(k+'-on').checked)) {
        toggle.checked = true;
        message('Оставьте хотя бы одну кнопку');
      } else message('');
      render();
    };
    input.oninput = () => { message(''); render(); };
    input.onblur = () => { input.value = input.value.trim(); render(); };
    el(key+'-reset').onclick = () => { input.value = input.defaultValue; input.oninput(); input.focus(); };
  }
  for (const option of form.querySelectorAll('.pb-options input')) {
    option.onchange = () => { message(''); render(); };
  }
  el('mode').onchange = render;
  el('android-sbp').onchange = () => { message(''); render(); };
  for (const tab of tabs) tab.onchange = showSelectedStore;
  showSelectedStore();
  async function sync(change) {
    if (busy) return;
    busy = fields.disabled = save.disabled = true;
    retry.hidden = true;
    message(change ? 'Сохраняем…' : 'Загрузка…');
    try {
      saved = await adminFetchJson('/api/admin/paywall-buttons', change ? {
        method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(change)
      } : {});
      for (const key of keys) {
        form.elements[key+'Icon'].value = saved[key].icon || (key === 'standard' ? 'none' : 'card');
        for (const option of storeOptions(key)) {
          option.checked = saved[key].stores?.includes(option.value) ?? true;
        }
        el(key+'-action').value = saved[key].action || initial[key];
        el(key+'-url').value = saved[key].url || '';
        el(key+'-fallback').value = saved[key].fallback?.action || '';
        el(key+'-caption').value = saved[key].fallback?.label || el(key+'-caption').defaultValue;
        destination(key);
        el(key).value = saved[key].label;
        el(key+'-on').checked = saved[key].enabled;
      }
      el('android-sbp').checked = saved.routeAndroidSbp === true;
      el('mode').value = 'live';
      baseline = JSON.stringify(draft());
      message(change ? 'Сохранено' : '');
    } catch (error) {
      const conflict = error.message === 'buttons_changed';
      retry.hidden = !!change && !conflict;
      message(conflict ? 'Изменено в другой вкладке' : error.message === 'platega_unavailable'
        ? 'Проверьте подключение Platega' : error.message === 'invalid_fallback' ? 'Проверьте настройки резерва' : error.message === 'invalid_destination' ? 'Проверьте HTTPS-ссылку' : error.message === 'invalid_buttons'
        ? 'Укажите текст с буквами или цифрами' : change ? 'Не удалось сохранить' : 'Не удалось загрузить', true);
    } finally {
      busy = false;
      fields.disabled = !retry.hidden;
      render();
    }
  }
  form.onsubmit = event => { event.preventDefault(); if (!save.disabled) sync(draft()); };
  retry.onclick = () => sync();
  window.loadPaywallButtons = () => { if (!dirty) sync(); };
  render();
})();
`;
