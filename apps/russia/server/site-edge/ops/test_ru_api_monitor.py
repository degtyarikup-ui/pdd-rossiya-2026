import io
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
OK_ROUTE = {65001: True, 65002: True, 65003: True, 65004: True}
BAD_ROUTE = {**OK_ROUTE, 65001: False, 65002: False}


class MonitorTest(unittest.TestCase):
    def setUp(self):
        self.state = {}

    def tick(self, n, gateway, primary=HEALTHY):
        monitor.evaluate(self.state, {"gateway": gateway, "primary": primary}, (1000 + n * 10) * monitor.MINUTE)
        return [item["kind"] + "-" + item["host"] for item in self.state["pending"]]

    def paired_tick(self, n, gateway, primary):
        readings = monitor.summarize({"gateway": gateway, "primary": primary})
        monitor.evaluate(self.state, readings, (1000 + n * 10) * monitor.MINUTE)
        return [item["kind"] + "-" + item["host"] for item in self.state["pending"]]

    def test_network_not_probe_counts_no_private_data(self):
        rows = [sample(1), sample(1, "failed"), sample(1), sample(2, "offline"), sample(3, country="DE"),
                sample(4, "failed"), sample(5, code=503), sample(6, body='{"ok":false}'),
                sample(7, body='{"ok":true,"available":"true"}'), sample(8, body="invalid")]
        self.assertEqual(monitor.summarize({"gateway": monitor.network_results(rows)}),
                         {"gateway": {"total": 6, "failed": 5}})

    def test_internal_measurement_timeouts_do_not_count_as_network_outages(self):
        rows = [sample(1), sample(2), sample(3), sample(4, "failed", None, source="target")]
        rows += [sample(5, "failed", None, source="internal"), sample(6, "failed", None, source="unknown")]
        rows[4]["result"]["rawOutput"] = "The measurement timed out."
        del rows[5]["result"]["failureSource"]
        reading = monitor.summarize({"gateway": monitor.network_results(rows)})["gateway"]
        self.assertEqual(reading, ONE)
        for n in range(3):
            self.assertEqual(self.tick(n, reading), [])

    def test_pair_only_matching_networks_and_emit_no_identifiers(self):
        gateway = monitor.network_results([sample(65001, "failed"), sample(65001), sample(65002, "failed"),
                                           sample(65003, "failed"), sample(65004), sample(65005, "offline")])
        primary = monitor.network_results([sample(65001, "failed"), sample(65002), sample(65003, "failed"),
                                           sample(65004, "failed", source="internal"), sample(65005)])
        with patch.object(monitor, "measure", side_effect=[("sensitive", gateway), ("sensitive", primary)]), \
                patch.object(monitor.sys, "argv", ["script", "--probe"]), \
                patch.object(monitor.sys, "stdout", new_callable=io.StringIO) as log:
            self.assertEqual(monitor.main(), 0)
        readings = json.loads(log.getvalue().split("RU API sample ")[1])
        self.assertEqual(readings, {"gateway": BAD, "primary": BAD, "paired": {
            "total": 3, "bothFailed": 1, "gatewayOnlyFailed": 1, "primaryOnlyFailed": 1}})
        self.paired_tick(0, gateway, primary)
        self.assertEqual(self.paired_tick(1, gateway, primary), ["alert-gateway", "alert-primary"])
        self.assertNotIn("6500", json.dumps(self.state))
        for event in self.state["pending"]:
            self.assertEqual(event["paired"]["peerCleanSamples"], 0)
            self.assertEqual(event["paired"]["bothFailed"], 1)

    def test_only_fully_paired_clean_peer_twice_can_downgrade_an_alert(self):
        partial = {65002: True, 65003: True, 65004: True, 65005: True}
        for first, second, expected in [
                (OK_ROUTE, OK_ROUTE, 2), (partial, OK_ROUTE, 1), (OK_ROUTE, partial, 0),
                (OK_ROUTE, {65001: True, 65002: True}, 0),
                (OK_ROUTE, {**OK_ROUTE, 65003: False}, 0), (BAD_ROUTE, OK_ROUTE, 1)]:
            with self.subTest(first=first, second=second):
                self.state = {}
                self.paired_tick(0, first, BAD_ROUTE)
                self.assertEqual(self.paired_tick(1, second, BAD_ROUTE), ["alert-primary"])
                self.assertEqual(self.state["pending"][0]["paired"]["peerCleanSamples"], expected)

    def test_legacy_replay_and_isolated_workers_flapping(self):
        series = [True, True, False, False, True, True, False, False, False, False]
        for i, failing in enumerate(series):
            old_events = self.tick(i, HEALTHY, BAD if failing else HEALTHY)
        self.assertEqual(old_events, ["alert-primary", "recovered-primary"] * 2)
        self.assertTrue(all(len(e) == 6 for e in self.state["pending"]))
        self.state = {}
        for i, failing in enumerate(series):
            events = self.paired_tick(i, OK_ROUTE, BAD_ROUTE if failing else OK_ROUTE)
            if 1 <= i < 9:
                self.assertEqual(events, ["alert-primary"])
        self.assertEqual(events, ["alert-primary", "recovered-primary"])
        first, last = self.state["pending"]
        self.assertEqual(first["since"], last["since"])
        self.assertEqual(last["cleanSamples"], 4)

    def test_gateway_detection_and_recovery_stay_fast_during_workers_incident(self):
        self.paired_tick(0, OK_ROUTE, BAD_ROUTE)
        self.paired_tick(1, OK_ROUTE, BAD_ROUTE)
        self.paired_tick(2, BAD_ROUTE, OK_ROUTE)
        self.assertEqual(self.paired_tick(3, BAD_ROUTE, OK_ROUTE),
                         ["alert-primary", "alert-gateway", "recovered-primary"])
        self.assertEqual(self.state["pending"][1]["paired"]["peerCleanSamples"], 2)
        self.assertNotIn("cleanSamples", self.state["pending"][2])
        self.paired_tick(4, OK_ROUTE, OK_ROUTE)
        self.assertEqual(self.paired_tick(5, OK_ROUTE, OK_ROUTE)[-1], "recovered-gateway")

    def test_joint_failure_escalates_on_second_route_even_during_extended_recovery(self):
        self.paired_tick(0, OK_ROUTE, BAD_ROUTE)
        self.paired_tick(1, OK_ROUTE, BAD_ROUTE)
        self.paired_tick(2, OK_ROUTE, OK_ROUTE)
        self.paired_tick(3, OK_ROUTE, OK_ROUTE)
        self.assertEqual(self.paired_tick(4, BAD_ROUTE, BAD_ROUTE), ["alert-primary"])
        self.assertEqual(self.paired_tick(5, BAD_ROUTE, BAD_ROUTE), ["alert-primary", "alert-gateway"])
        paired = self.state["pending"][-1]["paired"]
        self.assertEqual(paired["bothFailed"], 2)
        self.assertEqual(paired["peerCleanSamples"], 0)
        self.paired_tick(6, OK_ROUTE, OK_ROUTE)
        self.assertEqual(self.paired_tick(7, OK_ROUTE, OK_ROUTE)[-2:], ["recovered-gateway", "recovered-primary"])

    def test_legacy_state_and_incomplete_pair_do_not_deliberately_delay_recovery(self):
        self.tick(0, HEALTHY, BAD)
        self.paired_tick(1, OK_ROUTE, BAD_ROUTE)
        self.assertEqual(self.state["pending"][0]["paired"]["peerCleanSamples"], 1)
        self.paired_tick(2, OK_ROUTE, OK_ROUTE)
        self.assertEqual(self.paired_tick(3, OK_ROUTE, OK_ROUTE), ["alert-primary", "recovered-primary"])
        self.paired_tick(4, OK_ROUTE, BAD_ROUTE)
        self.paired_tick(5, OK_ROUTE, BAD_ROUTE)
        self.paired_tick(6, OK_ROUTE, OK_ROUTE)
        self.paired_tick(7, OK_ROUTE, {65001: True})
        self.paired_tick(8, OK_ROUTE, OK_ROUTE)
        self.assertEqual(self.paired_tick(9, OK_ROUTE, OK_ROUTE), ["alert-primary", "recovered-primary"] * 2)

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
