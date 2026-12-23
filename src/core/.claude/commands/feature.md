---
description: "Full feature workflow: plan gate, ordered subtasks with build+test after each, self-review against AGENTS.md Conventions, and deferred Boy Scout candidates for a stacked PR."
argument-hint: "[feature description]"
---

<!-- @stack:intro -->

## Input
$ARGUMENTS

## Execution

### Step 1 — Design check

**Check for a spec first.** If `specs/<slug>.md` exists for this work, read it and treat it as the contract — implement against its acceptance criteria, scope, and chosen approach, **working through its Tasks checklist and checking off each `- [ ]` → `- [x]` in the spec file as you complete it** (so progress survives across sessions), and flag any deviation. If the feature is non-trivial and no spec exists, the `Done when:` lines that open your plan are the contract; write `specs/<slug>.md` yourself from `specs/README.md` when they outgrow the message or the work spans sessions. For small changes, proceed without a spec.

Before writing any code, reason through:
<!-- @stack:layers -->
- What existing patterns should be reused? Check Common Tasks in AGENTS.md and the relevant skill in `.claude/skills/`.
- What are the failure modes?
- What tests will verify success?
<!-- @stack:leanness -->

If the feature touches a clear file or area, read `TECH_DEBT.md` for active entries that name the touched files or that area, before you scope the work. Do not fold them silently into the feature PR; surface matching entries in the plan as a separate pre-work or follow-up PR option, and bundle only when the developer explicitly asks.

State the plan: files to create/modify, order of operations, test strategy, matching debt noted separately (or bundled if the developer asked).

### Step 2 — Execute in subtasks
Decompose into ordered subtasks. Execute each fully before starting the next:

<!-- @stack:subtasks -->

<!-- @stack:verify -->

### Step 3 — Boy Scout (defer to stacked PR)
Do not edit untouched hunks or members of modified files for Boy Scout cleanup on the feature branch — keep the base PR focused on core functionality, compatibility, and verification. Record up to 5 concrete candidates (`file:line` — one-line improvement) spotted in touched files for Step 5. Create `<feature-branch>-boy-scout` on top and apply them **only** when the developer asks *after* confirming the base feature is committed on a non-default branch (`git status --porcelain` clean and current branch is not `main`, `master`, or `develop`).

### Step 4 — Wrap up
@.claude/workflow.md
(If your host did not expand the line above, read `.claude/workflow.md` and apply it here.)

### Step 5 — Present
Summarise what was implemented, what was tested, any deferred Boy Scout candidates (with the stacked-PR offer once the base branch is committed), and any documentation drift to flag.
