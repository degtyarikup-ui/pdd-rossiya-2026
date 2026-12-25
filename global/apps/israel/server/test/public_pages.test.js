import {test} from 'node:test';
import assert from 'node:assert/strict';
import {publicPage} from '../public_pages.js';
test('public store links stay localised, default to Hebrew and never echo query strings', async () => {
 for (const path of ['/', '/privacy', '/terms', '/support', '/delete-account', '/sources']) {
  for (const lang of ['he','en','ru','<script>','__proto__']) {
   const page=publicPage(path,lang);
   const body=await page.text();
   const rtl=!['en','ru'].includes(lang);
   assert.ok(body.includes(rtl?'dir="rtl"':'dir="ltr"'));
   assert.ok(body.includes('/delete-account?lang='+(rtl?'he':lang)));
   assert.ok(body.includes('mailto:'));
   assert.ok(!body.includes('<script>'));
   if(path==='/sources')assert.ok(body.includes('CC BY'));
  }
 }
 assert.equal(publicPage('/admin','en'),null);
});

test('each privacy notice explains Telegram delivery and the email alternative',async()=>{
  for (const [lang,consent] of [['ru','нажатием на отправку'],['en','tapping send'],['he','לחיצה על שליחה']]) {
    const page=await publicPage('/privacy',lang).text();
    assert.ok(page.includes(consent));
    assert.match(page,/Telegram/);
    assert.match(page,/mailto:/);
    assert.match(await publicPage('/delete-account',lang).text(),/Telegram/);
  }
});

test('the registration notice and separate removal are disclosed in all IL languages', async () => {
  for (const [lang, fields, notice] of [
    ['ru', 'имя и электронная почта', 'уведомление о регистрации'],
    ['en', 'your name and email address', 'registration notice'],
    ['he', 'את השם ואת כתובת הדוא״ל', 'הודעת ההרשמה'],
  ]) {
    const privacy = await publicPage('/privacy',lang).text();
    assert.ok(privacy.includes(fields));
    assert.ok(privacy.includes(notice));
    const deletion = await publicPage('/delete-account',lang).text();
    assert.ok(deletion.includes(notice));
    assert.match(deletion,/mailto:/);
  }
});

test('public store review handling is described in all three privacy notices', async () => {
  for (const [lang, phrase] of [['ru','публичный отзыв'],['en','public review'],['he','ביקורת פומבית']]) {
    const html = await publicPage('/privacy',lang).text();
    assert.ok(html.includes(phrase));
    assert.match(html,/App Store[^<]*Google Play[^<]*Telegram/);
  }
});
