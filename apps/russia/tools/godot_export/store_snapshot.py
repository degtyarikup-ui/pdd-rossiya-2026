"""Exclude the unreleased Drive mode only in private mobile export snapshots."""
from pathlib import Path
import sys


def prepare(snapshot):
    if snapshot.resolve() == Path(__file__).resolve().parents[2] / 'game_godot':
        raise ValueError('Expected a private export snapshot')
    project = snapshot / 'project.godot'
    presets = snapshot / 'export_presets.cfg'
    # The city uses scripts/drive.gd. Only the separate drive/ directory is
    # private. Its two autoloads must not run at startup in other modes.
    lines = project.read_text().splitlines(keepends=True)
    project.write_text(''.join(line for line in lines if '="*res://scripts/drive/' not in line))
    exclude = 'drive.tscn, scripts/drive/*, shaders/drive/*, drive_sfx/*, icons/drive_effects.png'
    text = presets.read_text()
    if 'exclude_filter="' not in text:
        raise ValueError('Missing Godot export filters')
    presets.write_text(text.replace('exclude_filter="', f'exclude_filter="{exclude}, '))


if __name__ == '__main__':
    prepare(Path(sys.argv[1]))
