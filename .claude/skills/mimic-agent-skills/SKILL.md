---
name: mimic-agent-skills
description: List the skills in this project
when_to_use: Use when the user asks which skills the project has, what one of them does or how to call it, including skills they added themselves.
category: Navigation
argument-hint: [SKILL]
allowed-tools: [Bash, Read]
---

# The skills in this project

Arguments: $ARGUMENTS

Read-only.

1. Run `mimic-agent.sh list`: the project's skills by category, one line each. "(stub)": not implemented yet. "Other": skills without a category, usually the user's own.
2. Show them as one table, categories in the order `list` gives, in the user's language:

   | Category | Skills |
   |---|---|
   | Navigation | `/mimic-agent-skills`, `/mimic-what-next` (stub) |

3. With a skill name in the arguments (with or without `mimic-`): read its `.claude/skills/mimic-NAME/SKILL.md` and give in a few lines what it does, its arguments (`argument-hint`) and one example call. No table then.
