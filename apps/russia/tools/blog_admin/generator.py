#!/usr/bin/env python3
"""Генератор статического блога pdd-drive.ru.

Источник каждой статьи — web_landing/ru/blog/<slug>/source.json (схема ниже).
Из источников собираются: страницы статей, индекс блога, sitemap.xml,
llms.txt и llms-full.txt. Ручные правки в blog/*/index.html будут затёрты —
правьте source.json (или через админку tools/blog_admin/server.py).

CLI:
    python3 generator.py regen           # пересобрать весь блог
    python3 generator.py migrate <slug>  # разобрать готовую страницу в source.json

Схема source.json:
    {
      "schema": 1, "slug": "...", "title": "...", "shortTitle": "...",
      "description": "...", "datePublished": "YYYY-MM-DD",
      "dateModified": "YYYY-MM-DD", "readingMinutes": 8,
      "cover": "cover.png" | null, "coverAlt": "..." | null,
      "bodyHtml": "<h2>...</h2><p>...</p>",   # без h1/крошек/FAQ
      "faq": [{"q": "...", "aHtml": "..."}],
      "reviewedAt": "YYYY-MM-DD", "sources": [{"title": "...", "url": "https://..."}],
      "cta": {"title": "...", "text": "...", "label": "...", "href": "/app/"},
      "relatedSlugs": ["..."],
      "published": true
    }
"""
import html
import datetime
import json
import os
import re
import shutil
import sys
from urllib.parse import urlsplit

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
SITE = os.path.join(REPO, "web_landing", "ru")
BLOG = os.path.join(SITE, "blog")
BASE = "https://pdd-drive.app"
PREAMBLE_PATH = os.path.join(HERE, "llms_preamble.md")
MOSCOW_TZ = datetime.timezone(datetime.timedelta(hours=3))

RU_MONTHS = [
    "января", "февраля", "марта", "апреля", "мая", "июня",
    "июля", "августа", "сентября", "октября", "ноября", "декабря",
]

# --- Неизменные фрагменты страницы (единый источник шапки/футера/скрипта) ----

HEADER = """<header class="site-header">
  <div class="container">
    <a class="logo" href="/">
      <img src="/assets/icon-192.png" alt="ПДД Россия 2026 — логотип" width="32" height="32" loading="eager">
      ПДД Россия 2026
    </a>
    <nav class="site-nav">
      <a href="/#features">Возможности</a>
      <a href="/proverit-znaniya/">Проверить себя</a>
      <a href="/blog/">Блог</a>
      <a href="/tarify/">Тарифы</a>
      <a href="/contacts/">Контакты</a>
      <a class="nav-cta" href="/app/">Веб-версия<span class="nav-cta-tail"> приложения</span></a>
    </nav>
  </div>
</header>"""

FOOTER = """<footer class="site-footer">
  <div class="container">
    <nav>
      <a href="/blog/">Блог</a>
      <a href="/about/">О проекте</a>
      <a href="/tarify/">Тарифы</a>
      <a href="/contacts/">Контакты</a>
      <a href="/links/">Соцсети</a>
      <a href="/slovar-pdd/">Словарь терминов</a>
      <a href="/privacy.html">Политика конфиденциальности</a>
      <a href="/terms.html">Пользовательское соглашение</a>
      <a href="/refund.html">Политика возвратов</a>
      <a href="https://play.google.com/store/apps/details?id=ru.pdd.pdd_app" rel="noopener">Google Play</a>
      <a href="https://apps.apple.com/ru/app/id6792369533" rel="noopener">App Store</a>
      <a href="/app/">Веб-версия</a>
      <a href="/contacts/#support-form">Поддержка</a>
    </nav>
    <div class="copy">
      <span class="age-badge">16+</span> © 2026 ПДД Россия 2026
    </div>
    <div class="footer-disclaimer">
      Сайт pdd-drive.app носит исключительно информационно-справочный и образовательный характер и не является официальным сайтом ГУОБДД МВД России или портала Госуслуг. Официальная информация и первоисточники нормативно-правовых актов РФ публикуются на гибдд.рф и pravo.gov.ru.
    </div>
  </div>
</footer>"""

DEGRADE = """<script src="/assets/site.js?v=8" defer></script>
<script src="/assets/tracker.js" defer></script>
<!-- Yandex.Metrika counter -->
<script type="text/javascript">
    (function(m,e,t,r,i,k,a){
        m[i]=m[i]||function(){(m[i].a=m[i].a||[]).push(arguments)};
        m[i].l=1*new Date();
        for (var j = 0; j < document.scripts.length; j++) {if (document.scripts[j].src === r) { return; }}
        k=e.createElement(t),a=e.getElementsByTagName(t)[0],k.async=1,k.src=r,a.parentNode.insertBefore(k,a)
    })(window, document,'script','https://mc.yandex.ru/metrika/tag.js?id=111960332', 'ym');

    ym(111960332, 'init', {ssr:true, webvisor:true, clickmap:true, ecommerce:"dataLayer", referrer: document.referrer, url: location.href, accurateTrackBounce:true, trackLinks:true});
</script>
<noscript><div><img src="https://mc.yandex.ru/watch/111960332" style="position:absolute; left:-9999px;" alt="" /></div></noscript>
<!-- /Yandex.Metrika counter -->"""

EYE_ICON_SVG = '<svg class="icon-eye" viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>'

HTTPS_ENFORCE_SNIPPET = """  <meta http-equiv="Content-Security-Policy" content="upgrade-insecure-requests">
  <script>
    if (location.protocol === 'http:' && location.hostname !== 'localhost' && location.hostname !== '127.0.0.1') {
      location.replace('https://' + location.host + location.pathname + location.search + location.hash);
    }
    // GitHub Pages отдаёт /index.html как отдельный адрес — сводим к каноническому /.
    if (/\/index\.html$/.test(location.pathname)) {
      location.replace(location.pathname.replace(/index\.html$/, '') + location.search + location.hash);
    }
  </script>"""

APP_CTA_BOX_HTML = """<div class="article-app-cta">
  <div class="article-app-cta-header">
    <img class="article-app-cta-icon" src="/assets/icon-192.png" alt="Приложение ПДД Россия 2026" width="56" height="56" style="width:56px;height:56px;min-width:56px;max-width:56px;border-radius:12px;object-fit:cover;margin:0;display:block;flex-shrink:0;" loading="lazy">
    <div class="article-app-cta-title">Тренируйте билеты ПДД 2026 бесплатно</div>
  </div>
  <div class="article-app-cta-buttons">
    <a class="article-app-cta-btn" href="https://play.google.com/store/apps/details?id=ru.pdd.pdd_app" target="_blank" rel="noopener" aria-label="Скачать в Google Play">
      <svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true">
        <path fill="#00D3FF" d="M3.609 1.814L13.792 12 3.61 22.186c-.365-.403-.61-.983-.61-1.748V3.562c0-.765.245-1.345.61-1.748z"/>
        <path fill="#00E676" d="M17.156 8.636L13.792 12l3.364 3.364 3.824-2.185c.983-.561.983-1.793 0-2.358l-3.824-2.185z"/>
        <path fill="#FFD500" d="M13.792 12L3.609 1.814c.382-.206.84-.287 1.342-.001l12.205 6.823L13.792 12z"/>
        <path fill="#FF3A44" d="M17.156 15.364L4.951 22.187c-.502.286-.96.205-1.342-.001L13.792 12l3.364 3.364z"/>
      </svg>
      <div class="btn-text">
        <small>Доступно в</small>
        <span>Google Play</span>
      </div>
    </a>
    <a class="article-app-cta-btn" href="https://apps.apple.com/ru/app/id6792369533" target="_blank" rel="noopener" aria-label="Скачать в App Store">
      <svg viewBox="0 0 24 24" width="22" height="22" fill="#000000" aria-hidden="true">
        <path d="M17.05 12.54c-.03-2.89 2.36-4.27 2.47-4.34-1.35-1.97-3.44-2.24-4.18-2.27-1.78-.18-3.47 1.05-4.37 1.05-.9 0-2.29-1.02-3.77-1-1.94.03-3.72 1.13-4.72 2.86-2.01 3.49-.51 8.66 1.45 11.5.96 1.39 2.1 2.95 3.6 2.89 1.44-.06 1.99-.93 3.73-.93 1.74 0 2.23.93 3.76.9 1.56-.03 2.54-1.41 3.49-2.81 1.1-1.61 1.55-3.17 1.57-3.25-.03-.02-3-1.15-3.03-4.6zM14.16 4.06c.8-.96 1.33-2.3 1.19-3.63-1.15.05-2.53.76-3.35 1.72-.74.85-1.38 2.21-1.21 3.51 1.28.1 2.58-.65 3.37-1.6z"/>
      </svg>
      <div class="btn-text">
        <small>Загрузите в</small>
        <span>App Store</span>
      </div>
    </a>
    <a class="article-app-cta-btn" href="https://www.rustore.ru/catalog/app/ru.pdd.pdd_app" target="_blank" rel="noopener" aria-label="Скачать в RuStore">
      <svg viewBox="0 0 24 24" width="22" height="22" fill="#0574F8" aria-hidden="true">
        <path d="M13.88 14.8c-.65-.14-1.1-.73-1.1-1.39V6.97c0-.75.72-1.3 1.46-1.13l5.06 1.25c.65.17 1.1.75 1.1 1.4v7.83c0 .75-.72 1.3-1.46 1.13l-5.06-1.65zm-8.74 3.6c-.65-.14-1.1-.73-1.1-1.39v-6.44c0-.75.72-1.3 1.46-1.13l5.06 1.25c.65.17 1.1.75 1.1 1.4v7.83c0 .75-.72 1.3-1.46 1.13l-5.06-1.65z"/>
      </svg>
      <div class="btn-text">
        <small>Скачать в</small>
        <span>RuStore</span>
      </div>
    </a>
  </div>
</div>"""


# --- Загрузка источников -----------------------------------------------------

def _fmt_date(iso):
    y, m, d = iso.split("-")
    return "%d %s %s" % (int(d), RU_MONTHS[int(m) - 1], y)


EVENING_SCHEDULE_START = datetime.date(2026, 12, 1)
PUBLICATION_HOUR_MSK = 18


def publication_day(now=None):
    """Последний разрешённый день выпуска, включая досрочные ручные сборки."""
    now = now or datetime.datetime.now(datetime.timezone.utc)
    local = now.astimezone(MOSCOW_TZ)
    day = local.date()
    if day >= EVENING_SCHEDULE_START and local.hour < PUBLICATION_HOUR_MSK:
        day -= datetime.timedelta(days=1)
    return day.isoformat()


def is_article_public(article, today=None):
    """published разрешает выпуск, datePublished определяет день выхода."""
    day = article.get("datePublished", "")
    try:
        datetime.date.fromisoformat(day)
    except (TypeError, ValueError):
        return False
    return bool(article.get("published")) and day <= (today or publication_day())


def load_articles(include_drafts=False, today=None):
    """Публичные статьи; редактор запрашивает также черновики и будущий план."""
    arts = []
    if not os.path.isdir(BLOG):
        return arts
    for slug in sorted(os.listdir(BLOG)):
        p = os.path.join(BLOG, slug, "source.json")
        if not os.path.isfile(p):
            continue
        with open(p, encoding="utf-8") as f:
            a = json.load(f)
        a.setdefault("slug", slug)
        if include_drafts or is_article_public(a, today):
            arts.append(a)
    arts.sort(key=lambda a: a.get("datePublished", ""), reverse=True)
    return arts


def _url(slug):
    return "%s/blog/%s/" % (BASE, slug)


def _cover_url(a):
    if a.get("cover"):
        return "%s/blog/%s/%s" % (BASE, a["slug"], a["cover"])
    return "%s/assets/og-image.png?v=2" % BASE


# --- Рендер страницы статьи ---------------------------------------------------

def _jsonld(obj):
    return ('  <script type="application/ld+json">\n  '
            + json.dumps(obj, ensure_ascii=False, indent=2).replace("\n", "\n  ")
            + "\n  </script>")


def _article_sources(article):
    """Проверяемые источники, одинаковые для читателя и citation в JSON-LD."""
    sources = []
    for source in article.get("sources") or []:
        if not isinstance(source, dict):
            continue
        url = str(source.get("url") or "")
        parts = urlsplit(url)
        if parts.scheme not in ("http", "https") or not parts.netloc:
            continue
        sources.append({"title": str(source.get("title") or url), "url": url})
    return sources


def _editorial_html(article):
    reviewed = article.get("reviewedAt")
    review_html = ""
    if reviewed:
        review_html = ('<p class="post-meta">Проверено <time datetime="%s">%s</time>. '
                       '<a href="/about/#redaktsiya">Как мы готовим материалы</a></p>'
                       % (html.escape(reviewed), _fmt_date(reviewed)))
    sources = _article_sources(article)
    if not sources:
        return review_html
    links = "\n".join('        <li><a href="%s" rel="noopener">%s</a></li>'
                      % (html.escape(s["url"], quote=True), html.escape(s["title"]))
                      for s in sources)
    return (review_html + '\n      <section class="article-sources" aria-labelledby="sources-title">'
            '\n      <h2 id="sources-title">Источники и проверка</h2>\n      <ul>\n'
            + links + '\n      </ul>\n      </section>')


def _article_cta(article):
    cta = article.get("cta") or {}
    title = cta.get("title") or "Закрепите правило на вопросах из билетов"
    text = cta.get("text") or "Откройте ПДД Россия 2026, выберите нужную тему и разберите ошибки. Билеты, темы и режим экзамена доступны бесплатно."
    label = cta.get("label") or "Перейти к тренировке"
    href = cta.get("href") or "/app/"
    # Только существующие входы: приложение не поддерживает deep links к темам.
    if href not in ("/app/", "/proverit-znaniya/", "/#download"):
        href = "/app/"
    content = ('<p class="article-app-cta-copy">%s</p>\n'
               '  <p><a class="btn btn-primary" href="%s" data-cta="article-practice" '
               'data-context="%s">%s</a></p>\n'
               '  <div class="article-app-cta-buttons">'
               % (html.escape(text), html.escape(href),
                  html.escape(article["slug"], quote=True), html.escape(label)))
    return APP_CTA_BOX_HTML.replace("Тренируйте билеты ПДД 2026 бесплатно", html.escape(title)).replace(
        '<div class="article-app-cta-buttons">', content, 1)


def render_article(slug, all_published=None, *, source=None, public=None):
    a = source
    if a is None:
        with open(os.path.join(BLOG, slug, "source.json"), encoding="utf-8") as f:
            a = json.load(f)
    if public is None:
        public = is_article_public(a)
    a.setdefault("slug", slug)
    if all_published is None:
        all_published = load_articles()

    url = _url(slug)
    short = a.get("shortTitle") or a["title"]
    desc = a["description"]
    cover_url = _cover_url(a)

    blogposting = {
        "@context": "https://schema.org",
        "@type": "BlogPosting",
        "headline": a["title"],
        "description": desc,
        "datePublished": a["datePublished"],
        "dateModified": a.get("dateModified", a["datePublished"]),
        "author": {"@type": "Organization", "name": "Команда ПДД Россия 2026", "url": BASE + "/about/#redaktsiya"},
        "publisher": {
            "@type": "Organization",
            "name": "ПДД Россия 2026",
            "logo": {"@type": "ImageObject", "url": "%s/assets/icon-192.png" % BASE},
        },
        "image": cover_url,
        "mainEntityOfPage": {"@type": "WebPage", "@id": url},
        "inLanguage": "ru-RU",
    }
    sources = _article_sources(a)
    if sources:
        blogposting["citation"] = [s["url"] for s in sources]
    if a.get("cluster") in CLUSTER_META:
        blogposting["articleSection"] = CLUSTER_META[a["cluster"]][1]
    breadcrumb = {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "Главная", "item": BASE + "/"},
            {"@type": "ListItem", "position": 2, "name": "Блог", "item": BASE + "/blog/"},
            {"@type": "ListItem", "position": 3, "name": short, "item": url},
        ],
    }
    ld_blocks = [_jsonld(blogposting), _jsonld(breadcrumb)]

    faq = a.get("faq") or []
    if faq:
        faqpage = {
            "@context": "https://schema.org",
            "@type": "FAQPage",
            "mainEntity": [
                {
                    "@type": "Question",
                    "name": q["q"],
                    "acceptedAnswer": {"@type": "Answer", "text": _strip_tags(q["aHtml"])},
                }
                for q in faq
            ],
        }
        ld_blocks.append(_jsonld(faqpage))

    # HowTo-разметка для пошаговых статей: source.json → "howtoSteps": [{name, text}]
    # Семантическая разметка; Google больше не показывает HowTo rich results.
    steps = a.get("howtoSteps") or []
    if steps:
        howto = {
            "@context": "https://schema.org",
            "@type": "HowTo",
            "name": a["title"],
            "description": desc,
            "image": cover_url,
            "step": [
                {"@type": "HowToStep", "position": i + 1,
                 "name": s["name"], "text": s["text"], "url": "%s#step-%d" % (url, i + 1)}
                for i, s in enumerate(steps)
            ],
        }
        ld_blocks.append(_jsonld(howto))

    # breadcrumb-текст третьего уровня — короткий заголовок
    crumb_txt = short

    head = """<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="UTF-8">
{https}
  <meta name="viewport" content="width=device-width, initial-scale=1">
{robots}
  <title>{title}</title>
  <meta name="description" content="{desc}">
  <link rel="canonical" href="{url}">
  <meta property="og:type" content="article">
  <meta property="og:site_name" content="ПДД Россия 2026">
  <meta property="og:title" content="{title}">
  <meta property="og:description" content="{desc}">
  <meta property="og:url" content="{url}">
  <meta property="article:published_time" content="{pub}">
  <meta property="article:modified_time" content="{mod}">{section}
  <meta property="og:image" content="{cover}">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta property="og:locale" content="ru_RU">
  <meta name="twitter:card" content="summary_large_image">
  <link rel="icon" type="image/png" href="/assets/favicon.png">
  <link rel="apple-touch-icon" href="/assets/apple-touch-icon.png">
  <link rel="preload" href="/assets/fonts/onest-cyrillic.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="stylesheet" href="/assets/style.css?v=9">{lesson_style}
  <link rel="alternate" type="application/rss+xml" title="Блог ПДД Россия 2026" href="/feed.xml">
{ld}
</head>""".format(
        https=HTTPS_ENFORCE_SNIPPET,
        lesson_style=('\n  <link rel="stylesheet" href="/assets/blog-lesson.css">'
                     if 'class="lesson-check"' in a.get("bodyHtml", "") else ""),
        robots=('  <meta name="robots" content="noindex">' if not public else ''),
        title=html.escape(short),
        desc=html.escape(desc),
        url=url,
        pub=a["datePublished"],
        mod=a.get("dateModified", a["datePublished"]),
        section=('\n  <meta property="article:section" content="%s">'
                  % html.escape(CLUSTER_META[a["cluster"]][1])) if a.get("cluster") in CLUSTER_META else "",
        cover=cover_url,
        ld="\n".join(ld_blocks),
    )

    cover_html = ""
    if a.get("cover"):
        cover_html = ('\n      <img class="post-cover" src="/blog/%s/%s" alt="%s" '
                      'width="1200" height="630" loading="eager" fetchpriority="high">\n'
                      % (slug, a["cover"], html.escape(a.get("coverAlt") or a["title"])))

    faq_html = ""
    if faq:
        items = "\n".join(
            '        <details>\n'
            '          <summary>%s</summary>\n'
            '          <p>%s</p>\n'
            '        </details>' % (html.escape(q["q"]), q["aHtml"])
            for q in faq
        )
        faq_html = ('\n      <h2>Частые вопросы</h2>\n'
                    '      <div class="faq">\n%s\n      </div>\n' % items)

    # «Читайте также» — до 3 других статей; свой кластер (поле cluster
    # в source.json: exam|reference|prep) идёт первым, дальше по свежести.
    others = [x for x in all_published if x["slug"] != slug]
    cluster = a.get("cluster")
    # Две стабильные сортировки: внутри групп — свежие первыми, свой кластер — впереди
    others.sort(key=lambda x: x.get("datePublished", ""), reverse=True)
    others.sort(key=lambda x: 0 if cluster and x.get("cluster") == cluster else 1)
    preferred = {s: i for i, s in enumerate(a.get("relatedSlugs") or [])}
    others.sort(key=lambda x: preferred.get(x["slug"], len(preferred)))
    related_html = ""
    if others:
        related_html = ('\n      <h2>Читайте также</h2>\n'
                        '      <div class="post-grid">\n%s\n      </div>\n'
                        % _post_cards_html(others[:3]))

    body = """{head}
<body>

{header}

<main>
  <section class="section">
  <div class="container">
    <article class="prose">
      <nav class="breadcrumbs">
        <a href="/">Главная</a> / <a href="/blog/">Блог</a> / {crumb}
      </nav>

      <header>
        <h1>{h1}</h1>
        <p class="post-meta">
          <time datetime="{iso}">{date}</time> · <a href="/about/#redaktsiya">Команда ПДД Россия 2026</a> · ~{mins} мин чтения
          <span class="post-views" data-slug="{slug}" hidden>· {eye} <span class="views-count"></span></span>
        </p>
      </header>
{cover}
{content}
{editorial}
{cta}
{faq}{related}
    </article>
  </div>
  </section>
</main>

{footer}

{degrade}
</body>
</html>
""".format(
        head=head,
        header=HEADER,
        crumb=html.escape(crumb_txt),
        h1=html.escape(a["title"]),
        iso=a["datePublished"],
        date=_fmt_date(a["datePublished"]),
        mins=a.get("readingMinutes", 6),
        slug=slug,
        eye=EYE_ICON_SVG,
        cover=cover_html,
        content=re.sub(r'<div class="note">\s*(?:Уверенность|Тренируйте|Готовьтесь|Изучайте|Решайте|Закрепляйте|Сдавайте|Повторяйте).*?</div>', '', a["bodyHtml"], flags=re.S).strip("\n"),
        editorial=_editorial_html(a),
        cta=_article_cta(a),
        faq=faq_html,
        related=related_html,
        footer=FOOTER,
        degrade=DEGRADE,
    )

    out = os.path.join(BLOG, slug, "index.html")
    _write(out, body)
    return out


# --- Индекс блога ------------------------------------------------------------

# Хабы кластеров: cluster в source.json -> (slug страницы, заголовок, лид-абзац)
CLUSTER_META = {
    "exam": (
        "ekzamen-i-prava",
        "Экзамен и получение прав",
        "Как получить водительские права, сдать теоретический и практический экзамен в ГИБДД: регламент, сроки, документы.",
    ),
    "reference": (
        "spravochnik-pdd",
        "Справочник ПДД",
        "Дорожные знаки, разметка, сигналы светофора и регулировщика, проезд перекрёстков — разборы по правилам дорожного движения.",
    ),
    "prep": (
        "podgotovka-k-ekzamenu",
        "Подготовка к экзамену",
        "Методики и планы подготовки к теоретическому экзамену: как быстро выучить билеты и не растерять знания к дню экзамена.",
    ),
}


def _cluster_url(cluster):
    meta = CLUSTER_META.get(cluster)
    return "%s/blog/%s/" % (BASE, meta[0]) if meta else None


def _post_cards_html(arts):
    """Карточки статей в общем виде (используется индексом блога и хабами кластеров)."""
    cards = []
    for a in arts:
        cover = ""
        if a.get("cover"):
            cover = ('\n          <img class="post-card-cover" src="/blog/%s/%s" alt="%s" '
                     'width="1200" height="630" loading="lazy">'
                     % (a["slug"], a["cover"], html.escape(a.get("coverAlt") or a["title"])))
        cards.append(
            '        <a class="post-card" href="/blog/{slug}/">{cover}\n'
            '          <div class="post-card-meta">\n'
            '            <time datetime="{iso}">{date}</time>\n'
            '            <span class="post-card-views" data-slug="{slug}" hidden>{eye} <span class="views-count"></span></span>\n'
            '          </div>\n'
            '          <h2>{title}</h2>\n'
            '        </a>'.format(
                slug=a["slug"], cover=cover, iso=a["datePublished"],
                date=_fmt_date(a["datePublished"]), title=html.escape(a["title"]),
                eye=EYE_ICON_SVG,
            )
        )
    return "\n".join(cards)


def render_cluster_hubs(arts=None):
    """Хаб-страницы кластеров (/blog/<cluster-slug>/): группируют статьи по теме —
    усиливают внутреннюю перелинковку и тематическую авторитетность (topic cluster)."""
    if arts is None:
        arts = load_articles()

    by_cluster = {}
    for a in arts:
        by_cluster.setdefault(a.get("cluster"), []).append(a)

    out_paths = []
    for cluster, (slug, title, lead) in CLUSTER_META.items():
        members = by_cluster.get(cluster, [])
        if not members:
            continue
        url = "%s/blog/%s/" % (BASE, slug)

        haspart = [
            {"@type": "BlogPosting", "headline": a["title"], "url": _url(a["slug"]),
             "datePublished": a["datePublished"], "inLanguage": "ru-RU"}
            for a in members
        ]
        graph = {
            "@context": "https://schema.org",
            "@graph": [
                {
                    "@type": "CollectionPage", "@id": url, "url": url,
                    "name": title, "description": lead, "inLanguage": "ru-RU",
                    "isPartOf": {"@type": "WebSite", "name": "ПДД Россия 2026", "url": BASE + "/"},
                    "hasPart": haspart,
                },
                {
                    "@type": "BreadcrumbList",
                    "itemListElement": [
                        {"@type": "ListItem", "position": 1, "name": "Главная", "item": BASE + "/"},
                        {"@type": "ListItem", "position": 2, "name": "Блог", "item": BASE + "/blog/"},
                        {"@type": "ListItem", "position": 3, "name": title, "item": url},
                    ],
                },
            ],
        }

        page = """<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="UTF-8">
{https}
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{title} — блог ПДД Россия 2026</title>
  <meta name="description" content="{desc}">
  <link rel="canonical" href="{url}">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="ПДД Россия 2026">
  <meta property="og:title" content="{title} — блог ПДД Россия 2026">
  <meta property="og:description" content="{desc}">
  <meta property="og:url" content="{url}">
  <meta property="og:image" content="{base}/assets/og-image.png?v=2">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta property="og:locale" content="ru_RU">
  <meta name="twitter:card" content="summary_large_image">
  <link rel="icon" type="image/png" href="/assets/favicon.png">
  <link rel="apple-touch-icon" href="/assets/apple-touch-icon.png">
  <link rel="preload" href="/assets/fonts/onest-cyrillic.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="stylesheet" href="/assets/style.css?v=9">
  <link rel="alternate" type="application/rss+xml" title="Блог ПДД Россия 2026" href="/feed.xml">
{ld}
</head>
<body>

{header}

<main>
  <section class="section">
    <div class="container">
      <nav class="breadcrumbs"><a href="/">Главная</a> / <a href="/blog/">Блог</a> / {title}</nav>
      <h1 class="section-title" style="text-align:left">{title}</h1>
      <p class="section-lead" style="text-align:left;margin-left:0">{desc}</p>
      <div class="post-grid" style="margin-top:32px">
{cards}
      </div>
    </div>
  </section>
</main>

{footer}

{degrade}
</body>
</html>
""".format(https=HTTPS_ENFORCE_SNIPPET, title=html.escape(title), desc=html.escape(lead), url=url, base=BASE,
           ld=_jsonld(graph), header=HEADER, cards=_post_cards_html(members),
           footer=FOOTER, degrade=DEGRADE)

        out_dir = os.path.join(SITE, "blog", slug)
        os.makedirs(out_dir, exist_ok=True)
        out = os.path.join(out_dir, "index.html")
        _write(out, page)
        out_paths.append(out)
    return out_paths


def render_blog_index(arts=None):
    if arts is None:
        arts = load_articles()

    haspart = [
        {
            "@type": "BlogPosting",
            "headline": a["title"],
            "url": _url(a["slug"]),
            "datePublished": a["datePublished"],
            "inLanguage": "ru-RU",
        }
        for a in arts
    ]
    graph = {
        "@context": "https://schema.org",
        "@graph": [
            {
                "@type": "CollectionPage",
                "@id": BASE + "/blog/",
                "url": BASE + "/blog/",
                "name": "Блог о ПДД и экзамене в ГИБДД",
                "description": "Статьи о подготовке к теоретическому экзамену в ГИБДД: разборы правил дорожного движения, изменения законодательства и советы по обучению в автошколе.",
                "inLanguage": "ru-RU",
                "isPartOf": {"@type": "WebSite", "name": "ПДД Россия 2026", "url": BASE + "/"},
                "hasPart": haspart,
            },
            {
                "@type": "BreadcrumbList",
                "itemListElement": [
                    {"@type": "ListItem", "position": 1, "name": "Главная", "item": BASE + "/"},
                    {"@type": "ListItem", "position": 2, "name": "Блог", "item": BASE + "/blog/"},
                ],
            },
        ],
    }

    # Карточки — тот же компактный вид, что и в блоке «Из блога» на главной.
    cards_html = _post_cards_html(arts)

    # Чипы-навигация по кластерам (хаб-страницам) — только те, где есть статьи.
    by_cluster = set(a.get("cluster") for a in arts)
    cat_chips = "\n".join(
        '        <a href="/blog/%s/">%s</a>' % (CLUSTER_META[c][0], html.escape(CLUSTER_META[c][1]))
        for c in CLUSTER_META if c in by_cluster
    )
    cat_nav = ('\n      <div class="glossary-nav">\n%s\n      </div>' % cat_chips) if cat_chips else ""

    page = """<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="UTF-8">
{https}
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Блог о ПДД и экзамене в ГИБДД — ПДД Россия 2026</title>
  <meta name="description" content="Статьи о подготовке к теоретическому экзамену в ГИБДД: разборы правил дорожного движения, изменения законодательства и советы по обучению в автошколе.">
  <link rel="canonical" href="https://pdd-drive.app/blog/">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="ПДД Россия 2026">
  <meta property="og:title" content="Блог о ПДД и экзамене в ГИБДД — ПДД Россия 2026">
  <meta property="og:description" content="Статьи о подготовке к теоретическому экзамену в ГИБДД: разборы правил дорожного движения, изменения законодательства и советы по обучению в автошколе.">
  <meta property="og:url" content="https://pdd-drive.app/blog/">
  <meta property="og:image" content="https://pdd-drive.app/assets/og-image.png?v=2">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta property="og:locale" content="ru_RU">
  <meta name="twitter:card" content="summary_large_image">
  <link rel="icon" type="image/png" href="/assets/favicon.png">
  <link rel="apple-touch-icon" href="/assets/apple-touch-icon.png">
  <link rel="preload" href="/assets/fonts/onest-cyrillic.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="stylesheet" href="/assets/style.css?v=9">
  <link rel="alternate" type="application/rss+xml" title="Блог ПДД Россия 2026" href="/feed.xml">
{ld}
</head>
<body>

{header}

<main>
  <section class="section">
    <div class="container">
      <h1 class="section-title">Блог о ПДД и экзамене в ГИБДД</h1>
      <p class="section-lead">Разборы правил дорожного движения, изменения законодательства и советы по подготовке к экзамену в ГИБДД.</p>{cat_nav}
      <div class="post-grid" style="margin-top:32px">
{cards}
      </div>
    </div>
  </section>
</main>

{footer}

{degrade}
</body>
</html>
""".format(https=HTTPS_ENFORCE_SNIPPET, ld=_jsonld(graph), header=HEADER, cards=cards_html, cat_nav=cat_nav,
           footer=FOOTER, degrade=DEGRADE)

    out = os.path.join(BLOG, "index.html")
    _write(out, page)
    return out


# --- Блок «Из блога» на главной ----------------------------------------------

def render_home_blog(arts=None):
    """Обновляет секцию между <!-- BLOG:START --> и <!-- BLOG:END --> в index.html."""
    if arts is None:
        arts = load_articles()
    path = os.path.join(SITE, "index.html")
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as f:
        s = f.read()
    if "<!-- BLOG:START -->" not in s or "<!-- BLOG:END -->" not in s:
        return None

    cards = _post_cards_html(arts[:3]).replace("<h2>", "<h3>").replace("</h2>", "</h3>")

    block = ""
    if cards:
        block = """
  <section class="section alt" id="blog">
    <div class="container">
      <div class="blog-head">
        <div>
          <p class="kicker">Блог</p>
          <h2 class="section-title">Разборы правил</h2>
          <p class="section-lead">Практические планы подготовки и изменения ПДД простым языком.</p>
        </div>
        <a class="btn btn-ghost" href="/blog/">Все статьи</a>
      </div>
      <div class="post-grid">
{cards}
      </div>
    </div>
  </section>
""".format(cards=cards)

    new = re.sub(r"<!-- BLOG:START -->.*?<!-- BLOG:END -->",
                 "<!-- BLOG:START -->%s  <!-- BLOG:END -->" % block, s, flags=re.S)
    _write(path, new)
    return path


# --- sitemap.xml -------------------------------------------------------------

def render_sitemap(arts=None):
    if arts is None:
        arts = load_articles()
    latest = max([a.get("dateModified", a["datePublished"]) for a in arts], default="2026-07-19")

    rows = [
        ("%s/" % BASE, latest, "weekly", "1.0"),
        ("%s/blog/" % BASE, latest, "weekly", "0.8"),
        ("%s/proverit-znaniya/" % BASE, "2026-07-23", "monthly", "0.9"),
    ]
    for a in arts:
        rows.append((_url(a["slug"]), a.get("dateModified", a["datePublished"]), "monthly", "0.7"))
    by_cluster = set(a.get("cluster") for a in arts)
    for c in CLUSTER_META:
        if c in by_cluster:
            rows.append((_cluster_url(c), latest, "weekly", "0.75"))
    rows.append(("%s/about/" % BASE, "2026-10-22", "monthly", "0.5"))
    rows.append(("%s/links/" % BASE, "2026-08-15", "monthly", "0.4"))
    if os.path.isdir(GLOSSARY_DIR):
        rows.append((GLOSSARY_URL, "2026-07-22", "monthly", "0.6"))
    rows.append(("%s/privacy.html" % BASE, "2026-09-23", "yearly", "0.3"))
    rows.append(("%s/delete-account.html" % BASE, "2026-09-23", "yearly", "0.2"))
    rows.append(("%s/terms.html" % BASE, "2026-12-09", "yearly", "0.3"))
    rows.append(("%s/refund.html" % BASE, "2026-12-09", "yearly", "0.3"))
    rows.append(("%s/tarify/" % BASE, "2026-12-09", "monthly", "0.5"))
    rows.append(("%s/contacts/" % BASE, "2026-12-09", "monthly", "0.5"))

    # обложки статей — в sitemap как image:image (индексация в Картинках)
    covers = {_url(a["slug"]): "%s/blog/%s/%s" % (BASE, a["slug"], a["cover"])
              for a in arts if a.get("cover")}

    body = ['<?xml version="1.0" encoding="UTF-8"?>',
            '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"',
            '        xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">']
    for loc, mod, freq, pri in rows:
        body.append("  <url>")
        body.append("    <loc>%s</loc>" % loc)
        body.append("    <lastmod>%s</lastmod>" % mod)
        body.append("    <changefreq>%s</changefreq>" % freq)
        body.append("    <priority>%s</priority>" % pri)
        if loc in covers:
            body.append("    <image:image><image:loc>%s</image:loc></image:image>" % covers[loc])
        body.append("  </url>")
    body.append("</urlset>")
    out = os.path.join(SITE, "sitemap.xml")
    _write(out, "\n".join(body) + "\n")
    return out


# --- RSS-фид -----------------------------------------------------------------

def render_rss(arts=None):
    """feed.xml: RSS 2.0 — дзен-агрегаторы, Яндекс и часть AI-краулеров любят фиды."""
    if arts is None:
        arts = load_articles()
    items = []
    for a in arts:
        cov = ""
        if a.get("cover"):
            cov = ('\n      <enclosure url="%s/blog/%s/%s" type="image/jpeg" length="0"/>'
                   % (BASE, a["slug"], a["cover"]))
        items.append("""    <item>
      <title>%s</title>
      <link>%s</link>
      <guid isPermaLink="true">%s</guid>
      <pubDate>%s</pubDate>
      <description>%s</description>%s
    </item>""" % (html.escape(a["title"]), _url(a["slug"]), _url(a["slug"]),
                  _rfc822(a["datePublished"]), html.escape(a["description"]), cov))

    feed = """<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">
  <channel>
    <title>Блог ПДД Россия 2026</title>
    <link>%s/blog/</link>
    <atom:link href="%s/feed.xml" rel="self" type="application/rss+xml"/>
    <description>Статьи о ПДД и подготовке к теоретическому экзамену в ГИБДД: знаки, разметка, регламент экзамена, методики подготовки.</description>
    <language>ru</language>
%s
  </channel>
</rss>
""" % (BASE, BASE, "\n".join(items))
    out = os.path.join(SITE, "feed.xml")
    _write(out, feed)
    return out


def _rfc822(iso):
    y, m, d = (int(x) for x in iso.split("-"))
    import calendar
    import datetime
    dt = datetime.date(y, m, d)
    hour = PUBLICATION_HOUR_MSK if dt >= EVENING_SCHEDULE_START else 8
    return "%s, %02d %s %d %02d:00:00 +0300" % (
        ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][dt.weekday()], d,
        calendar.month_abbr[m], y, hour)


# --- llms.txt / llms-full.txt ------------------------------------------------

def _preamble():
    if os.path.isfile(PREAMBLE_PATH):
        with open(PREAMBLE_PATH, encoding="utf-8") as f:
            return f.read().rstrip("\n")
    # запасной вариант — текущий llms.txt до раздела «## Ссылки»
    return "# ПДД Россия 2026\n"


def render_llms(arts=None):
    if arts is None:
        arts = load_articles()
    pre = _preamble()

    # llms.txt = преамбула + раздел «## Категории» + «## Статьи»
    lines = [pre, "",
              "## Инструменты", "",
              "- [Проверьте знание ПДД](%s/proverit-znaniya/): бесплатный интерактивный "
              "мини-тест из 12 вопросов официальной базы билетов ГИБДД с разбором "
              "каждого ответа, без регистрации." % BASE, ""]
    by_cluster = set(a.get("cluster") for a in arts)
    active_clusters = [c for c in CLUSTER_META if c in by_cluster]
    if active_clusters:
        lines += ["## Категории блога", ""]
        for c in active_clusters:
            slug, title, lead = CLUSTER_META[c]
            lines.append("- [%s](%s/blog/%s/): %s" % (title, BASE, slug, lead))
        lines.append("")
    lines += ["## Статьи", ""]
    for a in arts:
        lines.append("- [%s](%s): %s" % (a["title"], _url(a["slug"]), a["description"]))
    categories, _ = _load_glossary()
    if categories:
        n = sum(len(terms) for _, terms in categories)
        lines += ["", "## Словарь терминов", "",
                  "- [Словарь терминов ПДД](%s): %d точных определений терминов ПДД "
                  "(знаки, разметка, манёвры, скорость, документы)." % (GLOSSARY_URL, n)]
    lines += ["", "## Полные тексты", "",
              "- [llms-full.txt](%s/llms-full.txt): полный текст всех статей блога "
              "одним файлом, без HTML-разметки." % BASE]
    _write(os.path.join(SITE, "llms.txt"), "\n".join(lines) + "\n")

    # llms-full.txt = преамбула + полный текст статей и словарь терминов в маркдауне
    full = [pre]
    if categories:
        full += ["", "## Словарь терминов ПДД", ""]
        for label, terms in categories:
            full.append("### %s" % label)
            full.append("")
            for t in terms:
                full.append("**%s** — %s" % (t["term"], _strip_tags(t["definition"])))
            full.append("")
    full += ["", "## Статьи (полный текст)", ""]
    for a in arts:
        full.append("---")
        full.append("")
        full.append("# %s" % a["title"])
        full.append("")
        full.append("_Опубликовано: %s. %s_" % (_fmt_date(a["datePublished"]), _url(a["slug"])))
        full.append("")
        full.append(_html_to_md(a["bodyHtml"]))
        if a.get("faq"):
            full.append("")
            full.append("## Частые вопросы")
            full.append("")
            for q in a["faq"]:
                full.append("### %s" % q["q"])
                full.append("")
                full.append(_strip_tags(q["aHtml"]))
                full.append("")
    _write(os.path.join(SITE, "llms-full.txt"), "\n".join(full).rstrip("\n") + "\n")


# --- Полный ре-генератор -----------------------------------------------------

def regen_all(today=None):
    arts = load_articles(today=today)
    public_slugs = {a["slug"] for a in arts}
    # Старые HTML будущих статей нельзя оставить доступными по прямому URL.
    for article in load_articles(include_drafts=True):
        if article["slug"] not in public_slugs:
            stale = os.path.join(BLOG, article["slug"], "index.html")
            if os.path.isfile(stale):
                os.remove(stale)
    for a in arts:
        render_article(a["slug"], all_published=arts)
    render_blog_index(arts)
    render_cluster_hubs(arts)
    render_home_blog(arts)
    render_glossary()
    render_sitemap(arts)
    render_rss(arts)
    render_llms(arts)
    return [a["slug"] for a in arts]


def clean_public_copy(destination, today=None):
    """Будущим статьям оставить только обложку для календаря, без текста/HTML."""
    destination = os.path.realpath(destination)
    if destination == os.path.realpath(SITE):
        raise ValueError("Нельзя очищать исходный каталог сайта")
    if not os.path.isfile(os.path.join(destination, "index.html")):
        raise ValueError("Ожидается копия сайта с index.html")
    for article in load_articles(include_drafts=True):
        if not is_article_public(article, today):
            path = os.path.join(destination, "blog", article["slug"])
            if os.path.isdir(path):
                cover = article.get("cover")
                day = article.get("datePublished", "")
                try:
                    valid_day = datetime.date.fromisoformat(day).isoformat() == day
                except (TypeError, ValueError):
                    valid_day = False
                scheduled_cover = (article.get("published") and valid_day
                                   and day > (today or publication_day())
                                   and isinstance(cover, str) and cover
                                   and os.path.basename(cover) == cover
                                   and os.path.splitext(cover)[1].lower() in {".jpg", ".jpeg", ".png", ".webp", ".avif", ".gif"}
                                   and os.path.isfile(os.path.join(path, cover)))
                if not scheduled_cover:
                    shutil.rmtree(path)
                    continue
                for name in os.listdir(path):
                    if name == cover:
                        continue
                    entry = os.path.join(path, name)
                    if os.path.isdir(entry):
                        shutil.rmtree(entry)
                    else:
                        os.remove(entry)
    # Удаляем и ранее выложенные исходники: rsync exclude сам их не удалит.
    blog_copy = os.path.join(destination, "blog")
    if os.path.isdir(blog_copy):
        for root, _, files in os.walk(blog_copy):
            if "source.json" in files:
                os.remove(os.path.join(root, "source.json"))


# --- Утилиты -----------------------------------------------------------------

def _write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # писать только при изменении — идемпотентность и стабильный mtime
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as f:
            if f.read() == text:
                return
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


_TAG_RE = re.compile(r"<[^>]+>")


def _strip_tags(s):
    return html.unescape(_TAG_RE.sub("", s)).strip()


def _html_to_md(body):
    """Грубая, но достаточная конвертация bodyHtml → markdown для llms-full."""
    s = body
    s = re.sub(r"<h2[^>]*>(.*?)</h2>", lambda m: "\n## " + _strip_tags(m.group(1)) + "\n", s, flags=re.S)
    s = re.sub(r"<h3[^>]*>(.*?)</h3>", lambda m: "\n### " + _strip_tags(m.group(1)) + "\n", s, flags=re.S)
    s = re.sub(r'<div class="note"[^>]*>(.*?)</div>', lambda m: "\n> " + _strip_tags(m.group(1)) + "\n", s, flags=re.S)
    s = re.sub(r"<li[^>]*>(.*?)</li>", lambda m: "- " + _strip_tags(m.group(1)) + "\n", s, flags=re.S)
    # таблицы: строки через " | "
    def _row(m):
        cells = re.findall(r"<t[hd][^>]*>(.*?)</t[hd]>", m.group(1), flags=re.S)
        return "| " + " | ".join(_strip_tags(c) for c in cells) + " |\n"
    s = re.sub(r"<tr[^>]*>(.*?)</tr>", _row, s, flags=re.S)
    s = re.sub(r"</?(ul|ol|table|tbody|thead)[^>]*>", "", s)
    s = re.sub(r"<p[^>]*>(.*?)</p>", lambda m: "\n" + _strip_tags(m.group(1)) + "\n", s, flags=re.S)
    s = _TAG_RE.sub("", s)
    s = html.unescape(s)
    s = "\n".join(line.rstrip() for line in s.splitlines())
    s = re.sub(r"\n{3,}", "\n\n", s)
    return s.strip()


# --- migrate: готовая страница → source.json ---------------------------------

def migrate(slug):
    """Разобрать blog/<slug>/index.html в source.json (одноразово)."""
    path = os.path.join(BLOG, slug, "index.html")
    with open(path, encoding="utf-8") as f:
        s = f.read()

    def _find(pat, default=""):
        m = re.search(pat, s, flags=re.S)
        return m.group(1).strip() if m else default

    title = _find(r"<h1>(.*?)</h1>")
    short = _find(r"<title>(.*?)</title>")
    desc = _find(r'<meta name="description" content="(.*?)">')
    pub = _find(r'article:published_time" content="(.*?)"', "2026-07-19")
    mins_m = re.search(r"~(\d+)\s*мин", s)
    mins = int(mins_m.group(1)) if mins_m else 6

    # body = от </header> внутри article до <h2>Частые вопросы</h2>
    art = _find(r'<article class="prose">(.*?)</article>')
    after_header = art.split("</header>", 1)[1] if "</header>" in art else art
    body = re.split(r"<h2>\s*Частые вопросы\s*</h2>", after_header)[0]
    # выкинуть возможный блок «Читайте также»
    body = re.sub(r'<div class="note">\s*<strong>Читайте также.*?</div>', "", body, flags=re.S)
    body = body.strip()

    # faq: пары h3/p после «Частые вопросы»
    faq = []
    faq_zone = ""
    m = re.search(r"<h2>\s*Частые вопросы\s*</h2>(.*)$", after_header, flags=re.S)
    if m:
        faq_zone = m.group(1)
        for qm in re.finditer(r"<h3>(.*?)</h3>\s*<p>(.*?)</p>", faq_zone, flags=re.S):
            faq.append({"q": _strip_tags(qm.group(1)), "aHtml": qm.group(2).strip()})

    src = {
        "schema": 1, "slug": slug, "title": title, "shortTitle": short,
        "description": desc, "datePublished": pub, "dateModified": pub,
        "readingMinutes": mins, "cover": None, "coverAlt": None,
        "bodyHtml": body, "faq": faq, "published": True,
    }
    out = os.path.join(BLOG, slug, "source.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(src, f, ensure_ascii=False, indent=2)
    return out


# --- Словарь терминов (/slovar-pdd/) ------------------------------------------

GLOSSARY_DIR = os.path.join(SITE, "glossary_data")
GLOSSARY_URL = "%s/slovar-pdd/" % BASE
GLOSSARY_BATCHES = [
    ("batch-signs-priority.json", "Знаки и приоритет"),
    ("batch-markings-lanes.json", "Разметка и полосы"),
    ("batch-maneuvers.json", "Манёвры и остановка"),
    ("batch-speed-distance.json", "Скорость, дистанция и дорога"),
    ("batch-docs-exam.json", "Документы и экзамен"),
    ("batch-special.json", "Особые ситуации"),
]


def _load_glossary():
    """Список (category_label, [terms...]) + карта slug -> название термина."""
    categories = []
    by_slug = {}
    for fname, label in GLOSSARY_BATCHES:
        path = os.path.join(GLOSSARY_DIR, fname)
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        terms = data["terms"]
        categories.append((label, terms))
        for t in terms:
            by_slug[t["slug"]] = t["term"]
    return categories, by_slug


def render_glossary():
    categories, by_slug = _load_glossary()
    if not categories:
        return None

    all_terms = [t for _, terms in categories for t in terms]
    article_titles = {_url(a["slug"]).replace(BASE, ""): (a.get("shortTitle") or a["title"])
                      for a in load_articles()}

    nav_items = "\n".join(
        '        <a href="#cat-%d">%s</a>' % (i, html.escape(label))
        for i, (label, _) in enumerate(categories)
    )

    sections = []
    for i, (label, terms) in enumerate(categories):
        cards = []
        for t in terms:
            see_also = ""
            sa_slug = t.get("seeAlso")
            if sa_slug and sa_slug in by_slug:
                see_also = ('\n          <p class="see-also">См. также: '
                            '<a href="#%s">%s</a></p>' % (sa_slug, html.escape(by_slug[sa_slug])))
            article_link = ""
            art_url = t.get("article")
            if art_url and art_url in article_titles:
                article_link = ('\n          <p class="read-more">'
                                 '<a href="%s">Подробнее: %s →</a></p>'
                                 % (art_url, html.escape(article_titles[art_url])))
            cards.append(
                '        <article class="term-card" id="%s">\n'
                '          <h3>%s</h3>\n'
                '          <p>%s</p>%s%s\n'
                '        </article>' % (t["slug"], html.escape(t["term"]), t["definition"], see_also, article_link)
            )
        sections.append(
            '      <h2 id="cat-%d">%s</h2>\n'
            '      <div class="term-list">\n%s\n      </div>' % (i, html.escape(label), "\n".join(cards))
        )

    defined_terms = [
        {
            "@type": "DefinedTerm",
            "name": t["term"],
            "description": _strip_tags(t["definition"]),
            "url": "%s#%s" % (GLOSSARY_URL, t["slug"]),
            "inDefinedTermSet": GLOSSARY_URL,
        }
        for t in all_terms
    ]
    term_set = {
        "@context": "https://schema.org",
        "@type": "DefinedTermSet",
        "name": "Словарь терминов ПДД",
        "description": "Определения ключевых терминов Правил дорожного движения РФ: знаки, разметка, манёвры, скорость и документы.",
        "url": GLOSSARY_URL,
        "inLanguage": "ru-RU",
        "hasDefinedTerm": defined_terms,
    }
    breadcrumb = {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "Главная", "item": BASE + "/"},
            {"@type": "ListItem", "position": 2, "name": "Словарь терминов", "item": GLOSSARY_URL},
        ],
    }

    title = "Словарь терминов ПДД — определения простыми словами"
    desc = ("%d терминов ПДД с точными определениями: обгон и опережение, остановка и стоянка, "
            "главная и второстепенная дорога, разметка, манёвры и документы." % len(all_terms))

    page = """<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="UTF-8">
{https}
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{title}</title>
  <meta name="description" content="{desc}">
  <link rel="canonical" href="{url}">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="ПДД Россия 2026">
  <meta property="og:title" content="{title}">
  <meta property="og:description" content="{desc}">
  <meta property="og:url" content="{url}">
  <meta property="og:image" content="{base}/assets/og-image.png?v=2">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta property="og:locale" content="ru_RU">
  <meta name="twitter:card" content="summary_large_image">
  <link rel="icon" type="image/png" href="/assets/favicon.png">
  <link rel="apple-touch-icon" href="/assets/apple-touch-icon.png">
  <link rel="preload" href="/assets/fonts/onest-cyrillic.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="stylesheet" href="/assets/style.css?v=9">
  <link rel="alternate" type="application/rss+xml" title="Блог ПДД Россия 2026" href="/feed.xml">
{ld1}
{ld2}
</head>
<body>

{header}

<main>
  <section class="section">
    <div class="container">
      <nav class="breadcrumbs"><a href="/">Главная</a> / Словарь терминов</nav>
      <h1 class="section-title" style="text-align:left">Словарь терминов ПДД</h1>
      <p class="section-lead" style="text-align:left;margin-left:0">{count} терминов из Правил дорожного движения РФ — точные определения простыми словами, с примерами и перекрёстными ссылками.</p>
      <div class="glossary-nav">
{nav}
      </div>
{sections}
      <div class="note" style="margin-top:32px">
        Тренируйте эти термины на практике в бесплатном приложении «<a href="https://play.google.com/store/apps/details?id=ru.pdd.pdd_app" rel="noopener">ПДД Россия 2026</a>»: билеты с пояснением к каждому вопросу и справочник ПДД. Смотрите также <a href="/blog/">блог</a> — подробные разборы тем.
      </div>
    </div>
  </section>
</main>

{footer}

{degrade}
</body>
</html>
""".format(
        https=HTTPS_ENFORCE_SNIPPET,
        title=html.escape(title), desc=html.escape(desc), url=GLOSSARY_URL, base=BASE,
        ld1=_jsonld(term_set), ld2=_jsonld(breadcrumb),
        header=HEADER, count=len(all_terms), nav=nav_items,
        sections="\n\n".join(sections), footer=FOOTER, degrade=DEGRADE,
    )

    out_dir = os.path.join(SITE, "slovar-pdd")
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, "index.html")
    _write(out, page)
    return out


# --- CLI ---------------------------------------------------------------------

if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "regen"
    if cmd == "regen":
        slugs = regen_all()
        print("regen: %d статей → %s" % (len(slugs), ", ".join(slugs)))
    elif cmd == "migrate":
        out = migrate(sys.argv[2])
        print("migrate → %s" % out)
    elif cmd == "clean-public" and len(sys.argv) == 3:
        clean_public_copy(sys.argv[2])
    else:
        print("usage: generator.py [regen|migrate <slug>|clean-public <copy-directory>]")
        sys.exit(1)
