---
name: dependency-audit
description: >
  Use when the user wants to find vulnerable, deprecated, or outdated NuGet and/or npm packages
  evidenced by the repository, set up automated dependency scanning, or move .NET or Angular to a
  newer major version. Covers applicable dotnet and npm scans, Dependabot (GitHub) or Renovate
  (host-agnostic, works with Bitbucket Data Center), and the upgrade of each evidenced stack.
  USE FOR: pre-release dependency audits, a CVE advisory, ongoing automated updates, upgrading
  .NET (with ASP.NET Core and EF Core) or Angular to a newer major, and before adding any new
  package, for a feature or a fix: is it real, its licence, its known vulnerabilities and malware.
---

# Dependency audit, automated scanning, major upgrades, and new packages

First identify package ecosystems from committed manifests and lock files. Scan and automate only
the evidenced ecosystem(s) the change touches; for a repo-wide audit, cover every evidenced
ecosystem. The monorepo delivery profile alone proves neither NuGet nor npm is present.

**Applicability gate:** if neither a committed .NET/NuGet surface nor an npm package manifest is
evidenced, report this skill as **not applicable** and do not add package-management tooling.

## 1. Scan now

**.NET** — only when a committed `*.csproj` or an actual NuGet manifest/package graph is evidenced;
a `.sln` alone may contain only SSDT/`*.sqlproj` projects and does not qualify. Derive each
vulnerability, deprecated-package, and outdated-package command from AGENTS.md > Conventions >
Verification Commands, committed CI, scripts, manifests, and configuration. Record the exact
command and its evidence path before running it. A repository-evidenced form wins. When none is
evidenced and this gate passed, these read-only scans need no recorded row, with the `*.csproj` or
manifest as evidence: `dotnet list package --vulnerable --include-transitive`,
`dotnet list package --deprecated`, `dotnet list package --outdated`. Report any scan that cannot
run as **not available**; do not infer a build, test, restore or install command, or any `dotnet`
command that writes (section 5's excepted).

**A clean vulnerability result needs a source that has the data.** With none, the command still
prints `has no vulnerable packages` and exits 0, even for a package with a known problem.
`https://api.nuget.org/v3/index.json` has it; any other source it used (a company's own package
store, a folder) has it only when the JSON at that source's URL lists a `VulnerabilityInfo`
resource. Where no source used has it, or you cannot tell, report the scan as **not checked** and
name the source, never as clean.

**Angular/npm** — only when the relevant package manifest and configured targets are evidenced.
Derive each vulnerability, outdated-package, and Angular-migration-preview command from the same
evidence inventory. Record the exact command and its evidence path before running it. A
repository-evidenced form wins. When none is evidenced and this gate passed, the vulnerability and
outdated-package scans need no recorded row: run the audit and outdated commands of the package
manager that exactly one committed lockfile evidences (`package-lock.json` means `npm audit` and
`npm outdated`), naming the lockfile as evidence. With no lockfile, or more than one, they are
**not available**. Report any other unavailable scan category as **not available**; do not infer
`npx`, an Angular CLI command, an install, build or test command, or any command that writes
(section 4's `ng update` and section 5's commands excepted).

**`npm audit` exits 1 for a finding and also when the registry gave no answer**, so read its
message: `audit endpoint returned an error` means **not checked**, never a finding and never clean.
Where the registry is not `registry.npmjs.org`, `found 0 vulnerabilities` counts as clean only if you
can tell that registry supplies advisories; otherwise it is **not checked** too.

Read the output. For each **vulnerable** or **deprecated** package, note the package, current version, the advisory severity, the path that pulls it in (direct vs transitive), and the first fixed version.

## 2. Triage

- **Vulnerable (transitive or direct)**: this is a security finding. Append a row to `SECURITY_FINDINGS.md` if your repo uses the security register (Critical → today + 7 days, High → today + 30 days, per the register's SLA); otherwise add to `TECH_DEBT.md` (Category: Security).
  - **.NET:** prefer bumping the direct dependency that pulls in the vulnerable transitive; only add an explicit top-level pin as a last resort.
  - **Angular:** use a non-breaking remediation only when its exact command is evidenced; review breaking remediations manually. Avoid blanket force upgrades — they can install majors and break the build.
- **Deprecated**: add to `TECH_DEBT.md` (Category: Dependencies) with the recommended replacement.
- **Outdated (no advisory)**: only flag majors or security-relevant updates. Do not churn the lockfile for cosmetic bumps (Leanness — no busywork). On the Angular side, an `@angular/*` major uses section 4; for other `@angular/*` and ecosystem updates, use an exact evidenced migration command so migrations run; do not hand-edit `package.json` or infer an Angular CLI command (section 4's `ng update` excepted).

Before recommending the bump, run the exact dependency-install, build, and test commands evidenced for each touched ecosystem by `AGENTS.md > Conventions > Verification Commands`, committed CI, scripts, manifests, and configuration. Report unavailable categories; do not infer a stack command from this distribution (section 4's `ng update` excepted).

## 3. Automate (pick one mechanism, once per repo)

- **GitHub-hosted**: add `.github/dependabot.yml` with an entry for each evidenced package ecosystem (`nuget`, `npm`, or both), weekly and grouped minor/patch.
- **Bitbucket Data Center / non-GitHub**: Dependabot is **GitHub-only**. Use **Renovate** (self-hostable, runs in Bitbucket Pipelines / Bamboo / Jenkins) with a `renovate.json` and let it detect committed manifests, **or** add only exact repository-evidenced audit commands to CI. If none is evidenced, report audit automation as **not available**; do not invent one.

Recommend exactly one mechanism covering every evidenced ecosystem; do not configure both Dependabot and Renovate.

## 4. Upgrade .NET or Angular to a newer major

Upgrade only the evidenced stack the user named, one stack per pass: each pass ends on a green tree
committed on its own, with no refactoring, feature work, or change to the other stack mixed in.
When a source named below cannot be opened, say so and ask the developer; never list versions,
dates, ranges, or breaking changes from memory.

### .NET

Move straight to the target major, the newest LTS unless the developer chooses otherwise; never
commit an intermediate major, because an out-of-support target framework raises NETSDK1138, which
warnings-as-errors turns into a failed build. A .NET Framework project (`net4x`, or a non-SDK-style
project file) needs a port, not this procedure: report it and stop.

1. **Inventory from files.** Read `global.json` (SDK version, `rollForward`), each
   `Directory.Build.props` and `Directory.Packages.props`, every `*.csproj` `TargetFramework(s)`,
   `LangVersion`, `Nullable`, `TreatWarningsAsErrors`, `AnalysisLevel`, `.config/dotnet-tools.json`,
   Dockerfile base images, and SDK or runtime pins in committed CI. Report the current and target
   majors with evidence paths and the support dates from
   <https://dotnet.microsoft.com/platform/support/policy/dotnet-core>.
2. **Blockers before edits.** Run the evidenced build and test commands for a green baseline. If no
   build or test command is evidenced, say so and ask the developer for one before editing.
   Confirm every non-Microsoft package supports the target framework (its package page or release
   notes). Ask the developer to confirm the target SDK is installed wherever the recorded commands
   run and, if `global.json` pins an SDK, which version to pin; edit nothing until they do. Name the
   other installs as developer actions: the SDK on other machines and build agents, a Visual Studio
   version that supports it (listed on the SDK download page), and the runtime or IIS Hosting
   Bundle on servers. Stop and report a red baseline or an unsupported package; install nothing
   yourself. An upgrade is where a registration, constructor or configuration binding stops
   resolving while the unit tests stay green. On a green baseline, where a web host has a public
   type that no test starts, a test project exists, and `AGENTS.md > Conventions > Testing` has no
   start-up test line, ask, in the same message as the SDK question, the start-up test question
   `.claude/commands/bootstrap.md` gives in Phase 2b. No analysis pass has run here, so first read
   each such host's start-up code for what it does outside the process (database migration or
   seeding, hosted services, message consumers, outbound calls) and fill the question's last
   sentence from it. A yes applies that file's 3c before any upgrade edit and commits every file 3c
   changed, with its `Conventions > Testing` line, on their own, so step 6 runs the test on the
   target; a no writes 3c's declined line; a skip writes nothing. A not-added or declined line
   goes with step 7's edits, not the upgrade commit. With nobody to answer, do not ask and add
   nothing.
3. **Read the breaking changes** of every major after the current one up to the target, in order,
   from `https://learn.microsoft.com/dotnet/core/compatibility/<major>.0`; each page links that
   major's ASP.NET Core and EF Core pages, which apply when those packages are referenced. List
   only the entries that match code or configuration in this repository.
4. **Move to the target.** Where `global.json` exists, set its `sdk.version` to the version the
   developer named and keep its `rollForward`; do not add one the repository lacks unless the
   developer asks. Change each target framework, keeping platform suffixes such as `-windows`; a
   multi-targeted library adds the new target instead of dropping one its consumers still use.
   Runtime-versioned packages (`Microsoft.AspNetCore.*`, `Microsoft.EntityFrameworkCore.*`,
   `Microsoft.Extensions.*`, `System.Net.Http.Json`, and tools such as `dotnet-ef`) move to the
   target major together; a package with its own version line moves to a release that supports the
   target. Move committed runtime pins in the same change: Dockerfile base-image tags and SDK or
   runtime versions in CI YAML. Fix the matched breaking changes.
5. **Treat new warnings as findings.** A new SDK can add analyzer rules under a `latest`
   `AnalysisLevel`, new nullable annotations, and (from .NET 10) audit warnings for transitive
   packages (NU1901–NU1904). Fix them, triaging vulnerabilities as in the Triage section. The only
   permitted deferrals follow `enforce-standards` .NET item 4's brownfield ratchet: pin
   `AnalysisLevel` to the previous major, or lower one analyzer or nullable rule's severity by its
   code, each scoped, recorded in `TECH_DEBT.md` (Category: Standards) and raised again later,
   never a permanent suppression; suppress one advisory with `NuGetAuditSuppress` only beside its
   `SECURITY_FINDINGS.md` row. Never add a blanket `NoWarn`, turn warnings-as-errors off, or set
   `NuGetAuditMode` to `direct` to go green.
6. **Verify and commit.** Run the evidenced build and test commands. Where EF Core migrations are
   evidenced, use only an evidenced non-mutating check for model changes and review any schema
   change before it is applied. Commit the upgrade on its own.
7. **Close out.** Update statements of the old version in `AGENTS.md`,
   `FRAMEWORK-CONTEXT.md > Detected Framework Packages` and docs, except the
   `framework-owned/overwritten` paths in `framework-ownership.json`, and list what the developer
   still has to do (the SDK on build agents and other machines, the runtime or Hosting Bundle on
   servers, deployment, and, for each web host that no test starts, starting it: say whether it
   was started). Use `create-adr` only for a lasting choice the upgrade forced, such as
   holding a package on an older major or pinning `AnalysisLevel`. Commit these edits, with any
   start-up test line from step 2, on their own.

### Angular

Move one major per pass, as Angular's release policy requires
(<https://angular.dev/reference/releases>). An AngularJS (`angular` 1.x) app needs a rewrite, not
this procedure: report it and stop.

1. **Inventory from files.** Read the `@angular/*`, `@angular/cli`, TypeScript, RxJS, and
   `zone.js` versions from `package.json` and the lockfile (the lockfile names the package
   manager), the builders in `angular.json`, and Node pins (`engines`, `.nvmrc`, committed CI).
   Report the current and next majors with evidence paths and their support dates from the
   releases page.
2. **Blockers before edits.** Run the evidenced install, build, and test commands for a green
   baseline. If no build or test command is evidenced, say so and ask the developer for one before
   editing. Check the next major's Node, TypeScript, and RxJS ranges at
   <https://angular.dev/reference/versions> and, for every third-party Angular library, the release
   whose peer range includes the next major (its registry metadata or changelog); note it for item 4.
   A library with no such release is unsupported. When the next major needs a different Node, ask the
   developer to confirm it is installed wherever the recorded commands run; edit nothing until they
   do. Name Node on other machines and build agents as a developer action. Stop and report a red
   baseline or an unsupported library.
3. **Read the breaking changes** of the next major: the **Breaking Changes** sections of its `.0.0`
   release in the GitHub `CHANGELOG.md` or release page of `angular/angular` and
   `angular/angular-cli`, and of `angular/components` when `@angular/material` or `@angular/cdk` is
   evidenced. Also take the steps the Angular Update Guide (<https://angular.dev/update-guide>) lists
   for this from/to pair; when that page cannot be read, its data is in
   `adev/src/app/features/update/recommendations.ts` of `angular/angular`. List only the items that
   apply to this repository.
4. **Update with the migrations.** From a clean working tree, update in one `ng update` through the
   workspace's own CLI and package manager: `@angular/core` and `@angular/cli` to the next major,
   evidenced first-party packages such as `@angular/material`, and every installed library whose peer
   range excludes the next major, at its release that supports it (for example NgRx N and
   angular-eslint N for Angular N: a peer range on any `@angular/*` package counts, and
   angular-eslint's is on `@angular/cli`; naming one package of a library's `ng-update` package
   group, such as `@ngrx/store`, updates the whole group). `ng update` refuses with "Incompatible
   peer dependencies found" while any package listed in `package.json` has a non-optional peer range
   that excludes the target. This is the one Angular CLI command this skill derives without a
   Verification Commands row, because the Angular documentation names it as the migration path: show
   the exact command and get the developer's go-ahead first. Never add `--force`, which ignores
   peer-dependency mismatches. In an Nx workspace (`nx.json`), `ng update` is not the path: use an
   evidenced `nx migrate` command or report the upgrade as not available. Read the migration output
   beside the breaking changes and review every file the migrations changed.
   Move committed Node pins (`.nvmrc`, `package.json` `engines`, CI YAML) to the next major's range
   in the same pass.
5. **Keep the pass narrow.** Accept the migrations the update requires. Optional modernisations,
   and defaults that apply to new projects (builder, test runner, change detection, standalone), are
   separate `/refactor` or `/design` work.
6. **Verify and commit the pass.** Run the evidenced install, build, lint, and test commands, fix
   what the breaking changes predict, and triage new audit findings as in the Triage section.
   Commit this major alone, then return to item 2 for the next major.
7. **Close out.** Update statements of the old version in `AGENTS.md`,
   `FRAMEWORK-CONTEXT.md > Detected Framework Packages` and docs, except the
   `framework-owned/overwritten` paths in `framework-ownership.json`, and list what the developer
   still has to do (Node on build agents and other machines, deployment). Use `create-adr` only for
   a lasting choice the upgrade forced, such as holding a library on an older major.

## 5. Add a new package

For a package this repository does not reference yet. A package can run its own code when it
is installed (npm) or built (.NET), so check it before that. The commands below need no recorded row.

### A NuGet package

1. **Look it up, before the plan.** `dotnet package search <id> --exact-match` shows whether the id
   exists on this repository's own sources; repeat it with `--prerelease` before you call it not
   found. The package's page there (on nuget.org, `https://www.nuget.org/packages/<id>/<version>`)
   gives its licence and publish date.
   Nothing found, or a name one typo away from a better-known package: do not add it, ask the
   developer. Put the exact version, the licence, the publish date and why nothing already here does
   the job in the plan. Take them from the source, never from memory; say `not checked` for one you
   cannot read. If the version is less than 7 days old, say so and recommend the newest stable one at
   least 7 days old: nobody may have had time to report a hijacked release.
2. **After the go-ahead, add it but do not build.** `dotnet add <project> package <id> --version
   <version>` downloads it and does not build. Edit no source or project file until item 3 is done:
   this framework's hook builds after such an edit.
3. **Check it before any build.** Run `dotnet list <project> package --vulnerable
   --include-transitive`, whatever scan the repository records: without the last option it misses the
   packages this one brings with it. A problem in a package that was already there is not this one's.
   Section 1 says what counts as clean and what as **not checked**.
4. **A known problem stops the work.** Undo it, then give the developer the advisory, what it allows,
   and the first fixed version if there is one. Only they can accept it; an accepted one gets its
   section 2 row. A package reported as malware is never added.
   To undo, run `dotnet remove <project> package <id>` and then `dotnet restore <project>`, before any
   edit or build: until the restore, the next build still runs the removed package. Then delete the
   `PackageVersion` line if adding it wrote one to `Directory.Packages.props`.
5. **Say what was checked**, as item 5 below says.

### An npm package

1. **Look it up, before the plan.** Run `npm view <name>@<version> name version license
   repository.url` and `npm view <name> time --json`: they ask this repository's own registry and
   install nothing.
   Nothing found, or a name one typo away from a better-known package: do not add it, ask the
   developer. Put the exact version, the licence, the publish date and why nothing already here does
   the job in the plan. Take them from the source, never from memory; say `not checked` for one you
   cannot read. If the version is less than 7 days old, say so and recommend the newest stable one at
   least 7 days old: nobody may have had time to report a hijacked release.
2. **After the go-ahead, resolve it without installing.** In the folder of the `package.json` that
   needs it, run `npm audit --package-lock-only --include=dev` for the findings already there, then
   `npm install <name>@<version> --package-lock-only --ignore-scripts` (`--save-dev` for a
   development package). It writes `package.json` and the lockfile and runs no package's code. Do not
   use `ng add` or `npx` first: both run the package. Where the lockfile is another package
   manager's, use that tool's own lockfile-only and audit commands, or report **not checked**.
3. **Check it before installing.** Run the same audit again: a finding the first run did not have came
   with this package. If a package it added to the lockfile is marked `"hasInstallScript": true`, it
   runs code when installed: name it and ask the developer first. Otherwise run the recorded install
   command, or `npm install`.
4. **A known problem stops the work.** Undo it, then give the developer the advisory, what it allows,
   and the first fixed version if there is one. Only they can accept it; an accepted one gets its
   section 2 row. A package reported as malware is never added.
   To undo, run `npm uninstall <name> --package-lock-only --ignore-scripts` in the same folder.
5. **Say what was checked**, as soon as it is and before any review, and again in the commit message
   or pull request you write: `New package: <name> <version>, <licence>, published <date>, known
   problems: none found by <source>`, or `not checked: <reason>`. A check that could not run does
   not stop the work, but is always named. Never write "safe": this finds only what is already
   reported.
