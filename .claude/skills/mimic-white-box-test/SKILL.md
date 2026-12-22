---
name: mimic-white-box-test
description: White-box test of an emulation level (stub)
when_to_use: Write a white-box test for one emulation level - a gdb script that checks the values at the cut (registers, messages, frames) and shows what the level simplifies. Use when the user wants to test an abstraction level, as the PBI's acceptance criteria ask.
category: Build & Boot Debugging
argument-hint: "LEVEL"
allowed-tools: [Bash, Read, Grep]
---

# white-box-test

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

TODO: for LEVEL: the boundary, the values to check there, a gdb script, and what precision the level loses compared with the physical model.

Not implemented yet: tell the user so and stop.
