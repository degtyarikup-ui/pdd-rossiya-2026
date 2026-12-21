import csv
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from tools.question_video import catalog, production


class ProductionTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with production.PLAN.open(encoding='utf-8') as f:
            cls.plan = list(csv.DictReader(f, delimiter='\t'))
        cls.tickets = json.loads((catalog.COUNTRY/'questions/questions_ab.json').read_text())['tickets']
        cls.index = json.loads((catalog.APP/'assets/videos/question_hints/ab.index.json').read_text())
        cls.pilot = catalog.index_by_id(json.loads((production.HERE/'pilot.json').read_text()))
        cls.prepared = catalog.build(cls.tickets, [], None)

    def assemble(self, plan, index=None):
        # Compute the 548 image digests once, even for rejection tests.
        with patch.object(catalog, 'build', return_value=self.prepared):
            return production.compile_plan(self.tickets, self.index if index is None else index, plan, self.pilot)

    def test_coverage(self):
        rows = self.assemble(self.plan)
        self.assertEqual(800, len({r['id'] for r in rows}))
        self.assertEqual(252, sum(r['image'] is None for r in rows))
        self.assertEqual(12, sum(bool(r['peers']) for r in rows))
        self.assertEqual({m[0] for m in production.METHODS.values()}, {r['method'] for r in rows[:20]})
        self.assertEqual(8, sum(not r['image'] for r in rows[:20]))
        self.assertEqual([20, 16, 16], [sum(r['batch'] == b for r in rows) for b in (1, 2, 3)])
        for ticket in (1, 9):
            self.assertEqual(20, sum(r['ticket'] == ticket for r in rows[:52]))
        self.assertEqual(['30/2'], next(r['peers'] for r in rows if r['ref'] == '4/9'))
        self.assertEqual(['9/14'], [r['ref'] for r in rows if r['id'] in self.pilot])

    def test_rejects_stale_and_mixed_variants(self):
        for field, bad in [('ref','1/1'), ('questionId', self.plan[1]['questionId']),
                           ('contentRevision','0'*64), ('check',''), ('method','?'),
                           ('shot', self.plan[1]['shot']), ('batch','4')]:
            with self.subTest(field=field), self.assertRaises(ValueError):
                self.assemble([dict(self.plan[0], **{field: bad})]+self.plan[1:])
        with self.assertRaises(ValueError):
            self.assemble(self.plan, {})

    def test_exports(self):
        rows = self.assemble(self.plan)
        rows[0]['question'] = '</script><script>oops'
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            production.write_files(rows, root)
            html = (root/'index.html').read_text()
            self.assertNotIn(rows[0]['question'], html)
            self.assertNotIn('/*DATA*/null', html)
            with (root/'production.csv').open(encoding='utf-8-sig') as f:
                output = list(csv.DictReader(f))
            self.assertEqual(800, len(output))
            self.assertEqual('2', output[0]['Номер ответа'])
            self.assertEqual(rows[-1]['id'], output[-1]['questionId'])
