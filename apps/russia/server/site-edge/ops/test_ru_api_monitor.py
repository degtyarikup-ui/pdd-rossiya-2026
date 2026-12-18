import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import ru_api_monitor as monitor


def sample(asn, status="finished", code=200, body='{"ok":true,"available":false}', country="RU", source="target"):
    return {
        "probe": {"asn": asn, "tags": ["eyeball-network"], "country": country},
        "result": {"status": status, "statusCode": code, "rawBody": body, "failureSource": source},
    }


HEALTHY = {"total": 4, "failed": 0}
ONE = {"total": 4, "failed": 1}
BAD = {"total": 4, "failed": 2}
GAP = {"total": 2, "failed": 2}


class MonitorTest(unittest.TestCase):
    def setUp(self):
        self.state = {}

    def tick(self, n, gateway, primary=HEALTHY):
        monitor.evaluate(self.state, {"gateway": gateway, "primary": primary}, (1000 + n * 10) * monitor.MINUTE)
        return [item["kind"] + "-" + item["host"] for item in self.state["pending"]]

    def test_network_not_probe_counts_no_private_data(self):
        rows = [sample(1), sample(1, "failed"), sample(1), sample(2, "offline"), sample(3, country="DE"),
                sample(4, "failed"), sample(5, code=503), sample(6, body='{"ok":false}'),
                sample(7, body='{"ok":true,"available":"true"}'), sample(8, body="invalid")]
        self.assertEqual(monitor.aggregate(rows), {"total": 6, "failed": 5})

    def test_internal_measurement_timeouts_do_not_count_as_network_outages(self):
        rows = [sample(1), sample(2), sample(3), sample(4, "failed", None, source="target")]
        rows += [sample(5, "failed", None, source="internal"), sample(6, "failed", None, source="unknown")]
        rows[4]["result"]["rawOutput"] = "The measurement timed out."
        del rows[5]["result"]["failureSource"]
        self.assertEqual(monitor.aggregate(rows), ONE)
        for n in range(3):
            self.assertEqual(self.tick(n, monitor.aggregate(rows)), [])

    def test_measure_reuses_russian_isp_probes_and_respects_etag(self):
        responses = [
            ({"id": "first"}, None), ({"status": "in-progress"}, "etag"), (None, "etag"),
            ({"id": "first", "target": monitor.HOSTS["gateway"], "status": "finished", "results": [sample(1)]}, None),
            ({"id": "second"}, None),
            ({"id": "second", "target": monitor.HOSTS["primary"], "status": "finished", "results": [sample(1)]}, None),
        ]
        with patch.object(monitor.time, "sleep"), patch.object(monitor, "request", side_effect=responses) as mock:
            first, _ = monitor.measure("gateway")
            monitor.measure("primary", first)
        calls = mock.call_args_list
        self.assertEqual(calls[0].args[2]["locations"], [{"country": "RU", "tags": ["eyeball-network"]}])
        self.assertEqual(calls[2].kwargs["etag"], "etag")
        self.assertEqual(calls[4].args[2]["locations"], "first")
        for call in calls:
            self.assertEqual(call.args[0], monitor.GLOBALPING)
            self.assertNotIn("token", call.kwargs)
            if len(call.args) == 3:
                self.assertEqual(call.args[2]["measurementOptions"], {
                    "protocol": "HTTPS", "request": {"method": "GET", "path": "/api/pay/globalping-status"}})

    def test_separate_incidents_ignore_single_failure_duplicate_and_missing_data(self):
        self.assertEqual(self.tick(0, ONE), [])
        self.assertEqual(self.tick(1, BAD), [])
        self.assertEqual(self.tick(1, BAD), [])
        self.assertEqual(self.tick(3, BAD), [])
        self.assertEqual(self.tick(4, BAD), ["alert-gateway"])
        self.tick(5, HEALTHY, BAD)
        self.assertEqual(self.tick(6, GAP, BAD), ["alert-gateway", "alert-primary"])
        self.tick(7, HEALTHY)
        self.assertEqual(self.tick(8, HEALTHY), ["alert-gateway", "alert-primary", "recovered-gateway", "recovered-primary"])
        self.assertEqual(self.state["pending"][0]["since"], self.state["pending"][2]["since"])
        self.assertEqual(len(self.tick(9, HEALTHY)), 4)

    def test_blind_spot_does_not_invent_an_outage(self):
        self.tick(0, GAP)
        self.tick(1, GAP)
        self.assertEqual(self.tick(2, GAP), ["alert-probes"])
        self.assertEqual(self.state["pending"][0]["total"], 0)
        self.tick(3, HEALTHY)
        self.assertEqual(self.tick(4, HEALTHY), ["alert-probes", "recovered-probes"])

    def test_persist_before_delivery_retry_reuses_same_event(self):
        self.tick(0, BAD)
        self.tick(1, BAD)
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "state.json"
            monitor.save(path, self.state)
            with patch.object(monitor, "request", side_effect=[OSError, None]) as send:
                with self.assertRaises(OSError):
                    monitor.flush(path, self.state, "test")
                monitor.flush(path, json.loads(path.read_text()), "test")
                self.assertEqual(send.call_args_list[0], send.call_args_list[1])
                self.assertEqual(send.call_args.args[:2], (monitor.RELAY, monitor.INBOX))
            self.assertEqual(json.loads(path.read_text())["pending"], [])
        with self.assertRaises(monitor.ProbeError):
            monitor.request(monitor.GLOBALPING, "/", token="test")


if __name__ == "__main__":
    unittest.main()
