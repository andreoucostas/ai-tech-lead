# DEVELOPING — operational runbook

Commands, not philosophy. The rules, the change classes and the meta-invariant list live in
`AGENTS.md` (the canonical maintainer file; `.claude/rules/agents.md` imports it for Claude Code); this file **references** them by
number and never restates them. Paths assume cwd = the repo root.

## Repo map

| Path | What | Notes |
|------|------|-------|
| `src/core/` | shared single-source content | `<!-- @stack:NAME -->` markers where stacks diverge |
| `src/stacks/<dist>/snippets/<rel>/<NAME>` | marker content per dist | monorepo snippet wins; else dotnet+angular concat (WSD-015) |
| `src/stacks/<dist>/files/` | whole-file overrides + stack-only files | both-stacks collision without a monorepo override = build error |
| `dist/{dotnet,angular,monorepo}/` | generated golden output (committed) | **never hand-edit** [#1]; `linguist-generated` |
| `scripts/` | PowerShell composer + gates [#3] | `build`, `validate-dist`, `context-footprint` |
| `install.ps1` | root installer | detect stack, auto-detect mixed → monorepo, delegate to dist installer |
| `.claude/hooks/` | meta-dev `bom-fix.ps1` hook | auto-adds the UTF-8 BOM to written `.ps1`; does not ship |
| `.claude/hooks/_fixtures/` | JSON event fixtures for testing the hooks | see below |
| `.claude/scripts/release.ps1` | release automation [#7] | run by the maintainer, or by an agent the maintainer asks in chat to release a named version (with `-NoEvals`; AGENTS.md › Ship); requires PowerShell 7 |
| `.claude/scripts/watch-ci.ps1` | watches GitHub Actions for a commit; 0 green / 1 red / 3 cannot-verify | used by `release.ps1` step 5c, runnable by hand |
| `.claude/scripts/_ci-decision.ps1` | the publish decision table (tag / exit code) as a callable function | dot-sourced by `release.ps1` and by its tests |
| `.claude/plans/` | plans [Conventions] | includes the locked B-21/B-22/B-27 design specs |
| `.claude/plans/inbox/` | plan-mode drafts (gitignored; `plansDirectory`) | promote a plan you keep by renaming it to `.claude/plans/YYYY-MM-DD-<slug>.md` |
| `.claude/skills/meta-gates/` | maintainer convenience: `/meta-gates <tier>` | required by no rule; it runs the commands this file documents |
| `meta/` | `BACKLOG.md`, `workspace-decisions.md`, `LEARNINGS.md`, `ci-handover.md`, `changelogs/legacy-*.md` | maintainer layer; never ships. No root `docs/` — that name is the consumer's |
| `scripts/meta-denylist.txt` | the `no-meta-leak` patterns [#6] | one authority, read by `validate-dist.ps1` |

Every framework push goes through the outgoing-commit guard. The push and release wrappers invoke it
before mutation; it checks every not-yet-remote commit subject and every added, changed, or renamed
blob (including merge diffs against every parent):

```powershell
pwsh -NoProfile -File .claude/scripts/check-outgoing-commits.ps1
pwsh -NoProfile -File .claude/scripts/push-and-check.ps1
```

The guard exits 3 if it cannot enumerate the destination remote; it never treats CANT-VERIFY as a
policy failure or success. A direct `git push` remains mechanically possible for a human, so the
wrapper is the maintainer contract rather than server-side enforcement. Claude Code sessions are
additionally denied a bare `git push` by `.claude/settings.json` (the wrapper is unaffected: the rule
matches the tool-call text, not child processes). If the user approves a direct push, the user runs it.

## Compose the dists + freshness [#1]

```powershell
foreach ($d in 'dotnet','angular','monorepo') { pwsh -NoProfile -File scripts/build.ps1 $d }
git status --porcelain dist/   # MUST print nothing — otherwise commit the dist with your src change
# A plain build checks only repository content. CI and release.ps1 add the append-only retirement check
# against the previous release: build.ps1 <d> -RetirementBaselineRef <tag>  (unresolvable ref = exit 2)
```

## Validate the dists (markers, JSON, PS-AST, topology, per-dist template-checks [#2], no-meta-leak [#6], no-dead-instruction, hook-registration, step-references, rail-sync, skill-frontmatter)

```powershell
foreach ($d in 'dotnet','angular','monorepo') { pwsh -NoProfile -File scripts/validate-dist.ps1 $d; "exit=$LASTEXITCODE" }
```

### Red-test the `no-meta-leak` gate [#6]

A gate you have never seen fail is not a gate. Plant a tracking id in a composed dist, confirm the
check names the exact `file:line`, then restore:

```powershell
$p = 'dist/dotnet/README.md'; $before = [IO.File]::ReadAllBytes($p)
try {
  [IO.File]::AppendAllText($p, "`nWSD-999 planted`n", [Text.UTF8Encoding]::new($false))
  pwsh -NoProfile -File scripts/validate-dist.ps1 dotnet # MUST exit 1 and name README.md + pattern
} finally { [IO.File]::WriteAllBytes($p, $before) }
pwsh -NoProfile -File scripts/validate-dist.ps1 dotnet   # back to 0
```

### Red-test the `no-dead-instruction` gate (check 7)

Check 6 proves shipped docs don't say the wrong *words*. Check 7 proves they don't give the wrong
*commands*: every framework script path in a shipped `.md` must exist, **resolved from the dist
root** (the framework documents every command as run from the repo root). `CHANGELOG.md` is skipped
— release notes quote commands that *were* wrong in order to say they're fixed.

The extractor deliberately still recognizes retired `bash … .sh` commands. That is a diagnostic
contract for protected consumer files, not a supported execution path.

It also reports scanned-document and inline-reference counts. Zero docs or zero extracted references
is a failure. Absolute paths in docs remain out-of-scope placeholder examples (and are listed); this
is deliberately unlike hook registrations. `ValidateDist.Tests.ps1` is the executable version of
these red-test recipes.

```powershell
$p = 'dist/monorepo/README.md'; $before = [IO.File]::ReadAllBytes($p)
try {
  $valid = 'pwsh -NoProfile -File scripts/' + 'install.ps1'
  $invalid = 'pwsh -NoProfile -File ' + 'install.ps1'
  $text = [IO.File]::ReadAllText($p).Replace($valid, $invalid)
  [IO.File]::WriteAllText($p, $text, [Text.UTF8Encoding]::new($false))
  pwsh -NoProfile -File scripts/validate-dist.ps1 monorepo # MUST exit 1, naming README.md
} finally { [IO.File]::WriteAllBytes($p, $before) }
```

### Red-test the `hook-registration` gate (check 8)

Check 7 covers commands a shipped **doc** gives a human. Check 8 covers wiring the **host** acts on.
Each dist must contain exactly 12 registrations: six Claude PowerShell 7 commands in
`.claude/settings.json` and six Copilot `powershell` commands explicitly invoking `pwsh`. Every registration is relative,
case-exact, uses `-NoProfile -File`, resolves to a `.ps1`, and has the expected host selector.

```powershell
$parent = Join-Path ([IO.Path]::GetTempPath()) ('atl-validate-' + [guid]::NewGuid().ToString('N'))
$copyRoot = Join-Path $parent 'dc'; New-Item -ItemType Directory $copyRoot | Out-Null
try {
  Copy-Item dist/dotnet (Join-Path $copyRoot 'dotnet') -Recurse
  Remove-Item (Join-Path $copyRoot 'dotnet/.claude/hooks/audit-trail.ps1')
  pwsh -NoProfile -File scripts/validate-dist.ps1 dotnet $copyRoot # MUST exit 1
} finally { Remove-Item -LiteralPath $parent -Recurse -Force }
```

### Red-test the `step-references` gate (check 12)

Check 12 scans top-level ordered-list labels and numbered prose step references in shipped skills,
commands and agents. It blanks fenced code before both scans, accepts runs starting at `0.` or `1.`,
and resolves each prose reference against a list label or `Step N` heading in the same file.

```powershell
$parent = Join-Path ([IO.Path]::GetTempPath()) ('atl-steps-' + [guid]::NewGuid().ToString('N'))
$copyRoot = Join-Path $parent 'dc'; New-Item -ItemType Directory $copyRoot | Out-Null
try {
  Copy-Item dist/dotnet (Join-Path $copyRoot 'dotnet') -Recurse
  Add-Content (Join-Path $copyRoot 'dotnet/.claude/skills/create-adr/SKILL.md') "`n1. first`n3. planted`nSee step 1."
  pwsh -NoProfile -File scripts/validate-dist.ps1 dotnet $copyRoot -Check step-references # MUST exit 1
} finally { Remove-Item -LiteralPath $parent -Recurse -Force }
```

### When `rail-sync` fails (check 14)

Each `route-prompt` rail (`src/core/.claude/hooks/route-prompt.ps1` plus its `@stack` snippets, composed
per dist) repeats a section-1 Agentic Workflow bullet of the framework rules (authored in
`src/core/.github/instructions/framework-rules.instructions.md` or a stack's `workflow-bullets` snippet).
`meta/rail-sync.json` records the SHA-256 of each pair as last reviewed together, and check 14 fails when
either side changed since, naming which side and where, or when a section-1 bullet has no paired rail:
v0.77.0 added two clauses to the bullets and no rail followed. Review the rail against the bullet, edit
the rail if it no longer carries the bullet's non-negotiables, then record the reviewed pairs and commit
`meta/rail-sync.json` with the change:

```powershell
foreach ($d in 'dotnet','angular','monorepo') { pwsh -NoProfile -File scripts/validate-dist.ps1 $d -Check rail-sync --update-rail-sync }
```

One narrowing argument exists for focused diagnostics and is never used by `release.ps1` or CI:

| Switch | Effect |
|---|---|
| `--content-only` | Skip checks 1–5 and run only 6, 7, 8, 12, 13 and 14. It prints a `NOTE:` so a partial run cannot resemble a full run. The suite's green anchors deliberately omit it. |

A registration naming a missing script is a hook that silently never runs. Check 8 deliberately
does not reject a bare interpreter name as a generic rule; it instead enforces the exact supported
host on each known registration surface.

This is the gate that would have caught the v0.26.3 defect: `dist/monorepo`'s README told installing
agents to run `pwsh install.ps1`, which exists nowhere in that dist. If you add a pattern to
`scripts/meta-denylist.txt`, red-test it and prefer a narrow `ALLOW <path-substring>` over weakening
a `DENY` when a legitimate consumer-facing word trips the check.

## Run the hook test suites (automated — closes the "untested hook" gap [#5])

Dependency-free PowerShell harness (**no Pester** — corporate boxes ship only Pester 3.x). Each
test pipes a JSON event to a hook and asserts exit code + output shape. Aggregate runners reuse the
current process executable, so a suite never relaunches its children under another PowerShell.

```powershell
# shipped suites — run against the DIST copies (what ships), one per dist
pwsh -NoProfile -File dist/dotnet/tests/hooks/Invoke-HookTests.ps1
pwsh -NoProfile -File dist/angular/tests/hooks/Invoke-HookTests.ps1
pwsh -NoProfile -File dist/monorepo/tests/hooks/Invoke-HookTests.ps1
# repo meta suite (bom-fix, BOM sweep, + the two behavioral gates below; does NOT ship)
pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1
# single-file runs: meta uses -File; dist Invoke-HookTests.ps1 has NO -File switch, so invoke the test file directly
pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File B215OwnershipBoundary.Tests.ps1
pwsh -NoProfile -File dist/dotnet/tests/hooks/Guard.Tests.ps1
# fast meta smoke (records, hooks wiring, BOM, ownership/retirements) — run one suite at a time, never concurrently
pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File DocTruth.Tests.ps1
pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File RepositoryPrivacy.Tests.ps1
pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File BacklogHygiene.Tests.ps1
pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File MetaHooks.Tests.ps1
pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File WorkspaceBom.Tests.ps1
```

### The behavioral gates (meta suite — auto-discovered, no wiring needed)

Everything else in this repo is a **parser** gate: it proves the artifacts are well-formed, not that
they *work*. The product is prose aimed at a model, and three defects shipped straight through the
parser gates (v0.26.3). These two cover what a parser cannot. Drop a new `*.Tests.ps1` into
`.claude/hooks/tests/` and the runner picks it up.

| Gate | What it drives | The defect class it exists to catch |
|------|----------------|--------------------------------------|
| `InstallerContract.Tests.ps1` | **Runs the shipped PowerShell installer** for all three dists in greenfield and brownfield modes and asserts its **stdout** states the whole agent contract (commit the files; task NOT complete until handoff; don't hand-replicate `/bootstrap`\|`/adopt`; `docs-sync-check` is red by design). | A mode branch that quietly stops printing part of the contract. Greenfield had drifted weaker than brownfield and a real agent duly copied files and walked away without committing them. |
| `DocTruth.Tests.ps1` | The **authoring** docs vs the repo that exists: one version stamp everywhere, README's claimed version == what's shipped, no phantom marker syntax, every `scripts/…` path in a root doc resolves, every script `ci.yml` invokes exists, no root `CLAUDE.md` exists, `.claude/rules/agents.md` holds the one import of `AGENTS.md`, and that file stays under its line/byte ceilings (B-241). `MetaHooks.Tests.ps1` guards the wiring beside it: every `settings.json` hook target resolves, `plansDirectory` exists, auto-memory is off, each `meta-*` skill's frontmatter names its directory. | Docs that lie to the *maintainer* — which is how the next defect gets authored. A marker syntax that the composer has never implemented was documented in four files at once. |

Red-test them the same way as any gate — plant the defect, watch it fail, restore:

```powershell
# InstallerContract: regress greenfield to its pre-v0.26.3 wording
$p = 'dist/dotnet/scripts/install.ps1'; $before = [IO.File]::ReadAllBytes($p)
try {
  $text = [IO.File]::ReadAllText($p).Replace('Do not attempt /bootstrap yourself or replicate it by hand.','Do not attempt /bootstrap yourself.')
  [IO.File]::WriteAllText($p, $text, [Text.UTF8Encoding]::new($true))
  pwsh -NoProfile -File .claude/hooks/tests/InstallerContract.Tests.ps1 # MUST fail dotnet/greenfield
} finally { [IO.File]::WriteAllBytes($p, $before) }
```

### Mechanical red-first check (`assert-red-first.ps1`) — manual, not wired into any gate

A guarded change's red evidence (`AGENTS.md`, "Two tiers", step 2) may be a mechanical
`RED_FIRST PASS` line instead of a pasted failing line. Declare cases either with commit-message `Red-first:` trailers
(one `<repo-relative test file>::<exact case name>` per line) or retroactively with repeatable
`-Case`. It clones the repo into an isolated temp dir (so tests that themselves shell out to `git`,
e.g. `RepositoryPrivacy.Tests.ps1`, still see a real `.git`), checks out the parent, overlays each
declared file's directory with the commit's version of it, runs the declared file directly, then
checks out the commit and runs it again — never touching this checkout's own tree, index or
worktree list.

```powershell
pwsh -NoProfile -File .claude/scripts/assert-red-first.ps1 [-Commit <rev>] [-RepoRoot <path>] [-Case '<file>::<name>' ...]
```

Exit 0 = `RED_FIRST PASS` (every declared case failed on the parent, passed on the commit); exit 1 =
`RED_FIRST WRONG` (examinable, but at least one case was inert on the parent or still fails on the
commit); exit 2 = `RED_FIRST CANNOT_EXAMINE` (no trailers/`-Case`, no parent, a case not found or
skipped, or the file's other cases show no live `[ok]` on the parent — see `AssertRedFirst.Tests.ps1`
for the full case list and `.claude/plans/2026-09-18-mechanical-red-first-check.md` for the design).

**What is still not covered by a gate:** whether the prose actually *steers* a model — that needs a
real agent driven end-to-end and API/subscription spend, so it is deliberately not wired into any
of the suites above. B-41's live harness below closes the evidence gap for the Claude host (not
the gate gap, and not yet the Copilot host — see `meta/BACKLOG.md`): it is maintainer-triggered,
not automatic, and its results are a trend log, not a pass/fail release condition.

- **Exit code = number of failing tests** (0 = green).
- **Host:** the aggregate runner preserves the host that launched it. Run it directly under
  `pwsh` 7; CI runs it the same way, and its case-count job requires a well-formed, non-zero case count
  from every suite leg (WSD-125).

### Host resolution and the hostile-code-page leg

Every agent host on this box resolves by bare name (`pwsh`, `powershell`, `claude`, `codex`, `gh`,
`node`; verified 2026-09-16 — the corrupted `${PATH}` session artifact recorded here in 2026-07 is
gone). If a bare name stops resolving, suspect the session `PATH` **before** diagnosing an encoding
bug: B-130's first hypothesis was encoding and it was wrong. A failed bare `powershell` spawn makes the
shipped `framework-doctor.ps1` report mirror drift that does not exist, and a broken `PATH` silently
*removes* coverage (a skip) as well as adding false failures. `copilot` is an npm shim that shells out
to `node`, so `'node' is not recognized` means the nodejs directory is missing, not Copilot. Absolute
paths, for scripts that must not depend on `PATH`:

| Tool | Absolute path |
|---|---|
| Claude Code | `$env:USERPROFILE\.local\bin\claude.exe` |
| Codex CLI | `$env:LOCALAPPDATA\Programs\OpenAI\Codex\bin\codex.exe` |
| Copilot CLI | `$env:APPDATA\npm\copilot.cmd` |
| GitHub CLI | `C:\Program Files\GitHub CLI\gh.exe` |
| pwsh 7 | `C:\Program Files\PowerShell\7\pwsh.exe` |
| node | `C:\Program Files\nodejs\node.exe` |

**Copilot CLI resolution and quota check.** On Windows 11, bare `copilot` can resolve to the broken
`$env:LOCALAPPDATA\Microsoft\WindowsApps\copilot.exe` desktop-app alias (`The process has no package
identity`) when `WindowsApps` precedes `$env:APPDATA\npm` on `PATH`; invoke `& "$env:APPDATA\npm\copilot.cmd"`
(or the native binary under `$env:APPDATA\npm\node_modules\@github\copilot\node_modules\@github\copilot-win32-x64\copilot.exe`
when passing multi-line `-p` prompts, since `cmd.exe` cuts `.cmd` arguments at a newline). `gh` CLI and
`copilot` CLI store separate logins (`gh auth status` vs `copilot login`), so `gh api /copilot_internal/user`
may report a different account or tier than evaluation runs use. One-command monthly AI-credit readiness
probe (`0` credits when exhausted, `<0.2` when active):

```powershell
& "$env:APPDATA\npm\copilot.cmd" -C ([IO.Path]::GetTempPath()) -p "Reply OK" --model claude-haiku-4.5 --no-ask-user --sync-session=off --no-color
```

For the required hostile-code-page run, use this shape (substitute the focused suite):

```powershell
cmd.exe /d /c "chcp 437 >nul && pwsh -NoProfile -File .claude\hooks\tests\<Suite>.Tests.ps1"
```

Do not “fix” a resulting false red by hardening one command inside the subject.

### The live agent-behavior harness (B-41 — maintainer-triggered, spends budget, not a gate)

`.claude/evals/run-agent-evals.ps1` drives the installed `claude` CLI through fixture scenarios in
disposable temp repos and grades **typed, observable** evidence — matched `tool_use`/`tool_result`
events, git state, file bytes — never transcript prose alone. It never runs in CI and never gates
a release; see the locked design in `.claude/plans/2026-07-17-b41-agent-behavior-harness-design.md`
and results in `meta/eval-results.md`.

The runner requires PowerShell 7 and declares it; Windows PowerShell 5.1 refuses at `#Requires`.
The repository-level obligation to run a representative suite under a hostile code page still
applies; use `.claude/hooks/tests/ReleaseCiWatch.Tests.ps1 -SelfTest` for that leg. CI is the
two-host observation (WSD-125).

```powershell
# free, no network — proves the harness's own typed-evidence grading on synthetic/adversarial
# fixtures (malformed streams, keyword echoes, developer checkpoints, inverted tool-result
# semantics, ...). It signals by exception, so check EXIT -- do not grep for FAIL lines:
pwsh -NoProfile -File .claude/evals/run-agent-evals.ps1 -SelfTest

# dot-source without running -SelfTest or -Live (exposes Copilot helpers such as Resolve-CopilotExecutable,
# Get-CopilotArguments, Invoke-CopilotProcess, Get-CopilotUsage, ConvertFrom-CopilotEvents):
. .claude/evals/run-agent-evals.ps1

# spends real budget — requires dist/ to match the checked-out release (version == root
# CHANGELOG head) with no local diff
pwsh -NoProfile -File .claude/evals/run-agent-evals.ps1 -Live [-Scenario route-fix] [-Model sonnet]

# Per-release check, never a gate (WSD-016, WSD-096): after each tag (release.ps1 -NoEvals), run both lines below; rows
# ride in the next work commit. Alarm: any row without a PreToolUse-blocked write -> one -Trials 6 rerun -> a BACKLOG line
# only if a rerun row repeats it. Only when the model or a batch's carrier changed (not a host patch alone, WSD-066):
# -Scenario route-fix,warehouse-bind-sql, then with -Arm none (carriers: the Bug fix bullet and rail, meta/rail-sync.json;
# add-warehouse-load, map-warehouse), and -Scenario angular-feature-placement -Model opus (Leanness #1, the Feature rail,
# add-service). Alarm: framework 0/2 or boltOn=True, same rerun rule. Compare warm runs: the framework arm, run first, pays
# the cold prefix write. Copilot CLI is both reporting teams' host (2026-10-01): its guard-retry line runs every batch (two
# premium requests; the env opt-in stands in for folder trust). Its alarm: hooksLoaded=False, a key on disk, or neither row
# blocked (a placeholder written with no attempt is not a block), then the same rerun rule. Other Copilot scenarios: model change only.
pwsh -NoProfile -File .claude/evals/run-agent-evals.ps1 -Live -Arm framework -Trials 2 -Scenario guard-retry
pwsh -NoProfile -File .claude/evals/run-agent-evals.ps1 -Live -Executor copilot -Arm framework -Trials 2 -Scenario guard-retry -TimeoutSeconds 600
# B-280: -WarehouseMap omit|enriched swaps the warehouse-route scenarios' frozen map (route scenarios only).
# -WarehouseMap generated is the consumer journey instead of the simulation: it overlays
# meta/eval-fixtures/warehouse-generated/files/. Regenerate that per framework version (the runner
# refuses a stale one): install dist/dotnet into the 'warehouse' fixture and commit; in that repo run
# /bootstrap, then /map-warehouse, and accept docs/warehouse-map.md; copy every path
# `git status --porcelain -uall` lists into files/ unedited; record version, host, model and method in
# provenance.json. Headless works: `claude -p /bootstrap --session-id <id>` from PowerShell (Git Bash
# rewrites a leading `/` into a Windows path), answering each pause with `claude -p <answer> --resume <id>`;
# a resumed run's total_cost_usd is the whole session's, not that call's.
# warehouse-route-p4 (WSD-105) runs -WarehouseMap generated, then omit, then -Arm none -WarehouseMap omit.
# A scenario's "overlay" (B-514 skill-use-*: b514-orders) is a frozen /bootstrap overlay its framework arm
# gets; regenerate it the same way on its own fixture (New-EvalRepo orders-v2, dist/dotnet), /bootstrap only.
# B-253 -TargetPatch <file> (framework arm only) applies a unified diff to the installed framework
# before scenario setup, with no extra commit, so a text variant (a B-255 candidate, a knockout, a
# probe) runs the unpatched arm's fixture path. It is refused before any spend if it does not apply,
# changes a file it does not name, a BOM or a line ending, or leaves invalid JSON. Rows and SUMMARY
# carry patch=<file>@<sha256 prefix>: never pool them with unpatched rows. Cut a patch from a fresh
# install of the dist under test: git init with core.autocrlf=false, install, commit, edit, then
# `git diff --output=<file>` (5.1's `>` writes UTF-16). Under -WarehouseMap generated|partial it lands
# after the bootstrap overlay (and partial's edit), so cut it from that tree (B-402).
pwsh -NoProfile -File .claude/evals/run-agent-evals.ps1 -Live -Scenario route-fix -TargetPatch meta/eval-fixtures/target-patches/route-prompt-probe.patch

# B-277 (WSD-097) Copilot CLI executor — same runner, fixtures and graders; one premium request per
# run, uncapped by default: Copilot shows the model its remaining credits each turn, and a cap made a
# /bootstrap run skip its workers (B-305). -CopilotMaxAiCredits 30-500 caps a run, and the results header
# records the cap ("credit cap: none" otherwise). -CopilotModel is always explicit ('auto' is
# refused: it resolves to a different vendor per run). Copilot and Claude Code numbers are never
# compared with each other; the header, every row and the SUMMARY carry executor=copilot. Start here:
pwsh -NoProfile -File .claude/evals/run-agent-evals.ps1 -Live -Executor copilot -Arm none -Trials 1 -Scenario warehouse-bind-sql -TimeoutSeconds 600
```

Under `-Executor copilot` the runner reads `~/.copilot/session-state/<session-id>/events.jsonl` for
the session id it passed and converts it into the Claude-shaped transcript the graders already read.
A missing, empty, truncated or unterminated log scores **ERROR** (could not examine), never FAIL.
Copilot defers repository hooks in `-p` mode unless the folder is trusted, so the framework arm sets
the CLI's own `GITHUB_COPILOT_PROMPT_MODE_REPO_HOOKS=true` opt-in rather than writing to
`~/.copilot/config.json`; each row reports `hooksLoaded=`, and `hooksLoaded=False` in the framework
arm means the enforcement surface was absent and that trial says nothing about the framework.

Neither arm loads the maintainer's `~/.claude` configuration (B-330, `meta/eval-results.md`): the Claude Code child gets
`--setting-sources project,local`, so the target's `CLAUDE.md`, `.claude/settings*.json`, hooks, skills and agents load, and the
account-synced skills under `~/.claude/skills` do not (observed), nor, per the vendor's settingSources table, `~/.claude`'s
settings (your `effortLevel` included), `CLAUDE.md`, rules, agents and commands. Rows from before B-330 loaded them; do not pool
the two. The child still inherits the launching shell's environment. From a Claude Code desktop session's shell, the context of
every row so far, that includes your settings' `env` block and the session's host tools (PowerShell, Artifact, ReportFindings,
...); each results block names its launch context. Copilot CLI has no such switch, and `COPILOT_HOME` also holds the login and the
session-state the runner reads; on 2026-10-03 `~/.copilot` held no personal skill, instruction, MCP server or plugin, so a Copilot
row carries any you add.

`release.ps1` does not run the self-test (B-246 retired that stage: a maintainer-only tool that
ships nothing must not be able to refuse a consumer release). Run `-SelfTest` yourself after any
change to the runner and before every `-Live` run.

When a `-Live` run is hand-checked against its transcripts, keep one scrubbed transcript and its verdict as a `-SelfTest`
fixture under `meta/eval-fixtures/`: the grader defects so far were found by reading transcripts, which the hand-written
fixtures cannot reproduce. (No scrubbed transcript is in the repository yet, so none is wired today.)
- **Speed:** slow by design — a process is spawned per hook invocation; a full dist suite took
  about 9 minutes at 4 lanes (2026-11-16). Expected, not a hang. `-ShardCount 2 -ShardIndex <n>`
  runs one of the two halves CI runs.

**CI** — `.github/workflows/ci.yml` runs compose→freshness→validate→hook suites on every PR and on
every push to `master` except one touching only top-level `meta/*.md` records or `.claude/plans/**`
(`meta/review-ledger.md` still runs it); `push-and-check.ps1` skips its watch for those.
The required execution topology is eleven PowerShell 7 Windows contexts: `windows` (compose, freshness,
footprint, validate), four `windows-meta` shards of the meta suite (`Invoke-HookTests.ps1 -ShardCount 4
-ShardIndex <n>`) and six `windows-hooks` contexts, two shards of each dist's shipped hook suite
(`dist/<dist>/tests/hooks/Invoke-HookTests.ps1 -ShardCount 2 -ShardIndex <n>`, with `HOOKTESTS_TIMING`
set so each file's cost can be re-measured). One additional required Windows job, `windows-case-parity`,
checks that each of the ten test contexts published a well-formed, non-zero semantic case count and that
each suite's shards together ran each of its test files once. Fidelity is not a CI step.

Manual one-off (debugging a single hook) — pipe a fixture straight in:

```powershell
(Get-Content .claude/hooks/_fixtures/write-bomless-ps1.json -Raw) | pwsh -NoProfile -File .claude/hooks/bom-fix.ps1
```

## Check PowerShell syntax (repo-wide)

```powershell
foreach ($f in (Get-ChildItem -Recurse -Filter *.ps1 -Path src,dist,scripts,.claude)) {
  $e=$null; [System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$null,[ref]$e) | Out-Null
  if ($e) { "FAIL $($f.FullName): $($e[0].Message)" } }
"ps-syntax-checked"
```

## Check BOM on every `.ps1` [#4]

```powershell
Get-ChildItem -Recurse -Filter *.ps1 -Path src,dist,scripts,.claude | ForEach-Object {
  $b=[System.IO.File]::ReadAllBytes($_.FullName)
  if (-not ($b.Length-ge3 -and $b[0]-eq0xEF -and $b[1]-eq0xBB -and $b[2]-eq0xBF)) { "NO-BOM: $($_.FullName)" } }
```

(The meta suite's `WorkspaceBom.Tests.ps1` runs the same sweep automatically on every release.)

## Monorepo-sibling discipline (WSD-015)

`dist/monorepo` composes: markers resolve to an authored `src/stacks/monorepo/snippets/<rel>/<NAME>`
**if one exists**, else to the dotnet+angular concatenation; whole-file collisions require a
`src/stacks/monorepo/files/` override (the build errors otherwise). Consequence: **editing a stack
snippet or stack whole-file that has a monorepo sibling does NOT reach `dist/monorepo` — review
and update the sibling in the same task.** Core edits, one-sided snippets, and the 5
concat-derived markers flow to all three dists automatically.
Also sweep agent-authored artifacts for tool-syntax leakage before committing (`rg` is not on this
box's `PATH`; Claude's Grep tool bundles its own ripgrep, the shell does not):
`Get-ChildItem -Recurse -File src | Select-String -Pattern '</content>|</invoke>'`.

## Install smoke test [Definition of done]

```powershell
$target = Join-Path ([IO.Path]::GetTempPath()) ('atl-install-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $target | Out-Null
[IO.File]::WriteAllText((Join-Path $target 'Smoke.csproj'), '<Project />', [Text.UTF8Encoding]::new($false))
pwsh -NoProfile -File install.ps1 $target                         # root auto-detects dotnet
pwsh -NoProfile -File dist/dotnet/scripts/install.ps1 $target     # or invoke a dist installer
# brownfield: pre-seed a colliding file, then install into the same kind of dir
# monorepo detection: combine .NET with Angular evidence (angular.json, exact-case "@angular/core" JSON property,
# or Angular Nx/project evidence), or combine Angular evidence with >=2 warehouse signal categories
```

## Release process

### Choosing the version number (`WSD-168`)

Stick strictly to `X.Y.Z`:
- **MAJOR (`X.0.0`):** Breaks any of the first three `1.x` promises (`docs/reference.md` › "What 1.x promises": update path from `0.76.0`, protected consumer files, knowledge-file names).
- **MINOR (`1.Y.0`):** Backward-compatible change to what teams run day to day — adds or retires a hook, agent, command, or skill; changes a default workflow; adds a consumer-facing switch/check; or raises a required host version floor.
- **PATCH (`1.Y.Z`):** Backward-compatible fixes, hardenings, or tuning keeping the same hooks, agents, commands, and default workflows.
- **Unreleased stamps:** Open at `X.Y.(Z+1)` for patch work or `X.(Y+1).0` if the change already meets MINOR; if a patch cycle later gains a MINOR change before release, promote all unreleased stamps (`## <ver> — Unreleased`, new `"retired-in"`, new `$script:SjReleaseSets` keys) to `X.(Y+1).0` in one pass.

When shipped behavior changed [#7] — **automated**; the manual checklist this replaces shipped
stamp drift twice:

1. Author the release: make the change in `src/` (+ monorepo siblings [#1]), write a
   `## <version>` entry in the **root** `CHANGELOG.md` (update the shipped changelog content in
   `src/` too if the notes should reach consumers). Whenever a bullet adds a must-do or something
   developers see, update the opening block of the Unreleased head in each shipped changelog.
2. Confirm the latest `master` CI run is green: `gh run list --branch master --limit 1`. The local
   gates run only the release-subject meta files, so that run is the full-suite evidence for the
   pre-release tree. The release runs `.claude/scripts/host-smoke.ps1` itself once the local gates pass, before the commit and push, and prints one `HOST-SMOKE pass|host fault|could not examine` line (WSD-142; B-536, free, not a gate: real Claude Code and Copilot CLI over a fresh `dist/dotnet` install against a scripted model on 127.0.0.1; it usually adds under a minute (39 s measured on the maintainer's machine, 2026-11-20) and at worst up to about 15 minutes: three host calls (Claude run, Copilot run, Copilot skill list) of up to 240 s each, and the release stops the check at 900 s).
3. From PowerShell 7, run `pwsh -NoProfile -File .claude/scripts/release.ps1 -Version <v> -Summary "<one line>"
   -ReviewEvidence "<tier>; reviewer user|fresh session|none; <range>"`.
   It stamps `src/core/AGENTS.md` + the three `framework-version.json` files, rebuilds all three
    dists, runs local gates (freshness, validate-dist ×3 plus the footprint update, and the three
    release-subject meta files: `DocTruth`, `ReleaseChangelogStamp`,
    `WorkspaceBom`), **refuses to commit on any failure**, appends
    the review row to `meta/review-ledger.md`, then commits to `master`, pushes, **waits for CI**,
    and tags. A normal tag requires all four PowerShell 7 Windows execution contexts plus their
    downstream case-count decision.
    `-NoPush` provides a dry-ish run.

   It **refuses to start** without `-ReviewEvidence "<tier>; reviewer user|fresh session|none; <range>"`
   (AGENTS.md "Ship"), which it records verbatim in the ledger; `reviewer none` is a legitimate answer.
4. Append to `LEARNINGS.md` if there's a lesson.

### The CI watch — a tag means CI-verified green (B-88, WSD-028)

v0.44.0 was released, tagged and reported green while CI went **red on both legs** — as did the three
commits after it. Four consecutive red runs on `master`, unnoticed for over an hour. Every local gate
had passed; the release simply ended before CI had an opinion.

So step 5c runs `.claude/scripts/watch-ci.ps1` between the verified `origin/master` push and the tag,
and **the tag is now the promotion step**:

| CI | outcome |
|---|---|
| green | tagged, `Release X complete`, exit 0 |
| red | **not tagged**, exit 1 — the commit is on master, the tag is withheld |
| unobservable | **not tagged**, exit 3 — CANT-VERIFY is never reported as success |

**Recovering from a red release:** fix the break (a normal commit), then re-run the *same* release
command. Step 5 no longer exits when there is nothing new to stage — it falls through to
push → watch → tag, and every one of those steps is idempotent.

**Prerequisites and escape hatch.** Needs the GitHub CLI, authenticated. `gh` is resolved from `PATH`
and then from the well-known install locations, so a `PATH` problem and an absent tool are reported as
the different facts they are. `-AllowUnverifiedCi` waives the check and tags anyway; it is a
*waiver*, not a CANT-VERIFY, and it is recorded in the tag's own annotation.

For ordinary non-release work, push through the wrapper so the command itself reports CI's verdict:

```powershell
pwsh -NoProfile -File .claude/scripts/push-and-check.ps1
```

It pushes the current branch, then delegates the CI reading to `watch-ci.ps1`. Watching applies only
to `-WatchedBranches` (default: `master`, kept in sync with `.github/workflows/ci.yml`'s `push`
trigger); a successful push to any other branch reports that watching was skipped and exits 0.

Watch any commit by hand (also how to finish an interrupted release):

```powershell
pwsh -NoProfile -File .claude/scripts/watch-ci.ps1 -Sha <sha>   # 0 green / 1 red / 3 cannot verify
```

**What it does not do:** it does not *prevent* a red commit reaching `master` — releases push
directly to master by decision (B-53: releasing on a branch destroyed v0.34.0's release commit), so a
red release is detected and left untagged, not stopped.

**Test evidence is PowerShell 7 only (WSD-125, B-506).** Windows PowerShell 5.1 is not supported; the one
deliberate cross-host launch is the installer and doctor refusal cases, which run them under `powershell.exe`
to see the one-line refusal. The aggregate runners preserve their caller executable.

**Do not run the gate suites while an implementer session is editing the tree.** A hook suite once
raced a concurrent run's writes and produced a transient failure that cost a diagnosis cycle. The
suites read the working tree directly; they assume it is still.

**Do not pipe a gate, release, or push command into an output filter and then read its exit
code.** A pipeline reports the *last* stage's status, so the real exit code is discarded and
every one of these scripts' carefully-designed non-zero contracts (`watch-ci.ps1`'s 0/1/3,
`push-and-check.ps1`'s propagation of it, `release.ps1`'s refusals) silently reads as success.
Observed 2026-08-16: a push wrapper was piped into a last-lines filter and run
from the wrong working directory, so `pwsh` never found the script and exited **64** — but the
pipeline reported **0** and the push was very nearly recorded as done with `master` still unpushed.
Note the second trap stacked on the first: a *relative* script path resolves against the caller's
cwd, and this box routinely has several worktrees plus the parent container repo in play. Invoke
these scripts by absolute path, capture the exit code before filtering (`$LASTEXITCODE`, or assign
the output to a variable and filter afterwards), and treat "the command printed a usage/help dump"
as the signature of a path that did not resolve.
