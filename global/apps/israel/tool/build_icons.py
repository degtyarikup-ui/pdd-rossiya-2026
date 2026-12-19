"""Render the Israeli brand artwork at each platform's launcher sizes."""
import json
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parent.parent
artwork = root / 'tool/brand/icon.svg'


def compile_icon(path, size):
    subprocess.run([
        'rsvg-convert', '--width', str(size), '--height', str(size),
        '--background-color', '#f7f9fd', '--output', str(root / path),
        str(artwork),
    ], check=True)


if __name__ == '__main__':
    compile_icon('assets/images/app_icon.png', 512)
    compile_icon('web/favicon.png', 48)
    for size in (192, 512):
        compile_icon(f'web/icons/Icon-{size}.png', size)
        compile_icon(f'web/icons/Icon-maskable-{size}.png', size)

    for density, size in zip(['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'],
                             [48, 72, 96, 144, 192]):
        compile_icon(f'android/app/src/main/res/mipmap-{density}/ic_launcher.png', size)

    catalog = root / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    for item in json.loads((catalog / 'Contents.json').read_text())['images']:
        points = float(item['size'].split('x')[0])
        compile_icon(catalog / item['filename'], round(points * int(item['scale'][0])))
