#!/bin/bash
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
set -euo pipefail
PORT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD_ROOT=${OPENSTEP_BUILD_DIR:-$PWD/build}
OUTPUT=${1:-$BUILD_ROOT/optional-runtime}
SWIFTC=${SWIFTC:-$(xcrun --find swiftc)}
source "$PORT_ROOT/scripts/llvm-tools.sh"
mkdir -p "$OUTPUT"
"$SWIFTC" -parse-stdlib -parse-as-library -wmo -module-name Swift \
    -target i386-apple-macosx10.9 -target-cpu i486 -O \
    -Xfrontend -disable-stack-protector -emit-ir \
    "$PORT_ROOT/Bootstrap/Core.swift" "$PORT_ROOT/Bootstrap/Scalars.swift" \
    "$PORT_ROOT/Bootstrap/Arithmetic.swift" "$PORT_ROOT/Bootstrap/ObjCAny.swift" \
    -o "$OUTPUT/Bootstrap.generated.ll"
python3 "$PORT_ROOT/scripts/extract-optional.py" "$OUTPUT/Bootstrap.generated.ll" "$OUTPUT/Optional.ll"
"$LLVM_BIN/llc" -filetype=asm "$OUTPUT/Optional.ll" -o "$OUTPUT/Optional.modern.s"
python3 "$PORT_ROOT/scripts/lower-objc1.py" --no-objc-module "$OUTPUT/Optional.modern.s" "$OUTPUT/Optional.s"
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj "$OUTPUT/Optional.s" -o "$OUTPUT/Optional.o"
python3 "$PORT_ROOT/scripts/legacy-relocations.py" "$OUTPUT/Optional.o"
