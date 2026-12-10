const editionPath = '/_internal/blog-edition';
export const BLOG_ORIGIN_HOST = 'blog-origin.pdd-drive.app';
const mediaOrigin = 'https://raw.githubusercontent.com/degtyarikup-ui/pdd-rossiya-2026/';
const types = {jpg:'image/jpeg', jpeg:'image/jpeg', webp:'image/webp', png:'image/png', gif:'image/gif', svg:'image/svg+xml', avif:'image/avif'};
const documents = new Set(['/', '/index.html', '/blog', '/sitemap.xml', '/feed.xml', '/llms.txt', '/llms-full.txt']);

export function isBlogDocument(path) {
  return documents.has(path) || path.startsWith('/blog/');
}

export function isEditionUpload(url) {
  return (url.origin === 'https://pdd-drive.app' || url.origin === 'https://' + BLOG_ORIGIN_HOST) && url.pathname === editionPath;
}

export async function stageEdition(request, env) {
  const headers = {'Cache-Control':'no-store', 'X-Robots-Tag':'noindex'};
  if (request.method !== 'PUT') return new Response(null, {status:404, headers});
  const given = request.headers.get('Authorization') || '';
  const token = env.BLOG_EDITION_TOKEN;
  if (!token || given !== 'Bearer ' + token) return new Response(null, {status:403, headers});
  if (Number(request.headers.get('Content-Length') || 0) > 8_000_000) return new Response(null, {status:413, headers});
  const text = await request.text();
  if (text.length > 8_000_000) return new Response(null, {status:413, headers});
  let data;
  try { data = JSON.parse(text); } catch { return new Response(null, {status:400, headers}); }
  if (data?.schema !== 1 || !/^[0-9a-f]{40}$/.test(data.revision) ||
      !data.sources || !data.media || !data.glossary || !data.home?.includes('<!-- BLOG:START -->') || !data.preamble ||
      !Object.keys(data.sources).length || !Object.entries(data.sources).every(([s, a]) =>
        /^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(s) && a.slug === s && a.title && a.bodyHtml && Array.isArray(data.media[s]))) {
    return new Response(null, {status:400, headers});
  }
  await env.BLOG_CONTENT.put('edition', text);
  return Response.json({revision:data.revision}, {headers});
}

export async function serveBlog(request, env, path) {
  const route = new URL('https://blog.internal/');
  route.pathname = path;
  const result = await env.BLOG_RENDER.fetch(route.href, {method:'GET', redirect:'manual'});
  const media = result.headers.get('X-PDD-Media');
  if (!media) return result;
  const m = /^([a-f0-9]{40})\/([a-z0-9-]+)\/([a-zA-Z0-9_.-]+)\.([a-zA-Z0-9]+)$/.exec(media);
  if (!m || !Object.hasOwn(types, m[4].toLowerCase())) return new Response(null, {status:502});
  const raw = mediaOrigin + m[1] + '/apps/russia/web_landing/ru/blog/' + m[2] + '/' + m[3] + '.' + m[4];
  const image = await fetch(raw, {method:request.method, redirect:'manual',
    cf:{cacheEverything:true, cacheTtlByStatus:{'200-299':86400, '400-599':0}}});
  return new Response(image.body, {status:image.status, headers:{
    'Content-Type': types[m[4].toLowerCase()], 'Cache-Control':'no-store',
  }});
}
