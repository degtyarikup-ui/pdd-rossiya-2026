#!/usr/bin/env python3
"""Generate Flutter-compatible images from the archived Wikimedia SVGs."""

import json
import subprocess
from pathlib import Path
from xml.etree import ElementTree

ASSETS = Path(__file__).resolve().parents[1] / "assets" / "countries" / "rs"
RASTERIZE_TAGS = {"switch", "foreignObject", "defs"}


def main():
    catalog_path = ASSETS / "questions" / "signs.json"
    catalog = json.loads(catalog_path.read_text(encoding="utf-8"))
    image_dir = ASSETS / "images" / "signs"
    rendered = 0

    for group in catalog.values():
        for sign in group.values():
            source = image_dir / Path(sign["image"]).with_suffix(".svg")
            tags = {node.tag.rsplit("}", 1)[-1] for node in ElementTree.parse(source).iter()}
            if tags.isdisjoint(RASTERIZE_TAGS):
                continue

            output = source.with_suffix(".png")
            subprocess.run(
                ["rsvg-convert", "--keep-aspect-ratio", "--width", "384",
                 "--height", "384", "--output", str(output), str(source)],
                check=True,
            )
            sign["image"] = output.name
            rendered += 1

    catalog_path.write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Rendered {rendered} signs; original SVGs preserved.")


if __name__ == "__main__":
    main()
