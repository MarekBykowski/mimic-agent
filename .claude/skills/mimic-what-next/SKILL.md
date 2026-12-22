---
name: mimic-what-next
description: Next step in your project
when_to_use: Walk the user through mimic-agent step by step - see where the project stands (setup, unpack, build, run, check, a change) and give the next step, one at a time. Use when the user starts with mimic-agent, after init, after a build or a failed check, or asks what to do next.
category: Navigation
argument-hint: "[--all | --watch]"
allowed-tools: [Bash, Read, Grep]
---

# What next

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

Find where the project stands and give ONE next step. With `--all`: the whole checklist instead, one line per stage. With `--watch`: wait for the user to start a build or run, then watch it (below).

Read-only. Run only `mimic-agent.sh config`, `list`, `check`, the `--check` forms (`unpack --check`, `build image --check`, `run --check`), `ls`, `pgrep`, `ps`, `git status` and `git log`, and the background waits below. Never build, run, unpack or edit: the user does the step, or asks you to.

## In progress

First, whether a step is running now (`pgrep -af`):

| Running | Process |
|---|---|
| `build mimic` | `scripts/lib/build.sh mimic`, `cmake --build`, mimic's `scripts/build.sh` |
| `build image` | `scripts/lib/build.sh image`, `make-image.sh` |
| `run` | `scripts/lib/run.sh`, `boot-image.sh` |

Running: no next step yet. Say what runs and for how long (`ps -o etime= -p PID`), then watch it: a Bash command with `run_in_background: true` that waits until it ends, e.g.

```bash
while pgrep -f "make-image.sh" > /dev/null; do sleep 15; done
```

and end your turn. When it ends you are told: say it finished, then go through the stages and give the next step (a failed build: `/mimic-diagnose build`; after `run`: `mimic-agent.sh check`).

`--watch` and nothing running: wait in the background (at most 30 minutes) until one of these processes starts, say which started, then watch it as above.

## Stages

Go through them in order; the first one not done is the next step.

| # | Stage | How to see it | Not done: next step |
|---|---|---|---|
| 1 | tool | `command -v mimic-agent.sh` | install it (mimic-agent README: clone, the two `~/.bashrc` lines, a new terminal) |
| 2 | project | `mimic-agent.sh config`; "run it from within your project" means none | `cd` into the project, or `mimic-agent.sh init DIR` |
| 3 | settings | `config`: `MIMIC_REPO`, `IMAGE`, `QNX_SDP` all `ok`; `~/.qnx/license/licenses` exists | set the key in `PROJECT.conf` (example below); the licence: QNX Software Center |
| 4 | mimic | `config`: `MIMIC` `ok` | `mimic-agent.sh build mimic` (the first time: long, Qt and QEMU too) |
| 5 | unpack | `mimic-agent.sh unpack --check`: no `make` line | `mimic-agent.sh unpack` |
| 6 | image | `BMW_OUT/bmw-b2b.mimic` exists, and no newer failed build (below) | `mimic-agent.sh build image`; failed: `/mimic-diagnose build` |
| 7 | boot | a `bmw-boot-*.log` in `BUILD_LOG_DIR` newer than the image | `mimic-agent.sh run` |
| 8 | check | `mimic-agent.sh check` (newest boot log): exit 0 PASS, 1 FAIL or CHECK, 2 NOT FINISHED | FAIL or CHECK: `/mimic-diagnose --boot-log`; NOT FINISHED: `mimic-agent.sh run` again |
| 9 | changes | `git -C "$MIMIC_REPO" status --short` and the newest commit date vs the image | changed since the image: `build mimic`, `build image`, `run`, `check`; a commit to judge: `/mimic-review-commit` or `/mimic-test-commit` |

All done: say so, and offer one or two skills that fit (`/mimic-emulation-depth`, `/mimic-review-commit`); `/mimic-agent-skills` lists them all.

Newer failed build: `BMW_OUT` is a link to `out-DATE`; the newest `build-image-DATE.log` in `BUILD_LOG_DIR` with a later DATE than it means the last `build image` failed (the link moves only on success).

`PROJECT.conf` example:

```
MIMIC_REPO=~/work/repos/mimic
IMAGE=~/Downloads/bmw-b2b-0.1.7.mimic
QNX_SDP=~/qnx800
```

## Report

Short, in the user's language:

```
project: <dir>
done:    <stages done, few words each>
next:    <one command or skill, ready to copy>
why:     <one line>
```

Then stop and wait. When the user comes back ("done", "next", an error), run the stages again from the start and give the next step. If they paste an error, the next step is `/mimic-diagnose` with that log.

`--all`: one line per stage, `ok`, `next` (the first not done) or `-` (later), then the `next:` line.
