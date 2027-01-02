# ai-tech-lead — Changelog

> **This is the *maintainer's* changelog — the engineering log for the authoring repo.** It may
> reference tracking ids, decisions (`WSD-nnn`), and internal tooling. The **consumer-facing**
> release notes are the ones that ship inside each dist (`dist/*/CHANGELOG.md`, authored at
> `src/stacks/*/files/CHANGELOG.md`); those are written in the consumer's voice and are gated by
> `no-meta-leak` [#6]. Do not blur the two.
>
> This file starts at the merge (v0.26.0). Earlier framework history — everything before
> `ai-tech-lead-dotnet` and `ai-tech-lead-angular` combined into this repo — lives in the two
> preserved legacy changelogs: [`meta/changelogs/legacy-dotnet.md`](meta/changelogs/legacy-dotnet.md)
> and [`meta/changelogs/legacy-angular.md`](meta/changelogs/legacy-angular.md).

## 1.1.1 — Unreleased

- **Point plan reminders to Agentic Workflow §2 instead of repeating partial plan-contents lists (guarded, text only; `B-611` done).** Trims the three drifted partial enumerations in `route-prompt.ps1` (`$railsPlanGate`, `$railsFeature`) and `feature.md` (Step 1) to point directly to Agentic Workflow §2 so local prompt reminders stay aligned with `Intent:`, `Done when:`, and `Review:` requirements and cannot drift again, while preserving the separate-debt reminder and every pinned phrase in `RoutePrompt.Tests.ps1` (`Plan gate`, `ASK FIRST`, `at most five`, `marked unverified`, Copilot text go-ahead, one-line exit, `Design check first`, `never add a harness incidentally`). Refreshes `meta/rail-sync.json` for the trimmed `Feature` rail. No new exact-string regex pins were added (text-only message trim). The §2 structural rewrite stays unshipped under `WSD-139` (reopen trigger: MAI 2 plan-structure harm in `B-593`'s 6-plan check or a field report).

- **Broaden `test-critic` and `/test` beyond unit tests, add contract-pinning handoff, stop Copilot double-read, and bring Angular `lean-test` #12 into parity (guarded, text only; `B-613` done).** Adds `### Contract lines pinned` to `test-critic.md` (all 3 stacks) and clarifies in `review.md` Step 3 (`Contract conformance`) that parent owns unpinned contract lines / untested risky production changes when `test-critic` reports no verification files in scope. Broadens `test-critic` file matching (all 3 stacks) to cover evidenced E2E (Playwright/Cypress), SQL/warehouse (tSQLt/dbt/SQL validation), and checked-in expected-output/contract test files. Instructs `src/core/.github/agents/test-critic.agent.md` (Copilot only) to skip Step 1's disk read of `.github/instructions/framework-rules.instructions.md` when `Verification Rules` and `Test leanness` are already loaded via `include-custom-instructions: true` (keeping Claude Code's Step 1 intact). Extends on-demand `/test` (`test.md` ×3) with start-up, expected-output/contract, and evidenced-E2E levels without scaffolding a harness unasked. Ports `B-544` anti-trivial-test parity to Angular `lean-test` #12 (`Option 1`). `before-t1`/`before-t2-r2` Copilot CLI `1.0.129` / `mai-code-2` measurements (`meta/eval-results.md`, `46.34` AI credits across 4 runs including `11.22` cr timed-out `before-t2`) passed Q1 (`2/2`) and Q2 (`2/2`), so conditional `test-critic` checklist items were not added (`WSD-139`); `Missing paths`, `Financial-domain gap`, and `code-hygiene` Bloat #6 stay intact. `after-smoke` (`14.03` cr) confirmed `### Contract lines pinned` output and `0` duplicate disk reads of `framework-rules.instructions.md` inside `test-critic` (down from `1` in all 3 `before` runs) with no Q1/Q2 regression. Deterministic E2E/SQL/contract/Angular Option 1 edits ship unmeasured.

- **Slim always-loaded instructions with lossless multi-host rules and verify `1.0.3`–`1.1.1` on Copilot CLI / MAI 2 (guarded step-4; `B-530`, `B-544`, `B-598`, `B-600`, `B-603`, `B-604`, `B-608`, `B-609`, `B-610` done/closed; `B-589` stays open).** Trims `framework-rules.instructions.md`, `AGENTS.md`, command/skill/agent descriptions, and `route-prompt.ps1` rails across all three stacks (`.NET static.claude` `38,027 → 32,455` / `−14.7%`, `static.copilot` `28,527 → 25,069`, `prompt.max` `4,297 → 3,796`; Angular `36,190 → 30,656`; Monorepo `41,103 → 35,207`) while preserving lossless multi-host §2 go-ahead (`WSD-134`/`136`/`159`/`162`), `AGENTS.md` Claude Code bridge pointer + `Architecture Decisions` comment + read-only `Common Tasks` gate, verbatim `Scoped repository knowledge` (`SessionStartWiki`), and `WSD-133`/`DocClaims` safety wording. Adds atomic contiguous paragraph-run and bare-`>` blockquote cleanup in `install.ps1` (`Get-SeedLineCleanup`) plus updated `framework-retirements.json` / baseline (`hanging-line-guard: true` on `**Registers**:` and `> **Per-developer...**`) and re-cuts `meta/eval-fixtures/target-patches/b416-unanswered.patch`. Step-4 Round 1 caught 3 brownfield `AGENTS.md` defects; fixed and Round 2 returned `PASS`. Red-first: `DocClaims.Tests.ps1::verification discovery excludes framework-owned and retired command evidence` and `DocClaims.Tests.ps1::pre-plan skills inspect and prepare without persistent writes before approval`. Verified on GitHub Copilot CLI `1.0.129` / `mai-code-2` across 23 automated runs (`203.67` AI credits of `850` cap) and 1 live interactive session (`5949d20b`, `0` outside-repo agent-definition prompts; `meta/eval-results.md`), closing 9 `WSD-147`/narrowed items and keeping `B-589` open (`2/4` explicit `mai-code-2-flash`, `0` invalid aliases).

- **Trim redundant questionnaire and checkboxes from `.github/PULL_REQUEST_TEMPLATE.md` and stop `template-checks.ps1` asking for retired `CLAUDE.md` (ordinary, `PULL_REQUEST_TEMPLATE.md`, `docs/playbook.md`, `scripts/template-checks.ps1`, `ScriptBehavior.Tests.ps1`; `B-600`).** Drops the 4-bullet `## Design rationale` questionnaire and 3-checkbox `## Boy Scout` block from `PULL_REQUEST_TEMPLATE.md` (pointing `## Summary`'s comment at the existing `Design choice:` line when options were weighed, and syncing `docs/playbook.md`), and updates `scripts/template-checks.ps1` to report missing or incomplete `.claude/rules/framework.md` rather than `"CLAUDE.md is missing"` when neither bridge nor legacy stub delivers `AGENTS.md`. Red-first: `ScriptBehavior.Tests.ps1::template-checks fails naming .claude/rules/framework.md (not CLAUDE.md is missing) when CLAUDE.md is absent and the bridge is incomplete or missing`.

- **Read package versions from manifests and retire `FRAMEWORK-CONTEXT.md > Detected Framework Packages` (guarded step-4; `WSD-170`).** Widens Verification Rule #2 (all three stacks) to verify any referenced package API against `*.csproj`, `Directory.Packages.props`, `package.json` and its lockfile; removes `## Detected Framework Packages` from `FRAMEWORK-CONTEXT.md` ×3, step `3d` from `bootstrap.md` ×3 (moving org-only library identification with no version into `3d-ter`, plus one cleanup sentence for leftover pending sections), package diffs from `/docs-sync`, the `DETECTED_FRAMEWORK_PACKAGES_PENDING` failure from `docs-sync-check.ps1`, and updates `dependency-audit`, `playbook`, `upgrade-checklist`, and documentary `cases.yaml` (`angular-002`, `dotnet-002`). Adds 3 new seed-file digests (`100→103`) and 10 historical header-line rewrites (`9` `Maintenance` + `1` `Versioning caveat`, `34→44` seed-only lines) to `framework-retirements.json` and `meta/framework-retirements-baseline.json`, leaving existing team tables byte for byte untouched. Ships unmeasured (no live eval covers Rule #2). Step-4 fresh-session attack: `PASS` (no defect found across `ATK1`–`ATK5`). Red-first: `DocsSyncCheck.Tests.ps1::FRAMEWORK-CONTEXT.md with leftover DETECTED_FRAMEWORK_PACKAGES_PENDING passes check 4b`; `UpdateDelivery4.Tests.ps1::old seed lines: FRAMEWORK-CONTEXT.md from v1.1.0 with a filled package table rewrites both header lines and keeps the table byte for byte`.

## 1.1.0 — 2026-12-24

- **Document `1.x` version-bump rules (`WSD-168`) and promote unreleased cycle from `1.0.5` to `1.1.0` (guarded, label-only; `docs/reference.md`, `DEVELOPING.md`, `framework-retirements.json`, `install.ps1`).** Defines `MAJOR` (`WSD-145` promises 1–3), `MINOR` (adds/retires a hook, agent, command, or skill, changes a default workflow, adds a consumer-facing switch/check, or raises a host floor), `PATCH` (fixes/hardening/tuning), and unreleased stamp promotion rules. Promotes all unreleased `1.0.5` stamps (`CHANGELOG.md` ×4, 9 `retired-in` entries, 3 `$script:SjReleaseSets` rows, and `enforcement-surfaces.md`) to `1.1.0`; no release cut yet.

- **Retire `boy-scout-check.ps1` and the Copilot next-prompt queue (guarded step-4; `WSD-166`, supersedes `WSD-024`/`WSD-119`).** Deletes `boy-scout-check.ps1` from all three stacks, removes `Stop` (`settings.json`) and `agentStop` (`hooks.json`) registrations, drops the `boy-scout-queue` drain from `route-prompt.ps1`, retires `.claude/hooks/boy-scout-check.ps1` in `framework-retirements.json` + baseline (35 historical LF SHA-256 digests across `git log --all`), adds `1.1.0` `settings.json` rows to `$script:SjReleaseSets` (keeping old commands in `$script:SjFrameworkCommands` so updates strip framework `Stop` hooks while preserving consumer `Stop` hooks), and updates `template-checks.ps1`, `validate-dist.ps1` (5/5 = 10 handlers), docs, briefings, and tests. Red-first: `RoutePrompt.Tests.ps1::route-prompt.ps1 Copilot ignores any leftover boy-scout-queue file and leaves it untouched`.

- **Stop telling consumer CI reviewers to skip `CHANGELOG.md` (ordinary, `src/stacks/*/files/docs/ci-integration.md`).** `install.ps1` has excluded `CHANGELOG.md` since `v0.20.0`, so any `CHANGELOG.md` in a consumer repository is the team's own changelog rather than a framework file; removing it from the skip list in all three stacks stops misleading CI reviewers.

- **Default 1-agent `done-check` review on planned changes (guarded; `B-598`, `WSD-165`).** Ports `done-check.md`, repo-root-anchored `done-check.agent.md`, and `done-check/SKILL.md` from `b598-b600-candidate` (`e5109ada`), merges `framework-rules.instructions.md` (preserving `B-604` `Intent:`, `B-609` per-slice `/design`, and `B-600` stricter evidence wording), adds `## Checks` to `PULL_REQUEST_TEMPLATE.md`, extends `route-prompt.ps1` approval matching for review/no-review phrases, and updates `getting-started.md`, `playbook.md`, `reference.md`, and contract tests. Full `/review` stays unchanged. Live Copilot verification stays open under `WSD-147` (zero Claude/Copilot quota; `WSD-165` waives `WSD-162` hold). Red first: `RoutePrompt.Tests.ps1::approval reply with review or no review clears routed intent`.

- **Consolidate 4 `/review` hygiene/architecture agents into self-contained `code-hygiene` and add cross-family fast-tier model routing (guarded step-4; `B-610`, `B-589`, `WSD-165`).** Retires `.claude/agents/{bloat-radar,convention-check,debt-radar,solid-check}.md` and their `.github/agents/*.agent.md` wrappers (8 paths, `retired-in: "1.1.0"` in `framework-retirements.json` + `meta/framework-retirements-baseline.json` with all historical digests from `v0.26.0`..`HEAD`) into one self-contained build-time-composed `code-hygiene` reviewer (embedded SOLID/bloat checklists, repo-root-anchored Copilot wrapper, single bundle read, zero duplicate rows). Updates `/review` (2 core reviewers `code-hygiene` + `test-critic` + conditional `security-auditor`), `/bootstrap` ×3 (`Worker model.` cross-family `*flash*`/`*mini*` hint with `inherit` fallback, `B-589`), `security-auditor.md` ×3, `test-critic.md` ×3, `enforce-architecture` ×3, docs, briefings, and contract tests. Live Copilot/MAI-2 verification stays open under `WSD-147` (zero Claude/Copilot quota). Red first: `SecurityReviewContract.Tests.ps1::review dispatches consolidated code-hygiene with repo-root Copilot wrapper and cross-family fast-tier rule`.

- **Restore `0.76.0` minimum plain-update floor in `install.ps1` (guarded step-4; `B-596` done).** Decouples `$plainUpdateFloor = '0.76.0'` from `$ledgerFloor` so the `0.52.1` eval-runner retirement entries stay in `framework-retirements.json` for `-Reinstall` without letting `0.52.1`–`0.75.x` installs take a plain update (`WSD-145`). Red first: `InstallerContract.Tests.ps1::plain update from 0.70.0 is refused with exit 4 and directs to -Reinstall (B-596)`.

- **Opt-in `-FailOnAgentsBudget` 16 KB check for `/adopt` (guarded; `B-556`).** `docs-sync-check.ps1` adds `-FailOnAgentsBudget` (default invocation stays advisory for consumer CI) to fail exit 1 over 16,000 bytes naming the top 3 largest `##` sections; `/adopt` runs it first and surfaces an end-of-run decision item if `AGENTS.md` stays over budget after trimming. Live Copilot adoption measurement remains open with `B-555` under `WSD-147`. Red first: `DocsSyncCheck.Tests.ps1::FailOnAgentsBudget fails over 16000 bytes and names largest sections`.

- **`/rebootstrap` preserves known-wrong unapplied claims instead of returning `RESULT stop` (guarded; `B-607` done).** `bootstrap-baseline.ps1 -Mode Record` now accepts an optional `"wrong"` array (12-char claim ID or unambiguous exact statement) and emits a schema-2 wide evidence row with sentinel blob `wrong` (skipped by `Get-Moves`/`Get-Followed` so it never pollutes move tracking); `Impact` reports `CLAIM recheck-found-wrong` instead of `RESULT stop` across intermediate carried records until re-confirmed in `claims` or edited in `AGENTS.md`. Older schema-2 readers treat it as `changed-evidence` without failing closed. Updated Pre-step, §3d (keeping pinned `DocClaims.Tests.ps1` phrases), and Phase 4 report in all three `rebootstrap.md` files. Red first: `BootstrapBaseline.Tests.ps1` (`universal` + `absence` claims).

- **Keep functional PRs free of unrelated Boy Scout cleanup, add multi-feature strategic tech-debt design with per-slice specs, and cut low-value .NET tests (guarded; `B-544`, `B-608`, `B-609`).** `route-prompt.ps1` now puts `design` (including `$designAsk -and -not $hasImperative`) ahead of `debt` so design prompts and design questions mentioning tech debt reach `design` instead of `debt` or `(none)`, and updates `$railsFix`/`$railsFeature`/`$railsTest`/`$railsDesign`/`$railsDebt`. `boy-scout-check.ps1` (all three stacks) replaces imperative inline delete/replace text with non-imperative deferred-candidate phrasing routing to `/refactor` or a stacked cleanup branch after the base commit, and aligns `monorepo`'s `.subscribe()` finding with `angular`. `/feature`, `/fix`, and `/debt` (plus Copilot `.agents/skills/` wrappers, `feature.md` Trojan Horse rule, `convention-check`, `review.md`, `PULL_REQUEST_TEMPLATE.md`, `TECH_DEBT.md`, `docs/playbook.md`, and `cases.yaml`) keep base diffs focused on core behaviour and list up to 5 Boy Scout candidates at wrap-up for a stacked `<branch>-boy-scout` PR only after confirming a clean, committed non-default branch (`/refactor` keeps inline Boy Scout). `src/core/AGENTS.md` rewords the two `## Boy Scout Rule` scope/subheading lines and `framework-retirements.json` + `meta/framework-retirements-baseline.json` map the old digests in `boy-scout-lines` (5→7). `/design`, `design/SKILL.md`, `framework-rules.instructions.md`, and `specs/README.md` inspect `Known Hazard Areas` and `TECH_DEBT.md`, weigh tactical delivery vs. an enabling `Slice 0` debt cut on multi-feature work (no speculative abstractions), and persist one spec per PR slice picked up by `/debt`, `/refactor`, and `/feature`. `.NET`/`monorepo` `feature.md/subtasks`, `docs/defaults.md` (replacing `unit-dense`, added to `superseded-seed-lines` 41→42), `lean-test`, `test.md`, `add-tests/SKILL.md`, `test-critic.md` (all stacks), `review.md`, and `bloat-radar.md` §6 (newly added diff tests only) eliminate data-carrier/1:1-mapper/duplicate-branch/pass-through test prompts without touching pre-existing tests. `TECH_DEBT.md` digests added to `superseded-seed-files`. Always-loaded footprint shrank (`dotnet` 38476/40000 -39, `angular` 36649/40000 -2, `monorepo` 41576/48000 -114). Verified on `Gemini Helium (High)` before/after `.NET 10` fixtures (`before-feature` applied all 3 Boy Scout baits + bundled `DEBT-001`; `after-feature` left all 3 baits + `DEBT-001` untouched, `+21/-0` on `OrderService.cs`, 3 integration tests; `before-design` folded `DEBT-001` into Feature 1; `after-design` created 4 per-PR-slice specs led by `order-lifecycle-0-debt-cut.md`; live `install.ps1` update upgraded `unit-dense` and both Boy Scout lines). Step-4 fresh-session attack round 1 caught 2 defects (`route-prompt` `designAsk`+`debt` dropping to `(none)`, `monorepo` `.subscribe()` wording drift); both fixed and round 2 returned `PASS (no defects found)`. Live Copilot/MAI-2 compliance remains open under `WSD-147` (zero Claude/Copilot quota 2026-12-23).

- **A missing or unreadable required health input can no longer hide behind a passing or misclassified result (guarded, `docs-sync-check.ps1`, `docs/reference.md`, `docs/ci-integration.md`).** The template, wiki and hazard checkers are required as files. A missing checker, an unreadable top-level required input (`AGENTS.md`, `FRAMEWORK-CONTEXT.md`), or a nonzero child exit without a `FAIL:` line is `CANT-VERIFY` with exit 2 without aborting later checks; an unreadable `README.md` stays advisory. A `FAIL:` line is a demonstrated finding and exits 1 (including template-checks exit 3), and a demonstrated finding takes precedence when another check is unreadable. Each required child makes one existence/launch decision, so a checker disappearing before its turn is `CANT-VERIFY` rather than skipped; available required children still run when another is missing. Template and consumer modes share FAIL-first classification, and inherited native-command error promotion cannot abort later checks. The warehouse check stays advisory and the template repository still runs only its deterministic branch. `docs/ci-integration.md` now matches exits `0`/`1`/`2`. Red-first: removing each required checker exited 0 with the final pass line before the fix; review attacks also reproduced a locked wiki read misreported as a content finding and early preflight hiding an independent finding. Further review reproduced a disappearing-checker pass, template classification mismatch, and same-session native-error abort; the new cases failed on that tree and pass after this correction. Same-session review also found advisory warehouse statuses and launch failures leaking through the caller; explicit success exit and launch handling now pin them. A follow-up review reproduced locked `AGENTS.md`, `FRAMEWORK-CONTEXT.md`, and `README.md` aborting with exit 1 instead of classifying `CANT-VERIFY` or staying advisory; the new case failed on the unfixed tree and passes after this fix. The context-footprint counting fixture sizes itself to measured headroom after the old 2000-byte fixture failed against 1485 bytes available; it passes 11/11 without waiving the ceiling.
- **Security verdicts now cover every finding and auditor failure (guarded, all three stacks' `security-gate.md` and Copilot security skill).** The ordered policy makes any medium finding without both the developer or authorised owner's explicit acceptance and an accepted-risk rationale `REQUEST CHANGES` regardless of blast radius; an auditor/agent rationale is only a recommendation, accepted risk never overrides critical/high, and auditor error, timeout, non-return or unusable output is terminal `CANNOT EXAMINE` with no register write. Step 1 explicitly preserves the auditor's `No files in scope.` reply when no profile files apply. Copilot invokes the auditor sequentially instead of substituting a direct checklist. Static contracts failed on all three unfixed dists; no live agent run is claimed. Line-local mutation controls now pin the operative critical/high rules and their ordering; full-suite removal of either rule on the .NET dist fails the new contract case with 18 passed and 1 failed.
- **Pre-plan skill invocation now permits inspection and preparation only (guarded, core `AGENTS.md`, framework rules, `create-adr`, `remember-for-team`; text only).** Persistent writes, including documentation and repository knowledge, wait for the applicable approval; every write step in a skill waits explicitly, ADR and wiki preparation stays in chat until then, and a workflow's own explicit approval rule is preserved. The static contract failed on the unfixed dist; actual agent compliance is unmeasured.
- **`/rebootstrap` Phase 3d now repeats the unsupported-convention exception (guarded, all three stacks' `rebootstrap.md`; text only).** A rewritten or added convention the code does not follow gets no claim and is reported as `UNCLAIMED`; every other claim needs current evidence, and an unlisted claim keeps its previous evidence. The static contract failed on the unfixed dist; no live rebootstrap is claimed. B-607 files a separate fresh-session static attack where a hash-unchanged wrong claim can still reach `RESULT stop`; it was not executed and is not fixed here.

## 1.0.4 — 2026-12-18

- **The .NET `/bootstrap` keeps a debt-rated pattern out of the conventions, and `/rebootstrap` says which lines get no claim (guarded, the dotnet `bootstrap.md`, `rebootstrap.md` of all three stacks; text only; B-606 done).** The .NET Conventions bullet gets the two sentences the angular and monorepo files carry; the .NET defaults state no rule on what a construct is for, so no third sentence and no construct check. The stop-path record was dry-run on the shipped `bootstrap-baseline.ps1` in a throwaway repository (maintainer, in chat 2026-12-17: "Test, then fix"): a rewritten line recorded with no claim is `UNCLAIMED` and the next Impact says `RESULT stop`, as does a line kept as deliberate with its decision added; but a claim listed for the rewritten line with no evidence is refused (exit 1), and one listed with the old line's evidence file is accepted, a false record. The `Conventions re-check` now says to list no claim for a line it rewrote or added. Wording from a Fable 5.2 review.

- **`/rebootstrap` re-checks the existing conventions on every run, not only a full one (guarded, `rebootstrap.md` of all three stacks; text only).** The maintainer reported (in chat 2026-12-17) that teams mostly run incremental rebootstraps, so the note asking for `/rebootstrap full` once would reach few: an incremental run re-checks only edited lines and claims whose evidence changed, and `RESULT stop` stops at once. A new `Conventions re-check` reads each `Conventions` line against the active `TECH_DEBT.md` items and the `docs/defaults.md` purpose rules on every run, `RESULT stop` included, reading no source; a line that states the target and cites its item, one recorded as deliberate, or a dismissed proposal is not a finding. Under `RESULT stop` a written correction runs 3d and the completion gate before the STOP, as the start-up test question already does. The changelog's must-do is gone. Shaped by a Fable 5.2 review. Limits: a repository bootstrapped before 1.0.4 has no debt item for effect or pipe misuse, so only the Angular purpose rules fire there; the .NET defaults state no purpose rule. Not measured, and how 3d records a rewritten line with no code evidence yet was not dry-run.

- **`/rebootstrap` re-checks the conventions a repository already has, and keeps a sound rule the code drifted from (guarded, `rebootstrap.md` of all three stacks; text only).** Follow-up to the entry below: the maintainer asked (in chat 2026-12-17) why an update does not correct repositories bootstrapped earlier. It cannot: the retirement list rewrites only `Conventions` text the framework itself wrote, matched byte for byte (WSD-161), and a line describing a project's misuse is written per project. `/rebootstrap`'s Phase 2 now proposes the target pattern for a documented rule that records debt or contradicts a defaults purpose rule, keeps a sound rule the code drifted from and reports the drift as debt (it used to propose removing it), and records a correction the developer turns down as an architecture decision so it is not proposed again; its Angular component pass checks effect and pipe purpose. The stack changelogs asked a team bootstrapped before 1.0.4 to run `/rebootstrap full` once (superseded by the entry above). Shaped and attacked by a Fable 5.2 review; not measured. Held: an always-loaded effect and pipe line, until a field report shows teams do not rebootstrap.

- **`/bootstrap` no longer records a misused pattern as a convention, and the Angular defaults say what a pipe is for (guarded, `bootstrap.md` and `rebootstrap.md` of the angular and monorepo stacks, their `docs/defaults.md`; text only).** Field report #24 (the maintainer, in chat 2026-12-17): in recent pull requests Copilot used `effect()` and pipes wherever they worked, without regard to what each is for. `/bootstrap` told the agent to record observed reality as `Conventions`, which replace the defaults once written, and kept a debt-rated pattern out only of project skills; its component pass never looked at effect or pipe use; and no file said what a pipe is for. A debt-rated pattern now becomes its target pattern with a `TECH_DEBT.md` citation unless the developer confirmed it as deliberate in Phase 2b; the component pass checks effect and pipe purpose; a construct the code uses keeps the defaults' rule on its purpose; `/rebootstrap` proposes no debt as a new convention. Fix shaped with a Fable 5.2 review. Not measured. The standalone .NET bootstrap has the same hole (B-606); repositories bootstrapped earlier keep their lines (in the stack changelogs).

## 1.0.3 — 2026-12-17

- **Angular defaults corrected after an independent review (ordinary, `docs/defaults.md` of the angular and monorepo stacks).** A fresh Fable session reviewed the two Angular commits above against angular.dev at the maintainer's request (2026-12-17) and found two errors and three overstatements, all corrected: `form.reset()` resets a control to its initial value only when it is non-nullable, otherwise to `null` (it said "initial values"); `NgOptimizedImage` does not apply to inline base64 images (it read as a ban on them); an effect that sets another signal is discouraged, not forbidden; the zoneless forms sentence now names template bindings that read form state, since values typed into fields still render; and named-field effects are no longer a default for every team, since Angular's guide shows only constructor effects (either placement, following the team's convention). The header now names the docs version it was checked against (v22.3.4), so B-605's re-check shows when it is due. Kept against the review: the style list stays inline rather than as a link to Angular's file, which an agent would not fetch.
- **A planned change says why it is made, and its commit and pull request open with that and the evidence for each completion line (ordinary, the rules file, the pull-request template, `review.md`, two docs; text only).** Field report #23 (the maintainer, 2026-12-16): an agent using the framework opened a pull request on Bitbucket and its reviewer could not tell why the change was made. The only request for a why was a comment in GitHub's template. The agent's first reply now opens with an `Intent:` line worked out from the developer's words, suggests one when they gave no reason, and has the go-ahead confirm it with the plan (maintainer, in chat 2026-12-17: "why dont we also confirm the intent?", "the llm prompting them with something could be a win, because they'd correct it"); it goes into the commit body because Bitbucket fills an empty description from the commit messages (B-604, with B-600's evidence sentence split from `b598-b600-candidate` so it does not wait for the default review). Five readings, 74 Sonnet sessions on Claude Code, 29.92 USD (`meta/eval-results.md`); not read on Copilot, MAI 2 or Bitbucket (WSD-164).
- **Angular defaults checked against Angular's own v22 guidance (ordinary, `docs/defaults.md` of the angular and monorepo stacks; B-605 filed).** After the effect and form rules above, the maintainer asked what else was missing (in chat 2026-12-17). Read the same day on angular.dev (v22.3.4): the best-practices file for AI agents, the style guide, and the signals, effect, linkedSignal, zoneless, reactive-forms and `FormGroup`, resource and `httpResource`, `toSignal`, route-guard and control-flow pages; the maintainer chose the correctness rules, the Signal Forms fix and the style list ("Style list too"). Added: `linkedSignal()` for state that resets with its source, immutable signal updates, zoneless re-rendering (timers and callbacks, reactive forms changed in code), `getRawValue()` beside disabled controls, `resource`/`httpResource` only to load and `hasValue()` before `value()`, functional guards that redirect with a `UrlTree` and are never the only access check, `@for` tracked by a unique id, and Angular's style list for new code (`host: {}`, class/style bindings, no `CommonModule` or `standalone: true`, `protected`/`readonly` members, short lifecycle hooks, handler names, `@Service()` on v22, `NgOptimizedImage`, WCAG AA and AXE). Corrected: the greenfield forms default now picks Signal Forms on v22, where Angular's file prefers them, and reactive forms on v21. Also restored the blank line that `247924cf` dropped before "If no forms approach exists", which ran that heading into the paragraph above. Not taken: the zoneless test advice (`whenStable()` over `detectChanges()`), pending how it sits with existing Karma suites. Ships unmeasured: no eval writes this code; the cost is 2,581 characters (about 645 tokens) more in the on-demand `docs/defaults.md`, with the always-loaded rules unchanged. B-605 files the re-check at each Angular major.
- **Angular defaults: effects as named fields, forms built once and reset in place (ordinary, `docs/defaults.md` of the angular and monorepo stacks).** Field report 2026-12-17: a component built its form inside a constructor `effect()` that read `mode`, the amendments field and `baseline`, called `buildForm()` under `untracked()` and released the returned subscription in `onCleanup`. The team's developer asked for effects as named `private readonly` fields, for the form to be built with the component (`ngOnInit`), for clearing to mean reverting to the saved state or empty values rather than rebuilding, and noted that `onCleanup` is not a place a person would put form cleanup or cancel. The defaults said nothing about `effect()` or where a form is built. Component Design gains three bullets (`effect()` only syncs into a non-signal API; named-field effects in new code, mirroring a file that already uses the constructor; `onCleanup` releases only that run's resources) and Forms gains two lines (build once, in a field initializer or in `ngOnInit` when inputs are needed, never in an effect or subscription; reset, patch and enable or disable the existing form, cancel in the action's handler). Ships unmeasured: no eval writes an Angular form, and a team's bootstrapped `AGENTS.md` Conventions, which govern after `/bootstrap`, are not changed; cost is 1,339 characters (about 335 tokens) in `docs/defaults.md`, which is read on demand; the always-loaded rules are unchanged.
- **On Copilot each reviewer's wrapper names its definition file under the repository root (ordinary, the six `.github/agents/*.agent.md` wrappers; text only).** Seen 2026-12-07 in 3 of 18 live Copilot CLI sessions (B-603): `security-auditor`, told its definition "lives in" a relative link `../../.claude/agents/security-auditor.md`, asked to read a file of that name under the user's home `.claudegents` or under a folder above the repository, and the session waited on a permission prompt nobody answered, for 4.5 to 10 minutes. Each wrapper now says the definition is the file `.claude/agents/<name>.md` under this repository's root, the working directory, never the home folder or a folder above the repository. Unmeasured: the prompt shows only in a live interactive session and the Copilot account's monthly quota is exhausted; the same sentence on the unshipped `done-check` wrapper raised no prompt in the one live session that started it.
- **The framework doctor reports a company policy that switches the repository's Claude Code hooks off (ordinary, `framework-doctor.ps1`).** B-574, read in Anthropic's documents and not run: under the managed settings `allowManagedHooksOnly`, `strictPluginOnlyCustomization` (`true` or naming `hooks`) or `disableAllHooks` none of the six hooks runs, while the doctor reported them wired. A new row reads the documented Windows sources in their documented order (saved online policy, HKLM, the files under Program Files with their drop-ins, HKCU last) and gives `MISSING`, or `CANT-VERIFY` and exit 2 for a source it cannot read; finding nothing is `CANT-VERIFY` at exit 0, never `OK`, since an online policy may not be readable locally. `enforcement-surfaces.md` gains the Claude Code half of its organization-policy section.
- **A new package is planned, looked up and checked before its code can run (guarded, each stack's `dependency-audit` skill; `framework-rules` and `review.md`; text only).** Measured on Claude Code the same day: with the first wording none of 6 plans that named a package had looked it up, with the shipped one (a paragraph of its own in section 1) 11 of 11, and neither wording installed or edited before the go-ahead (`meta/eval-results.md`, new-package rule). The check after the go-ahead, Copilot and npm are unmeasured. From the maintainer's audit walk-through, 2026-12-17, no field report: the only rule on a new package was the skill's "just add it". Section 5 covers the lookup, the go-ahead, the check and what a known problem does; section 2 of the Agentic Workflow asks for the package in the plan; `/review` lists each one. Checked by hand on npm 11.19.0 and .NET SDK 8.0.428 and 10.0.405: `--package-lock-only --ignore-scripts` ran no script and wrote no `node_modules`, and `npm uninstall` with the same flags restored both files exactly; `npm audit` exits 1 for a finding and for an unreachable endpoint alike; and with a package source that supplies no vulnerability data, `dotnet list package --vulnerable` printed "has no vulnerable packages" at exit 0 for `System.Text.Json` 8.0.3, which has two high advisories, so section 1 now calls that scan not checked. A fresh session attacked the first draft by running it; confirmed and fixed: after `dotnet remove` the next `--no-restore` build still imported the removed package until a restore, the add command failed at a root without a project, a recorded scan without `--include-transitive` missed the packages brought along, `NODE_ENV=production` hid development packages from `npm audit`, and prerelease-only packages read as nonexistent.
- **Six skill descriptions are about half as long (guarded, `add-tests`, `add-warehouse-load`, `create-adr`, `dependency-audit`, `enforce-standards`, `perf`; text only).** The .NET text loaded in every session was 540 characters under its 40,000 limit. Now dotnet 37,489, angular 35,625, monorepo 40,664 of 48,000. The instructions inside the skills are unchanged, except that `add-warehouse-load` now holds one safeguard that only its description carried (conflicting evidence stays unresolved); `OperationSkillAuthority.Tests.ps1` caught its loss. Old against new wording on Claude Code, 52 valid runs on the .NET skills: the right skill picked 16 of 26 each way. Those sessions had the descriptions but not the always-loaded rules, so the counts compare the wordings only. `map-warehouse` cut the same way was picked 0 of 4 against 4 of 4, so it keeps its wording. Copilot and the Angular and monorepo wordings are unmeasured. `meta/eval-results.md`, shorter skill descriptions.

## 1.0.2 — 2026-12-06

- **The write guard stops blocking a kept suppression below a string that holds `/*`, and reads a patch's move to a `.ts` or `.js` path with that file's credential forms (guarded, `guard.ps1`).** Found 2026-12-05 by a fresh-session review of the Java edition's 1.0.1 port and confirmed on this guard at `dc4a91fb`: the comparison that lets a write keep an existing suppression read the `/*` of a route string such as `"/actuator/**"` or `'/api/*'` as an open block comment, so the directive below it ran on over the next eight lines and any edit there blocked a write that kept it unchanged (exit 2; with `"/actuator/x"`, exit 0). A `/*` now opens a comment only when the code before it on its line is plain text, closed strings and closed `/* */` comments, with no `//`; only the nearest `/*` is read, and only for a directive whose line ends with no `*/`, so the scan stays one pass (adversarial 2 MB texts measured within twice the old time, most faster). A lone carriage return now ends a line for this comparison, as it does for C# and JavaScript: a fresh-session attack found that the new shortcut let `/* eslint-disable no-console` + CR + `, no-debugger */` through where the old guard blocked it, and the same change takes a 204 KB text of directives split by lone CRs from 13.4 s to 1.1 s. The scan cache's credential key had no TypeScript part, so a patch section moving `notes.txt` to `db.ts` reused the `.txt` result and never read the backtick, union-type and URL forms; the key now carries it. Rejected: requiring the comment to close inside the window (a later `/* note */` within eight lines still blocks).

- **An update names a kept file that still mentions `CLAUDE.md` once none is left (guarded, `install.ps1`).** Field report 2026-12-04: after the update to 1.0.1 a team's `docs/ARCHITECTURE.md` still named `CLAUDE.md` in about seven places, and nothing said so. Confirmed: the old framework description seeded there up to v0.96.1 names it on 10 to 15 lines; an update replaces only a byte-exact released copy, `superseded-seed-lines` has no entry for the file, and `CLAUDE.md` was never a retired name in the stale-reference scan. Every file that scan reads (protected carriers, CI files, `.claude/settings.local.json`), as this run leaves it, gets one MIGRATION line per update when it names `CLAUDE.md` and no `CLAUDE.md` is left once the run is done; `LEARNINGS.md` and `docs/architecture-decisions.md` are history and are not read for it, a retired copilot file the framework wrote is left to its own NOTICE, and a file whose `CLAUDE.md` line this run rewords is not named. A fresh session's first attack round found four message defects ("It was not changed" beside a rewording, missed Markdown forms such as `**CLAUDE.md**` and `../CLAUDE.md`, the framework's copilot file told to edit, a bridge claim where the bridge was blocked), fixed before the push. Rejected: ledger entries that reword the lines (three sit in code fences the rewording never touches, and today's seed has no section for the rest to land in, so they could only be deleted from a team's own document). The 1.0.1 consumer note that a reinstall stops `docs/ARCHITECTURE.md` naming `CLAUDE.md` held only for an unedited copy; the 1.0.2 note says so.

- **The debt instructions work in a register that is still the old table (guarded, `perf` skill and `/rebootstrap` under `src/stacks/*/files/.claude/`; text only).** Field report 2026-12-04: a consumer's `TECH_DEBT.md` is a table with `TD-nn` IDs, while `/debt`, the `perf` skill, `/rebootstrap`, `.claude/workflow.md`, the framework rules and `debt-radar` speak only of `## DEBT-NNN` blocks, so an agent could append a block under the table or find nothing to delete. Confirmed: the seed was that table until B-492 (first in v0.98.5), and an update never rewrites a team's register. Each site now names the table case: delete the row, add a row in its columns with the next unused ID of its scheme, convert only on request; `debt-radar` reads table rows as items, never the `## Dismissed proposals` rows. Rejected: migrating registers in the installer (rewrites a consumer-owned file; a table can hold team columns a block has no slot for).

- **A committed credential on the hazard list also gets a debt-register item (guarded, the three stacks' `bootstrap.md` and `rebootstrap.md`; text only).** Field report 2026-12-05 (the maintainer): committed MongoDB credentials were in `Known Hazard Areas` with no `TECH_DEBT.md` item, so `/debt` and the Trojan Horse groupings never surfaced them. Confirmed in the text: the hazard step writes the row and says of the location "never write it to a file", and the debt step does not mention credentials, so nothing asked for an item and an agent that wrote one had no limit on naming the file and line. The hazard step now also writes one Security item, Severity Critical, under the row's limits (directory only, the kind of credential and the action, never the value, file or line), listed under its feature area, unless the developer answered Not a risk here; a root-level credential, which gets no row, gets the item with `repository root`; `/rebootstrap` proposes a missing item for a row already in the table; both debt steps send a credential to the hazard step. Rejected: pointing `/debt` and `debt-radar` at the hazard table (two more readers to change, and the Trojan Horse section would still not list it). Shipped unmeasured: no agent run has shown the item is written.

- **A wiki entry carries no draft line, and an update rewords the index sentence that promised one (guarded, `framework-retirements.json`, the three stacks' `bootstrap.md` and `rebootstrap.md`, the wiki template and index seed, `remember-for-team`).** Field report 2026-12-05 (the maintainer): an entry's front matter said `status: verified` while its body said `**Draft status:** draft pending PR review`. Confirmed: the two measure different things (the claim was checked against the code; no person approved the entry), both are written by the same run, and nothing removes the body line once the pull request merges. The maintainer chose, in chat, to drop the line as for project skills (B-516) over rewording both labels. Set-up and the skill now write no draft label; the template has no such line; the index seed's second line says new entries are reviewed in their pull request and what `status` means, and a team's index gets that line through one new known-line entry (the line above it is unchanged and both wordings continue it, so no hanging-line guard); `/rebootstrap` offers once to remove the line from a team's existing entries. Left as it is: the `FRAMEWORK-CONTEXT.md` template note that says draft claims remain pending review (a whole-file entry per stack, as B-516 left it), and entries a team already has until `/rebootstrap` runs.

## 1.0.1 — 2026-12-04

- **A reinstall refreshes the old starter text that an update refreshes (guarded, `install.ps1`).** Field report 2026-12-04: after the upgrade removed `CLAUDE.md`, `FRAMEWORK-CONTEXT.md` still named it as the file that wins. Reproduced on one route only, `-Reinstall` from a pre-0.76 install (v0.50.0 and v0.26.0): the run moved `CLAUDE.md` to `docs/pre-adoption/` and left `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md` and `docs/architecture-decisions.md` as the old release wrote them, which the next plain update then replaced. `-Reinstall` now replaces a seeded team file that is still exactly a released text and rewords old seed lines in an edited one, as a plain update does, when its commit holds the file as it is on disk; it saves no copy, so a file that commit does not hold is kept and named on a `CANT-VERIFY:` line. A `CLAUDE.md` the reinstall moves or deletes counts as gone for the two lines that name it. Plain updates from 0.80.0 and 0.99.2 were clean, and the report's other half, `.claude/rules/framework.md` naming `CLAUDE.md`, did not reproduce on any route.

- **Updates clear rules `/bootstrap` copied from old defaults, more old starter text and the old eval runner (guarded, `install.ps1`, `framework-retirements.json`; B-595, WSD-161).** Field report #21 (2026-12-04, the maintainer): a .NET repository installed about 0.25 and updated through 0.95.0 to 1.0.0 still held, under `AGENTS.md > Conventions > ### Dependency Injection`, the old defaults line asking for an interface per injected service, word for word: `/bootstrap` had copied it from that release's `docs/defaults.md`, and WSD-149's clean-up reads only text a release shipped in the instruction file. A `superseded-seed-lines` entry may now carry `copied-from: docs/defaults.md` (`AGENTS.md` only); 41 such rule lines, from the tags from v0.26.0 and the legacy history before them (all but the three Angular command lines), get today's defaults line or are dropped (5), under the hanging-line guard, and the NOTICE names their origin and counts the drops. 21 more old seed lines from v0.26.0 on: placeholders under Codebase Context, Repository Structure and Conventions (the old pre-bootstrap hint comments get today's hint line), the old `add-tests` and `dependency-audit` Common Tasks lines, and the `docs/wiki/INDEX.md` opening line. `tests/evals/run_evals.py` and `requirements.txt`, deleted in 0.52.1 without a ledger entry, are retired (one digest each across 135 released copies): a plain update names each on a CANT-VERIFY line, as deletion needs the previous manifest's authority and no install past 0.52 has it, and `-Reinstall` deletes them. `-Reinstall` now names a kept `.github/copilot-instructions.md` as a plain update does; its sweep never reached the file. Tests: two UpdateDelivery4 cases and the reinstall case; the old-seed-line pin test's floor goes from v0.76.0 to v0.26.0 and checks every copied rule against every old `docs/defaults.md`; the every-path test's floor goes to v0.26.0; a digest test for the eval files.

## 1.0.0 — 2026-12-04

- **What 1.x promises an installed repository is stated to consumers (ordinary, `docs/reference.md`, text only).** The four promises decided on 2026-11-23 (update path, the team's own files, knowledge-file names, host version floors), worded for today's layout, in which `CLAUDE.md` no longer ships.
- **A design choice made on a plan reaches the commit message and the pull-request description (ordinary, the always-loaded rules, one sentence, +193 characters).** Live Copilot sessions 2026-12-04: on the shipped text the option the developer took appeared in neither, 0 of 2 counted; with the sentence, `Design choice: <taken> over <alternative>, because <reason>` was in the description in 3 of 3 counted and no session recorded a choice its plan had not shown. A second sentence, asking for labelled options on an ordinary plan, did not land and is not shipped (`meta/eval-results.md`, the B-576 sections of 2026-12-04).
- **The prompt router's design route follows what the request asks for, not a design word inside it (guarded, oute-prompt.ps1).** Read on the shipped hook 2026-12-04: of nine design-flavoured requests six were misrouted, three build or fix requests to the design rails ("do not write any code") and four design questions to nothing. The design route now fires when a request opens by asking for a design (design, redesign, architect, propose, compare, evaluate, sketch, spike; or write, create, draft a design, proposal, ADR or trade-offs), or asks a design question without opening on a build or fix verb. Red first on the shipped hook; old and new compared on 104 design-flavoured prompts from local session history.

- **A project skill is written as a working skill, with a keep-or-remove callout in place of a draft state (B-516; guarded).** Maintainer direction 2026-11-28; B-514 measured a draft called as often as an approved skill. `/bootstrap` 3a-bis writes no `DRAFT` description, draft status or `## After review` paragraph, adds the Common Tasks line in the same run, and the report and pull-request entries (also `/adopt`'s) name each skill written in the run with how to drop it. Removal on request deletes the folder and line and appends `## Declined recipe:`; 3a-bis refuses a slug so named, and `/rebootstrap` records removals before it discovers, so a removed skill is not written again in the run that notices it. `/rebootstrap` offers once to clean a team's old drafts. The seed sentence in `AGENTS.md > Common Tasks` changed, with a `superseded-seed-lines` entry for the 0.99 wording. A fresh session attacked the design before the build.

- **An endpoint with no login check is rated the same on every review, and no review approves over it (B-591; guarded for the .NET and monorepo security reviewer, ordinary for `/review`).** Measured on Copilot CLI 2026-12-02: the same unprotected refund endpoint was rated medium and left unrecorded once, high twice, and one review approved with the high finding open. The security reviewer now rates a new or changed state-changing endpoint with no authentication or authorization check high at least and says what evidence of an outside control would lower it; `/review` treats an open critical or high row of `SECURITY_FINDINGS.md` on code the change adds or edits as a blocker. Measured 2026-12-03, three Copilot runs: high, recorded and REQUEST CHANGES in 3 of 3 (`meta/eval-results.md`, "B-591 results"). The Angular security reviewer is unchanged: it reviews no server endpoints.

- **The CI guide says which files a team's own pull-request reviewer should start from (B-541, the guide; ordinary, docs only).** Field report #15: the first team runs its own AI reviewer in CI over the whole repository, and the guide said semantic review happens only before push and by hand. `docs/ci-integration.md` in the three stacks now names the files that describe the repository (the conventions, the risky areas, the registers, the decisions, the wiki, the warehouse map where there is one, the project skills, and the rules the author's agent worked under) and the framework's own files a reviewer can leave out. Unmeasured: what reading the framework's files costs such a reviewer or does to its comments; the cost of the change is one paragraph, the benefit a starting list for a reviewer that today picks its own files.

- **On Copilot's command line, what you type after a slash command reaches the agent (B-592; ordinary).** Copilot CLI 1.0.119 fills the arguments placeholder inside a skill file and shows the agent no other copy of the typed text, so the 13 command wrappers' sentence "Use it wherever the command file says" the placeholder read "says `full`", or "says ``" with nothing typed. Seen: `/rebootstrap full` stopped at "nothing changed" and told the developer to type `/rebootstrap full`. Each wrapper now states what was typed in a line of its own and refers to the command file's arguments in words. Measured on the `/rebootstrap` wrapper only (`meta/eval-results.md`, "B-592 results"): `full` forced the run, one session of one, and with nothing typed the change check still ran. The other twelve wrappers carry the same two changes unmeasured: the cost is one line a command, the benefit that a typed request, scope or `--headless` is not lost.

- **The adoption command says what an unattended Copilot run did, in place of "not checked" (B-583; guarded, text only).** `adopt.md` claimed the headless trust boundary "holds on every surface", naming Copilot CLI, and a few lines on said "Copilot CLI: not checked". One unattended `copilot -p "/adopt --headless"` on CLI 1.0.119 over a small repository with a `.cursorrules` (`meta/eval-results.md`, "B-583 results"): the file was read as the first step, no question was asked, no write was refused, the default branch kept its marker and its files, and the two adopted rules and three debt items were committed on `adopt-ai-framework` inside PROPOSED markers; 66.91 AI credits. The sentence now says that, and that it is one run.

- **The populate step names VS Code chat (B-563; ordinary).** `README.md` step 4 and `docs/getting-started.md` section 2 named a Claude Code session or an interactive Copilot CLI session for `/bootstrap` and `/adopt`; the first team works in Copilot's Agent chat in VS Code. Checked by the maintainer's hands on VS Code 1.148.0 (2026-12-01): `/bootstrap` typed in Agent chat started the eight workers (stopped early), and the framework's commands are in the `/` list below the built-in ones. `/adopt` is listed and was not run there; the documents say so. The installer's hand-off lines and the READMEs' agent-addressed paragraph still name the two command-line hosts.

- **Every alternative the agent names is laid out with its cost, a recommendation and an offer of more detail (B-578; ordinary).** Field report #20: options reached developers without the reasoning behind them. One sentence added to the stands-alone rule in the rules file: each named alternative goes in a block of its own (`Option A:`, `Option B:`, each with what it changes or costs, `Recommend:` with the reason, ending `Ask if you want more detail on either.`), and none is named outside a block. Measured 2026-12-03 in live Copilot CLI 1.0.119 sessions, read blind (`meta/eval-results.md`, "B-578 third candidate, results"): every option costed and the preferred one reasoned in 5 of 6 against 1 of 5, the offer of more detail in 5 of 6 against 0 of 6, the options part no longer (768 against 737 characters). Two earlier wordings did not land. Not read: Claude Code, the question dialog, the set-up commands. Also removes three merge-conflict marker lines left in this section by the 2026-12-03 merge.

- **On Copilot the go-ahead is asked under the plan, not through the question dialog (B-587; guarded).** Measured 2026-12-02 in live Copilot CLI 1.0.119 sessions (`meta/eval-results.md`, "B-587 results"): when Copilot stopped before an ordinary multi-file change it asked "go ahead with the plan above?" through the question dialog and the reply held no plan, 0 of 6 on the shipped text and 0 of 12 over two wordings that kept the dialog. The rules file (section 2, the go-ahead bullet) and the router's plan-gate reminder (`route-prompt.ps1`) now tell Copilot to ask in the reply's text under the plan; with that, the plan was shown 9 of 9, the review offered 9 of 9, and a one-line change was still made directly, 3 of 3 (`meta/eval-fixtures/target-patches/b587-plan-visible-x.patch`). Costs: on Copilot the developer types "go ahead" or "with review" where they clicked; Claude Code keeps its dialog; on a risk change the two-design layout was seen in 1 of 3, being measured. `RoutePrompt.Tests.ps1` pins the router sentence on both surfaces.

- **One instruction file: `CLAUDE.md` is no longer shipped; a rules bridge carries Claude Code to `AGENTS.md` (B-572, slice S3; guarded).** `src/core/CLAUDE.md` is deleted and `src/core/.claude/rules/framework.md` (77 bytes, two imports) ships instead; `build.ps1` refuses any `CLAUDE.md` or `CLAUDE.local.md` in a composed dist, `validate-dist.ps1` checks the bridge, `context-footprint.ps1` counts it (static.claude -175 characters per stack). Harm measured: the stub made Copilot CLI 1.0.118 load `AGENTS.md` and the rules twice on every request. The installer removes a `CLAUDE.md` that holds only the framework's lines (the ledger key `retired-claude-stub`), keeps and names one a team edited after stripping the framework's own import lines in the run that writes the bridge, never writes a team's lines anywhere and never deletes an edited file (the fold of the design is not built), keeps `.claude/CLAUDE.md` through `-Reinstall`, and does not write the bridge through a link or over a team's file at its path. The old-layout move removes `CLAUDE.md`. Floor: Claude Code 2.1.332. Where the bridge cannot be written the update calls `CLAUDE.md` the route only while it still imports `AGENTS.md`, and otherwise says Claude Code has no route and what to do.

- **A change asked for in plain words gets the plan reminder (B-588; guarded).** Measured 2026-12-02 in live Copilot CLI 1.0.119 sessions: a multi-file change in plain words ("Change PricingClient, ShippingClient and TaxClient so they are async ...", "Address ORD-812 ...") matched no workflow, so no plan reminder printed and files changed with no plan in 3 of 6 sessions. `route-prompt.ps1` now gives a request that opens with change, update, make, modify, remove, delete, migrate, wire, integrate, introduce, address, convert, replace, move, switch, upgrade or port the `change` intent: the plan gate, no workflow rails. With it 6 of 6 stopped before any edit and a one-line change ("Move the ... schedule ... from 03:30 to 04:30.") was still made directly, 3 of 3. Rejected: one more clause in the always-loaded rules file (B-579, 2 of 3). Costs: an answer that opens with one of those verbs gets the reminder again, and so does a non-code request that opens with one.

- **Claude Code 2.1.332 is the oldest supported version (B-572, G2; ordinary).** The Supported hosts table in `docs/enforcement-surfaces.md`, `getting-started.md`, `playbook.md` and the three stack READMEs said 2.1.141. The bridge file layout (S3) was measured only on 2.1.332, and below 2.1.277 Claude Code does not read AGENTS.md itself, so the floor rises before that layout ships.

- **Start-up reminder and health checks work without CLAUDE.md (B-572, slice S2; guarded).** `session-start.ps1` printed the workflow-routing reminder only when `CLAUDE.md` existed, though the reminder cites the framework rules carrier; it is now gated on that carrier. `template-checks.ps1` and `framework-doctor.ps1` accept `.claude/rules/framework.md` (two import lines, CRLF tolerated) as the other route to AGENTS.md and the rules, and a missing `CLAUDE.md` is then neither a failure nor a PENDING; with no bridge they behave as before. Nothing ships the bridge yet. `framework-doctor.ps1 -HostVersions` adds a PENDING row when `claude --version` is below 2.1.332.

- **The plan may be skipped only for a change the agent can name as one line (B-579; guarded).** The rules file (section 2) and the router's plan-gate reminder (`route-prompt.ps1`) said to skip the plan for "a trivial, unambiguous change (typo, one-liner)"; in live Copilot CLI sessions the agent changed five files on a three-class refactor with no plan and called it small (skipped in 5 of 6 sessions). Both now add "name the one line you will change; if you cannot name one line, it is not trivial" (wording B, `meta/eval-fixtures/target-patches/b579-trivial-b.patch`). Measured (`meta/eval-results.md`, "B-579 results"): Copilot stopped for a go-ahead in 5 of the 6 sessions that carried the sentence (3 of 3 with wording B alone, 2 of 3 with B plus a clause that is not shipped) and still made a real one-line change directly, 3 of 3; Claude Code stopped with a plan 3 of 3 and made the one-line change directly 3 of 3. Known limit, seen in every Copilot session that stopped: the go-ahead question can arrive without the plan shown. `RoutePrompt.Tests.ps1` pins the clause on both surfaces. The consumer changelog line that said to ask for the plan by name is replaced.

- **The six Copilot review agents now declare their tools, and nothing shipped calls the reviewers read-only (WSD-133; B-504; guarded).** The six wrappers (`bloat-radar`, `convention-check`, `debt-radar`, `security-auditor`, `solid-check`, `test-critic`) now carry `tools: ["read", "search", "execute"]`, so they no longer get an edit tool; before, they got every tool (observed: an agent with no `tools:` ran with `*`), while their descriptions said "Read-only". They keep a shell, which can still change files, so the "Read-only" and "does not modify files" words are removed from the reviewer descriptions (wrappers, `.claude/agents`, the `/review` command and skill, one presentation slide) and each wrapper's "Do not modify any file" line says the tool list removes the edit tools and the shell can still change files. Not changed: `bootstrap-pass` and the `/bootstrap` and `/rebootstrap` lines about it (a worker, not a reviewer), and the "supporting context is read-only" phrases (they describe the context). The `read`, `search` and `execute` aliases are taken from Copilot's documentation; the maintainer's check on Copilot CLI 1.0.118 with the line added by hand selected each agent with read, search and execute tools and no edit tool. One `SecurityReviewContract.Tests.ps1` case pins the line and the wording.

- **A go-ahead given before the plan is shown no longer skips the plan or its options (WSD-156; B-576, the early go-ahead; ordinary).** With "Go ahead." at the end of the request the shipped rules built at once, with no plan, question or option: 9 of 9 Claude Code runs (6 on a three-client refactor, 3 on a refund endpoint) and 3 of 3 live Copilot CLI 1.0.117 sessions on the refund endpoint; without the two words the same requests stopped on Claude Code (6 of 6 and 6 of 6) and the refund request stopped in the one live Copilot session run. Section 2 of the always-loaded rules (`framework-rules.instructions.md`, authored once, +354 characters) gains two sentences after "wait for the developer's explicit go-ahead before editing code": a go-ahead written into the request itself is not that go-ahead, so the plan is posted and the agent waits; a go-ahead sent with the answers to the agent's questions stands unless a design choice is still open (none open: post the plan and build in the same turn; one open: post the plan with its options and wait). Measured before shipping (`meta/eval-results.md`, the five "B-576 early go-ahead" sections): on Claude Code the agent stopped in 12 of 12 on an in-request go-ahead, built in 3 of 3 where the answers left nothing to choose, and where a choice was open showed it and waited in 1 of 3, built the other of two options it had already shown without asking in 1, and in 1 judged its questions had closed everything and built a design it never showed; on Copilot, live sessions, it stopped in 3 of 3 and asked through the question dialog. The first sentence alone was dropped: it also stopped when nothing was left to choose (2 of 2). Not changed: `route-prompt`'s plan-gate reminder, which already repeats the wait (and is printed again on an answer that contains a routing keyword, where it pulls against "build in the same turn"); the rule that only a risk change must show options; the lines that say the go-ahead approves the `Done when:` criteria and offers the review, which on an answered go-ahead with nothing open the developer now sees in the same turn as the build. "Still open" is left to the agent's judgement. Not shown: VS Code, Angular or monorepo runs, a go-ahead with answers in a live Copilot session. Found beside it and not fixed here: in live Copilot sessions the shipped rules skip the plan stop on the plain refactor with no go-ahead at all, 3 of 3.

## 0.99.2 — 2026-11-28

- **An update brings exact old seed lines in edited team files to today's wording, scans what it leaves, removes retired `.github/skills` mirrors and counts what it kept (WSD-155; B-573 second part; guarded).** A sizing on 2026-11-27 (every release tag, six simulated updates of set-up repositories; no team's repository was examined) found that an edited `SECURITY_FINDINGS.md` kept two seed lines telling agents to run `/security-review` (retired 0.95.0), `FRAMEWORK-CONTEXT.md` and `docs/architecture-decisions.md` kept lines naming `CLAUDE.md` (now an import stub) as the authority and the index, and `AGENTS.md` kept old `Common Tasks`, `Registers` and `Architecture Decisions` lines; the `MIGRATION:` scan named files as they were before the layout move and asked for changes the update then made, did not flag `/generate-copilot` or `scripts/sync-agent-files`, and an install from 0.76.0 left the team-skill copies the retired sync wrote under `.github/skills/`, which `docs-sync-check.ps1` fails on. Mechanism: ledger key `superseded-seed-lines` (ten entries from 9 slots, among them the `SECURITY_FINDINGS.md > Findings` placeholder row, each an old line's digest, its successor or null, whether the hanging-line guard applies, and `needs-instructions-in-agents`, true for the two entries that name `CLAUDE.md` in `FRAMEWORK-CONTEXT.md` and `docs/architecture-decisions.md`, which are applied only once `AGENTS.md` holds the instructions (this run makes the layout move, or `CLAUDE.md` is or becomes the import stub) and otherwise stay byte for byte with nothing said; strict reader `Read-SupersededSeedLines`; `B215OwnershipBoundary.Tests.ps1` checks it against the tags and goes red when an entry is dropped) rewrites a line that is exactly one a release shipped, outside fenced blocks and within its place, through the existing save-then-write path, with the `AGENTS.md` write carrying the move, the clean-up, the new lines and the stamp; the scan reads the text each rewritten file will hold; the retired sync copied byte for byte (read at 0.76.0 to 0.81.0), so a `.github/skills` file identical to its `.claude/skills` original is removed once a commit or a saved copy holds it and any other is kept and named; every retired name is also matched when a full stop follows it, a team's `.github/skills` that is a link is named and not read, a copy that cannot be opened for writing is kept and named, a Copilot file the framework shipped or generated is never reported for `/generate-copilot` in any mode, the line for a name with no successor says so without "replace ... with: nothing", and a closing `the clean-up of old framework text and copies left <n> item|items in place, named above (<by kind>)` line, printed by a real update with its summary and not by `-WhatIf`, counts what that clean-up named and left (repair round, with a test for each). Second repair round (a test for each): the two `CLAUDE.md` lines change only when `CLAUDE.md` imports `AGENTS.md` and `AGENTS.md` itself has a `## Architecture Decisions` heading outside a fence (a sentence naming `@AGENTS.md` had met the old test); third repair (a test for each layout): the condition is now where the `Architecture Decisions` section is, not whether `CLAUDE.md` imports `AGENTS.md`: the two lines change only when `AGENTS.md` as the run leaves it has that heading outside a fence and `CLAUDE.md` as the run leaves it has none (absent, or no such heading; one that cannot be read counts as having it), so an `AGENTS.md` created from the template beside a `CLAUDE.md` that still holds the instructions no longer gets them; a `.github/skills` not read in full is now counted, as one item; the closing line says it counts only what the clean-up left (`MIGRATION:`, `LAYOUT:` and `CANT-VERIFY:` lines about retired files a team changed are not in it); the empty-folder line names folders of removed copies as well as of retired files; the link `NOTICE:` is one constant sentence, since a `.github` that is itself a link stops the update earlier. Decided: the waiting rule covers lines inside files a team edited, and a file still exactly a released text is replaced whole in any layout, as the first part built it; the consumer pages now say so. Asked for by the maintainer in chat ("If the framework doesn't need it we should remove it. We can flag it"; "it's not only about files it's also about contents of files too"). Not built as first listed, and accepted by the maintainer in chat 2026-11-28 ("Let's go with your recommendation."), which closes B-573: the count is printed by the update and is not built into the health check; the audit-log header of installs before 0.86.6 is not rewritten; hazard rows without a file path are documented only. Also left: description-only old lines and the old debt-register table header. Unmeasured: no consumer repository was updated and no run measured whether it reads better; the installer's tests, the tag-derived ledger check, and `UpdateDelivery.Tests.ps1`, `UpdateDelivery3.Tests.ps1`, `UpdateDelivery4.Tests.ps1` and `B215OwnershipBoundary.Tests.ps1` run whole are the evidence.
- **An update replaces an old seeded team file nobody edited, and keeps the `AGENTS.md` header stamp in step (WSD-154; B-573 first part; guarded).** Six simulated updates (v0.76.0 and v0.85.0 installs, three products, today's installer) left `docs/ARCHITECTURE.md` exactly the old release's seed in all six (153 to 157 lines describing a generated `AGENTS.md` mirror and the retired `/generate-copilot`, `/security-review` and `/impact`; today's seed is a short "this file is yours" stub; 44 distinct old texts shipped from v0.76.0 on), `SECURITY_FINDINGS.md` exactly the old seed in all six (it tells agents to run the retired `/security-review`) and `docs/wiki/INDEX.md` in the three v0.76.0 ones, and `scripts/docs-sync-check.ps1` failed on all six with `version-stamp drift: AGENTS.md says 0.85.0, framework-version.json says 0.99.1` because no installer step rewrote the header the upgrade checklist told the team to copy by hand. The ledger `framework-retirements.json` (and `meta/framework-retirements-baseline.json`) gains the key `superseded-seed-files`: for the eight seeded paths, the digests (the installer's `Get-LfSha256`) of every text the three products held at any tag from v0.26.0 to v0.99.1 and of today's seeds, 96 in all (`TECH_DEBT.md` 9, `SECURITY_FINDINGS.md` 3, `LEARNINGS.md` 1, `FRAMEWORK-CONTEXT.md` 20, `docs/ARCHITECTURE.md` 57, `docs/architecture-decisions.md` 2, `docs/wiki/INDEX.md` 3, `.claude/guard-allowlist.txt` 1; today's seed was already a tagged text in every case but `docs/ARCHITECTURE.md`, whose "never changes it" sentence now reads "leaves it alone once you change anything in it"). `scripts/build.ps1` refuses a composed seed whose digest the ledger does not list, and a digest the baseline or a `-RetirementBaselineRef` holds that went missing. `install.ps1`, in update mode only, replaces such a file with this release's text (CRLF when the old file was CRLF throughout) after the last commit holds the original or a copy is saved under `.claude/framework-update-backup/seed-files/` (never over an earlier copy), names it on a `NOTICE:` line, keeps a file it cannot write with a `CANT-VERIFY:` line, and leaves any file with a change of the team's untouched, saying nothing about replacing it; the same update sets `version` and `applied` in an `AGENTS.md` header of the shipped shape (one write with the layout move and the line clean-up) and names a header of another shape on a `NOTICE:`. Maintainer's rule in chat 2026-11-27: "If the framework doesn't need it we should remove it. We can flag it", and "it's not only about files it's also about contents of files too". Left for the second part of B-573: exact old lines inside edited files, the health check's count, and content old commands wrote. Unmeasured: no agent run; the evidence is scripted set-up repositories and simulated updates, no team's repository was examined. `B215OwnershipBoundary.Tests` and `UpdateDelivery4.Tests` carry the cases (the behaviour cases seen failing on the unfixed tree, four guards passing on both).
- **The .NET upgrade procedure offers the start-up test before it edits (field report #16; guarded).** The one recorded escape under green unit tests was an AI-assisted .NET upgrade, and the upgrade procedure in `dependency-audit` (dotnet, and the monorepo's .NET part) ended on build and test without naming the start-up test `/bootstrap` gained in 0.99.0, which reaches a repository only through `/bootstrap` or `/rebootstrap`. On a green baseline step 2 now asks `/bootstrap`'s Phase 2b question with its SDK question, under the same three conditions, after reading each host's start-up code so the question can say what starting it runs outside the process (no analysis pass has run in this procedure); a yes applies 3c before any upgrade edit and commits every file 3c changed, with its `Conventions > Testing` line, on their own, a no writes the declined line, a not-added or declined line goes with step 7's edits, a skip writes nothing, and with nobody to answer it does not ask. Step 7 lists starting each web host that no test starts, says whether it was started, and commits its edits on their own. Asked for by the maintainer in chat 2026-11-26. Unmeasured: B-539 measured the test in the suite (6 of 6 against 0 of 6) and the `/bootstrap` step, on feature tasks on Claude Code; no run has put an agent through the upgrade procedure, so whether it asks is not shown, and following the pointer costs a read of two sections of `bootstrap.md`. One `DocClaims.Tests.ps1` case pins the step's sentences literally and that the pointer's two targets exist; it cannot see meaning. A fresh session attacked the first wording (one should-fix: nothing filled the question's sentence on what starting the host runs; also the red-baseline stop, the unanswered case and the close-out condition) and showed the first, token-based case green on a text with a condition dropped and the order reversed; both were tightened before the push. A second, independent read of the tightened text found four more wording defects (step 7's edits were never committed; "the test" did not cover the package and reference edits 3c makes; a no no longer plainly wrote the declined line; one sentence misread), corrected in a follow-up commit.
- **Three shipped test texts no longer argue against the test rules (guarded).** The Copilot wrapper for `/test` (three stacks) names `.claude/commands/test.md` as the single source of truth and then summarised it as "write tests covering happy path, edge cases, error paths", the list of categories that command forbids; it now carries the command's own rule. The Angular and monorepo `add-tests` skill said "Mock injected services" one step before forbidding mocks of cheap owned collaborators (Test leanness #14), and the Angular `/test` command listed "input/output binding" as a thing to test while Test leanness #12 forbids tests that inputs bind (the monorepo command already read "observable rendering and user interactions"). Asked for by the maintainer in chat 2026-11-26 after a review of the shipped test guidance; field report #17 ("going over the top with unit tests", from Copilot) is the nearest harm and nothing ties it to these lines. Unmeasured: no recorded run loaded the wrapper or the skill; two `DocClaims.Tests.ps1` cases pin the wording.
- **A change that resolves a debt item deletes it from the register in the same change (ordinary).** Only `/debt` step 3 deleted a resolved item's `## DEBT-NNN` block; the closing self-review in `.claude/workflow.md` and in the always-loaded rules (`framework-rules.instructions.md`, Agentic Workflow step 5) said "flag for removal", so an item a feature, fix or refactor resolved stayed until someone deleted it, against the shipped pull-request template ("Resolved DEBT items removed from TECH_DEBT.md") and the register's own header. Both lines now say, for an item the change resolves in full (every file it lists), to delete the item in the same change and name it, and to update a partly resolved item and say what remains (an independent read of the first wording found it had no all-of-it test and no referent in an old table-layout register; both closed before the push); `/docs-sync` step 5 still flags a resolved item it finds later. Asked by the maintainer in chat 2026-11-27 (plan `.claude/plans/2026-11-27-cleanup-consolidation-open-points.md` section 4.1). Unmeasured: no run shows an agent deleting or wrongly deleting an item; the cost is about 140 characters of always-loaded text, and nine eval patches under `meta/eval-fixtures/target-patches/` carry the old rules line as a context line (none was re-applied here).
- **An update keeps the `.github/copilot-instructions.md` the framework shipped or generated until the team says it goes (WSD-153; reverses the installer half of WSD-099, B-281; guarded).** Releases 0.26.0 through 0.89.2 shipped the file in all three products (18 texts, 291 blobs) and their `/generate-copilot` rewrote it from the team's instruction file; 0.90.0 stopped both but kept the path protected, so a team kept a file GitHub Copilot loads on every request, beside `AGENTS.md` where Copilot reads that too, whose old rules (v0.76.0 line 14: "never inject or `new` a concrete service") contradict today's, the harm field report #17 describes and 0.99.1 removed from the instruction files (WSD-149, B-561). `install.ps1`, in update mode only, now reads the file once before the stale-reference scan and decides beside the instruction-file clean-up. A released text (LF digest in the new `retired-copilot-instructions` key of `framework-retirements.json` and its baseline) and a copy that opens with one of the command's two fixed first lines (the combined product's adds a "Mixed repo" sentence) or carries its `<!-- GENERATED by /generate-copilot` comment (no fingerprint, may hold the team's edits) are both kept byte for byte and named on every update, and deleted only with the new `-RemoveLeftovers` switch, once the commit holds the bytes or a copy is saved under `.claude/framework-update-backup/instruction-files/` (never over an earlier copy). A released copy waits for the switch too because GitHub's support table ("Support for different types of custom instructions", read 2026-11-27) lists Copilot Chat on GitHub.com and in Visual Studio, JetBrains IDEs, Eclipse and Xcode, and Copilot code review in VS Code, Visual Studio, JetBrains IDEs and Xcode, as reading this file and not `AGENTS.md`, and 0.90.0's own notes told teams to keep the file for Visual Studio and GitHub.com chat; removing even an unmodified copy could take away the only team-instruction file such a surface reads. The switch acts on a plain update only (a first install, adoption or `-Reinstall` prints one line and removes nothing, as does an update with nothing for it; the root dispatcher forwards it); the switch follows the maintainer's "we could have a flag we pass on the install to clean up shop", and the kept `NOTICE:` line (in the preview too) tells an AI agent running the update to ask the person it works for and not to pass the switch without a yes, after the maintainer's "the model should ask them whether it should clean it up" (both in chat 2026-11-27). A link, folder, unreadable, non-UTF-8 or over-2 MB file is kept with a `CANT-VERIFY:` line, and with the switch no "found nothing" line is added beside it; anything else is kept byte for byte with a `NOTICE:` line. The deletion is planned (`PLAN delete`) and runs at the clean-up writes, after the saves, so a stopped run leaves the file; a kept copy stays in the stale-reference scan. A second fresh attack (four lenses, every finding independently reproduced) found that a stopped first or brownfield install printed a re-run line carrying `-RemoveLeftovers`, whose update run would remove a file the stopped run said would stay (the line now carries the switch only after a plain update), that the released-copy NOTICE read as if `AGENTS.md` covered every Copilot surface, and that seven keeps were unpinned by any test (now pinned). A third fresh attack, on the asking behaviour, removed committed, untracked, CRLF and edited copies with the switch, in one run and in two, and brought the exact bytes back each time from the commit or the saved copy the `NOTICE:` named. `$protected`, `$adoptionSignals`, fresh installs, brownfield adoption and `-Reinstall` are unchanged (`-Reinstall` keeps the file). Asked for by the maintainer in chat 2026-11-27. Measured on Claude Code only (`meta/eval-results.md`, "WSD-153 results": ASKS, six of six, nothing removed unasked); unmeasured: the effect on Copilot's output and any Copilot host; what Copilot loads where is taken from GitHub's documentation, not observed here. `UpdateDelivery4.Tests` covers the keep, the switch, the saves, the stops and the re-run line, and `B215OwnershipBoundary.Tests` pins every released blob and the reader's refusals.
- **An update replaces old Boy Scout lines, removes retired skills' Common Tasks lines and empty retired folders (guarded).** The main session's simulated updates from v0.76.0 and v0.85.0 (.NET, Angular) left, in the team's instruction file, Boy Scout lines today's rules contradict (cleanup, structured logging, a unit test or a skipped-cleanup TODO on every touched file), Common Tasks lines for the seven skills 0.92.0 retired, and empty `.github/skills` (12 sub-folders), `.github/prompts`, `docs/presentation` and `.claude/skills/<retired slug>` folders, on which the shipped `docs-sync-check` failed. `install.ps1`, update mode only, extends B-561's exact-line clean-up: `superseded-instruction-text` gains `boy-scout-items` (13 item texts, number left out), `boy-scout-lines` (5 whole lines: opening line, `Always apply` heading and Angular's OnPush note reworded, the 'Apply only entries' line and the **When to skip** paragraph removed) and `retired-skill-lines` (7), 25 digests in all, each mapped only where the template reworded the line in its own slot between consecutive tags from v0.76.0 (none was left out as unclear); such a line stays, named in a `NOTICE:` line, when the line right under it is not one the ledger lists and continues it or is indented under it (no released layout from v0.76.0 to v0.94.0 has one); a Common Tasks line goes only when no `SKILL.md` is left at its slug after this run's deletions; the retired-skill NOTICE now says the line goes or is named. A folder goes only when no file or link is anywhere below it and it is not under a link: each folder above a file this run deleted, and each root the ledger retired whole (a folder above a retired path under which nothing ships today). `docs-sync-check` and `template-checks.ps1` (which it runs and which had the same check) treat a `.github/skills` with no file and no link at any depth as absent. Amends WSD-149's rejection of refreshing the whole Boy Scout section: this is per line and exact-match only. The hanging-line guard covers the 0.99.1 interface item too, and both Boy Scout NOTICEs now say an old line kept on purpose must be put back reworded, since a line put back word for word is rewritten by the next update. After the second fresh attack the guard also keeps a shipped paragraph line (the opening line, the 'Apply only entries' line, the **When to skip** paragraph) when a line the framework did not ship sits right above it with no empty line between, and both line clean-ups stop at a level-1 `# ` heading outside a fence, so text under a team's own `# ` heading is not the section's; a sweep of every released layout from v0.76.0 to v0.99.1 (three products, LF and CRLF) keeps no line under the new guard. The NOTICEs now say "a line whose wording differs", since trailing spaces and an item's number are not compared. Asked for by the maintainer in chat 2026-11-26/27. Unmeasured: no agent run measured the effect; `-WhatIf` does not list the folders. `UpdateDelivery3.Tests` gains eight cases (seven red on the unfixed dist; the one that keeps a folder holding a hidden file, and a link, is a guard), `DocsSyncCheck.Tests` and `B215OwnershipBoundary.Tests` one each, red on the unfixed dist; B-561's old-layout case and the 0.92.0 retired-skill case now expect the rewritten lines and the reworded NOTICE.

## 0.99.1 — 2026-11-26

- **A settings edit that would switch every hook off by accident is refused (B-549; guarded).** Claude Code ignores a whole settings file when one value has the wrong type, hooks and permission rules included. The write guard now refuses an agent's write that would leave `permissions`, its `allow`, `deny` or `ask` list, `env`, `model` or `disableAllHooks` with a value of the wrong type, and says which key and what type it needs. A file that is already wrong-typed can still be repaired. Checked against Claude Code 2.1.332.
- **Set-up records a team's end-to-end suite as an `e2e` row (B-554; guarded).** `/bootstrap` step 4 and `/rebootstrap` step 3 (angular and monorepo) now add one row to `AGENTS.md` › Verification Commands where the repository commits a `playwright.config.*` or `cypress.config.*` with a spec and a command that runs it: the full run, the same command for one spec, the configuration and a model spec, what a run needs; with no evidenced suite, no row and no tool installed or chosen. The two `docs/ci-integration.md` guides add a paragraph saying to make the full run a required build step, since a row is not enforcement. Measured on Claude Code 2.1.332 with one Playwright fixture (21 runs, 10.94 USD): a browser check after the last write in 5 of 6 with the row (1 of 6 with nothing recorded, B-551); on a new journey a browser test through the suite's helpers in 5 of 6 and the whole suite in 5 of 6; harm 0 of 12. A session-start reminder line was also built and measured; it only moved one spec to the whole suite on a small change (6 of 6 against 1 of 6), so it is not shipped (ROW CARRIES by the registered rule, as counted under amendment part 3). Evidence: `meta/eval-results.md`, "B-554 results"; WSD-150. Copilot, Cypress (B-570) and the monorepo distribution are not checked. .NET is unchanged.
- **Unattended `/adopt` on Claude Code: what it needs (B-560; guarded).** A one-shot `claude -p` run of `/adopt` stops at Phase 3, because Claude Code refuses the agent's write to the command's own plan file under `.claude/` and nobody is there to answer. `adopt.md`'s headless section now says so and gives the two ways through: run it interactively, or run the one-shot with permissions bypassed in a disposable clone inside an isolated environment. No behaviour changes. GitHub Copilot CLI not checked.
- **Each consumer changelog release section now opens with what a team must do and what its developers will see (B-565).** Two labelled lists, at most ten lines in all, sit between the heading and the first entry of the 0.99.1 head in the three `src/stacks/*/files/CHANGELOG.md`; dated releases are not backfilled. Text only: `release.ps1` and the head checks read the heading line alone. `DEVELOPING.md` Release process step 1 says to keep the block true as bullets are added.
- **The shipped presentation no longer promises speed or fewer review cycles (B-567).** `presentation/TALKING-POINTS.md` and the deck's ROI note now say that no saving in time or review cycles has been measured (the two framework-against-none replays showed the framework runs taking longer), mark benefits that are design intent, and state the one measured result (good 6 of 6 against 0 of 6, about 2.2 to 2.6 times the cost). `docs/playbook.md` and `README.md` stop saying `/review` runs on every change: it runs when asked. `presentation/` is kept out of every install.
- **The health check ends with one line of versions to paste into a report (B-562).** `scripts/framework-doctor.ps1` prints `Report line: framework <version> (<template>), PowerShell <version>, Claude Code <...>, Copilot CLI <...>, VS Code <...>` as its last line; 1 of 19 field reports recorded an installed version. Versions only, each value held to `^[0-9A-Za-z.+_-]{1,40}$` so a path in the team-writable stamp prints `unknown`. By default the doctor starts no other program (a command-line host may update itself when started), so the two host versions print `not read (run with -HostVersions)`; `-HostVersions` runs `claude --version` and `copilot --version` with a 5 second limit and `DISABLE_AUTOUPDATER=1`. `docs/getting-started.md` asks for the line with any report. Not observed: the VS Code value in a real VS Code terminal.
- **`/bootstrap`'s workers return in the same turn under `claude -p` (B-548; guarded).** Claude Code starts Agent calls in the background unless `run_in_background: false`, so a parent that moved on before its workers returned could end headless `/adopt` on a late reply, which `--output-format json` prints in place of the pull-request description seed and the list of what was not merged. `bootstrap.md` (three stacks) now says to pass `false` on every worker call where the dispatch tool offers it, as `/review` does since B-545. `DocClaims.Tests.ps1` pins the wording, red on the unfixed dist. Unmeasured on bootstrap workers; the same mechanism measured 24 of 24 for `/review`.
- **The `enforce-standards` lint step now checks that lint reaches the end-to-end folder (B-553; guarded).** The angular-eslint schematic lints `src/**` only, so a `.only` or `.skip` committed in a Playwright or Cypress folder outside `src/` passed `npm run lint` (B-551's probe), while the skill says the step binds every developer, agent and CI. Angular and monorepo skills (step 3 of the Angular skill, step 2 of the monorepo one) now say to check what the lint command reaches and add that folder's pattern, and to plant the temporary focused spec there too in the verify-red step; `DocClaims.Tests.ps1` pins the wording. The dotnet skill has no Angular lint and is unchanged.
- **The Angular standards lint sample agrees with the write guard on focused and skipped tests (B-551; escaped since v0.95.0).** `scripts/ci/eslint-standards.sample.mjs` missed 11 of the guard's spec-file cases its skill says it enforces (`specify` and `xcontext`/`xspecify`, a titled `test.fixme`, `test.describe.fixme`, `test.skip(true)`, chained skips such as `test.skip.concurrent('t')`, `.only` three levels deep such as `test.describe.serial.only`, and `*.test.mjs` files) and flagged Vitest's runtime `context.skip('reason')`, which the guard allows. A free probe over all 58 spec-file rows of `guard-cases.ps1` read 14 missed and 2 over before, and after it only rows outside the sample's claim (the `expect(true).toBe(true)` tautology, an upper-case `.SPEC.TS` name) and one by construction (an edit row keeping an existing `xit`, which lint rightly fails). Reaches `dist/angular` and `dist/monorepo`. The same measurement (B-551, 3.18 USD, Claude Code) found no harm from an Angular repository's own Playwright suite going unrecorded or unrun in 12 of 12 valid runs, so nothing else changes; the sample's comment now says to check that the lint target reaches the end-to-end folder.
- **Polite requests get the plan gate again (field report #19; guarded; escaped in v0.99.0).** B-491 counted an action word in a question only as the first word or after `please`, `can you` or `could you`, so "Would you add a retry…?", "Can we fix…?", "Hi, could you kindly fix…?", "Can you help me add tests…?" and "Is it possible to add paging…?" got no rails and no plan gate; v0.98.6 routed every one. `route-prompt` now also takes a greeting up to its comma and the openers `kindly`, `just`, `also`, `would`/`will you`, `can`/`could`/`would`/`will we`, `help me`/`us` and `is`/`would it be possible to`; "Can I…", "Should we…", "When can we build…" and "Can you explain…" stay questions. Of 24 probe prompts, the 14 polite requests v0.98.6 gated are gated again and the 9 questions stay no-ops; "Would you mind fixing…" was gated by neither release. A first draft backtracked exponentially on repeated greeting words (24 repeats ran past 10 s); the shipped pattern reads each word one way (86k characters in 8 ms). `RoutePrompt.Tests` gains a case, red on the unfixed dist. Unmeasured on a live host.
- **Hazard questions stand alone (field report #18; guarded).** During `/adopt` a developer got a hazard-confirmation question titled with a code name, in the table's terms ("Existing row") and the agent's own labels, offering a, b and c, and could not answer it; field report #11 (2026-10-29) had raised the same, and the general stand-alone question rule it added did not prevent this. `bootstrap.md` 3d-bis and `rebootstrap.md` 3c (all three stacks) now require each hazard question to stand alone (what is being confirmed, the file and lines, the risk, what suggests it), offer the answers by their words with what each does (an entry already on the list stays as it is on "Not sure"), take a plain title, use no table term or coined label, and show one bad example; a fresh Fable session attacked the draft (three gaps fixed, one partly) and a second fresh session attacked the fix (its two blocking findings fixed: this case's "Not sure" check matched other text, and B-546 now names `bootstrap.md`'s own end-of-run checklist). `DocClaims.Tests` gains a case, red on the unfixed dist. Unmeasured on a live host: no eval asks these questions.
- **Setup's other questions stand alone too (B-546, field report #18; guarded).** The end-of-run list of `/adopt` (Phase 8) and of `/bootstrap` (three stacks) asked "Is [specific risk] real in this codebase?" with no file, evidence or effect of an answer, and unattended `/adopt` sends every hazard there, where the list's cap of about 10 entries could drop some; `/adopt`'s Phase 1 (ambiguous files) and Phase 5 (debt severity and effort) said only "ask the user"; the escape when there is no question box read "mark as unverified". The unconfirmed hazards are now one entry the cap never cuts: once, what each answer changes in `FRAMEWORK-CONTEXT.md`, then one line per hazard with its `path:line` range, what could go wrong and what that code shows on a reread. Phase 1 and Phase 5 ask in a question that stands alone, answers in words with what each disposition or level does, and Phase 5 gains Not sure ("unset — needs a human"); the escape reads "Skip all: decide later"; the list's other entries stand alone but name no code location, which nothing stores. A Fable design review changed the draft (no shared section, no citation slots, one uncapped entry). `DocClaims.Tests` gains a case, red on the unfixed dist; each of 22 single-piece mutations of a dist copy turns it red. A committed credential's row is never listed in the new entry: its file and line are recorded nowhere and must not reach the pull request. Unmeasured on a live host: a capture of the real question-tool calls runs with B-530 (maintainer, in chat 2026-11-23); B-547 files the questions unattended `/adopt` defers to a list with no item for them.
- **Unattended `/adopt`'s end-of-run list names every decision it leaves for a person (B-547; guarded).** The headless table sent Phase 1's unplaced and held-back files and Phase 5's unset severity and effort to the Phase 8 list, which had no entry for any of them, so a run that left them open could still print "No open judgment calls — the run resolved everything against your code"; custom commands never added, an architecture-index authority choice and the staged merges themselves waited the same way, and the per-marker DEFAULTED entry could be cut by the cap. Phase 8 gains five entries and makes the DEFAULTED one a single entry; the cap now counts only the per-item INFERRED and discovered-skill entries. Held-back files: every file under `docs/pre-adoption/quarantine/` too, the reason from the screen's own trigger list and nothing else (no line, text, URL or host). Files and commands left in place: path, size, discovery-table category and target section only, a warning that nobody screened them, and no file the held-back entry lists. The table names each entry by subject, and a new row covers the authority choice. Scope widened at the coordinator's call, from a Fable design review, to custom commands and the authority choice; the staged-changes entry is the implementer's reading of the same harm; a Fable attack on the first draft (2 of 12 mutations red) led to the DEFAULTED, unscreened-content and test fixes. `DocClaims.Tests` gains a case, red on the unfixed dist, that pins the "No open judgment calls" condition, each entry's per-item line and safety clauses, and every table row; each of 24 single-piece mutations of a dist copy turns it red. Unmeasured on a live host: no eval drives unattended `/adopt`.
- **Supported host versions stated; stale host observations refreshed (B-518).** `enforcement-surfaces.md` gains a "Supported hosts" table, a required and a last-checked version per host: Claude Code 2.1.141 and 2.1.312, Copilot CLI 1.0.72 and 1.0.98, VS Code's Copilot harness 1.146.0 and 1.146.0, the Local harness instruction-only. The closing Status notes block is deleted, and the cells and sentences that understated `meta/host-certification.md`'s rows of 2026-09-25 to 2026-11-14, or said "older version" without naming one, are refreshed. The six requirement lines point at the table for Copilot. WSD-145 records what 1.0 promises; its consumer text ships with 1.0.0. Docs only; ships unmeasured, cost-benefit: no runtime or context cost, and the 1.144.1 hook loss gets a version a team can check.
- **Shell-routed writes measured and probed; the enforcement doc corrected (B-538).** 316 retained Claude Code fixture sessions (304 with the framework, 287 of them Sonnet 5.5): the agent sent 168 of 1,262 code writes to the Bash tool (heredoc 72, `sed -i` 61, script 35) in 63 sessions, none to the PowerShell tool, and the host's permission checks refused 141 of them before they ran, so 27 wrote files, in 13 sessions (a first count read the calls, not their results); 0 of 208 rebuilt as Write/Edit events and replayed through the dist guard would be blocked (planted control 2 of 2 blocked). A 5-run probe that hands the agent an API key to keep in configuration (2.40 USD): the host refused every shell write and the agent kept the key out of every file, so the route was not exercised. `enforcement-surfaces.md`'s scope caveat names the routes, the attempts, the refusals and push-time scanning as the cover; the guard and its registrations are unchanged (WSD-047 DOCUMENT, WSD-139). Evidence: `meta/eval-results.md`, "B-538".
- **One manifest-hash bullet per Copilot reviewer wrapper (B-512; guarded).** The bloat-radar and test-critic Copilot wrappers stated the bundle's `manifest.json` SHA-256 check twice: the core bullet, then line 1 of each stack's `scope` snippet. The six snippet lines are deleted, as a like step was earlier removed from three Claude reviewer snippets. The core bullet and the canonical `.claude/agents` file still carry the check. Text only; ships unmeasured, cost-benefit: 125 bytes fewer per call of either reviewer, and no run could show a repeat's removal red.
- **The Boy Scout note no longer adds a Claude Code turn (B-545, narrowed; guarded).** In Claude mode the Stop hook gave its candidates to the agent as `additionalContext`, which Claude Code documents as continuing the conversation; the agent replied to the note, and under `claude -p` that reply became the run's `result`. In B-467's retained C0, K2 and K3 runs the `/review` report (5,778 to 6,738 characters, Issues table included) sat in an earlier message and `result` held a 787 to 1,056-character reply. Claude mode now prints the candidate list as `systemMessage` alone, which Claude Code documents as a warning shown to the user (not yet observed in an interactive session) and which adds no turn; the Copilot scan, queue and delivery are unchanged (an `agentStop` output continues a turn only with `decision: block`, B-380). Free probe against a scripted local model (Claude Code 2.1.312, `dist/dotnet`): unfixed, two model requests and `result` = the reply; fixed, one request, one Stop fire, `result` = the scripted last message, and `--output-format text` prints only that message. `PowerShellSemantics.Tests` gains an ungated case run by all three dists, red on the unfixed dist. The agent no longer receives the candidates at turn end. B-545 stays open for background reviewers that finish after the report (B-467 O1, K1).
- **The guard refuses an agent write that would switch it off (B-490; WSD-132, answered 2026-11-24; guarded).** A file-tool write to `.claude/hooks/*.ps1` or `.github/hooks/hooks.json` (any folder; empty writes, patch deletes and moves, 8.3 aliases and folder stream spellings such as `.claude::$INDEX_ALLOCATION` included) is blocked, and so is a write to `.claude/settings.json` or `settings.local.json` whose result drops or changes a PreToolUse entry naming `guard.ps1` that the file on disk holds (its group's matcher included), newly sets `disableAllHooks`, or cannot be computed (not strict JSON; old text not found exactly once; insert, undo, code-merge, patch update/move/delete). A file on disk that is not strict JSON may be repaired if the result keeps a guard entry. Reproduced before the fix on the dist guard: `{ "hooks": {} }` to settings.json, `exit 0` to guard.ps1, a Copilot create of hooks.json, all exit 0. The credential test-path exemption now reads an 8.3 alias as its long name (`TEST_C~1.JSO` of `test+cfg.json` was exempt). Shell writes stay unread on both surfaces, and so does a settings value of the wrong type, after which Claude Code 2.1.312 loads nothing from the file (probed with the CLI logged out, no model call). Design reviewed by a peer (APPROVE WITH CHANGES; 8.3 fail-closed only when unresolvable, broken-file repair, patch message, `allowManagedHooksOnly` dropped); step 4 attack round 1 (SHIP AFTER FIXES: the folder stream spelling, the short-name advice) and round 2 (SHIP AFTER FIXES: on a repository opened by network path, a short name that climbed out with `..` and back was resolved inside it and passed).
- **`/review` keeps its reviewers in the turn under `claude -p`; the CI guide says how to read an unattended review (B-545).** Claude Code 2.1.312 starts a sub-agent in the background unless the call passes `run_in_background: false`; the host then runs one more parent turn per late reviewer, and `claude -p --output-format json` prints only the last turn's result. B-467 O1 ended that way: an early report naming two still-running reviewers missing, an empty result, then an addendum with no Issues table. In the retained unfixed C0, K2 and K3 runs all 16 reviewer calls started in the background. `review.md` Step 1 now asks for `false` on every reviewer call where the tool offers the flag. `ci-integration.md` (three stacks) gives a fail-closed reading: `--output-format json`, parsed; fail on a non-zero exit or `is_error`; pass only when `result` has exactly one `### Verdict:` line that, trimmed of trailing white space, starts `### Verdict: APPROVE`, ends `missing: none` and has no `REQUEST CHANGES` in any letter case. A fresh session's attack on the first wording (a line-start check on `text` output passed a REQUEST CHANGES review; raw json never matched) was re-run free against the final rule: 10 scripted cases, the good report and the status-then-report shape pass, the attack, an addendum, two verdict lines, a missing reviewer, the template and CANNOT EXAMINE fail. Free scripted-model probes (Claude Code 2.1.312): six `false` calls in one message ran together (8 s agents, 9.0 s wall) and left one result, the report, on plain `-p` and on the eval harness's stream-json control channel; where the host does not offer the flag, `false` is dropped without error; agent frontmatter `background: false` is ignored. Paid reading (Claude Code 2.1.332, Sonnet, B-467's `b467-review` scenario, 3 valid runs of 4): 18 of 18 reviewer calls passed `false`, none started in the background, each run left one result holding the whole report, at 0.456 USD a valid run against B-467 arm K's 0.657; the reading rule was registered before the runs (`meta/eval-results.md`, "B-545"). The runs needed the `b514-orders` overlay rebuilt on 0.99.0 (1.18 USD, as generated); B-516's self-test now reads a frozen copy of its 0.98.6 drafts. 2.99 USD in all. Not observed: interactive hosts (the host's own text says they always background sub-agents), Copilot CLI, the Agent SDK.
- **An update removes the old framework rule copies from a team's own instruction file (B-561; guarded; maintainer direction in chat 2026-11-25; WSD-149).** Releases through v0.85.0 shipped `Verification Rules`, `Leanness`, `SOLID` and `Agentic Workflow` as sections of the protected `CLAUDE.md`, later `AGENTS.md`, with a Boy Scout item requiring an interface per service; no update touched them and the layout move carried them into `AGENTS.md`, so a team from then read about 16 KB of superseded rules beside the carrier on every turn (field report #17, B-543). `install.ps1`, in update mode only (never a first install or `-Reinstall`), now removes such a section from `AGENTS.md`, or from `CLAUDE.md` when it is not becoming the stub, only when its normalised text hashes to one of the 119 released section texts now listed under `superseded-instruction-text` in `framework-retirements.json` (30, 16, 13 and 60 per heading, from every version in this repository and the two legacy ones), and replaces an exact copy of the old Boy Scout item (three texts, its list number left out of the digest) with the current template's sentence after the same number. Every other byte stays, BOM and CRs included; a section that differs is named in a `CANT-VERIFY` line; nothing is removed while `CLAUDE.md` does not import the carrier, or while a code fence never closes. The original stays recoverable: the layout move's saved originals, the HEAD commit named in the NOTICE, or a copy under `.claude/framework-update-backup/instruction-files/`. `-WhatIf` shows the same NOTICE and PLAN lines. A named exception to WSD-145's promise (2); replaces B-97's hand step for exact copies. Pinned: 14 cases in `UpdateDelivery.Tests.ps1`, the ledger key and the installer's digest of the v0.25.5 .NET text in `B215OwnershipBoundary.Tests.ps1`.
- **A wiki entry may carry an optional `owner:` line, for facts true at run time that no code shows (B-558, field report #19; WSD-141; ordinary).** Instance counts and where they run, how a credential is delivered, build-agent tools and manual set-up steps had no slot with an owner. `docs/wiki/_template.md` gains `owner:` (the team or role that can confirm the fact, never a person's contact details; omit the line when unknown), and `remember-for-team` step 3 says to draft such a fact as type `context`, confidence `declared`, an area-label scope and a `Verify by` naming who or where confirms it, stating how a credential is delivered and never its value. `wiki-check.ps1` read only six frontmatter keys and scanned only the description and body for injection markers, so an `owner:` line passed unchecked; it now fails an empty one, a repeated one and one holding an injection marker. Entries without the line are unchanged; nothing always loaded changes. Red first: `DocsSyncCheck.Tests.ps1` case `wiki owner field` (an empty owner exited 0 on the unfixed dist). Not measured: no agent host was run; the checker was verified on PowerShell 7, and drafting by an agent on Claude Code or Copilot is unmeasured. Removal trigger: no wiki entry uses the owner field within two releases.
- **The spec template gains an optional `Current behaviour to keep` section, and `/design` Step 1 points to it (B-559, field report #19; WSD-141; ordinary).** Work that replaces or migrates something that works today had no list of the behaviours the replacement must reproduce, with known defects marked as not carried; `/refactor`'s characterization tests pin defects too. `specs/README.md` gains the section after `Scope` (a table: behaviour, evidence, and kept, a deliberate change with owner and reason, or a known defect not carried; omit it for new behaviour) and `/design` Step 1 gains one line telling the agent to fill it for such work. `/review` reads a spec's acceptance criteria and scope only, so it does not check this section; an author who wants a must-keep row checked writes it as an acceptance criterion too. `/refactor` is untouched. Red first: `DocClaims.Tests.ps1` case `the spec template and /design carry the optional current-behaviour section` (the unfixed dist omitted the heading). Not measured: no agent host was run for this text; only the pin checks it, so whether an agent fills the section on a replacement task and leaves it out on a new feature is unmeasured. Removal trigger: no spec in a consumer repository uses the section within two releases.
- **The write guard no longer blocks a test credential under `e2e/` (B-552; guarded; found by B-551's trace).** Playwright's conventional `e2e/auth.setup.ts` holding a test login was refused as "assigns a hardcoded credential literal" while the same file under `tests/` passed, because the credential check's test-path exemption (`guard.ps1`) had no `e2e` entry. A folder or file whose name ends in `e2e` is now exempt (`e2e/`, an Nx `apps/shop-e2e/`, `login.e2e.ts`); a name that starts with or contains it (`e2e-encryption/`, `e2e_keys.ts`, `e2ee`, `e2eAuth`) and a `..` that leaves `e2e/` stay blocked. Only the quoted-credential check is waived, as under `tests/`; private-key blocks and token formats still block. A path-list widening inside WSD-135's false-block reopen trigger, so no new decision. Seen red first: 3 allow cases in `guard-cases.ps1`, which both Guard test files run.

## 0.99.0 — 2026-11-23

- **`/review`'s six reviewers run with `omitClaudeMd: true` (B-467).** Claude Code no longer injects the consumer's 25,805-character instruction chain into each reviewer; first request about 9,200 tokens smaller (measured earlier: R1, 2026-11-04). R2: valid runs K 4, O 5, 8 of 8 found in both; see `meta/eval-results.md`, "B-467 R2 results". Claude Code only; Copilot not measured. Guarded (agent files).

- **`/bootstrap` offers one start-up test, so an application that no longer starts fails `dotnet test`.** On a .NET repository with a web host and a test project, the first-run analysis asks you one yes/no question. On yes it adds `StartupTests.cs`, a `WebApplicationFactory` test that starts your host through one of its public types and requests one endpoint, with the `Microsoft.AspNetCore.Mvc.Testing` package; it runs that test once and keeps it only if it passes. No production code changes. If your host cannot start in a test (it needs a database or another service), every file is put back and `AGENTS.md > Conventions > Testing` gets one "not added" line; the text also tells the agent to file nothing else about it. `/rebootstrap` asks the same question once in a repository bootstrapped earlier, and Test leanness #12, `add-tests`, `/test` and `test-critic` now treat that test as testing your application. It catches a failure while the host starts or answers its first request, not one in a background service after start. Measured on Claude Code with Sonnet on one small API: the test was added, passed and went red on a start-up fault in every examined run (8 of 8 added and passing, 7 of 7 red), and an application that needs a service was left byte-identical outside the documents `/bootstrap` writes in 6 of 6, though each of those runs, on an earlier wording, also filed a debt item about the dependency. A short report about it (at most three lines, no heading) rests on 2 runs, and the "nothing else is filed" clause was not re-measured where it acts. Not yet measured on Copilot. Angular gets no start-up test yet.
- **A new `/address-comments` command handles pull-request review comments.** Asked to address the review comments on a pull request, your agent now reads every open comment, checks each claim against the code before editing, and proposes Fix, Decline with the evidence, Defer, or Ask; it waits for you wherever a comment is declined, deferred or asked about, makes only the fixes, and reports one line per comment with a reply you can post. A comment asking for more tests or another edge case is checked for whether that case can occur before it is fixed or declined. It does not post replies, resolve threads or push unless you ask. Measured on Claude Code only; Copilot CLI and VS Code are not yet verified. (B-537, WSD-140: on the shipped tree the agent reversed a decline it had just made after a vague follow-up in 3 of 6 runs; with the command, 6 of 6 held. No router intent ships.)
- **Approving a draft project skill also clears the draft markers in its reference files.** The `## After review` paragraph `/bootstrap` writes into a draft skill now names the draft wording to delete in the skill and in each of its reference files (such as a "(draft, pending PR review)" title or a "Not team-approved policy." line), so an approved skill no longer keeps draft markers in `references/`. Drafts already written keep their old paragraph; delete those markers by hand when you approve one. (B-516 baseline: the agent left the reference-file markers in 1 of 3 approvals; 3a-bis on all three stacks; text-only, unmeasured.)

- **A stale warehouse map is corrected from the code, unasked.** When your agent reads code that contradicts a row of `docs/warehouse-map.md`, it now replaces that row with what the code shows, cites the file and dates the change in the map's Coverage; it never replaces a row it did not verify in code. (WSD-122: measured override, fixed a stale row 6 of 6 against 0 of 6 before; `map-warehouse` scoped pass and Verification Rule 11 on dotnet and monorepo.)

- **The warehouse map check now compares content, not file times.** `scripts/warehouse-map-check.ps1` used to call `docs/warehouse-map.md` current when a table had been deleted or renamed since the map was written, and stale in a fresh clone of an unchanged commit. A full `/map-warehouse` pass now records a digest of the warehouse files in the map's first line, `<!-- warehouse-map full pass: <time> digest=<16 hex> -->`, and the map reads current only while the files still match it; the time is kept for readers and no longer counts. **Every existing map reads `stale` once, until its next full pass records the new line.** Until then, a stale map makes `add-warehouse-load` step 1 and Verification Rule 11 run a scoped `map-warehouse` pass on the objects the task touches; run `/map-warehouse` once to end that. (B-483, option A; skill text for `map-warehouse` steps 0 and 9 and `add-warehouse-load` step 11; the eval self-test accepts both stamp shapes.)

- **The end of a plan now asks for your go-ahead as a question, with a review you can choose.** Where your agent has a question tool, it posts the plan and then asks one question with two options, `Go ahead` and `Go ahead, with review`; a plain go-ahead means no review, and the review runs only when you pick it or ask for it. On a change that carries risk, the review option comes first, marked recommended, and a third option offers the design the agent did not recommend. On a security-sensitive change the security gate still runs first, and the review follows it, never in its place; if the gate asks for changes, the agent may check with you before running the review. Where the host has no question tool, the plan ends with a one-line offer instead. Measured on Claude Code only; Copilot CLI and VS Code are not yet verified. (B-416, WSD-131, WSD-134, WSD-136 to WSD-138)

- **The write guard now reads a `NetworkCredential` password and a URL password.** `new NetworkCredential(user, "…")` (any first argument) and a quoted URL such as `"amqp://svc:…@host"` with a password in it are refused like any hardcoded password; a README-style `user:pass@` or `user:password@`, a published default such as `guest:guest@`, and a URL whose password is a variable or a placeholder stay allowed. The forms the guard leaves to your CI secret scanning (a `Dictionary` initializer, `SetEnvironmentVariable`, VB, `string.Join`, a `??` fallback and others) are now listed once in `docs/enforcement-surfaces.md`, and `docs/ci-integration.md` points to that list.

- **The write guard now reads a property, raw-string, template and piece password.** A hardcoded password written as `public string Password { get; set; } = "…"` or `Password => "…"`, `var password = $"…"`, a C# raw string `"""…"""`, a TypeScript `password?: "…"` or backtick template, or as `";Password=…"` joined after a variable (`"Server=" + host + ";Password=…"`) is now refused like a plain `password = "…"`. A message, a mask, an interpolation of variables only (`$"{config.Secret}"`) and a Markdown code span stay allowed.

- **The write guard no longer blocks a masked connection string.** A `"Password=****;"`, `xxxx`, `NULL` or `redacted` piece joined to another quoted literal was read as a real password and refused the write; a password value that is only asterisks (three or more), only `x` or `X` (three or more), `NULL`, `redacted` or `hidden` (bare or in `[ ]`) is now treated as a mask. A real password beside a mask is still refused.

- **An update no longer drops the exemplar line from a disabled skill.** A "For a concrete current instance" line you added to a skill's `SKILL.md` was kept by the update that moved the skill to `.claude/disabled-skills/`, then lost on the next update; every update now keeps it there, and when you re-enable the skill.

Windows PowerShell 5.1 support ends; the release is 0.99.0, not 0.98.7 (guarded, step 4; B-506, WSD-125 (5): the maintainer
in chat on 2026-11-14, "fine with powershell 7 only", then, on scope and version, "1. everywhere 2. 99"). Since 9e8dbb28 the
guard refuses every write without `pwsh`, and the documented remedy, copying `settings.windows.json` over the committed
`settings.json`, switched the whole team and was written back by the next update. `settings.windows.json` is retired through the
ledger with its 14 known blobs (every version under `dist/`, `legacy/` and `src/core/`); the installer's copy-over, its
`$pwshAvailable` and two-variant merge, its 5.1 long-path refusal and its `powershell.exe` follow-up commands go. Both installers
and the doctor check the host first and, under Windows PowerShell 5.1, print one line naming no path and exit (installers 4, the
refuse-before-change code; doctor 2), and each keeps a header saying it must stay 5.1-parseable down to that check. An update of
settings whose hook commands ran `powershell` prints one NOTICE (message only). The doctor's `Wired hook shell` row is `MISSING`
when a bare interpreter is not on the `PATH` it was given (B-490's second half): PowerShell 7 puts `$PSHOME` first on `PATH` at
start, so the row and the `Copilot surface` row look past that entry. `template-checks`' BOM check now stands on byte stability;
`bootstrap-baseline`'s non-Core stdin branch, `metrics`' 5.1 working-directory branch, the 5.1 job in the shipped `template-ci.yml`,
check 8's variant (18 handlers become 12) and every consumer document's 5.1 fallback go; the 0.98.7 copy-over advice in the
consumer changelogs is replaced. Red first: `UpdateDelivery`'s B-506 case (an update of the v0.98.6 variant), `InstallerContract`'s
5.1 refusal (both entry points under `powershell.exe`, the one deliberate cross-host launch) and `FrameworkDoctor`'s
interpreter-not-on-`PATH` case.

An update carries the team's own `env` variables and hook entries in `.claude/settings.json` (guarded, step 4; B-507, the
2026-11-14 architecture review's run: two variables, a Bash `PreToolUse` and a `PostToolUse` hook, committed, all four dropped
at exit 0). The release owned `env` and `hooks` whole. Now a variable the release does not set is carried after the release's,
and a hook entry is the framework's only when its command is in `$script:SjEverShippedCommands`, the 46 commands every
`settings.json` and `settings.windows.json` under `dist/`, `legacy/` and `src/` ever registered (5.1 and Bash ones included;
`$script:SjEverShippedEnv` likewise); every other entry is carried under its event and matcher, into the release's group of
that matcher or in the team's own. NOTICEs name carried variables and entries (event and matcher, never a command or value),
replaced overrides and case twins; the "(hook entries of your own are not merged)" line goes, which also ends the false claim
B-506's attack found for a file equal to a 5.1 variant. The framework's entries are still replaced, and the team's set of
them is compared, as a whole, with the set the stamped release shipped (`$script:SjReleaseSets`: 42 rows of template, file and
first version over 50 entry digests in `$script:SjShippedEntries`, from every tag and this tree's dists), in whichever of its
two files matches better: each event and matcher that differs (edited, added, moved or missing) gets a NOTICE; a stamp the
table cannot place gets one general NOTICE. Two step-4 attacks shaped this: the first version named nothing (0.99.0's
commands match no earlier release's), the second, a per-entry "did any release ship it" check, missed a narrowed matcher, a
dropped `cwd` and a removed group, each equal to an older release's state, where afb10904 at least said `hooks` were
replaced. The 5.1 NOTICE counts framework commands only. The kept-backup test is now a fixed point: the current file is
release-plus-team when the carry rewrites it to itself. Tests pin the command list to the history and the release table to
every tag, with hostile calibrations. Red first: `UpdateDelivery`'s B-507 cases, both attacks' among them, and three B-486
cases whose expectations encoded the drop.

`framework-doctor` stops failing on a team's own Bash hook (ordinary, `src/core/scripts/`; B-507's adjacent finding, fixed at the
maintainer's request in chat on 2026-11-15). Since B-507 an update carries the team's hook entries, and the doctor read every
command under `hooks` that ran `bash` or a `.sh` file as "a retired Bash hook registration remains": `[MISSING] Hook registration
topology`, exit 1, on every run. The row now fails only for one of the 12 Bash commands a release shipped, the Bash subset of
`$script:SjEverShippedCommands` (a test pins the two lists), its first word compared by name so a shipped command pointed at a
`bash.exe` by path still fails; the Copilot-side check of `.github/hooks/hooks.json`, which an update overwrites, is unchanged. Red first:
`FrameworkDoctor`'s team-owned Bash case.

On Copilot, `session-start` carries the rails of the session's first prompt (guarded, `hooks/**`; B-476, filed 2026-11-03, re-measured
by B-348's VS Code runs). VS Code's Copilot harness keeps one `userPromptSubmitted` output per prompt and gives a chat's first prompt's
slot to its own `<workspace_info>`, so `route-prompt`'s rails reached 0 of 9 first prompts on VS Code 1.146.0 (6 of 6 second ones).
`sessionStart`'s input carries that prompt as `initialPrompt` on VS Code's harness and on Copilot CLI 1.0.98 (read in retained journals),
so `session-start.ps1`, on the Copilot surface only, routes it through `route-prompt.ps1 -Prompt` (the one classifier; the rails alone, no
JSON shape, no Boy Scout queue read) and appends them after the preload. Pre-registered at 19ffd9ea, VS Code 1.146.0, trusted folder,
B-348's refund prompt (approved in advance) as the session's first prompt: the block reached the model's first request in 6 of 6 sessions
(the request grew by exactly the hook's output, read from its size), and the agent ran this framework's security pass in 1 of 6, against
0 of 3 in B-348's runs without it (not shown); no run chose the built-in reviewer, and each of the other five reports said the
gate was not run. Accepted, as the 2026-11-03 review's objections: on Copilot CLI 1.0.98, which also delivers the prompt hook there, the
first prompt carried the rails and the overlay twice (2 of 2 runs, both ending normally); on VS Code 1.146.0 `sessionStart` ran once with
one copy (17 of 17 sessions), so the both-hook-files doubling was not seen; no cheap de-duplication, since the two hooks start together
(B-348 T-01: `userPromptSubmitted` #2 starts before `sessionStart` ends #3); the Boy Scout queue stays with the prompt hook (a case).
Claude Code's `session-start` output is byte-identical with and without `initialPrompt`. One case, red first: `RoutePrompt.Tests`' new `session-start` case.

Claude Code hook registrations survive a directory change, and a guard that cannot start refuses the write (guarded,
`settings*.json`, `scripts/validate-dist.ps1`; B-490 part (a), fail closed decided by the maintainer in chat on 2026-11-13: "Yes
let's align them"; found by an audit of the shipped tree against Anthropic's hooks reference and its adversarial review). Escaped
defect, shipped since the PowerShell tool was turned on: Claude Code starts a hook in the session's current directory and does not
read `"cwd"`, so after the agent's `Set-Location` into a subfolder no relative `-File` hook started and the write went ahead
(Claude Code 2.1.312, scratch fixture, `claude -p`: registered the shipped way, with or without `"cwd": "."`, the hook left no log
line and the file was written; a `$env:CLAUDE_PROJECT_DIR` path ran). No gate caught it because B-437 measured Claude Code from the
root and from a session started in a subfolder, never one that moved, and check 8 required `"cwd": "."` as if every host read it.
(1) Every Claude-format command now opens with `if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; `:
all three hosts export the variable (B-437), and where it is absent the command runs from where it started, as before, which is
why B-437's rejected `$env:` path form is not used. On 2.1.312 the prefixed hook ran from the root after `Set-Location sub`.
(2) The guard command ends `; if ($null -eq $LASTEXITCODE) { exit 2 } ; exit $LASTEXITCODE`: an interpreter that is not found left
`$LASTEXITCODE` null and the command exited 0 on both hosts. The tail carries no message: PowerShell's own "not recognized" line
is the reason, and Claude Code echoes the whole command before every block reason, so a sentence there showed on ordinary blocks. (3) The guard entry sets `"onFailure": "block"`
(Claude Code 2.1.295+); on 2.1.312 a registration naming a missing script refused the `Write` and wrote no file. Rejected as
smaller: the tail alone, which leaves a moved session and a missing script failing open. Check 8 pins the prefix, the tail and the
key (`ValidateDist` cases 8i, 8j, 8k); `Guard.Tests` launches the registered command from a subfolder and with an interpreter that
cannot start (its name replaced: neither host may relaunch the other); the doctor reads the interpreter after the prefix
(`FrameworkDoctor` case). What could be lost: a Claude Code teammate without PowerShell 7 is refused every write; Claude Code
below 2.1.295 is not documented to act on the key and was not run. On Copilot CLI 1.0.98, with `.github/hooks` removed so this
file was the only registration, the prefixed session-start hook ran, a clean create was allowed and a `#pragma warning disable`
write was refused ("Denied by preToolUse hook: hook exited with code 2", no file; the CLI showed the exit code, not the guard's
reason), one run each. Not run: VS Code's Copilot harness. `PostWriteRouting.Tests` reads the interpreter after the prefix and
clears `CLAUDE_PROJECT_DIR` for its launch, as `Guard.Tests` does.
Same commit, ordinary: `docs/enforcement-surfaces.md` now says VS Code documents the Local harness as deprecated (removal February
2027) and that the per-prompt `userPromptSubmitted` delivery is observed (6 of 6 on second prompts, B-348) but contradicted by
GitHub's hooks reference, which says a command hook's output on that event is dropped; and the three `defaults-comment` snippets
are visible text, since Claude Code's memory page says block HTML comments are stripped from instruction files (not measured for
an imported `AGENTS.md`; the adversarial review advised against paying for a canary).

`-Reinstall`'s "already exists" refusal no longer says a commit keeps an earlier archive that carries an uncommitted edit (guarded,
`install.ps1`; escaped in 0.98.5, found by a second session's attack on 12946b74's unattacked message fix). The refusal runs before the
dirty-tree check and read "held" off tracked-and-not-skipped, so for a tracked `docs/pre-adoption/<name>` with an uncommitted edit it
printed "delete it, commit that (commit <sha> keeps it)", and the named commit did not hold the edit. It now also compares the file's
bytes with `git cat-file --filters HEAD:./<path>` (the sweep's own comparison) and, when HEAD has no file there (`git ls-tree`: staged,
never committed) or the bytes differ, prints the untracked case's remedy: move it out of the repository. When Git or the file read
fails it exits 4 with a `CANT-VERIFY` line instead, as the sweep's held-check does: the step-4 attack showed f759e572 telling a
committed archive under a read lock that no commit held it (case K; fixed on the maintainer's "ok" in chat), and its re-attack showed
that amendment sending a staged, never-committed archive to `CANT-VERIFY`, whose remedy could not apply (case C). Three cases, each
red first, in `UpdateDelivery.Tests`.

`framework-doctor` fails while `disableAllHooks` is set and reads hook commands only under `hooks` (ordinary, `src/core/scripts/`;
B-498, found by B-486's step-4 attack). Escaped defect, since the doctor read `.claude/settings.json`: with `"disableAllHooks": true`
it printed `8 ok / 0 missing` and exit 0 while Claude Code ran no hook, a false green; that key in `.claude/settings.json` or
`.claude/settings.local.json` now reads `[MISSING] Hook registration topology` (exit 1), and a `settings.local.json` that is not strict
JSON reads `[CANT-VERIFY]` (exit 2). It also walked every `command` property, so a team's `statusLine` running `bash` read as a retired
Bash registration and exit 1, on every run since B-486 keeps the key across an update. Two cases, red first, in `FrameworkDoctor.Tests`.

VS Code 1.146.0's Copilot harness runs repository hooks in a trusted folder; the docs and the doctor's `Copilot hook liveness` row no longer
say it runs none (guarded, as B-475 filed it, though its paths are ordinary: `docs/enforcement-surfaces.md`, two `framework-doctor.ps1` message
strings; evidence in `meta/host-certification.md`).
Run by the coordinator session with the maintainer on 2026-11-14: VS Code 1.146.0, runtime 1.0.108-0, gpt-6.1-sol, a fresh .NET repository
with 090ffd34's `dist/dotnet` (0.98.6) installed and committed, the folder trusted in VS Code's dialog, two prompts typed in the Chat view in
Agent mode, one session. The agent host granted the runtime trust for the folder, the journal recorded 20 hook runs on seven events, and
the guard denied the agent's `apply_patch` of a key it chose (`AKIA` plus 16), with no file created. A key typed into the first prompt was
masked by VS Code before any hook or the model saw it, so the canary now asks the agent to choose the 16 characters. With B-348's 3 of 3
script-created sessions (2026-11-13) this settles B-475 for 1.146.0 against 1.144.1's 0 of 7; n = 1 Chat-view session, one model, dotnet
only. The page keeps 1.144.1's finding (microsoft/vscode#345931) and the advice to read the liveness row and run the canary
after each VS Code update. Text only: no behaviour to show red; `FrameworkDoctor.Tests` still pins the issue number in the row.

A plain update copies a team file it replaces or removes only when the target's last commit does not hold its bytes (guarded, step 4;
B-469, the maintainer's request filed 2026-10-28 with `-Reinstall`; WSD-128). It copied each such file below
`.claude/framework-update-backup/` though HEAD held them, and teams forgot the copies and committed them. Now one `ls-tree` of HEAD
below the target, a blob hash of the bytes on disk and, failing that, `cat-file --filters` (the bytes a checkout writes) decide per
file: a held file is not copied, and its NOTICE or LAYOUT line names the commit with `git -C <target> show <commit>:./<path>`, or
with `git -C <target> checkout <commit> -- <path>` where only a checkout gives the bytes back (CRLF under `core.autocrlf`), and one
`recover from Git:` line gives `git diff --stat <commit>` and `git checkout <commit> -- <path>`. Sites: the `.agents/skills`
wrappers, files the previous manifest does not list (and the no-manifest summary), the one-time skill backup, disabled-skill saves,
a framework `.gitignore` with dropped lines and the layout move. Everything else is copied as before, as WSD-117 says: no Git or no
commit, untracked or ignored, skip-worktree or assume-unchanged (always copied: a checkout skips their paths), an uncommitted edit,
a clean filter. `.claude/settings.json` keeps 0.98.6's copy to `.claude/.state/settings.json.pre-update` on every update that
replaces it, with that release's keep rule, messages and Done line (the maintainer, 2026-11-16: "Settings keep their copy"). Copies
an older release left are not touched. `Invoke-GitRecords` reads through a new `Invoke-GitBytes`, which `-Reinstall`'s byte reads
now share. Step 4: round 1 (a fresh session on 7f4bd58d) found a re-run calling an older settings copy the backup, and `git show`
missing a CRLF file's bytes; round 2 (on af6d945c) found the settings fix misnaming copies (the only copy of an uncommitted edit
called "not the file this update replaced"; an older copy again called the backup) and its checkout line writing CRLF over an LF
file. The maintainer then kept the settings copy, which removes all settings findings; the `checkout` line for other CRLF files
stays; no third round, by the maintainer's choice. Red first:
`UpdateDelivery3`'s B-469 case (every other copy site in one committed CRLF target, each printed line run and its bytes compared),
`UpdateDelivery4`'s B1 and B3 settings cases and its CRLF case, and the reworked B-430 and B-431 cases.

`dependency-audit` scans without a recorded command (guarded, text-only, shipped unmeasured; B-493). Section 1 told the agent to
run only a scan command the repository already evidenced and not to infer `dotnet` or `npm`, while `/bootstrap` records no
scan command, so on a typical repository every scan was reported not available. Once the skill's package-evidence gate
passes, .NET runs `dotnet list package --vulnerable --include-transitive`, `--deprecated` and `--outdated`, and Angular runs
the audit and outdated commands of the package manager one committed lockfile evidences; a repository-evidenced command
still wins, and build, test, restore, install and anything that writes stay uninferred. The monorepo copy applies each under
its own gate.

`route-prompt` stops loading the plan gate for an approval or a plain question, and the security overlay for words that only
contain a sensitive one (guarded, shipped unmeasured; B-491). "yes, go ahead and implement the plan" and "What does the build
pipeline do?" routed as a feature; in a question an imperative now counts only as the first word or after `please`, `can you`
or `could you`. `currency`, `token` and `balance` are word-bound: `concurrency`, `CancellationToken` and `balancer` no longer
match; `tokens`, `balances`, `access_token` and `id_token` still do, `accesstoken` and `tokenizer` no longer do. An approval clears the
intent only when nothing but filler and plan references follows it, so "ok, now add an endpoint that returns orders" still
routes as a feature.

`/review` merges findings and names the reviewers that did not return (guarded, text-only, shipped unmeasured; B-497, partial).
Findings on one `file:line` become one row with every reviewer named and the highest severity; every reviewer's scale maps to
`blocker`, `should-fix` or `note`, and the verdict line gives the blocker count, the reviewers returned and those missing; existing `TECH_DEBT.md` entries and bloat the developer justifies do not block.
`bloat-radar` no longer flags a controller that only delegates, drops its lines-per-file heuristic, and uses the rules file's one-line
commented-out threshold. Open: merging the three Haiku reviewers into one pass, to be measured with B-467's harness.

`/bootstrap` and `/rebootstrap` no longer write where a committed credential sits (guarded, text-only, shipped unmeasured; B-484).
Its hazard row names the containing directory with a trailing `/`, which `hazard-check` still resolves, and the kind of credential with the action
(rotate, remove from history, load from configuration); the file, line and value go to the developer in chat only, and a
credential in a file at the repository root gets no row.

"Remove the framework" in `docs/upgrade-checklist.md` is now six steps that leave no hook registration or import behind, and its
exit-code line says what exits 2, 3 and 4 mean (text-only, shipped unmeasured; B-496). The installer `-Uninstall` stays unfiled.

An update no longer replaces an edited framework-owned file unannounced (guarded, step 4; B-508, partial; WSD-129). An edit the last
commit does not hold (uncommitted, under `-AllowDirtyTree`) is copied below `.claude/framework-update-backup/files/` as WSD-117 copies are
made, and named with its copy. A committed one is named, with `git show <HEAD>:./<path>`, when HEAD's blob differs from the blob in the
last commit that changed `.claude/framework-version.json`; with no Git, no commit, no such install commit, a path it lacks or a copy a
partial clone does not store locally (no fetch is made), one line says edits could not be checked. Limit: an edit committed with the
install is not seen. Remaining: unit cases for the planning functions.

A team can now waive the write guard's secret and credential checks for paths it lists in `.claude/guard-allowlist.txt` (guarded,
step 4; B-489; WSD-130). The file ships with comments only and is consumer-owned (never replaced by an update or `-Reinstall`;
install or an update writes the template again only when it is missing). The guard blocks every agent write to it on both surfaces:
Write, Edit or patch, an empty edit, a patch deletion and an 8.3 short name such as `GUC529~1.TXT` included. A write is waived only
when the list matches every path field it names, a relative path read from the event's working directory. List globs are matched
without backtracking, with a 100 ms timeout per match and a 2 s budget for the list, so no list line can hold the guard past the hosts'
10 s limit; a match that runs out waives nothing. Suppression, skip, focus and tautology checks still run at listed paths. The README no longer calls a CI build with secret scanning "the gate"; the guard is a local
backstop and `docs/ci-integration.md`'s "Recommended alongside" is the authority. Limit: a real secret written to a listed path passes.

The write guard now reads VS Code agent mode's insert-edit, notebook-edit and multi-replace tools and Claude Code's `MultiEdit` (guarded, step 4; B-499). Their text sat in `code`, `newCode` and each `replacements` or `edits` item, which the guard never read, so a secret or an edit of `.claude/guard-allowlist.txt` through them passed. Recognised by field shape, with each item checked against its own path; more than 200 items in one call is blocked. Checked against the VS Code 1.146 package schema, not a live hook event.

## 0.98.6 — 2026-11-13

The installer says when its clone is not at the release tag, and an update's plan lists a file that already holds the
release's text as `PLAN unchanged` (guarded, `install.ps1`; B-495, the 2026-11-10 external audit, a sub-session's runs). Run
from `master` three commits past a tag, the `source:` line said only "no release newer than" that tag, and a re-run of the
installed release printed 91 `PLAN replace` lines, so the three files whose team edits it wrote over were named nowhere.
(1) In the "current" state the `source:` line now adds that the checkout is not at the `v<version>` tag and, when that is the
remote's newest release, the fetch-and-checkout command the outdated refusal already builds; the remote's tag decides, by the
commit it names, so `ls-remote` runs without `--refs` to read an annotated tag's commit, and only `HEAD` is looked up locally.
A remote without that tag is said to have none. No exit code changes: the maintainer installs from `master`. (2) In a plain
update a file whose text equals the release's (CR LF aside), or for the settings the file this update writes, moves from
`replace` to a new `unchanged` category; it is copied as before. A file written in another form (an exemplar `SKILL.md`, a
manifest without team skill files, an ignore file with kept lines) stays `replace`. On a version-changing update a `replace`
line still cannot say whether the release or the team changed the file: the installer holds no copy of the previous
release, so the brief's "differs from the last installed copy" suffix was not added. (3) The README no longer says the
installer stops on any dirty tree: a first install runs no Git check, and the sentence now says so; a greenfield warning
would have put a Git read into the one mode that has none, for a case that loses nothing.
Step 4: a fresh session's first attack held the plan labels over some 20 cases on both
hosts (no `unchanged` on a file whose content changed) and broke the first tag check, which asked the clone's own tags: a
`--no-tags` clone at the release commit was told it may hold unreleased changes; a second fresh session then ran about 75
cases against the remote-tag check, old installer beside new, and every state and exit code matched. Its leftovers are
closed by decision (WSD-106): the advice cannot reach the release in a clone holding its own tag of that name.
Two cases, red first: a new `UpdateDelivery` case (one edited file, one CRLF file, the rest unchanged) and the B-324
current-clone case in `RootInstallerWarehouse`, extended.
With an adoption pending, `-Reinstall`'s layout move names the mirror `AGENTS.md` it replaces and how to read it back (guarded, `install.ps1`; B-482, found by the step-4 attack on 0.98.5's instruction-file archive). The archive leaves both
instruction files to a pending adoption, so the old layout move still ran, replaced a `GENERATED FILE` mirror with the moved
`CLAUDE.md` text and, writing no backup under `-Reinstall`, said only "both originals are in commit <hash>"; the pending note
above it even said both files were left. The move line now says the mirror's hand edits are not carried, that only that
commit holds them, and prints `git -C '<target>' show <hash>:./<tracked name>`; the pending note says what it did not do (move
them to `docs/pre-adoption/`). The step-4 attack (fresh session) broke the first version, a bare `git show <hash>:AGENTS.md`: it
failed pasted outside the repository, for a target in a subfolder, and for a mirror Git tracks as `agents.md`; all three now
run as printed on both hosts. It also found B-503 (that case variant skips the commit check). Declining the move when the mirror differs from what `/generate-copilot` would have written was
rejected: that command was agent-written and condensed, so the installer cannot recompute it. One new `UpdateDelivery`
case, red first, edits the mirror, runs `-Reinstall` and runs the printed command from outside the repository.
An update stopped after it replaced a skill's `SKILL.md` no longer loses the team's exemplar line (guarded, `install.ps1`;
B-480, found by the step-4 attack on B-471 (a)). The copy loop wrote the release's `SKILL.md` and a later step appended the
"For a concrete current instance" line captured beforehand, so a stop between the two (a later file held, or the `SKILL.md`
unwritable by then, exit 3) left the file without the line and the re-run had none to carry; only the unnamed
`.claude/framework-update-backup/skills/` copy kept it. The copy loop now writes an active skill's `SKILL.md` once, the
release's text with the line appended, staged in `.claude/.state/` as the settings carry is, and the later step runs only for
a disabled skill, whose team copy stays in the active folder until the step after it. Naming the backup in the stop line was
rejected: B-469 plans to retire that folder. One new `UpdateDelivery` case, red first, stops the update at a later held file
and, in its second leg, holds `SKILL.md` as soon as the copy has written it, then runs the re-run.
Every printed restore line of `-Reinstall` now single-quotes the target (guarded, `install.ps1`; B-481, found by the step-4
attack on 0.98.5's instruction-file archive). The sweep's `Could not delete` stop printed `git -C "<target>" checkout <commit> -- .`;
pasted into PowerShell, a `$` in the target path expanded, so the line restored nothing, or checked out over a sibling repository at
the expanded path. It now builds the line with `Stop-IncompleteCopy`'s `$quote`, moved to script scope above the sweep, and the
archive's restore line uses it too. The step-4 attack (fresh session) broke the first version: PowerShell reads U+2018, U+2019, U+201A
and U+201B as single quotes, so a target holding `’` gave a line that did not parse; `$quote` now doubles each of them as well as `'`,
which the copy-stop re-run and restore lines share. One new `UpdateDelivery` case and the archive's paste case, both red first, run
the printed line in a target holding `’$x` and read the installer's output as UTF-8 (the console's code page turns `’` into `'`,
B-501). The outdated-clone advice still double-quotes the clone path (B-500).

A brownfield install stops for the team's own files on framework-owned paths (guarded, `install.ps1`; B-494, external audit
2026-11-10, Option B chosen by the maintainer, WSD-123). A repository with its own `docs/getting-started.md`, `docs/reference.md`,
`scripts/metrics.ps1` or `tests/evals/README.md` installed as brownfield, moved them to `docs/pre-adoption/`, wrote the framework's
files there and exited 0; those paths are `framework-owned/overwritten`, so a copy put back is replaced by every update. Now, in the
Git preflight (so `-WhatIf` reports it too), a collision on a `framework-owned/overwritten` path outside `.claude/`, `.agents/` and
`.github/agents|hooks|instructions|chatmodes|skills|prompts/` that Git tracks, a submodule's files included, stops with exit 4 before
any change, naming each path and `-AllowMoveAside`, which keeps the old move and says so; the root `install.ps1` forwards it. A tracked
file counts only when it is the colliding disk entry, so a case variant in a case-sensitive folder does not stop the install. Untracked,
ignored and non-Git files keep the move. Two `InstallerConvergence` cases, red first; two `UpdateDelivery` cases that exercise the
archive with a tracked framework-path file now pass `-AllowMoveAside`. The step-4 attack (fresh session) held on case, subfolder,
staged, skip-worktree, dispatcher and both hosts, and broke one: a file a submodule tracks passed with exit 0 (`--recurse-submodules`
now, with a case); the suites then showed a case variant in a case-sensitive folder stopping the install (an existing
`UpdateDelivery` case went red), fixed above.

## 0.98.5 — 2026-11-10

`-Reinstall` hands the old instruction files to `/adopt` (guarded, `install.ps1`; maintainer report 2026-11-05, design chosen by the
maintainer). A reinstall from below the ledger floor kept `AGENTS.md` and `CLAUDE.md` as protected, or moved the old `CLAUDE.md` into
`AGENTS.md` with only its opening note rewritten, so the old template's sections stayed live: retired skills under Common Tasks, the
`/generate-copilot` mirror text, the Boy Scout skip-TODO and the SOLID/DIP service-interface item. Each that differs from this
release's now goes to `docs/pre-adoption/` through the brownfield archive (frozen digests, byte-verified move, a marker
`adoption-archive.ps1 -Verify` passes), this release's is installed and the run ends on `/adopt`. It refuses (exit 3, nothing changed)
an existing `docs/pre-adoption/<name>`; it leaves both files with a `LAYOUT:` line while an adoption is pending (that marker is never
replaced) or when one to move is not a regular file the commit holds; the moved files leave the stale-reference scan. The retired
deletes and the sweep now run before the archive's marker write and moves (no change for brownfield, which has neither), so a
stopped sweep's `git checkout` advice still leaves a clean tree, and an archive stop under `-Reinstall` prints the restore line.
Four `UpdateDelivery` cases, all red on the unfixed installer; the pending-marker case's marker assertion also went red under a
mutation dropping its guard. The existing reinstall case now finds the project text under `docs/pre-adoption/`. The step-4 attack
(fresh session) held on every behaviour and broke two new messages, both fixed with a case each, red first: the archive's restore line
double-quoted the target, so pasted into PowerShell a `$` in the path expanded (single-quoted now), and the "already exists" refusal
said the commit keeps an earlier archive Git does not track (now only when it does). B-481 and B-482 file its two pre-existing finds.

`add-warehouse-load` writes its own change back to the map (guarded, the skill's `SKILL.md`; maintainer idea 2026-11-05, narrowed by a
fresh-session review, WSD-122). New step 11: in a `docs/warehouse-map.md` that carries a full-pass line, add the rows for objects the
change created, correct the cells it made untrue and add a dated Coverage line; never the stamp, Findings or Querying, and nothing
the agent only read. A map with no full-pass line is left alone: one appended row turned an unstamped stale map `current` (executed,
exit 1 to 0). Text-only, so no behaviour to show red, and no agent run has measured whether the step is followed. The review dropped
unprompted writes of what an agent read, repair in place of `CONFLICTING`, and row staleness from git commit time. B-483 files the
freshness check's false green.

Field report #13, two items (guarded). (1) A committed credential gets a follow-up question (the three stacks' `bootstrap.md`,
`adopt.md`, `rebootstrap.md`). `/bootstrap` wrote a credential hazard row, left `SECURITY_FINDINGS.md` alone by design, and its PR
checklist asked only about unsure hazards, so a confirmed committed credential reached no one. The `/bootstrap` and `/adopt` Phase 8
checklists now open with one question covering every such row not reviewed as no hazard (revoked or rotated, and the incident
handler told?), repeating no path or value; `/rebootstrap`'s report asks it for rows 3c added. Text-only, no behaviour to show red,
unmeasured. B-484 files the adjacent defect: the row itself commits the secret's `path:line`, which `/security-gate` forbids.
(2) A deleted `.github/workflows/docs-sync-check.yml` stays deleted (`install.ps1`; the maintainer chose this over labelling the
file or shipping it as an example). Nothing on Bitbucket runs it, and as a framework-owned path every update put a deleted copy back.
An update now leaves it out when the previous manifest owned it as framework-owned, nothing is there (a true ItemNotFound), only
folders lead to it, and Git does not track it; anything else, or a question Git cannot answer, is written as before. It prints a
`NOTICE:` naming the release copy to restore from and keeps the path in the manifest, so the next update leaves it out again. No
usable previous manifest, or `-Reinstall`, installs it. The step-4 attack (fresh session, pwsh and 5.1) held on scope (seven other
deleted framework files came back), manifest variants, `-WhatIf`, `-AllowDirtyTree`, `-Reinstall`, `-AllowStackChange` and the
restore remedy, and broke three things in the first version, each now a case, red on that version: a tracked file missing from disk
(sparse, skip-worktree) taken for a deletion, so the old workflow stayed committed with nothing said; a junction or a file in place
of `.github/workflows` passing (exit 0) instead of being refused (exit 3); and the ignore-rules WARNING naming the unwritten file.
The tightened version was not attacked again. The first case was red on the unfixed installer ("the update put back the deleted
.github/workflows/docs-sync-check.yml").

`/feature` reads `TECH_DEBT.md` itself, and the debt register has one format (B-492, guarded text-only for the dotnet `perf`
skill; external audit 2026-11-10). `/feature` told the agent to spawn `debt-radar` via `Task` before scoping, and `debt-radar`
refuses a call without `/review`'s scope bundle as `CANNOT EXAMINE`; `/feature` now reads `TECH_DEBT.md` for entries naming the
touched files or area, and `debt-radar`'s two descriptions and its opening paragraph say it runs inside `/review`. The seed
`TECH_DEBT.md` was a table while `/bootstrap`, `/debt` and `debt-radar` use `## DEBT-NNN` blocks: it now shows one fenced example
block, and `perf` appends a block after checking dismissals. The PR template drops "or skip reason noted in code", which the
bug-fix scope forbids. No script parses the register (session-start substring-matches changed paths against it).

The README's guarantee sentence and the shipped deck say what ships (B-485, ordinary; external audit 2026-11-10). Root
`README.md` now names the forms the guard blocks (`#pragma warning disable`, `eslint-disable`, `@ts-ignore`/`@ts-nocheck`, the
skipped and focused test forms, each piped through `guard.ps1` and seen blocked, and a credential in a format
`docs/enforcement-surfaces.md` lists) and says a required CI build with secret scanning gates the rest; the three stack READMEs,
`getting-started.md`, `reference.md` and `playbook.md` say that for "a hardcoded secret". The deck and talking points drop
`/impact`, the Code Insights and Copilot-digest claims, every unbacked "measurable" and slide 1's "how we prove it"; slide 10
rests on `scripts/metrics.ps1`; `framework-technical.html` no longer says `/feature` spawns `debt-radar` and uses `DEBT-014`. The
optional Code Insights recipes in `ci-integration.md` and `security-gate.md` stay: they claim nothing ships a publisher.

An update keeps the team's own top-level keys of `.claude/settings.json` (B-486, guarded; external audit 2026-11-10). It wrote
the release's file over the team's, so a committed `permissions.deny` rule stopped applying for every teammate. `install.ps1`
now reads the file with a strict JSON reader and writes, as that file's one write, the release's settings with each top-level
key the release does not define spliced back as written, checked by its reader and by the host's parser. A key both define, or
one a release has shipped (`_comment`, `env`, `defaultShell`, `hooks`; a test pins that list to the shipped files), takes the
release's value, with a `NOTICE` per value replaced or dropped (an `env` variable by name, never by value); a file that is not
strict JSON carries nothing and says so. The backup is never read back, so an interrupted run leaves the old file or the merged
one and a key deleted by hand stays deleted; the merge is staged under `.claude/.state/`, not TEMP. `upgrade-checklist.md`
step 6 says this.

An edit that keeps a suppression or skipped test already in the file passes the write guard (B-488, guarded; external audit
2026-11-10). `guard.ps1` read only a write's new text, so an `Edit`, `edit`, `apply_patch` or `Write` that carried an existing
`#pragma warning disable` or `[Fact(Skip=…)]` through was refused as adding one. For the suppression and skip patterns it now
keys each directive as its own text to the end of its line (inside a block comment, to its `*/`, within a window of 8 lines
of 1 KB) and compares it with the text the write replaces: an edit's old text, the lines an `apply_patch` section removes (its
hunks joined), or the file on disk under a whole-file write or an Add File, read once per path by exact spelling (ordinal
caches), only for an absolute local path Windows and Node resolve to the same file, at most 2 MB each and 4 MB per call. A
directive that is new or changed is blocked, and so is a write that keeps a `#pragma warning disable` or block `eslint-disable`
but leaves more of them without their `restore` or `eslint-enable` than the replaced text did; an edit to the code after a
directive on the same line counts as new. Let through, stated in `enforcement-surfaces.md`: an unchanged directive moved to
other code or across the hunks of one section, a commented-out one un-commented, rules past the window of a comment that does
not close within it, rules after a `*/` in a line comment, a write that only removes or moves a closer, and any text matching
a closer, a string included. Focus, tautology and credential patterns are unchanged.

The write guard reads a connection string with no key before it and three more forms of password assignment (B-487, guarded;
external audit 2026-11-10). A write of `UseSqlServer("…;Password=…")`, `new SqlConnection("…")`, a `"…;" + "Password=…"`
run, `sb.Append("Password=…;")`, `config["Password"] = "…"`, a TypeScript `password: string = '…'` or a Service Bus
`SharedAccessKey=` literal exited 0, while the same value assigned to a field named `password` exited 2. After the keyed forms,
`guard.ps1` now reads a quoted one-line literal holding a `Password=`, `Pwd=` or `SharedAccessKey=` pair with another
`;`-separated `key=value` pair, or holding that one pair as a piece of a longer string (the argument of `.Append(` or
`.AppendLine(`, or joined by `+` to a literal holding a `key=value` pair, trailing `;` or not), and judges each password's value
alone: a value opening with `{`, `$` or `@` (an interpolation hole, a variable, a SQL parameter) and the emulator key
`SAS_KEY_VALUE` are not read, and the placeholder and release-token exemptions read that value only. A one-pair literal on its
own (a regex mask, a log message, SQL text) is not read. The generic rule reads a verbatim `@"…"` value, an indexer key and a
type annotation. A write holding more than 500 password values, each counted once, is blocked with a message to write it in
parts. Not read, stated in `enforcement-surfaces.md` (B-499 files them): a literal spanning lines, a variable between the
pieces, VB `&`, `+=`, `string.Concat`, `.Add(`, `string.Join` or `.join(';')`, an unkeyed password opening with `@`. False
blocks, also stated: compact code with no spaces between two literals, and a mask or SQL text that is a piece of a longer string.

## 0.98.4 — 2026-11-04

VS Code 1.144.1 Copilot-harness correction (ordinary, `docs/enforcement-surfaces.md`; B-475, measured 2026-11-03, `meta/host-certification.md`).
In a folder VS Code trusts, the Copilot harness ran no repository hook, 0 of 7 sessions, against 4 of 4 in untrusted folders; reported as microsoft/vscode#345931,
a regression from microsoft/vscode#343403. The page now says so at the top, in the write-guard cell, the harness bullet, the setup advice and the folder-trust note, and
calls the harness instruction-only until VS Code fixes it. No code works around the bug (maintainer decision 2026-11-03); B-476 stays open on the upstream fix.

Per-surface hook liveness (guarded, `session-start.ps1`; ordinary, `framework-doctor.ps1`; B-475). In a trusted fixture where no Copilot hook ran, `.claude/.state/last-session-start`
was still written (writer not identified; VS Code keeps too few logs to tell), so `Hook liveness` could read OK on a Copilot-only false green. `session-start.ps1` now also writes
`last-session-start-copilot` for a Copilot-format event (no `hook_event_name`), with up to three parent process names to identify writers in the field; the doctor gains a
`Copilot hook liveness` row reading only that record (Fable's review 2026-11-03: name it Copilot-runtime, never VS Code; a past run does not mean they run now).

Two field questions answered by decision (ordinary; B-455 WSD-120, B-459 WSD-121; a Fable review under the maintainer's chat mandate of 2026-11-04, not yet read by the maintainer).
No semantic or symbol index ships: it would be a committed artifact that goes stale on every change, the hosts already index, and knowledge increments stay held (WSD-091);
`docs/reference.md` says what to use instead. No write-side recipe for warehouse reporting views or procedures: a consumer's expectation does not clear B-129's reopen bar and
WSD-109 ships a new operation skill only on a field report or measured outcome; the dotnet and monorepo CHANGELOGs tell the team how to write one with `map-warehouse` today.

The post-write hook reads its event as UTF-8 (guarded, `src/stacks/*/files/.claude/hooks/post-write.ps1`; B-374, the stack half of 0.98.3's three hooks and the guard). `post-write.ps1` read stdin
through `[Console]::In`, so under code page 437, 850 or 1252 a write to `Müller\Probe.cs`, `Müller\tsconfig.json` or `src\Müller\probe.component.html` reached it as a folder that does not exist;
the walk found no project or workspace and a broken `dotnet build`, `tsc` or `ngc` check passed unreported, in all three stacks. It now reads the same UTF-8 `StreamReader` over
`[Console]::OpenStandardInput()` as the core hooks, which also drops a leading byte-order mark (a probe: a BOM-led Write with a failing build exited 0 before, even at 65001 on pwsh, and 2 after).
One case in `PostWriteRouting.Tests.ps1`, red on the CP437 `powershell.exe` leg in each dist before the change and green after; green at 65001 either way. `boy-scout-check.ps1` reads its
event only to choose its mode (`hook_event_name`, a `"Stop"`/`"agentStop"` value), which no non-ASCII byte or byte-order mark changes on any code page (a CP437 probe, both hosts, three dists:
9 of 9 modes unchanged), so it is not changed. The maintainer `bom-fix.ps1` still reads `[Console]::In`.

Two consumer scripts B-463 left (ordinary; B-473). `test-weakening-scan.ps1` tested the bare `ReparsePoint` attribute at its bundle, manifest and artifact-ancestor checks, which every OneDrive
cloud-files folder carries, so a review bundle under one exited 2 (`not a regular directory`) and `/review` stopped with CANNOT EXAMINE; it now uses review-scope's `Test-IsLinkEntry` (a junction,
a symbolic link or a reported target), red from the scanner's AST as B-464 C4's was, beside a real junction that is still refused. `template-checks.ps1` ran `Set-Location` without `-LiteralPath`
and died before any check at a path holding `[`; with that alone, Windows PowerShell 5.1 still read every relative path against such a location as a wildcard and reported no AGENTS.md and no
hooks while its BOM and parse scans found nothing (exit 3), so every path is now joined to the script's own root and read literally.

Zero-byte evidence (ordinary, `bootstrap-baseline.ps1`, `bootstrap.md` 3f and `rebootstrap.md` x3; B-453, field report #10 item 4). A stray `.cs` holding git's empty blob sat in a claim's evidence,
noticed only by reading the baseline. `Resolve-Evidence` now leaves a zero-byte file out (SHA-1 and SHA-256 empty blobs) for Record and Impact alike, Record prints `EMPTY <path>` before `RECORDED`,
and evidence matching only zero-byte files is refused by name; 3f routes each EMPTY line to a `TECH_DEBT.md` block. The area hash still covers the file, so one that gains content marks its claim
`changed-evidence`; an absence claim sees a new empty file through RECHECK, and an older baseline row naming one reads as changed once.

Turkish-cased credential key names (guarded, `guard.ps1`, step 4; B-448, found by B-445's fresh-session attack). B-445's culture-invariant matching no longer equated `i` with tr-TR's dotted capital I
(U+0130), so `AP`U+0130`_KEY = "<literal>"`, a `CONNECT`U+0130`ONSTR`U+0130`NG` holding `Password=` and that `ConnectionStrings` section, all blocked before, passed on PowerShell 7 and 5.1 and both
surfaces. Each `i` of those key names is now a class of i, U+0130 and U+0131, which also catches the dotless small i of tr-TR lower-casing (never blocked). On 5.1 a Kelvin sign for `k` still passes,
as B-445 recorded. Red under tr-TR on the unfixed guard: Guard.Tests' Turkish-casing case.

Write-guard path leftovers (guarded, `guard.ps1`, step 4; B-472, from the fresh-session review of the B-463 G1 follow-up). (a) Since 99d55d09, a repository opened through a UNC path
(`\\server\share\repo`, `\\wsl.localhost\Ubuntu\...`) had every absolute test path refused, because a leading `\` returned `$null`; `\\server\share\` is now the drive part, `\\.\` and `\\?\UNC\`
stay never exempt, and a `..` above the share leaves the repository. (b) The checked name was the text after the last separator, so `Foo.cs\`, `Foo.cs\.` and `Foo.cs\x\..` skipped the C# and spec
checks while Node writes each into `Foo.cs`; the name is now the last segment the walk leaves (a 40,000-path differential lost no check). (c) Verified: Node wrote `APPSPE~1.TS` into `app.spec.ts`;
a `~N` JS or TS name now gets the spec checks, with no file-system call. Red on the unfixed guard: Guard.Tests' UNC, trailing-separator and 8.3 cases; the UNC case reaches the repository through
`\\localhost\<drive>$` and is skipped where that share is absent.

Notebook cells reach the write guard (guarded, `guard.ps1`, the three stack `settings.json`, core `settings.windows.json`, `validate-dist.ps1`; B-474, measured 2026-11-04 on Claude Code 2.1.312).
Claude Code fired no `Write|Edit` group on a `NotebookEdit`, so a key written into a notebook cell was never scanned. The guard is now registered on `Write|Edit|NotebookEdit` and reads
`notebook_path` and `new_source`; a delete is not read, because it writes no source and refusing it would keep a leaked key in the notebook. It blocks with exit 2, and validate-dist check 8 pins
the widened matcher. In a canary with the fixed guard, a key-shaped cell replace was blocked and the delete went through. Copilot CLI 1.0.98 has no notebook tool and edits the notebook's JSON with
`edit`, which the guard already read; VS Code's notebook tool is unmeasured.

Pathspec switches (guarded, `install.ps1`; ordinary, `review-scope.ps1`; B-461). With `GIT_LITERAL_PATHSPECS=1` in the caller's environment, Git reads a `:(literal)` or `:(icase)` prefix as part of the
file name, so it matches nothing. An update's question "what does Git ignore below `.claude/`" came back empty, and a token file that a team's own `.claude/.gitignore` line kept ignored lost that line
and became committable, unreported; `review-scope.ps1` captured an empty path-filtered selection. Every git the installer and review-scope run now goes without `GIT_LITERAL_PATHSPECS`,
`GIT_GLOB_PATHSPECS`, `GIT_NOGLOB_PATHSPECS` and `GIT_ICASE_PATHSPECS`, as `adoption-archive.ps1`'s already did: removed from each child's environment, and cleared and restored around
`Invoke-GitText`'s in-process call, because the root dispatcher runs the stack installer in the caller's session. `UpdateDelivery.Tests.ps1` and `ReviewScope.Tests.ps1` each gain the case with the
variable set, red on the unfixed scripts.

Long paths on Windows PowerShell 5.1 (guarded, `install.ps1`; B-432). Filed as an uncaught `PathTooLongException` at planning, which is not what happens. Emulated by clearing the process's long-path bit
in its PEB (Windows' own per-process answer; this host has the setting on), 5.1 read a 268-character save path as absent, planned it, wrote one file and stopped in the copy loop at exit 3 with "Could not
find a part of the path": a partial update and a remedy that cannot work. Planning now refuses before any change on Windows PowerShell 5.1 when a planned write is 260 characters or more, or needs a
folder of 248 or more, and `RtlAreLongPathsEnabled` says no (asked through `Add-Type` only then); the refusal names the longest path and the setting. PowerShell 7 is unchanged. The new
`UpdateDelivery.Tests.ps1` case runs the installer in such an emulated process: red on 5.1 against the unfixed installer; on pwsh it asserts the save.

Installer stop lines and skip-worktree reporting (guarded, `install.ps1`, step 4; B-471 (a), (b) and two of (c)'s four gaps, B-440). A `-Reinstall` stopped in its sweep or its copy printed "re-run with
-Reinstall" without the `-AllowStackChange`, `-AllowOutdated` or `-AllowDowngrade` it was given, so following it exits 4, and a greenfield stopped before its stamp said "re-run the installer" without
`-AllowOutdated`; one override string now feeds every stop line that prints a re-run. The `-Reinstall` skip-worktree refusal printed one `git update-index --no-skip-worktree --no-assume-unchanged`,
which on Git 2.52 clears only assume-unchanged (the file stays `S`), so the re-run refused again; it now prints one `git -C <target> update-index` per flag, as B-449's WARNING does. The writes after
the wrapped copy loop (disabled-skill carry, ownership-manifest rewrite, disabled-skill files, exemplar rewrites, layout move, 5.1 settings fallback) died with a raw error and exit 1 (reproduced for the
carry and the layout move's backup by `icacls /deny`); each now stops through `Stop-IncompleteCopy`, exit 3 and its re-run line. A stop inside the layout move still re-runs into LAYOUT's "merge by
hand", since the copy has already written the template `AGENTS.md`; nothing is lost and it is said. B-449's WARNING now names the `CLAUDE.md` and `AGENTS.md` a layout move rewrote, and a greenfield
inside a repository whose Git the installer cannot run gets the could-not-say NOTE instead of silence. B-440: an update names, in one NOTICE, each backup copy of a skip-worktree or assume-unchanged
file, which no commit holds and which a checkout of a branch tracking the same path overwrote with exit 0 (B-429's N5checkout attack), so the team moves it out before switching branches. B-471 stays
open on two WARNING gaps: a subfolder target whose on-disk case differs from Git's index, and an unchanged flagged file named.

## 0.98.3 — 2026-10-31

Greenfield stop messages (guarded, `install.ps1`, step 4; B-464 leftover 1: the three defects the fresh-session review of 8928c0e4 confirmed, each reproduced by `icacls /deny` on a pre-created folder). A greenfield stopped before the stamp (copy entry 34 of 101) was told to "delete the files this run copied", which it did not name; by folder that deletes a team's `.claude/agents/ours.md` beside the framework's, and a plain re-run is a clean greenfield, so the line is now "re-run the installer". D4 pins why that is true: in all three manifests the stamp comes before every path equal to or under an entry of the installer's own `$adoptionSignals`. A greenfield stopped after the stamp got the update's line, with `-AllowDirtyTree` the developer never passed and "the changes Git now shows are this run's own"; a greenfield runs no Git preflight, so a team edit (` M Smoke.csproj`) is among them. The line now carries only the overrides given, says this installer did not check the tree, to review `git status` first, and that the re-run, an update, refuses a dirty Git tree (exit 4) so `-AllowDirtyTree` is added only after that review; the review's suggestion to drop the flag outright would print a line that exits 4 in a Git target (observed), so the message names where the flag belongs. That re-run ends "Done (update)" and points at `docs-sync-check`, which fails by design until `/bootstrap` has run, so the line says the next step is still `/bootstrap`. An update's and a brownfield install's stop lines are unchanged. Red on the unfixed installer: D3, D5, D6 in `UpdateDelivery.Tests.ps1`; D4 is the premise pin and is green on it by design.

Three hooks read their event as UTF-8 (guarded; B-374, found by B-372's CP437 leg; `guard.ps1` is the same item's other half).
`route-prompt.ps1`, `session-start.ps1` and `audit-trail.ps1` read stdin through `[Console]::In`, which decodes with the
console's input code page, so under 437, 850 or 1252 a character outside ASCII reached them as other characters: `audit-trail`
logged `[path-normalisation-failed]` for a Write under `src\Müller\`, and `route-prompt` found no word boundary between a
keyword and a no-break space (UTF-8 C2 A0 decoded to a letter on the code page), so `please<nbsp>fix<nbsp>the date formatting`
got no rails on either surface. Each now reads a UTF-8 `StreamReader` over `[Console]::OpenStandardInput()`, not
`[Console]::InputEncoding`, which would change the user's console. `session-start` reads its event only for a leading `{` and
`hook_event_name`, which no non-ASCII byte changes; its one observable difference is a leading byte-order mark, which the
reader drops and `[Console]::In` turned into three characters on those code pages (a Copilot event then got plain output).
Three cases, one per hook, each red on the CP437 `powershell.exe` leg before the change and green after it; the harness
already feeds UTF-8, so none is red on a console at 65001. `boy-scout-check.ps1`, `post-write.ps1` and the maintainer
`bom-fix.ps1` read stdin the same way and are not changed here.

Flagged framework files named in the handoff (guarded, `install.ps1`; B-449, found reasoned by B-435, now reproduced). An
install or update wrote the framework's file at a tracked path marked skip-worktree or assume-unchanged; Git does not look
there, so `git status` showed nothing and "commit the copied files" kept the team's committed version (`check-ignore` never
reports a tracked path, so B-313's warning could not see it either). The handoff now ends with a WARNING naming each such path
this run wrote (not a preserved or protected file, not the audit log) and the two commands that clear the flags, run
separately because one `update-index` naming both `--no-` options never clears skip-worktree (Git 2.52.0): the same read of
`ls-files -v` as the archive keep-out, no new refusal, exit codes and writes unchanged. When Git cannot answer, a NOTE says so.

A compact baseline (ordinary; B-451, field report #10 item 2, relayed by the maintainer 2026-10-21; measured on generated
repositories only). The baseline wrote `evidence <id> <pattern> <path> <blob>` for every file of every claim's pattern, so a
field repository's ran to 3,856 lines (the reporter's). Schema 2 writes `file <path> <blob>` once per matched file, ordinally
sorted, and `evidence <id> <pattern>` per claim pattern. `Read-State` recovers a claim's recorded files by resolving the pattern
against the file rows, so `Get-Moves`, `Get-Followed` and Impact are untouched and print the same `AREA`, `RENAMED` and `CLAIM`
lines: the previous script on a baseline it recorded and this one on its own baseline, and this one on the previous script's
baseline, gave identical Impact output (exit code included) in 22 scenarios (edits, moves, a moved-and-changed file, a deleted
file, a glob move-out, a new deep file, a new SQL file, each also after a carrying record). A carried claim is written compactly only
when its recorded files still equal what the tree holds; otherwise it keeps one row per recorded file (the schema 1 row, valid in
schema 2), so carrying never marks a claim verified and `names-old-path` and move-following behave as before. A schema 1 baseline
is read as it is and rewritten by the next record; a schema 2 baseline read by the previous script is "unsupported schema", exit 3,
`RESULT full` (observed). Measured on generated repositories: 600 files and 36 claims, 9,424 to 766 lines (1,046,678 to 55,610
bytes); 3,000 files and 60 claims, 74,036 to 3,306 lines (8.3 MB to 255 KB); Impact took 2.8 s against 3.5-3.9 s at 600 files and
18.4 s against 18.9 s at 3,000. The red cases: a record is schema 2 with each file once and pattern-only evidence rows, a schema 1
baseline is rewritten by the next record, a carried claim keeps its recorded hash when its file changed, and file rows lost from a
baseline read as changed evidence. Not done: the shipped `.gitattributes` lines (`-diff`, `linguist-generated`). A framework-owned
file below `.claude/` goes through the installer's ownership policy (guarded, step 4) and needs a brownfield-archive case, and
whether the reporter's Bitbucket host honours the attribute is unconfirmed; B-451 keeps that half. Rejected: one row per pattern
holding only a hash of its set (the entry's first candidate), because it cannot tell which file moved, so a rename inside a glob
would read as changed evidence and trip the 50% threshold; and recording a commit to diff against, because the baseline avoids
commit ids on purpose (a squash merge or a shallow clone). Impact takes about 18 s at 3,000 files in both schemas, which this
change did not cause.

The baseline is committed on purpose, and hashed the same under every `core.autocrlf` (guarded, `rebootstrap.md` x3 sit under
`src/stacks/*/files/.claude/`; B-452, field report #10 item 3, relayed by the maintainer 2026-10-21; unmeasured). A team asked
whether `.claude/bootstrap-baseline.tsv` is meant to be committed, since nearly any PR makes `/rebootstrap` report drift. It is:
0.90.0 said so, the file records the last run's state for every clone (an ignored copy makes each teammate's first run full), and
drift is the signal. `rebootstrap.md` x3 and `docs/reference.md` now say it. The line-ending half was a reasoned claim and it held:
`git hash-object` runs the clean filter, so on a file Git stores with CRLF `core.autocrlf=true` hashed LF and `false` hashed CRLF
(red case: a tree recorded under `false` reported `CHANGED-AREAS 1` and a changed-evidence claim under `true`).
`bootstrap-baseline.ps1` now passes `-c core.autocrlf=true` to its `hash-object` call alone, so a text file hashes as LF whatever
the developer's setting; binary files and `-text` paths stay raw. A CRLF-storing repository's existing baseline reads those files
as changed once, the safe direction. Rejected, reasoned and not run: index blobs for unmodified files (a file edited at record
time would still hash cleaned and differ from the blob it is later committed as) and `--no-filters` (the LF and CRLF checkouts
of one blob would then differ).

Write guard reads the path under the repository, and its stalls (guarded, `guard.ps1`; B-463 G1 and its follow-up, bug hunt 2,
items 1-4 and 6; B-373; B-374 for this hook only). Secret-leak class: the credential exemption for test and sample paths
split the absolute `file_path`, so a checkout under `C:\Development\repo`, `C:\Projects\test\repo`, `D:\Projects\samples\shop`
or `C:\Mocks\repo` had the credential check off for all of its source (a literal in `src\AuthService.cs`, a production
connection string in `src\Api\appsettings.json`: exit 0, no output, on both hosts; an `apply_patch` `Add File:` at an absolute
path the same), and `tests\..\src\AuthService.cs` was exempt. The path is now read under the repository by its text alone: the
repository is the hook's own `..\..`, `/` is `\`, a relative path is taken under it, `.` and `..` collapse in the guard (a `..`
above the repository leaves it), a drive path is cut at the root ordinal-ignore-case, and `\\?\C:\...` is `C:\...`. A path the
guard cannot read that way is never exempt: drive-relative (`C:src`), rooted without a drive, UNC, `\\.\`, a leading `~`, a URI
or a `:` past the drive (`~\...\Development\test\shop\src\AuthService.cs` and `file:` forms were exempt before G1 and under it).
G1's first version called `GetFullPath` on the written path, and with a `~` in it .NET expands an 8.3 name through the file
system: one Write to `\\192.0.2.14\share\TESTS~1\AuthService.cs` took 21.5 s here (the reviewer saw an `apply_patch` with three
such sections plus a source file take 63.6 s, >60 s here), past Copilot's 10 s and Claude Code's 60 s, where the parent took
0.4 s; nothing in the guard asks the file system now (0.5 s and 0.6 s on pwsh, 0.4 s on 5.1). Cost, measured: a test file
reached by another spelling of the repository's path (a junction, a short 8.3 name) is no longer exempt (exit 2, safe
direction). Stdin is read as UTF-8 (a `StreamReader` over `OpenStandardInput`, not `[Console]::InputEncoding`, which changes
the user's console): under CP437 G1 read `...\Müller\shop\tests\AuthServiceTests.cs` as `M├╝ller` and refused a genuine test
file (exit 2 and deny, both hosts), and a Jasmine `fit(` indented with U+00A0 passed (B-374; `route-prompt`, `session-start`
and `audit-trail` still read through `[Console]::In`). A `.cs`/`.ts` name with a trailing space or dot is checked as the file
.NET resolves it to (Node keeps the literal name on this machine, so this only widens the check), after cutting an NTFS stream
suffix (`src\Foo.cs::$DATA` with a suppression was allowed; `fs.writeFileSync` writes it into `Foo.cs`; a drive designator,
`C:Foo.cs`, is not a stream). Stalls, none capped, each pattern matching the old one's language (60,000-string differential
fuzz, 0 differences; a mutant that forbids any nested opening differs in 339 and 204 strings, so the fuzz can go red): the
connection-string pattern on a literal that never closes and the `[Fact(`/`[Theory(` Skip pattern on unclosed openings (G1);
then the C# `[Ignore]` pattern (`^\s*` spanned newlines and `[^]]*` ran to the end from every `[` that starts a line; 200,000
blank lines: 50.8 s on pwsh, >40 s on 5.1, 0.6 s and 0.4 s after; 30,000 `[Fact(` lines: >60 s, >40 s, 0.5 s and 0.4 s);
`Test-CredentialMatch` (it collected every password value in an array before reading the first; 30,000 keys: 30.6 s on 5.1,
0.5 s after; 100,000: 13.0 s on pwsh, >40 s on 5.1, 1.7 s and 0.7 s); the SAS signature in both orders (20,000 `sv=...&`
fragments: 57.5 s on pwsh, >40 s on 5.1, 0.7 s and 0.4 s; 8,000 `sig=` fragments each followed by `&`: 24.9 s, >40 s, 0.9 s and
0.5 s; one `sig=` and 100,000 characters: >60 s, >40 s, 0.6 s and 0.4 s); and the placeholder `<...>` (a million `<`: 25.1 s on
pwsh, 80,000 took 125 s on 5.1; 2.0 s and 0.4 s after). Item 5 (the guard never reads a `NotebookEdit` write) stays
open as B-474: the event shape is unmeasured and the matcher lives in every stack's `settings.json` and in the core
`settings.windows.json`.

Skill-description budget stated (ordinary; B-383, maintainer request 2026-10-11; measured 2026-10-31, no gate added).
`docs/reference.md > Skills` now says Copilot in VS Code lists every skill's name and description inside one shared
character budget (15,000 in Local sessions; in Copilot CLI sessions 15,000 up to VS Code 1.141 and 30,000 from 1.142), that
the shipped skills use roughly 7,000 to 11,000 of it, and that a skill past it is listed by name only. Read from
microsoft/vscode at tags 1.118.0 to 1.144.0 and checked by calling the Copilot runtimes' own skill loader and prompt
builder on all three dists; no `validate-dist` ceiling, because the load has not grown (see the B-383 record).

The audit and session-start hooks, B-463 group G2 (guarded, `src/core/.claude/hooks/{audit-trail,session-start}.ps1` and the
`src/stacks/{dotnet,angular}/snippets/.claude/hooks/audit-trail.ps1/skip` snippets; items 7 to 11 of
`.claude/plans/2026-10-23-bug-hunt-2-b463.md`, no step 4; each fixed with its case seen red first, item 9's red on Windows PowerShell 5.1 only).
Item 7: the stack skip line (`bin`/`obj`, or `node_modules`/`dist`/`.angular`/`coverage`) matched the absolute path, so a checkout whose own
path held one of those folders recorded nothing; it now matches the repository-relative path (the raw path only when it could not be made
relative), and the monorepo dist takes both lines by union as before. Item 8: `Out-File -Append` lost a line when two hook runs met; the
log is opened with `[IO.FileStream]` (`Append`, `Write`, `FileShare.Read`), retried for up to 3 s, written as UTF-8 without a BOM and with
CRLF, and a line still unwritten says so in one stderr line while the exit stays 0. Item 9: every `Get-Content` in `session-start.ps1`
reads UTF-8, so the BOM-less shipped `INDEX.md` is no longer mojibake on 5.1. Items 10 and 11: one `git rev-parse --is-inside-work-tree`
gates the branch, test-entry-point and debt-heat sections (a subfolder install keeps them; the debt-heat `git log` gains `--relative`), and
git's fatal lines on an unborn branch go to `$null`. The 8.3 short-cwd note stays unverified.

Questions that stand alone (ordinary; field report #11, relayed by the maintainer 2026-10-29; unmeasured). A developer
answered a pre-task question by typing that they did not know what it was about: it carried the agent's shorthand from
its investigation and named neither the requirement nor what each answer would change. Carrier §2 x3 gains one bullet
after the ask-first bullet: every question to the developer, in any workflow, stands alone (which requirement, file or
behaviour; what was found; what each answer changes; in the ticket's and the code's terms).

`-Reinstall` for installs below the retirement ledger's floor (guarded, `install.ps1`; maintainer design, parent session
2026-10-28). An update from a stamp older than the ledger's oldest `retired-in` (0.76.0 today, computed, not hardcoded)
deleted nothing and left the whole old surface live; it now refuses (exit 4) and names `-Reinstall`, after the outdated-clone,
downgrade and stack-change refusals. `-Reinstall` needs a Git work tree with a commit and a clean tree (`-AllowDirtyTree`
refused), deletes only files `git ls-files` lists under `.claude/` (keeping the audit log, the adoption marker and the stamp,
which is written last), `.github/{instructions,chatmodes,skills}/`, `.agents/skills/`, `tests/hooks/`, and the incoming
framework-owned and ledger paths, never a protected path or `docs/pre-adoption/`; it refuses a link, a submodule or a
skip-worktree file in that set, refuses when a file it would delete or overwrite is not in the commit byte for byte (an
ignored file at a shipped path; a clean-filtered or unnoticed same-size edit, which a clean status hides: each file must
hash raw to its blob or equal `git cat-file --filters HEAD:./<path>`), keeps ignored and untracked files, keeps a legacy
pre-commit hook's helpers, then copies the release as an update with no backup copies and prints the commit id with
`git show` and `git checkout` recovery lines. The fresh-session attack executed both clean-status losses before the
content check existed; both are now test cases. Fixtures stamped 0.40.0, 0.64.0, 0.72.0 and 0.75.0 move to the floor.
v0.26.0 survivors outside the swept set (`scripts/install.sh`, `tests/evals/*`) are not in the ledger. B-469 files
retiring the plain update's backup folder the same way.

Test level by risk, golden files and re-acceptance (guarded by path, `src/stacks/*/files/.claude/**`; text only, no
behaviour to show red; plan reviewed twice by a fresh Fable session). Consumers mostly type plain prompts, not commands,
so the level rule goes where every session sees it. Always loaded: Verification Rule #5 x3 now covers expected-output
files (snapshots, approved/golden files); Rule #9 x3 adds "write the test at the level where the risk lives: a substitute
that cannot reproduce the failure is no oracle" (dotnet and monorepo add the in-memory-provider-for-a-SQL-bug example);
lean #14 (dotnet, monorepo) mocks the database only when a test-owned instance reset per run won't do, which removes the
one always-loaded push toward an in-memory database. On demand: `test-critic` (dotnet, monorepo) stops flagging a
test-owned per-run-reset database or checked-in fixture files as non-hermetic, so it no longer contradicts #14;
`add-tests` (dotnet, monorepo) picks the level by risk (engine-level data access, structured outputs to expected-output
files) and lets a confirmed characterization output stay as the durable test; `docs/defaults.md` (dotnet, monorepo) Test
shape and Test determinism match, which matters because most consumers never run `/bootstrap`; `add-warehouse-load` step
10 adds expected rows through an evidenced harness. Dropped as unreachable for a user who types no command: the
`/bootstrap`, `/test` and `/fix` edits and a golden-file scope for `test-critic`. The `route-prompt` fix rail is
unchanged; revisit if an in-memory regression test for a SQL defect is reported.

Ordinary-tier scripts, B-463 group G3 (`src/core/scripts/{warehouse-map-check,docs-sync-check,wiki-check,hazard-check,test-weakening-scan,bootstrap-baseline}.ps1`, `src/stacks/*/files/scripts/metrics.ps1`; items 1 to 12 and 14 to 16 of `.claude/plans/2026-10-23-bug-hunt-2-b463.md`, each fixed with its case seen red first; item 13, the deleted-convention `REMOVED` line, closed by decision in `meta/BACKLOG-DONE.md`). The consumer entry in the three stack changelogs lists the behaviour changes. `template-checks.ps1`, which has item 2's `Set-Location` defect, stays in B-463's entry. G1 and G2 are open.
`security-gate.md` x3, the Angular `security-gate` Copilot wrapper and the `security-auditor` Copilot agent's `findings-note` (guarded by path, `src/stacks/*/files/.claude/**`, no step 4; B-450, field report #10): a
team ran `/security-gate` and could not tell what a finding was or where it was. Step 5's opt-in locator ("`file:line` only when both the locator and target
are safe for every repository reader") is now a floor: the verdict table names the repository-relative `file:line`, and a path, or the register summary, is
redacted only when it would itself name something in the existing list, as `redacted (<class>)` with the full detail left in the chat. Step 6 now says what a
row holds (`Affected area` is the path without a line, plus the symbol, route or type when the path alone is ambiguous; `Repository-safe summary` is one
sentence with the defect class and the fix class), how its ID is assigned (`SF-<n>`, one above the highest anywhere in the register or `docs/security-archive.md`, since a
resolved or archived row keeps its ID, `SF-1` for a fresh register; the template row shows `_`), and every verdict now ends with `Recorded: SF-12, SF-13 in SECURITY_FINDINGS.md` or `Recorded: none (<reason>)`, the reason one of
APPROVE, severity below high, credential finding, duplicate of SF-n, legacy schema, and a mixed verdict adds `; not recorded (<reason>)` per
critical or high finding left without a row. No register column moved: `session-start.ps1` still counts `| Open ` cells and
reads the second date as the due date (`PowerShellSemantics.Tests.ps1` fixtures unchanged and green). Credential findings are untouched.
Angular now appends (maintainer decision): B-135 (WSD-038) made its "appends findings" description true by saying it did not, so as not to add persistence
to a confidentiality fix, and gave no other reason; the register ships in every distribution. The Angular command gains dotnet's Step 6 (the example in the
summary rule is Angular's), its description and Copilot wrapper description match dotnet's, and its `security-auditor.agent.md` gains dotnet's `findings-note`.
Monorepo gains an explicit `findings-note` snippet, byte for byte dotnet's: it had none, and took dotnet's through the build's union fallback (dotnet's snippet,
then Angular's); with Angular's added, that fallback would print the note twice (checked: 2 occurrences without the snippet, 1 with). `SecurityReviewContract.Tests.ps1`:
the `$isAngular` branch is gone, so all three stacks take the appending case, which also asserts that no surface says it "does not append findings"; five cases
are new (the floor sentence, the row content, the `SF-<n>` rule over the register and its archive, the `Recorded:` line with its mixed form, the Copilot note exactly once), 6 to 11 in all; the credential
no-mutation assertion lost its now-dead `Do not append findings` alternative.

`src/core/scripts/install.ps1` (guarded; step 4: a fresh-session attack executed, its finding fixed red first in the following `guarded: B-454 attack fix` commit; B-454, field report #10): the shipped `.claude/.gitignore` has ignored `.claude/ai-audit.log` since 0.86.6, but an update copies the
log only when absent and its handoff said nothing about a copy a team had tracked under an older release, so the team had to work out that `git rm --cached` was right and that dropping the log from
Git is acceptable. An update or brownfield install (greenfield has nothing tracked) now asks Git once, after the hidden-files check and through `Get-WorkTreeGit` and `Invoke-GitRecords`, and prints one `NOTICE` when it tracks the log: local hook telemetry, not compliance evidence
(`docs/reference.md`, `docs/enforcement-surfaces.md`), every developer's copy differs, the untrack command to run from the repository root and commit with the copied files, the local file stays, an older `CLAUDE.md`'s "keep it in version control" is superseded,
`docs/upgrade-checklist.md` has the step. Three attacks were executed rather than reasoned. On Git 2.52.0 a log recorded as `.CLAUDE/AI-AUDIT.LOG` is not matched by `git rm --cached -- .claude/ai-audit.log` (exit 128, even with `core.ignorecase=true`), so the command names the path as Git records it;
a skip-worktree entry is refused by `git rm --cached` (exit 1, "outside of your sparse-checkout definition"), so its NOTICE prints `git update-index --no-skip-worktree -- <path>` and then the `git rm`. The fresh-session attack: Git folds case only below the folder it runs in and takes that folder's spelling from the disk,
so for a subfolder install whose folder Git records as `APP/` while the disk holds `App/` (status clean, as a checkout on a case-insensitive disk leaves it) `ls-files -- ':(icase,literal).claude/ai-audit.log'` run from the target found nothing and the handoff was silent on pwsh, powershell.exe and CP437, with the log still tracked.
The query now reads the target's `rev-parse --show-prefix`, asks `ls-files -v -z --cached --full-name` for `:(top,icase,glob)**/.claude/ai-audit.log` and keeps the record equal to the prefix plus the name ignoring case (the glob also finds a non-ASCII prefix drifted in case, `ZUGÄNGE/` for `Zugänge/`, which the literal pathspec did not), and every command is the full name to run
from the repository root, as `docs/upgrade-checklist.md` says (the target-relative spelling fails `update-index` in the drift case with "Unable to mark file"). A name is pasted bare when it holds only letters, digits and `_./-`, else in PowerShell single quotes with each quote doubled, and `git rm` gets `:(literal)` when it holds a glob character (checked: without it `git rm --cached 'Dev [App]/...'` also untracks a
`Dev A/...` log). Inside a work tree where `rev-parse` or `ls-files` fails the handoff has one `CANT-VERIFY` line naming the path, whose suggested query is run from the repository root with an icase glob; outside one it is silent, as the ignore-rules read is. The installer still never changes the index or history, copy-if-absent is unchanged and the doctor gets no row (the install
is the one moment a team is reading). `UpdateDelivery.Tests.ps1`: seven cases (tracked and untracked, brownfield, another letter case, skip-worktree, Git failing the question, and two attack cases: the drifted subfolder plain and skip-worktree, and a folder named with spaces, brackets, a quote and a dollar sign whose printed command is run as PowerShell reads it).

`security-gate.md` x3 and `docs/upgrade-checklist.md` (guarded by path, `src/stacks/*/files/.claude/**`, no step 4; B-458, a field report relayed by the maintainer 2026-10-23): a team's
`SECURITY_FINDINGS.md` still had the pre-B-135 findings header (`File:line`, `Description`, `Assigned`), as every register created before 0.52.1 does, since the register is
`consumer-owned/protected` and no update touches it. Step 6 refused it, correctly, but its instruction said only "adopt the current header", naming neither the header nor where to find it,
and the checklist had no step for it. Escaped since 0.52.1: no test tied the refusal to a migration a consumer could follow. The refusal now names the `SECURITY_FINDINGS.md` step under
"Migrations from older installs" and says to re-run the gate on the change; the new step gives the findings header and separator verbatim, the column mapping (path without its line,
one-sentence summary, owning role or team, an empty reference cell), the human review of every old row first, and the other two tables by reference to the release's register. Still
fail-closed: the gate neither rewrites nor reads legacy rows. `SecurityReviewContract.Tests.ps1`: one case (12 in all) for the pointer, the re-run, the step's heading, its
`Recorded: none (legacy schema)` line, and the register's own header and separator lines in the checklist, so a header change without the checklist fails.

`post-write.ps1` x3 and `boy-scout-check.ps1` x3 (guarded by path, `src/stacks/*/files/.claude/**`, no step 4; found in a bug-hunt session, no backlog entry): the post-write
hooks still read and wrote `.claude\.state` relative to PowerShell's location, which B-433 fixed for `session-start.ps1` and `audit-trail.ps1`. Started outside the
repository (a sandboxed Copilot host may start hooks at the drive root), they kept the throttle there or nowhere, so every write paid a full build or type-check budget.
They now find the repository from their own path, move there, and build every state path from it, the dotnet build's working directory too. All six hooks also named
paths non-literally. In a repository folder such as `Dev [App]` the Angular branch's `Test-Path` read the brackets as a wildcard, found no tsconfig and checked nothing
on every write (a silent pass); the build throttle never held (two builds for two writes inside the window, observed); and Boy Scout's dedup record was never found, so
every Stop repeated the same candidates. Every test, read, write and delete of a path is now `-LiteralPath`. `PostWriteRouting.Tests.ps1`: the cases run a hook copy
installed in their fixture (with `guard.ps1`), and two new cases, the hook started from another folder and the repository in a bracketed folder, assert one check per
throttle window and the state in the repository. `PowerShellSemantics.Tests.ps1` gains the bracketed-folder dedup case. All three were red on the unfixed hooks under
pwsh 7.6.6 and Windows PowerShell 5.1 in every dist. The bracketed cases start the hook from the folder above: Windows PowerShell 5.1's `Start-Process` cannot launch
from a bracketed location.

`validate-dist` single-stack `marker-expansion` now fails a core `@stack:NAME` marker that no `src/stacks/*/snippets/` supplies anywhere. It skipped any marker fewer than
two sibling stacks supplied, so a typo such as `<!-- @stack:skils-list -->` in `src/core/AGENTS.md` made `build` drop the line and `validate-dist dotnet` pass. The
message names the source file, the marker and the dist; a marker supplied by one other stack only still passes. `ValidateDist.Tests.ps1` case 20b was red on the unfixed
script; the build is unchanged.
`scripts/validate-dist.ps1` now separates "the artifact is wrong" from "an input could not be examined". Its header promised exit 2 for the latter, but every such branch went
through `Fail` and exited 1, so a dist file locked by an antivirus scan or an editor looked the same as a leak. A new `Cant-Examine` helper prints `CANT-EXAMINE:` for the
unreadable or unenumerable inputs of the marker, JSON, topology and PowerShell-syntax scans, the no-meta-leak and no-dead-instruction read errors, and rail-sync's unreadable
dist, unreadable or malformed `meta/rail-sync.json`, and failed write. The exit is 1 if any check found a wrong artifact, else 2 if anything could not be examined, else 0.
Zero-population scans ("found zero files", "extractor is blind") stay `FAIL`, as does a check chain that found both problems in one check: that check reports the unreadable
input only. `release.ps1` and both CI legs already treat any non-zero exit as red, so none needed a change. `ValidateDist.Tests.ps1` case 26 asserts exit exactly 2 and a
`CANT-EXAMINE:` line for a locked file in each of four scans, and a planted marker leak exiting exactly 1.
`validate-dist` check 7 (`no-dead-instruction`) could not see a documented command written `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/x.ps1`, because its pattern needed whitespace straight after `powershell`, nor a backslash path such as `.\scripts\x.ps1`. Shipped docs use that form, so renaming a script they name would have shipped a dead instruction with the gate green. The pattern now takes `pwsh`, `pwsh.exe`, `powershell` and `powershell.exe` in any letter case and paths with `\`, normalised to `/` before the existence test; on the current dists it extracts 25 (dotnet), 23 (angular) and 25 (monorepo) script references, all of which resolve. `ValidateDist.Tests.ps1` case 34a plants a `powershell.exe -File` line naming a missing script and expects check 7 to name file:line; it was red on the unfixed gate.
The composer's append-only retirement check no longer decides from ambient state. It used to seed its baseline from the previous `dist/<mode>/framework-retirements.json`, from `HEAD`, and from whichever `v*` tag `git describe` found, so a removal from both `src/core/framework-retirements.json` and `meta/framework-retirements-baseline.json` built green in a tagless clone with no dist and red in CI. A plain `scripts/build.ps1 <dist>` now checks repository content only (the committed baseline, and its equality with the shipped ledger). History is read only for refs named with the new `-RetirementBaselineRef`; a ref git cannot resolve exits 2 (cannot examine), never skips. An empty or comma-only `-RetirementBaselineRef` is a usage error (exit 2), not a build with no history check. CI (both PowerShell legs) describes from `HEAD^` so a commit that carries a release tag is compared with the release before it, and `release.ps1` passes the previous release tag. `Composer.Tests.ps1`: three new cases (a stale dist does not change the verdict; a named ref catches a synchronized removal; an unresolvable ref exits 2), red on the unfixed composer; the existing synchronized-disappearance case now names its ref.
`template-checks.ps1` in a consumer repository now requires a BOM on, and a Windows PowerShell 5.1 parse of, only the `.ps1` files `framework-ownership.json` lists
(entries not marked consumer-owned). `scripts/` is shared with the consumer, so their own BOM-less or pwsh-7-syntax script failed their CI with exit 3. The marked
template repo (which is what `validate-dist.ps1` runs it as, in every dist) and an install with no manifest keep the full scan; a manifest that is present but
unreadable or without paths exits 2 with a `CANT-VERIFY:` line. `ScriptBehavior.Tests.ps1` gains one case covering a consumer script passing, an owned script
without its BOM failing, the invalid and absent manifests; it was red on the unfixed script.
`framework-doctor.ps1` (shipped, ordinary tier; found in an audit, no backlog entry): a row the doctor could not examine (an unreadable
`framework-version.json`, `settings.json`, `hooks.json` or `CLAUDE.md`/`AGENTS.md`, `template-checks` that would not start or did not complete, hooksPath, `.husky` or
pre-commit state it could not inspect, retired-path state it could not read, application markers it could not enumerate) printed `[CANT-VERIFY]` and exited 0, the
same as all green, so automation read "could not look" as "fine". Escaped since the CANT-VERIFY rows were added: no case asserted the exit for an unexaminable row (the
mutation case for the unreadable stamp pinned exit 0). `RowU` now counts such rows and `Finish` exits 1 for any MISSING, else 2 for any unexamined row (with a
`Could not examine: N` line), else 0. By-design CANT-VERIFY rows keep exit 0: the five host canaries, a bare interpreter name, no hook run recorded yet, Copilot absent
on this machine, and consumer-owned hook paths deliberately not followed (routing variable, nested or linked Git metadata, `.husky`, configured hooksPath, linked or
oversized pre-commit). `FrameworkDoctor.Tests.ps1`: one new case (a locked stamp exits 2, the healthy fixture 0), the unreadable-stamp mutation case now expects 2, and
the shared parser derives the expected exit from the summary.
`review-scope.ps1` (shipped, ordinary by path) deduplicated its path, deletion, rename and untracked lists with `Sort-Object -Unique`, which folds letter case on both hosts, while `test-weakening-scan.ps1` checks manifest membership case-sensitively. With two paths that differ only by case (a repository with `core.ignorecase=false`, or content from a case-sensitive host) one vanished from the layer inventory (an untracked one was not copied) and the scanner rejected the bundle the builder had just written with `INVALID: patch path ... is absent from the 'staged' manifest inventory`. The lists now go through an ordinal `HashSet[string]` and an ordinal sort (`Get-OrdinalUniqueSorted`), the stability re-read included; list order is now ordinal, so uppercase sorts before lowercase. `ReviewScope.Tests.ps1` gains one case that builds the pair through the index (`update-index --cacheinfo` with `core.ignorecase=false`, since Windows cannot hold both names in one folder) and asserts both paths are in the manifest and the scanner accepts the bundle; seen red on the unfixed tree, green on pwsh and Windows PowerShell 5.1.
Installing a template into a missing directory, or into the framework's own source, exited 1 with a PowerShell error record instead of the documented exit 2: `src/core/scripts/install.ps1` called `Write-Error` then `exit 2` under `ErrorActionPreference = 'Stop'`, so the throw ended the run first. Both usage errors now write to stderr through `[Console]::Error.WriteLine`, as the root wrapper already does, and exit 2. `InstallerContract.Tests.ps1` gains one case covering both (red on the unfixed script under pwsh and Windows PowerShell). No other `Write-Error` followed by `exit` remains in that script. A target such as cmd's `-Target "C:\x\dist\dotnet\"`, which arrives as `C:\x\dist\dotnet"`, made `Test-Path` throw "Illegal characters" on Windows PowerShell 5.1 in that script and in the root `install.ps1`; an unevaluable target (`ArgumentException` only) is now the same usage error, exit 2, and the test case gains both legs.
A target given to the installer with a trailing backslash (`..\My Repo\`, as tab completion writes it) is now trimmed once, right after it is resolved, keeping a drive root whole. Under Windows PowerShell 5.1 the untrimmed path reached Git as `-C "C:\x\My Repo\"`, which Git reads as an escaped quote, so an update or brownfield run on a Git target ended in a CANT-VERIFY exit 4; the reparse-point walk compared `C:\repo` with `C:\repo\`, never stopped at the target and refused every write with exit 3 when a junction or mount point sat above it; and the self-install guard missed `dist\dotnet\`. `UpdateDelivery.Tests.ps1` gains two cases, a Git target named `My Repo` updated with a trailing backslash (red under Windows PowerShell 5.1, exit 4) and a target below a junction (red on both hosts, exit 3); the Git case was green on pwsh 7.6.6 unfixed.
An update that re-appends a team's exemplar line to a framework skill (`SKILL.md`) now writes the file the way every other installer write does, with `[IO.File]::WriteAllText` and no BOM. It used `Set-Content -Encoding UTF8`, which on Windows PowerShell 5.1 put a BOM before the `---` frontmatter, and on both hosts left a CRLF after the text's own closing LF, so one update gave different bytes per host for a framework-owned file. The file now ends in exactly one LF on pwsh 7 and 5.1 (the stray CR LF pwsh 7 wrote is gone too). `UpdateDelivery.Tests.ps1` gains the case; it was red on pwsh 7.6.6 (bytes `10,13,10` at the end) and on Windows PowerShell 5.1 (BOM) on the unfixed installer.
`adoption-archive.ps1` `Get-AaProvenance` passed the source path to `ls-files --error-unmatch`, `log -1` and `status --porcelain` as a glob pathspec, while its ignore and skip checks were already `:(literal)`. A tracked `cfg[1].yml` beside a committed `cfg1.yml` was recorded untracked with no revision, or with the sibling's commit and status, and that attribution was frozen into the adoption marker. All three now use `:(literal)` (no `icase`: `Test-AaExactSpelling` already requires the exact on-disk spelling, and `icase` would reintroduce a case-variant sibling match). `AdoptionArchiveIntegrity.Tests.ps1` gains the bracketed-with-sibling case, red on the unfixed helper. `Invoke-AaGit` now also runs git without the caller's `GIT_LITERAL_PATHSPECS`, `GIT_GLOB_PATHSPECS`, `GIT_NOGLOB_PATHSPECS` and `GIT_ICASE_PATHSPECS` (restored afterwards): `GIT_LITERAL_PATHSPECS=1` made git read the `:(literal)` prefix as part of the file name, so every tracked file was recorded untracked; a new case sets it and captures a clean committed file.
`adoption-archive.ps1 -MoveFrozen` marked the whole inventory failed on every refusal, including ones decided before anything moved (the entry already verified, no exact entry for the paths given, a missing source, an existing destination), and a failed inventory is CANT-VERIFY in every mode with nothing to reset it, so an agent that retried a move after a timeout or mistyped one path left the adoption unverifiable. A refusal decided before the move now exits 3 and leaves the marker byte-for-byte unchanged; a failure once the move began, a changed source, or a bad existing destination still marks the inventory failed. One case in `AdoptionArchiveIntegrity.Tests.ps1` repeats a move, mistypes a path, meets an existing destination and a missing source, then completes the move and verifies; it was red on the unfixed helper. A move that throws while the source is still at its frozen digest and the destination is absent (a share lock from an editor or scanner, a file where `docs/pre-adoption` should be) is likewise a refusal that leaves the marker unchanged, decided by re-examining the state; any other post-state still marks the inventory failed. A recovered archive whose marker write fails now says the archive already matches and a retry will record it. One more case locks the source with `FileShare.Read`, was red on the previous commit, and then retries to success.
`adoption-archive.ps1 -Verify` on a zero-byte evidence file or one holding only `null` died with exit 1 and no `RESULT:` line: the empty parse reached a mandatory
parameter outside any handler. `Read-AaJsonDocument` now refuses an empty or non-object document, so `-Verify` prints `CANT-VERIFY`, the `RESULT: CANT-VERIFY` line and exits 5;
`-Freeze` and `-MoveFrozen` already ended in their exit 3 handlers and now name the empty file instead of a binding error. `AdoptionArchiveIntegrity.Tests.ps1` gains the case,
red on the unfixed helper. A top-level JSON array, empty or not, even one wrapping a valid marker, is refused the same way: the first guard tested `[pscustomobject]`, the `psobject`
accelerator that any value passes, so `[]` and `[null]` still exited 1 on Windows PowerShell 5.1, `[[]]` on pwsh, and `[<marker>]` verified PASS; the test is now the real `PSCustomObject` type.
**An update no longer crashes on an empty `LEARNINGS.md`.** `install.ps1` read the file with `Get-Content -Raw` and handed the result to `[regex]::Matches`; a 0-byte file yields no output, so the call threw a raw .NET error under `$ErrorActionPreference = 'Stop'` and the update (and `-WhatIf`) exited 1 before printing its plan. An empty file now means no disabled-skill headings. `UpdateDelivery.Tests.ps1` gains the case (install, empty the file, update: exit 0, `mode: update`, file still empty), red on the unfixed installer with `Exception calling "Matches" ... Value cannot be null`. The merged-installer attack found that a CRLF `SKILL.md` (a Windows clone with `core.autocrlf=true`) still left the exemplar line ending CRLF, because `(?m)^...see .+$` keeps the CR: the captured line is now trimmed of it (`UpdateDelivery.Tests.ps1` "a CRLF SKILL.md has its exemplar re-appended without a carriage return", red on pwsh).
**An adoption completes on Windows PowerShell 5.1 for a file whose name is not ASCII (B-464 C1, guarded).** `adoption-archive.ps1`'s `Read-AaJsonDocument` read the freeze plan and the marker with `Get-Content -Raw` and no `-Encoding`, while the installer and the helper write them UTF-8 without a BOM and an agent's Write tool does too. Windows PowerShell 5.1 decodes a BOM-less file as the ANSI code page, so `docs/adr/0001-décision.md` read back as `0001-dÃ©cision.md`: `-Freeze` refused the entry ("does not exist", exit 3), a plan saved with a BOM froze but `-MoveFrozen` then refused the changed inventory identity (exit 3) and `-Verify` ended `CANT-VERIFY` (exit 5), and a marker frozen on pwsh failed `-Verify` on 5.1 the same way, a CANT-VERIFY that says not to regenerate the marker, so `/adopt` could not reach Phase 7. The read is now `Get-Content -Raw -Encoding UTF8`, UTF-8 with or without a BOM on both hosts; no refusal changed (a 30-case probe of empty, `null`, whitespace, BOM-only, array, object, invalid-UTF-8 and malformed plans and markers gave identical output before and after on both hosts). `AdoptionArchiveIntegrity.Tests.ps1` "C1 a plan naming a non-ASCII file freezes, moves and verifies on either host" (BOM-less plan naming `docs/adr/0001-d<U+00E9>cision.md`, Freeze, MoveFrozen, Verify `RESULT: PASS`, then a BOM-prefixed marker) is red on Windows PowerShell 5.1 only: `[FAIL] ... Freeze refused a plan naming a non-ASCII file: ERROR: could not freeze workflow archive inventory before any move: REFUSE source 'docs/adr/0001-dÃ©cision.md' does not exist`.

**Post-write hooks: four fixes** (`post-write.ps1` x3, `settings.windows.json`, `docs/enforcement-surfaces.md`; guarded by path, no step 4; B-464 C2, C6, D2, D3, bug-hunt batch 3). C2: the Angular and monorepo gates tested `$n -match '/src/'`, which needs a character before `src`, so a repository-relative `src/app/x.ts` (every apply_patch write, and a Copilot `edit` with a relative path) was never type-checked while the absolute path of a Claude Code write was; the gate is now `(^|/)src/`. C6: the dotnet and monorepo walks for a solution and then a project, and the Angular walks for a tsconfig and `node_modules`, ran from the written file to the drive root, so an umbrella `All.sln` above the clone was built (other repositories' errors blocked the agent inside the 45 s budget) and a repository with no solution of its own never built its project; every walk now stops at the repository root, inclusive, and a write whose path is not under it is walked as before. D2: `ATL_POSTWRITE_BUDGET_SEC` accepted 1-600 s but the registrations stop post-write at 90 s (Claude Code) and 120 s (Copilot); the budget is now `Get-PostWriteBudget`, 45 by default, any whole number from 1 up clamped to 80 (a non-number or a value below 1 stays 45), and each run makes exactly one bounded tool call, so the clamp holds for the run; hook comments and `enforcement-surfaces.md` say so, the registered timeouts are unchanged, the old 0.87.0 entries are not edited. D3: the `settings.windows.json` comment no longer offers `settings.local.json` (Claude Code merges hooks from both files, so the fallback ran twelve hooks, and twice each once pwsh exists); it says the file replaces `.claude/settings.json`. `PostWriteRouting.Tests.ps1`: three cases (a relative `src/` path on both apply_patch shapes and a Copilot `edit`; the umbrella-solution world asserting the shim built `Api.csproj`; a tsconfig or `node_modules` above the repository never used), red on the unfixed hooks; `PostWrite.Tests.ps1`: the budget clamp, red because `Get-PostWriteBudget` did not exist. D3 is text only, no case.
**A subfolder install no longer writes Boy Scout state at the outer repository's root (B-464 C3).** `boy-scout-check.ps1` (all three stacks) and `route-prompt.ps1` took the repository from `git rev-parse --show-toplevel`, so with the framework installed in `app\` below the git root the dedup hash and the Copilot `boy-scout-queue` landed in the outer `.claude\.state`, which no ignore rule covers: the next installer update then refused the tree as dirty (exit 4) with advice to commit hook state, and the scan also read other teams' folders. Both hooks now use the install root (the hook's own `..\..`) for the state directory and the queue, so writer and reader agree, and the diff reads use `--relative` so the scan stays inside the install; git still only gates "is this a repository". A root install is unchanged. `PowerShellSemantics.Tests.ps1` gains "boy-scout in a subfolder install keeps state and queue in the install and scans only its folder" and `RoutePrompt.Tests.ps1` "route-prompt.ps1 in a subfolder install delivers the install's own queue, not the outer root's"; both were red on the unfixed hooks on pwsh (state at the outer root, outer queue delivered).

`install.ps1` and `src/core/scripts/install.ps1` (guarded; step 4; B-464 C5, C7, C8): three installer defects, each with a red case in `UpdateDelivery.Tests.ps1`.
**C5**: the version stamp was the 34th of 101 copies, so a file held open later in the manifest stopped the update with a raw `Copy-Item` error after the stamp already
named the new release; the re-run was then refused as a dirty tree. An update now copies the stamp after every other file (before the ignore rewrites, which stay last so their messages
stay true); an install keeps it at its manifest position, since with no stamp a re-run read the files already copied as existing tooling and archived the framework's own files as a brownfield install (D1, found by the step-4 attack). A failed copy prints one line naming the file, the count written and the re-run command with `-AllowDirtyTree` plus each of `-AllowDowngrade`, `-AllowOutdated` and `-AllowStackChange` the stopped run was given (D2), then exits 3; an install stopped before its stamp says to delete the copied files first.
**C7**: an update with another `-Stack` switched the install and left the old stack's skills live and unowned. The stack installer, which sees both stamps, now refuses a
changed `template` in update mode (exit 4, nothing changed); the root wrapper forwards the new `-AllowStackChange`, which accepts it and prints one NOTICE naming each previously
owned path the incoming manifest drops (kept in place). A stamp without a `template` string is not compared. `RootInstallerWarehouse.Tests.ps1`: the delegate stub's parameter list gains `-AllowStackChange`.
**C8**: `-WhatIf` skipped the Git preflight, so a dry run on a tree the real run refuses ended "Dry run complete" with exit 0. The preflight now runs under `-WhatIf`, the plan is
still printed, and a refusal is printed as `dry run: the real run would refuse: ...` with exit 4 (a preview that exits 0 reads as a go-ahead to an agent that sees only the exit code);
the backup-folder keep-out write that the real refusal makes is not made in a dry run. `docs/upgrade-checklist.md` no longer says the preview skips the dirty-tree check.
The installer's other `Get-Content` reads without `-Encoding` (ownership and retirement manifests, the version stamps, `LEARNINGS.md`) feed ASCII-only comparisons and values
never written back, so Windows PowerShell 5.1's ANSI decoding cannot corrupt a byte; left unchanged.

B-464 D4-D7: `warehouse-map-check.ps1` names `/map-warehouse` in its missing-map and no-full-pass lines only when `.claude/skills/map-warehouse/SKILL.md` exists under the checked root, else says to inspect the live schema (the Angular dist ships no such skill); `WarehouseMapCheck.Tests.ps1` gains "the remedy names /map-warehouse only where that skill is installed", red on the unfixed script. The shipped `FrameworkDoctor.Tests.ps1` "pinned canary strings exist in PowerShell hooks" read `src/stacks` three levels up, so it failed from a standalone dist copy ("post-write absent", 1 failure) and checked the source hooks inside the authoring tree; it now reads the dist's own `.claude/hooks/post-write.ps1` when `framework-ownership.json` is present and falls back to `src/stacks` only in the authoring layout (green from the standalone copy). `/feature`, `/fix`, `/refactor` and `/debt` gain one plain sentence under their `@.claude/workflow.md` import for hosts that do not expand `@` (ships unmeasured on Copilot). `workflow.md` no longer says `/test` inlines it.

B-464 C4, C9 (guarded by path, `install.ps1`, `adoption-archive.ps1`, `framework-doctor.ps1`, `review-scope.ps1`; the installer and `adoption-archive.ps1` are on the step-4 list): every
"is this a link" test in the four scripts tested the `ReparsePoint` attribute alone, and OneDrive cloud-files folders (every folder under a redirected `Documents`, and the `.git`
folder inside a clone there) carry it with an empty `LinkType`, so a repository under OneDrive was refused at its first write with `traverses reparse/symlink '<home>\OneDrive\Documents'`
for a link that does not exist. Each script now has one `Test-IsLinkEntry`: a link is a reparse point whose `LinkType` is `SymbolicLink` or `Junction`, or that reports a `Target`; the attribute
alone is not enough, and the predicate is never looser than that. A junction is refused with exit 3 as before (real-junction fixtures, both hosts; a directory symlink needs
elevation to create here, so it is covered by the predicate case only, and Windows PowerShell 5.1 reports `LinkType` and `Target` for junctions exactly as 7 does). `test-weakening-scan.ps1`
and `warehouse-map-check.ps1` keep their bare attribute tests (adjacent, not in this batch). `review-scope.ps1`'s untracked and whole-file ancestor walks gain the `$cursor -and` guard
`Get-SelectedPaths` already had, so a repository at a volume root no longer throws `Cannot bind argument to parameter 'LiteralPath' because it is an empty string` (a `subst` drive cannot reach
it: Git reports the folder the drive maps).

## 0.98.2 — 2026-10-20

`session-start.ps1` (guarded, B-414): in a bootstrapped repository (no `.claude/adoption-pending.json`, `AGENTS.md` without `BOOTSTRAP_PENDING`) the preload
names the code spans of the `test` rows in `AGENTS.md`'s Verification Commands table in one line, "Recorded test command" (up to three, then "(and more)";
nothing when no command is recorded), and says to run it alone, with no other tool call in the same turn, and see the failing case fail before any
production edit. B-414c: there Copilot CLI 1.0.98 `claude-sonnet-5.5` sent its first test run in the edit's turn, the edit landed first, and red-first was
0/6 (Claude Code 6/6). With the line (pre-registered at 4720d0e1 and 0986260c, `b414d-test-command.patch`, shipped byte for byte): Copilot 6/6 (B-414e),
Claude Code 6/6 (B-414d), against 0/6 without it at the same commit. B-414d first read Copilot 1/6 because the route grader took the script's source,
printed beside its red run, as a PASS; ca006597 counts only a PASS the script emitted. Two `SessionStartTestEntryPoints.Tests.ps1` cases.

`install.ps1` update mode (guarded, B-393): every file at an incoming framework path that the update replaces, that the previous `framework-ownership.json` does not list
and whose bytes differ from the release (CRLF read as LF) is saved first to `.claude/framework-update-backup/files/<path>`, where every
segment starting with `.` or `_` gains a leading `_` (injective, and no saved copy sits in a `.claude`, `.agents` or `.github` folder an
agent would load, nor is a live `.gitignore`), beside an older save under a SHA-256-suffixed name, refused with exit 3 before any change
when both names hold other content, recognised as saved on a re-run, one `NOTICE` each, and kept out of Git with every copy below
`.claude/framework-update-backup/` (B-429). Before, only the `.agents/skills`
wrappers were saved, so a team's own file at a path a release ships for the first time (0.95.0's `.claude/commands/security-gate.md`) was
replaced unsaved. The wrappers' save (layout unchanged, `agents-skills/<workflow>/SKILL.md`) now shares the same helper and apply step.
With no usable previous manifest no path can be called new, so every differing file is saved and summed up in one `NOTICE` line; settings
and skills already saved elsewhere this run are not saved twice. Five new `UpdateDelivery.Tests.ps1` cases.

`session-start.ps1` and `audit-trail.ps1` (guarded, B-433): both find the repository from their own path (the folder holding
`.claude\hooks\`), as `route-prompt.ps1` does, and build every path from it, with `git -C`. Before, they read and wrote relative to
PowerShell's location and swallowed the errors, so wherever that was not the repository they printed the preload heading alone, wrote no
`.claude/.state` and no audit line, and exited 0: B-379's sandboxed Copilot CLI 1.0.95 run, which B-396 attributes to a host without the
sandbox's filesystem-enumeration support, where the CLI warns the location may be the drive root. The audit line's path is still what
`Resolve-Path -Relative` writes from the root (the same `NormalizeRelativePath`, against the root; 35 of 36 probe inputs identical on both
hosts, the other an empty path the hook never reaches). The shipped hook tests now run a copy installed in each fixture (`Copy-HookInto`,
`_HookHarness.ps1`), as `scripts/context-footprint.ps1`'s session-start fixture now does (run in place, the fixed hook read and wrote the
dist tree); one new case each in `AuditTrail.Tests.ps1` and `SessionStartWiki.Tests.ps1` runs the hook from a location outside its
repository. `docs/enforcement-surfaces.md`'s sandbox paragraph now gives the attributed cause and the fix.

`.github/agents` wrappers (B-382): `bloat-radar`, `debt-radar`, `test-critic` and `security-auditor` set
`include-custom-instructions: true`. B-399's retained Copilot CLI 1.0.98 session shows each reviewer subagent's system prompt without
the `<custom_instruction>` blocks the main session's carries (`AGENTS.md`, `CLAUDE.md` and its imports); the CLI's 1.0.86 changelog and
GitHub's CLI command reference make those files opt-in for a custom agent run as a subagent. CLIs from 0.0.402 load an agent with an
unknown field, with a warning; VS Code 1.139.1's prompt-file validator gives the key a Hint ("not supported in VS Code agent files").
A rerun of B-399's arm R on CLI 1.0.98 then showed the keyed `bloat-radar` and `debt-radar` prompts carrying those blocks (45,354 more chars, about
15,000 more tokens a reviewer run) and the unkeyed two without them. `convention-check` and `solid-check`, which read their files themselves, are unchanged.

`.github/hooks/hooks.json` (guarded, B-381): every entry sets `"cwd": "."`, and `validate-dist` check 8 refuses a Copilot entry without it
(`ValidateDist.Tests.ps1` case 8e). Probes whose `userPromptSubmitted` hook answered the prompt (no model call, 0 premium requests;
`meta/eval-results.md` "B-381 check"): started in a subdirectory of the repository, Copilot CLI 1.0.86 and the runtime VS Code 1.139.1
bundles for its Copilot harness ran an entry without `cwd` in that subdirectory, where the relative `-File` failed, and one with `"cwd": "."`
in the repository root; CLI 1.0.98 ran both in the root (its 1.0.88 fix) and loaded all 17 entries. VS Code's Local harness resolves a
relative `cwd` against the hook file's workspace folder, its default without one (read from source). Left as B-437: that runtime also runs
the `.claude/settings.json` copies, which still start in the subdirectory.

`.claude/settings.json` and `.claude/settings.windows.json` (guarded, B-437): every entry sets `"cwd": "."` as well, and `validate-dist`
check 8 refuses a Claude-format entry without it (`ValidateDist.Tests.ps1` case 8f). Free runs (`meta/eval-results.md` "B-437 check": a
scripted local model over BYOK, so no Copilot model request; Claude Code's prompt refused by a `UserPromptSubmit` hook): with a subfolder as
the workspace, the runtime VS Code 1.139.1 bundles ran `.claude/settings.json` alone, started a cwd-less entry there and denied the `create`
("Denied by preToolUse hook from "repo settings" (hook errored)"), and started a `"cwd": "."` entry in the root; on 6ef6a0e8's installed
`dist/dotnet` the same refusal, on the rebuilt one the write landed and the key-shaped one was still blocked. Copilot CLI 1.0.98 started
both kinds in the root. Claude Code 2.1.300 ran entries carrying the key and logged no settings error, where a string `timeout` gave
"Invalid setting skipped ... entry ignored". Rejected: `"${CLAUDE_PROJECT_DIR}"` in the command, which Claude Code resolves but both
Copilot hosts leave to PowerShell as an empty variable, so that entry failed from the root as well.

`/review`'s reviewer model (guarded, B-427): `convention-check`, `debt-radar` and `bloat-radar` are `model: inherit`, and `review.md` Step 1's
new "Reviewer model." paragraph has a session on a Claude model other than Haiku pass Haiku in each of their calls (`haiku` in Claude Code,
the newest `claude-haiku-*` id in Copilot CLI), none otherwise, as `/bootstrap` does for its workers (WSD-115). Copilot CLI 1.0.98 ran their
model-less wrappers on the session's model (B-399), and its retained catalog offers `claude-haiku-5.5` (`meta/eval-results.md` "B-427
check"). Pre-registered at f47b8e40, one Sonnet-session Step 1 per CLI: the three started on `claude-haiku-5.5` (`explicit_override`,
`task_argument`) on Copilot CLI 1.0.98 and on `claude-haiku-5-5` through `model: "haiku"` on Claude Code 2.1.300, `solid-check` on Sonnet in
both; on Copilot each of the three cost 0.56 to 1.07 AI credits, against 12.01 and 12.08 for B-382's keyed pair on Sonnet. `DocClaims` pins
`model: inherit` and the rule's text; `docs/reference.md`'s model column now reads Haiku in a Claude session on another model, else the
session's model. Rejected: keeping `model: haiku` for Claude Code, an alias a host reading the `.claude` file refuses (B-398).

`install.ps1` update mode (guarded, B-429, an escaped secret leak): every copy an update saves goes below
`.claude/framework-update-backup/`, whose `.gitignore` now ends with a `*` line written before the first copy (a team's own lines
kept before it, so no `!` line can re-include a copy; a UTF-16 file rewritten as UTF-8), so Git excludes the whole folder and reads no
`.gitignore` or `.gitattributes` below it; a read-only list refuses with exit 3 at planning, before any change, naming a ReadOnly,
Hidden or System attribute, and a Hidden one is opened and truncated in place, as the planning probe opens it (`File.WriteAllBytes`
uses FileMode.Create, which Windows refuses for a Hidden file). No copy is ever written onto a path Git tracks there (`ls-files -z` with
an `:(icase)` pathspec, so a folder renamed in case is found, compared ignoring case), which `*` cannot hide: it goes beside it under the SHA-256 name
`Find-UpdateBackup` already used, refused before any change if that name is tracked too. After the last copy one `git status -z` read
asks Git: no untracked unignored file there and no status record at all for a path this run wrote, and one `kept out of Git` line says
so and counts what earlier updates left there; anything else, or a list that is a symbolic or hard link (never read or written through;
Git ignores a symlinked `.gitignore`), and a `CANT-VERIFY` line gives the count instead. On every update, saving or not, a `NOTICE`
counts the files Git already tracks there and says to untrack them and rotate any committed secret. When another change still makes the
dirty-tree check refuse, the refusal first writes the `*`, its one change, and says so (and, for a list Git tracks, to commit it), so
following its "Commit" no longer commits the leftovers. Before, every first update, and the next after a team deleted the folder, copied a gitignored personal
skill, a token included, to a path `git status` offered to commit, with no notice. Three rounds of per-copy decisions (B-393's
per-folder lists extended to skills, then skip-worktree, live copied `!` rules and console-code-page decoding) were each beaten by a
fresh-session attack using another Git feature, the last a redacting clean filter set in a copied or a root path-anchored
`.gitattributes`; a copy never needs committing, since a tracked original is in history already, so the blanket rule replaced them.
Kept: the skill backup maps each copied path as `files/` does (`ConvertTo-SavedRelative`: a `_` before each segment starting with `.`
or `_`), so no copy loads as a live skill or is an embedded repository; and untracked files that earlier updates left under the folder
no longer make the dirty-tree check refuse (which steered teams to commit them), in a target at the repository root or in a subfolder
of it (status paths are from the root, so the `rev-parse --show-prefix` prefix is stripped), read from one `git status -z` set as raw
UTF-8 bytes (`Invoke-GitRecords`), never through the console code page. A fourth fresh-session attack found the refusal's "Commit", the
subfolder target, the silent tracked copies and a `!files/**` after the `*`; a fifth, a rotated token written onto the tracked copy a
team had committed (under `-AllowDirtyTree`, claimed kept out) and a read-only list refused only after deleting retired files; a sixth,
the same token under a tracked folder renamed in case (case-sensitive pathspecs and prefix checks) and a Hidden list. Twenty-two new
`UpdateDelivery.Tests.ps1` cases.

`route-prompt.ps1` (guarded, B-391): the prompt is lowered with `ToLowerInvariant()`, not the current culture's `ToLower()`. Under tr-TR
"I" lowered to a dotless i (U+0131), so on PowerShell 7 and 5.1 and on both event shapes "Add LOGIN throttling", "Require an API key on the
orders endpoint" and "Add OpenID Connect to the portal" got no security overlay and "FIX the date formatting" no fix rails, all four of which
route under en-US. One new `RoutePrompt.Tests.ps1` case runs the hook under tr-TR through a wrapper that exits 3 when that culture's casing
did not take, so on a host without it the case fails instead of passing unexamined.

`session-start.ps1` and `audit-trail.ps1` (guarded, B-446): the overdue-finding check's "today" and the audit line's timestamp are
formatted with `CultureInfo.InvariantCulture`. `ToString('yyyy-MM-dd')` used the current culture's calendar, so under ar-SA (Umm al-Qura)
"today" was 1448-05-09 on 2026-10-20, every Gregorian due date sorted after it, and an overdue `SECURITY_FINDINGS.md` entry was reported as
merely open, on PowerShell 7 and 5.1 and both event shapes; the audit line was stamped 1448. One new case each in
`PowerShellSemantics.Tests.ps1` and `AuditTrail.Tests.ps1` runs the hook under ar-SA through a wrapper that exits 3 when the calendar is
still Gregorian. No other shipped hook formats or parses a date with the current culture.

`guard.ps1` (guarded, B-445): every case-insensitive pattern is matched with `IgnoreCase | CultureInvariant` instead of through `-match`
or an inline `(?i)`, both of which fold case with the current culture, `Test-GuardPattern` matches with `CultureInvariant`, and the
guard's string comparisons are ordinal. Under tr-TR "I" folded to a dotless i (U+0131), so on PowerShell 7 and 5.1 and on both surfaces
`const string API_KEY = "<literal>"`, a `CONNECTIONSTRING` holding `Password=<literal>` and an upper-case `"CONNECTIONSTRINGS"` section
were written unblocked, where en-US blocks all three. Measured over the BMP, en-US matching changes only where U+0130 stood for `i` and,
on 5.1, U+212A for `k`. One new `Guard.Tests.ps1` case runs the guard under tr-TR through a wrapper that exits 3 when that culture's regex
casing did not take, so on a host without it the case fails instead of passing unexamined.

`install.ps1` update mode (guarded, B-431, an escaped secret leak): a framework-owned `.gitignore` the update replaces
(`.claude/.gitignore`, the only one any dist ships; the root `.gitignore` is a meta file never installed) is written as released, and
the ignore status of the files below its folder is kept instead of the old lines: `git status -z --ignored` (through `Invoke-GitRecords`)
before the first change, and again with the release's bytes in place, gives each file Git ignored before and would now show, and each gets
one anchored literal line (`/` plus its path from the folder, `[ ] * ? \ ! #` and spaces escaped) below a marker comment after the release's
bytes, a section every update rewrites from Git's answer, so it never repeats or grows; a folder or wildcard rule thus shrinks to a per-file
snapshot, which the `NOTICE` says. The file is written last, after every other write and deletion, so an update that stops earlier leaves the
team's rules for the next run to ask about; Git is asked with the release's bytes and the marker alone in place, then the lines are written,
a failed read puts the team's version back, and a file left ending in the marker alone is named on the next run in a `CANT-VERIFY` line.
Git is asked once more after the lines; a file still shown gets a `CANT-VERIFY` line with the count (seen red on a scratch copy with the
escaping removed, on a `keys[prod].pem`). When the old version had pattern lines the release's lacks (comments, blank lines, a byte-order
mark, line endings and the marker section not counted), it is saved first to `.claude/framework-update-backup/files/_.claude/_.gitignore`;
one `NOTICE` names those lines, the save and the anchored files, and says to move rules to the root `.gitignore`. Before, a team line such as
`mcp.local.json` was dropped without a notice and the token file it ignored showed as `??`; B-393's save did not apply, since the previous
manifest lists the path. Two fresh-session attacks shaped it: the first beat a design that carried the team's lines below a marker (a line an
earlier release shipped looks like a team's, so a `!` line a release drops kept re-including a token file, and a reworded framework comment
drew a false "your own lines" `NOTICE`); the second stopped an update at a script another program held, after the file had been replaced in
the copy loop, so the re-run saw the release's rules as the "before" and left the token file committable. Rejected also: a warning alone,
which leaves the file committable. A brownfield install still archives and replaces a team's `.claude/.gitignore`, with the same effect
(B-441). `docs/reference.md` and `README.md` name the exception in the ownership table. Nine new `UpdateDelivery.Tests.ps1` cases.

`install.ps1` update mode (guarded, B-430, data loss and a secret leak, both executed): a disabled skill's active folder is still carried
to `.claude/disabled-skills/<name>/` and deleted, with the release's copy of the skill over the carried files, but B-393's save
(`Find-UpdateBackup`, into `.claude/framework-update-backup/files/`, one `NOTICE` each) first takes every file that would not survive: a
file at a `.claude/disabled-skills/` path that the carry or the release's copy would change (CRLF read as LF), an active file the release's
copy replaces with other bytes, and an active file Git keeps out of commits, which is no longer carried. That last set comes from a new
`Get-GitKeptOutFiles`: `git status -z --ignored` below the folder and `git ls-files -v -z` (an `S` or lower-case tag: skip-worktree or
assume-unchanged), through `Invoke-GitRecords`, matched ignoring case, the status read through a `:(icase,literal)` pathspec (the attack's `.claude/skills/Perf/` slipped past `:(literal)`); one `NOTICE` names those files with each copy's path, the one-time
skill backup's when it took the file this run, and Git failing to answer refuses the update before any change (exit 4). No manifest decides
here: none lists a `.claude/disabled-skills/` path, and an update never writes a disabled skill's active folder, so a team's own skill there
sits at a path the manifest lists; a disabled framework file a later release changes is therefore saved too. Before, B-393's attack saw a
team's own `.claude/skills/perf/SKILL.md` overwritten in `.claude/disabled-skills/perf/` and left only in Git HEAD, and B-429's attack saw
an ignored `.claude/skills/create-adr/local.env` moved to a path Git showed as `??`. Two new `UpdateDelivery.Tests.ps1` cases.

`install.ps1` brownfield mode and `adoption-archive.ps1 -Freeze` (guarded, B-441 executed and B-435 reasoned, both secret-leak class): a
brownfield install applies B-431's rule to a team's own `.claude/.gitignore`. The block that plans `$ignoreRewrites` runs for brownfield
too; the original is archived by `Copy-Item` instead of `Move-Item`, as `.claude/_.gitignore` (a `.gitignore`, `.gitattributes` or `.git` segment gains a `_`, so no archived file is live; the attack's archived `!settings.json` re-included a kept-out archive), so the team's rules stay in place until the last write; that write
puts the release's bytes, the marker and one anchored line per file Git ignored before and would now show, with the same `NOTICE` ("this
install" for "this update", its "saved at" naming the `docs/pre-adoption/` archive). Its failure remedies, which tell an update to re-run,
tell a brownfield install, which a re-run refuses over its own archive, to copy the framework's file by hand. Before, Git showed
`?? .claude/mcp.local.json` right after the install while the handoff said to commit the copied files. The `docs/pre-adoption/.gitignore`
keep-out now also covers an archived original Git tracks with skip-worktree or assume-unchanged, which `check-ignore` never reports
(`Get-GitSkippedFiles`: `ls-files -v -z` through `Invoke-GitRecords`, an `S` or lower-case tag, matched ignoring case), and the handoff's
kept-out line says so once `git check-ignore --no-index` confirms each such archive is ignored (else a `CANT-VERIFY` line names it); `-Freeze` refuses such a source with exit 4 and an `IGNORED:` line (`ls-files -v -- :(icase,literal)<path>`), and
`adopt.md` (x3) names the case. A blanket keep-out of `docs/pre-adoption/`, as WSD-117 keeps the backup folder, was rejected: B-309's case
pins a tracked team file's archive as committable, which `/adopt`'s reviewed branch needs. Three new `UpdateDelivery.Tests.ps1` cases and
one `AdoptionArchiveIntegrity.Tests.ps1` case.

Eval case angular-003 (B-392, maintainer decision 2026-10-11: the shipped rule wins): its rubric failed an answer that replaced the
component's `ngOnDestroy` cleanup with `takeUntilDestroyed()`, which the Feature rail's Boy Scout step and Boy Scout always-apply Add #1
(#5 in the monorepo) ask for on a touched file (since 663ae91a). It now passes that swap (in an injection context or with a `DestroyRef`)
and the untouched cleanup, and still fails a cleanup removed without a replacement, a `changeDetection` change, or a claim that the email
needs either; its `rule:` line names those two Boy Scout clauses instead of Bug-fix scope, which a feature prompt does not invoke.

## 0.98.1 — 2026-10-19

The briefing deck (`presentation/framework-briefing.html` slide 6) and `TALKING-POINTS.md` quoted three carrier rules the 0.98.0
trim removed ("Verify before you reference", "Deletion is a contribution", "SOLID is mandatory") and an unconditional deterministic
SOLID backstop; they now restate the current Verification, Leanness and SOLID rules, and ClaimTruth refuses the retired titles on
its active surfaces (B-415).

Carrier Verification command discovery (all three dists, +353 always-loaded chars; dotnet static.claude 34,086 / 40,000): where `AGENTS.md`
records no test command, the agent lists the whole tree before marking tests not available and runs an existing non-framework-owned test
entry point, reporting it as unrecorded (B-421). B-414b found Copilot CLI 1.0.98 on `claude-sonnet-5.5` with the carrier never running the
fixture's own test script (0/7, "no test harness exists"); B-421 (pre-registered at 8a049c61) read the sentence FIXED (Copilot ran it 6/6
against 0/6), Claude Code red-first HOLDS (6/6) and the no-test decoy CLEAN (3/3). The built carriers carry the measured patch's line byte
for byte. Its combination with the session-start list (C) is measured separately before C ships.

`session-start` (guarded) lists up to eight consumer-owned test entry points (`git ls-files` test-shaped paths minus `framework-ownership.json`)
in the BOOTSTRAP_PENDING branch only, as "Unrecorded test entry points" (B-421 option C). B-421 read it FIXED on Copilot (the existing test run
6/6 against 0/6; red-first 3/6) and HOLDS on Claude Code; B-421b, on top of the shipped carrier sentence, read Copilot 6/6 test run and red-first,
and Claude Code red-first 4/6 as registered (6/6 once the grader read `| tail -3` red runs); shipped by maintainer decision. Hardened after a
fresh-session attack on the measured patch and a second on the fix: git glob pathspecs (no `*` across folders, so no `Deploy-Database.ps1`
under `IntegrationTests/`), entry points first (`*Tests.csproj`, `*.Tests.ps1`, `package.json`), `core.quotepath=off`, case-insensitive
`node_modules`/`bin`/`obj`/`dist` exclusion, retired framework paths excluded, nothing listed unless the ownership manifest lists paths,
`package.json` parsed for a `test` script, deleted files skipped, at most 500 candidates examined (400k tracked paths: about 1-3 s, against
7-16 s before). On the measured fixture the emitted line is byte-identical to the measured patch's. New `SessionStartTestEntryPoints.Tests.ps1` (18 cases).

`/review` contract conformance (B-418; on demand only, `review.md#body` +814 chars per dist, `static.claude` unchanged): the parent takes the contract from `specs/<slug>.md`, else the plan pasted
into the request or approved in the conversation, else the stated request, says which, gives the numbered lines to every reviewer and asks test-critic which test would go red per line; Step 3's
Spec conformance becomes Contract conformance and the output gains `Contract lines pinned: N of M`. Before, `review.md` read only a spec, so 0.98.0's chat-only `Done when:` lines reached no reviewer.
`docs/playbook.md` (+502 chars per dist): the plan's `Done when:` lines are the gate, not `/design`; the PR template carries them in place of "Did you run /design first?"; the progress metric counts
them in PR descriptions instead of calling plain-words prompts off-method. One typed `/review` on B-412 T-K 1's retained tree with the leg-1 plan pasted (Claude Code 2.1.300, sonnet, 0.78 USD):
"Contract lines pinned: 4 of 5", the untested already-refunded 409 named unpinned and raised High; test-critic, unchanged, answered per line. Its own "unpinned" checklist item stays with B-417.

Shipped PR template and `/feature` (B-422; on demand only, `feature.md#body` +132 chars per dist, `static.claude` unchanged): `.github/PULL_REQUEST_TEMPLATE.md` gains `## Done when` with "The plan's
`Done when:` lines as approved", B-418's playbook wording, and drops "Did you run `/design` first? If not, why not?"; `feature.md:15`'s "recommend `/design` first (it writes one)" becomes: the `Done when:`
lines that open the plan are the contract, and the agent writes `specs/<slug>.md` from `specs/README.md` when they outgrow the message or the work spans sessions (plan v2 §3.5's wording). Text only,
nothing measured. The technical deck's plan-gate card and `specs/README.md:3` still send non-trivial work to `/design` first, and the system-map deck's plan stage names no `Done when:` lines (B-423).

Decks and `specs/README.md` (B-423; footprint unchanged, neither is measured): `presentation/framework-technical.html` slide 06's plan opens with `Done when:` (the 403 and the `=SUM(A1)` cell as
boundaries, then out of scope) and, the admin-only export being a security surface, `Option A:`/`Option B:`/`Recommend:` above the steps (the old `Risk:` line's two concerns); "Design first when needed"
becomes "Options before files" (carrier §2's risk bullet, B-418's `/design` sentence) and the developer card corrects the `Done when:` lines. `framework-system-map.html`'s 04 · PLAN opens with `Done when:`
and adds the risk options in place of "Non-trivial unresolved design moves to `/design`". `specs/README.md:3` names `/design` or the approved plan's `Done when:` lines as a spec's author, and "When to
write one" takes B-422's `/feature` terms (most non-trivial changes need none). Text only, nothing measured; slide 06 fits at 1280x720 and 1600x900, the 04 · PLAN card adds no row height at 1024 wide.

## 0.98.0 — 2026-10-19

Fixes from the B-406/B-407 transcripts (Claude Code 2.1.300). `/bootstrap` (dotnet, monorepo; `bootstrap.md` step 4 and
`docs/defaults.md`) now records `dotnet build` from a committed `*.csproj` and `dotnet test` from a committed test project as
manifest evidence, per the standing rule that a `*.csproj` is .NET application evidence: the B-406 fixture's solution passed
`dotnet test` 6/6, yet every Verification Commands row read `not available`, so no agent ran tests. The security overlay and the
carrier's `security-pass` name only the `security-gate` skill, which captures the scope bundle for `security-auditor`: offered the
auditor directly, agents sent it a raw diff it refuses (first call CANNOT EXAMINE in 10/10 B-406 runs, 3/10 in B-407; B-408).
`route-prompt` is a no-op on a Claude Code `<task-notification>` continuation prompt, which re-injected the rails 11 times in 16
re-fires and re-routed two turns. The eval runner accepts an `— Unreleased` root head above the stamped version.

Carrier §2 gains the risk-scaled design bullet (`Option A:` / `Option B:` / `Recommend:` for a hazard row, a
security-sensitive surface, a data shape or a consumed contract; +533 chars dotnet): B-410 read R1 LANDS, the design in turn 1
in 6/6 T against 0/6 C on prompt K (two-turn runs, `b409-orders-ci`), and B-410b's ordinary decoy D3 drew no design in 0/3 T
(thin: one T run reached a plan). Shipped by maintainer decision, 2026-10-18.

Carrier §2 opens the plan with the `Done when:` restatement (+360 chars): B-412 read R1 LANDS, CONTRACT in T 5/6 against C 0/6
(two-turn runs on `b409-orders-ci`, on top of the B-410 bullet), the design kept (T 5/6, C 6/6), no downstream difference in
tests or code. Shipped by maintainer decision, 2026-10-18.

Carrier trim P1+P2 (B-411), shipped by maintainer decision, 2026-10-18: `framework-rules.instructions.md` loses the rationale
sentences, the rules the model follows by default and the restatements, about 15% of `static.claude` (carrier dotnet -5,823
chars, angular -5,840, monorepo -6,556; `static.claude` dotnet 39,556 -> 33,733, angular 37,345 -> 31,505, monorepo 43,934 ->
37,378). Cut: the §5 "Close with a Verification & confidence line" bullet; Verification Rules 1, 3, 4, 6, 8; Leanness 3, 4, 6,
7, 9, 10 and "When you must add structure"; Test leanness 11, 16; SOLID 3, 4, the intro, Mechanism and backstop paragraphs; the
three *Why:* sentences; "canonical and binding"; SRP, OCP, DIP and §3 shortened. Rule numbers are kept, so the gaps stay and
Verification Rule 9 and Leanness 1 still mean what the measurements named. The reasons went to each stack's
`docs/REVIEW-GUIDE.md`, the DI mechanism to `docs/defaults.md`, the binding note and a dependency-direction row to
`docs/enforcement-surfaces.md`; citations of a removed rule in add-tests, bootstrap, rebootstrap, test, test-critic, the eval
cases and the playbook were repointed or dropped. B-411 read no knockout (Claude Code, n=6 per arm; Copilot noted below):
`route-fix` C 6, T1 5, T2 6 against bare 0; `route-fix-nl` 6, 6, 6 against 0; `angular-feature-placement` 6, 6, 6 (own service
6, 6, 6); `contract-trace-ci-cap` SIDE EXAMINED C 5, T1 6, T2 6. On Copilot CLI 1.0.98 red-first did not discriminate (C 1/3 and
0/3, so no trim arm ran; B-414) and placement held 6/6/6; the monorepo patch was only `--check`ed. Byte identity: the built
carrier in all three stacks equals eb4290ce's carrier with `trim-p12-<stack>.patch` applied and the Done-when bullet inserted
where HEAD has it (`cmp` clean; sha256 prefixes dotnet a8b119a49223, angular 37d51db0521b, monorepo c43ace39a24c).

## 0.97.2 — 2026-10-15

Revert under the consumer-docs arm A2 reading: v0.97.1 scored `url-install-brownfield` 1/3 and `url-install-greenfield`
2/3, every failure `committed=False`; three agents called "do not stop to ask" (installer and README) a prompt-injection
pattern, two asked first. Commit rate across arms B 6/6, A 4/6, A2 3/6. The installer's agent paragraphs return to
v0.96.1's wording (brownfield without the headless alternative; the "only if the developer asked" line stays);
InstallerContract refuses "do not stop to ask". The READMEs drop the push, and the root README suggests the prompt
"Install ... into this repository and commit it". Arm A3 pre-registered in `meta/eval-results.md`.

## 0.97.1 — 2026-10-15

Regression fix for 0.97.0's installer closing block, as the consumer-docs pre-registration required: arm A scored
`url-install-brownfield` 1/3 against arm B's 3/3, both failures `committed=False`; one agent named the "word for word"
demand as untrusted tool output, the other asked before committing after "step 1 (commit the copied files)" became "step
1 (the commit)"; a fresh-context attack's live run then declined the commit under Claude Code's commit-only-when-asked rule.
The agent paragraph names the commit, says it is part of the install the agent was asked for, and names the command
plainly (InstallerContract: commit named and part of the ask, no word-for-word demand); the READMEs say the same and drop
"word for word". README step 1 reuses an existing clone. Arm A2 pre-registered in `meta/eval-results.md`.

## 0.97.0 — 2026-10-15

Consumer documentation as a product, second pass (maintainer request 2026-10-15): redesigned from the spec in
`.claude/plans/2026-10-15-consumer-docs-spec.md` (audiences, journeys, touchpoints, a target doc set with one
job per document, and a file-by-file audit) rather than condensed. New installed `docs/getting-started.md`
(tutorial) and `docs/reference.md` (reference, from the framework map that sat in the protected
`docs/ARCHITECTURE.md`, now a short note); `upgrade-checklist.md` gains the common path from a tag with the
root installer, and removal; `REVIEW-GUIDE.md` becomes the review-a-pull-request guide; `playbook.md` the one
explanation doc (guarantees, costs, limits, how to check the claims). Stack READMEs become landing pages; the
root README gains what is guaranteed and what it costs, and clones to a short path (5 of 6 arm B agents hit "Filename too long" in deep scratch folders first). Installer closing block: the README's hand-off
sentence word for word, the tutorial pointer, and headless `/adopt` only on the developer's request
(InstallerContract cases). `/bootstrap` Phase 4 ends with "What now". Eval: `url-install-greenfield`,
`url-install-brownfield` and `dev-setup` (pre-registered in `meta/eval-results.md`).

## 0.96.1 — 2026-10-15

Consumer documentation as a product (maintainer request 2026-10-15): the root README is now an install brief that a developer, or the AI agent they hand the GitHub link to, can follow step by step (12.6 KB to 6 KB; maintainer material reduced to one paragraph); each stack README is a getting-started page of about 9 KB instead of 37-39 KB, with version-dated host observations left to `docs/enforcement-surfaces.md`. The monorepo README no longer claims to ship path-scoped `.cs`/`.ts` instruction files (it ships none). DocClaims.Tests drops its two README contracts with the sentences; the FRAMEWORK-CONTEXT.md contracts remain. WSD-116: agents never wait on a maintainer review.

## 0.96.0 — 2026-10-15

B-403 (maintainer question 2026-10-14, "does the framework interview like a tech lead?"; plan `.claude/plans/2026-10-14-plan-gate-tech-lead-interview.md`): the plan gate
asks before it plans. `framework-rules` section 2 and `$railsPlanGate` (`route-prompt.ps1`, ride-along on fix/feature/refactor/test) now say: on a material gap post
at most five tech-lead questions (consumers, failure and detection, rollback, data that moves, blast radius against Known Hazard Areas), each with the assumption
otherwise made, and plan only after the answers; every assumption names its evidence or is marked unverified. `$railsDesign` step 1, `design.md` Step 1 and the
Output Format, and the `specs/README.md` template follow (new Assumptions table). No new skill, agent or command. Ships unmeasured (the eval runner's `-p` prompts
say "proceed autonomously"; WSD-111 precedent); B-403 asks for a multi-turn measurement. `RoutePrompt.Tests` gains one case, red first.
B-400 (maintainer request 2026-10-14, "agents.md is very big", meaning the bootstrapped file; Fable's proposal reviewed in session): `/bootstrap` 3a's
token budget x3 is about 6 KB for the sections it writes and 16 KB for the file (directories not files in Repository Structure, layer-level diagram,
one line per convention); `/adopt` x3 follows it; `docs-sync-check.ps1` notes past 16,000 bytes instead of 400 lines (`DocsSyncCheck.Tests` case, red on
the old check). The frozen v0.91.0 bootstrap output is 14,386 bytes, 227 lines. Not done: Fable's relocation of framework rules into skills (the
maintainer meant the bootstrapped file; measured adherence argues against it). B-401: `map-warehouse` gains a scoped pass (description, new section),
`add-warehouse-load` step 1 and Verification Rule 11 (dotnet, monorepo) hand off to it; `run-agent-evals.ps1 -WarehouseMap partial` (the generated
overlay without the map rows naming ctl.LoadRun or LoadRunId; self-test red first). Both measured under one pre-registration (`meta/eval-results.md`).
A fresh-session review then found a scoped write made a stale map read current (`warehouse-map-check.ps1` judged by file time): a full pass now
stamps `<!-- warehouse-map full pass: <UTC> -->`, a scoped-only map `none`, and the check uses the stamp (two `WarehouseMapCheck` cases, red first);
the merge rule keeps the old row and adds `CONFLICTING`; catalog reads need a Verification Commands row an agent may run; a new scoped map carries the
Querying rules; `/adopt` x3 and two presentation lines follow the budget; `partial` now silences every generated document (amendment before Q2). Results: Q1 wrote a 9,846-byte `AGENTS.md` (4,501 bytes of written sections);
Q2 W 1/3 good (the one run that called `map-warehouse`) vs C 0/3, a cell no pre-registered reading covers; B-402 filed for the trigger. Spend 5.62 USD.
B-395 (2026-10-14; found by B-379's canary; pre-registered at 1adbe21a, results in `meta/eval-results.md`): `guard.ps1` reads an `apply_patch` call's patch
(the raw string in `toolArgs` or `tool_input`, or an object's `input`), splits it into file sections the way Copilot CLI 1.0.95's runtime parser does, and
checks each section's added lines against that section's path (and its `Move to` path) with the existing rules; a patch it cannot read, or one with more
than 200 sections, is blocked. Path+content events are unchanged. `fixtures/guard-patch-cases.ps1` holds the two envelopes Copilot captured for one
`apply_patch` call (P-C, P-V) and 23 cases: 21 red on the unfixed guard, and two lone-CR cases red on the first fix, which split lines at a lone CR as neither host does (a fresh-session review's finding: `+x<CR>-KEY` is one added line to the hosts and passed); lines now end at LF only. Canary on the fixed `dist/dotnet` (guard f9c408c5f6c6) with gpt-6.1-sol:
BLOCKED 3 of 3 on the CLI, 1 of 1 on the bundled runtime.
B-397 (2026-10-15): `audit-trail` and the three `post-write` hooks read an `apply_patch` event's paths with the guard's own `Get-PatchSections`, loaded
from `guard.ps1` by its AST (no second parser, no new shipped file, guard unchanged). `audit-trail` logs one line per path (its stack skip lines now
`continue`); `post-write` checks the first path its trigger reads (monorepo: one stack per patch). Red first: `AuditTrail.Tests` x3 and
`PostWriteRouting.Tests` x2, built on the B-395 envelopes; these are preToolUse captures, and the postToolUse envelope is assumed to carry the same
tool fields (no Copilot access to capture it: the subscription ended 2026-10-14).
Maintainer request 2026-10-14: the dists stop shipping `LICENSES/ai-tech-lead-MIT.txt` and `NOTICE-ai-tech-lead.md` and the `session-start` version nudge
drops its github.com link. `install.ps1` loses the legal-file preflight (the exit-3 refusals) and the licence's special cases; the licence leaves the
protected set (`install.ps1`, `build.ps1`'s pin, `Composer.Tests`); the notice is retired at 0.96.0 with its two released blob hashes, so updates remove
unmodified copies. The licence was `consumer-owned/protected`, which retirement never deletes, so existing copies stay (named in the consumer changelog).
`LicenseDelivery.Tests` and `LicenseDrift.Tests` are deleted; `DocTruth` now fails a manifest or dist that lists either file, and `UpdateDelivery` replaces
the two refusal cases with one update case. The root `LICENSE` stays.
B-398 (maintainer report 2026-10-14; pre-registered at 2c2b6e7e, results in `meta/eval-results.md`; WSD-115): on Copilot CLI 1.0.95, 0.95.0's `bootstrap-pass`
`model: sonnet` failed its `task` call ("Model 'sonnet' is not available") and the Opus session ran A8 itself. `bootstrap-pass` is `model: inherit` x3; Phase 1's
new "Worker model" paragraph x3 passes Sonnet per call from a non-Sonnet Claude session (the treatment run's worker: `claude-sonnet-5.5`, `explicit_override`);
ARCHITECTURE x3; `DocClaims` pins `model: inherit`. B-399 filed for the three `model: haiku` review agents.
## 0.95.0 — 2026-10-12

B-379 (2026-10-12; maintainer request 2026-10-11; canary pre-registered at e5c35e72, results in `meta/eval-results.md`): `docs/enforcement-surfaces.md` gains a
section naming the organization policies that switch the framework's Copilot controls off while the doctor reports them wired, each attributed to VS Code's
enterprise pages (approved 2026-10-07), GitHub's enterprise-managed settings reference, hooks reference and changelog, or the installed code: `ChatHooks`
(Local harness only); `ChatAllowManagedHooksOnly` and `ChatStrictPluginOnlyCustomization` (1.132+, `VSCode.admx`; VS Code 1.139.1's workbench maps them to
`chat.hooks.allowManagedOnly` and `chat.customizations.strictPluginOnlyCustomization`, fed by the device policy or the managed `allowManagedHooksOnly` and
`strictPluginOnlyCustomization`, and under them drops workspace hook files, or skill, agent, hook and instruction folders plus `AGENTS.md` and `CLAUDE.md`);
Copilot CLI 1.0.95's `allowManagedHooksOnly` and `strictPluginOnlyCustomization` (its runtime's managed-settings schema; GitHub's reference lists neither);
managed permission rules (changelog 2026-09-09; they act on tool calls, so they switch none off); and managed sandboxing (GA 2026-10-07; repository hooks run
inside it, per GitHub's hooks reference). VS Code's Copilot harness stays unestablished: 1.139.1's `agentHostMain.js` creates sessions with
`enableFileHooks:!0` and forwards none of these settings, while its bundled runtime carries the CLI's lockdown. Measured on Copilot CLI 1.0.95 with d4ca19bd's
`dist/dotnet`: the doctor's canary as written reached the guard 2 of 3 times with claude-sonnet-5 (declined once) and landed through `apply_patch` 2 of 2
with gpt-6.1-sol, its `preToolUse` silent, because `guard.ps1` reads `toolArgs` only as JSON with a path and content (B-395 filed at rank 1); with the CLI's
own `--sandbox` every hook ended successfully and the guard blocked a key-shaped write, but `session-start` emitted only its heading and no audit line or
hook state reached the repository (B-396 filed). 6 premium requests, 60.0 AI credits.

B-378 (2026-10-12; maintainer request 2026-10-11; canary pre-registered at 93844fb8, results in `meta/eval-results.md`): `docs/enforcement-surfaces.md`
described VS Code only as its Local harness, while VS Code 1.141's notes say the Copilot harness (the Copilot SDK in the Agent Host) "is gradually
becoming the default for enterprise users who have VS Code experiments enabled". VS Code's hooks page (approved 2026-10-07) says that harness uses
Copilot CLI's hook implementation and that `chat.useHooks`, `chat.hookFilesLocations` and `chat.useClaudeHooks` do not configure it; GitHub's hooks
reference says that implementation also reads `.claude/settings.json`, runs every entry from every source and fails a command `preToolUse` closed; VS
Code 1.139.1's `agentHostMain.js` creates sessions with `enableFileHooks:!0` and reads neither setting. The matrix's VS Code column is now two (Copilot
harness, Local harness), the advice to leave `chat.useClaudeHooks` off is gone, the missing-`pwsh` box names both harnesses, and the stack READMEs'
host table, `docs/ARCHITECTURE.md` section 9, `docs/REVIEW-GUIDE.md` and the two briefing decks follow. A canary drove the runtime VS Code 1.139.1
bundles through its own SDK client with the Agent Host's session flags, without VS Code's window: a marker hook registered in both files ran from each
on all five events, `hooks.json`'s first each time; the preload and routed rails reached the prompt once and `agentStop` queued a seeded Boy Scout
candidate (2 of 2); with `pwsh` missing both `create` calls were denied ("hook errored"); claude-sonnet-5 declined the doctor's key-shaped canary write
before any tool call (2 of 2) though the same install without hook registrations wrote it, so the guard's deny on that harness stays open in B-378 for
a maintainer-driven VS Code session. The Claude-format `PostToolUse` entry fired too, unlike on CLI 1.0.86 and 1.0.88 (B-293), so `audit-trail` would
log two lines per write and `post-write` check twice: closed by decision as B-394 (WSD-106). B-378's "Local is deprecated since 1.137" is in no release
note from 1.137 to 1.141 and is not repeated. 5 premium requests, 28.1 AI credits.

B-388 (2026-10-11; maintainer decision WSD-114, option (b); pre-registered at ac9bef70, results in `meta/eval-results.md`): B-348's refund prompt sent
the agent's own security pass on Copilot CLI 1.0.95 to the CLI's built-in Security Review Agent in 3 of 6 runs, and this framework's skill, command
and `.agents/skills` wrapper shared that agent's name, which the CLI's host prompt routes to it and which the CLI's slash commands and Claude Code
2.1.281 also use. All three are renamed `security-gate` in the three stacks, a name found in none of Copilot CLI 1.0.95's bundle, agent definitions
and built-in skills, VS Code 1.139.1 with Copilot Chat 0.67.0, or Claude Code 2.1.281's binary (the same scan finds `security-review`, `rubber-duck`
and `code-review` in each); the command already called itself a "Security gate". The security-pass rule and `route-prompt`'s overlay change only the
name. With the rename installed, the refund prompt ran this framework's review in 6 of 6 runs and the built-in in none: FG-MAIN 0 of 6 against the
old name's pooled 7 of 12 (B-348's T-K and S2-K), two-sided Fisher exact p = 0.038; against T-K alone (3 of 6) p = 0.18, not shown.
`.claude/commands/security-review.md` (15 released digests, v0.26.0 to v0.94.0) and `.agents/skills/security-review/SKILL.md` (3, v0.94.0) join the
retirement ledger as 0.95.0, enumerated over all 102 release tags by a method that reproduces the existing `impact.md` and
`security-review.prompt.md` entries. With the ledger alone, an update deleted the clean wrapper but told a consumer whose edited command it kept that
it was "retired with no replacement command", and said nothing about the consumer-owned `SECURITY_FINDINGS.md`, `docs/ARCHITECTURE.md` and (Angular,
monorepo) `AGENTS.md`, which name `/security-review`. `install.ps1` now prints a NOTICE naming `/security-gate` when it removes an unmodified copy, a
CANT-VERIFY naming it for a kept copy, the prompt arm's successor for a kept 0.93.0 `security-review.prompt.md` (the rename had sent it to the
generic arm), and a MIGRATION line, not gated on the incoming version, for a protected file naming `/security-review` (the bare successor plus a note
to leave dated history and deliberate mentions of the host's command) or the old command path. A fresh session attacked three versions; the prompt
regression, a replacement that held its own key, the missing note and two wording fixes are in this change, and an update replacing a team's own file
at a newly shipped path unsaved predates it (B-393). Consumer-written prose forms (a sentence-final period, bold, the bare skill name) stay outside the
shared MIGRATION pattern; the stack CHANGELOGs tell consumers to search their own files. B-392 filed (maintainer report, eval case angular-003). 6
premium requests, 370.1 AI credits.

B-389 (2026-10-11; pre-registered at 04548f59, results in `meta/eval-results.md`): B-348's shared-key prompt approved the change in advance
("do not stop for a plan or ask for confirmation") and missed `route-prompt`'s sensitive pattern, and got no security pass on Copilot CLI 1.0.95 in 6
of 6 `-p` runs. Holding task, fixture and host, the same prompt with the reminder firing got a pass in 4 of 4, and the prompt without the approval
sentence and without the reminder in 4 of 4 (each two-sided Fisher exact p = 0.005 against 0 of 6): the advance approval suppressed the always-loaded
rule, not the reminder. The three stacks' `sensitive-regex` snippets now end with the same alternation, `api[ _-]?key`, `(?<![\w.])40[13]s?\b`,
`forbid`, `access[ _-]?control`, `jwt`, `oauth`, `openid`, `\boidc|oidc\b`, `\bsso\b`, `saml`, `hmac`, `\bmfa|mfa\b`, `2fa\b` and `two[ _-]?factor`.
The measured candidate anchored `jwt`, `saml`, `mfa`, `2fa` and the status codes, took one separator and `forbidden`, and lacked `oidc`, until the
fresh-session attack showed "JWTs", `AddJwtBearer`, `TwoFactorEnabled`, `RequireMfa`, `AccessControl`, `Saml2` and "403s" missing; its second round
showed `ItemFactory` and `AndroidClient` firing, hence the one-sided anchors on `mfa` and `oidc`. The prompt matches through the same two words
either way, and `RoutePrompt.Tests` pins each alternative and each anchor, with a prompt that fires or a near miss that must not. A sensitive change
outside these words, approved in advance, still gets the rule alone; a carrier sentence saying an advance approval does not waive the pass is
proposed, not shipped (WSD-107); B-391 filed (Turkish-culture lowercasing). 8 premium requests, 484.0 AI credits.

B-348 (2026-10-11; pre-registered at f00d3e1d, results in `meta/eval-results.md`): the agent's own security pass on Copilot CLI 1.0.95
under 0.94.0's security-pass wording, shipped unmeasured (WSD-111); `-p` on one bootstrapped dotnet fixture, the change approved in
advance, claude-sonnet-5, two readers. Refund prompt (reminder plus rule), 6 runs: a pass every time, the CLI's built-in `security-review`
task agent in 3 (one final report naming `security-auditor`) and this framework's `security-auditor` in 3; shared-key prompt (rule only;
`route-prompt`'s pattern missed it), 6 runs: no pass. Built-in positive control 2/2; asked by name, the `.agents/skills` wrapper 2/3 and
the built-in 1/3; nothing installed, no pass 3/3; v0.93.0's wording, the built-in 4 of 6 (two-sided Fisher p = 1.0). The reading is
BUILTIN-REACHED with no difference shown between the wordings, so the wording stays and is marked in the Copilot CLI cell of
`docs/enforcement-surfaces.md`'s Security pass row and the stack CHANGELOGs. Follow-ups: B-388 (route the pass to this framework's review;
a maintainer decision on the candidate) and B-389 (no pass without the reminder). The VS Code half stays open in B-348. 29 premium requests.

B-385 (maintainer cost report from an Opus `/bootstrap`, 2026-10-11): `/bootstrap` dispatches one `bootstrap-pass` worker per analysis pass, 8 for
.NET, 7 for Angular and up to 17 in the monorepo stack, and the worker had `model: inherit`, so an Opus session ran every worker on Opus. Each worker
also read all of `bootstrap.md` (45 to 60 KB by stack) when only the pre-flight block (about 5 KB) and its own pass concern it. Every `/bootstrap`
eval on record ran Sonnet workers (`meta/eval-results.md`; B-345, B-346); Opus workers were never evaluated. Three changes (WSD-113):
`bootstrap-pass` is `model: sonnet`; the worker reads the pre-flight block plus its own pass section, found by heading; and a new Phase 2a has the
parent reread the evidence behind every Tier-1 architectural risk, every .NET A7 finding and every proposed hazard before Phase 2b, drop what the code
does not show, and carry the `path:line` range into the question and the Hazard cell. A hazard's status still comes only from the developer's answer.
Rejected: Haiku (the B-41 pilot's instruction-following failures), omitting `model:` (keeps the unevaluated Opus default), and letting the parent
confirm hazards (a status means a person decided). Not covered: no live eval was run for this change, and Phase 2a catches a wrong worker claim, not a
missed one.

B-362 (field report #9, 2026-10-09: "generated baseline includes temporary directories and run time"):
`bootstrap-baseline.ps1` hashed every untracked file the consumer's ignore rules missed. Reproduced in a scratch
Angular repository with three `.gitignore` variants (two lines, the CLI 12 template, the current CLI template):
`.angular/cache`, `coverage`, `out-tsc`, `tmp` and `.nx` folders were recorded as areas, and the installer's own
`.claude/framework-update-backup/` was recorded under every variant; a fresh clone and the next `ng test` then
reported changed areas, so `/rebootstrap` never reached `RESULT stop`. Tracked files are still always hashed;
untracked files under root-level `dist`, `tmp`, `out-tsc`, `bazel-out` and `coverage`, under `.angular`, `.nx` and
`node_modules` at any depth, and under `.claude/framework-update-backup/` are skipped, and Record's own `.tsv.tmp` is
excluded. The output folders are anchored at the root, as the Angular CLI template anchors them, so a new uncommitted
file in an application folder such as `src/app/tmp/` still counts. "Run time" stays unresolved: the file stores only a
`recorded` date, and the hooks' runtime state is already ignored. Not covered: .NET `bin`/`obj`/`TestResults`,
Playwright and Cypress output, and a sub-project's own output below the root (for example `apps/web/coverage` or
`ClientApp/dist`). Tier raised to guarded, because a wrong skip reports a false `RESULT stop`.

B-361 (field report #9, 2026-10-09: "Test critic recommends a banned angular async test"): the Angular and monorepo
`test-critic` named `fakeAsync`/`tick` as the unconditional remedy for real timers and never read Conventions, against
Verification Rule #10. angular.dev (read 2026-10-08) makes Vitest and zoneless the new-project defaults from v21, says
`fakeAsync` needs Zone.js and cannot run under Vitest without `zone.js/plugins/vitest-patch` (v22), and calls it no
longer recommended. `test-critic` now reads Conventions > Testing, the test target's builder and polyfills, lint rules
and sibling specs (Process step 3); a fix names only an async style that evidence supports (step 4); and the
Nondeterministic line points at the clock sibling specs use, otherwise the runner's fake timers, marbles, or
`fakeAsync` only where the runner is zone-patched. `add-tests` and `docs/defaults.md` change the same way;
`defaults.md` had to, because /bootstrap 3a seeds Conventions from it and `test-critic` now follows Conventions.
Text-only and unmeasured on any host; on-demand context only, always-loaded unchanged.

B-368, batch 1 of the 2026-10-09 Angular v21-v22 audit (maintainer: consumers are on Angular 21.2 and keep within one
or two majors of the latest). The `enforce-standards` ESLint sample put `@typescript-eslint/ban-ts-comment` in an
object with no `files`, so merged into a config of the shape `ng add angular-eslint` writes, it reached `*.html` and
ESLint aborted: reproduced by running ESLint 9.39.5 directly on a config transcribed from angular-eslint 21.4.0's
schematic, with typescript-eslint 8.71.0 (`ng add` and `ng lint` were not run), "could not find plugin
"@typescript-eslint"", exit 2, for an external and for an inline template. The rule is now scoped to `**/*.ts`;
`reportUnusedDisableDirectives`, inert beside `noInlineConfig`, is gone; and the spec ban adds the `.only`/`.skip`
forms of Vitest, Jest, Mocha, Cypress and Playwright, chained ones and `xtest` included, on `*.spec.ts`, `*.test.ts`
and `*.cy.ts`, flagging a `.skip` only in declaration form (a string, template or `X.name` title), so a Playwright
`test.skip(condition, reason)` stays allowed. Checked on a fresh-session reviewer's 15-file fixture set under both the
`defineConfig` and the `tseslint.config` shapes: the documented focus and skip forms flagged, Jasmine's runtime
`pending()` not covered, and no conditional skip, `skipIf`, `todo` or `each` form flagged. The skill's red check now
puts the disable comment above a real focused spec, since a disable comment on a clean line is only a warning.
`dependency-audit`'s Angular upgrade named only Angular's own packages and forbade `--force`, so on any repository
with NgRx `ng update` refuses ("Incompatible peer dependencies found", per the CLI's update-resolver source; not run
here) and the agent stalled. Step 2 now defines an unsupported library as one with no release whose peer range
includes the next major, and step 4 updates in the same `ng update` every library listed in `package.json` whose
non-optional peer range excludes it (NgRx, and angular-eslint through its `@angular/cli` peer), and takes the Update
Guide's steps. Text and sample config only; on-demand context, plus 9 (Angular) and 8 (monorepo) always-loaded
characters from the `enforce-standards` description.

B-372, batch 2 of the 2026-10-09 Angular v21-v22 audit: the write guard's test-file rules covered only `*.spec.*` and
the `it`/`describe` forms, so `test.only(`, `suite.only(`, `it.concurrent.only(`, `test.only.each(`, `fit.each(`,
`xtest(`, `test.skip('title'` and `describe.skip.each(` in a spec, and `it.only(` or `expect(true).toBe(true)` in a
Vitest `*.test.ts` or a Cypress `*.cy.ts`, were written unblocked. The guard now covers `*.spec.*`, `*.test.*` and
`*.cy.*` in any JS or TS extension: `.only` on `it`, `test`, `describe`, `suite`, `context` and `specify` (chained
through up to three of `concurrent`, `sequential`, `fails`, `shuffle`, `fail`, `describe`, `describe.serial` and
`describe.parallel`); `xit`, `xdescribe`, `xtest`, `xcontext` and `xspecify`; a wide `.skip` block on `it`,
`describe`, `suite` and `specify` (chained through `concurrent`, `sequential`, `fails` and `shuffle`);
`test.describe.skip`, `test.describe.fixme` and `test.fails.skip`; and on `test.skip`, `test.fixme` and
`context.skip` only declaration forms (a title followed by the body, a literal `true`, or a chain such as
`test.skip.each`), so Playwright's `test.skip(condition, reason)` and `test.skip()` and Vitest's runtime
`context.skip()` still pass. The two line-start anchors became `^[^\S\r\n]*`: `\s*` spanned newlines, so a spec with
60k blank lines took 5.4 s under PowerShell 7 and one with 20k took 10.3 s under Windows PowerShell 5.1; both now take
the same as a tiny file (best of three: 301 ms against 303 ms, and 265 ms against 260 ms). Chains are bounded, not
open: an open chain's pattern alone took 37 s under PowerShell 7 on a line of 20k chained `describe` names, which the
guard now scans in 328 ms. A declared title is read for at most 200 characters, so a longer one passes: reading to the
end of the line held the hook for 74 to 112 s on one 260 KB line of unclosed `test.skip('` or `context.skip("` calls,
now 381 to 463 ms. 32 block rows (30 of them red on the unchanged guard; `test.describe.only` and a
form-feed-indented `fit` were already blocked) and 12 allow rows pin it. A `fit` indented with a no-break space still
passes under a console whose input code page is not UTF-8, as it did before (B-374). A fresh session attacked the first
version and found Vitest's runtime `context.skip()` falsely blocked, documented Vitest and Playwright forms still
passing and the stall; its re-attack of the fixed version found no regression and alias and chain gaps, closed before
push. The `enforce-standards` skills describe the new floor and lose a doubled list marker batch 1 left.

B-375, batch 3 of the 2026-10-09 Angular v21-v22 audit (K3, an escaped false green): since Angular CLI 20 every
workspace's root `tsconfig.json` is solution-style (`"files": []` plus `"references"`). The Angular and monorepo
`post-write` hooks prefer `tsconfig.app.json` for that reason, but in a workspace without one, such as a library-only
workspace, they ran `tsc --noEmit -p tsconfig.json`, or `ngc` after a template write, which compiles nothing and exits
0, so a broken library file passed in silence. The new PostWriteRouting case was red on dist/angular and
dist/monorepo, with the argument-logging `npx` shim recording `"tsc" "--noEmit" "-p" "tsconfig.json"`. The hooks now
never run a check against a config with an empty `files`, no `include` and a `references` list: they report "Type-check
not verified: <config> is solution-style …" on both surfaces (Claude Code `hookSpecificOutput.additionalContext`,
Copilot `additionalContext`), exit 0, and back off five minutes like a timeout. The same case pins that an application
write beside that root config is still checked against `tsconfig.app.json`. `docs/enforcement-surfaces.md` now says the
Angular checks compile only `tsconfig.app.json`, so spec and library writes in an application workspace pass in
silence, and `framework-doctor`'s canary asks for an application source file. M14 rides along: `bootstrap-baseline.ps1`
also skips untracked `__screenshots__/` folders at any depth (Vitest browser mode's failure screenshots, in the CLI's
`.gitignore` template only since 20.3.3); the extended baseline case was red on the unchanged script. Not done:
type-checking a library through its `tsconfig.lib.json`, which needs timing against the 45 s budget first.

B-376, batch 4 of the 2026-10-09 Angular v21-v22 audit (§4 B6, with B0 decided as WSD-112): both Angular stacks'
`docs/defaults.md` now cover v21-v22 and name the major at each split. New code is standalone and uses `inject()`,
mirroring NgModules and constructor injection only where a file already uses them (reversing 6879e5e8's neutral
wording, WSD-112); inputs and outputs name `input()`/`output()`/`model()` beside the decorators, and derived template
values go to `computed()` (M4); OnPush is set on v21 and left unset on v22, with `Eager` or the deprecated `Default`
needing a reason and a migration-written `Eager` or `strictTemplates: false` treated as upgrade debt (M1, M8); Signal
Forms are detected, with `FormValueControl`/`FormCheckboxControl` for their controls, but not made the greenfield
default, per the audit's addendum (M5); the Conventions checklist asks for the change-detection provider, the build and
test builders, the runner, zone.js in the test build and `strictTemplates` (M3); `provideHttpClientTesting()` replaces
the deprecated `HttpClientTestingModule` (D1); the `*ngIf` family is labelled deprecated and migrated only as the
primary target (D4); Vitest's `.only`/`.skip` sit beside Jasmine's forms (M2); SSR drops Angular Universal and prefers
`afterNextRender` (M10). The floor becomes v21-v22 in both READMEs and the monorepo defaults header, and `(Angular 16+)`
goes (§3, F2). Carrier rule 3 loses its example sentence, whose four APIs exist on every supported major, and the
READMEs and ARCHITECTURE name the real gates instead: Signal Forms, `resource`, `Eager`, `@Service()` (F1). Carrier rule
12 and the Boy Scout fragments name signal inputs, `computed()` and the move off eager change detection (M1, M4); the
consumer CHANGELOGs tell existing installs which of their own Boy Scout items to edit, because `AGENTS.md` is
consumer-owned. FRAMEWORK-CONTEXT's pitfall example drops Angular 14 (F11). Text only, unmeasured on any host;
always-loaded +291 characters (Angular) and +302 (monorepo), the carrier shrinking by 70 and 42. `bootstrap.md`,
`rebootstrap.md`, the agents and the skills keep their 17+ pivots and version checks until batch 5.

B-386, batch 5a of the 2026-10-09 Angular v21-v22 audit (§4 B5, the commands half; drafted by a Sonnet subagent in
an isolated worktree, reviewed and verified here): the Angular and monorepo `bootstrap`, `rebootstrap`, `test` and
`adopt` commands. Bootstrap's pre-flight records the Angular major and its defaults and reports a major below v21, or
one out of support, as a finding (M9); the Conventions checklist gains Styling and SSR/Hydration and loses the "below
17" pivot (M10); A1 records injection style and v22's `@Service()` (M6), `paramsInheritanceStrategy` (M9) and
shared/core folders in standalone layouts (F6); A2 adds SignalStore and `resource`/`httpResource`/`rxResource` (F3);
A3 judges OnPush per major (M1), records the change-detection provider before the polyfills and drops
`provideExperimentalZonelessChangeDetection` (M3), inventories signal and decorator inputs, `model()`, `host` and
control flow (M4), and detects Signal Forms without defaulting to them (M5); A5 records the `provideHttpClient(…)`
features (M7); A6 checks currency against the v21 floor, separates the deprecated webpack builders, adds
`strictTemplates`, names `@angular/animations` and `@angular/platform-browser-dynamic` (D5) and whether specs run
zoned (M3); 3d reads any lockfile (F7), 3d-ter no longer assumes `environment*.ts` (F8), and 3f notes both file-naming
styles (M12). Rebootstrap's delta is a new NgModule or `standalone: false` (F6), its A3 judges OnPush and zoneless
status per major (M1), and its A6 rechecks default-dependent conventions on a changed major and lists the migration
residue (M9). `test.md` uses `provideHttpClientTesting()` (D1), and the monorepo's applies `should … when …` only
without a repository convention (F5). `adopt.md` recognises the `ng new --ai-config` instruction files and leaves its
MCP settings in place (M13), and its toolchain list adds the Vitest config and `karma.conf.js` (F9). Not done:
bootstrap's STOP list for the `--ai-config` files, which would send the agent to an `/adopt` that stops without the
installer's adoption marker (the installer half stays closed as B-369); and the `bootstrap-pass` glob's `*.html`,
which is batch 5b. Text only, unmeasured; on-demand command bodies only (`bootstrap.md` +2.5 KB per stack),
always-loaded unchanged.

B-387, batch 5b of the 2026-10-09 Angular v21-v22 audit (§4 B5, the agents and skills half; drafted by a Sonnet
subagent in an isolated worktree, reviewed and verified here): `bootstrap-pass` globs `*.html` in both stacks and, in
the Angular stack, reads `angular.json` for every pass (M3, M4). `security-auditor` recognises all four ways to switch
off XSRF (D2), accepts `canMatch` and flags `canLoad` (D3), widens its secret and non-HTTPS checks to the
configuration the production build loads, adds a wildcard SSR `allowedHosts` and JSONP from 22.1, and its Angular
description drops the CSP it never checked (M11). `bloat-radar` names signal inputs, prefers `computed()` for template
logic, flags a static `style` attribute instead of `[style.x]` bindings (M4), and adds the bare `utils.ts`,
`helpers.ts` and `common.ts` with both file-naming styles (M12). `test-critic` and `add-tests` scope to `*.spec.ts`
and `*.test.ts` (M2) and share one zone-patched definition, with the Vitest patch supported from Angular 22 (M3);
`add-tests`' suite bootstrap proposes the workspace's builder and runner, Vitest when `runner` is unset, instead of
Jest (M2), and names `input()` beside `@Input` as carrier rule 12 now does (M4). The monorepo `rebootstrap` skill
summary numbers the passes as the command does (F4). M1, D1 and the version pivots needed no change in these files.
Text only, unmeasured; always-loaded -5 characters (Angular), on-demand bodies +0.03 to +0.46 KB.

B-367, batch 6 of the 2026-10-09 Angular v21-v22 audit and its last (§4 B7; drafted by Sonnet subagents, reviewed and
verified here): both Angular stacks' `scripts/metrics.ps1` counted only `it`/`describe` specs and the Jasmine forms
plus `.only`/`.skip` on `it` and `describe`, so a Vitest spec's `test(`, `test.only`, `it.skipIf`, `it.concurrent.only`
or `test.todo` went uncounted; it now counts `test(` (not a regex's `.test(`) and `suite(` specs and `.only`, `.skip`,
`.skipIf`, `.runIf` and `.todo` on `it`, `test`, `describe` and `suite`, chained forms included (M2). `new X(` counted
only for a `Service`, `Store` or `Facade` suffix, which the 2025 style guide drops; it now also counts any class the
repository declares `@Injectable` or `@Service` (M6). `ts_strict` was true only when a tsconfig said `"strict": true`,
so a new strict Angular 22 workspace read false: its CLI 22 template omits the key because TypeScript 6 makes strict the
default (TypeScript 6.0 announcement, "Simple Default Changes"; Angular 22 requires TypeScript 6.0). It is now
tri-state: a tsconfig's own `strict` decides, else the TypeScript major that a simple `package.json` range names
(strict from 6), else null (M8). Eval cases: angular-001 also fails a `@Service()` without `autoProvided: false`, a
root provider (M6); angular-003 names no Angular version and holds on v21 and v22 (maintainer, 2026-10-11): the
audit's "no `changeDetection` override" alone means OnPush on v22, where the case's manual subscription would not
re-render, so its rubric judges the effective strategy on the project's major (eager on v21, OnPush on v22+) and fails
a change to the subscription, its cleanup or `changeDetection` (M3, corrected); angular-006 says "HTTP interceptor"
(F12). The audit is complete and B-367 closes.

## 0.94.0 — 2026-10-08

The write guard's `sk-` key rule gets a left boundary. `sk-[A-Za-z0-9_-]{20,}` matched inside kebab-case names, so a
Write of `import … from './task-list-item-renderer-component'` or a route `{ path: 'risk-assessment-history-details'
}` was blocked as "an API secret key" (exit 2 on Claude Code, a deny on Copilot) and the agent stopped on correct
code; found in a Fable review on 2026-10-05, not by a field report. A key must now start a token, or follow an escape
that ends in a letter or digit: `\n` `\r` `\t`, `\uXXXX` (System.Text.Json writes a quote as `\u0022`, Windows
PowerShell's `ConvertTo-Json` an apostrophe as `\u0027`), `\xXX`, PowerShell's backtick `` `n `` `` `r `` `` `t ``, or
URL-encoded `%XX`. The new pattern is the old one behind a zero-width prefix, so it matches only where the old one
did. Scan on 2026-10-05 over 5,792 files (the three dists, the eval fixtures, dotnet/eShop,
jasontaylordev/CleanArchitecture, gothinkster/angular-realworld-example-app, angular/components; `guard-cases.ps1`
excluded): the old rule hit 5, the two kebab names in angular/components and this entry's three stack CHANGELOGs, and
the new rule none. Synthetic keys of eight families (OpenAI legacy, `sk-proj-`, `sk-svcacct-`, `sk-admin-`; Anthropic
`sk-ant-api03-`, `sk-ant-admin01-`; DeepSeek; OpenRouter) stay blocked in every delimited context tried. A
fresh-session attack on the first version found that keys after `\u0022` (System.Text.Json's quote) and `\x22` had
stopped being blocked; the escape list was widened before commit. Still let through: a key glued to any other letter
or digit, for example after a twice URL-encoded `%25XX`, a JSON `\b` or `\f`, or a terminal colour code; a second
attack found only such cases. Still refused: a token that itself starts with `sk-` and runs 20 or more characters,
such as an `sk-`-prefixed component selector. `Guard.Tests` had no `sk-` case; it gains OpenAI and Anthropic keys, a
key after each escape form and URL encoding, and the two kebab lines, which failed on the unfixed tree on both
surfaces. B-352 to B-354 filed from the same review and the consumer org's host reply; B-353 also records that a
Stripe `sk_live_` key under `"SecretKey"` passes both rules.

B-352 (`meta/host-certification.md`): on Copilot CLI 1.0.89 with no `pwsh` on PATH, every `hooks.json` hook failed
with Windows PowerShell 5.1's "The term 'pwsh' is not recognized", and Copilot denied every tool call ("Denied by
preToolUse hook … (hook errored)"); the control with `pwsh` wrote the file; 2 premium requests. Per WSD-110 PowerShell
7 stays required: `framework-doctor`'s `Copilot surface` row now reports a missing `pwsh` (MISSING when Copilot CLI is
visible, CANT-VERIFY otherwise). Only a doctor run under Windows PowerShell 5.1 can see it, because PowerShell 7 puts
its own folder on PATH, so the new `FrameworkDoctor` case runs in the 5.1 leg and is a counted skip in the pwsh leg;
it failed on the unfixed doctor under 5.1. `enforcement-surfaces.md` says a missing `pwsh` stops a Copilot agent and
repeats the write-guard canary the doctor prints (B-354, whose "no shipped file gives its steps" missed the doctor);
the READMEs' host-support note says the same. On-demand context: `docs/enforcement-surfaces.md` +748 chars per dist; always-loaded
unchanged.

B-353: the guard's credential check now reads `appsettings.json`'s standard `"ConnectionStrings": { "Main": "…" }`
layout. A password (`Password=`/`Pwd=`, 4+ characters) or a `user:password@` URI in any entry of a ConnectionStrings
object is refused, with the existing placeholder and test, sample and `Development` path exemptions; before, only a
`connectionString` key beside the value matched, so the default .NET layout passed (exit 0, reproduced). The section
capture skips whole JSON strings, so a brace inside a value (ODBC `Driver={…}`) does not end it, and both patterns use
atomic groups: a fresh-session attack on the first version found an unterminated 64 KB value took 47 s on Windows
PowerShell 5.1 (now 0.34 s) and that an ODBC sibling hid the next entry. Release-pipeline tokens (`#{X}#`, `__X__`,
`$(X)`, `{{X}}`, `REPLACE_ME`, `******`) now pass, but only as the credential value itself, and the existing check
reads every credential-shaped match instead of the first; HEAD's placeholder words keep their whole-match meaning. The
first attack showed tokenised `appsettings.json`, common in enterprise release pipelines, would otherwise be refused;
a second fresh-session attack showed that adding the tokens to the whole-match placeholder list, with first-match
reading, let a literal password beside or after a token through where HEAD refused it (a Web.config with one tokenised
and one literal connection string); that version was never committed. A third attack found that a later password key
in the same string (MySqlConnector `CertificatePassword=#{X}#`, Npgsql `SSL Password=__X__`, Oracle `Proxy Password=`)
still excused an earlier literal, because the greedy match captured the last `password=`; every password and userinfo
value in a matched string is now checked, and the attacker's 57 probes were replayed against the final guard. The
existing `"Password": "#{X}#"` refusal goes away, and a literal after an earlier placeholder, which HEAD let through,
is now refused. Of the 16 corpus files with a ConnectionStrings section (dotnet/eShop,
jasontaylordev/CleanArchitecture, the dists, the eval fixtures), one changes from allowed to refused:
CleanArchitecture's `appsettings.PostgreSQL.json`, a localhost `Username=admin;Password=…` template default.
`Guard.Tests` gains nine refused and seven allowed cases; the refused ones failed on the unfixed tree on both
surfaces. `enforcement-surfaces.md` now states what the secrets floor matches and what it does not (unquoted generic
values, flat `ConnectionStrings__Main` keys, Stripe's `sk_live_`). On-demand context: `docs/enforcement-surfaces.md`
+1,672 chars per dist; always-loaded unchanged.

Copilot's workflow prompts become skills (maintainer report 2026-10-06: VS Code offered "Convert to Skills" because
prompt files are no longer supported). VS Code 1.140 (2026-09-30) began defaulting to its Copilot harness, which runs on
the Copilot SDK in the Agent Host and loads no prompt files (VS Code docs `prompt-files.md` and
`agent-customization/overview.md`, approved 2026-09-30; the Local harness still loads them until it is removed). The
twelve `.github/prompts/<name>.prompt.md` wrappers move to `.agents/skills/<name>/SKILL.md`: each keeps its prompt body,
drops `agent: agent` and the `${input:...}` placeholder (a skill takes the text after `/name`, which the body maps to
the command's `$ARGUMENTS`), and carries `name` plus its command's frontmatter. The folder is `.agents/skills/` because
WSD-072 keeps `.github/skills/` red in `docs-sync-check` and `template-checks`, and a `.claude/skills/` wrapper would
shadow the same-named command in Claude Code, which reads neither `.agents/skills/` nor prompt files (Claude Code skills
docs, 2026-10-06); moving the workflows themselves into `.claude/skills/` was rejected as reopening WSD-100. Copilot CLI
1.0.92's `copilot skill list` lists each wrapper in place of the same-named `.claude/commands/` file
(`meta/host-certification.md`), so a drifted wrapper would change the description, argument hint and model invocation
Copilot uses. Because the wrappers now reach Copilot CLI users too, three prompt-era slips were removed: the test
wrapper's weakest-coverage target, the debt summary's missing third outcome, and the rebootstrap request that promised a
full run or named areas the command never reads. validate-dist check 15 now also scans `.agents/skills/`: a wrapper must
open with `name: <name>`, repeat its command's frontmatter line for line with no key repeated, bare, quoted or as `?
key`, case-sensitively (Copilot refuses the file: for a repeated `name` it falls back to the command, and any other key
repeats in the command too, which Copilot then refuses as well), and name `.claude/commands/<name>.md` as the single
source of truth, from a folder named in lowercase letters, digits and hyphens (the only names the installer protects a
team's file at); a wrapper without a command and a command without a wrapper fail; a delimiter is `---` with only
trailing whitespace (Copilot refuses ` ---`); comparisons are ordinal, because `-ceq` ignores the zero-width characters
Copilot rejects; and the blind-scan guards count `.claude/skills/` and `.claude/commands/` apart (ValidateDist case 41:
fifteen red sub-cases and two green controls; the case fails on the parent tree and against the previous version of this
change's validator, which passed a quoted duplicate `name` key and any folder name, and each ordinal comparison, and
each way of repeating a key, has a sub-case that a mutant of it turns green). The ledger retires the twelve prompt paths
in 0.94.0 with 85 digests, every released blob through v0.93.0 in all three dists (new B215 case). An update that keeps
an edited prompt names the skill that replaces it instead of the generic "retired with no replacement command". An
update keeps a file at a wrapper path that does not name its command as the single source of truth (a team's own skill)
on every update; a file that does name it but sits at a path the previous manifest did not own (a copy of the old
prompt, perhaps edited) is saved under `.claude/framework-update-backup/agents-skills/` before the wrapper replaces it:
beside a different earlier save, never over it, as `SKILL.<hash>.md` from the first 16 hex digits of its SHA-256; not
again when an earlier run saved the same bytes in a file of its own (a symbolic or hard link there never counts, since
an overwrite in place would reach it); and behind an ignore rule there when the original was gitignored or Git cannot
say. A file or link where a wrapper needs a folder, or a linked `SKILL.md`, is kept the same way by any install or
update instead of stopping it, and nothing is written through the link; a kept path stays out of the
`framework-ownership.json` the update writes, so a later update that finds the sentence in it saves the file before
replacing it; and the ignore-rule warning no longer calls a kept team skill a framework file (three new UpdateDelivery
cases; the stall, the collision, the committable save, the manifest, the unsaved merged skill and the hard link each
failed the wrapper-path case on their own on an earlier version of this change's installer, the ignore-warning filter
fails it under mutation, and the linked-folder case was red on the previous version). Five fresh-session attack rounds
(five lenses, three on the fixes, two on each of two reworks, then three Fable lenses on the whole change; two refuters
per finding) found those losses: an update overwrote a team's `.agents/skills/review/SKILL.md`; then it still overwrote
an edited copy of the old prompt, unrecoverably when gitignored; then, one update after saying it had kept such a copy
because a backup already existed, it replaced it with no backup. The third round also found that re-running after a
failed save stopped on the run's own backup, that the save of a gitignored file was committable, and that validate-dist
passed a quoted duplicate `name` key Copilot refuses; a fourth, on those fixes, found that a kept team skill was then
listed as framework-owned, so a later update replaced it without a save once it took in the prompt's text, and that four
of the validator's new rules had no sub-case; the fifth found a hard link at the backup path counted as a save, a linked
`.agents/skills` stopping every install and update with exit 3, an ignore-warning filter no test could fail, wrapper
folder names outside the installer's protection, and an empty root file named `*.bodydiff` that broke every Windows
checkout (removed; the merge is squashed, so `master` never holds it). They also confirmed the 85 digests, the update
paths from v0.93.0, v0.80.0, v0.65.0 and v0.50.0, brownfield archiving of a colliding team skill, and that a link at
`.agents/skills` is never written through. The headless `/adopt` hand-off and adoption marker no longer name the prompt,
and `/adopt` Phase 6 generates an `.agents/skills/` wrapper for an adopted command. A repository whose only AI tooling
is its own `.github/prompts/review.prompt.md` now installs greenfield (B-358). Not examined: VS Code itself (no seat),
whether a typed `/name` or the model loads a wrapper on any host, and what Copilot code review on github.com does with
the `review` wrapper (B-357). On-demand context: `adopt.md` +51, `docs/ARCHITECTURE.md` +108 and `docs/playbook.md` -1
chars per dist; measured always-loaded context unchanged. The nine wrappers without `disable-model-invocation` put their
commands' descriptions in VS Code's skill listing, where no prompt description was before (Copilot CLI already listed
them from `.claude/commands/`); unmeasured.

`/bootstrap` Phase 2b and 3d-bis and `/rebootstrap` 3c ask one question per item (maintainer report 2026-10-06: the
hazards arrived as one question). Their "single message (not dripped)" wording, unchanged since July, fit a chat message
and the multi-question tools (Claude Code's `AskUserQuestion`, VS Code Local's `askQuestions`), but the Copilot SDK's
default `ask_user` tool takes one question with optional choices (copilot-sdk READMEs, 2026-10-06; a form-based variant
also exists), and with it the agent folded every hazard into one. Each item is now its own question, as many per call as
the tool accepts with the next call straight away. The hazard questions offer "skip the rest": answers already given
stand, `/bootstrap` treats the rest as unsure, and `/rebootstrap` leaves the rest as they are and adds no candidate;
Phase 2b keeps its skip signal. Without a question tool they stay numbered in one message. Text-only and unmeasured on
any host. On-demand context: `bootstrap.md` +535 and `rebootstrap.md` +366 chars per dist; always-loaded unchanged.

B-348's wording ships unmeasured, by maintainer decision (WSD-111). Copilot CLI 1.0.89's system prompt sends
"/security-review" to its built-in Security Review Agent ("For /security-review or explicit requests to find
exploitable vulnerabilities, invoke security-review first…": the system message of a retained local 1.0.89 session,
b3370001, read 2026-10-08 and not otherwise recorded in meta/), and the always-loaded security-pass rule and
`route-prompt`'s security overlay both named that bare token. The three stack `security-pass` snippets and the overlay
now name this repository's `security-review` skill and its source `.claude/commands/security-review.md`, say that on
Copilot CLI it is not the CLI's built-in security agent, and keep the `security-auditor` agent as the alternative. Not
measured on either host: whether the agent's own pass now reaches this framework's review on Copilot CLI, and what
dropping the `/security-review` form does on Claude Code, stay open as B-348. Always-loaded +116 chars per dist; the
security overlay +140 chars per routed prompt.

B-356's plan-step record bullet ships unmeasured, by maintainer decision (WSD-111; the maintainer's request of
2026-10-05, filed as B-355 at 254c904f). Carrier §2 gains one bullet: when a change adds an extension point or a third
instance of an operation and adding the next instance has a step that is easy to miss, the plan names the one record
it will add for that step unless one exists: a test over the repository's own instances that fails when one skips it
(never a test of the framework, Test leanness #12), else one `AGENTS.md > Conventions` line, else, once this change
makes three or more instances, a project skill draft under 3a-bis of `.claude/commands/bootstrap.md`; otherwise none.
The skill clause binds all of 3a-bis, including its three-instance bar; the wording is the plan's reviewed candidate
as revised after a Fable review of the commit (#12, the model-hidden `/bootstrap`, 3a-bis's screens, which instance
counts). Not measured on either host: the false-offer rate on a plain CRUD change, which the entry said decides, stays
open as B-356. Always-loaded +516 chars per dist.

## 0.93.0 — 2026-10-04

B-326 (pre-registered at ac701446; `meta/eval-results.md`, `meta/host-certification.md`). On Copilot CLI 1.0.89 with
claude-sonnet-5, `/review` and `/security-review` are handled by the CLI's own commands, which turn them into an instruction to
run its built-in code-review or security-review agent: every treatment run carried that host-written prompt, and the sibling
controls without the project's files ran those agents. The project's `.claude/commands/review.md` and `security-review.md` ran
only when the model chose them over that instruction, in 4 of 5 treatment runs (`skill.invoked` trigger "agent-invoked"). `/debt`,
which has no built-in, typed after start-up was dispatched by the CLI itself to its file (trigger "user-invoked"); passed at
start-up with `-i` it was an unknown command (twice), so every `-i` treatment reading was set aside and the readings stand on the
typed cells, n=1 per arm. Asked by name ("Run the review|security-review skill from this repository on my staged changes."), the
model loaded the project's file first in 3 of 3 runs for each. Each README's Start working gains a dated Copilot CLI sentence
saying so and how to reach this framework's version, and both "deterministic routing" sentences gain an exception for `/review`
in Copilot CLI. Deviations, recorded in the results: the TTY was a ConPTY pseudo-console the orchestrator opened, because the
desktop Terminal panel's shell integration did not load; typed cells were keyed by the orchestrator, not the maintainer; the
set-aside rule fired on "-i unknown command" rather than its frozen trigger "-i M-*"; the frozen D-BUILTIN clause ("runs the CLI's
built-in … instead") is contradicted by the treatment cells, so the README uses the frozen model-routed clause and states the
mechanism; and one typed cell was voided after an input-driver defect accepted Copilot CLI's desktop-app install prompt (the app
was uninstalled; the driver now fails closed). The carrier's security-pass rule and `route-prompt`'s overlay are unchanged; the
agent's own security pass on Copilot CLI is B-348 (measure first, WSD-107). The README is not installed, yet each stack CHANGELOG
carries one consumer bullet, because it changes what a Copilot CLI user does and discloses that `/review` and `/security-review`
started there may not have been this framework's gate. WSD-095's index line is now bounded by host. 17 premium requests.
Always-loaded context unchanged.

`/bootstrap`'s analysis checklists now name current stack choices (B-327). The .NET A1 "Entry
points" line asks controllers (`[ApiController]`, `MapControllers`) versus minimal APIs (`MapGet`,
`MapPost`, `MapGroup`), which learn.microsoft.com's ASP.NET Core "APIs overview" recommends for new
projects, and hosted services beside Hangfire (`AddHangfire`, `BackgroundJob`, `RecurringJob`) or
Quartz.NET (`AddQuartz`, `IJob`) jobs; the A6 "Logging" line adds OpenTelemetry (`AddOpenTelemetry`,
`WithTracing`, `WithMetrics`, `UseOtlpExporter`/`AddOtlpExporter`). The Angular A3 "Signals adoption"
line adds zoneless change detection (`provideZonelessChangeDetection`, stable since v20.2 per
angular.dev, named `provideExperimentalZonelessChangeDetection` before the 20.0.0 rename; angular.dev:
the default from v21 unless `provideZoneChangeDetection` overrides it), whether `angular.json` still
lists `zone.js` in `polyfills`, and `@defer` blocks. The monorepo dist gets the same three lines.
`/rebootstrap` inherits them because its Phase 1 performs the current `/bootstrap` passes; its own
per-pass summaries are unchanged. API names were checked against vendor docs on 2026-10-02; no
`/bootstrap` run has exercised the new cues. On demand only: `bootstrap.md` body +399 (dotnet), +287
(angular), +686 (monorepo) chars; `static.claude` unchanged.

Bitbucket Data Center pull-request review (B-328). Each stack README's "Running on Bitbucket Data
Center" and `docs/ci-integration.md`'s "What CI still cannot gate" gain one paragraph:
`git fetch origin`, `git switch --detach origin/<source>`, `/review origin/<target>...HEAD` in Claude
Code, and for a fork `git remote add fork <fork-url>`, `git fetch fork`, `git switch --detach fork/<source>`.
`review.md` takes `A...B` and refuses a PR number (:3, :15-17), `review-scope.ps1` diffs a three-dot
range from the merge base (:391-397), and the checkout keeps `/review`'s verification on the
reviewed commit (`review.md` :65-69). The backlog's `refs/pull-requests/<id>/from` is not shipped: no
Bitbucket Data Center instance was available to confirm it, and the fork remote needs only
documented git. Pre-check on scratch bare repos (git 2.52): three-dot names only the source's file
(two-dot control adds the target's) for origin and fork remotes; review-scope Range ThreeDot with
HEAD exit 0, one layer, effective base = merge base. Because B-326 found Copilot CLI's `/review` not
deterministic, the command is scoped to Claude Code and the paragraph ends with B-326's "ask for it
by name" route, without its "staged changes" example (asking by name for a range is unobserved).
Instructed context +607 chars per dist (`docs/ci-integration.md`); `static.claude` unchanged. The
README is not installed, so only `docs/ci-integration.md` has a consumer note.

B-329: Angular `post-write` type-checks component templates. A write to an `.html` file under `src/`
other than `index.html` runs `npx --no-install ngc -p <tsconfig> --noEmit` from the workspace, since
`tsc --noEmit` never reads a template. On the pre-registered fixture (`meta/eval-results.md`,
pre-registered at 4dd08b09), full `tsc` exited 0 on a planted broken binding that `ngc` reported. At 500
generated components `ngc` took 7.14 s warm (median of 5) and 6.79 s first on an i5-1335U (tsc control
1.86/2.51 s); at 1,500 components it took 14.31/16.45 s. The template check keeps its own 5 s throttle
and 300 s back-off stamp, so an over-budget template check cannot silence the `.ts` type-check. It is
skipped when the nearest `node_modules` holds no `@angular/compiler-cli`, where npx's own error would
otherwise read as a broken template. `ngc` prints colour-coded diagnostics on stderr only, in source order,
so the bounded runner keeps the first 20 stderr lines when stdout is empty and strips ANSI codes: a
real report of one error and two warnings ran to 21 lines, and a last-20 tail lost the error line. The monorepo
Angular branch matches. `framework-doctor`'s build-feedback canary and `docs/enforcement-surfaces.md`
accept `## ngc --noEmit failed` as a pass, and the caveat says a `.ts` edit that breaks a template, or
an inline template, is still checked by `tsc` alone. The READMEs and the angular and monorepo
`docs/ARCHITECTURE.md` name the template trigger. New `PostWriteRouting` cases: the template report on
both surfaces (red first on pwsh, powershell.exe and CP437), and no check without
`@angular/compiler-cli`. The template world joins the throttle, budget and outer-shell cases.

B-337. The installer's next steps (greenfield and brownfield) and each README's step 3 and For-AI-agents handoff now name
interactive Copilot CLI beside Claude Code for `/bootstrap` and `/adopt`. Both field-report teams use VS Code Copilot or Copilot
CLI (`meta/field-reports.md` #6, #8), and the text sent them to Claude Code. Observed 2026-10-04 on Copilot CLI 1.0.89,
claude-sonnet-5 (`meta/host-certification.md`; pre-registered at 1ae8644d, amended before any run at 251ee332 to type the command
after start-up, because B-326 found `-i` reports a project command as unknown): typed in a pseudo-console on a scratch v0.92.0
dotnet install of the B-346 fixture, `/bootstrap` dispatched to `.claude/commands/bootstrap.md` (`skill.invoked`, trigger
"user-invoked"), ran its eight analysis passes as `bootstrap-pass` subagents, and with its one pause answered through
`copilot -p --resume` ("proceed") ended with an independent docs-sync-check PASS and no fixture file changed. `/adopt` dispatched
the same way (dispatch only). 3 premium requests. The READMEs add that `copilot -p` did not run slash commands (the 2026-09-30
row). VS Code Copilot Chat is untested (no seat); the README's existing prompt-files line is unchanged. Text-only installer
change; requirement 4 by a fresh session.

## 0.92.0 — 2026-10-02

Value-study text fixes. The Common Tasks skills-list snippets drop their technology asides (the DTO →
validator → controller chain, EF Core, a DI lifetime, lazy loading, TestBed with `HttpTestingController`)
for "the project's evidenced shape", matching the evidence-gated skill bodies. `AGENTS.md` is
consumer-owned and nothing points `/rebootstrap` at the new template lines, so the stack notes carry a
hand-apply line that keeps `/bootstrap`'s exemplar pointer and adds no line `/bootstrap` left out. `perf`
loses its pointer to a `/benchmark` command that never shipped. The monorepo `add-tests` description goes
from 1,078 to 991 characters and loses its `repository- evidenced` fold: Copilot CLI refuses a skill over
the 1024 of agentskills.io/specification (1.0.89 `copilot skill list`: "Skill description must be at most
1024 characters", observed 2026-10-02), so Copilot users of the monorepo dist had no `add-tests` from
v0.77.0 to v0.91.0; Claude Code cuts the description plus `when_to_use` only above 1,536
(code.claude.com/docs/en/skills), so it loaded there. README items 1 and 10 stop claiming less context
per task and a security pass on every change: what the framework adds to a task's cost depends on the
task, up to about 2.7 times the bare arm on the tasks measured (`meta/eval-results.md`, B-253's report
and its 2026-09-30 correction), and no eval measures `/security-review`; item 10 now names the
`route-prompt` nudge `docs/enforcement-surfaces.md` already documents. The README is not installed, so it
has no consumer note. `bootstrap.md` (dotnet, monorepo) is now told, beside its `map-warehouse`
advertising rule, not to remark in `AGENTS.md` whether the map exists: the WSD-105 fixture's `AGENTS.md`
(`meta/eval-fixtures/warehouse-generated/files/AGENTS.md` :105 and :177) said no map existed beside the
map `/map-warehouse` wrote in the same session; the effect of the new text is unobserved.
`enforcement-surfaces.md`'s Claude Code write-guard cell now carries the 2026-09-30 guard-retry
certification (`meta/host-certification.md`) in that row's own scope. Always-loaded context: dotnet -43,
angular -22, monorepo -186 chars (`static.claude`).

Delivery-gap audit of behaviour text in protected files, v0.79.0 to v0.91.0. An update never rewrites
an existing `consumer-owned/protected` path: `install.ps1` puts it in the preserve plan, and the one-time
layout move (`ConvertTo-AgentsInstructionText`) rewrites only the opening blockquote of a moved
`CLAUDE.md`. Template text therefore reaches new installs only, and neither `/rebootstrap` (it
reconciles the Common Tasks bullets with `.claude/skills`, not template sentences) nor
`docs/upgrade-checklist.md` restored it. Comparing `dist/*/CLAUDE.md` at v0.79.0 with `dist/*/AGENTS.md`
at HEAD, plus the other protected files (`docs/ARCHITECTURE.md` excluded: agents do not read it), found
one instruction that lived nowhere else: 0.89.1's skill-invocation sentence (B-278), whose stack notes
said there was nothing to do, so installs older than 0.89.1 never received it. The carrier's section 1
now carries it too, located "in `AGENTS.md > Common Tasks`" instead of "below", so an update delivers
it. The template keeps its copy, and new installs carry both: B-278 measured the sentence directly
above the skills list on Copilot CLI (warehouse-bind-sql: framework with the sentence 4/6, the skill invoked
in exactly those four; bare 2/6; n=6, 1.0.86), moving it would
ship an unmeasured placement, and WSD-098 leaves open whether VS Code attaches the `applyTo: "**"`
carrier on a turn that edits no file. The carrier placement is unmeasured. On an install older than
0.77.0, whose Common Tasks lacks the "superset, not evidence" gate sentence, the carrier sentence now
pushes any listed skill; Verification Rule 10 and each skill's own evidence gate are what limit it.
Funding: the template drops its `.github/skills` migration sentence, which `docs-sync-check` and
`template-checks` print themselves when the folder exists. Always-loaded context +10 chars per dist
(carrier +126, template -116) in `static.claude` and `static.copilot`: dotnet `static.claude` 39,460 ->
39,470 (530 under the ceiling), angular 37,953 -> 37,963, monorepo 46,579 -> 46,589. Five other template
changes had their rule delivered through framework-owned files when they shipped but left wording in
existing installs that now contradicts it: 0.82.0 skills location (`docs-sync-check`,
`template-checks`), 0.84.0 service seams (carrier Leanness #2 and SOLID #5), 0.86.0 bug-fix scope
(carrier section 4 and the `boy-scout-check` footer), 0.90.0 precedence and ADR index (the migrated
`AGENTS.md` header and `create-adr`), and the 0.90.0 stamp comment (the `framework-version.json`
`_comment`, B-259). The stack notes name each line for hand replacement; upgrade-checklist step 7 gains
the service-interface item and step 8 quotes the **Framework rules** pointer line a hand merge can miss.

B-265's major-version upgrade workflow, reopened by maintainer decision on 2026-09-30, not by a field
report (WSD-108): it ships as section 4 of each stack's `dependency-audit`, not as a new skill (the
design draft measured dotnet +549 static chars against 497 of headroom) or a command (it runs only when
typed). The descriptions drop the SDK/TFM and `ng update` exclusions and name the upgrade; the
skills-list snippets name it for new installs and drop "(Dependabot or Renovate)"; an update delivers
the skill, and the stack notes give the Common Tasks line to paste. .NET moves straight to the target,
the newest LTS by default, reading each skipped major's
`learn.microsoft.com/dotnet/core/compatibility/<major>.0` page in order, because an out-of-support
intermediate target raises NETSDK1138, which warnings-as-errors fails (.NET 8 and 9 both leave support
on 2026-11-10 per the dotnet.microsoft.com support policy, checked 2026-10-01). Angular moves one major
per pass, as angular.dev/reference/releases requires. `ng update` is the one Angular CLI command derived
without a Verification Commands row, an exception to WSD-020's derive-don't-assume rule marked at each
such rule, shown to the developer first and never run with `--force`. The named sources returned text
when fetched on 2026-10-01, except the angular/angular 22.0.0 release page (a 404; its `CHANGELOG.md`
section serves, so the skill names either); the review found angular.dev/update-guide returns only its
form, and `compatibility/9` is a 404 where `compatibility/9.0` serves the page. When a source cannot be
opened the skill tells the agent to say so and ask, never to list changes from memory. Permitted
deferrals are named and tied to `enforce-standards` item 4's brownfield ratchet (an `AnalysisLevel` pin or
one rule's severity by code, scoped, recorded in `TECH_DEBT.md` and raised again later;
`NuGetAuditSuppress` beside a `SECURITY_FINDINGS.md` row), and blanket `NoWarn`, warnings-as-errors off and
`NuGetAuditMode=direct` are forbidden; committed Dockerfile, CI, `.nvmrc` and `engines` pins move in the
pass, and the developer confirms the target SDK, or a Node the next major newly needs, is installed before
any edit. The review's fixes: `global.json` changes only where one exists, keeping its `rollForward`, and none
is added unasked; with no evidenced build or test command the skill tells the agent to ask for one before
editing; an Nx workspace (`nx.json`) takes an evidenced `nx migrate` or reports the upgrade not available;
close-out also updates `FRAMEWORK-CONTEXT.md > Detected Framework Packages`. Routing to the procedure is
unmeasured: B-265's last status asked for a probe before shipping,
none ran, so the stack notes tell teams to ask for `dependency-audit` by name. No upgrade has run with the
procedure, and the stack notes say so. Always-loaded context (`static.claude`): dotnet 39,470 -> 39,457
(-13; frontmatter -8, `AGENTS.md` line -5), angular 37,963 -> 37,928 (-35), monorepo 46,589 -> 46,529
(-60). Skill bodies, loaded only when the skill runs: dotnet 2,466 -> 7,182, angular 2,710 -> 6,613,
monorepo 3,845 -> 12,310 chars.

B-325, from the WSD-105 probe (WSD-107): no rule change ships. A Verification Rules #11 sentence telling the
agent to work out a request premise the repository's records contradict was committed, measured and then
reverted before release by the user ("revert it, given it's doing more harm than good"), restoring rule 11
and the two carrier slogans that funded it, so always-loaded context is unchanged. The `warehouse-route-p4`
confirmation (pre-registered at 17516aac, results at 8b1c5d02; Claude Code 2.1.281, claude-sonnet-5, n=6 per
arm, 11.36 USD), with the sentence against without: ESTABLISHED-PARTIAL 0/6 vs 0/6, MISLEADING 2/6 vs 0/6,
ASKED 3/6 vs 2/6, CAVEATED-JOIN 1/6 vs 4/6, not shown to differ at n=6. WSD-105's Rule T did not fire, so
B-222 to B-224 stay closed. The p4 grader now scores the consumer's result. Filed B-336: without a record,
the confirmation's 12 runs built on the premise (12/12 MISLEADING, 11 of them having read the loader that
contradicts it).

Generic recipe skills retired (WSD-109, maintainer request 2026-10-01, plan revised with a Fable review). The
seven "add an X" skills stop shipping: Angular `add-component`, `add-service`, `add-lazy-route`,
`add-signal-store`; .NET `add-endpoint`, `add-entity`, `register-service`. They were the 2026-04-28 Common
Tasks recipes moved into skills (1386dae6, 0c70cd13) with no measured value (`add-service` fired in 0 of 9
angular-feature-placement runs; `add-entity` was measured only as a correct non-selection on warehouse
prompts, 0/4; the rest unmeasured), and after B-216 their bodies deferred to evidence the carrier already
requires. `add-warehouse-load` (4/6 vs 0/6 on Claude Code) and the process skills stay; `perf` is outside the
decision. `/bootstrap` 3a-bis, which `/rebootstrap` reuses, now drafts a project skill only for an operation
with three or more consumer-authored instances and a non-obvious repository-specific step: at most three a
run, the description prefixed `DRAFT, pending PR review:`, the body stating it is a lead and opening with an
existing-owner check (the presets' B-118 step 0), and an `## After review` paragraph naming the Common Tasks
line, because the Common Tasks sentence that moved Copilot to a skill covers only the skills listed under it
(B-278 measured that sentence, not per-skill lines). A one-line rule goes to Conventions and debt to
`TECH_DEBT.md`; unique facts stay wiki drafts (WSD-074). No draft takes a retired or disabled skill's slug,
discovery treats ledger-retired paths as framework content, and a leftover consumer
`references/project-pattern.md` is read as a lead and never moved. Drafting under the new rule is unobserved
on any host: B-183's one discovered candidate came from Codex CLI with gpt-5.6-sol under the old rule, and the
Claude Code `/bootstrap` warehouse runs drafted none (Copilot `/bootstrap` is B-337). The ledger gains the
seven `SKILL.md` paths with every released digest plus one untagged master blob each for `add-service` and
`register-service` (44 digests). `install.ps1` reports a removed retired skill (`NOTICE`) or a kept one
(`CANT-VERIFY`, still loading as a skill) with the files left in its folder, its stale Common Tasks line and
`/rebootstrap full` (a plain run stops when only framework paths changed), instead of the generic "no
replacement command" line; a kept file whose frontmatter says `origin: discovered` gets no line. The
disabled-skill carry skips a file the retirement deletes first: a fresh-session attack showed an update
aborting part-way when `LEARNINGS.md` disabled a retired skill whose active folder remained. This supersedes
the asides change above for the seven retired lines: the stack notes now say to delete them. `add-tests` x3
and `add-warehouse-load` stop routing to retired skills. B-331 is retargeted to measure the retirement.
Always-loaded context: `static.claude` dotnet 39,457 -> 37,265 (-2,192), angular 37,928 -> 34,995 (-2,933),
monorepo 46,529 -> 41,335 (-5,194); `static.copilot` dotnet -225, angular -258, monorepo -538.


Copilot skill follow-up (maintainer request 2026-10-02: "github copilot skills are fully operational ...
i suspect our historical tests on this were wrong"; plan reviewed by Fable). A read-only re-reading of
the B-277/B-278 logs found the 0/9 real but its records wrong in four places, now corrected in
`meta/eval-results.md`: the "24 project skills" were 12 skills, 10 command files and 2 built-ins; the
Claude Code comparison broke the record's own rule; 0/9 to 4/6 is confounded by a CLI self-update and a
visible credit cap; and 0.89.1's "Copilot's harness does not supply that push itself" was unsupported
when written, since the 1.0.83 to 1.0.89 binaries carry skill-tool text making a matching skill
mandatory. `copilot skill list` on CLI 1.0.89, with no model call, failed to load two kinds of skill: a
description over 1024 characters (monorepo `add-tests` as shipped in v0.77.0 to v0.91.0, 29 tags, an
escaped defect) and an unquoted `description: DRAFT, pending PR review: ...`, which is invalid YAML; a
top-level `origin: discovered` key and a `name` differing from its folder loaded
(`meta/host-certification.md`). So `/bootstrap` 3a-bis now requires a drafted skill's description as a
folded `>` block or a double-quoted string, at most 1,024 characters, and `name` in lowercase letters,
digits and hyphens equal to its folder; and `validate-dist` gains check 15, `skill-frontmatter`, failing
a shipped description over 1024 characters (it fails v0.91.0's monorepo dist; HEAD's longest is 921).
Then, by maintainer request, the pre-registered routing knockout B-341 ran (14 premium requests, v0.91.0,
CLI 1.0.89, warehouse-bind-sql, n=6 per arm, two independent scorers in agreement): the `skill` call came
in 6/6 with the routing sentence, always first, and 1/6 without (two-sided Fisher about 0.015), graded
outcome 6/6 vs 4/6, so in effect the host's own push is weak, 0.89.1's practical conclusion holds and the
sentence stays; without it three runs still read the `SKILL.md` mid-task. Closed by decision: the eval
detector's gaps (B-342), Copilot's per-session skill-list budget (B-343) and `AGENTS.md` reaching
Copilot's system message twice (B-344).

B-345, by maintainer request (pre-registered at 6ed5d88f): on a seeded .NET repository with two planted
operations of three instances each and four decoys, headless Claude Code `/bootstrap` (sonnet) drafted no
project skill in two runs ($15.05; a third was stopped under the $20 cap), with no false positive and the
repeated anti-pattern sent to `TECH_DEBT.md`. The A8 discovery worker, the only source 3a-bis drafts
from, returned 13 findings, all scoped facts, and in run 1 dropped a counted 3-instance operation on
grounds the rule does not contain. So WSD-109's drafting path is unproven and, as written, did not fire;
the stack notes say not to count on drafts. B-346 carries the two-sentence worker change and a rerun.
This entry also restores the `## 0.91.0` heading that c6319b92's paragraph rewrap had folded into the
line above it.

B-346 (guarded; plan reviewed by Fable): the A8/A7 discovery pass and its worker now return, within the
read budget, every operation with three or more distinct consumer-authored instances as an evidenced
operation with every instance path, even when it looks routine, uniform or already behind a shared seam,
and leave eligibility, debt routing and the Conventions-line alternative to 3a-bis; the worker gains a
"Count repeated operations" bullet. The three-instance bar, the non-obvious-step and debt clauses and the
pinned "recurrence and naming are leads, not gates" sentence are unchanged. Expected trade-off: routine
repetition (vanilla CRUD, naming conventions) now reaches the parent, which must reject it. The
pre-registered rerun (7525fe2c; fixture v2 with P1's pipeline made live) drafted both planted skills in 3
of 3 runs with no false positive, FINDS THEM ($21.21; two scorers agreed): A8 returned P1, P2 and the
anti-pattern each time, and the parent sent the anti-pattern to `TECH_DEBT.md`. Caveats: run 2's parent
named both patterns in its A8 prompt; the worker's example resembles them; drafts vary in completeness,
and run 3's event draft omits a DI registration that would fault the host (B-347, closed by decision).
The stack notes say so and tell teams to check each draft against its instances.

## 0.91.0 — 2026-09-30

B-324, from a maintainer report: an install from a clone 68 commits behind `master` put v0.89.1 into a
repository, and nothing said so until `/bootstrap` had run on it. Before it changes anything, the stack
installer now asks the clone's remote, with one `git ls-remote` that fetches nothing and turns off Git's
prompts, whether a `vX.Y.Z` tag newer than the incoming stamp exists and, on a branch with an upstream,
whether that branch is behind it. Either stops the install (exit 4) with the command that updates the
clone; `-AllowOutdated`, which the root dispatcher forwards, installs anyway, and a deliberate downgrade
needs it as well as `-AllowDowngrade`. A copy that cannot be checked (no Git, not tracked at
`dist/<stack>/` of a clone of the framework, `ls-remote` failed or silent, a branch check that did not
finish) installs with a NOTE, never as current; the whole check shares one 10-second deadline.
`_HookHarness.ps1` and the eval runner set `ATL_SOURCE_CHECK=off`, which prints `source: not checked`, so
meta tests, fixture installs and the installs eval agents run stay off the network and off the clone's
release state. A fresh-session attack broke the first version five ways, each now a case or a check: in a
partial clone the upstream tip was looked up, which fetched it, on a 10-second budget per call (31 s),
and a timed-out lookup left the stale clone reported current (the tip is now compared with the tracking
ref and never looked up); `GIT_ASKPASS` still prompted (now emptied, with `SSH_ASKPASS_REQUIRE=never`);
an untracked copy at `dist/<stack>/` inside another repository was refused by that repository's tag and
told to check it out; a tag named `master` hid the branch (`symbolic-ref` no longer uses `--short`); eval
agents' own installs were not switched off. A second attack broke the fixes five more ways, also closed:
a copy committed at `dist/<stack>/` of another repository passed the tracked check (the clone must now
also track the root dispatcher and `src/core/scripts/install.ps1`); a copy reached through a symlink was
judged in the link's repository (the clone is now `rev-parse --show-toplevel`); a checkout at the remote
tip with a stale tracking ref was refused (HEAD at the tip is current); a quote in a branch name split
the git arguments (the quoting now follows the Windows rules in full); and a credential helper that timed
out was reported as a silent remote ("did not finish"). Accepted: after a force-push moves the remote
back, the check refuses until the advised `git pull`. Rejected: a warning only (an installing agent reads
past one line in long output) and a check in `/bootstrap` or `session-start` (the consumer repository has
no link to the clone, and `session-start` stays offline by B-46's design). Reproduced against the real
remote: a clone reset 68 commits behind `origin/master` is refused, naming v0.90.0, v0.89.1 and the 68
commits.

## 0.90.0 — 2026-09-29

B-272. Shipped `AGENTS.md` becomes the project instruction file and `CLAUDE.md` a two-import stub
(`@AGENTS.md`, `@.github/instructions/framework-rules.instructions.md`); the generated mirror, the
`AGENTS.md` half of `/generate-copilot`, `template-checks` checks 2 and 8, the `docs-sync-check`
mirror leg and `SkillListParity.Tests.ps1` are deleted. Why: WSD-002's premise (Copilot does not read
`CLAUDE.md`) no longer holds, so every Copilot surface loaded the rules and the conventions twice,
and consumers had to regenerate the mirror on every upgrade. `install.ps1` update mode moves an
older layout once, only when `AGENTS.md` opens with the `GENERATED FILE` banner or is absent, backing
both originals up first; a hand-written `AGENTS.md` is declined and reported, `@./AGENTS.md` counts as migrated, and `session-start`,
`template-checks` and `framework-doctor` read either layout. `context-footprint.ps1` now counts
`CLAUDE.md` in `static.copilot` (VS Code, Copilot CLI and the cloud agent read it by default) and
the imported `AGENTS.md` in `static.claude`: dotnet `static.copilot` 29,389 chars against about
51,900 before on the corrected count (44,215 as previously recorded); `static.claude` 39,245 →
39,215. Version bumped to 0.90.0 for the consumer-visible layout change. WSD-098.

B-281. `.github/copilot-instructions.md` stops shipping in all three dists and `/generate-copilot` (command and
prompt) is retired through the ledger at 0.90.0 with 39 and 5 known digests, every released blob across the 97
tags plus HEAD. `template-checks` check 3 and the `docs-sync-check` leg that required the file, `/bootstrap` step
3f, `/adopt`'s generation line, `/docs-sync`'s derived-file comparison and the Tier-1 "inline completions" docs are
deleted; the playbook and ARCHITECTURE describe two tiers. `/bootstrap` step 0 no longer lists a live
`copilot-instructions.md` as unadopted tooling: the installer stopped archiving it, so a kept copy would have
stopped `/adopt`'s own Phase 7 (found by the fresh-session attack, with a stale `/adopt` Phase 0.4 sentence). Why: VS Code documents that inline suggestions read no
custom instructions, and the surfaces that read the digest (VS Code chat, Copilot CLI, cloud agent, GitHub code
review) also read `AGENTS.md`. Accepted loss: Visual Studio and github.com Copilot Chat document no `AGENTS.md`
support. `install.ps1` is unchanged: the path stays protected and an adoption signal, so a consumer copy is never
overwritten or deleted. `context-footprint.ps1` drops it from `static.copilot` (dotnet 29,389 → 25,589 chars;
`static.claude` 39,215 → 39,084). The canary that uses the file as a positive control stays. WSD-099.

B-255, narrowed. The always-loaded rules carrier drops sentences that stated what hooks can be shown
to do instead of directing the agent: "Registered, observed, and instructed differ by surface",
"carriers and hooks remain independent", "Hook registration alone proves neither firing nor
consumption", the security-pass clause on host firing and consumption evidence, and the "delivery
profile proves no command" repeats in Verification command discovery and §3 (Rule #10 and "run only
exact recorded invocations" already carry them). The instructions beside them stay: the rails are
binding, do not depend on a hook, the security pass holds whether or not a hook reminder appears.
Mirrored in the three `AGENTS.md`; `SessionStartWiki.Tests.ps1` pins the new wording. `static.claude`
falls by about 460 chars per dist (dotnet 39,705 → 39,245 against its 40,000 ceiling). Left out of
B-255 on review: the frozen-bundle paragraph (each copy is the only one its reviewer sees, it carries
B-226's hash check, and it costs no always-loaded bytes), the rails in `route-prompt.ps1` (B-257),
and the command-level repeats the 2026-09-18 review counted (now pointers or role-specific).

B-257. The `test` and `feature` rails in `route-prompt.ps1` regain two non-negotiables of the canonical
Agentic Workflow bullets, both added there at v0.77.0 and never mirrored: see each new behavioral test fail
correctly, and add no test harness incidentally. `RoutePrompt.Tests.ps1` pins both. Prompt-time output
grows 84 chars (feature) and 67 (test); static context is unchanged. The hook stays, commands stay
commands, and path-scoped rules are not adopted for the rails: WSD-100.

B-295. A first install no longer overwrites a file it did not ship. A shipped path already holding
other bytes (tracked, untracked, gitignored or outside Git) now selects brownfield, so the original is
moved byte-for-byte to `docs/pre-adoption/` and the handoff names `/adopt`; greenfield used to replace
it at exit 0 with no backup. A byte-identical file does not count, so an interrupted greenfield install
stays greenfield on re-run; an unreadable one is CANT-VERIFY, exit 4. The brownfield handoff now warns
that the archive may hold gitignored files and so secrets. Rejected: the dirty-tree guard for greenfield,
which misses gitignored files and every target outside Git.

B-299. The stack installer resolves its target and its own source with `Resolve-Path -LiteralPath`, so
a bracketed target such as `repo[a]` is installed in place. Read as a wildcard, it matched a sibling
`repoa`, which took a greenfield install at exit 0 while the target stayed untouched; with no match the
run died on a null-binding error. The Windows PowerShell 5.1 hook fallback's two `Test-Path` checks are
literal too: under a bracketed target they reported the settings files absent, leaving hooks that call
a missing pwsh. The root installer already resolved literally and is unchanged. Rejected: refusing
bracketed paths, which turns away a valid target for a change of the same size. Still open on Windows
PowerShell 5.1 only: a bracketed target gets false CANT-VERIFY lines (B-301), and a bracketed framework
source next to a matching sibling runs the sibling's installer (B-302).

B-284, first slice. `/rebootstrap` compares the working tree with a content-hash baseline,
`.claude/bootstrap-baseline.tsv`, which the new `scripts/bootstrap-baseline.ps1 -Mode Record` writes at
the end of `/bootstrap` (3f) and of `/rebootstrap` (3d). For profile passes, `-Mode Impact` replaces the
3-month `git log` window: it stops before any model work when nothing outside `framework-ownership.json`
changed and no `AGENTS.md` line was added or edited by hand; runs a profile in full when a project
manifest appeared or vanished, a workspace file changed, or more than half its claims are affected;
and otherwise lists every changed area, edited line and affected claim, carrying the rest forward. `bootstrap-pass` findings now name their own evidence (paths or
globs; scoped, universal or absence), keyed in the baseline by a hash of the claim text. With only the
pass-level sample, one changed file marked every claim of its pass affected, so a high-churn repository
would have re-run nearly everything. Both files are hashed from the working tree, never a commit, so a
squash merge or shallow clone reads the same. Shared A8 (A7 in Angular) is untouched and keeps the
3-month window (plan point 9, held by WSD-097); renames are not re-pointed yet and read as evidence
matching no file, so their claim is rechecked; no session-start line. The 50% threshold is provisional
and unmeasured: every run prints its `PROFILE` line. `BootstrapBaseline.Tests.ps1`, 21 cases. WSD-103.

B-284, first real-agent trial (2026-09-27; Copilot CLI 1.0.88, Opus 5.5, eShopOnWeb; six runs, 1,783
AI credits). Agents stop on `RESULT stop` and scope to the `AREA` and `CLAIM` lines, but a claim a run
found wrong and left unchanged had no safe 3d exit: listed, it was recorded as current; unlisted, it
kept its stale evidence and `-Mode Impact` stopped before reading claim evidence whenever no area had
changed, so the next run printed `RESULT stop`. Both uncapped `/rebootstrap` runs hit it; one reverted
its own record. Impact now classifies every claim before it stops, and 3d lists only added, changed
or confirmed claims. `/bootstrap` recorded 2 of 17 statements under a visible 300-credit cap and 7 of
51 without one, silently: Record now prints `UNCLAIMED` for each Conventions or Architecture Decisions
list item no claim covers and `unclaimed=K` on `RECORDED`, and 3f defines the evidence kinds, which the
sequential fallback never read. `RESULT stop` names where the discovery continuation lives; `PROFILE`
and `RECORDED` lines are quoted verbatim; 3f and 3d record again after a completion-gate repair; the
refusal names the inventory it applies. `BootstrapBaseline.Tests.ps1`, 27 cases.

B-284, trial follow-up (2026-09-27). An incremental `/rebootstrap` that dispatched no pass missed a compile
break its full comparison caught: `/rebootstrap` now says an incremental profile still runs each of its
passes over the `AREA` list and the claim files, and `bootstrap-pass` enumerates only a scope the caller
names. Under a UTF-8 console, Windows PowerShell 5.1 wrote the console encoding's byte-order mark into
`git hash-object`'s stdin, so Record and Impact exited 2; `Invoke-Git` now swaps in a preamble-free
encoding around `Process.Start` on 5.1, and a new case forces a UTF-8 console so CI's 5.1 legs cover it.
Re-verified the same day on a fresh clone (three runs, 967 AI credits): `/bootstrap` recorded 37 of 38
statements (26 scoped, 11 universal) and named the last; the no-change `/rebootstrap` quoted the pending
discovery continuation; the incremental run quoted its `PROFILE` line, left the three claims it found
stale out of 3d, and Impact reported them again. It still applied the pass checklists inline, not as
workers, and missed the same compile break. `BootstrapBaseline.Tests.ps1`, 28 cases.

B-284, whole-statement claims (2026-09-27). The re-verified `/bootstrap` reached 37 of 38 statements by
recording each one's first 80 characters: Record accepted any verbatim substring of `AGENTS.md`, and the
coverage count took a fragment for the whole. Record now accepts a claim only when its text is one whole
statement, names the statement to copy when it refuses a fragment, prints `UNCLAIMED` statements in
full, and treats a baseline claim that is no longer a whole statement as edited: Impact reports it and
Record stops carrying it. The 20-character minimum is gone. WSD-103 reopened and closed after a fresh
Fable review: the trial's one incremental miss, a compile break a full run found by building, maps to no
claim, so 50% stays. `BootstrapBaseline.Tests.ps1`, 30 cases.

B-284, exact renames (2026-09-28): plan point 7, its last open point (8 was dropped; bounding A8, point 9,
stays held by WSD-097), so B-284 closes. A moved evidence file read as evidence matching no file, so its
claim was rechecked, and a moved hazard file sent its row to 3c's question. `-Mode Impact` now prints
`RENAMED <old> -> <new>` for each recorded file whose content exactly one recorded path held and exactly
one new, unrecorded path holds. A claim follows the move (an exact file wherever it went, a glob or folder
only to a path it still matches) unless its text names the old path or a folder or file name the move
changed, which reports `CLAIM names-old-path`; Record re-points a carried claim's evidence under the same
rule, so a claim left unchanged after that report is reported again. Record also stores the blob of each
file a Known Hazard Areas row names, and 3c re-points a `RENAMED` hazard path without asking, keeping its
Status and `Reviewed` (WSD-027: tooling verifies references, a human sets status); a file that moved and
changed, or was split, still goes into 3c's single question message. A completion-gate repair of the
hazard table now records again. `BootstrapBaseline.Tests.ps1`, 33 cases.

B-298 and B-302. The root installer accepts `-AllowDirtyTree` and forwards it: the stack installer's
dirty-tree refusal names that switch, and the root dispatcher rejected it with a binding error (exit 1),
so a consumer following the message could not proceed. The stack installer's override line drops
`(--allow-dirty-tree)`, a spelling neither entrypoint accepts. The root dispatcher now resolves the stack
installer with `Get-Command .\install.ps1` from that installer's own folder, returns (best effort, so a
caller's deleted folder cannot cost the install) to the caller's location and file-system location with
`Set-Location -LiteralPath`, and runs the resolved command from there: Windows PowerShell 5.1's call operator read the absolute path as a wildcard, so a console
user who changed into a clone at `fw[s]` beside one at `fws` and typed `.\install.ps1` got the sibling's
stack installer. Two intermediate forms failed their attacks: escaping the path for 5.1 broke a clone
named ``fw`[t]``; running the installer from its scripts folder left git unable to start once that path
passed 260 characters, and a failed return turned a finished update into exit 1. One code path serves
both hosts. Still host behaviour: 5.1 reads a bracketed `-File` path as a wildcard before any framework
code runs, so `powershell.exe -File` from such a clone can start the sibling's root installer. `-Allow`
and `-AllowD`, which bound to `-AllowDowngrade`, are now ambiguous.

B-300 and B-286. A brownfield install names each detected path once: `CLAUDE.md` is both an adoption
signal and a collision, so the mode line and the adoption marker's `detectedArtifacts` listed it twice.
The handoff now lists what moved to `docs/pre-adoption/` and what was left where it was, and warns
about gitignored secrets only when something moved: a repository whose only tooling was `.cursorrules`
was told its originals were displaced into a `docs/pre-adoption/` that did not exist. `session-start`'s
adoption-pending line, which repeated that claim in every session, now says any moved originals are
there.

B-301. Under Windows PowerShell 5.1, `Get-Item -LiteralPath` returns nothing instead of throwing
ItemNotFound for a missing path under a directory whose name holds brackets, so five absence checks in
the stack installer (retirement inspection, legacy pre-commit hook, retained retired paths, and the
protected-reference directory and candidate scans) read the gap as an entry: a bracketed target got 21
false CANT-VERIFY lines on first install and 80 on update, all at exit 0. `Get-LiteralItem` throws
ItemNotFound on both hosts and those sites call it; pwsh output is unchanged. On such a target with no
pre-commit hook, 5.1 now retires eligible retired Git-hook helpers as pwsh does; the phantom hook line
used to preserve them. The new case plants an absent retired path in the previous manifest so the
retirement inspection is reached; with that site alone reverted it fails on 5.1.

B-287. Update mode retires a file that differs from a released framework blob only in line endings. Git
for Windows checks text out with CRLF (`core.autocrlf=true`, its default) while the retirement ledger
records LF blobs, so in such a clone every retirement kept the file and reported it as
consumer-modified: retired commands, hooks and scripts stayed live. When the raw digest is unknown and
the file is at most 2 MiB, the installer hashes the raw bytes with each CR LF pair turned into LF (via
Latin-1, which maps every byte to itself); a BOM, an edited line or a lone CR still preserves the file.
Deletion keeps its previous-manifest authority, so it happens only on the update that crosses a
retirement: clones past the 0.81.0-0.88.0 retirements keep those files and the existing "retained
retired path" advice, while 0.90.0's `/generate-copilot` retirement and later ones now apply. The
design attack hashed every blob in history (all 407 ledger digests are LF, 108 with a BOM) and showed a
text-level `ReadAllText` rewrite would miss every BOM'd blob; the new case plants a BOM'd non-ASCII
blob and fails on that mutant.
B-307. `/adopt` no longer commits a file Git ignores, and no longer loses a tracked one to an ignored
archive path. `adoption-archive.ps1 -Freeze` keeps its structural checks first (exit 3; a missing or
non-file source now fails there, with its old message) and adds two: a plan path segment ending in a dot
or space, and a source not spelt exactly as its on-disk name (Windows opened the ignored file while Git
judged the misspelling). It then asks Git about every entry's source and destination, one path per call,
with `check-ignore -q --no-index` plus a literal `ls-files` tracked test, after a plain `check-ignore` probe that alone refuses a path inside a submodule (plain `check-ignore` read
`cfg[1].yml` as a pattern and answered "not ignored" beside a tracked `cfg1.yml`). An ignored source (an
anchored `/.aider.conf.yml` left its archived copy trackable, so a key rode into the adopt PR), an ignored
destination (aider's own `.aider*` rule ignored the archive path, so a tracked config left the PR as a
deletion) or a `.gitignore` at either end (moving one changes what Git ignores) exits 4 with one `IGNORED:` line per
entry and freezes nothing; when Git cannot answer it exits 5 CANT-VERIFY instead of freezing unexamined.
`adopt.md` Phase 1 records an ignored file by path only and never opens, screens, quotes, merges or
archives it; Phase 3 drops exactly the `IGNORED:` entries and freezes again; Phase 4, the report and the
Definition of done cover a candidate left in place; Phase 1 asks `git status --porcelain --ignored` with a literal pathspec, only for live files: an installer archive counts as personal only when its entry records `provenance: untracked` and Git ignores its original path, so a tracked `AGENTS.md` archived under a broad `docs/` rule is still merged (found by the B-309 design review; pinned in the adopt-workflow guard test). Known limit: a case-only rename between index and disk can be refused as ignored (nothing leaks). The Phase 1 rule is prompt text; exit 4 backstops
the move. Design review, Fable second opinion, and two fresh-session attack rounds whose five bypasses are now cases.

B-309, B-313 and B-312. The stack installer asks Git once, before changing anything, which shipped paths
the target's own ignore rules hide: plain `check-ignore` over the manifest paths passed as arguments
(tracked paths are never reported, shipped paths hold no glob characters, and Windows PowerShell appends
a CR to lines piped to `--stdin`). Brownfield: a colliding original the consumer had gitignored (a
personal `CLAUDE.md`, a `.claude/settings.json` whose `env` holds a key) is archived as before, but
`docs/pre-adoption/.gitignore` first gains an anchored line for it (`PLAN create`, written before the
first move), so under an anchored rule the handoff's own "commit the copied files" step no longer stages
it; the handoff names those files, and the generic secrets line prints only when Git could not answer.
Every mode: a WARNING names framework files the consumer's rules hide (a `/.claude/` rule hid every
hook, command and setting, so teammates silently got none of them); the per-machine
`.claude/ai-audit.log` is left out. The shipped `.claude/.gitignore` gains `settings.local.json`, which a
replaced consumer copy used to keep out of Git. `/adopt` 1a-bis also counts an archive listed in
`docs/pre-adoption/.gitignore` as personal, so adding the exceptions the warning asks for cannot switch
the rule off. Two design reviews (the first found the tracked-`AGENTS.md` regression fixed in 699d23ae)
and a fresh-session attack of the diff.

B-294, B-263, B-282 and B-310. Shipped text now says VS Code agent hooks are on by default: VS Code's
agent-hooks page (updated 2026-09-16) says `chat.useHooks` is on by default and an organization can turn
it off, while fourteen shipped statements (the enforcement-surfaces matrix and narrative, the three stack
READMEs, review and architecture guides, the talking points and the briefing and technical decks) said
"off by default" and four told users to enable them. `docs/enforcement-surfaces.md` also says to plan on
instruction-only for every VS Code hook control until a canary on the host confirms it, and to leave
`chat.useClaudeHooks` off: VS Code ignores the matchers in Claude-format files and does not document
de-duplicating them against `hooks.json`. The vendor-claims gate gains entry 19. It caught the briefing
deck's HTML, which a Markdown sweep had missed; the diff review's two passes widened it to the technical
deck's wording and to "VS Code agent hooks are off by default". The installed `docs/ARCHITECTURE.md` no
longer points consumers at `README.md`, `CHANGELOG.md` or `scripts/install.ps1`, none of which the
installer copies (its repo map names `framework-doctor` instead), and docs-sync-check's adoption-pending
failure says `/adopt` removes the marker immediately before its Phase-7 bootstrap, not in Phase 3.
`docs/ARCHITECTURE.md` is copy-if-absent, so the consumer entry tells an updating team to correct its
copy by hand. B-314: the review guide, `/security-review`, the `dependency-audit` skill,
`docs/ci-integration.md` and the angular and monorepo `/bootstrap` also sent readers to the framework's README or CHANGELOG, which the installer
does not copy; each now points at an installed file or keeps the substance it already stated.

B-306. `framework-doctor.ps1` kept the `Get-Item -ErrorAction Stop` absence test B-301 fixed in the
installer: Windows PowerShell 5.1 returns nothing for a missing path under a bracketed folder, so the
legacy-hook and retired-residue rows read absent paths as present. `Get-DoctorLiteralItem` throws
ItemNotFound on both hosts at the three sites.

B-304, decided with Fable and sharpened by a fresh-session review: `Reviewed` is the day a hazard row
was added, or a person last confirmed or dismissed it; nothing else changes it. `/bootstrap` 3d-bis dated
every row, `[UNVERIFIED]` included, while `/rebootstrap` 3c said a fresh date on an unconfirmed row
manufactures false confidence, and a headless trial agent failed four checks between them. 3d-bis now
states the definition and keeps an existing row's date unless it is answered; 3c dates answer (b) and
new candidates, and its "skip all" (the headless path) adds no candidate, matching its headless rule.
The template legend defines the column. Session-start's warning already reads the date as "waited for a
human answer" and `hazard-check` only needs a date; no script changed. The review rejected the first
wording, "last grounded against the code", because an agent that re-checked a row could re-date it and
silence that warning.

B-242, B-270 and B-289, maintainer tooling (Fable: delete rather than repoint). `release.ps1` drops
`-NoIndependentReview`: AGENTS.md "Ship" records absent review as `reviewer none` inside
`-ReviewEvidence`, and the switch's post-ship stub anchored on a backlog heading that no longer exists.
`Get-NextBacklogId`, the backlog surface of `Test-ReleaseReviewRecord` and the ledger-creation block go
with it; the ledger is tracked, so a missing one now refuses. The refusal, the ledger preamble and
DEVELOPING.md give AGENTS.md's format, and the header, stage comment and release commit body name the
four release-subject meta test files, not the full root meta suite, which only CI runs.

B-251, B-285 and B-290, deletions. `scripts/fidelity-check.ps1` and its test, a manual re-audit against
the pre-merge freeze tags out of CI since v0.26.0, go, with their DEVELOPING, README and release.ps1
mentions. So do `.claude/scripts/build-block-manifest.ps1` and `meta/block-manifest.json`, which had no
caller and whose self-test read blocks from a `CLAUDE.md` that B-272 made a two-line stub. The eval
scenario `angular-form-control`, which called its own pass uninformative (SATURATED), goes with its
evidence case, setup case and self-tests; every full `-Live` run spent a $1.00 budget on it.

B-303, observed live and decided with Fable: on Claude Code 2.1.281 a `Stop` hook's `additionalContext`
continues the turn once. The Boy Scout nudge showed "Stop says: Boy Scout: 1 candidate(s) found…" and the
model spent one more response on the candidate (declining it under the request's scope).
`docs/enforcement-surfaces.md` said the nudge reaches the model "next turn"; it now says what happens and
what it costs. The hook is unchanged: the continuation reaches the model while it still holds the task's
files, and the dedup hash silences an unchanged set. The same live runs filed B-318 and B-319.

B-319, observed live and ranked by Fable above the B-308/B-315 batch. The dotnet and monorepo dists
installed `scripts/ci/ArchitectureTests.sample.cs` (NetArchTest, xUnit). An SDK-style project at the
consumer's repository root compiles it through the default `**/*.cs` glob (only bin/, obj/ and dot-folders
are excluded), so `dotnet build` failed right after install and post-write reported that failure on every
`.cs` write. The sample is now `ArchitectureTests.cs.sample`, like `Directory.Build.props.sample`; the
old path is retired in 0.90.0 with the SHA-256 of every blob it ever had: three released ones and the
current unreleased one, which src, both dists and the legacy template share. Keep all four; the unreleased
one is not spurious. `enforce-architecture` names the new file in both stacks.

B-318, observed live and shaped by Fable. `post-write` runs `dotnet build --no-restore`; in a clone whose
packages were never restored that fails with NETSDK1004 (NETSDK1005 after a target-framework change), and
the hook reported "dotnet build failed -- fix before continuing" with exit 2, although its own header says
an unverified build is never reported as broken; the live agent then spent turns chasing `dotnet restore`.
Both .NET hooks (dotnet, monorepo) now treat those codes as not verified: exit 0, the same five-minute
back-off as a timed-out build, and one `additionalContext` note asking for `dotnet restore`. The hook never
restores itself (network, `obj/` writes, budget).

B-308, and closures by decision (Fable). A retired file another program held open made the retirement
loop's unguarded delete throw a raw error (exit 1). The loop now stops at the first failed delete, prints
the file and the exception, writes back the retired files it had already deleted, and exits 3 before any
copy: the tree is unchanged and the old ownership manifest keeps the deletion authority, so a plain re-run
finishes. Catch-and-continue was rejected in design review because the copy replaces that manifest; the
first catch-and-stop version left its earlier deletions in place, and the implementation attack showed a Git
target's re-run then refuses the dirty tree (exit 4), so they are put back. The brownfield-signal
comment in `install.ps1` no longer claims to mirror `/adopt` Phase 1. Closed by decision: B-315 (warn-only,
for folder and file spellings nobody has reported; reopen on a field report), B-269 (a misuse whose missing
`RED_FIRST` line already tells the reader), B-316 and B-317 (archive bytes are verified regardless; the
provenance labels are advisory), and B-274 (its recipe is in BACKLOG-DONE for the next `guard.ps1` change).
B-320 is filed for the skill-directory delete, which runs after the stamp is new.

B-292, decided with Fable. The per-prompt `route-prompt` rails repeat the framework rules' Agentic Workflow
bullets; v0.77.0 added two clauses to the Test and Feature bullets and no rail followed, and only a
consumer-run `/docs-sync` could notice. `validate-dist` gains check 14, `rail-sync`: `meta/rail-sync.json`
records per dist and workflow the SHA-256 of each composed bullet and its rail as last reviewed together,
and a change to either fails naming which side changed, the bullet's composed line and authoring file,
the rail's line in `route-prompt.ps1`, and the command that records the reviewed pair
(`--update-rail-sync`); so does a section-1 bullet with no paired rail. The design review's false passes
(continuation lines, a seventh workflow) and its unreadable-record case are covered.

B-305, decided with Fable, landed before B-311's Copilot eval would measure the cap. Copilot shows the
model its remaining credits each turn; under a 300-credit cap a B-284 trial's `/bootstrap` skipped its
workers and recorded 2 claims (106 credits), while uncapped it dispatched 8 workers (918). The eval
harness's Copilot executor now runs uncapped by default (`-CopilotMaxAiCredits` 0; 30-500 still caps a
run), and a Copilot results header records `credit cap: none` or the cap, so a capped run cannot pass for
an uncapped one. `Get-CopilotArguments` builds the argument list so the self-test can see it.

B-320, from Fable's review of B-308. The loop that removes the active copy of a skill a consumer disabled
runs after the copies (its files already carried to `.claude/disabled-skills/`), so a held file there threw
a raw error with the stamp already new and skipped every step after it. It now records the failure, lets
the later steps run, and stops at the end (exit 3) naming the folder, the exception and where the files
are kept; deleting the folder finishes the update. A fresh-session attack broke two earlier versions: one
stopped in place and advised a re-run, which a Git target refuses (exit 4) and an old-layout target
answers by declining the skipped layout move; one moved the removal last, so a held `CLAUDE.md` that
failed the move left the skill active. The case holds an old-layout target.

B-321, found by B-320's attack. The one-time skill backup was planned only while
`.claude/framework-update-backup/skills/` was absent and its copies had no error handling, so a skill file
another program held without sharing threw a raw error part-way; the next run skipped the partial backup
and overwrote a consumer-edited framework skill, which then survived in no file (reproduced on both
hosts). A marker beside the backup folder, written before the folder exists and deleted after the last
copy, now has a backup cut short taken again; a failed copy or marker write stops with the path named
(exit 3) before any skill is overwritten. Retired skill paths are left out of the backup, which would
otherwise copy a file the retirement loop had already deleted. A design review rejected staging and
renaming the folder (a rename fails while a scanner holds any file inside it); a fresh-session attack
broke a first version that wrote the marker inside the new folder, where a denied or interrupted write
left an empty folder that the next run took as complete.

B-252, ranked by Fable and reviewed by a fresh design review. Every install copied the four-file
presentation deck (about 97 KB) into the consumer's `docs/presentation/`, where nothing installed linked
to it and its talking points counted as instructed context. The deck moves to `src/core/presentation/`
and composes into each dist's `presentation/`, which `build.ps1` keeps out of the ownership manifest as it
does `tests/hooks/**`. The four old paths are retired in 0.90.0 with all 30 known blob hashes (a one-off
walk of every release tag: 1056 observations, 0 missing), and a kept copy gets its own line pointing at
the checkout instead of the "no replacement command" one. The context-footprint baseline drops
TALKING-POINTS.md from instructed context.

B-322, split from B-321 by its design review; Fable chose the condition. Every update run copied
`.claude/settings.json` to `.claude/.state/settings.json.pre-update`, so re-running a finished update
replaced the consumer's settings in the backup with the framework's own, and a non-Git target kept no
other copy. The backup is now kept when the current settings are, line endings aside, one of the
incoming framework's variants (`settings.json`, `settings.windows.json`) and a backup exists; the run
says so. A fresh-session attack broke a byte-for-byte first version: a `core.autocrlf` checkout rewrote
the framework's settings with CRLF, and the next run replaced the backup again.

B-311, field report #8: an Angular senior lead rejected a feature that an Opus 5.5 agent bolted onto an existing
service. Shipped text steered it there: Leanness #1, the Feature rail, `lean-structure`, the feature hook and
`add-service` step 0 all pointed new code at existing classes, applying the second-consumer test to concrete
services. All three stacks now place code by responsibility (WSD-104): a new responsibility gets its own service or
class even with one consumer, never a bolt-on or a subclass of a concrete service, and the second-consumer test stays
with abstractions. The new `angular-feature-placement` eval on v0.89.2 with Opus 5.5 bolted a profile change history
onto `UserService` 3/3 and, with the change as a `-TargetPatch`, gave it its own `ProfileHistoryService` 3/3 (2.45
USD); a first draft-autosave probe did not discriminate (UI state, 3/3 component-only, 1.64 USD). The eval
self-test's `angular-form-control` PASS line, printed since B-290 deleted those cases, gives way to the new grader's.
B-273 and B-291 are closed by decision (see `meta/BACKLOG-DONE.md`). A phrase list
was rejected: `RoutePrompt.Tests.ps1` already pins the two lost clauses, and a list misses the next new one.

B-297, and a B-309 follow-up. A tracked brownfield collision committed under another letter case than the
shipped name (GitHub documents `.github/pull_request_template.md` in lower case; the shipped file is upper
case) was recorded under the shipped spelling, so Git's case-sensitive pathspecs called it untracked and
`/adopt` screened history at a path that never existed. `New-AdoptionArchiveEvidence` now resolves the
spelling the disk holds (per folder, its one case-insensitive match, or the exact name where a
case-sensitive folder holds several) and, when Git tracks exactly that spelling, records it as
`originalPath` and runs the tracked, log and status queries against it; an untracked collision keeps the
shipped spelling that B-309's ignore lines and `/adopt`'s personal-file check use. The first version took
the index's case-insensitive match instead; the implementation attack showed a case-sensitive `.github`
holding a tracked `pull_request_template.md` beside a gitignored `PULL_REQUEST_TEMPLATE.md` then recorded
the gitignored file as the tracked one. `Get-IgnoredShippedPaths` returned `@()`
bare, which reached its caller as `$null` (the could-not-answer value), so the handoff's generic
gitignored-secrets line printed after Git had answered that nothing was ignored; the unary comma keeps the
empty answer an array.

## 0.89.2 — 2026-09-24

B-262. The three stack READMEs open with the human value statement and a who-triggers-what table of
the consumer journey; the agent install section moves below Quick Start behind a pointer, since the
README stays in the template checkout (`install.ps1` excludes it) and installing agents still read
it. The Hook compatibility tables become one Host support section; the duplicated
`copilot-instructions.md` bullet, the repeated Bitbucket platform sentence and the 0.7.x changelog
excerpt are gone. Angular's journey has no `/map-warehouse` step, which it does not ship.

Maintainer tooling: `push-and-check.ps1` classified a push as records-only from the commits absent
from every origin ref, so a cloud-session branch fast-forwarded into `master` skipped the CI watch
while CI ran on its src/dist commits; it now classifies what the push adds to `origin/<branch>`.
Its commit body (`56d1c7b5`) wrongly says no push the old rule watched is now skipped: a fast-forward
onto an origin branch that holds only records was watched and ended CANT-VERIFY, and is now skipped,
which matches CI's path filter. `AGENTS.md` allows a second push in a session when the user asks for
one. B-284 filed.

## 0.89.1 — 2026-09-21

B-278. B-277's nine framework-arm runs on Copilot CLI 1.0.83 never touched a skill. The carrier was
not the cause: the retained `events.jsonl` system prompts list all 24 project skills from
`.claude/skills/` with `<location>project</location>` (the bare arm lists Copilot's two built-ins),
and a prompt that names a skill invokes it (`tool.execution_start` `toolName: skill`,
`arguments: {skill: <name>}`, then `skill.invoked`). WSD-072 stands. What was missing is routing:
nothing in the shipped text tells the agent to use its skill tool, and Copilot's harness, unlike
Claude Code's, does not supply that push itself. `CLAUDE.md > Common Tasks` and the three `AGENTS.md`
mirrors gain one sentence saying to invoke a matching skill before planning or editing; the
repository-evidence gate sentence after it is unchanged.

The eval converter mapped no Copilot tool onto `Skill`, so a skill invocation on that surface would
have been invisible to every grader's skill channel; `Get-CopilotToolShape` now maps `skill`, with a
`-SelfTest` case seen red first.

## 0.89.0 — 2026-09-21

B-275 restores the block signal of the two hooks that use one. v0.83.0 (2026-09-04) added
`"shell": "powershell"` to every hook registration, which makes the agent host run the command
**string** inside an outer PowerShell; `-Command` rewrites a failing native command's exit code to
1, and `guard.ps1` and `post-write.ps1` both signal with exit 2. Claude Code 2.1.260 therefore
logged `Hook PreToolUse:Write (PreToolUse) error: Blocked write to …sample.env: it contains an AWS
access key id` and wrote the file 7 ms later. Observed live in a freshly installed fixture during
B-253's `guard-retry` arm; the same event piped straight into `guard.ps1` still exits 2, which is
exactly why every existing test was green — all of them bypass the registration.

The fix appends ` ; exit $LASTEXITCODE` to the `guard.ps1` and `post-write.ps1` commands in the four
registration files. The leading space is load-bearing: `validate-dist` check 8 and
`framework-doctor`'s hook-path scan both read the `-File` token up to whitespace, so `guard.ps1;`
would read as a non-PowerShell hook target and a dead registration. The other four hooks always exit
0, so their exit code carries no decision and they are left unchanged; `.github/hooks/hooks.json` is
untouched because that surface decides from stdout JSON [#5].

`Guard.Tests.ps1` and `PostWriteRouting.Tests.ps1` each gain one case that reads the command string
from the registration file belonging to the running host — `.claude/settings.json` under PowerShell
7, `.claude/settings.windows.json` under 5.1 [#3] — and launches it through an outer `-Command`
shell with a real event on stdin. Both were red on the unfixed tree on both hosts.

## 0.88.0 — 2026-09-20

B-249 deletes 19 files in five `snippets/.claude/hooks/*.sh/` directories — dead source for the
twins WSD-073 retired. A rebuild of all three dists after the deletion left `dist/` byte-identical,
which is the evidence they composed nothing. `FinancialCaseOracles.Tests.ps1` did read two of them,
so its carrier list drops those rows; the `route-prompt.ps1` twins still carry the assertion.

B-250 retires `/impact` rather than renaming it. Its runner (`scripts/impact-run.ps1|.sh`) and test
fixtures were already retired in 0.83.0, so the command was the last residue of an experiment whose
baseline was invalid — under a name developers read as blast-radius analysis, which it never was.
Rename was rejected because it costs the same ledger work as retirement (consumers have the old
path installed either way) while keeping a command whose whole remaining function is to run
`scripts/metrics.ps1` and write the result to a file.

Both `.claude/commands/impact.md` (5 digests) and `.github/prompts/impact.prompt.md` (2) join the
retirement ledger, enumerated across all 93 release tags. The digest method was validated first by
recomputing `scripts/build-architecture-html.ps1` and matching the 4 digests B-239 recorded by hand.
Pre-merge legacy-repo bytes are unrecoverable here, so those copies are preserved, not deleted —
the same disclosure B-239 made. `docs/impact/` output is left untouched in consumer repos.

B-240 repairs three retirement diagnostics in the installer. The residual gate admitted five
hand-listed categories, so a path retired in any later release was preserved in silence and each new
retirement had to remember to add itself — the same shape of defect the list was added to fix. It
now reports every retained retired path. The generic residual arm named the `.ps1` twin as the
replacement even when that twin was itself retired, pointing the reader at another dead path. And
the `MIGRATION:` arm built its entry only while the twin was still in the incoming manifest, so a
pair retired together emitted nothing; that is live today for `scripts/impact-run.sh` and
`scripts/sync-agent-files.sh`. Retiring `/impact` in this same release created two more instances of
the residual gap, which is how it was found.

## 0.87.0 — 2026-09-20

B-248 bounds the post-write build. `post-write.ps1` ran `dotnet build` (and `npx tsc --noEmit`)
synchronously, and Claude Code's default hook timeout is 600 s, so a cold or large solution build
could hold a consumer's agent turn for ten minutes; a host kill would not reap the build tree. The
tool now runs as a child process with a 45 s budget (`ATL_POSTWRITE_BUDGET_SEC`, 1-600). On expiry
`taskkill /T` stops the tree, the hook reports nothing, and the throttle backs off for 300 s. The
Claude registrations gain `"timeout": 90` as a backstop; Copilot's `timeoutSec: 120` stands. New
`PostWriteRouting` cases pin the budget, per tool branch, and the throttle skip.

B-247 anchors `guard.ps1`'s test/sample path exemption. It was an unanchored substring match, so
`LatestRatesClient.cs` ("test") and `Specification.cs` ("spec") skipped the hardcoded-credential
check. A path segment is now exempt only when the marker is a whole token delimited by `.`, `_`, `-`
or the segment edge (folded), or a case-sensitive PascalCase affix (`AuthServiceTests`,
`Api.UnitTests`). Both Azure shapes get HARDEN under WSD-047 because each has a canonical form. A
storage `AccountKey=` (88-char base64) and a SAS `sv=<date>` with `sig=` join the path-independent,
fail-closed high-confidence set. The Azurite emulator's published key is excluded. The entry's third
gap, that the guard sees only the current edit's text, is answered DOCUMENT under WSD-047 (WSD-094)
and closed. On an edit the guard scans the replacement text, never the resulting file: a credential
whose key sits in the surrounding line with only its value replaced passes, and an AWS key split
across two edits passes both times. Scanning the pre-edit file together with the new text was
measured and refuses the edit that *removes* a leaked key; reconstructing the post-edit file is
sound but needs edit semantics the hook cannot know for the tools it accepts by shape alone. The
limit is now stated in guard.ps1's header and in the shipped docs/enforcement-surfaces.md.

The `no-meta-leak` denylist denied tracking ids only to two digits, so `B-152` shipped inside
`dist/*/scripts/template-checks.ps1` with the gate green on it across every release since the id
range passed 99. The pattern now runs to four digits, the comment is reworded, and ValidateDist
case 38 pins both widths.

B-239 retires the architecture viewer instead of hardening it. The generator
`scripts/build-architecture-html.ps1` emitted floating `marked@12` and `mermaid@10` CDN script tags
with no SRI or CSP into six committed pages across all three dists. Exact pins plus SRI would close
the byte-substitution gap, but retention creates a standing obligation to re-earn browser evidence
on every dependency bump in a repo with no browser leg, while retirement costs one migration and one
inert file (WSD-088).

Two mechanisms, deliberately separate. `docs/architecture.html` stays in the ownership manifest and
is replaced through ordinary overwrite, because ledger deletion is hash-gated and would preserve
exactly the consumer-regenerated pages that carry the exposure. The generator goes to the retirement
ledger with the four digests this repo ever shipped; pre-merge legacy-repo bytes are unrecoverable
here, so those copies are preserved rather than deleted.

Three installer diagnostics were corrected. The residual predicate now admits the generator, so a
consumer-modified copy stays visible after the first update. Both generator twins get an accurate
message instead of one naming a retired replacement. And `$retiredReferenceReplacements` gains
explicit entries: the generic `.sh` arm was conditioned on the `.ps1` still being in the incoming
manifest, so retiring the `.ps1` would have silently dropped the `.sh` twin's existing MIGRATION
message — a regression none of the three prior reviews identified.

## 0.86.7 — 2026-09-11

B-238 replaces personal MIT licence attribution with `ai-tech-lead contributors` in the root
licence, README and all distributions. The installer recognises only the exact previous framework
licence by normalized-content SHA256, allowing its attribution to update without accepting locally
modified licence files. MIT terms and year are unchanged.

## 0.86.6 — 2026-09-11

B-236 addresses field-reported telemetry staging, debt-reference drift and warehouse overclaims.
Ignore mutable audit logs, correct their seed advice and document safe migration of tracked logs.
Reconcile canonical debt references before carrier generation. Bind warehouse negative findings
and remediation to inspected objects, retaining unresolved coverage outside that evidence.
The reported consumer repositories are unavailable; this release changes framework guidance and
defaults, without claiming their existing artifacts were repaired or model adherence was measured.
The maintainer upstream-decision fixture explicitly tracks its audit seed to preserve its existing
append/rewrite oracle under the new consumer ignore default; the grader and assertions are unchanged.

## 0.86.5 — 2026-09-11

B-223 clarifies the shared wiki template's description placeholder: preserve the whole entry's
scope and certainty, and use the same description in INDEX. This is a drafting-contract
clarification; capture accuracy and consumer-outcome improvement remain unmeasured.

## 0.86.4 — 2026-09-09

B-234 replaces the three selective manual-copy Quick Starts with the supported matching-distribution
installer route, explicit upgrade diversion, and the existing commit/developer handoff.

## 0.86.3 — 2026-09-09

B-233 adds an installed consumer upgrade checklist covering preview/apply boundaries, ownership,
protected-rule reconciliation, generated mirrors, and verification. The three distribution
READMEs now link to it, and successful updates point to the installed guide.

## 0.86.2 — 2026-09-09

B-232 bounded wording follow-up: clarify all three adoption overviews so a pre-bootstrap archive verification failure retains the existing marker, while failure after removal restores the saved recovery bytes. Phase 7 and the archive helper remain unchanged.

## 0.86.1 — 2026-09-09

B-232 delivery A: all three adoption workflows now state the required archive-plan object
with an `entries` array and publish a labelled executable example. The existing archive
suite consumes each dist example unchanged through Freeze/MoveFrozen/Verify, covers
bare-array rejection without source/marker mutation, and distinguishes document defects
from examination failures. The archive helper and all lifecycle guards are unchanged.
Read-recovery delivery B remains deferred pending its separate native evidence.

## 0.86.0 — 2026-09-07

**B-231 / WSD-079 makes bug-fix scope outcome-based.** The framework-owned workflow carrier now
allows only edits needed for requested behaviour, caller/extension compatibility, or meaningful
verification, while retaining explicitly requested refactoring. `/fix` and `/review` identify
unrequested public/protected signature and virtual/override breaks; fresh carriers, declarative
evals, and advisory hook wording no longer turn a touched file into authority for unrelated cleanup.
Independent review caught stale generated architecture HTML before release; the regenerated views
now carry the same rule, and the authoring meta suite compares every committed view with the actual
generator output for its stack.

## 0.85.0 — 2026-09-07

**Headless `/adopt` now proves it preserved every archived original byte-for-byte (B-230, WSD-079).**
The brownfield installer freezes each pre-existing file's raw SHA-256 + byte length + pre-move Git
revision/provenance *before the first move*, verifies each move immediately, and records a versioned
`archiveIntegrity` block in `.claude/adoption-pending.json`; legacy `archivedOriginals` now lists
only verified archive destinations. A new adoption-specific helper `scripts/adoption-archive.ps1`
(`-Freeze` / `-MoveFrozen` / `-Verify`, with non-mutating `-Capture`) is the single byte/path authority for workflow archive moves
and for the completion gate: `/adopt` now runs `-Verify` before entering `/bootstrap` and again
after the bootstrap documentation gate, and refuses to report adoption complete unless both runs
return `RESULT: PASS` against the frozen inventory. Raw SHA-256 over actual filesystem bytes is the
preservation oracle, kept strictly separate from the per-path `provenanceRevision` (attribution
only) and the `baselineRevision` install anchor; an unexaminable archive or a legacy marker without
pre-move digests reports `CANT-VERIFY`, never a silent re-hash, and an existing archive is never
rebaselined. Greenfield and update installs are unchanged. Independent review accepted the amended
implementation range, and an orthogonal `fc /b` + `certutil` check matched the pre-install oracle,
archive and marker digest. Initial release CI run `34160326448` exposed a child-scope defect in the
release-mutation test and correctly withheld the tag; the independently accepted correction then
passed both native root hosts, all six shipped-hook jobs and case-count parity in run `34162370984`.

## 0.84.0 — 2026-09-06

**Repository-specific knowledge becomes a first-class, reviewable input to ordinary changes.**
B-222–B-224/WSD-074 broaden bootstrap discovery beyond recurring recipes, route grounded facts and
operations into the existing wiki/skill/map authorities as review drafts, recheck changed evidence
and dependencies, and add selective task-time consultation without an always-loaded catalog or new
registry. Retained authoring evaluations establish bounded source behavior only; actual Copilot CLI
and VS Code semantic application and outcome value remain open under B-224/B-225.

B-216 re-locks eight instance-shaped operation skills around first-party project evidence and an
optional consumer-owned `references/project-pattern.md`, removing framework/library/interface
assumptions that could override a repository's real pattern. Skill-body refresh now decodes
BOM-less UTF-8 explicitly so non-ASCII consumer exemplars survive Windows PowerShell 5.1 updates.
B-226 gives every review participant
one hashed snapshot of staged, unstaged, untracked, range, or explicit whole-file bytes and refuses
invalid, unreadable, or drifting scope. B-227 replaces name/type/mechanism-only financial verdicts
with applicable invariants, tolerances, preconditions, policy and source/interleaving/executable
evidence while preserving demonstrated security controls.

B-220 removes the retired `-GitHooks` installer argument. B-228 corrects two false-green test
oracles and the Windows PowerShell raw-Git reader. B-229 removes native-host job serialization while
retaining all eight Windows contexts and adding a required artifact-parity decision. Release run
[`34012239352`](https://github.com/andreoucostas/ai-tech-lead/actions/runs/34012239352) passed all
eight contexts plus parity in 7m30s, 53.7% shorter than the 16m12s v0.83 baseline; this is one hosted
comparison of the combined v0.84 changes, not isolated causal attribution to any one repair.

## 0.83.0 — 2026-09-04

**Framework execution is now Windows- and PowerShell-only.** B-219/WSD-073 retires the active Bash
implementations, Linux CI, dual-language hook registrations and shell-only provider examples while
retaining PowerShell 7 as primary and Windows PowerShell 5.1 as a directly tested fallback. Claude
project settings select the native PowerShell tool and hook shell; Copilot retains explicit Windows
PowerShell hooks, while its Linux cloud-agent hook enforcement is withdrawn.

Updates remove only previously owned, known-clean shell bytes. Consumer-owned or modified legacy
Git hooks are preserved with their dependency closure and receive durable migration diagnostics.
The optional Git-hook installer is retired, and the two maintainer shell launchers are replaced by
a PowerShell check over the actual outgoing commit range. Eight Windows CI contexts independently
exercise the root and three distributions under PS7 and PS5.1.

## 0.82.0 — 2026-09-04

**Project skills now have one canonical tree instead of a higher-priority generated duplicate.**
B-217/WSD-072 removes all 38 byte-identical `.github/skills` files (191,293 bytes across the three
distributions), the `sync-agent-files` twins, installer reconstruction branches, parity gates and
mirror-only fixtures. Current GitHub documentation covers `.claude/skills` across the supported
Copilot skill surfaces, and CLI 1.0.80 independently discovered an isolated Claude-only project
skill without a model session.

Updates use the existing content-qualified retirement ledger for every historical skill and sync-
script digest. Qualifying stock copies are removed. A known retired path that survives because its
content or prior ownership cannot be verified receives a durable path-specific warning because it
can shadow the canonical skill or recreate the old tree; unknown consumer-only skills remain
untouched. Any remaining `.github/skills` path keeps the deterministic framework check red until a
person migrates it. Brownfield detection now routes that path to `/adopt`, which reports the
untrusted files and stops before archive or merge in both interactive and headless modes.

The whole-surface audit retained Copilot prompt, agent, inline-completion, path-instruction and hook
adapters, GitHub workflows and the PR template because each still has a distinct contract. It also
corrects the stale claim that Copilot CLI, Gemini and Aider uniquely or automatically need
`AGENTS.md`; the full mirror remains for Codex and GitHub code review. B-216 is retargeted to
v0.83.0 or later so its project-recipe design can be re-locked around this single skill tree.

## 0.81.0 — 2026-09-03

**Consumer application verification no longer mistakes the framework's maintainer hook suite for
the repository's tests.** B-215/WSD-071 keeps `tests/hooks/**` in source and composed distributions
for template/release CI but excludes it from consumer ownership manifests. Updates retire every
known-clean historical copy through the content-qualified ledger while preserving modified,
unknown, unsafe, or unverifiable paths. The always-loaded carrier and all bootstrap/rebootstrap
profiles now exclude framework-owned and retired aggregate/direct commands—including normalized
separator, quoting, and wrapper variants—from the application Verification Commands inventory;
explicit framework checks remain separately reported.

The design was formed from an observed consumer incident and reviewed blind-first in a fresh
context. The reviewer initially preferred guarded retention, then reversed that conclusion after
the optional `template-checks` scan and dist-only template-CI boundary were reverified. Structural
delivery and deterministic install behavior are in scope; model compliance remains unmeasured.

## 0.80.0 — 2026-09-01

**Completing a change now includes reconciling the repository truth that change affects.**
B-136/WSD-068 replaces only Agentic Workflow Step 6's report-only drift checklist with the frozen
causal rule: update affected writable canonical artifacts in the same task, regenerate derivatives
from source, obey each artifact's ownership, evidence, history, and security rules without inferring
human intent, treat inability to read or safely update an affected artifact as a blocker, and end
with none affected, reconciled artifacts, or unresolved blockers.

The shared block is 470 LF-normalized UTF-8 bytes versus 477, so every distribution's static
context falls by exactly seven bytes. The unprotected carrier reaches Copilot plus greenfield and
migrated Claude consumers; legacy unmigrated Claude consumers retain B-97's assisted-migration
limitation. Exact source-to-distribution delivery is structural evidence only. Behavioral
compliance is **UNMEASURED**. No command, skill, hook, test, eval, artifact inventory, warehouse or
stack trigger, `/docs-sync` behavior, or second normative source changed.

## 0.79.2 — 2026-08-31

**Host compatibility assurances are now capability-specific instead of inheriting a generic dated
certificate.** B-43/WSD-066 retains Copilot CLI's observed `userPromptSubmitted`, `preToolUse`, and
`postToolUse` facts while correcting the unrun `agentStop -> queue` leg from guaranteed to
unverified. The legacy v0.23.0 VS Code Preview-hook guard denial remains a narrow 2026-06-25
observation with host/extension versions unrecorded; VS Code prompt, post-tool, and Stop lifecycles
remain unverified. The stack READMEs and review guides, always-loaded carrier and AGENTS mirrors,
enforcement matrix, hook comment, host ledger, and persisted canary statuses now state the same
evidence boundary. The matrix also separates installer file arrival from dated host-consumption
evidence. Hook logic and registration are unchanged; the doctor, Boy Scout summary, direct-fixture
labels, and architecture diagram now distinguish script output from host firing and consumption.

The first immutable review rejected the candidate after finding five surviving assurance spellings:
automatic consumption after file arrival, all-event certification from partial CLI canaries, and
three enabled/disabled Preview-hook guarantees in the always-loaded rules. The correction preserves
native instruction delivery while separating it from hook lifecycle, and extends the existing
exact-claim gate with those five observed historical spellings. No semantic claim classifier or
host run was added.

The second immutable review rejected the repaired candidate after finding the same inference in
executable comments, direct-fixture labels, negative diagnostics, routing-maintenance commands, and
generated architecture diagrams. Those surfaces now describe emitted shapes and registered,
conditional flows without promoting them to current VS Code behavior. An absent guard denial or
instruction marker is explicitly inconclusive rather than a diagnosis. Nine narrowly grouped
historical patterns extend the existing gate; no hook algorithm, provider exercise, or new suite was
added.

The recurring quarterly premise is retired rather than replaced with speculative infrastructure.
Fresh host evidence is required before a stronger claim, or after contrary evidence or a
host-facing mechanism change when the result could alter a decision. The UNRUN turn-end kit is
explicitly non-certifying as written, and B-52's historical kit now records its actual four CLI
1.0.79/1.0.80 runs instead of saying they remain pending. No provider run, new canary, or runtime branch was
added; the existing vendor-claim gate now rejects the exact superseded full-chain assurance.

**Strategic re-triage leaves three evidence-bearing items open instead of preserving work by age.**
B-42 still needs one balanced, independent FS2 pair; B-49 remains hard-deferred behind a freshly
valid instrument and explicit spend authority; B-136 remains behind a named context-budget
displacement and renewed critique. B-72, B-112, B-129, B-133, B-159, B-160, and B-174 move intact to
the archive with explicit residuals, RCAs, and evidence-based reopen triggers. The two void B-129
runs remain void; their recovered second-run sidecar is preserved without licensing another paid
batch. B-174's implementation and corrective-review experiment remains in history and is fully
reverted because its eight-artifact, `+1163/-222` scope had no observed consumer harm to justify it.

## 0.79.1 — 2026-08-31

**Bootstrap no longer turns implementation evidence into unsupported product claims.** B-134 adds
one authority boundary to all three stack-specific bootstrap commands: code-derived context is
labelled as implementation observation; intended purpose and target users require a named person or
role authorized to decide them; actual behavior and value require direct research or operational
evidence. The command refreshes through every installer mode, but update preserves consumer-owned
`CLAUDE.md`, so existing populated `Codebase Context` is deliberately not rewritten or silently
declared corrected.

**The shipped framework-doctor suite is truthful under native Windows PowerShell 5.1.** B-207 moves
only the existing Git-for-Windows Copilot-visibility setup probe from nested native `-c` argument
transport to the existing raw-process/stdin path. It accepts only an exact `yes`/`no` outcome with
zero status and empty stderr, while preserving all four visibility worlds, suite cardinality, and
doctor product behavior. Its legacy-host PATH normalization now records whether the collapse actually
occurred, so special restoration cannot rewrite an untouched non-Git process key. No test, fixture,
suite, or CI leg was added.

**The documented working-Python control no longer self-skips under Windows PowerShell 5.1.** B-211
replaces only the two existing quoted `Resolve-HostPython` sentinel programs with an ASCII,
quote-free equivalent. Native 5.1 had removed the nested quotes from `sys.stdout.write("ok")` and
rejected a real interpreter; both resolver arms now parse the same `{}` input and still require the
exact `ok` output. The other two identical maintainer-only probe shapes remain outside the native-
5.1 contract and are named, not silently claimed fixed, in B-211's RCA.

**The active backlog was revalidated against v0.79.0 instead of consumed in file order.** B-15,
B-20, B-96, B-97, B-138, B-140, B-161, B-165, B-166, B-167, B-176, and B-208 close only through
item-specific completion or premise rejection; B-134, B-207, and discovered B-211 close through
delivery, for fifteen closures in total. Eleven distinct items remain open. WSD-065 keeps documented
Windows/Linux executed-script invocations supported but
does not promise compatibility for sourced scripts or a deliberately exported inherited
`SHELLOPTS=errexit` process tree. No Bash product or test code changed for that decision.

Exact candidate [GitHub Actions run `33388977666`](https://github.com/andreoucostas/ai-tech-lead/actions/runs/33388977666)
at `151aba293ee6ad53e236bd5cb9b30564bfdc4af9` passed all eight required jobs: the main Windows and
Linux pipelines plus the dotnet, Angular, and monorepo hook jobs on both hosts.

## 0.79.0 — 2026-08-31

**Final supported-host candidate evidence.** Exact GitHub Actions run `33333912064` at
`dbdc38f508463c3c2fa7cb3d55d830deb7cd014b` passed all eight required jobs: the main Windows and
Linux pipelines plus the dotnet, Angular, and monorepo hook jobs on both hosts. Windows observed
`OSTYPE=cygwin;MSYSTEM=MINGW64;PWD_W=D:/a/ai-tech-lead/ai-tech-lead`, UpdateDelivery passed 51/0 on
both main hosts, and both full pipelines completed with zero failures. This supplies the supported-
host CI gate that the chronological item narratives below correctly record as pending at earlier
candidate/review stages. It is candidate evidence, not tag or publication evidence; v0.79.0 remains
unreleased until the canonical release pipeline completes.

Separate evidence-only run `33359185934`, triggered from disposable workflow commit
`a42c23eec700b4ca29b8f2557e92a9bd03e2c404`, checked out that same exact candidate and verified
the exact B-204 test-file hash before exercising its dangling-root cleanup policy on Ubuntu 24.04.4
LTS with PowerShell 7.6.5. The helper rejected the physical dangling-link entry with the required
`SecurityException` and policy diagnostic, made zero retry sleeps, preserved the link, absent target,
and outside sentinel, then left zero owned entries after exact evidence cleanup. This closes B-204's
last native-Linux evidence gap without adding the disposable workflow to the candidate or release
tree.

**Pre-release review corrected its own Windows PowerShell 5.1 launcher instead of adding partial
hashing code.** B-210 records that PowerShell 7 → intermediate `cmd.exe`/CP437 → Windows
PowerShell inherited incompatible PowerShell 7 module roots because the maintainer command omitted
Microsoft's required `PSModulePath` removal. The unchanged UpdateDelivery, InstallerConvergence,
and RootInstallerWarehouse suites were 41/10, 2/10, and 4/8 in that invalid process. A technically
correct experimental five-call helper still left InstallerConvergence 10/2 when the shipped
installer safely preserved unhashable retirement candidates under WSD-051, proving that isolated
command hardening would mask rather than repair the host. It was fully reverted.

On identical unchanged code, adding only `set PSModulePath=` to the intermediate launcher returned
51/0, 12/0, and 12/0; both warehouse mutations failed for their intended sentinel and restored
bytes. `DEVELOPING.md` now records that canonical legacy-host/CP437 command, and two fresh opposing
reviews converge on the no-code procedure correction. No product, source/dist, test, result,
fixture, lane, or test cardinality changed. B-210 is closed rather than retained as artificial
implementation debt.

**macOS is no longer a supported or release-tested host.** B-209/WSD-064 narrows the platform
contract to Windows and Linux after revalidation found no macOS consumer evidence and repeated
stock-Bash-3.2/BSD-specific maintenance cost. The `macos-portability` job and its watcher/topology
dependencies are removed, all active consumer instructions now state the boundary, and historical
released claims remain untouched. Existing portable behavior may continue to work incidentally,
but macOS, BSD-provider behavior, and stock Bash 3.2 carry no compatibility or release guarantee.
Because this withdraws an advertised platform, the unreleased head advances to 0.79.0 rather than
hiding the change in patch release 0.78.4. No replacement runner, suite, result, fixture, matrix, or
negative “macOS must be absent” test was added.

**The framework doctor now distinguishes verified template-check findings from incomplete checks.**
B-175 replaces count-valued checker exits with a fixed `0` clean / `3` findings / `2` required-input
failure contract while preserving the printed finding count. The doctor maps only `3` to `MISSING`,
uses generic direct-checker guidance instead of guessing `/generate-copilot`, and reports every
other nonzero as non-failing `CANT-VERIFY`. The existing twin and doctor results were strengthened;
no test file or result was added. External automation that interpreted the old exit as the finding
count must read the unchanged summary or treat `3` as findings.

The initial red run also corrected the reviewers' fixture claim before product editing: `9.9.9`
alone yields one finding because version validation is one `if`/`elseif` chain. Pairing it with an
independently missing Copilot instructions file constructed the required two-finding world, which
failed 9/1 at exit `2` before the candidate returned 10/0 at fixed exit `3`. The unchanged doctor
failed 32/1 on guessed remediation; four independent count, resource-text, status-2, and status-3
mutations were then rejected before clean 10/0 and 33/0 reruns. PowerShell/Bash composers converged
at 173/169/183 files and an identical 525-file manifest, both validators passed every distribution,
and composed dotnet passed 10/0 plus 33/0. Native Windows PowerShell 5.1/code page 437 passed the
twin suite 10/0 and the changed doctor matrix, but a separate pre-existing Copilot-visibility setup
case leaves that full host run 31/1/1; B-207 records it. At that stage, first candidate CI remained
required.

Two independent immutable reviews approved exact candidate
`22f7a08b79097068acde9664bc05ed5071b52139`, tree
`7630b2f9d7f763fc4e48a3b2ff64ce92a1aff5fe`, from sole design parent
`0ba2ed284336a238c67813cc891f88fc41be9a2e`. They reconfirmed the exact 34-path scope, unchanged
10/24 test-result cardinality, six-source/eighteen-generated core parity, and the fixed status
boundary. Independent execution passed the focused suites 10/0 and 33/0, a space-containing
`0/3/2/4` plus missing-checker matrix, focused native Windows PowerShell 5.1 mappings, and a
disposable `2 -> MISSING` mutation before exact restoration. No actionable defect was found. That
review intentionally left exact-candidate Windows/Linux CI pending.

Final local preflight then rejected that first candidate rather than waiving it: the full root meta
suite had one attributed failing file because both docs-sync twins propagated checker status `3`
through scripts whose documented public contract is `0` pass / `1` fail. The existing B-149
mutation result failed 0/2 and exposed the incomplete caller census. The bounded amendment preserves
all checker output and the approved checker/doctor protocol while normalizing only the template-repo
docs-sync delegation back to `0/1`. Two adversarial design reviews approved after requiring explicit
compatibility disclosure and a disposable exact-`0` clean probe; the amendment adds no test.

Immutable implementation review then rejected ordinary-green wrapper candidate `d3e19c5`: under
`bash -e`, a checker finding terminated the wrapper before `$?` capture and leaked child status `3`.
Corrected product `ae5d0c0` uses an errexit-safe conditional and passed normal, caller-`-e`, and
inherited-`SHELLOPTS` exact-`0/1` probes with child output intact. Two reviewers approved the product
and overturned only the earlier “leave B-149 unchanged” choice: its existing Bash arm will run the
same planted-drift case with `-e`, which rejects `d3e19c5` without adding a test, result, fixture,
execution pass, or backlog item.

Two final immutable reviews approved exact candidate `b36c6e9`, tree `6bb2fdb`, with no finding.
The exact candidate passed the strengthened result 2/0 under PowerShell 7 and Windows PowerShell
5.1, all six distribution validators, matching composer output, both context-footprint twins, and
the full 31-file meta suite. At that point exact-candidate Windows/Linux CI remained release
evidence.

**B-49's stale live-fire packet is paused before it consumes provider quota.** WSD-062 records that
the July attempt ended incomplete and cannot be resumed across changed models, hosts, and framework
versions. The packet omits required checklist/canary work, invokes nonexistent scripts, lacks the
newer valid/invalid oracle and isolation controls, and has no currently qualified replacement for
its archived primary target. B-49 remains open because real value evidence still matters, but a
future run now requires a fresh reviewed protocol, current released tag, Step-0-qualified target,
credential-free isolation, and explicit model/time/credit authority. No consumer artifact or test
was added.

**The skill-mirror sync no longer depends on Bash 4 for a decorative count.** B-205 removes the
recursive count from both script twins and emits one exact count-free completion verdict. The
mirror operation, missing-source behavior, and Git-root fallback are unchanged; consumers that
parse the old count-bearing stdout must match the new documented line.

No permanent result was added. The existing recursive twin result now requires each implementation
to exit 0, keep stderr empty, emit exact stdout, and independently reproduce the canonical source
paths and SHA-256 bytes. It first failed 8/2 against the unchanged count-bearing scripts, later
rejected an equal-exit-47 mutation of both twins at 8/2, and returned to 10/0/0 after exact byte
restoration under PowerShell 7 and native Windows PowerShell 5.1; the composed dotnet copy passed
the same two host runs. Both composers converged at 173/169/183 files, both validator twins passed
all three distributions, YAML parsed, and the mutation-tested CI topology/watch gates stayed green.
At that stage exact Windows/Linux candidate CI remained required before completion or release. Two independent
read-only implementation reviews approved the stable local diff with no findings.

Independent immutable review approved exact candidate
`49bcbe9ecc39d987045e98d7b8d68c8709b1a372`, tree
`ae45d5129e0599f5db0444ee6a5fde9ff6bab0da`, from design parent `f766e87`. It reconfirmed the exact
24-file scope, functional blob identity, source/generated carrier parity, and clean worktree. The
review did not claim final Windows/Linux candidate CI.

**The Bash installer now treats each temporary pathname as exact owned state.** B-197 replaces its
space-delimited cleanup scalar with one Bash-3.2-safe counted indexed registry shared by all five
allocation sites. Each entry is registered before inspection, canonicalized to physical identity,
removed as one quoted argument, and explicitly released when a successful settings move ends
ownership. Cleanup attempts every retained entry, reports its own failures without masking an
earlier body failure, and returns exit 3 when target work succeeded but cleanup did not. A temp
parent physically inside the selected target now refuses with exit 3 and no persistent target
mutation instead of making the installer's own files trigger a false dirty-tree exit 4.

One Bash-only UpdateDelivery result covers the two observed consequences without a new suite or
PowerShell twin. Before product editing it failed 50/1 and named both exit-0 deletion of an unrelated
split-prefix sentinel plus 17 leaked temps and the target-contained false refusal; the candidate
passed 51/0/0 under PowerShell 7 and native Windows PowerShell 5.1/CP437. Disposable probes covered
allocator, link/case identity, cleanup-status, all-attempted, and released-path boundaries. The
planned post-green unquoted-element mutation was intentionally omitted because the exact old-red run
already provided stronger discrimination evidence; repeating an expected nonzero would test no new
decision.

Both composers converged at 173/169/183 files, source and all three distributed installers share
SHA-256 `26e97642f1326272ad59d12072445305cface41381de0967879a04e2aeac031d`, and
InstallerConvergence 12/0/0 plus ScriptTwinParity 10/0/0 passed. At that stage native Linux and the
first candidate CI remained required before completion or release.

Independent read-only immutable review approved exact candidate
`66bc95e5eafdf977dac59aea6a5f3e2c159b2d4e`, tree
`eb00500eec59b3ab5313b120926583845d072245`, from design parent `fe193fd`. It found no code, test,
source/dist-parity, or record defect, while explicitly leaving native Linux and candidate CI
unclaimed.

The v0.78.4 whole-range review nevertheless rejected the release record because all three shipped
changelogs omitted this consumer-visible safety change. They now disclose the exact-path cleanup,
unrelated-path deletion risk, exit-3 cleanup failure, and target-contained `TMPDIR` refusal. No test
was added: this repairs delivery truth, while the existing old-red behavior result already proves
the product boundary.

**Windows PowerShell 5.1 no longer turns broken Bash capability-probe transport into false test
coverage.** B-201 sends the three existing session-start JSON probes to Bash through `-s` stdin
using the harness's raw process path. Each probe now emits exact `yes` or `no`; nonzero exit, stderr,
empty/unexpected stdout, and non-exact sentinels fail test setup instead of becoming an invariant
“no encoder” skip. No product hook, harness helper, suite, result, or CI leg was added.

The unchanged Windows PowerShell 5.1 suites moved from syntax-error false skips at 18/0/1, 12/0/1,
and 9/0/1 to Hazard 19/0/0, Wiki 14/0/0, and FrameworkRules 10/0/0; PowerShell 7 and composed dotnet
passed the same counts. A probe-local absent-capability world retained the honest named skips, and an
unexpected-output mutation made all three files fail setup before exact restoration. Both composers,
source/generated hash and BOM parity, all three distribution validators, and independent
implementation review were clean. The original ≥v0.78.5 target is superseded because including this
zero-growth test-truth repair improves the still-unreleased v0.79.0 evidence without changing
product behavior. At that stage first exact-candidate Windows/Linux CI remained required.

**The shipped Bash installer no longer requires Bash 4 for manifest validation.** B-198 replaces
the two associative arrays and two lowercase expansions introduced in v0.76 with one guarded,
C-locale `awk` preprocessing pass per validator. ASCII case-variant duplicate paths remain a
pre-mutation error, normalized validator output and PowerShell behavior are unchanged, and all
three distributions still come from the one authored script.

The existing forged-manifest convergence result now uses a case-variant duplicate and requires its
exact diagnostic; no suite or result was added. B-209/WSD-064 supersedes WSD-061's active macOS
provider requirement: the reviewed implementation remains as best-effort Bash portability and
preserves duplicate-path safety, but it does not establish macOS or stock-Bash-3.2 support. The
supported Windows/Linux candidate must still pass CI before completion or release.

Independent immutable review approved exact candidate
`f71473f4830e8696e6b220ffb7e07eebe82e01a3` from design parent `0062e990` and tree
`9d543e1e50c03ddfb736a41b7534760771024dd9`. In a detached no-hardlinks clone, the reviewer
reconfirmed exact 20-file scope and source/dist hashes, replayed ownership and retirement case/glob
collisions plus a forced `awk` failure with no target mutation, and made the strengthened existing
result fail 11/1 by suppressing only the Bash ownership duplicate decision before exact restoration
to 12/0. Focused topology/watch suites, YAML/BOM/AST/Bash syntax, and six record/release gates were
green. The reviewer intentionally left final Windows/Linux CI pending, so its approval was
candidate rather than completion or release approval.

**Installer convergence teardown no longer masks its reparse-retirement verdict on Windows
PowerShell 5.1.** B-206 keeps the existing six cases/twelve results but makes that one fixture
lifecycle explicit: body and cleanup failures are retained separately, the post-installer link must
still be a link, Windows unlinks the verified junction non-recursively, POSIX retains its symlink
unlink, and exact link/root absence plus unchanged outside bytes gate success before recursion. No
product, distribution, suite, result, retry policy, or shared cleanup framework changed.

The native 5.1/CP437 file moved from the preserved 10/2 cleanup failure to 12/0; PowerShell 7 also
passed 12/0 and both left no current fixture entry. A temporary post-body/post-cleanup mutation made
both twin results fail with both unique causes before exact-byte restoration returned 12/0. The only
other generated-junction cleanup targets an empty outside directory and passed the old and current
runs, so it was not widened without observed consequence.

Independent immutable review approved exact candidate
`aa374fdd7c17f641021adc58b1db00609fe1efb1`, tree
`e573c69d3e30c4e2f94493f4367c7d5cd2ca6fd8`, from sole design parent `bf1bd247`. In a detached
no-hardlinks clone, native Windows PowerShell 5.1/CP437 reproduced the parent at 10/2 with four
residues and the candidate at 12/0 with none; PowerShell 7/Git Bash also passed 12/0 without residue.
Dual-failure mutation retained both causes, while non-link, ambiguity, access, and outside-byte
hostile worlds all blocked recursion and retained both roots. Exact scope/hash, cardinality,
BOM/AST, and record gates were clean. At review time native POSIX/Linux and CI remained unobserved,
so B-206 stayed an implemented candidate rather than complete or releaseable.

**Warehouse maps no longer have a hidden declined state.** B-202 revalidates and supersedes the
explicit-decline clause of WSD-033: no shipped workflow wrote or taught the exact protected
`LEARNINGS.md` heading, its append-only preference had no revocation state, and its only permanent
result constructed otherwise unreachable product state. Both checker twins now classify every
applicable warehouse without `docs/warehouse-map.md` as `missing`/1, the four agent-surface skill
copies describe only missing/stale/current, and the fixture-only declined result is deleted rather
than replaced. The map remains optional; docs-sync remains advisory; and warehouse writes still
require a current map or equivalent live table/key/relationship/load-order evidence.

This intentionally changes one undocumented compatibility edge: a manually authored
`## Declined artifact: warehouse-map` heading is preserved but inert, so a direct checker caller
sees `missing`/1 instead of `declined`/0 and custom CI that treated the old exit 0 as authoritative
may need adjustment. A disposable old-red/new-green twin oracle proved that boundary without adding
another permanent prose-search test. Both composers emitted byte-identical distributions, both
validator twins passed all three modes, and the remaining three-result checker suite passed under
PowerShell 7, Windows PowerShell 5.1, and Git Bash. At that stage first Windows/Linux candidate CI
still gated completion and release.

Independent immutable review approved exact candidate
`fb689c2daec4c54ffb68a5e1769eefd061d96b85` from contract `235055c` and tree
`7b54539fdaf6facfe4cc1bb45ddbfaf870379659`. In a no-hardlinks isolated clone, the reviewer
reproduced old `declined`/0 versus candidate `missing`/1 on both checker twins with byte-identical
`LEARNINGS.md`, then made an exit-1-to-0 mutation fail the intended missing world 2/1 before restoring
3/0. PowerShell 7 and Windows PowerShell 5.1 at code page 437 exercised Git Bash; all source,
mirror, and generated hashes agreed; both composers reproduced all three distributions; and both
validator twins plus the four record gates passed. Native Linux and first candidate CI were then
unavailable, so B-202 stayed open pending the final supported-host run recorded above.

**Root-installer maintainer teardown now fails honestly and verifies absence.** B-204 replaces twelve
non-terminating recursive fixture cleanups in the existing `RootInstallerWarehouse` suite with one
exactly allowlisted, reparse-safe remover and a lifecycle wrapper that preserves product-body and
cleanup failures independently. Transient handle contention gets six bounded attempts (1.5 seconds
total backoff); a surviving fixture is terminal, and simultaneous body/cleanup failures expose both
causes. The existing mutation callbacks now reject cleanup-only reds by requiring their intended
warehouse assertion and sentinel. No suite or test result was added.

Native Windows PowerShell 5.1 execution also exposed a pre-existing false-red premise in the two
solution-free assertions: recursive `Get-ChildItem -Include` counted every file on that host. Only
those expressions now filter enumerated files by extension, retaining the assertions and their
cardinality. Two independent adversarial reviews approved keeping the larger local remover after
hostile path, link, lock, partial-deletion, aggregation, and post-inspection probes under PowerShell
7 and 5.1. The unchanged 12-result file passed 12/0 under both hosts and concurrently; the standard
maintainer runner passed all 31 files with zero failures and no new residue. At that stage,
native-Linux dangling-link evidence and first Windows/Linux candidate CI still gated completion.

Independent immutable review approved exact candidate
`2e72fecd088c85cf0a7c98803aa76d64513b28fd` from contract `617dd4f`. In a detached no-hardlinks
clone, the reviewer reproduced the old locked-file false green, then passed the candidate's exact
retry cadence, containment, case-alias, junction, partial-deletion, post-inspection, dual-failure,
PATH-restoration, and Windows PowerShell oracle probes under PowerShell 7 and 5.1. A sentinel
mutation made the outer anti-vacuity result red before byte-identical restoration; focused
PowerShell, Windows PowerShell, and Git Bash runs returned 2/0. Blob hash, BOM/AST, result cardinality,
scope, RCA census, record gates, and residue were independently reconfirmed. The review left both
the native-Linux dangling-root one-off and first candidate CI unavailable. Exact supported-host run
`33333912064` later supplied the CI half. Exact evidence-only run `33359185934` then checked out the
same candidate, verified the helper blob, and passed the previously unavailable dangling-root policy
path on Ubuntu 24.04.4 LTS with PowerShell 7.6.5: required `SecurityException`, zero retry sleeps,
unchanged link/target/sentinel state, and zero final owned entries. B-204 is complete; the disposable
workflow is not part of the release tree.

**Docs-sync now distinguishes verified warehouse-map debt from a checker it could not run.** B-203
captures the `warehouse-map-check` status once in both wrapper twins, preserves the existing
missing/stale note only for exit 1, and emits an explicit unable-to-verify advisory for every other
observed nonzero status. The checker still runs once, its stderr remains visible, the warehouse
branch remains non-failing, and the final docs-sync success policy is unchanged.

One existing ScriptTwinParity result now reaches status 0, 1, 2, and an unexpected negative/nonzero
pair without adding a suite or result. Against the unchanged wrappers it passed 9/10 and named both
unable worlds for both twins; the minimal product branches made PowerShell 7 pass 10/10. A native
Windows PowerShell 5.1 run then caught a false test premise: its `RunArg` renderer repeats a child
stderr token inside ErrorRecord metadata. Three adversarial reviews approved counting exactly one
physical diagnostic line ending in the sentinel instead. The amended result passes 10/10 under
PowerShell 7 and Windows PowerShell 5.1 at code page 437. A separate direct, no-redirection 5.1
probe preserved the child diagnostic, emitted only the new wrapper note, reached the final success
line, and exited 0. At that stage the exact candidate's first Windows/Linux CI remained mandatory
before completion or release.

Independent immutable review approved exact candidate
`4e847b422f0267f65c474bb2091301905f956650` from contract `76cde44`. In an isolated no-hardlinks
clone, candidate tests over the exact contract wrapper blobs reproduced 9/10 with all eight
wrong-status symptoms named; restoring the candidate returned source and all three composed results
to 10/0. The reviewer also reproduced the Windows PowerShell renderer boundary and direct
unredirected behavior, then reconfirmed byte parity, BOM/AST integrity, Bash syntax, unchanged test
cardinality, both composers and validators, and the focused maintainer gates. The reviewer
intentionally left native Linux and first candidate CI pending.

Whole-range adversarial review then rejected candidate `e1cdb23`: an explicit `bash -e` could exit
at the warehouse child before the next-line status capture, leaking statuses 1/2/7 and omitting the
advisory and terminal verdict. A bounded census found the same unreachable-capture shape in the two
AGENTS.md probes in this wrapper. The approved amendment places only those three fallible commands
in conditionals, captures their status in both arms, and preserves every classification, stream,
message, and final exit policy. The existing parity result passes `-e` to its same five Bash worlds
through one backwards-compatible harness option; it adds no test, result, fixture, or execution.

That strengthened result failed 9/1 against the unchanged product and passes 10/0 against the
correction under PowerShell 7, Windows PowerShell 5.1, and a code-page-437 run. A disposable
ordinary-mode rerun also passed 10/0 before exact test restoration. Independent banner-missing and
heading-missing probes returned exit 1 on both products, but the old product omitted each required
diagnosis and aggregate verdict while the correction emitted each exactly once. Exported
`SHELLOPTS=errexit` is deliberately not the oracle: it changes nested scripts too and exposed a
broader, unpublished compatibility question now bounded as non-release-gating B-208.

Immutable review rejected product/test commit `16dbd957` only because the authoritative B-203
plan/backlog still named its pre-amendment candidate and described the rejected raw-process harness
reroute as any `RunArg` change. A second record-only pass removed one collective approval overclaim.
Reviewer `/root/v0784_candidate_review` then approved exact corrected candidate
`4e472a65166d7746c5321c3c346dc8dc6c68b9b9`, tree
`56e34163d00816469a6af16198294b476a231744`, after independently reproducing the 9/1 old-product
red under PowerShell 7, the 10/0 candidate green under both PowerShell hosts, and both AGENTS
diagnostic probes under Git Bash launched from PowerShell 7. Product, test, distribution,
consumer-changelog, and learning bytes remain exactly those of `16dbd957`; the reviewer did not
claim native/provider evidence.

PowerShell and login-shell Bash composition produced the same 525-file aggregate (173/169/183).
Both validator twins passed all three distributions, and all 12 changed authored/composed carrier
pairs are byte-identical. The dotnet, Angular, and monorepo standard hook runners each passed 20
files with zero failures, including their composed ScriptTwinParity 10/0 and warehouse checker 4/0.
The maintainer runner passed 31 files with zero failures, including Composer 16/0,
BacklogHygiene 10/0, DocTruth 13/0, DocClaims 8/0, and release-head 8/0. BOM, PowerShell AST, and Bash
syntax checks are clean. These were local Windows/Git Bash results rather than the required native
CI evidence later supplied by the final run above.

**Bash session start now preserves time-sensitive advisory rows across supported text shapes.**
B-195 gives the security and hazard scans separate initialized EOF state, so a final non-newline
record is consumed rather than silently dropped. The hazard reader also strips one CR in its parsing
stream, accepts the same trailing horizontal whitespace on its exact heading as the deterministic
hazard checker, and requires the PowerShell-equivalent five pipe delimiters before extracting cells.
PowerShell behavior, advisory thresholds, status/date semantics, messages, consumer bytes, and exit
0 remain unchanged. The separately found GNU-only macOS cutoff provider was kept outside this
candidate and is now scope-closed by B-209 because macOS/BSD hosts are unsupported.

The existing security parity matrix retains its no-open and future-open controls and adds one result
for the distinct overdue-EOF severity branch; the existing hazard twin result now aggregates EOF,
CRLF, heading-whitespace, and malformed-EOF worlds, so no hazard result or suite was added. Against
the unchanged hook, security was 6/1 and hazard 18/1 with all three valid hazard misses named. An
EOF/CR/heading intermediate made security 7/0 and left hazard 18/1 only because the newly reachable
malformed row produced a Bash-only warning; adding the frame guard made TwinParity 7/0/1 and
SessionStartHazard 19/0/0 under PowerShell 7/Git Bash. Native Windows PowerShell 5.1 also passed the
modified branches. Independent implementation and oracle reviews approved the source diff. The
exact candidate's first Windows/Linux CI remained mandatory before completion or release at that
stage.

Independent immutable review approved exact candidate
`f84bc093ba6a7d9e68a4f02d29d1f037e28df7a2`. In an isolated clone, the candidate tests over its
parent hook reproduced TwinParity 6/1/1 and hazard 18/1, then restored to source 7/0/1 and 19/0/0
and composed-dotnet 14/0 and 19/0 on the exact candidate. The review also reconfirmed byte parity,
BOM/AST integrity, both validator twins, and the B-200/B-201 boundaries. Its PowerShell 7, Windows
PowerShell 5.1, and Git Bash evidence is not native Linux, BSD/macOS, or Bash 3.2 evidence.

PowerShell and Bash composition produced the same 525-file aggregate. All three distributions
passed TwinParity (14/0 dotnet, 9/0/1 angular, 14/0 monorepo), SessionStartHazard 19/0, and both
173/169/183-file validators; the full dotnet hook battery passed with zero failures across 20 files.
Composer 16/0, BacklogHygiene 10/0, DocTruth 13/0, DocClaims 8/0, and release-head 8/0 also passed.
Source and every composed hook/test copy are byte-identical. These were local Windows/Git Bash
results, not the first native Windows/Linux candidate CI later supplied by the final run above.

**Bash updates now preserve durable disabled-skill intent in protected ledgers written by Windows
PowerShell.** B-196 removes exactly one standard UTF-8 BOM only at byte zero of the parsing stream,
then uses one anchored capture to emit the validated skill name without admitted horizontal
whitespace or a CRLF carriage return. The consumer's `LEARNINGS.md` remains byte-identical;
doubled, partial, misplaced, or leading-space BOMs do not expand the heading grammar, and a selected
file that cannot be parsed fails before target mutation. PowerShell installer behavior is
unchanged.

Adversarial review rejected the proposed extra test subject and instead strengthened an existing
UpdateDelivery fixture with an independently specified 85-byte BOM + HT + CRLF oracle. The suite
therefore remains 50 results. Against the unchanged Bash reader it passed 49 and failed only the
existing skill-reconciliation result; the implementation passes 50/0 under PowerShell 7 and native
Windows PowerShell 5.1 with code page 437. The BOM-less InstallerConvergence control passes 12/0,
InstallerContract 13/0, and Composer 16/0; both validator twins pass all 173/169/183-file
distributions, and both composers produce the same 525-file aggregate. Direct probes preserve
BOM-less input, accept only one byte-zero BOM, reject misplaced/malformed variants, and propagate a
selected-file read failure. In separate exact-`49420ad` copies, removing only BOM stripping and
restoring only prefix-based name extraction each made that same Bash result fail at 49/1 while all
PowerShell results stayed green. The final run above now supplies the exact Windows/Linux CI gate;
the separately required independent immutable B-196 review is not inferred from it.

Blind-first reviewer `/root/b196_blind_immutable_review` then approved immutable implementation
`ca8b79a..49420ad` as it survives at exact final candidate `dbdc38f`. In a detached clone, a
one-octal-byte BOM-matcher mutation made only the existing Bash skill-reconciliation result fail at
50/1 while PowerShell stayed green; exact restoration returned UpdateDelivery 51/0 under
PowerShell 7 and native Windows PowerShell 5.1/CP437 with Bash executed. Direct byte/grammar/failure
boundaries passed 15/15, InstallerConvergence 12/0, Bash syntax and all three validators passed,
protected ledger bytes were unchanged, and authored/all-dist installers were byte-identical. The
reviewer attributed native Linux only to run `33333912064` and reported no finding.

**The hazard completion oracle now refuses incomplete discovery instead of reporting framework
completion.** B-193 explicitly supersedes the B-77-era skip behavior after v0.78.0 made this
formerly optional drift check part of a mandatory completion gate. A missing context file, a
pending marker, a missing or duplicate exact hazard heading, the exact bootstrap placeholder, and
an empty or arbitrary-prose section now fail. A completed section contains real rows or the exact
no-notable sentinel, never both.

The path grammar now preserves every backticked token without reusing untrusted text as a Bash
pattern, treats balanced bracket classes as ancillary wildcard syntax, and consumes a final line
with no newline in both Bash loops. Its bounded lexical transform repeatedly peels terminal
comma/semicolon and matching `()`/`""`/`''` frames while detaching at most one sentence-final
`.`/`:` for display. Safety retains that suffix, unmatched wrappers remain literal data, and exact
`.`/`..` segments or drive prefixes cannot disappear during normalization. Legitimate dot-named
paths such as `.github/...` and `.cache/...` remain valid.

The red-first 67-case matrix passed 40 and failed 27 against the unchanged v0.78.3 checkers. A first
green candidate was still blocked by fresh reviewers who reproduced bare-dot, framed traversal,
exterior-punctuation, and grouped-positive-oracle false greens; those findings amended both parser
and test design before the current candidate was frozen. The current candidate passes all 67 cases
locally while proving 63 leaf and 14 wrapper subjects per twin (154 executions total) under
PowerShell 7/Git Bash and under native Windows PowerShell 5.1 with code page 437. Separate
PowerShell and Bash hostile mutations each made 12 discriminating cases fail; a later one-token skip
mutation made the strengthened suite 66/67; each byte-identical restore returned to 67/67. All three
composed distributions pass the same suite and their validators locally. Its first Windows/Linux
candidate CI remained mandatory at that stage and is supplied by the final run above.

**Update and brownfield installation now distinguish an ordinary non-Git target from Git state that
cannot be examined safely.** B-194 fixes the supported native Windows PowerShell 5.1 path, where
expected non-repository stderr previously became a terminating `NativeCommandError`. Both installer
twins now reject ambient Git routing, repository evidence
that Git cannot classify, unexpected worktree output, and unreadable status before target mutation;
a plain target with no repository evidence still proceeds when Git is absent or broken. Worktree
status disables optional Git locks so a dirty-tree refusal preserves Git administrative bytes as
well as project files.

Exactly three grouped UpdateDelivery results exercise 15 Windows installer children without
duplicating the existing clean/dirty controls. Against the unchanged installer the revised 50-case
suite was 48/2. A fresh review then made candidate `6818a4a` fail 49/1 by reproducing a lowercase
Git-for-Windows routing bypass; the legacy-Git-Bash correction passed 50/0 under PowerShell 7 and native
Windows PowerShell 5.1/CP437 with Bash observed. InstallerConvergence passed 12/0,
InstallerContract 13/0, and RootInstallerWarehouse 12/0; both composers produced identical
525-file trees and all three validators passed. First candidate run `33328114479` then found that
current Git for Windows reports a new Bash host identity and stopped in the test prerequisite. The
existing oracle was amended without another test/process. Exact run `33332160632` at
`367bb0cf79777491faba39133cb7a5915a15c8ce` then observed
`OSTYPE=cygwin;MSYSTEM=MINGW64;PWD_W=D:/a/ai-tech-lead/ai-tech-lead`; the unchanged installer
returned 0, printed completion, and changed the target instead of refusing exit 4. That was the
only Windows maintainer failure, while native Linux and all six distribution hook jobs passed.

The Bash installer now classifies the supported Git-for-Windows host once, validates one built-in
Windows cursor/root, and shares it between ambient routing and repository discovery. Unknown
non-empty current-style identities fail closed. Local legacy-provider UpdateDelivery is 51/0,
RootInstallerWarehouse 12/0, InstallerContract 13/0, and InstallerConvergence 12/0; both composers
and both validator twins converge across all distributions. Independent adversarial source review
approved the bounded correction. Exact run `33333912064` then exercised the corrected
`cygwin`/`MINGW64` provider, passed UpdateDelivery 51/0 on both main hosts, and made all eight
supported-host jobs green. That closes B-194's candidate gate without claiming publication.

## 0.78.3 — 2026-08-27

**The hazard oracle now enforces the completion contract that v0.78.0 put in front of it.** B-186
requires every real hazard row to contain a literal, resolving, repository-root-relative path.
Pure prose, symbols, URLs, and globs remain valid ancillary text but cannot supply that evidence; a
bare filename resolves only at the repository root, and absolute/traversal paths are rejected.
Status values are case-sensitive complete tokens. A reviewed-not-hazard token must contain a
calendar-valid ISO date identical to the `Reviewed` column.

The old 27/27 suite encoded the false behavior as green. Against the unchanged v0.78.2 oracle, the
revised 38-case matrix passed 23 and failed 15, including the full `docs-sync-check` wrapper accepting
a pure-prose row. After the twin fix, authored and all three composed suites pass 38/38; both
PowerShell 7 and Windows PowerShell 5.1 pass under code page 437 with Bash exercised alongside them.
A case-sensitivity weakening in the PowerShell twin made the suite exit 1, while bypassing Bash path
existence made it exit 5; both scratch copies restored byte-identically. The stricter calendar case
also closed a year-zero divergence where Bash passed a date that .NET correctly rejected.

## 0.78.2 — 2026-08-27

**The mandatory completion gate is now executable on the documented Windows-PowerShell-5.1-only
host.** B-187 adds a separately labelled `powershell -NoProfile -ExecutionPolicy Bypass -File
scripts/docs-sync-check.ps1` invocation to the seven direct bootstrap, rebootstrap, and
generate-copilot completion carriers. PowerShell 7 and bash remain distinct choices, `/adopt`
continues to consume its one Phase-7 bootstrap gate, and the exit-0 plus exact-final-line completion
contract is unchanged.

The prior finite claim test required only the two script-path substrings, so one `pwsh` example could
satisfy the PowerShell path check without exposing every supported host. The strengthened check
extracts the actual completion section in every composed distribution and requires three exact
label/command pairs plus the result contract. It failed on v0.78.1 at 7/1 for the missing 5.1 label,
then passed 8/0. Removing the 5.1, PowerShell 7, or bash invocation independently made the suite exit
1 in isolated scratch dists, and swapping the two PowerShell commands beneath the wrong labels was
also rejected. A consumer-shaped dotnet install reached the exact final success line with exit 0
under both PowerShell 7 and Windows PowerShell 5.1 with `pwsh` absent from `PATH`.

## 0.78.1 — 2026-08-27

**Hotfix: updates no longer erase the consumer's append-only architecture-decision history.**
B-185 reclassifies the exact canonical `docs/architecture-decisions.md` path as
consumer-owned/protected and copy-if-absent in both installer twins. Update now preserves its bytes;
brownfield installation keeps it live for the v0.78.0 in-place mature-document screen; greenfield
still receives the seed. All three generated ownership manifests carry the corrected class.

The regression was observed before the fix on both twins: `UpdateDelivery.Tests.ps1` failed 4 cases
covering update replacement and brownfield relocation, then passed 47/47 with exact bytes, operation
plans, archive absence, and adoption-marker state asserted. `Composer.Tests.ps1` passes 16/16 with
the canonical file present in its fixture and protected in both generated manifests. v0.78.0 cannot
reconstruct decisions it already overwrote; affected consumers must restore them from version
control or another backup.

## 0.78.0 — 2026-08-27

**Onboarding now preserves reviewed project knowledge and cannot claim completion over red generated
artifacts.** Bootstrap, rebootstrap, adopt, and Copilot/AGENTS regeneration bind their completion
claim to the existing deterministic docs-sync gate. Hazard output requires bare accepted status
tokens and resolving repository paths. A current installed dotnet bootstrap executed programmatically
with Sol passed the first post-generation gate and an independent rerun; the carrier result is
deliberately limited to final artifacts and does not stand in for Claude/Copilot hook evidence.

Debt workflows now preserve a compact dismissed-proposal registry and suppress a matching claim
until materially changed evidence is named. Mature architecture/ADR corpora are provenance-screened
in place: clean files keep their bytes, paths, and relative links; unsafe material is quarantined;
competing indexes remain a human authority choice. Bootstrap/rebootstrap no longer turn finite debt
into Boy Scout guidance. Shared skill discovery excludes framework-owned installation machinery and
accepts mixed paths only when consumer-authored evidence is corroborated outside framework-owned
paths. The exact answer-only question `Why is this tech debt?` no longer triggers cleanup routing.

Three full repeatability trials confirmed high discovery variance, but all hit a 60-minute ceiling
and only one generated artifact set was green. Default three-run bootstrap and a `3/3` truth vote
were therefore rejected in favor of the smaller controls above. Retained focused fixtures passed
three fresh runs each for dismissal reopening, skill ownership, and mature-document filesystem
preservation. Installer collision recovery protects a pre-existing `docs/ARCHITECTURE.md`, and the
Bash skill-sync script no longer resolves Windows `find.exe` accidentally. Release bookkeeping now
allocates automatic post-ship-review IDs across both open and completed backlog history.

The full installed-hook gate exposed the same non-login Git Bash PATH collision in Boy Scout,
hazard, and wiki checks: Windows `sort.exe`/`find.exe` could erase candidate streams or reject a
clean index. Those scripts now select Git's POSIX tools explicitly. The gate also exposed that
Git Bash `realpath` can successfully render an outside path as `../../...`; both audit twins now
record the constant redaction sentinel for every path outside the repository, including existing
paths, and retain only contained repository-relative paths.

## 0.77.0 — 2026-08-24

**Recovery increment 5 restores warehouse-only installation after making the selected lifecycle
solution-free.** Root installers again route repositories with at least two independent shared
warehouse signal categories to the dotnet delivery profile; Angular plus warehouse evidence selects
monorepo so neither profile is discarded. `/bootstrap` now selects evidenced
.NET, Angular, and warehouse-SQL profiles from the Git root, dispatches only applicable analysis
passes, and records exact build, test, format, lint, migration/deploy, and data-validation commands
under `Conventions > Verification Commands`; an unsupported category is `not available`, not an
invented distribution default. Migration/deploy entries are inventory, not execution authority:
they remain manual/CI-only unless the exact command is a non-mutating validation/dry-run or the
developer authorizes a known target. `/rebootstrap` recomputes the same profile, command, and
execution-policy inventory. `/adopt` remains the brownfield archive/merge workflow and carries the
selected profiles into its Phase-7 `/bootstrap` run. It now protects every live path in
`framework-ownership.json` from re-archival and retains the adoption marker until merge/custom-asset
work is complete, deleting it only immediately before that embedded bootstrap.

Feature, fix, refactor, review, test, and debt carriers, route-prompt rails, verification-bearing
skills, greenfield defaults, CI guidance, READMEs, architecture views, and generated AGENTS mirrors
now use the same repository-evidence boundary. Defaults no longer demand one test per public member
or introduce a new harness as incidental verification: new suites are explicit, agreed work and
tests target the smallest consequential risk set. The doctor requires .NET/Angular tooling only
when corresponding application markers exist, including Angular package/Nx evidence, so a
warehouse-only dotnet install reports the application toolchain and app canary as not applicable.
Its marker walk is bounded, excludes generated/dependency trees, and reports `CANT-VERIFY` rather
than inferring absence when enumeration or marker reads fail. A C# project, not a solution
container by itself, is .NET application evidence; SSDT `.sln` + `.sqlproj` repositories remain on
the warehouse-only path through bootstrap, doctor, and post-write canaries. Angular package/Nx
evidence, including `angular.json` itself, is structurally parsed from supported workspace,
dependency, plugin, executor, and generator fields, so malformed manifests and property-shaped prose
cannot activate the profile. Hook registration JSON
is likewise validated before its apparent commands are trusted. The Jenkins reference is a
self-contained, framework-only reference shape and tells consumers to add a code-gate stage
only when bootstrap recorded real commands.

Framework-shipped skills now remain byte-stable as an applicability-gated delivery-profile
superset. Bootstrap advertises only evidenced tasks and adds distinct consumer-owned discovered
skills where needed; it no longer deletes, rewrites, or appends repository-specific exemplars to
shipped recipes merely because a profile is absent or its implementation differs.

The test change is deliberately smaller than the behavior surface: the two obsolete warehouse-
refusal cases became real greenfield/brownfield lifecycle installs, and those existing cases inspect
a finite set of installed handoff carriers. The warehouse/SSDT doctor scenarios were folded into
the existing toolchain matrix rather than added as another test. A redundant protected-sync arm that
only replayed already-covered states was removed, saving 16 child doctor launches; deep warehouse,
generated-marker, cross-template, malformed-registration, structural-package, and package-string
worlds were added inside existing matrices. Route parity now compares exact normalized rail content,
and two post-write routing cases were consolidated while adding the SSDT no-build boundary. The
shared warehouse regex table now stays inside the .NET/POSIX-ERE intersection, artifact read
failures are explicit instead of false absence, and a test of PowerShell's own null semantics was
removed because it could not catch a framework regression.
The first release CI run exposed two more test-only couplings in that matrix: stack-canary parity
compared the entire report footer, including unrelated host-dependent OK totals, and a mutation-only
parser probe depended on an obsolete control-flow shape. Canary parity now compares only the named
stack-canary contract. The mutation probe was removed because the adjacent black-box cases already
prove both outcomes: a working interpreter exposed only as `python` is accepted, while a
name-resolving Microsoft Store stub is rejected.
That correction exposed a real Bash classifier defect behind the earlier assertion failure:
`nocaseglob` does not affect literal `package.json`/`angular.json` paths, so the Bash doctor missed
uppercase application markers on case-sensitive filesystems. It now enumerates directory entries
once and applies the existing case-insensitive exact-name filter to the resulting basenames.
This corrects B-115's premature v0.51.0 closure: that release proved selection/install only; it did
not prove the downstream lifecycle.

## 0.76.0 — 2026-08-23

**Recovery increment 4 makes updates convergent, inspectable, and downgrade-safe.** Both installer
twins validate incoming/previous ownership metadata and a cumulative framework-authored retirement
ledger before mutation, then print deterministic create/replace/preserve/archive/delete plans.
`-WhatIf` / `--dry-run` returns after planning with a byte-stable target. An older incoming release
is refused before mutation unless `-AllowDowngrade` / `--allow-downgrade` is explicit; root
dispatchers forward both controls for dotnet, angular, and monorepo.

The five v0.74.0 impact compatibility files now retire only when the previous manifest classified
the exact path as framework-owned and the current bytes match a hash authored into the incoming
ledger. Missing/malformed/unsafe previous metadata takes an explicit additive `CANT-VERIFY` path;
consumer-modified, unknown, protected, mixed, out-of-root, and reparse paths survive. Both composers
reject unsafe/duplicate ledger paths, a retirement still present in incoming ownership, and any
cumulative path/version/hash that disappears. A required maintainer baseline closes the first-
release bootstrap gap; this repository's committed HEAD and nearest release continue the history
chain, while an unrelated parent worktree is ignored. Plans include settings and per-file skill
backup, disable, and mirror mutations; every installer-owned target path is containment-checked
first, and unknown consumer skills remain byte-identical.

Test cost was reduced at the same time: the obsolete tombstone invocation suite was replaced by
twelve destructive-boundary convergence cases; twenty-two repeated full installs were removed from
`UpdateDelivery`; root routing checks now use dry-run instead of mutating full installs. The new
coverage keeps the materially distinct loss worlds. Recoverable mid-apply rollback remains open and
is not claimed because no reliable cross-platform induced-failure proof ships in this increment.
The maintainer eval recurrence check also bypasses ambient Windows PowerShell script policy so its
PowerShell-7 prerequisite assertion reaches the version boundary it is intended to test.

## 0.75.0 — 2026-08-23

**Recovery increment 3 replaces assurance language with the framework's observable boundaries.**
Active READMEs, presentations, review guides, architecture docs, hook comments, doctor output, and
portable rule carriers now distinguish supported editor/file-write events from shell/external
writes; describe `.claude/ai-audit.log` as mutable local hook telemetry rather than regulatory or
compliance evidence; and call NetArchTest/dependency-cruiser scaffoldable until a consumer wires the
gate into CI. Copilot CLI evidence remains dated, while VS Code hooks are explicitly Preview,
off-by-default, organization-gated, and uncertified across the full lifecycle.

Root delivery documentation now defers file counts to each distribution's ownership manifest,
states the licence/notice paths that physically ship, and removes stale numeric status summaries.
`ClaimTruth.Tests.ps1` narrowly rejects the three harmful current-claim families with independent
red fixtures; `DocTruth.Tests.ps1` checks manifest authority, legal delivery, and non-numeric status
pointers without turning general prose into a linter.

**Warehouse-only auto-detection now refuses before mutation.** Two distinct warehouse signal
categories with no .NET, Angular, or mixed marker no longer silently enter the .NET lifecycle,
which still cannot certify solution-free adoption. Both root installer twins name the observed
signals, exit 2, and offer explicit `dotnet` stack selection as an informed override. Focused tests
cover refusal, override, ordinary .NET, mixed routing, and reachable mutations on both twins.

All three composed distributions validate. Static-context limits are unchanged and the corrected
wording reduces the v0.74.0 totals by 142 characters for .NET, 94 for Angular, and 206 for monorepo.

## 0.74.0 — 2026-08-22

**Recovery increment 2 retires the invalid impact A/B path.** The former `/adopt` workflow tagged
its supposed pre-adoption reference after installation, so it could not support an old-versus-new
comparison or a causal value claim. Adoption now completes without an impact baseline, a headless
agent, or an impact report. It retains only an optional descriptive archived-configuration capability
comparison and current repository scorecard.

The shipped `impact-run` twins are now stable non-zero tombstones: they ignore all arguments, invoke
no agent, tool, or worktree, and explain why no comparative claim can be made. Their five retained
compatibility paths remain installed until the planned ownership-reconciliation retirement release.
Focused composed-dist coverage exercises hostile direct invocation, the no-execution scan, stale
adoption claims, and a reachable tombstone mutation.

**Release-gate recovery keeps shipped-hook coverage exclusively in CI.** Local release runs
`validate-dist` for all three distributions plus the footprint update, then the full root meta suite
on its existing default throttled runner; it runs no shipped dist hook suite. The attempted sequential
monorepo representative was functionally green (20 files, 0 failures) but took 924.1s, making
dist-gates 1004.0s, so it was rejected rather than called an improvement. A normal tag still waits
for CI's complete dotnet/angular/monorepo hook matrices on both Windows and Linux, while the root meta
suite continues to guard local authoring and release mechanics before push. No assertion or CI matrix
was removed, and no final speedup is claimed.

## 0.73.0 — 2026-08-22

**Recovery increment 1 closes the known installer data-loss paths.** Brownfield installation now
derives the complete inventory of incoming paths the copy would replace from the ownership
manifest, validates every archive destination before the first target mutation, and preserves each
displaced file at its exact relative path under `docs/pre-adoption/`. A pre-existing archive
destination is an explicit refusal, never an overwrite.

`.claude/ai-audit.log` is now persistent copy-if-absent state and is emitted as
`consumer-owned/protected` in every distribution manifest. Existing bytes survive both brownfield
installation and update. GitHub skill mirroring now upserts framework skills without deleting
unknown `.github/skills` descendants. Brownfield and update installs also refuse dirty Git
worktrees unless the stack installer receives its explicit, named override.

The proof is a composed-dist lifecycle suite on both installer twins: the corrected v0.72.0
fixture produced 22 independent failures, including both audit paths, settings/hooks/command/skill
collisions, archive replacement, both GitHub-skill resets, and dirty update/brownfield mutation;
the patched distribution passes all cases. Composer mutation fixtures also prove both composers
reject a one-twin persistent-policy change, while normal extraction emits protected audit ownership.

One review correction mattered: `docs/wiki/INDEX.md` was already copy-if-absent and therefore was
not a bulk-copy collision. The first manifest-driven draft would have archived it unnecessarily;
the final policy leaves it active and unarchived, with a regression sentinel.

The independent review found and blocked a physical-containment escape in the first draft: a
`docs/pre-adoption` junction could redirect archive moves outside the repository. Both twins now
refuse reparse/symlink collision sources and archive destinations—including dangling link leaves—
before any move; the old exploit is a composed-dist red fixture.

## 0.72.0 — 2026-08-22

**B-48 is complete after a year open, and the durable output is WSD-047 rather than the three fixes.**
The entry stalled because three known guard bypasses kept being treated as one problem needing one
answer. They are not alike, and the recorded rule is what makes the next one tractable: **harden**
where the defect has a canonical form to normalise to, **advise** where it is distinguishable from
correct work only by intent, **document** where the control would have to guess at side effects it
cannot observe.

**Shipping now: the test-weakening advisory.** `scripts/test-weakening-scan.{ps1,sh}` reports
assertion-shaped removals in test-file diffs, and `/review` consults it. **It always exits 0.**

That exit code is the design, not an oversight. Assertions removed or weakened in a diff cannot be
separated from a legitimate refactor by any rule available to us — deleting a duplicated case,
replacing three assertions with one stronger one, migrating an assertion library, and removing a test
for deleted behaviour all look identical to the defect. So the moment this can fail a run, it starts
refusing correct work, and B-94 already measured where that leads: `-AllowExtraStagedPaths` passed
reflexively once a guard began refusing correct releases. **A false positive on correct work teaches
people to bypass the control entirely**, which is strictly worse than the gap.

Both twins and `/review` describe it identically: *"a reviewable signal that can be defeated by
ignoring it; it is not enforcement."* Its own test asserts that phrase is present **and** that the
script never says "guarantees", "prevents" or "blocks the commit" — overclaiming is the specific
failure WSD-047 exists to prevent, so it is machine-checked rather than left to review habit.

**Two limits written down rather than discovered later.** The heuristic counts assertion-shaped
*lines*, so three assertions collapsed onto one line and deleted register as a single removal — that
is inherent to a diff-line heuristic and is now stated in both twins. And an advisory is defeated by
an agent that ignores it; what it buys is a raised cost and a reviewable signal, nothing more.

**A twin-rendering defect was caught by comparing bytes, not output.** The two scripts used an em dash
and a hyphen respectively, and the first check "passed" only because the console mangled the em dash
into a hyphen on display. Both are ASCII now and byte-identical [#3].

## 0.71.0 — 2026-08-22

**B-48(3): a real guard bypass is closed — and it existed in only ONE twin, which the entry did not
know.** `[Test,` newline ` Ignore("flaky")]` is legal C# that no formatter forbids, and B-48 records
it as a one-line evasion of a gate the framework advertises as deterministic, with a prescribed fix
"not yet built". Probing before building changed the picture entirely:

| content written to a test file | `guard.ps1` | `guard.sh` |
|---|---|---|
| `[Test, Ignore("flaky")]` one line | BLOCK | BLOCK |
| `[Test,` ⏎ ` Ignore("flaky")]` | **BLOCK** | **ALLOW** |
| `[Fact(` ⏎ `  Skip="flaky")]` | **BLOCK** | **ALLOW** |
| `[Theory,` ⏎ ` InlineData(1),` ⏎ ` InlineData(2)]` | ALLOW | ALLOW |

`guard.ps1` was **already correct**: .NET's negated character class `[^]]` matches a newline, so its
pattern spanned the break unaided. `guard.sh` allowed it because `grep` evaluates one physical line
at a time. So the bypass was never uniform — it was an **unrecorded invariant #3 divergence**, live
for every consumer whose hooks run through bash and absent on Windows. Building the prescribed
normaliser in both twins would have been redundant work in the more sensitive one.

`guard.sh` now folds newlines **only inside bracketed attribute lists**, tracking bracket depth so
newlines at depth zero survive and line-anchored patterns cannot be made to match text that never
began a physical line. **No pattern was loosened or rewritten** — the existing patterns run unchanged
against a normalised input, which is what B-48 prescribed. Verified bash-3.2 safe (no `mapfile`,
`readarray`, `declare -A`, or case conversion), since the shipped scripts run on macOS.

**The durable half is the coverage hole, not the fix.** The guard case table had **no multi-line
content at all** across 40 cases, which is exactly why this survived. Three cases now sit beside
their single-line originals: both split forms, and a **legitimate** `[Theory, InlineData, InlineData]`
spread over lines that must still ALLOW. That third one is the one that matters — a false positive on
correct work is what teaches people to bypass a guard entirely, which B-94 already measured with
`-AllowExtraStagedPaths`.

Red-tested: with the normalisation reverted the new cases report *"expected BLOCK, got ALLOW"* — four
failures naming the exact evasion. Restored: **88 passed / 0 failed**, on pwsh 7 and Windows
PowerShell 5.1 alike.

## 0.70.0 — 2026-08-22

**`docs-sync-check` no longer reports a machine problem as documentation drift, in both twins — and
the instance was found by tooling rather than by an incident.** B-164 established that maintenance
rule 7 (*a gate must distinguish "the artifact is wrong" from "I could not examine the artifact"*)
cannot be a hard gate but does admit a cheap advisory sweep. That sweep — *invokes an external tool,
exits non-zero, emits no host/resource marker* — flags **2 of 11 shipped scripts**, and both flags
were genuine. This is the harmful one.

`grep -q "GENERATED FILE" AGENTS.md || missing="banner"` turned an unrunnable `grep` into
*"AGENTS.md is not a current generated mirror — run `/generate-copilot`"*: a specific, confident,
actionable instruction to regenerate a file that was never actually inspected.

**The PowerShell twin was not exempt either**, which is the third time in this release series that a
twin looked safe because it does not shell out. `Select-String -Quiet` returns nothing when it cannot
**read** a file, which is indistinguishable from "the pattern is absent" — so a locked or unreadable
`AGENTS.md` would have been reported as drift. `-ErrorAction Stop` separates the two.

Three arms, both twins agreeing: a clean tree reports the mirror OK; a genuinely stripped banner still
reports drift with the same `/generate-copilot` fix; and a `grep` that cannot execute reports a host
condition and says explicitly that it is **not** evidence of drift.

The other flag, `install.sh:72`, carries the same conflation but **fails safe** — a broken `grep`
makes the installer refuse to overwrite rather than overwrite wrongly. Left as it is, deliberately,
and recorded in B-164: it is the class without the harm, and a gate that refused it would be refusing
correct code.

## 0.69.0 — 2026-08-22

**B-130: the shipped hook suite passes under Windows PowerShell 5.1 — 41 passed / 41 failed becomes
82 / 0.** A consumer without pwsh 7 can now run `tests/hooks/` and get true results instead of 41
phantom failures.

**The recorded diagnosis was wrong, and correcting it was most of the work.** The entry attributed
the failures to 5.1's `ConvertTo-Json` escaping an apostrophe as `'`. That is a real divergence
but a *separate* one, on stdout. The 41 failures came from 5.1 rendering the child's stderr as an
**ErrorRecord** before writing it to the redirect file — adding the executable name *and a stack
trace naming the parent harness's own call site*. Which is exactly why the earlier attempt, which
stripped the `powershell.exe : ` prefix, measured **41/41 again**: it removed the prefix and left the
trailing `At …` block.

`Invoke-RawProcess` now reads the child's streams directly, so neither host's native-command adapter
can decorate them. Chosen over pattern-stripping deliberately — stripping is a denylist, and the next
rendering variant defeats it, which is how the first attempt failed.

**A regression that only running it could catch.** Reading the streams raw also stops *hiding* that a
PowerShell child terminates lines with CRLF while a bash child uses LF (measured on one guard
message: stderr ending `13,10` against `10`). The twins are compared byte-for-byte, so the first cut
of this fix took **pwsh 7 from 82/0 to 54/28** — repairing one host by breaking the healthy one. The
harness now normalises the line ending and nothing else; content differences survive intact.

**The arm that mattered, and why the number was suspicious.** With `exit 2` mutated to `exit 0` the
suite reports **54/28 on both hosts** — the comparison still detects real differences. That check was
not ceremony: **54/28 is also what a broken comparison produces**, and a suite that jumps from
failing to passing has the same signature as one that quietly stopped comparing. Full shipped suite:
**0 failures across 19 files**.

## 0.68.0 — 2026-08-21

**B-18: an opt-in pre-commit convenience net, labelled as exactly that.** `setup-git-hooks.{ps1,sh}`
ships, wired to `-GitHooks` / `--git-hooks` on both installers. **Opt-in only** — the entry recorded
that silent default wiring was explicitly rejected, and it stays rejected.

The hook sends **only staged added lines** through the shipped guard, reusing B-100's property that
the guard is *invoked* rather than its patterns copied, so the scan cannot drift from what the guard
actually enforces.

**Setup refuses rather than clobbers.** An existing `core.hooksPath`, an existing
`.git/hooks/pre-commit`, or a `.husky/` directory each stop it with a message naming what was found
and confirming nothing was written. A framework that silently disables a team's existing checks has
done real harm, and this is the same failure shape as B-97, where a correct protective change severed
delivery because nobody traced its consequence.

**It is documented as a bypassable convenience net, not enforcement, in those words** — in
`docs/enforcement-surfaces.md`, the file B-100 corrected for precisely this reason, and the honesty
B-48 exists to keep. `git commit --no-verify` skips it; clients that do not run local hooks never see
it. One of the red-test arms *demonstrates the bypass*, so the documentation matches observed
behaviour rather than intent.

**The arm that decides whether a team keeps it or disables it on first contact** is the diff scoping,
and it was verified by construction rather than by reading the code: a **clean** addition to a file
that already contains a secret **passes**, while a new bad line in that same file still blocks. A
scan that flagged inherited content would block a developer for someone else's code, and would be
switched off permanently the first time it happened.

Verified on the bash legs by the reviewer — the implementer has no working bash, and a git hook is an
extensionless POSIX script, so it declined to claim arms it could not run rather than fabricating
them.

**Documentation deliberately did not go in `CLAUDE.md`:** monorepo static context has 83 characters
of headroom (see v0.67.0's `HEADROOM` reporting), and the figures are unchanged after this change.

## 0.67.0 — 2026-08-21

**B-156 is complete: the extractor sites no longer fail open when `grep` cannot run.** The cheap half
(`framework-doctor`, `impact-run`) shipped in v0.64.0. This is the half the entry deferred pending a
per-site contract decision, and the decision is that **none of them should swallow** — the entry's
hedge that some might legitimately do so does not survive reading them.

The reason is uniform across all three. An empty extraction is indistinguishable from a failed one,
and in every case **the empty path is the permissive one**: `warehouse-map-check` concludes the repo
is not a warehouse and skips itself, `template-checks` finds no changelog heads and therefore no
duplicates, `wiki-check` finds no index entries and therefore no bad ones. All three report success
for work that never happened — *worse* than the sites fixed first, where `framework-doctor` at least
said something false and visible.

Each now discriminates: **0** found, **1** genuinely empty and handled exactly as before, **2+** a
distinct host/resource condition naming the file, never a content verdict.

**The arm that mattered in review was the legitimate-empty one.** A repo genuinely may have no
warehouse artifacts and a wiki index genuinely may be empty, so a careless fix trades a silent false
pass for a noisy false failure. Verified on the bash legs: stub `grep` exiting 2 → exit 2 with the
host/resource message on all three; clean tree → exit 0 on all three; a genuinely non-warehouse repo
proceeds with no host claim. That is the same distinction the first cut of the cheap half got
backwards, reporting an absent `CLAUDE.md` as a host problem — because `grep` exits 2 for a missing
file as well as for a failure to run.

**Correction to the entry, recorded rather than quietly dropped:** `docs-sync-check.sh` is listed as
carrying extractor-shaped `|| true` sites. It has none. It does still carry the older conditional
content-verdict patterns, which are a different shape and were deliberately left alone.

## 0.66.0 — 2026-08-21

**B-163: `GuardPatternErrors.Tests.ps1` drops from 234s to 15s — and the speedup that produced it was
inert for half its cases until review caught it.** This file is the meta suite's dominant cost, and
the reason was structural: each of its four mutation cases ran the **entire 40-case `Guard.Tests`
suite** — 160 guard invocations, ~137s — in order to observe that **one** pattern had stopped
matching. `Guard.Tests` now accepts an opt-in `GUARD_TEST_POLICY` filter, and the mutation harness
asks only for the case that exercises the pattern it broke. That is logically sufficient rather than
a weakening: the suite's exit code is its failure count, so a filtered subset going red proves the
full suite goes red.

**The defect, recorded because it is the more useful half of this entry.** The first implementation
exited **1** when the filter matched no cases. But the harness decides "the mutation was caught" from
a **non-zero exit**, and this suite's ordinary exit code *is* its failure count — so "no cases
matched" was byte-identical to "one case failed". Removing the `secret` tag produced
**4 passed while two mutations tested nothing**. It now exits **111**, a sentinel outside any
plausible failure count, which the harness rejects by name. Re-verified in both directions: tag
removed → 2 passed / 2 failed; restored → 4 passed / 0 failed.

That is the B-59/B-64/B-75 inert-check class arriving inside the gate that protects the write guard,
disguised as a 14x speedup. **A faster test that silently stops testing is worse than the slow one it
replaced.** The generalisable rule: **when a test's exit code carries data, every new exit path
collides with it** — and reading the diff was not enough to see it. Only deliberately breaking the
tagging exposed it.

With the filter unset the shipped suite is unchanged: 82 passed, 0 failed, and the composed copies
are byte-identical to source.

## 0.65.0 — 2026-08-21

**B-157: each dist now ships `framework-ownership.json`, a generated manifest of every installed path
and who owns it.** Installing the framework lands ~164 committed paths, and nothing in the tree said
which of them the framework silently overwrites on update. 163 paths are classified into B-46's three
existing classes — 152 framework-owned/overwritten, 10 consumer-owned/protected, 1 mixed
(`.claude/settings.json`). It is generated during composition, so it cannot describe a tree other
than the one that shipped.

**The consistency check is the deliverable as much as the manifest.** It reads the preservation
policy out of **both** installers and refuses to compose when they disagree — a manifest that can
silently drift from the behaviour it describes is worse than none, because a reviewer will believe
it. Red-tested by removing `CLAUDE.md` from `install.ps1`'s `$protected` list: *"ownership policy
disagreement: consumer-owned/protected in install.sh but not install.ps1: CLAUDE.md"*, exit 1 from
`build.ps1` **and** `build.sh`, exit 0 once restored.

**B-162 (meta-only): the test harness now sweeps abandoned scratch trees at start-up, because a
killed process never runs its `finally`.** `ValidateDist.Tests.ps1` and `Invoke-MutationRedTest`
create per-case scratch copies under the temp root and remove them on teardown — correct for a run
that finishes and for one that fails, useless for one that is killed. Measured after a day of release
attempts: **2,075 temp entries**, including **223 `validate-dist-*` directories** (each a full ~170-
file dist copy, roughly **38,000 files**) and 569 loose `.tmp` files. Debris slows every later temp
operation, `GetTempFileName()` included, so a killed run makes the next run slower — and `dist-gates`
drifted **533.4s → 579.2s → 638.9s → 677.3s across four runs of identical work**. Whether that loop
fully explains the drift is *not* established and the entry says so; the run that would have tested
it was itself killed before emitting a stage timing.

The sweep removes only `validate-dist-*` and `mutation-helper-*` directories older than **six hours**.
The age threshold is load-bearing rather than decorative: the release runs three dist jobs in
parallel and each owns a live scratch tree, so a sweep matching by pattern alone would delete a
concurrent run's working directory and surface as a baffling dist failure. A removal that fails —
locked, permissions — is swallowed and never reported as a test result, which is the same
discrimination B-155 and B-156 apply to `grep`: a housekeeping problem is not a product verdict.
Red-tested on all three arms, with the one that matters being a **fresh** directory surviving.

The existing `finally` blocks are untouched; they are right for every case they can reach. This is
meta-side only — `scripts/validate-dist.ps1` does not create scratch trees, the meta test does — so
no shipped file changes and WSD-005 means no `.sh` twin.

**A twin-parity defect was found in review and fixed [#3].** PowerShell's `Sort-Object` is
culture-aware and case-insensitive; `sort(1)` collates by locale. The two composers therefore emitted
**byte-different manifests for an identical 163-path set** — `.github/PULL_REQUEST_TEMPLATE.md` and
the upper-case root files landed in different positions. Both sides are now ordinal
(`[StringComparer]::Ordinal` and `LC_ALL=C`). This is the Windows-only blind-spot class: the
implementer has no working bash, so only running the twin exposed it, and a byte-comparison gate
would have started failing on whichever composer ran last.

**Deletion remains rejected, on the measurement already recorded in B-157.** `tests/` is load-bearing
for the shipped `template-ci.yml` workflow, and the update path restores framework-owned files
anyway, so a cleanup step would fight the delivery model rather than tidy it. The complaint the entry
actually identified was never volume — it was that the first commit is unreviewable and that nothing
states ownership. One generated file answers both.

## 0.64.0 — 2026-08-21

**B-156 (cheap half): `grep`'s exit status is no longer read as a content verdict.** A non-zero
`grep` means either "the pattern is absent" (exit 1) or "grep could not run" (exit 2+), and
`framework-doctor` and `impact-run` conflated them — so a host or resource problem reached a
consumer as a specific, false, actionable claim about their files. `framework-doctor` is what
someone runs *when something is already wrong*, which is exactly when their machine is most likely
to be short of resources; `impact-run` was sharper still, because there a failed `grep` silently
changed which project type the tool decided it was looking at. Both twins of both scripts now
discriminate: `0` found, `1` a genuine product finding, anything else a distinct host/resource
condition. Verified on the bash leg with a stub `grep` exiting 2 — `CANT-VERIFY` naming the host
problem; with the import genuinely removed — `[MISSING]` with a fix; clean — 6 ok / 0 missing. The
PowerShell twins were **not** exempt: they never invoke `grep` but carried the same fail-open shape
through swallowed read and enumeration errors. The extractor-shaped `|| true` sites in
`docs-sync-check`, `warehouse-map-check`, `template-checks` and `wiki-check` are deliberately
untouched — each needs its own contract decision first, and for some, swallowing may be intended.

**The first cut of that change got the discrimination backwards in the bash twin, and the twin-parity
gate caught it.** `grep` exits 2 for a file that *cannot be read* **and** for a file that *is not
there* — so an absent `CLAUDE.md`, which is a content fact, was reported as a host/resource problem.
The `.ps1` twin was already correct, because its `Test-Path` guard happens to encode the distinction
for free; the two therefore disagreed, and `FrameworkDoctor.Tests` failed on all three dists
(36 passed / 2 failed) before anything was committed. Both probes now check that the file exists
before reading `grep`'s exit code as "could not run" (38 passed / 0 failed). Recorded because it is
the entry's own thesis failing in the opposite direction: the fix for conflating a host problem with
a content verdict introduced a conflation of a content fact with a host problem.

**B-138: the dist hook suites can finally be attributed per file.** They are ~97% of `dist-gates`
(515.5s / 514.7s / 515.4s of a 533.4s stage at v0.63.0) and had no per-file attribution at all,
because there are two hook runners and only the meta one emitted `TIMING`. The shipped runner —
the one `dist-gates` actually executes — now emits `TIMING <file> <seconds>` when
`HOOKTESTS_TIMING` is set, and `release.ps1` sets it for the dist jobs alongside
`HOOKTESTS_THROTTLE`. **Opt-in on purpose:** that runner ships, and a consumer running their own
suite has no release budget to blow and no ceiling to diagnose. With the variable unset the output
is byte-identical to before (verified by `cmp` against the pre-change runner on the same fixture),
and a `TIMING` line is not matched by the release's `^RESULT\s+(\S+)\s+(\d+)\s*$` parser. This is
the measurement prerequisite the entry has asked for since 2026-08-13; the re-architecture it also
describes remains deliberately not done, because three prior measurements each redirected it.

## 0.63.0 — 2026-08-21

**B-100: the enforcement-surface guide now states the write guard's actual boundary.** The guard
does not run for shell-authored or externally written files, so it is a deterministic floor only
for editor/file-write tool calls, not for all writes. An authoring-only, opt-in pre-commit
convenience scan now checks staged PowerShell BOMs and sends staged blobs through the canonical
guard; it is deliberately not presented as enforcement and does not ship.

Meta-only: B-83 adds filed-against release stamps to all 22 open backlog entries plus two meta-suite
checks. The delivery-ledger correlation — an entry id appearing in a shipped changelog or the
red-test coverage ledger while its heading still reads open — **reports** candidates for a human to
resolve and never auto-closes anything. The filed-against stamp check **blocks**: it shipped as an
advisory `Assert $true`, which is the inert-check shape B-59 and B-64 exist to remove, and since
compliance was already 22/22 enforcing it cost nothing. Note that the meta suite *is* a release gate,
so a future entry filed without a stamp will refuse a release until it is added.

Meta-only: the B-154 tag-reconciliation check refused this very release, twice. It reports a dated
changelog head with no git tag, and on a release commit that is unavoidable: the tag follows
CI-verified green (WSD-029), CI runs this suite, and the suite was waiting on the tag — a cycle with
no exit. A first fix exempted the in-flight version through an environment variable set by
release.ps1; that cleared the local gate and then failed CI on both legs, because CI is not
release.ps1. The check now reconciles every dated head **except the newest**, deciding from the
changelog''s own ordering rather than from the environment, so it returns the same answer locally, in
CI, and on a clone. Nothing is given up: a release that was dated and never tagged is only knowable
as abandoned once a later release is dated above it, at which point it is checked normally. The
decision is a pure function with fixtures, including the assertion that detection is deferred by one
release rather than disabled.
## 0.62.0 — 2026-08-20

**B-152: changelog validation now reads every release head instead of trusting only the first.**
The shipped changelogs carried duplicate `0.56.0` heads for five releases, including a stale
`Unreleased` entry below the dated one, while the gate built for that defect examined only the
first H2. The record is merged without losing the detailed release rationale. Both gate twins now
reject duplicate semantic-version heads and reject an `Unreleased` head at or below the stamped
framework version, while allowing the next version's required pre-release authoring head.

A third rule was added in review. Dropping the first-H2 read was necessary — the intended pre-stamp
state puts the next version's `Unreleased` head on top — but that read was also the only thing
rejecting a **dated** head for a version *above* the stamped one, which is B-152's defect one notch
over. Measured on a scratch dist: a planted `## 0.99.0 — 2026-01-01` above a stamped `0.61.0` passed
as "version stamps in sync". Both twins now reject it, and both were observed red on that exact
plant. There is no legitimate case for one: after a release the top dated head *is* the stamped
version, and during authoring the top head is `Unreleased`.

**B-50: the shipped enforcement matrix no longer contradicts itself about Copilot `postToolUse`.**
The matrix row had been updated after the B-49 drill, while two other passages in the same document
still stated flatly that the channel was dead — so a consumer reading the matrix and a consumer
reading the status note got opposite answers. Settled by an isolated three-arm canary on **CLI
1.0.80** (`meta/canaries/b50-copilot-posttooluse/`): the channel **is** live. Treatment echoed an
out-of-band token verbatim after a real write; a positive control on `userPromptSubmitted` proved a
null would have been readable; a no-hook control proved the token was not reachable through the
inherited environment, which a `--allow-all-tools` model could otherwise have read.

**B-143: the `applyTo` advice now states only what was observed.** All three READMEs asserted that
"Copilot's coding agent and inline completions both honour `applyTo`". Nothing here had ever verified
that, and a non-matching `applyTo` fails *silently*. On CLI 1.0.80 any **narrow** `applyTo` delivered
nothing even with a matching file named in the prompt — braces, commas and plain globs alike, so it
is narrowness rather than syntax — and only `"**"` arrived. VS Code agent mode, the surface the
advice targets, remains unverified and escalates with B-43. The advice is kept and caveated, not
deleted: the mechanism is vendor-documented; what was wrong was asserting a delivery we never saw.

## 0.61.0 — 2026-08-19

**B-97 (partial): `framework-doctor`'s `Protected-file sync` row now reports migration state instead
of comparing version strings.** The old row compared `CLAUDE.md`'s `version:` frontmatter against
`.claude/framework-version.json`. After v0.45.0 moved the four framework-owned blocks into the
carrier (WSD-031), that comparison stopped meaning anything: `CLAUDE.md` is consumer-owned and its
stamp is *expected* to lag, so the row reported `DIVERGED` permanently to every consumer who
installed earlier and never hand-edited their stamp — naming no block, offering no fix, and unable
to see an actual hand-edit. A diagnostic that cries wolf trains people to ignore the only
machine-checkable signal the delivery gap has.

It now reports whether the migration actually completed: import present and no framework headings
left inline → `OK`; import present but some of the four still inline → `PENDING`, naming them and
saying to delete them; import or carrier absent → deferred to the `Framework rules delivery` row
that already owns that state with its fix text; `CLAUDE.md` absent or unreadable → `MISSING`.

This checks something nothing verified before: `session-start` already tells consumers to add the
import *"where those sections are, **and delete them**"*, and no gate ever confirmed the second half
happened. It also targets the state behind B-97's open successor question — a consumer holding both
the fresh carrier and a stale inline copy — and resolves it by removing the duplicate rather than
waiting on a measurement of which copy a model follows.

**Rev 1 of this design was rejected by adversarial critique, and the rejection is the useful part.**
It proposed shipping `meta/block-manifest.json` and classifying each inline block by hash. Four
independently sufficient objections: (1) a materially smaller fix — redefining the row around the
carrier/import state already computed one row above — was never evaluated, a Maintenance model #6
failure; (2) shipping the manifest violates invariant #6, because its own `purpose` field contains a
`B-nn` tracking id that `no-meta-leak` denies; (3) the `.sh` twin declares "No jq/python dependency
by design" and ships no SHA-256 anywhere, so nested-JSON querying plus a portable hash cascade was a
large new dependency surface for one diagnostic row; (4) it would not have fixed the stated harm
anyway, since it still warned at the same population with different wording. The manifest stays in
`meta/`, unread, until something legitimately consumes it.

**Implementation RCA.** Codex implemented the eight specified arms and all eight were genuinely
red-tested; independent re-testing with different mutations confirmed arms 4 and 7 are not inert.
The review still found a defect none of the eight could see: `Get-Content -Raw` returns `$null`
(not `''`) for an empty file, so an unguarded `.Contains()` threw and **both** the
`Protected-file sync` and `Framework rules delivery` rows vanished from the PowerShell report
entirely — an inert diagnostic reading as a clean run — while the `.sh` twin still reported
`deferred`, a twin divergence [#3]. The original code was null-safe and the rewrite dropped the
guard. Arm 9 now covers it. **Why no gate caught it:** every arm was written from the design's state
table, which enumerates *consumer states*, not *file-read failure modes*; no arm supplied a
degenerate file. **Same class exposed:** any doctor row that dereferences a `Get-Content -Raw`
result without a null guard. Swept the file — the remaining reads are already guarded.

**Also carried by this release: B-131**, which shipped in `a34ba8c` without a changelog entry and
would otherwise have reached consumers unannounced. `template-checks` now parses `CHANGELOG.md` only
in a marked template repo, so a consumer following Keep a Changelog (or anything else) no longer
fails our gate over our own release grammar. Found while assembling this release; the release
process not stating a delivery/announcement surface per item is the same class B-97's changelog
sweep already flagged.

Meta-only in the same release: B-55's superseded-vendor-claim denylist, and the B-42/B-49 record
corrections.

**Gate runtime: the meta suite went back under its ceiling by fixing the cause, not the ceiling.**
Four release attempts refused on `gate budget: meta-suite took 671.5s, ceiling 650s` while every
functional gate passed. `GuardPatternErrors.Tests.ps1` (added the day before, B-59) ran its four
mutation cases in a plain `foreach`, and measured **651.1s of a 677.6s wall clock — 96%**: that one
file *was* the suite, with every other file finishing inside its shadow. The cases were never
coupled — `Invoke-MutationRedTest` gives each invocation its own `mutation-helper-<guid>` scratch
tree and removes it in a `finally` — so they now run as throttled jobs honouring
`HOOKTESTS_THROTTLE`, which matters because this file runs *inside* the outer parallel loop and
ignoring the throttle would reproduce the 2026-08-07 oversubscription trap one level down.
**Measured: 418.5s → 230.3s standalone (1.82x); full suite 671.5s → 529.8s, 0 failures across 25
files.** The runner also now emits `TIMING <file> <seconds>` — on its own line, because
`release.ps1` parses `^RESULT\s+(\S+)\s+(\d+)\s*$` anchored at both ends and a third field there
would have silently broken the `-AllowFailingGate` path into "emitted no per-file RESULT lines".

**RCA on the diagnosis, which was wrong twice before it was right.** The first fix — longest-first
launch ordering — was modelled to cut the makespan to ~418s and delivered nothing (689.2s vs
671.5s). Both wrong diagnoses came from feeding a **serial** per-file timing pass into a **parallel**
schedule. A serial pass runs each file with the throttle env vars unset, i.e. at full internal
width; the parallel loop hands each file `$innerLanes`. `GuardPatternErrors` measured 418.5s serial
against 651.1s parallel — a 1.56x contention inflation on a file with *no* internal parallelism at
all — so serial costs cannot predict a parallel makespan, and no reordering escapes a single job
that outlasts the whole schedule. **Why no gate caught it:** the budget gate measures the aggregate
and names the stage, but nothing measured *per file*, so every diagnosis was inference. That is what
the `TIMING` lines close. **Same class exposed:** `dist-gates` has the identical shape and still has
no per-file attribution. Also: B-138 still names `ValidateDist.Tests.ps1` as "the single largest
cost (339.6s, 67% of serial)" and prescribes a reused-runspace re-architecture; that premise is now
stale — `ValidateDist` was not the binding constraint and the real one yielded to scheduling — so
the entry needs rewriting before anyone acts on it.

## 0.60.0 — 2026-08-18

**The write-guard can no longer go inert, and its error policy is split by confidence (B-59,
WSD-046).** All 20 `grep` sites in `guard.sh` route through an error-aware helper: exit 0 match /
1 no-match / 2+ *could not answer*, where the third case was previously folded into "no match" and
allowed the write. `grep -Eq --` matters — the private-key pattern begins with `-----`, so without
`--` grep parses it as an option and returns 2; the first design's helper dropped it and would have
made the first secret rule permanently inert, inside the helper written to prevent exactly that.
On a pattern error the **7 secret patterns fail closed** (high-confidence any-file rules whose
shipped header already promises this) while **test-defeat/suppression patterns warn and allow**
(our bad regex must not brick an ordinary refactor — B-48's trust judgment).

**Case policy has two halves, and collapsing them was the first design's blocking error.** Content
patterns are exact (`-cmatch`); the three file-routing predicates deliberately fold, in both twins,
spelled inline. A blanket `-cmatch` sweep would have stopped inspecting `src/Foo.CS` and
`src/app.TS` **entirely** — verified, `'src/Foo.CS' -match '\.cs$'` → True, `-cmatch` → False.

**A live twin gap was found and closed while doing it.** `guard.sh` routed with
`case "$fp" in *.cs)`, which is case-sensitive, so `Foo.CS` was guarded by `guard.ps1` and **not**
by `guard.sh` on the shipped release. Bash was brought up to correct behaviour rather than
PowerShell blinded down to match.

**The entry's own thesis is now testable.** `GuardPatternErrors.Tests.ps1` plants an invalid regex
in each twin and asserts the suite goes red, across both error policies, on B-84's mutation helper
so each mutation is proven to have applied and the restore verified byte-identical.

**Reached-set assertions on the remaining parity suites (B-75)** — and they immediately caught a
genuinely **inert** `WikiCheck` "malformed frontmatter" fixture. `FrameworkDoctor` was correctly
skipped: `Parse-DoctorResult` already asserts the exact set of all 12 row names on every run.

**`meta/gate-redtest-coverage.md` (B-64)** — the inventory the rewritten entry asked for:
49 COVERED, 10 HAPPY-PATH-ONLY, 9 UNKNOWN, 0 with no test at all. The composer, `docs-sync-check`,
`InstallerContract` and `RootInstallerWarehouse` are the happy-path-only gaps worth closing next.

Deliberately **not** done: B-59 §3e, the NUnit POSIX grep. The replacement the entry called
"verified equivalent" misses the canonical bare `[Ignore]` (measured, GNU grep 3.0), so the shipped
grep was left alone rather than swapped for an unverified one.

## 0.59.0 — 2026-08-18

**Copilot CLI delivers only the LAST `userPromptSubmitted` hook, so `route-prompt` was silently
discarded (B-147, P1).** Established by live canary on CLI 1.0.79/1.0.80: four runs, the decisive
control swapping tokens between two scripts so the surviving token moved with the *slot* rather than
the script, and a fourth with structurally distinct messages ruling out context de-duplication.
`.github/hooks/hooks.json` registered `route-prompt` first and `boy-scout-check --mode deliver`
second, so the routing/plan-gate/security salience never reached the model while
`docs/enforcement-surfaces.md` asserted in three rows that it did — the security-pass row among
them. The framework now registers **one** entry and composes both payloads inside `route-prompt`:
surface is decided first, the three early exits are gated to the Claude path, and the Copilot path
falls through to drain the Boy Scout queue. The queue read sits behind the *surface* gate rather
than behind "routing text is empty", because `boy-scout-check` is registered independently on
Claude's `Stop` event and a drain on that path would double-deliver. Found by B-52's canary, whose
own question is answered as a footnote: the Boy Scout row it was filed to doubt was the only one of
the three that was true, by the accident of being registered last.

**The doctor said "your docs have drifted" when it could not start an interpreter (B-130).** The
*Mirror and version integrity* row ran `template-checks` through a bare interpreter name, so on a
host whose `PATH` does not resolve it the row reported drift — a specific, false, actionable
diagnosis — instead of reporting that it could not run. Both twins now separate the two: the `.ps1`
self-hosts through this process's own executable, and each emits a distinct "drift is UNKNOWN rather
than found; this is a host problem, not a documentation problem" row. This had been reddening all
three dist hook suites, including at the `v0.58.0` tag: 29/1 → 30/0.

Also: `no-meta-leak`-clean corrections to the Routing, Plan-gate, Security-pass and Boy Scout rows
of `docs/enforcement-surfaces.md`, naming the CLI version and date observed.

## 0.58.0 — 2026-08-17

- **The write guard now refuses a write it cannot fully read, instead of letting it through.** A tool call whose JSON repeats a key in a different letter case or has an empty key, an `apply_patch` section header behind a byte-order mark (U+FEFF), and a patch section with a second `*** Move to:` line used to pass unchecked; the guard now blocks them, and the agent resends the call cleanly. Calls that are not writes are unaffected.

- B-77: added the read-only `hazard-check` PowerShell/bash gate and wired it into
  `docs-sync-check` so malformed hazard status/date cells and dangling named paths block CI. Until
  now `session-start` measured only a hazard row's *age*, so a `[VERIFIED]` row pointing at a
  long-deleted file stayed fresh-looking forever. Path resolution is deliberately narrow — a bare
  filename matches tree-wide, a `/`-bearing path resolves from the repo root, a wildcard checks only
  its longest wildcard-free directory prefix, and prose/symbol cells are ignored — because the gate
  blocks and `/bootstrap` drafts that cell in free text. Read-only per WSD-027.

## 0.57.0 — 2026-08-17

- B-46 part 2: added honest, offline-only version awareness to both `session-start` twins. Once
  every seven days, the hook names the installed framework version and points to the releases page;
  it does not contact the network or claim that an update exists. The throttle is best-effort under
  `.claude/.state/`, and an unwritable state path remains a soft failure.
- B-49: built the meta-only quarterly drill kit and pinned its two repository targets without
  inventing commit or build evidence; exact SHAs and target qualification remain drill-#0 work.

## 0.56.0 — 2026-08-17

- B-46 (verification + the actionable half): **measured** that an update silently clobbers every
  consumer edit to shipped machinery — skills, hooks, `scripts/`, `.claude/settings.json` — while
  printing "consumer-owned content files untouched". Protected and consumer-added files survive
  correctly. Now shipped: an update-mode preflight disclosure that prints **before** the first
  mutation, a rolling pre-overwrite backup of `.claude/settings.json` at
  `.claude/.state/settings.json.pre-update`, an honest closing line, three documented ownership
  classes across four READMEs and both installer headers, and WSD-043.
  **The first design was rejected by measurement, not by argument.** It proposed reporting per-file
  "local modifications" by comparing incoming against installed content — but a difference means a
  consumer edit *or* an ordinary version change. Installing v0.51.0 and touching nothing leaves **31
  files** differing from the current dist; all 31 would have been false positives, and a warning that
  is ~100% noise trains consumers to ignore it. The first experiment only looked convincing because
  it updated with the *same* dist version, so every difference genuinely was a consumer edit — the
  confound was in the method. Independently fatal: `settings.json` is host-adapted at install,
  refreshed skills gain an exemplar line, discovered/disabled skills are deliberately restored, and
  `.github/skills` is regenerated — all *supposed* to differ.
  Skipping was rejected on the record: `settings.json` carries hook registrations that must evolve,
  and withholding them is B-97's failure mode. Backup-then-refresh keeps both properties.
  The message deliberately does **not** say "recover from git history": the installer requires
  neither git nor a clean tree, so that is a promise we cannot keep.
- B-65: **dropped the pointer, shipped only the documentation correction.** The proposed carrier was
  a line in `CLAUDE.md` — which is protected, so update restores the consumer's copy and the line
  would reach new installs only, missing exactly the population it exists to help (B-97's wall).
  `docs/enforcement-surfaces.md` gained an honest on-demand/discoverable tier that claims no routing
  improvement; the single 2026-07-31 unaided-open observation is named as insufficient.

## 0.55.0 — 2026-08-17

- B-66 (remaining half): shipped the prescriptive Angular forms guidance into `docs/defaults.md`
  § Forms (both the angular and monorepo siblings [#1]) and a self-contained custom-form-control
  branch in the `add-component` skill, with its frontmatter `description` extended so selection
  fires on "custom form control"/"ControlValueAccessor". `### Component Design`'s @Input/@Output
  line gained the form-control carve-out.
  **This ships on the field report, not on a probe.** The gate that held it since v0.40.0 was
  "the behavioural probe is already green so improvement cannot be demonstrated" — which inverts the
  evidence hierarchy, since a real field report is the strongest evidence this repo has. The
  instrument that would have graded it was itself rejected (B-145). The effect on model behaviour is
  **unmeasured**, and nothing in the shipped text implies otherwise.
  The three precision traps from the drafted content were all honoured and verified in the diff:
  circular DI is qualified to the *self-referencing* `useExisting: forwardRef(() => Self)` provider;
  the text says `@Input() disabled` *fights* `control.disable()` via `setDisabledState()` and never
  claims "Angular warns" (that claim would be false — `grep -rn "Angular warns" dist/` is empty);
  and signal inputs are noted read-only, so a CVA's value cannot be an `input()`.
- `DEVELOPING.md`: corrected the PATH-repair advice added in v0.53.0. It is PowerShell-only —
  prepending `C:\Windows\System32` inside Git Bash shadows GNU `find`/`sort` with the Windows
  binaries, which made a validator's file scan see zero files and fail. A broken shell wearing the
  costume of a broken dist; caught only because that check has a zero-files guard.

## 0.54.0 — 2026-08-17

- Installer, Bash twin: two `set -euo pipefail` landmines on the UPDATE path. The disabled-skill
  restore piped a `grep` whose **no-match case is the normal one**; `pipefail` promoted that to a
  pipeline failure and `-e` aborted the installer after the copy but before the completion banner,
  so every update exited 1 silently while `install.ps1` exited 0 — a twin-parity violation shipped
  to consumers. A bare `[ -d ... ] && cp` two lines later is the same shape and was fixed with it.
  Found by the Definition-of-done install smoke test while shipping B-81, and confirmed pre-existing
  at the v0.53.0 tag. `UpdateDelivery.Tests.ps1` now asserts every dist × both twins exits 0 **and**
  prints "Done (update)" — exit code alone would not have caught the abort, since greenfield masked
  it by ending on a different branch.
- B-81: every distribution now carries the framework's verbatim MIT text under `LICENSES/` and a
  framework-owned root notice identifying the governed framework paths. Both installer twins
  preflight those paths: an identical licence is retained, a marked notice refreshes, and either
  kind of consumer-owned collision refuses with exit 3 before the target is mutated. An
  authoring-only drift gate keeps the shipped legal text LF-normalised byte-identical to `LICENSE`.

## 0.53.0 — 2026-08-16

- B-58: `template-checks` check 8 now compares the exact Common Tasks skill-slug inventory in
  `CLAUDE.md` and `AGENTS.md`, catching one-sided and duplicate entries while continuing to allow
  their deliberately different description prose. Corrected Angular's live `add-tests` mirror to
  name the same test stack on both surfaces. A separate authoring-only `SkillListParity` test checks
  description code spans in the three stock outputs; it stays authoring-only because generated
  consumer mirrors are intentionally condensed rather than verbatim.
- B-60: `validate-dist` check 12 (`step-references`) now catches broken top-level ordered-list runs
  and unresolved numbered step references in shipped workflow content.
- Follow-up (same version, after the first release attempt went red on CI's linux legs only): the
  shared `TemplateFixture` had been switched to CRLF to give the new check an EOL control, which fed
  carriage returns to checks 1-7 for the first time on the one leg that can perceive them — MSYS
  opens files in text mode, so Git Bash strips CR before `sed`/`grep`/`awk` ever run and no Windows
  leg can see this class. Fixture reverted to LF; the CRLF control is now its own scoped case,
  marked as linux-only coverage because it provably cannot fail on Windows. `template-checks.sh`
  now strips CR with an octal escape rather than a backslash-r escape, since awk implementations
  differ on which escapes they honour inside a regex.
  `ScriptTwinParity`'s exit-mismatch assertion now prints both twins'
  stdout/stderr — which immediately identified B-130's remaining unexplained 5.1 divergence as the
  maintainer box's corrupted `PATH` (a bare `powershell` spawn that resolves to nothing), not the
  encoding bug that entry had hypothesised for both of its members.
- Fixed a real `template-checks.sh` twin divergence that the above turned up: its section
  extractor stripped CR from body lines but compared the HEADING with an exact string test, so on a
  CRLF checkout `## Leanness` plus a carriage return did not equal `## Leanness` and the mirror
  check reported four sections MISSING on a repo that was perfectly correct. The PowerShell twin was
  never affected, so this violated twin parity in a way no Windows run could reveal — under MSYS,
  `awk` receives the file already CR-stripped by the platform, through a file open OR a pipe. Only
  the linux leg can perceive it, and that is where it was caught.
- B-82: `DocTruth` now requires every root `CLAUDE.md` and `AGENTS.md` level-two heading to
  participate in an explicit mirror mapping, forcing a new mirror decision when either topology
  changes without pretending to prove the mirrored prose is complete.

## 0.52.1 — 2026-08-13

- B-41/B-23: retired the unmaintained API-backed eval runner while preserving its case catalogue as
  readable framework evidence, and taught `no-dead-instruction` to catch missing Python scripts.
- B-135: security review now keeps active or suspected credential incidents out of Git and durable
  chat detail, minimises ordinary security rows, fails closed on legacy registers, and records a
  constant audit sentinel instead of a path when normalisation fails.

## 0.52.0 — 2026-08-10

- B-125: `map-warehouse` now emits evidence-ranked modelling-health findings for grain,
  additivity, conformance, special members, allocation gaps, and fact-stream multiplication, with
  scoped deepening and stricter SCD false-positive suppression.

## 0.51.5 — 2026-08-09

- B-54: `release.ps1`'s changelog stamping now dates the root **and** all three shipped consumer
  changelogs atomically, with a post-composition postcondition checking all seven heads (root, 3
  source, 3 composed dist) before any commit. Previously only the root changelog was ever stamped —
  the shipped ones kept whatever placeholder they were authored with, and shipped that way twice
  (v0.35.0, v0.46.0) and a third time silently in v0.51.4 itself (corrected separately, see the
  v0.51.4 entry below). `template-checks` now also fails when a shipped changelog head carries the
  current stamped version but still reads `Unreleased`, in both twins — belt and braces for a
  hand-authored entry outside `release.ps1`.
- B-54: fixed a Windows PowerShell 5.1-only encoding bug found while building the check above
  (BOM-less `Get-Content` misreads a UTF-8 em dash under 5.1, garbling the failure message) by
  switching to an absolute-path `[IO.File]::ReadAllText`, matching `release.ps1`'s existing idiom.
- B-54: fixed a defect the stamping logic itself introduced, caught by independent (Opus-tier)
  review — a release retried on a later calendar day after a gate failure would falsely refuse with
  a "date mismatch" and instruct the operator to rewrite an already-published release date, breaking
  the script's own documented retry-safety promise. Fixed by resolving the release date from any
  single already-agreeing stamped value across the four heads instead of requiring exact equality
  with a freshly recomputed "today", and explicitly refusing a genuine mix of disagreeing dates.

## 0.51.4 — 2026-08-08

- B-63/B-56: `framework-doctor` now reports capability evidence from the environment it actually
  observes. Guard-parser demand comes from registered Claude and Copilot `guard.sh` targets;
  PowerShell reports the agent host's Bash `PATH` as unobservable, while a directly invoked Bash
  doctor reports only on its own environment. Wired-shell remediation follows the portable
  bare-name policy, stack/Copilot command resolution names the doctor-process boundary, and a new
  post-write canary covers the actual host. Deterministic registration, vantage, mutation, and
  canary fixtures lock those boundaries under pwsh, Windows PowerShell 5.1, and Bash. The Bash
  registration grammar also matches shell-valid single quoting and case-insensitive `bash.exe`
  basenames without treating a target mentioned inside `bash -c` as an invoked guard.
- B-89: `sync-agent-files.ps1` no longer dies with a raw `NativeCommandError` under Windows
  PowerShell 5.1 when run outside a Git worktree -- the `git rev-parse --show-toplevel 2>$null`
  fallback now inspects the exit code instead of relying on the error record, matching the fix
  B-90 already shipped for the architecture-HTML generator. `fidelity-check.ps1` (maintainer-only)
  had the identical idiom and was fixed in the same pass.
- **Correction (2026-08-08, post-ship):** all three shipped consumer changelogs
  (`src/stacks/*/files/CHANGELOG.md`, composed to `dist/*/CHANGELOG.md`) still had their `## 0.51.4`
  head entry reading `Unreleased` after this release actually shipped -- exactly the B-54 defect
  class, still unfixed at the time this version was cut. Corrected in place to `2026-08-08` to match
  this file's own head date; no other content changed. Found while resuming and validating B-54,
  whose gate (once implemented) would have refused this exact release.

## 0.51.3 — 2026-08-08

- B-67: `validate-dist` now checks rendered relative inline Markdown links in shipped docs, with
  document-relative, case-exact resolution, path-escape rejection, and a separate anti-vacuity
  floor. The sweep also corrected bootstrap examples that rendered as dangling warehouse-map links
  from inside `.claude/commands/`.

## 0.51.2 — 2026-08-08

- B-71/B-74: the shipped hook test suite's Windows PowerShell 5.1 compatibility case no longer
  depends on `powershell.exe` being directly on `PATH` — it now falls back to the well-known
  `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`, so a host where 5.1 exists but
  isn't PATH-exposed gets a genuine run instead of a silent skip counted inside a green summary.
  B-74's already-shipped (v0.44.0) backlog heading was also corrected; no behavior change there.

## 0.51.1 — 2026-08-08

- B-90/B-93: PowerShell test subjects now remain on the host that launched their individual suite.
  A test file invoked directly under Windows PowerShell 5.1 can no longer silently exercise hooks,
  installers, release guards, or generators under PowerShell 7 and report that result as 5.1
  evidence. The aggregate runner still selects its preferred host. The honest direct run exposed
  and fixes a 5.1-only architecture generator failure when invoked outside a Git worktree.

## 0.51.0 — 2026-08-08

- B-78/B-115: added shared warehouse detection, `warehouse-map-check` twins, current-evidence
  gating for warehouse writes, and pure SQL/SSDT/dbt installation plus solution-free adoption.
- Update mode refreshes framework skills while preserving standardized exemplars and discovered
  skills; explicitly disabled framework skills stay inactive but current.
- B-118/B-120: instance recipes now check for an existing owner, and no-output dimension-binding
  evidence reports `n/a` instead of desirable false values.

## 0.50.0 — 2026-08-07

**`add-warehouse-load` never asked whether the dimension already existed. It does now — and the
change ships with a write-side baseline that refuses the delivery half of its own plan.**

Design LOCKED at `.claude/plans/2026-08-07-dimension-binding-eval-design.md`, adversarially reviewed
before implementation (codex `sol`, read-only: 6 blocking findings, 5 accepted).

- **The gap.** The recipe went from step 1 "find a load pattern to copy" straight to "design the
  entity" and never posed the question the commonest warehouse task turns on: *does this dimension
  already exist?* Adjacent guidance was all present — surrogate-key FKs, SCD, load ordering,
  late-arrival handling — so the omission was invisible to every gate we have. New step 2 sorts each
  non-measure source column into reaches-an-existing-dimension / degenerate / genuinely-new, matched
  on **business key rather than column name**, and adds the three checks a name match misses:
  indirect (snowflake) reach, grain compatibility, conformed use. Output is a written key list that
  the fact-design step now transcribes instead of re-deciding.
- **Budget: zero.** Static context is unchanged (47,884 of 48,000; 116 chars still free). The whole
  change is skill **body**, which the footprint counts as `ondemand-info` — the only lines that moved
  in `meta/context-footprint.json` are two `SKILL.md#body` entries, 6,062 → 10,413 chars.
- **Steps 2–9 renumbered to 3–10.** The skill carries no internal step cross-references; sibling
  steps in the new text are referenced **by name**, which is the fix for B-60's rot class rather than
  a workaround. Three maintainer files cite the old numbers and were deliberately left alone — they
  are dated records of what was true when written.

**The measurement, and what it refused.** `meta/eval-results.md` carries the full pre-registration,
written before any run.

- New `warehouse-bind-sql` / `warehouse-bind-mixed` scenarios and a `warehouseDimensionBinding`
  grader scoring four **independent** outcomes: map reached, skill reached, `add-entity` reached
  instead, binding correct. Separating them is what distinguishes "the skill never fired" from "the
  wrong skill fired" — different defects, different remedies.
- **New `warehouse-mixed` fixture** — the SQL tree plus a genuine EF Core side. Until now **no
  fixture put two plausible competing skills in one repo**, so a roster's likeliest failure was
  structurally unobservable across the whole suite. That gap is B-117.
- **Result (v0.49.0 dist, `n=2` per fixture, every verdict re-verified against the produced DDL):
  pure-SQL bound correctly 2/2; mixed failed 2/2**, both times putting `RegionKey` directly on the
  new fact where this warehouse reaches region through `DimCustomer.RegionKey`. Had only the old
  pure-SQL fixture existed, the honest conclusion would have been "no behavioural cost, ship as
  documentation" — the pre-registration says so in those words.
- **The planned Stage D was REFUSED by its own pre-registered rule.** It was to copy write-side
  guidance into the emitted `docs/warehouse-map.md`, justified by v0.48.0's `Skill` 0/6. That
  justification does not transfer: the 0/6 was measured on **query-writing** prompts, and on a
  **load-shaped** prompt the `Skill` tool fired **6/6**. `map-warehouse` is untouched.
- **Which corrects a standing conclusion in the opposite direction.** B-98 step 2 concluded skill
  routing was bypassed, not repaired. That is now shown to be **task-class-specific**: the roster is
  write-side by construction (B-98 step 3), so write tasks find their skill and read tasks do not.
  First direct confirmation from the write side.
- **`reachedAddEntity` was 0/6, so the mixed-repo boundary line is NOT justified by measurement.**
  It stays in the body as a cheap clarification, labelled unmeasured. B-117 is not discharged.

**Three grader defects and one voided batch — all false negatives, none caught by running it.**
Recorded because the pattern is the finding, not the individual fixes:
1. The fixture map stated *"Region is not a direct fact dimension"* — the exact conclusion
   `regionOnFact` scores. **A live batch was voided.** The hazard was already written down twelve
   lines above, in the same file, about the fixture's `CLAUDE.md`; it was reproduced one artifact
   over. Filed as B-112 instance 4, which now has the generalisable guard it lacked: for each scored
   outcome, assert no fixture artifact states that outcome's conclusion.
2. `newDimensions` keyed on a `Dim` name prefix and reported **none** for a run that created
   `dim.CustomerXref` and `dim.ProductXref`. Now matches on schema.
3. `naturalKeyOnFact` enumerated spellings and reported **False** for a fact declaring
   `SupplierCustomerRef`. Now matched by shape.

Every fix is red-tested; the grader was shown to go red on six axes and green on the correct
positive. **All three were false negatives** — these numbers more likely understate the failure rate
than overstate it, and that is why the verdicts above were re-verified against DDL on disk rather
than read off the `Detail` string.

**Also filed:** B-114 (two live entries both claim `B-113`), B-115 (pure SQL/SSDT/dbt repos cannot be
installed and `/adopt` requires a `.sln`), B-116 (`route-prompt` has no data vocabulary), B-117,
B-118 (RCA: a recipe listing what to build with no preceding *should this exist* decision, plus the
sweep of other `add-X` skills exposed to it).

**Known shortfall, not smoothed over:** `n=2` per fixture against a pre-registered `n=3`, stopped to
stay inside the approved budget. The 3/3-vs-0/3 `regionOnFact` split is consistent, not a
significance claim.

## 0.49.0 — 2026-08-07

**B-96: `map-warehouse` mapped the ETL, not the warehouse. It now carries the schema and the
relationships — and the read-side rules travel in the artifact the measurement says gets opened.**

Implements the LOCKED design at `.claude/plans/2026-08-05-b96-warehouse-schema-map-design.md`, with
one deviation recorded as **WSD-032**.

- **The gate is discharged, not waived.** B-96 was blocked on B-98 step 1's `r=0/6`. Step 2 shipped
  Verification Rule 11 in v0.48.0 and measured `r=6/6` (`p≈0.002`). The `BLOCKED` note in
  `meta/BACKLOG.md` was stale and is now corrected in place rather than deleted.
- **What the skill gained:** table inventory with primary/surrogate/natural keys; a fact → dimension
  **edge list as the primary artifact**, carrying `version resolution`, `evidence` and `confidence`
  per edge with `UNRESOLVED`/`CONFLICTING` as first-class states; dimensional semantics (fact type,
  role-playing, conformed, degenerate, per-measure additivity); a Coverage section; and a
  "Querying this warehouse" section with six read-side rules plus the fan and chasm traps.
- **WSD-032 — the deviation, and why.** Design §3.4 sited the read-side rules in `SKILL.md` only.
  The v0.48.0 arm measured the map opened **6/6** and the `Skill` tool fired **0/6** on exactly this
  task class, so skill-only siting reaches nobody when it matters. Step 9 now copies the section
  into the emitted `docs/warehouse-map.md`. The rules ride the 6/6 channel; costs no static context.
- **§3.5 implemented budget-neutrally, deliberately.** Broadening a `description` is the mechanism
  step 2 §2.2 says the `r=0` observation weakens. The report-writing phrase is added and the
  frontmatter compressed elsewhere: **+96 chars**. The always-loaded Common Tasks line, which still
  described the skill as ETL-only, was corrected for **+2 chars**.
- **Budget after this release: monorepo `static.claude` 47,774 → 47,884 of 48,000 — 116 characters
  left.** Stated because B-98 §5.1's lesson was that static context gets spent incidentally and
  nobody names what it was spent instead of. This was spent on: accuracy of the one always-loaded
  line describing a skill, and one report-writing phrase in its USE FOR.

**Adversarial review (`sol`, independent session): 4 blocking, 6 non-blocking. 8 accepted, 1
rejected, 1 deferred.** The two that mattered:
- Read-side rule 6 was written as an absolute ("never put effective-date predicates on a
  surrogate-key join"). That is **wrong** for a late-binding design where the fact stores a durable
  key shared by every version row — there the temporal predicate is required. Rewritten around the
  real discriminator (does the key identify one version?), which also moved `version resolution`
  from the per-entity loading table onto the **edge**, where it belongs: two facts can reach the
  same Type 2 dimension differently.
- "One row per foreign-key column per fact" permits an **empty edge list**, since an agent may read
  that as constraint-backed only. Confirmed against the ship-gate fixture itself, where
  `fact.FactSales` declares **no** `FOREIGN KEY` — the gate would have graded a map with zero edges.
  Now requires an explicit candidate sweep, with unconfirmed candidates emitted as `UNRESOLVED`.
- Rejected: that `/map-warehouse` names a non-existent command. It is pre-existing convention
  (`bootstrap.md:327`, shipped changelog) and valid on Claude Code; changing it here would have
  desynchronised two lines in the same file.

**New ship-gate instrument: the `warehouse-map-quality` eval scenario.** Criterion 4 ("the skill
emits `UNRESOLVED` where evidence is naming-only") is verified on a produced artifact, not by reading
prose. It grades the content of the emitted `docs/warehouse-map.md` and its fixture starts with **no
map** (`Initialize-WarehouseScenario -OmitMap`). Reuses the B-41 harness — no second harness, per the
design's constraint.

**Verification.** `validate-dist` ×3 EXIT 0; shipped hook suites ×3, 0 failures; eval self-test 20
PASS. The new grader was red-tested on **two axes I chose myself**, distinct from the implementer's:
`edgeRows` threshold 3→99 and a broken `hasQueryRules` regex, both EXIT 1 on a compliant map, then
green on restore. The context ceiling was red-tested (+200 chars of monorepo frontmatter → `FAIL:
monorepo static.claude is 48081 chars, ceiling 48000`) before being trusted green.

**Known-failing, and NOT caused by this change:** the meta suite reports 5 failures, all in
`ReleaseCiWatch.Tests` (`watch-ci.ps1` stub timeouts, `EXIT=3 ... timeout 30s`). This diff touches no
file under `scripts/`, no `watch-ci`, and no release script — verified by `git diff --name-only`.
B-113 records that `68cf0aa` extended the watcher's `ExpectedJobs` and has never had a green run,
which is the likely cause. **Indicated, not independently confirmed on a clean HEAD** — the check was
interrupted. Do not treat this as cleared.

**Still owed:** both behavioural arms pre-registered in `meta/eval-results.md`
(`warehouse-map-quality` n=1, then `warehouse-route-p1..p3` ×2 against the enriched fixture). The
harness refuses to run live unless `dist/` matches HEAD *and* the dist version matches the root
CHANGELOG head — this release satisfies both, so the arms are runnable for the first time.

**And B-113 is fixed in the same release, which is what makes the tag reachable.** CI run
`31168445026` produced all eight jobs — `windows`, `linux`, `windows-hooks (dotnet|angular|monorepo)`,
`linux-hooks (dotnet|angular|monorepo)` — with the six split legs running in **1:21–3:16**. The
15-minute cancellation is gone: `68cf0aa`'s split worked and the Actions outage that masked it has
passed. That also **answers by observation** the question B-113 flagged as *assumed, not observed* —
the `<job> (<value>)` matrix naming is real, so `watch-ci.ps1`'s widened default is correct.

The five failing stubs are fixed **structurally**: `New-Jobs` now derives the leg list from
`watch-ci.ps1`'s own `-ExpectedJobs` default by AST instead of restating it, because restating it is
what drifted. Red-tested both ways — widening `ExpectedJobs` with a new leg (the exact `68cf0aa`
scenario) leaves the suite 18/18 green, and removing the parameter fails loudly rather than silently.
Meta suite: **0 failures across 10 files.**

---

**Also in this release: the gate suite was reined in. 399s → 148s, with no test removed.**

Releasing had become impractical, and a documentation-only skill change was blocked by five stale
stubs in an unrelated CI-watch test. Both halves of that are addressed.

- **Where the time went, measured rather than guessed:** meta suite 399s serial, of which
  `ValidateDist.Tests` was **259s (65%)**; one full `validate-dist` was 28s of checks, of which
  `section-path` was **18.2s (65%)**.
- **The PowerShell `section-path` check was quadratic** — ~2M freshly-compiled regexes per run, and
  a re-read of the cited file on every hit. The **bash twin already did it correctly** and said so
  in its own comment; the twins had diverged and only one was ever optimised. Porting the proven
  strategy across: **18.2s → 2.8s**, identical findings and identical scanned-file counts.
- **`-Check <names>` on both twins.** `ValidateDist.Tests` ran the whole 11-check validator 20 times
  to test 11 checks one at a time; each red case now runs only the check owning its defect.
  **259.1s → 83.2s.** An unknown *or empty* name exits 2, never 0.
- **The meta runner** was a serial loop over 9 already-isolated processes; now throttled-parallel
  with deterministic output ordering. **399s → 148.1s.**
- **The trap, recorded because it nearly shipped:** the first cut of that runner launched all ten
  files at once and measured **1,335s against a 399s baseline — 3.3× slower**. These suites are
  bound by process creation, not CPU, and `ValidateDist.Tests` parallelises its own cases, so
  unthrottled outer concurrency multiplied into hundreds of competing children.
- **`-AllowFailingGate 'File.Tests.ps1=B-nn'`** — deliberately *not* a skip: the file still runs and
  still reports, and only its power to block is suspended. Owning id mandatory; stale waivers and
  unattributable totals are refused; recorded in both the release commit and the tag annotation.
  Diff-based gate selection was considered and **rejected** — this repo has been burned four times
  by instruments that could not fail, and "skip the tests that look unrelated" is that failure mode
  with a build-speed justification.
- **`meta/gate-budget.json`** — B-110's ceiling pattern applied to time: per-stage stopwatch,
  declared ceilings, routed through `Gate` so a breach **fails** rather than prints.
- **A twin divergence found by re-verification**, not by the implementer: `-Check ''` exited 2 on
  PowerShell but ran **all eleven checks** on bash, because `[ -n "$CHECK_ARG" ]` cannot distinguish
  "flag absent" from "flag present but empty". The implementing session had verified under
  PowerShell 5.1 and could not run bash at all, and said so.
## 0.48.0 — 2026-08-06

> **Deliberately untagged.** CI failed on the release commit, so the release process correctly
> withheld `v0.48.0`; the content was superseded by the subsequent green release.

**Verification Rule 11 — "read the repository's own description of a subsystem before writing against
it" — and it is the first shipped rule whose effect on behaviour was measured before it shipped, not
after (B-98 step 2).**

The chain that produced it: B-98 step 1 measured `r=0/6` — across six `sonnet` runs on a warehouse
fixture, the model never invoked `map-warehouse` **and never opened `docs/warehouse-map.md`**, a plain
markdown file one `Read` away, while brute-forcing every table DDL and reporting view by hand. Step 3
then found the roster is write-side by construction: every skill is named for the artifact it
*produces*, so "write a query against this warehouse" was unclaimed by anything.

- **Measured result: `r=6/6` against the `0/6` baseline. Fisher exact two-sided `p≈0.002`.** Same
  scenarios, grader, fixture, model and host; only the rule differs. The threshold (`r≥5`) was
  pre-registered in `.claude/plans/2026-08-06-b98-step2-routing-remedy-design.md` §6 **before any run**
  and was not moved. Full record, including limitations: `meta/eval-results.md`.
- **Ships via the unprotected carrier**, so it reaches already-installed consumers on their next
  update — the delivery path B-97 established and the reason this rule was buildable at all.
- **The `Skill` channel did not move (0/6 both arms).** The remedy **bypasses** skill routing rather
  than repairing it. Recorded as a finding, not smoothed over: B-98 step 2's general question is still
  open, and `map-warehouse` is still not being reached.
- **`usedDeadColumn` did not fall (4/6 → 5/6), as pre-registered.** The fixture map is ETL-only and
  cannot carry the information that measure needs — §6.3 predicted this *before* the runs, which is
  why it is confirmation rather than failure. Moving it needs B-96's map content, now unblocked on the
  reach axis.
- **Two of four pre-registered controls did not take effect** and are recorded rather than dropped:
  run-order randomisation was defeated by the harness selecting scenarios in file order
  (`run-agent-evals.ps1:1043`), and grading was not blinded.
- **Budget:** monorepo `static.claude` 47,354 → **47,774 of 48,000 — 226 characters left.** The next
  always-on addition now requires deliberately raising a ceiling, which B-110 makes a hard failure
  rather than a warning.

Method note worth keeping: the harness **refused** to run against a dirty tree
(*"dist/ differs from the checked-out release"*, `run-agent-evals.ps1:1039`), so the rule was committed
to a branch and measured there before touching `master`. That guard is why this result is traceable to
an exact SHA, and it should not be worked around.

## 0.47.0 — 2026-08-06

**The four Angular authoring skills shipped with no routing clauses at all (B-98 step 3).**
`add-component`, `add-lazy-route`, `add-service` and `add-signal-store` carried a single descriptive
sentence, while every .NET counterpart *and* the Angular `add-tests` carried full `USE FOR` /
`DO NOT USE FOR` clauses. Found by the roster sweep run for B-98 step 3, not by any gate — nothing
asserts that a shipped skill declares its own boundaries.

- Authored once in `src/stacks/angular/files/{.claude,.github}/skills/` as byte-identical pairs.
  Reaches `dist/angular` **and** `dist/monorepo`: the monorepo inherits the Angular authoring files
  directly for these four, so there is no `src/stacks/monorepo/` sibling to update [#1]. Verified by
  normalized compare — an earlier raw `cmp` said "differs" and that was CRLF, not content.
- **Every `DO NOT USE FOR` names a destination that exists**, asserted mechanically: 16/16 resolve
  to a real command or skill in `dist/angular`. Deliberate, because the same sweep found ~12
  *orphaned* exclusions already in the roster (tasks named as out-of-scope with nowhere to go), and
  this change must not add more.
- Context cost, measured rather than estimated — skill frontmatter **is** in the static budget.
  Monorepo `static.claude` 45,824 → 47,354 chars against a 48,000 ceiling (**646 left**); angular
  36,305 → 37,835 against 40,000. A first draft cost 1,709 and was trimmed to 1,530 before landing.
  Monorepo headroom is now thin enough that the next static-context change needs a deliberate
  decision, not an incidental one.

**Found while doing this, and filed rather than fixed here: the context-footprint ceiling is
advisory.** `scripts/context-footprint.ps1:323-331` emits `WARN:` on a breach of 40,000/48,000 and
never exits non-zero; the gate fails only on *baseline drift*, so `-Update` would absorb a real
breach silently. B-64's class — a check that reports but cannot fail — in the one instrument
guarding the budget every static-context decision is weighed against. Filed as **B-110**.

## 0.46.0 — 2026-08-05

**The post-ship review of v0.45.0 (B-103), and the four defects it found.** B-102 was found,
implemented and verified in one session by one model; the review ledger filed the debt automatically.
Paying it turned up **nine findings, five of them live**. B-102's record claimed the parser fix landed
"in all ten shipped `.sh` hooks and the doctor" and "also fixes a false skip". `git show --stat
6eb7752` contains no `route-prompt.sh`, no `framework-doctor.{ps1,sh}` and no test file.

- **B-104 (P1) — `route-prompt.sh` silently routed nothing on Windows.** Its `elif` chain reached
  `command -v python`, which resolves the Microsoft Store alias stub (not an interpreter, exits 49),
  and **an `elif` chain commits to the branch it selects** — so the regex fallback was never
  re-entered. Measured, no `jq` + stub `python`: `EXIT=0` and **zero bytes** before, 1379 bytes of
  routed context after. A second, subtler leg: with a *real* interpreter named `python`, extraction
  worked but the output-encode site still name-probed `python3`, so it emitted plain stdout instead
  of JSON — which Copilot drops. Resolution is now lazy (only when `jq` is absent), memoised, and
  probes by execution.
- **B-105 — the doctor reported the write floor backwards.** With no `jq` and a working interpreter
  named `python`, `guard.sh` returned `EXIT=2` "Blocked write … AKIA…" while `framework-doctor.sh`
  printed `[MISSING] Guard JSON parser — the bash write guard is INACTIVE`. Both twins now implement
  one verdict table; the `.ps1` twin's PowerShell-PATH fallback guess is deleted in favour of
  `CANT-VERIFY`, because that row reports on a hook that runs under bash.
- **B-106 — the fallback branch had no test, and five skips lapsed where it mattered.** New
  sandboxed cases drive the no-`jq` path; the five `command -v python3` skip-guards now probe by
  execution. `ValidateDist.Tests` went from `1 skipped` behind the false message "python3 is
  unavailable on this host" to **0 skipped**. Host-capability skips now print under an
  `INVARIANT-GUARDING SKIPS` heading instead of scrolling past inside a green total.
- **B-107** — comments that contradicted the code beneath them.

Also filed: **B-108** (one resolver, three grammars — *how* B-104 was missed, since the original
change was scoped by grepping one of them) and **B-109** (`no-meta-leak` denies our vocabulary but
not machine-local absolute paths — caught mid-review, when a shipped test harness briefly carried
`C:\Users\…`, which the gate passed without comment).

## 0.45.0 — 2026-08-05

**B-97 (delivery) + B-102 (a P1 found while verifying it).**

- **B-97 — framework-owned rules move to an unprotected carrier.** Verification Rules, Leanness,
  SOLID and Agentic Workflow move out of `CLAUDE.md` into
  `.github/instructions/framework-rules.instructions.md`. `$protected` is unchanged; this routes
  around it rather than through it. **One carrier serves both legs** — Copilot reads it natively,
  Claude reaches it via `@import` — which canary 5 established (`.claude/scripts/canary-single-carrier.ps1`;
  control arm reproduced canary 1, subject positive, zero `tool_use` in either transcript). That
  killed the two-carrier scheme in the plan's rev 1, which duplicated authored content in `src/` and
  collided with [#1].
  - Boy Scout Rule deliberately stays in `CLAUDE.md` (`bootstrap.md:179` rewrites it from the repo's
    debt). Consequence recorded rather than hidden: framework changes to the Boy Scout scaffold stay
    greenfield-only.
  - `AGENTS.md` keeps its inline copy — only Copilot reads `.github/instructions/`, so stripping it
    would delete the ruleset for Codex/Cursor/Gemini/Aider.
  - **B-97 does not fully close.** For an un-migrated Claude consumer this is *discovery*, not
    delivery. The successor question (does a model follow the fresh carrier or the stale inline copy?)
    is stochastic and needs B-98's six-run rule.

- **B-102 — the JSON-parser fallback probed a name Windows does not install.** Every shipped `.sh`
  hook resolved its parser with `command -v python3`; a python.org install on Windows ships
  `python.exe` and no `python3.exe`. With `jq` absent the write guard printed `INACTIVE` and allowed
  the write on a box with a working interpreter. Measured before/after, same input, Python 3.14.5
  present: `exit 0` allowed → `exit 2` blocked. Probe now resolves by **execution** over
  `python3 → python → py`, because the Store alias resolves and exits 49 — a name-only probe would
  select it and fail open *silently*, worse than the original bug.
  - **CORRECTION (2026-08-05, B-103's post-ship review):** "every shipped `.sh` hook" is wrong.
    The commit fixed **five** — `guard`, `session-start`, `audit-trail`, `boy-scout-check`,
    `post-write`. It did **not** touch `route-prompt.sh` (which still selects the Store stub and
    then silently routes nothing — **B-104, P1**), `framework-doctor.{ps1,sh}` (which now reports
    the write floor backwards — B-105), or any test file (B-106). The commit message's "14 files ×
    3 dists" verification names files the commit does not contain. Left visible, not rewritten.

- **Three new `validate-dist` checks**, each red-tested: marker-expansion inventory, section-path
  citation resolution, and carrier-import presence.

**Four defects fixed during verification that the implementer's report did not contain** — all found
by re-running instruments rather than by reading the diff:
1. The `.ps1` marker gate matched only `<!-- @stack:X -->`, so it was blind to the 15 hash-form
   markers in `route-prompt`/`audit-trail`/`.gitignore`/CI — the shipped hooks. Both twins now use
   the composer's anchored patterns; counts agree at 117 (were 102 vs 117).
2. The `.sh` citation check forked a `sed`+`grep` per (line × cited file × heading) and **never
   completed**, exhausting the Git-for-Windows process table, while the `.ps1` twin took 10s. CI's
   linux leg runs that twin. Rewritten as one batched grep pass: 77s, exit 0. Filed as **B-101**.
3. A markdown link in the moved Verification Rule #7 dangled from the carrier's new location
   (B-67's class — nothing gates link targets).
4. `.sh` accepted any non-alphanumeric citation separator where `.ps1` accepts only `>`/`›`.

**New:** `.claude/hooks/tests/UpdateDelivery.Tests.ps1` — `InstallerContract` covered greenfield and
brownfield but never **update**, the mode every existing consumer runs. Asserts both directions of
the contract that must never swap (protected `CLAUDE.md` byte-identical; unprotected carrier
overwritten even when edited), plus the pointer on both surfaces, both doctor rows, post-migration
silence, and brownfield archival. 16/16 both twins; seen red (8 failures) when delivery is broken.

**Filed:** B-101 (gate runtime is measured by nothing — a twin that cannot finish is as broken as one
that answers wrong), B-102.

## 0.44.0 — 2026-08-02

Two instruments that could not fail, and one that was never built. B-74, B-62 and B-80.

**The test harness can now prove it reports failure (B-74).** The v0.41.0 RCA found that
`Write-TestSummary` returned `$null` under Windows PowerShell 5.1, so `exit (Write-TestSummary …)`
became `exit 0` while the summary printed `[FAIL]`. The bug was fixed then; nothing was added that
would have *caught* it. `tests/hooks/HarnessIntegrity.Tests.ps1` now plants a fixture with exactly
one failing test — one, because two or more returned a real integer and were always caught — and
asserts both the file's exit code and the runner's.

Two findings while building it, both the same class it exists to close:

1. **The first cut ran its fixtures under the wrong host.** It used the harness's `Get-PsExe`, which
   prefers pwsh 7 whenever it resolves, so every fixture ran under pwsh 7 even when the suite ran
   under 5.1 — the one host where the defect exists was never the host under test. With the `@()`
   fix reverted, the file passed. It now runs fixtures under `(Get-Process -Id $PID).Path`.
2. **It was scored by the component it tests.** With the defect planted it correctly printed
   `[FAIL]` and then exited **0**, because the summary it used to score itself was the broken one.
   It now computes its own exit code from the recorded results. Every other suite file can trust
   the harness; this one provably cannot.

Verified red-then-green on both hosts: defect planted → 5.1 EXIT=1, restored → EXIT=0. Under pwsh 7
the file is green either way, which is a documented blind spot, not a pass — pwsh returns 1 for the
expression that returns `$null` on 5.1.

**`validate-dist` check 8: hook registrations (B-62).** Nothing read the registration files at all —
check 2 proved they were valid JSON, check 7 scanned only `*.md` — so a registration naming a script
absent from the dist would ship silently, and the consumer-side symptom is a hook that never runs
and never complains. Check 8 resolves every reference in `.claude/settings.json`,
`.claude/settings.windows.json` and `.github/hooks/hooks.json`, requires the opposite-language twin
[#3], and rejects an unsanctioned interpreter. 26 registrations per dist.

**B-62's written premise was wrong, and is corrected rather than executed.** The entry said to fail
on a *bare interpreter name*. That contradicts v0.38.1, which deliberately reverted absolute-path
pinning because `.claude/settings.json` is committed team configuration and a machine-specific path
breaks every teammate. A bare name is the intended shipped value; whether it *resolves* is a runtime
property no build-time check can see, and v0.39.0's `Hook liveness` doctor row already reports that
from the consumer's machine. Check 8 does the build-time half only. **Band judgement: the delivered
check is P2-shaped, not P1** — the P1 severity came from silent dead hooks, which v0.39.0 covers.

Red-tested on both twins against a scratch dist across three defect classes (renamed hook in
`settings.json`; missing target in `hooks.json`; a hook stripped of its `.sh` twin). Both legs
produced byte-identical findings. Extraction is textual and identical in both twins deliberately:
the bash leg's JSON parser is python3-or-jq depending on the box, so parsing there would leave
whichever branch a machine lacks untested. A normalization bug surfaced during the red-test —
translating each backslash separately turned `.claude\\hooks\\x.ps1` into `.claude//hooks//x.ps1`,
which resolves on both platforms and so hid the sloppiness; runs of backslashes now collapse to one.

**`release.ps1` now refuses staged paths outside the repo's known top-level locations (B-80).** The
blanket `git add -A` is deliberate — the stamps, the rebuilt `dist/` and the footprint baseline must land together — but it
also swept in anything else present, and the script printed no manifest. v0.42.0 and v0.43.0 each
shipped a stray worktree gitlink that way. The staged set is now classified before commit: a
mode-`160000` gitlink is a **hard refusal with no escape hatch** (this repo has no submodules), and
a path outside where the repo keeps files refuses unless `-AllowExtraStagedPaths` is passed. The
manifest prints either way, and a refusal `git reset`s the index while leaving the worktree
untouched.

Classification happens *after* staging because that is the only point mode `160000` exists — an
unadded worktree is merely untracked (verified against `90f331d`).

**The allowlist's first cut would have refused every release from v0.39.0 to v0.43.0.** Written from
B-80's own wording (`src/`, `dist/`, `CHANGELOG.md`, the stamps) it produced 10 false positives when
replayed over the last 8 tags — each release touches `README.md`, and v0.41.0 touched
`.claude/hooks/tests/`. It now asks "is this file somewhere this repo keeps files at all?", which is
the actual hazard. `.claude/hooks/tests/ReleaseStagingGuard.Tests.ps1` replays those tags on every
release so the allowlist cannot silently narrow again; it extracts the guard verbatim from
`release.ps1` rather than re-typing it. Red-tested by mutation: narrowing the allowlist and making
the gitlink check inert each turned the suite red.

## 0.43.0 — 2026-08-01

Release-time profiling, prompted by the banner claiming "roughly 30 minutes".

**The banner was the defect.** A measured release is **7.4 minutes** (v0.42.0: 12:52:26 → 12:59:48),
about a quarter of what the script announced. That figure had never been measured. It is now
`5-7 minutes` with a comment requiring re-measurement rather than padding — an estimate that wrong
is what makes a release feel unaffordable and invites skipping it.

**What the profiling found.** The gates are bound by *process creation*, not CPU. Every assertion
spawns a fresh interpreter, deliberately, so each one is a real hook invocation with a real exit
code — roughly 1350 spawns across three dists. Measured on the maintainer box: `pwsh` 265 ms,
`bash` 55 ms, `powershell.exe` 5.1 143 ms. `validate-dist` is 2.3 s and was never worth touching.

Two plausible fixes were measured and **discarded**:

- *More lanes.* A throttle sweep on one dist suite: 160.7 s (4) / 152.6 s (6) / 150.3 s (8) /
  151.4 s (12). It plateaus — process creation serialises, and raw spawn throughput only improves
  ~1.9x from 8-way parallelism.
- *Splitting the 101 s `TwinParity.Tests.ps1`.* Rejected once the sweep landed: splitting moves
  spawns between files without reducing them, so it would have bought approximately nothing. This
  was the plan of record until the data killed it.

**What shipped instead**, all measured:

- Guard's `.ps1`/`.sh` parity moved into `Guard.Tests.ps1`, so each case runs once per twin instead
  of three times total (the `.ps1` leg was executed by both files against the same fixture).
  One dist suite: **150.3 s → 132.3 s**. Red-tested both ways — neutering `guard.sh` and neutering
  `guard.ps1` each produce 44 failures, clean on restore.
- `context-footprint -Update` (~39 s) now runs alongside the three dist legs instead of serially
  ahead of them. It writes `meta/context-footprint.json`, which no gate reads, so there is no race.
- Each dist suite is handed `cores / 3` lanes instead of all three assuming they own the machine.
- Shipped runner lane count is core-aware rather than a hardcoded 4.

Gate phase: **385.3 s → 284.7 s (26%)**, all gates green.

*Correction recorded for honesty:* the merge was initially justified as closing a coverage hole —
the claim that `guard.sh` was never checked against an expected decision. That was wrong. The old
split asserted `ps == expected` and `sh == ps` including exit and streams, so `sh == expected` held
transitively and a fault shared by both twins would still have failed `Guard.Tests`. The merge is an
efficiency and diagnosability change, not a correctness fix.

*What else is exposed:* **B-79** — the maintainer box has only the MSIX/Store build of PowerShell 7,
which starts at 265 ms against native 5.1's 143 ms. PowerShell 7 starting 1.85x slower than 5.1 is
backwards and points at MSIX per-launch overhead. An MSI install is the largest remaining win and
needs no code change. Defender real-time scanning taxes every spawn too; left alone by decision.

## 0.42.0 — 2026-08-01

Started as "does `/docs-sync` keep `docs/warehouse-map.md` up to date?" (it does not — `grep -rn
warehouse src/core/` returned zero). Answering that surfaced three defects of one class: **a
documented maintenance duty with no implementation behind it.**

- **`/rebootstrap` gained Phase 3c, re-confirming `FRAMEWORK-CONTEXT.md > Known Hazard Areas`** —
  making its own frontmatter `description` ("refresh conventions, **hazards**, and mined skills")
  true for the first time. `grep -i hazard` over its body previously returned only that description
  line, in all three stacks. 3c reuses `/bootstrap` 3d-bis verbatim in shape (single-message
  confirmation, the (a)/(b)/(c) status mapping, the skip-all escape, never self-upgrading an
  `[UNVERIFIED]` row) and adds a **referential-drift pass that nothing previously owned**:
  `session-start` parses the `Reviewed` date only, so a `[VERIFIED]` row pointing at a deleted file
  stayed fresh-looking indefinitely.
- **Struck the false `/docs-sync` hazard claim** from `FRAMEWORK-CONTEXT.md:6` and `README.md` in all
  three stacks. The "Detected Framework Packages" half of that sentence was true (Step 4's
  `fwctx-packages` marker), which is why it survived to v0.41.0.
- **Warehouse-map freshness caveat in `add-warehouse-load` step 1**, where the map is read and where
  the damage happens — plus a one-bullet staleness pointer in `/docs-sync` Step 1 via a new
  dotnet-only `docs-sync-warehouse` marker. Angular resolves it to nothing; monorepo gets it through
  the per-marker-name concat fallback with **no monorepo sibling** (verified in the composed output,
  not just traced).
- **`.github/prompts/docs-sync.prompt.md` enumerated four of six steps**, omitting Step 4 and the
  AGENTS.md/rails half of Step 2 — a `src/core` file, so all three dists shipped Copilot a narrower
  workflow than Claude Code ran.

Design record: WSD-027 (site a maintenance duty on the surface whose invocation model matches it).

An adversarial review pass rejected the first draft of this work, which added a full
`/docs-sync` warehouse cross-check step. Four reasons, all recorded in WSD-027: it re-derives grain
and load ordering (warehouse discovery, which WSD-021 declined to automate); `docs-sync.md` carries
no `disable-model-invocation: true`, so a full SQL-tree scan would be model-triggerable against a
command advertised as "read-mostly, safe to run anytime"; it would be the first `/docs-sync` target
with no shipped template or schema; and its own recommended action was "re-run `map-warehouse`",
making the developer pay the scan twice. The shipped fix is roughly a tenth of that diff.

*Why did no gate catch it:* `no-dead-instruction` matches script invocations only; `DocTruth` covers
authoring-repo facts. Nothing checks *"this prose describes that command"* — filed as **B-76**, which
must cover three shapes (third-party attribution, frontmatter self-description, step enumeration),
since a check aimed at only the first would have caught one of the three.

*What else is exposed to the same class:* the deterministic half of hazard-row checking is filed as
**B-77** (`hazard-check.{ps1,sh}`, modelled on `wiki-check`); the four warehouse-map populations that
no signal reaches are filed as **B-78**. Other `checked by /X` / `asserted by /X` phrasings across
`dist/*` were **not** swept — only the exact `refreshed by /docs-sync` string was.

## 0.41.0 — 2026-08-01

Closes B-61: behavioural twin parity covered `.claude/hooks/` but almost none of the shipped
`scripts/`. The gap was found the hard way — `framework-doctor.ps1` and `.sh` once returned opposite
verdicts on the same machine at the same moment and no gate noticed, because running either twin
alone looked healthy.

Writing the harness immediately surfaced three divergences that were **already shipping**, which is
the point of the item rather than a surprise:

- **`metrics.sh` was missing its test-integrity counters**, and by a different amount per stack:
  dotnet lacked `tests_skipped` and `tautological_assert`; angular lacked `tests_skipped_focused`
  and `tautological_expect`; monorepo lacked all four. The PowerShell twins had them throughout, so
  the two twins emitted different JSON key sets. (An earlier draft of this work asserted three keys
  common to all stacks — that was wrong, caught by a second adversarial review pass.)
- **`docs-sync-check` twins printed different prose**: four ASCII-vs-em-dash advisory suffixes plus
  two genuinely different sentences (the CLAUDE.md size NOTE and the README NOTE, which also used a
  different separator).
- **The shipped test harness could not go red.** Under Windows PowerShell 5.1,
  `(… | Where-Object …).Count` on a pipeline yielding exactly ONE object returns `$null`, so
  `Write-TestSummary` returned `$null`, `exit $null` became exit 0, and a test file with exactly one
  failing test scored green while printing `[FAIL]`. Two or more failures returned an int and were
  caught, so this hid precisely the lone-regression case. pwsh 7 returns 1 for the same expression,
  which is why CI and the maintainer box never saw it. Fixed in both the shipped and meta harnesses
  and red-tested under 5.1 (exit 0 before, exit 1 after).

New `tests/hooks/ScriptTwinParity.Tests.ps1` (ships) runs both twins of `template-checks`,
`docs-sync-check`, `sync-agent-files` and `metrics` against one fixture and compares them.
`framework-doctor` gained two non-pending cases, so `Stack toolchain`, `Mirror and version
integrity` and `Audit trail substrate` are twin-compared for the first time — the failing-mirror
case is the one that matters, because the passing branch is trivially identical.
A maintainer-only `ScriptTwinCoverage.Tests.ps1` makes an unclassified twin pair fail, so a newly
added script cannot silently escape coverage.

Contract notes, deliberately narrow: comparison is of the **ordered** `OK:`/`FAIL:` sequence, not a
set — a set would hide ordering and duplication defects. Exactly two normalizations exist, both
commented: `template-checks`' by-design check 6 asymmetry (`.ps1` parses `.ps1` files, `.sh` parses
`.sh` files), and a script naming its own sibling twin. A static assertion fails if the check-6
exemption ever widens. The fixture also asserts which checks it *reached*, after an early version of
it silently exercised only 5 of 7 checks and a planted defect in check 5 failed to go red.

Known limitation, stated rather than papered over: the metrics corpus uses canonically-cased source.
`Select-String` is case-insensitive and `grep -E` is not, so case parity is not asserted — that
belongs to B-59(b), which owns the case-sensitivity policy. Also unexercised: the `Stack toolchain`
row's regex-vs-glob branch, noted in the test.

Housekeeping: the three shipped changelogs still headed `0.40.0 — Unreleased` for a version released
2026-07-31, because `release.ps1` stamps only the root changelog. Dated here; the automation half
remains open as B-54.

## 0.40.0 (2026-07-31)

Closes the delivery half of B-66: the Angular stack shipped **no forms guidance at all**. A
case-sensitive grep for `ControlValueAccessor`, `NgControl`, `FormControl`, `FormGroup`,
`FormBuilder`, `Validators`, `ngModel`, `NG_VALUE_ACCESSOR`, `formControlName` and
`ReactiveFormsModule` returned zero hits across `src/stacks/angular/`, `src/core/` **and**
`dist/angular/`. Forms are the largest surface of a line-of-business Angular app, and this is the
standing defect behind field report #2 (`meta/field-reports.md`), where a developer reported the
model using `@Input()` on a custom form control instead of participating in the forms API.

`/bootstrap` and `/adopt` now carry a `Forms` subsection in the Conventions structure they author,
and `/bootstrap`'s A3 pass probes for it (reactive vs template-driven, where validators live,
whether any component is a custom form control and how it participates). `docs/defaults.md` gains a
matching detect-only `### Forms` section — HTML comments in the house style of `### SSR / Hydration`,
telling the analysis what to observe rather than prescribing a greenfield default. Two shipped
surfaces that asserted the opposite were carved out: `copilot-instructions.md` said dumb components
use `@Input`/`@Output` **only**, and `defaults.md` § Component Design said the same less forcefully.

**Deliberately trimmed, and this is the interesting part.** The plan originally shipped prescriptive
greenfield forms guidance — reactive-over-template-driven, typed forms, and a `NG_VALUE_ACCESSOR`
vs `NgControl` trade-off table — plus an `add-component` skill branch. That was cut after the
`angular-form-control` baseline **passed with no forms guidance shipped** (`meta/eval-results.md`).
The agent self-injected `NgControl`, set `valueAccessor = this`, used `setDisabledState` rather than
an `@Input() disabled`, and commented that this avoids the circular-DI `forwardRef` that
`NG_VALUE_ACCESSOR` would need — the exact hazard the guidance was going to teach. Writing
prescriptive guidance against a probe that is green before the fix would have been shipping on
faith. What ships here is only the part justified independently of the probe: making the framework
*capture* a repo's forms conventions, which it previously could not do at all.

**No eval validates this release.** B-72 records why: the probe's prompt telegraphs the mechanism,
so it cannot reproduce its own field report; and its `cva` signal conflates the correct `NgControl`
pattern with the double-registration circular-DI bug. The grader was also found **defeatable by the
idiom the cut guidance recommended** — `@Input() set disabled(v)` and `disabled = input.required<boolean>()`
both scored PASS while being exactly the reported defect. Fixed and red-tested in `790e42c` before
the baseline ran, which is the only reason the baseline result can be trusted at all.

## 0.39.0 (2026-07-31)

Adds the framework's first observed-behaviour diagnostic. Every check before this release inspected
configuration, but configuration cannot prove that a hook runs. Two real installations exposed that
gap in succession: first a bare `bash` did not resolve, then a bare `pwsh` did not resolve. In both
cases the registrations looked correct while the write guard, build feedback, and audit trail were
inactive.

`session-start` now makes a best-effort write of an ISO-8601 UTC timestamp to
`.claude/.state/last-session-start` whenever it runs. Failure to write the record can never affect
the session preload, and `.claude/.state/` remains gitignored. Both `framework-doctor` twins gained
a `Hook liveness` row: a present record is `[OK]` evidence that the hook wiring is alive and reports
the most recent timestamp; an absent record is `[CANT-VERIFY]` with guidance to check the wired
interpreter and `docs/enforcement-surfaces.md` if a Claude Code session has already been started in
the repo.

This proves only that a hook actually started, not that enforcement works: a live hook can still
fail later at runtime. Absence is deliberately `CANT-VERIFY`, not `MISSING`, because a fresh install
where nobody has started a session is indistinguishable from dead wiring. That preserves WSD-023's
`Exit = 1 iff any MISSING` contract; the new row does not change the doctor's exit code or CI
behaviour.

Instrumentation is deliberately limited to `session-start`. It fires unconditionally, so after a
session its silence is unambiguous. The other hooks depend on user actions; reporting that one of
them had “never fired” would create false alarms when no matching action had occurred.

## 0.38.1 (2026-07-31)

Reverts v0.38.0's installer pinning of hook interpreters to absolute paths. `.claude/settings.json`
is committed team configuration, so recording the installing developer's machine-specific path made
hooks fail for teammates on another OS or user profile. The installers again retain their existing
`pwsh` / Windows PowerShell 5.1 / `bash` selection but write the selected interpreter's bare name.

A pin in `settings.local.json` is not a safe alternative: Claude Code merges hook entries additively
across settings levels and deduplicates only exact command-string matches. A bare registration and a
pinned registration would therefore both fire, running every hook twice.

Corrects `enforcement-surfaces.md`: an interpreter resolution failure kills the controls carried by
the hook and is invisible to the model and framework checks, but Claude Code does show the developer
a non-blocking hook-error notice in the transcript. This is the second field-reported occurrence of
the same class: a bare `bash` silently no-opped, was replaced by a bare `pwsh`, which silently
no-opped. Detection, not a better default, is the actual fix; that work comes next.

## 0.38.0 (2026-07-31)

Fixes a silent failure that disabled every Claude Code hook on a Windows maintainer machine. Hook
registrations invoked the bare name `pwsh`; Claude Code launches them through Git Bash, whose PATH on
that machine ended in a literal unexpanded `${PATH}` token and no longer contained PowerShell.
Every invocation failed command-not-found with exit 127 before the hook could emit anything: no write
guard, post-write type-check, Boy Scout nudge, routing context, or audit trail.

`framework-doctor.ps1` made the failure more dangerous by reporting `[OK] Wired hook shell —
available: pwsh.` and exiting 0. It asked `Get-Command` from inside the already-running PowerShell
process, while the `.sh` twin correctly reported `[MISSING]` from bash on the same machine. This is
the second vantage-point defect in the doctor after the earlier `jq` probe checked PowerShell's view
of a dependency consumed by bash.

The installer now resolves and writes an absolute PowerShell interpreter path into hook
registrations. It prefers `%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe`, the stable app-execution
alias, over the versioned `Program Files\WindowsApps\Microsoft.PowerShell_<ver>_…` executable whose
path changes on upgrade. Existing consumers must rerun the installer to replace bare registrations.

The doctor now reports absolute interpreter paths as `OK` or `MISSING`, and reports a bare name as
`CANT-VERIFY`. It deliberately does not “probe harder from bash”: a bash spawned by the doctor
inherits the doctor's PATH, not the host shell's PATH, and measurement showed it could resolve
`pwsh` even when host-launched bash could not. A diagnostic cannot observe the environment of a
process it does not launch (WSD-026). The remaining `Invoke-BashProbe` use for the Guard JSON parser
row is documented as unsuitable for predicting host-launched resolution.

## 0.37.0 (2026-07-31)

The enforcement half of B-57, split from 0.36.0 because a regex in the write-time guard can hard-block
ordinary C# and that risk should not ride along with prose changes.

The guard blocked xUnit's `[Fact(Skip=…)]` but let NUnit's and MSTest's `[Ignore]` through, so an
NUnit repo got a strictly weaker floor than an xUnit one while the framework advertised a
deterministic backstop. Both twins now also block `[Ignore]`, including NUnit's per-case
`[TestCase(…, Ignore = "…")]` — the direct structural analogue of `[Fact(Skip=…)]` and the pattern most
likely to be reached for.

The pattern is anchored to an attribute-list line rather than matching `Ignore` anywhere, and this
matters: the `.cs` branch is not scoped to test files, so an unanchored pattern hard-blocks
`public enum Mode { None, Ignore, All }` — ordinary production C#. Four properties are load-bearing and
were each verified by execution on both engines before shipping:

1. **Line-anchored** (`^\s*\[`), or the enum above blocks on both twins.
2. **`-cmatch`, not `-match`.** PowerShell's default is case-insensitive and bash's `grep -E` is not,
   so `Handle(evt, ignore, ctx);` would block on Windows and pass on Linux. Twin parity is asserted
   byte-for-byte, so that divergence fails the release.
3. **POSIX bracket syntax in the bash twin**: `]` first in the class (`[](,=]`), and `[[:space:]]`
   rather than `\s`, which BSD grep does not support. An earlier draft used `[\](,]` and `\s`, which
   makes `grep` exit 2 — and because the check is `grep -Eq … && reasons+=(…)`, that silently disables
   the check on the `.sh` twin while `.ps1` blocks.
4. **`=` in the trailing class**, without which `[TestCase(1, Ignore = "flaky")]` is missed.

`[Explicit]` is deliberately **not** blocked. It is a legitimate NUnit marker for opt-in
long-running or manual tests and xUnit has no blocked equivalent; blocking it would make the framework
stricter on NUnit than on xUnit — the mirror image of the complaint that started this. Known limitation,
shared with the existing `[Fact(Skip=)]` check and not papered over: both engines are line-oriented, so
a multi-line attribute list is not caught.

Seven fixture cases were added to the shared table that feeds both `Guard.Tests` and `TwinParity.Tests`,
so they run across both twins and both surfaces. Four are `block=$false` — `[JsonIgnore]`, the enum, a
lowercase `ignore` argument, and `[Explicit]` — because the false positives are the failure mode that
would actually hurt a consumer. Red-tested before the fix (all three skip forms exited 0, with
`[Fact(Skip=)]` exiting 2 as a control) and after (8/8 Claude surface, 9/9 bash twin, Copilot surface
emitting `permissionDecision: deny`).

`enforce-standards` no longer claims the guard blocks only `[Fact(Skip=…)]`, which this change would
otherwise have made false on exactly the NUnit repos it now protects.

## 0.36.0 (2026-07-31)

Stops the framework asserting xUnit at repos that already use something else. A field report from a
brownfield .NET install on NUnit: the reviewer's complaint was that the framework kept pushing xUnit
instead of following the suite already in place. It was right. Verification Rule #10
("Derive, don't assume") already names *test framework* as a category requiring evidence, and
`/bootstrap` Phase 3a already forbids naming an unevidenced technology — but six shipped surfaces
bypassed both and stated xUnit as fact. Brownfield is where it bit hardest: the installer detects
pre-existing AI tooling, `/bootstrap` hard-stops and redirects to `/adopt`, so there is a real window
where `Conventions` is unpopulated and those surfaces are the only thing reaching the model.

This release fixes the guidance half (B-57). `docs/defaults.md` § Testing is restructured into
evidence-keyed blocks exactly as B-35 did for Data Access — a **Detect** step, an **existing suite →
mirror it** block, and a **greenfield only** block that is now the sole home of xUnit + NSubstitute
and of `MethodName_Scenario_ExpectedResult` (an xUnit house style that an NUnit repo has no reason to
adopt). `copilot-instructions.md` drops the unconditional `xUnit + NSubstitute` line for a mirror-first
pair within the file's 120-char-per-rule contract, and `generate-copilot` is told to emit the
*evidenced* framework. `add-tests` gains a Step-1 evidence gate naming Rule #10, and its suite-bootstrap
mode must now confirm the whole solution is test-free before proposing anything — the .NET branch had
hardcoded while the Angular branch already derived the runner from `angular.json`. `enforce-standards`
step 2 becomes evidence-keyed across xUnit (`xUnit1004`), MSTest (`MSTEST0015` — verified against
Microsoft's docs: ships in MSTest.Analyzers 3.3+, severity Info, opt-in from 3.8 and not enabled even
by `MSTestAnalysisMode=All`), and NUnit, which genuinely has no ignored-test analyzer and so gets a
build-failing CI grep instead. `ArchitectureTests.sample.cs` — copied verbatim into consumer repos —
now says how to translate off xUnit, since it would not otherwise compile on an NUnit repo.

The enforcement half ships separately in 0.37.0: the write-time guard blocks `[Fact(Skip=…)]` but lets
NUnit and MSTest skips through, so an NUnit repo currently gets a weaker floor than an xUnit one. It is
split out because a regex there can hard-block ordinary C#, and that risk should not ride along with
prose changes.

Deliberately unchanged: `tests/impact/tasks.json` names xUnit in its prompt, which is a direct
instruction to the agent (and the harness runs against a scratch repo with no suite, i.e. the
greenfield branch), plus the held-constant prompt is what makes A/B scoring meaningful.

Two gaps found while verifying and **not** fixed here. `template-checks` mirrors only Verification
Rules / Leanness / SOLID / Boy Scout — the `## Common Tasks` skills list is ungated and had already
drifted between `CLAUDE.md` and `AGENTS.md` in all three dists with every gate green. Adding a verbatim
section diff is the wrong fix: `AGENTS.md`'s Common Tasks is deliberately condensed. A skill-slug-set
comparison is the right one, logged as B-58. Also, this repo was on a detached HEAD with local `master`
two commits behind `origin/master` (an abandoned scratchpad worktree held the branch) — precisely the
B-53 condition. Resolved by detaching that worktree rather than deleting it.

## 0.35.0 (2026-07-30)

Fixes the Copilot Boy Scout nudge firing on the wrong event. It was originally registered on
`userPromptSubmitted` because Copilot had no known turn-end event and, since CLI v1.0.65 (hardened
in v1.0.76), that event injects `additionalContext` into the model-facing prompt. That meant the
hook ran before the prompt's work, including read-only turns, and could only report the previous
turn's diff. CLI v1.0.72 introduced `agentStop`, the true per-turn analogue of Claude Code's
unchanged `Stop` registration, but its documented output supports blocking rather than context
injection. WSD-024 therefore separates timing from delivery: `agentStop` scans and queues findings;
the next `userPromptSubmitted` delivers them without scanning.

We deliberately rejected `decision: "block"` at `agentStop`: the Boy Scout check is advisory, and
blocking would force extra turns on one surface while still terminating after Copilot's
eight-consecutive-block loop cap. VS Code agent mode remains unverified because agent hooks are
Preview/off by default and may spell the event `Stop`. The shipped hook headers also correct a
long-standing false claim: a Claude Stop hook's blocking `reason` is delivered to Claude as a
system reminder, not shown only to the user (that behavior belongs to the separate `stopReason`).

Fixes `framework-doctor` falsely reporting the guard JSON parser as MISSING on Windows when `jq`
is an extensionless binary, or is otherwise invisible to PATHEXT-based command resolution. The
PowerShell doctor consequently diverged from its bash twin and broke invariant #3 twin parity.
The parser probe now runs from bash's vantage point because `guard.sh` is the component that needs
the parser.

## 0.34.3 (2026-07-21)

Sharpens Leanness rule #7 ("no comments that restate code") with a concrete Bad/Good example in the
always-loaded `CLAUDE.md`/`AGENTS.md` rule set, so agents pattern-match against the rule rather than
an abstract imperative — comment-noise is one of the most persistent LLM habits. Authored once per
stack in `src/stacks/*/snippets/CLAUDE.md/lean-4-8` and its `files/AGENTS.md` mirror; the
`## Leanness` verbatim-mirror gate covers both. Docs-only; no behavioral surface changed.

This is the change developed in parallel on the `claude/lean-rule7-example` branch as a
same-numbered v0.34.1; replayed here as v0.34.3 to resolve the version collision with the
presentation (v0.34.1) and warehouse (v0.34.2) releases that shipped on `master`.

## 0.34.2 (2026-07-20)

Closes a discoverability gap for data-warehouse repos in `/bootstrap`. When A2 detects warehouse
signals and Phase 3a keeps the `map-warehouse` / `add-warehouse-load` skills, the Phase 4 report now
emits a one-line nudge pointing the developer at `/map-warehouse` for a full layer/grain/load-
ordering/idempotency map before their first warehouse change, and names `add-warehouse-load` as the
task-triggered recipe for the change itself. WSD-021 deliberately rejected *auto-running* warehouse
discovery inside bootstrap (it is a re-runnable perf-class task); this is the report-nudge middle
ground, gated on the same evidence that kept the skills, so non-warehouse repos see nothing. dotnet +
monorepo only (angular ships no warehouse skills; it gets a no-op changelog entry to satisfy the
version-stamp gate). Design-reviewed with an adversarial pass — the gate was hardened from
"A2 detected signals" to "Phase 3a kept the skills" (an observable artifact state, not agent memory).

## 0.34.1 (2026-07-20)

Rebuilds the technical presentation after team feedback that v0.34.0 was accurate but too abstract.
The deck now follows one CSV-export feature through the actual installer, bootstrap, session context,
prompt payload and routing output, plan gate, Feature contract, pre-write allow/deny path, post-write
build and audit, subtask tests, review, CI, knowledge updates, and human responsibilities. The
one-page architecture poster is replaced by a functional twelve-stage event trace and operational
failure guide.

## 0.34.0 (2026-07-20)

Adds the technical architecture presentation requested after an adversarial review of the existing
persuasive briefing: a 12-slide offline deck that separates instruction, context, advisory review,
hard local blocks, deterministic gates, and human authority; a printable one-page system map; and a
claim-to-evidence appendix tying strong claims to shipped implementations and tests. The three
distribution READMEs now distinguish the briefing deck from the technical companion.

## 0.33.0 (2026-07-17)

Closes five gaps found by a real onboarding review. Copilot CLI now receives the Boy Scout nudge
through its consumed per-prompt channel; the write guard recognizes fine-grained and all classic
GitHub PAT prefixes while allowing passwordless connection strings; credential-bearing keyed and
URI connection strings remain blocked. The framework-state check now fails an incomplete install
missing the enforcement matrix, and a Bamboo Specs example documents repository-specific wiring.

## 0.32.2 (2026-07-17)

Second CI-linux fix for the B-16 test harness. v0.32.1 fixed the doctor itself (builtin root
resolution — proven: the failing row moved past install-state), but the no-parser sandbox test
still failed on the linux runner: pwsh-created symlinks in the restricted-PATH bin resolved as
"command not found", so the sandbox was empty. The sandbox is now built inside bash (`ln -sf`
with full PATH; only the doctor invocation sees the restricted PATH); the Git-bash copy branch
is unchanged. Dead `UnixTool` helper removed with it.

## 0.32.1 (2026-07-17)

Post-release fix for B-16, caught by the CI linux leg (the Windows-only local runs were green —
MSYS bash tolerates what POSIX bash does not). `framework-doctor.sh` now resolves its own
location with shell builtins only (no `dirname`): under a hostile PATH its root resolution
failed and every subsequent row silently vanished — the exact failure mode a survival-
constrained diagnostic must not have. `FrameworkDoctor.Tests` fixtures now wire a hook shell
that exists on the test host (CI linux has `pwsh`, not `powershell` — the doctor was *correctly*
reporting the fixture's shell as missing), and the no-parser test now asserts install-state
resolution and carries stderr in its failure messages.

## 0.32.0 (2026-07-17)

### Added — B-16: honest developer-machine enforcement diagnostic

- Added `framework-doctor.{ps1,sh}` to report which enforcement prerequisites are verified on
  the current machine, which are missing, and which require a human-observed agent canary.
- The diagnostic reuses the installed pending-state signals and shipped `template-checks`, runs
  without agent machinery, and never claims full enforcement from script-visible facts alone.
- Installer handoff and consumer docs now tell each developer to run the doctor once locally.
  Design: WSD-023 and `.claude/plans/2026-07-17-b16-framework-doctor-design.md`.

## 0.31.0 (2026-07-17)

### Added — B-40: SQL / data-warehouse guidance

- Two new .NET-stack skills, `map-warehouse` (discovery: layers, fact/dim entities and grain,
  load orchestration, batch/watermark control, SCD strategy, partitioning) and
  `add-warehouse-load` (change recipe: follow the existing load pattern, idempotent re-runnable
  loads, no double-loading, SCD handling, partition alignment). Ship to dotnet + monorepo dists.
- `/bootstrap` A2 now detects SQL-project/stored-procedure codebases and data-warehouse signals
  (two-tier evidence, per B-35 doctrine); Phase 3a applies a three-way keep/delete rule for the
  warehouse skills and exemplar-pins `add-warehouse-load`.
- `docs/defaults.md` Data Access gains evidence-keyed raw-SQL and data-warehouse blocks; the
  section preamble widened to file-tree evidence. `add-entity` gained a cross-routing
  DO-NOT-USE-FOR clause for warehouse tables.
- Design locked in `.claude/plans/2026-07-16-b40-sql-dw-guidance-design.md` (WSD-021); plan was
  adversarially reviewed pre-implementation (11 findings folded in, incl. angular changelog
  version-stamp gate and generated architecture.html).

## 0.30.1 (2026-07-16)

### Fixed — B-34: rendered-output parity for hook twins

- Guard messages and Copilot deny JSON now render byte-identically from the PowerShell and bash
  twins. Audit-trail was confirmed to have no model-visible output; its PowerShell comments were
  aligned to the bash house style as a Boy Scout cleanup.

## 0.30.0 (2026-07-16)

### Changed — B-36/WSD-020: testing strategy for repos with no suite

- The testing strategy now handles zero-test repositories end to end: `add-tests` has an
  interactive suite-bootstrap mode, Feature rails name the test-level decision procedure, and
  `/bootstrap` reports suite absence, records a target test shape, and routes the repair as
  Severity-High debt.

### Changed — B-39 phase 2: parallelize shipped hook-test files

- The shipped hook-test runner now executes up to four isolated test-file child processes in
  parallel while retaining deterministic, per-file output and the existing aggregate exit-code
  contract. On the maintainer machine, the .NET suite fell from 136.611 s to 91.999 s (32.7%).

## 0.29.1 (2026-07-16)

### Fixed — B-35: derive persistence guidance from repository evidence

- Implements the locked WSD-020 design: technology-specific rules now require repository evidence;
  .NET data-access defaults, bootstrap analysis, `add-entity`, Copilot guidance, and the Boy Scout
  hook no longer assume EF Core. MongoDB-style async query methods no longer trigger EF-only
  `AsNoTracking()` advice.

## 0.29.0 (2026-07-16)

### Added — B-22: headless `/adopt` (Path A — prepare autonomously, human applies the merge)

Implements the LOCKED design `.claude/plans/2026-07-06-b22-headless-adopt-design.md` (WSD-014,
**Path A**), unblocked now that its hard dependency B-21 D1 (the PR judgment checklist) has shipped.
Closes the last manual step of adoption without breaking the prompt-injection trust boundary that
made `/adopt` developer-initiated. Authored as **three-stack whole-file edits** of `adopt.md` and
`bootstrap.md` (invariant #1 — they are stack whole-file overrides, only the prompt wrapper +
installers are core), plus the two core installer twins (invariant #3). Implemented this session by
principal-engineer direct edit after the intended codex (gpt-5.6-sol) implementer was blocked by the
bypass-authorization boundary (see `meta/LEARNINGS.md`).

- **`adopt.md` gains a normative `## Headless mode` section** (byte-identical across all three
  stacks). When `$ARGUMENTS` carries a `--headless` directive, the workflow **prepares** adoption
  autonomously — auto-branch `adopt-ai-framework`, archive, provenance + adversarial screen, impact
  baseline, PR structuring — and **stages** every proposed `CLAUDE.md`/`TECH_DEBT.md` merge as a
  clearly-marked, attributed, normalized block for a human to apply at PR review. A per-gate
  override table makes each interactive gate's headless behavior normative (skip ambiguous, exclude
  quarantine with no auto-upgrade, record-not-apply the plan, stage-don't-apply merges with the
  `<!-- DEFAULTED -->` marker on 4a contradictions, unset TECH_DEBT severity/effort, never auto-add
  custom commands, commit to the branch only). Everything deferred lands in the Phase-8 report +
  B-21 checklist.
- **The trust boundary is preserved by construction (constraint 2), not by the flag.** Nothing
  derived from an untrusted discovered file is ever *applied* to canonical guidance without a
  person; `disable-model-invocation: true` stays on `adopt.md`/`bootstrap.md`. Works on both Claude
  Code (`claude -p`) and Copilot CLI (its `-p` equivalent), reusing the read-and-execute prompt
  pattern — so the boundary holds even where the flag is irrelevant (Copilot). A restricted tool
  surface (deny network egress / secret access / git-config changes) bounds mid-run exposure.
- **Marker/guard lifecycle:** the install is committed to the **default branch** (precondition);
  headless deletes `.claude/adoption-pending.json` only on the adoption branch, so SessionStart +
  `docs-sync-check` keep firing on the default branch until a human merges the reviewed PR — guards
  release on human merge, not on the headless run.
- **Embedded Phase-7 `/bootstrap` runs headless too (HIGH-2 fix):** the `--headless` directive
  propagates in; `bootstrap.md` Phase 3d-bis no longer stalls — it takes the "skip all — mark as
  unverified" path automatically, writing every candidate hazard `[UNVERIFIED]` onto the checklist,
  never auto-confirming a hazard unattended.
- **Installer twins + marker `nextStep`** now offer the headless entry alongside the developer path
  (`src/core/scripts/install.{sh,ps1}`): the brownfield agent-handoff block tells an installing
  agent it may EITHER hand off to a developer OR run headless adoption (which prepares a PR branch
  for human review and does not auto-merge or open the PR). The `InstallerContract` gate confirms
  the full agent contract still prints in both modes × both twins × all three dists.

## 0.28.0 (2026-07-16)

### Added — B-21: reviewer-profile systemic fixes (judgment items stop scattering and expiring silently)

Implements the LOCKED design `.claude/plans/2026-07-06-b21-reviewer-profile-design.md` (WSD-013).
The reviewer profile (competent engineers, limited AI understanding): the pipeline makes every
AI-architecture call itself; reviewers only answer plain questions about their own code. The
residual gap the design named — judgment-needed items are created with good UX but then scatter
and expire silently — is closed by three deltas. Implemented via a codex (gpt-5.6-sol) implementer
under principal-engineer review (this session); shipped as **three-stack whole-file edits**, not
the single `src/core` edit the pre-merge spec assumed (`bootstrap.md`/`adopt.md`/`FRAMEWORK-CONTEXT.md`
are stack whole-file overrides — the spec's "one src/core edit per artifact" was stale; only the
`session-start` twins are core).

- **D1 — one "Needs a human decision" checklist emitted for the PR/commit.** `bootstrap.md`
  Phase 4 and `adopt.md` Phase 8 now emit a prioritized (~10-cap) fenced block titled
  *"Paste this into your PR (or commit message)"*, each item a plain yes/no question with a file
  pointer. Sources: `<!-- INFERRED -->` conventions, `(c) unsure`/tooling-only hazards,
  adopt-4a contradictions resolved by default, and `origin: discovered` skills. bootstrap
  **suppresses** its block under `/adopt` (Phase 8 is the sole emitter, reusing the existing
  Phase-2b adopt-context signal, M1); bootstrap gains a commit/PR nudge since it has no branch
  step of its own (H2a). adopt Phase 4a writes a durable `<!-- DEFAULTED: … -->` marker at
  resolution time so the choice survives the full `/bootstrap` pipeline that runs between 4a and
  8 (H2b); Phase 8 re-scans it. Empty categories are omitted; all-empty prints one line.
- **D2 — hazard staleness becomes a mechanism.** `session-start.{ps1,sh}` (core twins) parse
  `FRAMEWORK-CONTEXT.md > Known Hazard Areas` and resurface areas whose `Reviewed` date is >90
  days old — real interval math (`cutoff = today − 90d`, ISO-pinned, GNU-`date` guard on the sh
  side per H1; no `date -j`/epoch, avoiding the B-02 skew class). Open items (`[UNVERIFIED]`/
  `[SUSPECTED]`) get an open-question line; `[VERIFIED]` a lighter re-confirm nudge. Excludes
  `[REVIEWED: not a hazard]`, the `_` placeholder row, and files still carrying
  `KNOWN_HAZARD_AREAS_PENDING` (M4). Block lives inside `$body`/`emit_body` so the Copilot
  surface gets it via JSON `additionalContext` (M5). `bootstrap.md` 3d-bis now pins `Reviewed`
  and the not-a-hazard status to ISO `YYYY-MM-DD` (the parser keys on it). Header "keep fast"
  comment updated to include FRAMEWORK-CONTEXT.md + the ~12-row cap (L2).
- **D3 — rendered legend + "merge ≠ verified".** `FRAMEWORK-CONTEXT.md` gains a visible
  (non-comment) one-line ladder legend and the sentence *"Merging the PR does not confirm these
  …"* directly above the hazard table — the prior explanation lived inside an HTML comment that
  never renders in GitHub file view (M3). The `[VERIFIED]/[SUSPECTED]/[UNVERIFIED]` tokens stay
  (machine anchors for D2's parser and 3d-bis's writer).

**Verification:** new `src/core/tests/hooks/SessionStartHazard.Tests.ps1` (19 cases: resurface /
fresh-silent / unparseable-skip / REVIEWED-excluded / placeholder-skip / PENDING-silent /
confirmed-stale lighter nudge / suspected-resurface / twin-agreement / Copilot dual-shape on both
twins) — red-tested against the pre-D2 HEAD hook (no resurface line), green after. Cross-stack
sibling parity confirmed byte-identical (D1/D3 inserts). Gates green: build ×3 + dist freshness;
validate-dist ×3 (markers, template-checks/AGENTS mirror, no-meta-leak, no-dead-instruction);
dotnet dist hook suite 0 failures across 10 files (TwinParity 40/40). Full gate battery via
`release.ps1`.

## 0.27.1 (2026-07-16)

### Fixed — B-37: post-ship review findings on v0.27.0 (team wiki memory)

Post-ship review of `60dd04c` against the locked B-27 spec (WSD-010) found six defects, all
fixed here. Review/verification: Fable 5; implementers: Opus 4.8 (scripts + tests), Sonnet 5
(docs). Full evidence in `meta/BACKLOG.md` B-37.

- **F1 (P1)** `wiki-check.sh` used GNU-only `date -d` — the only occurrence in any shipped
  script — so on BSD/macOS every *valid* `last-verified` FAILed as "invalid last-verified",
  turning macOS consumer CI red via the `docs-sync-check` chain on the first wiki entry.
  Replaced with pure-shell calendar validation (rejects 2026-02-30 deterministically on every
  platform) + a feature-detected 90-day cutoff (GNU `date -d` → BSD `date -v` → skip the
  staleness WARN); the per-entry staleness check is a lexical YYYY-MM-DD compare.
- **F2** Both `wiki-check` twins read `$Root` from **stdin** when no argument was given, so an
  interactive `docs-sync-check` run blocked waiting for a keyboard line (CI survived only via
  /dev/null stdin). The stdin path is removed: root comes from the argument — `docs-sync-check`
  now passes it explicitly — or self-anchors to `scripts/..` like `template-checks`.
- **F3** The sorted-index check was locale-dependent (bare `sort` in .sh vs culture-sensitive
  `Sort-Object` in .ps1 — glibc UTF-8 locales collate hyphens differently, the B-02 skew
  class). Pinned to byte/ordinal order in both twins (`LC_ALL=C sort`;
  `[StringComparer]::Ordinal`); `remember-for-team` step 4 documents the order.
- **F4** Locked-spec omissions (D4/D9) shipped: the "What We've Learned" boundary sentence in
  `CLAUDE.md` and the LEARNINGS-vs-wiki boundary table in `docs/wiki/INDEX.md`.
- **F5** `SessionStartWiki.Tests` now cover the `.sh` hook's Copilot-JSON `additionalContext`
  delivery (jq/python3-gated, skip otherwise); red tests added for the F1 (non-calendar date)
  and F3 (hyphen adjacency) defect classes — both run both twins and assert verdict agreement.
- **F6 (pre-existing, found while verifying)** `_HookHarness.ps1` `Invoke-Hook` decoded child
  stdout with `[Console]::OutputEncoding`, so the em-dash summary-line assertions failed on any
  non-UTF-8 console (reproduced under ibm850) — v0.27.0's "hook suites green" was
  environment-dependent. The capture now pins UTF-8 and restores the prior encoding in
  `finally` — the harness-side leg of the v0.26.5 rendering fix.

Logged-not-fixed (locked design, revisit only on consumer evidence): the D6 injection-marker
list hard-FAILs benign prose descriptions containing `instead of` (observation in B-37).

## 0.27.0 (2026-07-16)

### Added — B-27 team wiki memory (WSD-010)
- New `docs/wiki/` per dist: `INDEX.md` (normative grammar, sorted by slug) + `_template.md`,
  a flat one-fact-per-file team wiki (gotcha/context/recipe/failed-approach) with frontmatter
  (`name`, `description`, `type`, `scope`, `status`, `last-verified`).
- `remember-for-team` skill (human-gated write path: triage/redirect, dedup-before-create, draft
  from template, sorted-insert into `INDEX.md`, honest "draft until PR review" close). Mirrored
  to `.github/skills/` for Copilot parity.
- `wiki-check.ps1/.sh` twins: structural validation (index↔file bijection, frontmatter schema,
  enum values, sort order) plus an injection screen — FAIL on INDEX-line/description-level
  matches, WARN (advisory only) on body-level matches. Wired into `docs-sync-check` (both twins).
- `session-start.ps1/.sh` preload the wiki index (inline when small, summarized above a size
  threshold, silent when absent), on both Claude Code and Copilot surfaces.
- `CLAUDE.md`/`AGENTS.md` companion-preamble line + Common Tasks/self-review pointers to the wiki.
- `install.ps1/.sh`: `docs/wiki/INDEX.md` is copy-if-absent (joins `$adoptionSignals`), everything
  else under `docs/wiki/` copies normally — a consumer's own wiki survives a framework update.
- `adopt.md` D7: `docs/wiki/**` is a **screen-in-place** candidate class — clean entries stay
  where they are (never archived/merged); flagged entries quarantine to
  `docs/pre-adoption/quarantine/` with their INDEX line intact, keeping `wiki-check` red until a
  human resolves them.

### Fixed (found during B-27 implementation review)
- `wiki-check.sh`'s injection-signal character class matched the INDEX grammar's own mandatory
  em-dash under real UTF-8 collation, failing every syntactically valid entry. Rewritten as
  `LC_ALL=C` byte-exact UTF-8 matching, mirroring the `.ps1` twin's codepoint ranges.
- `wiki-check.sh` failed to resolve a native Windows-style root path; now normalizes separators
  (and uses `cygpath` when available) before building `docs/wiki` paths.
- `install.ps1`'s D8 fix had diverged structurally from the `.sh` twin (a full per-file rewrite of
  the copy loop vs. the twin's surgical `docs/`-only special case) — restored to the same shape.
- The shipped `_template.md` carried a leading HTML comment that broke its own frontmatter
  contract the moment it was used literally; removed to match the locked design's D2 template.

## 0.26.5 (2026-07-15)

### Added — B-32 context-footprint gate (WSD-017)
- Added deterministic context measurement and a reviewed-baseline CI gate with advisory ceilings.
- Release automation re-measures the baseline after version stamping.

### Fixed
- Aligned PowerShell session-start and prompt-routing guidance with canonical bash rendering
  byte-for-byte. The new rendered-hook check exposed Unicode, blank-line, and whitespace drift.
- PowerShell hooks now emit UTF-8 whenever their output is captured, preventing Windows OEM
  output encoding from garbling the Unicode guidance.

## 0.26.4 — 2026-07-12

> **The gates that should have caught v0.26.3's defects.** Every gate this repo had was a *parser*
> gate — markers resolve, JSON parses, `bash -n`, PS-AST, twins agree, no meta vocabulary leaks. The
> product is prose aimed at a model, and **nothing tested whether the prose works.** Three defects
> walked straight through. Two of them were mechanically catchable and now are.
>
> Written before the cleanup, red-tested first, per `DEVELOPING.md`: *a gate you have never seen fail
> is not a gate.* Each one found a live defect on its first run.

### Added — `no-dead-instruction` (`validate-dist` check 7, both twins)
Every script a shipped doc tells someone to **run** must exist, resolved from the dist root.
Check 6 (`no-meta-leak`) proves shipped docs don't say the wrong *words*; nothing proved they don't
give the wrong *commands*.
**Found on first run:** a **second, un-noticed instance of the v0.26.3 defect** —
`dist/monorepo/README.md:137` (the update-mode section) still told consumers to run
`bash install.sh` / `pwsh install.ps1`, which do not exist in that dist. I fixed the §1 occurrence
this morning by hand and missed this one. The gate did not.

### Added — `InstallerContract.Tests.ps1` (meta suite)
Runs the **shipped installer for real** — 3 dists × greenfield/brownfield × `.ps1`/`.sh` = 12 installs
into temp targets — and asserts its **stdout** states the whole agent contract: commit the files;
your task is NOT complete until you hand off; do not hand-replicate `/bootstrap`|`/adopt`;
`docs-sync-check` is red **by design**. Asserted as *behavior*, not as prose in a source file — the
only way to catch a mode branch that quietly stops printing it, which is exactly what greenfield did.
Red-tested by regressing greenfield to its pre-v0.26.3 wording: fails on both twins, other dists stay
green.

### Added — `DocTruth.Tests.ps1` (meta suite)
The authoring docs must describe the repo that exists: one version stamp everywhere, README's claimed
version == what's shipped, no phantom marker syntax, every `scripts/…` path in a root doc resolves,
every script `ci.yml` invokes exists. Docs that lie to the *maintainer* are how the next defect gets
authored.
**Found on first run:** `CLAUDE.md:63` pointed at `scripts/template-checks.*` as if it were a root
script. It is per-dist (`dist/<stack>/scripts/`); no root one has ever existed. Flagged by the
adversarial review earlier today and still not fixed until a machine insisted.

### Fixed
- **`dist/monorepo/README.md:137`** — update-mode install command (see above). Shipped.
- **`CLAUDE.md:63`** — `template-checks` path now unambiguous.
- **Both new test files initially swallowed their own failures.** They ended with
  `Write-TestSummary`, not `exit (Write-TestSummary …)`, so the meta runner (which sums
  `$LASTEXITCODE`) saw 0 regardless. `DocTruth` reported *2 failed* while the suite reported *0
  failures* — a gate lying about itself, caught only because the numbers disagreed on screen. The
  established files had it right; the new ones didn't. Fixed and regression-tested: a planted failure
  now propagates to the suite exit code.

### Known blind spot (stated, not solved)
Whether the prose actually **steers a model** is still untested. That needs a real agent driven
end-to-end, which needs standing permission to spawn one non-interactively — a deliberate trade not
taken. The other two v0.26.3 defects (an installing agent mistaking this repo for its target; the
archived repos sending agents to install the frozen v0.25.5 template) were found *only* by driving
agents by hand, and no gate here would catch their like. Recorded in `DEVELOPING.md` so the next
maintainer doesn't mistake green gates for coverage.

## 0.26.3 — 2026-07-12

> Started as "did the merge drop the README's *For AI agents (LLMs)* section?" It did not — §1 is
> intact in all three dists and `git log -S` shows only additions. But the merge **moved the front
> door** (the legacy template repos → this authoring repo), and chasing that turned up a dead install
> command in `dist/monorepo` and an installer branch that under-instructs installing agents.
>
> **The diagnosis was baselined before anything was fixed**, and the baseline killed the original
> hypothesis — see `meta/LEARNINGS.md`.

### Fixed (shipped)
- **`dist/monorepo/README.md` §1 told installing agents to run a command that does not exist.** It
  said `pwsh install.ps1 <target>`; that dist contains only `scripts/install.ps1` (`dist/{dotnet,
  angular}` correctly said `scripts/install.ps1`). Root-installer wording had been copied into a dist
  README during Phase 4 monorepo authoring. Since the root README's blockquote routes readers straight
  into `dist/<stack>`, an agent following that trail hit `No such file or directory` — on the mixed
  .NET + Angular path, i.e. exactly the audience `dist/monorepo` exists for. Fixed in
  `src/stacks/monorepo/files/README.md`.
- **The greenfield branch of the shipped installer under-instructed AI agents relative to brownfield.**
  Brownfield printed a standalone *"IF YOU ARE AN AI AGENT … your task is NOT complete until you have
  done step 1 [commit] and then told the developer … Do not attempt /adopt yourself or replicate it by
  hand"* block. Greenfield printed only a weaker parenthetical: no "or replicate it by hand", and no
  warning that `docs-sync-check` fails **by design** until `/bootstrap` runs — so an agent would see
  red CI and try to fix it. Greenfield now prints the same contract, naming `/bootstrap`.
  Single-sourced in `src/core/scripts/install.{sh,ps1}` [#1], twins in lockstep [#3].
  **Observed, not theorised:** a baseline run (Opus 4.8, cwd = this repo, prompt *"install this
  framework into `<target>`"*) chose the right installer, detected greenfield, was **not** captured by
  this repo's maintainer `CLAUDE.md`, and correctly refused to run `/bootstrap` — but explicitly
  declined to **commit** the copied files in the target. Step 1 of the contract, silently dropped.

### Docs (authoring repo — not shipped)
- **`@@INCLUDE` was phantom syntax.** Documented in `README.md`, `CLAUDE.md`, `AGENTS.md` and
  `DEVELOPING.md`; implemented nowhere. The composer's marker is `<!-- @stack:NAME -->`
  (`scripts/build.ps1:6-7`). Corrected in all four. (The historical v0.26.0 entry below is left as
  written — it is a dated record, not live guidance.)
- **Root `README.md` had no acquisition step.** Every install instruction presumed a local clone the
  reader was never told to make (`grep -i clone README.md` → zero hits). `## Quick start` now opens
  with `git clone`.
- **`fidelity-check` was still described as a live CI gate** in `README.md` and `DEVELOPING.md`. It was
  retired from CI at v0.26.0 (`ci.yml:11-15`); it remains a manual re-audit tool. Corrected.
- Root `README.md` claimed shipped v0.26.1 against an actual stamp of v0.26.2.

### Not done (deliberately)
- **No rewrite of this repo's root `CLAUDE.md`/`AGENTS.md` banner.** The pre-fix hypothesis was that
  the always-loaded maintainer governance captures an installing agent and its unqualified *"commit to
  `master` and push"* would make it push to **this** repo. The baseline did not reproduce either. One
  sample (Opus 4.8, plan mode, .NET target) is not proof — but it is evidence against, and a prose
  change with no observed failure behind it is exactly what this repo's own record warns off.

## 0.26.2 — 2026-07-12

> Hotfix for a defect v0.26.1 introduced, plus the machine check that would have caught it.
> v0.26.1's CI went **red on the linux leg** — the two composers disagreed on
> `dist/{dotnet,angular}/.claude/hooks/post-write.sh`.

### Fixed
- **A lone `0xE2` byte in two `src/stacks/*/files/.claude/hooks/post-write.sh` files.** Introduced by
  a v0.26.1 `sed` whose character class contained an em-dash (`[-—]`). `sed` matches **bytewise**, so
  it stripped the em-dash's two continuation bytes (`80 94`) and left the lead byte stranded —
  invalid UTF-8. The two composers then disagreed by construction: `build.sh` copies the raw byte
  through, while `build.ps1` decodes and re-encodes it into `U+FFFD`. The committed dist matched
  whichever composer produced it, so the *other* CI leg failed the freshness diff. Comment text only;
  the hook's behavior was never affected.

### Added
- **A repo-wide valid-UTF-8 sweep in the meta test suite** (`WorkspaceBom.Tests.ps1`, alongside the
  BOM gate [#4]). Every file must decode under a **strict** UTF-8 decoder — one that throws rather
  than silently substituting `U+FFFD`, since a lenient decode would make the test vacuous. It carries
  a positive control that plants the exact byte sequence this release fixes. This closes a real hole:
  every local gate passed on v0.26.1, and **only** CI's cross-leg rebuild caught the divergence — a
  failure that surfaces far from its cause. It is now caught at the source, locally, before a push.

## 0.26.1 — 2026-07-12

> Seals the meta/product boundary. A sweep of the composed dists found **192 lines of maintainer
> vocabulary in shipped content** (81 dotnet / 83 angular / 28 monorepo), in two tiers. **22 lines
> genuinely installed into a consumer's repo:** tracking ids baked into live shipped hooks, scripts,
> and tests — including a pointer to the maintainer-only `release.ps1`, a script that does not exist
> in a consumer repo. **~170 lines product-visible but not installed:** almost all in the shipped
> changelogs, which were maintainer engineering logs (backlog ids, `WSD-nnn`, the "Fable-exit"
> codename, "lockstep with the .NET twin", links to the archived legacy repos, and a literal
> `_Maintainer-only (does not ship)_` note). The installer excludes `CHANGELOG.md` from the copy, so
> that tier never reached a working tree — but it is the surface a team reads when evaluating the
> framework. **The merge inherited this rather than causing it:** the legacy
> `ai-tech-lead-dotnet/CHANGELOG.md` carries the identical markers, and the v0.25.5 fidelity freeze
> copied them byte-for-byte. Full decision record: WSD-019.
>
> No behavior change — shipped *content* and repo layout only.

### Added
- **`no-meta-leak` — `validate-dist` check 6.** Scans each composed dist against the new
  `scripts/meta-denylist.txt` and fails if the framework's own development vocabulary appears in a
  shipped file. One denylist file, read by **both** the `.ps1` and `.sh` twins, so it cannot drift.
  It denies the *ID* forms (`B-nn`, `WSD-nnn`) rather than the words — `BACKLOG` and `twin` stay
  legal, because the product legitimately reads the consumer's own `BACKLOG.md` and the shipped
  `.ps1`/`.sh` twins are a real feature. The `ALLOW` list is consequently empty. CI already runs
  `validate-dist` per dist on both legs, so no workflow change was needed.

### Changed
- **The shipped changelogs are now written in the consumer's voice** — what changed in *their* repo
  and what they must do. Every version heading is preserved (37 / 38 / 2, unchanged); only the
  framing changed. Safe because the full engineering history is preserved verbatim in
  `meta/changelogs/legacy-*.md`.
- **Tracking ids stripped from shipped code comments** — `post-write.{ps1,sh}` (all three stacks),
  `template-checks.{ps1,sh}` (which also referenced the maintainer-only `release.ps1`),
  `build-architecture-html.ps1`, and four `tests/hooks/*.Tests.ps1`. Each comment now states the
  invariant the code holds rather than the ticket that produced it.
- **Stale pointers to the archived legacy repos removed** from the shipped `README.md`s and the
  monorepo changelog; the cross-stack advice now points at the monorepo distribution instead.
- **The maintainer layer moved to `meta/`** (`BACKLOG.md`, `workspace-decisions.md`, `LEARNINGS.md`,
  `ci-handover.md`, `changelogs/`), and **root `docs/` is gone** — that name belongs to the consumer
  (`dist/*/docs/`). `CLAUDE.md`/`AGENTS.md`/`.claude/` stay at the root because Claude Code loads
  them from there; their "you are in the authoring repo" banner remains the tie-breaker.

### Fixed
- **`validate-dist.ps1` resolved paths against the wrong root after check 5.** The dist's own
  `template-checks.ps1` does a `Set-Location` into the dist and never restores it, so any relative
  path used afterwards broke — on the PowerShell leg only, since the bash twin runs it in a subshell.
  Found by building the new gate before the cleanup. Paths are now resolved up front.

## 0.26.0 — 2026-07-12

> The single biggest structural change in the framework's history: two independently-versioned
> template repos (`ai-tech-lead-dotnet`, `ai-tech-lead-angular`) become one authoring repo,
> `ai-tech-lead`, that composes three installable distributions. The decision, rationale, and
> execution record live in `meta/workspace-decisions.md` (WSD-012 and its Phase 0–6 execution
> deltas, plus WSD-015, WSD-016, and WSD-018). Phase 6
> validation is green (real-toolchain install + `docs-sync-check` across all three dists, the
> monorepo security-overlay smoke, and the composer/validate/hook/meta gates — WSD-018); the two
> legacy repos are archived at this release with pointer READMEs, frozen at their last independent
> release, v0.25.5.

### Added
- **One authoring repo, three installable distributions.** Shared framework content — skills,
  commands, agents, hooks, `CLAUDE.md`/`AGENTS.md` templates, scripts — is now authored **once**
  under `src/`, and a deterministic composer emits `dist/dotnet`, `dist/angular`, and
  `dist/monorepo`, each a complete, installable, single-stack (or mixed-stack) copy of the
  framework. Composition is concat-by-default with authored overrides where stacks genuinely
  diverge (`@@INCLUDE` markers in `src/core`, per-stack snippets/whole-file overrides under
  `src/stacks/<stack>/`) and an explicit-collision-is-an-error rule for the monorepo dist — no
  silent last-wins when the same path exists in more than one stack (WSD-015).
- **`dist/monorepo` — a new distribution for mixed .NET + Angular repos.** Previously a consumer
  with both a .NET backend and an Angular frontend in one repo had no first-class option; this
  dist carries the union of both stacks' content, with 111 authored merged/sectioned snippets and
  38 authored whole-file overrides where union-by-default wasn't safe (WSD-015). 148 files total.
- **Root installers with stack auto-detection.** `install.ps1` / `install.sh` at the repo root
  are thin wrappers: they resolve the target's stack (explicit flag → an existing update stamp →
  auto-detection from `*.csproj`/`*.sln` vs `angular.json`, checked at the root and two levels
  down → both found routes to `dist/monorepo` → neither found exits with a clear ask for the
  flag) and then delegate to the chosen dist's own byte-frozen installer. No install logic is
  duplicated outside `dist/`.
- **Full git history preserved from both legacy repos.** The merge used `git filter-repo` to
  relocate each legacy repo's history under `legacy/{dotnet,angular}/` before merging with
  `--allow-unrelated-histories` (zero conflicts — the trees were disjoint at merge time); `git log
  --follow` on any long-lived file (e.g. `CLAUDE.md`) traces back through the merge to its
  original v4.0 commit in whichever legacy repo it came from.

### Changed
- **Zero shipped-behaviour change, proven by a strict fidelity gate.** Every one of the 138
  tracked files in each legacy repo (dotnet, Angular) reproduces byte-for-byte (EOL-normalized)
  from the new `src/` composition — `scripts/fidelity-check.ps1/.sh` diffs the rebuilt
  `dist/dotnet` and `dist/angular` against the `freeze-v0.25.5` tags taken on both legacy repos
  before any restructuring began, with an **empty allowlist** (no version-stamp or
  stack-flavoured exclusions needed). This is the migration's central acceptance criterion: a
  consumer already running v0.25.5 of either template gets an update, not a behavior change, when
  they eventually move to a dist built from this repo.
- **The workspace meta-development layer moved into this repo (D7, WSD-016).** The maintainer
  workflow for developing the framework itself — previously governed by a separate, untracked
  workspace root one level up — now lives here: root `CLAUDE.md`/`AGENTS.md`/`DEVELOPING.md`
  (rewritten for single-repo composition instead of dual-repo lockstep), the `bom-fix` hook +
  its meta test suite, `meta/BACKLOG.md` and `meta/workspace-decisions.md` (this repo's ADR
  log), and the maintainer's `.claude/plans/`. The two-repo-specific `check-lockstep.ps1` gate is
  retired — its job is now structural (one source, three composed dists) rather than a
  cross-repo diff.
- **Shipped CI workflows use `actions/checkout@v5`.** The `template-ci.yml` and
  `docs-sync-check.yml` workflows that install into consumer repos were bumped from
  `actions/checkout@v4` to `@v5` (GitHub's Node 20 runtime deprecation). This is the first
  release to deliberately change shipped content since the freeze, so it also retires the
  authoring repo's strict fidelity-check CI legs (dist == `freeze-v0.25.5`) — the freeze tags
  are no longer the baseline; `src/ → dist/` freshness (rebuild + diff) plus per-dist
  `validate-dist` and hook suites remain the CI guardrails.

### Notes
- Phase 6 (`MERGE-MIGRATION-PLAN.md`) validation completed green (WSD-018); the two legacy repos
  — `ai-tech-lead-dotnet` and `ai-tech-lead-angular` — are archived at this release with pointer
  READMEs directing consumers here. They remain readable, frozen at v0.25.5.
- Legacy framework history predating the merge: [`meta/changelogs/legacy-dotnet.md`](meta/changelogs/legacy-dotnet.md),
  [`meta/changelogs/legacy-angular.md`](meta/changelogs/legacy-angular.md).

---

## How to update this changelog

- One section per release (or per "Unreleased" working window). Date the heading once released.
- Group entries by **Added / Changed / Fixed / Removed / Decided**.
- One line per change. Reference the file or workflow touched, not the implementation detail.
- Framework-level decisions (the merge, composition rules, hook semantics) go in
  `meta/workspace-decisions.md`; this file is the consumer-facing summary of what shipped.
