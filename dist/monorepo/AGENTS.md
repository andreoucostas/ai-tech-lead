<!--
ai-tech-lead-framework
  template: monorepo
  version: 1.0.4
  applied: 2026-12-18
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

Evidence-backed layout, boundaries, entry points, change locations for each selected profile.

Evidence-backed dependency/data-flow diagram, when applicable.

---

## Conventions

<!-- BOOTSTRAP_PENDING: run /bootstrap to replace this entire section with conventions observed in the actual codebase. -->
_Until `/bootstrap`, use applicable `docs/defaults.md` blocks only; the profile proves nothing._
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

- `map-warehouse` — map a SQL data-warehouse repo: layers (staging → warehouse → marts), tables, keys and fact → dimension relationships, grain, load orchestration, SCD strategy, partitioning
- `add-warehouse-load` — add or extend a warehouse load following the repo's existing patterns: idempotent re-runnable loads, no double-loading, SCD handling, partition alignment
- `perf` — scan a file, directory, or the whole repo for ~50 .NET performance anti-patterns; produces tiered findings (Critical / Moderate / Info) with file locations and TECH_DEBT.md integration
- `add-tests` — add tests for existing .NET or Angular code in the project's evidenced test shape
- `dependency-audit` — scan for vulnerable/deprecated/outdated NuGet and npm packages, set up automated scanning, or upgrade .NET or Angular to a newer major
- `create-adr` — record a significant architecture decision in Architecture Decisions
- `remember-for-team` — draft a team wiki entry (gotcha/context/recipe/failed-approach) for PR review
- `enforce-architecture` — wire the deterministic DIP/layering CI gates (NetArchTest for .NET, dependency-cruiser for Angular)
- `enforce-standards` — make warnings, skipped tests, and analyzer/lint findings build-breaking (.NET: `TreatWarningsAsErrors` + `.editorconfig` severities; Angular: ESLint `noInlineConfig` + rule severities)

`/bootstrap` writes a project skill under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, for an operation this repository repeats at least three times, and adds its line here. Asked to remove one, delete its folder and its line here and add `## Declined recipe: <skill name>` to `LEARNINGS.md`, so it is not written again.

**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt. [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately with remediation SLAs (Critical = 7 days, High = 30 days). Do not merge them — audit teams treat these differently. Security findings come from `/security-gate` and the `security-auditor` agent, not from feature work. AI-assisted file changes are appended to [.claude/ai-audit.log](./.claude/ai-audit.log) automatically by the PostToolUse hook.

---

## Boy Scout Rule

**Functional-PR scope.** Keep feature, fix, and debt PRs free of unrelated cleanup; see the framework-owned workflow scope.

### Low-effort candidates (for a stacked cleanup PR or `/refactor` — subject to Functional-PR scope above):

**Add:**
1. `CancellationToken` (.NET) only when outcome/compatibility requires it
2. Structured logging (.NET) only when outcome/verification requires it
3. Missing null checks at public boundaries (.NET)
4. Missing `.AsNoTracking()` on read-only queries (.NET)
5. Replace manual `ngOnDestroy` subscription cleanup with `takeUntilDestroyed()` (Angular)
6. Replace nested `.subscribe()` with the appropriate RxJS operator (Angular)
7. Replace `any` with proper types (Angular)

**Subtract:**
8. Unused `using` directives (.NET), unused TypeScript imports and unused RxJS operator imports (Angular)
9. Commented-out code or template blocks (more than 1 line — version control preserves them)
10. Unreferenced private fields, methods, or local variables that the IDE/compiler/`tsc`/lint flags
11. Unused inputs and outputs, `@Input`/`@Output` or `input()`/`output()` (Angular)

> **Not auto-applied: moving a component off eager change detection** — adding `ChangeDetectionStrategy.OnPush` on v21, or removing `Eager`/`Default` on v22+, where an unset `changeDetection` already means OnPush. It is a semantic change, not a cleanup — it can silently break views that mutate inputs in place, rely on change detection ticking from `setInterval`/Promises/third-party callbacks, or expect re-render on ambient state changes. Treat it as an explicit, tested change when the component is the primary target, not a drive-by edit. The `Eager` that `ng update` writes on v22 is pre-existing upgrade debt, even where lint reports it, not licence for a drive-by switch. New components follow `docs/defaults.md`.

### Apply only when the file is the primary target of the change:

**Add:**
12. Split mixed-responsibility methods; never use a line-count threshold
13. Add risk-relevant tests only, and only with a harness
14. Replace manual `.subscribe()` with `async` pipe where possible (Angular)
15. Extract complex template expressions into a `computed()`, a pipe, or a component member (Angular)
16. Move a component off eager change detection (add `ChangeDetectionStrategy.OnPush` on v21; remove `Eager`/`Default` on v22+) — but only after verifying the component's data flow (immutable inputs, no in-place mutation, no reliance on ambient ticking) and after manual/test verification that the view still updates correctly. (Angular)

**Subtract:**
17. Inline single-consumer interfaces or abstract bases that are not a project-evidenced DI service seam — per Leanness. Preserve an existing project boundary when its evidence or correctness need requires it.
18. Collapse shallow delegate methods that add no behavior — including service methods that just call `HttpClient` with no transformation
19. Single-use private helpers, pipes, or directives — inline at the call site
20. Unused barrel re-exports in `index.ts` (Angular)

Items 12–20 can significantly expand or reshape a diff. Only apply them when the file is what the task is specifically about, not when it's incidentally touched. This keeps PRs focused and reviewable.

---

## What We've Learned

Long-form learnings live in [LEARNINGS.md](./LEARNINGS.md). Read it when starting non-trivial work; append to it (don't overwrite) when you discover what works, what causes friction, or what rule needs adjusting.

LEARNINGS.md is an append-only chronological history (plus the declined-recipe registry); the team wiki ([docs/wiki/](./docs/wiki/INDEX.md)) holds current, scoped, individually-verifiable claims with an index — promote a durable LEARNINGS entry to a wiki entry via `remember-for-team`.
