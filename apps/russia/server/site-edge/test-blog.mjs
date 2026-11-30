import assert from 'node:assert/strict';
import test from 'node:test';
import edge from './worker.js';

const site = 'https://pdd-drive.app';
const get = path => new Request(site + path);

test('a scheduled article, its assets and discovery endpoints use the private renderer', async () => {
  for (const path of ['/', '/blog', '/blog/', '/blog/lesson/', '/blog/lesson/road.svg', '/blog/lesson/source.json',
                      '/sitemap.xml', '/feed.xml', '/llms.txt', '/llms-full.txt']) {
    const env = {BLOG_RENDER:{async fetch(url) {
      assert.equal(new URL(url).pathname,path);
      return new Response('Not found',{status:404});
    }}};
    const result = await edge.fetch(get(path),env);
    assert.equal(result.status,404);
    assert.equal(result.headers.get('cache-control'),'no-store');
  }
});

test('HEAD and GET retain article CSP and HEAD omits the document', async () => {
  const env = {BLOG_RENDER:{fetch:async()=>new Response('<meta http-equiv="Content-Security-Policy" content="object-src &#x27;none&#x27;">',
    {headers:{'content-type':'text/html'}})}};
  for (const method of ['GET','HEAD']) {
    const r=await edge.fetch(new Request(site+'/blog/published/',{method}),env);
    assert.equal(r.headers.get('content-security-policy'),"object-src 'none'; frame-ancestors 'self'");
    assert.equal((await r.text()).length===0,method==='HEAD');
  }
});

test('only media pinned by the private service are fetched, with no credentials forwarded', async t => {
  const revision='a'.repeat(40);
  t.mock.method(globalThis,'fetch',async (url,options)=>{
    assert.equal(url,'https://raw.githubusercontent.com/degtyarikup-ui/pdd-rossiya-2026/'+revision+'/apps/russia/web_landing/ru/blog/lesson/picture.webp');
    assert.equal(options.headers,undefined);
    return new Response('image');
  });
  const env={BLOG_RENDER:{fetch:async()=>new Response(null,{headers:{'X-PDD-Media':revision+'/lesson/picture.webp'}})}};
  const r=await edge.fetch(get('/blog/lesson/picture.webp'),env);
  assert.equal(r.headers.get('content-type'),'image/webp');
  assert.equal(await r.text(),'image');
});

test('the staging secret can replace the content edition only; public GET is unavailable',async()=>{
  const url=site+'/_internal/blog-edition';
  let stored=null;
  const env={BLOG_EDITION_TOKEN:'fixture', BLOG_CONTENT:{put:async(k,v)=>{assert.equal(k,'edition'); stored=JSON.parse(v);}}};
  assert.equal((await edge.fetch(get('/_internal/blog-edition'),env)).status,404);
  assert.equal((await edge.fetch(new Request(url,{method:'PUT'}),env)).status,403);
  const data={schema:1,revision:'b'.repeat(40),sources:{demo:{slug:'demo',title:'Demo',bodyHtml:'<p>A</p>'}}, media:{demo:[]},
    glossary:{},home:'<!-- BLOG:START -->',preamble:'PDD'};
  const response=await edge.fetch(new Request(url,{method:'PUT',headers:{Authorization:'Bearer fixture'},body:JSON.stringify(data)}),env);
  assert.equal(response.status,200);assert.equal(stored.revision,data.revision);
});
