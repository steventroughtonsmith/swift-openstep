#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
"""Check queue observations against real files and live/dead worker processes."""
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'scripts'))
spec = importlib.util.spec_from_file_location('openstep_console_client', ROOT/'scripts/console-agent.py')
client = importlib.util.module_from_spec(spec)
spec.loader.exec_module(client)

class LocalGuest:
    def run(self, command):
        result = subprocess.run(['/bin/bash','-c',command], capture_output=True)
        return result.stdout + result.stderr, result.returncode

class ConsoleClientTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix='openstep-console-client-')
        self.previous_root = client.ROOT
        client.ROOT = self.directory.name
        self.root = Path(self.directory.name)
        self.job = 'job-0123456789abcdef'
        self.guest = LocalGuest()

    def tearDown(self):
        client.ROOT = self.previous_root
        self.directory.cleanup()

    def test_unknown_job_is_not_running(self):
        with self.assertRaises(FileNotFoundError):
            client.poll(self.guest, self.job)

    def test_queued_job(self):
        (self.root/(self.job+'.ready')).touch()
        self.assertEqual(client.poll(self.guest,self.job),'queued\n')

    def test_running_requires_live_worker(self):
        (self.root/(self.job+'.running')).touch()
        worker = subprocess.Popen(['/bin/sleep','10'])
        try:
            (self.root/(self.job+'.pid')).write_text(str(worker.pid))
            self.assertEqual(client.poll(self.guest,self.job),'running\n')
        finally:
            worker.terminate()
            worker.wait(timeout=2)
        self.assertEqual(client.poll(self.guest,self.job),'unconfirmed\n')

    def test_terminal_status_and_output_take_precedence(self):
        (self.root/(self.job+'.running')).touch()
        (self.root/(self.job+'.status')).write_text('7\n')
        (self.root/(self.job+'.output')).write_text('Expected failure\n')
        self.assertEqual(client.poll(self.guest,self.job),'7\nExpected failure\n')

    def test_malformed_identifier(self):
        for job in ['job-', 'job-job', 'job-0123456789abcdef.extra']:
            with self.assertRaises(ValueError):
                client.poll(self.guest,job)

if __name__ == '__main__':
    unittest.main()
