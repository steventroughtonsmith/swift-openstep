#!/bin/bash
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

set -euo pipefail
PORT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD_ROOT=${OPENSTEP_BUILD_DIR:-$PORT_ROOT/build}
PROBE_ROOT="$PORT_ROOT/experiments/objc-casts"
source "$PORT_ROOT/scripts/llvm-tools.sh"
mkdir -p "$BUILD_ROOT/objc-cast-probe"
"$PORT_ROOT/scripts/swift-openstep.sh" -module-name CastTests -emit-ir "$PROBE_ROOT/Probe.swift" -o "$BUILD_ROOT/objc-cast-probe/Probe.generated.ll"
"$LLVM_BIN/llc" -filetype=asm "$BUILD_ROOT/objc-cast-probe/Probe.generated.ll" -o "$BUILD_ROOT/objc-cast-probe/Probe.modern.s"
python3 "$PORT_ROOT/scripts/lower-objc1.py" "$BUILD_ROOT/objc-cast-probe/Probe.modern.s" "$BUILD_ROOT/objc-cast-probe/Probe.s"
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj "$BUILD_ROOT/objc-cast-probe/Probe.s" -o "$BUILD_ROOT/objc-cast-probe/Probe.o"
python3 "$PORT_ROOT/scripts/legacy-relocations.py" "$BUILD_ROOT/objc-cast-probe/Probe.o"
cp "$PROBE_ROOT/main.m" "$PORT_ROOT/Runtime/ObjCARC.m" "$PORT_ROOT/Runtime/ObjCCasts.m" "$BUILD_ROOT/objc-cast-probe/"
tar -cf "$BUILD_ROOT/objc-cast-probe.tar" -C "$BUILD_ROOT" objc-cast-probe/main.m objc-cast-probe/ObjCARC.m objc-cast-probe/ObjCCasts.m objc-cast-probe/Probe.o
