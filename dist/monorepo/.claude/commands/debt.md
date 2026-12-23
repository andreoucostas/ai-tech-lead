---
description: "Tech-debt workflow: match TECH_DEBT.md entries for an area, confirm each still exists in code, fix or defer with rationale, update the register. Invoke for debt-cleanup requests."
argument-hint: "[area or DEBT-ID]"
---

Find and fix tech debt in a specific area of this repository. Derive applicable technologies and validation from repository evidence; do not infer .NET or Angular from this framework distribution. Read TECH_DEBT.md before starting (AGENTS.md is already loaded).

## Input
$ARGUMENTS

If no area specified, show a summary of TECH_DEBT.md grouped by area and ask which to tackle.

If TECH_DEBT.md is empty or contains only the template placeholder, run a fresh scan of the specified area (or the most actively changed area if none specified) and populate the register before proceeding.

## Execution

### Step 1 — Assess
- If a `specs/<slug>.md` slice exists for this debt cut, treat its Scope, Current behaviour to keep, and Tasks checklist as the contract and check off `- [ ]` → `- [x]` as each lands.
- Read TECH_DEBT.md, including `## Dismissed proposals`, and find all active items in the specified area. Dismissed rows are decision memory, not active debt.
- Read the affected files to confirm the debt still exists (it may have been fixed already)
- For each active item, recommend: **fix now** (in this dedicated debt PR), **defer** (needs dedicated effort), or **Dismiss as not debt** (a false-positive claim). The last choice requires developer confirmation plus the evidence reviewed and a reason; never equate defer/decline-for-now with dismissal.
- Present the assessment before proceeding

### Step 2 — Fix
For each item marked "fix now":
- Derive applicable test and other validation commands from repository evidence: AGENTS.md, committed CI, scripts, manifests, and configuration. If a test harness exists, establish its green baseline; otherwise report tests as **not available** and identify the strongest evidenced validation. Do not introduce a foreign harness solely for debt cleanup.
- Apply the fix
- Derive exact applicable **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands for the touched area from `AGENTS.md`, committed CI, scripts, manifests, and configuration; run them after each fix and report every unsupported category as **not available**
- If an applicable test harness exists but the affected code lacks coverage, add characterization coverage only when it is proportionate to the debt item.

### Step 3 — Update the register
- Remove resolved items from TECH_DEBT.md and add new ones in the register's own format. Items are `## DEBT-NNN` blocks, as in the template at the top of TECH_DEBT.md: delete a resolved item's whole block. A register that keeps its items as table rows instead (an older format, with IDs such as `TD-01`) stays a table: delete the item's row, and add an item as a row in its columns with the next unused ID of its scheme. Convert it to blocks only if the developer asks.
- For an item the developer confirms is not debt, remove its active item and append a row under `## Dismissed proposals` (add that section at the end of the register if it has none) with stable key `<area>::<claim-slug>`, affected paths/symbols, evidence reviewed, today's date, and the developer's reason. Preserve every earlier dismissal row.
- Before adding newly discovered debt, compare its problem, consequence, and path/symbol scope with the dismissal registry. Suppress a match. Reopen only for materially changed evidence, and put `Reopens dismissal: <key>` plus `Evidence delta: <specific change>` in the new active item without deleting the prior row.
- Update the "Trojan Horse Opportunities" section if feature area groupings changed
- If you discovered new debt during the fix, add it to the register in its format

### Step 4 — Boy Scout (defer unrelated cleanup)
Keep edits scoped to the approved debt items. Do not apply unrelated Boy Scout edits on this branch; list up to 5 concrete candidates (`file:line` — one-line improvement) spotted in touched files in Step 6 for an optional stacked cleanup PR after this branch is committed.

### Step 5 — Wrap up
@.claude/workflow.md
(If your host did not expand the line above, read `.claude/workflow.md` and apply it here.)

### Step 6 — Report
- What was fixed and what was deferred (with reason)
- Test results or strongest validation, including any category that is **not available**
- Updated TECH_DEBT.md diff
- Deferred Boy Scout candidates (if any): list for an optional stacked cleanup PR after this branch is committed
