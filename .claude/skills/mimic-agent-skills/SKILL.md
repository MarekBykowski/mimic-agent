---
name: mimic-agent-skills
description: List the skills in this project
when_to_use: Use when the user asks which skills the project has, what one of them does or how to call it, including skills they added themselves.
category: Navigation
argument-hint: "[SKILL]"
allowed-tools: [Bash, Read]
---

# The skills in this project

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name)

Read-only.

With a skill name in the arguments (with or without `mimic-`): read its `.claude/skills/mimic-NAME/SKILL.md` and give in a few lines what it does, its arguments (`argument-hint`) and one example call. Only describe it: do not carry out its steps. No table then.

Without arguments:

1. Run `mimic-agent.sh list`: the project's skills by category, one line each. "(stub)": not implemented yet. "Other": skills without a category, usually the user's own.
2. Show them as one table, categories in the order `list` gives, in the user's language, "(stub)" only where `list` has it:

   | Category | Skills |
   |---|---|
   | Development | `/mimic-bsp-stacks` (stub), `/mimic-emulation-depth` |
