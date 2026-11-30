"""Wake the existing GitHub publication workflow at the Moscow slot from an operator's Mac."""
import argparse
import datetime
import json
from pathlib import Path
import subprocess
import urllib.request

REPOSITORY = "degtyarikup-ui/pdd-rossiya-2026"
WORKFLOW = "scheduled_blog.yml"
SCHEDULE = "https://pdd-install-notifier.sergei-pdd.workers.dev/api/blog/schedule"
MOSCOW = datetime.timezone(datetime.timedelta(hours=3))


def is_due(schedule, day):
    rows = schedule.get("articles")
    if (schedule.get("schema") != 1 or schedule.get("complete") is not True
            or not isinstance(rows, list) or len(rows) != schedule.get("count")):
        raise ValueError("Incomplete publication calendar")
    return any(row["published"] and row["datePublished"] == day for row in rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Check calendar and GitHub access without starting a job")
    parser.add_argument("--gh", default="gh")
    args = parser.parse_args()
    now = datetime.datetime.now(MOSCOW)
    slot = now.replace(hour=18, minute=0, second=0, microsecond=0)
    day = now.date().isoformat()
    if not args.check and (now < slot or day < "2026-12-01"):
        return
    marker = Path.home() / "Library/Application Support/PDD Russia/blog-publish/last-dispatch"
    if not args.check and marker.exists() and marker.read_text().strip() == day:
        return
    request = urllib.request.Request(SCHEDULE, headers={"User-Agent": "Mozilla/5.0 (PDD blog publisher)"})
    with urllib.request.urlopen(request, timeout=15) as response:
        due = is_due(json.load(response), day)
    if not args.check and not due:
        return
    since = slot.astimezone(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    command = [args.gh, "run", "list", "--repo", REPOSITORY, "--workflow", WORKFLOW, "--branch", "main",
               "--created", ">=" + since, "--limit", "10", "--json", "status,conclusion"]
    runs = json.loads(subprocess.check_output(command, timeout=30))
    if args.check:
        print("Publication calendar and workflow access verified.")
        return
    if any(run["conclusion"] == "success" for run in runs):
        marker.parent.mkdir(parents=True, exist_ok=True)
        marker.write_text(day)
        return
    if any(run["status"] != "completed" for run in runs) or len(runs) >= 3:
        return
    subprocess.run([args.gh, "workflow", "run", WORKFLOW, "--repo", REPOSITORY, "--ref", "main"],
                   check=True, timeout=30)


if __name__ == "__main__":
    main()
