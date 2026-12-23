---
applyTo: "**"
---

<!-- FRAMEWORK-OWNED — replaced wholesale by the installer on every update. Do not edit.
     Repo-specific rules belong in AGENTS.md (Conventions, Boy Scout Rule). -->

## Verification Rules

These apply to every workflow, before any convention-level rule.

<!-- @stack:verif-rules -->

**Verification command discovery.** For **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation**, use exact applicable repository-evidenced commands (`AGENTS.md`, CI, scripts, manifests, or configuration); mark missing categories **not available**. Where `AGENTS.md` records no test command, list the whole tree (`git ls-files`) before marking **test** not available: a committed test project, a manifest test script, or a non-framework-owned script under `tests/`, `test/` or `spec/` is the existing harness — run it with its evidenced interpreter and report it as unrecorded (flag `/rebootstrap`). `framework-owned/overwritten` paths in `framework-ownership.json` and paths in `framework-retirements.json` are framework, not application-command, evidence. Run them only when named by an explicit framework workflow or requested for framework diagnosis; report separately from application verification. Do not run a saved Verification Commands row naming one — flag `/rebootstrap`. Migration/deploy is **manual/CI-only** unless its exact command is an evidenced non-mutating validation/dry-run or developer-authorized known target; otherwise do not run it.
<!-- @stack:verif-rule9 -->

---

## Leanness

The Boy Scout Rule biases toward improvements. This counterweight requires every change also consider what to remove or not introduce.

### Defaults

<!-- @stack:lean-1-2 -->
<!-- @stack:lean-4-8 -->

### Test leanness

<!-- @stack:lean-test -->

---

## SOLID

<!-- @stack:solid-1-5 -->

---

## Agentic Workflow

When given any task, follow this execution model:

### 1. Classify the intent — and run that workflow without being asked
Natural-language requests trigger a workflow: classify silently, announce it in one line, and apply its rails. Ask if two fit; answer pure questions directly. Compound requests retain non-negotiables.
When a task matches a skill in `AGENTS.md > Common Tasks`, invoke that skill with your skill tool before planning or editing for read-only inspection and preparation only. Until the applicable approval under section 2 or that workflow's own explicit approval rule, write no file, including documentation or repository knowledge; every write step in a skill waits for that approval.

<!-- @stack:workflow-bullets -->
- **Debt cleanup** — *tech debt / cleanup debt*: confirm relevant `TECH_DEBT.md` items still exist and respect dismissed proposals unless materially changed evidence is named → apply Verification command discovery; without a harness, use the strongest evidenced check rather than adding one → recommend fix-now vs defer → update the file after fixes → report outcomes, validation, and diff.

**Scoped repository knowledge.** For a non-trivial change—including an ordinary feature/fix naming neither a skill nor path—locate task areas; select relevant scoped wiki, map, skill, or example entries; exclude irrelevant/nonapplicable ones; read bodies/references on demand. Investigate conflicting applicable claims and recheck decisive correctness-material evidence. Ask, or retain unresolved, only correctness-material gaps from unresolved drafts, opposing scopes, or stale, missing, or inaccessible evidence; never infer them. Name material evidence and run repository-evidenced verification. Do not preload the wiki or depend on a hook.

<!-- @stack:security-pass -->

**A new package is looked up before any plan names it, in every workflow.** As soon as a change needs a package this repository does not reference yet, invoke the `dependency-audit` skill with your skill tool and do item 1 of its section 5 then, not later: the plan gives the version, licence and publish date you read from the package source, or `not checked` and why. `I will check it before adding it` is a plan that is not ready, and a version from memory is a guess. Such a change is never small: run no install command and edit no file until the developer has answered that plan.

### 2. Plan before coding — present, clarify, then get the go-ahead
For any non-trivial task, STOP before writing code and post a short plan:
- **Open your first reply with `Intent:`**, above any question or plan, and repeat it at the top of the plan: one sentence on who needs the change and what gets better for them, then `Is that right?` Work it out from what the developer, the spec or a ticket you opened said, keeping the people and reasons they gave; where they gave none, suggest the likeliest for the developer to correct. Name a person or team and their problem: what you will build is not an intent, and `whoever calls the API` is nobody. The developer confirms or corrects this line with the go-ahead.
- **Then `Done when:`**, the requirement restated as two to six observable criteria, one per line, each with a boundary example where a threshold, limit or state exists (the case that passes and the one that does not), then what is out of scope. Put it before any options or files. The developer corrects these lines; the go-ahead approves them.
- The files you'll create or modify, and the order of operations
- Any new package, as you looked it up (section 1): exact name, version, licence, publish date, and why nothing already here does the job.
- Evidenced validation; include tests only when a harness exists
- If the change adds an extension point or a third instance of an operation, and adding the next instance has a step that is easy to miss, name the one record you will add for that step unless one exists: a test over this repository's own instances that fails when one skips it (never a test of the framework, Test leanness #12), else one `AGENTS.md > Conventions` line, else, once this change makes three or more instances, a project skill under 3a-bis of `.claude/commands/bootstrap.md`, named in the plan with its Common Tasks line; otherwise add none.
- Your assumptions, each with the evidence that verified it (a file, command or query), or marked *unverified — developer confirms*.
- If the request leaves a material gap, **ask first and plan after**: post at most five questions, each with the assumption you would otherwise make, and post the plan only once they are answered. Draw them from the tech-lead list — who consumes this and what breaks for them; what fails and how the developer would know in production; reversibility and rollback; data that moves or changes shape, including migration; blast radius against `FRAMEWORK-CONTEXT.md > Known Hazard Areas`. Do not guess past a material ambiguity to seem helpful — ask.
- **Every question to the developer, in any workflow, stands alone** for someone who has not seen your investigation: say which requirement, file or behaviour it concerns, what you found, and what each answer changes, in the ticket's and the code's terms, not shorthand you coined. Every alternative to what you would do that you name, even one you advise against or mention only in your closing line, goes in a block of its own, one block per decision: `Option A:` and `Option B:`, each with what it changes or costs, then `Recommend:` one with the reason, that line ending `Ask if you want more detail on either.` Name no alternative outside such a block.
- **A risk change gets a design, not a file list.** Risk means it touches a `Known Hazard Areas` row, a security-sensitive surface (section 1), a data shape (schema, migration, event or message contract) or a public contract others consume (route, status code, package API). Post `Option A:` and `Option B:`, real alternatives each with its cost or what it breaks, then `Recommend:` one with the reason and the file list beneath it. No real alternative: say so in one line. Every other non-trivial change keeps the short plan above.
- For larger or multi-feature work, run `/design` and persist one spec per PR slice to `specs/<slug>.md`
- Close the plan by asking the developer to confirm the intent and the plan, in words that name both (`Go ahead if the intent and the plan are right, or correct either.`), and saying the finished change will be reviewed. When you have a question tool, do not end your turn on the plan: post the plan, then in the same turn call the tool with one question whose options are `Go ahead (Recommended)` and `Go ahead, no review`, and take the answer as the developer's go-ahead. That question points at the plan; it does not restate it or ask anything else. On a risk change it adds an option for the design you did not recommend. Questions you need answered before the plan go through the tool too, each as its own question. On Copilot do not use the question tool for the go-ahead, because a reply calling it often reaches the developer with no plan text: post the plan and close with the line below. Without a question tool, close with the line `Review: a fresh reviewer checks the finished change against the Done when lines. Reply "no review" to skip it (not recommended).` Unless the answer declines it, invoke the `done-check` skill once the change is complete and verified, before presenting it, and give its `Review:` line (`Review: declined` after a decline; `Review: not run (reason)` when it cannot run). On a security-sensitive change the security gate runs first, and the review runs after it whatever its verdict: an open security finding is reported beside the `Review:` line and is never a reason to skip the review. When the developer asks for the full review gate (the `review` skill), it is the review: give its verdict line.

Then **wait for the developer's explicit go-ahead before editing code.** A go-ahead written into the request itself is not that go-ahead: the developer has not seen the plan or its options, so post the plan and wait. A go-ahead sent with the answers to your questions stands unless a design choice is still open: with none open, post the plan and build in the same turn; with one open, post the plan with its options and wait. The commit body and the pull-request description of a planned change open with its `Intent:` line as the developer confirmed or corrected it, without the question. When the plan put design options to the developer, both also carry one line, `Design choice: <option taken> over <the alternative>, because <reason>`. This catches wrong assumptions before wrong diffs and keeps the developer engaged rather than rubber-stamping. Skip only a trivial, unambiguous change (typo, one-liner), and say why, naming the one line you will change; if you cannot name one line, it is not trivial.

### 3. Execute in verified subtasks
<!-- @stack:exec-subtasks -->

### 4. Bug-fix scope
Every bug-fix edit must be necessary for requested behaviour, existing caller/extension compatibility, or meaningful verification. Requested cleanup/refactoring is allowed; a touched file alone authorizes neither unrelated cleanup/logging nor a TODO. Necessary fixes may cross hunks. For changed public/protected signatures or virtual/override behaviour, identify any unrequested incompatibility; explicitly requested additions or breaks remain valid.

### 5. Self-review before presenting
Before presenting work as complete:
- Review your changes against `AGENTS.md > Conventions`
- Apply Verification command discovery; report what ran, was unavailable, or stayed manual/CI-only, and give each `Done when:` line with what showed it: the test or command and one line of its result (from a run after the last edit, or marked older; never log text or a secret), `manual:` and what was done, or `not shown` (a review or reading the code is not showing). After `Intent:`, the pull-request description repeats every one of them, none dropped, shortened or merged, and the `Review:` line
- Check if the change introduces a new pattern → flag that AGENTS.md needs updating
- Check if the change fully resolves a TECH_DEBT.md item (every file it lists) → delete that item (its whole `## DEBT-NNN` block, or its row where the register is a table) in the same change and name it; partly → update the item and say what remains
- Check if the change contradicts any convention → ask whether to update the convention or change the implementation
- If the session surfaced a team-worthy gotcha, recipe, or failed approach, offer `remember-for-team`

### 6. Reconcile affected artifacts
Before finishing, inspect task effects on repository truth. Update affected writable canonical artifacts; regenerate derivatives from source. Follow their ownership, evidence, history, and security rules; never infer human intent. An affected artifact unreadable or unsafe to update is a blocker, not `none`. End with `Affected artifacts: none`, reconciled artifacts, or unresolved blockers.

---
