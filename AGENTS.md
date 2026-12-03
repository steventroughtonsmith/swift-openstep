# Agent instructions

Read [README.md](README.md), [SDK setup](docs/SDK.md),
[automation](docs/Automation.md), and [development](docs/Development.md) before
changing the compiler adapter or working against a guest.

## Project boundary

This repository is the reusable Swift/OPENSTEP compiler adaptation, bootstrap,
runtime, generic examples, and automation tools. Keep application projects,
proprietary artwork, original SDK headers/libraries, guest disk images, build
outputs, screenshots, logs, credentials, and deployment configuration outside
source releases. Use environment variables for local paths and connection
settings. Do not copy another workspace's wrappers, notes, or configuration.
Keep source headers in the form "Provided DATE Steven Troughton-Smith, High
Caffeine Content. May freely be used for any purpose." Incidental machine
identity must stay out of public source.

Use the original Foundation/AppKit declarations and implementations. Do not
replace framework APIs with a Swift facade, invent successful runtime behavior,
or fabricate metadata to satisfy a compiler or linker error. Reject unsupported
ABI forms and add a focused native probe before claiming a capability works.

## Starting work

1. Inspect the working tree and the relevant build scripts. Preserve unrelated
   changes and existing guest processes.
2. Discover host tools, configure an external SDK, and build a generic probe as
   described in the SDK guide. No original SDK is supplied by this repository.
3. For guest work, use the configured transport and existing graphical-session
   queue. Inspect ready files together with current process identities; files
   alone do not prove a process is alive.
4. Identify a concrete unsupported capability or reproducible failure. Choose
   the smallest appropriate native probe and record the actual result.

Do not reboot, reset, suspend, power off, change firmware, install services,
change authentication, or alter device permissions as a build/test workaround.
Do not use host keyboard automation when the transport and app instrumentation
can perform the task. Starting the graphical queue may require one initial
step in the guest's existing graphical Terminal; do not pretend a network login
has that session context.

## Implementation and verification

- Keep supported object layouts in `Runtime/OPENSTEP42-i386-layouts.json` tied to
  native measurements. Verify inherited state, alignment, actions, casts and
  destruction when expanding native superclass support.
- Preserve compiler-generated method bodies, descriptors and value witnesses
  where applicable. Keep target adaptations explicit and documented.
- Run `python3 -B -m unittest discover -s tests -v` for changes to host tooling.
  Host tests do not establish native ABI or WindowServer correctness.
- Build the relevant Swift probe on the host, link it with the original tools,
  and run it natively. Inspect exit status and assertions, not only linker output.
- Disable core dumps for intentional crash/cast-rejection tests. Bound output,
  check disk reserve, and use isolated data and app queues.
- On a timeout, inspect the same job, app PID and queue before retrying. Do not
  duplicate a still-running app or replay a potentially completed mutation.
- Link replacements to a new filename before stopping an app. Verify its exact
  PID and executable with `ps axww`; stop only that workflow's process. Do not
  overwrite a mapped executable. Make deploy-then-launch orchestration fail fast.

## Release and handoff

Run the privacy audit, inspect the source inventory, and package only this
repository. `scripts/audit-public.py --strict` also rejects local SDK/build/cache
folders; use a clean source checkout for that gate. The normal audit and source
packager exclude the explicitly ignored local SDK and build directories.

Before handoff, record changed files, commands used, host versus native test
results, supported scope, unresolved failures, and next steps. Live connection
settings, process IDs, local paths and native logs belong in a private external
handoff file, not in this repository. Never claim a job finished or an app ran
from an observation timeout, a stale ready file, or compilation alone.
