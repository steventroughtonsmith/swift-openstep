#!/usr/bin/env python3
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Lower i386 LOCAL_SECTDIFF relocations to OPENSTEP's SECTDIFF form.

Both represent a section address difference followed by a PAIR relocation.
LOCAL_SECTDIFF additionally restricts symbol coalescing; this bootstrap uses
no coalesced sections, so the older form preserves its semantics.
"""
import struct
import sys
from pathlib import Path

path = Path(sys.argv[1])
data = bytearray(path.read_bytes())
magic, cpu, subtype, kind, ncmds, sizeofcmds, flags = struct.unpack_from('<7I', data)
if (magic, cpu, kind) != (0xfeedface, 7, 1):
    raise SystemExit('Expected an i386 Mach-O object')
offset = 28
changed = 0
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<2I', data, offset)
    if cmd not in (1, 2, 11):
        raise SystemExit(f'Unexpected load command: {cmd:#x}')
    if cmd == 1:  # LC_SEGMENT
        nsects = struct.unpack_from('<I', data, offset + 48)[0]
        for index in range(nsects):
            section = offset + 56 + 68 * index
            section_flags = struct.unpack_from('<I', data, section + 56)[0]
            if section_flags & 0xff == 0xb:  # S_COALESCED
                raise SystemExit('Cannot lower relocations with coalesced sections')
            reloff, nreloc = struct.unpack_from('<2I', data, section + 48)
            for i in range(nreloc):
                address = reloff + 8 * i
                word = struct.unpack_from('<I', data, address)[0]
                if word & 0x80000000 and (word >> 24) & 0xf == 4:
                    if i + 1 == nreloc:
                        raise SystemExit('Missing PAIR relocation')
                    pair = struct.unpack_from('<I', data, address + 8)[0]
                    if not pair & 0x80000000 or (pair >> 24) & 0xf != 1:
                        raise SystemExit('Expected scattered PAIR relocation')
                    struct.pack_into('<I', data, address, (word & ~(0xf << 24)) | (2 << 24))
                    changed += 1
    offset += size
path.write_bytes(data)
print(f'Lowered {changed} LOCAL_SECTDIFF relocation(s) for OPENSTEP')
