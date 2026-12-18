"""Compile the shared SVG mascot to each platform's required launcher sizes."""
from pathlib import Path
import json
import subprocess

root = Path(__file__).resolve().parent.parent

def compile_icon(path, size):
    subprocess.run(['rsvg-convert', '--width', str(size), '--height', str(size),
                    '--background-color', '#0875FF', '--output', str(root / path),
                    str(root / 'assets/mascot/cone.svg')], check=True)

if __name__ == '__main__':
    compile_icon('assets/images/app_icon.png', 512)
    for density, size in zip(['mdpi','hdpi','xhdpi','xxhdpi','xxxhdpi'],[48,72,96,144,192]):
        compile_icon(f'android/app/src/main/res/mipmap-{density}/ic_launcher.png',size)
    catalog = root / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    for item in json.loads((catalog / 'Contents.json').read_text())['images']:
        compile_icon(catalog / item['filename'], int(float(item['size'].split('x')[0]) * int(item['scale'][0])))
