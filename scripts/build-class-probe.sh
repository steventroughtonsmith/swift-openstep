#!/bin/bash
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

set -euo pipefail
SCRIPT_ROOT=$(cd "$(dirname "$0")" && pwd)
cd "${OPENSTEP_EXAMPLE_WORKSPACE:-$SCRIPT_ROOT/..}"
source "$SCRIPT_ROOT/llvm-tools.sh"
mkdir -p build/class-probe
./scripts/swift-openstep.sh -emit-ir experiments/swift-class/Controller.swift -o build/class-probe/Controller.generated.ll
python3 scripts/lower-class-ir.py build/class-probe/Controller.generated.ll build/class-probe/Controller.objc1.ll
"$LLVM_BIN/llc" -filetype=asm build/class-probe/Controller.objc1.ll -o build/class-probe/Controller.objc1.s
python3 scripts/lower-objc1.py --metadata-ready build/class-probe/Controller.objc1.s build/class-probe/Controller.s
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj build/class-probe/Controller.s -o build/class-probe/Controller.o
python3 scripts/legacy-relocations.py build/class-probe/Controller.o
cp Runtime/ObjCARC.m experiments/swift-class/main.m build/class-probe/
tar -cf build/class-probe.tar -C build class-probe
