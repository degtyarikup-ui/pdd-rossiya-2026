"""Prepare a private Godot snapshot for the Android or iOS exporter."""
import argparse
import json
import os
from pathlib import Path
import re


# Preserve every original token, including escape sequences, number formatting,
# and duplicate keys. Only whitespace outside strings can be stripped.
_JSON_STRING_OR_SPACE = re.compile(rb'"(?:[^"\\]|\\.)*"|[ \t\r\n]+')


def _require_private_file(path):
    # rsync -a preserves symlinks. Check the full path, including scene folders.
    if path.resolve() != path or not path.is_file() or path.stat().st_nlink != 1:
        raise ValueError(f'Expected a private snapshot file: {path}')


def _compact_levels(snapshot):
    files = sorted(snapshot.glob('network/*.json')) + sorted(snapshot.glob('situations/*/scene.json'))
    for path in files:
        _require_private_file(path)
    saved = 0
    for path in files:
        source = path.read_bytes()
        compact = _JSON_STRING_OR_SPACE.sub(
            lambda match: match[0] if match[0].startswith(b'"') else b'', source)
        if json.loads(source) != json.loads(compact):
            raise ValueError(f'Changed JSON content: {path}')
        if compact != source:
            path.write_bytes(compact)
            saved += len(source) - len(compact)
    print(f'Godot: compacted {len(files)} level JSON files, saved {saved} bytes')


def _exclude_drive(snapshot):
    project = snapshot / 'project.godot'
    presets = snapshot / 'export_presets.cfg'
    _require_private_file(project)
    _require_private_file(presets)
    # The city uses scripts/drive.gd. Only the separate drive/ directory is
    # private. Its two autoloads must not run at startup in other modes.
    lines = project.read_text().splitlines(keepends=True)
    exclude = 'drive.tscn, scripts/drive/*, shaders/drive/*, drive_sfx/*, icons/drive_effects.png, data/questions_road*.json'
    text = presets.read_text()
    if 'exclude_filter="' not in text:
        raise ValueError('Missing Godot export filters')
    project.write_text(''.join(line for line in lines if '="*res://scripts/drive/' not in line))
    presets.write_text(text.replace('exclude_filter="', f'exclude_filter="{exclude}, '))


def prepare(snapshot, *, store_build=True):
    root = snapshot.resolve()
    source = Path(__file__).resolve().parents[2] / 'game_godot'
    # Also protect a working tree when this tool is run from a different checkout.
    checkout = root.name == 'game_godot' and (root.parent / 'tools/godot_export/store_snapshot.py').is_file()
    if snapshot.is_symlink() or not root.is_dir() or root == source.resolve() or checkout:
        raise ValueError('Expected a private export snapshot')
    if store_build:
        _exclude_drive(root)
    else:
        _compact_levels(root)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('snapshot', type=Path)
    parser.add_argument('--mobile', action='store_true',
                        help='Use PDD_STORE_BUILD. Without this flag always exclude Drive.')
    args = parser.parse_args()
    prepare(args.snapshot, store_build=not args.mobile or os.environ.get('PDD_STORE_BUILD') == '1')
