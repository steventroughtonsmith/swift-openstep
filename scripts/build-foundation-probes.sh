#!/bin/bash
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

set -euo pipefail
SCRIPT_ROOT=$(cd "$(dirname "$0")" && pwd)
cd "${OPENSTEP_EXAMPLE_WORKSPACE:-$SCRIPT_ROOT/..}"
source "$SCRIPT_ROOT/llvm-tools.sh"
LLVM_MC=${LLVM_MC:-$LLVM_BIN/llvm-mc}
mkdir -p build/foundation-probe
for probe in Probe Construct; do
    ./scripts/swift-openstep.sh -emit-assembly \
        "experiments/foundation-import/$probe.swift" \
        -o "build/foundation-probe/$probe.generated.s"
    python3 scripts/lower-objc1.py \
        "build/foundation-probe/$probe.generated.s" \
        "build/foundation-probe/$probe.s"
    "$LLVM_MC" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj \
        "build/foundation-probe/$probe.s" -o "build/foundation-probe/$probe.o"
    python3 scripts/legacy-relocations.py "build/foundation-probe/$probe.o"
done
cp Runtime/ObjCARC.m experiments/foundation-import/main.m \
    experiments/foundation-import/ConstructMain.m build/foundation-probe/
tar -cf build/foundation-probe.tar -C build foundation-probe
