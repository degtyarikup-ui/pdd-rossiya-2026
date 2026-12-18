"""Cross-check all packaged language variants against the original XML answer spans."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET
from collections import Counter
import html
import re

from import_datagov import CONTENT, RAW, SOURCES


def verify():
    questions = json.loads((CONTENT / "full_bank.json").read_text())["questions"]
    bank = {q["id"]: q for q in questions}
    assert len(bank) == len(questions)
    for lang in SOURCES:
        items = ET.parse(RAW / f"tq{lang}.xml").findall("./channel/item")
        assert len(items) == sum(lang in q["translations"] for q in questions)
        classes = Counter()
        for item in items:
            desc = item.findtext("description")
            qid = item.findtext("title").strip()[:4]
            q = bank["il_" + qid]
            translation = q["translations"][lang]
            marked = re.findall(r'<span id="correctAnswer(\d+)">(.*?)</span>', desc, re.S)
            assert len(marked) == 1 and marked[0][0] == qid
            expected = " ".join(html.unescape(marked[0][1]).split())
            assert translation["answers"][q["correctIndex"]] == expected, (lang, qid)
            assert translation["answers"].count(expected) == 1
            classes.update(translation["licenseClasses"])
            if "<img" in desc:
                path = q["imageAsset"]
                assert "/" + Path(path).name + '"' in desc
                assert (CONTENT.parents[1] / path).is_file()
            else:
                assert "imageAsset" not in q
        print(lang, len(items), "verified", dict(classes))


if __name__ == "__main__":
    verify()
