// Раздел «Threads» в админке: одна чистая карточка без лишней шапки,
// пакетное планирование по периодичности, картинки и быстрое редактирование.
export const THREADS_VIEW_HTML = String.raw`
<div id="threads-view" style="display:none;">
  <style>
    #threads-view{color:#17191e}
    #threads-view .th-panel{background:#fff;border-radius:20px;overflow:hidden}
    #threads-view .th-alert-bar{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 18px;background:#fdece8;color:#c9351e;font-size:12.5px;font-weight:580;border-bottom:1px solid #f9d5cc}
    #threads-view .th-alert-bar button{border:0;border-radius:8px;padding:4px 10px;background:#fff;color:inherit;font-size:12px;font-weight:620;cursor:pointer}
    #threads-view .th-bar{padding:13px 18px;border-bottom:1px solid #edf0f4;display:flex;align-items:center;gap:10px;flex-wrap:wrap}
    #threads-view .th-bar-right{margin-left:auto;display:flex;align-items:center;gap:8px;flex-wrap:wrap}
    #threads-view .th-seg{display:inline-flex;gap:2px;background:#eff1f5;padding:3px;border-radius:10px}
    #threads-view .th-seg button{border:0;border-radius:8px;padding:5.5px 12px;background:none;color:#555e6e;font-size:12px;font-weight:590;cursor:pointer;display:inline-flex;align-items:center;gap:5px;white-space:nowrap}
    #threads-view .th-seg button:hover{color:#17191e}
    #threads-view .th-seg button.active{background:#fff;color:#17191e;font-weight:640}
    #threads-view .th-seg button span{opacity:.58;font-size:11px;font-variant-numeric:tabular-nums}
    #threads-view .th-seg button[data-th-filter="failed"] span.has-err{opacity:1;color:#dc3e26;font-weight:700}
    #threads-view .th-search{height:34px;min-height:34px;width:184px;max-width:100%;padding:0 11px;border:0;border-radius:10px;background:#eff1f5;font-size:12.5px;transition:width .16s ease}
    #threads-view .th-search:focus{width:224px;background:#e9eff8;outline:none}
    #threads-view .th-gear-btn{position:relative;width:34px;height:34px;min-height:34px;padding:0;border:0;border-radius:10px;background:#eff1f5;color:#555e6e;display:grid;place-items:center;cursor:pointer;flex-shrink:0}
    #threads-view .th-gear-btn:hover{background:#e6e9f0;color:#17191e}
    #threads-view .th-gear-dot{position:absolute;top:6px;right:6px;width:6.5px;height:6.5px;border-radius:50%;background:#dc3e26;display:none}
    #threads-view .th-gear-btn.bad .th-gear-dot{display:block}
    #threads-view .th-subbar{padding:8px 18px;border-bottom:1px solid #edf0f4;background:#fafbfd;display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap}
    #threads-view .th-sel-all{display:inline-flex;align-items:center;gap:8px;font-size:12.5px;font-weight:580;color:#555e6e;cursor:pointer;user-select:none}
    #threads-view .th-sel-all:hover{color:#17191e}
    #threads-view .th-sel-all input{width:15px;height:15px;margin:0;cursor:pointer}
    #threads-view .th-plan-btn{border:0;border-radius:9px;padding:5.5px 12px;min-height:30px;background:#ebf3ff;color:#0574f8;font-size:12px;font-weight:620;cursor:pointer;white-space:nowrap}
    #threads-view .th-plan-btn:hover:not(:disabled){background:#dceaff}
    #threads-view .th-plan-btn:disabled{opacity:.42;cursor:default}

    #threads-view .th-row{display:grid;grid-template-columns:20px minmax(0,1fr) 128px 34px;align-items:center;gap:14px;padding:12px 18px;border-bottom:1px solid #edf0f4;cursor:pointer;transition:background .1s}
    #threads-view .th-row:last-child{border-bottom:0}
    #threads-view .th-row:hover{background:#f8fafd}
    #threads-view .th-row.sel{background:#ebf3ff}
    #threads-view .th-row.pub{opacity:.68}
    #threads-view .th-row.pub:hover{opacity:1}
    #threads-view .th-main{display:flex;align-items:center;gap:10px;min-width:0}
    #threads-view .th-thumb{width:34px;height:34px;border-radius:8px;object-fit:cover;background:#eff1f5;flex-shrink:0;display:block}
    #threads-view .th-preview{font-size:13.5px;font-weight:540;color:#17191e;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
    #threads-view .th-sub{display:flex;align-items:center;gap:8px;margin-top:2px;font-size:11.5px;color:#828a99}
    #threads-view .th-sub .err{color:#dc3e26;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
    #threads-view .th-date-col{display:flex;justify-content:flex-end}
    #threads-view .th-pill{display:inline-flex;align-items:center;padding:5px 10px;border-radius:99px;font-size:12px;font-weight:600;background:#eff1f5;color:#6e7787;white-space:nowrap;font-variant-numeric:tabular-nums}
    #threads-view .th-pill.sched{background:#ebf3ff;color:#0574f8}
    #threads-view .th-row.sel .th-pill.sched{background:#fff}
    #threads-view .th-pill.ok{background:#eff1f5;color:#828a99}
    #threads-view .th-pill.bad{background:#fdece8;color:#dc3e26}
    #threads-view .th-pill.proc{background:#fff5e2;color:#c47608}
    #threads-view .th-del{width:30px;height:30px;padding:0;border:0;border-radius:8px;background:none;color:#828a99;display:grid;place-items:center;cursor:pointer;opacity:.35;transition:opacity .12s,background .12s,color .12s}
    #threads-view .th-row:hover .th-del,#threads-view .th-row.sel .th-del{opacity:1}
    #threads-view .th-del:hover{background:#fdece8;color:#dc3e26}
    #threads-view .th-empty{padding:52px 20px;text-align:center;color:#828a99;font-size:13px}
    .th-img-box{display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin-top:8px}
    .th-img-prev{display:block;max-width:140px;max-height:84px;border-radius:9px;object-fit:cover;background:#eff1f5}

    .th-bulk-float{position:fixed;left:50%;bottom:22px;transform:translateX(-50%);background:#17191e;color:#fff;padding:8px 10px 8px 16px;border-radius:15px;display:none;align-items:center;gap:7px;box-shadow:0 16px 42px rgba(23,25,30,.28);z-index:10005;max-width:calc(100vw - 24px);flex-wrap:wrap}
    .th-bulk-float.open{display:flex}
    .th-bulk-float .th-bcount{font-size:12.5px;font-weight:650;margin-right:4px;white-space:nowrap}
    .th-bulk-float .btn-action{background:rgba(255,255,255,.13);color:#fff;min-height:32px;padding:5px 11px;font-size:12.5px;display:inline-flex;align-items:center;gap:6px}
    .th-bulk-float .btn-action:hover{background:rgba(255,255,255,.22);color:#fff}
    .th-bulk-float .btn-action.btn-primary{background:#0574f8;font-weight:630}
    .th-bulk-float .btn-action.btn-primary:hover{background:#0063db}
    .th-bulk-float .btn-action.sc-danger{background:rgba(220,62,38,.28);color:#ffb5a6}
    @media(max-width:760px){
      #threads-view .th-bar{padding:11px 14px;gap:8px}
      #threads-view .th-bar-right{width:100%}
      #threads-view .th-search,#threads-view .th-search:focus{flex:1;width:auto}
      #threads-view .th-subbar{padding:8px 14px}
      #threads-view .th-row{grid-template-columns:20px minmax(0,1fr) 30px;gap:6px 10px;padding:12px 14px}
      #threads-view .th-date-col{grid-column:2;justify-content:flex-start}
      #threads-view .th-del{grid-column:3;grid-row:1;opacity:1}
    }
  </style>

  <div class="th-panel">
    <div id="th-alert-bar" class="th-alert-bar" hidden></div>
    <div class="th-bar">
      <div class="th-seg" role="tablist">
        <button type="button" class="active" data-th-filter="queued">В очереди <span id="th-n-q">0</span></button>
        <button type="button" data-th-filter="published">Опубликовано <span id="th-n-p">0</span></button>
        <button type="button" data-th-filter="failed">Ошибки <span id="th-n-f">0</span></button>
      </div>
      <div class="th-bar-right">
        <input type="search" class="th-search" id="th-search" placeholder="Найти пост…" aria-label="Поиск постов Threads">
        <button type="button" class="th-gear-btn" id="th-settings-btn" title="Настройки Threads и журнал" aria-label="Настройки Threads">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.85 1 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>
          <i class="th-gear-dot"></i>
        </button>
        <button type="button" class="btn-action btn-primary" id="th-add">+ Добавить посты</button>
      </div>
    </div>

    <div class="th-subbar" id="th-subbar">
      <label class="th-sel-all">
        <input type="checkbox" id="th-select-all">
        <span id="th-select-all-label">Выбрать все</span>
      </label>
      <button type="button" class="th-plan-btn" id="th-plan">Запланировать…</button>
    </div>
    <div id="th-list"></div>
  </div>

  <div id="th-bulk" class="th-bulk-float"></div>
</div>
`;

export const THREADS_CLIENT_JS = String.raw`
// ────────────────────── Threads ──────────────────────
var thState = { posts: [], settings: {}, log: [] };
var thFilter = 'queued', thSearch = '', thSelected = {}, thBusy = {}, thImageBusy = {}, thLoadId = 0, thLastPickIdx = -1;

async function thApi(path, body) {
  var opts = body ? { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) } : {};
  var res = await fetch('/api/admin/threads/' + path, opts);
  if (res.status === 401) { checkAuthAndLoad(); throw new Error('нужно войти заново'); }
  var data = await res.json().catch(function () { return {}; });
  if (!res.ok) throw new Error(data.error || ('ошибка сервера ' + res.status));
  if (body) document.dispatchEvent(new CustomEvent('pdd:publications-changed'));
  return data;
}

window.thJpeg = async function (file) {
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) throw new Error('Выберите JPEG, PNG или WebP');
  var maxBytes = 1024 * 1024;
  var bitmap = await createImageBitmap(file);
  try {
    if (file.type === 'image/jpeg' && file.size <= maxBytes) return file;
    var scale = Math.min(1, 1920 / Math.max(bitmap.width, bitmap.height));
    var canvas = document.createElement('canvas');
    do {
      canvas.width = Math.max(1, Math.round(bitmap.width * scale));
      canvas.height = Math.max(1, Math.round(bitmap.height * scale));
      var context = canvas.getContext('2d');
      context.fillStyle = '#fff';
      context.fillRect(0, 0, canvas.width, canvas.height);
      context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
      var jpeg = await new Promise(function (resolve) { canvas.toBlob(resolve, 'image/jpeg', 0.9); });
      if (!jpeg) throw new Error('Не удалось подготовить картинку');
      if (jpeg.size <= maxBytes) return jpeg;
      scale *= 0.75;
    } while (canvas.width > 1 || canvas.height > 1);
    throw new Error('Не удалось уменьшить картинку');
  } finally {
    bitmap.close();
  }
};

window.thUploadImage = async function (id, file) {
  if (thImageBusy[id]) throw new Error('Картинка уже загружается');
  thImageBusy[id] = true;
  try {
    if (file) {
      var jpeg = await window.thJpeg(file);
      var response = await fetch('/api/admin/threads/image/' + encodeURIComponent(id), { method: 'POST', headers: { 'content-type': 'image/jpeg' }, body: jpeg });
      var result = await response.json().catch(function () { return {}; });
      if (!response.ok || !result.ok) throw new Error(result.error || 'Ошибка загрузки');
      document.dispatchEvent(new CustomEvent('pdd:publications-changed'));
      return result.imageUrl || '';
    }
    await thApi('update', { id: id, imageUrl: '' });
    return '';
  } finally {
    delete thImageBusy[id];
  }
};

async function loadThreads(force) {
  var id = ++thLoadId;
  function accept(data) {
    if (id !== thLoadId) return;
    thState = data;
    thRenderHealth();
    thRenderList();
  }
  try {
    if (window.AdminData) await AdminData.load('/api/admin/threads/state', { view: 'threads-view', force: force === true, onData: accept });
    else accept(await thApi('state'));
  } catch (e) { if (id === thLoadId) scToast('Не загрузилось: ' + e.message, true); }
}

function thRenderHealth() {
  var s = thState.settings || {};
  var gear = document.getElementById('th-settings-btn');
  var bar = document.getElementById('th-alert-bar');
  gear.classList.toggle('bad', !s.hasToken);
  if (!s.hasToken) {
    bar.innerHTML = '<span>Токен Threads не задан</span><button type="button" id="th-alert-open">Настроить</button>';
    bar.hidden = false;
    bar.querySelector('#th-alert-open').onclick = function () { thOpenSettingsModal('conn'); };
  } else {
    bar.hidden = true;
  }
}

function thPosts() {
  var weight = { processing: 0, failed: 1, queued: 2, published: 3 };
  var q = thSearch.trim().toLowerCase();
  return (thState.posts || []).filter(function (p) {
    if (q && String(p.text || '').toLowerCase().indexOf(q) === -1) return false;
    if (thFilter === 'queued') return p.status === 'queued' || p.status === 'processing';
    if (thFilter === 'published') return p.status === 'published';
    return p.status === 'failed';
  }).sort(function (a, b) {
    var wa = weight[a.status] != null ? weight[a.status] : 3;
    var wb = weight[b.status] != null ? weight[b.status] : 3;
    if (wa !== wb) return wa - wb;
    if (a.scheduledAt && b.scheduledAt) return a.scheduledAt.localeCompare(b.scheduledAt);
    if (a.scheduledAt) return -1;
    if (b.scheduledAt) return 1;
    return 0;
  });
}

function thSafeImg(url) {
  return typeof url === 'string' && url.toLowerCase().startsWith('https://') ? scEsc(url) : '';
}

function thDateLabel(iso, dateOnly) {
  if (!iso) return '';
  if (typeof scDateLabel === 'function') return scDateLabel(iso, dateOnly);
  return scMskShort(iso);
}

function thRenderList() {
  var all = thState.posts || [];
  var failCnt = all.filter(function (p) { return p.status === 'failed'; }).length;
  var queuedAll = all.filter(function (p) { return p.status === 'queued'; });
  document.getElementById('th-n-q').textContent = all.filter(function (p) { return p.status === 'queued' || p.status === 'processing'; }).length;
  document.getElementById('th-n-p').textContent = all.filter(function (p) { return p.status === 'published'; }).length;
  var fEl = document.getElementById('th-n-f');
  fEl.textContent = failCnt;
  fEl.classList.toggle('has-err', failCnt > 0);

  var planBtn = document.getElementById('th-plan');
  planBtn.disabled = !queuedAll.length;
  planBtn.textContent = queuedAll.length ? ('Запланировать · ' + queuedAll.length) : 'Запланировать';
  planBtn.hidden = thFilter !== 'queued';

  var list = thPosts();
  var box = document.getElementById('th-list');
  var sub = document.getElementById('th-subbar');
  var selAll = document.getElementById('th-select-all');
  var selLbl = document.getElementById('th-select-all-label');

  sub.style.display = list.length ? 'flex' : 'none';
  selAll.checked = list.length > 0 && list.every(function (p) { return !!thSelected[p.id]; });
  selLbl.textContent = 'Выбрать все · ' + list.length;

  if (!list.length) {
    box.innerHTML = '<div class="th-empty">' + (thFilter === 'queued' ? 'Постов пока нет — нажмите «+ Добавить посты»' : 'Пока пусто') + '</div>';
    thRenderBulk();
    return;
  }

  box.innerHTML = list.map(function (p, idx) {
    var pillCls = p.status === 'published' ? 'ok' : p.status === 'failed' ? 'bad' : p.status === 'processing' ? 'proc' : p.scheduledAt ? 'sched' : '';
    var pillTxt = p.status === 'published' ? (p.publishedAt ? thDateLabel(p.publishedAt, true) : 'Опубликовано')
      : p.status === 'failed' ? 'Ошибка'
      : p.status === 'processing' ? 'Публикуется…'
      : p.scheduledAt ? thDateLabel(p.scheduledAt, false) : 'Без даты';
    var firstLine = String(p.text || '').replace(/\s+/g, ' ').trim() || 'Пост без текста';
    var imgSrc = thSafeImg(p.imageUrl);
    var subParts = [];
    if (imgSrc) subParts.push('фото');
    if (p.permalink) subParts.push('<a href="' + scEsc(p.permalink) + '" target="_blank" rel="noopener" onclick="event.stopPropagation()" style="color:#0574f8;text-decoration:none;">открыть ↗</a>');
    if (p.error) subParts.push('<span class="err">' + scEsc(p.error) + '</span>');

    return '<div class="th-row' + (thSelected[p.id] ? ' sel' : '') + (p.status === 'published' ? ' pub' : '') + '" data-th-open="' + scEsc(p.id) + '">'
      + '<input type="checkbox" data-th-pick="' + scEsc(p.id) + '" data-idx="' + idx + '"' + (thSelected[p.id] ? ' checked' : '') + ' onclick="event.stopPropagation()">'
      + '<div class="th-main">'
      + (imgSrc ? '<img class="th-thumb" src="' + imgSrc + '" alt="" loading="lazy">' : '')
      + '<div style="min-width:0;flex:1;"><div class="th-preview">' + scEsc(firstLine) + '</div>'
      + (subParts.length ? '<div class="th-sub">' + subParts.join(' · ') + '</div>' : '')
      + '</div></div>'
      + '<div class="th-date-col"><span class="th-pill ' + pillCls + '">' + scEsc(pillTxt) + '</span></div>'
      + '<button type="button" class="th-del" title="Удалить" aria-label="Удалить" onclick="event.stopPropagation();thDeleteOne(\'' + scEsc(p.id) + '\')">×</button>'
      + '</div>';
  }).join('');

  box.querySelectorAll('[data-th-open]').forEach(function (row) {
    row.onclick = function () { thEditPost(row.dataset.thOpen); };
  });
  box.querySelectorAll('[data-th-pick]').forEach(function (cb) {
    cb.onclick = function (e) {
      e.stopPropagation();
      var idx = Number(cb.dataset.idx);
      if (e.shiftKey && thLastPickIdx >= 0 && thLastPickIdx !== idx) {
        var lo = Math.min(thLastPickIdx, idx), hi = Math.max(thLastPickIdx, idx);
        for (var i = lo; i <= hi; i++) if (list[i]) thSelected[list[i].id] = cb.checked;
        thRenderList();
      } else {
        thSelected[cb.dataset.thPick] = cb.checked;
        cb.closest('.th-row').classList.toggle('sel', cb.checked);
        thRenderBulk();
        selAll.checked = list.length > 0 && list.every(function (p) { return !!thSelected[p.id]; });
      }
      thLastPickIdx = idx;
    };
  });
  thRenderBulk();
}

function thEditPost(id) {
  var p = (thState.posts || []).find(function (x) { return x.id === id; });
  if (!p) return;
  var editable = p.status === 'queued' || p.status === 'failed';
  var dtVal = p.scheduledAt ? scMsk(p.scheduledAt).replace(' ', 'T') : '';
  var curImg = thSafeImg(p.imageUrl);

  function imgMarkup(src, busy) {
    var prev = src ? '<a href="' + src + '" target="_blank" rel="noopener"><img class="th-img-prev" src="' + src + '" alt="Картинка поста"></a>' : '';
    if (!editable) return prev;
    var dis = busy ? ' disabled' : '';
    var lbl = busy ? 'Сохраняю…' : (src ? 'Заменить картинку' : 'Прикрепить картинку');
    return prev + '<input hidden type="file" accept="image/jpeg,image/png,image/webp" id="th-ed-file">'
      + '<button type="button" class="btn-action" id="th-ed-choose"' + dis + '>' + lbl + '</button>'
      + (src ? '<button type="button" class="btn-action" id="th-ed-rmimg"' + dis + '>Убрать</button>' : '');
  }

  var bg = scModal(
    '<h3 class="sc-dialog-title">Пост Threads</h3>'
    + (p.error ? '<div style="padding:10px 12px;border-radius:10px;background:#fdece8;color:#dc3e26;font-size:12px;margin-bottom:12px;">' + scEsc(p.error) + '</div>' : '')
    + '<div class="form-group"><label class="form-label" style="display:flex;justify-content:space-between;"><span>Текст</span><span id="th-ed-cnt">' + (p.text || '').length + ' / 500</span></label>'
    + '<textarea id="th-ed-text" class="sc-input" style="width:100%;min-height:140px;"' + (editable ? '' : ' disabled') + '>' + scEsc(p.text || '') + '</textarea></div>'
    + '<div class="form-group" style="margin-top:12px;"><label class="form-label">Картинка</label><div class="th-img-box" id="th-ed-imgbox">' + imgMarkup(curImg, !!thImageBusy[p.id]) + '</div></div>'
    + '<div class="form-group" style="margin-top:12px;"><label class="form-label">Дата и время · МСК</label>'
    + '<div style="display:flex;gap:8px;align-items:center;"><input type="datetime-local" id="th-ed-date" class="sc-input" style="flex:1;" value="' + scEsc(dtVal) + '"' + (editable ? '' : ' disabled') + '>'
    + (editable && p.scheduledAt ? '<button type="button" class="btn-action" id="th-ed-clear">Снять</button>' : '') + '</div></div>',
    async function (box) {
      if (!editable) return true;
      var v = box.querySelector('#th-ed-date').value;
      var iso = v ? new Date(new Date(v + ':00.000Z').getTime() - 3 * 3600000).toISOString() : null;
      await thApi('update', { id: p.id, text: box.querySelector('#th-ed-text').value, scheduledAt: iso });
      scToast('Сохранено');
      await loadThreads(true);
    },
    { extraFoot: editable ? '<button type="button" class="btn-action" id="th-ed-pub" style="margin-right:auto;">' + (p.status === 'failed' ? 'Повторить сейчас' : 'Выложить сейчас') + '</button>' : '' }
  );

  function bindImg() {
    var box = bg.querySelector('#th-ed-imgbox');
    if (!box || !editable) return;
    var ch = box.querySelector('#th-ed-choose'), fi = box.querySelector('#th-ed-file'), rm = box.querySelector('#th-ed-rmimg');
    if (ch && fi) ch.onclick = function () { fi.click(); };
    if (fi) fi.onchange = async function () {
      if (!fi.files[0]) return;
      box.innerHTML = imgMarkup(curImg, true);
      try {
        var nextUrl = await window.thUploadImage(p.id, fi.files[0]);
        curImg = thSafeImg(nextUrl); p.imageUrl = nextUrl;
        scToast('Картинка прикреплена'); loadThreads(true);
      } catch (e) { scToast('Не удалось сохранить картинку: ' + e.message, true); }
      box.innerHTML = imgMarkup(curImg, false); bindImg();
    };
    if (rm) rm.onclick = async function () {
      box.innerHTML = imgMarkup(curImg, true);
      try {
        await window.thUploadImage(p.id, null);
        curImg = ''; p.imageUrl = '';
        scToast('Картинка убрана'); loadThreads(true);
      } catch (e) { scToast('Не удалось убрать картинку: ' + e.message, true); }
      box.innerHTML = imgMarkup(curImg, false); bindImg();
    };
  }
  bindImg();

  var ta = bg.querySelector('#th-ed-text');
  if (ta) ta.oninput = function () { bg.querySelector('#th-ed-cnt').textContent = ta.value.length + ' / 500'; };
  var clr = bg.querySelector('#th-ed-clear');
  if (clr) clr.onclick = function () { bg.querySelector('#th-ed-date').value = ''; };
  var pub = bg.querySelector('#th-ed-pub');
  if (pub) pub.onclick = async function () { bg.remove(); await thPublishOne(p.id); };
}

function thPicked() { return Object.keys(thSelected).filter(function (k) { return thSelected[k]; }); }
function thRenderBulk() {
  var ids = thPicked();
  var bar = document.getElementById('th-bulk');
  if (!ids.length) { bar.classList.remove('open'); return; }
  var published = thFilter === 'published';
  bar.innerHTML = '<span class="th-bcount">Выбрано: ' + ids.length + '</span>'
    + (published ? '<button type="button" class="btn-action btn-primary" onclick="thBulk(\'requeue\')">Вернуть в очередь</button>'
      : '<button type="button" class="btn-action btn-primary" onclick="thBulkDate()">' + SC_ICONS.cal + 'Запланировать</button>'
        + '<button type="button" class="btn-action" onclick="thBulk(\'unschedule\')">Снять даты</button>'
        + '<button type="button" class="btn-action" onclick="thPublishSelected()">Выложить сейчас</button>')
    + '<button type="button" class="btn-action sc-danger" onclick="thBulk(\'delete\')">Удалить</button>'
    + '<button type="button" class="btn-action" onclick="thSelectAll(false)" aria-label="Снять выбор">×</button>';
  bar.classList.add('open');
}

window.thSelectAll = function (on) {
  thPosts().forEach(function (p) { if (on) thSelected[p.id] = true; else delete thSelected[p.id]; });
  thLastPickIdx = -1;
  thRenderList();
};
window.thBulk = async function (action) {
  var ids = thPicked(); if (!ids.length) return;
  if (action === 'delete' && !confirm('Удалить ' + ids.length + ' постов?')) return;
  await thApi('bulk', { ids: ids, action: action });
  thSelected = {}; scToast('Готово'); await loadThreads(true);
};
window.thBulkDate = function (customIds) {
  var ids = Array.isArray(customIds) ? customIds : thPicked();
  if (!ids.length) return;
  var time = (thState.settings || {}).postTime || '18:30';
  window.scOpenPlanWizard({
    count: ids.length,
    title: 'Запланировать ' + ids.length + ' постов',
    time: time,
    onApply: async function (plan) {
      var res = await thApi('bulk', { ids: ids, action: 'schedule', startAt: plan.startAt, everyDays: plan.everyDays });
      thSelected = {};
      scToast('Запланировано постов: ' + (res.changed || ids.length));
      await loadThreads(true);
    }
  });
};
window.thDeleteOne = async function (id) {
  if (!confirm('Удалить пост?')) return;
  await thApi('bulk', { ids: [id], action: 'delete' });
  delete thSelected[id]; scToast('Пост удалён'); await loadThreads(true);
};
window.thPublishOne = async function (id) {
  if (thImageBusy[id]) { scToast('Дождитесь загрузки картинки', true); return; }
  if (!confirm('Выложить пост в Threads прямо сейчас?')) return;
  if (thBusy[id]) return; thBusy[id] = true;
  try {
    var res = await thApi('publish-now', { ids: [id] });
    if (res.ok === false) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message || 'Запущено');
  } catch (e) { scToast('Ошибка: ' + e.message, true); return; }
  finally { delete thBusy[id]; }
  thWatch();
};
window.thPublishSelected = async function () {
  var ids = thPicked(); if (!ids.length) return;
  if (ids.some(function (id) { return thImageBusy[id]; })) { scToast('Дождитесь загрузки картинок', true); return; }
  if (!confirm('Выложить ' + ids.length + ' постов в Threads прямо сейчас, без расписания? (Не больше 3 за раз.)')) return;
  if (thBusy.selected) return; thBusy.selected = true;
  try {
    var res = await thApi('publish-now', { ids: ids });
    if (res.ok === false) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message || 'Запущено'); thSelected = {};
  } catch (e) { scToast('Ошибка: ' + e.message, true); return; }
  finally { thBusy.selected = false; }
  thWatch();
};
function thWatch() {
  var ticks = 0;
  var timer = setInterval(async function () { ticks += 1; await loadThreads(true); if (ticks > 12) clearInterval(timer); }, 12000);
  loadThreads();
}

function thOpenSettingsModal(initialTab) {
  var s = thState.settings || {}, log = (thState.log || []).slice(0, 15);
  var tab = initialTab === 'log' ? 'log' : 'conn';
  var ico = (typeof BRAND_SVGS !== 'undefined' && BRAND_SVGS.threads) ? BRAND_SVGS.threads : '@';
  var bg = scModal(
    '<h3 class="sc-dialog-title">Настройки Threads</h3>'
    + '<div class="sc-set-tabs" role="tablist">'
    + '<button type="button" class="' + (tab === 'conn' ? 'active' : '') + '" data-th-tab="conn">Подключение</button>'
    + '<button type="button" class="' + (tab === 'log' ? 'active' : '') + '" data-th-tab="log">Журнал (' + log.length + ')</button>'
    + '</div>'
    + '<div id="th-st-conn"' + (tab === 'conn' ? '' : ' hidden') + '>'
    + '<div class="sc-conn-row" style="margin-bottom:12px;"><span class="sc-conn-left">' + ico + (s.hasToken ? (s.username ? '@' + scEsc(s.username) : 'Threads') : 'Threads') + '</span><span class="sc-conn-st ' + (s.hasToken ? 'ok' : 'bad') + '">' + (s.hasToken ? 'Подключён' : 'Не настроен') + '</span></div>'
    + '<div style="margin-bottom:12px;"><button type="button" class="btn-action" id="th-m-check">Проверить подключение</button></div>'
    + '<div id="th-m-check-out" style="margin-bottom:12px;"></div>'
    + '<div class="form-group"><label class="form-label">Время по умолчанию · МСК</label><input type="time" id="th-m-time" class="sc-input" value="' + scEsc(s.postTime || '18:30') + '" style="width:130px;"></div>'
    + '<div class="form-group" style="margin-top:12px;"><label class="form-label">Токен Threads</label><input type="password" id="th-m-token" class="sc-input" placeholder="' + scEsc(s.hasToken ? (s.tokenMask + ' — пусто не меняет') : 'вставьте токен') + '"></div>'
    + '</div>'
    + '<div id="th-st-log"' + (tab === 'log' ? '' : ' hidden') + '>'
    + '<div style="display:grid;gap:5px;font-size:12px;max-height:240px;overflow:auto;">'
    + (log.length ? log.map(function (e) {
      var col = e.level === 'error' ? '#dc3e26' : e.level === 'ok' ? '#15966b' : '#555e6e';
      return '<div style="display:flex;gap:8px;padding:5px 0;border-bottom:1px solid #edf0f4;"><span style="color:#828a99;white-space:nowrap;">' + scMskShort(e.ts) + '</span><span style="color:' + col + ';">' + scEsc(e.message) + '</span></div>';
    }).join('') : '<div style="color:#828a99;">Пока пусто</div>')
    + '</div></div>',
    async function (box) {
      var res = await thApi('settings', { token: box.querySelector('#th-m-token').value, postTime: box.querySelector('#th-m-time').value });
      scToast(res.note || 'Сохранено'); await loadThreads(true);
    }
  );
  bg.querySelectorAll('[data-th-tab]').forEach(function (btn) {
    btn.onclick = function () {
      bg.querySelectorAll('[data-th-tab]').forEach(function (b) { b.classList.toggle('active', b === btn); });
      bg.querySelector('#th-st-conn').hidden = btn.dataset.thTab !== 'conn';
      bg.querySelector('#th-st-log').hidden = btn.dataset.thTab !== 'log';
      var ok = bg.querySelector('[data-ok]');
      if (ok) ok.style.display = btn.dataset.thTab === 'log' ? 'none' : '';
    };
  });
  bg.querySelector('#th-m-check').onclick = async function () {
    var out = bg.querySelector('#th-m-check-out'); out.innerHTML = '<span style="font-size:12px;color:#828a99;">Проверяю…</span>';
    try {
      var res = await thApi('check', {});
      out.innerHTML = (res.checks || []).map(function (c) {
        return '<div style="font-size:12px;padding:3px 0;color:' + (c.ok ? '#15966b' : '#dc3e26') + ';">' + (c.ok ? '✓ ' : '✕ ') + scEsc(c.name) + ' — <span style="color:#17191e;">' + scEsc(c.message) + '</span></div>';
      }).join('');
    } catch (e) { out.innerHTML = '<span style="color:#dc3e26;font-size:12px;">' + scEsc(e.message) + '</span>'; }
  };
}

document.getElementById('th-settings-btn').onclick = function () { thOpenSettingsModal('conn'); };
document.getElementById('th-add').onclick = function () {
  scModal(
    '<h3 class="sc-dialog-title">Добавить посты</h3>'
    + '<div class="sc-hint" style="margin-bottom:10px;">Пустая строка разделяет посты.</div>'
    + '<textarea id="th-m-text" class="sc-input" style="width:100%;min-height:220px;" placeholder="Первый пост…&#10;&#10;Второй пост…"></textarea>',
    async function (box) {
      var res = await thApi('add', { text: box.querySelector('#th-m-text').value });
      scToast(res.ok ? ('Добавлено постов: ' + res.added) : (res.message || 'Пусто'), !res.ok);
      await loadThreads(true);
    },
    { okLabel: 'Добавить' }
  );
};
document.getElementById('th-plan').onclick = function () {
  var ids = (thState.posts || []).filter(function (p) { return p.status === 'queued'; }).map(function (p) { return p.id; });
  if (!ids.length) { scToast('Очередь пуста'); return; }
  thBulkDate(ids);
};
document.getElementById('th-search').oninput = function () { thSearch = this.value; thRenderList(); };
document.getElementById('th-select-all').onchange = function () { thSelectAll(this.checked); };
document.querySelectorAll('#threads-view [data-th-filter]').forEach(function (tab) {
  tab.onclick = function () {
    document.querySelectorAll('#threads-view [data-th-filter]').forEach(function (t) { t.classList.remove('active'); });
    tab.classList.add('active');
    thFilter = tab.dataset.thFilter;
    thSelected = {}; thLastPickIdx = -1;
    thRenderList();
  };
});

VIEW_TITLES.threads = 'Threads';
document.querySelectorAll('.sidebar-menu .nav-item').forEach(function (btn) {
  btn.addEventListener('click', function () {
    if (btn.dataset.feature === 'threads') loadThreads();
    else document.getElementById('th-bulk').classList.remove('open');
  });
});
document.querySelectorAll('[data-pb-workspace]').forEach(function (btn) {
  btn.addEventListener('click', function () { if (btn.dataset.pbWorkspace !== 'threads') document.getElementById('th-bulk').classList.remove('open'); });
});
`;
