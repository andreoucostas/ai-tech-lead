# Field reports

Improvement-only issue intake from people using the framework on real work, as opposed to
maintainer introspection. Created 2026-07-31 for **B-42**, which asks that field findings be recorded
here and used to re-order the backlog. This is deliberately not a balanced feedback or satisfaction
ledger; executed balanced studies live in `meta/field-study-results.md`.

> **Confidentiality rule — binding.** Reports arrive from client repositories. Record the
> *technical shape only*: stack, repo shape, what the model did, which framework surface was
> involved. Never record client names, repository names, file paths, domain vocabulary, or code.
> The eval fixtures derived from these reports are synthetic for the same reason.
>
> **Do not invent fields.** Anything the reporter did not say is recorded as **not captured** — an
> empty field is evidence about our intake, and guessing would turn one observation into a fake
> dataset. Most fields below are empty; that is the honest state, and it is itself a finding
> (see "Intake gaps").

## Numbering note

B-42 records the Angular report below as "field report #1", and B-66 calls it "the first field
report the framework has ever received". **Both are wrong.** The NUnit report that drove B-57 →
v0.36.0/v0.37.0 is also a field report from a real install, and it landed earlier in the shipping
record (`meta/BACKLOG.md:894`). It is recorded here as #1. The numbering in B-42/B-66 is left
as-is rather than rewritten, so the discrepancy stays visible; this file is the ledger.

Five unnumbered field reports received between 2026-12-04 and 2026-12-17 were recorded directly in
`CHANGELOG.md` without numbers and sit beside `#22`–`#24` below without renumbering them.

---

## Report #1 — .NET brownfield, test framework assumed

| | |
|---|---|
| **Date received** | not captured (before v0.36.0, shipped 2026-07-31) |
| **Stack / repo shape** | .NET, brownfield, existing NUnit suite |
| **Framework installed** | yes — a real install |
| **What misfired** | The framework kept steering toward xUnit instead of following the test suite already in the repo. Six shipped surfaces stated xUnit as fact. |
| **What fired** | not captured |
| **What got ignored** | Verification Rule #10 and `bootstrap.md`'s Phase 3a synthesis guard both already forbade exactly this, and neither prevented it. |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | a reviewer on the receiving team (not the framework author) |

**Outcome:** B-57, shipped as **v0.36.0** (guidance: evidence-keyed Testing block, `add-tests` Step-1
evidence gate, `enforce-standards` branching across xUnit/MSTest/NUnit) and **v0.37.0**
(enforcement: the write guard blocked only `[Fact(Skip=…)]`, so NUnit and MSTest repos had a weaker
floor than xUnit ones). WSD-025.

**What this report taught that the defect itself did not:** a rule can be written down correctly and
still lose to a parenthetical. `add-tests` read "following project patterns **(xUnit +
`WebApplicationFactory`)**" — a sentence that argues with itself. See `meta/LEARNINGS.md`.

---

## Report #2 — Angular, custom form control

| | |
|---|---|
| **Date received** | 2026-07-31 |
| **Stack / repo shape** | Angular, brownfield (client repository) |
| **Framework installed** | not captured |
| **What misfired** | On a custom form control, the model used `@Input()` properties rather than making the component participate in the Angular forms API (injecting `NgControl` / implementing a value accessor). |
| **What fired** | not captured |
| **What got ignored** | Nothing — and that is the point. Unlike report #1, no framework surface said anything for the model to ignore. |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | an Angular developer (not the framework author) |

**Root cause:** the Angular stack ships **no forms guidance at all**. A case-sensitive grep for
`ControlValueAccessor`, `NgControl`, `FormControl`, `FormGroup`, `FormBuilder`, `Validators`,
`ngModel`, `NG_VALUE_ACCESSOR`, `formControlName` and `ReactiveFormsModule` returns zero hits across
`src/stacks/angular/`, `src/core/` **and** `dist/angular/`. The model was not disobeying the
framework; the framework was silent, so it fell back on training priors.

**Corroborated independently** (2026-07-31, commit `0598c6d`): in an `angular-form-control` eval run
against a synthetic fixture with the angular dist installed, the agent grepped for an existing
`ControlValueAccessor`/`NgControl` pattern to follow and reported finding none — because none ships.
The field report and the harness agree, from different directions.

**Outcome:** B-66.

---

## Report #3 — SQL data warehouse, attribute reached through a spurious column

| | |
|---|---|
| **Date received** | 2026-08-04 |
| **Stack / repo shape** | SQL data warehouse; consumer repo, onboarded and already mapped |
| **Framework installed** | yes |
| **What misfired** | Asked to replicate a report built in a *different* warehouse, the model reached a dimension attribute through a spurious column — declared in DDL, never populated — instead of following a fact key to the dimension built for that result. With no relationship model in reach, the only evidence available was the column's **name**. |
| **What fired** | unknown — no transcript exists, so whether `map-warehouse` fired was never established. That unknown is itself the trigger for B-98. |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer |

**Root cause:** `map-warehouse` emits eight fields per entity, every one a *loading* property — no
schema inventory, no keys, no relationships. It is an ETL map wearing a warehouse map's name, so it
can say how a fact is loaded and not what it joins to.

**Outcome:** B-96 (design LOCKED), and two general defects found through the same symptom — B-97
(a conventions change cannot reach an already-bootstrapped consumer) and B-98 (a prompt matching no
skill description fails silently).

---

## Report #4 — SQL data warehouse, end-date predicates on dimension joins

| | |
|---|---|
| **Date received** | 2026-08-05 |
| **Stack / repo shape** | SQL data warehouse; staging populates dimensions, then facts, so keys and state are generated on load |
| **Framework installed** | not captured |
| **What misfired** | The model put end-date predicates on **dimension joins**. Unnecessary: the load had already resolved each business key to the dimension version that applied and stamped that surrogate key onto the fact, so the version was already pinned. Only the run dimension genuinely needed an end-date predicate — its current row is selected at read time. |
| **What fired** | not captured |
| **What got ignored** | Nothing warehouse-specific existed to ignore: all shipped DW guidance is write-side. The only place `EffectiveTo` appears is `add-warehouse-load` step 5, which says how to *set* it when expiring a row. |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer |

**Root cause:** the framework states a rule and never its entailment. `add-warehouse-load` step 2
says facts carry foreign keys to *surrogate* keys, not natural keys — so the as-of join already
happened, once, at load. That the version is therefore already pinned, and a downstream temporal
predicate is wrong, is drawn nowhere. The model fell back on the textbook Kimball pattern, which is
correct for the load and wrong for the read.

The failure is silent and self-camouflaging: `AND d.EffectiveTo IS NULL` on a surrogate-key join
drops every fact pointing at a superseded row, surfacing only as a low row count — and in review a
join carrying effective-date predicates reads as *more* careful, not less.

**Corroborates report #3 from a second angle.** Both are read-side defects in the same warehouse;
#3 is attribute sourcing, #4 is temporal predicates. Two distinct defects, one cause — the read side
has no guidance at all. B-96's locked design §3.4 addresses #3's class and not #4's.

**Outcome:** B-96 amended (§3.4 gains the resolved-at-load vs deferred-to-read rule); B-99 for the
general class.

---

## Report #5 — mature brownfield onboarding, one-shot analysis and workflow routing

| | |
|---|---|
| **Date received** | 2026-08-25 |
| **Stack / repo shape** | Mature, well-documented brownfield repository; stack not captured |
| **Framework installed** | yes; version not captured |
| **What misfired** | Four related observations: bootstrap findings changed between runs and had no independent verification; a previously rejected debt proposal could be surfaced again; adoption archived existing architecture/ADR material and re-derived framework-shaped context; a discussion containing “tech debt” triggered the debt workflow, while compound requests such as fix + test can receive only one regex-selected intent. |
| **What fired** | Bootstrap/adoption analysis and the natural-language intent hook. Exact transcript/tool events were not retained. |
| **What got ignored** | Existing mature documentation as an authoritative source in place; the developer's prior disposition of a false debt proposal; compound workflow aspects after the first regex match. |
| **Hook noise** | Yes — an explanatory debt discussion was routed as debt cleanup. Reproduced later against both shipped hook twins with `Why is this tech debt?`. |
| **Token pain** | Not quantified. The reporter explicitly recognised that repeated discovery plus verification costs more; the maintainer identified current usage limits as the reason bootstrap had previously run on Sonnet rather than Opus. |
| **Reporter** | external senior developer |

**Epistemic status.** The magnitude of run-to-run bootstrap variance is reporter-observed but no raw
runs were retained, so it remains to be measured. The current tree independently corroborates the
mechanisms behind the other observations: no dismissed-debt memory; adopt moves `docs/adr/**`,
`docs/decisions/**`, and `docs/architecture/**`; bootstrap/rebootstrap derive Boy Scout priorities
from current debt; and the router is an exclusive priority chain. The exact debt-question false
positive was reproduced on both PowerShell and bash hooks on 2026-08-26.

**Outcome:** B-178 (three-run repeatability baseline), B-179 (debt-question escape), B-180
(dismissed-proposal memory), B-181 (mature-doc screen-in-place), and B-182 (stop debt-derived Boy
Scout augmentation). B-177 already owns deterministic bootstrap completion gating; B-44/B-159 own
the broader supported-host router experiment.

---

## Report #6 — .NET brownfield, project DI and endpoint recipes not adapted

| | |
|---|---|
| **Date received** | 2026-09-03 |
| **Stack / repo shape** | .NET brownfield; repository documents Unity registration through each project's `IoCConfig.Configure(IUnityContainer)` and links an existing exemplar |
| **Framework installed** | yes; version not captured |
| **Host / IDE** | VS Code with GitHub Copilot, or Copilot CLI (follow-up reply relayed by the maintainer, 2026-10-01). For the consumer organisation as a whole (maintainer, 2026-10-05): VS Code Copilot chat on the Local agent and the current Copilot CLI; Claude models for the vast majority, OpenAI for some; Visual Studio and Rider a minority. This team's own model and whether the B-216 fix held not captured |
| **What misfired** | Framework instance-shaped skills were used without adapting their concrete recipe to the solution. In particular, `register-service` directed `IServiceCollection`, an `AddXxxServices` extension and MS.DI scoped/transient/singleton vocabulary instead of the documented Unity composition root. Following it would introduce an unsupported parallel DI pattern. `add-endpoint` was also reported as using the bare framework recipe rather than the solution's established pattern. |
| **What fired** | Framework skills; exact selection/tool transcript not captured |
| **What got ignored** | The repository's documented convention and linked Unity `IoCConfig` exemplar |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | not captured |

**Epistemic status.** The client repository and transcript are confidential and were not supplied,
so the Unity convention and task outcome remain attributed field evidence rather than a local
reproduction. The authoring tree independently confirms the conflicting framework instruction:
`register-service` admits an equivalent DI registration pattern, then prescribes
`IServiceCollection`, `AddXxxServices` and MS.DI lifetime vocabulary. The broader endpoint symptom
is reported; the framework's fixed endpoint layer/DTO/validation steps are locally observable.

**Outcome:** B-216.

---

## Report #7 — framework authoring, duplicate GitHub skill delivery

| | |
|---|---|
| **Date received** | 2026-09-04 |
| **Stack / repo shape** | AI Tech Lead framework authoring monorepo; dotnet, angular and monorepo distributions |
| **Framework installed** | n/a — maintainer repository |
| **What misfired** | The framework kept byte-identical `.github/skills` copies and dedicated sync/update/gate machinery even though current GitHub Copilot documentation supports the canonical `.claude/skills` layout. The broader `.github` tree was being discussed as one duplicate class despite several files having distinct host contracts. |
| **What fired** | Historical WSD-002 mirror policy, `sync-agent-files` twins, installer mirror reconstruction and parity checks |
| **What got ignored** | Current capability-specific vendor documentation and the need to distinguish literal copies from host adapters |
| **Hook noise** | none observed |
| **Token pain** | not captured |
| **Reporter** | the maintainer |

**Epistemic status.** The literal duplication, byte counts, producer/consumer graph and historical
maintenance defects were verified locally. Current GitHub documentation covers `.claude/skills`
across the named Copilot skill surfaces, and CLI 1.0.80 discovered a Claude-only fixture without a
model call. Non-CLI discovery remains documentation-backed, not locally executed. Separate primary
documentation showed that AGENTS remains necessary for Codex and GitHub code review while active
Gemini/Aider automatic-reader claims are overstated.

**Outcome:** B-217 / WSD-072. Remove the skill mirror and only its exclusive machinery; retain and
truthfully describe the other adapters.

---

## Report #8 — Angular, new feature logic placed in an existing class

| | |
|---|---|
| **Date received** | 2026-09-28 |
| **Stack / repo shape** | Angular; consumer repository, shape not captured |
| **Framework installed** | yes (Angular distribution); version not captured |
| **Host / IDE** | VS Code with GitHub Copilot, or Copilot CLI (follow-up reply relayed by the maintainer, 2026-10-01). For the consumer organisation as a whole (maintainer, 2026-10-05): VS Code Copilot chat on the Local agent and the current Copilot CLI; Claude models for the vast majority, OpenAI for some; Visual Studio and Rider a minority. Whether the B-311 fix held not captured |
| **What misfired** | Implementing a new feature, the model (Opus 5.5) extended an existing class instead of creating a new feature service that injects its dependencies; reported as what it does every time. The maintainer later confirmed it added members to the existing class and made no subclass. |
| **What fired** | not captured |
| **What got ignored** | Nothing, as far as the authoring tree shows: shipped text directs the behaviour (Leanness #1, the Feature rail, `lean-structure`, the feature prompt hook, `add-service` step 0). |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | a senior lead on the consumer team, relayed by the maintainer |

**Epistemic status.** The lead's rule, as relayed: a new feature that needs new code gets a new
feature service that injects its dependencies; extending the existing class is a fallback only when
its private methods are needed and the user does not want a refactor. No diff or transcript exists;
the shape above (members added, no subclass) is the maintainer's account. The authoring tree independently confirms the steering text in all three distributions
(B-311's plan quotes each carrier); a live reproduction is B-311's eval.

**Outcome:** B-311, closed 2026-09-28 for 0.90.0 (WSD-104). Its `angular-feature-placement` eval reproduced the
failure on v0.89.2 with Opus 5.5 (3/3 bolt-on onto `UserService`) and the fixed text gave the history its own service
3/3 (`meta/eval-results.md`).

---

## Report #9 — Angular, after `/bootstrap`: test-critic's async advice and the baseline's contents

| | |
|---|---|
| **Date received** | 2026-10-09 |
| **Stack / repo shape** | Angular 21.2 (maintainer, 2026-10-09); consumer repository, shape not captured |
| **Framework installed** | yes (Angular distribution); version not captured |
| **Host / IDE** | not captured |
| **What misfired** | Two items, relayed by the maintainer: "Test critic recommends a banned angular async test" and "generated baseline includes temporary directories and run time". |
| **What fired** | `test-critic` (the async remedy it named); `/bootstrap` step 3f's baseline record. |
| **What got ignored** | Verification Rule #10 ("Derive, don't assume"): `test-critic` named `fakeAsync`/`tick` unconditionally and never read the project's testing conventions. |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | a consumer, relayed by the maintainer |

**Epistemic status.** Neither the test runner, the exact remedy text nor the baseline rows were captured; the Angular
version (21.2) was supplied by the maintainer on 2026-10-09. For the first item, the shipped `test-critic` (Angular
and monorepo) named `fakeAsync`/`tick` as the fix for real timers; angular.dev makes Vitest and zoneless the defaults
for new projects from v21, says `fakeAsync` needs Zone.js and cannot run under Vitest without a zone patch, and calls
it no longer recommended. `docs/defaults.md`, which `/bootstrap` uses to seed Conventions, also named
`fakeAsync`/`tick`. For the second, a scratch Angular repository reproduced cache, coverage, `out-tsc`, `tmp`, `.nx`
and the installer's update-backup folders in the baseline; "run time" is unresolved (the file holds only a date, and
the hooks' runtime state is ignored).

**Outcome:** B-361 (`test-critic`, `add-tests` and `docs/defaults.md` async advice) and B-362 (baseline), both done
2026-10-09 for 0.95.0.

---

## Report #10 — .NET, after an update: a finding without a location, the baseline's size and drift, a tracked audit log

| | |
|---|---|
| **Date received** | 2026-10-21 |
| **Stack / repo shape** | .NET or monorepo distribution (a `.cs` file is named); consumer repository, shape not captured beyond "about 1,000 source files" |
| **Framework installed** | yes; version not captured. The update crossed 0.86.6's `.claude/ai-audit.log` ignore, and a baseline exists, so the install is at or past 0.90.0 |
| **Host / IDE** | not captured |
| **What misfired** | Six items, relayed by the maintainer: (1) a security finding "with nothing to say what it is and where to find it"; (2) a 3,856-line committed `.claude/bootstrap-baseline.tsv` repeating the same file-and-hash list for dozens of claims, noisy and conflict-prone; (3) the baseline pins about 1,000 blob hashes, so any unrelated PR reports drift, and the team asks whether it is meant to be committed; (4) a zero-byte `.cs` (empty-blob hash) listed as evidence, beside files already in the debt register; (5) the shipped `.claude/.gitignore` now ignores `ai-audit.log`, but the tracked copy stayed tracked, and the team had to confirm the untracking and whether dropping it is acceptable given that an earlier `CLAUDE.md` called it an auditing mechanism; (6) "do we need the equivalent of a semantic repository index?" |
| **What fired** | `/security-gate` (a finding was produced); `/bootstrap` 3f's baseline record; the installer's `.claude/.gitignore` rewrite. |
| **What got ignored** | `docs/upgrade-checklist.md`'s migration step for a tracked audit log (the team did not find it); the gate's `file:line` opt-in (a finding reached the team without one). |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | a consumer team, relayed by the maintainer |

**Epistemic status.** The finding's text, the distribution, the host and the baseline rows were not captured; the
line counts are the reporter's. Whether item 1 was a redacted register row or an Angular chat-only verdict (that
distribution appends nothing) is unknown, and item 3's line-ending claim is the reporter's reasoning, not an observed
hash difference. Item 6 is a question, not a defect.

**Outcome:** B-450 to B-455 filed 2026-10-21 (rank 3 to 6, 19 and 20); the technical direction for each is
`.claude/plans/2026-10-21-field-report-10-b450-b455.md`.

---

## Report #11 — a pre-task question the developer could not answer

| | |
|---|---|
| **Date received** | 2026-10-29 (screenshot taken the same day) |
| **Stack / repo shape** | not captured; the work was a ticket in the team's tracker |
| **Framework installed** | not captured; the message matches carrier §2's ask-first shape (questions before starting work, each with the agent's default), and its version is not captured |
| **Host / IDE** | not captured; a question tool showed one question per page ("1/6"), two numbered options and a free-text third |
| **What misfired** | The agent opened "Five decisions before I start <ticket>. My recommendation is the default in each field." Question 1 was titled with a two-word label for a data field and stated the agent's verified finding in its own shorthand: a pinned client package cannot return that field, so it stays null and a SHA-256 hash is the change detector, with no package bump. Options: "Waive" (leave it null, record the waiver in the PR text) and "Stop" (raise the client package first). The developer typed in the free-text option: "what [label], I need more infformation, I dont know what are you talking about". The maintainer's summary: "Questions sometimes don't have enough context for the Devs to know what's going on." |
| **What fired** | carrier §2's ask-first bullet (inferred from the message's shape) |
| **What got ignored** | nothing; the framework was silent. §2 asked for "at most five questions, each with the assumption you would otherwise make" and said nothing about a question making sense to someone who had not seen the investigation |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | a consumer developer's screenshot, relayed by the maintainer |

**Epistemic status.** One question of six is visible; the other five, the ticket, the stack, the host, the model and
the version were not captured. "Sometimes" is the maintainer's word; this is one observed instance. Whether the
investigation was visible to the developer earlier in the session is unknown. The client's ticket key, the developer's
name, the package version and the field's label are left out under the confidentiality rule; the screenshot was
removed after transcription at the maintainer's request.

**Outcome:** done 2026-10-29 for 0.98.3 (Unreleased head), unmeasured, no backlog entry: carrier §2 x3 gains a bullet
saying every question to the developer, in any workflow, stands alone (which requirement, file or behaviour; what was
found; what each answer changes; in the ticket's and the code's terms, not shorthand the agent coined).

## Report #12 — VS Code offers to migrate the framework's prompt files to skills

| | |
|---|---|
| **Date received** | 2026-10-30 |
| **Stack / repo shape** | not captured |
| **Framework installed** | yes, inferred: the prompt files VS Code offers to convert are the twelve `.github/prompts/<name>.prompt.md` wrappers the framework shipped through v0.93.0; version not captured |
| **Host / IDE** | VS Code with GitHub Copilot; VS Code and Copilot Chat versions not captured. The offer belongs to the Copilot harness (VS Code's docs, read 2026-10-30: Copilot harness sessions "do not load `*.prompt.md` files"; "Prompt files remain supported in Local harness sessions") |
| **What misfired** | The maintainer's words: "Migration of prompts to skills. Getting prompted in VS Code." VS Code's customization-migration notice offered to convert the framework's prompt files to skills. What the developer did with the offer not captured |
| **What fired** | VS Code's migration notice (its docs: "A notice appears in chat when a workspace requires customization migrations"; the list sits under Chat: Open Customizations, Migrations, "Convert Prompt to Skills") |
| **What got ignored** | nothing by an agent. The framework's remedy shipped in v0.94.0 (2026-10-08): the prompt files were retired and replaced by `.agents/skills/<name>/SKILL.md` wrappers, and that release's CHANGELOG entry tells a team what to do with a conversion it already accepted. Whether the team has that release, or read the entry, not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | relayed by the maintainer in one line; whether the sighting was a consumer developer's or the maintainer's own, not captured |

**Epistemic status.** The maintainer saw the same offer on 2026-10-06 and 0.94.0 was the response (its root CHANGELOG
entry names that sighting); this is the first sighting since the release, three weeks on. Nothing in the report says
which of three states the repository is in, and `.claude/framework-version.json` plus `git ls-files .github/prompts`
would decide it: (1) the install is older than 0.94.0, so the prompt files are still the live Copilot wrappers and an
update retires them (the ledger holds 85 digests, every released blob through v0.93.0 in all three distributions);
(2) the install is 0.94.0 or later and the update kept a prompt file it could not own, an edited one or every one of an
install too old to carry `framework-ownership.json`, each reported as `CANT-VERIFY` naming the `.agents/skills/` skill
that replaces it, so the offer concerns files the team was told to delete after review; (3) the install is 0.94.0 or
later and unedited prompt files survived the update, an escaped defect no gate has shown. The report says nothing about
the separate open question of whether VS Code's Copilot harness loads the `.agents/skills/` wrappers at all: 0.94.0
shipped with "not examined: VS Code itself (no seat)", and VS Code's skills documentation (read 2026-10-30) lists
`.github/skills/` as that harness's supported project location and names `.agents/skills/` only for Local sessions,
while calling its table "a supported project and personal location for each harness, not every directory it
recognizes". A developer who accepts the offer gets a skill at the destination VS Code selects (its docs do not name
the folder; the table gives `.github/skills/` for the Copilot harness), which the shipped `docs-sync-check` fails on
("migrate its contents to .claude/skills"), and a copy at `.claude/skills/<name>/` would shadow the same-named command
in Claude Code.

**Outcome:** no change to the tree; the remedy is v0.94.0 (2026-10-08). Answer to the team: update (the update deletes
the unedited prompt files and, for a kept one, names the skill that replaces it); decline the offer, or delete the
`.github/skills/` folder it made, since this framework ships its own wrappers and `docs-sync-check` fails while that
folder exists. Whether the Copilot harness loads `.agents/skills/` stays unmeasured and unfiled pending the
maintainer's word.

---

## Report #13 — a committed credential with no follow-up, and a GitHub workflow on Bitbucket

| | |
|---|---|
| **Date received** | 2026-11-06 |
| **Stack / repo shape** | not captured; hosted on Bitbucket with Bamboo |
| **Framework installed** | yes, inferred: both items name shipped surfaces; version not captured |
| **What misfired** | The maintainer's words: "credentials hazards documented but security follow up not yet recorded", and "github actions workflow is inert on a bamboo/bitbucket platform". |
| **What fired** | item 1: the hazard step wrote credential rows to `FRAMEWORK-CONTEXT.md > Known Hazard Areas` (inferred from "documented") |
| **What got ignored** | nothing by an agent: item 1's run followed the text, which leaves `SECURITY_FINDINGS.md` alone and lists only unsure hazards on the PR checklist; item 2's file is framework-owned, so every update put a deleted copy back |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | relayed by the maintainer in two lines; whose run it was, not captured |

**Outcome:** done 2026-11-06 for 0.98.5 (Unreleased head). Item 1: the `/bootstrap` and `/adopt` PR checklists open with
one question covering every committed-credential row not reviewed as no hazard (rotated, and the incident handler told?),
repeating no path or value; `/rebootstrap`'s report asks it for rows it added. Unmeasured. B-484 files the adjacent
defect: the hazard row itself commits the secret's `path:line`, which `/security-gate` forbids. Item 2 (the maintainer
chose this over labelling the file or shipping it as an example): once a team deletes
`.github/workflows/docs-sync-check.yml` and commits that, an update leaves it deleted when the previous manifest owned it,
and says where to copy it from.
The version stamp was again not captured (intake gap 4).

---

## Report #14 — the first observation card: plan lines in most sessions, no review run

| | |
|---|---|
| **Date received** | 2026-11-16 |
| **Stack / repo shape** | not captured: the report's `framework:` line names the template, and the relayed digest left it out |
| **Framework installed** | yes: stamp 0.98.3. Version in each session's own instructions: 0.98.2 in 33, 0.98.3 in 3, 0.23.0 in 3, not read in 1 (the VS Code Local-agent row, where the script reads no version) |
| **Host / IDE** | Copilot agent runtime 1.0.100-1 (13 sessions) and 1.0.103-unstable (26), which does not say Copilot CLI or VS Code's harness; VS Code Local agent (1). Models: mostly Claude Sonnet, Claude Opus in 3; model versions not captured |
| **What misfired** | (1) No session loaded the `review` skill: not typed, not asked for, not started by the agent, in 39 sessions that changed files. (2) `Option A:` and `Option B:` appeared in 3 plans, none of them in the 9 sessions where the agent started the security pass (the maintainer: the developer asked for none), though carrier §2 counts a security-sensitive surface as a risk change that gets options. (3) The prompt reminder's security overlay reached 24 of the 40 sessions, and the `security-gate` skill loaded in 9. (4) Of the 28 plans with `Done when:` before code, 8 had it in the first 400 characters |
| **What fired** | `Done when:` before the first file change in 28 of 39 coding sessions (27 or 28 of the 35 on 0.98.x); each of the 29 plans got a developer reply before code, none marked "did not wait"; the agent ran tests in 34; the project's `security-gate` skill loaded in 9, each started by the agent |
| **What got ignored** | 11 sessions changed files with no `Done when:` line. 3 ran 0.23.0, which has none; whether the other 7 or 8 were the trivial changes §2 lets skip the plan, not captured (the per-session rows were not relayed) |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | one developer on the first consumer team ran B-416's observation prompt on their own machine; the maintainer relayed its totals and column tallies in chat, typed by hand |

**The card's other answers.** Reply to the plan, over 29 plans: go-ahead 8, changed scope 1, other 20; no reply was classed
as adding, removing or rewording a line or fixing an edge case. The developer's own answers: the `Done when:` lines said
the right thing in all sessions with a plan; where options appeared both were real choices; all pull requests carried the
lines.

**Routing.** Routed intent per session: feature 16, fix 6, none 18. None means no prompt in the session was routed to a
workflow: the reminder did not arrive, or no prompt matched one, or the session ran 0.23.0 (3) or the Local agent (1);
the tallies do not separate these. The reminder's security overlay reached 24 sessions and not the other 16, so at
least 2 sessions had the overlay with no routed intent. `route-prompt.ps1`'s plan gate and security overlay name the
file-list plan and the end-of-work security pass; neither names the options.

**How it was read.** B-416's card ran as one pasted prompt carrying a PowerShell script (not shipped; fingerprint
`dbdbdaacd282`, which the maintainer says the report showed). The script reads the machine's Copilot session journals and
VS Code chat session files for the one repository, since its branch first carried 0.98.0 or later, and prints counts only.
Sessions: scanned 79, in the window 65, in the repository 54, with work to report 43, newest 40 shown (39 changed files,
1 was a plan with no code); observation runs left out 0.

**Epistemic status.** One developer on one machine, relayed as hand-typed tallies: the per-session rows, their dates and the
window line were not captured, so no two columns can be crossed except the one pair the maintainer read off (options
against the security pass). Almost all of it describes 0.98.2. The script was
tested on three real sessions on the maintainer's machine before it went out, and its limits bear on every line above:
(a) it admits a session by its record's last write and starts the window at the update commit's date, so the three
0.23.0 sessions are most likely chats from before the update reached this checkout (the maintainer's reading; the dates
that would show it were not relayed); (b) "first 400 characters" is the script author's cutoff, checked on one real
plan; (c) "other" is 20 of 29 replies because the fixed class list does not fit them, and the reply text never leaves
the developer's machine, so what they were is unknown; (d) the script did not recognise its own session, which may
therefore be one of the 39; (e) the options gap has one open reading: §2 lets the agent say in one line that there is
no real alternative, which the script does not count; and the 24 is the reminder's own keyword match, which B-491 shows
matching inside other words, so it may overstate the sensitive work;
(f) the `review` reading has been seen positive only on Copilot CLI 1.0.98 journals (5 sessions on the maintainer's
machine), not on these runtime versions, though the `security-gate` count comes through the same record type; (g) the
Local-agent row is the first real session that reader has parsed, unchecked.

**Outcome:** no change to the tree. B-528 files the options gap (maintainer, in chat 2026-11-16). B-416 stays open for the two decisions it names on close, the auto-review sentence
and B-425, which are the maintainer's. The reopen conditions of WSD-111 (the security-pass wording) and WSD-114 (the
`security-gate` name) were checked against this report and are not met: no harm is reported, and nothing shows the pass
sent to a host built-in.

---

## Report #15 — a team's own pull-request reviewer, and chats asked to address its comments

| | |
|---|---|
| **Date received** | 2026-11-19 |
| **Stack / repo shape** | not captured |
| **Framework installed** | yes; version not captured |
| **Host / IDE** | GitHub Copilot; CLI or VS Code not captured. The pull requests are on Bitbucket |
| **What misfired** | The team's reviewer comments are sometimes too many and sometimes wrong, and the framework has nothing for the chat that is asked to address them: no router intent (run 2026-11-19 on the `dist/dotnet` router: "Address the review comments on my pull request." gets no rails, "Fix the review comments on my PR" the bug-fix rails, "Please review the comments on my PR and address them" the quality-gate rails) and no installed Markdown file that mentions review comments |
| **What fired** | not captured |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer, in chat, describing the first consumer team's practice |

**What the team does.** It runs its own pull-request reviewer in CI: the team's own agents, with every Markdown file in
the repository as context, the framework's installed files among them. The findings exist only as pull-request comments.
A developer typically starts a new Copilot chat and asks it to address the comments, and Copilot reads them through a
command-line tool that queries Bitbucket.

**The example of a wrong comment** (the maintainer, in chat, the same day): the reviewer decides something needs more testing,
or that some edge case must be captured, and following it makes the solution over-complex and unsupportable.

**Epistemic status.** A description relayed in chat, not an observation card. Not captured: how often, the tool's name
and output, whether an agent ever applied a wrong comment, whether people comment on the same pull requests. Developers
sometimes reply to, or leave unresolved, comments they disagree with (the maintainer, in chat, the same day); how often is not captured. It says the comments are sometimes wrong; it does not say a wrong one was applied. Corrected 2026-11-23 (the maintainer, in chat): the reviewer has access to the whole codebase and, as the maintainer guesses, decides itself which files to look at, so "every Markdown file in the repository as context" above is what it can read, not what it is known to read. The reviewer runs on Copilot (the maintainer, in chat, the same day); which Copilot surface and model, and the prompt it is given, not captured.

**Outcome:** no change to the tree. B-537 files the workflow, with a measurement before anything ships
(`.claude/plans/2026-11-19-b537-address-review-comments.md`). Two things the framework's records did not know: its
installed Markdown has a second reader, and `docs/ci-integration.md` describes pull-request review as local only.

---

## Report #16 — .NET upgrade, a host that built and passed its unit tests and did not start

| | |
|---|---|
| **Date received** | 2026-11-20 (the reporter: "yesterday's report") |
| **Stack / repo shape** | .NET with a web UI; an upgrade of .NET; versions and the UI stack not captured |
| **Framework installed** | not captured |
| **Host / IDE** | VS Code; the agent and model not captured |
| **What misfired** | After an AI-assisted .NET upgrade one host process did not start, with a "multiple constructors" error (the reporter's words), and the UI then did not load. The unit tests passed. The reporter: "completely missed by the AI" |
| **What fired** | not captured |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer, in chat, relaying a consumer report |

**What the tree says** (read by the filing session, 2026-11-20, `dist/dotnet`). The framework is silent on this class:
the upgrade procedure in the `dependency-audit` skill ends on "Run the evidenced build and test commands"; the
verification categories (build, test, format, lint, migration/deploy, data-validation) have none for starting the
application; and Test leanness #12, the `add-tests` skill and `/test` tell the agent not to test that dependency
injection resolves, which does not separate the container library from the application's own wiring.

**Epistemic status.** Two chat messages, not an observation card. Not captured: whether the framework's upgrade procedure
was used, whether the agent ran the build and tests itself or presented the work as complete, whether the host failed on
the developer's machine or only after deployment, and the error text. That the error is a dependency-injection activation
failure is the filing session's reading, not the reporter's statement. The maintainer said in the same chat that there
are "many such reports" of UI defects shipping while unit tests were green; none other is recorded here.

**Outcome:** no change to the tree. B-539 files the gap, with a measurement before anything ships. WSD-102's reopen
trigger (work presented as done on a red build) is not met on what was reported: the build and unit tests were green.

---

## Report #17 — .NET, too many classes from SOLID applied mechanically, and test utilities in production code

| | |
|---|---|
| **Date received** | 2026-11-20 |
| **Stack / repo shape** | .NET; repo shape not captured |
| **Framework installed** | not captured |
| **Host / IDE** | not captured; the model not captured |
| **What misfired** | Two things, in the reporter's words as relayed. (1) "strict SOLID is creating too many classes": "i am not convinced about applying solid mechanically, because there is a cost to bloated code". (2) "it's adding utilities for unit tests in regular code that it shouldn't -- going over the top with unit tests"; the maintainer's example of such a utility: "like a csv reader" |
| **What fired** | not captured |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer, in chat, relaying consumer feedback |

**The reporter's proposed goal** (relayed verbatim): "follow solid principles but with the aim of the simplest
maintaable solution, introducing abstractions, reuse and additional tests where they provide clear value relative to the
complexity, risk and likely evolution of the code".

**What the tree says** (read by the filing session, 2026-11-20, `src/stacks/dotnet` and `dist/dotnet` at 0.98.6). On
classes: the SOLID section is three lines and asks for no interface without project evidence; two lines create classes
by rule: Leanness #1 ("otherwise it gets its own class … even with one consumer"; WSD-104, from report #8) and SOLID #1
("more than ~5 injected collaborators, or a name needing "And"/"Manager", means split"), which the `solid-check`
reviewer repeats as a `medium` finding. On tests: Test leanness #12 to #15 and the Feature and Test rails ask for "the
smallest useful tests" and "the principal behavior plus consequential risks only"; no shipped line says that code only
tests use belongs in the test project.

**Epistemic status.** Two chat messages and four answers, not an observation card. The maintainer, asked: which kind of
class (one-method or pass-through services, single-implementation interfaces, split-out validators or mappers), "not
sure"; whether the agent wrote them or `/review` asked for them, "agent but hard to say where"; the stack, ".net for
sure". Not captured: a diff or transcript, the installed version, whether the repository's own conventions call for the
classes, whether the CSV reader was written for the tests or for the feature, and how many tests is too many. That
Leanness #1 or SOLID #1 is the cause is the filing session's reading, not the reporter's statement.

**Outcome:** no change to the tree. B-543 and B-544 file the two complaints, with a measurement before anything ships
(WSD-139). WSD-104's reopen trigger is a field report of one-method or pass-through services created under its rule:
this report says too many classes and cannot say which kind, so the trigger is **approached, not met**; B-543's
measurement counts that kind.

---

## Report #18 — `/adopt`, setup questions a developer could not answer

| | |
|---|---|
| **Date received** | 2026-11-23 |
| **Stack / repo shape** | not captured; a repository being adopted through `/adopt` |
| **Framework installed** | not captured |
| **Host / IDE** | not captured; the model not captured |
| **What misfired** | Relayed by the maintainer, in the maintainer's words, not the developer's: the team's developers are asked questions without enough context, this time in /adopt. The one question described (commit `1be24391` and its CHANGELOG entry): a hazard-confirmation question titled with a code name, in the hazard table's own terms (Existing row) and the agent's own labels and offering a, b and c, which a developer could not answer. The developer's own words are not captured |
| **What fired** | `/adopt`'s embedded `/bootstrap`, Phase 3d-bis hazard confirmation (inferred: "Existing row" and the answers a, b and c were that step's form) |
| **What got ignored** | carrier §2's stand-alone question bullet, added for report #11 (inferred) |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer, in chat, relaying the team's feedback |

**Epistemic status.** One question, quoted in part; the run's other questions, the stack, the host, the model and the
installed version are not captured, nor whether the developer had seen the agent's scan before the question. B-546's
entry read it as a repeat of #11 (the same complaint, another workflow).

**Outcome:** done 2026-11-23 and 2026-11-24, unmeasured on a live host. `1be24391` made the `/bootstrap` 3d-bis and
`/rebootstrap` 3c questions stand alone with their answers in words. B-546 did the same for the end-of-run list of
`/adopt` and `/bootstrap` (every unconfirmed risky area in one entry the cap never cuts), `/adopt`'s Phase 1 and Phase 5
questions and the escape when there is no question box. A capture of real question-tool calls runs with B-530 after
2026-12-01; B-547 files the questions unattended `/adopt` defers to a list with no item for them.

---

## Report #19 — after `/adopt`, adopted instructions gave the agent a wrong picture of a multi-repository deployment flow

| | |
|---|---|
| **Date received** | 2026-11-25 |
| **Stack / repo shape** | one repository in a multi-repository deployment pipeline, holding a web UI client and a service; the installed stack not captured |
| **Framework installed** | not captured; the text the report cites (`/adopt` Phase 7, `/bootstrap` 3d-ter, Rule 11, `/docs-sync` step 4, the 16 KB budget) matches 0.99.0 |
| **Host / IDE** | Copilot (the surface not captured); the model not captured |
| **What misfired** | The developer wrote a document describing the multi-repository deployment process the repository belongs to; with it pasted into each session, Copilot behaved much better than without it. An analysis session (an Opus model), asked why given the framework was installed, reported: statements adopted from the repository's previous Copilot instructions stated an integration's direction backwards (which side calls which) and a server's environment role wrongly, and sat in `AGENTS.md`, `FRAMEWORK-CONTEXT.md` and two of the team's own documents; `/docs-sync` never flagged the direction; the outputs other repositories parse were recorded nowhere |
| **What fired** | `/adopt` (the Phase 4 merge and Phase 7's embedded `/bootstrap`); `/docs-sync` |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | `AGENTS.md` about 46 KB after adoption, loaded on every turn, against a 16 KB budget |
| **Reporter** | the maintainer, in chat, relaying the developer's workaround and the analysis session's report |

**The maintainer's ruling at intake.** The analysis's findings are findings to check; its suggested fixes are context only.
Nothing that points to the reporter's systems or design is recorded: every finding is restated in generic terms, and
the developer's document is not kept.

**What the tree says** (read by the filing session, 2026-11-25, `src/` and `dist/*` at 0.99.0; all three stacks ship
the same lines). Six findings: (1) adoption carries old statements forward unchecked: holds; Phase 4 checks no merged
fact against code, and Phase 7 and 3d-ter skip the sections it filled; Rule 11 reads narrower than quoted (a record
outranks "what you infer from names"), with the same effect, since its code-wins sentence covers only the warehouse
map. (2) No home for knowledge that spans repositories: holds; a wiki scope may already be an area label, the gap is
the missing consumer and owner fields, the four-type check and nobody being asked. (3) No current-behaviour baseline for
migration work: holds; characterization tests are a partial counterpart. (4) No slot for runtime facts: holds. (5) The
size budget is not enforced at adoption: holds; the check only notes. (6) Drift checks cannot catch a reversed
integration: holds in part; step 4 reads outbound wiring only, and the missed case is the reporter's single run.

**Epistemic status.** The six findings are the analysis session's, re-read against the tree by the filing session; the
field facts (the reversed statement, the 46 KB file, `/docs-sync` silent) are the reporter's and not reproduced. The
report shows a wrong picture loaded on every turn and a better outcome with the developer's document; it does not show
a wrong change built on the wrong picture. Not captured: the installed version and stack, the model, which two team
documents hold the copies, and whether one of them is the archive under `docs/pre-adoption/`.

**Outcome:** no change to the tree. B-555 to B-559 file the findings, each measured or checked on a fixture before it
ships (WSD-139, WSD-141). WSD-122's reopen trigger (a Rule 11 sentence that misleads at real-repository length) is
**approached, not met**: the report infers the steer from the rule's text, and no transcript shows an agent citing it.
WSD-107's (a result built on a premise the project's records name as false) is not met: here the record itself is false.

---

## Report #20 — options put to developers without the reasoning and findings behind them

| | |
|---|---|
| **Date received** | 2026-12-01 |
| **Stack / repo shape** | not captured |
| **Framework installed** | not captured |
| **Host / IDE** | not captured; the model not captured |
| **What misfired** | Relayed by the maintainer, in the maintainer's words, not the developers': "When we are giving options to the developers, we are not including our reasoning and findings. That means the developer can't make a proper decision and has to stop and ask more questions." No example, workflow or count is captured |
| **What fired** | not captured; the framework puts options to a developer in the plan's design choices and go-ahead question, in the questions before work starts and in the set-up questions |
| **What got ignored** | not captured; carrier §2's stand-alone question bullet (added for report #11) asks for what was found and what each answer changes (inferred to apply) |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer, in chat, relaying feedback from the field |

**The maintainer's direction at intake.** "Context needs to be executive in comm style and provide an option for more
of an explanation."

**Epistemic status.** A summary with no instance behind it in the record: which options, in which workflow, on which
host and version, and whether the agent's reasoning was written and cut by the host's question dialog or never written,
are all not captured. Third report of this family after #11 and #18.

**Outcome:** no change to the tree; filed as B-578, to design and measure before any text ships. Decisions indexed on
the subject, read at intake: WSD-134's reopen trigger (developers report the dialog hiding the plan, or plans approved
unread) and WSD-136's (reviews running on changes that did not need one) are **not met** by this report as worded.

---

## Report #21 — an updated repository still asks for an interface per injected service

| | |
|---|---|
| **Date received** | 2026-12-04 |
| **Stack / repo shape** | .NET (the line is the .NET defaults' wording); repository shape not captured |
| **Framework installed** | first installed "25 or something", updated through several releases, last from 0.95.0 to 1.0.0 |
| **Host / IDE** | not captured; the model not captured |
| **What misfired** | Seen by the maintainer in a repository after the update: `AGENTS.md > Conventions`, under `### Dependency Injection`, still held "every injected service is depended on through an interface (SOLID mandatory)", word for word the line the old `docs/defaults.md` carried (maintainer, in chat: "Word for word") |
| **What fired** | not captured; the update ran and left the line, as no update reads `Conventions` |
| **What got ignored** | not captured; today's rule (Leanness #2) asks for a seam only where project evidence needs one, so the old line contradicts it |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer, in chat, from a repository they looked at |

**Cause, read 2026-12-04.** An earlier `/bootstrap` copied its release's greenfield defaults into `Conventions`; the
update's clean-up (WSD-149) removes only text a release shipped in the instruction file, so a copied rule was never
read. The other old starter text and files an update left were surveyed the same day.

**Outcome:** fixed as B-595 (WSD-161). Decisions indexed on the subject, read at intake: WSD-149's **Reopen** trigger
("an update that left an old rule the team expected gone") is **met**; WSD-104's (one-method or pass-through services) is
not. B-543's question (old rule text keeping single-implementation interfaces alive) gains a second carrier.

---

## Report #22 — with planning and coding fast, testing is where the team's time now goes

| | |
|---|---|
| **Date received** | 2026-12-05 |
| **Stack / repo shape** | .NET back ends, some with no front end, and an Angular front end with its own Playwright suite (maintainer, in chat 2026-12-05); repository shape not captured |
| **Framework installed** | not captured; the team was due to update in early December (B-540) |
| **Host / IDE** | GitHub Copilot, command line and VS Code, mainly Sonnet (as recorded for this team under B-543); not restated in this report |
| **What misfired** | "planning, analysis and dev seem to be done at super speed. however, we now have a pinch on the testing"; asked where the hours go: "both checking each change and release regression" |
| **What fired** | not captured |
| **What got ignored** | not captured; whether developers pick the plan's review offer since it shipped in 0.99.0 is not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer, in chat, relaying the team's situation in the maintainer's words, not the developers' |

**The maintainer's direction at intake (in chat 2026-12-06).** "We should be aligning to the guidance" (Anthropic's and
OpenAI's published pages, read that day); "we should enable the review by default"; "We should also enable screenshots
although I'm sure that already happens we can confirm it"; "Let's design the final picture and file it."

**Epistemic status.** A throughput complaint with no count: hours per change, hours per release, what regression caught
and at which layer, the suite's run time and flake rate, and whether the database tests use a real engine are all not
captured. No defect that reached a tester or production is named. Questions to put to the team: where the last release's
regression hours went; who approves a change's completion lines and whether a tester sees them before code; the suite's
run time, flake rate and who owns a red run; which code host and pull-request reviewer, and whether that reviewer can be
pointed at a policy file; whether their Copilot has a browser tool; what their Development settings connect to; whether each service can start
on a developer's machine and what it needs behind it (a database, a document store, a feed), and whether any test owns
such a store and resets it.

**Follow-up answers from the maintainer (in chat 2026-12-26).** (1) Automated PR review (`B-601`): current consumers already have their own process, so `B-601` is closed until a team needs a framework-seeded policy. (2) Service dependencies & environments (`B-602`, `B-599`): current consumers use both MongoDB and SQL Server, communicate orchestration messages via ActiveMQ on Windows and ActiveMQ Artemis on OpenShift, are actively containerising Windows apps onto OpenShift, and test both locally and in shared Dev environments (`B-602` framed as a technology-agnostic guided meta-workflow for a developer to populate per repo; `B-599` keeps strict loopback/self-started checks across DBs and brokers). (3) PR template (`B-600`): `## Design rationale` and `## Boy Scout` dropped in `1.1.1` (Unreleased). Indexed decisions re-checked (`WSD-131`, `WSD-134`, `WSD-136`, `WSD-137`, `WSD-143`, `WSD-146`, `WSD-150`, `WSD-159`, `WSD-162`, `WSD-163`): no **Reopen** trigger met.

**Outcome:** filed as B-597 to B-601 under WSD-162 and WSD-163 (`B-601` closed 2026-12-26). Decisions indexed on the subject, read at intake:
WSD-131's **Reopen** trigger (reviews a team did not ask for, or the offer line going unanswered) is **not met**, and it is
reversed at the maintainer's word; WSD-134's (the dialog hiding the plan, plans approved unread), WSD-136's (reviews on
changes that did not need one), WSD-137's (the pause as a stall, a review skipped after a gate verdict), WSD-143's,
WSD-146's (a suite handed back red, a covered journey broken), WSD-150's (a Copilot run with the row alone running a
browser check in 2 of 6 or fewer; B-597 takes that reading) and WSD-159's are not met. B-575's reopen line (a visual defect
reaching review, screenshot assertions in use, an agent updating snapshots) is not met; its "no visual look" half is
reversed by WSD-163 and its no-baseline half stands. B-417's (a field report on a completion line and its test) is met in
its first arm as worded; B-600 takes the evidence to the pull request and the plan clause B-417 measured stays unshipped.

---

## Report #23 — Bitbucket PR written with the framework gave no functional intent

| | |
|---|---|
| **Date received** | 2026-12-16 |
| **Stack / repo shape** | not captured |
| **Framework installed** | yes — exact version not captured |
| **Model / host** | Bitbucket; `mai 2 or sonnet` (exact host surface not captured) |
| **What misfired** | A pull request opened on Bitbucket had no functional intent, so its reviewer could not tell why the change was made. |
| **What fired** | not captured |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer |

**Outcome:** filed as `B-604` under `WSD-164` (`v1.0.3` for Claude Code; Copilot verification remains open under `WSD-147`; maintainer confirmed 2026-12-26 that commit-body `Intent:` pre-fill is sufficient on Bitbucket with no separate Bitbucket template needed, `WSD-164` Reopen trigger not met).

---

## Report #24 — Angular, `effect()` and pipes misused after `/bootstrap` canonized observed debt

| | |
|---|---|
| **Date received** | 2026-12-17 |
| **Stack / repo shape** | Angular (exact repo shape not captured) |
| **Framework installed** | yes — exact version not captured |
| **Model / host** | Copilot (exact model and surface not captured) |
| **What misfired** | Pull requests used `effect()` and pipes wherever they worked, without regard to what each is for; `/bootstrap` recorded observed patterns as `Conventions` and kept debt-rated patterns out only of project skills. |
| **What fired** | not captured |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | the maintainer |

**Outcome:** fixed in `v1.0.4` (`bootstrap.md` / `rebootstrap.md` / `defaults.md`) and `.NET` parity closed as `B-606`.

---

## Report #25 — .NET + MAI 2: inline Boy Scout churn, multi-feature design debt cuts, and low-value unit tests

| | |
|---|---|
| **Date received** | 2026-12-23 |
| **Stack / repo shape** | .NET (exact repo shape not captured) |
| **Framework installed** | yes — exact version not captured |
| **Model / host** | MAI 2 (exact host surface not captured) |
| **What misfired** | Three complaints in one developer report: (1) inline Boy Scout edits polluted functional PRs; (2) multi-feature `/design` should weigh overall architecture and strategic tech-debt cuts; (3) low-value unit tests were added alongside features. |
| **What fired** | not captured |
| **What got ignored** | not captured |
| **Hook noise** | not captured |
| **Token pain** | not captured |
| **Reporter** | a developer on a receiving team (exact role not captured) |

**Outcome:** filed as `B-608` and `B-609`, and un-held `B-544`; fixes shipped on `master` (unreleased `1.1.0`), open for `WSD-147` Copilot / MAI 2 field counts.

---

## Intake gaps (a finding in its own right)

Reports arrive as a sentence or two about one defect, and most table fields go uncaptured.

1. **"We only hear about defects" — CLARIFIED by maintainer, 2026-08-26. Deliberate selection, not
   sentiment evidence.** The maintainer acted on feedback that exposed something actionable and did
   not record the positive feedback that was also received. The negative distribution here is
   therefore an intake rule, not evidence that overall experience is negative. Nor can the
   unrecorded positive feedback support a value claim: its count, context, and denominator are
   unknown. Keep this ledger **deliberately improvement-only**; do not add testimonial fields to it.
   Capture benefit, harm, mixed effects, and no detectable difference symmetrically through
   `meta/field-study-kit.md` and record executed results in `meta/field-study-results.md`.
   `what fired` / `what got ignored` stay — they are diagnostic, not testimonial: report #1's cause
   was *the framework spoke and was ignored*, reports #2 and #4's was *the framework was silent*, and
   those demand opposite fixes.
2. **Arrival dates are not recorded at intake.** Report #1's is unrecoverable. Reports #3 and #4
   have them — treat that as the standard.
3. **Report #5 is the first workflow/mechanism report; the previous four were coverage defects.**
   Reports #2–#4 were silence in a stack/domain area and #1 was guidance overridden by a
   parenthetical. Report #5 instead concerns sampling, state preservation, document ownership, and
   routing. Do not generalise the earlier four-of-four pattern now that the intake population has
   changed; keep coverage and workflow failures as separate cuts of the improvement ledger.

4. **Report #12 is the first report of a defect whose fix had already shipped, and the one field that decides
   whether the fix reached the team, the installed version, was not captured.** Three weeks after v0.94.0 retired the
   prompt files, the same VS Code offer arrived from the field in one line. Ask for the `.claude/framework-version.json`
   stamp with every report: one line for the reporter, and "already fixed, please update" becomes an answer instead of a
   guess.

Capture the table fields **at intake**, before the defect is diagnosed — by then attention has moved
to the fix and the context is lost.
