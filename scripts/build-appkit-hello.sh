#!/bin/bash
# Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

set -euo pipefail
SCRIPT_ROOT=$(cd "$(dirname "$0")" && pwd)
cd "${OPENSTEP_EXAMPLE_WORKSPACE:-$SCRIPT_ROOT/..}"
source "$SCRIPT_ROOT/llvm-tools.sh"
mkdir -p build/appkit-hello/SwiftHello.app/Resources build/bootstrap
rm -f build/appkit-hello/SwiftHello.app/Info.plist
./scripts/swift-openstep.sh -parse-stdlib -import-underlying-module -module-name ObjectiveC \
    -emit-module Modules/ObjectiveC/ObjectiveC.swift -emit-module-path build/bootstrap/ObjectiveC.swiftmodule
./scripts/swift-openstep.sh -enforce-exclusivity=unchecked \
    -Xllvm -sil-disable-pass=GlobalPropertyOpt -emit-ir Sources/AppKitHello/*.swift \
    -o build/appkit-hello/AppKitHello.generated.ll
python3 scripts/lower-class-ir.py build/appkit-hello/AppKitHello.generated.ll build/appkit-hello/AppKitHello.objc1.ll
"$LLVM_BIN/llc" -filetype=asm build/appkit-hello/AppKitHello.objc1.ll -o build/appkit-hello/AppKitHello.objc1.s
python3 scripts/lower-objc1.py --metadata-ready build/appkit-hello/AppKitHello.objc1.s build/appkit-hello/AppKitHello.s
"$LLVM_BIN/llvm-mc" -triple=i386-apple-darwin -mcpu=i486 -filetype=obj build/appkit-hello/AppKitHello.s -o build/appkit-hello/AppKitHello.o
python3 scripts/legacy-relocations.py build/appkit-hello/AppKitHello.o
cp Bootstrap/AppMain.m Runtime/ObjCARC.m build/appkit-hello/
cat > build/appkit-hello/SwiftHello.app/Resources/Info-nextstep.plist <<'PLIST'
{
    NSExecutable = SwiftHello;
    NSPrincipalClass = NSApplication;
}
PLIST
cat > build/appkit-hello/SwiftHello.iconheader <<'ICON'
F SwiftHello.app SwiftHello app
F SwiftHello SwiftHello app
ICON
cat > build/appkit-hello/link.sh <<'LINK'
#!/bin/sh
set -e
# Run inside the extracted appkit-hello directory on OPENSTEP.
cc -arch i386 AppMain.m ObjCARC.m AppKitHello.o -framework AppKit -framework Foundation -sectcreate __ICON __header SwiftHello.iconheader -sectcreate __ICON app /NextLibrary/Frameworks/AppKit.framework/Resources/NSDefaultApplicationIcon.tiff -segprot __ICON r r -o SwiftHello.app/SwiftHello
LINK
chmod +x build/appkit-hello/link.sh
tar -cf build/appkit-hello.tar -C build appkit-hello
