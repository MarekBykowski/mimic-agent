---
name: mimic-diagnose
description: Find why a build or boot failed
when_to_use: Find why a mimic build or a BMW image boot failed, from the log, and propose a fix. With --boot-log, judge a boot log even when it passed - did the guest finish booting, which PLMS components failed that should not have, what changed against a good boot. Use when mimic-agent.sh build, run or check failed, the user asks why, asks whether a boot was OK, gives a serial.log / console.log / run.out, or asks why a component (qcgpio, videocore, ...) is in FAULT.
category: Build & Boot Debugging
argument-hint: "[LOG | build | run] [--boot-log] [--ref GOOD_LOG]"
allowed-tools: [Bash, Read, Grep]
---

# Diagnose a build or a boot

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

Read-only: read logs and sources only. Do not build, run mkifs or compilers, or try fixes, not even in a temporary folder: propose the test and ask. Do not change sources, build directories, logs or images. Never ask for, store or type a password.

- No `--boot-log`: find what failed and why.
- `--boot-log`: judge a boot log, also when it passed; `--ref GOOD_LOG` compares it with a good boot.

## 1. Find the log

- A path in the arguments: that log.
- `build` or `run`, or nothing: run `mimic-agent.sh config`, then take the newest matching file in `BUILD_LOG_DIR`: `build-*.log` or `bmw-boot-*.log` (only `bmw-boot-*.log` with `--boot-log`). Say which you took.
- A boot log not found: the newest `/tmp/mimic-*/serial.log` (a GUI run in progress; mimic removes it afterwards). Nothing: ask for the path, suggest `mimic-agent.sh run`, which keeps the log.
- No `plmsctrl:` lines in the serial log: the console may be in the `mimic run` output file (`run.out`).
- `mimic-agent.sh` not found: it is the mimic-agent tool (README: clone it, put `scripts/` on PATH). Stop and say so.

## 2. Read it

- Logs contain binary data: `grep -a`.
- Build: the first error, `grep -a -n -m5 -E "error|Error|FAILED|fatal"`, and the lines before it.
- Boot: `mimic-agent.sh check LOG [--ref GOOD_LOG]`.

Exit code: 0 PASS, 1 FAIL or CHECK, 2 NOT FINISHED.

What it compares against is `scripts/lib/expected.json` in the mimic-agent tool:

- `expected_faults`: FAULT in every good boot (hardware that is not emulated: USB, EMAC, PCIe, GPU, safety displays, ...). Not an error.
- `flaky`: changes between runs in both variants (timing). Ignored.
- `must_start`: STARTED in every good boot.
- `key_components`: must be STARTED: qcgpio, qcxserver, qcx_be_server, qcarcam_rvc_noDisplay, videocore, screen.
- `known_issues`: log patterns with a known cause and fix.

| Verdict | Meaning |
|---|---|
| PASS | `MIMIC-QC-STATUS: done`, key components STARTED, no unexpected FAULT |
| FAIL | a key component not STARTED, an unexpected FAULT, or a known issue in the log |
| CHECK | finished, but a must-start component is not STARTED: look at it, it may be new flakiness |
| NOT FINISHED | no `done` marker: the run stopped early (timeout, or an `--expect` that matched before the end). States may be incomplete: do not call it a failure |

For a FAIL (both modes):

1. For each unexpected FAULT, show its lines: `grep -a -n "component_NAME" LOG`, and a few lines before the first FAULT.
2. In the boots seen so far (2026-12-08 to 12-11), `pil_service`, `powercyclemgr` and `videocore` were often in FAULT together with `qcgpio`, and sometimes without it. Report each; do not assume one caused the other.
3. If a known issue matched, give its cause and fix as the likely explanation.
4. With `--ref`, the "vs" list shows what changed against a good boot.
5. Do not guess beyond the log. Say what you did not check.

## 3. Known causes

| In the log | Cause | Fix |
|---|---|---|
| `NOT STARTED: run mimic-agent.sh unpack`, `MISSING IMAGE` | the parts unpacked from the downloaded image are missing | `IMAGE` in PROJECT.conf, then `mimic-agent.sh unpack` |
| `Bootstrap section isn't first item in buildfile` (mkifs) | `[type=dir]` lines before `.bootstrap` in `vendor/bmw/image/qcboot.build` (and `qcprobe.build`) | move them after the `.bootstrap` block (command below); tell the mimic maintainers |
| `conflicting declaration 'typedef struct json_decoder_s json_decoder_t'` (`work/vm-build/build.log`) | the Video Manager's `json_config_parser.h` vs the SDP's `sys/json.h` | only a warning: the B2B demo has no camera stream; a `b2b/patches/video-manager-*.patch` |
| `qcxserver` in FAULT, `SIGBUS` in `libqcxplatform.so` (`PLM_GetHWBlockVaddr`); `Host file 'qcvirt/...' missing` in the build log | the camera stack is not in the image: the vendor's `qcxserver` reads camera registers QEMU lacks | `mimic-agent.sh unpack` (puts it in `QNX_SDP_EXTRA/bin/qcvirt`), then `build image`, `run`, `check` |
| `QEMU did not write its device tree` | `MIMIC_QEMU_BIN` points at a missing or old binary | build without `--qemu-opt`, or `mimic-agent.sh build qemu` first |
| `needs mimic >= 2026.0.12` / no TLMM model | the QEMU used has no TLMM (patch 0013) | `mimic-agent.sh build mimic` |
| `CMake 3.25 or higher is required` | old CMake in the container | `.venv/bin/pip install cmake ninja`, `.venv/bin` on PATH |
| a dropped QEMU patch still in effect | `QemuPatch.cmake` keeps old timestamps | clean the build dir, build again |
| `unresolved links` lists a link into `/mnt` | `system.img` was not mounted (no sudo) | `sudo -v` by the user, then build the image again |
| `Not able to connect to plms`, `pin 0x8b not valid`, `Unable to attach /dev/gpio` | see `known_issues` in the tool's `scripts/lib/expected.json` | as given there |
| boot slow, timeouts, extra FAULTs | a QEMU built with `--enable-debug` (about 2.4 times slower) | use the `build-opt` / bundled QEMU |

Fix for `Bootstrap section isn't first item` (moves the `[type=dir]` lines after the `}` that ends `.bootstrap`):

```bash
cd "$MIMIC_REPO/vendor/bmw/image"
for f in qcboot.build qcprobe.build; do
  grep '^\[type=dir\]' "$f" > "$f.dirs"
  grep -v '^\[type=dir\]' "$f" | sed "/[.]bootstrap/,/^}/{/^}/r $f.dirs
}" > "$f.new" && mv "$f.new" "$f" && rm "$f.dirs"
done
git diff .
mimic-agent.sh build image
```

The camera stack: `unpack` takes it from `IMAGE` into `QNX_SDP_EXTRA/bin/qcvirt`, where mkifs finds it. `QC_CAMERA_DIR` is optional (only to rebuild the stack from a QC workspace), so its absence is not a problem, nor make-image's line "no virtual camera stack (QC_CAMERA_DIR unset)". Good sign in a boot log: `component_qcxserver runs /opt/qcvirt/qcx_virtual_server`.

## 4. Report

Short, in the user's language. A failure:

```
<what failed>: <log>
first error: <line>
likely cause: <from the table or the log, or "unknown">
fix: <commands to copy: the change, git diff, the build or run that tests it>
not checked: <...>
```

The fix is commands the user can copy, with full paths (from `mimic-agent.sh config`), not only a description. Do not run them: the user does, or asks you to.

`--boot-log`:

```
<file>: <VERDICT> (<variant>, <STARTED n / FAULT n>)
unexpected: <components or ->
vs <GOOD_LOG>: <what changed, with --ref>
likely cause: <known issue or what the log shows, or "unknown">
not checked: <...>
```

## Refreshing expected.json

After a new image version, learn the lists from 3 or more good boots of it (all with the `done` marker):

```bash
python3 -I "$(dirname "$(command -v mimic-agent.sh)")/lib/boot_log.py" learn good1.log good2.log good3.log > /tmp/learned.json
```

Then copy `expected_faults`, `flaky` and `must_start` from it into `expected.json`, keep `flaky_note`, `key_components` and `known_issues`, and add the timing-flaky components listed in `flaky_note` if they are missing. Show the diff to the user before saving.
