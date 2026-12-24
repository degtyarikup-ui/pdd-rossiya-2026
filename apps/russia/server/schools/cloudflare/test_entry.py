"""Regression coverage for the Python Worker's scheduled entry point."""

import importlib.util
import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import AsyncMock, Mock, patch


class FakeWorkerEntrypoint:
    def __init__(self, ctx, env):
        self.ctx = ctx
        self.env = env


def load_entry():
    # These Worker-specific imports only exist in Cloudflare's runtime.
    # Load the actual entry.py under CPython, with just the platform API stubbed.
    imports = {
        "js": SimpleNamespace(),
        "pyodide": SimpleNamespace(),
        "pyodide.ffi": SimpleNamespace(to_js=Mock()),
        "workers": SimpleNamespace(
            DurableObject=type("DurableObject", (), {}),
            Response=Mock(),
            WorkerEntrypoint=FakeWorkerEntrypoint,
            wsgi=Mock(),
        ),
        "portal.student_links": SimpleNamespace(
            LAUNCH_HOST="join.pdd-drive.app", student_web_fallback=Mock()
        ),
    }
    spec = importlib.util.spec_from_file_location(
        "schools_worker_entry", Path(__file__).with_name("entry.py")
    )
    entry = importlib.util.module_from_spec(spec)
    with patch.dict(sys.modules, imports):
        spec.loader.exec_module(entry)
    return entry


class ScheduledTests(unittest.IsolatedAsyncioTestCase):
    async def test_runtime_signature_and_awaited_maintenance(self):
        maintenance = AsyncMock()
        portal = Mock(
            getByName=Mock(return_value=SimpleNamespace(maintenance=maintenance))
        )
        env = SimpleNamespace(PORTAL=portal)
        ctx = object()
        worker = load_entry().Default(ctx, env)

        # Cloudflare passes controller, env and ctx to Python scheduled().
        await worker.scheduled(object(), env, ctx)

        portal.getByName.assert_called_once_with("schools-v1")
        maintenance.assert_awaited_once_with()

    async def test_maintenance_error_propagates_to_cron(self):
        maintenance = AsyncMock(side_effect=RuntimeError("maintenance failed"))
        portal = Mock(
            getByName=Mock(return_value=SimpleNamespace(maintenance=maintenance))
        )
        env = SimpleNamespace(PORTAL=portal)
        ctx = object()
        worker = load_entry().Default(ctx, env)

        with self.assertRaisesRegex(RuntimeError, "maintenance failed"):
            await worker.scheduled(object(), env, ctx)

        portal.getByName.assert_called_once_with("schools-v1")
        maintenance.assert_awaited_once_with()
