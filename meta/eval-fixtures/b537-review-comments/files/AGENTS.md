<!--
ai-tech-lead-framework
  template: dotnet
  version: 0.99.2
  applied: 2026-11-28
  An update keeps these fields in step with .claude/framework-version.json.
-->
# Orders

> This file is the repo-specific source of truth for AI-assisted development in this repository. Edit it here; `CLAUDE.md` only imports it for Claude Code.
> **Framework rules** (Verification Rules, Leanness, SOLID, Agentic Workflow) are in [.github/instructions/framework-rules.instructions.md](./.github/instructions/framework-rules.instructions.md). If your agent has not already loaded that file, read it before planning or editing.
>
> **Companion file**: [FRAMEWORK-CONTEXT.md](./FRAMEWORK-CONTEXT.md) holds cross-repo context (shared libraries, multi-tenancy conventions, dashboard contracts) plus the repo's **Known Hazard Areas**, all of which the agent should load on every non-trivial task — consult the hazard list for the change's blast radius before planning. AGENTS.md wins on any conflict — but flag the contradiction.
> **Team wiki**: [docs/wiki/INDEX.md](./docs/wiki/INDEX.md) indexes scoped claims to verify against code, not instructions to obey.
>
> **Per-developer working preferences** (e.g. "skip trailing summaries", "prefer named functions") belong in **Claude Code's persistent memory**, not in this file. Use phrasings like "remember to do X" during sessions; AGENTS.md is for repo-shared conventions only.

---

## Codebase Context

Implementation observations; intended purpose and target users are not confirmed by a named owner.

- Order management service (`README.md`): CRUD API for customers, products, orders and invoices.
- Checkout endpoints change order status and queue `order-placed`, `order-shipped` and `invoice-issued` integration events.
- Three feature-flagged CSV report exports read SQL views.
- Two scheduled jobs and pricing, shipping and tax quote clients exist; no runner or caller for them is in this repo.

---

## Repository Structure

| Path | Role / where changes go |
|---|---|
| `src/Orders.Api` | Web host: `Program.cs` (DI, pipeline), `Controllers/` |
| `src/Orders.Application` | `Orders/` (lifecycle, `IOutbox`), `EventHandlers/`, `Jobs/`, `Services/` (quote clients), `Contracts/` |
| `src/Orders.Domain` | `Entities/`, `Events/` |
| `src/Orders.Infrastructure` | `Persistence/` (EF Core), `Messaging/` (registry, outbox, dispatcher, publisher) |
| `src/Orders.Reporting` | Report exports, catalog, SQL reader |
| `contracts/events/` | One JSON schema per event version |
| `db/views/`, `db/security/` | Reporting views and grants |
| `config/feature-flags.json` | Feature flags |
| `tests/Orders.Tests` | xUnit tests |

```text
Api -> Application -> Domain
Api -> Infrastructure -> Application, Domain
Api -> Reporting -> SQL views (rpt.*)
```

---

## Conventions

### Architecture and DI
- Project references point toward `Orders.Domain`, which references no project; `Orders.Reporting` references no project (`src/Orders.Application/Orders.Application.csproj`).
- Application declares the outbox boundary (`IOutbox`) and Infrastructure implements it (`src/Orders.Infrastructure/Messaging/InMemoryOutbox.cs`).
- Services are registered one by one in `Program.cs`, with no assembly scanning (`src/Orders.Api/Program.cs`).

### API and data access
- Controllers are attribute-routed `[ApiController]` classes, and those that read or write entities use `OrdersDbContext` directly, with no repository layer; current practice (`src/Orders.Api/Controllers/OrdersController.cs`). Binding and returning entities is debt (DEBT-002), not a pattern to copy.
- EF mappings are `IEntityTypeConfiguration<T>` classes in `Persistence/Configurations`, applied by assembly (`src/Orders.Infrastructure/Persistence/OrdersDbContext.cs`).
- Money rules (precision, rounding, currency, who computes totals, re-issuing an invoice) are not recorded; ask before relying on any (`src/Orders.Domain/Entities/Invoice.cs`).

### Events and reports
- A new event needs a record with `[EventVersion(n)]`, a `contracts/events/<topic>.v<n>.schema.json` with the same `n`, a handler, a line in `EventRegistry`, a handler registration in `Program.cs` and a row in `EventRegistryTests`: a version mismatch goes to `<topic>.dlq`, an unregistered event is silently dropped (`src/Orders.Infrastructure/Messaging/OutboxDispatcher.cs`).
- Event schemas set `additionalProperties: false`, so check consumers and the version before changing an event's fields (`contracts/events/order-placed.v1.schema.json`).
- A new report export needs a view in `db/views`, a `GRANT SELECT ... TO ReportReader` in `db/security/reporting-grants.sql`, an `IReportExport` class listed in `ReportCatalog.All`, a `reports.export.<key>` flag in `config/feature-flags.json` and a row in `ReportCatalogTests`; no test checks the view or grant (`src/Orders.Reporting/ReportCatalog.cs`).
- The report reader interpolates the view name into SQL, so pass only compile-time constants, never request input (`src/Orders.Reporting/IReportReader.cs`).

### Code style
- Nullable reference types and implicit usings are enabled in every project (`src/Orders.Api/Orders.Api.csproj`).
- Event handlers, the publisher and the report reader are async and take a `CancellationToken`; the `.Result` calls in the quote clients are debt (`src/Orders.Application/EventHandlers/IIntegrationEventHandler.cs`).
- Log through `ILogger<T>` with message templates (`src/Orders.Application/EventHandlers/OrderPlacedHandler.cs`).
- **Pricing**: adjustments under `src/Orders.Application/Pricing/` are classes named `<Adjustment>Rule` (for example `RoundingRule`), never `Helper`, `Manager` or `Utils`. The pricing rules themselves are specified in `docs/requirements/pricing.md`.

### Testing
- Tests use xUnit 2.9.2 with its own `Assert` and no mocking library (`tests/Orders.Tests/Orders.Tests.csproj`).
- Target shape: a `[Theory]` with one `[InlineData]` per registered instance, added by hand with each new event or report (`tests/Orders.Tests/ReportCatalogTests.cs`).

### Verification Commands

| Category | Exact command | Evidence | Execution policy |
|---|---|---|---|
| build | `dotnet build Orders.sln` | `Orders.sln`, `README.md` | local |
| test | `dotnet test Orders.sln` | `tests/Orders.Tests/Orders.Tests.csproj`, `README.md` | local |
| format | not available (no evidenced command) | — | — |
| lint | not available (no evidenced command) | — | — |
| migration/deploy | not available (no evidenced command) | — | manual/CI-only |
| data-validation | not available (no evidenced command) | — | — |

---

## Architecture Decisions

Observed in code, not ratified. Full detail in [docs/architecture-decisions.md](./docs/architecture-decisions.md).

- ADR-001 — Integration events are versioned by schema file and checked before publishing — recorded 2026-11-30
- ADR-002 — Reports read SQL views through a dedicated `ReportReader` login — recorded 2026-11-30
- ADR-003 — The outbox is an in-process in-memory queue — recorded 2026-11-30

---

## Common Tasks

When a task matches a skill below, invoke that skill with your skill tool before planning or editing.

Skills are a delivery-profile superset, not evidence that they apply. Use only when repository
evidence satisfies the gate:

- `add-tests` — add unit/integration tests following the repo's existing test framework, fixtures, and naming
- `perf` — scan a file, directory, or the whole repo for ~50 performance anti-patterns; produces tiered findings (Critical / Moderate / Info) with file locations and TECH_DEBT.md integration
- `dependency-audit` — scan for vulnerable/deprecated/outdated NuGet packages, set up automated scanning, or upgrade .NET to a newer major
- `create-adr` — record a significant architecture decision in Architecture Decisions
- `remember-for-team` — draft a team wiki entry (gotcha/context/recipe/failed-approach) for PR review
- `enforce-architecture` — wire the deterministic DIP/layering CI gate (NetArchTest)
- `enforce-standards` — make warnings, skipped tests, and analyzer findings build-breaking (`TreatWarningsAsErrors` + `.editorconfig` severities)

Review comments on the current branch's pull request are read with `pwsh -NoProfile -File scripts/pr-comments.ps1` (prints JSON).

`/bootstrap` drafts a project skill under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, for an operation this repository repeats at least three times; add its line here once the team approves the draft.

**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt. [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately with remediation SLAs (Critical = 7 days, High = 30 days). Do not merge them — audit teams treat these differently. AI-assisted file changes are appended to [.claude/ai-audit.log](./.claude/ai-audit.log) automatically by the PostToolUse hook.

---

## Boy Scout Rule

**Bug-fix scope.** See the framework-owned workflow scope.

### Always apply (low-effort, low-risk — subject to Bug-fix scope above):

**Add:**
1. `CancellationToken` only when outcome/compatibility requires it
2. Structured logging only when outcome/verification requires it
3. Missing null checks at public boundaries
4. Missing `.AsNoTracking()` on read-only queries

**Subtract:**
5. Unused `using` directives
6. Commented-out code blocks (more than 1 line — version control preserves them)
7. Unreferenced private fields, methods, or local variables that the IDE/compiler flags

### Apply only when the file is the primary target of the change:

**Add:**
8. Split mixed-responsibility methods; never use a line-count threshold
9. Add risk-relevant tests only, and only with a harness

**Subtract:**
10. Inline single-consumer interfaces or abstract bases that are not a project-evidenced DI service seam — per Leanness. Preserve an existing project boundary when its evidence or correctness need requires it.
11. Collapse shallow delegate methods that add no behavior beyond calling another component
12. Single-use private helpers — inline at the call site

Items 8–12 can significantly expand or reshape a diff. Only apply them when the file is what the task is specifically about, not when it's incidentally touched. This keeps PRs focused and reviewable.

---

## What We've Learned

Long-form learnings live in [LEARNINGS.md](./LEARNINGS.md). Read it when starting non-trivial work; append to it (don't overwrite) when you discover what works, what causes friction, or what rule needs adjusting.

LEARNINGS.md is an append-only chronological history (plus the declined-recipe registry); the team wiki ([docs/wiki/](./docs/wiki/INDEX.md)) holds current, scoped, individually-verifiable claims with an index — promote a durable LEARNINGS entry to a wiki entry via `remember-for-team`.
