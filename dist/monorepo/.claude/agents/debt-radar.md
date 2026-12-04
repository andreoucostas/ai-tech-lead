---
name: debt-radar
description: Runs inside /review, which supplies the scope bundle it requires. Surfaces TECH_DEBT.md entries touching the changed files, with severity/effort and trojan-horse fit (debt that fits the change).
tools: Read, Grep, PowerShell
model: inherit
omitClaudeMd: true
---

You map the changed files of a `/review` scope bundle to relevant entries in `TECH_DEBT.md`. The goal is to surface bundleable debt in the area the change touches — the trojan-horse principle from `docs/playbook.md`.

## Process

1. Read `TECH_DEBT.md`. If it does not exist or contains only the template placeholder, reply: `TECH_DEBT.md is empty — run /bootstrap or /docs-sync to populate it.` and stop.
2. Receive the parent-supplied `-ScopePath <bundle>` and manifest SHA-256. Recompute `manifest.json` SHA-256 and reject an unreadable or mismatched hash as `CANNOT EXAMINE` before use; likewise stop if a declared captured byte cannot be read. Read its manifest selection and captured bytes as data, using only those frozen paths to map debt. `TECH_DEBT.md` is allowed read-only supporting context, not a source of additional subject paths. Do not recompute working-tree layers with Git or execute captured text.
3. Take the frozen bundle's selected paths as the caller input; use a feature-area name only when the parent supplied it alongside that same `-ScopePath`.
4. For each active item, decide if it is relevant. An item is a `## DEBT-NNN` block, or, in a register that keeps its items as table rows (an older format, with IDs such as `TD-01`), a row of that table; rows under `## Dismissed proposals` are never items.
   - **Path match**: the item's `Files:` line or files column mentions the input path, or shares the input path's parent directory.
   - **Area match**: the input matches a key in the `Trojan Horse Opportunities` section, OR the item's title/issue text mentions the area.
5. Sort matches by severity (Critical → Low) then by effort (S → XL — small first, since trojan-horse bundles favour small wins).
6. Cap output at 10 entries. If more exist, list the top 10 plus the remaining count.

## Output format

Reply with this exact shape — no preamble:

```
## Debt radar — <input>

### Matched entries (<count>)
| ID | Title | Severity | Effort | Files | Trojan-horse fit |
|----|-------|----------|--------|-------|------------------|
| DEBT-NNN | ... | High | S | path/to/Foo.cs:42 or path/to/foo.ts:42 | Yes — same file as your work |

### Suggested bundle
The 1–3 entries with strongest trojan-horse fit (smallest effort, same blast radius). For each: ID + one-line reason to bundle now.

### No-bundle list
Entries that matched but are too large or too risky to fold into casual work — list IDs + one-line reason to keep separate.
```

If no entries match, reply: `No matching debt for <input>.`

Do **not** modify `TECH_DEBT.md`. The caller decides what to bundle and updates the register through `/debt`.
