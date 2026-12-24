# Host-native overlap watch

> **What this file is for.** The framework's value is the **delta over host-native behaviour**, and
> that delta shrinks every time a host ships. Without a written retirement policy the framework's
> fate is to become scaffolding that costs consumers context while duplicating what the host now does
> better — which is exactly the cost `context-footprint` exists to measure. This table names, per
> mechanism, what would obsolete it, the signal that it has happened, and what we would do about it.
>
> **Review is evidence-triggered, not calendar-driven.** Re-read the affected row when its detection
> signal fires, or when a host-facing mechanism changes in a way that could alter the retirement
> decision under WSD-066. A fired signal becomes a backlog entry, not a discussion.
>
> **A row is not a plan to retire.** Most rows should sit at "keep" for a long time. The point is that
> the *reason* to keep is written down and re-read, so "we still ship this" stays a decision rather
> than an omission.

## How to fill a row honestly

- **Detection signal** must be something you could observe on a Tuesday — "host X ships Y", "doc Z
  announces", a changelog line — not "when it feels redundant".
- **Retirement action** is one of: **drop**, **thin** (keep as configuration of the native feature),
  or **keep** (with the justification written out).
- Where the honest answer is "we have never measured whether our version is better", say that. An
  unmeasured advantage is a claim, and this repo does not ship those.

| # | Framework mechanism | Host-native feature that would obsolete it | Detection signal | Action if it fires | Current |
|---|---|---|---|---|---|
| 1 | `docs/wiki/` team memory + `remember-for-team` | Claude Code auto-memory / native project memory | Host memory becomes **shared and reviewable in-repo** rather than per-developer and opaque | **Thin** — the wiki's value is that entries are diffable, PR-reviewable and scoped; native memory is per-developer. If it becomes a tracked repo artifact, keep only the `remember-for-team` drafting recipe | keep |
| 2 | `/review` agent fan-out (`convention-check`, `solid-check`, `test-critic`, `security-auditor`, `bloat-radar`, `debt-radar`) | Host-native code review (Claude Code `/code-review`) | Native review accepts **repo-specific convention input** and reports per-convention findings | **Thin to configuration** — the agents' delta is that they are grounded in *this repo's* conventions. A native reviewer that reads `AGENTS.md` conventions removes most of it | keep. Signal fired 2026-11-25 (each host's own review reads repository conventions; per the 2026-11-25 review, not re-read). No retirement decided; whether the fan-out beats the host's own review is unmeasured, and the choice between the six reviewers, a single in-session pass and the host's own review is taken with the Copilot review runs of B-530 |
| 3 | `route-prompt` hook (keyword intent classification) | Native intent handling / the model simply doing the right workflow unprompted | A bare-model arm reaches the same workflow at the same rate — **this is measurable today** and is the one row we could settle rather than watch | **Drop** if a bare arm matches. Accepted-debt already flags this as brittle by design (B-26). Accepted as brittle-by-design 2026-07-01 (B-26); folded in from the former row 13 | keep — **unmeasured** |
| 4 | `post-write` build/type-check feedback | Host-native diagnostics surfaced to the model after a write | The host surfaces compiler/tsc errors to the model without a hook, on the surfaces we support | **Drop** — this is pure duplication once native. Note the surface asymmetry: it is already version-dependent on Copilot CLI | keep |
| 5 | `.claude/skills/` recipes | First-class host skills | Hosts converge on a shared skill format and discovery **that Copilot also honours** | **Keep** — the format is already host-native; the *content* (repo-grounded recipes) is the product. This row exists to prevent the mistake of retiring content because its carrier became standard | keep |
| 6 | Plan-first rails (§1 workflow, `/design`) | Host plan mode | Plan mode becomes default-on and covers non-interactive/agent surfaces | **Thin** — keep the rails as the *content* of what a plan must contain; drop the ceremony that duplicates the host affordance | keep |
| 7 | `guard.*` write hard-blocks | Host-native permission rules / deny lists | A host ships content-aware deny rules (secrets, test-defeat) rather than tool/path allowlists | **Keep unless content-aware** — path-based permissions do not overlap this at all; the guard blocks on *what is being written* | keep |
| 8 | `session-start` version awareness | Host update notifications for installed repo tooling | The host tells the developer their repo template is behind | **Drop** | keep |
| 9 | `framework-doctor` | Host `/doctor` | Native doctor inspects **repo-level** framework installation, not just host config | **Keep** — different subject; recorded so nobody assumes overlap from the shared name | keep |
| 10 | `context-footprint` ceiling | Host-native context budgeting visible to the maintainer | The host reports per-file static-context cost for a repo | **Thin** to a threshold over the host's number | keep |
| 11 | `audit-trail` hook | Host-native session transcript / change log | The host persists an in-repo, greppable record of AI-authored file changes | **Drop** | keep |
| 12 | `.claude/rules/framework.md` two-import bridge + `.github/instructions/framework-rules.instructions.md` (`WSD-151`; `CLAUDE.md` removed in `B-572`) | Single rules location loaded natively by both Claude Code and Copilot (`.claude/rules/`) | VS Code Copilot Chat loads `.claude/rules/` natively without `.github/instructions/`, matching Copilot CLI 1.0.118 (`B-585`) | **Consolidate to `.claude/rules/`** — drop `.github/instructions/` copy and reduce bridge once VS Code and frontmatter parity are verified | keep — tracked under `B-585` |
| 13 | Installer copy of files into the consumer tree | Host plugin or marketplace distribution | A host plugin can place the in-tree files the other host reads (WSD-101 found it cannot for Copilot), or both hosts load one plugin format | **Thin** — ship skills and commands as a plugin; keep the installer for rules, hooks, ownership and hash-gated retirement | keep (WSD-101) |
| 14 | In-tree `.agents/skills` command wrappers and hooks | VS Code's Copilot harness (agent-mode-only chat; prompt files unsupported in harness sessions, field report #12) | VS Code lists or runs the wrappers in its default mode (B-535 checks), or retires a path the framework relies on | Follow the host's path; drop the wrappers it no longer reads | keep (measured 2026-12-01 on VS Code 1.148.0, B-535 closed: Agent chat lists and runs `.agents/skills` commands) |

## Notes

- **Row 3 is the one to act on first.** It is the only row whose signal is measurable *now* with the
  instrument we already have (the B-41 harness), rather than waiting on a vendor. A bare-model arm
  against a routed arm on the same prompts would settle whether `route-prompt` earns its context.
- **Row 12 tracks the remaining rules-location convergence (`B-585`)** — `CLAUDE.md` was retired in `B-572` (`v1.0.0`); `.claude/rules/framework.md` and `.github/instructions/framework-rules.instructions.md` remain until VS Code loads `.claude/rules/` natively with matching frontmatter behaviour.
- Rows 5 and 9 exist to prevent the *opposite* error from the one this file is about: retiring
  something because its name or carrier resembles a host feature, when the value was never the
  carrier.
