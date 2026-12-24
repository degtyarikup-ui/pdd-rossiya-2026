#!/usr/bin/env python3
"""Probe the two public PDD API routes via Russian ISP networks."""
import gzip
import http.client
import io
import json
import os
import re
import sys
import time
from pathlib import Path


HOSTS = {
    "gateway": "api.pdd-drive.app",
    "primary": "pdd-install-notifier.sergei-pdd.workers.dev",
}
GLOBALPING = "api.globalping.io"
RELAY = "edge.pdd-drive.app"
STATUS_PATH = "/api/pay/globalping-status"
INBOX = "/_internal/vps-ru-api"
MAX_BYTES = 512 * 1024
MINUTE = 60000


class ProbeError(Exception):
    pass


def request(host, path, payload=None, etag=None, token=None):
    # No redirects or inherited proxy credentials. Only the fixed private
    # receiver gets the heartbeat credential, never Globalping or its probes.
    headers = {"User-Agent": "pdd-drive-monitor/1.0 (+https://pdd-drive.app)", "Accept-Encoding": "gzip"}
    if token is not None:
        if host != RELAY or path != INBOX:
            raise ProbeError("invalid relay")
        headers["Authorization"] = "Bearer " + token
    if etag:
        headers["If-None-Match"] = etag
    if payload is not None:
        headers["Content-Type"] = "application/json"
    conn = http.client.HTTPSConnection(host, timeout=10)
    try:
        body = json.dumps(payload).encode() if payload is not None else None
        conn.request("POST" if body else "GET", path, body=body, headers=headers)
        response = conn.getresponse()
        if response.status == 304 and etag and host == GLOBALPING:
            return None, etag
        if host == RELAY:
            if response.status != 204:
                raise ProbeError("relay rejected")
            return None, None
        if response.status not in (200, 202):
            raise ProbeError("provider unavailable")
        raw = response.read(MAX_BYTES + 1)
        if response.getheader("content-encoding") == "gzip":
            raw = gzip.GzipFile(fileobj=io.BytesIO(raw)).read(MAX_BYTES + 1)
        if len(raw) > MAX_BYTES:
            raise ProbeError("large response")
        return json.loads(raw), response.getheader("etag")
    finally:
        conn.close()


def measure(host, previous=None):
    data = {
        "type": "http",
        "target": HOSTS[host],
        "limit": 5,
        "locations": previous or [{"country": "RU", "tags": ["eyeball-network"]}],
        "measurementOptions": {"protocol": "HTTPS", "request": {"method": "GET", "path": STATUS_PATH}},
    }
    created, _ = request(GLOBALPING, "/v1/measurements", data)
    measurement = created["id"]
    if not re.fullmatch("[a-zA-Z0-9_-]{1,100}", measurement):
        raise ProbeError("invalid measurement")
    etag = None
    deadline = time.monotonic() + 42
    while time.monotonic() < deadline:
        time.sleep(2)
        sample, etag = request(GLOBALPING, "/v1/measurements/" + measurement, etag=etag)
        if sample is not None and sample["status"] != "in-progress":
            if sample["status"] != "finished" or sample["target"] != HOSTS[host] or sample["id"] != measurement:
                break
            networks = network_results(sample["results"])
            if len(networks) > data["limit"]:
                raise ProbeError("unexpected sample size")
            return measurement, networks
    raise ProbeError("incomplete measurement")


def network_results(rows):
    # Treat an ASN as failing only if none of its usable probes succeeded.
    # Offline probes and unknown statuses are not evidence of a route failure.
    networks = {}
    for row in rows:
        probe, result = row["probe"], row["result"]
        asn = probe.get("asn")
        if (probe.get("country") != "RU" or "eyeball-network" not in probe.get("tags", [])
                or type(asn) is not int or asn <= 0 or result["status"] not in ("finished", "failed")):
            continue
        # A timeout inside the measurement service says nothing about this ISP.
        # Use the structured source, never text scraped from the probe output.
        if result["status"] == "failed" and result.get("failureSource") != "target":
            continue
        healthy = False
        if result["status"] == "finished" and result.get("statusCode") == 200:
            try:
                body = json.loads(result["rawBody"])
                healthy = body.get("ok") is True and isinstance(body.get("available"), bool)
            except (KeyError, ValueError, AttributeError, TypeError):
                pass
        networks[asn] = healthy or networks.get(asn, False)
    return networks


def summarize(results):
    # Only these counters may leave this process. Keep measurement IDs, ASNs,
    # addresses and probe output out of the journal, persisted state and relay.
    counts = {host: {"total": len(networks), "failed": sum(not good for good in networks.values())}
              for host, networks in results.items()}
    if all(host in results for host in HOSTS):
        gateway, primary = results["gateway"], results["primary"]
        paired = gateway.keys() & primary.keys()
        counts["paired"] = {
            "total": len(paired),
            "bothFailed": sum(not gateway[n] and not primary[n] for n in paired),
            "gatewayOnlyFailed": sum(not gateway[n] and primary[n] for n in paired),
            "primaryOnlyFailed": sum(gateway[n] and not primary[n] for n in paired),
        }
    return counts


def clean_peer(readings, host):
    if host not in HOSTS or "paired" not in readings:
        return False
    other = "primary" if host == "gateway" else "gateway"
    return (3 <= readings["paired"]["total"] <= 5
            and readings["paired"]["total"] == readings[host]["total"] == readings[other]["total"]
            and readings[other]["failed"] == 0)


def evaluate(state, readings, now):
    # A gap cannot confirm an earlier failure. Never infer recovery when the
    # provider returned too few networks, or even one is still unavailable.
    gap = now - state.get("at", 0)
    if "at" in state and gap < 5 * MINUTE:
        return
    previous = state.get("last", {}) if gap <= 16 * MINUTE else {}
    state["at"] = now
    state["last"] = readings
    pending = state.setdefault("pending", [])
    flags = state.setdefault("flags", {})
    missing = False
    for host in (*HOSTS, "probes"):
        item = readings.get(host, {"total": 0, "failed": 0})
        flag = flags.setdefault(host, {})
        if host == "probes":
            bad, good = missing, not missing
        elif item["total"] < 3:
            missing = True
            bad = good = False
        else:
            bad, good = item["failed"] >= 2, item["failed"] == 0
        active = "since" in flag
        peer_ok = clean_peer(readings, host)
        if not peer_ok:
            flag.pop("isolated", None)
        if gap > 16 * MINUTE:
            flag.pop("count", None)
        if not (good if active else bad):
            flag.pop("count", None)
            continue
        flag["count"] = flag.get("count", 0) + 1
        threshold = 3 if host == "probes" and not active else 2
        # A flapping workers.dev route should not generate a new incident
        # every two clean samples. Never delay detection on either route.
        if active and host == "primary" and flag.get("isolated"):
            threshold = 4
        if flag["count"] < threshold:
            continue
        flag.pop("count")
        since = flag.pop("since") if active else now
        event = dict(item, host=host, kind="recovered" if active else "alert", since=since, at=now)
        if not active:
            flag["since"] = since
            if host in HOSTS and "paired" in readings:
                other = readings["primary" if host == "gateway" else "gateway"]
                clean = 1 + int(clean_peer(previous, host)) if peer_ok else 0
                event["paired"] = dict(readings["paired"], peerTotal=other["total"],
                                       peerFailed=other["failed"], peerCleanSamples=clean)
                if host == "primary" and clean == 2:
                    flag["isolated"] = True
        else:
            flag.pop("isolated", None)
            if threshold == 4:
                event["cleanSamples"] = threshold
        pending.append(event)
    state["pending"] = [event for event in pending if now - event["at"] < 6 * 86400000][-36:]


def save(path, state):
    temp = path.with_suffix(".new")
    with temp.open("w") as stream:
        json.dump(state, stream)
        stream.flush()
        os.fsync(stream.fileno())
    os.replace(temp, path)


def flush(path, state, token):
    for _ in range(min(4, len(state["pending"]))):
        request(RELAY, INBOX, state["pending"][0], token=token)
        state["pending"].pop(0)
        save(path, state)


def main():
    if sys.argv[1:] == ["--check-relay"]:
        credential = Path(os.environ["CREDENTIALS_DIRECTORY"], "heartbeat-token").read_text().strip()
        request(RELAY, INBOX, {"kind": "check"}, token=credential)
        print("relay HTTP 204")
        return
    if sys.argv[1:] not in ([], ["--probe"]):
        raise ProbeError("invalid command")
    results = {}
    previous = None
    for host in HOSTS:
        try:
            previous, results[host] = measure(host, previous)
        except (ProbeError, OSError, EOFError, http.client.HTTPException, ValueError, TypeError, AttributeError, KeyError):
            # Do not retry rate limits or mistake a provider outage for an API outage.
            break
    readings = summarize(results)
    print("RU API sample", json.dumps(readings, sort_keys=True), flush=True)
    if sys.argv[1:]:
        return 0 if len(results) == len(HOSTS) else 1
    path = Path(os.environ["STATE_DIRECTORY"], "state.json")
    state = json.loads(path.read_text()) if path.exists() else {}
    evaluate(state, readings, int(time.time() * 1000))
    save(path, state)
    if state.get("pending"):
        credential = Path(os.environ["CREDENTIALS_DIRECTORY"], "heartbeat-token").read_text().strip()
        flush(path, state, credential)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print("RU monitor failed", type(error).__name__, file=sys.stderr)
        sys.exit(1)
