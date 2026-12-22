---
name: mimic-bsp-stacks
description: Which BSP stacks a demo uses (stub)
when_to_use: Which stacks and configuration of the physical BSP (Qualcomm SA8797P) a mimic demo uses - binaries, libraries, PLMS configs, devices - and how each is handled now (vendor unchanged, our stand-in, stub). Use when the user asks what of the BSP the video demo touches or how to virtualize it.
category: Development
argument-hint: "[DEMO]"
allowed-tools: [Bash, Read, Grep]
---

# bsp-stacks

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

TODO: trace the demo's path through the image (PLMS cfg, binaries, imports, devices) and classify each BSP stack.

Not implemented yet: tell the user so and stop.
