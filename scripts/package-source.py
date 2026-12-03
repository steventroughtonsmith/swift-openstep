#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Audit and archive reusable source without SDKs, outputs or local configuration."""
import argparse
from pathlib import Path
import subprocess
import sys
import tarfile

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('output', nargs='?', default='build/SwiftOPENSTEP-source.tar.gz')
args = parser.parse_args()
subprocess.run([sys.executable, '-B', str(root/'scripts/audit-public.py')], check=True)
excluded = {'.git', '.local', 'SDK', 'build', '__pycache__', '.DS_Store'}
output = Path(args.output).resolve()
output.parent.mkdir(parents=True, exist_ok=True)
temporary = output.with_name(output.name + '.incoming')
count = 0
try:
    with tarfile.open(temporary, 'w:gz') as archive:
        for path in sorted(root.rglob('*')):
            relative = path.relative_to(root)
            if any(part in excluded for part in relative.parts) or path.suffix == '.pyc':
                continue
            if path.is_symlink():
                raise ValueError('Package canonical files rather than symlinks: ' + str(relative))
            if not path.is_file() or path.resolve() in (output, temporary):
                continue
            info = archive.gettarinfo(str(path), arcname=str(Path('SwiftOPENSTEP')/relative))
            info.uid = info.gid = 0
            info.uname = info.gname = ''
            info.mtime = 0
            with path.open('rb') as source:
                archive.addfile(info, source)
            count += 1
    temporary.replace(output)
finally:
    if temporary.exists():
        temporary.unlink()
print('Packaged %d audited source files' % count)
