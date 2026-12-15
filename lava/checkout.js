'use strict';
(() => {
  const $ = id => document.getElementById(id);
  const show = (id, visible = true) => { $(id).hidden = !visible; };
  const set = (id, text) => { $(id).textContent = text; };
  const periods = {
    MONTHLY: ['1 месяц', 'каждый месяц', 1],
    PERIOD_90_DAYS: ['3 месяца', 'каждые 90 дней', 3],
    PERIOD_180_DAYS: ['6 месяцев', 'каждые 180 дней', 6],
  };
  const money = n => n.toLocaleString('ru-RU') + ' ₽';
  const date = s => new Date(s).toLocaleDateString('ru-RU', { day: 'numeric', month: 'long', year: 'numeric' }).replace(/\s*г\.$/, '');
  const random = () => Array.from(crypto.getRandomValues(new Uint8Array(32)), n => n.toString(16).padStart(2, '0')).join('');
  const providers = { google: 'Google', yandex: 'Яндекс', apple: 'Apple', telegram: 'Telegram' };
  const oauthKey = 'pdd_lava_oauth';
  let active, busy = false, timer, attempts = 0, googleLoaded = false, authRevision = 0;
  // Discard payment status, invoice and any other parameters before loading
  // third-party code. Only an authenticated server lookup can show success.
  const hash = location.hash;
  const source = new URLSearchParams(hash.slice(1));
  let expected;
  try {
    if (source.has('match') && /^[a-f0-9]{32}\.[a-f0-9]{64}$/.test(source.get('match'))) {
      sessionStorage.setItem('lava_match', JSON.stringify({
        at: Date.now(), match: source.get('match'), android: source.get('from') === 'android',
      }));
    }
    const saved = JSON.parse(sessionStorage.getItem('lava_match'));
    if (saved && Date.now() - saved.at < 3600000) expected = saved;
  } catch {
    if (source.has('match')) {
      set('intro', 'Разрешите хранение данных сайта и откройте оплату из приложения ещё раз.');
      return;
    }
  }
  history.replaceState(null, '', '/lava/');
  if (location.hostname === 'pdd-drive.ru') { location.replace('https://pdd-drive.app/lava/'); return; }
  function warn(message) { set('alert', message); show('alert', !!message); }
  function lock(value) {
    busy = value;
    document.querySelectorAll('button,input').forEach(el => { el.disabled = value; });
    $('pay').disabled = value || !$('consent').checked;
    $('google').disabled = value || !window.google?.accounts?.oauth2;
  }
  function screen(title, text, parts) {
    for (const id of ['account','hero','login','checkout','tg','pending','success','retry','once','manual','confirm']) show(id, parts.includes(id));
    set('title', title);
    set('intro', text);
    show('intro', !!text);
    warn('');
  }
  async function post(action, data = {}) {
    const response = await fetch('https://api.pdd-drive.app/api/lava/' + action, {
      method: 'POST', credentials: 'include', cache: 'no-store', redirect: 'error',
      headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ ...data, match: expected?.match }),
      signal: AbortSignal.timeout(25000),
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error);
    return result;
  }
  function select(plan) {
    $('consent').checked = false;
    set('pay', 'Оплатить ' + money(plan.amount));
    set('recurring', 'Согласен на автосписание ' + money(plan.amount) + ' ' + periods[plan.period][1] + ' до отмены.');
    lock(busy);
  }
  function plans(list) {
    $('plans').replaceChildren();
    const base = list.find(p => p.period === 'MONTHLY')?.amount;
    for (const p of list) {
      const label = document.createElement('label'), radio = document.createElement('input');
      label.className = 'option';
      radio.type = 'radio';
      radio.name = 'period';
      radio.value = p.period;
      radio.checked = p === list[0];
      radio.onchange = () => select(p);
      label.append(radio, periods[p.period][0]);
      const discount = Math.round(100 * (1 - p.amount / (base * periods[p.period][2])));
      if (discount > 0) {
        const saving = document.createElement('span');
        saving.className = 'saving';
        saving.textContent = '−' + discount + '%';
        label.append(saving);
      }
      const price = document.createElement('strong');
      price.textContent = money(p.amount);
      label.append(price);
      $('plans').append(label);
    }
    select(list[0]);
  }
  function render(result) {
    active = result;
    const { account, state, amount, period, expiresAt, renewing } = result;
    if (account && Object.hasOwn(providers, account.provider)) {
      $('provider').src = account.provider + '.svg';
      $('provider').alt = providers[account.provider];
      set('name', account.name || providers[account.provider]);
      set('address', account.email || providers[account.provider]);
    } else {
      set('name', ''); set('address', ''); $('email').value = '';
    }
    if (state === 'signed_out') {
      screen('Войдите в аккаунт', 'Выберите тот же способ входа и аккаунт, что в приложении ПДД.', ['hero','login','once']);
      loadGoogle();
    } else if (state === 'ready') {
      screen('Выберите срок', '', ['account','checkout','once']);
      if (result.failed) warn('Оплата не прошла. Можно попробовать ещё раз.');
      $('email').value = account.email && !account.email.endsWith('.local') ? account.email : '';
      plans(result.plans);
    } else if (state === 'paid') {
      const valid = Date.parse(expiresAt) > Date.now();
      screen(valid ? 'Премиум подключён' : 'Проверяем продление', valid
        ? 'Вернитесь в приложение ПДД Россия под этим же аккаунтом.'
        : 'Если деньги уже списали, не оплачивайте повторно.', ['account','hero','success', ...(valid ? [] : ['retry'])]);
      set('renewal', renewing
        ? (valid ? 'Следующее списание ' + date(expiresAt) + ' · ' : '') + money(amount) + ' ' + periods[period][1]
        : 'Автопродление отключено. Доступ до ' + date(expiresAt) + '.');
      show('stop', renewing);
      if (expected?.android) {
        $('open').href = 'ru.pdd.pddapp://premium';
        set('open', 'Вернуться в приложение');
      }
      set('remains', 'Отключить автопродление?' + (valid ? ' Доступ сохранится до ' + date(expiresAt) + '.' : ''));
    } else if (state === 'pending' || state === 'creating') {
      screen('Проверяем оплату', state === 'pending'
        ? 'Подписка на ' + periods[period][0] + ' за ' + money(amount) + ' с автопродлением. Если вы уже оплатили, дождитесь подтверждения.'
        : 'Уточняем, создался ли счёт. Не оплачивайте повторно.', ['account','retry', ...(result.paymentUrl ? ['pending'] : [])]);
      if (result.paymentUrl) $('continue').href = result.paymentUrl;
      if (attempts++ < 12 && !document.hidden) timer = setTimeout(() => run('status'), attempts < 6 ? 5000 : 15000);
    } else if (state === 'existing') {
      screen('Премиум уже есть', expiresAt ? 'Ваш доступ действует до ' + date(expiresAt) + '. Подписку можно оформить после этой даты.' : 'На этом аккаунте уже есть бессрочный доступ.', ['account','hero','manual']);
    } else if (state === 'mismatch') {
      screen('Другой аккаунт', 'Нажмите «Сменить» и войдите тем же способом и с той же учётной записью, что в приложении.', ['account']);
    } else if (state === 'missing') {
      screen('Проверьте аккаунт', 'Мы не нашли этот профиль ПДД. Откройте приложение и проверьте, как вы вошли в аккаунт.', ['account','retry']);
    } else {
      screen('Подписка пока недоступна', 'Разовая оплата через СБП работает без автопродления.', ['hero','once','retry','manual']);
    }
  }
  async function run(action = 'status', data = {}) {
    if (busy) return;
    clearTimeout(timer);
    lock(true);
    warn('');
    try {
      let result = await post(action, data);
      if (result.state === 'signed_in') {
        result = await post('status');
        if (result.state === 'signed_out') throw new Error('cookies');
      }
      render(result);
      if (action === 'create' && result.created && result.state === 'pending' && result.paymentUrl) {
        const url = new URL(result.paymentUrl);
        if (url.protocol === 'https:' && (url.hostname === 'lava.top' || url.hostname.endsWith('.lava.top'))) location.assign(url.href);
      } else if (action === 'cancel' && result.renewing !== false) {
        warn('Отключение не подтверждено. Проверьте подписку в Lava.top.');
        show('manual');
      }
    } catch (e) {
      if (action === 'login') render({ state: 'signed_out' });
      if (!active || action === 'status') screen('Проверим ещё раз', 'Не удалось получить статус подписки.', ['retry','manual', ...(active?.account ? ['account'] : [])]);
      if (action === 'cancel') {
        warn('Не удалось подтвердить отмену. Обновите статус или отключите автопродление в Lava.top.');
        show('manual');
      } else if (action === 'create') {
        show('checkout', false);
        warn(e.message === 'price_changed' ? 'Цена изменилась. Обновите тарифы перед оплатой.' : 'Не удалось открыть оплату. Проверьте статус перед новой попыткой.');
      } else if (action !== 'status') {
        warn(e.message === 'cookies' ? 'Разрешите cookie для сайта ПДД и войдите ещё раз.' : 'Не получилось. Попробуйте ещё раз.');
      }
      show('retry');
    } finally { lock(false); }
  }
  function redirect(provider) {
    const state = 'lava_' + random(), nonce = random();
    try { sessionStorage.setItem(oauthKey, JSON.stringify({ state, provider, nonce, at: Date.now() })); }
    catch { warn('Для входа разрешите хранение данных сайта в браузере.'); return; }
    const apple = provider === 'apple';
    const url = new URL(apple ? 'https://appleid.apple.com/auth/authorize' : 'https://oauth.yandex.ru/authorize');
    url.search = new URLSearchParams(apple ? {
      state, nonce, client_id: 'ru.pdd.pddapp.auth', response_type: 'code id_token', response_mode: 'form_post', scope: 'name email',
      redirect_uri: 'https://pdd-install-notifier.sergei-pdd.workers.dev/auth/apple/callback',
    } : {
      state, client_id: '94aa539db4634e44bf0b209d9a2205d2', response_type: 'token',
      redirect_uri: 'https://pdd-drive.app/app/yandex-auth.html?flow=redirect',
    });
    location.assign(url.href);
  }
  function finishRedirect() {
    try {
      const pending = JSON.parse(sessionStorage.getItem(oauthKey));
      sessionStorage.removeItem(oauthKey);
      const p = new URLSearchParams(decodeURIComponent(hash.slice('#pdd-oauth='.length)));
      const provider = p.get('provider');
      if (!pending || !/^lava_[a-f0-9]{64}$/.test(pending.state) || p.get('state') !== pending.state ||
          provider !== pending.provider || !['apple','yandex'].includes(provider) || !Number.isFinite(pending.at) ||
          pending.at > Date.now() || Date.now() - pending.at > 600000 || p.has('error')) throw new Error();
      const credential = p.get(provider === 'apple' ? 'id_token' : 'access_token');
      if (!credential) throw new Error();
      if (provider === 'apple') {
        const claims = JSON.parse(atob(credential.split('.')[1].replaceAll('-', '+').replaceAll('_', '/')));
        if (!pending.nonce || claims.nonce !== pending.nonce) throw new Error();
      }
      run('login', { provider, credential, authorizationCode: provider === 'apple' ? p.get('code') : undefined });
    } catch {
      render({ state: 'signed_out' });
      warn('Вход не завершён. Попробуйте ещё раз в этой вкладке.');
    }
  }
  function loadGoogle() {
    if (googleLoaded) return;
    googleLoaded = true;
    const script = document.createElement('script');
    script.src = 'https://accounts.google.com/gsi/client';
    script.onload = () => lock(busy);
    script.onerror = () => { $('google').disabled = true; googleLoaded = false; warn('Google недоступен. Обновите страницу или выберите другой способ.'); };
    document.head.append(script);
  }
  $('google').onclick = () => {
    const state = random(), version = ++authRevision;
    const error = () => { if (version === authRevision) warn('Вход через Google не завершён.'); };
    window.google.accounts.oauth2.initTokenClient({
      client_id: '513938972930-a7sh1di6odgf77ijltu31lvpuhijcis1.apps.googleusercontent.com',
      scope: 'openid email profile', include_granted_scopes: false, state, prompt: 'select_account',
      callback: result => {
        if (version !== authRevision || active?.state !== 'signed_out') return;
        if (result.state !== state || !result.access_token) return error();
        run('login', { provider: 'google', credential: result.access_token });
      }, error_callback: error,
    }).requestAccessToken();
  };
  $('telegram').onclick = async () => {
    const version = ++authRevision;
    lock(true);
    try {
      const { botUrl, nonce, verifier } = await post('telegram/request');
      if (!botUrl?.startsWith('https://t.me/')) throw new Error();
      lock(false);
      $('bot').href = botUrl;
      screen('Подтвердите вход', 'Откройте Telegram, нажмите «Запустить» в боте ПДД и вернитесь сюда.', ['tg']);
      for (let i = 0; i < 110; i++) {
        await new Promise(resolve => setTimeout(resolve, 2300));
        if (version !== authRevision) return;
        const result = await post('telegram/check', { nonce, verifier });
        if (version !== authRevision) return;
        if (result.state === 'signed_in') { await run('status'); return; }
        if (result.state !== 'waiting') break;
      }
      throw new Error();
    } catch {
      if (version !== authRevision) return;
      lock(false);
      render({ state: 'signed_out' });
      warn('Не удалось подтвердить вход. Попробуйте ещё раз.');
    }
  };
  $('back').onclick = () => { authRevision++; render({ state: 'signed_out' }); };
  $('apple').onclick = () => redirect('apple');
  $('yandex').onclick = () => redirect('yandex');
  $('logout').onclick = () => { authRevision++; run('logout'); };
  $('retry').onclick = () => { attempts = 0; run('status'); };
  $('checkout').onsubmit = event => {
    event.preventDefault();
    const plan = active.plans.find(p => p.period === $('plans').querySelector(':checked')?.value);
    if (plan && $('consent').checked) run('create', { ...plan, email: $('email').value.trim(), consent: true, session: active.session });
  };
  $('consent').onchange = () => lock(busy);
  $('stop').onclick = () => { show('stop', false); show('confirm'); $('cancel').focus(); };
  $('keep').onclick = () => { show('confirm', false); show('stop'); $('stop').focus(); };
  $('cancel').onclick = () => run('cancel', { session: active.session, reference: active.reference });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) clearTimeout(timer);
    else if (['pending','creating'].includes(active?.state)) run('status');
  });
  window.addEventListener('pageshow', event => { if (event.persisted) run('status'); });
  if (hash.startsWith('#pdd-oauth=')) finishRedirect(); else run('status');
})();
