---
name: docs-sync
description: "Cross-check AGENTS.md, FRAMEWORK-CONTEXT.md, registers, and skills against code for drift or contradictions."
---

Read `AGENTS.md` and `.claude/commands/docs-sync.md`, then execute the docs-sync workflow defined there.

`.claude/commands/docs-sync.md` is the single source of truth. Follow it exactly — all six steps: check `AGENTS.md` against the codebase → check the `route-prompt` rails against the framework rules → check `LEARNINGS.md` → check `FRAMEWORK-CONTEXT.md` for drift → check `TECH_DEBT.md` against the codebase → present a structured drift report.

Do NOT apply changes automatically. Present the report and let the developer decide.

## Scope

Typed after `/docs-sync`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

Any text after `/docs-sync` narrows the sync to a specific section or area; with none, the sync covers everything. Use it wherever `.claude/commands/docs-sync.md` refers to the command's arguments.
