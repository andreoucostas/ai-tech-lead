---
name: design
description: "Design-only workflow: produce a design with at least two approaches, a recommendation, and open questions; persist larger specs to specs/<slug>.md. Writes NO code. Invoke when the user wants to think through an approach before implementing."
argument-hint: "[change to design]"
---

Read `AGENTS.md` (Repository Structure, Conventions, Architecture Decisions) and `.claude/commands/design.md`, then execute the design workflow defined there for the requirement below.

`.claude/commands/design.md` is the single source of truth. Follow it exactly: understand requirement → analyse impact, hazards, and `TECH_DEBT.md` (mapping shared footprint on multi-feature work) → consider at least two approaches (weighing a strategic `Slice 0` debt cut on multi-feature/debt-heavy work) → recommend ordered PR slices → surface open questions → output in the structured format → persist one `specs/<slug>.md` per PR slice for non-trivial features.

**DO NOT WRITE ANY SOURCE CODE.** This workflow produces a design document only — persisting it as `specs/<slug>.md` is expected; implementation code is not.

## Requirement

Typed after `/design`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

The requirement is the text after `/design`, or the change the developer asked to design. Use it wherever `.claude/commands/design.md` refers to the command's arguments. If there is none, ask what to design.
