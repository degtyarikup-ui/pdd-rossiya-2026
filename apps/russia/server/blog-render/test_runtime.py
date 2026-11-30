import datetime
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[2] / "tools"
sys.path[:0] = [str(TOOLS / "blog_admin"), str(TOOLS)]
import runtime
from stage_edition import pack

UTC = datetime.timezone.utc
SLUG = "rasstoyaniya-v-biletah-pdd-perehod-ostanovka"


class ReleaseTests(unittest.TestCase):
    def test_clock_and_admin_changes_cover_all_representations(self):
        data = pack("a" * 40)
        rows = [{"slug": slug, "published": True, "datePublished": "2026-11-29"}
                for slug in list(data["sources"])[:4] if slug != SLUG]
        row = {"slug": SLUG, "published": True, "datePublished": "2026-12-01"}
        rows.append(row)

        def schedule():
            return json.dumps(dict(schema=1, complete=True, count=len(rows), articles=rows))

        with tempfile.TemporaryDirectory() as tmp, patch.object(runtime, "ROOT", Path(tmp)):
            ed = runtime.Edition(data)
            path = "/blog/" + SLUG + "/"
            cover = data["sources"][SLUG]["cover"]
            for instant, due in [(datetime.datetime(2026, 12, 1, 14, 59, 59, tzinfo=UTC), False),
                                 (datetime.datetime(2026, 12, 1, 15, 0, tzinfo=UTC), True)]:
                ed.sync(schedule(), instant)
                self.assertEqual(ed.serve(path)[0], 200 if due else 404)
                self.assertEqual(ed.serve(path + "index.html")[0], 200 if due else 404)
                self.assertEqual(ed.serve(path + "source.json")[0], 404)
                self.assertEqual(ed.serve(path + cover)[:2], (200, "media"))
                cluster = data["sources"][SLUG]["cluster"]
                hub = next(h for h, c in ed.hubs.items() if c == cluster)
                for index in ["/", "/blog/", hub, "/sitemap.xml", "/feed.xml", "/llms.txt", "/llms-full.txt"]:
                    self.assertEqual(path in ed.serve(index)[2], due, index)
            self.assertNotIn('name="robots" content="noindex"', ed.serve(path)[2])
            self.assertIn('Content-Security-Policy', ed.serve(path)[2])
            row["datePublished"] = "2026-12-03"
            ed.sync(schedule(), instant)
            self.assertEqual(ed.serve(path)[0], 404)
            row.update(datePublished="2026-12-01", published=False)
            ed.sync(schedule(), instant)
            self.assertEqual(ed.serve(path + cover)[0], 404)
            rows.pop()
            ed.sync(schedule(), instant)
            self.assertEqual(ed.serve(path)[0], 404)
