import tempfile
import unittest
from pathlib import Path

from tools.godot_export.store_snapshot import prepare


class StoreSnapshotTest(unittest.TestCase):
    def test_private_export_keeps_the_city_and_disables_drive_autoloads(self):
        source = Path(__file__).resolve().parents[2] / 'game_godot'
        with self.assertRaises(ValueError):
            prepare(source)
        with tempfile.TemporaryDirectory() as temp:
            snapshot = Path(temp)
            for name in ('project.godot', 'export_presets.cfg'):
                (snapshot / name).write_bytes((source / name).read_bytes())
            prepare(snapshot)
            config = (snapshot / 'project.godot').read_text()
            self.assertIn('EmbeddedIO=', config)
            self.assertNotIn('scripts/drive/', config)
            filters = [line for line in (snapshot / 'export_presets.cfg').read_text().splitlines()
                       if line.startswith('exclude_filter=')]
            self.assertGreaterEqual(len(filters), 2)
            for line in filters:
                self.assertIn('drive.tscn', line)
                self.assertIn('drive_sfx/*', line)
                self.assertIn('scripts/drive/*', line)
                self.assertNotIn('scripts/drive.gd', line)
                self.assertIn('tests/*', line)
