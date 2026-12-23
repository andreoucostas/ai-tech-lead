---
description: "Design-only workflow: produce a design with at least two approaches, a recommendation, and open questions; persist larger specs to specs/<slug>.md. Writes NO code. Invoke when the user wants to think through an approach before implementing."
argument-hint: "[change to design]"
---

Reason through the design of a change before writing any code. This is a thinking exercise, not an implementation task.

Anchor the design in AGENTS.md > Repository Structure, Conventions, and Architecture Decisions.

## Input
$ARGUMENTS

## Execution

### DO NOT WRITE ANY CODE. This command produces a design document only.

### Step 1 — Understand the requirement
- What is the user trying to achieve?
- Who are the users/consumers of this feature?
- What are the acceptance criteria?
- What's the scope boundary — what is explicitly NOT part of this?

If any of these has a material gap, ask the tech-lead questions from the framework rules (Agentic Workflow, section 2), at most five, each with the assumption you would otherwise make, and wait for the answers before Step 2. The answers shape the design; do not draft approaches around guesses.

If the change replaces or migrates something that works today, list the behaviours it must keep, each with its evidence and marked kept, a deliberate change (owner and reason) or a known defect not to carry, and persist them in the spec's Current behaviour to keep section; skip this for new behaviour.

### Step 2 — Analyse the impact
- Which layers are affected — .NET: domain, application, API, infrastructure; Angular: models, services, state, components, routing?
- Which existing files will need to change?
- Which new files will need to be created?
- What existing patterns from AGENTS.md should be reused?
- What data flows through the system for this feature?
- Check `FRAMEWORK-CONTEXT.md > Known Hazard Areas` and active `TECH_DEBT.md` entries (honouring `## Dismissed proposals`) whenever the touched areas overlap or the request spans multiple features or architectural work.
- For multi-feature work (or an initiative touching shared code), map the **cross-feature footprint**: shared files/boundaries hit by two or more features, plus active debt or structural bottlenecks that building feature-by-feature would duplicate or work around.

### Step 3 — Consider approaches
Identify at least two approaches. For each:
- Brief description
- Pros and cons
- Which AGENTS.md conventions it follows or conflicts with
- Effort estimate (S/M/L)

For multi-feature or debt-impacted designs, explicitly weigh:
- **Tactical approach (`Option A`):** deliver the features directly on the current structure, noting any duplicated workarounds or debt carried forward.
- **Strategic debt-cutting approach (`Option B`):** land an upfront enabling `Slice 0` debt/refactor PR that retires specific evidenced `TECH_DEBT.md` items or shared structural friction across the planned features before feature slices build on it, stating upfront effort vs. debt and complexity cut.
Keep a strict Leanness ceiling: strategic groundwork must retire *evidenced* debt or friction hit by the requested features — never speculative abstractions for unrequested future work.

### Step 4 — Recommend
State your recommended approach and why. Be specific:
- Data model changes
- Component structure (smart/dumb split)
- State management approach
- Service layer changes
- API contract changes
- Routing changes
- Test strategy
- Ordered PR slices when work spans multiple PRs (for example: Slice 0 strategic debt cut via `/debt` or `/refactor`, Slice 1 Feature A via `/feature`, Slice 2 Feature B via `/feature`)

### Step 5 — Surface questions
List anything you're unsure about or that the developer needs to decide before implementation. Don't make assumptions on domain-specific decisions.

## Output Format

```
## Design: [feature name]

### Requirement
[what and why]

### Scope
- In: ...
- Out: ...

### Recommended Approach
[description with specific files and patterns]

### Alternatives Considered
| Approach | Pros | Cons | Effort |
|----------|------|------|--------|

### Data Flow
[how data moves through the system for this feature — .NET: request → controller → application → domain → infrastructure; Angular: API → service → state → component → template]

### Test Strategy
[what tests are needed and at what level]

### Tech Debt & Strategic Groundwork
[matched active TECH_DEBT.md items / Known Hazard Areas, tactical vs. strategic Slice 0 trade-off, and what is deliberately deferred — or "none"]

### PR Slices
[for single-PR work: one slice; for multi-feature work: ordered PR slices (Slice 0..N), each mapped to its workflow (`/debt`, `/refactor`, or `/feature`) and its own `specs/<initiative>-<k>-<slug>.md` file]

### Tasks
Ordered, checkable implementation steps `/feature` will work through:
- [ ] ...
- [ ] ...

### Assumptions
| Assumption | Evidence (file, command or query), or "unverified — developer confirms" |
|------------|------------------------------------------------------------------------|

### Open Questions
[decisions needed from the developer]
```

## Persist the spec (non-trivial features)

For anything beyond a trivial change, write the design above to `specs/<short-kebab-slug>.md` using the template in [`specs/README.md`](../../specs/README.md), with **Status: Draft**, **including the Tasks checklist** (the ordered implementation steps). When a multi-feature design sequences multiple PRs, persist **one spec file per PR slice** (`specs/<initiative>-0-debt-cut.md`, `specs/<initiative>-1-<feature-a>.md`, etc., each carrying `- **Slice**: k of N (depends on <prev-slug or none>)`) so each PR has one self-contained contract for `/debt`, `/refactor`, `/feature`, and `/review`. This persists the contract *and the implementation progress* across sessions and tools so each workflow implements against its own slice — checking off each Task as it lands — and `/review` verifies against it without false blockers from future slices. For a trivial change, skip the file — say so and proceed.

`AGENTS.md` and the framework rules are the **constitution**: the spec must comply with their Conventions, Leanness, and Architecture Decisions. Flag any place the requirement pushes against a convention so the developer decides *before* code is written.

When the developer is ready to implement, they run `/debt` or `/refactor` for any `Slice 0` debt-cut/enabling-refactor spec and `/feature` for each feature slice spec.
