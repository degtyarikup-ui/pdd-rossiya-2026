// Shared by the admin history and Telegram, including events from older builds.
export function diagnosticStatus({category, operation, code}) {
  if (category === 'auth' && operation === 'auth.recovered')
    return {level:'recovered', title:'Вход восстановлен'};
  if (category === 'purchase' && operation === 'iap.products')
    return {level:'warning', title:code === 'products_incomplete'
      ? 'Загрузились не все тарифы' : 'Не удалось загрузить тарифы', limitRepeats:true};
  if (category === 'auth' && operation === 'auth.provider' && code === 'apple_unknown')
    return {level:'error', title:'Не удалось войти через Apple', limitRepeats:true};
  const titles = {auth:'Ошибка входа',purchase:'Ошибка покупки',app:'Сбой приложения',server:'Сбой сервера'};
  return {level:'error', title:Object.hasOwn(titles,category) ? titles[category] : 'Диагностика'};
}

// Accept only the bounded technical fields sent by DiagnosticContext.
export function productContext(input) {
  const result = {};
  if (['background','paywall','purchase'].includes(input?.phase)) result.phase = input.phase;
  if (['availability','query'].includes(input?.stage)) result.stage = input.stage;
  for (const key of ['attempt','requestedCount','returnedCount','missingCount']) {
    const n = input?.[key];
    if (Number.isInteger(n) && n >= 0 && n <= 100) result[key] = n;
  }
  return Object.keys(result).length ? result : undefined;
}
