---
name: bootstrap
description: "One-time framework setup: select evidenced .NET, Angular, and warehouse-SQL profiles, analyse them, then populate project setup artifacts and report bounded repository-knowledge discovery. Developer-initiated only."
disable-model-invocation: true
---

Read `.claude/commands/bootstrap.md` in this repository, then execute the bootstrap workflow defined there.

`.claude/commands/bootstrap.md` is the single source of truth. Follow it exactly: Git-root pre-flight and evidenced profile selection (.NET, Angular, and/or warehouse-SQL) → applicable parallel analysis passes → synthesis into priority tiers → clarify gate → generate artifacts (`AGENTS.md`, `TECH_DEBT.md`, `FRAMEWORK-CONTEXT.md` drafts) → final report with diff summary. Record **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands only when repository evidence names them; otherwise record **not available**.

Run the full pipeline. The only pauses are the ones the workflow defines (Phase 2b clarifying questions, Phase 3d-bis hazard confirmation) — do not add others. Remind the user at the end to verify the generated `AGENTS.md > Conventions` section — it drives everything else.

## Notes

Typed after `/bootstrap`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

The notes are the text after `/bootstrap`: anything specific about this codebase the bootstrap should know. Use them wherever `.claude/commands/bootstrap.md` refers to the command's arguments; there may be none.
