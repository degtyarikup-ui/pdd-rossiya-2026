import hashlib
import http.client
import json
import socket
import tempfile
import threading
import unittest
from pathlib import Path
from unittest.mock import patch

from lessons import Catalog, Server, PREFIX, entitlement


class LessonsTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        data = bytes(2048)
        self.sha = hashlib.sha256(data).hexdigest()
        self.movie = root / (self.sha + '.mp4')
        self.movie.write_bytes(data)
        self.item = dict(questionId='variant:9_14', contentRevision='a'*64,
                         bytes=len(data), startupBytes=1024, sha256=self.sha,
                         format='packed-v1', captions=[dict(start=0, end=900, text='Test')])
        manifest = dict(schema=2, country='ru', category='ab', audioLocale='ru',
                        lessons=[dict(self.item, durationMs=1000)])
        (root / 'index.json').write_text(json.dumps(manifest))
        self.catalog = Catalog(root, strict=True)
        self.sock = str(root / 'app.sock')
        self.access = 401
        server = Server(self.sock, self.catalog, lambda a: self.access if a == 'Bearer fixture' else 401)
        thread = threading.Thread(target=server.serve_forever, kwargs=dict(poll_interval=0.01))
        thread.start()
        self.addCleanup(server.server_close)
        self.addCleanup(thread.join)
        self.addCleanup(server.shutdown)
        self.query = dict(category='ab', ids=['unknown', 'variant:9_14', 'variant:9_14'])
        self.media = PREFIX + 'ab/' + self.sha

    def request(self, path, query=None):
        conn = http.client.HTTPConnection('localhost')
        conn.sock = socket.socket(socket.AF_UNIX)
        conn.sock.settimeout(3)
        conn.sock.connect(self.sock)
        try:
            conn.request('GET' if query is None else 'POST', path,
                         body=None if query is None else json.dumps(query),
                         headers={'Authorization': 'Bearer fixture'})
            res = conn.getresponse()
            return res.status, res.getheader('X-Accel-Redirect'), json.loads(res.read() or b'null')
        finally:
            conn.close()

    def lookup(self, **kwargs):
        return self.request(PREFIX + 'session', {**self.query, **kwargs})

    def test_preview_is_only_an_id_and_revision(self):
        self.assertEqual(self.lookup(preview=True), (200, None, {'lessons': [
            dict(questionId='variant:9_14', contentRevision='a'*64)]}))
        self.assertEqual(self.lookup(preview=True, category='cd')[2], {'lessons': []})
        self.assertEqual(self.lookup(preview=True, ids=['other'])[2], {'lessons': []})
        self.assertEqual(self.lookup(preview=True, ids=['x']*21)[0], 400)
        self.assertEqual(self.lookup(preview=True, ids=['../test'])[0], 400)

    def test_access_checks_apply_to_every_file(self):
        for code in (401, 403, 503, 200, 403):
            self.access = code
            self.assertEqual(self.lookup(isPremium=True)[0], code)
            response = self.request(self.media)
            if code == 200:
                self.assertEqual(self.lookup()[2]['lessons'], [self.item])
                self.assertEqual(response, (200, '/_pdd_lesson_file/' + self.sha + '.mp4', None))
            else:
                self.assertEqual(response, (code, None, None))
        self.assertEqual(self.request(self.media + '.mp4')[0], 404)

    def test_file_removed_or_invalidated(self):
        self.movie.write_bytes(b'broken')
        self.assertEqual(self.lookup(preview=True)[2], {'lessons': []})
        with self.assertRaises(ValueError):
            Catalog(self.movie.parent, strict=True)
        self.movie.unlink()
        self.assertEqual(self.request(self.media)[0], 404)
        self.assertEqual(self.lookup(preview=True)[2], {'lessons': []})

    @patch('lessons.LocalAPI')
    def test_entitlement_responses(self, client):
        api = client.return_value
        self.assertEqual(entitlement(''), 401)
        api.request.assert_not_called()
        response = api.getresponse.return_value
        for status, body, expected in [(200, {'ok': True, 'isPremium': True}, 200),
                                        (200, {'ok': True, 'isPremium': False}, 403),
                                        (200, {'ok': True, 'isPremium': 'true'}, 403),
                                        (200, {}, 503), (401, {}, 401), (500, {}, 503)]:
            response.status = status
            response.read.return_value = json.dumps(body)
            self.assertEqual(entitlement('Bearer fixture'), expected)
        api.request.side_effect = TimeoutError()
        self.assertEqual(entitlement('Bearer fixture'), 503)


if __name__ == '__main__':
    unittest.main()
