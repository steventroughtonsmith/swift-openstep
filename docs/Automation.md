# Headless automation

## Architecture and prerequisites

There are three separate components:

| Component | Purpose | Runs where |
| --- | --- | --- |
| `scripts/guest.py` | Commands and binary file transfer through an existing guest login | Host |
| `Automation/ConsoleAgent.c` | Bounded command queue whose children inherit a graphical login's bootstrap context | Guest graphical session |
| `Automation/AppAutomation.m` | Optional inspection and input for an instrumented application's own windows | Inside the guest application |

A network shell alone does not provide WindowServer access. Compiling over the
network is fine; graphical executables must be launched from the existing
console session or its queue. No component installs a network service or changes
VM configuration.

The bundled transport connects to an already available Telnet service on port
23. It requires an existing login that reaches a shell without a password prompt,
a Bash-compatible guest shell, `/usr/bin/perl`, and the usual file utilities. It
refuses password prompts and does not attempt passwords. Telnet is plaintext;
use only an appropriately isolated, authorized network. If the guest requires a
different authentication method, provide an authorized transport implementation
with the same `run`, `push`, `pull`, and `close` operations. Do not weaken the
guest's authentication to accommodate this client.

Configure connection details in your own shell, never in source:

```sh
export OPENSTEP_GUEST_HOST=openstep.example
export OPENSTEP_GUEST_USER=YOUR_GUEST_USER
export OPENSTEP_GUEST_SHELL=/usr/bin/bash
export OPENSTEP_AUTOMATION_ROOT=/tmp/swift-openstep-automation
```

The hostname and username above are placeholders. The configured shell must
support `--noprofile`, `--norc`, and `--noediting`. Queue execution separately
honors `OPENSTEP_AUTOMATION_SHELL`, configured in the graphical session if its
Bash path differs. Use simple absolute guest work/queue paths without spaces or
shell metacharacters; the transfer and app clients deliberately restrict paths.

## Check transport and storage

```sh
python3 scripts/guest.py run 'id; df; ps axww'
python3 scripts/guest.py run 'umask 077; if test ! -d /tmp/swift-openstep-work; then mkdir /tmp/swift-openstep-work; fi'
```

`run` propagates the remote command's exit status. It streams commands through a
pipe without guest command-script scratch files. `push` checks free space,
writes a temporary file with private permissions, verifies the transfer length,
and replaces its destination only after a completed upload. It preserves the
old destination if transfer fails. `pull` writes binary contents to a local
file. Parent directories must already exist.

```sh
python3 scripts/guest.py push Automation/ConsoleAgent.c /tmp/swift-openstep-work/ConsoleAgent.c
python3 scripts/guest.py pull /tmp/swift-openstep-work/ConsoleAgent.c build/ConsoleAgent.roundtrip.c
cmp Automation/ConsoleAgent.c build/ConsoleAgent.roundtrip.c
```

Create local `build/` first if it does not exist. Transfers reserve 16 MiB by
default; the host client honors `OPENSTEP_MIN_FREE_BYTES`. Keep a practical
reserve instead of lowering it merely to force a transfer. Original `df` may
report kilobytes without supporting `-k`; the client checks this fallback.

## Bootstrap the graphical queue once

Compile the native agent over the existing transport:

```sh
python3 scripts/guest.py run 'set -e; cd /tmp/swift-openstep-work; cc -arch i386 -DOPENSTEP_NATIVE_TARGET ConsoleAgent.c -o console-agent'
```

Then, **in a Terminal belonging to the guest's existing graphical login**, run:

```sh
umask 077
exec /tmp/swift-openstep-work/console-agent /tmp/swift-openstep-automation
```

This is the one-time graphical bootstrap step. Do not substitute a Telnet launch,
daemon, reboot or new login session and expect the same graphical context.
If an agent already exists, inspect its directory and live PID rather than
starting another. The queue directory must be owned by the current user, mode
0700, and not a symlink. An exclusive lock prevents another agent using it.

The host's `OPENSTEP_AUTOMATION_ROOT` must match the directory passed to the
agent. Validate the existing instance:

```sh
python3 scripts/guest.py run 'cat /tmp/swift-openstep-automation/agent.pid; cat /tmp/swift-openstep-automation/agent.ready; ps axww'
python3 scripts/console-agent.py run 'echo console-queue-ok' --wait 5
```

Expected output includes a `job-` identifier, numeric terminal status zero and
`console-queue-ok`. Check the status in the output: the console client's own
process exit status currently does not propagate the queued command's status.

The agent permits four simultaneous jobs, caps each captured output file at
1 MiB while continuing to drain its pipe, and requires disk reserve. A graphical
app occupies a job slot while running. Keep output bounded at its source too;
truncation is not evidence that the underlying command succeeded.

## Submit, observe, and stop jobs

```sh
python3 scripts/console-agent.py run 'ulimit -c 0; cd /tmp/swift-openstep-work/appkit-hello; exec ./SwiftHello.app/SwiftHello' --wait 2
```

Save the actual returned job identifier in a private local log. If it is still
running, poll that same identifier:

```sh
python3 scripts/console-agent.py poll "$JOB"
```

Observations mean:

| Result | Interpretation |
| --- | --- |
| `queued` | The ready request has not been consumed. |
| `running` | A queue worker PID currently passes a liveness check. |
| `unconfirmed` | A running marker exists but worker liveness is unproven. Inspect processes. |
| Numeric first line | Terminal command exit status, followed by captured output. |
| Unknown job error | No recognized files for this identifier; not a running-state claim. |

A wait timeout only stops observation. It does not terminate a command, prove a
crash, or authorize launching a duplicate. `.pid` identifies the queue worker,
not necessarily the application child. For an instrumented app, its own
`ready.plist` records the app PID. Verify it against the full executable command
in `ps axww` before sending a signal. Use `ps axlww` when parent/child identity is
needed. Stop only the exact workflow-owned process, never a broad name match.

Do not truncate the append-only requests file while its agent is reading it.
Do not replace a running agent merely to collect a newer source revision.
Reload support exists, but live jobs and graphical access take priority over a
routine tooling update.

## Instrument an application

Link `Automation/AppAutomation.m` into a test build. Call
`openstep_startAppAutomation()` after creating an autorelease pool and before
entering the AppKit run loop. It is inactive unless `OPENSTEP_APP_AUTOMATION`
names an existing, owner-only directory belonging to the app's user.

The generic native probe already performs that startup. Compile it as follows:

```sh
python3 scripts/guest.py push Automation/AppAutomation.m /tmp/swift-openstep-work/AppAutomation.m
python3 scripts/guest.py push tests/AppAutomationProbe.m /tmp/swift-openstep-work/AppAutomationProbe.m
python3 scripts/guest.py run 'set -e; cd /tmp/swift-openstep-work; cc -arch i386 AppAutomationProbe.m AppAutomation.m -framework AppKit -framework Foundation -o automation-probe; umask 077; if test ! -d /tmp/swift-openstep-app; then mkdir /tmp/swift-openstep-app; fi; chmod 700 /tmp/swift-openstep-app'
python3 scripts/console-agent.py run 'ulimit -c 0; OPENSTEP_APP_AUTOMATION=/tmp/swift-openstep-app exec /tmp/swift-openstep-work/automation-probe' --wait 2
```

Creating the app queue is mandatory; setting the environment variable alone does
not create it. Never reuse the same app queue for two concurrent processes.
The ordinary SwiftHello example is not automatically instrumented by its build
script; do not assume every executable accepts app-automation requests.

## Discover windows and send app-scoped input

```sh
export APP_QUEUE=/tmp/swift-openstep-app
python3 scripts/app-automation.py "$APP_QUEUE" windows
```

Set `WINDOW` to the actual numeric window identifier returned for the desired
window. Never assume a fixed number, title, size or content position after an
app restarts or changes layout. `views` supplies native class names and frames
converted to window-base coordinates, plus supported text/control state.

```sh
python3 scripts/app-automation.py "$APP_QUEUE" views "$WINDOW"
python3 scripts/app-automation.py "$APP_QUEUE" capture "$WINDOW" build/capture.tiff
python3 scripts/app-automation.py "$APP_QUEUE" click "$WINDOW" 80 144
python3 scripts/app-automation.py "$APP_QUEUE" click "$WINDOW" 80 144 --count 2
python3 scripts/app-automation.py "$APP_QUEUE" type "$WINDOW" 'Example text'
python3 scripts/app-automation.py "$APP_QUEUE" drag "$WINDOW" 80 144 180 144
python3 scripts/app-automation.py "$APP_QUEUE" scroll "$WINDOW" 160 90 1
```

Input coordinates are measured from the top-left of window content. Native view
frames are in bottom-left window-base coordinates for unflipped content; convert
coordinates and account for content origins instead of reusing screenshot pixel
positions blindly. Captures contain actual app content, not window decorations
or the host desktop. Optional host conversion: `sips -s format png build/capture.tiff --out build/capture.png`.

Clicks emit native down/up events; double clicks deliver both pairs with native
click counts. Drags include intermediate dragged events. Scroll positioning
requires an actual NSScrollView under the point, with fraction zero at the top
and one at the bottom. Type requests send individual native key events, with a
maximum of 256 characters. Optional `--modifiers` is an integer native modifier
mask. A key event is not an edit operation: to clear selected text, send a delete
key before Return rather than expecting Return to delete it.

For applications with menus or resizable windows:

```sh
python3 scripts/app-automation.py "$APP_QUEUE" menus
python3 scripts/app-automation.py "$APP_QUEUE" menu 'File/Save'
python3 scripts/app-automation.py "$APP_QUEUE" resize "$WINDOW" 640 480
```

Menu paths use actual visible titles separated by `/`. Commands must exist and
be enabled; invocation uses the application's native target/action dispatch.
The generic automation probe does not supply a File/Save menu, so that line is
an API example for a suitable application, not a probe smoke-test command.
Resizing uses the window's native content-size API and enforces its minimum
size and the capture dimension bound. Use `menus`/`windows` discovery first.
Capture dimensions are capped at 2048 points and require disk reserve.

## Recovery and evidence

Only one host client may own an app queue at once. The request client uses a
private-directory lock and request identifiers to reject stale replies. A timed
out request is not automatically replayed. Before another mutation, inspect the
app's actual state, the response identifier, its ready PID, the live process and
the queue job. A modal or tracking loop may delay a reply without a dead process.

Link replacement executables to a separate filename, check link status, verify
the old app identity, stop only that app, then rename and launch the replacement.
Exclude the mapped executable from archives extracted into a live app directory.
Use `set -e` or explicit checked dependencies so a failed deployment cannot be
followed by an unconditional launch.

Keep screenshots, logs, native app data, process identities and connection
settings outside the source release. Record which checks were host-only versus
native. Do not infer native success from a host test or a stale marker file.
