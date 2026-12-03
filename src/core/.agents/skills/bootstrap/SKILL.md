---
name: bootstrap
<!-- @stack:desc -->
disable-model-invocation: true
---

Read `.claude/commands/bootstrap.md` in this repository, then execute the bootstrap workflow defined there.

<!-- @stack:summary -->

Run the full pipeline. The only pauses are the ones the workflow defines (Phase 2b clarifying questions, Phase 3d-bis hazard confirmation) — do not add others. Remind the user at the end to verify the generated `AGENTS.md > Conventions` section — it drives everything else.

## Notes

Typed after `/bootstrap`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

The notes are the text after `/bootstrap`: anything specific about this codebase the bootstrap should know. Use them wherever `.claude/commands/bootstrap.md` refers to the command's arguments; there may be none.
