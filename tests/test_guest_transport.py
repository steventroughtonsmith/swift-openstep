#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Test disk-free command streaming and atomic binary transfers against real Perl/Bash."""
import importlib.util
import os
from pathlib import Path
import select
import signal
import socket
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('openstep_guest', ROOT/'scripts/guest.py')
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

class ProcessSocket:
    def __init__(self):
        self.process = subprocess.Popen(['/bin/bash', '--noprofile', '--norc'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
        self.timeout = 0.5
    def gettimeout(self): return self.timeout
    def settimeout(self, value): self.timeout = value
    def sendall(self, data):
        self.process.stdin.write(data.replace(b'\r\n', b'\n'))
        self.process.stdin.flush()
    def recv(self, size):
        ready, _, _ = select.select([self.process.stdout], [], [], self.timeout)
        if not ready: raise TimeoutError()
        return os.read(self.process.stdout.fileno(), size)
    def close(self):
        if self.process.poll() is None:
            os.killpg(self.process.pid, signal.SIGTERM)
        self.process.communicate(timeout=3)

class GuestTransportTests(unittest.TestCase):
    def setUp(self):
        self.guest = module.Guest.__new__(module.Guest)
        self.guest.socket = ProcessSocket()
        self.guest.shell = '/bin/bash'
        self.guest.pending = b''
        self.guest.buffer = b''
    def tearDown(self): self.guest.close()

    def test_multiline_quoting_status_and_no_temp_requirement(self):
        output, status = self.guest.run("TMPDIR=/nonexistent; printf '%s\\n' 'literal $() `text`'; printf 'second\\n'; exit 7")
        self.assertEqual(output, b'literal $() `text`\nsecond\n')
        self.assertEqual(status, 7)
        self.assertEqual(self.guest.run('echo still-connected'), (b'still-connected\n', 0))

    def test_binary_round_trip(self):
        with tempfile.TemporaryDirectory(prefix='openstep-transport-') as directory:
            root = Path(directory)
            original = root/'original'
            original.write_bytes(bytes(range(256))*257)
            target = root/'uploaded'
            self.guest.push(original, target)
            result = root/'downloaded'
            self.guest.pull(target, result)
            self.assertEqual(result.read_bytes(), original.read_bytes())

    def test_low_space_preserves_destination(self):
        with tempfile.TemporaryDirectory(prefix='openstep-transport-') as directory:
            root = Path(directory)
            original, destination = root/'source', root/'destination'
            original.write_bytes(b'new')
            destination.write_bytes(b'original')
            self.guest._free_bytes = lambda _: 0
            with self.assertRaisesRegex(RuntimeError, 'Insufficient guest space'):
                self.guest.push(original, destination)
            self.assertEqual(destination.read_bytes(), b'original')

    def test_rejects_shell_metacharacters_in_transfer_path(self):
        with self.assertRaises(ValueError):
            self.guest.push('/unused', '/tmp/$(invalid)')

    def test_native_disk_report_without_k_option(self):
        reports = iter([(b'usage: df [ -i ]\n', 1), (b'Filesystem kbytes used avail capacity Mounted on\n/dev/hd0a 1027086 410074 514303 44% /\n', 0)])
        self.guest.run = lambda _: next(reports)
        self.assertEqual(self.guest._free_bytes('/tmp'), 514303 * 1024)

    def test_ambiguous_fallback_disk_units_are_rejected(self):
        reports = iter([(b'usage\n', 1), (b'Filesystem blocks used avail capacity\n/disk 1000 100 900 10%\n', 0)])
        self.guest.run = lambda _: next(reports)
        with self.assertRaisesRegex(RuntimeError, 'units'):
            self.guest._free_bytes('/tmp')

if __name__ == '__main__':
    unittest.main()
