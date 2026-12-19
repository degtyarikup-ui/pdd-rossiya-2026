const avatarUrl = 'https://raw.githubusercontent.com/degtyarikup-ui/pdd-rossiya-2026/main/global/apps/israel/web/icons/Icon-512.png';

export async function setTelegramAvatar(env) {
  let c;
  try { c = JSON.parse(env.IL_TELEGRAM || ''); } catch { throw new Error('telegram_unconfigured'); }
  if (!/^-100\d+$/.test(String(c?.chat)) || !/^\d{6,}:[\w-]{30,}$/.test(c?.token || '')) {
    throw new Error('telegram_unconfigured');
  }
  const image = await fetch(avatarUrl, { signal: AbortSignal.timeout(10000) });
  if (!image.ok) throw new Error('telegram_avatar_failed');
  const bytes = await image.arrayBuffer();
  if (bytes.byteLength < 1000 || bytes.byteLength > 600000) throw new Error('telegram_avatar_failed');
  const form = new FormData();
  form.append('chat_id', String(c.chat));
  form.append('photo', new Blob([bytes], { type: 'image/png' }), 'pdd-israel-avatar.png');
  const response = await fetch('https://api.telegram.org/bot' + c.token + '/setChatPhoto', {
    method: 'POST', body: form, redirect: 'manual', signal: AbortSignal.timeout(10000),
  });
  let data;
  try { data = await response.json(); } catch { data = null; }
  if (!response.ok || !data?.ok) throw new Error('telegram_avatar_failed');
  return { ok: true };
}
