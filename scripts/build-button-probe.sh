#!/bin/bash
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
set -euo pipefail
PORT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD_ROOT=${OPENSTEP_BUILD_DIR:-$PWD/build}
OUTPUT="$BUILD_ROOT/button-probe"
source "$PORT_ROOT/scripts/llvm-tools.sh"
mkdir -p "$OUTPUT" "$BUILD_ROOT/bootstrap"
"$PORT_ROOT/scripts/swift-openstep.sh" -parse-stdlib -import-underlying-module -module-name ObjectiveC -emit-module "$PORT_ROOT/Modules/ObjectiveC/ObjectiveC.swift" -emit-module-path "$BUILD_ROOT/bootstrap/ObjectiveC.swiftmodule"
"$PORT_ROOT/scripts/swift-openstep.sh" -module-name ButtonProbe -emit-ir "$PORT_ROOT/experiments/button-fields/Probe.swift" -o "$OUTPUT/Probe.generated.ll"
python3 "$PORT_ROOT/scripts/lower-class-ir.py" "$OUTPUT/Probe.generated.ll" "$OUTPUT/Probe.objc1.ll"
"$LLVM_BIN/llc" -filetype=asm "$OUTPUT/Probe.objc1.ll" -o "$OUTPUT/Probe.modern.s"
python3 "$PORT_ROOT/scripts/lower-objc1.py" --metadata-ready "$OUTPUT/Probe.modern.s" "$OUTPUT/Probe.s"
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj "$OUTPUT/Probe.s" -o "$OUTPUT/Probe.o"
python3 "$PORT_ROOT/scripts/legacy-relocations.py" "$OUTPUT/Probe.o"
cp "$PORT_ROOT/experiments/button-fields/main.m" "$PORT_ROOT/Runtime/ObjCARC.m" "$PORT_ROOT/Runtime/ObjCCasts.m" "$PORT_ROOT/Runtime/StructReturn-i386.s" "$OUTPUT/"
cat > "$OUTPUT/link.sh" <<'LINK'
#!/bin/sh
set -e
# Run inside the extracted button-probe directory.
cc -arch i386 main.m ObjCARC.m ObjCCasts.m StructReturn-i386.s Probe.o -framework Foundation -framework AppKit -o button-probe
LINK
chmod +x "$OUTPUT/link.sh"
tar -czf "$BUILD_ROOT/button-probe.tar.gz" -C "$BUILD_ROOT" button-probe
