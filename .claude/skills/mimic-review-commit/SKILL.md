---
name: mimic-review-commit
description: Review a commit from its diff
when_to_use: Assess one commit of mimic or vendor/bmw from its diff alone, without building - what it touches, how risky it is, problems visible in the diff, what to test. Use when the user names a repo and a commit to review; /mimic-test-commit builds and tests it.
category: Code Review & Testing
argument-hint: "REPO COMMIT"
allowed-tools: [Bash, Read, Grep]
---

# Review a commit

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

Both are required: `REPO` (MIMIC_REPO or its `vendor/bmw`, see `mimic-agent.sh config`) and
`COMMIT`. If one is missing, ask for it; never guess the repo.

Read-only: no build, no checkout, nothing written. Read with `git -C REPO show`,
`git -C REPO show COMMIT:PATH` and `git -C REPO log`. Never ask for, store or type a password.

## 1. The change

`git -C REPO show --stat COMMIT`, then the diff (`git -C REPO show COMMIT`; `-w` to see
whether only whitespace changed). Stop if the commit is not in REPO.

## 2. Each changed file

Where it lands:

| Changed | Area | Test with |
|---|---|---|
| vendor/bmw: `image/`, `make-image.sh`, `compat/`, `peer/`, `startup/`, `gpio/`, `i2c/`, `video/`, `camera/`, `status/`, `b2b/`, `hub/` | the image | `build image`, `run`, `check` |
| vendor/bmw: `tests/` | the image tests (CI) | nothing here |
| mimic: `src/`, `cmake/`, `CMakeLists.txt` | mimic | `build mimic`, `run`, `check` |
| mimic: `patches/qemu/`, `third_party/` | QEMU | `build qemu`, `build mimic`, `run`, `check` |
| docs, `*.md` | documentation | nothing |

What kind of change: comments or whitespace only, documentation, data or configuration
(`.build`, `.map`, `.json`, `.env`, `.mimic`), or code.

## 3. Problems visible without a build

Check the file as it is in the commit (`git -C REPO show COMMIT:PATH`):

- shell: `| bash -n`; Python: `| python3 -I -c "import ast,sys; ast.parse(sys.stdin.read())"`;
  JSON and `.mimic`: `| python3 -I -m json.tool > /dev/null`
- mkifs buildfiles (`.build`): `.bootstrap` must be the first item. Look at the first lines that
  are neither comments nor attributes in `[...]` alone on a line: nothing may come before
  `.bootstrap`, not even `[type=dir] /...` lines (mkifs: "Bootstrap section isn't first item").
  Report it even when the commit does not change those lines, as pre-existing.
- tables such as `gpio/mimic-gpio.map`: every line has the columns its header names
- known causes: the table in the `/mimic-diagnose` skill and `known_issues` in the tool's
  `scripts/lib/expected.json`; say if the commit touches the files of one
- the commit's own claims: does the diff do what the subject says?

## 4. Report

Short, in the user's language:

```
commit:   <repo> <hash> <subject>
changed:  <files>; <kind of change>
touches:  <areas>
problems: <found in the diff, or ->
verdict:  LOW RISK | NEEDS TEST: <steps> | PROBLEM: <what>
```

LOW RISK only for changes without effect on a build or a run (comments, whitespace,
documentation). Any data, configuration or code change is NEEDS TEST, with the steps from
the table; suggest `/mimic-test-commit REPO COMMIT`. A problem found in step 3 is PROBLEM.
