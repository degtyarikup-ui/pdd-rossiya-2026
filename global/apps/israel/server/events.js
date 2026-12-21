import { digest, json, requireThat, text, isObject } from './http.js';
import { productContext } from './diagnostics.js';

async function deviceId(id) {
  requireThat(typeof id === 'string' && /^[0-9a-f]{32}$/.test(id));
  return digest('il:' + id);
}

export async function receive(db, body) {
  requireThat(body.country === 'il');
  if (body.kind === 'report') {
    const question = text(body.question_id,128);
    const message = text(body.message,1000);
    requireThat(question && message && (!body.category || ['B','A','C1','C','D','1'].includes(body.category)));
    await db.prepare('INSERT INTO il_reports(id,question,category,message,language,version,created) VALUES(?,?,?,?,?,?,?)')
      .bind(crypto.randomUUID(),question,body.category || null,message,text(body.language,8),text(body.version,40),Date.now()).run();
  } else {
    requireThat(['new','update'].includes(body.kind));
    await db.prepare('INSERT OR IGNORE INTO il_installs(device,kind,platform,version,locale,created) VALUES(?,?,?,?,?,?)')
      .bind(await deviceId(body.install_id),body.kind,text(body.platform,20),text(body.version,40),text(body.locale,20),Date.now()).run();
  }
  return json({ok:true});
}

export async function events(db, route, body) {
  const device = await deviceId(body.installId);
  const type = route.split('/')[2];
  requireThat(Array.isArray(body.events) && body.events.length > 0 && body.events.length <= 50);
  const rows = body.events.map(event => {
    requireThat(isObject(event) && Number.isSafeInteger(event.ts));
    let id = text(event.id,80);
    const data = {ts:event.ts,platform:text(body.platform || event.platform,20)};
    if (type === 'usage') {
      requireThat(['app_open','tickets','topics','exam','marathon','mistakes','favorites','feed'].includes(event.feature));
      data.feature = event.feature;
    } else if (type === 'notifications') {
      requireThat(/^[a-f0-9-]{36}$/.test(event.campaignId) && ['view','click'].includes(event.event));
      id = event.campaignId + ':' + event.event;
      data.event = event.event;
      data.campaignId = event.campaignId;
    } else {
      for (const key of ['category','operation','code','provider','appVersion','os']) data[key] = text(event[key],100);
      if (data.category === 'purchase' && data.operation === 'iap.products')
        data.context = productContext(event.context);
    }
    requireThat(id);
    return db.prepare('INSERT OR IGNORE INTO il_events(device,type,event_id,data,created) VALUES(?,?,?,?,?)')
      .bind(device,type,id,JSON.stringify(data),Date.now());
  });
  await db.batch(rows);
  return json({ok:true});
}
