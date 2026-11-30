"""Pack the public repository's article sources for the private site renderer."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import urllib.request

SITE = Path(__file__).resolve().parents[2] / "web_landing/ru"
MEDIA_SUFFIXES = {".jpg", ".jpeg", ".png", ".gif", ".webp", ".svg", ".avif"}


def pack(revision):
    if not re.fullmatch("[0-9a-f]{40}", revision):
        raise ValueError("Expected an immutable Git revision")
    sources = {}
    media = {}
    for path in sorted((SITE / "blog").glob("*/source.json")):
        article = json.loads(path.read_text())
        slug = path.parent.name
        if article["slug"] != slug or not re.fullmatch("[a-z0-9]+(?:-[a-z0-9]+)*", slug):
            raise ValueError("Invalid article slug: " + slug)
        sources[slug] = article
        media[slug] = sorted(f.name for f in path.parent.iterdir() if f.is_file() and f.suffix.lower() in MEDIA_SUFFIXES)
        if article.get("cover") and article["cover"] not in media[slug]:
            raise ValueError("Missing cover: " + slug)
    if not sources:
        raise ValueError("No sources")
    return {"schema": 1, "revision": revision, "sources": sources, "media": media,
            "home": (SITE / "index.html").read_text(),
            "preamble": Path(__file__).with_name("llms_preamble.md").read_text(),
            "glossary": {f.name: json.loads(f.read_text()) for f in sorted((SITE / "glossary_data").glob("batch-*.json"))}}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument("--output", type=Path)
    target.add_argument("--upload", action="store_true")
    args = parser.parse_args()
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    edition = pack(revision)
    encoded = json.dumps(edition, ensure_ascii=False, separators=(",", ":")).encode()
    if args.output:
        args.output.write_bytes(encoded)
    else:
        request = urllib.request.Request("https://pdd-drive.app/_internal/blog-edition", method="PUT", data=encoded,
            headers={"Authorization": "Bearer " + os.environ["BLOG_EDITION_TOKEN"],
                     "Content-Type": "application/json", "User-Agent": "PDD-Blog-Publisher/1.0"})
        with urllib.request.urlopen(request, timeout=75) as response:
            if response.status != 200 or json.load(response).get("revision") != revision:
                raise RuntimeError("The primary site did not acknowledge this revision")
    print(f"Staged {len(edition['sources'])} article sources at {revision[:12]}")
