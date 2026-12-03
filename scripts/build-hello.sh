#!/bin/bash
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

set -euo pipefail
SCRIPT_ROOT=$(cd "$(dirname "$0")" && pwd)
cd "${OPENSTEP_EXAMPLE_WORKSPACE:-$SCRIPT_ROOT/..}"
source "$SCRIPT_ROOT/llvm-tools.sh"
SWIFTC=${SWIFTC:-$(xcrun --find swiftc)}
LLVM_MC=${LLVM_MC:-$LLVM_BIN/llvm-mc}
mkdir -p build/hello
"$SWIFTC" -parse-stdlib -module-name Swift \
    -target i386-apple-macosx10.9 -target-cpu i486 \
    -parse-as-library -enable-experimental-feature Embedded -wmo -O \
    -Xfrontend -disable-objc-interop -emit-assembly \
    Bootstrap/Core.swift Sources/Hello.swift -o build/hello/Hello.generated.s
# The macOS triple selects the i386 Mach-O backend, not a macOS SDK/runtime.
# OPENSTEP predates these two assembler directives. Keep generated code intact.
python3 - <<'PY'
from pathlib import Path
source = Path('build/hello/Hello.generated.s').read_text()
lines = [line for line in source.splitlines()
         if not line.strip().startswith(('.macosx_version_min',
                                         '.subsections_via_symbols'))]
Path('build/hello/Hello.s').write_text('\n'.join(lines) + '\n')
PY
"$LLVM_MC" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj \
    build/hello/Hello.s -o build/hello/Hello.o
python3 scripts/legacy-relocations.py build/hello/Hello.o
cp Bootstrap/main.c build/hello/main.c
cat > build/hello/run.sh <<'RUN'
#!/bin/sh
set -e
# Run this script from the extracted hello directory.
cc -arch i386 main.c Hello.o -o hello
./hello
RUN
chmod +x build/hello/run.sh
tar -cf build/hello.tar -C build hello
file build/hello/Hello.o
