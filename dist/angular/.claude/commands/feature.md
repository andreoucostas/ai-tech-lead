---
description: "Full feature workflow: plan gate, ordered subtasks with build+test after each, self-review against AGENTS.md Conventions, and deferred Boy Scout candidates for a stacked PR."
argument-hint: "[feature description]"
---

Implement a new feature in this repository. Derive its applicable technologies, layers, and validation from repository evidence; do not infer Angular from this framework distribution. Every decision must comply with the conventions and patterns in AGENTS.md.

## Input
$ARGUMENTS

## Execution

### Step 1 — Design check

**Check for a spec first.** If `specs/<slug>.md` exists for this work, read it and treat it as the contract — implement against its acceptance criteria, scope, and chosen approach, **working through its Tasks checklist and checking off each `- [ ]` → `- [x]` in the spec file as you complete it** (so progress survives across sessions), and flag any deviation. If the feature is non-trivial and no spec exists, the `Done when:` lines that open your plan are the contract; write `specs/<slug>.md` yourself from `specs/README.md` when they outgrow the message or the work spans sessions. For small changes, proceed without a spec.

Before writing any code, reason through:
- Which layers are affected (models, services, state, components, routing)?
- What existing patterns should be reused? Check Common Tasks in AGENTS.md and the relevant skill in `.claude/skills/`.
- What are the failure modes?
- What tests will verify success?
- **Leanness check** (the framework rules (`.github/instructions/framework-rules.instructions.md` › Leanness)): does this change an existing responsibility (edit its owner) or add one (its own service or class, even with one consumer — Leanness #1)? Are you tempted to introduce a new interface / helper / pipe / directive — is there a second consumer in this change-set? If not, defer the abstraction.

If the feature touches a clear file or area, read `TECH_DEBT.md` for active entries that name the touched files or that area, before you scope the work. Do not fold them silently into the feature PR; surface matching entries in the plan as a separate pre-work or follow-up PR option, and bundle only when the developer explicitly asks.

State the plan: files to create/modify, order of operations, test strategy, matching debt noted separately (or bundled if the developer asked).

### Step 2 — Execute in subtasks
Decompose into ordered subtasks. Execute each fully before starting the next:

1. **Models/interfaces** — data shapes, DTOs, enums + type tests if complex
2. **Service/state layer** — HTTP services, stores/signals, business logic + unit tests
3. **Component layer** — smart and dumb components, templates, styles + component tests
4. **Integration/E2E** — end-to-end verification of the feature flow

Before the first subtask, derive exact **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands from `AGENTS.md`, committed CI, scripts, manifests, and configuration. After each subtask, run only commands applicable to the changed area. An Angular profile establishes only profile applicability; use any command, target, runner, browser, project, configuration, or flags only when that exact full form is explicitly recorded in the evidence. Record every category without a supported command as **not available**; fix applicable-command failures before the next subtask. Never leave the codebase in a broken state.

### Step 3 — Boy Scout (defer to stacked PR)
Do not edit untouched hunks or members of modified files for Boy Scout cleanup on the feature branch — keep the base PR focused on core functionality, compatibility, and verification. Record up to 5 concrete candidates (`file:line` — one-line improvement) spotted in touched files for Step 5. Create `<feature-branch>-boy-scout` on top and apply them **only** when the developer asks *after* confirming the base feature is committed on a non-default branch (`git status --porcelain` clean and current branch is not `main`, `master`, or `develop`).

### Step 4 — Wrap up
@.claude/workflow.md
(If your host did not expand the line above, read `.claude/workflow.md` and apply it here.)

### Step 5 — Present
Summarise what was implemented, what was tested, any deferred Boy Scout candidates (with the stacked-PR offer once the base branch is committed), and any documentation drift to flag.
