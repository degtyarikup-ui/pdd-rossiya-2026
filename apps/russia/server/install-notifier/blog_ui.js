// Планирование статей блога внутри раздела «Публикации».
// Поддерживает прямое изменение даты и перетягивание строк для обмена датами.
export const BLOG_VIEW_HTML = String.raw`
<div id="blog-view" style="display:none;">
  <style>
    #blog-view .bl-panel { background:#fff; border:0; border-radius:20px; overflow:visible; color:#17191e; }
    #blog-view .bl-toolbar { display:flex; align-items:center; justify-content:space-between; gap:10px; padding:14px 18px; border-bottom:1px solid #edf0f4; flex-wrap:wrap; }
    #blog-view .bl-toolbar-right { display:flex; align-items:center; gap:8px; margin-left:auto; flex-wrap:wrap; }
    #blog-view .bl-filters { display:inline-flex; padding:3px; border-radius:10px; gap:2px; background:#eff1f5; }
    #blog-view .bl-filter { display:inline-flex; align-items:center; gap:5px; padding:5.5px 12px; color:#555e6e; background:transparent; border:0; border-radius:8px; font-size:12px; font-weight:590; cursor:pointer; white-space:nowrap; }
    #blog-view .bl-filter:hover { color:#17191e; }
    #blog-view .bl-filter.active { background:#fff; color:#17191e; font-weight:640; }
    #blog-view .bl-filter span { font-size:11px; font-weight:600; color:inherit; opacity:.6; font-variant-numeric:tabular-nums; }
    #blog-view .bl-search { display:inline-flex; align-items:center; gap:8px; background:#eff1f5; border:0; border-radius:10px; padding:0 11px; height:34px; width:210px; max-width:100%; color:#828a99; }
    #blog-view .bl-search input { min-width:0; width:100%; background:transparent; border:0; padding:0; min-height:0; font-size:12.5px; color:#17191e; box-shadow:none; }
    #blog-view .bl-search:focus-within { background:#e9eff8; }
    #blog-view .bl-search input:focus { background:transparent; outline:0; }
    #blog-view .bl-summary { display:none; }
    #blog-view .bl-error { margin:12px 18px; padding:12px 14px; background:#fdece8; color:#dc3e26; border:0; border-radius:12px; font-size:12.5px; line-height:1.45; }
    #blog-view .bl-row { display:grid; grid-template-columns:18px 66px minmax(0,1fr) 152px 92px; gap:14px; align-items:center; padding:11px 18px; border-bottom:1px solid #edf0f4; transition:background .1s; }
    #blog-view .bl-row:last-child { border-bottom:0; }
    #blog-view .bl-row:hover { background:#f8fafd; }
    #blog-view .bl-row.past-row { opacity:.66; }
    #blog-view .bl-row.past-row:hover { opacity:1; }
    #blog-view .bl-row.drag-over { background:#ebf3ff; box-shadow:inset 0 2px 0 #0574f8; }
    #blog-view .bl-grip { color:#c4cad6; cursor:grab; font-size:14px; letter-spacing:-2px; user-select:none; text-align:center; }
    #blog-view .bl-row:hover .bl-grip { color:#828a99; }
    #blog-view .bl-row.past-row .bl-grip { opacity:.22; cursor:default; }
    #blog-view .bl-cover { display:block; width:66px; height:44px; border-radius:9px; background:#eff1f5; overflow:hidden; flex-shrink:0; }
    #blog-view .bl-cover img { width:100%; height:100%; object-fit:cover; display:block; }
    #blog-view .bl-copy { min-width:0; }
    #blog-view .bl-title { font-size:13.5px; font-weight:600; color:#17191e; line-height:1.35; text-decoration:none; display:block; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
    #blog-view .bl-title:hover { color:#0574f8; }
    #blog-view .bl-meta { display:flex; align-items:center; flex-wrap:wrap; gap:8px; color:#828a99; font-size:11.5px; margin-top:4px; }
    #blog-view .bl-status { display:inline-flex; align-items:center; background:#ebf3ff; color:#0574f8; padding:2.5px 8px; border-radius:99px; font-size:11px; font-weight:600; }
    #blog-view .bl-status.today { color:#c47608; background:#fff5e2; }
    #blog-view .bl-status.past { background:#eff1f5; color:#828a99; }
    #blog-view .bl-date { display:flex; flex-direction:column; gap:5px; min-width:146px; }
    #blog-view .bl-date input { width:146px; min-height:32px; height:32px; padding:0 9px; border:0; border-radius:8px; background:#eff1f5; font-size:12px; font-weight:590; color:#17191e; font-variant-numeric:tabular-nums; cursor:pointer; }
    #blog-view .bl-date input:hover { background:#e6e9f0; }
    #blog-view .bl-date-actions { display:flex; gap:4px; }
    #blog-view .bl-date-actions[hidden] { display:none; }
    #blog-view .bl-date-actions button { font-size:11px; padding:4px 8px; min-height:26px; border-radius:7px; }
    #blog-view .bl-row-actions { display:flex; align-items:center; justify-content:flex-end; gap:2px; opacity:.45; transition:opacity .12s; }
    #blog-view .bl-row:hover .bl-row-actions, #blog-view .bl-row-actions:focus-within { opacity:1; }
    #blog-view .bl-icon { width:30px; height:30px; display:inline-flex; align-items:center; justify-content:center; background:transparent; border:0; border-radius:8px; color:#555e6e; cursor:pointer; font-size:15px; text-decoration:none; }
    #blog-view .bl-icon:hover:not(:disabled) { background:#eff1f5; color:#17191e; }
    #blog-view .bl-icon:disabled { opacity:.22; cursor:default; }
    #blog-view .bl-menu { position:relative; }
    #blog-view .bl-menu summary { list-style:none; }
    #blog-view .bl-menu summary::-webkit-details-marker { display:none; }
    #blog-view .bl-menu[open] summary { background:#eff1f5; color:#17191e; }
    #blog-view .bl-menu-content { position:absolute; right:0; top:36px; z-index:30; width:212px; padding:6px; border:0; border-radius:14px; background:#fff; box-shadow:0 14px 40px rgba(23,25,30,.15); }
    #blog-view .bl-menu-content button, #blog-view .bl-menu-content a { display:flex; width:100%; text-align:left; padding:9px 11px; background:none; border:0; border-radius:9px; text-decoration:none; font-size:12.5px; color:#17191e; font-weight:550; cursor:pointer; }
    #blog-view .bl-menu-content button:hover, #blog-view .bl-menu-content a:hover { background:#f4f5f7; }
    #blog-view .bl-menu-content .bl-danger { color:#dc3e26; }
    #blog-view .bl-menu-content .bl-danger:hover { background:#fdece8; }
    #blog-view .bl-empty { text-align:center; padding:54px 24px; font-size:13px; color:#828a99; line-height:1.7; }
    #blog-view .bl-empty strong { display:block; color:#17191e; font-size:15px; font-weight:600; margin-bottom:4px; }
    @media (max-width:760px) {
      #blog-view .bl-toolbar { padding:12px 14px; }
      #blog-view .bl-toolbar-right { width:100%; }
      #blog-view .bl-search { flex:1; width:auto; }
      #blog-view .bl-row { grid-template-columns:56px minmax(0,1fr) 30px; gap:8px 12px; padding:12px 14px; }
      #blog-view .bl-grip { display:none; }
      #blog-view .bl-cover { width:56px; height:40px; align-self:start; }
      #blog-view .bl-title { white-space:normal; display:-webkit-box; -webkit-line-clamp:2; -webkit-box-orient:vertical; }
      #blog-view .bl-date { grid-column:2; grid-row:2; min-width:0; }
      #blog-view .bl-row-actions { grid-column:3; grid-row:1 / span 2; flex-direction:column; align-self:start; opacity:1; }
    }
  </style>
  <section class="bl-panel" aria-label="Статьи блога">
    <div class="bl-toolbar">
      <div class="bl-filters" role="group" aria-label="Период статей">
        <button type="button" class="bl-filter active" data-blog-filter="upcoming" aria-pressed="true">В плане <span id="blog-upcoming-count">0</span></button>
        <button type="button" class="bl-filter" data-blog-filter="past" aria-pressed="false">Прошедшие <span id="blog-past-count">0</span></button>
        <button type="button" class="bl-filter" data-blog-filter="all" aria-pressed="false">Все <span id="blog-count">0</span></button>
      </div>
      <div class="bl-toolbar-right">
        <label class="bl-search"><svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg><input type="search" id="blog-search" placeholder="Найти статью…" aria-label="Поиск статей" autocomplete="off"></label>
        <button type="button" class="btn-action" id="refresh-blog-btn">Обновить</button>
        <details class="bl-menu"><summary class="bl-icon" aria-label="Действия" title="Действия">⋯</summary><div class="bl-menu-content"><a href="https://pdd-drive.ru/blog/" target="_blank" rel="noopener">Открыть блог ↗</a><button type="button" class="bl-danger" id="reset-blog-btn">Вернуть исходный план</button></div></details>
      </div>
    </div>
    <div class="bl-summary"><span id="blog-results" aria-live="polite"></span></div>
    <div id="blog-load-error" class="bl-error" role="alert" hidden></div>
    <div id="blog-articles-container"><div class="bl-empty">Загрузка статей…</div></div>
  </section>
</div>
`;

export const BLOG_CLIENT_JS = String.raw`
// ────────────────────── Blog workspace ──────────────────────
var blState = { articles: [], loaded: false, loading: false, busy: false, filter: 'upcoming', search: '', drafts: {}, requestId: 0, dragSlug: null };

function blToday() {
  var parts = new Intl.DateTimeFormat('en-CA', {timeZone:'Europe/Moscow', year:'numeric', month:'2-digit', day:'2-digit'}).formatToParts(new Date());
  var values = {}; parts.forEach(function(part) { values[part.type] = part.value; });
  return values.year + '-' + values.month + '-' + values.day;
}
function blArticleUrl(article) { return 'https://pdd-drive.app/blog/' + encodeURIComponent(article.slug) + '/'; }
function blCoverUrl(article) {
  if (!article.cover) return 'https://pdd-drive.app/assets/og-image.png';
  return blArticleUrl(article) + String(article.cover).split('/').map(encodeURIComponent).join('/');
}
function blVisibleArticles() {
  var today = blToday();
  var list = blState.articles.filter(function(article) {
    var upcoming = (article.datePublished || '') >= today;
    if (blState.filter === 'upcoming' && !upcoming) return false;
    if (blState.filter === 'past' && upcoming) return false;
    return !blState.search || [article.title, article.shortTitle, article.description, article.slug].join(' ').toLowerCase().includes(blState.search);
  });
  if (blState.filter === 'past') list.reverse();
  return list;
}
function blRenderArticles() {
  var container = document.getElementById('blog-articles-container');
  if (!container) return;
  var today = blToday();
  var upcoming = blState.articles.filter(function(a) { return (a.datePublished || '') >= today; }).length;
  document.getElementById('blog-count').textContent = blState.articles.length;
  document.getElementById('blog-upcoming-count').textContent = upcoming;
  document.getElementById('blog-past-count').textContent = blState.articles.length - upcoming;
  document.querySelectorAll('[data-blog-filter]').forEach(function(btn) {
    var active = btn.dataset.blogFilter === blState.filter;
    btn.classList.toggle('active', active); btn.setAttribute('aria-pressed', String(active));
  });
  var refresh = document.getElementById('refresh-blog-btn');
  refresh.disabled = blState.loading || blState.busy;
  refresh.textContent = blState.loading ? 'Обновление…' : 'Обновить';
  document.getElementById('reset-blog-btn').disabled = blState.busy || blState.loading;
  if (!blState.loaded) return;
  if (!blState.busy && document.activeElement && container.contains && container.contains(document.activeElement) && document.activeElement.matches('[data-blog-date]')) return;
  var articles = blVisibleArticles();
  document.getElementById('blog-results').textContent = 'Показано ' + articles.length + ' из ' + blState.articles.length;
  if (!articles.length) {
    var heading = blState.search ? 'Статьи не найдены' : blState.filter === 'upcoming' ? 'В плане пока нет статей' : 'Здесь пока нет статей';
    container.innerHTML = '<div class="bl-empty"><strong>' + heading + '</strong>' + (blState.search ? 'Попробуйте изменить запрос или выбрать «Все».' : 'Выберите другой период или обновите список.') + '</div>';
    return;
  }
  var disabled = blState.busy ? ' disabled' : '';
  var planned = blState.articles.filter(function(a) { return (a.datePublished || '') >= today; });
  container.innerHTML = articles.map(function(article) {
    var slug = adminEsc(article.slug), date = article.datePublished || '';
    var isPast = date < today;
    var index = planned.findIndex(function(a) { return a.slug === article.slug; });
    var previous = index > 0 ? planned[index - 1] : null;
    var next = index >= 0 && index < planned.length - 1 ? planned[index + 1] : null;
    var value = Object.prototype.hasOwnProperty.call(blState.drafts, article.slug) ? blState.drafts[article.slug] : date;
    var dirty = value !== date;
    var status = date === today ? 'Сегодня' : date > today ? 'В плане' : 'Дата прошла';
    var statusClass = date === today ? ' today' : isPast ? ' past' : '';
    return '<article class="bl-row' + (isPast ? ' past-row' : '') + '"' + (!isPast ? ' draggable="true"' : '') + ' data-blog-slug="' + slug + '">'
      + '<span class="bl-grip" aria-hidden="true" title="' + (isPast ? '' : 'Перетянуть для обмена датами') + '">⋮⋮</span>'
      + '<a class="bl-cover" href="' + adminEsc(blArticleUrl(article)) + '" target="_blank" rel="noopener" tabindex="-1" aria-hidden="true"><img src="' + adminEsc(blCoverUrl(article)) + '" alt="" loading="lazy" onerror="this.onerror=null;this.src=\'https://pdd-drive.app/assets/og-image.png\';"></a>'
      + '<div class="bl-copy"><a class="bl-title" href="' + adminEsc(blArticleUrl(article)) + '" target="_blank" rel="noopener" title="' + adminEsc(article.title || article.slug) + '">' + adminEsc(article.title || article.slug) + '</a>'
      + '<div class="bl-meta"><span class="bl-status' + statusClass + '">' + status + '</span><span>' + adminEsc(article.readingMinutes || 5) + ' мин</span>' + (!isPast ? '<span>· 18:00 МСК</span>' : '') + '</div></div>'
      + '<div class="bl-date"><input type="date" id="date-' + slug + '" aria-label="Дата выхода" data-blog-date="' + slug + '" value="' + adminEsc(value) + '"' + disabled + '>'
      + '<div class="bl-date-actions"' + (dirty ? '' : ' hidden') + '><button type="button" class="btn-action btn-primary" data-blog-action="save"' + disabled + '>Сохранить</button><button type="button" class="btn-action" data-blog-action="cancel"' + disabled + '>Отмена</button></div></div>'
      + '<div class="bl-row-actions"><button type="button" class="bl-icon" data-blog-action="previous" title="Обменять дату с предыдущей" aria-label="Обменять дату с предыдущей"' + (!previous || previous.datePublished === date || blState.busy ? ' disabled' : '') + '>↑</button>'
      + '<button type="button" class="bl-icon" data-blog-action="next" title="Обменять дату со следующей" aria-label="Обменять дату со следующей"' + (!next || next.datePublished === date || blState.busy ? ' disabled' : '') + '>↓</button>'
      + '<details class="bl-menu"><summary class="bl-icon" aria-label="Действия со статьёй" title="Действия">⋯</summary><div class="bl-menu-content"><a href="' + adminEsc(blArticleUrl(article)) + '" target="_blank" rel="noopener">Открыть страницу ↗</a><button type="button" class="bl-danger" data-blog-action="delete"' + disabled + '>Убрать из плана</button></div></details></div></article>';
  }).join('');
  if (typeof container.querySelectorAll === 'function') {
    container.querySelectorAll('.bl-row[draggable="true"]').forEach(function(row) {
      row.addEventListener('dragstart', function() { blState.dragSlug = row.dataset.blogSlug; row.style.opacity = '.4'; });
      row.addEventListener('dragend', function() { blState.dragSlug = null; row.style.opacity = ''; container.querySelectorAll('.bl-row.drag-over').forEach(function(n) { n.classList.remove('drag-over'); }); });
      row.addEventListener('dragover', function(e) { if (blState.dragSlug && blState.dragSlug !== row.dataset.blogSlug) { e.preventDefault(); row.classList.add('drag-over'); } });
      row.addEventListener('dragleave', function() { row.classList.remove('drag-over'); });
      row.addEventListener('drop', function(e) {
        e.preventDefault(); row.classList.remove('drag-over');
        if (!blState.dragSlug || blState.dragSlug === row.dataset.blogSlug) return;
        var idx1 = blState.articles.findIndex(function(a) { return a.slug === blState.dragSlug; });
        var idx2 = blState.articles.findIndex(function(a) { return a.slug === row.dataset.blogSlug; });
        if (idx1 >= 0 && idx2 >= 0) swapArticle(idx1, idx2);
      });
    });
  }
}

window.loadBlogArticles = async function(force) {
  if (!document.getElementById('blog-view')) return;
  var requestId = ++blState.requestId;
  blState.loading = true;
  blRenderArticles();
  var errorBox = document.getElementById('blog-load-error');
  errorBox.hidden = true;
  function accept(data) {
    if (requestId !== blState.requestId) return;
    if (!Array.isArray(data)) throw new Error('Некорректный ответ сервера');
    blState.articles = data.slice().sort(function(a,b) { return String(a.datePublished || '').localeCompare(String(b.datePublished || '')) || String(a.slug).localeCompare(String(b.slug)); });
    blState.loaded = true;
    Object.keys(blState.drafts).forEach(function(slug) {
      var article = blState.articles.find(function(a) { return a.slug === slug; });
      if (!article || article.datePublished === blState.drafts[slug]) delete blState.drafts[slug];
    });
    blRenderArticles();
  }
  try {
    if (window.AdminData) await AdminData.load('/api/admin/blog', {view:'blog-view', force:force===true, onData:accept});
    else accept(await adminFetchJson('/api/admin/blog'));
  } catch(err) {
    if (requestId !== blState.requestId) return;
    errorBox.textContent = 'Не удалось загрузить план: ' + err.message + (blState.loaded ? '. Показаны данные предыдущего обновления.' : '. Нажмите «Обновить», чтобы повторить.');
    errorBox.hidden = false;
    if (!blState.loaded) {
      document.getElementById('blog-results').textContent = 'План не загружен';
      document.getElementById('blog-articles-container').innerHTML = '<div class="bl-empty">План не загрузился</div>';
    }
  } finally {
    if (requestId === blState.requestId) { blState.loading = false; blRenderArticles(); }
  }
};

async function blMutate(path, options, message, apply) {
  if (blState.busy) return;
  blState.busy = true; blRenderArticles();
  try {
    await adminFetchJson('/api/admin/blog/' + path, options);
    if (apply) apply();
    adminToast(message, false);
    document.dispatchEvent(new CustomEvent('pdd:publications-changed', { detail: { channel:'blog' } }));
    await loadBlogArticles(true);
  } catch(err) {
    adminToast('Изменение не сохранилось: ' + err.message, true);
  } finally { blState.busy = false; blRenderArticles(); }
}
window.updateArticleDate = async function(slug) {
  var article = blState.articles.find(function(a) { return a.slug === slug; });
  var input = document.getElementById('date-' + slug);
  var date = input ? input.value : blState.drafts[slug];
  if (!article || blState.busy || date === article.datePublished) return;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date || '')) { adminToast('Выберите дату выхода', true); return; }
  await blMutate(encodeURIComponent(slug), { method:'PUT', headers:{'content-type':'application/json'}, body:JSON.stringify({datePublished:date}) }, 'Дата статьи сохранена', function() { article.datePublished = date; delete blState.drafts[slug]; });
};
window.swapArticle = async function(index1,index2) {
  var a = blState.articles[index1], b = blState.articles[index2];
  if (!a || !b || index1 === index2 || a.datePublished === b.datePublished || blState.busy) return;
  if (Object.prototype.hasOwnProperty.call(blState.drafts, a.slug) || Object.prototype.hasOwnProperty.call(blState.drafts, b.slug)) { adminToast('Сначала сохраните или отмените изменённую дату', true); return; }
  var dateA = a.datePublished, dateB = b.datePublished;
  await blMutate('reorder', { method:'POST', headers:{'content-type':'application/json'}, body:JSON.stringify({changes:[{slug:a.slug,datePublished:dateB},{slug:b.slug,datePublished:dateA}]}) }, 'Даты статей поменялись местами', function() { a.datePublished = dateB; b.datePublished = dateA; });
};
window.deleteBlogArticle = async function(slug) {
  if (blState.busy || !confirm('Удалить статью из публикаций?')) return;
  await blMutate(encodeURIComponent(slug), {method:'DELETE'}, 'Статья убрана из плана', function() { blState.articles = blState.articles.filter(function(a) { return a.slug !== slug; }); delete blState.drafts[slug]; });
};

(function() {
  var view = document.getElementById('blog-view');
  if (!view) return;
  document.getElementById('blog-search').addEventListener('input', function() { blState.search = this.value.trim().toLowerCase(); blRenderArticles(); });
  view.querySelectorAll('[data-blog-filter]').forEach(function(button) {
    button.addEventListener('click', function() { blState.filter = this.dataset.blogFilter; blRenderArticles(); });
  });
  document.getElementById('refresh-blog-btn').addEventListener('click', function(){loadBlogArticles(true);});
  document.getElementById('reset-blog-btn').addEventListener('click', async function() {
    if (blState.busy || !confirm('Сбросить список статей к исходному состоянию?')) return;
    await blMutate('reset', {method:'POST'}, 'Исходный план восстановлен', function() { blState.drafts = {}; });
  });
  function captureDateDraft(event) {
    var input = event.target.closest('[data-blog-date]');
    if (!input || blState.busy) return;
    var article = blState.articles.find(function(a) { return a.slug === input.dataset.blogDate; });
    if (!article) return;
    if (input.value === article.datePublished) delete blState.drafts[article.slug];
    else blState.drafts[article.slug] = input.value;
    input.closest('.bl-date').querySelector('.bl-date-actions').hidden = input.value === article.datePublished;
  }
  view.addEventListener('input',captureDateDraft);
  view.addEventListener('change',captureDateDraft);
  view.addEventListener('click', function(event) {
    var button = event.target.closest('[data-blog-action]');
    if (!button || blState.busy) return;
    var row = button.closest('[data-blog-slug]');
    if (!row) return;
    var slug = row.dataset.blogSlug, action = button.dataset.blogAction;
    if (action === 'save') updateArticleDate(slug);
    else if (action === 'cancel') { delete blState.drafts[slug]; blRenderArticles(); }
    else if (action === 'delete') deleteBlogArticle(slug);
    else {
      var planned = blState.articles.filter(function(a) { return (a.datePublished || '') >= blToday(); });
      var index = planned.findIndex(function(a) { return a.slug === slug; });
      if (index < 0) return;
      var other = planned[index + (action === 'previous' ? -1 : 1)];
      if (other) swapArticle(blState.articles.findIndex(function(a) { return a.slug === slug; }), blState.articles.indexOf(other));
    }
  });
})();
`;
