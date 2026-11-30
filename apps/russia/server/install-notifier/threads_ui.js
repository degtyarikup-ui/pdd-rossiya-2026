// ─────────────────────────────────────────────────────────────────────────────
// Раздел «Threads» в админке: разметка и клиентский скрипт.
//
// Устроен так же, как «Автопостинг»: состояние → расписание → очередь с
// массовыми действиями. Разметка старого раздела заменяется целиком в
// renderAdminPage() — она собрана внутри экранированной строки worker.js.
// Стили берём из раздела автопостинга (sc-*), чтобы не плодить копии.
// ─────────────────────────────────────────────────────────────────────────────

export const THREADS_VIEW_HTML = `
<div id="threads-view" style="display:none;">

  <style>
    .th-del { width:32px; padding:0 !important; justify-content:center; flex-shrink:0; }
  </style>

  <div class="card">
    <div class="card-head" style="margin-bottom:14px;">
      <div class="card-title">
        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/></svg>
        <span>Состояние</span>
      </div>
      <div style="display:flex; gap:8px;">
        <button class="btn-action" id="th-check">Проверить</button>
        <button class="btn-action" id="th-toggle-conn">Подключение</button>
      </div>
    </div>
    <div id="th-status" style="display:flex; gap:8px; flex-wrap:wrap;"></div>
    <div id="th-check-result" style="margin-top:12px;"></div>

    <div id="th-conn" style="display:none; margin-top:18px; padding-top:18px; border-top:1px solid #F1F2F6;">
      <div class="form-group" style="max-width:520px;">
        <label class="form-label">Токен Threads</label>
        <input type="password" id="th-token" class="sc-input">
        <span class="sc-hint">Аккаунт определится сам. Где взять токен — в инструкции THREADS_SETUP.md</span>
      </div>
      <button class="btn-action btn-primary" id="th-save-conn" style="margin-top:12px;">Сохранить</button>
    </div>
  </div>

  <div class="card">
    <div class="card-head" style="margin-bottom:14px;">
      <div class="card-title">
        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>
        <span>Расписание</span>
      </div>
      <button class="btn-action btn-primary" id="th-plan">Расставить по датам</button>
    </div>
    <div style="display:flex; gap:20px; flex-wrap:wrap; align-items:flex-end;">
      <div class="form-group"><label class="form-label">Время</label>
        <input type="time" id="th-time" class="sc-input" style="width:120px;"></div>
      <div class="form-group"><label class="form-label">Раз в сколько дней</label>
        <input type="number" id="th-every" class="sc-input" min="1" max="30" value="1" style="width:90px;"></div>
      <div style="flex:1; min-width:200px; text-align:right;" class="sc-hint" id="th-next"></div>
    </div>
  </div>

  <div class="card">
    <div class="card-head" style="margin-bottom:14px;">
      <div class="sc-tabs">
        <button class="sc-tab active" data-th-filter="queued">В очереди <span id="th-n-q">0</span></button>
        <button class="sc-tab" data-th-filter="published">Опубликовано <span id="th-n-p">0</span></button>
        <button class="sc-tab" data-th-filter="failed">Ошибки <span id="th-n-f">0</span></button>
      </div>
      <div style="display:flex; gap:8px;">
        <button class="btn-action" id="th-refresh">Обновить</button>
        <button class="btn-action btn-primary" id="th-add">Добавить посты</button>
      </div>
    </div>
    <div id="th-bulk" style="display:none;" class="sc-bulk"></div>
    <div id="th-list" style="display:grid; gap:10px;"></div>
  </div>

  <details class="admin-disclosure">
    <summary><span>Журнал</span><span class="sc-hint">МСК · <b id="th-clock">—</b></span></summary>
    <div class="admin-disclosure-body">
    <div id="th-log" style="display:grid; gap:5px; font-size:12.5px;"></div>
    </div>
  </details>

</div>
`;

export const THREADS_CLIENT_JS = `
// ────────────────────── Threads ──────────────────────

var thState = { posts: [], settings: {}, log: [] };
var thFilter = 'queued';
var thSelected = {};
var thBusy = {};
var thImageBusy = {};

async function thApi(path, body) {
  var opts = body ? { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) } : {};
  var res = await fetch('/api/admin/threads/' + path, opts);
  if (res.status === 401) { checkAuthAndLoad(); throw new Error('нужно войти заново'); }
  var data = await res.json().catch(function () { return {}; });
  if (!res.ok) throw new Error(data.error || ('ошибка сервера ' + res.status));
  if (body) document.dispatchEvent(new CustomEvent('pdd:publications-changed'));
  return data;
}

var thLoadId=0, thScheduleDirty=false, thDrafts={};
async function loadThreads(force) {
  var id=++thLoadId;
  function accept(data){
    if(id!==thLoadId)return;thState=data;
    document.getElementById('th-clock').textContent=thState.serverTimeMsk||'—';
    thRenderStatus();thRenderList();thRenderLog();
  }
  try{
    if(window.AdminData)await AdminData.load('/api/admin/threads/state',{view:'threads-view',force:force===true,onData:accept});
    else accept(await thApi('state'));
  }catch(e){if(id===thLoadId)scToast('Не загрузилось: '+e.message,true);}
}
function thRenderStatus() {
  var s = thState.settings || {};
  var posts = thState.posts || [];
  document.getElementById('th-status').innerHTML =
    (s.hasToken
      ? '<span class="sc-chip ok" style="display:inline-flex;align-items:center;gap:6px;">' + (typeof BRAND_SVGS !== 'undefined' ? BRAND_SVGS.threads + ' ' : '') + 'Threads' + (s.username ? ' @' + scEsc(s.username) : '') + '</span>'
      : '<span class="sc-chip bad" style="display:inline-flex;align-items:center;gap:6px;">' + (typeof BRAND_SVGS !== 'undefined' ? BRAND_SVGS.threads + ' ' : '') + 'Threads не подключён</span>')
    + '<span class="sc-chip">Постов: ' + posts.length + '</span>'
    + '<span class="sc-chip">Запланировано: ' + posts.filter(function (p) { return p.status === 'queued' && p.scheduledAt; }).length + '</span>';

  document.getElementById('th-token').placeholder = s.hasToken ? (s.tokenMask + ' — пусто = не менять') : 'не задан';
  var t = document.getElementById('th-time');
  if (!thScheduleDirty && document.activeElement !== t) t.value = s.postTime || '10:00';

  var next = posts.filter(function (p) { return p.status === 'queued' && p.scheduledAt; })
    .sort(function (a, b) { return a.scheduledAt.localeCompare(b.scheduledAt); })[0];
  document.getElementById('th-next').innerHTML = next
    ? ('Ближайший: <b style="color:var(--text)">' + scMskShort(next.scheduledAt) + '</b> — ' + scEsc(next.text.slice(0, 60)) + '…')
    : (posts.length ? 'Даты не расставлены' : 'Постов пока нет');
}

function thPosts() {
  var weight = { processing: 0, failed: 1, queued: 2, published: 3 };
  return (thState.posts || []).filter(function (p) {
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

function thRenderList() {
  var all = thState.posts || [];
  document.getElementById('th-n-q').textContent = all.filter(function (p) { return p.status === 'queued' || p.status === 'processing'; }).length;
  document.getElementById('th-n-p').textContent = all.filter(function (p) { return p.status === 'published'; }).length;
  document.getElementById('th-n-f').textContent = all.filter(function (p) { return p.status === 'failed'; }).length;

  var list = thPosts();
  var box = document.getElementById('th-list');
  var active=document.activeElement,focused=box.contains(active)&&active.matches('[data-th-text],[data-th-date]')?{id:active.dataset.thText||active.dataset.thDate,text:!!active.dataset.thText,start:active.selectionStart,end:active.selectionEnd}:null;
  if (!list.length) {
    box.innerHTML = '<div class="sc-empty">'
      + (thFilter === 'queued' ? 'Постов нет — нажми «Добавить посты»' : 'Пусто') + '</div>';
    thRenderBulk();
    return;
  }

  box.innerHTML = list.map(function (p) {
    var when = p.scheduledAt
      ? '<span class="sc-pill">' + SC_ICONS.clock + scMskShort(p.scheduledAt) + '</span>'
      : '<span class="sc-pill">без даты</span>';
    var state;
    if (p.status === 'published') {
      state = '<span class="sc-pill ok">' + SC_ICONS.check + (p.publishedAt ? scMskShort(p.publishedAt) : 'опубликован') + '</span>';
    } else if (p.status === 'processing') {
      state = '<span class="sc-pill" style="background:#FEF3C7;color:#B45309;">' + SC_ICONS.clock + 'публикуется…</span>';
    } else if (p.status === 'failed') {
      state = '<span class="sc-pill bad">' + SC_ICONS.alert + 'ошибка</span>';
    } else {
      state = when;
    }
    var link = p.permalink
      ? '<a href="' + scEsc(p.permalink) + '" target="_blank" rel="noopener" style="color:var(--primary);text-decoration:none;font-size:12px;">открыть ↗</a>'
      : '';

    return '<div class="sc-row' + (thSelected[p.id] ? ' sel' : '') + '" style="align-items:flex-start;">'
      + '<input type="checkbox" data-th-pick="' + p.id + '"' + (thSelected[p.id] ? ' checked' : '') + ' style="margin-top:4px;">'
      + '<div style="flex:1; min-width:0;">'
      + '<div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:6px;">'
      + state + link + '<span style="font-size:11px;color:var(--text-muted);">' + p.text.length + ' знаков</span></div>'
      + '<textarea class="sc-input" style="width:100%;min-height:64px;font-size:12.5px;" data-th-text="' + p.id + '"'
      + ' onchange="thSaveText(this)">' + scEsc(thDrafts[p.id]?.text ?? p.text) + '</textarea>'
      + thImageControls(p)
      + (p.error ? '<div class="sc-err" style="font-size:11.5px;">' + scEsc(p.error) + '</div>' : '')
      + '</div>'
      + '<div style="display:flex;flex-direction:column;gap:6px;align-items:flex-end;">'
      + '<input type="datetime-local" class="sc-input" style="width:180px;font-size:12px;" data-th-date="' + p.id + '"'
      + ' value="' + scEsc(thDrafts[p.id]?.date ?? (p.scheduledAt ? scMsk(p.scheduledAt).replace(' ', 'T') : '')) + '" onchange="thSetDate(this)">'
      + '<div style="display:flex;gap:6px;">'
      + (p.status === 'published' || p.status === 'processing' ? ''
          : '<button class="btn-action" onclick="thPublishOne(\\'' + p.id + '\\')">'
            + (p.status === 'failed' ? 'Повторить' : 'Опубликовать') + '</button>')
      + '<button class="btn-action sc-danger th-del" title="Удалить пост" onclick="thDeleteOne(\\'' + p.id + '\\')">'
      + '<svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">'
      + '<polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/>'
      + '<path d="M10 11v6M14 11v6"/><path d="M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2"/></svg></button>'
      + '</div>'
      + '</div></div>';
  }).join('');

  if(focused){var restored=Array.from(box.querySelectorAll(focused.text?'[data-th-text]':'[data-th-date]')).find(function(node){return (node.dataset.thText||node.dataset.thDate)===focused.id;});if(restored){restored.focus({preventScroll:true});if(focused.text)restored.setSelectionRange(focused.start,focused.end);}}
  box.querySelectorAll('[data-th-pick]').forEach(function (cb) {
    cb.onchange = function () {
      thSelected[cb.dataset.thPick] = cb.checked;
      cb.closest('.sc-row').classList.toggle('sel', cb.checked);
      thRenderBulk();
    };
  });
  thRenderBulk();
}

function thImageControls(post) {
  var editable = post.status === 'queued' || post.status === 'failed';
  var src = (post.imageUrl || '').toLowerCase().startsWith('https://') ? scEsc(post.imageUrl) : '';
  var preview = src ? '<a href="' + src + '" target="_blank" rel="noopener"><img src="' + src + '" alt="Картинка поста" style="display:block;max-width:180px;max-height:100px;border-radius:6px"></a>' : '';
  if (!editable) return preview;
  var disabled = thImageBusy[post.id] ? ' disabled' : '';
  var label = thImageBusy[post.id] ? 'Сохраняю…' : (src ? 'Заменить картинку' : 'Прикрепить картинку');
  return '<div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-top:6px">' + preview
    + '<input hidden type="file" accept="image/jpeg,image/png,image/webp" data-th-file="' + post.id + '">'
    + '<button type="button" class="btn-action" data-th-choose="' + post.id + '"' + disabled + '>' + label + '</button>'
    + (src ? '<button type="button" class="btn-action" data-th-remove="' + post.id + '"' + disabled + '>Убрать картинку</button>' : '') + '</div>';
}

async function thJpeg(file) {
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
      var jpeg = await new Promise(function(resolve) { canvas.toBlob(resolve, 'image/jpeg', 0.9); });
      if (!jpeg) throw new Error('Не удалось подготовить картинку');
      if (jpeg.size <= maxBytes) return jpeg;
      scale *= 0.75;
    } while (canvas.width > 1 || canvas.height > 1);
    throw new Error('Не удалось уменьшить картинку');
  } finally {
    bitmap.close();
  }
}

async function thChangeImage(id, file) {
  if (thImageBusy[id]) return;
  thImageBusy[id] = true;
  thRenderList();
  try {
    if (file) {
      var jpeg = await thJpeg(file);
      var response = await fetch('/api/admin/threads/image/' + id, { method:'POST', headers:{'content-type':'image/jpeg'}, body:jpeg });
      var result = await response.json();
      if (!response.ok || !result.ok) throw new Error(result.error || 'Ошибка загрузки');
      document.dispatchEvent(new CustomEvent('pdd:publications-changed'));
    } else {
      await thApi('update', {id:id, imageUrl:''});
    }
    await loadThreads(true);
    scToast(file ? 'Картинка прикреплена' : 'Картинка убрана');
  } catch (error) {
    scToast('Не удалось сохранить картинку: ' + error.message, true);
  } finally {
    delete thImageBusy[id];
    thRenderList();
  }
}

document.getElementById('th-list').addEventListener('click', function(event) {
  var control = event.target.closest('[data-th-choose], [data-th-remove]');
  if (!control) return;
  if (control.dataset.thChoose) control.parentElement.querySelector('input[type=file]').click();
  else thChangeImage(control.dataset.thRemove, null);
});
document.getElementById('th-list').addEventListener('change', function(event) {
  var input = event.target;
  if (input.dataset.thFile && input.files[0]) thChangeImage(input.dataset.thFile, input.files[0]);
});

function thPicked() {
  return Object.keys(thSelected).filter(function (k) { return thSelected[k]; });
}

function thRenderBulk() {
  var ids = thPicked();
  var bar = document.getElementById('th-bulk');
  var total = thPosts().length;
  if (!ids.length) {
    bar.style.display = total ? 'flex' : 'none';
    bar.style.background = '#F6F7F9';
    bar.innerHTML = '<button class="btn-action" onclick="thSelectAll(true)">Выбрать все (' + total + ')</button>'
      + '<span class="sc-hint">или отметь нужные галочкой</span>';
    return;
  }
  var published = thFilter === 'published';
  bar.style.display = 'flex';
  bar.style.background = 'var(--primary-subtle)';
  bar.innerHTML = '<span class="sc-count">Выбрано: ' + ids.length + '</span>'
    + (published ? '' : '<button class="btn-action btn-primary" onclick="thPublishSelected()">Опубликовать сейчас</button>')
    + '<span class="sc-sep"></span>'
    + '<button class="btn-action" onclick="thBulkDate()">Дата и время</button>'
    + (published
        ? '<button class="btn-action" onclick="thBulk(\\'requeue\\')">Вернуть в очередь</button>'
        : '<button class="btn-action" onclick="thBulk(\\'mark\\')">Уже опубликован</button>'
          + '<button class="btn-action" onclick="thBulk(\\'unschedule\\')">Снять даты</button>')
    + '<span class="sc-sep"></span>'
    + '<button class="btn-action" onclick="thSelectAll(false)">Снять выбор</button>'
    + '<button class="btn-action sc-danger" onclick="thBulk(\\'delete\\')">Удалить</button>';
}

window.thSelectAll = function (on) {
  thPosts().forEach(function (p) { thSelected[p.id] = on; });
  thRenderList();
};

window.thBulk = async function (action) {
  var ids = thPicked();
  if (!ids.length) return;
  if (action === 'delete' && !confirm('Удалить ' + ids.length + ' постов?')) return;
  await thApi('bulk', { ids: ids, action: action });
  thSelected = {};
  scToast('Готово');
  await loadThreads(true);
};

window.thBulkDate = function () {
  var ids = thPicked();
  var tomorrow = new Date(Date.now() + 3 * 3600000 + 86400000).toISOString().slice(0, 10);
  var time = (thState.settings || {}).postTime || '10:00';
  scModal(
    '<div style="font-size:15px;font-weight:700;margin-bottom:14px;">Расставить ' + ids.length + ' постов</div>'
    + '<div style="display:flex;gap:12px;flex-wrap:wrap;">'
    + '<div class="form-group"><label class="form-label">С какого дня</label><input type="date" id="th-m-date" class="sc-input" value="' + tomorrow + '"></div>'
    + '<div class="form-group"><label class="form-label">Во сколько (МСК)</label><input type="time" id="th-m-time" class="sc-input" value="' + time + '"></div>'
    + '<div class="form-group"><label class="form-label">Раз в N дней</label><input type="number" id="th-m-every" class="sc-input" min="1" max="30" value="1" style="width:80px;"></div>'
    + '</div>',
    async function (box) {
      var res = await thApi('bulk', {
        ids: ids, action: 'schedule',
        startAt: box.querySelector('#th-m-date').value + 'T' + box.querySelector('#th-m-time').value,
        everyDays: box.querySelector('#th-m-every').value
      });
      thSelected = {};
      scToast('Расставлено: ' + (res.changed || 0));
      await loadThreads(true);
    }
  );
};

window.thSaveText = async function (el) {
  var id=el.dataset.thText,value=el.value;
  try{await thApi('update',{id:id,text:value});var post=thState.posts.find(function(p){return p.id===id;});if(post)post.text=value;if(thDrafts[id]?.text===value)delete thDrafts[id].text;scToast('Сохранено');}
  catch(error){scToast('Не удалось сохранить: '+error.message,true);}
};

window.thSetDate = async function (el) {
  var v = el.value ? new Date(new Date(el.value + ':00.000Z').getTime() - 3 * 3600000).toISOString() : null;
  var id=el.dataset.thDate,value=el.value;
  try{await thApi('update',{id:id,scheduledAt:v});if(thDrafts[id]?.date===value)delete thDrafts[id].date;await loadThreads(true);}
  catch(error){scToast('Не удалось сохранить: '+error.message,true);}
};

// Быстрое удаление одного поста: кнопка-корзина рядом с «Опубликовать».
window.thDeleteOne = async function (id) {
  if (!confirm('Удалить пост?')) return;
  await thApi('bulk', { ids: [id], action: 'delete' });
  delete thSelected[id];
  scToast('Пост удалён');
  await loadThreads(true);
};

window.thPublishOne = async function (id) {
  if (thImageBusy[id]) { scToast('Дождитесь загрузки картинки', true); return; }
  if (!confirm('Опубликовать в Threads прямо сейчас?')) return;
  if (thBusy[id]) return;
  thBusy[id] = true;
  try {
    var res = await thApi('publish-now', { ids: [id] });
    if (res.ok === false) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message || 'Запущено');
  } catch (e) {
    scToast('Публикация не запущена: ' + e.message, true);
    return;
  } finally {
    delete thBusy[id];
  }
  thWatch();
};

window.thPublishSelected = async function () {
  var ids = thPicked();
  if (!ids.length) return;
  if (ids.some(function(id) { return thImageBusy[id]; })) { scToast('Дождитесь загрузки картинок', true); return; }
  if (!confirm('Опубликовать ' + ids.length + ' постов? Уйдут по очереди, не больше трёх за раз.')) return;
  if (thBusy.selected) return;
  thBusy.selected = true;
  try {
    var res = await thApi('publish-now', { ids: ids });
    if (res.ok === false) throw new Error(res.message || res.error || 'не получилось');
    scToast(res.message || 'Запущено');
    thSelected = {};
  } catch (e) {
    scToast('Публикация не запущена: ' + e.message, true);
    return;
  } finally {
    thBusy.selected = false;
  }
  thWatch();
};

// Публикация занимает около минуты на пост: контейнеру нужно время дозреть.
function thWatch() {
  var ticks = 0;
  var timer = setInterval(async function () {
    ticks += 1;
    await loadThreads(true);
    if (ticks > 12) clearInterval(timer);
  }, 12000);
  loadThreads();
}

function thRenderLog() {
  var log = (thState.log || []).slice(0, 10);
  document.getElementById('th-log').innerHTML = log.length ? log.map(function (e) {
    var color = e.level === 'error' ? 'var(--danger)' : (e.level === 'ok' ? 'var(--success)' : 'var(--text-muted)');
    return '<div style="display:flex;gap:10px;padding:5px 0;border-bottom:1px solid #F5F6F8;">'
      + '<span class="sc-hint" style="white-space:nowrap;">' + scMskShort(e.ts) + '</span>'
      + '<span style="color:' + color + ';">' + scEsc(e.message) + '</span></div>';
  }).join('') : '<div class="sc-hint">пока пусто</div>';
}

document.getElementById('th-toggle-conn').onclick = function () {
  var c = document.getElementById('th-conn');
  c.style.display = c.style.display === 'none' ? 'block' : 'none';
};

document.getElementById('th-save-conn').onclick = async function () {
  var res = await thApi('settings', {
    token: document.getElementById('th-token').value,
    postTime: document.getElementById('th-time').value
  });
  document.getElementById('th-token').value = '';thScheduleDirty=false;
  scToast(res.note || 'Сохранено');
  await loadThreads(true);
};

document.getElementById('th-check').onclick = async function () {
  var box = document.getElementById('th-check-result');
  box.innerHTML = '<span class="sc-hint">проверяю…</span>';
  var res = await thApi('check', {});
  box.innerHTML = (res.checks || []).map(function (c) {
    return '<div style="font-size:12.5px;padding:5px 0;color:' + (c.ok ? 'var(--success)' : 'var(--danger)') + ';">'
      + (c.ok ? '✓ ' : '✕ ') + scEsc(c.name) + ' — <span style="color:var(--text);">' + scEsc(c.message) + '</span></div>';
  }).join('');
};

document.getElementById('th-add').onclick = function () {
  scModal(
    '<div style="font-size:15px;font-weight:700;margin-bottom:6px;">Добавить посты</div>'
    + '<div class="sc-hint" style="margin-bottom:12px;">Один пост — один абзац. Разделяй пустой строкой, и добавятся сразу все.</div>'
    + '<textarea id="th-m-text" class="sc-input" style="width:100%;min-height:240px;" placeholder="Первый пост…&#10;&#10;Второй пост…"></textarea>',
    async function (box) {
      var res = await thApi('add', { text: box.querySelector('#th-m-text').value });
      scToast(res.ok ? ('Добавлено постов: ' + res.added) : (res.message || 'Пусто'), !res.ok);
      await loadThreads(true);
    }
  );
};

document.getElementById('th-plan').onclick = async function () {
  var ids = (thState.posts || []).filter(function (p) { return p.status === 'queued'; }).map(function (p) { return p.id; });
  if (!ids.length) { scToast('Нечего расставлять'); return; }
  await thApi('settings', { postTime: document.getElementById('th-time').value });
  var tomorrow = new Date(Date.now() + 3 * 3600000 + 86400000).toISOString().slice(0, 10);
  var res = await thApi('bulk', {
    ids: ids, action: 'schedule',
    startAt: tomorrow + 'T' + document.getElementById('th-time').value,
    everyDays: document.getElementById('th-every').value
  });
  scToast('Расставлено постов: ' + (res.changed || 0));
  await loadThreads(true);
};

document.getElementById('th-refresh').onclick = function(){loadThreads(true);};
document.getElementById('th-time').addEventListener('input',function(){thScheduleDirty=true;});
document.getElementById('th-list').addEventListener('input',function(event){var node=event.target,id=node.dataset.thText||node.dataset.thDate;if(!id)return;(thDrafts[id]||(thDrafts[id]={}))[node.dataset.thText?'text':'date']=node.value;});

document.querySelectorAll('#threads-view .sc-tab[data-th-filter]').forEach(function (tab) {
  tab.onclick = function () {
    document.querySelectorAll('#threads-view .sc-tab[data-th-filter]').forEach(function (t) { t.classList.remove('active'); });
    tab.classList.add('active');
    thFilter = tab.dataset.thFilter;
    thSelected = {};
    thRenderList();
  };
});

VIEW_TITLES.threads = 'Threads';
document.querySelectorAll('.sidebar-menu .nav-item').forEach(function (btn) {
  btn.addEventListener('click', function () {
    if (btn.dataset.feature === 'threads') loadThreads();
  });
});
`;
