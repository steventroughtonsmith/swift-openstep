#!/usr/bin/env python3
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Emit OPENSTEP ObjC1 records for supported Swift-defined Objective-C classes.

Preserves Swift-generated bodies and Objective-C entry thunks. Currently accepts
fixed-layout NSObject subclasses without native Swift vtables or protocols;
unsupported layouts fail instead of silently adopting a different object model.
"""
import argparse
import json
import re
from pathlib import Path

SYM = r'@(?:"[^"\n]+"|[-A-Za-z$._0-9]+)'

def legacy_encoding(text):
    """Keep the encoded types/frame size, adjusting native argument offsets."""
    def type_end(pos):
        while pos < len(text) and text[pos] in 'rnNoORV':
            pos += 1
        if text[pos] == '^':
            return type_end(pos + 1)
        if text[pos] in '{[(':
            closing = {'{': '}', '[': ']', '(': ')'}[text[pos]]
            depth, start = 1, pos + 1
            while depth:
                if text[start] == text[pos]: depth += 1
                if text[start] == closing: depth -= 1
                start += 1
            return start
        end = pos + 1
        if text[pos] == '@' and end < len(text) and text[end] == '?':
            end += 1
        return end
    result, pos = '', 0
    # Return type and total argument-frame size retain their original meaning.
    end = type_end(pos)
    size = re.match(r'\d+', text[end:])
    if not size:
        raise ValueError('Missing method frame size: ' + text)
    pos = end + len(size[0])
    result = text[:pos]
    while pos < len(text):
        end = type_end(pos)
        offset = re.match(r'\d+', text[end:])
        if not offset:
            raise ValueError('Missing method argument offset: ' + text)
        result += text[pos:end] + str(int(offset[0]) + 8)
        pos = end + len(offset[0])
    return result

def values(text):
    result, start, depth, quoted, escaped = [], 0, 0, False, False
    for i, char in enumerate(text):
        if quoted:
            if char == '"' and not escaped:
                quoted = False
            escaped = char == '\\' and not escaped
            continue
        if char == '"':
            quoted = True
        elif char in '<{[(':
            depth += 1
        elif char in '>}])':
            depth -= 1
        elif char == ',' and depth == 0:
            result.append(text[start:i].strip())
            start = i + 1
    result.append(text[start:].strip())
    return result

def initializer(line):
    match = re.search(r'\} (\{ .* \}), section', line)
    if not match:
        raise ValueError('Unrecognized class record: ' + line[:120])
    return values(match[1][2:-2])

def lower(source, value_metadata=False):
    lines = source.splitlines()
    globals = {m[1]: line for line in lines if (m := re.match('^(' + SYM + r') = ', line))}
    removed, extra, classes, metadata = set(), [], [], {}
    stored_destructors = {}
    field_offsets = {}
    native_sizes = json.loads((Path(__file__).resolve().parents[1] / 'Runtime/OPENSTEP42-i386-layouts.json').read_text())
    for symbol, line in globals.items():
        if not symbol.endswith('CMf"'):
            continue
        name = re.search(r'@"OBJC_METACLASS_\$_([A-Za-z_][A-Za-z0-9_]*)"', line)[1]
        parent = re.search(r'ptr @"OBJC_CLASS_\$_([A-Za-z_][A-Za-z0-9_]*)"', line)[1]
        if parent not in native_sizes:
            raise ValueError('Superclass not yet supported: ' + parent)
        stem = symbol[:-3]
        descriptor = globals[stem + 'Mn"']
        flags = int(re.search(r'> <\{ i32 (\d+)', descriptor)[1])
        if flags & 0x80000080:
            raise ValueError('Native Swift vtables and generic classes are not yet supported')
        data = initializer(globals['@_DATA_' + name])
        if data[3] != 'ptr null' or any(data[i] != 'ptr null' for i in (6, 8, 9)):
            raise ValueError('Ivar layouts, properties, and protocols are not yet supported')
        size = int(data[2].split()[1])
        start = int(data[1].split()[1])
        if start < 4 or size < start:
            raise ValueError('Unexpected imported-superclass instance layout')
        # Swift emits imported ObjC superclasses as opaque and starts fields at
        # sizeof(isa). ObjC2 normally slides these at registration; ObjC1 needs
        # the same adjustment emitted into its fixed native class/ivar records.
        slide = native_sizes[parent] - start
        ivars = 'null'
        if data[7] != 'ptr null':
            modern_ivars = data[7][4:]
            ivar_source = globals[modern_ivars]
            fields = re.findall(r'\{ ptr, ptr, ptr, i32, i32 \} \{ ptr (' + SYM + r'), ptr (' + SYM + r'), ptr (' + SYM + r'), i32 (\d+), i32 (\d+) \}', ivar_source)
            count_match = re.search(r'\} \{ i32 20, i32 (\d+)', ivar_source)
            if not count_match or len(fields) != int(count_match[1]):
                raise ValueError('Unrecognized stored-field layout')
            max_alignment = max(1 << int(field[3]) for field in fields)
            first_alignment = 1 << int(fields[0][3])
            if start != ((4 + first_alignment - 1) // first_alignment) * first_alignment:
                raise ValueError('Unexpected alignment of first stored field')
            slide = ((slide + max_alignment - 1) // max_alignment) * max_alignment
            native_fields = []
            end = start
            for offset_symbol, field_name, field_type, alignment, width in fields:
                offset_match = re.search(r'global i32 (\d+),', globals[offset_symbol])
                if not offset_match:
                    raise ValueError('Dynamic stored-field offsets are not supported')
                offset, width, alignment = int(offset_match[1]), int(width), 1 << int(alignment)
                if offset < end or width < 1 or offset + width > size or offset % alignment:
                    raise ValueError('Invalid fixed stored-field bounds or alignment')
                end = offset + width
                field_offsets[offset_symbol] = offset + slide
                offset += slide
                native_fields.append('{ ptr, ptr, i32 } { ptr ' + field_name + ', ptr ' + field_type + ', i32 ' + str(offset) + ' }')
            ivars = '@".openstep.ivars.' + name + '"'
            extra.append(ivars + ' = private constant { i32, [' + str(len(fields)) + ' x { ptr, ptr, i32 }] } { i32 ' + str(len(fields)) + ', [' + str(len(fields)) + ' x { ptr, ptr, i32 }] [' + ', '.join(native_fields) + '] }, section "__OBJC,__instance_vars,regular,no_dead_strip", align 4')
            removed.add(modern_ivars)
        size += slide
        name_pointer = data[4]
        methods_symbol = data[5][4:]
        methods = globals[methods_symbol]
        entries = re.findall(r'\{ ptr (' + SYM + r'), ptr (' + SYM + r'), ptr (' + SYM + r') \}', methods)
        count = int(re.search(r'\} \{ i32 12, i32 (\d+)', methods)[1])
        if len(entries) != count:
            raise ValueError('Unexpected Objective-C method list')
        destructor = stem + 'fD"'
        if not any(destructor in l and l.startswith('define ') for l in lines):
            raise ValueError('Missing compiler-generated destructor')
        cxx = [entry[2] for entry in entries if '.cxx_destruct' in entry[0]]
        if len(cxx) > 1:
            raise ValueError('Multiple stored-field destructors')
        if cxx:
            stored_destructors[destructor] = cxx[0]
        dealloc_name = '@"\\01L_selector_data(dealloc)"'
        dealloc_type = '@".openstep.dealloc.type"'
        thunk = '@".openstep.dealloc.' + name + '"'
        # A compiler-emitted ObjC dealloc thunk can retain self as an ordinary
        # method argument. Native ObjC1 release is already destroying self;
        # register exactly the consuming Swift destructor entry below.
        entries = [entry for entry in entries if entry[0] != dealloc_name]
        entries.append((dealloc_name, dealloc_type, thunk))
        method_type = '{ ptr, i32, [' + str(len(entries)) + ' x { ptr, ptr, ptr }] }'
        contents = ', '.join('{ ptr, ptr, ptr } { ptr ' + a + ', ptr ' + b + ', ptr ' + c + ' }' for a, b, c in entries)
        extra.append(methods_symbol + ' = internal global ' + method_type + ' { ptr null, i32 ' + str(len(entries)) + ', [' + str(len(entries)) + ' x { ptr, ptr, ptr }] [' + contents + '] }, section "__OBJC,__inst_meth,regular,no_dead_strip", align 4')
        parent_name = '@".openstep.parent.' + name + '"'
        extra.append(parent_name + ' = private constant [' + str(len(parent) + 1) + ' x i8] c"' + parent + '\\00", section "__OBJC,__class_names,cstring_literals"')
        root_name = '@".openstep.root.' + name + '"'
        extra.append(root_name + ' = private constant [9 x i8] c"NSObject\\00", section "__OBJC,__class_names,cstring_literals"')
        cls = '@"OBJC_CLASS_$_' + name + '"'
        meta = '@"OBJC_METACLASS_$_' + name + '"'
        fields = 'ptr ' + parent_name + ', ' + name_pointer + ', i32 0, i32 '
        extra.append(meta + ' = global %openstep.class { ptr ' + root_name + ', ' + fields + '2, i32 40, ptr null, ptr null, ptr null, ptr null }, section "__OBJC,__meta_class,regular,no_dead_strip", align 4')
        record = '%openstep.class { ptr ' + meta + ', ' + fields + '1, i32 ' + str(size) + ', ptr ' + ivars + ', ptr ' + methods_symbol + ', ptr null, ptr null }'
        if value_metadata:
            full = '@".openstep.fullclass.' + name + '"'
            extra.append(full + ' = global { ptr, %openstep.class } { ptr @object_witnesses, ' + record + ' }, section "__OBJC,__class,regular,no_dead_strip", align 4')
            extra.append(cls + ' = alias %openstep.class, ptr getelementptr inbounds ({ ptr, %openstep.class }, ptr ' + full + ', i32 0, i32 1)')
        else:
            extra.append(cls + ' = global ' + record + ', section "__OBJC,__class,regular,no_dead_strip", align 4')
        extra.append(stem + 'N" = alias %openstep.class, ptr ' + cls)
        extra.append('define internal void ' + thunk + '(ptr %self, ptr %selector) {\n  call swiftcc void ' + destructor + '(ptr swiftself %self)\n  ret void\n}')
        metadata[symbol] = cls
        classes.append(cls)
        removed.update((symbol, '@_DATA_' + name, '@_METACLASS_DATA_' + name, meta, cls, methods_symbol, stem + 'N"'))
    # Reflection/native Swift descriptors belong to the modern class metadata
    # representation, which is replaced by actual ObjC1 class objects above.
    for symbol, line in globals.items():
        if '__swift5_typeref' not in line and any(section in line for section in ('__constg_swiftt', '__swift5_', '__objc_classlist')):
            removed.add(symbol)
    result = []
    for line in lines:
        # Whole-module executable builds do not need cross-object coalescing of
        # hidden specialization helpers. ObjC1-era ld cannot address their
        # modern weak definitions; give these generated bodies local linkage.
        if line.startswith('define linkonce_odr hidden ') or re.match('^' + SYM + r' = linkonce_odr hidden ', line):
            line = line.replace('linkonce_odr hidden ', 'internal ', 1)
        match = re.match('^(' + SYM + r') = ', line)
        if match and match[1] in removed:
            continue
        if match and match[1] in field_offsets:
            line = re.sub(r'global i32 \d+,', 'global i32 ' + str(field_offsets[match[1]]) + ',', line, count=1)
        if 'section "__TEXT,__objc_methtype,cstring_literals"' in line and 'zeroinitializer' not in line:
            encoding = re.search(r'c"([^"\\]*)\\00"', line)
            if not encoding:
                raise ValueError('Unsupported escaped Objective-C method type')
            if encoding[1].startswith(('{', '[')):
                raise ValueError('Swift-defined Objective-C aggregate-return methods need an IMP ABI adapter')
            converted = legacy_encoding(encoding[1])
            line = re.sub(r'\[\d+ x i8\]', '[' + str(len(converted) + 1) + ' x i8]', line, count=1)
            line = line[:line.index('c"')] + 'c"' + converted + '\\00"' + line[line.index('\\00"') + 4:]
        if line.startswith('@llvm.used ='):
            keep = [s for s in re.findall(SYM, line.split(' [', 1)[1]) if s not in removed]
            keep += classes
            line = '@llvm.used = appending global [' + str(len(keep)) + ' x ptr] [' + ', '.join('ptr ' + s for s in keep) + '], section "llvm.metadata"'
        if line.startswith('@OBJC_MODULES ='):
            line = line.replace('i32 7, i32 16', 'i32 5, i32 16').replace('ptr @OBJC_CLASS_NAME_, ptr null', 'ptr @OBJC_CLASS_NAME_, ptr @openstep.symbols')
        for symbol, cls in metadata.items():
            line = re.sub(r'getelementptr inbounds(?: nuw)? \(i8, ptr ' + re.escape(symbol) + r', i32 12\)', lambda _: cls, line)
        result.append(line)
    extra.insert(0, '%openstep.class = type { ptr, ptr, ptr, i32, i32, i32, ptr, ptr, ptr, ptr }')
    if value_metadata:
        extra.append('@object_witnesses = external global [12 x i32]')
        body = ['define i32 @openstep_isSwiftObjCClass(ptr %class) {']
        previous = 'false'
        for index, cls in enumerate(classes):
            body.append('  %match' + str(index) + ' = icmp eq ptr %class, ' + cls)
            body.append('  %known' + str(index) + ' = or i1 ' + previous + ', %match' + str(index))
            previous = '%known' + str(index)
        body += ['  %result = zext i1 ' + previous + ' to i32', '  ret i32 %result', '}']
        extra.append('\n'.join(body))
    extra.append('@".openstep.dealloc.type" = private constant [8 x i8] c"v8@8:12\\00", section "__OBJC,__meth_var_types,cstring_literals"')
    n = len(classes)
    extra.append('@openstep.symbols = private global { i32, ptr, i16, i16, [' + str(n) + ' x ptr] } { i32 0, ptr null, i16 ' + str(n) + ', i16 0, [' + str(n) + ' x ptr] [' + ', '.join('ptr ' + c for c in classes) + '] }, section "__OBJC,__symbols,regular,no_dead_strip", align 4')
    result += extra
    source = '\n'.join(result) + '\n'
    # Convert modern superclass calls to the native runtime while preserving
    # the caller's objc_super temporary. Argument/return ABI stays unchanged.
    result, unique = [], 0
    dealloc_selectors = set()
    needs_field_destructor = False
    for line in source.splitlines():
        if line.startswith('define '):
            dealloc_selectors = set()
        selector_load = re.search(r'(%[-A-Za-z0-9._]+) = load ptr, ptr @"\\01L_selector\(dealloc\)"', line)
        if selector_load:
            dealloc_selectors.add(selector_load[1])
        if '@objc_msgSendSuper2(' in line and not line.startswith('declare '):
            match = re.search(r'@objc_msgSendSuper2\(ptr (?:nonnull )?(%[-A-Za-z0-9._]+)', line)
            if not match or 'tail call' in line:
                raise ValueError('Unsupported superclass dispatch form')
            dealloc_call = any(re.search(r'ptr ' + re.escape(selector) + r'\)', line) for selector in dealloc_selectors)
            p, tag = match[1], '%os.super.' + str(unique)
            unique += 1
            result += [f'  {tag}.slot = getelementptr i8, ptr {p}, i32 4', f'  {tag}.current = load ptr, ptr {tag}.slot, align 4']
            if dealloc_call:
                # This also handles deinitializers outlined/merged by WMO.
                # Swift deinit has finished; fields must remain live until now.
                needs_field_destructor = True
                result += [f'  {tag}.receiver = load ptr, ptr {p}, align 4', f'  call void @openstep_objc_destroyFields(ptr {tag}.receiver, ptr {tag}.current)']
            result += [f'  {tag}.parent.slot = getelementptr i8, ptr {tag}.current, i32 4', f'  {tag}.parent = load ptr, ptr {tag}.parent.slot, align 4', f'  store ptr {tag}.parent, ptr {tag}.slot, align 4']
            result.append(line.replace('@objc_msgSendSuper2(', '@objc_msgSendSuper('))
            result.append(f'  store ptr {tag}.current, ptr {tag}.slot, align 4')
        else:
            result.append(line.replace('@objc_msgSendSuper2(', '@objc_msgSendSuper('))
    source = '\n'.join(result) + '\n'
    if needs_field_destructor:
        source += 'declare void @openstep_objc_destroyFields(ptr, ptr)\n'
    # OPENSTEP's i386 aggregate-return ABI uses EBX, unlike Darwin's hidden
    # stack parameter. Route supported imported NSRect sends through native
    # assembly entries; never silently emit an incompatible runtime call.
    result, stret_entries = [], set()
    for line in source.splitlines():
        if '@objc_msgSend_stret(' in line:
            if line.startswith('declare '):
                continue
            arguments = line.split('@objc_msgSend_stret(', 1)[1]
            depth = 1
            for position, char in enumerate(arguments):
                if char == '(':
                    depth += 1
                elif char == ')':
                    depth -= 1
                    if depth == 0:
                        break
            args = values(arguments[:position])
            if 'sret(%TSo7_NSRectV)' not in args[0]:
                raise ValueError('Unsupported imported aggregate return: ' + line)
            if len(args) == 3:
                width = 8
            elif len(args) == 5 and 'byval(%TSo7_NSRectV)' in args[3] and args[4].startswith('ptr '):
                width = 28
            else:
                raise ValueError('Unsupported NSRect message arguments: ' + line)
            entry = '@openstep_objc_stret_' + str(width)
            stret_entries.add(entry)
            line = line.replace('@objc_msgSend_stret(', entry + '(')
        result.append(line)
    result += ['declare void ' + entry + '()' for entry in sorted(stret_entries)]
    source = '\n'.join(result) + '\n'
    for symbol in removed:
        if any(re.search(re.escape(symbol) + r'(?![-A-Za-z0-9_])', line) for line in source.splitlines()) and symbol not in classes and not symbol.endswith('N"') and 'OBJC_METACLASS_' not in symbol and not symbol.startswith('@_INSTANCE_METHODS_'):
            raise ValueError('Unsupported use of removed modern metadata: ' + symbol)
    return source, len(classes)

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source')
    parser.add_argument('destination')
    parser.add_argument('--value-metadata', action='store_true', help='Emit reference value witnesses and the executable class registry for the Any runtime')
    args = parser.parse_args()
    output, count = lower(Path(args.source).read_text(), args.value_metadata)
    Path(args.destination).write_text(output)
    print(f'Emitted {count} native OPENSTEP class record(s)')
