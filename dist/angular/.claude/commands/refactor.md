---
description: "Behavior-preserving refactor workflow: derive applicable verification from repository evidence, establish a green baseline, add characterization coverage where a harness exists, refactor incrementally, and report net LOC delta."
argument-hint: "[target code and goal]"
---

Refactor code in this repository without changing behavior. Derive applicable technologies and validation from repository evidence; do not infer Angular from this framework distribution. Every decision must comply with the conventions in AGENTS.md.

## Input
$ARGUMENTS

## Execution

### Step 1 — Verify starting state
If a `specs/<slug>.md` slice exists for this refactor, treat its Scope, Current behaviour to keep, and Tasks checklist as the contract and check off `- [ ]` → `- [x]` as each lands.
Derive the applicable baseline **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands from `AGENTS.md`, committed CI, scripts, manifests, and configuration. Run only supported commands before changing anything; an Angular profile establishes only profile applicability, so use any command, target, runner, browser, project, configuration, or flags only when that exact full form is explicitly recorded in the evidence. Record every unavailable category as **not available**. Add baseline tests first only when the repository has an applicable harness (see Step 2).

### Step 2 — Baseline / characterization tests (if needed)
If the repository has an applicable test harness and the code you're refactoring has no coverage,
pin its **current** behavior first — use the `add-tests` skill's **Characterization mode**. If no
harness or test command is evidenced, report tests as **not available** and identify the strongest
existing validation you will use instead; do not introduce a foreign test stack just to refactor:
- Generate the spec skeleton, run it once to capture the actual outputs, and assert those (never invent expected values); label them characterization, not correctness.
- Run them — they must pass against the current code. They are the safety net for the refactor.
- **Auth / security / money code: HALT and ask the developer to confirm the captured behavior is correct before trusting it** — a characterization spec can otherwise lock in an insecure or wrong behavior as "approved."

### Step 3 — Refactor
- Stay within the blast radius — only change what's needed
- Make changes incrementally, not all at once
- After each meaningful change, run only evidence-supported **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands for the changed area; record each unavailable category as **not available**.
- If tests fail, the refactor introduced a behavior change — fix it or revert

### Step 4 — Boy Scout
Apply Boy Scout Rule (AGENTS.md > Boy Scout Rule) to every file you touched.

### Step 5 — Verify final state
Derive exact **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands from `AGENTS.md`, committed CI, scripts, manifests, and configuration. Run only commands supported by that evidence for the changed area; record each unavailable category as **not available**. All applicable commands must pass. No behavior should have changed.

### Step 6 — Wrap up
@.claude/workflow.md
(If your host did not expand the line above, read `.claude/workflow.md` and apply it here.)

### Step 7 — Present
Before/after summary: what was refactored and why, what AGENTS.md patterns were applied, **net LOC delta**, test results or strongest evidenced validation confirming no behavior change (including why tests are **not available**), and any TECH_DEBT.md items resolved. Per the framework rules (`.github/instructions/framework-rules.instructions.md` › Leanness), a refactor that grows the codebase needs an explicit reason in the summary.
