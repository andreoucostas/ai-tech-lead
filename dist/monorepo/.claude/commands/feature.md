---
description: "Full feature workflow: plan gate, ordered subtasks with build+test after each, self-review against AGENTS.md Conventions, and deferred Boy Scout candidates for a stacked PR."
argument-hint: "[feature description]"
---

Implement a new feature in this repository. Derive its technologies, layers, and verification from repository evidence; do not infer .NET or Angular from this framework distribution. Every decision must comply with the conventions and patterns in AGENTS.md.

## Input
$ARGUMENTS

## Execution

### Step 1 — Design check

**Check for a spec first.** If `specs/<slug>.md` exists for this work, read it and treat it as the contract — implement against its acceptance criteria, scope, and chosen approach, **working through its Tasks checklist and checking off each `- [ ]` → `- [x]` in the spec file as you complete it** (so progress survives across sessions), and flag any deviation. If the feature is non-trivial and no spec exists, the `Done when:` lines that open your plan are the contract; write `specs/<slug>.md` yourself from `specs/README.md` when they outgrow the message or the work spans sessions. For small changes, proceed without a spec.

Before writing any code, reason through:
- Which layers are affected — .NET: domain, application/service, API, infrastructure; Angular: models, services, state, components, routing?
- What existing patterns should be reused? Check Common Tasks in AGENTS.md and the relevant skill in `.claude/skills/`.
- What are the failure modes?
- What tests will verify success?
- **Leanness check** (the framework rules (`.github/instructions/framework-rules.instructions.md` › Leanness)): does this change an existing responsibility (edit its owner) or add one (its own service or class, even with one consumer — Leanness #1)? Are you tempted to introduce a new interface / helper / wrapper / pipe / directive — is there a second consumer in this change-set? If not, defer the abstraction.

If the feature touches a clear file or area, read `TECH_DEBT.md` for active entries that name the touched files or that area, before you scope the work. Do not fold them silently into the feature PR; surface matching entries in the plan as a separate pre-work or follow-up PR option, and bundle only when the developer explicitly asks.

State the plan: files to create/modify, order of operations, test strategy, matching debt noted separately (or bundled if the developer asked).

### Step 2 — Execute in subtasks
Decompose into ordered subtasks. Execute each fully before starting the next:

Identify only the repository-evidenced technologies this feature touches, then choose appropriate layers and validation. A full-stack feature may run backend work before frontend work only when that is the repository's actual dependency flow.

**.NET:**
1. **Domain/model layer** — entities, value objects, enums (test only non-trivial domain rules or calculations; plain data carriers, auto-properties, constructors, and enums get no tests)
2. **Service/application layer** — business logic and project-evidenced service seams + unit tests for branching rules and consequential failure modes not covered by an integration test
3. **API/controller layer** — DTOs, boundary validators, thin controller/endpoint actions (test custom validator rules; do not unit-test DTOs, 1:1 mappings, or thin pass-through endpoints when Step 4 exercises the endpoint)
4. **Integration / end-to-end validation** — where an ASP.NET test harness exists, verify the full request/response contract through it once (for example `WebApplicationFactory`) instead of duplicating pass-through unit tests; otherwise use the strongest evidenced validation.

**Angular:**
1. **Models/interfaces** — data shapes, DTOs, enums + applicable tests
2. **Service/state layer** — HTTP services, stores/signals, business logic + applicable tests
3. **Component layer** — smart and dumb components, templates, styles + applicable tests
4. **Integration/E2E validation** — only where a repository-evidenced harness exists.

For a repository without these application layers or a test harness, use its documented structure and strongest evidenced validation. Report tests as **not available** when no harness exists; do not introduce a foreign harness solely for this feature.

Before the first subtask, derive exact **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands for each changed technology from `AGENTS.md`, committed CI, scripts, manifests, and configuration. After each subtask, run only the commands applicable to the changed area. Stack presence establishes only profile applicability; use any .NET or Angular command, runner, target, browser, project, configuration, or flags only when that exact full form is explicitly recorded in the evidence. Record every category without a supported command as **not available**; fix applicable-command failures before the next subtask. Never leave the codebase in a broken state.

### Step 3 — Boy Scout (defer to stacked PR)
Do not edit untouched hunks or members of modified files for Boy Scout cleanup on the feature branch — keep the base PR focused on core functionality, compatibility, and verification. Record up to 5 concrete candidates (`file:line` — one-line improvement) spotted in touched files for Step 5. Create `<feature-branch>-boy-scout` on top and apply them **only** when the developer asks *after* confirming the base feature is committed on a non-default branch (`git status --porcelain` clean and current branch is not `main`, `master`, or `develop`).

### Step 4 — Wrap up
@.claude/workflow.md
(If your host did not expand the line above, read `.claude/workflow.md` and apply it here.)

### Step 5 — Present
Summarise what was implemented, what was tested, any deferred Boy Scout candidates (with the stacked-PR offer once the base branch is committed), and any documentation drift to flag.
