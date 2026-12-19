"""Build a private D1 import from the reviewed local app assets. Never commit its output."""
import argparse
import base64
import json
import os
from pathlib import Path
import re

from import_datagov import CONTENT, RAW, read_images


def prepare(destination):
    archive = read_images(RAW / "images.zip")
    bank = json.loads((CONTENT / "full_bank.json").read_text())
    if bank["countryCode"] != "il":
        raise ValueError("Wrong market")
    mapping = {}
    images = {}
    for row in bank["questions"]:
        if "imageAsset" not in row:
            continue
        qid = row["id"]
        match = re.fullmatch(r"assets/content/media/(\d+\.jpg)", row["imageAsset"])
        if not match or not re.fullmatch(r"il_\d{4}", qid) or qid in mapping:
            raise ValueError("Unexpected question or media path")
        name = match.group(1)
        jpeg = (CONTENT / "media" / name).read_bytes()
        if jpeg != archive[name] or not jpeg.startswith(b"\xff\xd8\xff") or len(jpeg) > 500000:
            raise ValueError(f"Invalid image for {qid}")
        mapping[qid] = name
        images[name] = base64.b64encode(jpeg).decode("ascii")
    if not mapping:
        raise ValueError("Missing illustrations")
    # Import the whole file as one D1 operation. Each statement is below 100 KB.
    with os.fdopen(os.open(destination, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as f:
        print("DELETE FROM il_question_images;\nDELETE FROM il_illustrations;", file=f)
        for name, data in sorted(images.items()):
            print(f"INSERT INTO il_illustrations VALUES('{name}','{data[:80000]}');", file=f)
            for i in range(80000, len(data), 80000):
                chunk = data[i:i+80000]
                print(f"UPDATE il_illustrations SET jpeg=jpeg||'{chunk}' WHERE filename='{name}';", file=f)
        for qid, name in sorted(mapping.items()):
            print(f"INSERT INTO il_question_images VALUES('{qid}','{name}');", file=f)
    print(f"{len(mapping)} illustrated questions, {len(images)} JPEGs")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    prepare(parser.parse_args().destination)
