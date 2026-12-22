---
name: mimic-secrets-check
description: Check a change for secrets (stub)
when_to_use: Check a diff or a commit for secrets before a push - passwords, tokens (JFrog, Azure PAT), keys, files such as .password. Use before a push or when the user asks whether a change is safe to publish.
category: Security & Maintenance
argument-hint: "[REPO COMMIT]"
allowed-tools: [Bash, Read, Grep]
---

# secrets-check

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

TODO: scan the staged diff or COMMIT for secrets and secret files; report file:line, never the secret itself.

Not implemented yet: tell the user so and stop.
