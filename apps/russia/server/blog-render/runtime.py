"""Render the primary site's public blog from a staged edition and the admin calendar."""
import json
import re
from pathlib import Path

import generator as gen
from web_security import secure_html

ROOT = Path("/tmp/pdd-blog")
INDEXES = {"/": "index.html", "/index.html": "index.html", "/blog/": "blog/index.html",
           "/blog/index.html": "blog/index.html", "/feed.xml": "feed.xml", "/sitemap.xml": "sitemap.xml",
           "/llms.txt": "llms.txt", "/llms-full.txt": "llms-full.txt"}


class Edition:
    def __init__(self, data):
        self.revision = data["revision"]
        self.sources = data["sources"]
        self.media = data["media"]
        self.home = data["home"]
        self.home_path = ROOT / "index.html"
        self.home_path.parent.mkdir(parents=True, exist_ok=True)
        gen.SITE = str(ROOT)
        gen.BLOG = str(ROOT / "blog")
        gen.PREAMBLE_PATH = str(ROOT / "preamble.md")
        gen.GLOSSARY_DIR = str(ROOT / "glossary")
        Path(gen.PREAMBLE_PATH).write_text(data["preamble"])
        glossary = Path(gen.GLOSSARY_DIR)
        glossary.mkdir(exist_ok=True)
        for name, _ in gen.GLOSSARY_BATCHES:
            (glossary / name).write_text(json.dumps(data["glossary"][name]))
        self.hubs = {"/blog/" + spec[0] + "/": cluster for cluster, spec in gen.CLUSTER_META.items()}
        self.state = None
        self.outputs = {}

    def sync(self, schedule, now):
        day = gen.publication_day(now)
        if (day, schedule) == self.state:
            return
        payload = json.loads(schedule)
        rows = payload["articles"]
        if payload.get("schema") != 1 or payload.get("complete") is not True or payload.get("count") != len(rows):
            raise ValueError("Incomplete blog calendar")
        self.rows = {r["slug"]: r for r in rows}
        self.articles = {}
        for slug, source in self.sources.items():
            row = self.rows.get(slug)
            if row and gen.is_article_public(row, day):
                pub = row["datePublished"]
                # Do not report the original future plan as a later modification after a reschedule.
                changed = source.get("dateModified") or pub
                if changed == source["datePublished"]:
                    changed = pub
                self.articles[slug] = dict(source, published=True, datePublished=pub, dateModified=max(pub, changed))
        self.ordered = sorted(self.articles.values(), key=lambda a: a["slug"])
        self.ordered.sort(key=lambda a: a["datePublished"], reverse=True)
        self.state = (day, schedule)
        self.outputs.clear()

    def serve(self, path):
        # Internal result is (HTTP status, content type, document or pinned media path).
        if path == "/blog" or path.rstrip("/") + "/" in self.hubs and not path.endswith("/"):
            return (308, "redirect", path + "/")
        if path.endswith("/index.html") and path.startswith("/blog/"):
            path = path[:-len("index.html")]
        if path in self.outputs:
            return self.outputs[path]
        if path in self.hubs:
            if not any(a.get("cluster") == self.hubs[path] for a in self.ordered):
                return (404, "text/plain", "Not found")
            gen.render_cluster_hubs(self.ordered)
            file = ROOT / path.lstrip("/") / "index.html"
        elif path in INDEXES:
            filename = INDEXES[path]
            if filename == "index.html":
                self.home_path.write_text(self.home)
                gen.render_home_blog(self.ordered)
            elif filename == "blog/index.html":
                gen.render_blog_index(self.ordered)
            elif filename == "sitemap.xml":
                gen.render_sitemap(self.ordered)
            elif filename == "feed.xml":
                gen.render_rss(self.ordered)
            else:
                gen.render_llms(self.ordered)
            file = ROOT / filename
        else:
            match = re.fullmatch(r"/blog/([a-z0-9]+(?:-[a-z0-9]+)*)(?:/([^/]*))?", path)
            if not match:
                return (404, "text/plain", "Not found")
            slug, asset = match.groups()
            row = self.rows.get(slug)
            source = self.sources.get(slug)
            if not row or not row["published"] or not source:
                return (404, "text/plain", "Not found")
            article = self.articles.get(slug)
            if asset:
                if asset not in self.media[slug] or (not article and asset != source.get("cover")):
                    return (404, "text/plain", "Not found")
                return (200, "media", self.revision + "/" + slug + "/" + asset)
            if not article:
                return (404, "text/plain", "Not found")
            if asset is None:
                return (308, "redirect", path + "/")
            file = Path(gen.render_article(slug, self.ordered, source=article, public=True))
        doc = file.read_text()
        if file.suffix == ".html":
            response = (200, "text/html", secure_html(doc))
        else:
            response = (200, "application/xml" if file.suffix == ".xml" else "text/plain", doc)
        self.outputs[path] = response
        return response
