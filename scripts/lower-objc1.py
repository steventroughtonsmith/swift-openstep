#!/usr/bin/env python3
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Lower the supported portion of Swift's Darwin ObjC output to ObjC1 sections.

This is an experimental platform backend adapter, not an AppKit facade. The
imported declarations and all method-call instructions are compiler-generated.
Reject unsupported ObjC2 metadata rather than generating a misleading binary.
"""
import argparse
import re
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('source')
parser.add_argument('destination')
parser.add_argument('--metadata-ready', action='store_true', help='Class IR pass has already emitted ObjC1 module records')
parser.add_argument('--no-objc-module', action='store_true', help='Pure Swift metadata unit without Objective-C records')
args = parser.parse_args()
source = Path(args.source).read_text()
for section in ('__objc_superrefs', '__objc_classlist', '__objc_data', '__objc_const'):
    if section in source:
        raise SystemExit(f'ObjC1 lowering does not yet support {section}')
# OPENSTEP's runtime dereferences every module's symbol table. Clang emits a
# null table for import-only units; emit the same empty v5 table as native cc.
module = re.compile(r"(?m)^(l_OBJC_MODULES):\n[^\n]*\.long\s+7[^\n]*\n[^\n]*\.long\s+16[^\n]*\n([^\n]*\.long\s+[^\n]+)\n[^\n]*\.long\s+0[^\n]*\n")
source, module_count = module.subn(
    lambda m: m[1] + ":\n\t.long\t5\n\t.long\t16\n" + m[2] +
    "\n\t.long\tL_SWIFT_OBJC_SYMBOLS\n", source)
if args.no_objc_module:
    if args.metadata_ready or module_count or re.search(r'__objc_|l_OBJC_', source):
        raise SystemExit('Expected a pure Swift unit without Objective-C records')
elif args.metadata_ready:
    if module_count or not re.search(r'l_OBJC_MODULES:\n[^\n]*\.long\s+5[^\n]*\n[^\n]*\.long\s+16', source):
        raise SystemExit('Expected pre-lowered v5 module metadata')
elif module_count != 1:
    raise SystemExit('Expected one empty imported Objective-C module record')
if not args.metadata_ready and not args.no_objc_module:
    source += "\n\t.section\t__OBJC,__symbols,regular,no_dead_strip\n\t.p2align 2\nL_SWIFT_OBJC_SYMBOLS:\n\t.long 0\n\t.long 0\n\t.short 0\n\t.short 0\n"
# Class references in ObjC1 are writable name pointers fixed up by the real
# runtime. Modern ObjC2 instead references exported class-record symbols.
class_names = set()
updated = []
in_class_refs = False
for line in source.splitlines():
    if line.strip().startswith('.section'):
        in_class_refs = '__objc_classrefs' in line
    match = re.match(r"(\s*\.long\s+)_OBJC_CLASS_\$_([A-Za-z_][A-Za-z_0-9]*)(\s*(?:##[^\n]*)?)$", line)
    if in_class_refs and match:
        class_names.add(match[2])
        line = match[1] + 'L_SWIFT_CLASS_NAME_' + match[2] + match[3]
    updated.append(line)
source = '\n'.join(updated) + '\n'
for name in sorted(class_names):
    source += "\n\t.lazy_reference .objc_class_name_" + name + "\n"
    source += "\t.section __OBJC,__class_names,cstring_literals\nL_SWIFT_CLASS_NAME_" + name + ":\n\t.asciz \"" + name + "\"\n"
lines = []
for line in source.splitlines():
    directive = line.strip()
    if directive.startswith(('.macosx_version_min', '.subsections_via_symbols', '.linker_option', '.cfi_', '.data_region', '.end_data_region')):
        continue
    if re.match(r'\s*\.section\s+__DATA,__objc_classrefs', line):
        line = '\t.section\t__OBJC,__cls_refs,literal_pointers,no_dead_strip'
    elif re.match(r'\s*\.section\s+__DATA,__objc_selrefs', line):
        line = '\t.section\t__OBJC,__message_refs,literal_pointers,no_dead_strip'
    elif re.match(r'\s*\.section\s+__TEXT,__objc_methname', line):
        line = '\t.section\t__OBJC,__meth_var_names,cstring_literals'
    elif re.match(r'\s*\.section\s+__TEXT,__literal16,16byte_literals', line):
        # The old linker predates S_16BYTE_LITERALS. Keep the same aligned
        # constant bytes in an ordinary read-only section (including x87 f80).
        line = '\t.section\t__TEXT,__const,regular'
    lines.append(line)
Path(args.destination).write_text('\n'.join(lines) + '\n')
