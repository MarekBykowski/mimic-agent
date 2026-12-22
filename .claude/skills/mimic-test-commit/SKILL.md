---
name: mimic-test-commit
description: Build, boot and check a commit
when_to_use: Test one commit of mimic or vendor/bmw in a separate tree - build what it changes, boot, check the boot, give a verdict. Use when the user names a repo and a commit to test.
category: Code Review & Testing
argument-hint: "REPO COMMIT"
allowed-tools: [Bash, Read, Grep]
---

# Test a commit

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

Both are required: `REPO` (MIMIC_REPO or its `vendor/bmw`) and `COMMIT`. If one is missing,
ask for it; never guess the repo.

This skill builds and boots, unlike the others, but only in its own tree: it never checks out,
commits or pushes in REPO or MIMIC_REPO, and never writes to the default `BMW_OUT`. Never ask
for, store or type a password.

## 1. The tree

Run in the project directory (its PROJECT.conf):

```sh
mimic-agent.sh worktree REPO COMMIT
```

It prints the commit, the tree, the changed files and an `env` line. Export that line for every
later command (`MIMIC_REPO` = the tree, `MIMIC`, `BMW_OUT` = `out-test`). Stop if it fails.

## 2. What to run

Read the diff (`git -C REPO show COMMIT`). Choose the steps from the changed files:

| Changed | Steps |
|---|---|
| vendor/bmw: `image/`, `make-image.sh`, `compat/`, `peer/`, `startup/`, `gpio/`, `i2c/`, `video/`, `camera/`, `status/`, `b2b/`, `hub/` | `build image`, `run`, `check` |
| vendor/bmw: `tests/` only | nothing to build (the image tests run in CI): say so |
| docs, `*.md` only | nothing to build: say so |
| mimic: `src/`, `cmake/`, `CMakeLists.txt` | `build mimic`, `run`, `check` |
| mimic: `patches/qemu/`, `third_party/` | `build qemu`, `build mimic`, `run`, `check` |

A change in comments only still gets the steps of its files, but say that it is comments only.
A mimic commit needs a first build in the tree (`scripts/build.sh debug` there, long): ask first.
Show the plan in one line, then run it, each step as `mimic-agent.sh <step>`. `build image`
(10-15 min) runs in the background; wait for it. Stop at the first
failure. Never pipe a step through `tail` or `head`: its exit code is the result. Read its log
file afterwards instead.

## 3. Judge

- `check`: PASS is the baseline.
- Boot time: the run's log against the newest earlier `bmw-boot-*.log` in `BUILD_LOG_DIR`
  (`mimic-agent.sh check LOG --ref EARLIER`).
- A failure: find its cause as `/mimic-diagnose` does (first error, known causes). Then decide whether
  this commit caused it: does the failure involve the changed files? A known cause in files the
  commit does not touch is pre-existing. If it is unclear, propose testing the parent
  (`COMMIT^`) and ask; do not run it unasked.

## 4. Report

Short, in the user's language:

```
commit:   <repo> <hash> <subject>
changed:  <files>; <what kind of change>
ran:      <steps> (tree <path>)
build:    ok | FAILED <step>: <first error>
boot:     PASS | FAIL <components> | not run
vs:       <what changed against the earlier boot>
verdict:  OK | REGRESSION from this commit | FAILURE not from this commit (<why>)
```

Then the logs used, and what was not checked.
