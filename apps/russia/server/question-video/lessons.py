"""Local catalog and entitlement check for the Nginx video location."""
import argparse
import hashlib
import http.client
import http.server
import json
import os
from pathlib import Path
import re
import socket
import socketserver
import sys
import threading


PREFIX = '/api/question-videos/'
QUESTION = re.compile(r'[a-zA-Z0-9:_-]{1,100}')
DIGEST = re.compile(r'[0-9a-f]{64}')
VIDEO = re.compile(PREFIX + r'ab/([0-9a-f]{64})')
SERVER = 'api.pdd-drive.app'


def checked_media(path, size, digest):
    if path.is_symlink() or not path.is_file() or path.stat().st_size != size:
        return False
    return hashlib.sha256(path.read_bytes()).hexdigest() == digest


class Catalog:
    """Never advertise absent, incomplete or unverified media."""
    def __init__(self, directory, strict=False):
        self.directory = directory
        self.rows, self.files = {}, {}
        index = directory / 'index.json'
        if index.stat().st_size > 4_000_000:
            raise ValueError('index size')
        data = json.loads(index.read_bytes())
        if (data['schema'], data['country'], data['category'], data['audioLocale']) != (2, 'ru', 'ab', 'ru'):
            raise ValueError('index format')
        if not isinstance(data['lessons'], list) or len(data['lessons']) > 1000:
            raise ValueError('index count')
        for row in data['lessons']:
            self.add(row, strict)

    def add(self, row, strict):
        qid, sha = row['questionId'], row['sha256']
        size, start = row['bytes'], row['startupBytes']
        if (not QUESTION.fullmatch(qid) or qid in self.rows or not DIGEST.fullmatch(sha)
                or not DIGEST.fullmatch(row['contentRevision']) or row['format'] != 'packed-v1'
                or type(size) is not int or not 1024 <= size <= 12_000_000
                or type(start) is not int or not 0 < start <= size
                or not isinstance(row['captions'], list) or len(row['captions']) > 120):
            raise ValueError('invalid lesson')
        end = 0
        for cue in row['captions']:
            if (type(cue['start']) is not int or type(cue['end']) is not int
                    or not end <= cue['start'] < cue['end'] <= row['durationMs']
                    or not isinstance(cue['text'], str) or not 1 <= len(cue['text']) <= 200):
                raise ValueError('invalid caption')
            end = cue['end']
        file = self.directory / (sha + '.mp4')
        if not checked_media(file, size, sha):
            if strict:
                raise ValueError('missing or invalid lesson ' + qid)
            print('Skipping invalid lesson', qid, file=sys.stderr, flush=True)
            return
        self.files[sha] = (file, file.stat())
        self.rows[qid] = {k: row[k] for k in (
            'questionId', 'contentRevision', 'format', 'bytes', 'startupBytes', 'sha256', 'captions')}

    def available(self, sha):
        if sha not in self.files:
            return False
        path, original = self.files[sha]
        try:
            now = path.stat()
            return (not path.is_symlink() and now.st_ino == original.st_ino and
                    now.st_size == original.st_size and now.st_mtime_ns == original.st_mtime_ns)
        except OSError:
            return False


class LocalAPI(http.client.HTTPSConnection):
    """Use the existing local gateway and validate the TLS name normally."""
    def connect(self):
        raw = socket.create_connection(('127.0.0.1', 443), self.timeout)
        self.sock = self._context.wrap_socket(raw, server_hostname=SERVER)


def entitlement(authorization):
    # Do not persist credentials, signed links, profile data or decisions.
    if not re.fullmatch(r'Bearer [A-Za-z0-9_.=-]{1,4096}', authorization):
        return 401
    conn = LocalAPI(SERVER, timeout=7)
    try:
        conn.request('GET', '/api/user/status', headers={
            'Authorization': authorization, 'Accept': 'application/json',
            'Cache-Control': 'no-cache', 'User-Agent': 'PDD-Video/1',
        })
        res = conn.getresponse()
        if res.status in (401, 403):
            return res.status
        if res.status != 200:
            return 503
        status = json.loads(res.read(262145))
        if not isinstance(status, dict) or status.get('ok') is not True:
            return 503
        return 200 if status.get('isPremium') is True else 403
    except (OSError, http.client.HTTPException, ValueError):
        return 503
    finally:
        conn.close()


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass  # Never log request lines or account credentials.

    def reply(self, status, records=None, redirect=None):
        body = b'' if records is None else json.dumps(
            {'lessons': records}, ensure_ascii=False, separators=(',', ':')).encode()
        self.send_response(status)
        self.send_header('Cache-Control', 'private, no-store')
        self.send_header('Content-Length', str(len(body)))
        if redirect:
            self.send_header('X-Accel-Redirect', '/_pdd_lesson_file/' + redirect + '.mp4')
        else:
            self.send_header('Content-Type', 'application/json')
        self.end_headers()
        if body:
            self.wfile.write(body)

    def access(self):
        result = self.server.verify(self.headers.get('Authorization', ''))
        if result != 200:
            self.reply(result)
        return result == 200

    def do_POST(self):
        if self.path != PREFIX + 'session':
            return self.reply(404)
        try:
            length = int(self.headers.get('Content-Length', '0'))
            if not 0 < length <= 8192:
                return self.reply(400)
            body = json.loads(self.rfile.read(length))
            ids = body['ids']
            if (body['category'] not in ('ab', 'cd') or not isinstance(ids, list)
                    or not 1 <= len(ids) <= 20
                    or any(not isinstance(i, str) or not QUESTION.fullmatch(i) for i in ids)):
                return self.reply(400)
        except (KeyError, ValueError, TypeError, RecursionError):
            return self.reply(400)
        catalog = self.server.catalog
        records = []
        if body['category'] == 'ab':
            for key in dict.fromkeys(ids):
                row = catalog.rows.get(key)
                if row and catalog.available(row['sha256']):
                    records.append(row)
        if body.get('preview') is True:
            return self.reply(200, [{k: row[k] for k in ('questionId', 'contentRevision')}
                                    for row in records])
        if not records or self.access():
            self.reply(200, records)

    def do_GET(self):
        match = VIDEO.fullmatch(self.path)
        if not match or not self.server.catalog.available(match[1]):
            return self.reply(404)
        if self.access():
            self.reply(200, redirect=match[1])


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    request_queue_size = 48
    daemon_threads = True

    def __init__(self, sock, catalog, verify=entitlement):
        self.catalog = catalog
        self.verify = verify
        self.capacity = threading.BoundedSemaphore(32)
        super().__init__(sock, Handler)

    def get_request(self):
        conn, addr = super().get_request()
        conn.settimeout(10)
        return conn, addr

    def process_request(self, conn, addr):
        if not self.capacity.acquire(blocking=False):
            self.shutdown_request(conn)
            return
        try:
            super().process_request(conn, addr)
        except Exception:
            self.capacity.release()
            raise

    def process_request_thread(self, conn, addr):
        try:
            super().process_request_thread(conn, addr)
        finally:
            self.capacity.release()


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('directory', type=Path)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    catalog = Catalog(args.directory, strict=args.check)
    print('Verified lessons:', len(catalog.rows), flush=True)
    if not args.check:
        sock = Path('/run/pdd-question-video/lessons.sock')
        sock.unlink(missing_ok=True)
        with Server(str(sock), catalog) as server:
            os.chmod(sock, 0o660)
            server.serve_forever()
