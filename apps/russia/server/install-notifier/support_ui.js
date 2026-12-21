// Israel inbox in the shared admin shell. No support content in localStorage,
// client identifiers in fragments or direct calls to another origin.
import { reportRefreshButton } from './admin_report_controls.js';

export const SUPPORT_NAV = `<button class="nav-item" data-feature="support">
<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 13a5 5 0 0 1-5 5H9l-6 4V8a5 5 0 0 1 5-5h8a5 5 0 0 1 5 5zM8 9h8M8 13h5"/></svg><span>Поддержка</span></button>`;

export const SUPPORT_VIEW = `
<style>
#support-view .sp-grid{display:grid;grid-template-columns:minmax(230px,30%) minmax(0,1fr);gap:var(--admin-gap)}
#support-view .sp-pane{min-width:0;display:flex;flex-direction:column;gap:14px;background:var(--card-bg);border-radius:var(--admin-radius);padding:18px;height:clamp(460px,calc(100dvh - 135px),960px)}
#support-view header{display:flex;align-items:center;justify-content:space-between;gap:10px;min-height:34px}
#support-view small,#sp-status{font-size:var(--admin-type-caption);color:var(--text-muted)}
#sp-status:empty{display:none}
#sp-status[role=alert]{color:var(--danger)}
#sp-list,#sp-log{overflow:auto;min-height:0;flex:1;scrollbar-width:thin}
#sp-list button{display:block;text-align:left;color:var(--text);font-size:var(--admin-type-body);background:transparent;width:100%;border:0;border-radius:12px;padding:13px;cursor:pointer}
#sp-list button:hover{background:var(--surface-gray)}
#sp-list button[aria-current=true]{background:var(--primary-subtle);color:var(--primary)}
#sp-list small{display:block;text-overflow:ellipsis;overflow:hidden;white-space:nowrap;margin-top:4px}
#sp-log{display:flex;flex-direction:column;align-items:flex-start;gap:10px;padding:10px 2px;border-block:1px solid var(--admin-divider)}
#sp-log article{background:var(--surface-gray);padding:10px 14px;border-radius:16px 16px 16px 4px;max-width:88%;overflow-wrap:anywhere}
#sp-log article.mine{align-self:flex-end;background:var(--primary-subtle);border-radius:16px 16px 4px 16px}
#sp-log p{white-space:pre-wrap;margin:4px 0 0}
#sp-log img{display:block;width:min(280px,100%);max-height:240px;object-fit:contain;margin-top:6px;border-radius:10px}
#sp-form:not([hidden]){display:flex;align-items:flex-end;gap:10px}
#sp-form textarea{flex:1;min-width:0;resize:vertical}
@media(max-width:720px){
 #support-view .sp-grid{grid-template-columns:minmax(0,1fr);gap:10px}
 #support-view .sp-pane{height:max(375px,calc(100dvh - 315px));padding:14px;gap:10px}
 #support-view .sp-pane:first-child{height:auto}
 #sp-list{display:flex;flex:auto;overflow-x:auto}
 #sp-list button{flex:none;width:190px}
 #sp-form:not([hidden]){flex-wrap:wrap}
 #sp-form textarea{flex-basis:100%}
}
</style>
<section id="support-view" style="display:none"><div class="sp-grid">
  <div class="sp-pane"><header><strong class="card-title">Обращения</strong>
    ${reportRefreshButton('sp-refresh','Обновить переписку')}</header>
    <div id="sp-list"></div>
  </div>
  <div class="sp-pane">
    <header><strong class="card-title" id="sp-title">Переписка</strong>
      <button type="button" id="sp-close" class="btn-action" hidden>Закрыть обращение</button></header>
    <div id="sp-status" role="status"></div>
    <div id="sp-log" role="log" aria-label="Сообщения"></div>
    <form id="sp-form" hidden>
      <textarea dir="auto" rows="2" maxlength="5000" required placeholder="Ответ пользователю" aria-label="Ответ пользователю"></textarea>
      <button class="btn-action primary" type="submit">Отправить</button>
    </form>
  </div>
</div></section>`;

export const SUPPORT_CLIENT = String.raw`
(function(){
  if(window.__pddAdminCountry!=='il')return;
  VIEW_TITLES.support='Поддержка';
  const el=id=>document.getElementById('sp-'+id), view=document.getElementById('support-view');
  const list=el('list'), log=el('log'), form=el('form'), input=form.querySelector('textarea');
  const close=el('close'), refresh=el('refresh'), status=el('status');
  const drafts=new Map(), sending=new Set();
  const date=new Intl.DateTimeFormat('ru-RU',{timeZone:'Asia/Jerusalem',day:'2-digit',month:'2-digit',hour:'2-digit',minute:'2-digit'});
  let selected='', revision=0, lastId='', loading=false;
  function note(text,error=false){
    status.setAttribute('role',error?'alert':'status');
    status.textContent=text;
  }
  function label(row){
    const name=row.ticket?'Обращение №'+row.ticket:row.topic?'Тема №'+row.topic:'Обращение';
    return name+(row.language?' · '+row.language.toUpperCase():'');
  }
  function controls(){
    const busy=sending.has(selected);
    close.disabled=busy;
    input.disabled=busy;
    form.querySelector('button').disabled=busy||!input.value.trim();
  }
  function reset(){
    if(selected && input.value)drafts.set(selected,input.value);
    selected=lastId=input.value='';
    log.replaceChildren();
    el('title').textContent='Переписка';
    form.hidden=close.hidden=true;
  }
  function drawList(rows){
    list.replaceChildren();
    for(const row of rows){
      const button=document.createElement('button'), preview=document.createElement('small');
      button.textContent=label(row);
      button.setAttribute('aria-current',String(row.client===selected));
      preview.textContent=date.format(row.ts)+' · '+(row.kind==='closed'?'Закрыто':(row.sender==='support'?'Вы: ':'')+(row.text||'Фото'));
      button.append(preview);
      button.onclick=()=>{
        const hash=row.topic?'#support/'+row.topic:'#support';
        if(location.hash!==hash)history.pushState(null,'',hash);
        load(row.topic?'':row.client);
      };
      list.append(button);
    }
  }
  function bubble(m){
    const article=document.createElement('article'), by=document.createElement('small');
    const mine=m.sender==='support';
    if(mine)article.className='mine';
    by.textContent=(mine?'Поддержка':'Пользователь')+' · '+date.format(m.ts);
    article.append(by);
    if(m.mime){
      const a=document.createElement('a'), img=document.createElement('img');
      a.href='/api/admin/photo?country=il&id='+encodeURIComponent(m.id);
      a.target='_blank'; a.rel='noreferrer';
      img.src=a.href; img.loading='lazy'; img.alt='Открыть фото';
      a.append(img); article.append(a);
    }
    const text=document.createElement('p');
    text.dir='auto'; text.textContent=m.kind==='closed'?'Обращение закрыто':m.text;
    article.append(text);
    return article;
  }
  async function load(client='',silent=false){
    const seq=++revision, route=location.hash;
    const topic=route.match(/^#support\/(\d{1,14})$/)?.[1];
    if(!silent){reset();note('Загрузка…');}
    if(route.startsWith('#support/')&&!topic){
      loading=false;
      refresh.setAttribute('aria-busy','false');
      note('Некорректная ссылка на обращение.',true);
      return;
    }
    const query=topic?'?topic='+topic:client?'?client='+encodeURIComponent(client):'';
    loading=true;
    refresh.setAttribute('aria-busy','true');
    try{
      await AdminData.ensureSession();
      if(seq!==revision)return;
      const data=await adminFetchJson('/api/admin/support'+query,{cache:'no-store'});
      if(seq!==revision||currentFeature!=='support'||route!==location.hash)return;
      if(data.client!==selected)reset();
      selected=data.client;
      drawList(data.threads);
      const last=data.messages.at(-1);
      if(!selected||!last){
        reset();
        note(topic||client?'Обращение не найдено.':'Обращений пока нет.');
        return;
      }
      const row=data.threads.find(t=>t.client===selected);
      el('title').textContent=row?label(row):'Переписка';
      if(row?.topic && !topic)history.replaceState(null,'','#support/'+row.topic);
      if(!silent||!lastId)input.value=drafts.get(selected)||'';
      if(lastId!==last.id){
        const bottom=!lastId||log.scrollHeight-log.clientHeight-log.scrollTop<50;
        log.replaceChildren(...data.messages.map(bubble));
        if(bottom)log.scrollTop=log.scrollHeight;
        lastId=last.id;
      }
      form.hidden=close.hidden=last.kind==='closed';
      controls();
      if(!silent||status.getAttribute('role')!=='alert')note('');
    }catch{
      if(seq===revision)note('Не удалось обновить переписку. Повторите запрос.',true);
    }finally{
      if(seq===revision){loading=false;refresh.setAttribute('aria-busy','false');}
    }
  }
  async function submit(end){
    const client=selected, text=input.value.trim();
    if(!client||sending.has(client)||form.hidden||(!end&&!text))return;
    if(end&&!confirm('Закрыть обращение? Пользователь увидит уведомление в чате.'))return;
    sending.add(client); controls();
    try{
      await adminFetchJson('/api/admin/support',{method:'POST',headers:{'Content-Type':'application/json'},
        body:JSON.stringify({client,text:end?'':text,close:end})});
      drafts.delete(client);
      if(selected===client){
        input.value=''; note('');
        await load(client,true);
      }
    }catch{
      if(selected===client)note('Не удалось подтвердить отправку. Проверьте переписку перед повтором.',true);
    }finally{sending.delete(client);controls();}
  }
  input.oninput=()=>{if(!input.value)drafts.delete(selected);controls();};
  form.onsubmit=event=>{event.preventDefault();submit(false);};
  close.onclick=()=>submit(true);
  refresh.onclick=()=>{note('');load(selected,!!selected);};
  document.querySelectorAll('.sidebar-menu .nav-item').forEach(btn=>btn.addEventListener('click',()=>{
    const active=btn.dataset.feature==='support';
    view.style.display=active?'block':'none';
    if(active)load();
    else{revision++;loading=false;reset();list.replaceChildren();}
  }));
  window.addEventListener('popstate',()=>{
    if(currentFeature==='support'&&location.hash.split('/')[0]==='#support')load();
  });
  setInterval(()=>{
    if(currentFeature==='support'&&!document.hidden&&anAuthenticated&&!loading&&!sending.size&&selected)load(selected,true);
  },15000);
})();
`;
