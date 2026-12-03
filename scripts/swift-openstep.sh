#!/bin/bash
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

# Experimental compiler driver using the real, locally staged OPENSTEP headers.
set -euo pipefail
PORT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD_ROOT=${OPENSTEP_BUILD_DIR:-$PWD/build}
SWIFTC=${SWIFTC:-$(xcrun --find swiftc)}
: "${OPENSTEP_SDK:?Set OPENSTEP_SDK to locally staged original OPENSTEP headers}"
mkdir -p "$BUILD_ROOT/bootstrap" "$BUILD_ROOT/openstep-module-cache"
"$SWIFTC" -parse-stdlib -parse-as-library -module-name Swift \
    -target i386-apple-macosx10.9 -target-cpu i486 \
    -emit-module "$PORT_ROOT/Bootstrap/Core.swift" "$PORT_ROOT/Bootstrap/Scalars.swift" "$PORT_ROOT/Bootstrap/Arithmetic.swift" "$PORT_ROOT/Bootstrap/ObjCAny.swift" -emit-module-path "$BUILD_ROOT/bootstrap/Swift.swiftmodule"
"$SWIFTC" -sdk "$OPENSTEP_SDK" -module-cache-path "$BUILD_ROOT/openstep-module-cache" \
    -I "$BUILD_ROOT/bootstrap" -F "$OPENSTEP_SDK/NextLibrary/Frameworks" \
    -Xcc -isystem -Xcc "$OPENSTEP_SDK/usr/include/ansi" \
    -Xcc -isystem -Xcc "$OPENSTEP_SDK/usr/include/bsd" \
    -Xcc -D__NeXT__ -Xcc -D_NEXT_SOURCE -Xcc -fno-builtin \
    -Xcc -fno-stack-protector \
    -Xcc -Wno-extra-tokens -Xcc -Wno-incomplete-umbrella \
    -target i386-apple-macosx10.9 -target-cpu i486 \
    -parse-as-library -wmo -O \
    -Xfrontend -disable-autolinking-runtime-compatibility \
    -Xfrontend -disable-autolinking-runtime-compatibility-concurrency \
    -Xfrontend -disable-autolinking-runtime-compatibility-dynamic-replacements \
    -Xfrontend -disable-implicit-concurrency-module-import \
    -Xfrontend -disable-implicit-string-processing-module-import \
    -Xfrontend -disable-reflection-metadata \
    -Xfrontend -disable-reflection-names \
    -Xfrontend -disable-stack-protector \
    "$@"
