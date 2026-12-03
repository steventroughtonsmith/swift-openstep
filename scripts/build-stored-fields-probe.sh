#!/bin/bash
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

set -euo pipefail
SCRIPT_ROOT=$(cd "$(dirname "$0")" && pwd)
cd "${OPENSTEP_EXAMPLE_WORKSPACE:-$SCRIPT_ROOT/..}"
source "$SCRIPT_ROOT/llvm-tools.sh"
mkdir -p build/stored-fields-probe
./scripts/swift-openstep.sh -emit-ir experiments/swift-stored-fields/Probe.swift experiments/swift-stored-fields/ViewProbe.swift -o build/stored-fields-probe/Probe.generated.ll
python3 scripts/lower-class-ir.py build/stored-fields-probe/Probe.generated.ll build/stored-fields-probe/Probe.objc1.ll
"$LLVM_BIN/llc" -filetype=asm build/stored-fields-probe/Probe.objc1.ll -o build/stored-fields-probe/Probe.objc1.s
python3 scripts/lower-objc1.py --metadata-ready build/stored-fields-probe/Probe.objc1.s build/stored-fields-probe/Probe.s
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj build/stored-fields-probe/Probe.s -o build/stored-fields-probe/Probe.o
python3 scripts/legacy-relocations.py build/stored-fields-probe/Probe.o
cp Runtime/ObjCARC.m Runtime/StructReturn-i386.s experiments/swift-stored-fields/main.m build/stored-fields-probe/
tar -cf build/stored-fields-probe.tar -C build stored-fields-probe
