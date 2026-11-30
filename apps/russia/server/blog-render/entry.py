import datetime
import json
from urllib.parse import urlsplit

from workers import Response, WorkerEntrypoint
from js import Date
from runtime import Edition

edition = None
edition_expires = 0
calendar = None
calendar_expires = 0


class Default(WorkerEntrypoint):
    async def fetch(self, request):
        global edition, edition_expires, calendar, calendar_expires
        timestamp = Date.now()
        if edition is None or timestamp >= edition_expires:
            raw = await self.env.CONTENT.get("edition")
            if not raw:
                return Response("Blog content unavailable", status=503)
            data = json.loads(raw)
            if edition is None or edition.revision != data["revision"]:
                edition = Edition(data)
            edition_expires = timestamp + 60_000
        if calendar is None or timestamp >= calendar_expires:
            result = await self.env.ADMIN.fetch("https://internal/api/blog/schedule")
            if result.status != 200:
                return Response("Blog calendar unavailable", status=503)
            calendar = await result.text()
            calendar_expires = timestamp + 10_000
        # No awaits between selecting the release window and completing rendering.
        current = datetime.datetime.fromtimestamp(Date.now() / 1000, datetime.timezone.utc)
        edition.sync(calendar, current)
        status, kind, body = edition.serve(urlsplit(request.url).path)
        headers = {"Cache-Control": "no-store"}
        if kind == "media":
            headers["X-PDD-Media"] = body
            body = ""
        elif kind == "redirect":
            headers["Location"] = body
            body = ""
        else:
            headers["Content-Type"] = kind + "; charset=utf-8"
        return Response(body if request.method != "HEAD" else None, status=status, headers=headers)
