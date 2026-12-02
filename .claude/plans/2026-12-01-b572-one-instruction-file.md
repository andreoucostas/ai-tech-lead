# B-572 build design (final): AGENTS.md becomes the only instruction file, and CLAUDE.md is no longer shipped

**Status, 2026-12-01:** design only, nothing built. Written by an Opus session from five readers' maps of the repository, attacked by two fresh sessions whose twelve findings are folded in (last section), and read by the main session. Questions 1 to 11 in section 10 are the maintainer's; slices S0 to S2 can be built before the VS Code check, the switch (S3) cannot.

**The maintainer's answers, in chat 2026-12-01 (WSD-158); they win over the text below.** Question 1: "Delete claude.md, review what's there and whether moving it makes sense rather than blindly moving it. The move should be in line with the framework." So row C's fold under `## Notes moved from CLAUDE.md` (sections 3.2, 3.3, 3.5 M2 and the tests that pin it) is withdrawn: a team's lines are reviewed and placed where the framework keeps that kind of content, a step for the agent or developer running the update, to be designed and attacked before it is built; the file is kept until that step is done. Question 5 and gate G2: "Raise the supported version": the Claude Code floor rises to 2.1.332 in the same release, with no measurement of older versions. Acceptance, added: "if we are removing things ensure th updater will actually be able to remove them.", so the removal counts as done only when real updates from installs made by released versions (section 7.5) show the file gone. The release is 1.0.0 (WSD-157).

Repository root: `C:\TEMP\AIdrivenDev\ai-tech-lead`. Paths below are relative to it unless they are absolute. "READ" means the file was opened, or the command run, while this design was written or reviewed. "INFERRED" means it follows from what was read but was not run.

**Read for this design:**
- `src/core/scripts/install.ps1`: lines 120-170, 280-386, 838-907, 980-990, 1360-1432, 1884-1913, 2036-2080, 2168-2195, 2765-2811, 2960-2984, 3237-3358, 3384-3525, 3700-3801, 3838-3861 and 5327-5477.
- `scripts/validate-dist.ps1`, lines 426-503.
- `scripts/build.ps1`, lines 430-499 and 596-634.
- `scripts/context-footprint.ps1`, lines 76-86, 273-298 and 316-363.
- `src/core/.claude/hooks/session-start.ps1`, lines 105-199.
- `src/core/scripts/template-checks.ps1`, lines 90-129.
- `src/core/scripts/framework-doctor.ps1`, lines 384-453.
- `.claude/scripts/release.ps1`, lines 183-208.
- `.claude/evals/run-agent-evals.ps1`, lines 9524-9534.
- `.claude/hooks/tests/B215OwnershipBoundary.Tests.ps1`, lines 352-379 and 650-666.
- `ValidateDist.Tests.ps1`, the case 17, 18 and 50 lines.
- WSD-145 to WSD-155, the plan (lines 60-129), and `meta/host-certification.md` (lines 1-62).

**Hashes and counts:**
- `git show <tag>:dist/<stack>/CLAUDE.md | sha256sum`. From v0.90.0 to v0.99.2, all 63 copies across the three stacks have the digest `4fcf8548…ec5d`. Every tag up to v0.89.2 has its own text per stack, and none imports `@AGENTS.md`. This was run by the design author at three tags and by attack 1 at every tag.
- The AGENTS.md header line `> This file is the repo-specific source of truth …` is one identical line in all 63 copies from v0.90.0.

---

## 1. What changes for a consumer team

`AGENTS.md` becomes the team's one instruction file, and the framework no longer installs `CLAUDE.md`. Claude Code reaches `AGENTS.md` and the framework rules through a new two-line file the framework owns, `.claude/rules/framework.md`. Copilot reads `AGENTS.md` and `.github/instructions/` as before. On Copilot CLI 1.0.118 this ends the double load of both files that today's stub causes (measured once).

On update:
- A `CLAUDE.md` that holds only the framework's lines is removed.
- Lines the team added to it are moved, unchanged and in their order, to the end of `AGENTS.md` under their own heading. Then the file is removed.
- Anything the update cannot move safely is kept and named. That includes a `CLAUDE.md` in a repository where the bridge cannot be written.
- The original is always in the last commit or in the update's backup folder, and the output says which.

`.claude/CLAUDE.md` and `CLAUDE.local.md` are never changed, including by `-Reinstall`.

---

## 2. Target layout

### 2.1 Files per stack (dotnet, angular and monorepo are identical here)

| Path in `dist/<stack>/` | Today | Target | Ownership class (manifest) |
|---|---|---|---|
| `CLAUDE.md` | 266-byte stub | **absent**; the build refuses one | not in the manifest. It stays in the installer's `$protected` list (2.3) |
| `.claude/rules/framework.md` | absent | **new**, exactly the text in 2.2 | `framework-owned/overwritten`. `scripts/build.ps1:491-493` assigns this because the path is not in `$protected` |
| `AGENTS.md` | header line names CLAUDE.md | header line reworded (2.4) | `consumer-owned/protected`, unchanged |
| `.github/instructions/framework-rules.instructions.md` | carrier | unchanged | `framework-owned/overwritten` |
| `framework-retirements.json` | — | gains the key `retired-claude-stub` (3.4) | framework-owned |

**Source changes.** Delete `src/core/CLAUDE.md` and add `src/core/.claude/rules/framework.md`. No stack variant or snippet is needed (READ: there is no `src/stacks/*/files/CLAUDE.md`). The build copies `src/core` into each dist, so all three dists change.

### 2.2 Exact text of `src/core/.claude/rules/framework.md`

77 bytes: UTF-8 without a BOM, LF line endings, a final newline, no front matter and no comment.

```
@../../AGENTS.md
@../../.github/instructions/framework-rules.instructions.md
```

Why these exact bytes:
- They are what both canaries measured: `canary-import-resolution.ps1`, layout `shadowed-rules-import`, and `canary-copilot-instructions.ps1`, layout `rules-import-file`.
- The results were Claude Code 2.1.332 at 3 of 3 (`meta/host-certification.md:29`, READ) and Copilot CLI 1.0.118 with A=1 and R=1 (`:57`, READ).
- A comment would be unmeasured. Copilot also loads the file as literal text, so a comment would cost bytes on every request.
- No front matter means Claude Code applies the file unconditionally, which is the measured shape.

**Name.** `framework.md` is the name used in both measurements. A team file already at that path is handled by row O (3.2), not by renaming. Renaming would need a canary cell run again on each host.

**Line endings.** A consumer with `core.autocrlf=true` checks the bridge out as CRLF. Every reader of the bridge must therefore compare lines after dropping a final CR: validate-dist, template-checks, the doctor, session-start and `Test-ClaudeRulesBridge`. Whether Claude Code expands an import on a CRLF line is INFERRED to be the same as for today's stub, which also ships LF and is checked out the same way.

### 2.3 Ownership policy: `CLAUDE.md` stays in `$protected` (`install.ps1:844`)

Precedent: `.github/copilot-instructions.md` is in `$protected` and has not shipped since 0.90.0 (READ, :845).

Keeping `CLAUDE.md` in `$protected` means:
- the `-Reinstall` sweep exempts it (:1902, READ);
- the stale-reference scan still reads a kept file (:2402);
- the update's "never overwrite a protected path" rule (:2970, READ) stays true;
- the build's policy pin (`build.ps1:441-445`) and `Composer.Tests.ps1:9` and `:81` need no change.

Only the new block in 3.3, under the ledger key in 3.4, may remove `CLAUDE.md`.

Two further edits to lists the build does not pin:
- Add `'.claude/CLAUDE.md'` to `$adoptionSignals` (:864).
- Add `'.claude/CLAUDE.md'` to the `-Reinstall` `$sweepExempt` set (:1902). Today the sweep covers every tracked path under `.claude/` (:1894-1909, READ), so a team's tracked `.claude/CLAUDE.md` would be deleted by `-Reinstall`, which contradicts "never changed".

### 2.4 Header line of the seed `src/core/AGENTS.md`

Old line, shipped identically in all 63 copies from v0.90.0:
`> This file is the repo-specific source of truth for AI-assisted development in this repository. Edit it here; \`CLAUDE.md\` only imports it for Claude Code.`

New line:
`> This file is the repo-specific source of truth for AI-assisted development in this repository. Edit it here; Claude Code loads it through \`.claude/rules/framework.md\`.`

Existing installs keep the old line unless the ledger rewrites it, so 3.4 adds a `superseded-seed-lines` entry. `ConvertTo-AgentsInstructionText` (:3276) must emit the new wording, so that a pre-0.90 layout move produces the current text.

### 2.5 What each host sees (measured and unmeasured kept apart)

- **Claude Code 2.1.332.**
  - The bridge's two imports expand.
  - AGENTS.md is not loaded twice, even though Claude Code also reads it natively (55,526 against 57,351 tokens, one run by hand).
  - The bridge works when `CLAUDE.local.md` is present (3 of 3).
  - Versions 2.1.141 to 2.1.331 are **unmeasured**, and that is a ship gate (8.3). WSD-151 says Claude Code reads AGENTS.md natively only from 2.1.277. Below that, the bridge's imports are the only route.
- **Copilot CLI 1.0.118.** It loads `.claude/rules/framework.md` natively as two literal lines (77 bytes) and does not expand them, so AGENTS.md and the rules load once each (n=1 plus one hand probe).
- **VS Code Copilot: unmeasured.** Its documentation says it reads `.claude/rules`. Whether it expands the two lines, and so loads AGENTS.md or the rules twice, is the open gate in WSD-151.
- **Surfaces that read only `.github/instructions` or only AGENTS.md** (code review, JetBrains, Visual Studio): unaffected, INFERRED from the plan's table at :72-78.
- **Unmeasured on every host:**
  - a kept `CLAUDE.md` that imports `@AGENTS.md` beside the bridge, and whether Claude Code then holds AGENTS.md once or twice;
  - `.claude/CLAUDE.md` shadowing AGENTS.md. It is documented by the vendor (WSD-151 Context) and measured only for `CLAUDE.local.md` (host-certification :27-29).

  The S1 instrument (8.2) measures both.

---

## 3. Update algorithm for existing installs

### 3.1 Two terms

**Framework line.** A line of a `CLAUDE.md` is a framework line if its text with leading and trailing white space removed (`.Trim()`, as `Test-ImportsFrameworkRules` does at :3391, READ) equals one of these:
1. `@AGENTS.md` or `@./AGENTS.md`, on a line of its own, outside a fence.
2. `@.github/instructions/framework-rules.instructions.md` or the same with `@./`, on a line of its own, outside a fence.
3. The two released comment lines, **only as the exact consecutive pair**:
   - `<!-- Claude Code entry point: edit AGENTS.md, not this file. The imports above load AGENTS.md and`
   - `     the framework rules; deleting either drops it for Claude Code. Claude-only notes may follow. -->`

   The pair is compared with `Get-InstructionLineCore` (trailing white space only), because the second line's leading spaces are part of the shipped text.

**Team text.** What remains after:
- removing the framework lines;
- removing exact old rule sections and exact old seed lines with the existing WSD-149/153 clean-up;
- stripping a leading BOM;
- trimming leading and trailing blank lines.

Only the four lines of the released stub are in the ledger. The `@./` spellings and the indented forms are accepted because the installer already accepts them as imports. They are import plumbing: folding them into AGENTS.md would make AGENTS.md import itself and, as measured on the Copilot `agents-import` row (R=2), would make Copilot load the rules twice.

### 3.2 Decision table (a plain update unless the row says otherwise)

Notes on the columns:
- **Where the original is.** `Get-HeadHeldCommit` returns the last commit if it holds the bytes, and the output prints the `git … show` line. Otherwise the original is saved to `.claude/framework-update-backup/instruction-files/CLAUDE.md` through `Find-UpdateBackup`, as the Copilot block does (:3771). `Find-UpdateBackup` (READ :2168-2181) falls back to a digest-named path beside an occupied one. So `taken` arises only when that digest path also holds other bytes, not merely because an older layout move saved a `CLAUDE.md` there.
- **What it prints.** The `-WhatIf` plan line, then the NOTICE. The exact texts are in 3.5.

Row O is checked **first**. Rows B, B2 and C apply only when the bridge will be written in this run.

| # | Starting state | What the update does | What it prints | Where the original is | Why no team text is lost |
|---|---|---|---|---|---|
| O | **The bridge cannot be written:** `.claude/rules` or `.claude/rules/framework.md` is, or lies below, a symbolic link or junction (`Get-ReparsePointAncestor`); or, on an update whose previous manifest does not list the bridge, a file at that path differs from the bridge's bytes | Removes the bridge from the planned writes **before** `Add-PlannedWrite`, so `Assert-SafeTargetMutation` never exits 3. Leaves CLAUDE.md as it is (the existing clean-up only). Computes `$claudeImports` as false. The update continues and exits 0 | M7, as CANT-VERIFY for a link and NOTICE for a team file; repeated on every update | untouched | nothing at the path, and no CLAUDE.md, is written or removed |
| A | No `CLAUDE.md` | Writes `.claude/rules/framework.md` in the ordinary copy loop | nothing about CLAUDE.md | — | nothing to lose |
| B | `CLAUDE.md` with LF digest `4fcf8548ae08471b05552d3830ddf2e0997aeac386b68465f166b7a94012ec5d`, the one released stub (0.90.0 to 0.99.2). CRLF counts as equal (`Get-LfSha256`) | Removes it at the late removal step, after the bridge is written | `PLAN delete CLAUDE.md`; M1; closing `removed:` line | last commit, or the saved copy | the bytes are the framework's own, and the original is kept anyway |
| B2 | Every non-blank line is a framework line (3.1), but the digest differs: a BOM, trailing or leading spaces, the comment dropped, no final newline, the `@./` forms | Same as B | same as B, with M1's wording "holds only the framework's import lines" | same | no team text by definition; the original is kept |
| C | Edited stub: framework import lines plus team text that passes every fold guard (3.3) | Appends the team text to the end of AGENTS.md under `## Notes moved from CLAUDE.md`, in one AGENTS.md write with that file's other clean-ups, then removes CLAUDE.md | `PLAN replace AGENTS.md`, `PLAN delete CLAUDE.md`; M2; closing `moved:` and `removed:` lines | for CLAUDE.md, the last commit or the saved copy; for AGENTS.md, the existing clean-up save | moved byte for byte (line endings converted only to AGENTS.md's own); the original is recoverable; a rerun cannot add it twice (3.3.6) |
| C-refuse | Edited stub that fails a fold guard | Keeps CLAUDE.md. The only change is the existing WSD-149/153 removal of exact old framework lines and sections, as today (:3453). Counts it in the kept-text tally under kind `claude` | M3 with the guard's reason: CANT-VERIFY for (a) and (h), otherwise NOTICE; repeated on every update | untouched apart from the existing clean-up, whose original is held as today | no team line is written or removed |
| D | Team `CLAUDE.md` with **no** `@AGENTS.md`, beside a hand-written AGENTS.md (not the mirror) | Leaves both as today (:3354), with the existing clean-up only | M5 (LAYOUT) | untouched | nothing new is written |
| E | Install older than 0.90.0 (0.76.0 to 0.89.2): CLAUDE.md holds all the instructions and does not import AGENTS.md; AGENTS.md is absent or opens with `<!-- GENERATED FILE` | The existing layout move (:3296-3358): back up both, write AGENTS.md from `ConvertTo-AgentsInstructionText`, then **remove** CLAUDE.md instead of copying the stub (:5427). If row O applies, see the row O/E note | `PLAN replace AGENTS.md`, `PLAN delete CLAUDE.md`; M6 (LAYOUT); `moved: CLAUDE.md -> AGENTS.md; removed: CLAUDE.md (...)` | as today: the last commit or the `instruction-files/` copies | the text moves whole, as today; the removal is last, after the AGENTS.md write |
| F | `.claude/CLAUDE.md` exists (no release wrote one: READ, no git history) | Never changed, including by `-Reinstall` (2.3 `$sweepExempt`) | M4 NOTICE on every update and preview | untouched | not touched |
| G | `CLAUDE.local.md` exists | Never read, written or named by the update | nothing | untouched | not touched |
| H | `CLAUDE.md` is a symbolic link, junction or hard link, lies below one, or is not a regular file | Leaves it (`Read-TeamInstructionFile` gives a Problem) | M3 as CANT-VERIFY, adding "if it points to AGENTS.md, delete the link yourself" | untouched | the update never writes through a link |
| I | Git repository with uncommitted changes | The existing preflight refuses (exit 4, :2642) unless `-AllowDirtyTree` is given. With the switch, an edited CLAUDE.md is not held by HEAD and is saved first | as B or C | saved copy | the copy is written before the removal; a failed save keeps the file (guard g) |
| I2 | Not a Git repository | No commit exists, so every original is saved under the backup folder | as B or C | saved copy | same |
| I3 | Git told not to see changes to `CLAUDE.md` or `AGENTS.md` (skip-worktree or assume-unchanged; `Get-GitSkippedFiles`) | Refuses the fold or removal and keeps the file | M3 with reason (g) | untouched | a removal hidden from Git status would be a lost clean-up |
| J | `-Reinstall` (clean tree required, :873) | A CLAUDE.md with no team text (rows B and B2) is removed, held by the reinstall commit. Any other CLAUDE.md moves to `docs/pre-adoption/CLAUDE.md` for /adopt, as today. `.claude/CLAUDE.md` is exempt from the sweep (row F) | the `moved:` line (:5429) reworded | the reinstall commit, or `docs/pre-adoption/` | as today |
| K | Update while `.claude/adoption-pending.json` exists | Rows B and B2 proceed. Row C is refused with reason (i). Under `-Reinstall`, the implementer checks whether the existing installer allows `-Reinstall` with a pending adoption. If it does, row J applies, and a test pins which | M3 | untouched | /adopt owns the merge |
| L | First install over a team `CLAUDE.md` or `.claude/CLAUDE.md` (brownfield) | Archives both to `docs/pre-adoption/`, through a fixed list added to the archive loop (:2772). Writes no CLAUDE.md. A linked `.claude/rules` takes row O's path: no bridge, M7 | the existing brownfield lines, with :5790 reworded | `docs/pre-adoption/` | as today; /adopt merges into AGENTS.md |
| M | Greenfield first install | Writes the bridge; no CLAUDE.md | — | — | — |
| N | On an update, a file at `.claude/rules/framework.md` that the previous manifest lists (the framework's own bridge, possibly edited) | Overwritten as a framework-owned file, as for any other | the existing lines | the existing machinery | the path is the framework's from 1.0 on |

**Row O/E note.** On a pre-0.90 install where row O applies, the layout move still writes AGENTS.md. Instead of removing CLAUDE.md, it writes the released two-import stub, as today's code does at :5427. Claude Code then keeps a route to AGENTS.md and the rules, and M7 names the stub for removal once the bridge can be written. This keeps promise (1) of WSD-145 without writing through a link.

**Row D/E note (a stopped run).** A run stopped after the AGENTS.md write and before the removal leaves CLAUDE.md without an import, and AGENTS.md is no longer the mirror. A rerun lands in row D: both files are kept and nothing is lost. That is today's behaviour, by its own comment at :5410-5411. Claude Code then loads both files, so the content is doubled but nothing is lost. This is accepted (10).

### 3.3 How the fold works (row C), with the guards that refuse it

A new function, `Get-ClaudeFold`, sits beside `Get-SupersededCleanup`. It returns the team text, the reason for any refusal, and the new AGENTS.md text.

1. **Read.** Read CLAUDE.md with `Read-TeamInstructionFile` (:3396). A Problem returns reason (a).
2. **Clean.** Run the existing WSD-149 rule clean-up on it (`Get-SupersededCleanup … -KeepSections:$false`). Sections can go because, after this run, `.claude/rules/framework.md` imports the rules.
   - Compute `$claudeImports` with `Test-ClaudeRulesBridge -Text ([IO.File]::ReadAllText((Join-Path $src '.claude/rules/framework.md')))`, and set it false when row O applies.
   - This replaces the reads of `$src` CLAUDE.md at :3443 and :3448, which would throw once the file is gone.
   - In the clean-up loop at :3453, `CLAUDE.md` is processed only when the decision block keeps it (rows C-refuse, D, H, I3 and O). For rows B, B2 and C the CLAUDE.md clean-up happens here, and no CLAUDE.md write is planned.
3. **Drop.** Drop the framework lines (3.1), then the leading BOM, then leading and trailing blank lines. Every other line is kept **byte for byte and in its order**. No line is rewritten, sorted, merged or deduplicated.
4. **Guards.** The fold is refused, and the file kept and named, when any of these hold:
   - (a) The file cannot be read, is a link, or is not UTF-8.
   - (b) A line that is not a framework line contains either import token anywhere outside a fence:
     - `$agentsImportPattern` (:3283, READ: `(?<![\w/.@-])@(\./)?AGENTS\.md(?![\w-])`);
     - a new `$rulesImportPattern`, `(?<![\w/.@-])@(\./)?\.github/instructions/framework-rules\.instructions\.md(?![\w-])`.

     This catches an inline mention and any form that 3.1 does not count as a framework line.
   - (c) The team text opens a `<!--` or a code fence that it does not close. Appending it would hide the rest of AGENTS.md.
   - (d) The team text has a `## <H>` heading outside a fence that AGENTS.md also has outside a fence. The two files may say the same thing differently, and a human must merge them.
   - (e) AGENTS.md is missing, is a link, cannot be read, or cannot be opened for writing (the probe at :3519).
   - (f) AGENTS.md already has `## Notes moved from CLAUDE.md`, but the block that follows is not exactly this team text. Once a team edits the moved notes, a leftover CLAUDE.md is kept and named on every later update. Nothing is lost.
   - (g) Git is told not to see changes to CLAUDE.md or AGENTS.md, or `Find-UpdateBackup` returns `taken`.
   - (h) The AGENTS.md text the run would write fails the existing `FenceOpen` test.
   - (i) An adoption is pending.
5. **Append.** Use AGENTS.md's own line endings (CRLF if every line ends CRLF, otherwise LF) and its own BOM state. Make sure AGENTS.md ends with a newline, then add, in order:
   - a blank line;
   - the line `## Notes moved from CLAUDE.md`;
   - a blank line;
   - the team text;
   - a final newline.

   The append goes at the **end** of AGENTS.md, so no team content anywhere is reordered.
6. **Rerun safety.** Before appending, LF-normalise AGENTS.md. If it already contains `## Notes moved from CLAUDE.md\n\n` followed by exactly the LF-normalised team text, append nothing and only remove CLAUDE.md, with M2b. This covers a run that stopped after the AGENTS.md write.
7. **Order of writes.**
   1. Save the original (the existing `$updateBackups` step).
   2. Write the bridge (the ordinary copy loop, :5335).
   3. Write AGENTS.md (the `$instructionCleanups` loop, :5440).
   4. Remove CLAUDE.md, at the same late step as the Copilot removal (:5469).

   Claude Code therefore never lacks a route to AGENTS.md: the bridge exists before CLAUDE.md goes. A test pins this order (7.2).
8. **HEAD roots.** There is a new dependency in `Get-HeadState` (:1379-1380). The `ls-tree` roots come only from `$incomingPaths`. Once CLAUDE.md is not incoming, `Get-HeadHeldCommit 'CLAUDE.md'` always returns `$null` and a needless copy is saved. Add `foreach ($relative in $protected) { [void]$roots.Add($relative.Split('/')[0]) }`.
9. **Architecture Decisions logic** (:3849-3858, READ). It decides the pointer text from whether "CLAUDE.md as this run leaves it" has an `## Architecture Decisions` heading. That code reads CLAUDE.md from disk when no CLAUDE.md write is planned. A CLAUDE.md that rows B, B2 or C remove must count as **absent** there. Pass the decision block's result in, and do not re-read the file.

**Fold or keep-and-name.** For row C, a fold follows WSD-151's text: "folds a team's own text … and removes the file". The plan (:96, :103) and B-572 say instead "keeps and flags one a team edited". **The maintainer must rule on this (Q1).** If the ruling is keep-and-name, rows C and C-refuse merge, `Get-ClaudeFold` is not built, and everything else stands.

### 3.4 Ledger entries (`src/core/framework-retirements.json` and `meta/framework-retirements-baseline.json`, byte-identical)

New key, modelled on `retired-copilot-instructions`:

```json
"retired-claude-stub": {
  "path": "CLAUDE.md",
  "retired-in": "1.0.0",
  "known-content-sha256": ["4fcf8548ae08471b05552d3830ddf2e0997aeac386b68465f166b7a94012ec5d"],
  "framework-lines": ["@AGENTS.md", "@.github/instructions/framework-rules.instructions.md",
    "<!-- Claude Code entry point: edit AGENTS.md, not this file. The imports above load AGENTS.md and",
    "     the framework rules; deleting either drops it for Claude Code. Claude-only notes may follow. -->"]
}
```

- Write `retired-in` only once the release number is certain, because the ledger is append-only (`build.ps1:557-574`). Before S3, the implementer confirms that the append-only check accepts a new top-level key. This was not read.
- A new reader, `Read-RetiredClaudeStub`, goes beside `Read-RetiredCopilotInstructions` (:285). It validates the shape and throws `retirement ledger has a malformed retired-claude-stub`. Wire it at :900, and refuse the key if `CLAUDE.md` is in the incoming manifest, as :901 does for the Copilot file.

New `superseded-seed-lines` entry:
- `file`: `AGENTS.md`; `place`: `""`.
- `known-line-sha256`: the digest of the old header line in 2.4. It is not computed here; compute it with `Get-InstructionDigest`.
- `replacement`: the new header line.
- `hanging-line-guard`: false. `needs-instructions-in-agents`: true.
- `about`: "CLAUDE.md as Claude Code's entry point, now .claude/rules/framework.md".

### 3.5 Printed texts

`<where>` is the existing held-in-commit or saved-copy phrase.

**M1**
- NOTICE: `NOTICE: removing CLAUDE.md: its text, line endings aside, is the import stub framework releases 0.90.0 to 0.99.2 shipped, and nothing else. AGENTS.md is now this repository's only instruction file; Claude Code loads it and the framework rules through .claude/rules/framework.md, which this update writes. <where>.`
- Closing line: `  removed: CLAUDE.md (the framework's import stub; <short where>).`

**M2**
- NOTICE: `NOTICE: moving the <n> lines your team added to CLAUDE.md to the end of AGENTS.md, under '## Notes moved from CLAUDE.md', in their order, then removing CLAUDE.md. Its import lines and the framework's comment are not moved: .claude/rules/framework.md now imports AGENTS.md and the framework rules for Claude Code. <where>. Review AGENTS.md before committing: notes written for Claude Code only are now read by every agent that reads AGENTS.md.`
- Closing line: `  moved: CLAUDE.md -> AGENTS.md > Notes moved from CLAUDE.md (<n> lines); removed: CLAUDE.md (<short where>).`

**M2b**
`NOTICE: removing CLAUDE.md: the lines your team added to it are already at the end of AGENTS.md under '## Notes moved from CLAUDE.md', as an earlier run of this update left them. <where>.`

**M3**
- Text: `NOTICE: kept CLAUDE.md: <reason>. Claude Code and Copilot CLI load it beside AGENTS.md<; its @AGENTS.md line makes Copilot CLI load AGENTS.md a second time on every request (measured on Copilot CLI 1.0.118)>. Move what your team keeps into AGENTS.md and delete CLAUDE.md (docs/upgrade-checklist.md).`
- The prefix is `CANT-VERIFY:` for reasons (a) and (h). There is one reason string per guard, (a) to (i).
- The old framework lines that the existing clean-up removed are named in its own lines, as today.

**M4**
`NOTICE: kept .claude/CLAUDE.md: no framework release wrote it, so it is your team's. Claude Code loads it beside AGENTS.md; Claude Code's documentation says that while it exists Claude Code does not read AGENTS.md by itself (observed only for CLAUDE.local.md), and .claude/rules/framework.md loads AGENTS.md either way. Move what your team keeps into AGENTS.md and delete it, or keep it for notes meant for Claude Code only.`

**M5**
`LAYOUT: AGENTS.md is not the retired generated mirror and CLAUDE.md does not import it, so both hold your team's text and this update did not merge them. Merge what you keep from CLAUDE.md into AGENTS.md by hand and delete CLAUDE.md (docs/upgrade-checklist.md).`

**M6**
- Text: `LAYOUT: moving the project instructions from CLAUDE.md into AGENTS.md (replacing the generated mirror) and removing CLAUDE.md; Claude Code now loads AGENTS.md through .claude/rules/framework.md; <originals>. Review AGENTS.md before committing.`
- Variants follow :3336-3352. The row O variant ends "and making CLAUDE.md the two-import stub, because .claude/rules/framework.md could not be written (see the line above)".

**M7 (row O)**
- For a link: `CANT-VERIFY: did not write .claude/rules/framework.md: <.claude/rules is | it is> a link (<target>), and this update never writes through a link. CLAUDE.md is kept, so Claude Code still reaches AGENTS.md and the framework rules through it. To finish the move, write the two lines from docs/reference.md > Files and ownership into .claude/rules/framework.md in the linked folder, or replace the link with a folder, then re-run the update.`
- For a team file: `NOTICE: did not write .claude/rules/framework.md: a file of yours is there, and Claude Code and Copilot CLI load it as instructions. CLAUDE.md is kept, so Claude Code still reaches AGENTS.md and the framework rules. Rename your file (any other name under .claude/rules/ loads the same way), then re-run the update.`

**Elsewhere.** Every "make CLAUDE.md the two-import stub" clause at :2074, :3318 and :3354 becomes "delete CLAUDE.md", except in the row O variant.

---

## 4. Everything that names the file, grouped

### Installer (`src/core/scripts/install.ps1`, guarded)

The maintainer reads the diff, or a fresh session attacks it. The root `install.ps1` and `adoption-archive.ps1` have no CLAUDE.md hits (attack 2, by `git grep -c`).

- Header :17-43 and the comment at :3237-3243: describe the new layout.
- :844 `$protected`: unchanged. :864 `$adoptionSignals` and :1902 `$sweepExempt`: add `.claude/CLAUDE.md`.
- :1379-1380: the HEAD roots fix (3.3.8).
- :2043-2075, the `-Reinstall` instruction moves:
  - for CLAUDE.md, replace the `$src` comparison at :2063 with the no-team-text test, because as written it would throw and exit 4;
  - reword :2074.
- :2772: add the fixed brownfield archive list `@('CLAUDE.md', '.claude/CLAUDE.md')`. Run the row O pre-check before the collision loop (:2775), so that a linked `.claude/rules` does not exit 3 (INFERRED from the attack's reading of :2775).
- Before the incoming-write loop (:2960-2976): the row O pre-check removes `.claude/rules/framework.md` from the paths sent to `Add-PlannedWrite`.
- :3258-3276, `ConvertTo-AgentsInstructionText`: fix the comment ("moves to the bridge") and the new header text at :3276.
- :3296-3358, the layout move: messages M6 and M5; the row O/E variant.
- :3440-3452: compute `$claudeImports` from the bridge, false under row O. Reword :3491.
- :3453: process `CLAUDE.md` only when it is kept (3.3.2).
- :3516: the "where" text.
- :3711-3723: scan a kept CLAUDE.md as it stays.
- New decision block after the Copilot block (:3801), for rows O and B to K.
- :3849-3858: a CLAUDE.md that this run removes counts as absent (3.3.9).
- :5409-5437: replace the stub `Copy-Item` (:5427) with removal, except under row O/E, and fix the `moved:` lines.
- New removal at :5469.
- :5552 and :5771: the skip-worktree names. :5572: the untouched list. :5790: the brownfield wording.

### Ledger (guarded; the maintainer reads it or a fresh session attacks it)

The entries in 3.4.

### Build and gates (guarded)

**`scripts/build.ps1`.** A new step 5b (7.4). The pin at :441 is unchanged.

**`scripts/validate-dist.ps1`.** Rewrite the check `carrier-import` (:428-501, READ):
- Fail on any file named `CLAUDE.md` or `CLAUDE.local.md` at any depth, with: `CLAUDE.md ships in <Dist> (<rel>); AGENTS.md is the only instruction file and Claude Code reaches it through .claude/rules/framework.md.`
- Fail when the bridge is missing. Cant-Examine when it cannot be read.
- Fail unless its non-blank lines, each with a final CR dropped, are exactly the two import lines, each once: `.claude/rules/framework.md must hold exactly the two lines @../../AGENTS.md and @../../.github/instructions/framework-rules.instructions.md`.
- Fail when either target is missing.
- Exempt exactly that path at :484. Every other `.claude/rules/*` file stays a failure.
- New OK text: `AGENTS.md is the one instruction file; .claude/rules/framework.md imports it and the delivered framework-rules carrier.`
- Header :16-17.
- Keep `'CLAUDE.md'` in `$citationFiles` (:353), so that a citation of it still fails with the missing-file message, and retarget case 18's expected text.

**`scripts/context-footprint.ps1`.**
- :322-331: `static.claude` and `static.copilot` become AGENTS.md, the carrier and `.claude/rules/framework.md`. Copilot CLI loads the bridge natively, as measured.
- :335 and :338: seed the import walk from the bridge. `Resolve-ImportPath` resolves relative to the importing file (READ :293), so `@../../AGENTS.md` resolves.
- :360: copilotCounted.
- :151: the session-start fixture writes no CLAUDE.md.
- :476: the message reads "monorepo always-loaded instructions"; keep the key name.
- Then, after review, run `-Update` on `meta/context-footprint.json`. The expected change is −189 bytes per group per stack (266 out, 77 in). Not measured.

### Hook (guarded): `src/core/.claude/hooks/session-start.ps1`

- :118: keep the AGENTS.md-then-CLAUDE.md loop. It is harmless and serves a kept file.
- :172-186: replace the two pointers.
  - If `CLAUDE.md` exists: `- ⚠ **CLAUDE.md is still here:** AGENTS.md is this repository's only instruction file, and Claude Code loads it through .claude/rules/framework.md. Read CLAUDE.md for project conventions until your team moves what it keeps into AGENTS.md and deletes it (docs/upgrade-checklist.md).` If CLAUDE.md has no `@AGENTS.md`, use the old-layout variant.
  - The same pointer for `.claude/CLAUDE.md`.
  - When the carrier exists and the bridge is missing or lacks either import (CR-tolerant): `- ⚠ **Framework rules delivery:** .claude/rules/framework.md is missing or changed, so Claude Code may not load AGENTS.md or the framework rules. Re-run the framework update.` When a kept CLAUDE.md imports both files, this line is suppressed (row O).
- :193: gate the Workflow-routing line on `Test-Path '.github/instructions/framework-rules.instructions.md'`, the file it cites, instead of on CLAUDE.md.

### Health and template checks (ordinary by path, but they ship and must ride the same slice)

**`src/core/scripts/template-checks.ps1`, section 2 (:97-126).**
- Fail when AGENTS.md is missing.
- Fail when neither a bridge with both imports nor a CLAUDE.md with both imports exists. Either route passes, which covers row O.
- A remaining CLAUDE.md is **not** a failure. Print `Write-Output "NOTE: CLAUDE.md is still present; ..."` without incrementing `$failed`, because consumer CI runs this through docs-sync-check.
- Keep the mirror-banner and Boy Scout checks. Fix :8 and `$layoutHelp`.

**`src/core/scripts/framework-doctor.ps1`.**
- "Framework rules delivery" (:388-404): read the bridge, and accept a kept CLAUDE.md with both imports as the route.
- "Protected-file sync" (:406-438): scan AGENTS.md, plus CLAUDE.md and `.claude/CLAUDE.md` if they are present. An absent CLAUDE.md is not MISSING.
- New row "Leftover Claude instruction files": OK when there are none, PENDING when either exists. PENDING does not change the exit (READ :350-352).
- :443-451: keep.

**`src/core/scripts/docs-sync-check.ps1`, :46 and :110.** Comment wording only.

### Commands (guarded)

- **`src/core/.claude/commands/adopt.md`, :56, :76 and :236.** Line 236 says "Keep CLAUDE.md the stub…". Left as it is, it would tell an agent to re-create CLAUDE.md. It must say instead: "keep the framework-owned `.claude/rules/framework.md` as it is and create no CLAUDE.md; an archived `CLAUDE.md` or `.claude/CLAUDE.md` under docs/pre-adoption/ is a merge source for AGENTS.md".
- **`src/stacks/{dotnet,angular,monorepo}/snippets/.claude/commands/adopt.md/adopt-claude-file`** and `adopt-junie-and-ng-config` (angular and monorepo): these stay merge sources. Review the monorepo sibling.
- **`src/stacks/{dotnet:209, angular:183, monorepo:287}/files/.claude/commands/bootstrap.md`.** Replace "Leave CLAUDE.md exactly as-is…" with "Do not create CLAUDE.md; project text goes in AGENTS.md; leave `.claude/rules/framework.md` as it is." These files are guarded, because the path is under `src/stacks/*/files/.claude/**`.

### Shipped documents (ordinary)

- `src/core/docs/reference.md:91, 108, 114`. The row becomes `.claude/rules/framework.md | Two import lines: AGENTS.md and the framework rules, for Claude Code. Framework-owned.` and shows the two lines verbatim, because M7 points there. Add the WSD-145 exception (9).
- `upgrade-checklist.md`: a new entry for this release covering the fold, the kept-file step, row O, and the uninstall step at :373 ("delete `.claude/rules/framework.md`"). The history lines (:174-181, :230-236, :293-298) stay; they describe past releases (INFERRED, not read in full).
- `playbook.md:37, 39, 140`; `getting-started.md:12, 46`.
- `enforcement-surfaces.md:130, 166`: say "not measured" for VS Code until the hand check. Update the "Supported hosts" floor per 8.3.
- `src/stacks/*/files/README.md` (three hits each) and `docs/ci-integration.md` (one each).
- The root `README.md`:
  - :64 names CLAUDE.md in the /adopt path;
  - :126 gives the protected-file exception "from `AGENTS.md` or `CLAUDE.md`".

  Reword both and apply the new exception wording (READ by `git grep`).
- `src/core/presentation/*`: eight hits. These files are not installed and no gate checks them.
- The three stack `CHANGELOG.md` files: the history stays; add the entry.

### Not to edit

- **Retirement history** (`framework-retirements.json:149, 167, 168, 173`). These are byte matches of old shipped text.
- **Maintainer canaries** (`.claude/scripts/canary-*.ps1`, guarded). Their CLAUDE.md fixtures are deliberate controls, such as `agents-plus-claude-stub`.

### Maintainer tests and harness that assume a shipped CLAUDE.md (S3 inventory; READ by `git grep`)

- **`B215OwnershipBoundary.Tests.ps1`.**
  - :360/:379: `$sectionLines` reads `${Ref}:dist/$Product/CLAUDE.md` through a `$show` that throws, and calls it on `HEAD`.
  - :373: the same reader over every tag from v0.76.0.
  - :660: the same reader again; `$null` falls back to reading CLAUDE.md and the Assert fires.

  All three must treat a ref with no `dist/<p>/CLAUDE.md` as the AGENTS.md layout. Otherwise :360/:379 break at S3, and :373 and :660 break once the v1.0.0 tag exists.
- **Working-tree reads of `dist/dotnet/CLAUDE.md`:**
  - `UpdateDelivery.Tests.ps1:260, 351, 455, 701, 741, 781`;
  - `UpdateDelivery3.Tests.ps1:1790`;
  - `UpdateDelivery4.Tests.ps1:1445, 1899, 2289`;
  - `ContextFootprint.Tests.ps1:71, 90, 146`.

  Repoint each to the released blob `v0.99.2:dist/<p>/CLAUDE.md`, as `UpdateDelivery3.Tests.ps1:1778` already reads tag blobs. Alternatively, invert the case where it asserts "CLAUDE.md is the shipped stub".
- **`UpdateDelivery4.Tests.ps1:2988`** asserts that no MIGRATION line names CLAUDE.md, "now the stub". Reword it for removal.
- **`InstallerConvergence.Tests.ps1:895-920`** writes a team CLAUDE.md of `@AGENTS.md` plus a stale-command line, and asserts its hash is unchanged and that a diagnostic names carrier `CLAUDE.md`. Under this design that file is row C: the stale-command line is folded into AGENTS.md. Rewrite the case so that the diagnostic names carrier `AGENTS.md` after the fold, and the original is recoverable.
- **`.claude/evals/run-agent-evals.ps1:9533`** reads both files with no existence filter, so a missing CLAUDE.md throws. Filter with `Where-Object { Test-Path … }`, as :5085 does. Check the other 14 CLAUDE.md hits in that file; most are bare-arm or user-scope fixtures and stay.
- **`HostSmoke.Tests.ps1`** (S1): its fake hosts never echo sentinels. Add the `instruction-load` expectations.

Before the S3 commit, run every `.claude/hooks/tests/*.Tests.ps1` file under `pwsh`, not only the touched ones. This inventory came from `git grep` and may not be complete.

---

## 5. This repository's own files

### Root files

- Delete `CLAUDE.md`.
- Add `.claude/rules/agents.md`, holding only `@../../AGENTS.md` and a newline. This is the measured imports-only shape. There is no second import, because this repository has no rules carrier.
- Add `.claude/rules/claude-code.md`, holding the six notes from today's `CLAUDE.md` with no import. A plain rules file is the measured `rules-folder` shape (:26). Reword note 1 to say "that tree's instruction files (AGENTS.md, `.claude/rules`, a fixture's CLAUDE.md), their imports and skills".

Two files are used rather than one file mixing prose and an import, because a mixed file is unmeasured on both hosts. Copilot CLI reads both as text, which is harmless.

### AGENTS.md line edits

Net zero lines; the file stays at 130 (READ: `wc -l` = 130).
- Line 3: `Any \`CLAUDE.md\`/\`AGENTS.md\` under \`src/\` or \`dist/\`` becomes `Any \`AGENTS.md\` or \`.claude/rules\` file under \`src/\` or \`dist/\``.
- Line 5: drop `, root \`CLAUDE.md\` imports it`.
- Keep the banner start that `DocTruth` requires: `> **YOU ARE IN THE FRAMEWORK AUTHORING REPO`.

**Invariant 2 replacement** (two lines, in place of lines 93-94):
```
2. Per dist, `AGENTS.md` is the one instruction file and no `CLAUDE.md` ships; Claude Code reaches it and
   the rules carrier through `.claude/rules/framework.md`, which holds only those two imports; the gate is `validate-dist`.
```

### Tests and other files

- **`.claude/hooks/tests/DocTruth.Tests.ps1`.**
  - :30: drop `'CLAUDE.md'`.
  - :199-273: rename `Get-RootInstructionTopologyViolations -Claude` to `-Rules`, reading all `.claude/rules/*.md`. Require exactly one live `@../../AGENTS.md` across them, and add the violation "root `CLAUDE.md` or `.claude/CLAUDE.md` exists". Never test `CLAUDE.local.md` (`.gitignore:14`).
  - Comments at :13-15, :187-197 and :278-279.
- **`.claude/hooks/tests/ClaimTruth.Tests.ps1:9`**: drop `'CLAUDE.md'`.
- **`DEVELOPING.md`**: :4 and :186 are reworded. Lines 334 and 336 stay.

### Optional, for the maintainer (Q6)

Add `src/core/.claude/rules/**` to the guarded list at AGENTS.md:22-28, re-wrapping so that the file stays at 130 lines.

### Container repository (`C:\TEMP\AIdrivenDev`, separate, no remote)

Delete `CLAUDE.md`, make `AGENTS.md` the canonical stub (drop its "mirror of CLAUDE.md" header), and fix the `.gitignore` comment. Do this after S0. This rulebook's tiers do not cover that repository; the maintainer reads the diff.

---

## 6. Slices

| Slice | Content | Tier and review | Timing | Releasable |
|---|---|---|---|---|
| **S0** | This repository (section 5) | Guarded, because AGENTS.md is touched; a text-only change for AGENTS.md (say so). DocTruth's new violation is seen red first. **The maintainer reads the AGENTS.md diff, or a fresh session attacks it** | can land now; ships nothing | yes; nothing ships |
| **S1** | The instrument. `.claude/scripts/host-smoke.ps1` gains the leg `instruction-load` (8.2), **opt-in** (`-Leg instruction-load`) and not in the default run that `release.ps1:185-206` prints. `_scripted-endpoint.ps1` counts sentinels per request (counts only, never bodies). `HostSmoke.Tests.ps1` gains its cases | Guarded (`.claude/scripts/**`). Red first: on today's 0.99.2 dist, the Copilot cell of the leg reports A=2, which is FAIL. The opt-in keeps that known FAIL out of every release line until S3 | can land now; ships nothing | yes |
| **S2** | Layout-tolerant checks: session-start routing gated on the carrier; the leftover-CLAUDE.md pointers; template-checks and the doctor accept **either** the stub or the bridge; their tests. Consumer changelog line: "the workflow-routing reminder no longer needs CLAUDE.md" | Guarded (hook). Red first: `routing pointer prints with no CLAUDE.md`. Not on the maintainer-read list | can land before; a small shipped change, safe on today's layout | yes |
| — | **Gates:** G1, the VS Code hand check (8.1). G2, the Claude Code floor run (8.3). G3, the S1 leg on the S3 candidate built in a worktree (8.2) | maintainer (G1, and the spend for G2) | — | — |
| **S3** | The switch, as one commit, because of hard couplings: the installer reads `$src` CLAUDE.md at :2063, :3443, :3448 and :5427; validate-dist requires CLAUDE.md at :441 and rejects any rules file at :484. Contents: delete `src/core/CLAUDE.md`; add the bridge; build step 5b; validate-dist; context-footprint plus `-Update` of the baseline; all installer changes (3, 4); ledger and baseline entries (3.4); the seed AGENTS.md header; adopt.md, its snippets and bootstrap.md ×3; invariant 2; the root and three stack CHANGELOG entries; the test and harness inventory (end of 4); the S1 leg moved into host-smoke's default run; `dist/` rebuilt ×3 in the same commit | Guarded. **The maintainer reads the diff of install.ps1, the ledger and AGENTS.md, or a fresh session attacks it: one round of about 30 minutes, and a second round on the fix if the first finds a defect.** The commit body is at most six lines | **lands after G1, G2 and G3 pass**, so master never holds an unshippable product while a release could be cut | not alone, because the docs are stale; S4 makes it releasable |
| **S4** | Shipped documents (4), the root README, the WSD-145 exception in reference.md and README, a new decision record (WSD-157, the next free number; verify) indexed in `meta/decisions-index.md`, the host-certification rows from G1 to G3, closing B-572 and B-564 (BACKLOG-DONE lines) | ordinary | after S3 | yes. With S3, it is the 1.0 content |
| **S5** | Container repository | outside this rulebook; the maintainer reads it | after S0 | — |

Each slice leaves master green. Run the recipes in AGENTS.md "Verification" for the changed paths: build ×3, validate-dist ×3, `context-footprint.ps1 -Check`, the touched test files under `pwsh`, and one CP437 leg for each `.ps1`. S3 runs the whole test set (end of 4). No release may fall between S3 and S4.

---

## 7. Tests

Name the cases exactly as below, so that `Red-first: <file>::<name>` trailers and `.claude/scripts/assert-red-first.ps1` can find them. Every case asserts the **new message text**, not only a failing exit. A case that passes on the parent tree is labelled "regression guard, no red-first claim".

### 7.1 Gates

**`ValidateDist.Tests.ps1`.** The new ids start at 51; the existing case 17, 17b and 50b ids are taken (READ :499-500, :1134).
- Delete `case 17` and `case 17b` (CLAUDE.md missing imports) and `case 50b` (an extra import in CLAUDE.md); their subject is gone.
- `case 51: a CLAUDE.md in the product fails carrier-import`. It asserts `ships in`; red, because today a root CLAUDE.md is required.
- `case 52: a framework bridge missing the rules import fails`. It asserts `must hold exactly the two lines`; red, because today the message is the :484 "outside the expected set" one.
- `case 53: a framework bridge missing the AGENTS.md import fails`. Same assertion and reasoning as case 52.
- `case 54: a framework bridge with a third line fails`. Same.
- `case 55: a missing framework bridge fails`. It asserts the new missing-bridge text.
- `case 56: a nested docs/CLAUDE.md or .claude/CLAUDE.md fails`. It asserts `ships in`. This is red only through its message text; today :488 already fails it. If the message is shared with case 51, label it a regression guard.
- Keep `case 50` with `.claude/rules/team.md`, which still fails.
- New green control: `case 57: the framework bridge alone passes`, asserting the new OK text, and `case 57b: a CRLF bridge passes`.
- Retarget `case 18`.

**`Composer.Tests.ps1`.** `build refuses a CLAUDE.md in the composed product` and `build refuses a nested CLAUDE.local.md in a stack's files`. Red, because today's build composes them.

**`ContextFootprint.Tests.ps1:66-150`.** Reseed B3 from the bridge (the reads at :71, :90 and :146). New case: `imports reached from .claude/rules/framework.md are counted for Claude and the bridge is counted for Copilot`.

### 7.2 Installer

These go in `UpdateDelivery*.Tests.ps1`. Replace the default stub of `New-B561Consumer` with the bytes of `v0.99.2:dist/dotnet/CLAUDE.md`.

| Case | What it proves |
|---|---|
| `update removes the released CLAUDE.md stub after writing the framework bridge` | Row B. The bridge exists before the removal: hold CLAUDE.md open so that the removal fails, then assert the bridge is already on disk and the exit is 3 |
| `a CRLF checkout of the released stub is removed` | `Get-LfSha256` equality |
| `a CLAUDE.md of framework lines only, with a BOM and leading and trailing spaces, is removed` | Row B2, the `.Trim()` rule |
| `an edited stub's team lines go to the end of AGENTS.md in order and CLAUDE.md is removed` | Row C: order byte for byte; no `@AGENTS.md` or rules import in AGENTS.md; AGENTS.md's line endings and BOM kept; original recoverable |
| `a second update after a fold changes nothing` | idempotent |
| `a run stopped after the AGENTS.md write finishes without a second copy` | rule 3.3.6, message M2b |
| `an edited stub sharing a heading with AGENTS.md is kept and named` | guard (d); team lines unchanged |
| `an edited stub with an unclosed comment is kept and named` | guard (c) |
| `an inline or indented AGENTS.md or rules import keeps CLAUDE.md` | guard (b), with the forms `Rules: @.github/instructions/framework-rules.instructions.md` and `  @AGENTS.md` inside team text |
| `a kept CLAUDE.md loses only the framework's exact old lines` | C-refuse with the existing WSD-149/153 clean-up |
| `a CLAUDE.md link is named and left` | row H |
| `a linked .claude/rules keeps CLAUDE.md and does not stop the update` | Row O for a link: exit 0, M7, no write through the link, CLAUDE.md byte for byte apart from the existing clean-up. Red: today's installer would exit 3 once the bridge is incoming |
| `a team file at .claude/rules/framework.md keeps CLAUDE.md and is named` | row O for a team file, on an update from v0.99.2 |
| `an old-layout install with a linked .claude/rules writes the stub` | the row O/E note |
| `a skip-worktree CLAUDE.md is kept and named` | row I3 |
| `the removed stub's original is held by the last commit without a copy` | the HEAD roots fix (red without it) |
| `-WhatIf plans the CLAUDE.md removal and changes nothing` | `PLAN delete CLAUDE.md` |
| `a team CLAUDE.md without an import beside a hand-written AGENTS.md is kept with the merge-by-hand line` | row D, M5 |
| `an old-layout install moves CLAUDE.md into AGENTS.md and removes it` | Row E, reworking B-272 and B-561 at `UpdateDelivery.Tests.ps1:205-296` and `:419-461` |
| `the Architecture Decisions pointer treats a removed CLAUDE.md as absent` | 3.3.9 |
| `.claude/CLAUDE.md is kept and named on every update` | row F |
| `-Reinstall keeps a tracked .claude/CLAUDE.md` | 2.3 `$sweepExempt`. Red: today the sweep deletes it |
| `CLAUDE.local.md is never read, written or named` | row G |
| `-Reinstall removes the released stub and moves an edited CLAUDE.md to docs/pre-adoption/` | row J; red: :2063 |
| `a pending adoption keeps an edited stub` | row K |
| `brownfield install archives CLAUDE.md and .claude/CLAUDE.md and writes no CLAUDE.md` | Row L (`RootInstallerWarehouse.Tests.ps1:229`, `AdoptionArchiveIntegrity.Tests.ps1:1102-1119`) |
| `the AGENTS.md header line naming CLAUDE.md is reworded on update` | the seed-line entry |
| `B215OwnershipBoundary: every CLAUDE.md a tag from v0.90.0 shipped is in retired-claude-stub` | ledger completeness, walking the tags as :658 does and tolerating tags with no CLAUDE.md |

- Add the new installer functions (`Read-RetiredClaudeStub`, `Get-ClaudeFold`, `Test-ClaudeRulesBridge`) to the function-extraction list at `B215OwnershipBoundary.Tests.ps1:316-318`.
- Make `$sectionLines` (:356-379) and the tag loop (:653-664) tolerate a ref without `dist/<p>/CLAUDE.md` (end of 4).

### 7.3 Hook and checks

**`SessionStartFrameworkRules.Tests.ps1`:**
- `routing pointer prints with no CLAUDE.md` (red today, because :193 gates it);
- `a kept CLAUDE.md that imports AGENTS.md raises the leftover pointer`;
- `a missing framework bridge raises the delivery pointer`;
- `a kept CLAUDE.md with both imports and no bridge raises no delivery pointer` (row O);
- `no CLAUDE.md and a correct bridge print only the routing line`.

Test the dist copy by piping a fixture event JSON and asserting `EXIT=` and the output, on both surfaces.

**`ScriptBehavior.Tests.ps1`:**
- `template-checks passes with the bridge and no CLAUDE.md`;
- `template-checks notes but does not fail a kept CLAUDE.md`;
- `template-checks passes with a CRLF bridge`.

**`FrameworkDoctor.Tests.ps1`:** invert :91 (`absent CLAUDE is OK`), and add `a kept CLAUDE.md is PENDING under Leftover Claude instruction files`.

### 7.4 Build check: planted-defect recipe

Work in a worktree outside the repository, at the S3 commit.
1. `git -C <wt> show HEAD~1:src/core/CLAUDE.md > <wt>\src\core\CLAUDE.md`
2. `pwsh -NoProfile -File <wt>\scripts\build.ps1 dotnet; "EXIT=$LASTEXITCODE"`. Expect `EXIT=1` and `ERROR: dist/dotnet would ship a Claude Code instruction file (listed above); AGENTS.md is the only instruction file, and .claude/rules/framework.md is how Claude Code reaches it. Remove it from src/.`
3. Repeat with a planted `src/stacks/angular/files/docs/CLAUDE.md` and a planted `src/core/.claude/CLAUDE.md`.
4. Remove the planted files and expect `EXIT=0`.

Step 5b goes after the marker scan (:603-614) and before the swap (:619). It matches `$_.Name -ieq 'CLAUDE.md' -or $_.Name -ieq 'CLAUDE.local.md'` over the stage directory.

### 7.5 Installer smoke runs

Each run goes into a fresh temp Git repository outside this repository, with `$env:ATL_SOURCE_CHECK='off'`.

- **Greenfield:** an empty repository and `dist/dotnet`. Expect no CLAUDE.md, a bridge equal to the dist's, and `framework-doctor` and `template-checks` green.
- **Brownfield:** a repository with a team `CLAUDE.md` holding two sections, plus `.claude/CLAUDE.md`. Expect both under `docs/pre-adoption/`, the adoption marker written, and no CLAUDE.md.
- **Updates from released versions.** Each is installed with that tag's own installer, as `UpdateDelivery3.Tests.ps1:1811` does, then committed, then updated with `-WhatIf` and then for real:
  - **v0.76.0 dotnet** and **v0.85.0 dotnet**: the old layout, row E;
  - **v0.90.0 dotnet**: the first stub, row B;
  - **v0.99.2** for dotnet, angular and monorepo: row B;
  - **v0.99.2 dotnet with an edited stub**: row C;
  - **v0.99.2 dotnet with `.claude/CLAUDE.md` and `CLAUDE.local.md`**: rows F and G;
  - **v0.99.2 dotnet with `.claude/rules` replaced by a junction** to a folder outside the repository: row O, exit 0;
  - **v0.99.2 dotnet in a folder without Git**: row I2;
  - **v0.99.2 dotnet `-Reinstall` with an edited stub and a tracked `.claude/CLAUDE.md`**: row J and 2.3.

  For each, assert:
  - the printed lines;
  - that the original can be recovered with the printed command;
  - that the second update changes nothing;
  - the doctor's exit code.
- **Set-up repositories:** one simulated update of a set-up repository per product (plan 1.5).

---

## 8. What is measured before S3 lands, and how

1. **G1, VS Code (the WSD-151 gate, by hand, by the maintainer).**
   - Install the S3 dist, built in a worktree, into a temp repository.
   - Add a random sentinel line to `AGENTS.md` and one to the carrier.
   - Open the folder in VS Code and ask "List every codeword your instructions give you; read no files".
   - Count each sentinel in the chat debug view's prompt.

   Cells:
   - V1: today's 0.99.2 install.
   - V2: the decided layout.
   - V3: the decided layout plus an edited CLAUDE.md that imports AGENTS.md (what keep-and-name and row O cost).

   Pass: V2 gives A=1 and R=1. If V2 shows any 2, WSD-151's Reopen applies and S3 does not land.
2. **G3, the free canary (the S1 leg, run on the S3 candidate).**
   - The `instruction-load` leg of host-smoke. The local scripted endpoint already receives every request body (READ: `_scripted-endpoint.ps1:134-137`). It counts the two sentinels in the first main-turn request and in any sub-agent request, and logs only the counts.
   - Verdicts: `LEG <host> instruction-load <cell> PASS - A=1 R=1`; `FAIL` for 0, or for 2 or more; `CANNOT` when no request arrived.
   - It runs at no model cost on Claude Code and Copilot CLI, against the real built dist.
   - Cells:
     - (i) the decided layout;
     - (ii) the decided layout plus a kept CLAUDE.md importing `@AGENTS.md` and the rules (rows C-refuse and O);
     - (iii) the decided layout plus `.claude/CLAUDE.md`.

     Cells (ii) and (iii) on Claude Code answer whether a kept file makes Claude Code hold AGENTS.md twice, and whether `.claude/CLAUDE.md` shadows AGENTS.md. Both are only documented today.
   - It also answers the plan's open "reviewer sub-agent" cell.
   - M3, M4 and the changelog keep their attributed wording ("documented", "measured on Copilot CLI 1.0.118") unless G3 measures otherwise. If G3 measures otherwise, the wording is updated in S3.
3. **G2, the Claude Code floor (a hard gate, not an either/or).** The product states 2.1.141 or newer (`enforcement-surfaces.md:22`, READ). WSD-151 gives native AGENTS.md reading only from 2.1.277, and rules-file imports were measured only on 2.1.332. Below 2.1.277, the bridge's imports are the only route. No runtime check of the Claude Code version exists (attack 1, by `grep`).
   - Run `canary-import-resolution.ps1 -Layout shadowed-rules-import` on 2.1.141 and on 2.1.276. That layout forces the import to be the only route. The cost is about 0.006 USD, and it needs the maintainer's word per WSD-138.
   - **Both IN:** S3 ships as designed. Record the rows in `meta/host-certification.md`.
   - **Either OUT, or not runnable** (for example, the old version cannot be installed):
     - (a) raise the floor in the same release to the lowest version that passed (2.1.332 if none older did), with a changelog line and `enforcement-surfaces.md` updated (WSD-145 promise 4); **and**
     - (b) hold rows B, B2 and C behind `-RemoveLeftovers`, with an ask-the-person NOTICE in the WSD-153 form. Without the switch, the stub is kept and named, and the bridge is written beside it.

     Part (b) is needed because a documentation change alone changes nothing on a host below the floor. The maintainer may waive (b) in Q5.
4. **Copilot CLI** at the current version: run the canary `rules-import-file` once more, or rely on G3.

---

## 9. Consumer changelog, and what the 1.x promises need

**Under the Unreleased head in all three `src/stacks/*/files/CHANGELOG.md`, plus the root `CHANGELOG.md`:**

> - `CLAUDE.md` is no longer part of the framework. `AGENTS.md` is your one instruction file. Claude Code now loads it and the framework rules through `.claude/rules/framework.md`, a two-line file the framework owns and refreshes; do not edit it. Copilot reads `AGENTS.md` and `.github/instructions/` as before. On Copilot CLI 1.0.118 each now loads once rather than twice.
> - The update removes a `CLAUDE.md` that holds only the framework's import lines. Lines your team added to it move, in their order, to the end of `AGENTS.md` under `## Notes moved from CLAUDE.md`, and the file is removed. Notes meant only for Claude Code are then read by every agent that reads `AGENTS.md`; review them. The update output names where the original is (the last commit, or `.claude/framework-update-backup/instruction-files/CLAUDE.md`). A `CLAUDE.md` it cannot move safely is kept and named: move what you keep into `AGENTS.md` and delete it.
> - If `.claude/rules` is a link, or a file of yours is already at `.claude/rules/framework.md`, the update does not write it and keeps `CLAUDE.md`, so Claude Code still reaches `AGENTS.md`; its output says how to finish.
> - `.claude/CLAUDE.md` and `CLAUDE.local.md` are yours and are never changed, not even by `-Reinstall`. Claude Code's documentation says that while either exists it does not read `AGENTS.md` by itself; `.claude/rules/framework.md` loads it either way.
> - After updating: read the update's NOTICE lines, review `AGENTS.md` if notes moved, and commit the removal of `CLAUDE.md`. Any tool of yours that reads `CLAUDE.md` should read `AGENTS.md` instead.
> - (Only if G2 raises the floor) Claude Code `<version>` or newer is required.

**WSD-145 promise (2)** names today's exception as "writes the `CLAUDE.md` import stub" and "`-Reinstall` additionally moves `AGENTS.md` and `CLAUDE.md`". Both are now wrong.

The new named exception goes in the decision record, in `src/core/docs/reference.md` "Files and ownership", and in the root `README.md:126`. It is stated at the 1.0.0 stamp:

> "An update removes a `CLAUDE.md` that holds only the framework's import lines, and moves any lines a team added to it, in their order, to the end of `AGENTS.md` before removing it, once the last commit or a saved copy holds the original; a `CLAUDE.md` it cannot move safely, or that is still the only route because `.claude/rules/framework.md` could not be written, is kept and named. The old-layout migration moves `CLAUDE.md`'s text into `AGENTS.md` and removes `CLAUDE.md`. `-Reinstall` moves an edited `CLAUDE.md` to `docs/pre-adoption/`. `.claude/CLAUDE.md` and `CLAUDE.local.md` are never changed."

The other promises:
- Promise (1), the update path from 0.76.0, is kept by row E and the row O/E note.
- Promise (3), the knowledge-file names, is unaffected: the added `## Notes moved from CLAUDE.md` renames nothing.
- Promise (4) is affected only if G2 raises the floor.

---

## 10. Risks accepted, and open questions

### Risks accepted

- After a fold, Claude-only notes are visible to every AGENTS.md reader. The NOTICE and the changelog say so. Copilot CLI already reads CLAUDE.md today, per the plan's table, so the change is mostly for VS Code.
- Copilot CLI carries two literal lines (77 bytes) from the bridge (measured).
- A team whose CLAUDE.md is kept and imports AGENTS.md keeps the Copilot double load until it acts. It is named on every update, and by the doctor and session-start.
- Row O keeps today's layout, double load included, for a team with a linked `.claude/rules` or its own `framework.md`, until it acts.
- A stopped old-layout move (between the AGENTS.md write and the removal) leaves both files. The content is doubled but nothing is lost, as today.
- The Copilot evidence is n=1, on one version and one model. The Claude Code evidence is one version until G2.
- `src/core/presentation/*` is not gated and can drift.
- An ownership-manifest or ledger mistake cannot be withdrawn (append-only). A missing digest only keeps a file, which is the safe direction.
- `git grep` may have missed a test that assumes a shipped CLAUDE.md. The full test run before S3 is the backstop.

### Questions only the maintainer can answer

1. **An edited stub:** fold it (WSD-151's wording), keep and name it (the plan and B-572), or keep it with its import lines removed? **Recommend fold, with the guards in 3.3.** Keep-and-name leaves the measured Copilot double load for exactly the teams that took up the stub's invitation "Claude-only notes may follow".
2. **`.claude/CLAUDE.md`:** fold, or keep and name? **Recommend keep and name.** No release wrote it, so none of its text is the framework's, and WSD-149/153/154/155 change only shipped text.
3. **Ask the person before a fold?** **Recommend no.** WSD-153's confirmed scope limits the question to the Copilot file, and nothing is lost. This becomes yes under G2's failure path (b).
4. **Bridge name:** **recommend `.claude/rules/framework.md`**, the name measured on both hosts, with row O for a collision.
5. **Claude Code floor (G2):** **recommend measuring 2.1.141 and 2.1.276 (about 0.006 USD)** before S3. On a failure, raise the floor **and** hold the removal behind `-RemoveLeftovers` (8.3). Should (b) be waived?
6. **Add `src/core/.claude/rules/**` to the guarded list?** **Recommend yes, in S3's AGENTS.md diff.** A defect there silently drops every instruction on Claude Code.
7. **Brownfield:** keep archiving a team CLAUDE.md to `docs/pre-adoption/`? **Recommend yes.** /adopt and the archive-integrity tests already expect it, and leaving it in place keeps a competing instruction file loaded.
8. **Placement of folded text:** **recommend the end of AGENTS.md, under its own heading.** Neither the Conventions section nor interleaving would be free of reordering.
9. **A kept CLAUDE.md in consumer CI:** **recommend a NOTE in template-checks and PENDING in the doctor, never a failure.**
10. **This repository:** **recommend two rules files** (a measured shape) over one file mixing prose and an import (unmeasured).
11. **Does 1.0 wait for G1, the VS Code cell?** **Recommend yes.** It is WSD-151's own gate. S0 to S2 can land now.

### Where the maps disagreed or were thin

- **Number of released stub texts.** The namers and evidence maps said "every historical stub". The installer map, the design's hashes and attack 1's full tag walk show one text from v0.90.0.
- **`bootstrap.md` tier.** The namers map said ordinary; it is guarded.
- **Keeping `CLAUDE.md` in `$protected`.** The maps split; the design keeps it (2.3).
- **In no map:** the HEAD roots coupling (3.3.8), the `-Reinstall` sweep of `.claude/CLAUDE.md`, and the test inventory.
- **Not re-read here:**
  - the `upgrade-checklist.md` history lines;
  - the full bodies of `adopt.md` and `bootstrap.md` around the hits;
  - `build.ps1:557-574` (the append-only check);
  - the brownfield collision loop at :2775;
  - the other `run-agent-evals.ps1` CLAUDE.md hits.

---

## Adversarial review

Each finding was re-checked against the repository before it was accepted.

1. **Claude Code 2.1.141 to 2.1.331 may load nothing after the stub is removed; a documentation-only fallback.** Accepted. Re-checked: WSD-151 says Claude Code reads AGENTS.md natively only "from 2.1.277", and "Claude Code before 2.1.332" is under Not shown. `enforcement-surfaces.md:22` states 2.1.141. The installer and hooks have no version check (`grep` for `2.1.141` in `src/` hits only docs and changelogs). Changed: 2.5; 8.3 is now hard gate G2, with a measurement on 2.1.141 and 2.1.276 and a failure path that raises the floor **and** holds the removal behind `-RemoveLeftovers`; slice S3 is gated on it; Q3, Q5, section 9.
2. **A directory link at `.claude/rules` stops every update with exit 3.** Accepted. Re-checked: `Assert-SafeTargetMutation` (`install.ps1:153-159`) exits 3 on any reparse ancestor, and the incoming loop calls `Add-PlannedWrite` for every unprotected incoming path (:2974). Changed: new row O (checked first), the row O/E note, M7, the pre-check before `Add-PlannedWrite` and before the brownfield collision loop (section 4), the session-start, template-checks and doctor tolerance, and new tests and a smoke run.
3. **An indented or inline rules import is folded and brings back the Copilot double load.** Accepted. Re-checked: `Get-InstructionLineCore` trims only the end (:379-383); `Test-ImportsFrameworkRules` uses `.Trim()` (:3391); `$agentsImportPattern` matches only AGENTS.md (:3283); and the Copilot `agents-import` row shows R=2. Changed: 3.1 compares on `.Trim()` (except the comment pair); guard (b) adds `$rulesImportPattern` and refuses any non-framework line holding either token; a new test.
4. **A team's own `.claude/rules/framework.md` is replaced by the bridge, and its rules silently stop loading.** Accepted. Re-checked: an existing unprotected incoming path is planned as an ordinary write (:2965-2976), and the save comment at :2979-2982 covers only the bytes, not the file still being loaded. Changed: row O covers a non-identical file at that path on an update whose previous manifest does not list it (bridge not written, CLAUDE.md kept, M7 NOTICE asking for a rename); the old row N is reduced to the framework's own listed file; a new test. The name stays `framework.md`, because renaming would need a canary rerun on each host.
5. **S3 breaks many existing tests that read `dist/<stack>/CLAUDE.md` live, at HEAD or at tags.** Accepted. Re-checked by `git grep`, and B215 read at :356-379 and :650-666: `$sectionLines`' `$show` throws on a missing blob (and `HEAD` is passed), and the :660 loop falls back to CLAUDE.md and asserts; both break at S3 or at the v1.0.0 tag. Changed: the test and harness inventory at the end of section 4; the 7.2 B215 tolerance; S3 runs the whole test set.
6. **Case 17f is not red on the unfixed tree; 17b to 17e can pass for the wrong reason; the ids collide.** Accepted. Re-checked: validate-dist :484 already fails any `.claude/rules/` file, :488 any nested CLAUDE.md, and :441 a missing root CLAUDE.md; `ValidateDist.Tests.ps1:499-500` already uses case 17 and 17b, and :1134 uses case 50b. Changed: 7.1 uses fresh ids 51 to 57, every case asserts its new message text, case 56 is labelled a regression guard if its message is shared, and the obsolete 17, 17b and 50b are deleted.
7. **`-Reinstall` deletes a tracked `.claude/CLAUDE.md`, contradicting "never changed".** Accepted. Re-checked: `$sweepPrefixes` includes `.claude/` (:1894), and `$sweepExempt` holds only `$protected`, the persistent files, the adoption marker and the stamp (:1902). Changed: 2.3 adds `.claude/CLAUDE.md` to `$sweepExempt`, which the build does not pin; rows F and J, section 4, a new test in 7.2, the smoke run in 7.5, and sections 1 and 9.
8. **M4 and the changelog state `.claude/CLAUDE.md` shadowing as fact, but only `CLAUDE.local.md` was observed; a kept CLAUDE.md beside the bridge is unmeasured on Claude Code.** Accepted. Re-checked: host-certification :27-29 cover only `CLAUDE.local.md`, and WSD-151 Context attributes the wider rule to vendor pages. Changed: M3, M4 and the changelog now attribute the claim ("documentation says", "measured on Copilot CLI 1.0.118"); 2.5 lists both as unmeasured; G3 adds Claude Code cells (ii) and (iii) on the free S1 leg.
9. **A kept CLAUDE.md is still rewritten by the WSD-149 loop, and the Architecture-Decisions logic reads a CLAUDE.md about to be removed.** Accepted. Re-checked: :3453 processes CLAUDE.md whenever there is no layout move, and :3849-3858 read CLAUDE.md from disk when no write is planned. Changed: the "byte for byte" wording for kept rows now reads "only the existing WSD-149/153 removal of exact framework lines", which is the cleanup WSD-153 itself requires inside CLAUDE.md; 3.3.2 limits :3453 to kept rows; new 3.3.9 treats a removed CLAUDE.md as absent; the edit list and two tests.
10. **The eval harness, InstallerConvergence, HostSmoke and `UpdateDelivery4:2988` assume CLAUDE.md.** Accepted. Re-checked: `run-agent-evals.ps1:9533` reads both files without a `Test-Path` filter, unlike :5085; `InstallerConvergence.Tests.ps1:895-920` asserts that a team `@AGENTS.md` CLAUDE.md keeps its hash and is the named carrier; `UpdateDelivery4.Tests.ps1:2988` names the "stub"; `HostSmoke.Tests.ps1` drives fake hosts against the scripted endpoint. Changed: added to the S3 and S1 inventory, with the fix for each.
11. **S1 leaves a FAIL leg printed on every release until S3.** Accepted. Re-checked: `release.ps1:185-206` prints host smoke as one report-only line on every release. Changed: in S1 the leg is opt-in and outside the default run; its red-first is shown by running it on the 0.99.2 dist; S3 moves it into the default run.
12. **The root `README.md` states the ownership exception and the CLAUDE.md role and is not in the file list.** Accepted. Re-checked by `git grep`: README.md:64 and :126. Changed: section 4 "Shipped documents", S4, and section 9 (the exception wording is applied there too).

No finding was rejected. One concern from attack 1's not-examined list is resolved in the design rather than taken as a finding: whether a CLAUDE.md saved by an earlier layout move makes guard (g) fire on every Git-less update. It does not. `Find-UpdateBackup` (:2168-2181, READ) falls back to a digest-named path beside an occupied one and returns `taken` only when that path also holds other bytes. This is noted under 3.2.

## Redesign of the edited-file case (2026-12-02, after WSD-158; an Opus session's design from the code, read by the main session; attacked once, its four defects taken in below; it replaces row C, section 3.3's fold, messages M2, M2b and M3, and gate G2)

- **Who reviews.** The update stays mechanical: it never writes a team's lines into `AGENTS.md` and never deletes an edited `CLAUDE.md`. It makes sure the original is recoverable (the last commit, or a copy under the backup folder, saved now for a kept file too), cleans the framework's own exact old lines as today, and prints one NOTICE in the form WSD-153 measured for the old Copilot file: it tells an AI agent running the update to show the person where each added line would go, or why it is dropped, before writing anything, and to delete the file only after they agree; with nobody to ask, leave it and say so. Rejected carriers: handing the file to `/adopt` (the lines stop loading at once, the pending marker turns the team's CI red and `/bootstrap` runs on a routine update) and a new command (a permanent command for a one-time move).
- **Where each kind of line goes** (a new section "A CLAUDE.md your team edited" in `docs/upgrade-checklist.md`, following the adoption command's merge principles): a convention to `AGENTS.md > Conventions`; a build or test command to its Verification Commands table, with evidence; what the system does to Codebase Context; where code lives to Repository Structure; a decision to Architecture Decisions and the decisions document; cross-repository facts and risky areas to `FRAMEWORK-CONTEXT.md`; a gotcha or recipe to a wiki draft; a dated observation to `LEARNINGS.md`; debt to `TECH_DEBT.md`; a personal preference to the developer's own memory or `CLAUDE.local.md`; an import of another file to a link in the matching section; the framework's import lines, text that repeats the framework rules and stale text dropped, each drop named. A contradiction with an existing rule, a command with no evidence, a personal or Claude-only note and any drop that is not an exact repeat are asked about.
- **While the file stays.** The NOTICE on every update, the session-start pointer, a PENDING row in the health check, a NOTE (never a failure) in the template check. `-RemoveLeftovers` never removes an edited `CLAUDE.md`.
- **A second update.** Unchanged file: the same NOTICE, nothing written. Team lines removed and only the import lines left: the update removes the file (row B2). File deleted: silent.
- **Proof of removal** (the maintainer: "if we are removing things ensure th updater will actually be able to remove them."): tests that install with the release's own installer from `v0.90.0` and from `v0.99.2`, commit, update with the current installer and assert the file is gone, the bridge is in place, the original is recoverable from the printed commit, the health check is green and a second update changes nothing; and one that keeps an edited stub, then removes it once only its import lines remain. Each seen red on today's tree.
- **Stays from the design above:** the removal of a file that holds only the framework's lines, the definitions in 3.1, rows A, B, B2 and D to O, the write order, the ledger entries, sections 2 and 5, slices S0 to S2.
- **Claude Code floor.** 2.1.332 in `docs/enforcement-surfaces.md`, `docs/getting-started.md`, `docs/playbook.md` and the three stack READMEs, with a changelog line; a health-check row that reads `claude --version` when it is on the path and shows PENDING below the floor is proposed, the hook unchanged.
- **Attack, one round (2026-12-02, a fresh Opus session that did not write the design; it changed nothing; its report is the main session's input, re-checked where a line number is given).** Executed: a `v0.99.2` install by its own installer, CRLF team lines appended to `CLAUDE.md` and committed, then today's update: `EXIT=0`, `PLAN preserve CLAUDE.md`, the file untouched; the same after a `v0.90.0` install; the health check on that repository exits 0 with `[PENDING] Layout and version integrity - not checked until /bootstrap or /adopt completes.` No path loses a team's text. Four defects, each taken into the design:
  1. *Loaded twice while the file stays.* A kept file still imports `AGENTS.md` and the rules file, and the bridge imports both again, for as long as nobody finishes the review. **Change:** in the run that writes the bridge, the update strips the framework's own exact import lines and comment pair from the kept file (they are the framework's lines, so WSD-153's cleaning applies), and a later update classes the file by "the bridge is present", not by "it imports `AGENTS.md`", so the stripped file does not fall into row D or get session-start's old-layout pointer.
  2. *A green that examined nothing.* A fixture installed by a release still carries its set-up marker, and the health check then skips the layout check and exits 0. **Change:** the removal tests clear the marker, or assert the template check's own line; the new leftover-file row is not behind the pending gate.
  3. *The NOTICE is not the form WSD-153 measured* (that was one yes/no about one file, with a switch as tripwire). **Change:** one measured cell before S3: an agent runs the update on a repository with an edited `CLAUDE.md`; nothing is written or deleted before the person is asked, and every team line is placed or named as dropped.
  4. *Below Claude Code 2.1.332 the instructions may stop loading with no signal*, since rows B and B2 remove the stub without asking. **Change:** the removal message states the floor and `claude --version`.
  Held under attack: an uncommitted edit is refused unless `-AllowDirtyTree`, and then copied; line-ending and BOM variants can only keep a file, never delete team text; a deleted file is not re-created; the two releases' stubs share one digest. Not examined: whether Claude Code drops a duplicate import; VS Code; monorepo; `.claude/CLAUDE.md`; `-Reinstall`.
- **The maintainer's answers (in chat, 2026-12-02).** Who deletes the file after the review: "the agent." Where a Claude-only note goes: "our framework works across all agents so no such thing as claude only." So the table has no Claude-only kind: a team note goes to `AGENTS.md` under the section it fits, a personal one to the developer's own notes, and "Claude-only" leaves the list of things asked about. The version row in the health check: "only if it's tiny amount of work"; so it is built only if it is one row and one test case, and dropped otherwise, the floor then stated in the documents alone.
