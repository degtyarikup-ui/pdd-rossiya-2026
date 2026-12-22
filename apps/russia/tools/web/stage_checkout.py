"""Stage the standalone SBP bundle without replacing the app or school login."""
import hashlib
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from web_security import secure_html


def asset(folder, name, data):
    version = hashlib.sha256(data).hexdigest()[:16]
    target = folder / f'{name}.{version}.js'
    target.write_bytes(data)
    return f'checkout/{target.name}'


def stage(site):
    build = Path('build/checkout')
    app = site / 'app'
    out = app / 'checkout'
    out.mkdir(exist_ok=True)
    main = (build / 'main.dart.js').read_bytes()
    if b'x-pdd-checkout' not in main or b'x-install-secret' in main:
        raise ValueError('expected an isolated checkout build without an application key')
    loader = (build / 'flutter_bootstrap.js').read_text()
    engine = re.search(r'"engineRevision":"[^"]+"', loader)[0]
    if engine not in (app / 'flutter_bootstrap.js').read_text():
        raise ValueError('different Flutter engines, check the shared assets')
    main_path = asset(out, 'main', main)
    match = '"mainJsPath":"main.dart.js"'
    if loader.count(match) != 1:
        raise ValueError('unexpected Flutter bootstrap')
    loader = loader.replace(match, f'"mainJsPath":"{main_path}"')
    # Use the existing same-origin engine. Registering a checkout service
    # worker here would also intercept the normal app and school sign-in.
    if loader.count('_flutter.loader.load({') != 1:
        raise ValueError('unrecognized bootstrap startup')
    loader = loader.split('_flutter.loader.load({')[0] + (
        '_flutter.loader.load({config:{canvasKitBaseUrl:"/app/canvaskit/"}});\n'
    )
    bootstrap = asset(out, 'bootstrap', loader.encode())
    entry = asset(out, 'entry', Path('tools/web/checkout_entry.js').read_bytes())
    index = app / 'index.html'
    html = index.read_text()
    original = re.search(r'<script src="([^"]+)"([^<>]*?) async></script>', html)
    if not original:
        raise ValueError('missing web entry')
    previous = original[1]
    attrs = original[2]
    if previous.startswith('checkout/entry.'):
        previous = re.search(r'data-previous="([^"]+)"', attrs)[1]
        attrs = re.sub(r' data-(?:previous|checkout)="[^"]+"', '', attrs)
    if not previous.startswith(('school-login/entry.js?', 'flutter_bootstrap.js?')):
        raise ValueError('unrecognized web entry')
    tag = f'<script src="{entry}" data-checkout="{bootstrap}" data-previous="{previous}"{attrs} async></script>'
    index.write_text(html.replace(original[0], tag))
    for name in ['pay/index.html', 'tarify/index.html', 'assets/tariffs.js']:
        source = Path('web_landing/ru') / name
        text = source.read_text()
        (site / name).write_text(secure_html(text) if name.endswith('.html') else text)
    print(entry, bootstrap, main_path)


if __name__ == '__main__':
    stage(Path(sys.argv[1]))
