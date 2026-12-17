---
name: dependency-audit
description: >
  Use when the user wants to find vulnerable, deprecated, or outdated NuGet packages, set up
  automated dependency scanning, or move .NET to a newer major version. Covers the evidenced scan,
  register triage, and Dependabot (GitHub) or Renovate (host-agnostic, works with Bitbucket Data
  Center).
  USE FOR: pre-release dependency audits, a CVE advisory, ongoing automated updates, upgrading
  .NET (with ASP.NET Core and EF Core) to a newer major, and before adding any new package, for a
  feature or a fix: is it real, its licence, its known vulnerabilities and malware.
---

# Dependency audit, automated scanning, major upgrades, and new packages

**Applicability gate:** first confirm a committed `*.csproj` or an actual NuGet manifest/package
graph. A `.sln` alone may contain only SSDT/`*.sqlproj` projects and is not .NET/NuGet evidence. If
none exists, report this skill as not applicable; the dotnet delivery profile alone is not package
evidence, and a warehouse-only repository must not acquire NuGet tooling incidentally.

## 1. Scan now

Derive each vulnerability, deprecated-package, and outdated-package command from `AGENTS.md >
Conventions > Verification Commands`, committed CI, scripts, manifests, and configuration. Record
the exact command and its evidence path before running it. A repository-evidenced form wins. When
none is evidenced and the gate above passed, these read-only scans need no recorded row, with the
`*.csproj` or manifest as evidence: `dotnet list package --vulnerable --include-transitive`,
`dotnet list package --deprecated`, `dotnet list package --outdated`. Report any scan that cannot
run as **not available**; do not infer a build, test, restore or install command, or any `dotnet`
command that writes (section 5's excepted).

**A clean vulnerability result needs a source that has the data.** With none, the command still
prints `has no vulnerable packages` and exits 0, even for a package with a known problem.
`https://api.nuget.org/v3/index.json` has it; any other source it used (a company's own package
store, a folder) has it only when the JSON at that source's URL lists a `VulnerabilityInfo`
resource. Where no source used has it, or you cannot tell, report the scan as **not checked** and
name the source, never as clean.

Read the output. For each **vulnerable** or **deprecated** package, note the package, current version, the advisory severity, and the first fixed version.

## 2. Triage

- **Vulnerable (transitive or direct)**: this is a security finding. Append a row to `SECURITY_FINDINGS.md` (Critical → today + 7 days, High → today + 30 days, per the register's SLA). Prefer bumping the direct dependency that pulls in the vulnerable transitive; only add an explicit top-level pin as a last resort.
- **Deprecated**: add to `TECH_DEBT.md` (Category: Dependencies) with the recommended replacement.
- **Outdated (no advisory)**: only flag majors or security-relevant minors. Do not churn the lockfile for cosmetic bumps (Leanness — no busywork).

Before recommending the bump, run the exact dependency, build, and test commands evidenced by
`AGENTS.md > Conventions > Verification Commands`, committed CI, scripts, manifests, and
configuration. Report unavailable categories; do not infer a command yourself. A recorded Verification Commands row, even one recorded from a manifest, is evidence and may be run.

## 3. Automate (pick one, once per repo)

- **GitHub-hosted**: add `.github/dependabot.yml` with a `nuget` ecosystem entry (weekly, grouped minor/patch) for the evidenced package root.
- **Bitbucket Data Center / non-GitHub**: Dependabot is **GitHub-only**. Use **Renovate** (self-hostable, runs in Bitbucket Pipelines / Bamboo / Jenkins) with a `renovate.json`, **or** add a CI step that runs an exact repository-evidenced audit command and fails on the documented threshold. If none is evidenced, report audit automation as **not available**; do not invent one.

Recommend exactly one mechanism; do not configure both.

## 4. Upgrade .NET to a newer major

Move straight to the target major, the newest LTS unless the developer chooses otherwise; never
commit an intermediate major, because an out-of-support target framework raises NETSDK1138, which
warnings-as-errors turns into a failed build. The upgrade ends on a green tree committed on its
own, with no refactoring or feature work mixed in. When a source named below cannot be opened, say
so and ask the developer; never list versions, dates, or breaking changes from memory. A .NET
Framework project (`net4x`, or a non-SDK-style project file) needs a port, not this procedure:
report it and stop.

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
   permitted deferrals follow `enforce-standards` item 4's brownfield ratchet: pin `AnalysisLevel`
   to the previous major, or lower one analyzer or nullable rule's severity by its code, each
   scoped, recorded in `TECH_DEBT.md` (Category: Standards) and raised again later, never a
   permanent suppression; suppress one advisory with `NuGetAuditSuppress` only beside its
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

## 5. Add a new package

For a package this repository does not reference yet. A package can run its own code when the project builds,
so check it before that. The commands below need no recorded row.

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
5. **Say what was checked**, as soon as it is and before any review, and again in the commit message
   or pull request you write: `New package: <name> <version>, <licence>, published <date>, known
   problems: none found by <source>`, or `not checked: <reason>`. A check that could not run does
   not stop the work, but is always named. Never write "safe": this finds only what is already
   reported.
