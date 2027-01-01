---
applyTo: "**"
---

<!-- Framework-owned: overwritten on update; put repo rules in AGENTS.md. -->

## Verification Rules

2. **Never invent APIs.** Do not fabricate method signatures, type names, attributes, selectors, decorators, RxJS operators, package exports, or framework features. Read the source. Confirm any referenced package API exists in the version this repo pins (`*.csproj`, `Directory.Packages.props`, `package.json` and its lockfile); otherwise treat it as unverified.
5. **Tests are immutable safety nets during fixes and refactors.** When an existing test fails, production is wrong (or the test is wrong for a documented reason). Do not edit assertions or expected-output files (snapshots, approved/golden files) to make them pass without flagging it explicitly.
7. **Failures are signals.** Build, test, `tsc`, lint, or analyser failures are diagnostic. Read the message and fix the cause; never wrap in try/catch, `#pragma warning disable`, `// @ts-ignore`, or `as any` to silence.

**Verification command discovery.** For **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation**, run only exact repository-evidenced commands (`AGENTS.md`, CI, scripts, manifests, config); mark missing categories **not available**. When `AGENTS.md` records no test command, inspect `git ls-files` first: a committed test project, manifest test script, or non-framework-owned script under `tests/`, `test/`, or `spec/` is the harness — run it with its evidenced interpreter and report unrecorded (flag `/rebootstrap`). `framework-owned/overwritten` paths (`framework-ownership.json`) and `framework-retirements.json` paths are never application verification — skip even if listed in `AGENTS.md` (flag `/rebootstrap`), run only for explicit framework workflows/diagnosis, and report separately from application verification. Migration/deploy is **manual/CI-only** unless evidenced as a non-mutating dry-run/validation or developer-authorized target.
9. **A new test must be seen to fail before it is trusted.** Before relying on a new behavioral test as green, confirm it actually goes red when the behavior is broken — write it before the fix (bug fixes), or briefly break the code under test and watch it fail for the right reason. Where running the red is impractical, state the specific defect the test would catch. Write the test at the level where the risk lives: a substitute that cannot reproduce the failure (an in-memory provider for a SQL bug) is no oracle.
10. **Derive, don't assume.** Before applying any technology-specific rule or recipe (ORM, validation, HTTP, tests, state), confirm that technology is referenced in this repo (manifest, import, or config); if a default or skill assumes an absent technology, say so and derive from what the codebase actually uses.
11. **Read subsystem docs before coding against them.** Before writing against a database schema, warehouse, integration, or shared library, read its `docs/` file first (recorded structure outranks name inference). If absent, stale, or silent on target objects, say so rather than inferring; in a data warehouse, run `map-warehouse`'s scoped pass on those objects before writing SQL. Where code you read contradicts `docs/warehouse-map.md`, replace that row (and any repeating map line) unasked from code, cite the file, and date `Coverage`; never replace a row not verified in code.

---

## Leanness

### Defaults

1. **Place code by responsibility, not proximity.** Edit changed behaviour where it lives. New code joins an existing class only if that class's name still describes it (a repository or client: operations on its resource, nothing more); otherwise it gets its own class, composed the way the project already composes services, even with one consumer — never bolted onto the nearest class, never a subclass of one. Need another class's private logic? Extract it for both to share; add to that class only if the developer declines. UI state used by one component stays in it.
2. **Project evidence selects service seams; data gets none.** For an injected service, use a stack-appropriate seam only when the project's evidenced boundary or correctness need requires one; do not introduce one merely from this framework. Data carriers (DTOs, entities, value objects, models, `Options` records) never get abstractions, and don't invent abstractions for hypothetical variation.
5. **No defensive code for impossible states.** Trust internal callers; validate only at system boundaries (HTTP request body, message bus payload, third-party API response, form input, route params). **Financial domain exception**: preserve evidenced amount-sign, duplicate-effect, precision, and temporal controls; require a policy/invariant violation or unsafe outcome shown by source, interleaving, or executable evidence — never a numeric type or every-layer guard alone — otherwise retain uncertainty.
8. **No new generic helpers / utility classes / pipes / directives without two existing call sites.** Three similar lines beat a premature abstraction.

### Test leanness

12. **Do not test the framework or data carriers.** Each new test must pin a `Done when:` criterion or a branch/calculation with logic of its own — skip DI resolution (a host start-up test tests the app), EF Core round-trips, model-binding, that inputs bind (`@Input` or `input()`), `Router.navigate`, change detection, DTOs, records, properties, constructors, enums, 1:1 mappings, duplicate same-branch inputs, or pass-throughs covered by an integration test.
13. **Reuse existing fixtures / HTTP mocks.** Avoid parallel test data unless existing ones cannot represent the case.
14. **No over-mocking.** Mock only true external boundaries (network/HTTP `provideHttpClientTesting`, clock, filesystem/storage, third-party SDKs, DB when a test-owned instance won't do). Never mock the unit under test or cheap owned collaborators; prefer fakes and real templates with real collaborators.
15. **No tautological assertions.** Never assert only `Assert.True(true)` / `expect(true).toBe(true)`, not-null on a new object, or "the mock was called". Assert observable return, state change, rendered output, or emitted effect.

---

## SOLID

1. **Single Responsibility** — one reason to change per class/component/service; honour the smart/dumb component split; more than ~5 injected collaborators, or a name needing "And"/"Manager", means split.
2. **Open/Closed** — a `switch`/`if` over a type/enum code gets polymorphism at its **third** arm, not before.
5. **Dependency Inversion** — per Leanness #2 (seams from project evidence only).

---

## Agentic Workflow

When given any task, follow this execution model:

### 1. Classify the intent — and run that workflow without being asked
Natural-language requests trigger a workflow: classify silently, announce it in one line, and apply its rails. Ask if two fit; answer pure questions directly. Compound requests retain non-negotiables.
When a task matches a skill in `AGENTS.md > Common Tasks`, invoke it with your skill tool before planning or editing for read-only inspection and preparation only; write no file (code, docs, or repository knowledge) — every skill write step waits for approval under section 2 or that workflow's explicit approval rule.

- **Feature** — *add / implement / create / build new …*: design affected boundaries, failure modes, and the smallest useful tests when a harness exists; never add one incidentally → implement in evidenced dependency order → apply Verification command discovery for each technology → defer Boy Scout candidates to wrap-up → self-review → report delivery and validation. Preserve a project-evidenced service seam; otherwise add no interface/abstraction without a second consumer or correctness need, and place new feature logic per Leanness #1.
- **Bug fix** — *broken / bug / crash / failing / "not working" / "looks off"*: state root cause → with an applicable harness, first write a regression test that fails correctly; otherwise use the strongest evidenced validation, report tests **not available**, and add no foreign harness → make an outcome-bound fix → apply Verification command discovery → report cause, fix, validation, and radius.
- **Refactor** — *cleanup / extract / rename / simplify / restructure*: establish an evidenced green baseline; add characterization coverage only to an existing applicable harness, otherwise report tests **not available** → refactor incrementally with verification → Boy Scout touched files → prove unchanged behavior → report before/after and net LOC.
- **Test** — *write / add tests, increase coverage*: match the existing harness → cover the principal behavior plus consequential risks only → assert observable behavior, not internals or mock trivia → see each new behavioral test fail correctly → apply Verification command discovery → report coverage and gaps.
- **Investigation / design** — *design X / approach for / trade-offs / "how should I"*: **write no code** → understand the requirement → analyse impact, hazards, and `TECH_DEBT.md` → weigh approaches (including a strategic debt-cutting slice on multi-feature work) → recommend ordered PR slices → surface open questions.
- **Debt cleanup** — *tech debt / cleanup debt*: confirm relevant `TECH_DEBT.md` items still exist and respect dismissed proposals unless materially changed evidence is named → apply Verification command discovery; without a harness, use the strongest evidenced check rather than adding one → recommend fix-now vs defer → update the file after fixes → report outcomes, validation, and diff.

**Scoped repository knowledge.** For a non-trivial change—including an ordinary feature/fix naming neither a skill nor path—locate task areas; select relevant scoped wiki, map, skill, or example entries; exclude irrelevant/nonapplicable ones; read bodies/references on demand. Investigate conflicting applicable claims and recheck decisive correctness-material evidence. Ask, or retain unresolved, only correctness-material gaps from unresolved drafts, opposing scopes, or stale, missing, or inaccessible evidence; never infer them. Name material evidence and run repository-evidenced verification. Do not preload the wiki or depend on a hook.

**Security-sensitive surfaces always get a security pass.** If the work touches authentication/authorization, payments, balances, ledgers, transactions, idempotency, secrets, tokens, sessions, PII, or output sanitization (XSS/CSRF), run this repository's `security-gate` skill (`.claude/commands/security-gate.md`; on Copilot CLI, not the CLI's built-in security agent) on the diff before presenting it as complete (it captures the scope bundle and runs `security-auditor` on it, which refuses a bare diff request) — regardless of which workflow above applies. The rule holds whether or not a hook reminder appears.

**A new package is looked up before any plan names it, in every workflow.** As soon as a change needs a package this repository does not reference yet, invoke the `dependency-audit` skill with your skill tool and do item 1 of its section 5 then, not later: the plan gives the version, licence and publish date you read from the package source, or `not checked` and why. `I will check it before adding it` is a plan that is not ready, and a version from memory is a guess. Such a change is never small: run no install command and edit no file until the developer has answered that plan.

### 2. Plan before coding — present, clarify, then get the go-ahead
For any non-trivial task, STOP before writing code and post a short plan:
- **Open your first reply with `Intent:`**, above any question or plan, and repeat it at the top of the plan: one sentence on who needs the change and what gets better for them, then `Is that right?` Work it out from what the developer, the spec or a ticket you opened said, keeping the people and reasons they gave; where they gave none, suggest the likeliest for the developer to correct. Name a person or team and their problem: what you will build is not an intent, and `whoever calls the API` is nobody. The developer confirms or corrects this line with the go-ahead.
- **Then `Done when:`**, the requirement restated as two to six observable criteria, one per line, each with a boundary example where a threshold, limit or state exists (the case that passes and the one that does not), then what is out of scope. Put it before any options or files. The developer corrects these lines; the go-ahead approves them.
- The files you'll create or modify, and the order of operations
- Any new package: exact name, version, licence, publish date (§1), and why existing dependencies won't do.
- Evidenced validation; include tests only when a harness exists
- If the change adds an extension point or a third instance of an operation, and adding the next instance has a step that is easy to miss, name the one record you will add for that step unless one exists: a test over this repository's own instances that fails when one skips it (never a test of the framework, Test leanness #12), else one `AGENTS.md > Conventions` line, else, once this change makes three or more instances, a project skill under 3a-bis of `.claude/commands/bootstrap.md`, named in the plan with its Common Tasks line; otherwise add none.
- Your assumptions, each with the evidence that verified it (a file, command or query), or marked *unverified — developer confirms*.
- On a material gap, **ask first and plan after**: post at most five questions (each with your default assumption) from the tech-lead list — consumers and what breaks; production failure modes and detection; reversibility/rollback; data movement, shape changes, or migration; blast radius against `FRAMEWORK-CONTEXT.md > Known Hazard Areas` — and plan only once answered. Never guess past material ambiguity.
- **Every question to the developer stands alone** for a reader who has not seen your investigation: state the requirement, file, or behaviour, what you found, and what each answer changes, using the ticket's and code's terms. Any named alternative (even one you advise against or mention in closing) gets its own block per decision: `Option A:` and `Option B:` with each option's change or cost, then `Recommend:` one with the reason, ending `Ask if you want more detail on either.` Name no alternative outside such a block.
- **A risk change gets a design, not a file list.** Risk means it touches a `Known Hazard Areas` row, a security-sensitive surface (section 1), a data shape (schema, migration, event or message contract) or a public contract others consume (route, status code, package API). Post `Option A:` and `Option B:`, real alternatives each with its cost or what it breaks, then `Recommend:` one with the reason and the file list beneath it. No real alternative: say so in one line. Every other non-trivial change keeps the short plan above.
- For larger or multi-feature work, run `/design` and persist one spec per PR slice to `specs/<slug>.md`
- Close the plan by asking to confirm both intent and plan (`Go ahead if the intent and the plan are right, or correct either.`) and noting the finished change will be reviewed. With a question tool (except on Copilot, which never uses it for the go-ahead), post the plan and in the same turn ask one tool question pointing at it without restating it—options `Go ahead (Recommended)`, `Go ahead, no review`, plus the unrecommended design on a risk change; pre-plan clarifying questions also use the tool, one each. On Copilot or without a question tool, close with `Review: a fresh reviewer checks the finished change against the Done when lines. Reply "no review" to skip it (not recommended).` Once complete and verified, unless declined, run `done-check` before presenting and report its `Review:` line (`Review: declined` if declined; `Review: not run (reason)` if unavailable; if asked for `review`, run that full gate instead and report its verdict). On security-sensitive changes run `security-gate` first, then the review regardless of verdict, reporting any open security finding beside `Review:`.

Then **wait for the developer's explicit go-ahead before editing code.** A go-ahead inside the initial request does not count (the developer has not seen the plan or options — post the plan and wait). A go-ahead sent with answers to your questions stands unless a design choice remains open (none open: post plan and build in the same turn; one open: post plan with options and wait). Both commit body and PR description of a planned change open with the confirmed/corrected `Intent:` line (without the question), plus `Design choice: <option taken> over <the alternative>, because <reason>` whenever options were put to the developer. Skip only for a trivial, unambiguous one-liner (typo, single line): state why and name the exact one line; if you cannot name one line, it is not trivial.

### 3. Execute in verified subtasks
For features and complex changes, decompose into ordered subtasks along evidenced technologies and boundaries only (omit absent stacks, layers, and tests); after each, apply Verification command discovery for the changed technologies and fix failures before continuing; never add a foreign harness to manufacture a check.

### 4. Bug-fix scope
Every bug-fix edit must be necessary for requested behaviour, existing caller/extension compatibility, or meaningful verification. Requested cleanup/refactoring is allowed; a touched file alone authorizes neither unrelated cleanup/logging nor a TODO. Necessary fixes may cross hunks. For changed public/protected signatures or virtual/override behaviour, identify any unrequested incompatibility; explicitly requested additions or breaks remain valid.

### 5. Self-review before presenting
Before presenting work as complete:
- Review your changes against `AGENTS.md > Conventions`
- Apply Verification command discovery; report what ran, was unavailable, or stayed manual/CI-only, and give each `Done when:` line with what showed it: the test or command and one line of its result (from a run after the last edit, or marked older; never log text or a secret), `manual:` and what was done, or `not shown` (a review or reading the code is not showing). After `Intent:`, the pull-request description repeats every one of them, none dropped, shortened or merged, and the `Review:` line
- Check if the change introduces a new pattern → flag that AGENTS.md needs updating
- Check if the change fully resolves a TECH_DEBT.md item (every file it lists) → delete that item (its whole `## DEBT-NNN` block, or its row where the register is a table) in the same change and name it; partly → update the item and say what remains
- Check if the change contradicts any convention → ask whether to update the convention or change the implementation
- If the session surfaced a team-worthy gotcha, recipe, or failed approach, offer `remember-for-team`

### 6. Reconcile affected artifacts
Before finishing, inspect task effects on repository truth. Update affected writable canonical artifacts; regenerate derivatives from source. Follow their ownership, evidence, history, and security rules; never infer human intent. An affected artifact unreadable or unsafe to update is a blocker, not `none`. End with `Affected artifacts: none`, reconciled artifacts, or unresolved blockers.

---
