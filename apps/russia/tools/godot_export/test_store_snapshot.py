import os
import subprocess
import sys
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
                self.assertIn('data/questions_road*.json', line)
                self.assertIn('scripts/drive/*', line)
                self.assertNotIn('scripts/drive.gd', line)
                self.assertIn('tests/*', line)


class MobileSnapshotTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name) / 'game_godot'
        (self.root / 'network/build').mkdir(parents=True)
        (self.root / 'situations/demo').mkdir(parents=True)
        self.network = self.root / 'network/demo.json'
        self.scene = self.root / 'situations/demo/scene.json'
        self.source = b'{ "name" : "a  b", "values" : [ 1.2300e+06, -0 ] }\r\n'
        self.network.write_bytes(self.source)
        self.scene.write_bytes(self.source)

    def test_compact_preserves_tokens_and_only_changes_level_files(self):
        original = r'{ "текст" : "а  б\tв \" г \\ \u0020", "b" : 1, "b" : 2 }'
        expected = r'{"текст":"а  б\tв \" г \\ \u0020","b":1,"b":2}'
        self.scene.write_text(original)
        others = ['network/build/demo.json', 'situations/demo/engine.json', 'project.godot',
                  'export_presets.cfg']
        for name in others:
            (self.root / name).write_bytes(self.source)
        for _ in range(2):
            prepare(self.root, store_build=False)
            self.assertEqual(self.network.read_bytes(), b'{"name":"a  b","values":[1.2300e+06,-0]}')
            self.assertEqual(self.scene.read_text(), expected)
            for name in others:
                self.assertEqual((self.root / name).read_bytes(), self.source)

    def test_mobile_store_flag_still_excludes_drive_without_compaction(self):
        project = self.root / 'project.godot'
        presets = self.root / 'export_presets.cfg'
        script = Path(__file__).with_name('store_snapshot.py')
        for flag in ('1', '0', None):
            with self.subTest(flag=flag):
                project.write_text('SaveData="*res://scripts/drive/drive_save_data.gd"\n')
                presets.write_text('exclude_filter="tests/*"\n')
                self.network.write_bytes(self.source)
                env = os.environ.copy()
                env.pop('PDD_STORE_BUILD', None)
                if flag:
                    env['PDD_STORE_BUILD'] = flag
                subprocess.run([sys.executable, str(script), str(self.root), '--mobile'],
                               env=env, check=True)
                store = flag == '1'
                self.assertEqual('drive.tscn' in presets.read_text(), store)
                self.assertEqual('scripts/drive/' in project.read_text(), not store)
                self.assertEqual(self.network.read_bytes() == self.source, store)

    def test_refuse_source_and_links(self):
        source = Path(__file__).resolve().parents[2] / 'game_godot'
        with self.assertRaises(ValueError):
            prepare(source, store_build=False)
        outside = self.root.parent / 'original'
        self.scene.parent.rename(outside)
        self.scene.parent.symlink_to(outside, target_is_directory=True)
        with self.assertRaises(ValueError):
            prepare(self.root, store_build=False)
        self.assertEqual((outside / 'scene.json').read_bytes(), self.source)
        self.assertEqual(self.network.read_bytes(), self.source)
        self.scene.parent.unlink()
        self.network.unlink()
        self.network.symlink_to(outside / 'scene.json')
        with self.assertRaises(ValueError):
            prepare(self.root, store_build=False)
        self.assertEqual((outside / 'scene.json').read_bytes(), self.source)

    def test_invalid_json_cannot_be_silently_repaired(self):
        self.network.write_bytes(b'{"value": 1 2}')
        with self.assertRaises(ValueError):
            prepare(self.root, store_build=False)
        self.assertEqual(self.network.read_bytes(), b'{"value": 1 2}')
