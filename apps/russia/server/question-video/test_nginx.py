"""Linux-only isolated smoke test. Nginx listens on a private test Unix socket."""
import hashlib
import http.client
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time

from lessons import Catalog, Server, PREFIX


def verify(directory):
    if os.getuid() == 0:
        raise RuntimeError('use an unprivileged user')
    config = Path(__file__).resolve().parent
    catalog = Catalog(directory, strict=True)
    qid, row = next(iter(catalog.rows.items()))
    sha = row['sha256']
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        app = root / 'app.sock'
        edge = root / 'edge.sock'
        auth = {'Bearer paying-fixture': 200, 'Bearer free-fixture': 403}
        service = Server(str(app), catalog, lambda token: auth.get(token, 401))
        thread = threading.Thread(target=service.serve_forever, daemon=True)
        thread.start()
        locations = (config / 'locations.conf').read_text().replace(
            '/run/pdd-question-video/lessons.sock', str(app)).replace(
            '/srv/pdd-question-video/ru/ab/', str(directory.resolve()) + '/')
        conf = root / 'nginx.conf'
        conf.write_text('daemon off; worker_processes 1; pid nginx.pid; error_log stderr error;\n'
                        'events {} http { access_log off; client_body_temp_path bodies; '
                        'proxy_temp_path proxy; fastcgi_temp_path fcgi; uwsgi_temp_path uwsgi; '
                        'scgi_temp_path scgi;\n' + (config / 'limits.conf').read_text() +
                        'server { listen unix:' + str(edge) + ';\n' + locations + '}}\n')
        nginx = subprocess.Popen([shutil.which('nginx') or '/usr/sbin/nginx', '-p', tmp,
                                  '-e', 'stderr', '-c', str(conf)])
        try:
            for _ in range(100):
                if edge.exists() or nginx.poll() is not None:
                    break
                time.sleep(.02)

            def request(path, token='', chunk=None, payload=None):
                conn = http.client.HTTPConnection('localhost')
                conn.sock = socket.socket(socket.AF_UNIX)
                conn.sock.settimeout(5)
                conn.sock.connect(str(edge))
                try:
                    headers = {'Authorization': 'Bearer ' + token}
                    if chunk:
                        headers['Range'] = chunk
                    conn.request('GET' if payload is None else 'POST', path,
                                 body=None if payload is None else json.dumps(payload), headers=headers)
                    r = conn.getresponse()
                    return r.status, r.headers, r.read()
                finally:
                    conn.close()

            url = PREFIX + 'ab/' + sha
            lookup = PREFIX + 'session'
            args = dict(ids=[qid, 'other'], category='ab')
            assert request('/_pdd_lesson_file/' + sha + '.mp4')[0] == 404
            assert request(url)[0] == 401
            assert request(url, 'free-fixture')[0] == 403
            assert request(lookup, 'free-fixture', payload=args)[0] == 403
            preview = json.loads(request(lookup, payload=dict(args, preview=True))[2])
            assert preview == {'lessons': [dict(questionId=qid, contentRevision=row['contentRevision'])]}
            assert json.loads(request(lookup, 'paying-fixture', payload=args)[2]) == {'lessons': [row]}
            status, headers, data = request(url, 'paying-fixture')
            assert status == 200 and headers['Content-Type'] == 'video/mp4'
            assert 'no-store' in headers['Cache-Control']
            assert hashlib.sha256(data).hexdigest() == sha
            status, headers, part = request(url, 'paying-fixture', 'bytes=512-1023')
            assert status == 206 and headers['Content-Range'] == 'bytes 512-1023/' + str(len(data))
            assert part == data[512:1024]
            print('OK: isolated Nginx, private media, free and PRO fixtures, range 206, SHA-256', sha)
        finally:
            nginx.terminate()
            nginx.wait(timeout=4)
            service.shutdown()
            service.server_close()
            thread.join(timeout=3)


if __name__ == '__main__':
    verify(Path(sys.argv[1]))
