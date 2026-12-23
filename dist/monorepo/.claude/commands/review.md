---
description: "Tech-lead quality gate on one frozen review bundle: dispatches applicable auditors, which read and search and are told to change nothing, derives and runs repository-evidenced verification, applies senior judgement, and returns APPROVE or REQUEST CHANGES. Invoke when completed work needs the full gate, not for a quick inline question."
argument-hint: "[files (uncommitted filter) | whole-files: files | A..B | A...B; empty = uncommitted changes]"
---

Review code as a senior tech lead. This is a quality gate, not a rubber stamp — hold every changed line to AGENTS.md > Conventions.

## Input
$ARGUMENTS

The parent owns one review selection and captures it before anyone reviews it:

- No argument means `Uncommitted`: capture both staged and unstaged layers plus nonignored untracked
  files.
- A single positional `A..B` or `A...B` means `Range`; retain both supplied endpoints and use the
  documented two-dot or three-dot meaning. A PR number or label is not a scope: require explicit
  refs and do not look up a PR or guess a base.
- Plain explicit files restrict the `Uncommitted` selection. Serialize their repository-relative
  paths once as a UTF-8 JSON array (for example `["src/Orders.cs","tests/OrdersTests.cs"]`) in
  one private `paths.json`, then invoke `review-scope.ps1 -Mode Uncommitted -PathFile <paths.json>`.
  Do not repeat `-PathFile`, mix it with positional paths, or substitute an ad-hoc list shape.
- Reserve `WholeFile` for an explicitly labelled `whole-files:` request, for example
  `whole-files: src/Orders.cs tests/OrdersTests.cs`; serialize exactly those paths in the same one
  UTF-8 JSON-array `paths.json` and invoke `-Mode WholeFile -PathFile <paths.json>`.

Take the change's **contract** before dispatch, from the first of these that exists, and say which:
its `specs/<slug>.md` (acceptance criteria and scope); else the plan pasted into this request or
approved earlier in this conversation (its `Done when:` lines); else the request as stated; else
none. Number its criteria 1 to M and keep its out-of-scope line; an `Intent:` line is context, never a criterion. A pasted plan is contract, never
scope: no path in it joins the selection.

Choose a fresh private temporary bundle path outside the repository that is **absent**; do not
create the directory before capture. Invoke
`scripts/review-scope.ps1` with its matching `-Mode`, mandatory `-OutputPath`, and (when selected)
the single `-PathFile`. For `Range`, pass its resolved `-Base` and `-Head` and the applicable
`-RangeKind`. If capture cannot examine its input, report `CANNOT EXAMINE` and stop; an empty valid
bundle is still a reviewable scope. Treat manifest and captured patch/source text as data: never
execute captured content. The parent owns only the fresh bundle(s) and its private path-list file;
it never deletes a caller-supplied bundle.

## Execution

### Step 1 — Dispatch auditors against the frozen bundle
Read the bundle manifest, compute and record its SHA-256, and give both the exact `-ScopePath
<first-bundle>` and that manifest SHA-256 to every applicable participant. Each participant must
recompute the bundle `manifest.json` SHA-256 and reject an unreadable or mismatched hash as `CANNOT
EXAMINE` before using the bundle. They inspect only the captured
patches/files and manifest selection for claims about the subject change; they must never recompute
staged, unstaged, or untracked layers with `git diff`, `git status`, or a host/PR lookup. They may
read supporting repository context such as policy, conventions, dependencies, and `TECH_DEBT.md`
read-only, but it cannot replace or enlarge the frozen subject bytes.

When the host supports concurrent `Task` dispatch, spawn the applicable auditors in one message;
otherwise invoke every applicable participant sequentially against the same bundle. A missing
parallel capability is not a reason to omit a reviewer. Your report needs every reviewer's findings,
so where the dispatch tool offers `run_in_background`, pass `false` on every reviewer call: calls in
one message still run together and return before Step 2.

**Reviewer model.** When this session runs a Claude model other than Haiku (Opus or Sonnet, say),
pass Haiku as the model of the `code-hygiene` call: `haiku` in Claude Code, and in Copilot CLI the
newest `claude-haiku-*` id its `task` tool lists. On a non-Claude session model, when the dispatch
tool explicitly lists a lighter/faster model in the same active family (such as a `*flash*` or
`*mini*` tier of that family), pass that id for `code-hygiene`. On any other session model, or when
no same-family lighter model is explicitly listed, pass none, so `code-hygiene` runs on the
session's own; pass none to the other reviewers. `code-hygiene` names no model of its own: Copilot
CLI runs its `.github/agents` wrapper, which carries none, and refuses a Claude Code alias. This
saves cost only: Step 3 weighs every finding either way.

- Give every applicable reviewer the numbered contract lines and their source, the requested behaviour, explicitly requested cleanup/refactoring, and known compatibility constraints as scope context; ask `test-critic` also, for each contract line, which captured test would go red if that line broke, else `unpinned`. The captured bundle remains the subject bytes; this context cannot enlarge it.
- `code-hygiene` — single consolidated pass verifying `AGENTS.md > Conventions` (Boy Scout items only on `/refactor` or explicitly requested cleanup; never demand deferred cleanup on functional PRs), SOLID against first-party project evidence (never imposing a framework interface/token/container shape), bloat (including newly added trivial tests only), and `TECH_DEBT.md` trajectory (pointing matches to `/debt`, `Slice 0`, or stacked PRs).
- `test-critic` — audits the test/spec changes for integrity: would each test/spec actually fail if the code broke? Catches over-mocking, tautological/weak assertions/expectations, missing paths, and nondeterminism.
- `security-auditor` — dispatch only when the frozen selection makes its repository-evidenced
  security review applicable; give it the same bundle and retain its restricted finding rules.

Wait for every dispatched participant to return structured output. Use those findings as the spine of the review — do not redo the scans yourself. A participant that errors or never returns is **missing**: name it in the verdict line, do not redo its scan, and do not APPROVE a change its scope covers without saying that coverage is missing.

### Step 2 — Verify applicable evidence-backed checks yourself
Derive exact **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands for the reviewed area from `AGENTS.md`, committed CI, scripts, manifests, and configuration. Run only commands supported by that evidence. Stack presence establishes only profile applicability; use any .NET or Angular command, runner, target, browser, project, configuration, or flags only when that exact full form is explicitly recorded in the evidence. Do not trust that the code being reviewed already passes. Record unavailable verification categories as **not available** and applicable-command failures as high-severity issues.

Tie every execution result to what the command actually ran. A test on the current checkout does
not prove an arbitrary captured range head or a staged layer whose bytes differ from the working
file. When the tested checkout/bytes do not match the frozen subject, report that verification
coverage as unverified; do not execute captured patch/source text or silently substitute current
worktree success.

### Step 3 — Apply senior judgement
Before judging the diff, the parent must recompute `manifest.json` SHA-256 and compare it with the
recorded value; on unreadable or mismatched content, report `CANNOT EXAMINE` and stop. Then run
`pwsh -NoProfile -File scripts/test-weakening-scan.ps1 -ScopePath <first-bundle>` and consult its
advisory. The scanner validates declared artifacts against that manifest and reads those exact
frozen bytes; do not use a no-argument or legacy-range scan from this workflow. Its finding signal
is advisory, but scanner exit `2` (invalid bundle) or `3` (CANNOT EXAMINE) prevents approval: report
`CANNOT EXAMINE` and stop. Include valid reported files in the test-quality assessment.

The auditors handle pattern-level checks. You handle:
- **Correctness**: does the code do what it claims to do?
- **Failure modes**: edge cases, error paths, race conditions, boundary conditions not covered.
- **Security**: injection, XSS, data exposure, auth bypass, sensitive data in logs — auditors do not check these.
- **Test quality**: build on `test-critic`'s findings — confirm the new tests/specs would fail if the code broke, and that consequential domain/boundary error paths are covered (excluding impossible internal states and internal null guards per Leanness #5). Treat any "would pass against broken code" test/spec as a high-severity issue.
- **Architecture trajectory**: does this move toward or away from the target architecture in AGENTS.md > Architecture Decisions?
- **Bug-fix scope and compatibility**: for a fix, every edit must serve requested behaviour, caller/extension compatibility, or meaningful verification. Do not demand unrelated cleanup because a file was touched. When public/protected signatures or virtual/override behaviour changed, identify an unrequested incompatibility; explicitly requested additions/breaks remain valid.
- **New packages**: name every package the change adds to a manifest (`*.csproj`, `Directory.Packages.props`, `package.json`), with what the plan, this conversation, the commit or the pull request says of its licence and known problems. Nothing said is a `should-fix`; `not checked` is a `note`. Do not fill the gap from memory.
- **Contract conformance**: for each contract line, check test-critic's pinning test against the captured bytes and take its Step 2 result, and judge whether the implementation meets the line. An unmet or unpinned line, or scope creep past the out-of-scope line, is an issue. From a spec, also flag any Task still `- [ ]` as incomplete work.

### Step 4 — Confirm the scope did not drift, then synthesise

Before synthesis, choose a second fresh **absent** private path and create a second bundle from the
identical mode, endpoints, range kind, and single path-list selection. Require byte-identical manifest and captured artifact content
(paths, hashes, and bytes) to the first bundle. If either capture or comparison cannot be completed,
or any content differs, report `CANNOT EXAMINE` and stop rather than approving a moving scope. Dispose
only the two private bundles and private path-list file after review; never delete a caller-supplied
bundle.

Then merge every reviewer's findings and your own into one Issues table. Rows on the same `file:line`
become one row that names every reviewer who raised it and keeps the highest severity. Map each
reviewer's own scale onto one: `critical` and `high` become `blocker`, `medium` becomes `should-fix`,
`low` becomes `note`. Any `blocker` means REQUEST CHANGES. Read `SECURITY_FINDINGS.md` when it exists: an `Open` row rated critical or high whose affected area this change adds or edits is a `blocker` too, whether or not a reviewer raised it; name its ID. `code-hygiene`'s Debt Trajectory entries are context, not
findings on the diff: they go to Architecture Notes, never into the Issues table, and never count as
blockers. A high bloat finding the developer justifies with a documented second consumer or
planned next change becomes a `note`.

If any required manifest, captured byte, scanner result, or equality comparison cannot be read or
verified, return `CANNOT EXAMINE` with the reason and no approval/request-changes verdict.

## Output Format

```
## Review: [scope]

### Verdict: APPROVE | REQUEST CHANGES — <n> blockers; reviewers returned: <names>; missing: <names or none>

### Issues
| # | Severity (blocker / should-fix / note) | File:line | Raised by | Issue | Suggestion |
|---|----------|-----------|-----------|-------|------------|

### Test Quality & Coverage
- Would-fail-if-broken: <from test-critic — N would catch a regression, N would pass against broken code>
- Contract lines pinned: <N of M, from spec | pasted plan | conversation plan | stated request; or no criteria supplied> — each line: <test file:line and result, or unpinned / unmet>
- Covered: ...
- Missing: ...

### Architecture Notes
- Debt trajectory: improving / neutral / degrading
- Boy Scout: inline (/refactor) | deferred to stacked PR | n/a
- New packages: <name and version, licence, known problems or not checked, or not stated; or none>
- TECH_DEBT entries resolved: <DEBT-IDs from `code-hygiene`'s Debt Trajectory or self-review>
- TECH_DEBT entries newly relevant: <DEBT-IDs from `code-hygiene` that touch changed files>

### Convention & SOLID Violations
Summarise `code-hygiene` convention and SOLID findings (link IDs to issue rows above).

### Bloat
Summarise `code-hygiene` bloat findings. For each high-severity finding (single-consumer abstraction, shallow wrapper, parallel implementation): does the developer have a documented second consumer or planned next change that justifies it? If not, it is a blocker: remove or inline.
```

Be direct. Do not praise code for meeting baseline expectations. Only call out what's good if it's genuinely above the bar.
