---
name: mimic-debug-guest
description: Debug a QNX guest application (stub)
when_to_use: Debug an application in the QNX guest - mimic run with --gdb, attach, breakpoints at the emulation boundary (Debugging-a-Guest-Application.md). Use when the user wants to debug a guest program.
category: Build & Boot Debugging
argument-hint: "APP"
allowed-tools: [Bash, Read, Grep]
---

# debug-guest

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

TODO: start the image with the gdb stub, attach gdb to APP, set breakpoints at the cut between vendor code and emulation.

Not implemented yet: tell the user so and stop.
