// Public pages for the Israeli application only. No user data or external scripts.
const email = 'degtyarik.up@gmail.com';
const pages = ['/', '/privacy', '/terms', '/support', '/delete-account', '/sources'];
const copy = {
  he: [
    ['דרייב – תיאוריה לנהיגה בישראל', 'תרגול למבחן התיאוריה בעברית, ברוסית ובאנגלית. אפשר לתרגל לפי נושא, לפתור שאלונים ולחזור לשאלות שבהן טעיתם.',
      'דרייב הוא יישומון עצמאי של Siarhei Dziahtsiaryk. אין לו קשר רשמי למשרד התחבורה או לממשלת ישראל.'],
    ['מדיניות פרטיות',
      'אפשר לתרגל כאורחים. ההתקדמות וההעדפות נשמרות במכשיר. לצורך הפעלת השירות, אבטחה ושיפור האפליקציה אנו מעבדים מזהה התקנה מגובב, גרסה, שפה, מערכת הפעלה, אירועי שימוש, תגובות להתראות ותקלות. כתובת הרשת משמשת גם להגבלת בקשות.',
      'כניסה באמצעות Google או Apple מאפשרת לשמור בפרופיל שם, כתובת דוא״ל אם נמסרה, מזהה חשבון, התקדמות, הישגים ונתוני הפניות. השם, הדירוג והניקוד עשויים להופיע בטבלת הדירוג למשתתפים אחרים.',
      'פניות לתמיכה, תמונות שמצרפים ודיווחים על שאלות נשלחים לצוות לצורך טיפול. בפנייה למורה החכם, השאלה, האיור המצורף לשאלה אם קיים, אפשרויות התשובה, ההודעה והקשר קצר מהשיחה מעובדים ב־Cloudflare Workers AI. אין לכלול מידע אישי או סודי.',
      'התראות טכניות, נתונים מצטברים ומספרי פניות נשלחים לקבוצת Telegram פרטית של התמיכה. תוכן הפניות והתמונות אינם נשלחים לקבוצה.',
      'Cloudflare מספקת אחסון ועיבוד. שירותי Google Firebase ו־Apple משתמשים במזהים ובאסימונים למשלוח התראות. אפשר לבטל התראות בהגדרות המכשיר. עיבוד המידע עשוי להתבצע במדינות אחרות. איננו מוכרים מידע אישי או משתמשים בו לפרסום ממוקד.',
      'החיבור מוצפן. תוקף ההתחברות הוא עד 30 יום. אירועים ומוני שימוש במורה החכם נמחקים במחזור ניקוי לאחר 90 יום. נתוני החשבון נשמרים עד למחיקתו. רשומות התקנה, פניות אורח ודיווחי שגיאות שאינם מקושרים לחשבון נשמרים בנפרד ללא מועד מחיקה קבוע. לבקשת עיון, תיקון או מחיקה אפשר לפנות אלינו.'],
    ['תנאי שימוש', 'האפליקציה מיועדת ללימוד עצמי. אין בה רישום למבחן, הנפקת רישיון או הבטחה לעבור את הבחינה. יש לבדוק את הכללים במקורות הרשמיים. התשובות של המורה החכם עלולות להיות שגויות.',
      'יש להשתמש בשירות באופן חוקי, לא לשלוח מידע של אחרים ללא רשות ולא להשתמש באפליקציה בזמן נהיגה. התרגול זמין ללא תשלום בגרסה זו. השימוש במורה החכם מוגבל במכסה יומית.'],
    ['תמיכה', 'בתפריט הפרופיל אפשר לפתוח שיחה עם התמיכה. אפשר גם לפנות בדוא״ל ולציין את שפת הלימוד, מספר השאלה, גרסת האפליקציה וסוג המכשיר. אין לשלוח סיסמאות, קודי אימות או מסמכים מזהים.'],
    ['מחיקת חשבון ונתונים', 'באפליקציה פותחים את הפרופיל, לוחצים על השם, בוחרים ״מחיקת החשבון והנתונים״ ומאשרים.',
      'גם ללא האפליקציה אפשר לבקש מחיקה בדוא״ל. יש לציין את כתובת החשבון ואת ספק הכניסה. נוודא את הבעלות לפני המחיקה. אין לשלוח סיסמה או קוד אימות.',
      'המחיקה מסירה את הפרופיל, ההתקדמות המסונכרנת, ההתחברויות, הדירוג והודעות התמיכה המקושרות, כולל קבצים מצורפים. רשומות למניעת ניצול חוזר של הטבות ונתונים שאינם מקושרים לחשבון עשויים להישאר כמפורט במדיניות הפרטיות. להסרת מידע מקומי יש למחוק את נתוני האפליקציה מהמכשיר.'],
    ['מקורות השאלות', 'משרד התחבורה והבטיחות בדרכים, ישראל. קבצי השאלות באתר data.gov.il מסומנים ברישיון CC BY. עברית מ־05.12.2021, רוסית ואנגלית מ־15.07.2019. הקבצים הומרו, עיצוב הטקסט וסדר התשובות הותאמו וחלק מהשאלות הושמטו. איורי המאגר מופצים ברשות נפרדת.',
      'ייתכנו הבדלים בין חומר התרגול למבחן העדכני. האפליקציה עצמאית ואינה מייצגת את משרד התחבורה.', 'המאגר באתר משרד התחבורה'],
  ],
  ru: [
    ['ПДД Израиль — Drive', 'Подготовка к экзамену по теории вождения на иврите, русском и английском. Выберите тему, решите билет и вернитесь к вопросам, в которых ошиблись.', 'Независимое приложение Siarhei Dziahtsiaryk. Мы не представляем правительство или Министерство транспорта Израиля.'],
    ['Политика конфиденциальности', 'Учиться можно без входа. Прогресс и настройки хранятся на устройстве. Для работы сервиса, защиты и улучшения приложения мы обрабатываем хеш идентификатора установки, версию, язык, платформу, события использования, взаимодействия с уведомлениями и диагностику. Сетевой адрес используется для ограничения частоты запросов.',
      'При входе через Google или Apple мы сохраняем идентификатор профиля, переданные имя и почту, прогресс, достижения и данные приглашений. Участники рейтинга могут видеть имя, место и баллы.',
      'Сообщения, приложенные фото и замечания к вопросам получает команда поддержки. При обращении к ИИ в Cloudflare Workers AI передаются вопрос, его иллюстрация при наличии, варианты ответа, сообщение и недавние реплики. Не включайте в запрос личные и секретные сведения.',
      'В закрытую группу поддержки в Telegram поступают технические оповещения, сводные показатели и номера обращений. Текст обращений и фотографии туда не отправляются.',
      'Сервер и хранилище работают на Cloudflare. Google Firebase и Apple обрабатывают идентификаторы и токены для уведомлений. Их можно отключить на устройстве. Данные могут обрабатываться за рубежом. Мы не продаём персональные данные и не используем их для таргетированной рекламы.',
      'Соединение зашифровано. Сессия действует до 30 дней. Плановая очистка удаляет события и счётчики ИИ старше 90 дней. Профиль хранится до удаления аккаунта. Записи установок, гостевые чаты и отдельные сообщения об ошибках не привязаны к аккаунту и не имеют фиксированного срока удаления. Для доступа, исправления или удаления данных напишите нам.'],
    ['Условия использования', 'Приложение предназначено для самостоятельной подготовки. Оно не регистрирует на экзамен, не выдаёт права и не гарантирует сдачу. Сверяйте правила с официальными источниками. ИИ может ошибаться.', 'Соблюдайте закон, не передавайте чужие данные без разрешения и не пользуйтесь приложением за рулём. В этой версии занятия бесплатны. На обращения к ИИ действует дневной лимит.'],
    ['Поддержка', 'Откройте чат поддержки в профиле или напишите по электронной почте. Укажите язык, номер вопроса, версию приложения и модель устройства. Не отправляйте пароли, коды подтверждения и документы.'],
    ['Удаление аккаунта и данных', 'В приложении откройте профиль, нажмите на своё имя, выберите удаление аккаунта и данных и подтвердите действие.',
      'Без приложения можно отправить запрос на почту. Укажите адрес аккаунта и способ входа. Перед удалением мы проверим принадлежность профиля. Никогда не присылайте пароль или код входа.',
      'Удаляются профиль, синхронизированный прогресс, сессии, места в рейтинге и связанная с аккаунтом переписка с поддержкой вместе с вложениями. Могут остаться записи для предотвращения повторного получения бонусов и сведения без привязки к аккаунту, перечисленные в политике. Для удаления локальной копии очистите данные приложения на устройстве.'],
    ['Источники вопросов', 'Министерство транспорта и безопасности дорожного движения Израиля. Файлы вопросов data.gov.il отмечены лицензией CC BY. Иврит от 05.12.2021, русский и английский от 15.07.2019. Мы преобразовали формат, упорядочили ответы, нормализовали текст и исключили часть вопросов. Иллюстрации распространяются с отдельного разрешения.', 'Тренировочные материалы могут отличаться от действующего экзамена. Приложение независимое и не представляет Министерство транспорта.', 'Банк вопросов на сайте Министерства транспорта'],
  ],
  en: [
    ['Drive — Israel Theory', 'Study Israeli driving theory in Hebrew, Russian or English. Practise a topic, try a mock test and revisit your mistakes.', 'An independent app by Siarhei Dziahtsiaryk. We do not represent the Israeli government or Ministry of Transport.'],
    ['Privacy policy', 'Study as a guest with progress and preferences stored on your device. We process a hashed installation ID, version, language, platform, usage events, notification interactions and diagnostics to operate, protect and improve the app. Network addresses help limit requests.',
      'Signing in with Google or Apple saves your account ID, name and email if supplied, progress, achievements and referral details. Other participants may see your name, position and score on the leaderboard.',
      'Support staff receive your messages, attached photos and question reports. When you use the AI tutor, Cloudflare Workers AI processes the question, its illustration if present, answer choices, your message and recent conversation context. Omit confidential and personal information.',
      'A private Telegram group for support receives technical alerts, aggregate counts and ticket numbers. Your message text and photos are not sent to that group.',
      'Cloudflare provides processing and storage. Google Firebase and Apple process identifiers and tokens for notifications, which you may disable on your device. Processing may occur abroad. We do not sell personal information or use it for targeted advertising.',
      'Connections are encrypted. Sessions last up to 30 days. Scheduled cleanup removes events and AI usage counters older than 90 days. Profiles remain until account deletion. Separate installation records, guest chats and question reports have no fixed deletion date. Contact us to access, correct or delete data.'],
    ['Terms of use', 'This study tool does not register you for the exam, issue licences or guarantee a pass. Check the current official rules. AI answers can be wrong.', 'Use the app lawfully. Respect personal information and keep your phone away when driving. Practice is free in this version. AI requests have a daily limit.'],
    ['Support', 'Open support chat from your profile or contact us by email. Include the study language, question number, app version and device type. Never send passwords, verification codes or identity documents.'],
    ['Delete your account and data', 'Open Profile, tap your name, select the option to delete your account and data, then confirm.',
      'Without the app, email a deletion request with your account email and sign-in provider. We will verify ownership before deletion. Never send a password or sign-in code.',
      'Deletion removes the profile, synced progress, sessions, rankings and account-linked support messages and attachments. Records to prevent repeat bonus claims and unlinked data described in the privacy policy may remain. Clear app data on the device to remove local copies.'],
    ['Question sources', 'Israel Ministry of Transport and Road Safety. Question files on data.gov.il are marked CC BY. Hebrew dated 5 December 2021, Russian and English dated 15 July 2019. We converted the format, normalised text, reordered answers and omitted some items. Illustrations are used with separate permission.', 'The current exam may differ. This independent app does not represent the Ministry of Transport.', 'Ministry of Transport question bank'],
  ],
};
export function publicPage(path, requestedLanguage) {
  const i = pages.indexOf(path);
  if (i < 0) return null;
  const lang = Object.hasOwn(copy,requestedLanguage) ? requestedLanguage : 'he';
  const strings = copy[lang];
  const [title,...paragraphs] = strings[i];
  const nav = pages.map((url,n) => '<a href="'+url+'?lang='+lang+'">'+(n===0?'Drive':strings[n][0])+'</a>').join('');
  const languages = [['he','עברית'],['ru','Русский'],['en','English']].map(([id,label])=>'<a lang="'+id+'" href="'+path+'?lang='+id+'">'+label+'</a>').join('');
  const sources = i===5 ? '<p><a href="https://www.gov.il/he/Departments/DynamicCollectors/theoryexamhe_data">'+paragraphs.pop()+'</a></p><nav><a href="https://data.gov.il/dataset/tqhe">עברית</a><a href="https://data.gov.il/dataset/tqru">Русский</a><a href="https://data.gov.il/dataset/tqen">English</a><a href="https://creativecommons.org/licenses/by/">CC BY</a></nav>' : '';
  const contact = '<a dir="ltr" href="mailto:'+email+'?subject='+encodeURIComponent('Israel Theory — '+title)+'">'+email+'</a>';
  const html = '<!doctype html><html lang="'+lang+'" dir="'+(lang==='he'?'rtl':'ltr')+'"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>'+title+' · Israel Theory</title><style>body{font:18px/1.62 -apple-system,Arial,sans-serif;background:#f1f6ff;color:#15294c;margin:auto;max-width:810px;padding:22px}main{padding:clamp(20px,5vw,48px);background:white;border-radius:26px}nav,header{display:flex;align-items:center;flex-wrap:wrap;gap:8px 21px}header{justify-content:space-between;margin:15px 0 26px}b{font-size:22px;color:#064cae}h1{margin:0;line-height:1.19;font-size:clamp(28px,5vw,42px)}a{color:#0859bc;text-underline-offset:3px;overflow-wrap:anywhere}footer{padding:25px 6px;font-size:16px}small{display:block;margin-top:21px}</style><header><b dir="ltr">Drive · IL</b><nav>'+languages+'</nav></header><main><h1>'+title+'</h1>'+paragraphs.map(text=>'<p>'+text+'</p>').join('')+sources+'<small dir="ltr">Siarhei Dziahtsiaryk · '+contact+'</small></main><footer><nav>'+nav+'</nav></footer></html>';
  return new Response(html,{headers:{'content-type':'text/html; charset=utf-8','content-security-policy':"default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'",'referrer-policy':'no-referrer','x-content-type-options':'nosniff'}});
}
