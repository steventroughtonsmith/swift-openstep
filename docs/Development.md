# Continuing development

## Establish the current state

Start with the [agent instructions](../AGENTS.md), build pipeline, SDK setup and
automation guide. Inspect current source and any available private test evidence;
do not assume an old note describes the running executable. Source releases
contain generic probes, not a deployment inventory, working credentials or
application projects.

Run the host tests without writing caches into the source tree:

```sh
python3 -B -m unittest discover -s tests -v
```

These tests exercise the command queue, transport/client behavior and release
privacy gate. They do not execute i386 Swift on the host. Native framework ABI,
object ownership and graphical behavior require native runs on OPENSTEP.

## Where changes belong

| Location | Responsibility |
| --- | --- |
| `Bootstrap/` | Minimal language/scalar support and Objective-C-to-Any bridging entry points. |
| `Modules/ObjectiveC/` | Swift Selector overlay over the original runtime declarations. |
| `Runtime/` | ARC support, supported casts/Any metadata, memory helpers and i386 structure-return adapters. |
| `scripts/swift-openstep.sh` | Compiler flags, external SDK selection and bootstrap-module setup. |
| `scripts/lower-class-ir.py` | Supported Swift-defined Objective-C classes, ObjC1 records, ivar layout and executable-local class metadata support. |
| `scripts/lower-objc1.py` | Supported assembly/metadata compatibility adjustments. |
| `scripts/legacy-relocations.py` | Mach-O relocation forms accepted by the original linker. |
| `scripts/extract-optional.py` | Dependency extraction of real compiler-emitted Optional runtime units. |
| `Sources/` and `experiments/` | Generic examples and focused native ABI probes. |
| `Automation/` and matching clients | Existing-session execution and optional app-scoped testing. |

Prefer app-local changes for application behavior and reusable changes only for
an actual compiler/runtime requirement. Keep downstream application work outside
this repository unless it is intentionally a small generic public example.

## Supported scope is a contract

The current path supports a limited bootstrap, real Objective-C framework
objects, final fixed-layout Swift-defined subclasses of measured native
superclasses, scoped typed pointers, supported checked casts, and the optional
owned-Any subset described in the README. It is not a full modern Swift runtime.
Do not silently expand that claim because one example links.

For a new capability:

1. Reduce the failure to a small Swift source file and native C/Objective-C
   harness. Identify whether the failing stage is importing, Swift compilation,
   IR lowering, LLVM code generation, assembly adaptation, relocation, native
   linking, runtime dispatch or GUI launch context.
2. Inspect emitted IR/assembly and actual native declarations or object layouts.
   Do not assume a modern Darwin ABI detail is valid on OPENSTEP.
3. Implement the supported case, preserving compiler-generated method bodies and
   witnesses where possible. Reject unsupported metadata and layouts explicitly.
4. Add a native semantic check: values, callback counts, identity, alignment,
   independent instances, matching/mismatched casts and exact destruction as
   relevant. Compilation alone is insufficient.
5. Re-run the affected probe and a relevant neighboring regression. Add GUI
   coverage only when the change affects actual framework widgets or input.
6. Update the supported-scope documentation and explain remaining limitations.

Unknown runtime functions must not become dummy stubs that return success,
constant class identity or invented metadata. An explicit unsupported-case
failure is preferable to a plausible-looking executable with invalid ownership.

## Useful native probes

| Builder | Evidence to inspect |
| --- | --- |
| `build-hello.sh` | Native executable reaches Swift and prints its expected message. |
| `build-foundation-probes.sh` | Original Foundation dispatch and correct constructed-object ownership. |
| `build-class-probe.sh` | ObjC1 class registration, selector callback and superclass deallocation. |
| `build-stored-fields-probe.sh` | Native superclass state, aligned Swift fields, independent instances and destruction. |
| `build-button-probe.sh` | Real NSButton cell/title, inherited initializer, action delivery, casts and strong-field destruction. |
| `build-c-pointer-probe.sh` | Actual C mutation/output and scoped pointer access. |
| `build-objc-cast-probe.sh` | Positive/negative direct class casts and isolated unconditional-cast rejection. |
| `build-any-probe.sh` | Untyped Foundation values, Optional/Any ownership, erased returns and exact destruction across repetitions. |
| `build-appkit-hello.sh` | Native window and Swift actions from the original graphical login. |

Read each harness and generated link script for exact inputs and expected output.
For example, the Any harness expects 101 destructions on its normal run. Its
`--fail` mode is an intentional abort, not an ordinary success case. Disable core
dumps before such tests and verify the terminal status separately.

Run GUI probes through the graphical queue. App instrumentation can verify
backing-store captures, button/drag events, text, scrolling, menus and bounded
resizing, but only when linked and initialized in the tested executable. Keep
model tests separate from GUI tests; neither substitutes for the other.

## Deployment and failure discipline

Rebuild/link a candidate before replacing a live test process. Compare full
current process commands, ready PIDs and queue jobs. Never overwrite the mapped
executable during resource extraction. Preserve test data and use disposable
libraries for mutation/failure tests. Do not configure production user data as a
scratch fixture.

A timeout may mean slow I/O, a modal/tracking loop, a lost session or an exited
process. Inspect the same handle and authoritative state first. Keep native logs
bounded, preserve disk reserve, and use the exact installed compiler/linker rather
than an unverified replacement. Changes to VM power, firmware, authentication,
services or device access are not ordinary build/test steps.

## Preparing a source release

Only text source, generic probes and developer documentation belong here.
The `.gitignore` excludes local SDK/build/cache/configuration and credential
files. Ignoring a file is not proof that it was never committed; inspect tracked
files and history separately if releasing an existing repository.

For a clean source checkout:

```sh
python3 -B scripts/audit-public.py --strict
python3 -B scripts/package-source.py
```

The normal audit permits explicitly ignored local SDK/build/cache directories;
strict mode rejects their presence too. Both reject private-input directories,
unsupported asset/binary file types, invalid UTF-8/NUL content, private keys,
detected personal home paths, deployment addresses and source symlinks. No
heuristic audit replaces an inventory/content review.

Packaging excludes local inputs/outputs and git metadata, uses regular canonical
files and strips filesystem owner names/IDs from archive members. Inspect the
archive inventory and extract it to a new directory. Configure an external SDK
and build an appropriate generic probe from that extraction; this catches hidden
dependencies on an unshared workspace. Do not include original SDK archives,
framework files, private applications, assets, screenshots or native logs in a
source release.

When resuming or handing off, give the next agent a concise description of the
change, exact generic build/test commands, observed host/native outcomes,
remaining supported-scope gaps and the next reproducible step. Keep actual
machine paths, network identities, process IDs and deployment records in an
external private handoff instead of committing them here.
