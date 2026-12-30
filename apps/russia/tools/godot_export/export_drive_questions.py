"""Export Drive cards from the localized AB banks. Run with --check in CI."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "game_godot/data"
BANKS = ROOT / "assets/countries/ru/questions"


def localized(source, language):
    # Several tickets reuse an ID but have a different explanation. Match the
    # ticket slot as well as the ID and verify lane order before exporting it.
    bank = json.loads((BANKS / f"questions_ab_{language}.json").read_text(encoding="utf-8"))
    entries = {
        (q["ticketNumber"], q["questionNumber"]): q
        for ticket in bank["tickets"]
        for q in ticket["questions"]
    }
    for card in source:
        key = card["ticket"], card["num"]
        q = entries[key]
        flags = [answer["correct"] for answer in q["answers"]]
        if (q["id"] != card["id"] or q["image"] != card["image"]
                or flags != [answer["correct"] for answer in card["answers"]]
                or flags.count(True) != 1 or flags.index(True) != card["correct_index"]):
            raise ValueError(f"Drive {language} {key}: changed source question or lane order")
        yield {**card, "question": q["question"], "answers": q["answers"],
               "comment": q["comment"], "topic": q["topic"][0]}


def export(check=False):
    source = json.loads((DATA / "questions_road.json").read_text(encoding="utf-8"))
    for language in ("en", "kk"):
        path = DATA / f"questions_road_{language}.json"
        cards = list(localized(source, language))
        contents = "[\n" + ",\n".join(json.dumps(q, ensure_ascii=False, separators=(",", ":")) for q in cards) + "\n]\n"
        if check:
            if not path.exists() or path.read_text(encoding="utf-8") != contents:
                raise ValueError(f"Stale Drive data: regenerate {path.name}")
        else:
            path.write_text(contents, encoding="utf-8")
        print(language, len(cards), "cards")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    export(check=parser.parse_args().check)
