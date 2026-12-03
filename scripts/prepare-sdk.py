#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Stage original OPENSTEP headers for Clang; do not copy this SDK into git."""
import argparse
import re
import tarfile
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('archive', nargs='?', default='build/openstep-sdk.tar.gz')
parser.add_argument('--destination', default='SDK/OPENSTEP4.2')
args = parser.parse_args()
root = Path(args.destination)
root.mkdir(parents=True, exist_ok=True)
count = 0
with tarfile.open(args.archive) as archive:
    for member in archive:
        name = member.name.lstrip('/')
        target = root / name
        if not target.resolve().is_relative_to(root.resolve()):
            raise ValueError(f'Unsafe archive path: {name}')
        if member.isfile():
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(archive.extractfile(member).read())
            count += 1
        elif member.isdir():
            target.mkdir(parents=True, exist_ok=True)
        else:
            raise ValueError(f'Expected regular SDK header, found {name}')
(root / 'usr').mkdir(exist_ok=True)
include = root / 'usr/include'
if not include.is_symlink():
    include.symlink_to('../NextDeveloper/Headers')
for framework in ('Foundation', 'AppKit'):
    base = root / 'NextLibrary/Frameworks' / f'{framework}.framework'
    headers = base / 'Headers'
    if not headers.is_symlink():
        headers.symlink_to('Versions/B/Headers')
    modules = base / 'Modules'
    modules.mkdir(exist_ok=True)
    (modules / 'module.modulemap').write_text(
        f'framework module {framework} {{\n'
        f'  umbrella header "{framework}.h"\n  export *\n}}\n')
# Expose the original runtime headers for Swift's Selector overlay.
(root / 'NextDeveloper/Headers/objc/module.modulemap').write_text(
    'module ObjectiveC [system] {\n  header "objc.h"\n'
    '  header "objc-runtime.h"\n  export *\n}\n')
(root / 'NextDeveloper/Headers/sound/module.modulemap').write_text(
    'module Sound [system] {\n  header "sound.h"\n  export *\n}\n')
# NeXT's preprocessor concatenates strings in #include; modern Clang does not.
# Resolve only these machine-header indirections to their original i386 files.
pattern = re.compile(r'^(\s*#\s*(?:include|import)\s+)ARCH_INCLUDE\(\s*([^,]+),\s*([^\)]+)\)', re.M)
normalized = 0
for header in (root / 'NextDeveloper/Headers').rglob('*'):
    if not header.is_file():
        continue
    text = header.read_text(encoding='latin1')
    text, changed = pattern.subn(lambda m: m[1] + '<' + m[2].strip() + 'i386/' + m[3].strip() + '>', text)
    if changed:
        header.write_text(text, encoding='latin1')
        normalized += changed
print(f'Staged {count} original headers; resolved {normalized} i386 include directives')
