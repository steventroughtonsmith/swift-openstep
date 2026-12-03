# SwiftOPENSTEP

`This solution was developed by Codex using GPT-6.1 Sol Medium.`

Experimental Swift interoperability with the original Foundation and AppKit
frameworks on Intel OPENSTEP 4.2. This tree contains the reusable compiler
adapter, bootstrap library, runtime support, generic examples, and automation
tools. App projects, artwork, SDK headers, build outputs, and local deployment
configuration are excluded.

## Screenshots

<img width="1690" height="1266" alt="Screenshot 2026-12-03 at 13 18 42_p" src="https://github.com/user-attachments/assets/58951138-b08c-46e9-9c45-c179156dd6a8" />

## Agent and developer guides

- [Agent instructions](AGENTS.md): scope, validation gates, and handoff requirements.
- [SDK and toolchain setup](docs/SDK.md): external headers, host tools, builds,
  native linking, and troubleshooting.
- [Headless automation](docs/Automation.md): transport prerequisites, graphical
  session queue, app instrumentation, screenshots, input, menus, and resizing.
- [Continuing development](docs/Development.md): architecture, native probes,
  runtime limits, deployment, and source-release checks.

## Compilation and linking

Swift compilation happens on macOS, using the stock Apple Swift compiler and
modern LLVM tools. The original OPENSTEP toolchain compiles the small support
files and performs the final native link; it does not compile the Swift source.

The build has four stages:

1. **Import and compile on macOS.** `swiftc` uses its Clang importer to read the
   original OPENSTEP headers for `import Foundation` and `import AppKit`, then
   compiles the Swift source to LLVM IR.
2. **Adapt the generated code.** The compiler adapters lower supported class
   metadata to Objective-C 1 records and adapt supported ABI differences.
3. **Produce native objects on macOS.** LLVM generates i386 machine code.
   Assembly and Mach-O relocation adapters make the resulting `.o` files
   compatible with the original OPENSTEP toolchain.
4. **Compile support files and link on OPENSTEP.** Its original `cc` compiles
   the C, Objective-C and assembly support files, then invokes the native linker
   to combine them with the precompiled Swift objects, original framework
   libraries and startup files into an executable.

The Swift app code is already native machine code before it reaches OPENSTEP.
It is not translated into C or Objective-C.

This is an experimental adaptation pipeline, rather than a Swift compiler fork
with a complete OPENSTEP target. The current driver starts with the compiler's
`i386-apple-macosx10.9` target and selects an i486 CPU, then adapts its output for
OPENSTEP. That target triple is a compiler starting point, not a macOS runtime
requirement for the finished executable.

The SDK supplies declarations and native linking inputs; the compiler and linker
are tools. Separately, this project supplies a small Swift bootstrap library and
runtime support. The supported subset is described below; the full modern Swift
standard library and runtime are not supplied.

## Build

Requirements: an Apple Swift compiler with the i386 Objective-C importer,
Python 3, LLVM tools matching its generated IR, and locally staged original
OPENSTEP developer headers. Set `OPENSTEP_SDK` to that header tree. Set
`LLVM_BIN` if the LLVM tools are not on PATH or installed through Homebrew.

`prepare-sdk.py` stages a supplied header archive, normalizes machine-header
include indirections for i386, and supplies module maps. The SDK is an external
input and is not included here.

```sh
python3 scripts/prepare-sdk.py header-archive.tar.gz --destination SDK/OPENSTEP4.2
export OPENSTEP_SDK="$PWD/SDK/OPENSTEP4.2"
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

The archives under `build/` contain precompiled Swift objects and the support
sources and inputs needed for native compilation and linking on OPENSTEP.
The AppKit example uses programmatic startup and original native controls.

## Supported scope

Regular Swift imports the original Objective-C declarations and emits the
message calls and method bodies. The adapter emits ObjC1 class/module/ivar
records, preserves the compiler-generated implementations, and adapts supported
superclass dispatch and structure-return calls to the native ABI.

Native tests have verified Foundation dispatch, construction and ownership,
Swift selector callbacks, stored fields, independent instances, strong-reference
destruction, and inheritance from NSView and NSButton with aligned fields. The
button probe checks the original cell/title, inherited initialization and action
delivery, matching and mismatched casts to a Swift-defined subclass, and
stored-reference destruction. Run this widget probe from a graphical login. The window/text/
button example has also run on OPENSTEP.

The bootstrap library is a small subset of Swift's standard library. General
String, Array, Dictionary, native Swift heap objects, weak references,
concurrency, and unrestricted generic metadata are not supplied. Supported
Swift classes are final, fixed-layout subclasses of the explicitly described
native superclasses. Unsupported metadata and ABI forms are rejected.

Typed pointer access and scoped `withUnsafeMutablePointer` calls are supplied.
Direct checked `AnyObject` casts use the original Objective-C class checks,
including rejection of an invalid unconditional cast. The optional Any runtime supports Objective-C references returned by untyped
Foundation collections, checked class casts, nullable bridging, copies and
destruction, and nested `Optional<Any>` boxes. Optional descriptors and value
witnesses are emitted by the compiler at build time. The native Any probe also
checks exact object destruction and Objective-C methods returning erased
references. Build class units with `lower-class-ir.py --value-metadata` and
link all inputs emitted by `build-any-probe.sh` with `OPENSTEP_ANY_RUNTIME`.
The supported Swift-defined classes retain native ObjC1 class identity and add
a value-witness prefix plus an executable-local class registry.

This is not general Swift-to-Objective-C value boxing: native Swift values,
arbitrary existential protocols, reflection, general generic type lookup,
native Swift heap classes and closures remain outside this runtime's supplied scope.
Unknown metadata forms and unsupported cast sources abort explicitly.
Implicit C argument conversions that depend on the complete Array/String
intrinsic set are not supplied. The compiler driver disables modern stack
protector emission because the original target C library predates its runtime
entry points.

This is a whole-module executable workflow. Hidden generated specialization
helpers receive local linkage because the old linker does not implement their
modern weak-definition conventions. It is not a general binary converter or a
replacement AppKit framework.

## Automation

`Automation/ConsoleAgent.c` is a private file-queue executor, intended to be
started once from an existing graphical login. Its children inherit that login
session. It adds no network listener. The client uses an existing authenticated
transport configured by `OPENSTEP_GUEST_HOST` and `OPENSTEP_GUEST_USER`.

The command transport streams through a pipe, checks free space before binary
uploads, and replaces transferred files atomically. The queue bounds captured
job output and requires a private directory owned by the current user. The
queue/transport implementation is host-tested and has run natively on OPENSTEP.
Native compilation of the queue uses `cc -arch i386 -DOPENSTEP_NATIVE_TARGET`.
Start the queue from the existing graphical login so that its children inherit
access to WindowServer. Running a graphical child directly from a network login
does not provide that session access.

`Automation/AppAutomation.m` supplies optional instrumentation for an app's own
windows. Link it into a test build and call `openstep_startAppAutomation()`
before the AppKit run loop. It is inactive unless `OPENSTEP_APP_AUTOMATION`
names an existing owner-only directory. The private file queue supports window
discovery, view descriptions, content screenshots, mouse clicks, complete drag
gestures, native scroll-view positioning, and character events. Input points
are restricted to the app window. Scroll fractions range from zero (top) to one
(bottom). It adds no network listener and does not synthesize host input.

The native `tests/AppAutomationProbe.m` has verified backing-store capture,
button actions through mouse down/up events, and complete text entry through
individual key events. Captures contain the app's content, excluding window
decorations. Capture checks free disk space and replaces the same TIFF file;
requests and replies also replace fixed files rather than growing a log. The
scroll probe verifies top/bottom captures and invalid-input rejection. A native
button gesture verifies delivery of mouse down, drag, and mouse up. Queue
polling distinguishes missing jobs, queued jobs, live workers, unconfirmed
workers and terminal status; a missing status file alone is not liveness.

```sh
python3 scripts/app-automation.py "$APP_QUEUE" windows
python3 scripts/app-automation.py "$APP_QUEUE" capture "$WINDOW" capture.tiff
python3 scripts/app-automation.py "$APP_QUEUE" click "$WINDOW" 80 144
python3 scripts/app-automation.py "$APP_QUEUE" type "$WINDOW" 'Example text'
python3 scripts/app-automation.py "$APP_QUEUE" drag "$WINDOW" 80 144 180 144
python3 scripts/app-automation.py "$APP_QUEUE" scroll "$WINDOW" 160 90 1
```

```sh
python3 -B -m unittest discover -s tests -v
python3 scripts/audit-public.py
```

Automation must not reboot, reset, suspend, power off, or change firmware state
of a target VM. Stop only processes created for the current test workflow.

## Source distribution

`python3 scripts/package-source.py` audits and archives this canonical source
tree. It excludes SDK headers, build outputs, caches and local configuration,
and removes filesystem owner names from the archive. Private app sources and
assets belong outside this tree.
