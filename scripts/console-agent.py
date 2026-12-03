#!/usr/bin/env python3
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Submit commands to the existing console session through its private file queue."""
import argparse
import os
import re
import secrets
import sys
import tempfile
import time
from pathlib import Path
from guest import Guest

ROOT = os.environ.get('OPENSTEP_AUTOMATION_ROOT', '/tmp/swift-openstep-automation')

def submit(guest, command):
    job = 'job-' + secrets.token_hex(8)
    with tempfile.NamedTemporaryFile('w', suffix='.sh', encoding='ascii') as script:
        script.write(command + '\n')
        script.flush()
        guest.push(script.name, ROOT + '/' + job + '.incoming')
    output, status = guest.run(f'mv {ROOT}/{job}.incoming {ROOT}/{job}.ready\necho {job}.ready >> {ROOT}/requests')
    if status:
        raise RuntimeError(output.decode('latin1'))
    return job

def poll(guest, job):
    if not re.fullmatch(r'job-[0-9a-f]{16}', job):
        raise ValueError('Invalid job identifier')
    output, status = guest.run(f'''if test -f {ROOT}/{job}.status; then
cat {ROOT}/{job}.status
elif test -f {ROOT}/{job}.ready; then
echo queued
elif test -f {ROOT}/{job}.running; then
if test -f {ROOT}/{job}.pid; then
worker=$(cat {ROOT}/{job}.pid)
case "$worker" in
''|*[!0-9]*) echo unconfirmed;;
*) if test "$worker" -gt 1 && kill -0 "$worker" 2>/dev/null; then echo running; else echo unconfirmed; fi;;
esac
else echo unconfirmed
fi
else
echo 'Unknown queue job'
exit 66
fi
if test -f {ROOT}/{job}.output; then cat {ROOT}/{job}.output; fi''')
    if status == 66:
        raise FileNotFoundError('Unknown queue job: ' + job)
    if status:
        raise RuntimeError(output.decode('latin1'))
    return output.decode('latin1')

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest='action', required=True)
    run = actions.add_parser('run')
    run.add_argument('command')
    run.add_argument('--wait', type=float, default=30)
    check = actions.add_parser('poll')
    check.add_argument('job')
    args = parser.parse_args()
    guest = Guest()
    try:
        if args.action == 'poll':
            print(poll(guest, args.job), end='')
            return
        job = submit(guest, args.command)
        print(job, flush=True)
        deadline = time.monotonic() + args.wait
        while time.monotonic() < deadline:
            output = poll(guest, job)
            if not output.startswith(('running\n', 'queued\n', 'unconfirmed\n')):
                print(output, end='')
                return
            time.sleep(1)
        print('Still running; poll this job for its output.')
    finally:
        guest.close()

if __name__ == '__main__':
    main()
