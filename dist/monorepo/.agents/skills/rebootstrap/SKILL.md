---
name: rebootstrap
description: "Re-align the framework after drift: refresh conventions, hazards, and bounded repository-knowledge discovery against the current codebase; respects declined-recipe history in LEARNINGS.md. Developer-initiated only."
disable-model-invocation: true
---

Read `AGENTS.md` and `.claude/commands/rebootstrap.md` in this repository, then execute the rebootstrap workflow defined there.

`.claude/commands/rebootstrap.md` is the single source of truth for this workflow. Follow it exactly: pre-flight check → baseline pre-step (stop when nothing changed, after the one start-up test question when it applies) → re-analysis (.NET A1–A7 / Angular A1–A6 / warehouse-SQL W1–W3 / shared A8; each profile full or incremental) → delta synthesis → diff-aware merge with user confirmation per chunk → re-record the baseline → final report.

## Request

Typed after `/rebootstrap`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

The request is the text after `/rebootstrap`, such as `full`. Use it wherever `.claude/commands/rebootstrap.md` refers to the command's arguments; there may be none, and then the command's baseline pre-step decides what runs (`full` forces a full run).
