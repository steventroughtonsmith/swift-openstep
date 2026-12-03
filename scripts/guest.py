#!/usr/bin/env python3
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Use OPENSTEP's existing Telnet login without desktop keyboard capture.

No services or credentials are installed or changed. Commands run as the
existing guest user. This old protocol is suitable only on the private LAN.
"""
import argparse
import os
import re
import secrets
import shlex
import socket
import sys
import time
from pathlib import Path


class Guest:
    def __init__(self, host=None, user=None):
        host = host or os.environ.get('OPENSTEP_GUEST_HOST')
        user = user or os.environ.get('OPENSTEP_GUEST_USER')
        if not host or not user:
            raise ValueError('Set OPENSTEP_GUEST_HOST and OPENSTEP_GUEST_USER, or pass host and user')
        self.shell = os.environ.get('OPENSTEP_GUEST_SHELL', '/usr/bin/bash')
        if not re.fullmatch(r'/[A-Za-z0-9_./-]+', self.shell):
            raise ValueError('Unsupported guest shell path')
        self.socket = socket.create_connection((host, 23), 5)
        self.socket.settimeout(0.5)
        self.pending = b''
        self.buffer = b''
        self.until(b'login:', 10)
        self.send(user + '\n')
        response = self.until(re.compile(rb'(?:^[^\r\n]*[>%#$][ \t]+|Password:|Login incorrect)', re.M), 10)
        if b'Password:' in response or b'Login incorrect' in response:
            self.close()
            raise RuntimeError('Guest requires credentials; no password was attempted')
        self.send('exec ' + self.shell + ' --noprofile --norc --noediting\n')
        self.until(re.compile(rb'bash[^\r\n]*[$#] '), 10)
        self.send("stty -echo; PS1=''; PS2=''; echo __SWIFT_READY__\n")
        self.until(re.compile(rb'(?:^|\n)__SWIFT_READY__\r?\n'), 10)
        self.buffer = b''

    def send(self, value):
        previous_timeout = self.socket.gettimeout()
        self.socket.settimeout(30)
        try:
            self.socket.sendall(value.replace('\n', '\r\n').encode('ascii'))
        finally:
            self.socket.settimeout(previous_timeout)

    def receive(self):
        data = self.socket.recv(65536)
        if not data:
            raise EOFError('Guest closed Telnet connection')
        self.pending += data
        output = bytearray()
        while self.pending:
            position = self.pending.find(b'\xff')
            if position < 0:
                output += self.pending
                self.pending = b''
                break
            output += self.pending[:position]
            self.pending = self.pending[position:]
            if len(self.pending) < 2:
                break
            command = self.pending[1]
            if command in (251, 252, 253, 254):
                if len(self.pending) < 3:
                    break
                option = self.pending[2]
                response = (253 if option in (1, 3) else 254) if command == 251 else 252 if command == 253 else None
                if response is not None:
                    self.socket.sendall(bytes((255, response, option)))
                self.pending = self.pending[3:]
            elif command == 250:
                end = self.pending.find(b'\xff\xf0', 2)
                if end < 0:
                    break
                self.pending = self.pending[end + 2:]
            elif command == 255:
                output.append(255)
                self.pending = self.pending[2:]
            else:
                self.pending = self.pending[2:]
        # Telnet NVT encodes a bare carriage return as CR NUL.
        self.buffer += bytes(output).replace(b'\r\x00', b'\r')
        if len(self.buffer) > 32 * 1024 * 1024:
            self.socket.close()
            raise RuntimeError('Guest output exceeded the bounded capture limit')

    def until(self, pattern, timeout):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            match = pattern.search(self.buffer) if hasattr(pattern, 'search') else None
            end = match.end() if match else self.buffer.find(pattern) + len(pattern) if isinstance(pattern, bytes) and pattern in self.buffer else -1
            if end >= 0:
                value, self.buffer = self.buffer[:end], self.buffer[end:]
                return value
            try:
                self.receive()
            except TimeoutError:
                continue
        raise TimeoutError(f'Guest response timed out: {self.buffer[-500:]!r}')

    def _stream(self, program, payload, timeout):
        ready = '__OPENSTEP_READY_' + secrets.token_hex(8) + '__'
        ending = '__OPENSTEP_END_' + secrets.token_hex(8) + '__'
        marker = '__OPENSTEP_DONE_' + secrets.token_hex(8) + '__'
        code = program(ready, ending, marker)
        self.send('/usr/bin/perl -e ' + shlex.quote(code) + '\n')
        initial = self.until(re.compile((ready + r'\r?\n|'+ marker + r':[0-9]+\r?\n').encode()), timeout)
        if ready.encode() not in initial:
            raise RuntimeError(initial.decode('latin1'))
        encoded = payload.hex()
        for start in range(0, len(encoded), 16384):
            chunk = encoded[start:start + 16384]
            self.send('\n'.join(chunk[i:i + 128] for i in range(0, len(chunk), 128)) + '\n')
        self.send(ending + '\n')
        result = self.until(re.compile(marker.encode() + rb':([0-9]+)\r?\n'), timeout)
        match = re.search(marker.encode() + rb':([0-9]+)\r?\n', result)
        return result[:match.start()].replace(b'\r\n', b'\n'), int(match.group(1))

    def run(self, command, timeout=30):
        # Stream scripts through a pipe. Transport itself needs no scratch file.
        # This keeps read-only diagnostics usable when a filesystem is full.
        shell = getattr(self, 'shell', '/usr/bin/bash')
        def program(ready, ending, marker):
            return ('$|=1; $SIG{PIPE}="IGNORE"; '
                    'open(S,"|' + shell + ' --noprofile --norc") or exit 127; '
                    'print "' + ready + '\n"; '
                    'while(<STDIN>){s/\\s//g;last if $_ eq "' + ending + '";print S pack("H*",$_);}'
                    'close(S); $s=$?; $s=($s&127)?128+($s&127):($s>>8); '
                    'print "' + marker + ':$s\n";')
        return self._stream(program, (command.rstrip() + '\n').encode('utf-8'), timeout)

    def _free_bytes(self, directory):
        output, status = self.run('df -k ' + shlex.quote(directory))
        if status:
            output, status = self.run('df ' + shlex.quote(directory))
            if not status and (not output or 'kbytes' not in output.decode('latin1').splitlines()[0].lower()):
                raise RuntimeError('Unrecognized guest disk-space units; transfer was not started')
        if status:
            raise RuntimeError('Cannot check guest free space: ' + output.decode('latin1'))
        lines = output.decode('latin1').splitlines()
        for line in reversed(lines):
            fields = line.split()
            if len(fields) > 4 and fields[3].isdigit():
                return int(fields[3]) * 1024
        raise RuntimeError('Unrecognized guest disk-space report; transfer was not started')

    def push(self, local, remote):
        path = str(remote)
        if not re.fullmatch(r'/[A-Za-z0-9_./-]+', path):
            raise ValueError('Transfer path contains unsupported characters')
        payload = Path(local).read_bytes()
        reserve = int(os.environ.get('OPENSTEP_MIN_FREE_BYTES', str(16 * 1024 * 1024)))
        if self._free_bytes(str(Path(path).parent)) < len(payload) + reserve:
            raise RuntimeError('Insufficient guest space; transfer was not started')
        temporary = path + '.upload-' + secrets.token_hex(8)
        def program(ready, ending, marker):
            return ('$|=1; umask(077); $ok=open(F,">' + temporary + '"); '
                    'if(!$ok){print "' + marker + ':1\n";exit 1;} binmode(F); '
                    'print "' + ready + '\n"; $n=0; '
                    'while(<STDIN>){s/\\s//g;last if $_ eq "' + ending + '";'
                    '$b=pack("H*",$_);$n+=length($b);$ok=0 if !print F $b;}'
                    '$ok=0 if !close(F);$ok=0 if $n!=' + str(len(payload)) + ';'
                    'if($ok){$ok=rename("' + temporary + '","' + path + '");}'
                    'unlink("' + temporary + '") if !$ok; '
                    '$s=$ok?0:1;print "' + marker + ':$s\n";')
        output, status = self._stream(program, payload, 120)
        if status:
            raise RuntimeError(output.decode('latin1') or 'Guest transfer failed; original destination was preserved')

    def pull(self, remote, local):
        path = str(remote)
        if not re.fullmatch(r'/[A-Za-z0-9_./-]+', path):
            raise ValueError('Transfer path contains unsupported characters')
        command = "/usr/bin/perl -e 'open(F,\"<" + path + "\") or die $!; binmode(F); while (read(F,$b,16384)) { print unpack(\"H*\",$b),\"\\n\"; } close(F) or die $!;'"
        output, status = self.run(command, timeout=180)
        if status:
            raise RuntimeError(output.decode('latin1'))
        Path(local).write_bytes(bytes.fromhex(output.decode('ascii')))

    def close(self):
        try:
            self.socket.sendall(b'exit\r\n')
        finally:
            self.socket.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', default=os.environ.get('OPENSTEP_GUEST_HOST'))
    parser.add_argument('--user', default=os.environ.get('OPENSTEP_GUEST_USER'))
    actions = parser.add_subparsers(dest='action', required=True)
    run = actions.add_parser('run')
    run.add_argument('command')
    run.add_argument('--timeout', type=float, default=30)
    for name in ('push', 'pull'):
        action = actions.add_parser(name)
        action.add_argument('source')
        action.add_argument('destination')
    args = parser.parse_args()
    guest = Guest(args.host, args.user)
    try:
        if args.action == 'run':
            output, status = guest.run(args.command, args.timeout)
            sys.stdout.buffer.write(output)
            return status
        if args.action == 'push':
            guest.push(args.source, args.destination)
        else:
            guest.pull(args.source, args.destination)
    finally:
        guest.close()
    return 0


if __name__ == '__main__':
    sys.exit(main())
