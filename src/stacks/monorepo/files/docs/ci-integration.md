# CI integration — the required build we expect on every repo

The framework's local layer (hooks, instructions, skills) shapes what the AI agent does **while
it works** — but every local control is either instruction-shaped (the model is told, not forced)
or attached to a specific tool (Claude Code, Copilot CLI, VS Code Preview hooks) that a given
developer may not be running. The only gate that constrains **every actor** — any agent, any IDE,
any human, any `--no-verify` — is your CI server.

**So the expectation is explicit: every repo using this framework wires one *required build* in
its own CI (Bamboo, Jenkins, TeamCity — whatever the team already runs) that must pass before a
PR can merge.** This document is the recipe. It assumes Bitbucket Data Center; on GitHub the
shipped `docs-sync-check.yml` workflow already does the equivalent.
Nothing else runs that workflow: in a repository not on GitHub, delete
`.github/workflows/docs-sync-check.yml` and commit that; framework updates then leave it deleted.

## What the required build must run

Two decisions are non-negotiable: always run the framework-state leg, and explicitly identify the
repository-evidenced code gates for every profile that is actually present. Do not infer that both
application stacks exist from the installed distribution, and do not turn a missing command into a
false green.

### Leg 1 — framework-state check (shipped with this repo)

`docs-sync-check` also runs `wiki-check`, validating the team wiki schema, index, and injection screen.
It also runs `hazard-check`, validating hazard-table Status tokens, Reviewed dates, and named paths.
`framework-doctor` is a developer-machine diagnostic, not a CI gate; keep `docs-sync-check` as the required build check.


```powershell
pwsh -NoProfile -File scripts/docs-sync-check.ps1
```

Execution is supported on Windows only, under PowerShell 7 (`pwsh`), so every CI agent that runs it
needs PowerShell 7 (`winget install --id Microsoft.PowerShell`). Exit `0` = pass, `1` = demonstrated finding(s), `2` = required input could not be examined (`CANT-VERIFY`; still fails the build),
findings printed to stdout. It verifies the framework itself is healthy: adoption completed (no
`adoption-pending.json`), `AGENTS.md` bootstrapped and delivered to Claude Code by `.claude/rules/framework.md`,
version stamps in sync, PowerShell hook registrations and BOM intact (via
`template-checks`).

**What it does *not* do: gate your code.** A commit with a hardcoded secret, a skipped test, a
suppressed warning, an `fdescribe`, or an `eslint-disable` passes leg 1. That is leg 2's job.

The framework-maintainer `tests/hooks/` suite is retained in the downloadable distribution for its
own release CI but is not installed into consumer repositories. A leftover copy from an older
installation is retired framework evidence, not an application-test command; do not use it for
leg 2.

### Leg 2 — code-standards gate (your toolchain)

Use the exact build, test, format, lint, migration/deploy, and data-validation commands recorded by
`/bootstrap` in `AGENTS.md > Conventions > Verification Commands`. That six-category inventory must
cite committed evidence: an existing CI definition, repository script/task runner, documented
command, manifest, or tool configuration.
The installed `monorepo` distribution is not evidence that either application stack—or its usual
commands—exists.

Where that table also holds an `e2e` row (recorded only when the repository commits an end-to-end
suite and a command that runs it), add its full-run command to this leg as a required step. The row
leads an agent to run a browser check before handing back, often only the one spec its change touches;
a row is not enforcement, and this build is.

An evidenced .NET or Angular application may already use `dotnet`, `npm`, `npx eslint`, or `ng`
commands; run only the exact commands the repository supports, and only for profiles present in the
change. For SQL/SSDT/dbt or warehouse sources, preserve their existing project-native
migration/deploy and data-validation checks when evidenced. Do not introduce any tool merely to
fill this recipe.

Inventory is not execution authority. Add a migration/deploy command to a PR build only when the
repository already establishes that exact command as a controlled CI validation/deployment gate
with a known target, or when it is explicitly evidenced as a non-mutating validation/dry-run.
Otherwise keep it documented as `manual/CI-only` and do not add or run it as PR verification.

If a verification category has no evidenced command, record `not available` in the build result and
CI documentation. Leg 1 can still gate framework state, but it is not a code-validation pass;
creating a real code gate is an explicit follow-up rather than a success claim.

## When it runs

- Every pull request targeting `main`/`master`.
- Every push to `main`/`master` (catches direct pushes and post-merge state).

## Making it blocking on Bitbucket Data Center

Bitbucket DC's **required builds** merge check needs only repository/project admin — no system
admin, no server plugins:

1. Your CI server must report build status to Bitbucket for each commit (Bamboo does this
   automatically via the application link; Jenkins via the Bitbucket Branch Source plugin or a
   build-status notifier).
2. In Bitbucket: **Repository settings → Merge checks → Required builds** → add the build key of
   the plan/job below and require it on `main`/`master`.
3. From then on the merge button stays disabled until the build passes. This is the DC
   equivalent of a required GitHub check.

## Bamboo recipe

Start from `scripts/ci/bamboo-spec.example.yaml`. Replace its project/plan keys and link the plan
to this repository. The sample creates branch plans, but it does **not** make itself blocking:
enable the Bitbucket repository trigger and configure the required-build merge check above for
the reported Bamboo build key.

One plan, one job, two script tasks (order matters — fail fast on framework state):

- **Task 1 (Script)**: on a self-hosted Windows agent, invoke
  `pwsh -NoProfile -File scripts/docs-sync-check.ps1`; the agent needs PowerShell 7.
- **Task 2 (Script)**: the exact applicable commands from `AGENTS.md > Conventions > Verification
  Commands` whose execution policy permits this CI context. If it says `not available` or marks a
  command manual/CI-only without an established controlled CI target, omit that command and record
  the gap; do not substitute distribution-default commands.
- Trigger: *Bitbucket Server repository triggered*; branch plan creation for PRs enabled, so every
  PR branch gets a build and therefore a build status for the merge check.

## Jenkins recipe

```groovy
// Reference shape — use only repository-evidenced profiles and commands.
pipeline {
  agent { label 'windows' }
  stages {
    stage('Framework state') {
      steps { pwsh 'scripts/docs-sync-check.ps1' }
    }
  }
}
```

Add a second `Repository-evidenced code gates` stage only when `/bootstrap` recorded applicable
commands; put those exact commands in its `steps`. If they are `not available`, leave the stage
out and report the code-gate gap.

With the Bitbucket Branch Source plugin, PR branches build automatically and the build status
feeds the required-builds merge check.

> These recipes are **reference configurations**: they document the expected shape, but your
> agent labels, tool provisioning, and plan naming are yours. Verify the first run end-to-end —
> open a deliberately-failing PR using a failure your evidenced code gate detects and confirm the
> merge button locks. If the command inventory says `not available`, do not claim this verification.

## Recommended alongside (not part of the required build)

- **Native secret scanning** — Bitbucket DC 8.12+ ships push-time secret scanning; a project
  admin can enable blocking mode. Zero custom code; covers every push including `--no-verify`. The write
  guard reads only the commonest hardcoded-password shapes; the forms it leaves to this scanner are listed
  under "What the secrets floor matches" in `docs/enforcement-surfaces.md`.
- **Code Insights** — optionally publish leg 1/leg 2 verdicts to the PR view via the REST API
  (`/rest/insights/1.0/...`). Cosmetic on top of required builds, not a substitute.
- **Renovate / Semgrep or SonarQube** — dependency and SAST scanning, each only for the ecosystems and
  languages this repository evidences; `/security-gate`'s "Standing scanners" section and the
  `dependency-audit` skill describe the setup.

## What CI still cannot gate

Semantic standards — Leanness, SOLID beyond dependency direction, test *quality* beyond what the
analyzers and lint rules catch — have no deterministic check. They are enforced by `/review` +
`/security-gate` before push, by human PR review and, where a team runs one, by its own reviewer in
CI. The required build is the floor, not the
ceiling; see `docs/enforcement-surfaces.md` for the full guaranteed-vs-instructed matrix.

**Reviewing a pull request locally:** run `git fetch origin`, check out the pull request's source
branch with `git switch --detach origin/<source>`, then run `/review origin/<target>...HEAD` in
Claude Code. The three dots review only what the pull request adds since it left `<target>`, and the
checkout lets `/review`'s verification run on that code. For a pull request from a fork, run
`git remote add fork <fork-url>` and `git fetch fork`, then `git switch --detach fork/<source>`
instead. Copilot CLI may run its own built-in review for `/review`; there, ask for this framework's
review skill by name.

**Reviewing unattended:** when a pipeline runs `/review` as a one-shot command, use
`claude -p --output-format json` and parse that JSON: other formats can print an earlier reply, and
the raw JSON holds the review as one escaped string. Fail the step on a non-zero exit, on `is_error`
true, and unless the `result` string has exactly one line starting `### Verdict:` that, trimmed of
trailing white space (CR included), starts `### Verdict: APPROVE`, ends `missing: none` and has no
`REQUEST CHANGES` in any letter case. `CANNOT EXAMINE` and a missing verdict or reviewer all fail.

**Running your own reviewer in CI:** a team can run its own AI reviewer on each pull request, in
place of or beside the unattended `/review` above; the required build replaces neither. Point it at, or let it
start from, the files that describe this repository: `AGENTS.md` (conventions, verification
commands, the decisions index), `FRAMEWORK-CONTEXT.md` (the risky areas to check before changing
code, shared libraries), `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, `LEARNINGS.md`,
`docs/architecture-decisions.md`, `docs/wiki/` from its `INDEX.md`, `docs/warehouse-map.md` when the
repository has one, the project skills under
`.claude/skills/`, and `.github/instructions/framework-rules.instructions.md`: the rules the
author's agent worked under, so the reviewer does not ask for what they told it not to write. It can
leave out the framework's own files, which describe the framework and not this codebase:
`CHANGELOG.md`, the commands, reviewers and hooks under `.claude/` and `.agents/`, and the other
guides in `docs/`. Not measured: what reading those costs a reviewer or does to its comments.
