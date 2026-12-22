---
name: mimic-machine-options
description: QEMU virt machine options (stub)
when_to_use: The QEMU -machine virt options mimic adds (gpio-banks, i2c, tlmm, ...) - what each gives, which patch it needs, which images use it. Use when the user asks about a machine option.
category: Image & Machine Configuration
argument-hint: "[OPTION]"
allowed-tools: [Bash, Read, Grep]
---

# machine-options

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

TODO: per option: what it adds, the patch in patches/qemu, the images and descriptors that use it.

Not implemented yet: tell the user so and stop.
