'use strict';
(() => {
  const $ = id => document.getElementById(id);
  const show = (id, visible = true) => { $(id).hidden = !visible; };
  const set = (id, text) => { $(id).textContent = text; };
  const periods = {
    MONTHLY: ['1 месяц', 'в месяц', 1],
    PERIOD_90_DAYS: ['3 месяца', 'каждые 90 дней', 3],
    PERIOD_180_DAYS: ['6 месяцев', 'каждые 180 дней', 6],
  };
  const money = n => n.toLocaleString('ru-RU') + '\u00a0₽';
  const date = s => new Date(s).toLocaleDateString('ru-RU', { day: 'numeric', month: 'long', year: 'numeric' }).replace(/\s*г\.$/, '');
  const random = () => Array.from(crypto.getRandomValues(new Uint8Array(32)), n => n.toString(16).padStart(2, '0')).join('');
  const providers = { google: 'Google', yandex: 'Яндекс', apple: 'Apple', telegram: 'Telegram' };
  const oauthKey = 'pdd_lava_oauth';
  let active, draft, busy = false, timer, attempts = 0, googleLoaded = false, authRevision = 0;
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
      show('login', false);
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
    $('google').disabled = value || !window.google?.accounts?.oauth2;
  }
  function screen(title, text, parts) {
    for (const id of ['account','hero','login','checkout','tg','pending','success','retry','manual','confirm']) show(id, parts.includes(id));
    set('title', title);
    set('intro', text);
    show('intro', !!text);
    warn('');
    set('retry', 'Повторить');
  }
  // A hint for this tab only. Never store an identity or use it as proof of login.
  function rememberLogin(enabled) {
    try {
      if (enabled) sessionStorage.setItem('lava_until', String(Date.now() + 3600000));
      else sessionStorage.removeItem('lava_until');
    } catch { /* The server cookie remains authoritative. */ }
  }
  function paymentInProgress(pending) {
    try {
      if (pending === true) sessionStorage.setItem('lava_pending', '1');
      if (pending === false) sessionStorage.removeItem('lava_pending');
      return sessionStorage.getItem('lava_pending') === '1';
    } catch { return false; }
  }
  function hasLoginHint() {
    try { return Number(sessionStorage.getItem('lava_until')) > Date.now(); }
    catch { return false; }
  }
  async function post(action, data = {}, signal) {
    // Only retry reads. A new invoice, cancellation or OAuth exchange must
    // never be repeated automatically after an ambiguous response.
    const retries = action === 'status' ? 1 : 0;
    for (let attempt = 0; ; attempt++) {
      const request = new AbortController();
      const abort = () => request.abort();
      signal?.addEventListener('abort', abort);
      const timeout = setTimeout(abort, action === 'status' ? (attempt ? 16000 : 8000) : action === 'create' ? 40000 : 25000);
      try {
        const response = await fetch('https://api.pdd-drive.app/api/lava/' + action, {
          method: 'POST', credentials: 'include', cache: 'no-store', redirect: 'error',
          headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ ...data, match: expected?.match }),
          signal: request.signal,
        });
        if (!response.ok) {
          const body = await response.json().catch(() => ({}));
          throw Object.assign(new Error(body.error || 'request_failed'), { status: response.status });
        }
        return await response.json();
      } catch (error) {
        if (signal?.aborted || attempt >= retries || (error.status && error.status < 500)) throw error;
      } finally {
        clearTimeout(timeout);
        signal?.removeEventListener('abort', abort);
      }
    }
  }
  function select(plan) {
    set('pay', 'Подписаться за ' + money(plan.amount) + ' ' + periods[plan.period][1]);
    warn('');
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
  function restoreChoice(result, data) {
    if (!data || result.state !== 'ready' || result.session !== data.session) return;
    $('email').value = data.email;
    const chosen = result.plans.find(p => p.period === data.period);
    if (chosen) {
      $('plans').querySelector('input[value="' + chosen.period + '"]').checked = true;
      select(chosen);
    }
  }
  function render(result) {
    const previous = draft;
    active = result;
    const { account, state, amount, period, expiresAt, renewing } = result;
    if (state === 'pending') paymentInProgress(true);
    if (state !== 'creating' || result.session !== draft?.session) draft = undefined;
    if (['signed_out','ready','paid','existing'].includes(state)) paymentInProgress(false);
    if (account && Object.hasOwn(providers, account.provider)) {
      $('provider').src = account.provider + '.svg';
      $('provider').alt = providers[account.provider];
      set('name', account.name || providers[account.provider]);
      set('address', account.email || providers[account.provider]);
    } else {
      set('name', ''); set('address', ''); $('email').value = '';
    }
    if (state === 'signed_out') {
      rememberLogin(false);
      screen('Войдите в аккаунт', 'Выберите тот же способ входа и аккаунт, что в приложении ПДД.', ['hero','login']);
      loadGoogle();
    } else if (state === 'ready') {
      screen('Выберите срок', '', ['account','checkout']);
      if (result.failed) warn('Оплата не прошла. Можно попробовать ещё раз.');
      $('email').value = account.email && !account.email.endsWith('.local') ? account.email : '';
      plans(result.plans);
      restoreChoice(result, previous);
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
    } else if (state === 'creating') {
      paymentInProgress(false);
      screen('Не удалось открыть оплату', 'Ссылка от Lava.top пока недоступна. Через несколько секунд вы снова сможете выбрать тариф.', ['account']);
      timer = setTimeout(() => run('status'), Math.min(60000, Math.max(1000, result.retryAfterMs || 10000)) + 200);
    } else if (state === 'pending') {
      screen(result.paymentUrl ? 'Счёт на оплату' : 'Ждём подтверждения',
        result.paymentUrl ? 'Подписка на ' + periods[period][0] + ' за ' + money(amount) + ' с автопродлением. Если вы уже оплатили, дождитесь подтверждения.'
          : 'Lava.top обрабатывает платёж. Мы обновим статус автоматически.', ['account','retry', ...(result.paymentUrl ? ['pending'] : [])]);
      set('retry', 'Проверить оплату');
      if (result.paymentUrl) $('continue').href = result.paymentUrl;
      if (attempts++ < 12 && !document.hidden) timer = setTimeout(() => run('status'), attempts < 6 ? 5000 : 15000);
    } else if (state === 'existing') {
      screen('Премиум уже есть', expiresAt ? 'Ваш доступ действует до ' + date(expiresAt) + '. Подписку можно оформить после этой даты.' : 'На этом аккаунте уже есть бессрочный доступ.', ['account','hero','manual']);
    } else if (state === 'mismatch') {
      screen('Другой аккаунт', 'Нажмите «Сменить» и войдите тем же способом и с той же учётной записью, что в приложении.', ['account']);
    } else if (state === 'missing') {
      screen('Проверьте аккаунт', 'Мы не нашли этот профиль ПДД. Откройте приложение и проверьте, как вы вошли в аккаунт.', ['account','retry']);
    } else {
      screen('Подписка пока недоступна', 'Попробуйте оформить подписку позже.', ['hero','retry','manual']);
    }
  }
  let restoring;
  function stopRestore() {
    restoring?.abort();
    restoring = null;
  }
  function start() {
    stopRestore();
    const resume = hasLoginHint();
    if (resume && paymentInProgress()) {
      active = { state: 'pending' };
      screen('Возвращаемся с оплаты…', '', ['hero']);
      run('status');
      return;
    }
    // HTML already contains the login controls. A first visit makes no API
    // request. Returning buyers may start a different login at any moment.
    active = { state: 'signed_out' };
    screen('Войдите в аккаунт', 'Выберите тот же способ входа и аккаунт, что в приложении ПДД.', ['hero','login']);
    loadGoogle();
    lock(false);
    if (!resume) return;
    const controller = new AbortController();
    restoring = controller;
    post('status', {}, controller.signal).then(result => {
      if (!controller.signal.aborted) render(result);
    }).catch(() => {
      if (controller.signal.aborted) return;
      set('retry', 'Восстановить вход');
      show('retry');
    });
  }
  function openPayment(result, data) {
    // Only the current button press can navigate. Returning from Lava or
    // finding another tab's invoice must not send the buyer back there.
    if (result.state !== 'pending' || (!result.created && !result.resume) ||
        result.session !== data.session || result.period !== data.period || result.amount !== data.amount) return false;
    const url = new URL(result.paymentUrl);
    if (url.protocol !== 'https:' || url.username || url.password || url.port ||
        !(url.hostname === 'lava.top' || url.hostname.endsWith('.lava.top'))) throw new Error('invalid_url');
    draft = undefined;
    active = result;
    paymentInProgress(true);
    screen('Открываем оплату…', '', ['account','pending']);
    $('continue').href = url.href;
    location.assign(url.href);
    return true;
  }
  async function recoverCheckout(error, data) {
    // Only a status read can recover a lost creation response. Never create
    // another invoice automatically, or copy a receipt email across accounts.
    if (['invalid_consent', 'invoice_rejected', 'buyer_email'].includes(error.message)) {
      paymentInProgress(false);
      draft = undefined;
      screen('Выберите срок', '', ['account','checkout']);
      if (error.message === 'invoice_rejected') {
        warn('Lava.top отклонила запрос на оплату. Попробуйте позже или обратитесь в поддержку.');
      } else {
        warn('Проверьте адрес почты для чека.');
        $('email').disabled = false;
        $('email').focus();
      }
      return;
    }
    screen('Открываем оплату…', '', ['account']);
    try {
      const result = await post('status', { attempt: data.attempt });
      if (openPayment(result, data)) return;
      render(result);
      if (result.state !== 'ready' || result.session !== data.session) return;
      warn(error.message === 'price_changed' ? 'Тарифы обновились. Проверьте стоимость перед оплатой.'
        : error.status === 429 ? 'Слишком много попыток. Попробуйте через несколько минут.'
        : 'Не удалось открыть оплату. Попробуйте ещё раз чуть позже.');
    } catch {
      screen('Не удалось открыть оплату', 'Проверьте соединение. Мы попробуем найти ссылку на ваш счёт.', ['account','retry']);
      set('retry', 'Найти счёт');
    }
  }
  async function run(action = 'status', data = {}) {
    if (busy) return;
    stopRestore();
    clearTimeout(timer);
    lock(true);
    warn('');
    if (action === 'create') {
      draft = data;
      screen('Открываем оплату…', '', ['account']);
    }
    if (action === 'login') screen('Входим в аккаунт…', '', ['hero']);
    let signedIn = false;
    try {
      let result = await post(action, data);
      if (result.state === 'signed_in') {
        signedIn = true;
        rememberLogin(true);
        screen('Открываем Премиум…', '', ['hero']);
        result = await post('status');
        if (result.state === 'signed_out') throw new Error('cookies');
      }
      if (action === 'create' && openPayment(result, data)) return;
      render(result);
      if (action === 'cancel' && result.renewing !== false) {
        warn('Отключение не подтверждено. Проверьте подписку в Lava.top.');
        show('manual');
      }
    } catch (e) {
      if (action === 'login' && (!signedIn || e.message === 'cookies')) {
        render({ state: 'signed_out' });
        warn(e.message === 'cookies' ? 'Разрешите cookie для сайта ПДД и войдите ещё раз.' : 'Не удалось войти. Попробуйте ещё раз.');
        return;
      }
      if (signedIn || action === 'status') {
        const paying = paymentInProgress() || ['pending','paid'].includes(active?.state);
        screen(paying ? 'Нет ответа об оплате' : 'Не удалось открыть Премиум',
          paying ? 'Если деньги уже списали, не оплачивайте повторно.' : 'Проверьте соединение и попробуйте ещё раз.',
          ['retry', ...(paying ? ['manual'] : []), ...(active?.account ? ['account'] : [])]);
        return;
      }
      if (action === 'cancel') {
        warn('Не удалось подтвердить отмену. Обновите статус или отключите автопродление в Lava.top.');
        show('manual');
      } else if (action === 'create') {
        await recoverCheckout(e, data);
        return;
      } else {
        warn('Не получилось. Попробуйте ещё раз.');
      }
      show('retry');
    } finally { lock(false); }
  }
  function redirect(provider) {
    stopRestore();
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
    script.onerror = () => { $('google').disabled = true; googleLoaded = false; if (!$('login').hidden) warn('Google недоступен. Обновите страницу или выберите другой способ.'); };
    document.head.append(script);
  }
  $('google').onclick = () => {
    stopRestore();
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
    stopRestore();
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
        if (result.state === 'signed_in') { rememberLogin(true); await run('status'); return; }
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
    // The selected price and billing interval are on the submit button.
    if (plan && !busy && event.submitter === $('pay')) run('create', { ...plan, attempt: random(), email: $('email').value.trim(), consent: true, session: active.session });
  };
  $('email').oninput = () => warn('');
  $('stop').onclick = () => { show('stop', false); show('confirm'); $('cancel').focus(); };
  $('keep').onclick = () => { show('confirm', false); show('stop'); $('stop').focus(); };
  $('cancel').onclick = () => run('cancel', { session: active.session, reference: active.reference });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) clearTimeout(timer);
    else if (['pending','creating'].includes(active?.state)) run('status');
  });
  window.addEventListener('pageshow', event => { if (event.persisted) { clearTimeout(timer); start(); } });
  if (hash.startsWith('#pdd-oauth=')) finishRedirect(); else start();
})();
