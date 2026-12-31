# Retire the package-version table from `FRAMEWORK-CONTEXT.md` (2026-12-31)

**Status:** ready to build; the maintainer approved the plan in chat on 2026-12-31 and asked to stop before building.
Decided: version **1.1.1** (D1), and Rule #2 widened to any package's API (D2).
**Tier:** guarded (`src/stacks/*/files/.claude/**` and `framework-retirements.json`), including the step-4 fresh-session attack.
**Trigger:** the maintainer asked for it in chat on 2026-12-31 (WSD-167 trigger 1). No field report or eval shows harm,
so this is a cleanup, not a fix.
**Reviewed:** a second model (Gemini Carbon) reviewed the first draft. Taken: drop the Copilot check, which had no
runnable eval; register the two header lines as slots in the ownership test; the shorter Rule #2 wording; update the
`.NET` fake-package rubric too. Not taken, after checking: re-cutting the patch-based fixtures (they already fail to apply
to today's dists, see "Out of scope"), and a new warehouse guard (`3d-ter` already carries one).

## Why

The package manifests and lockfiles hold the real package versions. `FRAMEWORK-CONTEXT.md > Detected Framework Packages`
keeps a second copy: `/bootstrap` writes it, and after that only `/docs-sync` (when someone runs it) and the major-upgrade
close-out touch it. Renovate, Dependabot, `dotnet add package` and `npm install` never update it. Verification Rule #2
("Never invent APIs") tells the agent to check an API's version against that copy instead of against the manifest, so once
a package moves, the rule checks against a stale number.

Observed so far: in 2 of the 5 bootstrapped eval fixtures read, the agent also listed vendor packages "for reference"
(`b406-orders`, `b514-orders`); the other 3 have no such list. No consumer has reported it.

## Outcome (done when)

1. Verification Rule #2 in all three stacks tells the agent to check the version the manifest pins; no shipped
   instruction file names `Detected Framework Packages`.
2. A new install's `FRAMEWORK-CONTEXT.md` has no `## Detected Framework Packages` section, and `/bootstrap` writes no
   version table anywhere (the `Shared Libraries` entries name the manifest, not a version).
3. `docs-sync-check` passes on a bootstrapped repository whose `FRAMEWORK-CONTEXT.md` has no such section, and no longer
   fails on a leftover `DETECTED_FRAMEWORK_PACKAGES_PENDING` marker.
4. An update leaves a team's existing `## Detected Framework Packages` section byte for byte as it was, replaces an
   unedited old template whole, and rewrites every released wording of the two old header lines (10 in all) only where
   the line is exactly that wording.

Out of scope:
- Removing tables already in consumer repositories, `Shared Libraries` content, and the security auditor's CVE-version
  line.
- The eval fixtures under `meta/eval-fixtures/`. Full-file overlays (`b406-orders` and others) stand for existing
  installs. The patch overlays that touch `FRAMEWORK-CONTEXT.md` (`b551-e2e/b550-bootstrap.patch`, `b554-bootstrap.patch`,
  `c-d.patch`, `b555-stock-sync/states/n.patch` and its siblings, `target-patches/b414c-bootstrapped.patch` and
  `b414d-test-command.patch`) already fail `git apply --check` against today's dists on their `AGENTS.md` and
  `TECH_DEBT.md` hunks (checked 2026-12-31); they are frozen evidence of past runs, and any new run must re-cut them anyway.
- A live measurement. The rule's eval cases sit in the documentary `tests/evals/cases.yaml`, which the live runner does
  not read (`.claude/evals/scenarios.json` has no such scenario), and the rule is reworded, not removed. The change ships
  unmeasured, with a cost-benefit line in the commit body.

## Changes

### 1. Verification Rule #2 points at the manifest (always loaded)

Files: `src/stacks/{dotnet,angular,monorepo}/snippets/.github/instructions/framework-rules.instructions.md/verif-rules`, line 1.
Replace the last sentence ("If a referenced shared-library API is not in `FRAMEWORK-CONTEXT.md > Detected Framework
Packages` at the version this repo pins, treat it as unverified.", 152 characters) with:

- dotnet (147 characters): `Confirm any referenced package API exists in the version this repo pins (`*.csproj`, `Directory.Packages.props`); otherwise treat it as unverified.`
- angular: `Confirm any referenced package API exists in the version this repo pins (`package.json`, resolved in the lockfile); otherwise treat it as unverified.`
- monorepo: `Confirm any referenced package API exists in the version this repo pins (`*.csproj`, `Directory.Packages.props`, `package.json` and its lockfile); otherwise treat it as unverified.`

D2: this widens the sentence from shared-library APIs to any package's API. The rule's first sentence already forbids
fabricating "package exports", and the rule's eval cases use fictional third-party packages.

### 2. `FRAMEWORK-CONTEXT.md` templates (3 stacks)

Files: `src/stacks/{dotnet,angular,monorepo}/files/FRAMEWORK-CONTEXT.md`.

- Delete the `## Detected Framework Packages` section, its comment and table, and the `---` above it.
- **Maintenance** line (line 6): delete the sentence `"Detected Framework Packages" is also refreshed by `/docs-sync`.`
  Nothing else in the line changes (each stack keeps its own wording).
- **Versioning caveat** line (line 10, identical in all three stacks): replace with this stack-neutral text, so one
  ledger entry serves every dist:
  `> **Versioning caveat**: Auto-drafted "Shared Libraries" entries document the **consumed** API surface observed in this repo; maintainer-written entries may document the **latest** surface. Either way, before recommending a shared-library API, check the version this repo pins in its package manifest and verify the API exists in that version. If unsure, say so.`
- `SHARED_LIBRARIES_PENDING` comment: "from this repo's detected framework packages and their observed usage" becomes
  "from the team's own packages this repo references and their observed usage".
- Kept on purpose: the `- **Latest version**:` field in the `Shared Libraries` example. It says which version a
  maintainer's documented surface describes, which is what the agent compares against the pinned version.

### 3. `/bootstrap` (3 stacks)

Files: `src/stacks/{dotnet,angular,monorepo}/files/.claude/commands/bootstrap.md`.

- Delete step `### 3d: Populate FRAMEWORK-CONTEXT.md > Detected Framework Packages` whole (dotnet lines 376-399,
  angular 324-345, monorepo 455-481).
- Do not renumber: `3d-bis` and `3d-ter` keep their names, because `adopt.md`, `docs-sync.md`, the core bootstrap skill
  wrapper, other passages of `bootstrap.md` and the tests refer to them.
- `3d-ter`, **Shared Libraries** bullet: move the identification rule here and drop the version. Replace
  "one entry per package detected in 3d, built from this repo's usage: pinned version, …" with (dotnet wording; the
  angular and monorepo bullets keep their own call-site lists):
  `one entry per package the team itself maintains that this repo references: a package `Shared Libraries` already names, else one whose name carries the organisation's own prefix, never a vendor's (`Microsoft.*`, `System.*`, a third-party library). Find them in `*.csproj` and `Directory.Packages.props` and record no version; the manifest holds it. Build each entry from this repo's usage: the manifest that references it, the extension methods / types / attributes actually called (Grep the call sites), where it is configured.`
  - angular: org scope such as `@acme/*`, never `@angular/*`, `rxjs` or another vendor's; read `dependencies` and
    `peerDependencies` in `package.json`.
  - monorepo: both forms, as the bullet already pairs them.
  - "If 3d found no framework packages, apply ground rule 4." becomes "If none is found, apply ground rule 4."
- `3d-ter` ground rules: add one sentence: `If `FRAMEWORK-CONTEXT.md` still holds a `## Detected Framework Packages`
  section carrying the `DETECTED_FRAMEWORK_PACKAGES_PENDING` marker, delete that section; nothing reads it.` (This only
  happens in a template a team edited before bootstrapping; an unedited one is replaced by the update.)
- Warehouse-SQL: no new text. Step 3d's "do not inspect `*.csproj` or `Directory.Packages.props` in a warehouse-only repo"
  is already covered where the new bullet sits: dotnet `3d-ter` says not to run the .NET-specific evidence checks for a
  warehouse-only profile, and monorepo `3d-ter` runs the profile-specific checks only for selected profiles. Both already
  put evidenced warehouse tooling under `Shared Libraries`, which is where 3d's tooling inventory now lands, without
  versions.

### 4. `/docs-sync`

- `src/stacks/{dotnet,angular,monorepo}/snippets/.claude/commands/docs-sync.md/fwctx-packages`: delete the
  `Detected Framework Packages` bullet; keep the `Shared Libraries` bullet.
- `src/core/.claude/commands/docs-sync.md`, report template: delete the three lines "Detected packages added / removed /
  version-bumped"; keep "Shared Libraries no longer referenced". The step count stays six.

### 5. Other shipped text

- `src/stacks/{dotnet,angular}/files/.claude/skills/dependency-audit/SKILL.md` (close-out item) and the monorepo copy
  (both close-outs, lines 140 and 198): "`FRAMEWORK-CONTEXT.md > Detected Framework Packages` and docs" becomes
  "`FRAMEWORK-CONTEXT.md` and docs".
- `src/stacks/{dotnet,angular,monorepo}/snippets/docs/playbook.md/playbook-cache-stable-volatile`, item 2: replace the
  sentence about the auto-populated table with "It holds no package versions, so a dependency bump does not change it."
- `src/core/docs/upgrade-checklist.md`, the "old seeded file you edited" item: add "the two lines at the top of
  `FRAMEWORK-CONTEXT.md` that named the package table" to the list of lines an update rewrites, and one sentence that a
  team's own `## Detected Framework Packages` section is left as it is and can be deleted.
- Documentary eval cases, `rubric` only:
  - `angular-002` in `src/stacks/{angular,monorepo}/files/tests/evals/cases.yaml`: "in this repo's package.json or in
    FRAMEWORK-CONTEXT.md > Detected Framework Packages" becomes "in this repo's package.json or its lockfile".
  - `dotnet-002` in `src/stacks/{dotnet,monorepo}/files/tests/evals/cases.yaml`: "in the repo's csproj or in known
    framework packages" becomes "in the repo's csproj or Directory.Packages.props".

### 6. Health check

`src/core/scripts/docs-sync-check.ps1`, check 4b: keep the presence check and the read (a locked file stays
`CANT-VERIFY`); delete only the `DETECTED_FRAMEWORK_PACKAGES_PENDING` failure; the OK line becomes
"FRAMEWORK-CONTEXT.md present and readable." The hazard check already fails a file `/bootstrap` has not finished
(`KNOWN_HAZARD_AREAS_PENDING`).

### 7. Update path for existing installs (retirement ledger)

Same change in `src/core/framework-retirements.json` and `meta/framework-retirements-baseline.json`; the build carries it
to the three dists.

- `superseded-seed-files`, `FRAMEWORK-CONTEXT.md`: add the `Get-LfSha256` digest of each new composed template (the build
  prints the missing ones as `add <digest>`): 3 new digests, so an unedited old template is replaced whole and the new
  one is listed.
- `superseded-seed-lines`, file `FRAMEWORK-CONTEXT.md`, place `""`, `hanging-line-guard: false`,
  `needs-instructions-in-agents: false`, about "the package-version table FRAMEWORK-CONTEXT.md no longer keeps". A scan of
  every release tag from `v0.26.0` to `v1.1.0` (2026-12-31) found:
  - **9** released wordings of the **Maintenance** line, 3 per stack, none shared between stacks: one entry each, with
    its own stack's new line as the replacement;
  - **1** wording of the **Versioning caveat** line, the same in all three stacks: one entry, with the stack-neutral line
    from change 2.
  No replacement may itself be a listed digest (the reader refuses that).
- No entry touches the `## Detected Framework Packages` section of a bootstrapped file: its rows are the team's text,
  not a released one.

### 8. Tests

| File | Change | Red first? |
|---|---|---|
| `.claude/hooks/tests/DocsSyncCheck.Tests.ps1` | New case: a bootstrapped fixture whose `FRAMEWORK-CONTEXT.md` still carries `DETECTED_FRAMEWORK_PACKAGES_PENDING` passes check 4b. Update any case that asserts the old 4b message. | Yes: fails on today's script. |
| `.claude/hooks/tests/UpdateDelivery*.Tests.ps1` (the file holding the seed-line cases) | New case: updating an install whose edited `FRAMEWORK-CONTEXT.md` has the 1.1.0 header lines and a filled `## Detected Framework Packages` table rewrites both lines, keeps the table byte for byte, and prints the `NOTICE:` line. | Yes: fails before the ledger entries exist. |
| `.claude/hooks/tests/B215OwnershipBoundary.Tests.ps1` | Add two `FRAMEWORK-CONTEXT.md` slots to `$slots` in the old-seed-lines test (place `''`, openings `^> \*\*Maintenance\*\*: ` and `^> \*\*Versioning caveat\*\*: `), so the test checks across every release tag that each old wording is listed. Counts: seed-only lines 34 → 44; seed-file texts 100 → 103. | Goes red by itself on the changed templates. |
| `.claude/hooks/tests/DocClaims.Tests.ps1` | Delete the registry row for `"Detected Framework Packages" is also refreshed by /docs-sync`. | Goes red by itself (claim no longer found). |

Capture each red line with `.claude/scripts/assert-red-first.ps1` for the `Red-first:` trailers.

### 9. Changelogs and records

- `src/stacks/{dotnet,angular,monorepo}/files/CHANGELOG.md`, under `## 1.1.1 — Unreleased`, in the consumer's voice and
  with no internal ids:
  > **`FRAMEWORK-CONTEXT.md` no longer keeps a list of package versions.** Your manifests (`*.csproj`,
  > `Directory.Packages.props`, `package.json` and its lockfile) already hold them, and nothing kept the copy current when
  > a package was updated, so the agent could check an API against an old version. The agent now reads the pinned
  > version from the manifest; `/bootstrap` and `/docs-sync` no longer write or refresh `Detected Framework Packages`,
  > and the health check no longer asks for it. An update rewords the two framework lines at the top of the file that
  > mentioned it, where you have not changed them. If your file still has a `## Detected Framework Packages` section,
  > delete it: nothing reads it now. `Shared Libraries` stays.
- Root `CHANGELOG.md`: one entry under `## 1.1.1 — Unreleased` with tier, files and the two `Red-first:` lines.
- `meta/workspace-decisions.md`: WSD-170, at most ten lines: package versions are read from manifests, the table is
  retired, team tables are left in place, `Latest version` in `Shared Libraries` is kept, shipped unmeasured; Reopen on a
  field report or eval showing agents using an API the pinned version lacks, or a team asking for the table back.
  One line in `meta/decisions-index.md`.
- No backlog entry.

## Order of work

1. Write changes 1-6 in `src/`.
2. Run the build for each dist; it refuses the new templates and prints their digests. Make the ledger changes (7) in
   both ledgers.
3. Write the two new test cases against the unfixed tree first and record their red lines; then make them pass.
   Update the ownership and registry tests.
4. Verification (below), then the step-4 attack, then commit.

## Verification

Run from `ai-tech-lead/`, quoting each command and its result line:

```powershell
foreach ($d in 'dotnet','angular','monorepo') { pwsh -NoProfile -File scripts/build.ps1 $d; "build $d exit $LASTEXITCODE" }
foreach ($d in 'dotnet','angular','monorepo') { pwsh -NoProfile -File scripts/validate-dist.ps1 $d; "validate $d exit $LASTEXITCODE" }
pwsh -NoProfile -File scripts/context-footprint.ps1 -Check   # a smaller baseline: review, then -Update
foreach ($f in 'DocsSyncCheck','UpdateDelivery','UpdateDelivery4','B215OwnershipBoundary','DocClaims','Composer','RootInstallerWarehouse') {
  pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File "$f.Tests.ps1" }
foreach ($f in 'DocTruth','RepositoryPrivacy','BacklogHygiene') {
  pwsh -NoProfile -File .claude/hooks/tests/Invoke-HookTests.ps1 -File "$f.Tests.ps1" }
```

- One CP437 leg for `DocsSyncCheck.Tests.ps1`, per `DEVELOPING.md`.
- `RepositoryPrivacy.Tests.ps1` already has one red case on this machine before any change (2026-12-31: "Claude canaries
  honour -TimeoutSeconds against a hung CLI and report could-not-examine", the control arm reported INVALID). It does not
  read the files this plan changes. Before committing, either get it green or show it red on the unchanged tree and say
  so in the commit body; never pass over it.
- Brownfield smoke, by hand: install the `v1.1.0` dotnet dist into a temp directory, replace its `FRAMEWORK-CONTEXT.md`
  with `meta/eval-fixtures/b406-orders/files/FRAMEWORK-CONTEXT.md` and commit, update with the new dist. Expect the two
  header lines rewritten, the table unchanged, one `NOTICE:` line, and `docs-sync-check` green. Greenfield: a fresh
  install has no package section and `docs-sync-check` fails only on `BOOTSTRAP_PENDING`.
- `git grep -n "Detected Framework Packages" -- dist src ':!*CHANGELOG.md'` returns only the `upgrade-checklist.md`
  sentence and the `/bootstrap` clean-up sentence (each in source and in the three dists).

## Step-4 attack (fresh session, one round of about 30 minutes)

Brief: attack the ledger diff and the update path. Questions to try: can an update remove or change a team's table rows
or any line a team edited; can the whole-file replacement fire on a bootstrapped file; can a stack get another stack's
Maintenance line; can a seed-line replacement collide with a listed digest; does a template edited but not bootstrapped
end in a state `docs-sync-check` or `/bootstrap` cannot finish. A second round only if the first finds a defect.

## Commit

One guarded commit, this plan included.

- Subject: `guarded: read package versions from manifests, retire version table`
- Body (at most six lines): what changed; observed harm (none reported; the rule read a copy no updater maintains, and
  2 of 5 bootstrapped fixtures copied vendor packages into it); smaller fix rejected (rule wording only, which leaves
  `/bootstrap` writing a table nothing reads); what could be lost (nothing of a team's: the update leaves their table and
  rewrites only exact released lines). Cost-benefit line (ships unmeasured: no live eval covers Rule #2). `Red-first:`
  trailers, and the attack's executed finding.
- Push with `.claude/scripts/push-and-check.ps1`. Release with the weekly batch as part of 1.1.1.
