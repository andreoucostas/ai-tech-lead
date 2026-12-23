# Specs — spec-driven development

This directory holds **persistent specs**, written by `/design` or by the agent from the `Done when:` lines of an approved plan; `/feature`, `/debt`, or `/refactor` implements against one slice; `/review` verifies the change against it. Each spec file is the contract for **one PR slice**. `AGENTS.md` (with the framework rules it points to) is the **constitution** every spec must comply with (Conventions, Leanness, Architecture Decisions).

Why persist it: an in-chat design is lost when the session ends. A spec on disk survives across sessions, tools (Claude Code *and* Copilot read it), and reviewers — closing the "the agent subtly missed the intent" gap that pure prompt-driven work suffers.

## Lifecycle

```
/design  → writes specs/<slug>.md (Status: Draft) — requirement, approach, and a Tasks checklist
  ↓        developer reviews & approves the spec (Status: Approved)
/feature → implements against the spec, checking off Tasks as each lands (Status: Implemented)
  ↓
/review  → verifies the spec is satisfied (acceptance criteria met + all Tasks checked)
  ↓        ship, then archive or delete the spec
```

## When to write one

Most non-trivial changes need no spec: the `Done when:` lines that open the agent's plan are the contract, and your go-ahead approves them. Write one when those lines outgrow the message or the work spans sessions, or run `/design` for deliberate design work: it thinks a larger change through, with alternatives and trade-offs, into `specs/<slug>.md`. A risk change (a known hazard, a security surface, a data shape or a contract others use) gets `Option A:` and `Option B:` in the plan itself. Leanness applies to docs too: don't write a spec longer than the change deserves.

## Template

One file per PR slice: `specs/<short-kebab-slug>.md` (for multi-feature designs, sequence as `specs/<initiative>-0-debt-cut.md`, `specs/<initiative>-1-<feature-a>.md`, etc.).

```markdown
## Spec: <feature or slice name>
- **Status**: Draft | Approved | Implemented | Shipped
- **Slice**: <k of N (depends on <prev-slug or none>) — omit for single-PR work>
- **Created**: YYYY-MM-DD
- **Owner**: <name>

### Requirement
What and why. Who consumes it.

### Acceptance criteria
- [ ] ...
- [ ] ...

### Scope
- In: ...
- Out: ...

### Current behaviour to keep
Only for work that replaces or migrates something that works today; omit it otherwise.

| Behaviour | Evidence (file, test, run or document) | Kept / deliberate change (owner and reason) / known defect, not carried |
|-----------|----------------------------------------|-------------------------------------------------------------------------|

### Recommended approach
Specific files, layers, and patterns reused. Reference `AGENTS.md > Conventions` and `> Architecture Decisions`. Note any convention this pushes against.

### Alternatives considered
| Approach | Pros | Cons | Effort |
|----------|------|------|--------|

### Data flow
**.NET:** request → controller → application service → domain → persistence.
**Angular:** API → service → state (store/signals) → smart component → dumb component → template.
(Adjust to the actual layers touched; describe both flows if the change spans both stacks.)

### Test strategy
What tests, at what level (.NET: unit / integration via WebApplicationFactory; Angular: unit, component via TestBed/harness, e2e), and the key cases.

### Tech debt & strategic groundwork
Matched active `TECH_DEBT.md` items / `Known Hazard Areas`, tactical vs. strategic `Slice 0` trade-off, and what is deliberately deferred (or "none").

### Tasks
Ordered, checkable implementation steps the agent works through (the *how*; distinct from acceptance criteria, the *what*). Keep them small and verifiable; `/feature`, `/debt`, or `/refactor` checks each off in this file as it lands, so progress survives across sessions.
- [ ] ...
- [ ] ...

### Assumptions
Each assumption names what verified it, or is marked unverified for the developer to confirm.
| Assumption | Evidence (file, command or query), or "unverified — developer confirms" |
|------------|------------------------------------------------------------------------|

### Open questions
Decisions the developer must make before implementation.
```
