# Greenfield Conventions — Evidence-Matched Defaults

> Reference defaults for the technologies this repository actually evidences, including a .NET application and/or SQL/warehouse sources. These apply only when AGENTS.md > Conventions has not been populated by `/bootstrap`.
> Once `/bootstrap` runs, AGENTS.md > Conventions is the authoritative source — these defaults are for cold-start scaffolding only.

The distribution name is not technology evidence. Apply the .NET application headings only when
one or more `*.csproj` files exist; a `.sln` is only a locator after that evidence. The raw-SQL and
warehouse blocks under Data Access stand on their own for a warehouse-only repository.

### Verification Commands

For each durable category — **build**, **test**, **format**, **lint**, **migration/deploy**, and
**data-validation** — use an exact command only when committed repository evidence names it:
AGENTS.md conventions, CI definitions, scripts/task runners, manifests, or tool configuration.
Record that exact evidence path with the command. A committed C# project (`*.csproj`) evidences
`dotnet build`, and a committed test project (a `*.csproj` that references `Microsoft.NET.Test.Sdk`, or an
xunit, NUnit or MSTest package) evidences `dotnet test`. The target is the `.sln` that contains the project
only when every project that `.sln` contains is an SDK-style C# project (a `*.sqlproj` or legacy-style project
in it makes the solution-level command fail); otherwise record one command per `*.csproj` (each test
`*.csproj` for `dotnet test`). Record that manifest path as the evidence. A `.sln` with no
C# project, or a `*.sqlproj`, evidences neither; format, lint, migration/deploy and data-validation still
need explicit evidence. If a category has no applicable profile or
evidenced command, report `not available (no evidenced command)`; never invent `dotnet build`,
`dotnet test`, or another command from this distribution's name alone.

## .NET application defaults (only when .NET application markers exist)

### .editorconfig & Analysers
<!-- Check for .editorconfig, Directory.Build.props, and Roslyn analyser rules. Reference them here so AI tools respect toolchain-enforced conventions. -->

### Architecture
- Dependency direction: inward only. API → Application → Domain. Never the reverse.
- Domain layer has zero external dependencies.

### Naming
- Classes: PascalCase. Interfaces: `I` prefix. Async methods: `Async` suffix.
- Files match class names exactly. One public class per file.

### Dependency Injection
- **DIP (see the framework rules (`.github/instructions/framework-rules.instructions.md` › SOLID))**: derive a service seam, registration, and lifetime from first-party project evidence and correctness needs. Do not introduce an interface or DI container solely from this default; preserve an evidenced dependency boundary. Data carriers (DTOs, entities, value objects, `Options`) are not services and get no interface.
- **Mechanism**: when project evidence selects a .NET service seam, follow its established composition root, lifetime, and interface/concrete shape; this framework selects none of them.
- Where the project already evidences DI, follow its established lifetime and composition-root conventions; this default does not choose scoped, transient, or singleton.
- Follow the project’s evidenced composition-root location and registration mechanism; do not select extension methods or `Program.cs` from this default.
- Use an options/configuration mechanism only where the project evidences it; do not select `IOptions<T>`, `IOptionsMonitor<T>`, or `IOptionsSnapshot<T>` solely from this default.

## Evidence-matched data-access defaults

### Data Access
Data-access defaults are conditional on what the repo evidences in csproj package references or repo artifacts such as SQL project/source trees. Apply only the matching block; if none match, ask.

**If EF Core (`Microsoft.EntityFrameworkCore*`):**
- EF Core with repository pattern only where it adds value (not wrapping DbContext for the sake of it).
- Queries belong in the application/service layer, not in controllers.
- Always use `.AsNoTracking()` for read-only queries.

**If Dapper:**
- Use parameterized queries only; keep SQL in the application layer; never concatenate dynamic SQL.

**If MongoDB.Driver:**
- Use typed collections via a small registry; no magic strings.
- Review indexes when adding a new query shape, and use projections for read-heavy queries.
- Use multi-document transactions only where the deployment supports them (replica set); otherwise design idempotent single-document writes.

**If raw SQL / stored procedures (`.sql` source tree, SQL project such as SSDT `.sqlproj`, migration-script folders, Dapper over procs):**
- Parameterized statements only; never concatenate input into SQL.
- Prefer set-based statements over row-by-row loops (cursors/WHILE) unless the surrounding code deliberately does otherwise.
- Schema-qualify object names; follow the repo's existing naming for tables and procedures.
- Every schema change goes through the repo's one deployment vehicle (SQL project build or migration scripts) — never ad-hoc.

**If data-warehouse signals (staging/dim/fact schemas or `Dim*`/`Fact*` tables, load procs, batch/watermark control tables):**
- Follow the existing load pattern exactly — one warehouse, one loading style; never introduce a second.
- Loads are idempotent and re-runnable: use the repo's control mechanism (watermarks, batch/load ids, partition switch, versioned runs) — never load the same data twice, and a rerun after a failed run must be safe.
- Load dimensions before the facts that reference them; apply the slowly-changing-dimension type each dimension already uses.
- Use the `map-warehouse` skill to understand the warehouse before changing it, and `add-warehouse-load` to add or extend a load.
- The map lives in `docs/warehouse-map.md`, indexed by a one-line pointer in AGENTS.md > Conventions > Data Access — the same detail-on-demand split as Architecture Decisions. **Read the map before writing a warehouse query**, not only before changing a load: it carries the fact → dimension relationships, which key reaches which dimension, and the confidence in each. Reach an attribute by following a fact key to the dimension that owns it — never off a same-named column that happens to sit on a table already in the join, and never assume a relationship from a naming convention. If the map marks an edge `UNRESOLVED`, copy an existing reporting view's join path or ask; do not guess.
- T-SQL examples apply only where the repo evidences SQL Server (`.sqlproj`, `Microsoft.Data.SqlClient`, T-SQL syntax in `.sql` files).

**If none detected:**
- For greenfield work, ask the developer before introducing a data-access stack.

## .NET application defaults (continued)

### API Design
- Controllers are thin — delegate at an evidenced project boundary. Minimal APIs are acceptable for simple endpoints if the project uses them.
- Request/response DTOs are separate from domain entities. Never expose domain models in API contracts.
- Use FluentValidation for request validation. No validation logic in controllers.
- Background work uses `BackgroundService` or `IHostedService`. No `Task.Run` fire-and-forget in request handlers.

### Async
- Preserve extension compatibility; propagate `CancellationToken` only when outcome or compatibility requires it.
- No `async void`. No sync-over-async. No fire-and-forget without explicit justification.

### Null Handling
- Nullable reference types enabled project-wide. No suppression (`!`) without a comment explaining why.
- Guard clauses at public API boundaries. Trust internal code.

### Logging
- Structured logging only (no string interpolation in log messages).
- Use `LoggerMessage` source generators for hot paths.

### Testing
Test-framework defaults are conditional on what the repo already evidences. Detect first, then apply
the matching block.

**Detect** — read the test projects' `.csproj` package references:
`xunit*` → xUnit · `NUnit` / `NUnit3TestAdapter` → NUnit · `MSTest.TestFramework` → MSTest.
Mocking: `NSubstitute` · `Moq` · `FakeItEasy`. Assertions: `FluentAssertions` · `Shouldly` · built-in.

**If a test suite already exists (any framework):**
- Mirror it — the runner, mocking library, assertion library, naming convention, and base
  fixtures/builders already in use.
- Do not introduce a second test framework alongside it. If the existing one is genuinely wrong for
  the job, raise it in `TECH_DEBT.md` and get a human decision rather than migrating as a side effect
  of adding tests.

**If no test suite exists anywhere in the repository (greenfield only):**
- Do not create a harness as an incidental side effect of feature, fix, refactor, or debt work.
- When establishing tests is explicitly in scope, use the `add-tests` skill to propose the smallest
  harness and first risk-first tests; get agreement before adding a framework.
- Prefer a few tests for consequential branching, boundaries, and regressions over one test per
  public member. Test observable behavior, not implementation details.

### Test shape
Choose the level by what the test actually exercises — *push each test to the lowest level that still runs real behavior; test at the boundary, not the mock.* A heuristic, not a fixed ratio; `/bootstrap` replaces it with the shape your codebase warrants.
- Domain / application logic (rules, calculations, branching, validation) → focused unit tests on branching rules and calculations only (no tests on DTOs, auto-properties, constructors, enums, or 1:1 mapping).
- Cross-cutting paths (routing, model binding, data access, auth, serialization) → use the
  repository's established integration boundary (for example `WebApplicationFactory`, or a
  test-owned database for data access, where already evidenced); exercise the real pipeline, don't
  invent or over-mock it.
- Structured outputs (reports, exports, generated files, mapped rows) → a checked-in expected-output
  file built from a small curated input, scrubbed and small enough to read in review; re-accepting
  it is an assertion edit.
- Critical journeys → a sparse top layer of full-stack behavioral checks. Few, high-value.
- Boundary-heavy / gateway services → weight toward integration (honeycomb / risk-based), not unit.
- Anti-shape: the inverted suite (mostly slow end-to-end tests over a thin unit base). Slow + flaky = wrong shape.

### Test determinism
- Tests must be deterministic and hermetic: no real network, clock, randomness, shared database or environment, filesystem beyond checked-in fixture files, or inter-test order dependence. A database the test owns and resets per run is hermetic, but slower: keep it for risks that live in the engine. An intermittently-failing test is worse than none — it trains the team to ignore red.
- Pin time behind an abstraction (`TimeProvider` / injected clock); seed or stub randomness; isolate state between tests.
