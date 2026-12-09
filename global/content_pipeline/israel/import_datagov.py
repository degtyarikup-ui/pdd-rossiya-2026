#!/usr/bin/env python3
"""Normalize official Israel Ministry of Transport (data.gov.il) XML theory datasets into pdd_core JSON.

Official datasets (Open Data License — commercial use permitted with attribution):
  - Russian (tqru): https://data.gov.il/dataset/tqru
  - Hebrew  (tqhe): https://data.gov.il/dataset/tqhe

Usage:
  python3 content_pipeline/israel/import_datagov.py \
      --xml ru=content_pipeline/israel/raw/tqru.xml \
      --xml he=content_pipeline/israel/raw/tqhe.xml \
      --out apps/israel/assets/content/full_bank.json
"""

import argparse
import html
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

LI_RE = re.compile(r"<li[^>]*>(.*?)</li>", re.IGNORECASE | re.DOTALL)
CORRECT_SPAN_RE = re.compile(r'id=["\']correctAnswer\d+["\']', re.IGNORECASE)
IMG_RE = re.compile(r'<img[^>]+src=["\']([^"\']+)["\']', re.IGNORECASE)
TAG_RE = re.compile(r"<[^>]+>")


def clean_html(s: str) -> str:
    return re.sub(r"\s+", " ", html.unescape(TAG_RE.sub(" ", s))).strip()


def parse_xml(path: Path) -> dict[str, dict]:
    tree = ET.parse(path)
    root = tree.getroot()
    items = {}
    for item in root.findall(".//item"):
        title = (item.findtext("title") or "").strip()
        desc = item.findtext("description") or ""
        category = (item.findtext("category") or "general").strip()

        # Official title usually starts with question number, e.g. "0001. ..."
        m = re.match(r"^(\d+)[.\s-]+(.*)$", title)
        qid = m.group(1).zfill(4) if m else title
        qtext = m.group(2).strip() if m else title

        raw_lis = LI_RE.findall(desc)
        answers = []
        correct_idx = None
        for idx, li in enumerate(raw_lis):
            if CORRECT_SPAN_RE.search(li):
                correct_idx = idx
            answers.append(clean_html(li))

        img_match = IMG_RE.search(desc)
        image_url = img_match.group(1) if img_match else None

        if not answers or correct_idx is None:
            continue

        items[qid] = {
            "topic": category,
            "text": qtext,
            "answers": answers,
            "correctIndex": correct_idx,
            "imageUrl": image_url,
        }
    return items


def main():
    parser = argparse.ArgumentParser(description="Import data.gov.il XML theory banks into pdd_core JSON.")
    parser.add_argument("--xml", action="append", required=True, help="lang=path/to/file.xml (repeatable)")
    parser.add_argument("--out", required=True, help="Output JSON path")
    parser.add_argument("--version", default="2026.12", help="Bank version tag")
    args = parser.parse_args()

    by_lang: dict[str, dict[str, dict]] = {}
    for spec in args.xml:
        lang, path_str = spec.split("=", 1)
        by_lang[lang.strip()] = parse_xml(Path(path_str))

    all_ids = sorted({qid for d in by_lang.values() for qid in d.keys()})
    questions = []
    for qid in all_ids:
        translations = {}
        correct_idx = None
        image_url = None
        topic_id = "general"
        for lang, data in by_lang.items():
            entry = data.get(qid)
            if not entry:
                continue
            if correct_idx is None:
                correct_idx = entry["correctIndex"]
                topic_id = re.sub(r"[^a-z0-9_]+", "_", entry["topic"].lower()).strip("_") or "general"
            if image_url is None and entry["imageUrl"]:
                image_url = entry["imageUrl"]
            translations[lang] = {
                "topic": entry["topic"],
                "text": entry["text"],
                "answers": entry["answers"],
                "explanation": "",
            }
        if correct_idx is None or not translations:
            continue
        q = {
            "id": f"il_{qid}",
            "topicId": topic_id,
            "mode": "singleChoice",
            "correctIndex": correct_idx,
            "translations": translations,
        }
        if image_url:
            q["imageUrl"] = image_url
        questions.append(q)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "countryCode": "il",
        "version": args.version,
        "sourceName": "Israel Ministry of Transport (data.gov.il)",
        "questions": questions,
    }
    out_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Wrote {len(questions)} questions ({', '.join(by_lang.keys())}) -> {out_path}")


if __name__ == "__main__":
    main()
