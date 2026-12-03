#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Check reusable source for private inputs, binary assets and deployment data."""
import argparse
import ipaddress
from pathlib import Path
import re
import sys

GENERATED = {'build', 'SDK', '__pycache__'}
FORBIDDEN = {'samples', 'Private', '.local', '.aws', '.codex', '.agents',
             'NextDeveloper', 'NextLibrary', '.env', '.DS_Store'}
SOURCE_SUFFIXES = {'.swift', '.c', '.m', '.h', '.s', '.py', '.sh', '.json',
                   '.md', '.modulemap', '.txt', '.yml', '.yaml'}
SOURCE_NAMES = {'.gitignore', '.gitattributes', '.editorconfig', 'LICENSE', 'NOTICE'}
HOME_PATH = re.compile(r'/(?:Users|home|me)/[^\s"\']+')
ADDRESS = re.compile(r'(?<![\w.])(?:\d{1,3}\.){3}\d{1,3}(?![\w.])')
PRIVATE_KEY = re.compile(r'-----BEGIN(?: [A-Z]+)* PRIVATE KEY-----')


def audit_tree(root, strict=False):
    errors = []
    for path in sorted(root.rglob('*')):
        relative = path.relative_to(root)
        parts = relative.parts
        if '.git' in parts:
            continue
        generated = next((part for part in parts if part in GENERATED), None)
        if generated:
            if strict and path.name == generated:
                errors.append(str(relative) + ': local build, cache or SDK input')
            continue
        if path.is_symlink():
            errors.append(str(relative) + ': source releases require regular files, not symlinks')
            continue
        if any(part in FORBIDDEN or part.startswith('.env.') or
               part.endswith(('.app', '.framework', '.xcassets')) for part in parts):
            errors.append(str(relative) + ': excluded private input or asset')
            continue
        if path.is_dir():
            continue
        if not path.is_file():
            errors.append(str(relative) + ': unsupported filesystem entry')
            continue
        if path.name not in SOURCE_NAMES and path.suffix not in SOURCE_SUFFIXES:
            errors.append(str(relative) + ': unsupported source-release file type')
            continue
        try:
            text = path.read_text(encoding='utf-8')
        except (UnicodeError, OSError):
            errors.append(str(relative) + ': unreadable or binary content')
            continue
        if '\0' in text:
            errors.append(str(relative) + ': binary content')
        if HOME_PATH.search(text):
            errors.append(str(relative) + ': personal home path')
        if PRIVATE_KEY.search(text):
            errors.append(str(relative) + ': private key material')
        for match in ADDRESS.findall(text):
            try:
                address = ipaddress.ip_address(match)
            except ValueError:
                continue
            if address.is_private:
                errors.append(str(relative) + ': deployment address')
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--strict', action='store_true',
                        help='Also reject local build, cache and SDK directories')
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    errors = audit_tree(root, strict=args.strict)
    if errors:
        print('\n'.join(errors))
        return 1
    print('PASS: public source contains only allowed text source, with no detected private inputs, assets, deployment addresses, home paths, keys or symlinks')
    return 0


if __name__ == '__main__':
    sys.exit(main())
