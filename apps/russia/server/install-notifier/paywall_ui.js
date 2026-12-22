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
    <input type="text" id="pb-${id}" maxlength="36" autocomplete="off" placeholder="${label}" value="${label}" aria-label="Подпись · ${name}">
    <button type="button" id="pb-${id}-reset" aria-label="Вернуть подпись · ${name}" title="Вернуть подпись" hidden>${reset}</button>
  </div>
  <div class="pb-options">
    <span>Иконка</span>
    <div class="pb-icons" role="radiogroup" aria-label="Иконка кнопки ${id === 'standard' ? 1 : 2}">${picker(id)}</div>
    <span>Магазины</span>
    <div class="pb-stores" role="group" aria-label="Магазины кнопки ${id === 'standard' ? 1 : 2}">
      ${stores.map(([key, title]) => `<label><input type="checkbox" name="${id}Stores" value="${key}" checked><span>${icon('m5 12 5 5L19 7')}${title}</span></label>`).join('')}
    </div>
  </div>
</div>`;

export const PAYWALL_VIEW = `
<section id="paywall-view" style="display:none">
<style>
#paywall-view [hidden]{display:none!important}
.pb-layout{display:grid;grid-template-columns:minmax(0,568px) minmax(280px,322px);align-items:start;gap:clamp(20px,3vw,48px)}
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
.pb-footer{font-size:13px;color:var(--text-muted)}
#pb-save,#pb-retry{font:inherit;font-weight:600;padding:0 20px;min-height:44px;border:0;border-radius:12px;background:var(--primary);color:white;cursor:pointer}
#pb-save:disabled{cursor:default;background:var(--surface-gray);color:var(--text-muted)}
#pb-status[data-error]{color:var(--danger)}
#pb-retry{color:var(--primary);background:transparent;padding:0 4px}
.pb-phone{position:relative;box-sizing:border-box;width:100%;max-width:272px;aspect-ratio:390/844;border:8px solid #14171c;border-radius:43px;background:#0574f8;overflow:hidden;box-shadow:0 10px 24px #13233e22;justify-self:center}
.pb-phone img{width:100%;display:block}
.pb-controls{position:absolute;bottom:0;left:0;right:0;display:grid;gap:7px;padding:10px 13px 24px;background:#0574f8}
.pb-action{background:white;color:#0574f8;font-size:11.5px;font-weight:600;gap:6px;min-height:36px;box-sizing:border-box;padding:7px 10px;justify-content:center;border-radius:8px;text-align:center;overflow-wrap:anywhere}
.pb-action svg{width:15px;height:15px;flex:none}
.pb-options{display:grid;grid-template-columns:86px minmax(0,1fr);gap:12px 8px;align-items:center;margin-top:16px}
.pb-options>span{font-size:13px;font-weight:550;color:var(--text-muted)}
.pb-icons,.pb-stores,.pb-store-tabs{display:flex;gap:6px;flex-wrap:wrap}
#paywall-view :is(.pb-icons,.pb-stores,.pb-store-tabs) label{position:relative;display:block;cursor:pointer;margin:0}
#paywall-view :is(.pb-icons,.pb-stores,.pb-store-tabs) input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:pointer;margin:0}
#paywall-view :is(.pb-icons,.pb-stores,.pb-store-tabs) span{display:flex;align-items:center;justify-content:center;height:38px;min-width:38px;box-sizing:border-box;color:var(--text-muted);background:var(--surface-gray);border-radius:10px;font-size:13px;font-weight:550;white-space:nowrap}
.pb-icons label:last-child span,.pb-stores span{padding:0 11px;gap:4px}
.pb-stores svg{width:15px;height:15px;stroke-width:2.6}
.pb-stores input:is(:not(:checked),:disabled)+span svg{visibility:hidden}
#paywall-view .pb-options label:hover span{background:var(--surface-hover)}
#paywall-view .pb-options input:checked:not(:disabled)+span{color:var(--primary);background:var(--primary-subtle);box-shadow:inset 0 0 0 1.5px currentColor}
#paywall-view .pb-options input:disabled{cursor:not-allowed}
#paywall-view .pb-options input:disabled+span{opacity:.55}
#paywall-view :is(.pb-options,.pb-store-tabs) input:focus-visible+span{outline:3px solid #0574f855;outline-offset:2px}
.pb-preview{display:grid;justify-items:center;gap:14px;width:100%;max-width:322px;justify-self:center;min-width:0}
.pb-store-tabs{display:grid;grid-template-columns:1.12fr .92fr 1fr;gap:2px;width:100%;background:#e7eaf0;border-radius:13px;padding:4px;box-sizing:border-box}
#paywall-view .pb-store-tabs span{height:34px;background:transparent}
#paywall-view .pb-store-tabs input:checked+span{background:var(--card-bg);color:var(--text);box-shadow:0 1px 4px #17284418}
.pb-legacy{font-size:13px;color:var(--text-muted);text-align:center}
#paywall-view .pb-row:has(input[role=switch]:not(:checked)) .pb-options{opacity:.7}
@media(max-width:1130px){.pb-options{grid-template-columns:minmax(0,1fr);gap:8px}.pb-options>.pb-icons{margin-bottom:4px}}
@media(max-width:430px){.pb-stores span{padding:0 7px;gap:2px}#paywall-view .pb-stores span{font-size:12px}.pb-stores svg{width:13px}.pb-stores{gap:4px}}
@media(max-width:365px){.pb-stores svg{display:none}#paywall-view select{font-size:14px}.pb-head,.pb-destination{gap:4px}.pb-icons{gap:4px}#paywall-view .pb-icons span{min-width:34px}.pb-icons label:last-child span{padding:0 7px}}
#paywall-view fieldset{margin:0;border:0;padding:0;min-width:0}
@media(max-width:925px){.pb-layout{grid-template-columns:minmax(0,1fr);max-width:560px}#paywall-view .card{padding:18px}.pb-footer{gap:6px;flex-wrap:wrap}}
</style>
<div class="pb-layout">
  <template id="pb-symbols"><i data-key="plans">${sheet}</i><i data-key="lava">${card}</i><i data-key="platega">${icon('M3 8h17m-4-4 4 4-4 4M21 16H4m4-4-4 4 4 4')}</i><i data-key="link">${icon('m9 15 6-6M8 10l-3 3a4 4 0 1 0 6 6l3-3m2-2 3-3a4 4 0 1 0-6-6l-3 3')}</i></template>
  <form class="card" id="pb-form">
    <fieldset disabled>
      ${row('standard','Оплата в магазине',sheet,'Оформить подписку')}
      ${row('lava','Lava.top',card,'Оплатить через Lava.top')}
    </fieldset>
    <div class="pb-footer"><span id="pb-status" role="status"></span><button id="pb-retry" type="button" hidden>Обновить</button><button type="submit" id="pb-save" disabled>Сохранить</button></div>
  </form>
  <div class="pb-preview">
    <div class="pb-store-tabs" role="radiogroup" aria-label="Магазин для предпросмотра">
      ${stores.map(([key, title]) => `<label><input type="radio" name="pb-preview-store" value="${key}" ${key === 'googleplay' ? 'checked' : ''}><span>${title}</span></label>`).join('')}
    </div>
    <div class="pb-phone" aria-label="Предпросмотр в приложении">
    <img src="${preview}" alt="">
    <div class="pb-controls"><div class="pb-action" id="pb-standard-preview"><span></span></div><div class="pb-action" id="pb-lava-preview"><span></span></div></div>
    </div>
    <div class="pb-legacy">Старые версии · только Lava.top</div>
  </div>
</div></section>`;

export const PAYWALL_JS = String.raw`
;(() => {
  const el = id => document.getElementById('pb-' + id);
  const keys = ['standard','lava'], form = el('form'), fields = form.querySelector('fieldset');
  const save = el('save'), retry = el('retry'), status = el('status');
  const tabs = document.querySelectorAll('[name=pb-preview-store]');
  const stores = Object.fromEntries([...tabs].map(tab => [tab.value, tab.nextElementSibling.textContent]));
  const storeOptions = key => form.elements[key+'Stores'];
  const initial = {standard:'plans',lava:'lava'};
  const captions = {plans:'Оформить подписку',lava:'Оплатить через Lava.top',platega:'Оплатить через Platega',link:'Открыть ссылку'};
  function destination(key) {
    const action = el(key+'-action').value, input = el(key), url = el(key+'-url');
    const auto = input.value.trim() === input.placeholder || !input.value.trim();
    input.placeholder = captions[action];
    if (auto) input.value = input.placeholder;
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
    const next = { revision: saved?.revision };
    for (const key of keys) {
      const input = el(key), label = input.value.trim();
      const action = el(key+'-action').value;
      next[key] = {
        action, enabled: el(key+'-on').checked, label: label === input.placeholder ? '' : label,
        icon: form.elements[key+'Icon'].value,
        stores: [...storeOptions(key)].filter(opt => opt.checked && !opt.disabled).map(opt => opt.value),
      };
      if (action === 'link') next[key].url = el(key+'-url').value.trim();
    }
    return next;
  }
  function render() {
    const value = draft();
    dirty = !!saved && JSON.stringify(value) !== baseline;
    const store = [...tabs].find(tab => tab.checked).value;
    for (const key of keys) {
      const { enabled, label } = value[key], input = el(key);
      const { action, url } = value[key];
      el(key+'-url').setCustomValidity(action === 'link' && !validLink(url) ? 'Введите HTTPS-ссылку без логина и пароля' : '');
      const view = el(key+'-preview');
      view.hidden = !enabled || !value[key].stores.includes(store);
      view.querySelector('svg')?.remove();
      const selected = form.querySelector('[name='+key+'Icon]:checked + span svg');
      if (selected) view.prepend(selected.cloneNode(true));
      view.querySelector('span').textContent = label || input.placeholder;
      el(key+'-reset').hidden = input.value === input.placeholder;
    }
    const empty = keys.find(key => !value[key].stores.length);
    const missing = Object.keys(stores).filter(id => !keys.some(key =>
      value[key].enabled && value[key].stores.includes(id)));
    if (dirty && retry.hidden && !busy) {
      if (empty) message('Выберите магазин для кнопки ' + (keys.indexOf(empty) + 1), true);
      else if (missing.length) message('Добавьте способ оплаты для ' + missing.map(id => stores[id]).join(', '), true);
    }
    save.disabled = busy || !dirty || !retry.hidden || !!empty || !!missing.length;
  }
  for (const key of keys) {
    const toggle = el(key+'-on'), input = el(key);
    el(key+'-action').onchange = () => {
      message('');
      destination(key);
      render();
      if (!el(key+'-url').hidden) el(key+'-url').focus();
    };
    el(key+'-url').oninput = () => { message(''); render(); };
    toggle.onchange = () => {
      if (keys.every(k => !el(k+'-on').checked)) {
        toggle.checked = true;
        message('Оставьте хотя бы одну кнопку');
      } else message('');
      render();
    };
    input.oninput = () => { message(''); render(); };
    input.onblur = () => { input.value = input.value.trim() || input.placeholder; render(); };
    el(key+'-reset').onclick = () => { input.value = input.placeholder; input.oninput(); input.focus(); };
  }
  for (const option of form.querySelectorAll('.pb-options input')) {
    option.onchange = () => { message(''); render(); };
  }
  for (const tab of tabs) tab.onchange = render;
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
        destination(key);
        el(key).value = saved[key].label || el(key).placeholder;
        el(key+'-on').checked = saved[key].enabled;
      }
      baseline = JSON.stringify(draft());
      message(change ? 'Сохранено' : '');
    } catch (error) {
      const conflict = error.message === 'buttons_changed';
      retry.hidden = !!change && !conflict;
      message(conflict ? 'Изменено в другой вкладке' : error.message === 'invalid_destination' ? 'Проверьте HTTPS-ссылку' : error.message === 'invalid_buttons'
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
