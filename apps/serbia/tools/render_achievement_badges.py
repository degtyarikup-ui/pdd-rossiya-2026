"""Render Serbian achievement artwork with the workspace Blender scenes."""

import argparse
import importlib
import json
import os
import runpy
import shutil
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

SERBIA = Path(__file__).resolve().parents[1]
TOOLS = SERBIA.parent / "russia/tools/achievements/3d"
ASSETS = SERBIA / "assets/images/achievements"
BANK = SERBIA / "assets/countries/rs/questions/official_questions.json"
MAC_BLENDER = "/Applications/Blender.app/Contents/MacOS/Blender"


def blender_worker(config_path):
    config = json.loads(config_path.read_text(encoding="utf-8"))
    work = config_path.parent
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(TOOLS))

    importlib.import_module("badge3d").FONT_CACHE = str(work / "fonts")
    streak = importlib.import_module("scenes.streak")
    streak.LEVELS = {level: (days, "DANA") for level, (days, _) in streak.LEVELS.items()}
    coverage = importlib.import_module("scenes.coverage")
    coverage.LEVELS = dict(enumerate(map(str, config["coverage"]), 1))
    importlib.import_module("scenes.exams").PRINT = str(work / "license_sr.png")

    for badge in config["badges"]:
        achievement, level = badge.split("_")
        sys.argv = [
            "blender", "--", "--achievement", achievement, "--level", level,
            "--out", str(work / f"{badge}.png"), "--res", str(config["res"]),
            "--samples", str(config["samples"]),
        ]
        if not config["gpu"]:
            sys.argv.append("--cpu")
        runpy.run_path(str(TOOLS / "render.py"), run_name="__main__")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--blender", default=shutil.which("blender") or MAC_BLENDER)
    parser.add_argument("--out", type=Path, default=ASSETS)
    parser.add_argument("--res", type=int, default=640)
    parser.add_argument("--samples", type=int, default=12)
    parser.add_argument("--gpu", action="store_true", help="Use the source renderer's Metal backend")
    args = parser.parse_args()

    rows = json.loads(BANK.read_text(encoding="utf-8"))
    total = len({row["id"] for row in rows})
    if not total or total != len(rows):
        parser.error("The Serbian question bank must have unique question IDs")
    coverage = [limit for limit in (100, 300, 500) if limit < total] + [total]
    badges = [
        *(f"streak_{level}" for level in range(1, 5)),
        f"coverage_{len(coverage)}",
        *(f"exams_{level}" for level in range(1, 5)),
    ]

    with TemporaryDirectory(prefix="pdd-serbia-badges-") as temporary:
        work = Path(temporary)
        print_license = runpy.run_path(str(TOOLS / "textures/license_print.py"))["render"]
        print_license(
            work / "license_sr.png",
            fonts=SERBIA / "assets/fonts",
            country="SRB",
            title="VOZAČKA DOZVOLA",
            subtitle="KATEGORIJA B",
            categories=("A", "B", "C", "D"),
            active_categories=("B",),
        )
        config_path = work / "config.json"
        config_path.write_text(json.dumps({
            "coverage": coverage, "badges": badges, "res": args.res,
            "samples": args.samples, "gpu": args.gpu,
        }), encoding="utf-8")
        blender_config = work / "blender-config"
        blender_config.mkdir()
        subprocess.run([
            args.blender, "-b", "--factory-startup", "--python-exit-code", "1",
            "--python", str(Path(__file__).resolve()), "--", "worker", str(config_path),
        ], check=True, env={**os.environ, "BLENDER_USER_CONFIG": str(blender_config)})

        for badge in badges:
            subprocess.run([
                sys.executable, str(TOOLS / "post.py"), str(work / f"{badge}.png"), str(work / badge),
            ], check=True)

        args.out.mkdir(parents=True, exist_ok=True)
        for badge in badges:
            shutil.copyfile(work / f"{badge}_512.webp", args.out / f"{badge}.webp")


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1] == "worker":
        blender_worker(Path(sys.argv[-1]))
    else:
        main()
