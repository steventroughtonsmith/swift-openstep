#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Capture and send input to an instrumented OPENSTEP app using its private queue."""
import argparse
import json
import plistlib
import re
import secrets
import shlex
import subprocess
import tempfile
import time
from guest import Guest


def openstep_string(value):
    result = '"'
    for character in value:
        code = ord(character)
        if character in '\\"':
            result += '\\' + character
        elif 32 <= code < 127:
            result += character
        elif code <= 0xffff:
            result += '\\U%04x' % code
        else:
            code -= 0x10000
            result += '\\U%04x\\U%04x' % (0xd800 + (code >> 10), 0xdc00 + (code & 1023))
    return result + '"'


def encode_request(request):
    return ('{\n' + ''.join('\t%s = %s;\n' % (openstep_string(key), openstep_string(str(value))) for key, value in request.items()) + '}\n').encode('ascii')


def decode_reply(data):
    result = subprocess.run(['plutil', '-convert', 'xml1', '-o', '-', '--', '-'], input=data, capture_output=True, check=True)
    return plistlib.loads(result.stdout)


def request(guest, root, action, timeout=10, **fields):
    if not re.fullmatch(r'/[A-Za-z0-9_/-]+', root):
        raise ValueError('Unsupported automation directory')
    identifier = secrets.token_hex(8)
    lock = root + '/client-lock'
    _, status = guest.run('mkdir ' + shlex.quote(lock))
    if status:
        raise RuntimeError('Another client holds the application queue')
    try:
        with tempfile.NamedTemporaryFile() as file:
            file.write(encode_request(dict(id=identifier, action=action, **fields)))
            file.flush()
            guest.push(file.name, root + '/request.incoming')
        _, status = guest.run('mv ' + shlex.quote(root + '/request.incoming') + ' ' + shlex.quote(root + '/request.plist'))
        if status:
            raise RuntimeError('Cannot publish application request')
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            data, status = guest.run('if test -f ' + root + '/response.plist; then cat ' + root + '/response.plist; fi')
            if status:
                raise RuntimeError('Cannot read application reply')
            if data.strip():
                reply = decode_reply(data)
                if reply.get('id') == identifier:
                    if reply.get('status') != 'ok':
                        raise RuntimeError(reply.get('message', 'Application rejected request'))
                    return reply
            time.sleep(0.25)
        raise TimeoutError('Application did not reply; request was not repeated')
    finally:
        guest.run('rmdir ' + shlex.quote(lock))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory')
    commands = parser.add_subparsers(dest='action', required=True)
    commands.add_parser('windows')
    commands.add_parser('menus')
    menu = commands.add_parser('menu')
    menu.add_argument('path')
    for action in ('capture', 'views', 'click', 'type', 'drag', 'scroll', 'resize'):
        command = commands.add_parser(action)
        command.add_argument('window', type=int)
        if action == 'capture':
            command.add_argument('output')
        if action == 'resize':
            command.add_argument('width', type=float)
            command.add_argument('height', type=float)
        if action in ('click', 'drag', 'scroll'):
            command.add_argument('x', type=float)
            command.add_argument('y', type=float)
        if action == 'click':
            command.add_argument('--count', type=int, choices=(1, 2), default=1)
        if action == 'drag':
            command.add_argument('to_x', type=float)
            command.add_argument('to_y', type=float)
        if action == 'scroll':
            command.add_argument('fraction', type=float)
        if action == 'type':
            command.add_argument('text')
            command.add_argument('--modifiers', type=int, default=0)
    args = parser.parse_args()
    guest = Guest()
    try:
        fields = {key: value for key, value in vars(args).items() if key not in ('directory', 'action', 'output')}
        reply = request(guest, args.directory, args.action, **fields)
        if args.action == 'capture':
            guest.pull(args.directory + '/capture.tiff', args.output)
        print(json.dumps(reply, indent=2))
    finally:
        guest.close()


if __name__ == '__main__':
    main()
