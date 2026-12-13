"""Exercise the provider lifecycle without consuming sandbox starts."""
import importlib.util
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch


spec = importlib.util.spec_from_file_location("provider", sys.argv.pop())
provider = importlib.util.module_from_spec(spec)
spec.loader.exec_module(provider)
A, B = "nova-" + "a" * 26, "nova-" + "b" * 26


class PoolTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        provider.ROOT = Path(tmp.name)
        provider.CURRENT = provider.ROOT / "current"

        def start(lease, directory):
            directory.mkdir()
            (directory / "id").write_text("box")

        self.start = self.enterContext(patch.object(provider, "start", side_effect=start))
        self.connect = self.enterContext(patch.object(provider, "connect"))
        self.api = self.enterContext(patch.object(provider, "boat"))
        self.api.return_value = {"sandboxes": [], "failures": []}

    def test_release_only_renews_last_user_and_never_stops_a_busy_vm(self):
        provider.manage("create", A)
        provider.manage("create", B)
        self.start.assert_called_once()
        provider.manage("destroy", A)
        with self.assertRaisesRegex(RuntimeError, "in use"):
            provider.manage("stop")
        self.api.assert_not_called()
        provider.manage("destroy", B)
        provider.manage("destroy", B)
        self.api.assert_called_once_with("extend", "box", "--ttl", str(provider.TTL))
        provider.manage("stop")
        self.api.assert_called_with("delete", "--yes", "--label", f"nova-lease={A}")
        self.assertFalse(provider.CURRENT.exists())

    def test_outage_does_not_start_another_vm(self):
        provider.manage("create", A)
        self.connect.side_effect = subprocess.CalledProcessError(255, "ssh")
        self.api.side_effect = RuntimeError("unreachable")
        with self.assertRaisesRegex(RuntimeError, "unreachable"):
            provider.manage("create", B)
        self.start.assert_called_once()
        self.assertEqual(provider.CURRENT.read_text(), A)

    def test_expired_vm_replaced_and_late_release_ignored(self):
        provider.manage("create", A)
        self.connect.side_effect = subprocess.CalledProcessError(255, "ssh")
        provider.manage("create", B)
        self.assertEqual(self.start.call_count, 2)
        self.assertFalse((provider.ROOT / A).exists())
        self.api.reset_mock()
        provider.manage("destroy", A)
        self.api.assert_not_called()
        self.assertEqual(provider.CURRENT.read_text(), B)


if __name__ == "__main__":
    unittest.main()
