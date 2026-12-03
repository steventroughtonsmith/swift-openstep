#!/bin/bash
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

set -euo pipefail
PORT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD_ROOT=${OPENSTEP_BUILD_DIR:-$PORT_ROOT/build}
PROBE_ROOT="$PORT_ROOT/experiments/c-pointers"
source "$PORT_ROOT/scripts/llvm-tools.sh"
mkdir -p "$BUILD_ROOT/c-pointer-probe"
"$PORT_ROOT/scripts/swift-openstep.sh" -I "$PROBE_ROOT" -module-name PointerTests -emit-ir "$PROBE_ROOT/Probe.swift" -o "$BUILD_ROOT/c-pointer-probe/PointerTests.ll"
"$LLVM_BIN/llc" -filetype=asm "$BUILD_ROOT/c-pointer-probe/PointerTests.ll" -o "$BUILD_ROOT/c-pointer-probe/PointerTests.modern.s"
python3 "$PORT_ROOT/scripts/lower-objc1.py" "$BUILD_ROOT/c-pointer-probe/PointerTests.modern.s" "$BUILD_ROOT/c-pointer-probe/PointerTests.s"
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj "$BUILD_ROOT/c-pointer-probe/PointerTests.s" -o "$BUILD_ROOT/c-pointer-probe/PointerTests.o"
python3 "$PORT_ROOT/scripts/legacy-relocations.py" "$BUILD_ROOT/c-pointer-probe/PointerTests.o"
cp "$PROBE_ROOT/Probe.c" "$PROBE_ROOT/Probe.h" "$BUILD_ROOT/c-pointer-probe/"
tar -cf "$BUILD_ROOT/c-pointer-probe.tar" -C "$BUILD_ROOT" c-pointer-probe/Probe.c c-pointer-probe/Probe.h c-pointer-probe/PointerTests.o
