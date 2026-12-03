#!/bin/bash
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
set -euo pipefail
PORT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD_ROOT=${OPENSTEP_BUILD_DIR:-$PWD/build}
OUTPUT="$BUILD_ROOT/any-probe"
source "$PORT_ROOT/scripts/llvm-tools.sh"
mkdir -p "$OUTPUT"
"$PORT_ROOT/scripts/build-optional-runtime.sh" "$OUTPUT"
"$PORT_ROOT/scripts/swift-openstep.sh" -module-name AnyTests -emit-ir "$PORT_ROOT/experiments/any-values/Probe.swift" -o "$OUTPUT/Probe.generated.ll"
python3 "$PORT_ROOT/scripts/lower-class-ir.py" --value-metadata "$OUTPUT/Probe.generated.ll" "$OUTPUT/Probe.objc1.ll"
"$LLVM_BIN/llc" -filetype=asm "$OUTPUT/Probe.objc1.ll" -o "$OUTPUT/Probe.modern.s"
python3 "$PORT_ROOT/scripts/lower-objc1.py" --metadata-ready "$OUTPUT/Probe.modern.s" "$OUTPUT/Probe.s"
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj "$OUTPUT/Probe.s" -o "$OUTPUT/Probe.o"
python3 "$PORT_ROOT/scripts/legacy-relocations.py" "$OUTPUT/Probe.o"
cp "$PORT_ROOT/experiments/any-values/main.m" "$PORT_ROOT/Runtime/ObjCARC.m" "$PORT_ROOT/Runtime/ObjCCasts.m" "$PORT_ROOT/Runtime/ObjCAny.m" "$PORT_ROOT/Runtime/ObjCAnySymbols-i386.s" "$PORT_ROOT/Runtime/Memory.c" "$PORT_ROOT/Runtime/ValueMetadata.h" "$OUTPUT/"
cat > "$OUTPUT/link.sh" <<'LINK'
#!/bin/sh
set -e
# Run from the extracted any-probe directory.
cc -arch i386 -DOPENSTEP_ANY_RUNTIME main.m ObjCARC.m ObjCCasts.m ObjCAny.m Memory.c ObjCAnySymbols-i386.s Optional.o Probe.o -framework Foundation -o any-probe
LINK
chmod +x "$OUTPUT/link.sh"
tar -czf "$BUILD_ROOT/any-probe.tar.gz" -C "$BUILD_ROOT" any-probe
