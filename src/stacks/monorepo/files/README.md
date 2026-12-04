# AI Tech Lead — .NET + Angular monorepo

This distribution sets up Claude Code and GitHub Copilot to work, the way your team does, in a repository that mixes stacks: a .NET application or SQL data warehouse alongside an Angular workspace. It carries the rules for all three; `/bootstrap` detects which are present and applies only those, and each file gets its own stack's rules. Angular defaults target v21 and v22, but `/bootstrap` reads your workspace and version first. The root installer picks this distribution when it finds both stacks; pass `-Stack monorepo` to choose it yourself. This page describes the distribution; it stays in the framework checkout, and the installer
copies the framework into your repository, not this README.

**Installing it?** Follow the install steps in the framework repository's root `README.md`: clone at
the newest release tag, run the root installer against your repository's Git root, commit, and hand
`/bootstrap` (or `/adopt`) to a developer. [For AI agents](#for-ai-agents) below says the same in
agent terms.

## What it adds to your repository

- **Conventions written from your code.** `/bootstrap` reads the repository and writes `AGENTS.md`:
  your architecture, patterns and rules. Every AI tool in the repository follows it, so the agent
  writes code that looks like yours.
- **Workflows instead of improvisation.** A request in plain words follows the matching workflow
  (fix, feature, refactor, test, design, debt, review): the agent asks what is unclear, plans, waits
  for your go-ahead, verifies each step with your repository's own build and test commands, and
  reviews its own work.
- **No invented code.** The agent must confirm that a class, method, NuGet package, route, SQL object,
  component, service, selector or npm package exists before it uses one.
- **Guard rails on file writes.** Where hooks run, writing a `.cs` file triggers an incremental
  `dotnet build`, a `.ts` file `tsc --noEmit` and a component template `ngc --noEmit`; a write that adds
  a warning suppression (`#pragma warning disable`, `// eslint-disable`, `@ts-ignore`, `@ts-nocheck`)
  or a credential in a format `docs/enforcement-surfaces.md` lists is blocked.
- **Your own recipes.** For an operation your code repeats (an endpoint, an entity, a load, a component,
  a route, a store), `/bootstrap` writes a project skill from your existing instances and tells you how to
  keep or remove it.
- **Data warehouses.** `/map-warehouse` maps layers, grain, load ordering and idempotency before the
  first warehouse change, and `add-warehouse-load` follows your existing load patterns.
- **Review and security passes.** `/review` runs specialist reviewers in parallel (conventions, SOLID
  judged against your project evidence rather than a framework-imposed shape, bloat, test quality,
  tech debt) and gives a verdict; `/security-gate` is an OWASP-style pass for both stacks, which the agent is also prompted to run when a change touches authentication, money or secrets.
- **Debt paid down as you go**, recorded in `TECH_DEBT.md`, with a counterweight against needless
  abstraction.

Hooks need native Windows with PowerShell, and Claude Code 2.1.332 or newer or GitHub Copilot at a
version listed under [Supported hosts](docs/enforcement-surfaces.md#supported-hosts). What
each client enforces is listed in [docs/enforcement-surfaces.md](docs/enforcement-surfaces.md); the
Copilot cloud coding agent runs none of the hooks.

## Its documentation

These are installed into your repository under `docs/`:

| Document | For | What it is |
|---|---|---|
| [getting-started.md](docs/getting-started.md) | developers | From the install to a first reviewed fix |
| [REVIEW-GUIDE.md](docs/REVIEW-GUIDE.md) | developers, reviewers | Reviewing a change or a pull request |
| [upgrade-checklist.md](docs/upgrade-checklist.md) | whoever maintains it | Updating to a newer release, and removing the framework |
| [ci-integration.md](docs/ci-integration.md) | tech lead, build owner | The required build on Bitbucket Data Center (Bamboo, Jenkins) |
| [reference.md](docs/reference.md) | everyone | Every command, reviewer, skill, hook, script and file, and who owns it |
| [enforcement-surfaces.md](docs/enforcement-surfaces.md) | tech lead | What each client and host enforces, with dated evidence |
| [playbook.md](docs/playbook.md) | tech lead | Why it works this way, what is guaranteed, what it costs, its limits |

Release notes: [CHANGELOG.md](CHANGELOG.md).

## Installing this distribution directly

The root installer chooses the distribution for you. To install this one directly, run from this
`dist/monorepo` directory:

```powershell
pwsh -NoProfile -File scripts/install.ps1 -Target 'C:\path\to\consumer-repo'
```

It needs PowerShell 7 (Windows PowerShell 5.1 is not supported). Add `-WhatIf` to preview. If the repository
already has the framework (`.claude/framework-version.json`), this is an update: follow
[docs/upgrade-checklist.md](docs/upgrade-checklist.md). `AGENTS.md` is
one of the protected consumer paths and is never overwritten (no `CLAUDE.md` ships; an update removes one that holds only the framework's import lines); `.github/instructions/framework-rules.instructions.md` is
framework-owned and is replaced on each update.
An install too old for an update to clean up is refused with a message naming `-Reinstall`, which
replaces the old framework files from a clean Git tree and moves an old or edited `CLAUDE.md` and `AGENTS.md`
to `docs/pre-adoption/` for `/adopt` to merge into this release's; the checklist says when to use it.

## For AI agents

**Asked to install this into a repository:** clone the framework at its newest release tag outside
that repository, run the root `install.ps1` against the repository's Git root, and commit the
installed files there. Then stop: `/bootstrap` (new to AI tooling) or `/adopt` (the installer found existing AI tooling) can only
be started by a developer, and must not be run or imitated. Tell the developer to start a Claude Code
or interactive Copilot CLI session in their repository and type `/bootstrap` (or `/adopt`, whichever
the installer named). Until they do, new sessions
show a reminder and `scripts/docs-sync-check.ps1` fails CI; that is expected.

**Working in a repository that has this installed:** your source of truth is `AGENTS.md`, with the
framework rules in `.github/instructions/framework-rules.instructions.md`; Claude Code loads both
through `.claude/rules/framework.md`. Follow the Agentic Workflow there: classify the intent, post a plan and wait for
the go-ahead, execute in verified subtasks, and self-review with a verification line.
