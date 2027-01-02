# AI Tech Lead (.NET + Angular monorepo) — Changelog

> Release notes for the mixed .NET + Angular distribution, written for the teams who install it:
> what changed in **your** repo, and what (if anything) you need to do. This distribution carries
> the rails of both stacks, so entries may apply to one side or both.
> Architecture decisions you record live in `docs/architecture-decisions.md`.

## 1.1.1 — Unreleased

**What you must do**

- Nothing.

**What your developers will see**

- **Plan reminders point directly to Agentic Workflow §2.** Prompt-routing reminders and `/feature` Step 1 no longer repeat shortened "what a plan contains" lists that can lag behind the main workflow rules; they point straight to Agentic Workflow §2 in `.github/instructions/framework-rules.instructions.md` while keeping the test-leanness and separate-debt reminders.
- **Wider test review and `/test` guidance beyond unit tests.** `test-critic` now covers evidenced end-to-end specs (Playwright/Cypress), SQL/warehouse tests (tSQLt, dbt, data tests), and checked-in expected-output or contract test files alongside `.NET` and Angular tests, and emits a `Contract lines pinned` section so `/review` can trace each acceptance criterion cleanly (when no verification files are in scope, `/review` Step 3 flags unpinned criteria and untested risky changes directly). Copilot CLI also skips re-reading the framework rules from disk inside `test-critic` when custom instructions already loaded them. On-demand `/test` now covers host start-up, expected-output/contract, and existing E2E test levels without scaffolding a new E2E harness unasked.
- **Shorter pull-request template.** `.github/PULL_REQUEST_TEMPLATE.md` drops the `## Design rationale` questionnaire and `## Boy Scout` checklist (now covered by `## Intent`, `## Done when`, `## Checks`, `Design choice:` lines in `## Summary`, and stacked Boy Scout PRs), and `docs/playbook.md` matches.
- **Clearer instruction-delivery health check.** When `CLAUDE.md` is absent and `.claude/rules/framework.md` is missing or lacks one of its two required imports, `scripts/template-checks.ps1` now names `.claude/rules/framework.md` directly instead of reporting `CLAUDE.md is missing`.
- **`FRAMEWORK-CONTEXT.md` no longer keeps a list of package versions.** Your manifests (`*.csproj`, `Directory.Packages.props`, `package.json` and its lockfile) already hold them, and nothing kept the copy current when a package was updated, so the agent could check an API against an old version. The agent now reads the pinned version from the manifest; `/bootstrap` and `/docs-sync` no longer write or refresh `Detected Framework Packages`, and the health check no longer asks for it. An update rewords the two framework lines at the top of the file that mentioned it, where you have not changed them. If your file still has a `## Detected Framework Packages` section, delete it: nothing reads it now. `Shared Libraries` stays.
- **Leaner always-loaded instructions across all hosts.** Trims repetitive phrasing in `.github/instructions/framework-rules.instructions.md`, `AGENTS.md`, command and skill descriptions, and prompt-routing rails while preserving all workflow rules, safety checks, and Claude Code / Copilot approval options (reducing `.NET` always-loaded context by ~15%). An update automatically cleans up or rewords matching unmodified lines in `AGENTS.md`, while preserving any lines you edited.

## 1.1.0 — 2026-12-24

**What you must do**

- If `scripts/docs-sync-check.ps1` reports `CANT-VERIFY` because a required checker is missing, restore the framework scripts (reinstall if needed) and rerun it. Exit 2 means the examination was incomplete, not that your repository passed.
- When an agent prepares an architecture decision or team-wiki entry before your plan go-ahead, review the prepared text and give the applicable approval before it writes the file.

**What your developers will see**

- **Turn-end `boy-scout-check.ps1` hook retired.** `Stop`/`agentStop` registrations and the Copilot next-prompt Boy Scout queue are removed (an update deletes an unmodified `boy-scout-check.ps1` and removes only the framework's own `Stop` hook, keeping any `Stop` hook you added). Boy Scout cleanup candidates continue to be surfaced at wrap-up by the workflow instructions and `code-hygiene`.
- **`docs/ci-integration.md` no longer tells your CI reviewer to skip `CHANGELOG.md`.** Since `CHANGELOG.md` is not installed by the framework, any `CHANGELOG.md` in your repository is your own and should be reviewed normally.
- **Planned changes are reviewed by default by one fresh `done-check` reviewer.** After your go-ahead, a single fresh reviewer checks the finished change against the approved `Done when:` lines unless you answer "no review" (go-ahead options are now `Go ahead (Recommended)` and `Go ahead, no review`). The closing report carries a `Review:` line, and the pull-request template adds a `## Checks` heading for it. The full `/review` gate remains available on request.
- **Leaner, faster `/review` and cheaper subagent defaults on non-Claude models.** Four overlapping `/review` agents (`convention-check`, `solid-check`, `debt-radar`, `bloat-radar`) consolidate into one self-contained `code-hygiene` reviewer (cutting full `/review` from 5–6 agents to 2–3 with one bundle read and no duplicate rows; an update removes the 8 unmodified retired files). Both `/review` and `/bootstrap` now pick a host-listed same-family fast/mini model on non-Claude sessions when available, falling back safely to the session model.
- **Plain updates below `0.76.0` are refused cleanly.** Installing over versions `0.52.1`–`0.75.x` without `-Reinstall` now exits with guidance to use `-Reinstall` rather than risking leftover pre-`0.76.0` framework files.
- **`/adopt` checks the 16 KB `AGENTS.md` budget explicitly.** `scripts/docs-sync-check.ps1` gains an opt-in `-FailOnAgentsBudget` switch that fails when `AGENTS.md` exceeds 16,000 bytes and names the largest sections; default CI stays advisory.
- **`/rebootstrap` keeps wrong unapplied claims visible across runs.** When a recheck finds a recorded claim wrong and its `AGENTS.md` change is not applied yet, Phase 3d passes its claim ID in `"wrong"` so future `/rebootstrap` runs report `CLAIM recheck-found-wrong` instead of stopping at `RESULT stop`.
- **Functional PRs stay focused on core changes.** `/feature`, `/fix`, and `/debt` no longer apply unrelated Boy Scout edits or silently fold nearby `TECH_DEBT.md` items into the base PR. Instead, wrap-up lists up to 5 concrete cleanup candidates you can apply on a stacked `<branch>-boy-scout` PR after the base branch is committed (or inline during `/refactor`). `/review` and `code-hygiene` do not penalize functional PRs for deferred cleanup, and an update rewrites unmodified old `AGENTS.md` Boy Scout scope headings automatically.
- **Multi-feature `/design` weighs strategic tech-debt cuts and writes one spec per PR slice.** Design requests mentioning tech debt now route to `/design` rather than `/debt`, check `Known Hazard Areas` and `TECH_DEBT.md`, compare tactical delivery against an enabling `Slice 0` debt-cutting PR, and persist separate per-PR-slice specs under `specs/` that `/debt`, `/refactor`, `/feature`, and `/review` each consume cleanly.
- **Fewer low-value .NET tests and narrower missing-path checks.** `.NET` `/feature` subtasks no longer ask for tests on entities, enums, DTOs, or pass-through controllers alongside integration tests; `docs/defaults.md` replaces `unit-dense` with focused branching/calculation unit tests (and an update refreshes an unmodified copied `AGENTS.md` line); test leanness and reviewers exclude data-carrier, 1:1-mapping, duplicate same-branch, and duplicated pass-through tests among newly added tests while leaving existing tests untouched. Missing-path review checks focus on consequential domain or system-boundary failure branches.
- The health check now requires the template, wiki and hazard checkers to exist and run. Missing or unreadable required inputs (including locked `AGENTS.md` or `FRAMEWORK-CONTEXT.md`) produce `CANT-VERIFY` and exit 2 without aborting later checks; an unreadable `README.md` stays advisory. Demonstrated findings produce exit 1. Each checker gets one existence/launch decision, so a checker that disappears before its turn produces `CANT-VERIFY` instead of being skipped, and available checkers still run when another is missing. Template and consumer modes classify `FAIL:` lines and abnormal exits consistently, and inherited native-error settings cannot stop later required checks. Advisory warehouse exits and launch failures cannot change the caller's success status. The warehouse map check remains advisory. `docs/ci-integration.md` documents exits `0`, `1` and `2`.
- `/security-gate` now has a verdict for every case. Any medium finding without both explicit acceptance from the developer or authorised owner and an accepted-risk rationale requests changes; an auditor or agent rationale is only a recommendation. Accepted risk never overrides a critical or high finding, and an auditor error, timeout, non-return or unusable output ends as `CANNOT EXAMINE` without writing `SECURITY_FINDINGS.md`. Step 1 explicitly accepts the auditor's `No files in scope.` reply when no profile files apply. Copilot invokes the auditor sequentially when subagents are unavailable.
- A skill invoked before planning can inspect and prepare, but writes no file until the applicable approval; every write step in a skill waits for that approval. ADR and team-wiki preparation stays in chat until then.
- `/rebootstrap` Phase 3d records a claim only when current evidence supports the whole statement. A rewritten convention the code does not follow yet is reported as `UNCLAIMED`; an unlisted claim keeps its previous evidence.

## 1.0.4 — 2026-12-18

**What you must do**

- Nothing.

**What your developers will see**

- `/bootstrap` no longer turns a pattern it rated as debt or risk into a convention. It writes the pattern it recommends as the rule and points to the `TECH_DEBT.md` item, unless a developer said in its questions that the pattern is deliberate, in which case it records that choice with the reason as an architecture decision.
- `/rebootstrap` now re-reads the conventions already in `AGENTS.md` on every run, including one that finds no code change. A line that states as the rule a pattern `TECH_DEBT.md` lists as debt, or that contradicts a `docs/defaults.md` rule on what a construct is for, is proposed for your yes or no as the recommended pattern. A rule your code has drifted from is kept and the drift reported as debt, instead of the rule being proposed for removal. A line you reject as deliberate is recorded as an architecture decision and not proposed again.
- `/bootstrap` and `/rebootstrap` now check what effects and custom pipes are used for: an `effect()` that sets another signal or derives a value, and a pipe that fetches, changes state or decides a business rule instead of formatting one value for display. Where your code uses effects or pipes, `Conventions` keeps the rule on what each is for, so the agent reads it in every session.
- `docs/defaults.md` says what a custom pipe is for: it maps one value to its display form in a template, with no side effects, no fetching and no business decisions. A value the class needs is a `computed()`, and an action is a method.

## 1.0.3 — 2026-12-17

**What you must do**

- Nothing.

**What your developers will see**

- On Copilot, a reviewer that `/review` or the security check starts no longer asks permission to read a file outside your repository. Each of the six reviewers under `.github/agents/` now names its definition as the file `.claude/agents/<name>.md` under your repository's root. Until now it pointed there with a relative link, and in 3 of 18 live Copilot CLI sessions the security reviewer went looking for `security-auditor.md` in the developer's home folder or in a folder above the repository; the session then waited on a permission prompt for that file, which the framework installs in neither place. The fix has not yet been counted in live sessions.
- The agent now confirms what a change is for, not only what it will do. Its first reply opens with `Intent:`, one sentence on who needs the change and what gets better for them, worked out from what you said in your own words, and asks whether that is right. If you gave no reason, it suggests one, because correcting a sentence is easier than writing one. Your go-ahead confirms the intent together with the plan, so read it: the commit message and the pull-request description open with it, and a reviewer on any code host can tell why the change was made. Until now nothing asked the agent to say it outside a comment in GitHub's pull-request template, which Bitbucket does not read. Tested with Claude Sonnet in Claude Code; not yet on Copilot.
- What shows a completion line done must come from a run after the last edit, or be marked older, and never carry log text or a secret; `/feature`, `/fix`, `/refactor` and `/debt` now ask for it line by line.
- The closing report and the pull-request description now give each `Done when:` line with what showed it: the test or command and one line of its result, `manual:` and what was done, or `not shown`.
- If your company's central policy for Claude Code switches off the hooks in your repository (the write guard, build feedback, session reminders and audit log), the framework doctor now says so: a new row, `Company policy for Claude Code`, reports `MISSING` and the doctor exits 1. Until now it reported the hooks as wired although none of them ran. When it finds no such policy it says it cannot be sure, because a policy can also arrive online, and names the check to run in Claude Code; that does not change the exit code. `docs/enforcement-surfaces.md` lists the settings and what still protects you. Run `scripts/framework-doctor.ps1` again if your company manages Claude Code centrally.
- The Angular defaults in `docs/defaults.md` were checked against Angular's own guidance for v22, including the best-practices file Angular publishes for AI coding agents, and the agent now follows more of it in new code. It catches mistakes that compile but misbehave: a list signal changed in place so the screen does not update; state changed in a timer or callback that does not re-render now that apps run without zone.js; an effect used to reset a value where `linkedSignal()` belongs; a save that reads `form.value` and silently drops disabled fields (it uses `getRawValue()`); `httpResource` used to save data, or its `value()` read after a failed request; a route guard that returns `false` and navigates instead of returning a redirect, or that is the only access check; `@for` tracked by `$index` on a list that changes. In new code it also follows Angular's style guidance: host bindings in the `host` property, `class`/`style` bindings instead of `ngClass`/`ngStyle`, no `CommonModule` import, `protected` template members and `readonly` inputs and outputs, short lifecycle hooks, handlers named for what they do, `@Service()` on v22, `NgOptimizedImage`, and WCAG AA with AXE checks for new UI. A new form on v22 now uses Signal Forms, stable there; on v21 it still uses typed reactive forms. Code your repository already has is still mirrored, not rewritten. If `/bootstrap` has already recorded your conventions in `AGENTS.md`, those govern: add any of these you want there.
- In an Angular component, the agent now builds a form once, in a field initializer or in `ngOnInit` when the form needs input values, and never in an `effect()`. A form rebuilt each time a signal changes loses its dirty and touched state and every `valueChanges` subscriber. To revert to the saved values it calls `form.reset(saved)` on the existing form, and to clear it calls `form.reset()`. A cancel or revert runs in the handler of the user's action, never in an effect's `onCleanup`, which only releases what that run of the effect set up. An effect is now kept for pushing signal values into something that is not a signal, such as the form. It may be created in the constructor or as a named field (`private readonly resetFormOnBaseline = effect(() => …)`), as your team's conventions or the file already do. These rules are in `docs/defaults.md`, which an update refreshes. If `/bootstrap` has already recorded your conventions in `AGENTS.md`, those govern: add these rules there to apply them in your repository.
- When a change needs a package your repository does not use yet, the agent now puts it in the plan for you to approve: its exact name and version, licence, publish date and why nothing already there does the job. It looks the package up first, and tells you when the version is less than 7 days old. Once you approve, it checks it and the packages it brings with it for known security problems before any of their code can run: before installing on the npm side, before building on the .NET side; it asks you before installing an npm package that runs code on installation. A known problem stops the work until you decide; what could not be checked is reported as `not checked`. `/review` lists every new package. Until now the agent was told to just add it. These are instructions, not a block, and they cover the day a package is added: keep your regular dependency scan. The .NET scan used to count as clean when your package store supplies no security data (`dotnet list package --vulnerable` then says `has no vulnerable packages` and succeeds); the agent now reports that as not checked. If your company uses its own package store, ask whether it supplies that data. An `npm audit` that got no answer from your registry is reported as not checked, not as a finding, and so is a clean answer from a registry other than npm's own that may not supply security data.
- The short descriptions your agent reads in every session to choose a skill are about half as long for `add-tests`, `add-warehouse-load`, `create-adr`, `dependency-audit`, `enforce-standards` and `perf`. What each skill does is unchanged. If your agent stops picking one of them by itself, name the skill in your request.

## 1.0.2 — 2026-12-06

**What you must do**

- If an update prints a `MIGRATION:` line saying a file names `CLAUDE.md`, replace each mention in that file with `AGENTS.md`, or remove the sentence.

**What your developers will see**

- An update now names each file it keeps that still mentions `CLAUDE.md` once your repository has none, such as a `docs/ARCHITECTURE.md` your team edited from the description of the framework that releases up to 0.96.1 created there, which names it on 10 to 15 lines. Until now the update said nothing, so people and agents reading those files were sent to a file that no longer exists. It changes nothing in the file and names it on every update until the mentions go. `LEARNINGS.md` and `docs/architecture-decisions.md`, which are history, are not checked, and nothing is said while a `CLAUDE.md` of your own is still there, nor about a `.github/copilot-instructions.md` the framework wrote, which has its own notice. 1.0.1 said a reinstall stopped `docs/ARCHITECTURE.md` naming `CLAUDE.md`; that held only for a copy nobody had edited.
- If your `TECH_DEBT.md` keeps its items as table rows, the format releases before 0.98.5 created (IDs such as `TD-01`), the agent now works in that table: it deletes a resolved item's row and adds a new item as a row with the next unused ID. Until now the debt instructions described only `## DEBT-NNN` blocks, so an agent could add a block under your table, or fail to find and remove an item the change had resolved, and the `/review` debt reviewer could report no matching debt. An update still leaves your register as it is; ask the agent to convert it to blocks if you want the newer format.
- The write guard no longer blocks a change that keeps an existing `#pragma warning disable`, `eslint-disable`, `@ts-ignore` or skipped test as it is when a string holding `/*`, such as the route `'/api/*'` or `"/api/**"`, stands up to eight lines above it. The guard read that `/*` as the start of a comment and took the lines after the suppression as part of it, so any edit to them looked like a new suppression. A `/*` inside a string or after `//` no longer counts as the start of a comment.
- When an agent's patch moves a file to a `.ts` or `.js` name, the write guard now checks the text it writes there for the password forms it checks in those files, such as a password in a backtick string. Until now it reused the check made under the file's old name, so such a password could be written.
- A password, key or connection string committed to your repository now also gets an item in `TECH_DEBT.md`, grouped under its feature area, when `/bootstrap` or `/rebootstrap` puts it on the `Known Hazard Areas` list. Until now it was only on that list, so `/debt` and the `/review` debt reviewer never raised it when someone worked in that area. The item names the folder, the kind of credential and what to do about it (rotate it, remove it from history, load it from configuration), never the file, line or value. If your list already holds such an entry, the next `/rebootstrap` proposes the missing item.
- A wiki entry that `/bootstrap`, `/rebootstrap` or the `remember-for-team` skill writes no longer carries the line `**Draft status:** draft pending PR review`. That line sat under a header that could say `status: verified`, which read as a contradiction, and nothing removed it once the pull request merged. The pull request that adds an entry is its review; `status` says only how far the claim was checked against the code. An update rewords the sentence in `docs/wiki/INDEX.md` that promised the line, and `/rebootstrap` offers once to remove the line from entries you already have; you can also delete it by hand.

## 1.0.1 — 2026-12-04

**What you must do**

- Nothing needs action: this release has no migration step.

**What your developers will see**

- After a `-Reinstall`, `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md` and `docs/architecture-decisions.md` no longer tell agents to read a `CLAUDE.md` that the reinstall has just moved away.

- **`-Reinstall` now brings old template text in your seeded files up to date, as an update does.** A reinstall (the route from an install older than 0.76.0) moved `CLAUDE.md` to `docs/pre-adoption/` but left `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, `LEARNINGS.md`, `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md`, `docs/architecture-decisions.md`, `docs/wiki/INDEX.md` and `.claude/guard-allowlist.txt` exactly as the old release wrote them, so `FRAMEWORK-CONTEXT.md` still said `CLAUDE.md` wins. It now does what an update does: a file that is still exactly a text an earlier release shipped, with nothing of yours in it, gets this release's text, and in a file you edited only the old template lines are reworded and every other line stays. A `NOTICE:` line names each file and the commit that holds the original, with the `git` command that gives it back. A reinstall saves no copy, so a file your last commit does not hold as it is on disk (Git ignores it, or is told not to see its changes) is left alone and named on a `CANT-VERIFY:` line that says what to do. If you already reinstalled to 1.0.0, your next update makes the same changes.

- **An update now refreshes rules an earlier `/bootstrap` copied from `docs/defaults.md`.** Before it read your code, an earlier `/bootstrap` could copy its release's greenfield defaults into `AGENTS.md > Conventions` word for word, such as "every injected service is depended on through an interface (SOLID mandatory)", which today's rules no longer ask for. No update touched those lines, so agents kept following them. An update now gives each line that is still byte for byte such a rule this release's line from `docs/defaults.md`, or removes it where this release sets none (the old rules that fixed a test library, a test naming scheme, or a test for every public behaviour), and leaves every other line. A `NOTICE:` line counts them, says where they came from and names the commit or copy that holds the original. A rule your team reworded is never changed, and one with a line of yours indented under it is kept and named. To keep an old rule, reword it.

- **More old starter text is brought up to date.** When they are still exactly the old text, the placeholder lines under `Codebase Context`, `Repository Structure` and `Conventions` in `AGENTS.md`, its old `add-tests` and `dependency-audit` lines under `Common Tasks`, and the opening line of `docs/wiki/INDEX.md` (which called every entry PR-reviewed) get this release's wording.

- **The old eval runner is no longer left in silence.** `tests/evals/run_evals.py` and `tests/evals/requirements.txt`, which releases up to 0.52.0 installed and nothing ran, stayed in place without a word when the framework stopped shipping them. An update now names each on a `CANT-VERIFY:` line that says to remove it after review, and `-Reinstall` removes them (your last commit keeps them).

- **`-Reinstall` now names a `.github/copilot-instructions.md` it keeps**, as an update does, and says how to remove it: commit the reinstall, then run a plain update with `-RemoveLeftovers`.

## 1.0.0 — 2026-12-04

**What you must do**

- Read the update's `NOTICE:` lines about `CLAUDE.md`. If it says the update removed `CLAUDE.md`, there is nothing to do except commit the removal. If it says the update kept `CLAUDE.md`, your team wrote something in it: the update changed none of your lines and deleted nothing you wrote. Move what you keep into `AGENTS.md` and delete `CLAUDE.md` (`docs/upgrade-checklist.md`, section "A CLAUDE.md your team edited"). If an AI agent runs the update, it is told to show you where each line would go before it writes anything, and to delete the file only after you agree.
- Check `claude --version`: Claude Code 2.1.332 or newer is required, because it reads `AGENTS.md` through the new `.claude/rules/framework.md` file, not through `CLAUDE.md`. An older Claude Code may load neither.
- Any tool of yours that reads `CLAUDE.md` should read `AGENTS.md` instead.

**What your developers will see**

- `CLAUDE.md` is no longer part of the framework. `AGENTS.md` is your one instruction file. Claude Code now loads it and the framework rules through `.claude/rules/framework.md`, a two-line file the framework owns and refreshes (do not edit it). Copilot reads `AGENTS.md` and `.github/instructions/` as before; on Copilot CLI 1.0.118 each file is now loaded once per request instead of twice. A `CLAUDE.md` that holds only the framework's import lines is removed by the update, which names where the original is (the last commit, or `.claude/framework-update-backup/instruction-files/CLAUDE.md`). A `CLAUDE.md` your team wrote in is kept: the update removes only the framework's own import lines and comment from it, names the file on every update, and the session start and the health check (`Leftover Claude instruction files`, pending, never a failure) say it is still there. Nothing you wrote is moved or deleted without your yes, and `-RemoveLeftovers` never removes it. Once only the import lines or white space are left, the next update removes it.
- `.claude/CLAUDE.md` and `CLAUDE.local.md` are yours and are never changed, not even by `-Reinstall`. If `.claude/rules` is a link, or a file of yours is already at `.claude/rules/framework.md`, the update does not write it and keeps `CLAUDE.md`, so Claude Code still reaches `AGENTS.md` while that file imports it (the output says so when it no longer does); its output says how to finish.

- The security reviewer now rates a new or changed endpoint that changes state and has no login or permission check as high at least, every time. Before, the same endpoint could come back medium on one run and high on the next, because the rest of the API had no login either or the data looked low-value. The finding says what evidence of an outside control, such as a gateway, would lower it.
- `/review` no longer approves a change over an open critical or high security finding on code that change adds or edits. It reads `SECURITY_FINDINGS.md`, counts such a row as a blocker and names its ID, whether or not a reviewer raised it again.
- A project skill that `/bootstrap` or `/rebootstrap` writes for an operation your code repeats is no longer a draft. It is written as a working skill, its line is added to `AGENTS.md > Common Tasks` in the same run, and the report and the "Paste this into your PR" text say what it covers, where it was learned from, and how to drop it. Nothing needs approving: before, the skill was already in use while it waited for two hand edits.
- To drop a project skill, ask the agent to remove it. It deletes the skill folder and its Common Tasks line and records the removal in `LEARNINGS.md`, so no later run writes that skill again. If you delete one by hand, add a `## Declined recipe: <skill name>` heading to `LEARNINGS.md` yourself.
- If you already have draft project skills, an update leaves them alone: they are your files. The next `/rebootstrap` offers once to remove the draft wording and add the Common Tasks line. The sentence in `AGENTS.md > Common Tasks` that told you to add a line once the team approves a draft is replaced by this release's wording when it is unchanged.
- 1.0 states what every 1.x release keeps: the update path from 0.76.0, your own files, the names of the knowledge files, and host version floors that rise only with a changelog line. It is under "What 1.x promises" in `docs/reference.md`.
- When a plan gave you design options, the commit message and the pull-request description the agent writes now carry one line saying what was chosen, over what, and why (`Design choice: ... over ..., because ...`). Before, the choice you made in chat left no trace for the reviewer. A plan that offered no options adds no such line.
- A request to build or fix is no longer treated as a design request because it contains a design word. "Implement the design the team agreed in ORD-812", "Fix the approach to caching, it throws on a miss" and "Add a refund endpoint. How would you handle a double refund?" used to get the design reminder, which says to write no code; they now get the feature or fix reminder.
- A design question now gets the design reminder even with none of the old trigger phrases: "Should we use an outbox or direct publish?", "Compare two options for ...", "Propose an architecture for ...", "Spike: evaluate ...", "What are the pros and cons of ...", "Write a design doc for ...".
- Saying "go ahead" early no longer skips the plan. When a request itself ends with a go-ahead ("Add a refund endpoint ... Go ahead."), the agent used to treat that as approval and build straight away, with no plan, no questions and no design options. It now posts the plan, with its options where the change has them, and waits; in the measured runs it also said the go-ahead had come with the request. When the go-ahead comes with your answers to the agent's questions, it builds in that turn if your answers left no design choice open, and shows the remaining options and waits if one is still open (this part was measured on Claude Code only). Measured on one .NET repository: before the change the agent built at once in 9 of 9 Claude Code runs and 3 of 3 live Copilot CLI sessions; after it, it stopped in 12 of 12 and 3 of 3. Where a choice was still open after the answers, of 3 runs one showed the options and waited, one built the other of two options it had already shown without asking again, and one built a design it had never shown; the agent decides what counts as still open, so read the plan it posts before it builds. Not measured in VS Code.
- The agent may now skip the plan only for a change it can name as one line, and it must say which line. Asked for a small refactor of three classes, with no go-ahead in the request, the previous wording let the agent skip the plan as trivial in 5 of 6 live Copilot CLI sessions; in the 6 sessions that carried the new sentence it stopped for your go-ahead in 5, and a real one-line change was still made directly in 3 of 3. On Claude Code the refactor stopped with a plan in 3 of 3 runs and the one-line change was made directly in 3 of 3. So a change across several files usually stops for the plan now, not always. Known limit, seen in every Copilot session that stopped: the go-ahead question can arrive without the plan having been shown, so if you do not see the plan, ask the agent to show it.
- Your six Copilot review agents now declare their tools (read, search and run commands), so they no longer get an edit tool; before, they got every tool. They keep a shell, which can still change files, so the descriptions no longer call them read-only. A reviewer you saw change a file is a bug to report.
- The workflow-routing reminder shown at the start of a session no longer needs a `CLAUDE.md` in your repository; it appears whenever the framework rules file is installed. The health checks (`scripts/template-checks.ps1` and the framework doctor) now also accept `.claude/rules/framework.md`, a file of two import lines, as the way Claude Code reaches `AGENTS.md` and the rules, so a repository without `CLAUDE.md` is not reported as broken for that. Nothing changes for a repository that keeps its `CLAUDE.md`. With `-HostVersions`, the doctor adds a PENDING row when your Claude Code is older than 2.1.332; it never fails the doctor.
- Claude Code 2.1.332 is now the oldest version the framework supports; the documents said 2.1.141. Run `claude --version`, and update Claude Code if it is older. `docs/enforcement-surfaces.md` (Supported hosts) and the README state the new floor.
- A change you ask for in plain words now gets the plan-first reminder, like a feature or a fix. A request that opens with change, update, make, modify, remove, delete, migrate, wire, integrate, introduce, replace, move, switch, upgrade, port or convert, or that opens "Address" a ticket, used to match no workflow, so the agent could change files before any plan; now it asks or plans first, and a change it can name as one line is still made directly. The reminder adds no workflow checklist for these requests. Two costs: an answer of yours that opens with one of those verbs gets the reminder again, and so does a non-code request that opens with one.

- When the agent names an alternative to what it would do, it now lays the choice out the same way every time: `Option A:` and `Option B:`, each with what it changes or costs, then `Recommend:` with the reason and the line "Ask if you want more detail on either." Before, the alternative it was steering you away from usually arrived as a bare "or tell me if you want X", so you had to ask what X would cost before choosing. In live Copilot CLI sessions every option carried its cost in 5 of 6 with the new sentence against 1 of 5 without, and the reply was no longer.
- `docs/getting-started.md` now says you can run the set-up command from Copilot's Agent chat in VS Code as well as from Claude Code or the Copilot command line: open the repository, type `/` and pick `/bootstrap` from the list (the framework's commands sit below the built-in ones). `/bootstrap` was started that way on VS Code 1.148; `/adopt` is in the list and has not been run there yet.
- `/adopt --headless` has now been run unattended on the GitHub Copilot command line (1.0.119), and the command file says what happened where it used to say "not checked": the run asked nothing, left your default branch untouched, and committed every proposed change, marked as a proposal for a person to accept, on the `adopt-ai-framework` branch. It was one run on a small repository; run it in a disposable environment, as for Claude Code.
- On GitHub Copilot's command line, what you type after a slash command now reaches the agent as typed. Before, `/rebootstrap full` could stop at "nothing changed" and tell you to type `/rebootstrap full`, because the word you typed arrived inside an unrelated sentence; the same could blur a request typed after `/feature` or a scope after `/review`. Nothing to do.
- If your team runs its own AI reviewer on pull requests, `docs/ci-integration.md` now lists the files that describe your repository, for it to start from, and the framework's own files it can leave out. Nothing to do unless you want to point your reviewer at that list.
- On GitHub Copilot, the agent now asks for the go-ahead in its reply, under the plan, and you answer by typing "go ahead" or "go ahead, with review". Before, it asked through the question dialog, and the dialog could open with no plan shown. Claude Code keeps its question dialog.

## 0.99.2 — 2026-11-28

**What you must do**

- Before you apply the update, read the preview's `NOTICE:` line about `.github/copilot-instructions.md`, if one is printed (the update prints it again). If it says the update keeps a file the framework shipped or generated, decide whether that file goes; the update tells an AI agent running it to ask you and not to decide. Where nobody on your team uses Copilot Chat on GitHub.com or in Visual Studio, a JetBrains IDE, Eclipse or Xcode, or Copilot code review inside VS Code, Visual Studio, a JetBrains IDE or Xcode, apply the update with `-RemoveLeftovers` to remove the file (after an update already applied without it: commit, then run it again with the switch); otherwise keep it and bring its rules in step with `AGENTS.md`. If the line says the file is yours, keep it in step with `AGENTS.md` or delete it.
- After the update, copy nothing into the `AGENTS.md` header by hand: the update does it. Only when a `NOTICE:` says the header is not in the shipped shape, copy `version` and `applied` from `.claude/framework-version.json` into it (`docs/upgrade-checklist.md`).
- A `MIGRATION:` line can ask you to remove a sentence of yours that names `/generate-copilot` or `scripts/sync-agent-files` (both retired, no successor), and a `NOTICE:` line can ask you to move a skill from behind a `.github/skills` link or to settle a kept file; do those. Read every `MIGRATION:`, `NOTICE:` and `CANT-VERIFY:` line the update prints: each one that asks for an edit names the file and what to do. The lines the update fixed need no hand step, and the closing count line itself needs nothing. This release has no other migration step.

**What your developers will see**

- An update replaces an old seeded file you never edited. If `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, `LEARNINGS.md`, `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md`, `docs/architecture-decisions.md`, `docs/wiki/INDEX.md` or `.claude/guard-allowlist.txt` is, line endings aside, exactly a text an earlier release shipped there, it gets this release's text, and a `NOTICE:` line names the commit or the saved copy under `.claude/framework-update-backup/seed-files/` that holds the original. A file that differs from every released text by anything is left alone, and the update says nothing about replacing it. Checked by the installer's tests and six simulated updates of set-up repositories; no team's repository was examined.
- An update keeps the version stamp in the `AGENTS.md` header in step. It sets `version` and `applied` to the values in `.claude/framework-version.json` and says so on a `NOTICE:` line, so `scripts/docs-sync-check.ps1` no longer reports version-stamp drift right after an update; a header in another shape is left as it is and named. Checked by the installer's tests and six simulated updates of set-up repositories; no team's repository was examined.
- An update brings old template lines in a file you edited to this release's wording. In `SECURITY_FINDINGS.md`, `FRAMEWORK-CONTEXT.md`, `docs/architecture-decisions.md` and `AGENTS.md` (`Common Tasks` and `Architecture Decisions`), a line that is exactly one an earlier release shipped there, and that tells agents to run the retired `/security-review`, to read `CLAUDE.md` as the authority or the index, or to use skills mirrored to `.github/skills`, becomes today's line. Every other byte stays, line endings and BOM included. A `NOTICE:` line names the file, how many lines changed and where the original is (the last commit, or a copy under `.claude/framework-update-backup/seed-files/`). The `Findings` placeholder row of `SECURITY_FINDINGS.md` gets the same treatment. Two lines naming `CLAUDE.md`, in `FRAMEWORK-CONTEXT.md` and `docs/architecture-decisions.md`, change only once the `Architecture Decisions` section is in `AGENTS.md` and no longer in `CLAUDE.md` (the same update moves it there, or you merged by hand); until then they stay, and a later update rewrites them. This waiting applies to lines inside a file you edited: a file that is still exactly a released text is replaced whole with this release's text in any layout. A line your team reworded, and the same text inside a fenced block or in another section, stays and is not mentioned; a shipped line one of yours leans on stays and is named. Checked by the installer's tests; the old lines were computed from every release from 0.76.0; no team's repository was examined.
- The `MIGRATION:` lines about retired names now read the text the update leaves, and name the file that holds it: `AGENTS.md` after the layout move, not `CLAUDE.md`, and no line asks you to change something the update already changed. They also flag a sentence of yours that names `/generate-copilot` or `scripts/sync-agent-files` (with or without `.ps1`): the command and the script are gone with no successor, so remove the sentence or say what your team does instead. A sentence of yours that ends with a retired name and a full stop is now caught too, and a Copilot file the framework shipped or generated is never reported for naming `/generate-copilot`, whatever mode the update runs in. Checked by the installer's tests; no team's repository was examined.
- An update removes a copy of a skill under `.github/skills/` that the retired `scripts/sync-agent-files` wrote, once the last commit or a saved copy under `.claude/framework-update-backup/github-skills/` holds it, and a `NOTICE:` line names it. A file there that is not such a copy (edited, with no counterpart under `.claude/skills/`, or identical to its original but not open for writing) stays byte for byte and is named, and so is a `.github/skills` that is itself a link or that it could not read in full (nested deeper than it reads), which it does not follow: `scripts/docs-sync-check.ps1` fails while `.github/skills` holds a file or is a link, so move what you use under `.claude/skills/` and delete the rest. `-Reinstall` does not look for copies; its own sweep deletes every file Git tracks under `.github/skills/` and names them. Checked by the installer's tests; no team's repository was examined.
- A real update whose clean-up of old framework text and copies leaves such things ends its summary with `the clean-up of old framework text and copies left <n> item|items in place, named above (<by kind>); each line above that names one says what to do with it.`, counting what the clean-up left (a Copilot file, shipped lines kept because a line of yours leans on them, retired skill lines, files named on a `CANT-VERIFY:` line, a header stamp not brought in step, `.github/skills` files, links and folders not read in full). A retired file kept because you changed it has its own `CANT-VERIFY:` line and is not in the count; `MIGRATION:` lines and the `LAYOUT:` line are not either. The count line itself needs nothing. Nothing is printed when the count is zero, and a `-WhatIf` run prints the `NOTICE:` lines but not the summary. Checked by the installer's tests; no team's repository was examined.
- On Copilot, the `/test` skill asks for the few tests that matter, as the command it points to always did.
- Asked for Angular component tests, the agent is no longer told to mock a component's own services.
- Asked to upgrade .NET, the agent asks once, before it edits, whether to add a test that starts your application (where no test does), and its close-out says whether each application no test starts was started.
- When a change fully resolves a `TECH_DEBT.md` item, the agent deletes that item in the same change and names it, where it used to only mention that the entry could go.
- In GitHub Copilot, once you run the update with `-RemoveLeftovers`, an old `.github/copilot-instructions.md` the framework shipped or generated no longer adds out-of-date rules (such as an interface for every service) beside `AGENTS.md`.
- An AI agent you ask to update the framework is told by the update to ask you whether an old `.github/copilot-instructions.md` the framework shipped or generated should go; the update never removes it on its own.
- After an update from 0.94.0 or older, the agent no longer reads old Boy Scout lines that asked for cleanup, logging, tests or a TODO on every touched file, nor Common Tasks lines for skills that no longer exist.

- **The .NET upgrade asks for a start-up test before it edits.** After an upgrade an application can build, pass its unit tests and still not start: a registration, constructor or configuration binding no longer resolves. On a green baseline, step 2 of the .NET upgrade procedure in the `dependency-audit` skill now asks the start-up test question `/bootstrap` asks, together with its SDK question, where a web host has a public type that no test starts, a test project exists and `AGENTS.md > Conventions > Testing` has no start-up test line. It first reads the host's start-up code, so the question can tell you what starting it runs outside the process (a database migration or seeding, hosted services, message consumers, outbound calls). On a yes it adds the test as `/bootstrap` does and commits everything that step changed, with its `Conventions > Testing` line, on their own before any upgrade edit, so the upgraded tree is tested for starting; a no writes the declined line, and the question is not asked again; with nobody to answer, it is not asked. For each web host that no test starts, the close-out lists starting it among what is still yours to do and says whether it was started; the close-out's own edits are committed on their own, apart from the upgrade. The Angular upgrade procedure is unchanged. Checked as text only: no agent run of an upgrade has measured it. The test it adds was measured on Claude Code when `/bootstrap` gained it.
- **The Copilot `/test` skill no longer asks for a test per category.** `.agents/skills/test/SKILL.md` said to "write tests covering happy path, edge cases, error paths", while `.claude/commands/test.md`, which it names as the single source of truth, says not to create one case for every category or public member. The skill now repeats the command's rule: the principal behavior plus only consequential error, edge, or boundary cases. Checked as text only; no agent run measured it.
- **The Angular component-test step of `add-tests` agrees with the test rules.** It said "Mock injected services" one step before telling the agent never to mock owned collaborators it can construct cheaply; it now says to inject the real services a component owns where that is cheap, and to replace one only when it is a true external boundary or its real instance is not cheap to provide. Checked as text only; no agent run measured it.
- **A change that resolves a debt item removes it from `TECH_DEBT.md`.** Until now only `/debt` deleted a resolved item: after a feature, a fix or a refactor the agent only flagged the entry for removal in its closing message, so an item fixed along the way stayed in the register until someone deleted it, although the pull-request template already asks for "Resolved DEBT items removed from TECH_DEBT.md". The closing self-review (the framework rules and `.claude/workflow.md`) now tells the agent, when the change resolves an item in full (every file the item lists), to delete the item's whole `## DEBT-NNN` block in the same change and name it, so the pull request shows the removal; an item only partly resolved stays, brought up to date, and the agent says what remains. Checked as text only: no agent run measured it.
- **An update keeps the `.github/copilot-instructions.md` the framework shipped or generated until you say it goes.** Releases up to 0.89.2 shipped that file and their `/generate-copilot` command rewrote it from your instruction file; 0.90.0 stopped both but left your copy in place, so GitHub Copilot, which by GitHub's documentation loads it on every request (beside `AGENTS.md` where it reads that file too), kept reading rules that the current ones contradict. An update now tells two framework kinds apart from a file of your own: a copy whose text, line endings aside, is one a release shipped, and a copy that opens with that command's first line ("When generating code in this repo, follow these rules. ...") or carries its `<!-- GENERATED by /generate-copilot` comment, which may hold your team's edits. It keeps either and names it in a `NOTICE:` line on every update, because GitHub lists Copilot Chat on GitHub.com and in Visual Studio, JetBrains IDEs, Eclipse and Xcode, and Copilot code review in VS Code, Visual Studio, JetBrains IDEs and Xcode, as reading that file and not `AGENTS.md`, so your team may rely on it there. The line, in a preview too, tells an AI agent that runs the update to ask you whether the file goes and not to pass the switch unless you say yes. Apply the update with the new `-RemoveLeftovers` switch (or, after an update already applied, commit and run it again with the switch) to remove it once its bytes are safe: the commit that holds it is named, or a copy is saved under `.claude/framework-update-backup/instruction-files/` (never over an earlier copy). On a first install, a first adoption or with `-Reinstall` the switch removes nothing, and a line says so. Any other file there is yours: the update keeps it byte for byte and says so in a `NOTICE:` line, and the switch never removes it. A link, a folder or a file that cannot be read there is kept with a `CANT-VERIFY:` line. A fresh install and a first adoption treat the file as before. Checked by the installer's tests; whether an agent asks was measured on Claude Code only (six headless runs: it asked in all six and removed nothing unasked); the effect on Copilot's output was not measured, and what Copilot loads where is taken from GitHub's documentation (read 2026-11-27), not observed here.
- **An update replaces the old Boy Scout Rule lines the framework wrote.** Releases from 0.76.0 shipped lines in your instruction file's `## Boy Scout Rule` section that the current template words otherwise, several of them the opposite of the current rules ("leave it cleaner than you found it" on every touched file, structured logging and `CancellationToken` on every touched file, a unit test for every public method, a `// TODO: Boy Scout skipped` comment). An update now rewrites each such line that is byte for byte what a release shipped, inside that section only: the opening line, the `Always apply` heading and each numbered item get today's text (an item keeps its number, as the 0.99.1 interface item does), and the "Apply only entries whose technology exists here" line and the **When to skip** paragraph go. A line whose wording your team changed stays and is not mentioned (trailing spaces and an item's number are not wording); the same text outside the section stays. A shipped line stays too, named in a `NOTICE:` line, when a line of your own leans on it with no empty line between: right under it (continuing it or indented under it), the 0.99.1 interface item included, or right above a shipped paragraph line. Text under a `# ` heading of your own is outside the section. To keep an old line on purpose, put it back with any change of wording: a line put back word for word is rewritten again by the next update. A `NOTICE:` line says what changed and where the original is (the commit that holds the file, or a copy under `.claude/framework-update-backup/instruction-files/`). Checked by the installer's tests only: no agent run measured the effect.
- **An update removes the Common Tasks line of a skill the framework retired.** After 0.92.0 deleted the unmodified `add-endpoint`, `add-entity`, `register-service`, `add-component`, `add-lazy-route`, `add-service` and `add-signal-store` skills, your `AGENTS.md > Common Tasks` still listed them and the update asked you to remove the line. It now removes a line that is byte for byte the one the framework shipped once no `SKILL.md` is left at that skill's folder, also in an install an earlier update already cleaned; a line you changed, and one whose skill file is still there, stay, each named in a `NOTICE:` line. Checked by the installer's tests only.
- **An update removes empty folders that retired framework files left behind, and the health check no longer fails on an empty `.github/skills`.** Updates from 0.76.0 left `.github/skills` (with empty sub-folders), `.github/prompts`, `docs/presentation` and the folders of retired skills under `.claude/skills/` in place once their files were gone, and `scripts/docs-sync-check.ps1` then failed with ".github/skills exists". An update now removes such a folder when no file is anywhere below it and neither it nor a folder above it is a link, and names each in one `NOTICE:` line; a folder that holds any file, hidden ones included, stays whole. `docs-sync-check`, and the framework checks it runs (`scripts/template-checks.ps1`), treat a `.github/skills` that holds no file and no link at any depth as absent. A dry run (`-WhatIf`) does not list these folders. Checked by the installer's and the check's tests only.

## 0.99.1 — 2026-11-26

**What you must do**

- If your team uses VS Code's Copilot harness, get everyone onto VS Code 1.146.0 or newer: on 1.144.1 none of the framework's hooks ran in a folder VS Code trusts, so the write guard was off.
- If a pipeline runs `/review` with `claude -p`, read its result the way `docs/ci-integration.md` now describes.
- In the Angular part of your repository, if you merged `scripts/ci/eslint-standards.sample.mjs`, merge the new sample again and check your lint target covers the folder your end-to-end specs live in.
- After updating, read the `NOTICE:` and `CANT-VERIFY:` lines the update prints, and review `AGENTS.md` before committing.
- If your repository has a Playwright or Cypress suite: run `/rebootstrap`, or add the `e2e` row to `AGENTS.md` › Verification Commands by hand, to get the end-to-end behaviour described below.
- Nothing else needs action: this release has no migration step.

**What your developers will see**

- A polite request phrased as a question, such as 'Would you add a retry to the HTTP client?', gets the plan gate again, and the questions `/bootstrap`, `/adopt` and `/rebootstrap` ask are in plain words.
- On Claude Code, the end-of-turn cleanup note is a warning to the developer and costs no extra model turn, and `/review`'s reviewers return in the same turn.
- The agent can no longer edit the hook scripts, `.github/hooks/hooks.json` or the guard's entry in `.claude/settings.json`; edit those by hand and review the change in a pull request.

- **A settings edit that would switch every hook off by accident is refused.** Claude Code ignores a whole settings file when one value has the wrong type, hooks and permission rules included. The write guard now refuses an agent's write that would leave `permissions`, its `allow`, `deny` or `ask` list, `env`, `model` or `disableAllHooks` with a value of the wrong type, and says which key and what type it needs. A file that is already wrong-typed can still be repaired. Checked against Claude Code 2.1.332.
- **Your end-to-end suite is recorded, so the agent uses it.** Where your repository commits a Playwright or Cypress suite and a command that runs it, `/bootstrap` and `/rebootstrap` now add an `e2e` row to `AGENTS.md` › Verification Commands: the full-run command, the same command for one spec, the configuration, a spec to copy and what a run needs. With that row, an agent changing something a user does ran a browser check before handing back in 5 of 6 measured runs (1 of 6 in an earlier measurement with nothing recorded); for a new journey it added a browser test to the suite, in the suite's own style, and ran the whole suite in 5 of 6. It installed or switched no tool in any run. The row is a prompt, not enforcement: add its full-run command to your required CI build (`docs/ci-integration.md`). Measured on Claude Code 2.1.332 with a Playwright suite; GitHub Copilot and Cypress are not yet checked.
- **Unattended `/adopt` on Claude Code: what it needs.** A one-shot `claude -p` run of `/adopt` stops at Phase 3, because Claude Code refuses the agent's write to the command's own plan file under `.claude/` and nobody is there to answer. `adopt.md`'s headless section now says so and gives the two ways through: run it interactively, or run the one-shot with permissions bypassed in a disposable clone inside an isolated environment. No behaviour changes. GitHub Copilot CLI not checked.
- **The playbook no longer says `/review` runs on every change.** The plan gate always waits for your go-ahead; the reviewers run when you answer `Go ahead, with review` or run `/review`. Nothing in your repository changes.
- **The doctor ends with one line to paste into any report about the framework.** `scripts/framework-doctor.ps1` now prints `Report line: framework 0.99.1 (dotnet), PowerShell 7.x.y, ...` as its last line: versions only, no path or repository name. It starts no other program unless you add `-HostVersions`, which also reads the Claude Code and Copilot CLI versions. `docs/getting-started.md` asks for the line with any report; add the agent and mode you used, which the doctor cannot read.
- **Setup's analysis workers now return in the same turn under a one-shot `claude -p` run.** An unattended `/adopt` could end on a worker's late reply in place of its own report; it now ends on that report. Claude Code only; interactive sessions and Copilot CLI unchanged and not checked.
- **The standards skill now checks that lint reaches your end-to-end tests.** In the Angular part of your repository the lint setup usually covers only `src/`, so a focused or skipped browser test (`.only`) committed in a Playwright or Cypress folder outside `src/` passed `npm run lint`. When `enforce-standards` makes lint part of the gate it now checks which folders the lint command reaches, adds your end-to-end folder if it is missing, and runs its "verify it fails" step in that folder too. If you already ran the skill, ask it to check the lint target again.
- **The standards lint sample now agrees with the write guard on focused and skipped tests.** In the Angular part of your repository, if you merged `scripts/ci/eslint-standards.sample.mjs` from the `enforce-standards` skill, it let through some forms the write guard already blocks: `specify.only` and `xcontext`/`xspecify`, Playwright's titled `test.fixme('…', …)`, `test.describe.fixme` and `test.skip(true)`, chained forms such as `test.skip.concurrent('…')` and `test.describe.serial.only`, and `*.test.mjs` spec files; and it failed Vitest's runtime `context.skip('reason')`, which the guard allows. Merge the sample again, and check that your lint target's file patterns cover the folder your end-to-end specs live in: the angular-eslint schematic writes `src/**` only, so an `e2e/` folder is not linted. Checked with ESLint 10 and angular-eslint 21.
- **The host versions the framework supports are now stated.** `docs/enforcement-surfaces.md` has a new "Supported hosts" table: Claude Code 2.1.141 or newer, Copilot CLI 1.0.72 or newer, and VS Code 1.146.0 or newer in its Copilot harness, each with the version it was last checked on; VS Code's Local harness has no supported version and stays instruction-only. If your team uses VS Code's Copilot harness, check that everyone is on 1.146.0 or newer: on VS Code 1.144.1 none of the framework's hooks ran in a folder VS Code trusts, so the write guard was off. The same page now records what was seen working in VS Code's own window (the write guard's deny on 1.146.0, and a queued Boy Scout finding reaching the next prompt, seen once on 1.144.1) and drops a status summary that had fallen behind. Nothing in your repository changes.
- **The guide to what the hooks enforce now says how often an agent tries to write files through the shell, where they do not look.** The scope caveat in `docs/enforcement-surfaces.md` names the usual routes on Claude Code (the Bash tool's heredoc, `sed -i` and inline scripts, as well as PowerShell's `Set-Content`), says that build feedback and the audit log miss those writes as the write guard does, and gives the measured rate: on the framework's own .NET tasks the agent sent 168 of 1,262 code writes to the Bash tool, as often with no framework installed on the two tasks run both ways (6 runs per arm), and Claude Code's own permission checks refused 141 of them before they ran, so 27 wrote files. A shell write you approve, or one an allow rule lets run, is one these hooks do not see; push-time secret scanning, recommended in `docs/ci-integration.md`, is what catches a secret written that way, where you have enabled it. No hook changes.
- **The question setup asks to confirm each risky area in your code now makes sense on its own.** When `/bootstrap` (which `/adopt` also runs) or `/rebootstrap` asks you to confirm a risky area, the question now says that it is confirming the list of risky areas the agent checks before changing code, names the file and lines, says what could go wrong and what the agent saw, and offers its answers in words (Real risk, track it; Not a risk here; Not sure), each with what it does, instead of the letters a, b and c, under a plain title rather than a code name. It no longer uses the table's own terms, such as "existing row", or names the agent made up. A team reported a question from this step it could not answer.
- **Polite requests phrased as questions get the plan gate again.** Since 0.99.0, a request such as `Would you add a retry to the HTTP client?`, `Can we fix the rounding bug?` or `Hi, could you kindly fix the null reference?` was treated as a plain question, so the agent got no workflow guidance and no instruction to post a plan and wait for your go-ahead before editing code. An action word in a question now also counts after a greeting and after `kindly`, `just`, `also`, `would you`, `will you`, `can we`, `could we`, `help me` or `is it possible to`, as it did before 0.99.0. Questions such as `Can I add a field without a migration?`, `Should we add a cache?` and `Can you explain why the build fails?` still get none. A team reported the gap.
- **Copilot's bloat and test reviewers are told to check the review bundle once, not twice.** `.github/agents/bloat-radar.agent.md` and `.github/agents/test-critic.agent.md` repeated the instruction to recompute the bundle's `manifest.json` hash; the repeat is gone and the check itself is unchanged.
- **The questions setup leaves for your pull request, and the ones `/adopt` asks along the way, now make sense on their own.** The list `/bootstrap` and `/adopt` print at the end for your pull request now gives every risky area nobody has confirmed in one entry that is never cut short: it says once what to change in `FRAMEWORK-CONTEXT.md` for a real risk and for one that is not a risk here, and that you can leave it if you are not sure, then gives each area's file and lines, what could go wrong and what the agent saw in that code. Before, each was only "Is [risk] real in this codebase?", and after an unattended `/adopt`, which lists every risky area there, some could be left off. `/adopt` now asks about a file it cannot place, and about a debt item's severity or effort, with the file, what it read and the answers in words, each with what it does; for severity and effort you can answer "Not sure", which records "unset — needs a human". Without a question box, the escape at the end of the risky-area questions now reads "Skip all: decide later" instead of "mark as unverified".
- **After an unattended `/adopt`, the list it prints for your pull request no longer says nothing is left open while decisions wait for you.** The run sent several decisions to that list without an entry for them, so it could print "No open judgment calls — the run resolved everything against your code" while they waited, and with many items some could be left off. The list now has one entry for each, never cut short, that says what to do for each answer: files the safety check held back (with the kind of reason only, never the flagged text), a choice between architecture documents that each claim to be the authority, the changes the run proposed rather than made, the places it kept your code's way over an older instruction file, files it could not place and custom commands it did not add (with a warning that nobody checked them, and nothing from their content), and debt items whose severity or effort nobody set. That last entry also lists items you answered "Not sure" for during an interactive `/adopt`.
- **Claude Code no longer takes an extra turn to answer the end-of-turn cleanup note.** When changed files in your working tree had Boy Scout candidates, Claude Code handed them to the agent at the end of its turn and the agent replied to them: one more model response each time the candidates changed, and in a one-shot `claude -p` run, such as a pipeline running `/review`, that reply became the run's output in place of the agent's own last message (in our runs, the review's table of issues was left out). The candidates are now sent as a warning for you (Claude Code documents it as shown to the user at the end of the turn; we have not yet watched it appear), and the agent is not given them; ask it to apply one you want. Copilot is unchanged: there the candidates still reach the agent with your next prompt.
- **An agent can no longer switch the write guard off with its file tools.** The guard now refuses an agent's write, edit, move or deletion of the hook scripts in `.claude/hooks/` and of `.github/hooks/hooks.json`, and a change to `.claude/settings.json` or `.claude/settings.local.json` that would drop or change the guard's own entry, or set `"disableAllHooks": true`. Other settings edits, such as adding a permission or a hook of your own, still go through, and so does fixing a settings file a merge conflict left broken, as long as the guard's entry stays. Change a hook script, `hooks.json` or the guard's entry yourself and review it in a pull request. On Copilot a GPT model's patch to a settings file is refused, so edit that file by hand there. A shell command is still not read. Also, an 8.3 short name such as `TEST_C~1.JSO` no longer exempts a hardcoded credential from the check as if the file were a test file.
- **`/review` now asks Claude Code to keep its reviewers in the same turn, and `docs/ci-integration.md` says how a pipeline should read an unattended review.** Claude Code starts reviewers in the background unless told otherwise, so the agent could write its review before every reviewer had finished and then reply again when one did; a one-shot `claude -p` run with `--output-format json` outputs only that last reply, which could be a short addition without the table of issues. Where Claude Code offers the choice, `/review` now asks for each reviewer to return in the same turn; in our checks on Claude Code 2.1.312 and 2.1.332, reviewers kept that way still ran together, and in three reviews with Sonnet on 2.1.332 the agent kept all 18 reviewer calls in the turn and each review ended on the whole report. Claude Code's own description says interactive sessions always run reviewers in the background, so there the request has no effect; we have not checked that in a session. `docs/ci-integration.md` now gives a reading that fails safe whatever the agent did: run with `--output-format json`, parse it, and pass the step only when the `result` has exactly one verdict line, an APPROVE that names no reviewer missing. Copilot CLI was not checked.
- **An update now removes the old copies of the framework rules from your `AGENTS.md`.** Releases before 0.86.0 put the `Verification Rules`, `Leanness`, `SOLID` and `Agentic Workflow` sections in your own instruction file, which updates never touched, so your agent read them on every turn beside the current rules in `.github/instructions/framework-rules.instructions.md`. An update now removes such a section from `AGENTS.md` (or from `CLAUDE.md` when that is not the two-line stub) only when its text is exactly what an earlier release shipped, and replaces the old Boy Scout item that required an interface for every service, keeping its number. Everything else in the file stays as it was. A `NOTICE:` line names what was removed and where the original is (your last commit, or a copy under `.claude/framework-update-backup/instruction-files/`); a section you had changed is left in place and named in a `CANT-VERIFY:` line, and only those need the hand step in `docs/upgrade-checklist.md`. Nothing is removed while `CLAUDE.md` does not import the framework rules file. `-WhatIf` shows the same lines without changing anything.
- **A wiki entry can now name who can confirm a fact.** For something true at run time that no code shows (how many instances of a service run and where, how a credential is delivered, which tools the build agent has, a manual set-up step), `remember-for-team` now says to draft a `context` entry with declared confidence and a `Verify by` line naming who or where confirms it, stating how a credential is delivered and never its value. `docs/wiki/_template.md` has a new optional `owner:` line for the team or role that can confirm the fact (never a person's contact details; leave it out when unknown). `docs-sync-check` now rejects an empty or repeated `owner:` line and one that holds an injection marker; entries without the line are unchanged. Only the checker was verified, on PowerShell 7; no Claude Code or Copilot run measured how well an agent drafts such an entry.
- **Specs can now list the current behaviour a replacement must keep.** When work replaces or migrates something that works today, `/design` now asks for the behaviours the new version must keep, each with its evidence and marked kept, a deliberate change (owner and reason) or a known defect not to carry, and writes them in a new optional `Current behaviour to keep` section of the spec template. Leave the section out for new behaviour. `/review` checks a spec's acceptance criteria and scope only, so it does not check this section: also write any must-keep row you want checked as an acceptance criterion. No Claude Code or Copilot run measured how well an agent fills the section; only the wording was checked.
- **The write guard no longer blocks a test login in your `e2e/` folder.** Playwright's conventional `e2e/auth.setup.ts` (also a file in an Nx `*-e2e` project or under `cypress/e2e/`) that holds a test username and password in quotes was refused as a hardcoded credential, while the same file under `tests/` passed. A folder or file whose name ends in `e2e` is now treated like `tests`: the quoted-password check is skipped there (a name that only starts with or contains it, such as `e2e-encryption/`, is still checked), and private keys and cloud or API tokens are still refused everywhere. A real password written in such a folder now passes the guard, as under `tests/`, so keep real credentials out of the repository (CI secret scanning is the backstop). You no longer need an `e2e/**` line in `.claude/guard-allowlist.txt`.

## 0.99.0 — 2026-11-23

- **`/review`'s reviewers no longer load your project's full instruction chain.** Each of the six reviewers (convention, debt, bloat, SOLID, test and security) used to start with your `CLAUDE.md`, `AGENTS.md` and the rules file, about 25,800 characters, loaded again for every one of them. They now start without those, so each reviewer's first request is about 9,200 tokens smaller (measured earlier). Measured on Claude Code only, on a set of eight seeded defects: every valid run found all eight with and without the change. A finding that only your instruction files would have enabled is not shown on that set; Copilot is not measured.

- **`/bootstrap` offers one start-up test, so an application that no longer starts fails `dotnet test`.** On a .NET repository with a web host and a test project, the first-run analysis asks you one yes/no question. On yes it adds `StartupTests.cs`, a `WebApplicationFactory` test that starts your host through one of its public types and requests one endpoint, with the `Microsoft.AspNetCore.Mvc.Testing` package; it runs that test once and keeps it only if it passes. No production code changes. If your host cannot start in a test (it needs a database or another service), every file is put back and `AGENTS.md > Conventions > Testing` gets one "not added" line; the text also tells the agent to file nothing else about it. `/rebootstrap` asks the same question once in a repository bootstrapped earlier, and Test leanness #12, `add-tests`, `/test` and `test-critic` now treat that test as testing your application. It catches a failure while the host starts or answers its first request, not one in a background service after start. Measured on Claude Code with Sonnet on one small API: the test was added, passed and went red on a start-up fault in every examined run (8 of 8 added and passing, 7 of 7 red), and an application that needs a service was left byte-identical outside the documents `/bootstrap` writes in 6 of 6, though each of those runs, on an earlier wording, also filed a debt item about the dependency. A short report about it (at most three lines, no heading) rests on 2 runs, and the "nothing else is filed" clause was not re-measured where it acts. Not yet measured on Copilot. Angular gets no start-up test yet.
- **A new `/address-comments` command handles pull-request review comments.** Asked to address the review comments on a pull request, your agent now reads every open comment, checks each claim against the code before editing, and proposes Fix, Decline with the evidence, Defer, or Ask; it waits for you wherever a comment is declined, deferred or asked about, makes only the fixes, and reports one line per comment with a reply you can post. A comment asking for more tests or another edge case is checked for whether that case can occur before it is fixed or declined. It does not post replies, resolve threads or push unless you ask. Measured on Claude Code only; Copilot CLI and VS Code are not yet verified.
- **Approving a draft project skill also clears the draft markers in its reference files.** The `## After review` paragraph `/bootstrap` writes into a draft skill now names the draft wording to delete in the skill and in each of its reference files (such as a "(draft, pending PR review)" title or a "Not team-approved policy." line), so an approved skill no longer keeps draft markers in `references/`. Drafts already written keep their old paragraph; delete those markers by hand when you approve one.

- **A stale warehouse map is corrected from the code, unasked.** When your agent reads code that contradicts a row of `docs/warehouse-map.md`, it now replaces that row with what the code shows, cites the file and dates the change in the map's Coverage; it never replaces a row it did not verify in code.

- **The warehouse map check now compares content, not file times.** `scripts/warehouse-map-check.ps1` used to call `docs/warehouse-map.md` current when a table had been deleted or renamed since the map was written, and stale in a fresh clone of an unchanged commit. A full `/map-warehouse` pass now records a digest of the warehouse files in the map's first line, `<!-- warehouse-map full pass: <time> digest=<16 hex> -->`, and the map reads current only while the files still match it; the time is kept for readers and no longer counts. **Every existing map reads `stale` once, until its next full pass records the new line.** Until then, a stale map makes `add-warehouse-load` step 1 and Verification Rule 11 run a scoped `map-warehouse` pass on the objects the task touches; run `/map-warehouse` once to end that.

- **The end of a plan now asks for your go-ahead as a question, with a review you can choose.** Where your agent has a question tool, it posts the plan and then asks one question with two options, `Go ahead` and `Go ahead, with review`; a plain go-ahead means no review, and the review runs only when you pick it or ask for it. On a change that carries risk, the review option comes first, marked recommended, and a third option offers the design the agent did not recommend. On a security-sensitive change the security gate still runs first, and the review follows it, never in its place; if the gate asks for changes, the agent may check with you before running the review. Where the host has no question tool, the plan ends with a one-line offer instead. Measured on Claude Code only; Copilot CLI and VS Code are not yet verified.

- **The write guard now reads a `NetworkCredential` password and a URL password.** `new NetworkCredential(user, "…")` (any first argument) and a quoted URL such as `"amqp://svc:…@host"` with a password in it are refused like any hardcoded password; a README-style `user:pass@` or `user:password@`, a published default such as `guest:guest@`, and a URL whose password is a variable or a placeholder stay allowed. The forms the guard leaves to your CI secret scanning (a `Dictionary` initializer, `SetEnvironmentVariable`, VB, `string.Join`, a `??` fallback and others) are now listed once in `docs/enforcement-surfaces.md`, and `docs/ci-integration.md` points to that list.

- **The write guard now reads a property, raw-string, template and piece password.** A hardcoded password written as `public string Password { get; set; } = "…"` or `Password => "…"`, `var password = $"…"`, a C# raw string `"""…"""`, a TypeScript `password?: "…"` or backtick template, or as `";Password=…"` joined after a variable (`"Server=" + host + ";Password=…"`) is now refused like a plain `password = "…"`. A message, a mask, an interpolation of variables only (`$"{config.Secret}"`) and a Markdown code span stay allowed.

- **The write guard no longer blocks a masked connection string.** A `"Password=****;"`, `xxxx`, `NULL` or `redacted` piece joined to another quoted literal was read as a real password and refused the write; a password value that is only asterisks (three or more), only `x` or `X` (three or more), `NULL`, `redacted` or `hidden` (bare or in `[ ]`) is now treated as a mask. A real password beside a mask is still refused.

- **An update no longer drops the exemplar line from a disabled skill.** A "For a concrete current instance" line you added to a skill's `SKILL.md` was kept by the update that moved the skill to `.claude/disabled-skills/`, then lost on the next update; every update now keeps it there, and when you re-enable the skill.

- **The write guard now refuses a write it cannot fully read, instead of letting it through.** A tool call whose JSON repeats a key in a different letter case or has an empty key, an `apply_patch` section header behind a byte-order mark (U+FEFF), and a patch section with a second `*** Move to:` line used to pass unchecked; the guard now blocks them, and the agent resends the call cleanly. Calls that are not writes are unaffected.
- **The write guard now reads VS Code agent mode's insert-edit, notebook-edit and multi-replace tools, and Claude Code's `MultiEdit`.** A secret, or an edit of `.claude/guard-allowlist.txt`, written through the text those tools carry (`code`, `newCode`, each `replacements` or `edits` item) used to pass unchecked; the guard now checks each item against its own file and blocks a call of more than 200 items. Recognised by the shape of the call, checked against the VS Code 1.146 tool definitions, not a live hook event.

- **Windows PowerShell 5.1 is no longer supported: every developer machine and every CI agent that runs the framework's
  hooks or checks needs PowerShell 7.** Install it (`winget install --id Microsoft.PowerShell`), then open a new terminal so
  `pwsh` is on `PATH`. Without it, on Claude Code the write guard refuses every `Write`, `Edit` and `NotebookEdit` ("The term
  'pwsh' is not recognized") and the other hooks do not run, as Copilot already refused every tool call; the installer, run
  with `powershell.exe`, stops with one line and changes nothing (exit 4), so run the same command with `pwsh`; and
  `scripts/framework-doctor.ps1` fails its `Wired hook shell` row (exit 1) when `pwsh` is not on `PATH`, and under
  `powershell.exe` stops with one line (exit 2). A CI job that runs `docs-sync-check` with `shell: powershell` or
  `powershell.exe` must run it with `pwsh`. If `.claude/settings.json` ran the hooks under Windows PowerShell 5.1, as the
  installer wrote it on a machine without `pwsh`, the update switches it to PowerShell 7, keeps your own keys (`permissions`,
  `model` and the like), `env` variables and hook entries, deletes an unmodified `.claude/settings.windows.json`, and
  prints a `NOTICE` saying so. An edited
  `settings.windows.json` stays, named in a `CANT-VERIFY` line: delete it once nothing of yours in it is needed.
- **An update keeps your own `env` variables and hook entries in `.claude/settings.json`.** It kept only your own
  top-level keys (`permissions`, `model` and the like) and replaced `env` and `hooks` whole with the release's, so a
  variable or a hook you had added was dropped, with one `NOTICE` per key, and was left only in your last commit and
  the local `.claude/.state/settings.json.pre-update`. Now each `env` variable the release does not set, and each hook
  entry whose command no release of the framework registered, is carried into the refreshed file unchanged, under its
  event and matcher (in the release's group of that matcher when it has one), even when its script sits in
  `.claude/hooks/`. A `NOTICE` names what was carried: variables by name, never by value, and hook entries by event and
  matcher. The framework's own entries, from any earlier release, its Windows PowerShell 5.1 and Bash ones included, are
  replaced by this release's, and an `env` variable the release sets keeps the release's value, with a `NOTICE` naming
  yours. A change of yours to the framework's own entries (a raised timeout, a narrowed matcher, a copy under another
  matcher, a removed group) is replaced too: the update compares them with what the release in
  `.claude/framework-version.json` shipped and names each event and matcher that differs in a `NOTICE`; your version
  stays in `.claude/.state/settings.json.pre-update` and your last commit. Make such a change as an entry with a command
  of your own. Nothing to do; if an earlier update dropped yours, copy them back once from
  `git show <commit before that update>:.claude/settings.json`.
- **An update no longer copies a file of yours that your last commit already holds.** It saved a copy, below
  `.claude/framework-update-backup/`, of every file of yours it replaced or removed: a file at a path the framework now
  owns, your skills, a disabled skill's files and the `CLAUDE.md` and `AGENTS.md` the layout move replaced. Those copies
  were easy to forget and to commit. Now, when
  your last commit holds a file exactly as it is on disk, the update copies nothing: the `NOTICE` or `LAYOUT` line about
  that file names the commit and the `git -C <your repo> show <commit>:./<path>` command that prints your version (or,
  where Git writes the file with other line endings than it stores, as with `core.autocrlf`, the
  `git -C <your repo> checkout <commit> -- <path>` command that puts it back as it was), and
  one `recover from Git:` line gives `git diff --stat <commit>` to list what the update changed and
  `git checkout <commit> -- <path>` to restore a file. A file that commit does not hold is still copied as before, to
  a folder Git ignores: one you gitignored, one Git is told not to see the changes of (skip-worktree or
  assume-unchanged), one with uncommitted edits (an update with `-AllowDirtyTree`), and every file in a folder without
  Git. Your `.claude/settings.json` is still copied to `.claude/.state/settings.json.pre-update` before each update, as
  before. Copies an earlier update left are not touched: keep what you need from them, then delete them.
- **`framework-doctor` no longer fails on a Bash hook of your own.** An update now keeps your own hook entries, and the
  doctor read any of them that runs Bash (`bash .claude/hooks/lint.sh`, say) as a retired framework hook: it reported
  `[MISSING] Hook registration topology` and exited 1 on every run. The row now fails only for a Bash command that an
  earlier release of the framework registered, which an update replaces with this release's. Nothing to do.
- **On Copilot, the workflow rules now reach a session's first prompt.** In VS Code's Copilot harness the rules `route-prompt`
  adds to each prompt (the routed workflow's steps, the plan gate and the security-pass reminder) reached every prompt except a
  session's first, whose hook output VS Code replaces with its own workspace listing. `session-start` now reads that first prompt,
  routes it the same way and adds those rules to the session preload; in VS Code 1.146.0, in a .NET repository, they reached the
  model's first request in 6 of 6 sessions. They did not make the security pass reliable: on a payments change asked for in a
  first prompt and approved in advance, the agent ran `security-gate` in 1 of 6 sessions, so ask for `security-gate` by name on
  such a change. On Copilot CLI, which already passed them on, a session's first prompt now carries the rules twice. Claude Code
  is unchanged.
- **On Claude Code the framework's hooks keep running after the agent changes directory.** Claude Code starts a hook in the
  session's current directory. Once the agent had run `Set-Location` into a subfolder with the PowerShell tool, none of the six
  hooks started, and nothing said so: no write guard, build feedback, prompt rails, Boy Scout nudge or audit line for the rest of
  the session (seen on Claude Code 2.1.312; the `"cwd": "."` on each entry is read by Copilot, not by Claude Code). Each command
  in `.claude/settings.json` now returns to the session root before it runs. Nothing to do: an update rewrites the file.
- **On Claude Code a write guard that cannot start now refuses the write.** On a machine without PowerShell 7 that uses
  `.claude/settings.json`, the guard's command exited 0 and every write went ahead unchecked. It now exits 2, so `Write`, `Edit`
  and `NotebookEdit` are refused ("The term 'pwsh' is not recognized") until PowerShell 7 is installed (see the first entry).
  The guard entry also sets `"onFailure": "block"`, which Claude
  Code 2.1.295 and later act on, so a guard script that is missing, or one that times out, refuses the write as well. Copilot
  already stopped in the same case. `docs/enforcement-surfaces.md` ("Before any hook can be guaranteed") has the detail.
- **The pre-`/bootstrap` defaults instruction is now visible text in `AGENTS.md`.** It sat in an HTML comment, and Claude Code
  strips block comments from instruction files before the model reads them, so it saw only the line saying the defaults apply.
- **`docs/enforcement-surfaces.md` says two things it did not.** VS Code documents its Local harness as deprecated, to be removed
  in February 2027. And the per-prompt reminders on Copilot are delivered in practice but not by contract: GitHub's hooks
  reference says the output of a prompt hook is dropped, so a later Copilot release may stop delivering them.
- **`-Reinstall` no longer says a commit keeps an earlier archive you have edited since.** When `docs/pre-adoption/AGENTS.md`
  or `docs/pre-adoption/CLAUDE.md` was already there, `-Reinstall` stopped, as it should, and told you to move the file or
  delete it because your last commit kept it. It said that for any file Git tracked, including one with an edit you had not
  committed, so deleting it as told lost that edit. It now compares the file with the commit and, when they differ, tells
  you to move the file out of the repository instead. If it cannot read the file, or Git cannot give it the commit's copy,
  it says it could not compare them and exits with code 4, rather than telling you no commit holds the file. The stop changes
  nothing in your repository, as before.
- **`framework-doctor` now fails while `disableAllHooks` is set, and no longer reads a status line as a hook.** With
  `"disableAllHooks": true` in `.claude/settings.json` or `.claude/settings.local.json`, Claude Code runs none of the
  framework's hooks, the write guard included, yet the doctor reported every check OK and exited 0. It now reports
  `[MISSING] Hook registration topology`, naming the file, and exits 1. A `.claude/settings.local.json` that is not plain JSON
  (a comment or a trailing comma counts) reads `[CANT-VERIFY]` and exit 2, because whether it disables the hooks is unknown.
  The doctor also read every `command` in `.claude/settings.json` as a hook, so a `statusLine` that runs `bash` was reported
  as a retired Bash hook registration, with exit 1, on every run; it now reads only the commands under `hooks`. Nothing to
  do, unless you set `disableAllHooks` on purpose: then the doctor fails until you remove it.
- **On VS Code 1.146.0 your hooks run in Copilot's harness in a folder VS Code trusts.** 0.98.4 told you that VS Code
  1.144.1's Copilot harness ran none of them in a trusted folder (microsoft/vscode#345931), so it was instruction-only there.
  On VS Code 1.146.0 they ran in trusted folders, in sessions started from the Chat view and otherwise (checked on 2026-11-13
  and 2026-11-14 in a .NET repository), and the write guard blocked a key-shaped write. If your VS Code is older, update it.
  A past run does not promise the next release: after each VS Code update, read the doctor's `Copilot hook liveness` row and
  run its write-guard canary. Let the agent choose the 16 characters after `AKIA`: VS Code's chat masks a key typed into
  the prompt, so a pasted key never reaches the hook. `docs/enforcement-surfaces.md` and the doctor row now say this.
- **`dependency-audit` now scans without a command you recorded.** It ran only a scan command your repository already
  showed and reported every scan as not available otherwise, which on most repositories meant nothing was scanned. Once
  it has found a `*.csproj` or NuGet manifest, it runs `dotnet list package --vulnerable --include-transitive`,
  `--deprecated` and `--outdated`; once it has found an npm manifest, it runs the audit and outdated commands of the
  package manager your one committed lockfile shows (`package-lock.json` means `npm audit` and `npm outdated`). It names
  the file it relied on, and with no lockfile, or more than one, the npm scans stay not available. These are read-only
  but may contact your package feed or registry. A scan command your repository already records is still used
  instead, and the agent still does not guess install, build, test or restore commands.
- **An approval or a question no longer loads the feature plan gate, and common words no longer load the security rails.**
  `yes, go ahead and implement the plan` and `What does the build pipeline do?` were routed as a new feature and injected
  the plan gate into the agent's context. A bare approval now gets none, but a new request after one (for example
  `ok, now add an endpoint that returns orders`) still gets its guidance. In a question, an action word now counts only as
  the first word or after `please`, `can you` or `could you`. `concurrency`, `CancellationToken` and `load balancer` no
  longer match `currency`, `token` and `balance`; `token`, `tokens`, `access_token` and `id_token` still do.
- **`/review` merges duplicate findings, uses one severity scale and names any reviewer that did not return.** Findings on
  the same `file:line` become one row naming every reviewer; severities read `blocker`, `should-fix` or `note`, and the
  verdict line gives the blocker count, the reviewers that returned and those missing, so a lost reviewer is never an
  unspoken approval. Existing debt entries and justified bloat do not block. The bloat check no longer flags a controller
  that only delegates to a service, no longer flags a change for adding many lines per file, and flags commented-out code
  at more than one line, as your `AGENTS.md` says.
- **`/bootstrap` and `/rebootstrap` no longer write where a committed credential sits.** The hazard row for a key, token,
  password or connection string found in the repository names only its folder, with the kind of credential and the action
  (rotate it, remove it from history, load it from configuration); the file, line and value are told to you in chat only.
  A credential in a file at the repository root gets no row, only the chat message and the run's final report.
- **Removing the framework by hand no longer leaves hook calls behind.** `docs/upgrade-checklist.md` now lists the steps:
  delete the framework-owned paths, remove the framework's hooks from `.claude/settings.json`, remove its import from
  `CLAUDE.md`, delete `.claude/.state/` and the audit log, then check that `git grep ".claude/hooks/"` prints nothing. It
  also says what installer exits 2, 3 and 4 mean, and that an exit 3 can come after files were written.
- **An update no longer replaces your edit to a framework file unannounced.** An edit not yet committed (an update run with
  `-AllowDirtyTree`) is copied below `.claude/framework-update-backup/files/` first, and the update names the file and the
  copy. An edit your team committed after the last framework install is named with the `git show` line that prints your
  version back. An edit committed together with the install is not seen, and a repository with no Git commit gets one line
  saying edits could not be checked, and no copy.
- **Your team can stop the write guard flagging text that only looks like a secret.** List such files in
  `.claude/guard-allowlist.txt`, one path or glob per line (a translation file whose `password` key says "Enter your
  password", a label map, a Key Vault reference): the guard no longer checks them for keys or credential literals, but still
  blocks suppressed warnings and skipped or focused tests there. Install creates the file with comments only, and an update
  never replaces it (it writes the comments-only copy again only if the file is missing). The agent cannot write, edit or
  delete it, not even to remove a line, so your team changes it by hand and reviews it in a pull request. A real
  secret written to a listed path is not blocked, so keep secret scanning on every push.

## 0.98.6 — 2026-11-13

- **The installer says when your framework clone is not at a release tag, and an update's plan shows which files it changes.**
  Run from a clone left on `master`, the installer printed "no release newer than" the last release and stamped that
  version, though the checkout held unreleased changes. Its `source:` line now adds that the checkout is not at the release
  tag and prints the `git checkout` command that gets the release. An update also listed every framework file as
  `PLAN replace`, so a file you had edited, which the update writes over, looked the same as the ones it left as they were.
  A file that already holds the release's text (line endings aside) is now listed as `PLAN unchanged`, and the
  `PLAN replace` lines are the files whose text changes: the release changed them, or you had edited them. The update
  itself is as before, so read the `PLAN replace` lines before you commit.
- **With an adoption still pending, `-Reinstall` now tells you when it replaces a hand-edited `AGENTS.md` mirror.** If your
  `AGENTS.md` still opened with the `GENERATED FILE` banner, `-Reinstall` moved your `CLAUDE.md` text into it and replaced it,
  writing no backup, and said only that the commit held the originals. The `LAYOUT:` line now says that any hand edits to
  the mirror are not carried into the new `AGENTS.md`, and prints a `git -C '<your repository>' show <commit>:./AGENTS.md` command that
  reads them back from any folder, so you can carry the ones you keep.
- **An update that stops partway no longer loses the "For a concrete current instance in this repo" line of your skills.** An
  update replaced a skill's `SKILL.md` with the framework's copy first and added your line back in a later step, so if it
  stopped in between (a file held open by another program, or the `SKILL.md` itself unwritable) the printed re-run found no
  line to keep, and it survived only in `.claude/framework-update-backup/`. The update now writes each such `SKILL.md` once,
  with your line already in it. If an earlier update lost yours, copy it back from that backup folder.
- **A `-Reinstall` stopped by a file it could not delete now prints a restore command you can paste as is.** The command named
  your repository's folder in double quotes, so in PowerShell a `$` in the folder's path was read as a variable: the command
  restored nothing, or ran against a different folder. The folder is now in single quotes, and every printed restore and re-run
  command also doubles a typographic apostrophe (`’`) in it, which PowerShell reads as a quote too.

- **A brownfield install no longer moves your own documents and scripts off the framework's paths without asking.** If Git tracks
  a file of yours at a path the framework owns outside its agent folders, such as `docs/getting-started.md`, `docs/reference.md`,
  `scripts/metrics.ps1`, `tests/evals/README.md` or `.github/PULL_REQUEST_TEMPLATE.md`, the installer now stops before changing
  anything (exit 4) and names each one. Every update replaces those paths, so a copy moved to `docs/pre-adoption/` and put back
  would not last. Rename or move them, commit that, and re-run; or re-run with `-AllowMoveAside` to have them moved to
  `docs/pre-adoption/` as before. Your AI tooling (`CLAUDE.md`, `.claude/`, Copilot instructions) is still moved for `/adopt` as
  it was.

## 0.98.5 — 2026-11-10

- **`-Reinstall` now replaces an old `AGENTS.md` and `CLAUDE.md` too, and hands your project text to `/adopt`.** A reinstall kept
  them as the old release wrote them: skills this release no longer ships listed under Common Tasks, the old Boy Scout and SOLID
  wording, and text about a generated `AGENTS.md` mirror. It now moves each one that differs from this release's to
  `docs/pre-adoption/`, byte for byte, installs this release's, and ends by naming `/adopt`, which merges your project text into the
  new `AGENTS.md` for you to review. If an earlier adoption's `docs/pre-adoption/AGENTS.md` or `CLAUDE.md` is still there, it stops
  before changing anything and says so: move it out, commit that, and re-run. While an earlier adoption is still pending, it leaves
  both files as they are and says so on a `LAYOUT:` line.
- **`add-warehouse-load` now records what it built in your warehouse map.** A fact or dimension added through the recipe was
  missing from `docs/warehouse-map.md` until someone re-ran `map-warehouse`, so the next task found the map silent on your newest
  objects. The recipe's last step now adds the map's inventory, relationship and loading rows for the objects the change created,
  corrects the cells of existing rows the change made untrue, and adds a dated Coverage line, in the same diff as the load, for
  you to review. It records only what the change itself established: what the agent merely read is left out, and a row that is
  wrong for another reason is reported to you, not rewritten. It never creates a map. A map with no
  `<!-- warehouse-map full pass: … -->` line (one written before 0.96.0) is left alone and the agent says so, because a row added
  to it would make the freshness check read the whole map as current; run `/map-warehouse` once to stamp it.
- **A GitHub Actions workflow you delete now stays deleted.** Only GitHub Actions runs
  `.github/workflows/docs-sync-check.yml`, so in a repository on Bitbucket with Bamboo or Jenkins it does nothing, and every
  update put a deleted copy back. Once you delete it and commit that, an update leaves it deleted and prints a `NOTICE:` line
  naming the copy in this release to restore it from; `-Reinstall` installs it again. Your required build there is the Bamboo plan or Jenkins job
  `docs/ci-integration.md` describes.
- **`/bootstrap`, `/adopt` and `/rebootstrap` now ask for the follow-up on a committed credential.** A hazard row recording a
  password, key, token or connection string committed to your repository went into `FRAMEWORK-CONTEXT.md`, and nothing asked
  anyone to act on it. The paste-into-your-PR checklist now opens with one question: has it been revoked or rotated, and has
  whoever handles security incidents for your team been told? It names no path or value. Nothing is written to
  `SECURITY_FINDINGS.md`, which is not where a credential incident belongs.
- **`/feature` checks your debt register itself, and the register has one format.** `/feature` told the agent to start the
  `debt-radar` reviewer before planning, but that reviewer only works inside `/review`, so the step found nothing. `/feature` now
  reads `TECH_DEBT.md` for entries that name the files or area you are changing. The `perf` skill now adds a finding as a
  `## DEBT-NNN` block, the format `/bootstrap` and `/debt` already write, instead of a table row, and the `TECH_DEBT.md` a new
  install creates shows one example block. An update does not change your own `TECH_DEBT.md`. The pull request template no
  longer offers "skip reason noted in code", which the bug-fix rules forbid.
- **The guides now say exactly what the write guard blocks.** `docs/getting-started.md`, `docs/reference.md` and
  `docs/playbook.md` said a write that adds "a hardcoded secret" is blocked; the guard matches the credential formats
  `docs/enforcement-surfaces.md` lists, so they and the distribution's README now say that; your required CI build with secret
  scanning is the gate for every other credential shape. The briefing deck and talking points no longer mention `/impact`,
  publishing to Bitbucket Code Insights or a generated Copilot digest, none of which this release ships, or a "measurable"
  impact; the metrics slide now shows what `scripts/metrics.ps1` reports, a current-state snapshot.
- **An update keeps your own settings.** Updating wrote this release's `.claude/settings.json` over yours, so a committed
  `permissions.deny` rule, a `model` or a `statusLine` you had added was gone afterwards. The update now carries every
  top-level key of yours that the release does not set into the refreshed file, unchanged, and a `NOTICE` names them. For
  `env`, `defaultShell` and `hooks` the release's value still wins, and a `NOTICE` names each value of yours it replaced (an
  `env` variable by name, never by value); your own `hooks` entries are not merged, so re-apply them from
  `.claude/.state/settings.json.pre-update`. A file that is not strict JSON (a comment, a trailing comma) carries nothing, and
  the `NOTICE` says so. Commit the result; `docs/upgrade-checklist.md` step 6 has the details.
- **The write guard no longer refuses an edit that only keeps a suppression or skipped test already in the file.** An edit,
  patch or whole-file write that carried an existing `#pragma warning disable`, `[Fact(Skip=...)]`, `eslint-disable`,
  `@ts-ignore` or `xit` through unchanged was refused as adding one. The guard now compares each with the text the write
  replaces, or the file on disk, and lets an unchanged one through. It still blocks one that is new or changed (`disable
  CS0618` to a bare `disable`, `@ts-ignore` to `@ts-nocheck`, a rule dropped from an `eslint-disable`) and a write that keeps a
  disable but drops the `#pragma warning restore` or `eslint-enable` closing it. An edit to the code after one on the same
  line, such as a method declared on the `[Fact(Skip=...)]` line, still counts as a new one. Focused tests and tautological
  assertions are judged by the new text alone, as before. `docs/enforcement-surfaces.md` lists what still passes.
- **The write guard now refuses a hardcoded password in a connection string written straight into code, and in more
  TypeScript forms.** A password in `UseSqlServer("…;Password=…")`, `new SqlConnection("…")`, a connection string assigned
  to a variable or built from `"…;" + "Password=…"` pieces or `sb.Append("Password=…;")`, a Service Bus `SharedAccessKey=`,
  a verbatim `@"…"` value, `config["Password"] = "…"` or a typed field such as `password: string = '…'` was written without
  a word. The guard now reads a quoted one-line literal with two or more `;`-separated pairs, or a `Password=` pair that is
  one piece of a longer string. It does not read that pair in a literal of its own, such as a log message, a value that
  opens with `{`, `$` or `@` (an interpolation hole, a variable, a SQL parameter such as `SET Password=@Password`), the
  Service Bus emulator's published key, or a placeholder such as `<from-vault>`. A write holding more than 500 password
  values is blocked with a message to write it in parts. A redaction mask appended to a `StringBuilder`, or SQL text joined
  from pieces, can be refused; `docs/enforcement-surfaces.md` lists these and the forms it does not read, such as a literal
  spanning lines, a host variable between the pieces or the computed key `{ ['password']: '…' }`. Your CI secret scanning is
  the gate for those.

## 0.98.4 — 2026-11-04

- **`docs/enforcement-surfaces.md` now says that VS Code 1.144.1's Copilot harness runs none of your hooks in a folder VS Code trusts.** Measured on
  2026-11-03: in trusted folders the write guard, build feedback, per-prompt rails, session preload, Boy Scout nudge and audit line all stayed
  off, from the Chat view or otherwise, while in folders VS Code had not trusted every hook ran. It is reported to VS Code as
  microsoft/vscode#345931. Until a VS Code release fixes it, treat that harness as instruction-only: `AGENTS.md` and the framework rules
  still reach the agent. Nothing for you to change in your repo; this concerns VS Code's Copilot harness only.
- **The doctor no longer calls Copilot's hooks live because another agent's hooks ran.** Its `Hook liveness` row went green when any
  agent's session-start hook ran, so a repo used with Claude Code and with VS Code's Copilot harness (whose hooks do not run in a
  trusted folder, above) looked enforced on Copilot too. A new `Copilot hook liveness` row reads a record only Copilot's own
  session-start writes, and says plainly when Copilot has not run your hooks here; `Hook liveness` now says it covers any agent.
- **`docs/reference.md` now says the framework ships no index of your code, and what to use instead.** A team asked whether a
  semantic or symbol index of the repository is needed. None ships: it would be one more committed file that goes stale on every
  change, and your agent already searches the code itself (Claude Code's tools, Copilot's workspace index). `AGENTS.md >
  Repository Structure` says where each kind of change goes and `/rebootstrap` updates it after a structural change;
  `docs/wiki/INDEX.md` holds your scoped claims. Nothing for you to change.
- **No skill writes warehouse reporting views or procedures for you yet, on purpose.** A team expected `/map-warehouse` to bring
  skills for adding facts, dimensions, reporting procedures and Power BI reports. Facts and dimensions are `add-warehouse-load`'s.
  For a reporting view or procedure, map the tables it reads with `map-warehouse` and write it under that skill's "Querying this
  warehouse" rules, on the joins the map proves. Power BI authoring is out of scope. If a reporting view or procedure written this
  way comes out wrong or fails to publish, or your team keeps repeating the same steps for one, report it: that is what would
  change this.
- **Build and type-check feedback now reaches the agent for files under a folder with an accented name, on any Windows console.** The
  post-write hook read the event the agent sends in the console's code page, so on the code pages a default Windows console uses (437,
  850, 1252) a written file under a folder such as `Müller\` arrived as a path that does not exist, and a broken build or type-check
  after that write was never reported. It now reads the event as UTF-8, as the prompt, session-start, audit and write-guard hooks
  already do; the console's own code page is left as it was.
- **The review's test-weakening check and the framework checks now work in a OneDrive folder and at a path with `[` or `]`.** `/review`
  stopped with "cannot examine" when its review snapshot sat under a OneDrive folder, because the scanner took the folder for a link; it
  now refuses only a real junction or symbolic link. `template-checks` (run by `docs-sync-check`) stopped before any check when your
  repository's path held a `[`, and on Windows PowerShell 5.1 it then reported `AGENTS.md` and the hooks missing; it now runs every
  check there as it does at any other path. Nothing for you to change.
- **The rebootstrap baseline no longer rests a convention on an empty file, and names it.** A zero-byte file a convention's evidence
  matched was recorded as if it supported that convention. `/bootstrap` and `/rebootstrap` now leave it out of the baseline and list it
  on an `EMPTY` line, and `/bootstrap` adds a `TECH_DEBT.md` item for it (delete the file or give it content) unless your register
  already names it. A file that later gains content makes `/rebootstrap` recheck the conventions that match it. Your existing baseline
  still reads; a convention whose recorded evidence included an empty file is rechecked once.
- **The write guard again refuses a hardcoded credential under a key name in Turkish casing.** On a machine set to Turkish, upper-casing
  `api_key` gives `APİ_KEY` (a dotted capital İ) and lower-casing `API_KEY` gives `apı_key` (a dotless ı); since 0.98.2 the guard let a
  literal under the dotted form through, and it never caught the dotless one. Both are now refused like `API_KEY`, and so are
  `ConnectionString` and `ConnectionStrings` cased the same way. Nothing to do.
- **The write guard recognises your test files again when the repository is opened through a network path, and checks more spellings
  of a file name.** With the repository at `\\server\share\...` or `\\wsl.localhost\...`, 0.98.3 treated every test file as source and
  refused its sample credentials; the share is now read as the repository's drive. A `.cs`, `.spec.ts` or similar name written with a
  trailing `\`, `\.` or `\x\..`, or through its short 8.3 name (such as `APPSPE~1.TS` for `app.spec.ts`), now gets the same checks as
  the plain name. A JavaScript or TypeScript file whose own name ends in `~` and a number is checked as a test file. Nothing to do.
- **The write guard now checks notebook cells.** Claude Code edits a Jupyter notebook cell with its own notebook tool, which the guard
  was not registered on, so a key or token written into a cell was not caught. The guard now reads the cell's new text and blocks it like
  any other write; deleting a cell is not checked, so you can still remove a leaked key. Nothing for you to change; an update brings the
  new `.claude/settings.json` registration.
- **An update keeps your ignored files ignored even when `GIT_LITERAL_PATHSPECS` is set in your environment.** With that variable set
  (or `GIT_GLOB_PATHSPECS`, `GIT_NOGLOB_PATHSPECS` or `GIT_ICASE_PATHSPECS`), Git matched none of the installer's exact-path questions.
  An update could rewrite `.claude/.gitignore` and leave a file that your own line there had ignored, a local token file say,
  committable without a word, and `scripts/review-scope.ps1` captured nothing for a path-filtered review. Both now run Git without
  those variables. Your shell keeps them.
- **On Windows PowerShell 5.1 without long-path support, an install or update whose files would reach 260 characters now stops before
  changing anything.** It used to read such a path as missing, then stop partway through copying with "Could not find a part of the
  path". It now names the longest path and tells you to run the installer with PowerShell 7 (`pwsh`), turn on Windows'
  `LongPathsEnabled` setting, or move the repository to a shorter path. PowerShell 7 was never affected.
- **A stopped install or update prints a re-run line that works, and says more about files Git is told not to see.** A `-Reinstall`
  that stopped partway, or a fresh install stopped early, printed a re-run without the `-AllowStackChange`, `-AllowOutdated` or
  `-AllowDowngrade` you had given, so following it was refused; it now carries them. When `-Reinstall` refuses a file marked
  skip-worktree, it prints one `git update-index` command per flag: the single command it printed before cleared only one. A write the
  update could not make after its main copy (a disabled skill's files, the move of `CLAUDE.md` into `AGENTS.md`, the Windows PowerShell
  settings switch and others) now stops with exit 3 and the re-run line, not a raw error. An update that saves a copy of a file Git is
  told not to see your changes to (skip-worktree or assume-unchanged) names that copy: no commit holds its content, and checking out a
  branch that tracks the same path overwrites it without a warning, so move it out of the repository first. The warning about such
  files also names `CLAUDE.md` and `AGENTS.md` when the update rewrote them, and a fresh install in a repository where Git could not be
  run says it could not check, instead of saying nothing.

## 0.98.3 — 2026-10-31

- **A fresh install that stops partway no longer tells you to delete files, and says what its re-run will do.** When a held file or
  a folder that refuses writes stops the copy, the installer names the file and how many were written. Stopped before
  `.claude/framework-version.json` was written, it said to delete "the files this run copied" without naming them; deleting by
  folder could remove your own files beside the framework's. It now says to re-run the installer, which installs fresh again and
  leaves your files alone. Stopped after that file, it printed an update's re-run command with `-AllowDirtyTree` already added and
  said the changes Git shows are the run's own, though a fresh install does not check your Git tree first and an uncommitted
  edit of yours may be among them. It now prints the command with only the options you gave, tells you to review `git status`
  first, and says the re-run (an update) refuses a Git tree with uncommitted changes, so add `-AllowDirtyTree` only after that
  review. That re-run reports itself as an update and points at `docs-sync-check`, which fails until `/bootstrap` has run; the
  line now says the next step is still `/bootstrap`.

- **Hooks now read the event the agent sends as UTF-8, on any Windows console.** They used the console's input code page, so on
  the code pages a default Windows console uses (437, 850, 1252) a character outside ASCII arrived as other characters. The
  effect you could see: a prompt with a no-break space next to a keyword (as pasted from a web page or a chat tool) got no
  workflow rails because the keyword no longer stood alone as a word, and the audit log wrote a placeholder in place of the
  path of a file whose folder or name has an accented letter. This changes only how the prompt, session-start and audit hooks
  read their input; the console's own code page is left as it was.

- **The installer now tells you when Git will not show a framework file it wrote.** If you had marked a tracked file
  `skip-worktree` or `assume-unchanged` (to keep local edits out of `git status`) and an install or update replaced it with
  the framework's version, such as `.claude/settings.json`, `git status` showed nothing there, so committing the copied files
  left your team on the old version. The closing output now names each such file the run wrote and the two commands that
  clear the flags, `git update-index --no-skip-worktree -- <files>` and then `--no-assume-unchanged`, run separately because
  one command naming both clears only one. The files then show as modified; commit them with the rest. A file the run left
  alone is not named, and nothing in your Git index is changed for you.

- **The committed rebootstrap baseline is a fraction of its former size.** `.claude/bootstrap-baseline.tsv` used to repeat, for every claim, each file that claim's evidence matched together with its hash, so a repository with a few dozen claims over its source files ran to thousands of lines that were noisy to review and prone to merge conflicts. It now lists each file once, in path order, and records a claim's evidence as the pattern it rests on; in a generated repository of 600 source files and 36 claims it went from 9,424 lines to 766. `/rebootstrap` reports the same things as before (changed areas, files that moved, and the claims whose evidence changed), because it recovers each claim's files from that one list. Nothing to do: your existing baseline is read as it is, and the next `/bootstrap` or `/rebootstrap` rewrites it in the new shape, so commit that rewrite. Update the framework on every clone before the rewritten baseline reaches it: an older copy cannot read the new shape, reports that it has no usable baseline, and runs `/rebootstrap` in full.

- **`.claude/bootstrap-baseline.tsv` is meant to be committed, and its hashes no longer depend on your line-ending setting.** Commit it with the other `/bootstrap` artifacts. It records what the last `/bootstrap` or `/rebootstrap` saw, for every clone, so a teammate's first `/rebootstrap` is incremental; a file you ignore or generate locally makes everyone's first run a full one. `/rebootstrap` reports drift whenever source has changed since that record, including after an unrelated change: that is the file working, not a defect, and `RESULT stop` is the no-drift case. Its hash rows are not for review. A team asked about this, and `rebootstrap.md` and `docs/reference.md` now say it. Separately, the hashes used to depend on `core.autocrlf`: a file Git stores with CRLF line endings hashed one way on a machine set to `true` (the Git for Windows default) and another on a machine set to `false` or `input`, so two teammates recorded different hashes for an unchanged file and each saw the other's files as drift. The script now hashes with end-of-line conversion on whatever your setting is, so they agree. If your repository stores CRLF files, your existing baseline lists them as changed until the next `/rebootstrap` re-records it; a repository whose files are stored with LF is unaffected.

- **The write guard no longer switches its credential check off because of the folder your checkout sits in.** The
  guard lets a test or sample file hold a placeholder password, and it decided what counts as one by reading every folder
  in the file's full path. A repository cloned under `C:\Development\`, `C:\Projects\test\`, `C:\Samples\` or a similar
  folder therefore had the credential check off for all of its source: a hardcoded password in `src\AuthService.cs` or a
  production connection string in `appsettings.json` was written without a word, and so was a path such as
  `tests\..\src\AuthService.cs`. The guard now reads the path from your repository's root, by its text alone: only the
  folders and file name inside the repository count, `..` is resolved first, and a file outside the repository, or at a
  path the guard cannot read that way (a `~` home path, a `file:` address, a network or drive-relative path), is never
  exempt. Nothing to do. One effect to know: a test file written through another spelling of the repository's path (a
  junction, a `subst` drive or a short 8.3 name) is no longer recognised as a test file, and the guard asks for a
  user-secret or environment variable instead; write it by the repository's own path.

- **The write guard can no longer be stalled past its time limit by one file.** A write of a few hundred kilobytes could
  keep the guard scanning for longer than the agent host allows (10 seconds in Copilot CLI, 60 in Claude Code), and the
  host then let the write through unchecked: a connection-string literal that never closes or holds tens of thousands of
  `password=` keys, thousands of unclosed `[Fact(` or `[Theory(` attributes, or of lines that open with an unclosed `[`, a
  very long run of blank lines in a `.cs` file, a long repeated or unbroken Azure SAS fragment (`sv=...&` or `sig=...`),
  or a very long run of `<` in a credential value. So could a path on an unreachable network share that contains a `~`:
  the guard asked Windows to expand the short name and waited about 21 seconds for each such path. Each is now read in
  one pass, with no cap on the length that is checked. A `.cs`, `.ts` or `.js` file name that ends in a space or a dot
  (`Foo.cs.`), which .NET and PowerShell resolve to `Foo.cs`, or that carries an NTFS stream suffix (`Foo.cs::$DATA`,
  which Windows writes into `Foo.cs`), is checked as that file. The guard also reads what the agent sends as UTF-8
  whatever the console's code page, so a repository under a folder with a non-ASCII name (`D:\repos\Müller\shop`) keeps
  its test-file exemption and a focused test (`fit(`) indented with a no-break space is still caught. Nothing to do.

- **The reference now says how much room skill descriptions have in VS Code.** Copilot in VS Code lists every skill's
  name and description to the model inside one shared character budget: 15,000 in Local sessions, and in Copilot CLI
  sessions 15,000 up to VS Code 1.141 and 30,000 from 1.142. The framework's skills and workflow wrappers use roughly
  7,000 to 11,000 characters of it, depending on the stack, and your personal skills share it. A skill past the budget
  is listed by name only, so Copilot has just its name to go on; keep project skill descriptions short. Nothing to do
  unless you have many project skills.

- **`.claude/ai-audit.log` no longer loses lines or stays empty for some checkouts.** The audit hook (`audit-trail.ps1`) dropped a
  line when two file writes finished at the same moment (parallel tool calls do that), and recorded nothing at all when your checkout's own
  folder path contained `bin`, `obj`, `node_modules`, `dist`, `.angular` or `coverage` (for example `C:\work\bin\shop`), because it matched
  the build-folder skip against the whole path. It now appends under a short retry, and skips those folders only inside the repository, as
  before. If the log is still busy after about three seconds the hook says so on stderr and the edit goes on. The log is UTF-8 without a
  BOM (Windows PowerShell 5.1 used to start a new log with one). Nothing to do.

- **The session preload reads your files as UTF-8 and finds git when the framework is installed below the repository root.** On Windows
  PowerShell 5.1 the team wiki index (every entry holds an em dash) and other non-ASCII text in the files the preload reads reached the
  agent as garbled characters. When the folder that holds `.claude/` is a subfolder of a git repository, the preload left out the branch,
  recent commits, unrecorded test entry points and the debt-heat line; it now includes them, and the debt-heat count looks only at files
  under your folder. In a repository with no commit yet it reports the branch as unknown without git's `fatal:` lines on stderr. Nothing to do.

- **A question the agent asks you now says what it is about.** The always-loaded rules now ask that every question put
  to you, in any workflow, make sense to someone who has not followed the agent's investigation: which requirement,
  file or behaviour it concerns, what the agent found, and what each answer would change, in the ticket's and the
  code's terms rather than shorthand the agent made up. A team reported a question whose title and options made sense
  only to the agent. Nothing to do.

- **A very old install can now be replaced cleanly with `-Reinstall`.** An update from an install older than any
  release the installer can clean up after used to leave every old hook, command, script and setting beside the new
  ones. It now stops before changing anything and names `-Reinstall`. Re-run with it from a clean Git tree: it deletes
  the old framework files Git tracks (`.claude/`, `.github/instructions/`, `.github/chatmodes/`, `.github/skills/`,
  `.agents/skills/`, `tests/hooks/`, and every file the release or its retirement list names), installs the release
  fresh, and keeps your protected files, files Git does not track, and your own files outside those folders (`-WhatIf` lists every file it would delete). It refuses a file
  whose bytes your last commit does not hold. No
  backup folder is written: your last commit holds what was deleted, and the installer prints its id with
  `git show <commit>:.claude/settings.json` and `git checkout <commit> -- <path>` to bring back your own settings,
  skills or hooks. See `docs/upgrade-checklist.md`.

- **Tests are now written at the level where the risk lives, not defaulted to unit tests.** The always-loaded rules now
  say a new test belongs at the level where the risk lives: a substitute that cannot reproduce the failure, such as an
  in-memory provider for a SQL bug, is no oracle. Editing a snapshot or an approved/golden file to make a test pass now
  needs the same explicit flag as editing an assertion, on both sides. On the .NET side, the database is mocked only
  when a test-owned instance reset per run won't do (before: when an in-memory substitute won't do); the `add-tests`
  skill sends data access whose risk lives in the engine (query translation, constraints, transactions, migrations) to
  your existing integration boundary, or reports that risk as untested, and compares structured outputs (reports,
  exports, mapped rows) with a small checked-in expected-output file; a characterization test's captured output may stay
  as the durable test once you confirm it is correct; `test-critic` no longer flags a test-owned, per-run-reset database
  or checked-in fixture files as non-hermetic, and `docs/defaults.md` says the same. Nothing to do: no test harness is
  added for you.

- **The framework's own checks and counters no longer give a wrong answer for an unusual path, folder, locale or file name.** `warehouse-map-check` no longer
  reports "not applicable" for a repository under a OneDrive folder (it skipped synced folders as if they were links); `docs-sync-check` runs in a repository
  whose path contains `[` or `]`; `wiki-check` rejects an entry file whose letter case differs from its INDEX slug (it passes on Windows and breaks on a
  case-sensitive checkout); `hazard-check` no longer fails a row for a dotted word in the Area column such as `ASP.NET`, `Node.js` or `v2.0` next to a real path,
  works under the Thai locale, and says "not valid UTF-8" for a Windows-1252 `FRAMEWORK-CONTEXT.md`; `test-weakening-scan` now reads `*.test.ts`,
  `FooTest.cs`, `spec/` and `__tests__/` files as tests. `bootstrap-baseline` works under the Thai locale, with a root path ending in `\`, and writes
  the `recorded` date in the Gregorian calendar; it prints a copied statement with its em dash intact on a legacy console code page (so recording it back is accepted), and when git
  refuses to open one file in a large tree it reports git's message rather than "the pipe has been ended". `scripts/metrics.ps1` reads a repository path with `[`
  or `]`, counts the scope you pass relative to where you ran it, exits non-zero for a scope that does not exist, counts `TODO`, `HACK` and `FIXME` only as written in
  capitals (not the word "todo" in a name), counts an `async Task` whose `CancellationToken` sits on a later line, and counts `[Fact(...)]`,
  `[Theory, ...]`, `[Test, ...]` and `[TestCase(...)]` as tests. No action needed.
- **A security finding now always says where it is and what it is.** The `/security-gate` verdict names the file and
  line of each finding. The row it adds to `SECURITY_FINDINGS.md` names the file (no line, since lines move) and, when
  the file alone is ambiguous, the symbol, route or type, with one sentence giving the kind of defect and the kind of
  fix; its ID is `SF-` and the next number after the highest anywhere in the register or `docs/security-archive.md`,
  so a resolved finding's ID is never reused (`SF-1` in a new register). The verdict ends with `Recorded:` and the
  IDs it wrote, or `none` and the reason: `APPROVE`, `severity below high`, `credential finding`, `duplicate of SF-n`
  or `legacy schema`; when it wrote some rows but not others, it adds `not recorded` and the reason for each other one. Only a path or sentence that would itself disclose a
  tenant, customer, host, user or home path, vault or key, secret path, transcript or disclosure channel is redacted;
  the row then reads `redacted (<what>)` and the full detail stays in the chat with whoever ran the gate. Before, the
  file and line were given only when the gate judged both safe for every reader of the repository, no rule said what a
  row holds or how its ID is chosen, and nothing said whether a row had been written. A credential finding is handled
  as before: nothing is echoed or written to Git, and a human with incident authority takes over. Your register's
  columns and existing rows are not changed.
- **When `/security-gate` says your register uses a legacy schema, it now says how to fix it.** A
  `SECURITY_FINDINGS.md` created before 0.52.1 still has `File:line` and `Description` columns, since an update never
  changes it, and the gate adds no rows to it (`Recorded: none (legacy schema)`). The gate said to adopt the current
  header but not what that header was. It now points to a new step in `docs/upgrade-checklist.md` under "Migrations
  from older installs": review the old rows first, paste the header it gives, map each old column to its new one, and
  re-run the gate on the change whose finding was not recorded. Nothing changes your register for you.
- **An update now tells you when Git still tracks `.claude/ai-audit.log`.** The shipped `.claude/.gitignore` has ignored
  the log since 0.86.6, but a copy your team tracked under an older release stays tracked, and the update said nothing.
  When Git tracks it, an update or a brownfield install now prints one `NOTICE` (a first install has nothing tracked)
  that gives the one command that untracks it, `git rm --cached -- .claude/ai-audit.log` (for an install in a
  subfolder, the path from the repository root, quoted for PowerShell when its name needs it), run from the
  repository root and committed with the copied files; your local file stays. If Git records the log in another
  letter case than the disk holds (`.CLAUDE/AI-AUDIT.LOG`, or `MY APP/` for a folder that is `My App` on disk), the
  command names it as Git records it, since `git rm` would not match the shipped spelling; if it is also marked
  skip-worktree, `git update-index --no-skip-worktree` comes first, since `git rm` refuses such a path. Dropping it
  from Git is safe: the log is per-developer hook telemetry that was never a complete
  or tamper-evident record, so it cannot serve as audit evidence; your Git history and the findings register are the
  records. An older `CLAUDE.md` that said to keep it in version control is superseded, and `docs/upgrade-checklist.md`
  has the step. When Git cannot say whether it tracks the log, the handoff says so in a `CANT-VERIFY` line naming the
  path. The update never changes your Git index or history, and it still copies the log only when it is absent.

- **The post-write build and type-check work wherever your repository lives.** In a repository whose folder name holds
  square brackets (for example `Dev [App]`), the Angular type-check found no `tsconfig.json` and checked nothing after
  any write, the .NET build throttle did not hold, and the Boy Scout hook repeated the same candidates at every stop.
  When an agent host started the hook outside the repository, its throttle records were written there or nowhere, so
  every write ran a full build or type-check. Both hooks now find the repository from their own location and keep
  their records in its `.claude/.state` folder.
- **The framework doctor's exit code now tells "could not check" from "all fine".** When `framework-doctor.ps1` could not
  examine something it can normally check (an unreadable `framework-version.json`, `settings.json` or `hooks.json`,
  `template-checks` that would not run, Git hook state it could not inspect), it printed `[CANT-VERIFY]` and still exited
  0, so a script reading the exit code saw success. It now exits 1 when a check is `MISSING`, 2 when none is missing but
  at least one check could not be examined (and prints how many), and 0 otherwise. The checks the doctor can never run
  itself, the agent-host canaries listed at the end, still do not change the exit code.

- **Your own scripts no longer fail the framework checks.** `scripts/template-checks.ps1` (run by `docs-sync-check.ps1` in
  CI) demanded a UTF-8 BOM and a Windows PowerShell 5.1 parse of every `.ps1` under `scripts/`, so a script of yours
  without a BOM, or using PowerShell 7 syntax such as `??`, failed your CI. It now checks only the scripts
  `framework-ownership.json` lists. If that file is missing, the full scan stays; if it cannot be read, the check
  exits 2 and says so instead of passing.

- **The review-scope capture no longer drops a changed file whose name differs from another only by letter case.**
  When two changed or untracked paths differed only in case (possible with `core.ignorecase=false` or content from a
  case-sensitive system), one was missing from the captured file list and the test-weakening scan then rejected the
  capture as invalid. Both are now kept.

- **The installer's usage errors exit 2, as documented.** Running `scripts/install.ps1` with a target that is not a directory, or with the framework's own folder as the target, printed a PowerShell error record and exited 1. It now prints the message alone and exits 2, so a wrapper script can tell a usage error from an install failure. This includes a target that Windows PowerShell 5.1 cannot read as a path, such as one ending in a stray quote from `-Target "C:\repo\"` typed in cmd.

- **A folder passed to the installer with a trailing backslash works.** Tab completion writes `..\My Repo\`, and Windows PowerShell 5.1 then could not ask Git about the repository, so an update or an install over existing files stopped with a `CANT-VERIFY` line; a junction or mount point above the folder made the installer refuse every write. The installer now ignores the trailing backslash.

- **An update rewrites a skill's "see this instance" line byte for byte the same on every host.** A skill that carries your repository's own "see this instance" line is rewritten by an update without a byte-order mark and ends in a single newline, the same bytes on PowerShell 7 and Windows PowerShell 5.1. Before, Windows PowerShell 5.1 put a mark before the skill's header and both hosts added a stray extra line ending.

- **Adopting a file with square brackets in its name now records the right history.** A tracked `cfg[1].yml` was read as a pattern matching a sibling such as `cfg1.yml`, so the adoption record could call it untracked, or carry the sibling's commit and modification state. The record now looks up the file by its exact path. It also ignores `GIT_LITERAL_PATHSPECS` and the other Git pathspec switches in your environment, which would otherwise make Git treat every file as not tracked.

- **A retried or mistyped adoption move no longer blocks the adoption.** Asking `adoption-archive.ps1 -MoveFrozen` to repeat a move that already succeeded, or giving it a path it has no entry for, a missing source or a destination that already exists, now exits 3 and leaves the adoption marker untouched. Before, any such refusal marked the whole archive inventory failed and the adoption could no longer be verified. A move that fails once it has started still marks the inventory failed, unless the source is still intact and nothing was written to the destination (for example, an editor or virus scanner holds the file open), which is also left unchanged so you can retry.

- **Verifying an empty adoption evidence file no longer crashes.** An evidence file that is empty or holds only `null`
  (a truncated marker) now reports `RESULT: CANT-VERIFY` and exits 5, as the script's exit codes promise, instead of
  exiting 1 with no result line. A file holding a JSON array instead of the marker object, empty or not, gets the same
  answer rather than a crash or a false pass.

- **An update no longer fails when `LEARNINGS.md` is empty.** If your team emptied that file, the update used to stop with a
  raw error before showing its plan. It now treats an empty file as disabling no skills and leaves the file alone.

- **An adoption now completes on Windows PowerShell 5.1 when a file's name is not ASCII.** A file such as
  `docs/adr/0001-décision.md` could not be archived there: `adoption-archive.ps1` read its plan and marker in the
  system's ANSI code page, so the name came back garbled and the freeze, the move or the verification refused, and a
  marker frozen on PowerShell 7 failed to verify on 5.1. It now reads them as UTF-8, with or without a byte-order mark.
  Nothing else about the archive checks changed.

- **The post-write build and type-check now see the files they were skipping, and stop at your repository.** The Angular
  type-check ignored a repository-relative path such as `src/app/x.ts`, which is how a GPT model on Copilot names every
  file it writes, so those writes were never checked; they are now. The .NET build, and the Angular type-check, looked for
  a solution, `tsconfig.json` or `node_modules` all the way up to the drive root, so a solution in a folder above your clone
  was built in place of your own project; they now look no higher than the repository root. `ATL_POSTWRITE_BUDGET_SEC`
  accepts whole seconds, and a value above 80 counts as 80, because the agent host stops the hook at 90 seconds on Claude Code
  (120 on Copilot) and a longer build was cut off before the hook could report. The Windows PowerShell 5.1 fallback
  `settings.windows.json` now says to copy it over `.claude/settings.json`, not into `settings.local.json`: Claude Code runs
  the hooks of both files, so a copy there ran every hook twice.

- **A framework installed in a subfolder keeps its Boy Scout state in that folder.** When the framework sits in a
  subfolder of a larger Git repository, the Boy Scout hook wrote its state and the Copilot queue to the repository's
  top-level `.claude/.state`, which nothing ignores, so the next framework update refused the tree as dirty. It also
  scanned other teams' folders. The hook and the prompt router now use the install's own `.claude/.state` and scan only
  the install's folder. A framework installed at the repository root behaves as before.

- **An update stopped partway no longer claims the new version.** If a file was held open (by an editor or a virus scanner, say) while an update copied files, the update
  stopped with a raw copy error after `.claude/framework-version.json` already named the new release, and the re-run was refused because the tree was dirty. An update
  now copies the version stamp after every other file, and a copy that fails prints one line naming the file, how many files were written, and the re-run command with
  `-AllowDirtyTree` and any `-AllowDowngrade`, `-AllowOutdated` or `-AllowStackChange` you gave; it exits 3. A fresh install keeps its stamp where it was, so a re-run still reads as an update.
- **An update refuses to switch stacks by accident.** Naming a different `-Stack` than the one `.claude/framework-version.json` records used to move the install to the
  other stack silently and leave the old stack's skills and files behind with nobody updating them. The installer now stops (exit 4, nothing changed). `-AllowStackChange`
  makes the move on purpose and prints one NOTICE naming each file the old stack shipped that the new one does not; those files stay where they are.
- **`-WhatIf` now shows the Git refusal.** A dry run on a tree the real run would refuse (uncommitted changes, unreadable Git state) used to end with "Dry run complete"
  and exit 0. It now prints the plan, then `dry run: the real run would refuse: ...`, and exits 4.

- **The warehouse-map reminder only names a skill you have.** `warehouse-map-check.ps1` told you to run `/map-warehouse` even
  where that skill is not installed; it now names the skill only when it is present and otherwise says to inspect the live
  schema before a warehouse write. `/feature`, `/fix`, `/refactor` and `/debt` also end with a line telling a host that does
  not expand `@` imports to read `.claude/workflow.md` for the self-review step.

- **A repository under OneDrive can be installed.** The installer, the adoption helper, `framework-doctor.ps1` and the review-scope builder refused any folder under a OneDrive-redirected
  location (such as `Documents`), naming a "symlink" that was not there. They now refuse only a real symbolic link or junction, so the install, update and doctor work there; a real link
  in the path is still refused. `/review` of uncommitted work also no longer fails in a repository whose root is a drive root.

## 0.98.2 — 2026-10-20

- **After `/bootstrap`, each session names your recorded test command and asks for a failing run before the fix.**
  When `AGENTS.md > Conventions > Verification Commands` records a `test` command, the session preload names it in one
  line and tells the agent, for a bug fix, to run it alone, with no other tool call in the same turn, and see the
  failing case fail before it edits production code. In our measurements GitHub Copilot CLI otherwise sent its first
  test run in the same turn as the fix, the fix landed first, and the test never showed red; with the line it ran the
  test red first in every run, and Claude Code kept doing so. Up to three recorded test commands are named; nothing is
  printed when none is recorded, or before `/bootstrap` (which keeps listing the test files your repository tracks).
- **An update now saves a file of yours before a new framework file replaces it.** When a release ships a file at a
  path where your repository already holds a different file, and your previous `framework-ownership.json` does not list
  that path, the update first copies your file under `.claude/framework-update-backup/files/` at the same path, with a
  `_` added before each folder or file name that starts with `.` or `_` (so a saved copy never loads as a live skill,
  command, agent or instruction), and names the copy in a `NOTICE`. A copy an earlier run already made is not made
  again; a different older copy keeps its place and yours goes beside it under a name ending in its SHA-256; if both
  names hold other files, the update stops before changing anything. Like every copy an update saves, these stay out
  of Git (see the next entry). Before, only `.agents/skills` was handled this way, so a file of your own at
  `.claude/commands/security-gate.md` (new in 0.95.0) was overwritten without a copy. Without a readable `framework-ownership.json` the update cannot tell
  which files are new, so it saves every file that differs from the release and reports them in one line. Keep what you
  need from the copies under other paths, then delete them.
- **An update's copies of your files can no longer be committed by accident.** Every copy an update saves, of your
  skills before framework skills are replaced and of your own files at paths a release ships for the first time, goes
  under `.claude/framework-update-backup/`. Before, the first update after an install, and the next one after you
  deleted that folder, copied everything under `.claude/skills/`, files Git ignores included, such as a personal skill
  with a token beside it, to untracked files that `git status` offered to commit, with no warning. Now that folder's
  `.gitignore` ends with a `*` line, written before the first copy, so Git ignores the whole folder, whatever ignore
  rules, attribute filters or settings the copies came from. Lines you had in that `.gitignore` stay before the `*`, so
  none of them can bring a copy back (one saved as UTF-16 is rewritten as UTF-8). After its last copy the update asks
  Git whether anything there could still be committed and says so in one `kept out of Git` line, or in a `CANT-VERIFY`
  line with the number of files Git could still commit; a `.gitignore` there that is a link is never written through
  and gets that line too, a read-only one stops the update before it changes anything (naming the attribute), and a
  hidden one is written in place and stays hidden. In the copy, a file or
  folder name starting with `.` or `_` gains a `_` in front, so a copied skill never loads as a live skill and a skill
  that is its own Git clone is copied as plain files. Copies an earlier update left there no longer make the update
  refuse your repository as having uncommitted changes, also when the framework is installed in a subfolder of it.
  When another change of yours still makes it refuse, the update first adds the `*` (its only change) and says so, so
  committing your changes as it asks no longer commits those copies; if Git tracks that `.gitignore`, the refusal also
  tells you to commit it with them. Keep what you need from the folder under other paths, then delete it.
- **If you committed that folder after an earlier update, the update now says so, and writes no copy onto those
  files.** On every update, a `NOTICE` gives the number of files Git tracks under `.claude/framework-update-backup/`.
  The `*` cannot hide a tracked file, and these may hold copies of files you had gitignored, such as a token beside a
  personal skill. So a copy is never written onto a file Git tracks there, even one you deleted from disk or one in the
  folder renamed in case (such as `.claude/Framework-Update-Backup/`): it goes
  beside it, under a name ending in its SHA-256, which the `*` hides. Review the tracked files, then run
  `git rm -r --cached .claude/framework-update-backup` and commit. A secret committed there stays in your Git history:
  rotate it, or rewrite that history.
- **An update now keeps out of Git the files your own lines in `.claude/.gitignore` ignored.** That file is the
  framework's, and an update replaced it whole, so a line of your own there, such as one keeping a local
  `.claude/mcp.local.json` with a token out of Git, was dropped without a word, and `git status` then offered that file
  to commit. The update still writes the framework's `.claude/.gitignore` as released, but first asks Git which files
  below `.claude/` it ignores, and afterwards keeps each one it would now show ignored with one line naming exactly that
  file (such as `/mcp.local.json`, any `[`, `]`, `!`, `#` or space in the name escaped), below the comment line
  `# Kept ignored by framework updates: ...` after the framework's lines. Each update rewrites that section from what
  Git ignores, so it does not grow, and a file you delete, or whose rule you move to the root `.gitignore`, leaves it.
  A folder or wildcard rule of yours thus becomes one line per file that exists at the update, so it no longer covers
  a file created later; the `NOTICE` says so. A rule the framework removes from its own lines takes effect for every
  file except one Git ignored before that still exists. The update writes this file last, so an update that stops
  earlier, at a file another program holds say, leaves your version in place for the next run; if one stops between
  its last two writes, the next run names that in a `CANT-VERIFY` line. When your version had rule lines the
  framework's lacks, it is saved first under `.claude/framework-update-backup/files/`, which Git ignores, and a `NOTICE`
  names those lines, where the copy is, and the files kept ignored; comments, blank lines, line endings and a
  byte-order mark do not count. Put rules of your own in your repository's root `.gitignore`. If Git still shows such
  a file afterwards, a `CANT-VERIFY` line names it and how many there are.

- **An update no longer loses a skill of yours at a disabled framework skill's path, nor moves a gitignored file
  where Git can commit it.** When `LEARNINGS.md` disables a framework skill, an update moves `.claude/skills/<name>/`
  to `.claude/disabled-skills/<name>/`, puts the release's copy of the skill there and deletes the active folder.
  Before, a skill of your own at that path, such as your own `perf`, was overwritten there by the release's copy and
  was left only in your Git history (or nowhere, if Git never had it), and a file there that Git ignores, such as a
  `local.env` holding a token, was moved to `.claude/disabled-skills/`, where `git status` offered it to commit. Now
  the update first saves, under `.claude/framework-update-backup/files/`, which Git ignores, each file the release's
  copy would replace with other content and each file already under `.claude/disabled-skills/` that the move or the
  release's copy would change, and names each copy in a `NOTICE`; a framework file there that a later release changes
  is saved too, since nothing tells it from your edit. A file Git ignores, or a tracked one whose local changes Git is
  told not to see (skip-worktree or assume-unchanged), is never moved: it is saved there as well, the copies named in
  one `NOTICE`, and removed with the active folder. If Git cannot say which files it ignores there, the update stops
  before changing anything. Keep what you need from the copies under other paths.

- **A first install no longer makes the files your own `.claude/.gitignore` ignored committable.** When the install
  finds a `.claude/.gitignore` of yours, it still keeps your version under `docs/pre-adoption/` (as `.claude/_.gitignore`, so its rules do not apply there) for `/adopt` and
  installs the framework's, but now, as an update does, it keeps each file your lines ignored ignored with one line
  naming exactly that file, below the comment line `# Kept ignored by framework updates: ...`, and says so in a
  `NOTICE`. Before, a file such as `.claude/mcp.local.json` holding a token showed in `git status` as ready to commit
  right after the install. Your version stays in place until the install's last write, so an install that stops
  earlier leaves your rules as they were.
- **A file whose local changes you told Git not to see is no longer archived where Git can commit it.** When the
  install or `/adopt` archives a tracked file marked skip-worktree or assume-unchanged, such as a settings file holding
  a local key, the copy under `docs/pre-adoption/` would hold your local content as a new file `git status` offers to
  commit. The install now keeps such an archive out of Git through `docs/pre-adoption/.gitignore`, as it already did
  for a file you had gitignored, and names it; `/adopt` leaves such a file where it is and lists it in its report.

- **The session preload and the audit log no longer depend on where PowerShell starts.** The `session-start` and
  `audit-trail` hooks now find your repository from their own place under `.claude/hooks/` instead of from PowerShell's
  current location. Before, wherever that location was not your repository, the preload arrived as its heading alone,
  nothing was written to `.claude/.state` or `.claude/ai-audit.log`, and both hooks still reported success. One place
  this was seen is a sandboxed Copilot CLI session on a Windows host without the sandbox's filesystem-enumeration
  support, where the CLI warns that the location may be the drive root. Where the location is your repository, nothing
  changes. The shipped hook tests now run each hook as a copy placed in their own temporary repository.

- **On Copilot CLI, four reviewers now receive your `AGENTS.md`.** Copilot CLI gives a custom agent that runs as a
  subagent none of your repository's instruction files (`AGENTS.md`, `CLAUDE.md`, `.github/copilot-instructions.md`)
  unless its frontmatter opts in, and a `/review` on Copilot CLI 1.0.98 ran `bloat-radar` and `debt-radar` without
  them. The `.github/agents` wrappers of `bloat-radar`, `debt-radar`, `test-critic` and `security-auditor` now set
  `include-custom-instructions: true`, which GitHub documents for Copilot CLI 1.0.86 and later, so they judge your
  change with your conventions in view; each run of them now also reads those files, which costs tokens. Older Copilot
  CLIs load the wrappers as before and warn about the field; VS Code 1.139 marks it with an "attribute is not
  supported" hint, not an error. `convention-check` and `solid-check` read the files they need themselves and are
  unchanged.

- **Copilot hooks now start in your repository root even when Copilot starts in a subfolder.** Each entry in
  `.github/hooks/hooks.json` now sets `"cwd": "."`, which Copilot resolves to the repository root. Before, a Copilot
  host that started hooks in the session's folder instead (Copilot CLI before 1.0.88 started in a subfolder, and the
  runtime behind VS Code 1.139.1's Copilot harness with a subfolder of the repository open as the workspace) could not
  find `.claude\hooks\*.ps1`, so the write guard's hook failed and Copilot refused every tool call. Copilot CLI 1.0.88
  and later and VS Code's Local harness already start them in the root.

- **Writes are no longer refused when VS Code's Copilot harness has a subfolder of your repository open.** Copilot CLI
  and the runtime behind VS Code 1.139.1's Copilot harness also run the hooks in `.claude/settings.json`, and with a
  subfolder open as the workspace that runtime started them in the subfolder, where `.claude\hooks\*.ps1` cannot be
  found: the write guard's hook failed, so every file create or edit was refused ("Denied by preToolUse hook from
  "repo settings" (hook errored)"). Each entry in `.claude/settings.json` and `.claude/settings.windows.json` now
  sets `"cwd": "."` too, which both Copilot hosts resolve to the repository root; Claude Code accepts the key and runs
  the hooks as before. If you copied `settings.windows.json` to `.claude/settings.local.json` yourself, copy it again.

- **On Copilot CLI, `/review`'s three pattern reviewers now run on Haiku as well.** `convention-check`, `debt-radar`
  and `bloat-radar` named Haiku in their `.claude/agents` files, which Claude Code honours but Copilot CLI never reads:
  it runs their `.github/agents` wrappers, so there they ran on your session's model, Opus included. The three files
  now say `model: inherit`, and `/review` asks for Haiku in each of their calls when your session runs another Claude
  model: `haiku` in Claude Code, and in Copilot CLI the newest `claude-haiku-*` model it offers (`claude-haiku-5.5` on
  Copilot CLI 1.0.98). On a model from another vendor they run on your session's model. In Claude Code they run on
  Haiku as before.

- **The security reminder and workflow routing now work the same on a Windows machine set to Turkish.** The prompt
  hook (`route-prompt`) lowercased your prompt with the machine's language rules, and in Turkish an uppercase "I"
  lowercases to a dotless i, so there "Add LOGIN throttling" got no security reminder and "FIX the date formatting" no
  fix workflow, and an uppercase "API" or "OpenID" missed the same way, in Claude Code and in Copilot alike. It now
  lowercases the same way whatever the machine's language.
- **Overdue security findings are reported again on a Windows machine set to a non-Gregorian calendar.** Under
  Arabic (Saudi Arabia), for one, the session-start hook read today's date in the machine's calendar, where 2026 is
  1448, so a `SECURITY_FINDINGS.md` entry past its due date was reported only as open, in Claude Code and in Copilot
  alike, and each `.claude/ai-audit.log` line was stamped 1448. Both now use the Gregorian date whatever the machine's
  language.
- **The write guard now blocks a hardcoded secret under an uppercase name on a Windows machine set to Turkish.** The
  guard matched credential names with the machine's language rules, and in Turkish an uppercase "I" does not match a
  lowercase "i", so there a write such as `API_KEY = "..."` with a literal value, a `CONNECTIONSTRING` holding a password
  or an uppercase `CONNECTIONSTRINGS` section went through unblocked, in Claude Code and in Copilot alike. It now matches
  the same way whatever the machine's language.

- **The subscription eval case now passes the `takeUntilDestroyed()` cleanup your rules ask for.** The case in
  `tests/evals/cases.yaml` that adds the user's email to a component failed an answer that replaced the component's
  manual `ngOnDestroy` cleanup with `takeUntilDestroyed()`, though the Boy Scout rule in `AGENTS.md` applies that
  replacement to every file a feature touches. It now passes that replacement, called in an injection context or given
  a `DestroyRef`, as well as the cleanup left as it was, and still fails an answer that drops the cleanup without one
  or changes the change detection. An update refreshes the file; you do not need to do anything.

## 0.98.1 — 2026-10-19

- **The briefing deck's "Four pillars" slide and its talking points now describe the current rules.** After 0.98.0
  shortened the always-loaded rules, `presentation/framework-briefing.html` and `presentation/TALKING-POINTS.md` still
  quoted three rules that no longer exist, and the talking points called the SOLID direction check a CI backstop, which it
  is only once your team wires NetArchTest or dependency-cruiser into blocking CI. Nothing changes in how the agent works.
- **Before `/bootstrap` has recorded your test command, the agent looks for the tests you already have.** It lists the
  repository and runs an existing test entry point (a test project, a `package.json` test script, or a script under
  `tests/`, `test/` or `spec/`) before it may report tests as not available, and tells you the command is unrecorded so
  `/rebootstrap` can pick it up. Framework-owned files never count as your tests, and when there is no test the agent
  still adds no test framework. Previously an agent could search only source files, conclude there were no tests, and
  verify a fix by build alone while a real test sat unrun.
- **Until `/bootstrap` has run, the session preload names the test files your repository already has.** It lists up to
  eight tracked test entry points (a script under `tests/`, `test/` or `spec/`, a test project, a `package.json` with a
  `test` script), leaving out the framework's own files, so the agent finds and runs your tests before it can say there
  are none. The hook only lists files; it runs nothing, and nothing changes once `/bootstrap` has recorded your commands.
- **`/review` now checks the change against the `Done when:` lines you approved, not only against a spec.** It takes
  the contract from the change's `specs/<slug>.md`, else from the plan's `Done when:` lines (pasted after the scope, or
  approved earlier in the same conversation), else from your request, and says which. It asks the test reviewer which
  test would go red if each line broke, and reports `Contract lines pinned: N of M` with the test for each line, or
  `unpinned`. An unpinned or unmet line is an issue. Previously `/review` read only a spec, so lines approved in chat
  reached no reviewer. `docs/playbook.md` now describes the same method: the plan's `Done when:` lines are the gate for
  any non-trivial request, typed in plain words or through a command. The PR template carries those lines in place of
  "Did you run /design first?", and the progress metric counts them in PR descriptions instead of counting commands.
- **The pull request template now asks for your `Done when:` lines instead of whether you ran `/design`.**
  `.github/PULL_REQUEST_TEMPLATE.md` gains a `## Done when` section for the plan's `Done when:` lines as approved,
  matching the template in `docs/playbook.md`, and drops "Did you run `/design` first? If not, why not?". `/feature` no
  longer recommends `/design` first for a non-trivial feature without a spec: the `Done when:` lines that open its plan
  are the contract, and it writes `specs/<slug>.md` itself from `specs/README.md` when they outgrow the message or the
  work spans sessions.
- **`specs/README.md` and the briefing decks no longer send non-trivial work to `/design` first.** `specs/README.md`
  said `/design` writes a spec for every non-trivial feature before any code. It now says most non-trivial changes need
  no spec: the `Done when:` lines that open the agent's plan are the contract, and your go-ahead approves them. A spec
  is written when those lines outgrow the message or the work spans sessions, or by `/design` for deliberate design
  work. The plan-gate slide in `presentation/framework-technical.html` and the plan stage in
  `presentation/framework-system-map.html` now show the plan opening with `Done when:`, with a risky change laying out
  `Option A:` and `Option B:`, in place of "Design first when needed". The always-loaded rules are unchanged; these files now agree with them.
## 0.98.0 — 2026-10-19

- **`/bootstrap` now records `build` and `test` commands from your .NET project files.** A committed C# project
  (`*.csproj`) is evidence for `dotnet build`, and a test project (one that references `Microsoft.NET.Test.Sdk`, or an
  xunit, NUnit or MSTest package) is evidence for `dotnet test`. The command targets the solution only when every
  project in that `.sln` is an SDK-style C# project (a `*.sqlproj` or legacy-style project makes the solution-level
  command fail); otherwise it is recorded once per `*.csproj`. The Verification Commands row names the project file as
  its evidence. Before this, a repository with a solution and a test project but no CI file or build script got
  `not available (no evidenced command)` for every row, and agents never ran the tests. A `.sln` with no C# project, or
  a `*.sqlproj`, still evidences neither, and format, lint, migration/deploy and data-validation still need explicit
  evidence. A solution-wide `dotnet test` runs every test project, including any that need a configured database, so
  check the recorded row before letting an agent run it. The skills that run these commands (`add-tests`,
  `enforce-standards`, `dependency-audit`, `enforce-architecture`) now accept a recorded row as evidence instead of
  forbidding a solution-level command outright. To pick this up on an existing repo, run `/rebootstrap full` (or edit the
  rows by hand); a plain `/rebootstrap` stops when only the framework changed.
- **The security reminder now sends the agent to the `security-gate` skill, never to the `security-auditor` agent on a raw diff.**
  The auditor examines only the scope bundle that the skill captures, so asked to review a diff directly it answered
  `CANNOT EXAMINE` and the change could finish with no security pass. The per-prompt security reminder and the
  always-loaded security rule now name the skill and say the auditor runs inside it. The always-loaded
  `framework-rules.instructions.md` grows by about 70 characters.
- **A finished background task no longer re-injects the workflow rails.** When a background command or subagent
  finishes, Claude Code starts a continuation turn whose prompt is a `<task-notification>`, and the prompt router
  treated it as a new request: it repeated the rails (about 4,400 characters each time) and sometimes re-classified the
  turn as a different workflow. The router now ignores that notification; a prompt you type is routed as before.

- **A risky change now gets a design before code, not just a file list.** When a request touches a `Known Hazard Areas`
  row, a security-sensitive surface, a data shape (schema, migration, event or message contract) or a contract other
  systems consume (route, status code, package API), the agent's plan shows `Option A:` and `Option B:`, each with its
  cost or what it breaks, then `Recommend:` one with the reason and the file list, and waits for your go-ahead. Pick an
  option or accept the recommendation. Every other change keeps the short plan. The always-loaded
  `framework-rules.instructions.md` grows by about 530 characters.
- **Before code, the agent now writes down what "done" means.** For any non-trivial request, its plan opens with
  `Done when:`: two to six observable criteria, one per line, each with a boundary example where a limit or state
  exists, then what is out of scope, before any options or files. Correct the lines you disagree with; your go-ahead
  approves them. The always-loaded `framework-rules.instructions.md` grows by about 360 characters.
- **The always-loaded context is about 15% smaller.** `framework-rules.instructions.md` no longer restates what
  the agent does by default, says a rule twice, or carries the reason behind a rule: about 6,500 fewer characters in
  every session. The reasons for the test rules and for Leanness moved to `docs/REVIEW-GUIDE.md`, the dependency-injection
  mechanism note to `docs/defaults.md`, and the note that the workflow rails are binding, with a row for dependency
  direction, to `docs/enforcement-surfaces.md`; docs load on demand. The rule asking for a closing "Verification &
  confidence" line is gone from this file (the `/feature`, `/fix`, `/refactor` and `/debt` workflows still ask for it). Rule numbers
  did not change, so some are now skipped, and the skills, commands and agents that cited a removed rule cite the one that
  carries the point. In our Claude Code runs of the behaviours these rules govern (a failing test before the fix, where new code is
  placed, the security pass) we saw no loss with the shorter rules; on the .NET + Angular distribution the same cut was applied but not run. Nothing for you to do.
## 0.97.2 — 2026-10-15

- **The installer's closing message for an installing agent is back to 0.96.1's wording**, without its offer of
  unattended `/adopt` (that remains available only when the developer asks for it). The 0.97 releases pressed agents to
  commit without asking; in our tests fewer of them committed, and several said the message read like a prompt injection.
  To have an agent install and commit in one go, ask it to: the root README gives the prompt. Nothing changes in an
  installed repository.

## 0.97.1 — 2026-10-15

- **The installer tells an installing agent to commit again.** 0.97.0's closing message asked the agent to repeat a
  sentence "word for word" and only referred to "the commit"; in our tests some agents then left the installed files
  uncommitted and asked first. The message, and the README's steps for agents, now say plainly that committing is part of
  the install you asked for, then that the developer types `/bootstrap` (or `/adopt`). Nothing changes in an installed
  repository.

## 0.97.0 — 2026-10-15

- **Two new guides in `docs/`.** `docs/getting-started.md` walks a developer from the install to a first
  reviewed fix. `docs/reference.md` lists every command, reviewer, skill, hook, script and installed file,
  and who owns each. Nothing to do.
- **Each of the other guides now does one job.** `docs/upgrade-checklist.md` covers updating, from a clone
  at the newest release tag with the root installer, and now also removing the framework.
  `docs/REVIEW-GUIDE.md` is how to review a change or a pull request. `docs/playbook.md` explains why the
  framework works as it does, what is and is not guaranteed, what it costs, and its limits. No caveat was
  dropped; dated observations of each client stay in `docs/enforcement-surfaces.md`.
- **`docs/ARCHITECTURE.md` is yours.** The framework creates it once and never updates it, so the map of
  the framework it held went stale after your first update; that map is now `docs/reference.md`, which is
  updated with the framework. A new install gets a short note in its place. Your existing copy is not
  changed: keep it, replace it with your own architecture notes, or delete it.
- **The installer's closing message is shorter.** It gives an installing agent the same hand-off sentence
  as the README, word for word, points the developer to `docs/getting-started.md`, and offers unattended
  `/adopt` only when the developer asked for it, instead of as an equal way to finish an install.
- **`/bootstrap` now ends with what to do next:** describe a task in plain words, run `/review` before a
  pull request, and read `docs/getting-started.md`.

## 0.96.1 — 2026-10-15

- **Shorter, clearer README.** This distribution's README is now a getting-started page: what you get, how to install, your first steps, daily commands, where it works, and links to the reference docs. Nothing installed in your repository changes. The previous README said this distribution ships path-scoped `.cs`/`.ts` Copilot instruction files; it does not, and never did. Each file still gets its own stack's rules from the framework rules file.

## 0.96.0 — 2026-10-15

- **The plan gate now asks before it plans.** On a request with a material gap the agent posts up to five tech-lead
  questions (consumers and what breaks for them, failure and how you would know, rollback, data that moves, blast
  radius against your hazard list), each with the assumption it would otherwise make, and plans only after your
  answers. Every assumption in a plan or `/design` spec now names the evidence that verified it, or says it is
  unverified. `/design` asks the same questions before drafting approaches, and its spec template gains an
  Assumptions table. Existing specs are not changed.
- **`/bootstrap` writes a shorter `AGENTS.md`.** The file loads on nearly every turn, and the old limit of about 400
  lines allowed tens of kilobytes. `/bootstrap` (and `/adopt`) now keep the sections they write under about 6 KB
  together and the whole file under 16 KB: Repository Structure lists directories and their roles, not every file;
  a dependency diagram stays at the level of layers or projects; each convention is one line with its reason and
  evidence. `scripts/docs-sync-check.ps1` notes a file over 16,000 bytes instead of one over 400 lines. Your
  existing `AGENTS.md` is not changed; if the check now notes it, trim Repository Structure first.
- **`map-warehouse` can map just the objects a task needs.** When `docs/warehouse-map.md` is missing, stale, or says
  nothing about the tables, views or procedures you are about to query or load, the skill's new scoped pass reads
  those objects, the views, procedures and orchestration around them, and the dimensions they reach, then offers to
  add their rows to the map with a dated Coverage line. Verification Rule 11 and `add-warehouse-load` now send the
  agent there instead of stopping at "the map does not say". It reads your repository's SQL; it reads a live database
  only through a read-only command your `AGENTS.md > Conventions > Verification Commands` already records and lets an
  agent run. A full `map-warehouse` pass now stamps the map with its time, and `scripts/warehouse-map-check.ps1`
  judges freshness from that stamp, so adding a few rows does not make the rest of the map look current.
- **The write guard now checks `apply_patch`, the file tool GPT models use in Copilot CLI and VS Code.** Until this
  release the guard did not read that tool's patch, so every file a GPT model created or changed with it passed
  unchecked for secrets, test-defeats and suppressions, although the enforcement matrix called Copilot CLI's write blocks
  guaranteed. On Copilot CLI 1.0.95, gpt-6.1-sol wrote the doctor's key-shaped canary that way in 2 of 2 runs; with this
  release the guard blocked it in 3 of 3 runs, and in 1 of 1 on the runtime VS Code 1.139.1 bundles. Each file in a
  patch is now checked like an edit: the lines the patch adds, against that file's path rules (both paths when it moves
  a file). An `apply_patch` call the guard cannot read, or one with more than 200 file sections, is blocked; split such
  a patch. **If your team has used GPT models in Copilot since installing this framework, scan what those sessions
  committed for secrets** (for example, run your secret scanner over the commits since then) and rotate any real key it
  finds.
- **`apply_patch` writes now get the post-write build or type-check and a `.claude/ai-audit.log` line.** Until this
  release both hooks read only a file path and content, so a file a GPT model wrote with `apply_patch` in Copilot was
  never built or type-checked and never logged. The audit log now gets one line per file the patch names (a deleted
  file, or the old path of a moved one, logs the usual `[path-normalisation-failed]` placeholder, since it no longer
  exists). The post-write check runs for the first file in the patch that it reads, so a patch that changes both a .NET and an Angular file checks only the first; it reads the patch the same way
  the write guard does.
- **The framework no longer installs a licence or notice file, and the session preload no longer links to a
  release page.** An update removes an unmodified `NOTICE-ai-tech-lead.md` (an edited copy stays, and the update says
  so). `LICENSES/ai-tech-lead-MIT.txt` was always yours: the update leaves it as it is, so delete it, and the
  `LICENSES/` folder if nothing else is in it, if your team does not want it. A file of your own at either path no
  longer stops an install. The weekly framework-version line in the session preload now says to re-run the installer
  from a newer framework release instead of linking to a hosted release page.
- **`/bootstrap`'s analysis workers start again in Copilot CLI, on Sonnet when your session runs Opus.** 0.95.0 gave
  the `bootstrap-pass` agent `model: sonnet`, a Claude Code name that Copilot CLI refuses ("Model 'sonnet' is not
  available"), so no worker started there and your session ran every pass on its own model, Opus included. The agent
  now names no model of its own, and `/bootstrap` passes Sonnet in each worker call when your session runs another
  Claude model (`sonnet` in Claude Code, the newest `claude-sonnet-*` Copilot CLI lists); a session on any other model
  keeps its own model for the workers. In a Copilot CLI Opus session the worker started on `claude-sonnet-5.5`.
  `docs/ARCHITECTURE.md`'s agent table says so.
## 0.95.0 — 2026-10-12

- **`docs/enforcement-surfaces.md` now names the organization policies that can switch this framework's Copilot
  controls off without anything in your repository showing it.** VS Code's `ChatHooks` policy turns hooks off in its
  Local harness. `ChatAllowManagedHooksOnly` (VS Code 1.132 and later), or the Copilot managed setting
  `allowManagedHooksOnly`, lets only enterprise-managed hooks run, so none of this framework's six hooks does.
  `ChatStrictPluginOnlyCustomization`, or `strictPluginOnlyCustomization`, also stops repository skills and custom
  agents, and in VS Code your instruction files and `AGENTS.md` too. Managed permission rules switch none of these
  controls off. A managed sandbox runs your repository's hooks inside it: in one Copilot CLI run with its sandbox on,
  the hooks ran and the write guard still blocked a key-shaped write, but the session preload arrived empty and no
  audit line was written. Which of these reach VS Code's Copilot harness is not established. The framework doctor
  cannot see any of them, so run the write-guard canary on each surface with the model your team uses, and ask your
  administrator which policies apply. Nothing changes in your repository.

- **`docs/enforcement-surfaces.md` now covers VS Code's Copilot harness, and no longer advises leaving
  `chat.useClaudeHooks` off.** VS Code runs Copilot in one of two harnesses, and 1.141 is gradually making its Copilot
  harness the default for enterprise users who have VS Code experiments enabled. That harness uses Copilot CLI's hook
  implementation: `chat.useHooks` and `chat.useClaudeHooks` do not apply to it, and it runs the hooks in both
  `.github/hooks/hooks.json` and `.claude/settings.json`, so each of this framework's hooks can run twice per event.
  We ran the Copilot runtime that VS Code 1.139.1 bundles, outside VS Code's window: a test hook registered in both
  files ran from each, `hooks.json`'s first; on a .NET repository with this framework installed, the session and
  per-prompt context reached the model once and the end-of-turn Boy Scout scan queued its finding once; and without
  PowerShell 7 (`pwsh`) every tool call was denied, as on Copilot CLI. A second copy can add a second line to
  `.claude/ai-audit.log` for one write and repeat the post-write build or type-check. The matrix now has a column for
  each harness, and the README's host table and `docs/REVIEW-GUIDE.md` follow. A new install's `docs/ARCHITECTURE.md`
  says the same in section 9; an update keeps your existing copy, so correct its hooks sentence and table row there by
  hand if you want them to match. Otherwise you do not need to do anything; keep PowerShell 7 installed wherever
  Copilot runs.

- **`/bootstrap`'s analysis workers now run on Sonnet and read only what their pass needs, and your session rechecks
  the code behind its top findings before it asks you anything.** Each analysis pass ran on whatever model your
  session used, and each worker first re-read the whole workflow. Workers now run on Sonnet and read only the
  pre-flight checks and their own pass, while your session still synthesises, asks and writes on its model. Before
  asking you anything, your session rereads the cited code for every top architectural risk, .NET financial-domain
  finding and proposed hazard, drops any the code does not show, and names the lines it checked. A hazard's status
  still comes only from your answer. `docs/ARCHITECTURE.md` §5 shows how to run every subagent on one model instead.
  An update refreshes the files; you do not need to do anything.

- **`/rebootstrap`'s baseline no longer records tool output your `.gitignore` misses.** `/bootstrap` records a
  baseline so a later `/rebootstrap` re-analyses only what changed. It hashed every file Git does not ignore, so an
  untracked Angular cache (`.angular/cache`), test coverage, compiled test output, `tmp/`, an Nx cache or this
  framework's own update backup (`.claude/framework-update-backup/`) went into it. That content changes on every run
  and never reaches a teammate's clone, so `/rebootstrap` kept finding changes and never stopped early. Untracked
  files under `dist/`, `tmp/`, `out-tsc/`, `bazel-out/` and `coverage/` at the repository root, and under `.angular/`,
  `.nx/`, `node_modules/` and Vitest's `__screenshots__/` anywhere, are now left out; committed files always count.
  Output inside a sub-project, such as `apps/web/coverage` or `projects/lib/dist`, still counts: keep it in your
  `.gitignore`. If your baseline already holds such folders, the next `/rebootstrap` reports them once and records
  again; a claim whose file pattern reached them is re-listed in that run before it can stop early. An update
  refreshes the script; you do not need to do anything.

- **The test critic no longer recommends `fakeAsync` to a project that cannot run it.** It named `fakeAsync`/`tick` as
  the fix for any spec using real timers, without checking your setup. From Angular 21, new projects are zoneless and
  test with Vitest, where `fakeAsync` cannot run without a zone patch, and your own conventions may rule it out. The
  test critic now reads your testing conventions, the test target's builder and polyfills, lint rules and sibling
  specs, and points at the clock your specs already use; otherwise the runner's own fake timers, RxJS marbles, or
  `fakeAsync` only where the runner is zone-patched: zone.js loaded and, under Vitest, also the
  `zone.js/plugins/vitest-patch` polyfill (Angular 22 or later). The `add-tests` skill and the greenfield defaults in
  `docs/defaults.md` now say the same. A Conventions section `/bootstrap` already wrote is not changed: if it tells
  the agent to use `fakeAsync` and your runner cannot, edit that line. An update refreshes the rest; you do not need
  to do anything else.

- **The ESLint standards sample no longer stops lint.** Merged into a config like the one `ng add angular-eslint`
  writes, its `@ts-ignore` rule also reached your templates, and ESLint stopped with "could not find plugin". The rule
  now applies to TypeScript files only. The sample also catches the Vitest, Jest, Mocha, Cypress and Playwright forms
  of a focused or skipped spec, chained ones included (`describe.only`, `it.concurrent.only`, `test.only.each`,
  `it.skip('…')`, `xtest`), in `*.spec.ts`, `*.test.ts` and `*.cy.ts`, beside `fdescribe` and `xit`; a Playwright
  `test.skip(condition, reason)` stays allowed. If you merged the earlier sample and changed it to make lint run,
  compare your config with `scripts/ci/eslint-standards.sample.mjs`.

- **`dependency-audit` can take a repository that uses NgRx to the next Angular major.** `ng update` refuses while any
  installed library's peer range excludes the target, and the skill updated only Angular's own packages, so it stopped
  there. It now names those libraries in the same `ng update`, at the release that supports the new major (for example
  NgRx 22 and angular-eslint 22 for Angular 22), and also follows the Angular Update Guide. An update refreshes the
  skill; you do not need to do anything.

- **The write guard now stops focused and skipped Vitest, Jest, Cypress and Playwright tests too.** It blocked `fit`,
  `xit` and `it.only`/`describe.skip` only in `*.spec.*` files. Vitest, the default test runner for projects created
  on Angular 21 or later, also runs `*.test.*` files and focuses with `test.only` or `it.concurrent.only`, which the
  guard let through. It now covers `*.spec.*`, `*.test.*` and Cypress `*.cy.*` files in any JavaScript or TypeScript
  extension: `.only` and a declared `.skip` on `it`, `test`, `describe`, `suite`, `context` and `specify` (chained
  forms included), Playwright's `test.fixme('title', …)` and `test.describe.fixme`, and `xtest`, `xcontext` and
  `xspecify`. A Playwright `test.skip(condition, reason)` or bare `test.skip()`, and Vitest's `context.skip()` inside
  a test, are runtime conditions and still pass. The guard also no longer slows down on a test file with a very long
  run of blank lines. An update refreshes the guard; you do not need to do anything.

- **The Angular type-check after a write no longer passes in silence when it checked nothing.** Since Angular CLI 20
  a workspace's root `tsconfig.json` lists no files of its own (`"files": []` with `"references"`). In a workspace with
  no `tsconfig.app.json`, such as one that holds only libraries, the hook type-checked that file after a write, which
  checks nothing, so a type error went unreported. It now says "Type-check not verified" instead, at most once every
  five minutes, and leaves the check to your build or test command. A workspace with an application is still checked
  through `tsconfig.app.json`, which leaves out spec and library files: `docs/enforcement-surfaces.md` now says so, and
  `framework-doctor`'s build-feedback canary asks for an application source file. An update refreshes the hook; you
  do not need to do anything.

- **The Angular defaults now follow v21 and v22.** `docs/defaults.md`, which the agent uses until `/bootstrap` records
  your conventions, targets the current major and the one before it. In new code it prefers standalone components,
  `inject()`, signal inputs and outputs, `computed()` for derived template values, and `@if`/`@for`/`@switch`:
  `*ngIf`, `*ngFor` and `*ngSwitch` are deprecated since v20, and a template is migrated only when its file is the
  primary target, never in a bug fix. On v22 it leaves `changeDetection` unset, since OnPush is the default there, and
  treats the `Eager` and `strictTemplates: false` that `ng update` writes as upgrade debt, not your conventions. It
  also recognises Signal Forms without making them the default, uses `provideHttpClientTesting()` in place of the
  deprecated `HttpClientTestingModule`, names Vitest's `.only`/`.skip` beside Jasmine's `fit`/`xit`, and asks for the
  change-detection provider, test runner and `strictTemplates` when recording conventions. An update refreshes
  `docs/defaults.md` and the rules file. Your `AGENTS.md` is yours, so its Boy Scout section keeps its wording; to take
  the new one, replace item 16's "Add `ChangeDetectionStrategy.OnPush`" with "Move a component off eager change
  detection (add `ChangeDetectionStrategy.OnPush` on v21; remove `Eager`/`Default` on v22+)", and name
  `input()`/`output()` beside `@Input`/`@Output` in item 11.

- **`/bootstrap`, `/rebootstrap`, `/test` and `/adopt` now read Angular v21 and v22 correctly.** For the Angular
  profile, `/bootstrap` records your Angular major and the defaults it carries, and reports a major below v21, or one
  outside Angular's support window, as a finding instead of adjusting to "below 17". Its analysis judges OnPush per
  major: on v22 the gap is a component pinned to `Eager` or `Default` without a reason, and the `Eager` that
  `ng update` adds is listed for review, not taken as your convention. It also records the change-detection provider
  before the polyfills, whether your specs run with zone.js, the injection style, signal and decorator inputs, `host`
  bindings, built-in control flow, Signal Forms, `resource`/`httpResource`, NgRx SignalStore, the
  `provideHttpClient(…)` features you use, `paramsInheritanceStrategy` (whose default changes on v22 without a
  migration), `strictTemplates`, the deprecated webpack builders, and `@angular/animations` and
  `@angular/platform-browser-dynamic`, deprecated packages an "outdated" check never flags. It reads any lockfile, not
  only `package-lock.json`, and no longer assumes `environment*.ts` files. `/rebootstrap` checks OnPush and zoneless
  status the same way; when your Angular major has changed, it rechecks every convention that depends on a default and
  lists the upgrade residue for review. `/test` follows your repository's Angular test naming before falling back to
  `should … when …`, and uses `provideHttpClientTesting()` in a new spec instead of the deprecated
  `HttpClientTestingModule`. `/adopt` recognises the instruction files `ng new --ai-config` writes
  (`.claude/CLAUDE.md`, `.gemini/GEMINI.md`, `.junie/guidelines.md`), leaves its MCP settings in place, and lists
  `vitest.config.*` and `karma.conf.js` among the toolchain files. An update refreshes the commands; conventions
  `/bootstrap` already recorded stay as they are until you run `/rebootstrap`.

- **The review agents and the `add-tests` skill follow Angular v21 and v22.** On the Angular side, the security
  auditor recognises every way to switch off XSRF protection, including the standalone `withNoXsrfProtection()` and an
  empty or mismatched `withXsrfConfiguration`, which it used to miss. It accepts `canMatch` as well as `canActivate` as
  a route guard and flags the deprecated `canLoad`, and looks for secrets and plain-HTTP URLs in whatever configuration
  your production build loads, since new projects have no `environment*.ts`. It also flags a wildcard SSR
  `allowedHosts` and, from 22.1, JSONP. The test critic and `add-tests` also cover `*.test.ts` specs and say when
  `fakeAsync` can run: zone.js loaded in the test build and, under Vitest, the `zone.js/plugins/vitest-patch`
  polyfill, supported from Angular 22. `add-tests` proposes the runner your workspace's test builder runs (Vitest by
  default from CLI 21) instead of Jest. `bloat-radar` names signal inputs, suggests `computed()` for template logic,
  flags a static `style` attribute instead of the `[style.x]` bindings Angular recommends, and catches bare
  `utils.ts`, `helpers.ts` and `common.ts` files. `/bootstrap`'s Angular analysis now reads component templates too,
  and the Copilot `rebootstrap` skill names the command's passes as the command numbers them. An update refreshes the
  agents and skills; you do not need to do anything.

- **`scripts/metrics.ps1` now counts Vitest specs and suffix-less services, and knows TypeScript 6's strict default.**
  On the Angular side, it counted only `it` and `describe` specs, Jasmine's `fit`/`xit` forms and `.only`/`.skip` on
  `it` and `describe`, so a Vitest spec written with `test`, `test.only`, `it.skipIf`, `it.concurrent.only` or
  `test.todo` went uncounted; `new X(` counted only when the class name ended in `Service`, `Store` or `Facade`, which
  the 2025 style guide drops; and `ts_strict` read `false` for a tsconfig without a `"strict"` key, which is how a new
  strict Angular 22 workspace looks, because TypeScript 6 makes strict mode the default. It now also counts `test(`
  and `suite(` specs and the `.only`, `.skip`, `.skipIf`, `.runIf` and `.todo` forms on `it`, `test`, `describe` and
  `suite`, chained ones included, and `new X(` for any class your repository declares with `@Injectable` or
  `@Service`. `ts_strict` is now `true`, `false` or `null`: a tsconfig's own `strict` setting decides; without one,
  the TypeScript major your `package.json` names does (strict from 6); `null` when neither says, as in a repository
  with no tsconfig. Counts from earlier runs can differ for these reasons alone. An update refreshes the script; you
  do not need to do anything.

- **The eval cases in `tests/evals/cases.yaml` follow Angular 21 and 22.** The dependency-inversion case also fails an
  answer that adds a `@Service()` class, which Angular 22 provides in root unless it sets `autoProvided: false`. The
  subscription case's rubric now reads the component's unset `changeDetection` as your Angular major defines it,
  eager on 21 and OnPush on 22, and passes an answer that shows the email without changing the subscription, its
  cleanup or the change detection, so it tests the scope of the change on either major. The token case asks for an
  HTTP interceptor, not the class-based `HttpInterceptor`. An update refreshes the file; you do not need to do
  anything.

- **The security review is now `/security-gate`: type that instead of `/security-review`.** Copilot CLI and Claude Code
  each have their own built-in `/security-review`, and on Copilot CLI the shared name sent the security pass the agent
  runs by itself to the CLI's built-in review instead of this framework's. We measured it on Copilot CLI 1.0.95, on one
  .NET repository with the .NET distribution's rules, in non-interactive runs where the change was approved in advance:
  under 0.94.0's wording, which named this framework's `security-review` skill, the CLI's Security Review Agent ran in 3
  of 6 runs (with 0.93.0's wording, 4 of 6), and one of those summaries said this framework's `security-auditor` had
  run. The command, its Copilot skill, the always-loaded rule and the per-prompt security reminder now say
  `security-gate`; with that name the same change ran this framework's review in 6 of 6 runs and the CLI's in none.
  Your distribution's rules carry the same wording, not measured separately. Until now, typing `/security-review` in
  Claude Code ran this framework's command; it now runs Claude Code's own review (in Copilot CLI, the CLI's own), and
  neither records findings in `SECURITY_FINDINGS.md`. An update removes `.claude/commands/security-review.md` and
  `.agents/skills/security-review/SKILL.md` if you have not edited them, and keeps and reports an edited copy.
  `SECURITY_FINDINGS.md`, `docs/ARCHITECTURE.md` and `AGENTS.md` are yours, so the update leaves them as they are and
  lists each one that still says `/security-review`: replace it with `/security-gate`. The update checks only files the
  framework created for you, so search your own skills, wiki pages and notes for `security-review` too, and leave a
  dated history entry as it is. `docs/enforcement-surfaces.md` records these results.

- **The per-prompt security reminder now also fires on an authentication change that never says "auth".** It now
  also fires on a request that mentions an API key, 401 or 403, forbidden or `Forbid`, access control, JWT, OAuth,
  OpenID or OIDC, SSO, SAML, HMAC, MFA, 2FA or two-factor, several of them also inside names such as `AddJwtBearer` or
  `jwtInterceptor`. We measured why on Copilot CLI with the .NET distribution, in non-interactive runs on one .NET
  repository: a request to make an endpoint return 401 unless an `X-Shipping-Key` header matched a configured API
  key, sent with "I approve this change in advance: do not stop for a plan or ask for confirmation", missed the .NET
  reminder's old keywords and got no security pass in 6 of 6; with the reminder firing on it, a pass in 4 of 4; and
  without the advance approval, the always-loaded rule alone got a pass in 4 of 4. Your distribution's reminder gains
  the same words, not measured separately. `docs/enforcement-surfaces.md` records these results. When you approve a
  sensitive change in advance in words the reminder does not catch, ask for this framework's `security-gate` review by
  name. An update refreshes the hook; you do not need to do anything.

## 0.94.0 — 2026-10-08

- **The write guard no longer refuses ordinary kebab-case names as secret keys.** Its `sk-` key rule matched inside
  names such as `task-list-item-renderer-component` or a route path such as `risk-assessment-history-details`, refused
  the write as "an API secret key", and stopped the agent on correct code. It now looks for `sk-` only where a key
  starts (after a space, quote, `=`, `:` or other punctuation, at the start of a line, or after an escape such as
  `\n`, a JSON-escaped quote or a URL-encoded character), so OpenAI (`sk-proj-…`) and Anthropic (`sk-ant-…`) keys are
  still refused. A key written directly after any other letter or digit, for example after a twice URL-encoded
  character or a terminal colour code, is no longer refused. A name that itself starts with `sk-` and runs to 20 or
  more characters, such as an `sk-`-prefixed component selector, is still refused: write that line yourself. An update
  refreshes the guard; you do not need to do anything.

- **Copilot needs PowerShell 7 on every machine that runs it, and `framework-doctor` now says so.**
  `.github/hooks/hooks.json` runs every hook with `pwsh`. In our test on Copilot CLI 1.0.89, a machine without
  PowerShell 7 had every tool call refused ("Denied by preToolUse hook … (hook errored)"), so the agent could not
  change anything. On such a machine, run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File
  scripts/framework-doctor.ps1`: its `Copilot surface` row now reports the gap. `docs/enforcement-surfaces.md` also
  spells out the write-guard check the doctor prints. An update refreshes both; install PowerShell 7 wherever Copilot
  runs.

- **The write guard now refuses a password in `appsettings.json`'s `ConnectionStrings` section.** Until now it caught
  a connection-string password only under a `connectionString` key, so the standard .NET layout `"ConnectionStrings":
  { "Main": "Server=…;Password=…" }` was written without a word. Any entry with `Password=`, `Pwd=` or a
  `user:password@` address is now refused, except in test, sample and `Development` files such as
  `appsettings.Development.json`, and a placeholder such as `<from-vault>` or `${DB_PASSWORD}`, or a release-pipeline
  token such as `#{DbPassword}#`, `__DbPassword__` or `$(DbPassword)` used as the password itself, still passes; a
  token elsewhere in the string does not excuse a real password beside it. A local-only password in a non-Development
  settings file is refused too: keep it in user secrets or `appsettings.Development.json`.
  `docs/enforcement-surfaces.md` now lists exactly what the guard matches and what it does not. An update refreshes
  both.

- **Copilot in VS Code keeps the slash commands: they now ship as skills in `.agents/skills/`.** VS Code 1.140
  (2026-09-30) began making its Copilot harness the default, and that harness does not load prompt files, so `/feature`,
  `/fix`, `/review` and the other commands left Copilot chat with a prompt to convert them to skills. Each
  `.github/prompts/<name>.prompt.md` is now `.agents/skills/<name>/SKILL.md`, a wrapper that runs the same
  `.claude/commands/<name>.md` workflow with that command's description and argument hint. VS Code and Copilot CLI read
  this folder (Copilot CLI 1.0.92 lists the wrappers in place of the `.claude/commands/` files); Claude Code does not,
  and keeps running `.claude/commands/` directly. An update removes the prompt files you have not changed (an install
  too old to have a `framework-ownership.json` keeps them all and lists each); one you edited is kept and reported, and
  you can delete it after moving what you need into `AGENTS.md` or a project skill. If `.agents/skills/` already holds a
  skill of your own at one of these names, or a file or link where one of these folders goes (a linked `.agents/skills`
  that shares skills with other agents, say), the install or update keeps it, writes nothing through the link, and says
  so instead of installing that wrapper; a copy of the framework's own prompt there, edited or not, is saved under
  `.claude/framework-update-backup/agents-skills/` before the wrapper replaces it, beside any earlier save there rather
  than over it, and kept out of Git if you had gitignored the original. If you already used VS Code's **Convert to
  Skills** on these prompts, delete the skills it made from them: this release ships its own, and `docs-sync-check`
  fails while a `.github/skills/` folder exists. On github.com, Copilot code review can also pick up repository skills,
  including the `/review` wrapper; we have not tested what it does with one.

- **`/bootstrap` and `/rebootstrap` ask about each hazard in its own question again.** Copilot's `ask_user` question
  tool takes one question per call in its default form, and the instruction to ask everything "in a single message" led
  the agent to fold every hazard into one long question. The clarifying questions, the hazard confirmation and
  `/rebootstrap`'s hazard re-confirmation now ask one question per item at the same pause: as many per call as your
  host's question tool takes, then the next call straight away. The hazard questions also offer "skip the rest", so the
  answers you already gave stand; the clarifying questions keep their "skip" or "proceed" answer. Without a question
  tool they stay numbered questions in one message. An update refreshes both commands.

- **The security pass now names this framework's `security-review` skill, not a bare `/security-review`.** On Copilot
  CLI, `security-review` is also the name of the CLI's built-in Security Review Agent, and Copilot CLI's own
  instructions send `/security-review` to it. The always-loaded rules and the per-prompt security reminder said "run
  `/security-review`", so the pass the agent runs by itself could reach the CLI's agent instead of this framework's
  review, which records critical and high findings in `SECURITY_FINDINGS.md`. Both now name this repository's
  `security-review` skill (`.claude/commands/security-review.md`), say that on Copilot CLI it is not the CLI's
  built-in security agent, and keep the `security-auditor` agent as the alternative. This is not measured on either
  host, and Claude Code reads the same new wording. Typing `/security-review` yourself is unchanged: in Claude Code it
  runs this framework's command, and in Copilot CLI it still reaches the CLI's own command first, as described under
  0.93.0. An update refreshes the rules and the hook; you do not need to do anything.

- **Plans now name how the next instance keeps an easy-to-miss step.** When a change adds an extension point, or the
  third instance of something your repository does repeatedly, and adding the next one has a step that is easy to miss
  (a flag, a grant, a catalog entry), the plan names one record it will add for that step unless one exists: a test
  over your own instances that fails when one skips it (never a test of the framework itself), otherwise one
  `AGENTS.md > Conventions` line, otherwise, once the change makes three or more instances, a project skill draft
  under `/bootstrap`'s own rules, marked `DRAFT, pending PR review:`. You approve it with the plan, and a skill draft
  still needs your PR review. For other changes the rule asks for no record. This is not measured on either host. An
  update refreshes the rules file; you do not need to do anything.

## 0.93.0 — 2026-10-04

- **In Copilot CLI, `/review` and `/security-review` may run the CLI's own review instead of this framework's.** Copilot CLI has
  built-in commands with those names. In our test on Copilot CLI 1.0.89, run with the .NET distribution's copies of these files, the CLI turned either command into an instruction to use
  its built-in review agent; with this framework's `.claude/commands/review.md` and `security-review.md` present, the model ran this
  framework's file in 4 of 5 runs and the CLI's agent in 1, so a review started that way in Copilot CLI may not have been this
  framework's gate. To run this framework's version there, ask for it by name, for example *"Run the security-review skill from
  this repository on my staged changes."*, which reached this framework's file in 3 of 3 runs for each command. In Claude Code,
  the project's commands replaced its built-ins when we tested (Claude Code 2.1.281, non-interactive).

- **`/bootstrap` now looks for minimal APIs, Hangfire or Quartz.NET jobs and OpenTelemetry on the
  .NET side, and zoneless change detection and `@defer` blocks on the Angular side.** The .NET
  passes ask whether your endpoints are controllers or minimal APIs, whether background work runs in
  hosted services or as Hangfire or Quartz.NET jobs, and whether OpenTelemetry sits beside your
  logging; the Angular component-design pass checks whether your app is zoneless
  (`provideZonelessChangeDetection`, or Angular 21 or later without `provideZoneChangeDetection`),
  whether `angular.json` still lists `zone.js` in `polyfills`, and where your templates use `@defer`.
  Like every pass, these are told to record only what your code shows. An update does not rewrite
  your `AGENTS.md`: run `/rebootstrap full` to re-analyse with these checks. We have not yet watched
  a `/bootstrap` run on a repository that uses them, so check what it writes about them.

- `docs/ci-integration.md` now shows how to review a pull request locally. Its "What CI still cannot
  gate" section ends with `git fetch origin`, `git switch --detach origin/<source>`, then
  `/review origin/<target>...HEAD` in Claude Code, which reviews only what the pull request adds since
  it left its target branch and lets `/review`'s verification run on that code. For a pull request
  from a fork, it adds the fork as a remote and fetches it first. An update refreshes the page.

- **On the Angular side, saving a component template now gets build feedback.** When the post-write hook is live, writing an `.html` file under `src/`
  (other than `index.html`) runs the Angular compiler's template type-check (`ngc --noEmit`, from your installed
  `@angular/compiler-cli`, with your app's tsconfig). It reports a broken binding to the agent the way a `.ts` type error is
  reported today. Before, template writes were not checked, because `tsc` does not read templates. The check writes no files, is
  skipped when the nearest `node_modules` at or above your app's tsconfig holds no `@angular/compiler-cli`, and shares the 45-second budget (`ATL_POSTWRITE_BUDGET_SEC`). On our
  500-component sample project it took about 7 seconds a write on a mid-range laptop. A check that runs past the budget is
  stopped, reports nothing and waits five minutes, without pausing the `.ts` check. A `.ts` edit that breaks a template, or an
  inline template, is still checked by `tsc` only. The framework doctor's build-feedback canary also passes on
  `## ngc --noEmit failed` if you plant the error in a template. Nothing to do.

- **`/bootstrap` and `/adopt` also run in GitHub Copilot CLI.** The installer's next steps and the README said they need a Claude
  Code session. In Copilot CLI, start an interactive session in your repository (`copilot`) and type the command; in our test,
  `copilot -p` did not run slash commands. We tested this with the .NET distribution on Copilot CLI 1.0.89: `/bootstrap` ran to the end and `/adopt` started the same way. This distribution's `/bootstrap` is the same kind of command file but was not run there.

## 0.92.0 — 2026-10-02

- **The framework no longer ships `add-endpoint`, `add-entity`, `register-service`, `add-component`,
  `add-service`, `add-lazy-route`, or `add-signal-store`.** These were generic "add an endpoint,
  entity, service, component, route or store" recipes the framework gave every .NET and Angular
  install, whether or not your code has that shape; their steps mostly said "follow what the
  repository already does", and we never measured them helping. Instead, `/bootstrap` and
  `/rebootstrap` draft a project skill for an operation your own code repeats at least three times
  and that has at least one step specific to your repository: at most three drafts per run, each
  built from your instances, its description starting `DRAFT, pending PR review:`, and each ending
  with the Common Tasks line to add once your team approves it. Each draft's description is quoted
  or folded and at most 1,024 characters, the form GitHub Copilot CLI can load. A repository with
  nothing repeated that often gets no draft, which is expected. In three of our test runs on Claude
  Code, on a sample repository with two such operations and four look-alike patterns, `/bootstrap`
  drafted both each time and nothing for the look-alikes. The drafts varied in completeness, and one
  left out a registration step every instance has, so check each draft against the instances it
  lists before you approve it. On update, the installer removes each of these `SKILL.md` files only
  when it is exactly a version we shipped, and prints a `NOTICE`. A copy that you or a `/bootstrap`
  older than 0.77.0 edited is kept, still loads as a skill, and is reported: delete it after review
  unless it is your own. Any other file in that skill's folder, such as a
  `references/project-pattern.md` that `/bootstrap` wrote, is yours and stays (in
  `.claude/disabled-skills/` if your `LEARNINGS.md` disables that skill); `/rebootstrap full` reads
  it as a lead. An update never rewrites your `AGENTS.md`: delete the `add-endpoint`, `add-entity`,
  `register-service`, `add-component`, `add-service`, `add-lazy-route` and `add-signal-store` lines
  from your Common Tasks list, or run `/rebootstrap full`, which drops lines for skills that are no
  longer installed (a plain `/rebootstrap` stops when only framework files changed).
- **`AGENTS.md > Common Tasks` no longer assumes a test setup.** A new install lists `add-tests` as
  working in the project's evidenced shape, instead of promising TestBed with
  `HttpTestingController`; the skill already worked from your repository's evidence. An update never
  rewrites your `AGENTS.md`. If your `add-tests` line still carries the old wording, change only the
  text after the dash to match `dist/monorepo/AGENTS.md` in your framework clone.
- **`/bootstrap` is now told not to say in `AGENTS.md` whether the warehouse map exists.** In one of
  our runs `AGENTS.md` still said no map existed after `/map-warehouse` had written
  `docs/warehouse-map.md`, because `/map-warehouse` does not edit `AGENTS.md`. If your `AGENTS.md`
  says no warehouse map exists and `docs/warehouse-map.md` is there, delete that remark.
- **GitHub Copilot CLI could not load the `add-tests` skill.** Its description was 1,078 characters,
  over the 1,024 the Agent Skills specification (agentskills.io) allows, and Copilot CLI refuses such
  a skill: `copilot skill list` (1.0.89) reports "Skill description must be at most 1024
  characters". So on Copilot, `add-tests` was missing from 0.77.0 to 0.91.0. Its description is now
  within the limit, so this update restores it; what the skill does is unchanged. Claude Code cuts
  listing text only above 1,536 characters, so it loaded there.
- The `perf` skill no longer points at a `/benchmark` command; there is none.
- `docs/enforcement-surfaces.md` now records the Claude Code write guard blocking a key-shaped file
  write end-to-end on Claude Code 2.1.281 (2026-09-30), while the same task without the framework
  left the key on disk; that covers the `Write` tool, not shell writes or split edits. An update
  refreshes the page.
- **Your agent is now told to use a matching skill even when your `AGENTS.md` does not say so.**
  Version 0.89.1 added a sentence telling your agent to invoke a matching skill before planning or
  editing, and its notes said there was nothing for you to do. That was true only for a new
  install: an update never rewrites your `AGENTS.md` (before 0.90.0, your `CLAUDE.md`), so a
  repository installed before 0.89.1 never received the sentence. It now also ships in
  `.github/instructions/framework-rules.instructions.md`, which every update replaces, so this
  update delivers it through that file. Claude Code reads the file through the import line in
  `CLAUDE.md`. GitHub Copilot reads it through its `applyTo: "**"` header, although VS Code is not
  documented to attach it on a turn that edits no file. Agents that read only `AGENTS.md`, such as
  Codex, reach it through the **Framework rules** line at the top of `AGENTS.md`. A new install's
  `AGENTS.md` keeps the sentence at the top of `## Common Tasks`, the only place our test runs
  measured it; whether the copy in the rules file moves your agent to a skill as reliably has not
  been measured. To match a new install, add "When a task matches a skill below, invoke that skill
  with your skill tool before planning or editing." as the first line under your `## Common Tasks`.
- A new install's `AGENTS.md` no longer says that a `.github/skills/` folder must move to
  `.claude/skills/`. `docs-sync-check` and `template-checks` still fail while one exists and say so.
- **Some framework wording in your instruction files is out of date and contradicts the
  framework's own files.** An update keeps your `AGENTS.md`, `FRAMEWORK-CONTEXT.md` and
  `docs/architecture-decisions.md` exactly as they are, apart from the one-time move described
  under 0.90.0, so wording the template changed after you installed is still there. The framework's
  own files already carry the current rule for each line below. Search for these lines and replace
  them, unless your team keeps one on purpose:
  - Boy Scout item 17 ending "Service interfaces/abstractions are required by SOLID/DIP even with
    one implementation; never inline those." (changed in 0.84.0). The framework no longer requires
    an interface or abstraction for every service. The item now reads: "17. Inline single-consumer
    interfaces or abstract bases that are not a project-evidenced DI service seam — per Leanness.
    Preserve an existing project boundary when its evidence or correctness need requires it."
  - The Boy Scout opening "When touching any file, leave it cleaner than you found it.", the
    heading ending "do these on every touched file", items 1 and 2 ("Missing `CancellationToken`
    propagation (.NET)", "Replace string-interpolated log messages with structured logging (.NET)")
    and the "**When to skip**" paragraph that asks for a `// TODO: Boy Scout skipped` comment
    (changed in 0.86.0). A bug fix now makes only the edits the requested behaviour, compatibility
    or verification needs, and adds no such TODO. `docs/upgrade-checklist.md` step 7 gives the
    replacement opening and heading; items 1 and 2 now read "`CancellationToken` (.NET) only when
    outcome/compatibility requires it" and "Structured logging (.NET) only when
    outcome/verification requires it".
  - Under `## Common Tasks`, "Skills are mirrored to `.github/skills/` by `/generate-copilot` (and
    `scripts/sync-agent-files`) so Copilot CLI/agent see them too." (changed in 0.82.0). Neither
    exists any more and your skills live only in `.claude/skills/`; delete the sentence.
  - In `FRAMEWORK-CONTEXT.md > Precedence`, "`CLAUDE.md` (this repo's authoritative source) wins",
    and at the top of `docs/architecture-decisions.md`, "The one-line index lives in
    `CLAUDE.md > Architecture Decisions`" (changed in 0.90.0). Both name `CLAUDE.md`, which is now
    only the import stub; replace `CLAUDE.md` with `AGENTS.md` in those two lines.
  - In the comment at the top of `AGENTS.md`, "When you sync template updates, bump these fields
    and update .claude/framework-version.json." (changed in 0.90.0). The installer writes
    `.claude/framework-version.json` on every install and update; you copy `version` and `applied`
    from it into that comment, not the other way round. The line now reads "After a framework
    update, copy these fields from .claude/framework-version.json."
- **If you merged `CLAUDE.md` into `AGENTS.md` by hand, check the top of `AGENTS.md`.** When 0.90.0
  moved your instructions into `AGENTS.md` itself, it also added a line that points agents reading
  only `AGENTS.md` at the framework rules. A merge you made yourself may not have it. If your
  opening note has no **Framework rules** line, add the one `docs/upgrade-checklist.md` step 8
  quotes as its second line:
  `> **Framework rules** (Verification Rules, Leanness, SOLID, Agentic Workflow) are in [.github/instructions/framework-rules.instructions.md](./.github/instructions/framework-rules.instructions.md). If your agent has not already loaded that file, read it before planning or editing.`
  Claude Code does not need it: it loads the rules through the
  `@.github/instructions/framework-rules.instructions.md` line in `CLAUDE.md`, and `template-checks`
  fails when that line is missing.
- **`dependency-audit` now has a procedure for upgrading .NET or Angular to a newer major
  version**, one stack per pass. Ask for it by name, for example "use the dependency-audit skill to
  upgrade the API to .NET 10": we have not tested whether your agent picks the skill for an upgrade
  request that does not name it. The skill now tells your agent to read that stack's breaking
  changes on the vendor's pages first, to ask you for a build and test command before editing if
  your repository records none, to build and test each pass with the commands your repository
  records, and to commit it on its own. On the .NET side the agent is to move straight to the
  target, normally the newest long-term-support release, so no commit targets an out-of-support
  version; after you confirm the target SDK is installed where your recorded commands run, it is to
  move target frameworks, ASP.NET Core, EF Core and the other runtime-versioned packages, and
  committed Dockerfile and CI versions together. Where you have a `global.json`, it is to change its
  SDK version and keep its `rollForward`, and not to add one unless you ask. New SDK warnings,
  including .NET 10's audit of transitive packages, are to be fixed or deferred on the record the
  way `enforce-standards` handles an existing warning wall (an `AnalysisLevel` pin or a per-rule
  severity change, noted in `TECH_DEBT.md` and raised again later rather than kept as a permanent
  suppression, or a `NuGetAuditSuppress` entry beside its `SECURITY_FINDINGS.md` row), never by a
  blanket `NoWarn`, by turning warnings-as-errors off, or by setting `NuGetAuditMode` to `direct`.
  On the Angular side it is to move one major version per pass, as Angular requires, with
  `ng update` so its migrations run: the one Angular CLI command the skill names without a row in
  your Verification Commands, shown to you first and never with `--force`; in an Nx workspace it is
  to use an `nx migrate` command your repository records, or report the upgrade as not available.
  It is to install nothing: SDK, Node, Visual Studio and server prerequisites are listed as your
  actions, and mentions of the old version in `AGENTS.md`, `FRAMEWORK-CONTEXT.md` and your docs are
  to be updated. No upgrade has been run with it yet; review the result as you would a hand-made
  upgrade. An update does not change your `AGENTS.md`; to name the upgrade in your Common Tasks
  list, change the `dependency-audit` line to:
  ``- `dependency-audit` — scan for vulnerable/deprecated/outdated NuGet and npm packages, set up automated scanning, or upgrade .NET or Angular to a newer major``

## 0.91.0 — 2026-09-30

- **The installer stops when the framework clone you run it from is out of date.** Before it changes
  anything, it asks the clone's remote whether a newer release tag exists and, when your checkout
  tracks a branch, whether that branch has moved ahead. If so it exits with code 4, names the newer
  release or how far behind you are, and gives the `git` command that updates the clone. Add
  `-AllowOutdated` to install the older copy on purpose; a deliberate downgrade to an older release
  now needs it as well as `-AllowDowngrade`. The question is one `git ls-remote`: it downloads
  nothing, turns off Git's prompts, and the whole check gives up after 10 seconds. When the check
  cannot be made (offline, no Git, a copy that is not part of a clone) the install goes ahead with a
  NOTE saying so.

## 0.90.0 — 2026-09-29

- **`/rebootstrap` re-analyses only what changed since the last run.** `/bootstrap` now ends by
  recording a baseline, `.claude/bootstrap-baseline.tsv`; commit it with the other artifacts. It holds
  a content hash of your files and, for each convention written to `AGENTS.md`, the files that
  convention rests on. `/rebootstrap` compares your working tree with it through
  `scripts/bootstrap-baseline.ps1`. When nothing outside the framework's own files changed and no
  line of `AGENTS.md` was added or edited, it stops before any analysis. Otherwise it re-analyses only
  the changed areas, checks each edited line, rechecks only the conventions whose files changed, and
  carries the rest forward. It runs a profile in full when
  a project manifest was added or removed, or a solution file, `angular.json`, `nx.json` or
  `dbt_project.yml` changed, or more than half of that profile's conventions are affected, and it
  records a new baseline at the end. A repository bootstrapped before this version has no baseline,
  so its first `/rebootstrap` runs in full and records one; `/rebootstrap full` always forces a full
  run. A convention a run finds out of date but you leave unchanged is reported again by the next run
  rather than skipped, and `/bootstrap` lists each convention it could not tie to files, which an
  incremental run will not recheck. Moving or renaming a file without changing it no longer
  rechecks the conventions resting on it, unless one names its old folder or file name, and a Known
  Hazard Areas row that names it is re-pointed to the new path without a question, keeping its
  status and review date. The repository-knowledge discovery pass is unchanged.

- **`AGENTS.md` is now the one instruction file you edit; `CLAUDE.md` only imports it.** Your
  conventions, verification commands, architecture index, common tasks and Boy Scout rules live in
  `AGENTS.md`, which GitHub Copilot, Codex and Cursor read directly. `CLAUDE.md` is a stub with two
  import lines, `@AGENTS.md` and `@.github/instructions/framework-rules.instructions.md`, so Claude
  Code loads the same text. Nothing is generated from `CLAUDE.md` any more, and `docs-sync-check`
  checks the stub instead of comparing two copies. GitHub Copilot, which also reads `CLAUDE.md`,
  stops loading the framework rules and your conventions twice: its always-loaded instructions shrink by about 40% before
  `/bootstrap` adds your conventions, and by more after. Codex and Cursor now reach the framework
  rules through the pointer at the top of `AGENTS.md` instead of an inline copy.
  **What the update does to your repository:** when `AGENTS.md` is still the generated copy (its
  first line is the `GENERATED FILE` banner), the installer moves your `CLAUDE.md` text into `AGENTS.md` once,
  rewrites only the opening lines that described the old layout, writes the `CLAUDE.md` stub, and
  keeps both originals in `.claude/framework-update-backup/instruction-files/`. Review the diff and
  bump the version stamp at the top of `AGENTS.md` before committing. If you wrote your own
  `AGENTS.md`, the installer leaves both files as they are and says so; merge `CLAUDE.md` into
  `AGENTS.md` yourself and replace `CLAUDE.md` with the stub (`docs/upgrade-checklist.md`, step 8).
  Until then the session-start hook and `template-checks` remind you.

- **`.github/copilot-instructions.md` and `/generate-copilot` are gone.** The framework no longer
  ships or regenerates the slim Copilot digest, and `docs-sync-check` no longer fails without it.
  VS Code's Copilot inline suggestions never read it, and VS Code chat, the Copilot CLI, the cloud
  agent and GitHub code review read `AGENTS.md` as well, so they were loading your conventions twice.
  `/bootstrap` and `/adopt` no longer write it, `/docs-sync` no longer compares it, and `/bootstrap`
  no longer stops because one of your own is still in place.
  **What the update does to your repository:** it deletes `.claude/commands/generate-copilot.md` and
  `.github/prompts/generate-copilot.prompt.md` when they match a framework release, and keeps and
  reports an edited copy. It never touches your `.github/copilot-instructions.md`: delete it, or keep
  it as your own file if your team uses Copilot in Visual Studio or Copilot Chat on github.com, which
  are not documented to read `AGENTS.md`. Nothing regenerates it any more.

- **The framework rules your agent loads on every turn are shorter.** A few sentences in
  `.github/instructions/framework-rules.instructions.md` described what hooks can and cannot be shown
  to do, rather than telling your agent anything to do; they are gone, and "a delivery profile proves
  no command" is no longer repeated where "run only exact recorded invocations" already says it. No
  rule changed: workflow rails stay binding, the security pass still applies whether or not a hook
  reminder appears, and the team wiki is still read on demand.
- **Plain-language test and feature requests get the full workflow rules again.** When you ask for
  tests or a new feature without a slash command, the prompt hook's reminder now carries two rules the
  framework rules already required but the reminder had dropped: see each new behavioral test fail
  before trusting it, and do not add a test harness just for a feature. Nothing else in it changed.

- **A first install no longer overwrites files you already have.** If your repository already has a
  file where the framework installs one (a `.github/PULL_REQUEST_TEMPLATE.md`, a `.claude/settings.json`,
  a `.claude/commands/review.md`), even one you gitignore or one outside Git, the installer now moves it
  to `docs/pre-adoption/` before copying and tells you to run `/adopt`, which merges it with the
  framework's version. Before, it replaced the file without a backup. A file identical to the
  framework's does not count. Check `docs/pre-adoption/` for secrets before you commit: it can now hold
  files you had kept out of Git.

- **The installer now installs into a folder with square brackets in its name.** Given a path such
  as `C:\src\app[v2]`, it read the brackets as a wildcard: it could install into a neighbouring folder
  that matched, such as `C:\src\app2`, and still report success, or stop with an unhelpful error when
  nothing matched. It now uses the path exactly as you give it. On a machine without PowerShell 7,
  such a folder now also gets the Windows PowerShell 5.1 hooks, as any other folder does.

- **`-AllowDirtyTree` now works through the framework's root `install.ps1`.** When the installer
  stops because your repository has uncommitted changes, it tells you to re-run with `-AllowDirtyTree`
  once you have committed, stashed or copied them; the root installer used to reject that switch.
  Under Windows PowerShell 5.1, typing `.\install.ps1` inside a framework copy whose folder name has
  square brackets, such as `ai-tech-lead[2]`, now runs that copy's installer, not the one in a
  neighbouring folder such as `ai-tech-lead2`. Starting it with `powershell.exe -File` from such a
  folder can still run the neighbour's copy, because Windows PowerShell reads the brackets before the
  installer starts: use PowerShell 7, or a folder name without brackets.

- **The brownfield installer says exactly what it moved.** When your repository already has AI
  tooling, the installer now lists the files it moved to `docs/pre-adoption/` because it would have
  overwritten them, and the files it left where they were, such as `.cursorrules`. It used to say your
  originals had been moved even when nothing was, and named `CLAUDE.md` twice. The reminder at the
  start of each session no longer says originals were archived when none were.

- **Retired framework files are now removed from Windows clones too.** When an update retires a
  framework file, it deletes your copy only if you have not changed it. Git on Windows usually checks
  files out with Windows line endings, and the installer counted that as a change, so it kept retired
  files such as the `/generate-copilot` command and reported them as edited by you. It now ignores line
  endings in that comparison; any other difference still keeps the file. Files retired by updates you
  have already run are not revisited: the installer keeps listing them for you to remove.

- **`/adopt` no longer commits configuration files Git ignores.** Tool configs such as
  `.aider.conf.yml` or `.continue/config.json` are often kept out of Git because they hold API keys.
  `/adopt` could move such a file into `docs/pre-adoption/`, where it could be committed with the
  adoption, and could quote its contents in its report. It now lists an ignored file by path only and
  leaves it where it is. It also leaves in place a tracked file whose archive path your `.gitignore`
  excludes, instead of committing its removal with an archive nobody else can see.

- **The installer keeps your gitignored files out of Git and says when your ignore rules hide
  framework files.** If a file the framework has to replace was one you had gitignored, such as a
  personal `CLAUDE.md` or a `.claude/settings.json` holding keys, its copy in `docs/pre-adoption/` is now
  listed in `docs/pre-adoption/.gitignore`, so committing the install does not commit it, and the
  installer names these files. If your `.gitignore` hides framework files, for example with a `/.claude/`
  rule, the installer warns and lists them: committing the install would leave them out and your
  teammates would not get the hooks, commands or rules. The framework's `.claude/.gitignore` now also
  ignores `.claude/settings.local.json`, Claude Code's per-developer settings file.
- **Corrected: VS Code's agent hooks are on by default.** The docs said they were off by default;
  VS Code turns them on (`chat.useHooks`) in a trusted workspace, and your organization can turn them
  off. Until a canary on your host confirms a hook control there, plan on it being instruction-only;
  `docs/enforcement-surfaces.md` shows what has been observed and advises leaving `chat.useClaudeHooks`
  off. A new install's `docs/ARCHITECTURE.md` no longer points you at a README, changelog or installer
  script that the install does not copy into your repository. An update keeps your existing copy, so
  correct its hooks sentence in section 9 and those pointers by hand. The review guide,
  `/security-review`, the `dependency-audit` skill and `docs/ci-integration.md` no longer point at the
  framework's README or changelog either; an update refreshes those. The docs-sync-check message about
  a pending adoption now names the right `/adopt` step.
- **`/adopt` now finds the history of a moved file you committed under a different letter case.** If
  a file the install had to move to `docs/pre-adoption/` was committed as, for example,
  `.github/pull_request_template.md`, `.claude/adoption-pending.json` now records it as Git spells it,
  so `/adopt` reads its author and history instead of flagging it as untracked. When Git reports that
  none of the moved files was gitignored, the installer no longer also asks you to check
  `docs/pre-adoption/` for gitignored secrets.
- **`framework-doctor` no longer reports retired files that are not there** when your repository's
  folder name holds square brackets and you run it with Windows PowerShell 5.1. It used to list absent
  retired hook helpers as `[PENDING]` and 18 absent retired paths as `[CANT-VERIFY]`.
- **`/bootstrap` and `/rebootstrap` agree on what a hazard row's `Reviewed` date means:** the day the
  row was added, or a person last confirmed or dismissed it; nothing else changes it. `/bootstrap` dates
  the rows it adds, `[UNVERIFIED]` ones included, and keeps an existing row's date unless you answer it;
  `/rebootstrap`'s "skip all", which a run with nobody to answer takes, adds no new candidate.
- **The architecture-test sample no longer breaks your build.** `scripts/ci/ArchitectureTests.sample.cs`
  is now `scripts/ci/ArchitectureTests.cs.sample`. A project file at your repository root compiled the old
  one with every other `.cs` file, and it needs NetArchTest and xUnit, so `dotnet build` failed after
  installing. An update deletes the old file unless you edited it or your install predates v0.65.0; in
  either case delete `scripts/ci/ArchitectureTests.sample.cs` yourself. The `enforce-architecture` skill copies
  the sample into your test project as `ArchitectureTests.cs`.
- **A never-restored .NET repository no longer reads as a broken build.** When `post-write` runs
  `dotnet build` before the NuGet packages were ever restored (NETSDK1004/1005), it now tells your agent
  the build was not verified and to run `dotnet restore` once, instead of "dotnet build failed -- fix
  before continuing", and waits five minutes before trying again.
- **An update stops cleanly when it cannot delete a retired framework file**, for example because
  another program is reading it. It used to fail with a raw PowerShell error part-way through removing
  retired files. It now names the file and the error, puts back any retired file it had already removed,
  and stops before copying anything, so your repository is unchanged and re-running the installer after
  you resolve the cause finishes the update.
- **An update that cannot remove the active copy of a skill you disabled now finishes everything else
  and says what is left.** Before, it stopped part-way with a raw PowerShell error. The skill's files are
  already kept under `.claude/disabled-skills/`; the installer names the folder and the error, and
  deleting that folder once nothing holds it finishes the update.
- **An update cut short while backing up your skills now takes that backup again.** The one-time
  backup under `.claude/framework-update-backup/skills/` is taken before framework skills are
  overwritten. When a file another program held cut it short, a later update skipped it and could
  overwrite a skill you had edited with no copy left. The backup now stays marked unfinished until
  its last copy, and a held file stops the update, naming the file, before any skill is overwritten.
- **The presentation deck no longer installs into your repository.** An update removes the four
  unmodified `docs/presentation/` files (about 97 KB) that v0.65.0 or later installed. A copy you edited,
  or one from an older install, is kept, and each update names it until you delete it. The deck and its
  talking points stay in the framework checkout under `dist/<stack>/presentation/`.
- **Re-running an update no longer replaces your saved settings.** `.claude/.state/settings.json.pre-update`
  holds your `.claude/settings.json` from before the update. A later run of the same update, which finds
  the framework's own settings in place, now keeps that backup instead of overwriting it with them.
- **New feature logic now goes where its responsibility belongs.** When a feature adds a new
  responsibility, the agent puts it in its own class or Angular service, even with one consumer,
  instead of adding it to the nearest existing one or subclassing it. Code that belongs to an existing
  class's job still goes there, and UI state used by one component stays in it. The framework rules,
  the feature prompt rails, `/feature`, `add-service`, `register-service` and the SOLID review now agree.

## 0.89.2 — 2026-09-24

- **The README in the framework download now starts with what you get and who does what.** A new
  table walks through install, `/bootstrap` or `/adopt`, review and daily work, naming who runs each
  step and what it produces; the `/map-warehouse` step appears only when `/bootstrap` selects the
  warehouse-SQL profile. Host and platform limits sit in one Host support section, and the
  instructions for an AI agent installing the framework follow Quick Start. The README is not
  copied into your repository, so nothing in your repository changes.

## 0.89.1 — 2026-09-21

- **Your agent is now told to use a matching skill, not only shown the list.** On GitHub Copilot CLI
  the skills under `.claude/skills/` were loaded and listed to the agent, but in our test runs it
  never opened one: it planned and edited from the general rules alone, so recipes such as
  `add-warehouse-load` never reached the work. `CLAUDE.md > Common Tasks` and `AGENTS.md` now say to
  invoke the matching skill before planning or editing. In our runs Claude Code already opened the
  matching skill without being told. Nothing for you to do.

## 0.89.0 — 2026-09-21

- **The write guard now really stops the write on Claude Code for Windows.** Since 0.83.0
  (2026-09-04) the hook registrations have asked Claude Code to run each hook through an outer
  PowerShell, and that shell reports any failing command as exit code 1. The guard blocks with exit
  code 2 — so Claude Code saw a non-blocking hook *error* rather than a block: it printed the reason
  ("Blocked write to …") and then performed the write anyway. A hardcoded secret, an
  `// eslint-disable`, or a weakened test could reach disk with the block message sitting right
  there in the transcript. This release restores the block.
- **The post-write `dotnet build` and `tsc --noEmit` checks were being dropped the same way.** A
  build or type-check that failed after a write printed its errors but was never fed back to the
  agent, which then carried on over a broken build. They now reach the agent again.
- **To get the fix, update this repo.** The installer refreshes `.claude/settings.json` and saves
  your current copy to `.claude/.state/settings.json.pre-update` first: if your team added its own
  hooks or settings to that file, re-apply them from that backup afterwards.
  `.claude/settings.windows.json`, the Windows PowerShell 5.1 fallback, carries the same fix.

## 0.88.0 — 2026-09-20

- **The `/impact` command is retired.** Its A/B runner was removed in 0.83.0, so what remained was
  a descriptive report under a name most developers read as "what does this change affect?" — which
  it never did. On update, an unmodified `.claude/commands/impact.md` and its Copilot twin
  `.github/prompts/impact.prompt.md` are deleted; a copy you edited is preserved and reported so
  you can remove it yourself.
- **For the same numbers, run `scripts/metrics.ps1` directly.** It is unchanged and still reports a
  current-state scorecard. It is a snapshot, not a before/after measurement.
- **Updates now report every retired framework file you still have.** Previously only a few
  categories were mentioned, so a file retired in a later release could sit in your repo with no
  notice. Your files are not deleted by this: a copy you edited is still preserved, now with a line
  saying it is retired and what to do about it.
- **Retired files with no successor no longer point you at another retired file.** Where a `.sh` and
  its `.ps1` twin were retired together, the message either named the dead twin or was missing
  entirely; it now says plainly that there is no replacement command.
- Anything already written to `docs/impact/` is left exactly as it is. Nothing writes there now, and
  the directory is safe to delete.

## 0.87.0 — 2026-09-20

- **The post-write `dotnet build` or `tsc --noEmit` type-check can no longer hold up the agent for minutes.** It now gets 45
  seconds. A run that takes longer is stopped, along with every process it started, and reports
  nothing; the next check then waits five minutes. To give a large solution more time, set
  `ATL_POSTWRITE_BUDGET_SEC` (whole seconds, up to 600) in the environment the agent runs in. The
  Claude Code hook registration also carries a 90-second timeout as a backstop.
- **The write guard now blocks two Azure secret shapes in every file, test files included**: a
  storage account key (`AccountKey=` followed by an 88-character key) and a SAS token signature
  (`sv=<date>` together with `sig=`). The Azurite emulator's published development key is still
  allowed.
- **Hardcoded credentials are now blocked in files whose names merely contain "test", "spec" or
  "mock".** Before this release, any path containing one of those letter sequences skipped the
  check, for example `LatestRatesClient.cs` or `Specification.cs`. Test, spec, mock, fixture,
  sample, example and `Development` files are still exempt when the word is a separate part of the
  file or folder name: `AuthServiceTests.cs`, `Api.UnitTests/`, `app.spec.ts`, `__mocks__/`,
  `appsettings.Development.json`, `.env.example`. If a write is now refused, move the value to
  user-secrets, environment variables or a vault.
- **The generated `docs/architecture.html` view is retired.** It rendered its diagrams by loading
  third-party script from a content delivery network every time you opened it, with no integrity
  checking. `docs/ARCHITECTURE.md` is unchanged and remains the canonical architecture map — read it
  in your editor or your Git host, which render the Mermaid diagrams that page used to draw.
- On update, `docs/architecture.html` is replaced by a short placeholder pointing at the Markdown, so
  existing links and bookmarks keep working. The placeholder is safe to delete.
- `scripts/build-architecture-html.ps1` is removed. An unmodified copy is deleted on update; a copy
  you have edited is preserved and reported so you can review it before removing it yourself.
- HTML you generated with that script previously — including any `/impact` report — is left exactly
  as it is. This release does not repair or delete those files; regenerate or remove them yourself.
- `scripts/docs-sync-check.ps1` no longer checks `architecture.html` freshness.
- **`docs/enforcement-surfaces.md` now states what the write guard does not see.** The guard checks
  the text of a write: a whole file's content, or the replacement text of an edit — never the file
  that edit produces. So a credential whose key sits in the surrounding line, with only its value
  replaced, and a secret split across two edits, are not caught. This is a stated limit, not a change
  in behaviour: nothing that was refused before is allowed now. Keep `/security-review`, code review
  and your own platform's secret scanning in place for the rest.

## 0.86.7 — 2026-09-11

- The MIT licence now credits `ai-tech-lead contributors`. Updates replace the exact previous
  framework licence automatically; locally modified licence files still require manual resolution.
  The MIT terms are unchanged.

## 0.86.6 — 2026-09-11

- Mutable `.claude/ai-audit.log` telemetry is now ignored. For an already tracked log, follow the
  upgrade checklist to stop tracking it while keeping the local file; prior Git history remains.
- Bootstrap reconciles specific debt references in `CLAUDE.md` before generating `AGENTS.md` and
  Copilot instructions. Generated references retain the canonical identifier and qualifications.
- Warehouse findings and proposed remedies must stay within explicitly inspected tables and
  source evidence. Inventory-only objects remain unresolved; missing declarations alone do not
  justify schema changes. Refresh existing maps to apply this guidance.

## 0.86.5 — 2026-09-11

- Wiki drafting guidance now asks descriptions to preserve the whole entry's scope and uncertainty,
  using the same text in the wiki index.

## 0.86.4 — 2026-09-09

- Quick Start now uses the supported installer from the matching monorepo distribution, routes
  stamped targets to the upgrade checklist, and preserves the commit plus developer bootstrap/adopt handoff.

## 0.86.3 — 2026-09-09

- Updates now install `docs/upgrade-checklist.md` and point to it after completion. Use it to
  preview file operations, reconcile protected local rules, regenerate derived instructions, and
  verify the result without replacing intentional project policy.

## 0.86.2 — 2026-09-09

- Adoption guidance now distinguishes keeping the pending marker when verification fails before bootstrap from restoring its saved bytes after removal.

## 0.86.1 — 2026-09-09

- Adoption now shows the complete archive-plan JSON object with its required `entries`
  array before freezing. Include every selected candidate, including quarantines, in
  that one plan. Archive verification and recovery safeguards are unchanged.

## 0.86.0 — 2026-09-07

- Bug fixes now keep cleanup tied to the requested outcome, compatibility, or verification. Existing
  APIs and components do not need cancellation-token, logging, or subscription-cleanup rewrites just
  because they changed. Updates keep your `CLAUDE.md`, `AGENTS.md`, and Copilot instructions protected
  while refreshing framework rules.

## 0.85.0 — 2026-09-07

- `/adopt` now preserves every archived original **byte-for-byte** and proves it. The installer
  records a raw SHA-256, byte length and Git provenance for each file it moves into
  `docs/pre-adoption/`, and `/adopt` re-verifies those bytes with `scripts/adoption-archive.ps1
  -Verify` both before it runs `/bootstrap` and again after the bootstrap documentation check — it
  will not report adoption complete if an archived file was changed, is missing, or cannot be
  examined. Screen an installer-archived original at its recorded pre-move revision, not at the
  post-install commit. Nothing changes for greenfield installs or framework updates.

## 0.84.0 — 2026-09-06

- Bootstrap and rebootstrap now discover consequential repository facts and operations beyond
  recurring recipes, capture grounded findings as review drafts in the existing wiki/skill/map
  locations, and recheck changed evidence without treating generated text as authority. Ordinary
  changes selectively consult matching project knowledge and retain unresolved scope.
- The .NET and Angular instance-shaped operation skills now derive their concrete patterns from
  first-party project evidence. Optional consumer-owned `references/project-pattern.md` files can
  record local variants and are preserved across lifecycle operations; the framework ships no
  placeholders that could overwrite them. Skill refresh decodes BOM-less UTF-8 explicitly so
  non-ASCII project examples survive Windows PowerShell 5.1 updates.
- Full reviews now give every auditor and the test-weakening advisory one hashed frozen change
  bundle, distinguish invalid input from inability to examine it, and stop if the subject drifts.
  Financial review now judges applicable invariants, tolerances, preconditions and demonstrated
  outcomes instead of assigning severity from numeric types or named locking mechanisms alone.
- The retired installer `-GitHooks` argument has been removed. Existing consumer-owned hooks and
  the framework doctor's historical-helper diagnostics remain unchanged.

## 0.83.0 — 2026-09-04

- Framework installation, hooks, checks, and supplied CI now use PowerShell on Windows. PowerShell
  7 is preferred and Windows PowerShell 5.1 remains the supported fallback for framework scripts.
  Linux, WSL, macOS, BSD, and Copilot cloud hook execution are no longer supported.
- Claude Code 2.1.141 or newer is required. Project settings enable its native PowerShell tool and
  select PowerShell explicitly for hooks. Local Copilot hooks require PowerShell 7 on Windows.
- The optional Git pre-commit hook installer is retired. Existing consumer-owned hooks are never
  deleted automatically; dependent legacy helpers are preserved and reported until you review and
  remove or replace the hook. Protected documentation, local settings, and custom CI that still
  reference retired shell commands are reported without being overwritten.

## 0.82.0 — 2026-09-04

- Project skills now ship once under `.claude/skills/`, which current Claude Code and GitHub
  Copilot skill surfaces both support. The generated `.github/skills/` copy and
  `scripts/sync-agent-files.*` are removed, along with their update and parity machinery.
- Updating removes known-clean historical mirror and sync-script files when prior ownership can be
  verified. A known retired file that cannot be safely removed is preserved and named with
  migration guidance; unknown consumer-only skills remain untouched. An old GitHub skill can
  shadow its canonical Claude copy, and an old sync script can recreate that shadow. Move
  intentional skills to `.claude/skills/` and remove the old copy after review. Framework checks
  stay red while `.github/skills/` remains.
- A brownfield repository containing `.github/skills/` now enters adoption. Interactive and
  headless adoption report the untrusted paths and stop before archiving, moving, deleting, or
  executing them so a person can migrate conflicts safely.
- `AGENTS.md` remains a full rules carrier for Codex and GitHub code review. Documentation no longer
  claims that Copilot CLI, Gemini, or Aider uniquely or automatically require it; the other GitHub
  adapters remain because prompts, cloud agents, inline completion, path instructions, hooks, CI,
  and pull requests have separate host contracts.

## 0.81.0 — 2026-09-03

- Framework-maintainer hook tests are no longer installed under `tests/hooks/`, preventing them
  from being selected or reported as your application's test suite. Existing known-clean copies
  are removed on update; locally changed or unverifiable copies are preserved and reported.
- Verification-command discovery now excludes framework-owned and retired commands, including
  wrapped or differently quoted/path-separated forms. Explicit framework checks remain available
  through their documented workflows and are reported separately from application verification.

## 0.80.0 — 2026-09-01

- The shared Agentic Workflow now makes reconciliation of affected repository truth part of
  completing a change. The agent must update affected writable canonical artifacts, regenerate
  derivatives from source, respect each artifact's ownership, evidence, history, and security rules
  without inferring human intent, and report none affected, reconciled artifacts, or blockers. An
  affected artifact it cannot read or safely update is a blocker. This reaches Copilot and new or
  migrated Claude installations through the shared instructions. Legacy unmigrated Claude
  installations retain the existing assisted-migration limitation. Exact delivery is verified
  structurally; model compliance is unmeasured.

## 0.79.2 — 2026-08-31

- Host compatibility evidence is now stated per capability. Copilot CLI 1.0.80 remains observed
  for single-entry prompt delivery and post-tool context, but the registered `agentStop` Boy Scout
  scan has not been observed firing end-to-end and is no longer described as guaranteed. VS Code
  Preview-hook prompt, post-tool, and Stop lifecycles remain unverified; its 2026-06-25 guard-deny
  observation is retained as historical evidence because the host and extension versions were not
  recorded. Installer file arrival is now stated separately from dated host-consumption evidence.
  Hook logic and registration are unchanged. Direct fixtures, diagnostics, hook comments, and the
  architecture diagram now distinguish script output from host firing and consumption; a missing
  canary response is inconclusive rather than proof of one host failure.

## 0.79.1 — 2026-08-31

- `/bootstrap` now treats code as evidence of implemented surfaces, not product intent or actual
  user behavior or value. Intended purpose and target users require a named person or role authorized
  to decide them; actual behavior and value require direct research or operational evidence. New and
  refreshed bootstrap commands receive this boundary, but updates preserve your existing populated
  `CLAUDE.md > Codebase Context`; review that context manually because it is not rewritten.

- The shipped framework-doctor test suite now constructs its Copilot CLI visibility fixtures
  portably under Windows PowerShell 5.1. The four visibility cases and doctor behavior are unchanged;
  running the suite through the documented legacy-host command no longer fails because nested Bash
  redirection was mis-marshalled as a Windows path. Its working-Python control is also quote-stable,
  so a configured real interpreter is exercised instead of being reported as unavailable.

## 0.79.0 — 2026-08-31

- Supported and release-tested hosts are now explicitly Windows and Linux. macOS is unsupported and
  untested; any compatibility there is incidental and carries no release guarantee. This withdraws
  the previous “works out of the box” macOS claim. Teams using macOS should evaluate the framework
  independently before upgrading.

- The framework doctor now reports deterministic-check findings separately from checks it could
  not complete. `scripts/template-checks` uses exit `0` for clean, `3` for one or more verified
  findings, and `2` when required input could not be inspected; the printed finding count is
  unchanged. The doctor maps only `3` to `MISSING`, tells you to run the checker and follow its
  exact findings, and reports other nonzero exits as non-failing `CANT-VERIFY`. If custom automation
  treated the old exit code as the finding count, read the printed summary or handle `3` instead.
  `scripts/docs-sync-check` retains its documented `0` pass / `1` fail contract: in template repos
  it preserves checker output but maps every nonzero checker status to wrapper `1`. Automation that
  relied on the wrapper passing through child status `2` or `3` must invoke `template-checks`
  directly if it needs that diagnostic distinction.

- The Bash Copilot skill-mirror script no longer uses recursive globbing to calculate a decorative
  count. Its completion message is now `Synced skills: .claude/skills -> .github/skills`; the count was
  removed from both script variants because it did not affect mirroring. If automation parses the
  old count-bearing message, update it to match the new verdict. Mirrored files are unchanged.

- The Bash installer no longer uses Bash-4-only arrays or lowercase expansion while validating its
  ownership and retirement inventories. ASCII case-variant duplicate paths are still rejected
  before target changes; PowerShell behavior and the installed file set are unchanged. This is
  best-effort portability and does not establish macOS or stock-Bash-3.2 support.

- The Bash installer now treats every temporary file as one exact owned path, so `TMPDIR` names
  containing spaces or glob characters are no longer word-split or expanded during cleanup. The
  previous behavior could delete an unrelated caller-directory path and leave the real temporary
  files behind. Cleanup attempts every retained path, reports its own failures without hiding an
  earlier installer failure, and exits `3` when target work succeeds but cleanup does not. A
  `TMPDIR` that resolves inside the selected target now refuses with exit `3` and no persistent
  target change instead of causing a false dirty-tree refusal; set `TMPDIR` outside the target and
  rerun.

- Warehouse-map checking no longer recognizes the undocumented
  `## Declined artifact: warehouse-map` heading. An applicable warehouse without
  `docs/warehouse-map.md` now reports `missing` even when that old heading is present. The map stays
  optional: `docs-sync-check` remains advisory, and warehouse work can still proceed from the
  equivalent live table, key, relationship, and load-order evidence. Updates leave existing
  `LEARNINGS.md` bytes untouched. If custom CI calls the checker directly and relied on the heading
  to force exit 0, handle the ordinary missing-map exit 1 instead.

- When the warehouse-map checker cannot examine your repository, `docs-sync-check` now says the
  map could not be verified and that this is not evidence it is missing or stale. A checker that
  verifies a missing or stale map keeps the existing refresh note. The warehouse branch remains
  advisory and the overall docs-sync exit policy is unchanged. The same classifications now remain
  reachable when custom automation invokes `bash -e scripts/docs-sync-check.sh`; an interpreted
  child status no longer terminates the wrapper before its advisory or final verdict. This does not
  make inherited strict mode a general framework contract.

- Bash session start now consumes a final security row even when the file has no trailing newline,
  so an overdue security finding retains its red SLA warning. Where the existing 90-day cutoff is
  available, the Bash hazard reader also consumes a final unterminated row and recognizes ordinary
  CRLF plus trailing spaces/tabs already accepted on the exact `Known Hazard Areas` heading; an
  incomplete row without its closing pipe remains ignored. This change does not alter host cutoff
  availability. PowerShell behavior, thresholds, messages, consumer input files, and advisory exit
  0 are unchanged.

- Bash updates now keep a framework skill disabled when protected `LEARNINGS.md` starts with the
  standard UTF-8 BOM commonly written by Windows PowerShell 5.1, or when the exact disabled-skill
  heading uses CRLF or admitted trailing whitespace. The file stays byte-identical, malformed or
  misplaced BOMs do not broaden the syntax, and PowerShell behavior is unchanged. If an earlier
  Bash update reactivated such a skill, update again to move the current framework copy back under
  `.claude/disabled-skills/`.

- The hazard completion check now fails when `FRAMEWORK-CONTEXT.md` is missing, still pending,
  lacks exactly one `## Known Hazard Areas` section, retains the exact bootstrap placeholder, or
  contains neither real rows nor the exact no-notable sentence. It also rejects mixing that
  sentence with real rows. These states mean discovery is incomplete rather than successfully
  complete. If an update exposes one, finish `/bootstrap` or `/rebootstrap` and rerun the documented
  completion command.
- Path evidence now handles backticked text safely, treats balanced bracket patterns as globs,
  reads a final row even without a newline, and rejects drive-prefixed or exact `.`/`..` segments
  before sentence punctuation is removed. Valid dot-named paths such as `.github/...` and
  `.cache/...` remain accepted.
- Update and brownfield installation now works on a plain non-Git target under Windows PowerShell
  5.1 as well as PowerShell 7 and Bash. Git remains optional when the target and its ancestors
  contain no repository evidence.
- Before changing an update or brownfield target, both installers now refuse with `CANT-VERIFY`
  when ambient `GIT_DIR`, `GIT_WORK_TREE`, `GIT_COMMON_DIR`, or `GIT_INDEX_FILE` can redirect
  inspection, repository metadata cannot be
  classified, Git is unavailable despite repository evidence, or worktree status cannot be read.
  Unset the routing variables or repair/install Git, then rerun. Existing dirty-tree refusal and its
  explicit override are unchanged.
- On Windows, the Bash installer applies the same refusal to case variants such as
  `git_index_file` under both legacy and current Git-for-Windows Bash host identities. Unknown
  non-empty Cygwin/`MSYSTEM` identities fail closed rather than being treated as ordinary POSIX;
  generic Cygwin remains outside the supported host contract.

## 0.78.3 — 2026-08-27

- `scripts/hazard-check.ps1` and `.sh` now require every real `Known Hazard Areas` row to name an
  exact resolving repository-root-relative path. Pure prose, labels, symbols, URLs, and globs may
  accompany that path but cannot replace it; a bare filename now means a file at the repository root.
- Hazard statuses must be complete case-sensitive tokens. A
  `[REVIEWED: not a hazard — YYYY-MM-DD]` date must be calendar-valid and match the `Reviewed` column.
  Existing placeholder, pending, and missing-section skip behavior is unchanged. If the stricter
  check finds an older row, replace its area with an exact path and reconcile its review dates.

## 0.78.2 — 2026-08-27

- `/bootstrap`, `/rebootstrap`, and `/generate-copilot` now show separate copy-pasteable completion
  commands for Windows PowerShell 5.1, PowerShell 7, and bash. On Windows without `pwsh`, use the
  `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/docs-sync-check.ps1` command.
- Completion still requires exit code 0 and the exact final success line; this change adds a
  supported invocation and does not weaken the gate.

## 0.78.1 — 2026-08-27

- Updates now preserve `docs/architecture-decisions.md` byte-for-byte, and brownfield installation
  leaves it at its project-owned path for in-place screening. A missing file is still seeded for a
  new installation.
- If you already updated through v0.78.0 after recording decisions, inspect version-control history
  or another backup and restore any lost ADR content; the framework cannot reconstruct overwritten
  decisions.

## 0.78.0 — 2026-08-27

- `/bootstrap`, `/rebootstrap`, `/adopt`, and `/generate-copilot` now run the installed
  deterministic documentation checks before claiming completion. A failing generated artifact is
  repaired when it is in scope; otherwise the workflow reports failure or `CANT-VERIFY`. Hazard rows
  require a supported bare status token and at least one resolving repository path.
- `TECH_DEBT.md` retains dismissed proposals separately from active debt. Matching claims remain
  suppressed until materially changed evidence is named; reopening preserves the dismissal and
  records the specific delta.
- Brownfield adoption screens mature architecture and ADR documents in place. Clean documents keep
  their original bytes, paths, and links; flagged content is quarantined; broken references are
  reported; and competing indexes require your choice.
- Project-specific skill discovery excludes framework-owned carriers through
  `framework-ownership.json` while keeping eligible consumer-owned and corroborated mixed evidence.
  Finite debt is no longer copied into the always-loaded Boy Scout list.
- Asking why something is technical debt is answer-only and no longer triggers cleanup; the
  existing security overlay and queued Boy Scout behavior remain intact.
- Updates protect a pre-existing project `docs/ARCHITECTURE.md`, and Bash skill synchronization no
  longer resolves Windows `FIND.EXE` accidentally.
- Boy Scout, hazard, and wiki checks now select POSIX `sort`/`find` under non-login Git Bash, where
  Windows commands could previously hide findings or reject a clean index. Audit logs redact every
  path outside the repository, including existing paths.

## 0.77.0 — 2026-08-24

- Bootstrap now selects only the .NET, Angular, and warehouse-SQL profiles evidenced from the Git
  root. Warehouse-only and partial-stack repositories no longer need an absent application
  workspace or receive analysis for one.
- Exact repository-evidenced commands are recorded under `CLAUDE.md > Conventions > Verification
  Commands` for build, test, format, lint, migration/deploy, and data validation; unsupported
  categories remain `not available`. Feature, fix, refactor, review, test, debt, rebootstrap,
  routing, verification-bearing skills, defaults, and CI guidance no longer infer both application
  stacks or their commands from this distribution's name. Migration/deploy inventory remains
  manual/CI-only unless the exact command is non-mutating or explicitly authorized for a known target.
- `framework-doctor` requires toolchains only for evidenced application markers, including
  structurally valid Angular workspace/package/Nx evidence. SQL-only repositories report application tooling and its app canary as not
  applicable; incomplete bounded marker scans are `CANT-VERIFY` and generated/dependency trees are
  excluded. A `.sln` containing only SSDT/`*.sqlproj` projects is not .NET application evidence and
  does not activate the dotnet post-write branch.
- Brownfield `/adopt` still owns archive and merge, then passes the detected profiles into its
  Phase-7 `/bootstrap` run. It excludes every current path in `framework-ownership.json` from
  legacy archival and retains the pending marker until immediately before that handoff.
- Root auto-detection selects this distribution for Angular plus warehouse evidence so neither
  profile is lost. Testing defaults prefer the smallest risk-relevant set and do not create a
  foreign harness as an incidental side effect.
- Framework-shipped skills remain installed byte-stable as an applicability-gated superset;
  bootstrap advertises only evidenced tasks and adds separate project-specific skills instead of
  deleting or tailoring shipped recipes.

## 0.76.0 — 2026-08-23

**Updates are now inspectable and converge across skipped releases.** The installer prints a
deterministic create/replace/preserve/archive/delete plan before changing your repository. Use
`-WhatIf` or `--dry-run` to inspect the same operation set without changing target bytes. Installing
an older framework release now refuses before mutation unless you deliberately pass
`-AllowDowngrade` or `--allow-downgrade`; the root installer forwards both controls.
The plan also names settings backup and each skill backup, disable, and mirror write; installer-
owned side paths are checked for symlink/junction escape before any change.

The retired `impact-run` scripts and three `tests/impact/` compatibility files are removed on update
only when your previous ownership manifest names them as framework-owned and their bytes match a
known shipped framework version. A custom or edited file at one of those names is preserved. Missing,
malformed, unsafe, or unexaminable previous metadata enters a named additive compatibility mode and
performs no stale deletion.

## 0.75.0 — 2026-08-23

**The documentation now matches what the installed controls can prove.** Editor/file-write guards
and local telemetry are explicitly hook- and client-dependent; shell/external writes remain outside
that surface, and `.claude/ai-audit.log` is mutable local telemetry rather than compliance evidence.
NetArchTest and `dependency-cruiser` are scaffoldable backstops and become enforcement only after you
wire them into blocking CI. Copilot CLI evidence is dated, while VS Code hooks are Preview, off by
default, organization-gated, and not certified across the full lifecycle.

Install counts now come from `framework-ownership.json`, and the README names the licence and notice
that ship in this distribution. `/impact` remains an optional descriptive current-state report; it
does not create an adoption baseline or A/B result.

Root auto-detection now refuses a warehouse-only repository before changing it because solution-free
adoption is not yet certified. If you have reviewed that limitation and deliberately want the .NET
lifecycle, select `dotnet` explicitly; ordinary mixed-repository detection is unchanged.

## 0.74.0 — 2026-08-22

**Impact A/B retirement.** Adoption no longer requires an impact baseline, an agent CLI, or an
impact report to finish. The previous pre/post comparison was invalid because its supposed
pre-adoption reference was captured after installation. `/impact` can still create a descriptive
archive-to-capability inventory and current repository scorecard, but neither is an A/B result or
proof that adoption caused a change.

The retained `impact-run` scripts now safely stop with a clear non-zero retirement message and do
not start agents, tools, or worktrees. Compatibility files remain until a later framework update
removes them safely.

## 0.73.0 — 2026-08-22

**Installer safety fix: existing repository files and audit history are no longer disposable
framework inputs.** On brownfield installation, every incoming file collision the copy would
replace is discovered from the shipped ownership manifest and archived at its exact relative path under
`docs/pre-adoption/` before framework files are copied. If an archive destination already exists,
installation refuses before changing the target instead of replacing the earlier archive.
Archive sources and destinations that traverse a symlink or junction are also refused before any
move, so `docs/pre-adoption/` cannot redirect your originals outside the repository.

An existing `.claude/ai-audit.log` now remains byte-for-byte unchanged through installation and
update. Unknown GitHub-only skills under `.github/skills/` also survive framework skill syncing.
The consumer-owned `docs/wiki/INDEX.md` remains active and unarchived, as its copy-if-absent policy
requires.

Brownfield and update installs into a dirty Git worktree now refuse with a commit/stash/copy
recovery action. If you have deliberately reviewed those changes, the stack installer provides the
explicit `-AllowDirtyTree` / `--allow-dirty-tree` override and names its use on stdout. Greenfield
non-Git installation is unchanged.

## 0.72.0 — 2026-08-22

**New: a test-weakening advisory, consulted during `/review`.** Run
`pwsh scripts/test-weakening-scan.ps1` (or the `.sh` twin) and it reports test files whose staged
diff removes more assertion-shaped lines than it adds — the shape of a test being quietly gutted
rather than refactored.

**It never fails anything.** It prints what it found and exits 0, every time, including when it
reports. That is deliberate: removing assertions is not by itself wrong. Deleting a duplicated case,
replacing three weak assertions with one strong one, migrating to a different assertion library, or
removing a test for behaviour you deleted all look exactly like weakening a test, and no rule can
tell them apart. A check that blocked on this would refuse correct work, and you would quickly learn
to skip it.

So treat it as a prompt to look, not a verdict. It is a reviewable signal that can be defeated by
ignoring it; it is not enforcement, and it is not a substitute for reading the diff.

One limit worth knowing: it counts *lines*, so three assertions written on one line and then deleted
register as a single removal.

## 0.71.0 — 2026-08-22

**Security fix: the write guard no longer misses a test suppression split across two lines.** Writing

```csharp
[Test,
 Ignore("flaky")]
```

was blocked on Windows but **allowed** wherever the hooks run through Bash — macOS, Linux, or WSL.
Same for `[Fact(` on one line and `Skip="flaky")]` on the next. It is legal C# that no formatter
objects to, so it was a quiet way past a guard you were told was deterministic.

Both implementations now agree. The Bash guard joins lines *inside* a bracketed attribute list before
matching, so the two halves are seen as the one construct they are. No pattern changed, and nothing
became stricter: an ordinary multi-line attribute list such as

```csharp
[Theory,
 InlineData(1),
 InlineData(2)]
```

still passes, on both implementations. If you write attributes across lines for readability, nothing
about your code needs to change.

## 0.70.0 — 2026-08-22

**`docs-sync-check` will no longer tell you your documentation has drifted when the real problem is
your machine.** The check looks inside `AGENTS.md` for a banner and a set of headings. If that search
could not *run* — a missing tool, a locked file, a machine short of resources — it saw no matches and
concluded the file had drifted, then told you to run `/generate-copilot` to regenerate a file it had
never actually read.

Both the PowerShell and Bash versions now tell the difference. A genuinely stale `AGENTS.md` reports
exactly as before, with the same fix. A search that could not execute reports a host or resource
problem instead, and says plainly that it is not evidence your documentation has drifted.

## 0.69.0 — 2026-08-22

**The hook test suite now passes on Windows PowerShell 5.1.** If you ran `tests/hooks/` with
`powershell.exe` rather than `pwsh`, you would have seen roughly half the guard cases fail — 41 of
82 — with messages showing two apparently identical strings. Those failures were not real. Windows
PowerShell 5.1 was adding its own decoration to the captured output, including a stack trace, so the
comparison was of PowerShell's formatting rather than of the hooks themselves.

The test harness now reads the hooks' output directly, so both PowerShell editions see the same
thing, and line endings are normalised between the PowerShell and Bash implementations, which
legitimately differ. Nothing about the hooks themselves changed, and the suite still fails when it
should: it was re-checked against a deliberately broken guard and reported the failures correctly on
both editions.

If you skipped the suite because it looked broken, it is worth running again.

## 0.68.0 — 2026-08-21

**New, and off unless you ask for it: a pre-commit convenience net.** Install it with
`-GitHooks` (PowerShell) or `--git-hooks` (bash) when you run the installer, or run
`scripts/setup-git-hooks.ps1` / `.sh` later. Nothing is wired up unless you choose it.

What it does: before a commit, it sends **only the lines you are adding** through the same guard the
agent already uses, and stops the commit if one of them contains something that should not be
committed — a token, a key, a hardcoded credential. Lines already in the file are not examined, so
editing a file that has a pre-existing problem will not block you for someone else's code.

**It is a convenience, not a guarantee.** `git commit --no-verify` skips it, and any client or
workflow that does not run local hooks never sees it. Treat it as a helpful catch on the way past,
not as a control you can rely on — if you need enforcement, that belongs in CI where it cannot be
bypassed.

**It will not touch an existing hook setup.** If you already use `core.hooksPath`, have your own
`.git/hooks/pre-commit`, or use husky, setup stops and tells you what it found rather than
overwriting it. Your existing checks are yours.

## 0.67.0 — 2026-08-21

**Three more checks stopped reporting success for work they never did.** `warehouse-map-check`,
`template-checks` and `wiki-check` each search a file or a file list to decide what to inspect. If
that search could not *run* — a missing tool, a machine short of resources — they saw an empty result
and read it as "nothing to check here", then passed. `warehouse-map-check` would conclude your repo
was not a data warehouse; `template-checks` would find no changelog headings and therefore no
problems with them; `wiki-check` would find no wiki entries and therefore no bad ones.

All three now tell the difference between *nothing found* and *could not look*. A genuinely empty
result behaves exactly as before — a repo with no warehouse files, or a wiki index with no entries,
is still perfectly valid and still passes. A search that could not execute now stops with a message
naming the file and saying it is a host or resource problem, not a verdict about your repository.

This completes the change begun in v0.64.0 for `framework-doctor` and `impact-run`.

## 0.66.0 — 2026-08-21

**`tests/hooks/Guard.Tests.ps1` can now run a subset of its cases.** Set `GUARD_TEST_POLICY` to a
policy name to run only the guard cases tagged with it, which is useful when you are iterating on one
pattern and do not want to wait for the whole table. Unset — the normal case — nothing changes: the
full suite runs exactly as before.

If the value you set matches no cases the suite stops with exit 111 and says so, rather than
reporting a pass for work it never did.

## 0.65.0 — 2026-08-21

**New: `framework-ownership.json` tells you which files in your repository the framework owns.**
Installing this framework adds around 164 files to your repository, and until now nothing in the tree
told you which ones are ours and which are yours. That matters in two places: a reviewer facing the
first commit has no way to separate the product from the scaffolding, and six months later a
developer editing something like `scripts/framework-doctor.ps1` has no way to know their change will
be replaced the next time you update.

The manifest lists every installed path with one of three ownership classes:

| class | what it means for you |
|---|---|
| `framework-owned/overwritten` | We replace this on every update. Do not edit it — your changes will be lost. |
| `consumer-owned/protected` | Yours. We create it once if it is absent and never touch it again. |
| `mixed` | Shared. `.claude/settings.json` carries our hook registrations alongside your own settings. |

It is generated when the distribution is built rather than maintained by hand, so it always describes
the version you actually installed. If you want to know whether an edit will survive an update, this
file is the answer.

## 0.64.0 — 2026-08-21

**`framework-doctor` and `impact-run` no longer report a machine problem as a problem with your
files.** Both used a text search whose failure to *run* looked identical to the searched text being
*absent*. So on a machine short of resources — often exactly when you are running the doctor,
because something is already wrong — you could be told your documentation had drifted when it had
not, with a confident fix to apply. `impact-run` was worse: a failed search there silently changed
which project type it decided your repository was, and it carried on.

Both now separate the two. A genuine absence still reports as a finding with the same fix as
before; a search that could not execute reports as a host or resource condition and never as a
verdict about your files. `impact-run` stops rather than guessing at your project type.

**Optional per-file timing for the hook test suite.** Set `HOOKTESTS_TIMING=1` to have
`tests/hooks/Invoke-HookTests.ps1` print `TIMING <file> <seconds>` for each test file. It is off by
default and output is unchanged when unset — it is there for when a suite has grown slow enough
that you want to know which file is responsible.

## 0.63.0 — 2026-08-21

- The enforcement-surface guide now says explicitly that the write guard is a deterministic floor
  only for editor/file-write tool calls. Shell-authored and externally written files bypass it, so
  it is not an all-writes guarantee.

## 0.62.0 — 2026-08-20

- Changelog validation now examines every semantic-version heading. It rejects duplicate release
  headings and any `Unreleased` heading for a version that is already shipped, while still allowing
  the next version's normal pre-release authoring heading.
- The duplicate `0.56.0` entry has been merged into its dated release entry without losing the
  detailed update-safety guidance.
- Changelog validation also rejects a **dated** heading for a version above your installed framework
  version. Previously only the first heading in the file was examined, so a stray or future-dated
  release heading below it was invisible.
- **The enforcement-surface guide no longer contradicts itself about Copilot's post-write feedback.**
  One table row said the channel was version-dependent while two nearby passages said flatly that it
  was broken. Re-measured on **Copilot CLI 1.0.80**: post-write hook output **does** reach the model.
  On CLI 1.0.68 it did not. Check your installed CLI version before relying on it — and note that the
  Boy Scout nudge never depended on this channel, so it is unaffected either way.
- **The mixed-stack `applyTo` advice is now honest about what has actually been verified.** The
  READMEs told you that path-scoped instruction files are honoured. We have not been able to confirm
  that on any surface we can test, and a scoped file that does not reach the model **fails silently** —
  it installs correctly and simply never arrives. On Copilot CLI 1.0.80 a *narrow* `applyTo` delivered
  nothing at all, even with a matching file named in the prompt, whether written with braces, commas
  or a plain glob; only `applyTo: "**"` arrived. VS Code agent mode, which is what this advice is aimed
  at, remains unverified. The advice is kept — the mechanism is documented by the vendor — but it now
  comes with a one-minute check you can run to see whether your own scoped file is reaching your agent.

## 0.61.0 — 2026-08-19

**`framework-doctor`'s "Protected-file sync" row now tells you something you can act on.** It used
to compare the version stamp inside your `CLAUDE.md` against the version of the installed machinery.
Since 0.45.0 that comparison has meant nothing: `CLAUDE.md` is yours, and its stamp is *expected* to
lag behind the framework. The practical result was a permanent `DIVERGED` for anyone who installed
before their current version — no explanation of what had diverged, and no way to make it stop.

The row now reports whether the framework-rules migration actually finished:

- **OK — migrated.** Your `CLAUDE.md` imports the rules carrier and no longer carries its own copies
  of Verification Rules, Leanness, SOLID, or Agentic Workflow.
- **PENDING — migration incomplete.** You added the import, but one or more of those four sections
  are still written out inline in `CLAUDE.md`. The row names exactly which ones. They duplicate the
  carrier and can conflict with it, so delete them from `CLAUDE.md`.
- **Deferred.** If the import or the carrier is missing entirely, this row stays quiet and the
  `Framework rules delivery` row above it tells you what to do — it already owns that case, and
  saying it twice helps nobody.
- **MISSING.** Your `CLAUDE.md` is absent or unreadable, so the state cannot be inspected.

**What you may need to do.** If you have been carrying a `DIVERGED` row, run
`scripts/framework-doctor.ps1` (or `.sh`) again. If it now says PENDING, delete the named sections
from your `CLAUDE.md` — the carrier is the current version of those rules and your inline copies are
frozen at whatever version you installed. If it says OK, nothing is required; the old row was
telling you about a mismatch that did not matter.

**Also fixed:** an empty or unreadable `CLAUDE.md` used to make the PowerShell doctor drop two rows
from its report without saying why, while the Bash doctor still printed them. Both now behave the
same and report the problem.

**Your `CHANGELOG.md` is no longer checked against our release format.** `scripts/template-checks`
used to parse the first heading of any `CHANGELOG.md` it found and require our dated
`## X.Y.Z — YYYY-MM-DD` form. That is our release convention, not yours — if your team follows
Keep a Changelog (`## Unreleased` above the versions) or anything else, the check was failing your
build over a style we have no standing to impose. It now parses the changelog **only** in the
framework's own template repository, which your installed copy is not. Nothing to do; this only
removes a false failure.

## 0.60.0 — 2026-08-18

**The write guard now inspects mixed-case file extensions on every surface.** A file named
`Foo.CS` or `app.TS` was checked by the PowerShell guard and silently skipped by the Bash one,
so on Copilot CLI (which runs the Bash hook) such a file was not guarded at all. Both now
inspect it. If your repository uses mixed-case extensions anywhere, expect the guard to start
speaking up about files it previously ignored — that is the fix, not a regression.

**The guard no longer stops enforcing without telling you.** Its checks are regular expressions,
and a broken one used to be indistinguishable from "nothing to report": the check simply stopped
blocking and the write went through. Now a pattern that cannot run says so, and what happens next
depends on how confident that check is. The secret-scanning rules — private keys, cloud and
service tokens — **block the write** if their pattern is broken, because a security floor that
has quietly stopped checking is worse than a refused write. The lower-confidence rules that flag
skipped tests, tautological assertions and suppression pragmas **warn and let the write through**,
so a defect in our pattern cannot block an ordinary refactor. Either way the message names the
pattern and its category, so you can tell us.

**Fewer false blocks on wrong-case text.** Content matching is now exact, matching the languages
themselves: C#, ESLint directives and TypeScript pragmas are all case-sensitive. Text like
`ASSERT.True(true)` or `// ESLINT-DISABLE` — which is not valid code in the first place — no
longer trips the guard, and both hook implementations now agree on every case tested.

**You do not need to do anything.** Updating picks this up. If you have added your own patterns to
a local copy of the guard, note the new convention: content patterns are matched case-sensitively,
and anything that decides *which files to inspect* folds case deliberately and says so inline.

## 0.59.0 — 2026-08-18

**GitHub Copilot CLI: the workflow-routing nudge was not reaching the model, and now does.**
Copilot CLI delivers only the *last* of the repository's `userPromptSubmitted` hooks. This framework
registered two, with the routing hook first — so on Copilot CLI the per-prompt nudge that classifies
your request and restates the plan-gate and security-pass rails was being dropped before it reached
the model, while the end-of-turn cleanup nudge (registered second) arrived normally. Verified live
against Copilot CLI 1.0.80 on 2026-08-18.

The framework now registers a single hook that carries both messages, routing first. **You do not
need to do anything** — the change is in the installed hook wiring, and updating picks it up. If you
hand-edited `.github/hooks/hooks.json` to add your own `userPromptSubmitted` entry, be aware that
only the last one registered will reach the model; fold your content into one entry rather than
adding a second.

What this did *not* affect: Claude Code, which consumes every registered hook and was always
receiving both; the write guard, which runs on a different event; and the always-on rules in
`AGENTS.md` and the instructions carrier, which reach the model on every turn regardless. Those
rules are why the routing rails were still described to the model even while the per-prompt nudge
was being dropped. `docs/enforcement-surfaces.md` has been corrected — it previously claimed the
per-prompt injection worked on Copilot CLI.

**`framework-doctor` could report documentation drift that did not exist.** Its mirror-and-version
check ran the template checker through a bare interpreter name. On a machine whose `PATH` does not
resolve that name, the check could not start — and the doctor reported that your `CLAUDE.md` and
`AGENTS.md` had drifted, telling you to regenerate them, when nothing was wrong. It now runs the
checker with the interpreter already running it, and when it genuinely cannot run one it says so
plainly: drift is *unknown*, not *found*, and the problem is your host, not your documentation.

## 0.58.0 — 2026-08-17

- `docs-sync-check` now rejects Known Hazard Areas rows with invalid Status tokens, invalid Reviewed
  dates, or named paths that do not exist, so a hazard row pointing at a file you deleted or renamed
  stops looking current. Update those rows before the required build check runs. A cell naming just a
  filename matches that filename anywhere in the repo; a cell naming a path resolves it from the repo
  root; a cell with a wildcard checks only the directory prefix before the first wildcard. Prose and
  symbol names in that cell are ignored. The check never edits the table — statuses stay yours.

## 0.57.0 — 2026-08-17

- Once every seven days, session start now names your installed framework version and points you to
  the releases page to check for updates. It makes no network request and does not claim that a
  newer version exists. If the local throttle state cannot be written, the hook stays quiet and
  does not disrupt the session.

## 0.56.0 — 2026-08-17

- **Updating is now explicit about what it replaces — and you should know it always did.** Running
  the installer over an existing install overwrites framework-owned files: skills, hooks, `scripts/`,
  and `.claude/settings.json`. That is how fixes reach you, and it has always worked this way — but
  the run said nothing, and its closing line ("consumer-owned content files untouched") named only
  the eight protected files. **If your team edited a shipped skill, hook, or `.claude/settings.json`
  in the past, an earlier update may already have discarded it** — check your git history if that
  matters to you.
  From this release: the update prints a preflight notice **before** it changes anything, telling you
  to commit, stash or copy local edits first; it saves your current `.claude/settings.json` to
  `.claude/.state/settings.json.pre-update` before refreshing it, and names that path; and its
  closing line says what it actually did.
- Ownership is now documented as three classes rather than two: consumer-owned protected paths
  (restored on update), framework-owned machinery (overwritten), and `.claude/settings.json`
  (mixed — backed up, refreshed, then adapted to your host).
- `docs/enforcement-surfaces.md` gained the missing **on-demand / discoverable** tier, covering
  supporting material such as `docs/defaults.md`: available for the model to open, but loading is
  task- and model-dependent and not guaranteed.

## 0.55.0 — 2026-08-17

- Greenfield Angular defaults now cover **forms**: reactive with typed controls, where validators
  live, and how a custom form control should integrate — including an honest trade-off between
  providing `NG_VALUE_ACCESSOR` and injecting `NgControl`, since neither is an anti-pattern. The
  `add-component` skill gained a matching custom-form-control branch. Forms are the largest surface
  of a line-of-business Angular app and the framework previously said nothing about them. These are
  greenfield defaults: if your repo already has a forms approach, the guidance tells the agent to
  mirror yours rather than introduce a second.

## 0.54.0 — 2026-08-17

- **Fixed a broken update on the Bash installer.** Running `bash scripts/install.sh` against an
  existing install aborted part-way with exit code 1 and no error message: the files were copied,
  but the run stopped before finishing and never printed its "Done (update)" summary. If you wired
  the installer into CI, it reported a red build on a successful update; if you ran it through an AI
  agent, the agent saw a bare failure. `install.ps1` was unaffected, so the two installers disagreed
  about whether the same update had worked. Updates now complete and exit 0 on both.
- Framework installs now include `LICENSES/ai-tech-lead-MIT.txt` and
  `NOTICE-ai-tech-lead.md`, so the framework's MIT terms travel with its files. Updates refresh the
  framework-owned notice but refuse to overwrite a conflicting licence or unmarked notice; resolve
  any named collision and run the installer again.

## 0.53.0 — 2026-08-16

- Fixed: on a repository checked out with CRLF line endings, `docs-sync-check` could report
  `## Verification Rules`, `## Leanness`, `## SOLID` and `## Boy Scout Rule` as missing from
  `CLAUDE.md` when they were present and correct. The Bash and PowerShell checks now agree on
  CRLF input. If you have been ignoring those four findings, re-run the check — it should now
  be quiet, and any finding it still reports is real.
- `docs-sync-check` now verifies that `CLAUDE.md` and `AGENTS.md` list the same skill slugs under
  `## Common Tasks`, so adding a skill to only one agent surface is caught. Descriptions may remain
  condensed and are deliberately not compared. No action is required unless the check reports a
  one-sided or duplicate skill entry.

## 0.52.1 — 2026-08-13

- The framework's behavior cases are now a readable catalogue rather than an API-backed runner.
  Documentation now describes how to inspect or reuse those cases; no action is required.
- Security review no longer records active or suspected credential incidents in Git or echoes their
  protected detail. Ordinary findings use minimised rows; legacy registers require human migration.

## 0.52.0 — 2026-08-10

- `map-warehouse` now reports evidence-ranked modelling-health findings and offers a bounded
  deepening for allocation and multi-fact consumption risks. SCD findings now require a complete
  load that proves the mismatch instead of relying on absent markers.

## 0.51.5 — 2026-08-09

- `template-checks` (one of the framework's own quality gates) now fails if this file's top entry
  carries your installed version number but still says `Unreleased` instead of a date -- a
  safeguard against ever seeing a placeholder date here. Nothing to do unless it flags this file.

## 0.51.4 — 2026-08-08

- `framework-doctor` now reports capabilities only from the environment it actually observes.
  Registered Claude and Copilot Bash guards make the PowerShell doctor say that their runtime
  parser is unobservable; a Bash doctor reports only on its own environment. Portable hook-shell
  registrations no longer prompt machine-specific absolute paths, stack and Copilot command
  details identify the doctor-process boundary, and a new post-write canary verifies the actual
  agent-hosted build hook. Bash registrations may use shell-valid single quoting or any case of
  the `bash.exe` basename without hiding guard-parser demand.
- The Copilot-skill sync script (`sync-agent-files`) no longer crashes with a raw error under
  Windows PowerShell 5.1 when run outside a Git repository -- it now falls back cleanly to the
  current directory, the same fix already shipped for the architecture-HTML generator.

## 0.51.3 — 2026-08-08

- Shipped documentation is now checked for dangling relative inline links as well as dead script
  commands. Bootstrap's warehouse-map example is shown as literal Markdown syntax, so the command
  page no longer renders a broken link while preserving the exact link agents should write.

## 0.51.2 — 2026-08-08

- The shipped hook test suite's Windows PowerShell 5.1 compatibility case no longer depends on
  `powershell.exe` being directly on `PATH` — it falls back to the well-known
  `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`, so a host where 5.1 exists but
  isn't PATH-exposed now gets a genuine test run instead of a silent skip.

## 0.51.1 — 2026-08-08

- The shipped PowerShell test harness now keeps child scripts on the same PowerShell host as an
  individual suite invoked directly. Such a test file run under Windows PowerShell 5.1 now
  genuinely exercises 5.1 instead of silently switching its children to PowerShell 7; the aggregate
  runner still selects its preferred host. The architecture HTML generator also now falls back to
  its current directory cleanly when run outside a Git worktree under 5.1.

## 0.51.0 — 2026-08-08

- Warehouse writes now require a current map or equivalent live-schema inventory; pure SQL/SSDT/dbt
  sides can be detected and adopted without a solution file.
- Updates preserve exemplars and discovered skills, and refresh disabled skills without activation.
- Instance-shaped .NET and Angular recipes now search for an existing owner before scaffolding.

## 0.50.0 — 2026-08-07

- **`add-warehouse-load` now asks whether the dimension already exists — before it designs one.**
  The recipe used to go from "find an existing load to copy" straight to "design the entity", so a
  new fact was scaffolded without anyone deciding *which dimensions it should reach*. Most new loads
  need **no new dimension at all**, and a duplicate one is the expensive mistake: it splits a single
  business entity across two surrogate-key spaces, and nothing in the load fails — the numbers just
  stop agreeing between two reports, months later.
- **The new step sorts every non-measure source column into one of three buckets**: it reaches an
  existing dimension, it is degenerate (an invoice or order number that stays on the fact), or it is
  genuinely new — and that last branch now has to be justified out loud, naming what was searched.
  Matching is on the **concept and its business key, not the column name**: your source's `cust_ref`
  and `DimCustomer.CustomerCode` are one key under two names, and two same-named columns routinely
  are not the same thing. The table inventory in `docs/warehouse-map.md` is the list it searches.
- **Three checks that a name match will not catch**, each of which produces a wrong warehouse rather
  than an error:
  - **Indirect reach.** An attribute may be owned by a dimension reached *through* another
    dimension. If region is already reached via `DimCustomer.RegionKey`, putting a `RegionKey` on
    your new fact creates a second, contradictory path to the same dimension.
  - **Grain compatibility.** A dimension at a coarser grain than the fact needs silently loses
    detail; at a finer grain it multiplies rows. The right entity at the wrong grain is a
    conversation to have, not grounds for a second dimension.
  - **Conformed use.** If another fact already reaches this dimension, join it the way that fact
    does — same key, same role — rather than inventing a second edge to the same table.
- **The load step now decides what a failed dimension lookup does.** Every foreign key is resolved
  by joining your staging business key to the dimension's — and where history is kept, to the
  version that applied, using your repo's own as-of rule copied from a sibling load. A lookup that
  finds nothing is a **late-arriving member, not a row to drop**: an inferred/stub member, a
  reserved `Unknown`/`-1`, or fail-and-retry, whichever your warehouse already does. Silently
  discarding unmatched rows makes a fact's totals wrong in a way that reconciles against nothing.
- **Two new sign-off items**: no dimension was created that duplicates an existing one, and every
  fact foreign key resolves — with the count sent to the unknown/inferred member **reported**, not
  assumed to be zero.
- **If your repo has both an application database and a warehouse**, the recipe now states the
  boundary in its own body rather than only in its trigger description: it governs warehouse tables
  in the SQL tree, while a table backed by your ORM model or its migrations belongs to the OLTP
  entity recipe.
- **What you need to do:** nothing — the updated skill arrives with your next update. It works best
  when `docs/warehouse-map.md` is current, since that is where it looks up each dimension's business
  key; if you have not built or refreshed one recently, run `map-warehouse` first.

## 0.49.0 — 2026-08-06

- **`map-warehouse` now maps the warehouse, not just how it is loaded.** Until now the map told you
  how `FactSales` is loaded and whether that load is re-runnable — and could not tell you what
  `FactSales` joins to, or which dimension owns an attribute. Every one of its eight columns was a
  loading property. The map now also carries a **table inventory with primary, surrogate and
  natural keys**, a **fact → dimension relationship list** as its primary artifact, the dimensional
  semantics a report depends on (fact type, role-playing and conformed dimensions, degenerate
  dimensions, measure additivity), and a **Coverage** section naming what could not be read.
- **Every relationship says how it was learned, and "I do not know" is a valid answer.** Each edge
  is labelled `Declared` (a real foreign key or dbt relationship test), `In use` (a join an existing
  reporting view actually performs), `Load-derived`, `UNRESOLVED`, or `CONFLICTING`. **A naming
  convention alone is never enough to assert a relationship** — `CustomerKey` looking like it points
  at `DimCustomer` is recorded as an unresolved candidate, not as a fact. A wrong label is worse
  than no label: it retires exactly the doubt that would have sent someone to check the view.
- **The map now carries its own "Querying this warehouse" section**, so the rules are in the
  document you open when you are about to write a report. They cover the two ways a warehouse query
  goes wrong *quietly* — producing a plausible number instead of an error:
  - Reaching an attribute off a column that merely sits on an already-joined table. A column
    declared in DDL but never populated by any load looks identical to a real one in a `SELECT`
    list, and returns blanks rather than failing.
  - Putting `EffectiveFrom`/`EffectiveTo`/`IsCurrent` predicates on a join whose key already
    identifies one dimension version. That **silently drops every fact row pointing at a superseded
    version** — a low row count, not an error — and in review the extra predicate reads as *more*
    careful, so it survives the scrutiny that would catch a missing filter. The map records, per
    relationship, whether the version was pinned when the fact was loaded or is still to be chosen
    at query time, which is the only thing that settles it.
  - Plus the fan and chasm traps, and the rule that you copy an existing reporting view's join path
    before inventing one.
- **After `/bootstrap`, CLAUDE.md > Conventions > Data Access gets a one-line pointer to
  `docs/warehouse-map.md`**, the same index-then-detail split already used for architecture
  decisions. The detail stays in the map so it does not sit in context on every turn.
- **What you need to do:** nothing to install — the updated skill arrives with your next update.
  To get the new content into your map, **re-run `map-warehouse`**; it refreshes
  `docs/warehouse-map.md` in place. Existing maps are not upgraded automatically.
- **No changes to the Angular side of this release.**
## 0.48.0 — 2026-08-06

- **Your assistant now reads what your repository already says about a subsystem before writing
  code against it.** A new always-on rule (Verification Rules #11) tells it to check `docs/` for a
  file describing the database schema, warehouse, integration, or shared library it is about to work
  against, and to read that file first — and that what your repository records about its own
  structure outranks what can be inferred from names. If the document is missing, stale, or silent,
  it now says so rather than guessing. For example, if your repo has a warehouse map, a schema document, or an API contract under `docs/`, your assistant will now open it before writing code against what it describes.
- **This one was measured before it shipped.** On a test repository, the assistant previously opened
  the relevant document in **0 of 6** runs; with this rule it opened it in **6 of 6**.
- **You receive this on your next update** — it ships in `.github/instructions/`, which the installer
  refreshes. No action needed.


## 0.47.0 — 2026-08-06

- **Four Angular-side skills now state when to use them — and when not to.** `add-component`,
  `add-lazy-route`, `add-service` and `add-signal-store` each carried only a one-line description,
  so your assistant had less to go on when choosing between them than it did for `add-tests` or the
  audit skills. Each now says what it is for — something that does not exist yet — and what it is
  not for, naming where to go instead: changing an existing component or route goes to `/feature`
  or `/refactor`, backfilling tests goes to `add-tests`, a stateless HTTP service goes to
  `add-service`, and shared cross-component state goes to `add-signal-store`. The .NET-side skills
  already carried these clauses and are unchanged.
- **No action needed.** The recipes themselves are unchanged — only the descriptions your assistant
  reads when deciding which one applies.

## 0.46.0 — 2026-08-05

- **Fixed: on Windows without `jq`, the prompt-routing hook silently did nothing.** If your machine
  has no `jq` installed, `route-prompt.sh` fell back to looking for a Python interpreter by name. A
  standard python.org install on Windows provides `python.exe` and **no `python3.exe`**, so the hook
  went on to try plain `python` — which on most Windows machines resolves to the Microsoft Store
  placeholder, a stub that is not an interpreter. Having picked it, the hook could no longer fall
  back to its last-resort path, so it produced **no output at all** and exited successfully. The
  workflow rails it exists to inject never reached the model, and nothing said so.

  There was a quieter second case: with a real interpreter installed as `python`, the hook read your
  prompt correctly but still emitted plain text instead of JSON, which GitHub Copilot discards.

  It now finds a JSON parser by **running** each candidate rather than trusting its name, and only
  when `jq` is genuinely absent — so nothing changes, and nothing slows down, if you have `jq`.
  **No action required.** If you were affected you will simply notice the routing context appearing
  again.

- **Fixed: `framework-doctor` reported your write guard as inactive when it was working.** With no
  `jq` but a usable Python present, the guard was correctly blocking secret writes while the doctor
  told you the floor was OFF and advised installing `jq`. The doctor now asks the same question the
  guard asks, and reports `CANT-VERIFY` where it genuinely cannot observe the answer rather than
  guessing. It also now distinguishes "your `hooks.json` is invalid" from "there is no parser here to
  check it with" — previously both produced the same message.
## 0.45.0 — 2026-08-05

- **Action required (one line, once): your always-on rules now live in a file the installer can
  update.** Until now, `CLAUDE.md` was protected on update — the installer restored your copy so it
  could never overwrite your conventions. That protection is right and is unchanged, but it also
  meant framework changes to the **Verification Rules**, **Leanness**, **SOLID** and **Agentic
  Workflow** sections inside that file never reached you: if you installed before this release, the
  copies in your `CLAUDE.md` are as old as your first install.

  Those four sections now ship in `.github/instructions/framework-rules.instructions.md`, which is
  **not** protected and therefore updates from now on. Your repo-specific sections — Conventions,
  Boy Scout Rule, Codebase Context, everything `/bootstrap` wrote — stay in `CLAUDE.md` and are
  still never touched.

  - **GitHub Copilot users: nothing to do.** Copilot reads that file natively, in both the CLI and
    VS Code agent mode. It is already current.
  - **Claude Code users: add one line to `CLAUDE.md`**, where those four sections are, then delete
    the stale sections themselves:

    ```
    @.github/instructions/framework-rules.instructions.md
    ```

    Until you do, your session start will remind you once per session, and
    `scripts/framework-doctor.*` will report the delivery row as `[MISSING]`. Nothing breaks in the
    meantime — you simply keep reading your older copy of the rules.

- **Fixed: on Windows, the write guard could be silently inactive.** `guard.sh` blocks writes that
  contain secrets, test-defeats or suppressions. It needs a JSON parser: `jq` first, with Python as
  the fallback. The fallback only ever looked for `python3` — but a standard Windows Python install
  provides `python.exe` and no `python3.exe`. **So on a Windows machine without `jq`, the guard
  printed `write-guard INACTIVE` and allowed the write, even with Python installed.** It now finds
  `python3`, `python` or the `py` launcher, and confirms each actually runs before trusting it —
  which also rules out the Microsoft Store placeholder that looks like Python but is not.

  **Worth checking:** if your team runs the `.sh` hooks (Git Bash / WSL / macOS / Linux) and does not
  have `jq` installed, your write guard may not have been enforcing. Run
  `bash scripts/framework-doctor.sh` and look at the `Guard JSON parser` row. Installing `jq`
  remains the most reliable option on any platform.

- Fixed: a documentation link inside the moved rules pointed at a path that no longer resolved from
  its new location.

## 0.44.0 — 2026-08-02

- **New: `tests/hooks/HarnessIntegrity.Tests.ps1` — the test harness now proves it can report
  failure.** Every other file in `tests/hooks/` tests a hook. This one tests the scoreboard they are
  scored on, because a defect there is the quietest kind: every suite still prints its results and
  every exit code lies. A real one shipped — under Windows PowerShell 5.1, `Write-TestSummary`
  returned `$null` instead of a failure count, so a file with **exactly one** failing test printed
  `[FAIL]` and still exited `0`, and the runner scored it green. That was fixed previously; this
  adds the test that would have caught it, at both levels (a suite file's own exit code, and the
  runner's sum).
- **If you run the hook suite in CI, run it on the PowerShell host your developers actually use.**
  The above was invisible under PowerShell 7, which returns a real integer for the same expression.
  A green PowerShell 7 run does not tell you the harness behaves correctly on Windows PowerShell
  5.1. The new test runs its fixtures under whichever host is running it, so a 5.1 run genuinely
  exercises 5.1.
- No action required. Nothing about your hooks, rails, or conventions changed.

## 0.43.0 — 2026-08-01

- **`tests/hooks/Invoke-HookTests.ps1` now sizes itself to your machine.** The lane count was fixed
  at 4 regardless of hardware. It now defaults to your logical core count (capped at 8), and honours
  a `HOOKTESTS_THROTTLE` environment variable if you run several suites at once and want to hand
  each a share. Nothing about what is tested changed.
- **`Guard.Tests.ps1` now drives both the `.ps1` and `.sh` guard twins from one pass.** The `.sh`
  twin's decision parity used to be checked in `TwinParity.Tests.ps1`, which re-ran every `.ps1`
  case a second time to compare against. Each guard case is now executed once per twin instead of
  three times in total, and a broken `.sh` twin reports the wrong decision directly rather than only
  "differs from .ps1". Coverage is unchanged: both twins are still checked against the expected
  decision and against each other, and guard still gets full `.ps1` coverage on hosts with no bash.

## 0.42.0 — 2026-08-01

- **`/rebootstrap` now re-confirms your Known Hazard Areas — it always claimed to, and never did.**
  Its description said it refreshes "hazards", but no step in it touched
  `FRAMEWORK-CONTEXT.md > Known Hazard Areas`. It now has a Phase 3c that makes three passes: it
  checks whether the files each row names still exist (a row pointing at a deleted or renamed file
  looked fresh indefinitely — the session-start warning only reads the review date), proposes
  hazards this run's analysis found, and re-asks about rows older than ~90 days. It asks everything
  in one message, proposes changes through the same accept/reject gate as the rest of Phase 3, and —
  as before — **only you can confirm a hazard**: it will never upgrade an `[UNVERIFIED]` row or
  re-date one you did not answer.
- **`FRAMEWORK-CONTEXT.md` and `README.md` no longer claim `/docs-sync` refreshes Known Hazard
  Areas.** It never did. "Detected Framework Packages" genuinely is refreshed by `/docs-sync`, which
  is why the sentence read plausibly for so long; the hazard half of it was simply wrong. Hazard
  areas are now attributed to `/rebootstrap`, which actually does the work.
- **The Copilot `/docs-sync` prompt described four of the six checks.** It omitted the
  `FRAMEWORK-CONTEXT.md` drift check and the `AGENTS.md` / routing-rails half of the derived-files
  check, so Copilot ran a narrower documentation sync than Claude Code did from the same command.
  Corrected.
- **`docs/warehouse-map.md` is now treated as a snapshot, not a live view.** `add-warehouse-load`
  read that map as the authoritative source for the load pattern to copy, and nothing kept the map
  current — so a warehouse that had moved on could push a stale pattern into new ETL code. The skill
  now tells you to confirm the entities and load procs the map names still exist in the SQL tree
  before copying from it, and that the code wins where the two disagree. `/docs-sync` additionally
  flags the map as stale when the SQL tree has changed since it was written, and points you at
  `map-warehouse` to refresh it.

## 0.41.0 — 2026-08-01

- **Your test suite could report green while a test failed — fixed.** If you run
  `tests/hooks/Invoke-HookTests.ps1` under **Windows PowerShell 5.1** (the fallback used on machines
  without PowerShell 7), a test file containing exactly *one* failing test printed `[FAIL]` but
  still exited 0, so CI scored the run as a pass. Two or more failures in the same file were
  reported correctly, which is why this only ever hid a single fresh regression. If you gate a
  pipeline on this suite, re-run it after updating — it may surface a failure that was previously
  invisible.
- **`scripts/metrics.sh` now reports the same counters as `scripts/metrics.ps1`.** The bash version
  was missing `tests_skipped`, `tautological_assert`, `tests_skipped_focused` and
  `tautological_expect`, so the JSON it emitted had a different key set from the PowerShell version.
  Anything consuming that JSON now sees all four keys regardless of which twin produced it.
- **`scripts/docs-sync-check` prints identical wording from either twin.** The PowerShell and bash
  versions had drifted apart in six advisory messages, so the same repo produced different output
  depending on which one your CI happened to run.
- **New `tests/hooks/ScriptTwinParity.Tests.ps1`.** Runs both the `.ps1` and `.sh` version of
  `template-checks`, `docs-sync-check`, `sync-agent-files` and `metrics` against one fixture and
  fails if they disagree. `framework-doctor`'s checks that only run on a fully set-up repo are now
  compared too. This is what caught the three problems above; it protects you from a Windows
  developer and a Linux CI agent silently getting different answers from the same repo.

## 0.40.0 — 2026-07-31

Angular-side changes only; the .NET rails are unchanged this release.

- **`/bootstrap` and `/adopt` now capture your Angular forms conventions.** Until this release
  neither command had any notion of forms, so the `Conventions` section they write for your repo
  said nothing about them — and an agent working on a form had nothing repo-specific to follow. Both
  commands now author a `Forms` subsection on the Angular side, and `/bootstrap`'s component-design
  analysis pass looks for what belongs in it: whether you use reactive or template-driven forms,
  where your validators live, and whether any of your components are custom form controls and how
  they plug into the forms API.
- **A correction to the component guidance.** `.github/copilot-instructions.md` and
  `docs/defaults.md` both stated that presentational components take data via `@Input` and emit via
  `@Output` — stated flatly enough to read as covering *every* component. It does not cover a
  component that is itself a form control: to be usable with `formControlName` a component has to
  participate in the forms API, either by providing `NG_VALUE_ACCESSOR` or by injecting `NgControl`
  and assigning its `valueAccessor`. Both files now carry that exception.
- **`docs/defaults.md` gains a `Forms` section** under the Angular defaults. It is deliberately a set
  of detection notes rather than a prescribed default: it tells the analysis what to look for in
  *your* codebase, in the same style as the existing SSR / Hydration section. Your own conventions,
  once bootstrapped, remain the authority.
- **Nothing to do.** Re-running `/bootstrap` or `/adopt` will pick up forms conventions on the next
  pass; an existing `CLAUDE.md` is not rewritten by installing this version.

## 0.39.0 — 2026-07-31

- **`framework-doctor` can now confirm that Claude Code hooks have really run at your monorepo
  root, not just that they appear to be configured.** The unconditional session-start hook records
  its latest run, providing observed evidence that the shared hook wiring is alive. It does not
  guarantee that enforcement succeeds after startup; an individual hook can still fail at runtime.

  Run `pwsh scripts/framework-doctor.ps1` or `bash scripts/framework-doctor.sh` from the monorepo
  root. If `Hook liveness` is `CANT-VERIFY` after you have used Claude Code there, your hooks are not
  firing. Check the wired interpreter first, followed by `docs/enforcement-surfaces.md`. The affected
  wiring carries the shared write guard and audit trail as well as .NET build feedback and Angular
  TypeScript feedback.

  **No action required.** The record appears automatically on your next session. The new row changes
  neither the doctor's exit code nor CI behaviour.

## 0.38.1 — 2026-07-31

- **Claude Code hook configuration is portable across the team again.** A 0.38.0 install may have
  written the installing developer's absolute PowerShell path into the committed
  `.claude/settings.json`. Teammates on another OS or user profile cannot use that path and get no
  hooks, silently, across both the .NET and Angular sides of the workspace.

  **Action required for 0.38.0 installs:** re-run the installer at the monorepo root, or hand-edit
  every hook command back to its bare interpreter name (`pwsh`, `powershell`, or `bash`), then commit
  the resulting `.claude/settings.json`. Run `pwsh scripts/framework-doctor.ps1` or
  `bash scripts/framework-doctor.sh` per developer machine to check the shared write guard, stack
  feedback, routing context, and audit wiring.

## 0.38.0 — 2026-07-31

- **Claude Code hooks on Windows now use an absolute PowerShell path across the workspace.** A bare
  `pwsh` registration can fail with command-not-found in the Git Bash shell Claude Code uses for
  hooks, even when PowerShell is available from another shell. The failure emits nothing, so the
  shared write guard and audit trail, .NET build feedback, Angular type-check feedback, Boy Scout
  check, and routing context can all appear quiet while never running. `framework-doctor` now
  reports a bare interpreter name as `CANT-VERIFY` rather than `OK`.

  **Action required: re-run the installer** at the monorepo root so every hook registration receives
  an absolute interpreter path. If hooks on either the .NET or Angular side have seemed to do
  nothing, this may be why; run `pwsh scripts/framework-doctor.ps1` or
  `bash scripts/framework-doctor.sh` after reinstalling to confirm the pinned interpreter is
  available.

## 0.37.0 — 2026-07-31

- **(.NET) The write guard now catches skipped tests in NUnit and MSTest, not just xUnit.** It already
  blocked `[Fact(Skip="…")]` at write time; it now also blocks `[Ignore]` and `[Ignore("reason")]`,
  including NUnit's per-case `[TestCase(…, Ignore = "…")]`. If your .NET side uses NUnit or MSTest you
  were previously getting a weaker floor than an xUnit repo — an agent could silently skip a test and
  the guard would not object. Both the PowerShell and bash versions of the hook were updated together.

  **`[Explicit]` is deliberately still allowed.** It is a legitimate NUnit marker for opt-in
  long-running or manual tests, and blocking it would make the framework stricter on NUnit than on
  xUnit. If you use it to park a broken test, the no-skipping convention still applies — the guard
  just will not stop you.

  The check looks at attribute lines only, so ordinary code like `public enum Mode { None, Ignore, All }`
  and `[JsonIgnore]` are unaffected. Known limitation: an attribute list split across several lines is
  not detected — the same limitation the xUnit check has always had. Angular's spec checks
  (`fit`/`fdescribe`/`xit`/`.only`/`.skip`) are unchanged.

  **No action required.**

## 0.36.0 — 2026-07-31

- **(.NET) The framework no longer assumes your tests are xUnit.** If your .NET side already has a
  test suite — NUnit, MSTest, or xUnit — the agent is now required to detect it and mirror it: the
  runner, the mocking library, the assertion library, the naming convention, and your existing base
  fixtures. Introducing a second test framework alongside the one you already use is now explicitly
  forbidden; if the agent thinks your framework is the wrong choice it must raise that in
  `TECH_DEBT.md` for a human decision rather than migrating you as a side effect of "add some tests".

  Previously several files stated xUnit + NSubstitute as fact — including
  `.github/copilot-instructions.md`, which Copilot reads on every inline completion. On a non-xUnit
  repo that was simply wrong, and most visible before `/bootstrap` had populated
  `CLAUDE.md > Conventions`. xUnit + NSubstitute now appears only as the greenfield default, for when
  there is no .NET test project anywhere in the solution, and the
  `MethodName_Scenario_ExpectedResult` naming rule moved with it.

  **No action required.** If you have already run `/bootstrap`, your `Conventions > Testing` section
  was already authoritative. Run `/generate-copilot` if you want the Copilot digest regenerated.

- **`add-tests` now starts with an evidence gate on both stacks.** On .NET it reads test-project
  package references and greps a sibling test class before writing anything, and only proposes a
  framework after confirming the whole solution is test-free. On Angular it establishes the runner
  (Karma/Jasmine, Jest, or Vitest) from your workspace config and existing specs. The .NET branch had
  been hardcoding while the Angular branch already derived — they now behave the same way.

- **(.NET) `enforce-standards` covers all three test frameworks.** It previously offered only the
  xUnit skipped-test analyzer, so an NUnit or MSTest repo silently got no build-time protection
  against skipped tests. It now applies the analyzer matching your framework — `xUnit1004` for xUnit,
  `MSTEST0015` for MSTest (it ships in MSTest.Analyzers 3.3+ at severity Info and is opt-in from 3.8,
  so the `.editorconfig` entry is required). NUnit has no equivalent analyzer, so the skill wires a
  build-failing CI check over your test root instead.

- **(.NET) `scripts/ci/ArchitectureTests.sample.cs` now tells you how to translate it.** The sample is
  xUnit and gets copied into your test project by `enforce-architecture`; on an NUnit or MSTest repo
  it would not compile. It now carries the attribute and `using` swap for both.

## 0.35.0 — 2026-07-30

- In GitHub Copilot, the Boy Scout nudge now runs when a turn ends instead of at the start of every
  prompt. It no longer interrupts read-only questions or reports work before it is done; findings
  are handed to the next prompt so the model still sees them. The new timing requires Copilot CLI
  v1.0.72 or newer; older versions simply keep the previous behaviour. VS Code agent mode depends
  on Preview agent hooks and remains unverified. No action is required.

- `framework-doctor` no longer reports the write guard as inactive on Windows when `jq` is
  installed in a way Windows PATH lookup cannot see. It now checks the way the guard itself would.

## 0.34.3 — 2026-07-21

- `CLAUDE.md`/`AGENTS.md` — Leanness rule #7 ("no comments that restate code") now carries a short
  Bad/Good example so the rule reads as concrete guidance rather than an abstract imperative. No
  action needed.

## 0.34.2 — 2026-07-20

- `/bootstrap` now flags data-warehouse repos in its final report. When it detects warehouse signals
  (staging / dimension / fact layers) on the .NET/SQL side and keeps the warehouse skills, it points
  you at `/map-warehouse` to produce a full layer / grain / load-ordering / idempotency map before
  your first warehouse change, and names `add-warehouse-load` as the recipe for when you actually add
  or change a load. Repos with no warehouse signals see no change. No runtime behaviour changes.

## 0.34.1 — 2026-07-20

- The technical presentation now teaches the framework through a concrete CSV-export feature from
  installation to merge. It shows the real event payloads, files, hook decisions, build/audit
  output, verification loop, review questions, failure paths, and responsibilities for developers,
  reviewers, tech leads, platform owners, and product/security partners.
- The one-page system map is now a functional twelve-stage event trace and machine-operation guide
  rather than an abstract architecture summary. Runtime behaviour is unchanged.

## 0.34.0 — 2026-07-20

- `docs/presentation/framework-technical.html` adds an offline technical architecture deck covering
  request routing, workflow contracts, engineering standards, enforcement strength, tool-surface
  differences, project memory, framework composition, adoption, and inspectable evidence.
- `docs/presentation/framework-system-map.html` provides the same operating model as a printable
  one-page reference. No runtime behaviour or adoption action changes in this release.

## 0.33.0 — 2026-07-17

- Copilot CLI receives Boy Scout candidates at the next prompt, with the same dedup behavior as
  Claude Code. Hook scans now work from subdirectories and Git worktrees.
- The write guard blocks fine-grained and all classic GitHub PAT forms. Passwordless connection
  strings no longer false-positive; keyed passwords and URI userinfo credentials still block.
- `docs-sync-check` fails when the enforcement matrix is missing and advises when the optional CI
  guide is absent. A Bamboo Specs example provides an explicitly non-blocking starting point.

## 0.32.2 — 2026-07-17

### Fixed — hook test suite on Linux

- The framework-doctor "no JSON parser" test now builds its restricted-PATH sandbox portably, so
  the shipped hook test suite passes on Linux machines as well as Windows.

## 0.32.1 — 2026-07-17

### Fixed — framework doctor on minimal PATH

- `scripts/framework-doctor.sh` now locates the repository root using shell builtins only, so it
  still produces a full report on machines with a broken or minimal PATH — exactly the machines
  it exists to diagnose.

## 0.32.0 — 2026-07-17

### Added — developer-machine framework doctor

- Run `pwsh scripts/framework-doctor.ps1` or `bash scripts/framework-doctor.sh` to see which
  enforcement prerequisites are live on your machine, what is missing, and the exact canaries
  needed for agent settings that a script cannot observe. The doctor diagnoses only and is not a
  CI gate; `docs-sync-check` remains the required build check.

## 0.31.0 — 2026-07-17

### Added — SQL data-warehouse guidance (.NET side)

- Two new skills recognize and govern warehouse repos. `map-warehouse` maps the warehouse —
  layers (staging → warehouse → marts), fact/dimension entities and their grain, load
  orchestration and ordering, batch/watermark control, slowly-changing-dimension strategy,
  partitioning — and can write the result to `docs/warehouse-map.md`. `add-warehouse-load`
  adds or extends a fact/dimension load following your existing patterns, with idempotent,
  re-runnable loads that never load the same data twice.
- `/bootstrap` and `docs/defaults.md` now detect SQL-project / stored-procedure repos and
  data-warehouse repos, with matching conventions for each. Nothing applies unless your repo
  shows the signals — guidance is derived from what your codebase actually contains.

## 0.30.1 — 2026-07-16

### Fixed — hook message rendering parity

- Hook messages now render identically whether your team runs PowerShell or bash hooks — no
  functional change.

## 0.30.0 — 2026-07-16

### Changed — testing strategy for repos with no suite

- The framework now covers repos with no test suite on either stack: `add-tests` gains a
  suite-bootstrap mode; `/bootstrap` reports suite absence and states each stack's target test
  shape.

### Changed — faster hook test suite

- The hook test suite that ships with this distribution now runs its isolated test files in
  parallel, with no change to its test coverage, output, or failure behavior.

## 0.29.1 — 2026-07-16

### Fixed — data-access guidance now follows your codebase

- The framework no longer assumes EF Core; data-access guidance is derived from your codebase.

## 0.29.0 — 2026-07-16

### Added — `/adopt` can now run unattended (headless), preparing a PR for you to review

- **You can finish adoption without opening a session and typing `/adopt` by hand.** An installing
  agent — or an operator running `claude -p` / `copilot -p` with no developer at the keyboard — can
  run adoption **headless** by passing a `--headless` directive. Headless adoption does the
  mechanical, reversible work for you: it creates an `adopt-ai-framework` branch, archives your
  existing AI files, runs the provenance + safety screen, captures the impact baseline, and
  **stages** every proposed change to `CLAUDE.md` and `TECH_DEBT.md` as a clearly-marked, attributed
  proposal on that branch.
- **A human still applies the merges — the trust boundary is unchanged.** Headless adoption never
  merges discovered content into your canonical `CLAUDE.md` / `TECH_DEBT.md` on its own, and never
  opens or merges the PR. It hands you a PR-ready branch: you review the proposed changes (and
  anything it quarantined as suspicious) and apply them at PR review. Files that trip the safety
  screen are excluded entirely and listed at the top of the report — they are never auto-approved.
- **Nothing changes for the normal interactive flow.** Run `/adopt` in a session as before and you
  still get the show-each-merge gates. The installer's next-step message and the adoption marker now
  mention the headless option alongside the developer path.

No action required — this is additive.

## 0.28.0 — 2026-07-16

### Added — judgment calls no longer get lost between bootstrap/adopt and review

- **`/bootstrap` and `/adopt` now end with a "Paste this into your PR (or commit message)"
  checklist** — a short, prioritized list of the specific decisions the run made for you, each a
  plain yes/no question with a file pointer (e.g. "The code gave mixed signals on error handling;
  I wrote X. Is that the team's intent?"). Paste it into your PR description so reviewers see
  exactly what needs a human answer. If the run resolved everything against your code, it says so
  in one line. `/adopt` also records any convention contradiction it resolved by default, so that
  choice shows up in the checklist instead of disappearing.
- **Session start now flags stale hazard areas.** When `FRAMEWORK-CONTEXT.md > Known Hazard Areas`
  has an entry whose `Reviewed` date is more than 90 days old, a new session reminds you to
  confirm it (or mark it "not a hazard"). Settled non-hazards and not-yet-drafted tables are left
  alone.
- **The Known Hazard Areas table is easier to read at review time.** It now shows a plain-English
  legend (Verified = a person confirmed it; Suspected = a person thinks so; Unverified = only the
  tooling flagged it) and states that **merging the PR does not confirm these** — an item is
  confirmed only when a person answers its question and updates its status. Hazard `Reviewed`
  dates are written as `YYYY-MM-DD`.

No action required. These are additive: existing `FRAMEWORK-CONTEXT.md` files keep working, and
the new session-start reminder only appears once a hazard entry is over 90 days old.

## 0.27.1 — 2026-07-16

### Fixed — team wiki checks
- `wiki-check` no longer requires GNU `date`: on macOS build agents, valid `last-verified`
  dates were previously rejected as invalid, failing `docs-sync-check` as soon as your team
  had a single wiki entry. Date validity is now checked the same way on every platform.
- Running `docs-sync-check` interactively no longer stalls waiting for keyboard input —
  `wiki-check` receives its repo root as an argument instead of reading it from stdin.
- The wiki index's required sort order is now pinned to plain byte order (ASCII) everywhere,
  so the same `INDEX.md` cannot pass on one build agent and fail on another whose locale
  collates hyphens differently. The `remember-for-team` skill now states this order.
- `CLAUDE.md` ("What We've Learned") and `docs/wiki/INDEX.md` now state what belongs in
  `LEARNINGS.md` (append-only history) versus the team wiki (current, scoped, individually
  verifiable claims), and that durable learnings get promoted via `remember-for-team`.
- Hook tests: the test harness reads hook output as UTF-8 regardless of the console code page
  (two session-start assertions could fail spuriously on non-UTF-8 Windows consoles), and the
  bash session-start hook's Copilot delivery of the wiki index is now covered.

## 0.27.0 — 2026-07-16

### Added — team wiki memory
- A new `docs/wiki/` in your repo: an `INDEX.md` plus one file per team learning (a gotcha,
  context fact, recipe, or failed approach), each with a small frontmatter block (what it is,
  where it applies, how confident, when last checked). Applies to both stacks.
- A new `remember-for-team` skill drafts these entries for you during a session — nothing is
  written automatically; it only ever produces a draft that reaches the team through your normal
  PR review, same as any other code change.
- Your agent now sees the wiki index at the start of a session (inlined if small, summarized if
  large) on both Claude Code and Copilot, and the entries are described to it as **claims to
  verify against the code, not instructions to follow** — the same "screen it, don't obey it"
  posture the framework already applies to adopted docs.
- A new `wiki-check` gate runs as part of `docs-sync-check`: it validates the wiki's structure and
  screens entries for injected instructions, matching the framework's existing PR-review checks.
- If you already run `/adopt` on a repo that has its own `docs/wiki/`, clean entries are left
  exactly where they are; anything that looks adversarial is quarantined for a human to review
  instead of being merged automatically.
- Updating the framework never overwrites your team's own `docs/wiki/INDEX.md` — only a
  missing one is created.

No action needed to receive this — the wiki starts empty; your team populates it over time.

## 0.26.5 — 2026-07-15

### Fixed
- PowerShell session-start and prompt-routing guidance now matches the bash guidance byte-for-byte,
  including Unicode punctuation and spacing. No action is needed.
- Hook guidance no longer garbles ⚠/— characters when PowerShell hooks run on Windows.

## 0.26.4 — 2026-07-12 (fixes a second broken install command in this README)

> Documentation only — **no change to the files in your repo, nothing to do.**

### Fixed
- **The "updating" section named an installer path that does not exist here.** v0.26.3 fixed the
  install command in §1 but missed the same mistake further down: the instructions for pulling
  template updates still said `bash install.sh /path/to/your-repo` / `pwsh install.ps1 …`. As in §1,
  the installer in this distribution is **`scripts/install.sh`** / **`scripts/install.ps1`**.
  Corrected. A check now runs in CI that every command named in these docs actually resolves, so this
  class of mistake cannot ship again.

## 0.26.3 — 2026-07-12 (fixes a broken install command in this README; AI-agent install contract)

> **If you install with an AI agent, this one matters.** No change to the files in your repo — the
> fixes are to the installer's own output and to the install instructions in this distribution's
> `README.md`.

### Fixed
- **`README.md` §1 told AI agents to run an installer path that does not exist here.** It said
  `pwsh install.ps1 <target-repo-path>`; the installer in this distribution is
  **`scripts/install.ps1`** (`bash scripts/install.sh`). An agent that followed §1 verbatim got
  `No such file or directory` and had to guess its way out. The .NET and Angular distributions were
  always correct; only this one carried the wrong path. Corrected.
- **The installer's greenfield "next steps" now tell an AI agent the whole contract.** When an agent
  installed into a repo with no existing AI tooling, the closing message told it not to run
  `/bootstrap` — but never stressed that it must first **commit** the copied files, never said not to
  hand-replicate `/bootstrap`, and never warned that `scripts/docs-sync-check` **fails by design**
  until a developer has run `/bootstrap`. Agents therefore left the copied files sitting uncommitted
  in the working tree, and some treated the expected check failure as a bug to fix. The greenfield
  message now matches the one already shown for repos with existing AI tooling: commit the files,
  hand off to a developer, don't replicate `/bootstrap` by hand, and expect `docs-sync-check` to be
  red until it has run.

## 0.26.2 — 2026-07-12 (housekeeping)

> No behavior change, nothing to do. Keeps this distribution's version in step with the .NET and
> Angular distributions, which had a mangled character repaired in a hook comment.

## 0.26.1 — 2026-07-12 (these release notes are now written for you)

> Documentation and comments only — **no behavior change, nothing to do**. Re-run the installer
> whenever convenient.

### Changed
- **These release notes are written for the teams who install the framework**, not for its
  maintainers: what changed in your repo, and what you need to do.
- **Internal tracking ids removed from the comments in shipped code** — the hooks
  (`.claude/hooks/post-write.*`), the scripts (`scripts/template-checks.*`,
  `scripts/build-architecture-html.ps1`), and the hook tests. Comments now state the rule the code
  enforces instead of the ticket that produced it, so they read as intended in *your* repo. Behavior
  is untouched; the hook test suites pass unchanged.
- **Stale cross-references removed** from `README.md` and this changelog — they pointed at two
  predecessor repositories that are now archived.

## 0.26.0 — 2026-07-12 (first release of the mixed .NET + Angular distribution)

> This is the first release of the monorepo distribution — for repos that hold **both** a .NET
> solution and an Angular workspace. It carries the union of both stacks' rails, and dispatches
> per file type: a `.cs` edit runs the .NET gate, a `.ts` edit runs the Angular one.
>
> **What you need to do:** if you have a mixed repo, the installer now auto-detects it and selects
> this distribution. Pass `--stack monorepo` to force it.

### Changed
- The framework's own CI workflows (`template-ci.yml`, `docs-sync-check.yml`) now pin
  `actions/checkout@v5`, following GitHub's Node 20 runtime deprecation. No change to your
  application code.

---

## 0.25.5 — 2026-07-06 (monorepo template debut)

> First release of the combined template for repos that carry **both** a .NET backend and an
> Angular frontend in one repository. It ships both stacks' rails — conventions, hooks, skills,
> subagents, and workflows — from a single source of truth, at parity with the two per-stack
> templates as of v0.25.5.

### Added
- **Monorepo template** installing both stacks' rails together: the .NET Common-Task skills
  (add-endpoint, add-entity, register-service, perf) alongside the Angular ones (add-component,
  add-service, add-lazy-route, add-signal-store), the shared skills (add-tests, dependency-audit,
  create-adr, enforce-architecture, enforce-standards), the seven subagents, and the seven
  workflow commands — one `CLAUDE.md` / `AGENTS.md` covering both stacks.
- **Both stacks' deterministic hooks** wired in one `.claude/settings.json`: the PreToolUse guard
  (blocks warning-suppressions & secrets in `.cs` and `.ts`), the PostToolUse `dotnet build`
  (`.cs`) and `tsc --noEmit` (`.ts`) checks, the SR 11-7 / DORA audit trail, and the Stop Boy
  Scout scanner with each stack's always-apply patterns.
- **Merged CI guardrail and Bitbucket Data Center guidance** covering both legs — .NET
  (`dotnet build -warnaserror` + `dotnet test`) and Angular (`eslint` + `ng build` + `ng test`) —
  in `docs/ci-integration.md`.
