#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Exercise queue concurrency, bounded logs, reload, and private-directory checks."""
import os
from pathlib import Path
import secrets
import signal
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]

def wait_for(path, timeout=5):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if path.exists():
            return
        time.sleep(0.01)
    raise AssertionError('Timed out waiting for ' + path.name)

class ConsoleAgentTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.build = tempfile.TemporaryDirectory(prefix='openstep-agent-build-')
        cls.executable = Path(cls.build.name) / 'console-agent'
        subprocess.run(['cc', '-D_DARWIN_C_SOURCE', str(ROOT/'Automation/ConsoleAgent.c'), '-o', str(cls.executable)], check=True)

    @classmethod
    def tearDownClass(cls):
        cls.build.cleanup()

    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix='openstep-agent-test-')
        self.root = Path(self.directory.name)
        os.chmod(self.root, 0o700)
        env = dict(os.environ, OPENSTEP_AUTOMATION_SHELL='/bin/bash')
        self.process = subprocess.Popen([str(self.executable), str(self.root)], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        wait_for(self.root/'agent.ready')

    def tearDown(self):
        self.process.terminate()
        self.process.communicate(timeout=5)
        self.directory.cleanup()

    def submit(self, script):
        job = 'job-' + secrets.token_hex(8)
        (self.root/(job+'.ready')).write_text(script+'\n')
        with (self.root/'requests').open('a') as queue:
            queue.write(job+'.ready\n')
        return job

    def result(self, job):
        wait_for(self.root/(job+'.status'))
        return int((self.root/(job+'.status')).read_text()), (self.root/(job+'.output')).read_bytes()

    def test_exit_status_and_parallel_jobs(self):
        slow = self.submit("/usr/bin/perl -e 'select(undef,undef,undef,1);'; echo slow; exit 7")
        fast = self.submit('echo fast')
        self.assertEqual(self.result(fast), (0, b'fast\n'))
        self.assertFalse((self.root/(slow+'.status')).exists())
        self.assertEqual(self.result(slow), (7, b'slow\n'))

    def test_output_is_bounded_and_drained(self):
        job = self.submit('/usr/bin/perl -e \'print "x" x 2097152;\'')
        status, output = self.result(job)
        self.assertEqual(status, 0)
        self.assertEqual(len(output), 1024*1024)

    def test_reload_and_malformed_requests(self):
        with (self.root/'requests').open('a') as queue:
            queue.write('../../outside.ready\n')
        self.process.send_signal(signal.SIGUSR1)
        time.sleep(0.05)
        job = self.submit('echo after-reload')
        self.assertEqual(self.result(job), (0, b'after-reload\n'))

    def test_refuses_shared_or_symlinked_directory(self):
        with tempfile.TemporaryDirectory(prefix='openstep-agent-unsafe-') as name:
            root = Path(name)
            os.chmod(root, 0o755)
            result = subprocess.run([str(self.executable), str(root)], capture_output=True, timeout=2)
            self.assertEqual(result.returncode, 2)
            os.chmod(root, 0o700)
            link = root/'link'
            link.symlink_to(self.root, target_is_directory=True)
            result = subprocess.run([str(self.executable), str(link)], capture_output=True, timeout=2)
            self.assertEqual(result.returncode, 2)

    def test_reload_waits_for_existing_worker(self):
        slow = self.submit("/usr/bin/perl -e 'select(undef,undef,undef,1);'; echo completed")
        wait_for(self.root/(slow+'.pid'))
        self.process.send_signal(signal.SIGUSR1)
        fast = self.submit('echo after-reload')
        time.sleep(0.1)
        self.assertFalse((self.root/(fast+'.status')).exists())
        self.assertEqual(self.result(slow), (0,b'completed\n'))
        self.assertEqual(self.result(fast), (0,b'after-reload\n'))

if __name__ == '__main__':
    unittest.main()
