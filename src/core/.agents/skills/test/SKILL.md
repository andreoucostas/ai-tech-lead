---
name: test
description: "Test workflow: add the smallest risk-relevant behavioral test set using existing fixtures and conventions."
argument-hint: "[target]"
---

Read `AGENTS.md` (especially Conventions > Testing and Common Tasks) and `.claude/commands/test.md`, then execute the test workflow defined there for the target below.

<!-- @stack:summary -->

## Target

Typed after `/test`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

The target is the text after `/test`, or the code the developer asked to test. Use it wherever `.claude/commands/test.md` refers to the command's arguments; with none, follow the command's rule for an empty target.
