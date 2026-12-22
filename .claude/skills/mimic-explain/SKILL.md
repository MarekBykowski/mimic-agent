---
name: mimic-explain
description: Explain a part of mimic or the image (stub)
when_to_use: Explain a part of mimic or the BMW image - a PLMS component (qcgpio, pil_service, ...), a subsystem, a term, a file, a boot step - and why it is the way it is, from the repositories' docs, code and history, with file references. Use when the user asks what something is, how it works or why it was done so.
category: Documentation & Learning
argument-hint: "TOPIC"
allowed-tools: [Bash, Read, Grep]
---

# explain

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

TODO: explain a topic from the repositories' docs, code and history, with references; for a
component also how PLMS starts it, its state in the last boot and its emulation level.

Not implemented yet: tell the user so and stop.
