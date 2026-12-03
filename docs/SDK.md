# SDK and toolchain setup

## Responsibilities

The host compiles Swift with modern Apple Swift/LLVM and adapts generated
metadata, ABI calls, assembly and relocations. OPENSTEP compiles the small
support files and links the resulting objects against its original libraries.
See the [pipeline overview](../README.md#compilation-and-linking).

The main AppKit/Foundation workflow uses ordinary Swift Objective-C interop and
a small bootstrap library. `build-hello.sh` is a separate early Embedded Swift
command-line probe with Objective-C interop disabled; it is not the build mode
used for the AppKit examples.

## Host prerequisites

Use macOS with an Apple Swift toolchain that still accepts i386 code generation
and Objective-C importing. A future compiler may remove either capability.
Install Python 3 and LLVM tools compatible with the Swift compiler's emitted IR.
The scripts use Bash and standard host utilities. Generic examples do not
require private application assets or asset-conversion tools.

From the repository root, inspect the actual tools:

```sh
xcrun --find swiftc
xcrun swiftc --version
python3 --version
```

`scripts/llvm-tools.sh` honors `LLVM_BIN`, otherwise discovers `llvm-mc` on PATH
or asks Homebrew for its LLVM prefix. For another installation, set `LLVM_BIN`
to its bin directory. It must contain `llc`, `llvm-mc` and `llvm-nm`:

```sh
. scripts/llvm-tools.sh
"$LLVM_BIN/llc" --version
"$LLVM_BIN/llvm-mc" --version
"$LLVM_BIN/llvm-nm" --version
```

The Swift driver honors `SWIFTC`; its default is `xcrun --find swiftc`. An LLVM
IR parse error can indicate a tool-version mismatch rather than an application
error. Record local versions in an external development log.

## Obtain the original declarations

Supply your own authorized OPENSTEP 4.2 developer headers. This repository does
not download or redistribute the SDK, native compiler, startup objects, or
framework binaries. The guest must separately have its original developer tools
and libraries for native compilation and linking.

`prepare-sdk.py` expects a header archive containing regular files/directories
with these paths directly at its root, without an extra enclosing SDK directory:

```text
NextDeveloper/Headers/...
NextLibrary/Frameworks/Foundation.framework/Versions/B/Headers/...
NextLibrary/Frameworks/AppKit.framework/Versions/B/Headers/...
```

Include the original C, Objective-C runtime, sound and architecture headers used
by the framework headers. The archive reader rejects symlinks, device entries
and escaping paths. Prepare the input as ordinary header files, dereferencing
header-directory links when creating the archive. Do not include an entire
system disk, credentials or application projects.

Set `SDK_ARCHIVE` to your local header archive and `OPENSTEP_SDK` to an external
staging directory. Keep both out of git. For example, after assigning the archive
variable in your own shell:

```sh
export OPENSTEP_LOCAL_DIR="$(mktemp -d "${TMPDIR:-/tmp}/swift-openstep.XXXXXX")"
export OPENSTEP_SDK="$OPENSTEP_LOCAL_DIR/SDK/OPENSTEP4.2"
python3 -B scripts/prepare-sdk.py "$SDK_ARCHIVE" --destination "$OPENSTEP_SDK"
```

Staging supplies framework/runtime/sound module maps, creates include links,
and resolves NeXT's `ARCH_INCLUDE` header indirections to their i386 headers.
These are local compatibility inputs; the original API declarations remain the
source of truth. Do not commit the staged tree.

Check the key results:

```sh
test -f "$OPENSTEP_SDK/NextDeveloper/Headers/objc/objc-runtime.h"
test -f "$OPENSTEP_SDK/NextDeveloper/Headers/sound/module.modulemap"
test -f "$OPENSTEP_SDK/NextLibrary/Frameworks/Foundation.framework/Modules/module.modulemap"
test -f "$OPENSTEP_SDK/NextLibrary/Frameworks/AppKit.framework/Modules/module.modulemap"
```

## Build generic examples

Run these from the repository root. Start small and advance only as needed:

```sh
./scripts/build-hello.sh
./scripts/build-foundation-probes.sh
./scripts/build-class-probe.sh
./scripts/build-stored-fields-probe.sh
./scripts/build-button-probe.sh
./scripts/build-c-pointer-probe.sh
./scripts/build-objc-cast-probe.sh
./scripts/build-any-probe.sh
./scripts/build-appkit-hello.sh
```

Some scripts emit uncompressed `.tar` archives, others `.tar.gz`; inspect the
script's final command and resulting filenames. Objects, generated IR/assembly,
native support files and linking instructions go under ignored `build/`.
Several newer probe builders honor `OPENSTEP_BUILD_DIR`; older example drivers
use paths relative to their example workspace. Do not assume one output-directory
override redirects every build. The simplest documented workflow leaves these
variables unset and runs from the repository root.

`build-optional-runtime.sh` extracts the compiler's Optional descriptors and
witness implementations for the supported Any runtime. It does not substitute
handwritten metadata for compiler-generated definitions.

## Transfer and final native link

Use an existing permitted transport; [automation setup](Automation.md) describes
the bundled client. Guest paths below are generic scratch examples, not required
installation locations. Create the work directory before a transfer, because
uploads check its free space:

```sh
python3 scripts/guest.py run 'umask 077; if test ! -d /tmp/swift-openstep-work; then mkdir /tmp/swift-openstep-work; fi; df'
python3 scripts/guest.py push build/hello.tar /tmp/swift-openstep-work/hello.tar
python3 scripts/guest.py run 'set -e; cd /tmp/swift-openstep-work; tar xf hello.tar; cd hello; ulimit -c 0; sh run.sh'
```

The expected hello result is `Hello, world from Swift!`, with status zero.
For the AppKit example:

```sh
python3 scripts/guest.py push build/appkit-hello.tar /tmp/swift-openstep-work/appkit-hello.tar
python3 scripts/guest.py run 'set -e; cd /tmp/swift-openstep-work; tar xf appkit-hello.tar; cd appkit-hello; sh link.sh'
```

Launch its `SwiftHello.app/SwiftHello` executable through the graphical-session
queue, not directly from the network login. Native linking can be done over the
network; graphical access requires the existing console bootstrap context.

For compressed archives, original `tar` may lack a `z` option. Use
`gzip -dc archive.tar.gz | tar xf -`. For scripts that generate `link.sh`, run it
inside the extracted probe directory. For other probes, inspect their native
harness and required runtime inputs rather than guessing a link line.

## Troubleshooting boundaries

| Symptom | Check |
| --- | --- |
| Missing Foundation/AppKit declarations | Archive root layout, generated module maps, framework header links and `OPENSTEP_SDK`. |
| Missing Clang machine headers | Original architecture headers and `prepare-sdk.py` normalization. |
| Missing `SDKSettings.json` warning | The historical header tree is not a modern SDK bundle; inspect the actual compilation result. |
| LLVM cannot read emitted IR | Swift/LLVM version compatibility. |
| Unsupported class or metadata form | The supported-scope documentation and the adapter's rejection; add a native probe before extending it. |
| Undefined modern Swift runtime symbol | The bootstrap/runtime subset, Optional extraction and exact link inputs. Do not add a dummy success-returning stub. |
| Old linker rejects assembly/relocations | Correct ordering of the lowering scripts and the corresponding native probe builder. |
| GUI cannot connect to WindowServer | Launch context; use the existing graphical-session queue. |

A successful host build is not proof of native ABI correctness. Verify the
native exit status and semantic checks described in [development](Development.md).
