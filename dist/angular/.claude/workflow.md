# Shared workflow tail

> Inlined by `/feature`, `/fix`, `/refactor`, and `/debt` via `@.claude/workflow.md`.
> Defines Self-review + Flag-drift — the steps that are identical across those commands.
> Boy Scout scope and repository-evidenced verification commands live in the calling command
> (because they vary: `/fix` scopes Boy Scout to blast radius, etc.).

## Self-review
Before presenting work as complete:
- Review all changes against AGENTS.md > Conventions.
- Derive the exact applicable build, test, format, lint, migration/deploy, and data-validation
  commands from repository evidence. Run applicable non-mutating verification commands and report
  every unsupported category as **not available**. A migration/deploy inventory entry is not
  execution authority: keep it manual/CI-only unless the recorded command is explicitly evidenced
  as non-mutating validation/dry-run, or the developer explicitly authorizes execution against a
  known target.
- New pattern introduced? → flag that AGENTS.md may need updating.
- TECH_DEBT.md item fully resolved by this change (every file it lists)? → delete that item (its
  whole `## DEBT-NNN` block, or its row where the register is a table) in the same change and name it; partly resolved → update the item and
  say what remains.
- Convention contradicted? → ask whether to update the convention or change the implementation.
- **Give each `Done when:` line what showed it**: the test or command and one line of its result,
  `manual:` and what was done, or `not shown`.
- **Then close with a Verification & confidence line** (calibration): in one or two lines, separate what
  you *actually verified by running it* (name the applicable build, test, format, lint, and
  data-validation commands, plus only safely authorized migration/deploy validation) from
  categories that are **not available**, manual/CI-only, and
  anything otherwise unverified. "Looks correct" is not verification; a check you ran and watched
  pass is. This is deliberate — it counters the well-documented tendency to feel more done than
  the work is.

## Flag drift
At the end of your response, note if:
- A new pattern was introduced that should be documented in AGENTS.md.
- A TECH_DEBT.md entry was resolved or a new one discovered.
