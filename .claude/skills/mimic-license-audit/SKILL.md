---
name: mimic-license-audit
description: Licences in an image or package (stub)
when_to_use: What in a BMW image or .mimic package is proprietary (Qualcomm, BMW, QNX), open source, or needs attribution (CARLA videos, CC-BY), and who may receive it. Use before sharing an image or package.
category: Security & Maintenance
argument-hint: "[IMAGE]"
allowed-tools: [Bash, Read, Grep]
---

# license-audit

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

TODO: classify the image's files by origin and licence, list attributions, say who may receive the package.

Not implemented yet: tell the user so and stop.
