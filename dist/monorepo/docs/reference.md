# Reference

The exact list of what AI Tech Lead installs: every command, reviewer, skill, hook and script, and
who owns each file. For a walk-through, read [getting-started.md](getting-started.md); for why it
works this way, [playbook.md](playbook.md); for what each client enforces,
[enforcement-surfaces.md](enforcement-surfaces.md).

## Commands

The same names work in Claude Code (`.claude/commands/`, the canonical text) and in Copilot in VS Code
and Copilot CLI (`.agents/skills/`, thin wrappers that defer to it). You rarely need to type them: a
request in plain words is classified and follows the matching workflow.

| Command | What it does |
|---|---|
| `/bootstrap` | Once per repository: analyses the code in parallel passes, asks about what the code leaves ambiguous, then writes `AGENTS.md`, `TECH_DEBT.md` and the code-derived parts of `FRAMEWORK-CONTEXT.md`, and drafts project skills for operations your code repeats. Only a developer can start it. |
| `/adopt` | Instead of `/bootstrap` when the repository already had AI tooling: screens and merges that material, then runs `/bootstrap` for the gaps. Only a developer can start it. |
| `/rebootstrap` | A periodic, deeper re-alignment of `AGENTS.md` with the code. |
| `/feature` | Implements at the boundaries your code already uses; reads `specs/<slug>.md` first if one exists. |
| `/fix` | Cause first; a regression test that fails before the fix, where a test harness exists. |
| `/refactor` | Behaviour-preserving, in verified steps; reports the net change in lines. |
| `/design` | Design only, no code; asks first, weighs at least two approaches, writes `specs/<slug>.md`. |
| `/test` | The smallest risk-relevant tests, in your existing test patterns. |
| `/debt` | Finds tech debt that can ride along with current work, and fixes it. |
| `/review` | Runs the specialist reviewers below on your changes and gives APPROVE or REQUEST CHANGES. |
| `/address-comments` | Reads every open review comment on a pull request, checks each claim against the code, proposes Fix, Decline, Defer or Ask per claim, waits where one is declined, and reports one line per comment. |
| `/security-gate` | An OWASP-style review of a change with senior judgement; findings go to `SECURITY_FINDINGS.md` with remediation deadlines. |
| `/docs-sync` | Reports drift between `AGENTS.md`, the other docs and the code, without changing them. |

In Copilot CLI, `/review` is also the CLI's own command; ask for this repository's review by name
("run the review skill from this repository on my staged changes").

## Specialist reviewers

Subagents in `.claude/agents/`, wrapped for Copilot in `.github/agents/`. Each runs in its own context
and returns a findings table.

| Reviewer | Checks | Model |
|---|---|---|
| `code-hygiene` | Consolidated pass: `AGENTS.md > Conventions`, SOLID against project evidence, bloat (including newly added trivial tests), and `TECH_DEBT.md` trajectory | Haiku in a Claude session on another model, or a host-listed same-family fast/mini model on non-Claude hosts, else your session's model |
| `test-critic` | Whether each test would fail if the code under test broke | your session's model |
| `security-auditor` | An OWASP-style scan; feeds `/security-gate` | your session's model |
| `done-check` | The finished change against the plan's `Done when:` lines; started by the `done-check` skill after each planned change, not by `/review` | your session's model |
| `bootstrap-pass` | One analysis pass during `/bootstrap` | Sonnet in a Claude session on another model, or a host-listed same-family fast/mini model on non-Claude hosts, else your session's model |

To run every subagent on one model, start Claude Code with `CLAUDE_CODE_SUBAGENT_MODEL=<model>` and
`CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` (Claude Code v2.1.257 or later); that also overrides the Haiku
reviewers.

## Skills

Skills in `.claude/skills/` load only when a task needs them. This distribution ships:

- .NET: `map-warehouse` · `add-warehouse-load` · `perf`
- Both stacks: `done-check` · `add-tests` · `dependency-audit` · `create-adr` · `remember-for-team` · `enforce-architecture` · `enforce-standards`

`AGENTS.md > Common Tasks` describes each in one line, and a skill applies only where your
repository's evidence supports it. Project skills that `/bootstrap` drafts live in the same folder.

Copilot in VS Code lists every skill's name and description to the model within one shared character budget:
15,000 in Local sessions, and in Copilot CLI sessions 15,000 up to VS Code 1.141 and 30,000 from 1.142 (the
experimental user setting `chat.copilot.skillCharBudget`). This distribution's skills and workflow wrappers use
roughly 7,000 to 11,000 characters of it, depending on the stack, and your personal skills share it; a skill
past the budget is listed by name only, so Copilot has just its name to go on. Keep project skill descriptions short.

## Hooks

PowerShell scripts in `.claude/hooks/`, registered for Claude Code in `.claude/settings.json` and for
Copilot in `.github/hooks/hooks.json`. Registration is not proof that a client runs them: run
`scripts/framework-doctor.ps1`, and see [enforcement-surfaces.md](enforcement-surfaces.md) for what
each client does with each event.

| Hook | Event | What it does |
|---|---|---|
| `session-start.ps1` | session start | Adds the branch, recent commits, a pending `/bootstrap` or `/adopt`, tech debt in recently changed files, open security findings, the wiki index, stale hazard areas and a framework-version reminder. On Copilot it also adds the workflow rules for the session's first prompt, which VS Code does not pass on from `route-prompt.ps1`. |
| `route-prompt.ps1` | each prompt | Classifies a plain-words request and adds the matching workflow's rules. |
| `guard.ps1` | before a file write | Blocks an editor or file-tool write that adds a warning suppression, a test-defeat or a credential in a format [enforcement-surfaces.md](enforcement-surfaces.md) lists. Writes made by shell commands are not inspected. |
| `post-write.ps1` | after a file write | Per file type: a .NET write runs an incremental `dotnet build`; a `.ts` write under `src/` (or a `tsconfig*.json`) runs `tsc --noEmit`, and `ngc --noEmit` for a component template. The agent sees the errors. |
| `audit-trail.ps1` | after a file write | Appends the branch and path to `.claude/ai-audit.log`, a local, ignored file. It is telemetry, not compliance evidence. |

## Scripts

Run from the repository root with `pwsh -NoProfile -File scripts/<name>.ps1`. They need PowerShell 7;
Windows PowerShell 5.1 is not supported.

| Script | Use |
|---|---|
| `framework-doctor.ps1` | Once per developer machine: which controls are live here. Exit 1: a check is `MISSING`; exit 2: none is missing but one the script itself could not examine printed `[CANT-VERIFY]`; exit 0: neither. The agent-host canaries it always lists are not counted. |
| `docs-sync-check.ps1` | The CI guard: `AGENTS.md` populated and within its size budget, `.claude/rules/framework.md` delivering it to Claude Code, project skills in `.claude/skills/`, the install complete. Exit 0 pass, 1 demonstrated finding(s), 2 required input could not be examined (including a missing required checker). See [ci-integration.md](ci-integration.md). |
| `template-checks.ps1` | Framework-state checks, including the version stamp against the `AGENTS.md` header. |
| `metrics.ps1` | A descriptive snapshot of the codebase, as JSON. Not a before-and-after measure. |
| `review-scope.ps1`, `test-weakening-scan.ps1` | Used by `/review` to fix the bytes under review and report removed assertions. |
| `bootstrap-baseline.ps1` | Used by `/bootstrap` and `/rebootstrap` to record what a later re-alignment must re-check. It writes `.claude/bootstrap-baseline.tsv`, which you commit; it reports drift whenever source changes. |
| `hazard-check.ps1`, `wiki-check.ps1`, `warehouse-map-check.ps1` | Validate `FRAMEWORK-CONTEXT.md > Known Hazard Areas`, the wiki index and `docs/warehouse-map.md`; `docs-sync-check.ps1` runs the first two. |
| `adoption-archive.ps1` | Used by `/adopt` to verify the archived pre-existing files. |
| `scripts/ci/` | Samples for your own CI. |

## Files and ownership

`framework-ownership.json` in your repository is authoritative: it gives every installed path one of
three classes.

| Class | Meaning |
|---|---|
| `framework-owned/overwritten` | Replaced on every update. Do not edit; your changes would be lost. For `.claude/.gitignore`, an update also keeps out of Git each existing file your own lines there ignored, with one line per file below the framework's; put your own rules in the root `.gitignore`. |
| `consumer-owned/protected` | Yours: created once if absent; an update may remove or rewrite in them only text that is byte for byte what an earlier release shipped there (old framework rule sections, and old `Boy Scout Rule` and `Common Tasks` lines, in `AGENTS.md` or `CLAUDE.md`, and, in `AGENTS.md`, old `Registers` and `Architecture Decisions` lines and old placeholder lines, plus a `Conventions` line that is byte for byte a rule an earlier `/bootstrap` copied there from its release's `docs/defaults.md`; and the old lines at the top of `SECURITY_FINDINGS.md` (with its `Findings` placeholder row), `FRAMEWORK-CONTEXT.md`, `docs/architecture-decisions.md` and `docs/wiki/INDEX.md`, which it rewrites to this release's wording; these old seed lines are rewritten in `AGENTS.md` only, never in `CLAUDE.md`. In a file your team edited, the two lines of `FRAMEWORK-CONTEXT.md` and `docs/architecture-decisions.md` that name `CLAUDE.md` change only once the `Architecture Decisions` section is in `AGENTS.md` and no longer in `CLAUDE.md`: the same update moves it there, or you merged by hand. A file still exactly a released text is not waited for: it is replaced whole with this release's text in any layout), names each change and keeps the original in the last commit or a saved copy, and leaves anything your team changed; an update replaces `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, `LEARNINGS.md`, `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md`, `docs/architecture-decisions.md`, `docs/wiki/INDEX.md` or `.claude/guard-allowlist.txt` with this release's text only when it is still exactly a text an earlier release shipped there, and brings the `version` and `applied` lines in the `AGENTS.md` header in step with `.claude/framework-version.json` when the header has the shipped shape; when `AGENTS.md` is still the copy an older release generated, the first update to the current layout moves `CLAUDE.md`'s text into it and removes `CLAUDE.md`, and otherwise a `LAYOUT:` line asks you to merge by hand; an update removes a `CLAUDE.md` that holds only the framework's import lines (the stub releases 0.90.0 to 0.99.2 shipped), once the last commit or a saved copy holds the original, and from a `CLAUDE.md` your team wrote in it removes only the framework's own exact import lines and comment, never moving or deleting what your team wrote (the update names the file on every run, and an AI agent running it is told to show you where each line would go in `AGENTS.md` and to delete the file only after you agree); `.claude/CLAUDE.md` and `CLAUDE.local.md` are never changed; `-Reinstall` removes such a stub and moves an edited `CLAUDE.md`, and an `AGENTS.md` that differs from this release's, to `docs/pre-adoption/` (an `AGENTS.md` already equal to it stays), unless an adoption is pending, and replaces an old seeded file and rewrites old seed lines as an update does when your last commit holds the file (`docs/upgrade-checklist.md`). `CLAUDE.md`, `AGENTS.md`, `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, `LEARNINGS.md`, `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md`, `docs/architecture-decisions.md`, `docs/wiki/INDEX.md` and `.claude/guard-allowlist.txt`. |
| `mixed` | `.claude/settings.json`: the framework's hook registrations next to your own settings, saved to `.claude/.state/settings.json.pre-update` before each update. |

| Path | What it is |
|---|---|
| `AGENTS.md` | Your conventions, architecture and common tasks: the one file you author. Read directly by Copilot agent surfaces, GitHub code review, Codex and Cursor. |
| `.claude/rules/framework.md` | Two import lines, `@../../AGENTS.md` and `@../../.github/instructions/framework-rules.instructions.md`, that give Claude Code `AGENTS.md` and the framework rules. Framework-owned: an update refreshes it, so do not edit it. No `CLAUDE.md` ships; one your team keeps is yours, and the update names it. |
| `.github/copilot-instructions.md` | Not installed since 0.90.0. An update keeps a copy whose text, line endings aside, is one a release shipped, and a copy that opens with the retired `/generate-copilot` command's first line or carries its comment, and names it in a `NOTICE:` line, in a preview too, until you apply the update with `-RemoveLeftovers`, which removes it once the last commit or a saved copy holds it; any other file there is yours and stays. GitHub lists Copilot Chat on GitHub.com and in Visual Studio, JetBrains IDEs, Eclipse and Xcode, and Copilot code review in VS Code, Visual Studio, JetBrains IDEs and Xcode, as reading this file and not `AGENTS.md`, so whether it goes is your team's decision: the update tells an AI agent that runs it to ask you before it passes `-RemoveLeftovers` (measured on Claude Code only: in six headless runs the agent ended by asking in all six; not measured on Copilot). |
| `.github/skills/` | Not used since 0.82.0; skills live only in `.claude/skills/`, and the health check fails while `.github/skills` holds a file. An update removes a file there that is byte for byte the file at the same path under `.claude/skills/` (what the retired `scripts/sync-agent-files` copied) once the last commit or a saved copy holds it, names it in a `NOTICE:` line, and keeps any other file there, naming it, for you to move or delete. |
| `.github/instructions/framework-rules.instructions.md` | The framework's rules (Verification Rules, Leanness, SOLID, Agentic Workflow). Framework-owned. |
| `FRAMEWORK-CONTEXT.md` | Cross-repository context and the Known Hazard Areas. |
| `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, `LEARNINGS.md` | The debt register, the security register with deadlines, the append-only lessons log. |
| `.claude/commands/`, `.agents/skills/` | Workflows, and their Copilot wrappers. |
| `.claude/agents/`, `.github/agents/` | Reviewers, and their Copilot wrappers. |
| `.claude/skills/` | Framework skills and your project skills. |
| `.claude/hooks/`, `.claude/settings.json`, `.github/hooks/` | Hooks and their registrations (PowerShell 7). |
| `.github/workflows/` | GitHub Actions; on Bitbucket, see [ci-integration.md](ci-integration.md). |
| `specs/` | Specs written by `/design`. |
| `tests/evals/` | A readable catalogue of the behaviour the framework intends. |
| `docs/` | These guides, `defaults.md` (conventions before `/bootstrap`), and your team's decisions and wiki. |

The framework ships no symbol or semantic index of your code. Your agent's own search finds code (Claude Code's
tools, Copilot's workspace index); `AGENTS.md > Repository Structure` says where each kind of change goes, and
`/rebootstrap` updates it after a structural change; `docs/wiki/INDEX.md` holds scoped claims to check against the code.

Other tools: Gemini reads `GEMINI.md` by default and Aider reads these files only when configured to.
Copilot's inline suggestions in VS Code read no instruction file.

### What 1.x promises

Within 1.x, breaking any of the first three takes a 2.0 release.

1. **Update path.** An install from 0.76.0 onward updates to any later release with one installer call; an older one with `-Reinstall`. What to do after an update is in `CHANGELOG.md`.
2. **Your files.** An update changes a `consumer-owned/protected` file only as the class table above says. A file of yours at a path a new release takes over is replaced, with a `NOTICE:` line naming the commit that holds your copy. `-Reinstall` also moves `AGENTS.md` and `CLAUDE.md` to `docs/pre-adoption/`, and changes the other protected files only as an update does.
3. **Knowledge-file names.** `AGENTS.md` with its seven `##` sections and `### Verification Commands`, `FRAMEWORK-CONTEXT.md` with `## Known Hazard Areas`, `docs/wiki/INDEX.md`, `docs/architecture-decisions.md`, `docs/warehouse-map.md`, `LEARNINGS.md`, `TECH_DEBT.md` and `SECURITY_FINDINGS.md` keep their names, so a tool of yours that reads them keeps working.
4. **Host versions.** A required version under "Supported hosts" in `docs/enforcement-surfaces.md` rises only in a release whose changelog says so.

Not promised: what the hooks block (the guard's scope changes in most releases), what an agent does, or the list and wording of framework-owned files.

Version numbers follow `X.Y.Z`: a **minor** release (`1.Y.0`) adds or retires a hook, agent, command, or skill, changes a default workflow, adds a consumer-facing switch or check, or raises a required host version floor; a **patch** release (`1.Y.Z`) carries backward-compatible fixes, hardenings, or tuning without those changes.

## Version

`.claude/framework-version.json` records the installed version and is authoritative when the
`AGENTS.md` header disagrees. Updating: [upgrade-checklist.md](upgrade-checklist.md). Release notes are
in the framework checkout's `CHANGELOG.md` for your distribution.

## GitHub and Bitbucket Data Center

Everything local works the same on both. GitHub-only features do not reach Bitbucket: the Copilot
cloud coding agent, Copilot pull request review and GitHub Actions. On Bitbucket, run `/review` and
`/security-gate` before you push, wire the required build described in
[ci-integration.md](ci-integration.md), and turn on Bitbucket's secret scanning. Atlassian Rovo Dev is
cloud-only. The Copilot cloud coding agent runs no hooks on either host.
