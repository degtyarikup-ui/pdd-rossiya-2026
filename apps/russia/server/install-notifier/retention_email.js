// Transactional email. Keep the actions usable with images or embedded CSS disabled.
const web = 'https://pdd-drive.app/app/';
const ios = 'https://apps.apple.com/ru/app/id6792369533';
const android = 'https://play.google.com/store/apps/details?id=ru.pdd.pdd_app';
const policy = 'https://pdd-drive.app/delete-account.html';

export function retentionEmail(provider) {
  if (!['Google', 'Яндекс', 'Apple'].includes(provider)) throw new Error('Unknown sign-in method');
  const subject = 'Как сохранить аккаунт в «ПДД Россия»';
  const intro = 'Вы давно не заходили в приложение. Через 30 дней мы можем удалить ваш аккаунт вместе с сохранённым прогрессом.';
  const action = 'Войдите в тот же аккаунт через ' + provider + ' в приложении или на сайте. Если вы уже вошли, достаточно открыть приложение при подключении к интернету и дождаться синхронизации.';
  const text = [intro, action, 'Открыть веб-версию: ' + web, 'App Store: ' + ios, 'Google Play: ' + android,
    'Если вы больше не пользуетесь сервисом, ничего делать не нужно.', 'Условия удаления аккаунта: ' + policy].join('\n\n');
  const store = (url, label) => `<td width="49%" align="center" bgcolor="#eff5ff" style="border-radius:12px"><a href="${url}" style="display:block;padding:14px 0;color:#0759c8;text-decoration:none;font-size:15px;font-weight:bold">${label}</a></td>`;
  const html = `<!doctype html>
<html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${subject}</title><style>
@media only screen and (max-width:480px){.outer{padding:12px 8px!important}.pad{padding-left:21px!important;padding-right:21px!important}.title{font-size:28px!important;line-height:32px!important}.logo{width:74px!important;height:74px!important}.hero{padding-top:25px!important;padding-bottom:25px!important}}
</style></head>
<body style="margin:0;background:#eff3f9;color:#172742;font-family:Arial,Helvetica,sans-serif">
<div style="display:none;max-height:0;overflow:hidden;opacity:0">У вас есть 30 дней. Чтобы сохранить прогресс, войдите через ${provider}.</div>
<table role="presentation" width="100%" cellspacing="0" cellpadding="0" bgcolor="#eff3f9"><tr><td class="outer" align="center" style="padding:32px 12px">
<table role="presentation" width="100%" cellspacing="0" cellpadding="0" bgcolor="#ffffff" style="max-width:560px;border-radius:24px;font-family:Arial,Helvetica,sans-serif">
<tr><td bgcolor="#0965e6" class="pad hero" style="padding:32px 36px;border-radius:24px 24px 0 0;background-color:#0965e6;background-image:linear-gradient(115deg,#104ed0,#057afa)">
<table role="presentation" width="100%" cellspacing="0" cellpadding="0"><tr>
<td valign="middle" style="color:#fff;padding-right:12px">
<div style="font-size:14px;line-height:20px;font-weight:bold;letter-spacing:1.4px;color:#e1f1ff">ПДД РОССИЯ</div>
<h1 class="title" style="margin:9px 0 0;font-size:35px;line-height:39px;letter-spacing:-1px;color:#fff">Сохраните<br>свой прогресс</h1></td>
<td align="right" valign="middle"><a href="${web}"><img class="logo" src="https://pdd-drive.app/assets/icon-192.png" width="104" height="104" alt="ПДД" style="display:block;border:0;border-radius:23%;color:#fff"></a></td>
</tr></table></td></tr>
<tr><td class="pad" style="padding:30px 36px 28px;color:#172742;font-size:17px;line-height:26px">
<p style="margin:0 0 22px">${intro.replace('Через 30 дней','<strong>Через 30 дней</strong>')}</p>
<h2 style="font-size:20px;line-height:26px;margin:0 0 7px">Как сохранить аккаунт</h2>
<p style="margin:0 0 23px">${action.replace('через ' + provider, '<strong>через ' + provider + '</strong>')}</p>
<table role="presentation" width="100%" cellspacing="0" cellpadding="0"><tr><td align="center" bgcolor="#0668e6" style="border-radius:14px">
<a href="${web}" style="display:block;color:#fff;text-decoration:none;font-weight:bold;font-size:17px;line-height:22px;padding:16px 8px">Открыть веб-версию</a></td></tr></table>
<p style="text-align:center;color:#53647c;font-size:14px;line-height:20px;margin:22px 0 12px">Скачать приложение на телефон</p>
<table role="presentation" width="100%" cellspacing="0" cellpadding="0"><tr>${store(ios, 'App Store')}<td width="2%"></td>${store(android, 'Google Play')}</tr></table>
<p style="margin:25px 0 0;padding-top:20px;border-top:1px solid #e4eaf2;color:#53647c;font-size:14px;line-height:21px">Если вы больше не пользуетесь сервисом, ничего делать не нужно.</p>
<a href="${policy}" style="color:#0759c8;font-size:14px;line-height:22px;text-decoration:underline">Условия удаления аккаунта</a>
</td></tr></table></td></tr></table></body></html>`;
  return { subject, text, html };
}
