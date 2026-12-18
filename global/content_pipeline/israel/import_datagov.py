#!/usr/bin/env python3
"""Build the Israel app's offline assets. Run with --download on first use."""

import argparse
import hashlib
import html
import json
from pathlib import Path
import re
import subprocess
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parent
RAW = ROOT / "raw"
CONTENT = ROOT.parents[1] / "apps/israel/assets/content"
# data.gov.il public resource links and SHA-256 of the reviewed XML snapshots.
SOURCES = {
    "ru": (
        "606c6ab9-a46e-401b-85d0-1d6167a93720/resource/015277d8-e3d7-4de0-b62b-d3e7eb1fea03/download/theoryexamru_data_yellow.xml",
        "e29db456c1a1a65480abeda3f9c5f3d8b2fbae93ba6df5f480ddf717c4fe08f7",
    ),
    "he": (
        "618dd157-8df3-43e7-bf9a-00974b4919e9/resource/8c0f314f-583d-48b6-9f5f-4483d95f6848/download/theoryexamhe-data.xml",
        "2e62afd833a5615eb16348b98df3b81e9498084f743d05d5990cf6c27c70e1b7",
    ),
    "en": (
        "98e9fc82-6035-4f6c-9160-ed7d254da78f/resource/93319b59-3ffd-424e-9e76-e938a3aa0cd6/download/theoryexamen_data_yellow.xml",
        "c81f7986944209864b029205c923e0a58b68b9042f6dc070bdd017b6b32742cf",
    ),
}
# Only the ministry JPEGs are read from the mirror. No external code is run.
REVISION = "729fb2a4d70d551ff6028ed902441d8048e8eef1"
MIRROR = f"https://codeload.github.com/Sergey-Bar/lamed-plus/zip/{REVISION}"
MEDIA_HASH = "a4c24efaea02a9dafd98ce206e66fb5a1365c8e1e57b8327630d345eae8278a2"
TOPICS = {
    "traffic_laws": ("Правила", "חוקי התנועה", "Rules and Regulations"),
    "safety": ("Безопасность", "בטיחות", "Safety"),
    "signs": ("Знаки и Разметка", "תמרורים", "Traffic Signs"),
    "vehicle": ("Элементы Конструкции T.C", "הכרת הרכב", "Know Your Vehicle"),
}


def clean(value):
    return " ".join(html.unescape(re.sub(r"<[^>]+>", " ", value)).split())


def parse_xml(path):
    items = {}
    for item in ET.parse(path).findall(".//item"):
        title = (item.findtext("title") or "").strip()
        match = re.fullmatch(r"(\d{4})\.\s*(.+)", title, re.S)
        if not match:
            raise ValueError(f"{path}: invalid title {title[:20]}")
        qid, text = match.groups()
        desc = item.findtext("description") or ""
        topic = (item.findtext("category") or "").strip()
        topic_id = next((key for key, names in TOPICS.items() if topic in names), None)
        rows = re.findall(r"<li\b[^>]*>(.*?)</li>", desc, re.I | re.S)
        answers = [clean(row) for row in rows]
        correct = [i for i, row in enumerate(rows) if f'id="correctAnswer{qid}"' in row]
        # The ministry uses Cyrillic В even in the Hebrew and English files.
        classes = re.findall(r"«([^»]+)»", desc.partition("</ul>")[2].replace("В", "B"))
        images = re.findall(r'<img\b[^>]*src="https?://tqpic\.mot\.gov\.il/(\d+\.jpg)"', desc)
        if (qid in items or not topic_id or not clean(text) or len(rows) != 4
                or not all(answers) or len(correct) != 1 or not classes
                or not set(classes) <= {"A", "B", "C", "C1", "1", "D"}
                or len(images) != desc.count("<img") or len(images) > 1):
            raise ValueError(f"{path}: malformed or duplicate item {qid}")
        items[qid] = {
            "topicId": topic_id, "image": images[0] if images else None,
            "correctIndex": correct[0],
            "content": {"topic": topic, "text": clean(text), "answers": answers,
                        "licenseClasses": classes},
        }
    if not items:
        raise ValueError(f"{path}: no questions")
    return items


def merge(banks):
    questions = {}
    for lang, items in banks.items():
        for qid, entry in items.items():
            question = questions.setdefault(qid, {
                "id": f"il_{qid}", "topicId": entry["topicId"], "mode": "singleChoice",
                "correctIndex": entry["correctIndex"], "translations": {},
                "image": entry["image"],
            })
            if any(question[k] != entry[k] for k in ("topicId", "image")):
                raise ValueError(f"{lang}/{qid}: topic or image mismatch")
            # pdd_core has one answer key per question. Align only the correct
            # position, preserving every option and the original marked text.
            content = entry["content"]
            answers = content["answers"].copy()
            src, dst = entry["correctIndex"], question["correctIndex"]
            answers[dst], answers[src] = answers[src], answers[dst]
            question["translations"][lang] = {**content, "answers": answers}
    return [questions[key] for key in sorted(questions)]


def read_images(archive):
    images = {}
    digest = hashlib.sha256()
    with zipfile.ZipFile(archive) as z:
        for path in sorted(z.namelist()):
            if not re.fullmatch(rf"lamed-plus-{REVISION}/public/assets/official/\d+\.jpg", path):
                continue
            name = Path(path).name
            data = z.read(path)
            digest.update(name.encode())
            digest.update(data)
            images[name] = data
    if digest.hexdigest() != MEDIA_HASH:
        raise ValueError("Image archive does not match the reviewed snapshot")
    return images


def download(url, dest):
    temp = dest.with_suffix(".part")
    subprocess.run(["curl", "-fsS", "--max-time", "120", "--retry", "2",
                    url, "-o", str(temp)], check=True)
    temp.replace(dest)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--download", action="store_true", help="Fetch pinned XML and image archive")
    parser.add_argument("--xml", action="append", help="Custom lang=path.xml (repeatable, unpinned)")
    parser.add_argument("--out", type=Path, default=CONTENT / "full_bank.json")
    parser.add_argument("--version", default="xml-ru2019-he2021-en2019")
    args = parser.parse_args()
    archive = RAW / "images.zip"
    if args.download:
        RAW.mkdir(exist_ok=True)
        for lang, (resource, _) in SOURCES.items():
            download("https://data.gov.il/dataset/" + resource, RAW / f"tq{lang}.xml")
        download(MIRROR, archive)
    files = {lang: RAW / f"tq{lang}.xml" for lang in SOURCES}
    if args.xml:
        files = dict(spec.split("=", 1) for spec in args.xml)
    else:
        for lang, path in files.items():
            if hashlib.sha256(path.read_bytes()).hexdigest() != SOURCES[lang][1]:
                raise ValueError(f"{path}: XML changed, review before updating the snapshot")
    banks = {lang: parse_xml(path) for lang, path in files.items()}
    questions = merge(banks)
    images = read_images(archive)
    used = set()
    for q in questions:
        name = q.pop("image")
        if name:
            if name not in images:
                raise ValueError(f"Missing image {name}")
            used.add(name)
            q["imageAsset"] = f"assets/content/media/{name}"
    media = args.out.parent / "media"
    media.mkdir(parents=True, exist_ok=True)
    for name in used:
        (media / name).write_bytes(images[name])
    payload = {"countryCode": "il", "version": args.version, "questions": questions,
               "sourceName": "Israel Ministry of Transport and Road Safety (data.gov.il, CC BY)",
               "datasets": [f"https://data.gov.il/dataset/tq{lang}" for lang in banks],
               "imageMirror": MIRROR}
    temp = args.out.with_suffix(".tmp")
    temp.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
    temp.replace(args.out)
    print({lang: len(bank) for lang, bank in banks.items()})
    print(f"{len(questions)} IDs, {len(used)} images -> {args.out}")


if __name__ == "__main__":
    main()
