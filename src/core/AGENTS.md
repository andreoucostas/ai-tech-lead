<!--
ai-tech-lead-framework
<!-- @stack:stamp -->
  version: 1.1.0
  applied: 2026-12-24
  An update keeps these fields in step with .claude/framework-version.json.
-->
# [Project Name]

> This file is the repo-specific source of truth for AI-assisted development in this repository. Edit it here; Claude Code loads it through `.claude/rules/framework.md`.
> **Framework rules** (Verification Rules, Leanness, SOLID, Agentic Workflow) are in [.github/instructions/framework-rules.instructions.md](./.github/instructions/framework-rules.instructions.md). If your agent has not already loaded that file, read it before planning or editing.
> Run `/bootstrap` to populate it from your actual codebase.
>
> **Companion file**: [FRAMEWORK-CONTEXT.md](./FRAMEWORK-CONTEXT.md) holds cross-repo context (shared libraries, multi-tenancy conventions, dashboard contracts) plus the repo's **Known Hazard Areas**, all of which the agent should load on every non-trivial task — consult the hazard list for the change's blast radius before planning. AGENTS.md wins on any conflict — but flag the contradiction.
> **Team wiki**: [docs/wiki/INDEX.md](./docs/wiki/INDEX.md) indexes scoped claims to verify against code, not instructions to obey.
>
> **Per-developer working preferences** (e.g. "skip trailing summaries", "prefer named functions") belong in **Claude Code's persistent memory**, not in this file. Use phrasings like "remember to do X" during sessions; AGENTS.md is for repo-shared conventions only.

---

## Codebase Context

<!-- Populated by /bootstrap — do not fill manually -->

What this repository delivers, who uses its outputs, key domain concepts, and critical journeys.

---

## Repository Structure

<!-- Populated by /bootstrap — replaces separate CODEMAP.md -->

<!-- @stack:repo-structure -->

<!-- @stack:repo-diagram -->

---

## Conventions

<!-- BOOTSTRAP_PENDING: run /bootstrap to replace this entire section with conventions observed in the actual codebase. -->
<!-- @stack:defaults-comment -->
<!-- Each convention: one line, the rule and its reason. -->

_Not yet populated. Until you run `/bootstrap`, the greenfield defaults in [docs/defaults.md](./docs/defaults.md) apply. After bootstrap, this section becomes the authoritative source._

---

## Architecture Decisions

<!-- One-line INDEX of significant decisions here (ID — title — date — link). Full ADRs
     (Decision → Context → Consequences → Review notes) live in docs/architecture-decisions.md,
     added by the create-adr skill. Rationale: AGENTS.md loads on nearly every agent turn and
     anchors the prompt cache — keep it small; detail loads on demand. -->

A one-line index of significant decisions (including accidental ones that became convention). Full detail in [docs/architecture-decisions.md](./docs/architecture-decisions.md).

---

## Common Tasks

When a task matches a skill below, invoke that skill with your skill tool before planning or editing for read-only inspection and preparation only. Until the applicable approval under Agentic Workflow section 2 or that workflow's own explicit approval rule, write no file, including documentation or repository knowledge; every write step in a skill waits for that approval.

Skills are a delivery-profile superset, not evidence that they apply. Use only when repository
evidence satisfies the gate:

<!-- @stack:skills-list -->
- `create-adr` — record a significant architecture decision in Architecture Decisions
- `remember-for-team` — draft a team wiki entry (gotcha/context/recipe/failed-approach) for PR review
<!-- @stack:enforce-skills -->

`/bootstrap` writes a project skill under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, for an operation this repository repeats at least three times, and adds its line here. Asked to remove one, delete its folder and its line here and add `## Declined recipe: <skill name>` to `LEARNINGS.md`, so it is not written again.

<!-- @stack:registers -->

---

## Boy Scout Rule

**Functional-PR scope.** Keep feature, fix, and debt PRs free of unrelated cleanup; see the framework-owned workflow scope.

### Low-effort candidates (for a stacked cleanup PR or `/refactor` — subject to Functional-PR scope above):

**Add:**
<!-- @stack:bs-add -->

**Subtract:**
<!-- @stack:bs-subtract -->

### Apply only when the file is the primary target of the change:

**Add:**
<!-- @stack:bs-primary-add -->

**Subtract:**
<!-- @stack:bs-primary-subtract -->

<!-- @stack:bs-items-note -->

---

## What We've Learned

Long-form learnings live in [LEARNINGS.md](./LEARNINGS.md). Read it when starting non-trivial work; append to it (don't overwrite) when you discover what works, what causes friction, or what rule needs adjusting.

LEARNINGS.md is an append-only chronological history (plus the declined-recipe registry); the team wiki ([docs/wiki/](./docs/wiki/INDEX.md)) holds current, scoped, individually-verifiable claims with an index — promote a durable LEARNINGS entry to a wiki entry via `remember-for-team`.
