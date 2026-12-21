export function isTestOrder(order) {
  if (!order) return false;
  if (order.verifiedPurchase && isTestOrder(order.verifiedPurchase)) return true;
  if (order.isTest === true || order.test === true || String(order.environment || '').toLowerCase() === 'sandbox') return true;
  // Старые собственные проверки не имели isTest. Цена 99 ₽, имя и способ
  // оплаты не являются признаками теста: это также обычные покупки клиентов.
  const email = String(order.email || order.accountEmail || '').trim().toLowerCase();
  return email === 'mojomaker.play@gmail.com';
}
