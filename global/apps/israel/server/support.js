import { session } from './auth.js';
import { ApiError, digest, json, requireThat, text } from './http.js';

// This marker belongs to a single send from the composer displaying the
// Telegram notice. It is never inherited from another message in the thread.
export const telegramKind = 'telegram_support_v1';

function attachment(value) {
  if (!value) return {};
  requireThat(typeof value === 'string');
  let image;
  try { image = Uint8Array.from(atob(value), c => c.charCodeAt(0)); }
  catch { throw new ApiError(400,'invalid_photo'); }
  requireThat(image.length <= 10 * 1024 * 1024,413);
  const starts = (...bytes) => bytes.every((b,i) => image[i] === b);
  if (starts(255,216,255)) return {image, mime:'image/jpeg'};
  if (starts(137,80,78,71,13,10,26,10)) return {image, mime:'image/png'};
  if (starts(82,73,70,70) && String.fromCharCode(...image.slice(8,12)) === 'WEBP') {
    return {image,mime:'image/webp'};
  }
  throw new ApiError(415,'invalid_photo');
}

function message(row) {
  const {mime,...rest} = row;
  if (rest.kind===telegramKind) rest.kind=null;
  return mime ? {...rest,imageUrl:'/api/support/file?id='+row.id} : rest;
}

export async function support(request, db, route, body, query) {
  const id = body.clientId ?? query.get('clientId');
  if (request.headers.has('authorization')) {
    requireThat((await session(request,db)).id === id,403);
  } else {
    const key = request.headers.get('x-support-secret') || '';
    requireThat(/^[a-f0-9]{64}$/.test(key) && id === 'guest_v2_' + await digest(key),403,'wrong_thread');
  }
  if (route === 'GET /api/support/messages') {
    const since = Number(query.get('since') || 0);
    requireThat(Number.isSafeInteger(since) && since >= 0);
    const rows = await db.prepare(
      'SELECT id,text,sender,ts,kind,mime FROM il_messages WHERE client=? AND ts>? ORDER BY ts DESC LIMIT 200'
    ).bind(id,since).all();
    return json({ok:true,messages:rows.results.reverse().map(message)});
  }
  if (route === 'GET /api/support/file') {
    const rows = await db.prepare(
      'SELECT mime,bytes FROM il_messages JOIN il_images ON message=id WHERE client=? AND id=? ORDER BY part'
    ).bind(id,query.get('id')).all();
    requireThat(rows.results.length,404);
    return new Response(new Blob(rows.results.map(r => new Uint8Array(r.bytes))), {
      headers:{'Content-Type':rows.results[0].mime,'X-Content-Type-Options':'nosniff','Cache-Control':'private, no-store'},
    });
  }
  requireThat(route === 'POST /api/support/send',404);
  const {image,mime} = attachment(body.imageBase64);
  const value = text(body.text,10000);
  requireThat((value || image) && (body.text?.length || 0) <= 10000);
  const row = {id:crypto.randomUUID(),text:value,sender:'user',ts:Date.now(),mime};
  const queries = [db.prepare(
    'INSERT INTO il_messages(id,client,sender,text,language,mime,ts,kind) VALUES(?,?,?,?,?,?,?,?)'
  ).bind(row.id,id,row.sender,value,text(body.language,8),mime || null,row.ts,
    body.telegramNotice==='support-v1' ? telegramKind : null)];
  // Keep each blob below D1's row limit. Commit the message and parts together.
  const chunk = 750000;
  for (let i=0; image && i<image.length; i+=chunk) {
    queries.push(db.prepare('INSERT INTO il_images(message,part,bytes) VALUES(?,?,?)')
      .bind(row.id,i/chunk,image.slice(i,i+chunk).buffer));
  }
  await db.batch(queries);
  return json({ok:true,message:message(row)});
}
