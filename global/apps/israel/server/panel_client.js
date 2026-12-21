// This function is serialized into the nonce-protected document.
export function mount() {
  const $ = (s) => document.querySelector(s);
  const sections = {
    analytics: ['Аналитика', 'M4 20V9 M12 20V3 M20 20v-7'],
    tasks: ['Задачи', 'M20 12v8H4V4h11 M9 10l3 3 9-10'],
    links: ['Ссылки', 'M9 14l6-6 M10 6l2-2a5 5 0 017 7l-2 2 M14 18l-2 2a5 5 0 01-7-7l2-2'],
    publications: ['Публикации', 'M4 5h16v16H4z M4 10h16 M8 3v4 M16 3v4'],
    users: [
      'Пользователи',
      'M15 21v-2a5 5 0 00-5-5H7a5 5 0 00-5 5v2 M12 7a4 4 0 11-8 0 4 4 0 018 0 M16 4q6 3 0 7 M18 15q4 1 4 6',
    ],
    ai: ['Управление ИИ', 'M4 8h16v12H4z M12 4v4 M9 13v2 M15 13v2 M2 13h2 M20 13h2'],
    offers: ['Тарифы', 'M3 3h9l10 10-9 9L3 12z M8 8h1'],
    paywall: ['Кнопки оплаты', 'M2 5h20v14H2z M2 10h20 M6 15h3'],
    promocodes: ['Промокоды', 'M3 5h18v5a2 2 0 000 4v5H3v-5a2 2 0 000-4z M10 6v3 M10 15v3'],
    economy: ['Экономика', 'M12 2v20 M18 6H9a3 3 0 000 6h6a3 3 0 010 6H5'],
    notifications: ['Уведомления', 'M4 17h16l-2-5V9a6 6 0 00-12 0v3z M10 20h4'],
    support: ['Поддержка', 'M3 4h18v13H9l-6 4z M8 9h8 M8 13h5'],
    reports: ['Жалобы на вопросы', 'M4 22V3h16l-4 6 4 6H4'],
    diagnostics: ['Диагностика', 'M2 12h5l3-8 4 16 3-8h5'],
  };
  const app = $('#app'),
    login = $('#login'),
    content = $('#body');
  let section = '',
    days = 7,
    csrf = '',
    seq = 0,
    client = '',
    search = '',
    offset = 0,
    items = [],
    busy = false;
  const esc = (x) =>
    String(x ?? '').replace(
      /[&<>"']/g,
      (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c],
    );
  const fmt = (x) => Number(x || 0).toLocaleString('ru-RU');
  const stamp = (t) =>
    t
      ? new Date(t).toLocaleString('ru-RU', {
          timeZone: 'Asia/Jerusalem',
          day: '2-digit',
          month: '2-digit',
          hour: '2-digit',
          minute: '2-digit',
        })
      : '—';
  const moneyStatus = (ok) =>
    '<span class="tag' + (ok ? '' : ' gray') + '">' + (ok ? 'Подключено' : 'Требуется настройка') + '</span>';
  function locked() {
    seq++;
    csrf = '';
    client = '';
    items = [];
    search = '';
    offset = 0;
    app.hidden = true;
    login.hidden = false;
    content.replaceChildren();
    login.reset();
    syncLoginLink();
  }
  async function api(route, body) {
    const res = await fetch('/api/admin/' + route, {
      cache: 'no-store',
      method: body ? 'POST' : 'GET',
      redirect: 'error',
      headers: body ? { 'content-type': 'application/json', 'x-admin-csrf': csrf } : {},
      body: body ? JSON.stringify(body) : undefined,
    });
    if (res.status === 401) locked();
    if (!res.ok)
      throw Error(
        {
          401: 'Проверьте пароль или войдите снова.',
          403: 'Обновите страницу и повторите вход.',
          400: 'Проверьте поля формы.',
          409: 'Данные уже изменились или код занят. Обновите раздел.',
          429: 'Слишком много попыток. Подождите минуту.',
        }[res.status] || 'Не удалось выполнить запрос. Повторите позже.',
      );
    return res.json();
  }
  function error(e) {
    $('#error').hidden = false;
    $('#error').textContent = e.message;
    $('#login-error').textContent = e.message;
  }
  async function open(data) {
    csrf = data.csrf;
    login.hidden = true;
    login.reset();
    app.hidden = false;
    $('#login-error').textContent = '';
    await load();
  }
  login.onsubmit = async (e) => {
    e.preventDefault();
    try {
      await open(await api('login', { password: login.elements.password.value }));
    } catch (e) {
      error(e);
    }
  };
  $('#logout').onclick = async () => {
    try {
      await api('logout', {});
      locked();
      $('#reserve').open = false;
      $('#login-error').textContent = 'Вы вышли из Израиля. Чтобы завершить общий вход, выйдите и из панели России.';
    } catch (e) {
      error(e);
    }
  };
  window.addEventListener('pageshow', (e) => {
    if (e.persisted) location.reload();
  });
  $('#toggle').onclick = () => $('.sidebar').classList.toggle('collapsed');
  $('.sidebar-menu').insertAdjacentHTML(
    'beforeend',
    Object.entries(sections)
      .map(
        ([key, [name, d]]) =>
          '<a title="' +
          name +
          '" data-id="' +
          key +
          '" class="nav-item" href="#' +
          key +
          '"><svg viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"><path d="' +
          d +
          '"/></svg><span>' +
          name +
          '</span></a>',
      )
      .join(''),
  );
  function card(title, body) {
    return '<section class="surface"><h2>' + esc(title) + '</h2>' + body + '</section>';
  }
  function table(labels, rows) {
    return rows.length
      ? '<div class="wrap"><table><thead><tr>' +
          labels.map((t) => '<th>' + esc(t) + '</th>').join('') +
          '</tr></thead><tbody>' +
          rows.map((r) => '<tr>' + r.map((c) => '<td>' + c + '</td>').join('') + '</tr>').join('') +
          '</tbody></table></div>'
      : '<p class="empty">Пока нет записей</p>';
  }
  function button(action, name, value = '', style = '') {
    return (
      '<button type="button" class="' +
      style +
      '" data-op="' +
      action +
      '" data-value="' +
      esc(value) +
      '">' +
      esc(name) +
      '</button>'
    );
  }
  function input(name, title, value = '', type = 'text', attrs = 'required') {
    return (
      '<label>' +
      esc(title) +
      '<input type="' +
      type +
      '" name="' +
      name +
      '" value="' +
      esc(value) +
      '" ' +
      attrs +
      '></label>'
    );
  }
  const number = (n, label, val, max = 365, min = 1) =>
    input(n, label, val, 'number', 'required min="' + min + '" max="' + max + '"');
  const checkbox = (n, label, on) =>
    '<label class="check"><input type="checkbox" name="' +
    n +
    '" ' +
    (on ? 'checked' : '') +
    '>' +
    esc(label) +
    '</label>';
  const select = (name, label, options, value = '') =>
    '<label>' +
    esc(label) +
    '<select name="' +
    name +
    '">' +
    Object.entries(options)
      .map(
        ([k, v]) =>
          '<option value="' + esc(k) + '" ' + (k === value ? 'selected' : '') + '>' + esc(v) + '</option>',
      )
      .join('') +
    '</select></label>';
  const area = (name, title, attrs = 'required') =>
    '<label>' + title + '<textarea name="' + name + '" ' + attrs + '></textarea></label>';
  const form = (fields, label = 'Сохранить', op = 'save') =>
    '<form data-action="' +
    op +
    '">' +
    fields +
    '<div><button class="primary">' +
    label +
    '</button></div></form>';
  const stack = (...a) => '<div class="stack">' + a.join('') + '</div>';
  const split = (a, b) => '<div class="split">' + a + b + '</div>';
  const features = {
    tickets: 'Билеты',
    topics: 'Темы',
    exam: 'Экзамен',
    marathon: 'Марафон',
    mistakes: 'Ошибки',
    favorites: 'Избранное',
    feed: 'Лента',
  };
  function chart(points, i) {
    const current = points.at(-1).total,
      total = points.reduce((a, p) => a + p.total, 0);
    const values = [
      fmt(current),
      days === 1 ? '—' : fmt(Math.round((total - current) / (days - 1))),
      fmt(total),
    ];
    const stats =
      '<div class="stats">' +
      ['Сегодня', 'Среднее', 'За период']
        .map((k, n) => '<div><small>' + k + '</small><b>' + values[n] + '</b></div>')
        .join('') +
      '</div>';
    const max = Math.max(1, ...points.map((p) => p.total));
    const lines =
      i === 0
        ? [
            ['total', '#0574f8', 'Общая'],
            ['android', '#15966b', 'Android'],
            ['ios', '#24272c', 'iOS'],
          ]
        : [['total', i === 1 ? '#0574f8' : '#15966b', 'Всего']];
    const label = (p) => p.date.slice(8) + '.' + p.date.slice(5, 7);
    let svg = '<svg viewBox="0 0 400 160" class="plot" preserveAspectRatio="none">';
    for (const y of [5, 55, 105, 155]) svg += '<path d="M0 ' + y + 'H400" stroke="#edf0f3"/>';
    for (const [k, color] of lines) {
      const xy = points.map((p, n) => [days === 1 ? 200 : (n * 400) / (days - 1), 155 - (150 * p[k]) / max]);
      const path = 'M' + xy.map((pair) => pair.join(',')).join(' L');
      if (days > 1)
        svg +=
          '<path d="' +
          path +
          ' L400 155H0Z" fill="' +
          color +
          '" fill-opacity=".13"/><path d="' +
          path +
          '" stroke="' +
          color +
          '" fill="none" stroke-width="2.5" vector-effect="non-scaling-stroke"/>';
      svg += xy
        .map(
          ([x, y], n) =>
            '<circle cx="' +
            x +
            '" cy="' +
            y +
            '" r="' +
            (days > 30 ? 1.6 : 3.4) +
            '" fill="white" stroke="' +
            color +
            '" stroke-width="2"><title>' +
            label(points[n]) +
            ' · ' +
            fmt(points[n][k]) +
            '</title></circle>',
        )
        .join('');
    }
    svg +=
      '</svg><div class="labels">' +
      points
        .filter((p, n) => n === days - 1 || n % Math.ceil(days / 7) === 0)
        .map((p) => '<span>' + label(p) + '</span>')
        .join('') +
      '</div>';
    if (i === 0)
      svg +=
        '<div class="legend">' +
        lines.map(([, c, l]) => '<span><i style="background:' + c + '"></i>' + l + '</span>').join('') +
        '</div>';
    return card(['Активность', 'Первые запуски', 'Новые аккаунты'][i], stats + svg);
  }
  function analytics(d) {
    const kpis = [
      ['Всего аккаунтов', 'accounts'],
      ['Активные за 24 часа', 'daily'],
      ['Активные за 7 дней', 'weekly'],
      ['Активных Premium', 'premium'],
    ];
    const list = Object.entries(features)
      .map(([k, v]) => [v, d.features.find((x) => x.name === k)?.n || 0])
      .sort((a, b) => b[1] - a[1]);
    return (
      '<div class="grid kpis">' +
      kpis
        .map(
          ([label, key], i) =>
            '<div class="surface kpi ' +
            (i === 1 ? 'blue' : '') +
            '"><small>' +
            label +
            '</small><b>' +
            fmt(d.totals[key]) +
            '</b></div>',
        )
        .join('') +
      '</div>' +
      '<div class="tick muted">' +
      d.series[0][0].date +
      ' – ' +
      d.series[0].at(-1).date +
      ' · Иерусалим</div><div class="grid">' +
      d.series.map(chart).join('') +
      '</div>' +
      stack(
        card(
          'Покупки Premium',
          table(
            ['Магазин', 'Продукт', 'Подтверждено'],
            d.sales.map((r) => [esc(r.store), esc(r.product), fmt(r.n)]),
          ),
        ),
        card(
          'Использование режимов',
          list
            .map(
              ([title, n]) =>
                '<div class="barrow">' +
                title +
                '<span class="bar"><i style="width:' +
                (100 * n) / Math.max(1, list[0][1]) +
                '%"></i></span><b>' +
                fmt(n) +
                '</b></div>',
            )
            .join(''),
        ),
      )
    );
  }
  const workflows = {
    tasks: { todo: 'К выполнению', doing: 'В работе', done: 'Готово', archive: 'Архив' },
    links: { active: 'Активна', archive: 'Архив' },
    publications: { draft: 'Черновик', approved: 'Готово к публикации', archive: 'Архив' },
  };
  function workForm() {
    return form(
      input('title', 'Название', '', 'text', 'required maxlength="160"') +
        (section === 'links'
          ? input('detail', 'Адрес HTTPS', '', 'url')
          : area('detail', section === 'tasks' ? 'Описание' : 'Текст публикации', 'maxlength="10000"')) +
        select('state', 'Статус', workflows[section]) +
        '<input type="hidden" name="id"><input type="hidden" name="updated">',
      'Сохранить',
    );
  }
  function render(d) {
    const rows = d.rows || [],
      c = d.config;
    items = rows;
    if (section === 'analytics') return analytics(d);
    if (Object.hasOwn(workflows, section))
      return split(
        card('Редактор', workForm()),
        card(
          sections[section][0],
          table(
            ['Название', 'Статус', 'Действие'],
            rows.map((r, i) => [
              '<strong>' +
                esc(r.title) +
                '</strong><p>' +
                esc(r.detail) +
                '</p>' +
                (section === 'links' && r.state === 'active'
                  ? '<a class="link" href="/r/' +
                    esc(r.id) +
                    '" target="_blank" rel="noreferrer">' +
                    location.origin +
                    '/r/' +
                    esc(r.id) +
                    '</a><p>Переходы · ' +
                    fmt(r.visits) +
                    '</p>'
                  : ''),
              esc(workflows[section][r.state]),
              button('edit', 'Изменить', i),
            ]),
          ),
        ),
      );
    if (section === 'users')
      return stack(
        card(
          'Поиск',
          form(input('q', 'Имя, почта или ID', search, 'search', 'maxlength="120"'), 'Найти', 'search'),
        ),
        card(
          'Аккаунты',
          table(
            ['Пользователь', 'Регистрация', 'Premium до', 'Синхронизации', 'Действие'],
            rows
              .slice(0, 50)
              .map((r) => [
                esc(r.name) + '<p>' + esc(r.email) + '</p><small>' + esc(r.id) + '</small>',
                stamp(r.created),
                stamp(r.premium_until),
                fmt(r.revision),
                button('grant', 'Выдать Premium', r.id),
              ]),
          ) +
            '<div class="row">' +
            (offset ? button('prev', 'Назад') : '') +
            (rows.length > 50 ? button('next', 'Далее') : '') +
            '</div>',
        ),
      );
    if (section === 'reports')
      return card(
        'Обращения',
        table(
          ['Вопрос', 'Категория', 'Жалоба', 'Получено', 'Статус'],
          rows.map((r) => [
            esc(r.question),
            esc(r.category) + ' · ' + esc(r.language),
            esc(r.message),
            stamp(r.created),
            button('report', r.done ? 'Открыть снова' : 'Решено', r.id),
          ]),
        ),
      );
    if (section === 'support') {
      client = d.client;
      const left = d.threads
        .map(
          (r) =>
            '<button class="thread ' +
            (client === r.client ? 'active' : '') +
            '" data-op="thread" data-value="' +
            esc(r.client) +
            '">' +
            esc(r.client.slice(-12)) +
            ' · ' +
            stamp(r.ts) +
            '<br>' +
            esc(r.kind === 'closed' ? 'Закрыто' : r.text || 'Фотография') +
            '</button>',
        )
        .join('');
      const chat = d.messages
        .map(
          (m) =>
            '<div class="bubble ' +
            (m.sender === 'support' ? 'mine' : '') +
            '"><small>' +
            stamp(m.ts) +
            '</small><p dir="auto">' +
            esc(m.kind === 'closed' ? 'Диалог закрыт' : m.text) +
            '</p>' +
            (m.mime
              ? '<img loading="lazy" alt="Вложение" src="/api/admin/photo?id=' +
                encodeURIComponent(m.id) +
                '">'
              : '') +
            '</div>',
        )
        .join('');
      return split(
        card('Диалоги', left || 'Пока нет обращений'),
        card(
          client || 'Поддержка',
          client
            ? '<div class="chat">' +
                chat +
                '</div>' +
                form(area('text', 'Ответ', 'required maxlength="5000"'), 'Отправить') +
                button('close', 'Закрыть диалог')
            : 'Здесь появятся сообщения пользователей.',
        ),
      );
    }
    if (section === 'promocodes')
      return split(
        card(
          'Новый промокод',
          form(
            input('code', 'Код', '', 'text', 'pattern="[a-zA-Z0-9]{3,32}" required') +
              number('days', 'Дней Premium', 7) +
              number('quota', 'Лимит активаций', 100, 100000),
            'Создать',
          ),
        ),
        card(
          'Промокоды',
          table(
            ['Код', 'Дней', 'Использовано', 'Действие'],
            rows.map((r) => [
              esc(r.code),
              fmt(r.days),
              fmt(r.used) + ' / ' + fmt(r.quota),
              button('promo', r.enabled ? 'Отключить' : 'Включить', r.code),
            ]),
          ),
        ),
      );
    if (section === 'ai')
      return split(
        card(
          'Лимиты в сутки',
          form(
            moneyStatus(d.connected) +
              checkbox('enabled', 'Разрешить разборы', c.enabled) +
              number('guest', 'Бесплатно', c.guest, 50, 0) +
              number('premium', 'Premium', c.premium, 200, 0) +
              number('cap', 'Всего на приложение', c.cap, 2000),
          ),
        ),
        card(
          'Запросы к ИИ',
          table(
            ['Дата', 'Количество'],
            rows.map((r) => [esc(r.day), fmt(r.n)]),
          ),
        ),
      );
    if (section === 'offers') {
      const mode = value => value === 'production' ? 'проверка боевых чеков' : value === 'test' ? 'тестовые чеки' : 'продажи выключены';
      return card(
        'Premium · 1 месяц и 6 месяцев',
        '<p>Без пробного периода. Стоимость и доступность задаются в магазинах в валюте покупателя.</p>' +
        '<p>App Store — ' + mode(d.appleMode) + '<br>Google Play — ' + mode(d.googleMode) + '</p>' +
        '<div class="row">Ключ App Store ' + moneyStatus(d.apple) + '</div>' +
        '<div class="row">Ключ Google Play ' + moneyStatus(d.google) + '</div>',
      );
    }
    if (section === 'paywall')
      return card(
        'Экран Premium',
        form(
          input(
            'first',
            'Выбор тарифа · оставьте пустым для перевода приложения',
            c.standard.label,
            'text',
            'maxlength="36"',
          ) +
            input('second', 'Дополнительная кнопка', c.lava.label, 'text', 'maxlength="36"') +
            input('link', 'Ссылка HTTPS · очистите, чтобы скрыть кнопку', c.lava.url, 'url', ''),
        ),
      );
    if (section === 'economy')
      return stack(
        split(
          card('Новый расход Израиля', form(
            '<input type="hidden" name="expense" value="' + crypto.randomUUID() + '">' +
            input('title','Статья расхода','','text','maxlength="100" required') +
            input('amount','Сумма','','number','min="0.01" max="99999999.99" step="0.01" required') +
            select('currency','Валюта',{ILS:'₪ · ILS',USD:'$ · USD',EUR:'€ · EUR'}),
            'Записать расход',
          )),
          card('Расходы', table(['Статья','Сумма','Дата'], d.expenses.map(r=>[
            esc(r.title), (r.minor/100).toLocaleString('ru-RU',{minimumFractionDigits:2}) + ' ' + esc(r.currency), stamp(r.created),
          ]))),
        ),
        card(
          'Подтверждённые подписки',
          table(
            ['Магазин', 'Продукт', 'Начало', 'Окончание'],
            rows.map((r) => [esc(r.store), esc(r.product), stamp(r.created), stamp(r.expires)]),
          ),
        ),
        card(
          'Выдачи Premium',
          table(
            ['Аккаунт', 'Дней', 'Дата'],
            d.grants.map((r) => [esc(r.account), fmt(r.days), stamp(r.created)]),
          ),
        ),
      );
    if (section === 'notifications')
      return stack(
        card(
          'Настройки',
          form(
            '<div class="row">' +
              checkbox('popupEnabled', 'Окна в приложении', c.popupEnabled) +
              checkbox('streakEnabled', 'Напоминания', c.streakEnabled) +
              checkbox('pushEnabled', 'Push через Firebase', c.pushEnabled) +
              '</div>',
            'Сохранить',
            'settings',
          ),
        ),
        split(
          card(
            'Новое уведомление',
            form(
              input('title', 'Заголовок') +
                area('body', 'Текст', 'required maxlength="500"') +
                select('language', 'Язык', {
                  he: 'Иврит',
                  ru: 'Русский',
                  en: 'Английский',
                  '*': 'Все языки',
                }) +
                select('kind', 'Формат', {
                  news: 'Входящие',
                  popup: 'Окно',
                  banner: 'Баннер',
                  profile: 'Профиль',
                  paywall: 'Premium',
                }) +
                select('destination', 'Переход', {
                  none: 'Без перехода',
                  support: 'Поддержка',
                  premium: 'Premium',
                  feed: 'Лента',
                  topics: 'Темы',
                  tickets: 'Билеты',
                  settings: 'Настройки',
                }) +
                number('days', 'Длительность в днях', 7, 90),
              'Опубликовать в приложении',
            ),
          ),
          card(
            'Кампании',
            table(
              ['Заголовок', 'Показы / переходы', 'До', 'Действие'],
              rows.map((r) => [
                esc(JSON.parse(r.payload).title) + ' · ' + esc(r.language),
                fmt(r.views) + ' / ' + fmt(r.clicks),
                stamp(r.end_ms),
                r.end_ms > Date.now()
                  ? button('stop', 'Остановить', r.id) +
                    (r.sent
                      ? ' Push запрошен'
                      : d.fcm && c.pushEnabled
                        ? button('push', 'Отправить push', r.id)
                        : '')
                  : 'Завершена',
              ]),
            ),
          ),
        ),
      );
    if (section === 'diagnostics')
      return stack(
        card(
          'Подключения',
          '<div class="row">Google OAuth ' +
            moneyStatus(d.google) +
            ' Firebase ' +
            moneyStatus(d.fcm) +
            ' Workers AI ' +
            moneyStatus(d.ai) +
            button('check', 'Проверить FCM без рассылки') +
            '</div>',
        ),
        card(
          'Telegram · Логи ПДД Израиль',
          '<div class="row">' + moneyStatus(d.telegram.configured) +
            ' В очереди · ' + fmt(d.telegram.pending) + ' &nbsp; Ожидают повтора · ' +
            fmt(d.telegram.deferred) + '</div>',
        ),
        card(
          'Диагностика приложения',
          table(
            ['Время', 'Событие', 'Код', 'Устройство', 'Версия'],
            rows.map((r) => {
              const m = JSON.parse(r.data);
              const c = m.context || {};
              const phase = {background:'Фоновая загрузка',paywall:'Экран Premium',purchase:'При покупке'}[c.phase];
              const stage = {availability:'Доступность магазина',query:'Запрос тарифов'}[c.stage];
              const detail = [phase, stage, c.attempt && 'Попытка ' + c.attempt,
                c.returnedCount != null && 'Получено ' + c.returnedCount + ' из ' + (c.requestedCount ?? '—')]
                .filter(Boolean).join(' · ');
              const icon = {recovered:'🟢',warning:'🟡',error:'🔴'}[r.level];
              return [stamp(r.created), esc(icon + ' ' + r.title) + (detail ? '<br>' + esc(detail) : ''),
                esc([m.operation,m.code,m.provider].filter(Boolean).join(' · ')),
                esc([m.platform,m.os].filter(Boolean).join(' · ')), esc(m.appVersion)];
            }),
          ),
        ),
      );
  }
  async function load() {
    if (!csrf) return;
    const n = ++seq;
    const name = location.hash.slice(1).split('/')[0];
    const next = Object.hasOwn(sections, name) ? name : 'analytics';
    if (section !== next) {
      items = [];
      content.innerHTML = '<p class="muted">Загрузка…</p>';
    }
    section = next;
    if (section === 'analytics') $('.sidebar-menu').scrollLeft = 0;
    $('#ru').hash = ['support', 'reports', 'diagnostics'].includes(section) ? 'analytics' : section;
    $('h1.view-title, main h1').textContent =
      section === 'analytics' ? 'Аналитика продукта' : sections[section][0];
    document
      .querySelectorAll('.nav-item')
      .forEach((a) => a.classList.toggle('active', a.dataset.id === section));
    $('.periods').innerHTML =
      section === 'analytics'
        ? [1, 7, 30, 90]
            .map((n) => button('days', n === 1 ? 'Сегодня' : n + ' дней', n, n === days ? 'active' : ''))
            .join('')
        : '';
    $('.periods').hidden = section !== 'analytics';
    $('#error').hidden = true;
    $('.stamp').textContent = 'Загрузка…';
    const topic = location.hash.match(/^#support\/(\d{1,14})$/)?.[1];
    const params = new URLSearchParams(
      section === 'users' ? { q: search, offset } : section === 'support' ? (topic ? {topic} : { client }) : { days },
    );
    try {
      const data = await api(section + '?' + params);
      if (n !== seq) return;
      content.innerHTML = render(data);
      $('.stamp').textContent = 'Обновлено ' + stamp(Date.now()) + ' · Иерусалим';
      if ($('.chat')) $('.chat').scrollTop = $('.chat').scrollHeight;
    } catch (e) {
      if (n === seq) {
        error(e);
        $('.stamp').textContent = 'Ошибка загрузки';
      }
    }
  }
  async function post(data) {
    if (busy) return;
    busy = true;
    const route = section;
    try {
      await api(route, data);
      if (section === route) await load();
    } catch (e) {
      error(e);
    } finally {
      busy = false;
    }
  }
  content.onsubmit = (e) => {
    e.preventDefault();
    const f = e.target,
      body = Object.fromEntries(new FormData(f));
    if (f.dataset.action === 'search') {
      search = body.q;
      offset = 0;
      return load();
    }
    if (f.dataset.action === 'settings') body.action = 'settings';
    else if (section === 'notifications' && !confirm('Опубликовать уведомление в приложении Израиля?'))
      return;
    if (section === 'economy' && !confirm('Записать расход ' + body.amount + ' ' + body.currency + ' и отправить сумму в Telegram?')) return;
    if (section === 'support') body.client = client;
    post(body);
  };
  app.addEventListener('click', async (e) => {
    const b = e.target.closest('[data-op]');
    if (!b) return;
    const { op, value } = b.dataset;
    if (op === 'days') {
      days = Number(value);
      return load();
    }
    if (op === 'prev' || op === 'next') {
      offset = Math.max(0, offset + (op === 'prev' ? -50 : 50));
      return load();
    }
    if (op === 'edit') {
      const f = content.querySelector('form');
      for (const k of ['title', 'detail', 'id', 'state', 'updated']) f.elements[k].value = items[value][k];
      f.elements.title.focus();
      return;
    }
    if (op === 'grant') {
      const days = prompt('Сколько дней Premium добавить аккаунту ' + value + '?');
      if (days && confirm('Израиль · ' + value + ' · добавить ' + days + ' дн.?'))
        post({ days, account: value, grant: crypto.randomUUID() });
    }
    if (op === 'thread') {
      client = value;
      if (location.hash.startsWith('#support/')) history.replaceState(null, '', '#support');
      content.replaceChildren();
      return load();
    }
    if (op === 'close' && confirm('Закрыть диалог?')) post({ client, close: true });
    if (op === 'report') post({ id: value, done: !items.find((r) => r.id === value).done });
    if (op === 'promo')
      post({ toggle: true, code: value, enabled: !items.find((r) => r.code === value).enabled });
    if (op === 'stop' && confirm('Остановить показ?')) post({ action: 'stop', id: value });
    if (op === 'push') {
      const item = items.find((r) => r.id === value);
      if (
        confirm(
          'Отправить push подписчикам Израиля · ' +
            item.language +
            ' · ' +
            JSON.parse(item.payload).title +
            '?',
        )
      )
        post({ action: 'push', id: value, confirm: 'il' });
    }
    if (op === 'check') {
      try {
        await api('fcm-check', {});
        b.textContent = 'Проверка FCM пройдена';
      } catch (e) {
        error(e);
      }
    }
  });
  $('.refresh').onclick = load;
  function syncLoginLink() {
    const tab = location.hash.slice(1).split('/')[0];
    $('#sso').hash = Object.hasOwn(sections, tab) ? tab : 'analytics';
  }
  const query = new URLSearchParams(location.search);
  if (!location.hash && query.get('section') === 'diagnostics') location.hash = 'diagnostics';
  syncLoginLink();
  window.addEventListener('hashchange', () => { syncLoginLink(); load(); });
  const fromRussia = location.search === '?from=ru';
  const expired = query.get('switch') === 'expired';
  if (fromRussia || expired) {
    query.delete('switch');
    query.delete('from');
    history.replaceState(null, '', '/admin' + (query.size ? '?' + query : '') + location.hash);
  }
  api('session').then(open, () => {
    if (fromRussia) return location.replace($('#sso').href);
    locked();
    if (expired) $('#login-error').textContent = 'Время входа истекло. Повторите вход через Россию.';
  });
}
