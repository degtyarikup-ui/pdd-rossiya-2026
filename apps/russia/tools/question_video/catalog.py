"""Build a local RU/AB production queue and prepare private, theme-independent lessons. No uploads."""

import argparse
import csv
import hashlib
import json
from pathlib import Path
import re
import subprocess
import shutil

if __package__:
    from .startup import measure
else:
    from startup import measure

APP = Path(__file__).resolve().parents[2]
COUNTRY = APP / "assets/countries/ru"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def revision(question):
    source = {key: question[key] for key in
              ("question", "answers", "comment", "image", "pddPoints")}
    image = question["image"]
    if image and image != "no_image":
        path = COUNTRY / "images/questions_ab" / (image + ".webp")
        source["imageSha256"] = digest(path.read_bytes())
    raw = json.dumps(source, sort_keys=True, ensure_ascii=False, separators=(",", ":"))
    return digest(raw.encode())


def streams(file):
    output = subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(file)])
    return json.loads(output)["streams"]


def inspect_lesson(root, spec):
    name = spec["basename"]
    if not re.fullmatch("[a-z0-9_]+", name) or not isinstance(spec["version"], int) or spec["version"] < 1:
        raise ValueError(f"Invalid name or version for {name}")
    video = root / (name + ".mp4")
    v, a = streams(video)
    if (v["codec_name"], a["codec_name"], v["width"], v["height"], v["pix_fmt"]) != (
            "h264", "aac", 1440, 1080, "yuv420p"):
        raise ValueError(f"Expected packed-v1 H.264 color + mask and AAC for {video}")
    if v["r_frame_rate"] != "30/1" or abs(float(a["duration"]) - float(v["duration"])) > 1/30:
        raise ValueError(f"Unexpected frame rate or audio offset for {video}")
    if any(abs(float(s["start_time"])) > 1/30 for s in (v, a)):
        raise ValueError(f"Lead-in gap in {video}")
    duration = round(float(v["duration"]) * 1000)
    if not 1024 <= video.stat().st_size <= 12000000:
        raise ValueError(f"Invalid size for {name}")
    end = 0
    if not 1 <= len(spec["captions"]) <= 120:
        raise ValueError(f"Check captions for {name}")
    for cue in spec["captions"]:
        if not (isinstance(cue["start"], int) and isinstance(cue["end"], int)
                and end <= cue["start"] < cue["end"] <= duration and 0 < len(cue["text"]) <= 200):
            raise ValueError(f"Invalid caption for {name}")
        end = cue["end"]
    stats = measure(video)
    return {"version": spec["version"], "durationMs": duration, "format": "packed-v1",
            "captions": spec["captions"], "bytes": stats["bytes"],
            "startupBytes": stats["startupBytes"], "sha256": digest(video.read_bytes())}


def index_by_id(entries):
    result = {}
    for entry in entries:
        key = entry["questionId"]
        if not key or key in result:
            raise ValueError(f"Missing or duplicate lesson ID {key}")
        result[key] = entry
    return result


def build(tickets, lessons, media):
    pending = index_by_id(lessons)
    rows, preview, seen, numbers = [], [], set(), set()
    for ticket in tickets:
        for question in ticket["questions"]:
            # Match Question.fromJson. Several source IDs describe different illustrations.
            key = question.get("variantId", question["id"])
            number = (ticket["number"], question["questionNumber"])
            if not key or key in seen or number in numbers or number[0] != question["ticketNumber"]:
                raise ValueError(f"Ambiguous variant or position at {number} ({key})")
            seen.add(key)
            numbers.add(number)
            correct = [i for i, a in enumerate(question["answers"], 1) if a["correct"] is True]
            if len(correct) != 1 or not question["comment"].strip():
                raise ValueError(f"Check official answer and hint for {number}")
            rev = revision(question)
            spec = pending.pop(key, None)
            if spec:
                if spec["contentRevision"] != rev:
                    raise ValueError(f"Question changed at {number}. Review the lesson before reuse.")
                preview.append({"questionId": key, "contentRevision": rev,
                                **inspect_lesson(media, spec)})
            rows.append({"ticket": number[0], "question": number[1], "questionId": key,
                         "sourceId": question["id"], "contentRevision": rev,
                         "image": question["image"], "correctOption": correct[0],
                         "status": "local" if spec else "pending",
                         "text": question["question"]})
    if pending:
        raise ValueError(f"Unmatched lessons {list(pending)}")
    if numbers != {(t, q) for t in range(1, 41) for q in range(1, 21)}:
        raise ValueError("Expected RU/AB tickets 1–40 with questions 1–20")
    return rows, {"schema": 2, "country": "ru", "category": "ab",
                  "audioLocale": "ru", "lessons": preview}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--lessons", type=Path, default=Path(__file__).with_name("pilot.json"))
    parser.add_argument("--media", type=Path, required=True, help="Private source folder outside app assets")
    args = parser.parse_args()
    data = json.loads((COUNTRY / "questions/questions_ab.json").read_text(encoding="utf-8"))
    lessons = json.loads(args.lessons.read_text(encoding="utf-8"))
    rows, manifest = build(data["tickets"], lessons, args.media)
    args.out.mkdir(parents=True, exist_ok=True)
    with (args.out / "questions.csv").open("w", newline="", encoding="utf-8-sig") as file:
        writer = csv.DictWriter(file, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    (args.out / "ab.index.json").write_text(
        json.dumps({row["questionId"]: row["contentRevision"] for row in rows},
                   separators=(",", ":")) + "\n", encoding="utf-8")
    media = args.out / "ru" / "ab"
    media.mkdir(parents=True, exist_ok=True)
    specs = index_by_id(lessons)
    for row in manifest["lessons"]:
        name = specs[row["questionId"]]["basename"]
        target = media / (row["sha256"] + ".mp4")
        shutil.copyfile(args.media / (name + ".mp4"), target)
        if digest(target.read_bytes()) != row["sha256"]:
            raise ValueError(f"Source changed while packing {name}")
    raw = json.dumps(manifest, ensure_ascii=False, separators=(",", ":")) + "\n"
    if len(raw.encode()) > 4000000:
        raise ValueError("Manifest exceeds service size limit")
    (media / "index.json").write_text(raw, encoding="utf-8")
    print(f"{len(rows)} distinct variants, {len(manifest['lessons'])} videos. No uploads.")


if __name__ == "__main__":
    main()
