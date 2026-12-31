# Upgrading and removing the framework

For whoever looks after AI Tech Lead in this repository. It covers updating to a newer release, the
one-off migrations an older install may need, and removing the framework. Which files the framework
owns, and which are yours, is in [reference.md](reference.md#files-and-ownership).

## Update to the newest release

1. **See what you have and what is new.** Your installed version is in
   `.claude/framework-version.json`; it is authoritative if the protected `AGENTS.md` header
   disagrees. Read your distribution's `CHANGELOG.md` in the new release (step 3) for anything marked
   as something you must do.

2. **Leave a clean working tree.** Commit, stash or copy your changes first, including any edits to
   files the framework owns, which the update replaces. The update refuses a dirty tree; do not
   bypass that. Keep `.claude/ai-audit.log` local rather than committing it (see
   [Migrations](#migrations-from-older-installs) if Git tracks it).

3. **Get the newest release, outside your repository.** Install from a release tag, never from
   `master`, which carries unreleased work stamped with the previous version:

   ```powershell
   git clone https://github.com/andreoucostas/ai-tech-lead.git C:\src\ai-tech-lead
   git -C C:\src\ai-tech-lead checkout "$(git -C C:\src\ai-tech-lead describe --tags --abbrev=0)"
   ```

   With an existing clone, fetch its tags and check out the newest instead. The installer checks the
   clone against its remote and stops if a newer release exists.

4. **Preview.** The installer finds your distribution from `.claude/framework-version.json`:

   ```powershell
   pwsh -NoProfile -File C:\src\ai-tech-lead\install.ps1 -WhatIf C:\path\to\your-repo
   ```

   The installer needs PowerShell 7; under Windows PowerShell 5.1 it stops with one line and changes
   nothing. Review every `PLAN` line, especially `replace` and `delete`, and inspect
   `create`. A preview lists file operations only: it is not a content diff, does not compare final
   settings, and does not prove the real update will pass. It runs the same Git checks as the real
   update, but only reports a refusal: on a tree the update would refuse (uncommitted changes, say)
   it prints `dry run: the real run would refuse: ...` and exits 4 instead of 0, and a `-Stack` that
   differs from the stamp's stack is refused the same way (`-AllowStackChange` moves to the other stack
   on purpose; the files only the old stack shipped stay in place, unowned). A protected path
   that is missing receives a template; if one of your populated files is unexpectedly missing,
   recover it before applying rather than accept a placeholder as project policy.
   If the preview prints a `NOTICE:` line saying it kept `.github/copilot-instructions.md`, decide before
   you apply whether that file goes (see [Migrations](#migrations-from-older-installs)). The update
   tells an AI agent running it to ask you, not to decide, and not to add `-RemoveLeftovers` unless you say
   yes. On Claude Code, in six headless runs, the agent ended by asking every time; Copilot has not been measured.

5. **Apply.** Run the same command without `-WhatIf`. Keep the preview and apply output, and act on
   every line it prints (see [What the installer's messages ask of you](#what-the-installers-messages-ask-of-you)).

   **`-RemoveLeftovers`:** in what is yours, an update changes on its own only text inside `AGENTS.md`
   or `CLAUDE.md` that is byte for byte what an earlier release shipped there (and, the first time it
   meets an `AGENTS.md` that is still the generated copy, moves `CLAUDE.md`'s text into it; see
   [Migrations](#migrations-from-older-installs)), and removes folders on retired paths that hold no
   file. A whole file the framework no longer uses, but that one of your team's tools may still read, it
   keeps and names in a `NOTICE:` line, in the preview too; today that is only a
   `.github/copilot-instructions.md` the framework shipped or generated (see below). Whether such a file
   goes is your decision: the update tells an AI agent running it to ask you and to pass the switch only
   on your yes. To remove the file, apply the update with `-RemoveLeftovers`; if you already applied it without
   the switch, commit, then run it again with the switch. The file goes once the last commit or a saved
   copy holds it. On a first install, a brownfield install or with `-Reinstall` the switch removes
   nothing, and a line says so; so does an update that finds nothing for it. `-Reinstall` keeps such a
   file and names it as an update does; to remove it, commit the reinstall, then run a plain update
   with `-RemoveLeftovers`.

   **When the update refuses and names `-Reinstall`:** your install is older than any release the
   installer can clean up after, so a plain update would leave the old hooks, commands and settings
   beside the new ones. Commit everything, then re-run with `-Reinstall` (preview it with `-WhatIf`
   first). It deletes every file Git tracks under `.claude/` (except `.claude/ai-audit.log`),
   `.github/instructions/`, `.github/chatmodes/`, `.github/skills/`, `.agents/skills/` and
   `tests/hooks/`, plus every file this release or its retirement list names, then installs the
   release fresh. Your `AGENTS.md` and `CLAUDE.md`, which an old release wrote in its own format,
   move to `docs/pre-adoption/` and this release's `AGENTS.md` takes their place (no `CLAUDE.md` is written): the installer then names
   `/adopt` as the next step, which merges your project text into the new `AGENTS.md` for you to
   review. It refuses while an earlier adoption's `docs/pre-adoption/AGENTS.md` or `CLAUDE.md` is
   still there (move it out and commit that first), and leaves both files in place, saying so on a
   `LAYOUT:` line, while an adoption is still pending. What your team wrote in the other protected files,
   files Git does not track, and your own files outside those folders stay; an old seeded file you never
   edited, and an old seed line in one you did, get this release's text as in an update (the two items
   on old seeded files below). It refuses a file whose bytes your last
   commit does not hold. It writes no backup: your
   last commit holds what it deleted, and it prints that commit's id with the commands to bring
   files back. Team skills, commands and hooks kept under
   `.claude/` are deleted with the rest; restore the ones you want from that commit. It refuses a
   tree with uncommitted changes and cannot be combined with `-AllowDirtyTree`.

6. **Reconcile your settings.** `.claude/settings.json` is shared: the update saves the file as it
   was to `.claude/.state/settings.json.pre-update` (Git ignores it, so it exists on one machine
   only), refreshes the file, and carries every top-level
   key of it that the release does not define (`permissions`, `model`, `statusLine` and the like)
   into it, unchanged and after the release's own keys. Inside `env` and `hooks` it carries what is
   yours the same way: each `env` variable the release does not set, and each hook entry whose
   command no release of the framework registered, kept under its event and matcher (in the
   release's group of that matcher when it has one, else in your own group). A `NOTICE` names what
   it carried: keys, variables by name, hook entries by event and matcher. For a value both define
   (`defaultShell`, an `env` variable the release sets) the release's wins, and a `NOTICE` names
   each one of yours it replaced, an `env` variable by name and never by value. A hook entry that
   runs a command the framework shipped is the framework's, and the release's entries replace it with
   your edits in it. The update compares those entries in your file, as a whole, with the ones the
   release your `.claude/framework-version.json` names shipped, and a `NOTICE` names each event and
   matcher where they differ (a raised timeout, a narrowed matcher, a copy, a removed group); when the
   stamp names no release it knows, one `NOTICE` says they differ. Make a change of your own as an
   entry with a command of your own. A key
   or `env` variable an earlier release set and this one no longer does is dropped, not carried, and
   named. If the installer could not
   read your copy as strict JSON (a comment, a trailing comma, an empty file, two keys that differ
   only in case) it carries nothing and says so on a `NOTICE`: re-add your keys from the backup by
   hand. A key you later delete from the file stays deleted, because the next update reads the file
   as it then is. Commit the result: your teammates get the carried keys from your commit, not from
   the backup.

   **Where your other old files are.** Except for the settings, an update saves no copy of a file
   your last commit holds as it is on disk. Each `NOTICE` about such a file it replaced (a file of
   yours at a path the framework now owns, a skill, the moved `CLAUDE.md`) names that commit and the line that gives
   the file back: `git -C <repo> show <commit>:./<path>` prints it, or, where Git writes the file
   with other line endings than it stores (`core.autocrlf`), `git -C <repo> checkout <commit> -- <path>`
   puts it back as it was. A `recover from Git:` line
   says how to list what changed (`git diff --stat <commit>`) and restore a file
   (`git checkout <commit> -- <path>`). Only a file that commit does not hold is copied: one you
   gitignored, one Git is told not to see the changes of (skip-worktree or assume-unchanged), one
   with uncommitted edits (`-AllowDirtyTree`), or any file in a folder without Git. Those copies go
   to `.claude/framework-update-backup/`, which Git ignores. Copies an older release left there
   stay until you delete them; keep what you need first.

7. **Check the version stamp in `AGENTS.md`.** An update copies `version` and `applied` from
   `.claude/framework-version.json` into the header comment at the top of `AGENTS.md` and says so on a
   `NOTICE:` line; nothing is copied by hand. Only when the header is not in the shape the framework ships
   (a first line `<!--`, a line `ai-tech-lead-framework`, then `version:` and `applied:` lines before
   `-->`, all in the first 10 lines) does the update leave it and say so on a `NOTICE:` line: copy the two
   fields into the header by hand. Do not replace a populated `AGENTS.md` with the template.

8. **Verify, review, commit.** From your repository root:

   ```powershell
   pwsh -NoProfile -File scripts/framework-doctor.ps1
   pwsh -NoProfile -File scripts/docs-sync-check.ps1
   ```

   Resolve every finding, or anything it could not examine, before calling the update verified. These
   check the framework's state, not your application, and not that a client actually reads the rules
   ([enforcement-surfaces.md](enforcement-surfaces.md) covers that). Review the full diff and commit it.

An update never runs `/bootstrap`. If adoption or bootstrap is still pending, finish that workflow
rather than deleting its marker.

## What the installer's messages ask of you

- **`MIGRATION`**: a file of yours still uses an old layout or names a retired framework path. Follow
  the instruction on that line; the installer did not change your file.
- **`CANT-VERIFY`**: the installer could not examine something it needed to. Resolve it and re-run.
- **`NOTICE`**: advice. Some notices are valid to keep, such as a dependency you intend to keep:
  record the uncertainty rather than deleting files to silence it.
- **A non-zero exit:** 2 means the target is not a directory or is the framework's own repository; 4 means a
  check stopped it, usually before any change; 3 is a refusal or a copy that stopped part-way. Read the
  message: if it says files were written or "every other step is done", the tree changed, so follow its
  re-run line. Otherwise resolve the cause before retrying. A collision with a legal file can refuse a
  preview or an update; follow its message rather than changing ownership markers.
- **`LAYOUT:`** reports how the instruction files were arranged; see the migrations below.

## Migrations from older installs

Most updates need none of these. Do each only when its condition holds.

- **A `CLAUDE.md` your team edited.** From 1.0.0 no `CLAUDE.md` ships: `AGENTS.md` is the one instruction
  file, and Claude Code loads it and the framework rules through `.claude/rules/framework.md`, a two-line file
  every update refreshes (do not edit it). An update removes a `CLAUDE.md` that holds only the framework's
  own import lines (its stub). One your team wrote in is **kept**: the update writes none of its lines anywhere
  and deletes nothing you wrote. It makes the original recoverable (the last commit, or a copy under
  `.claude/framework-update-backup/instruction-files/CLAUDE.md`, also where the repository has no Git),
  drops from it only the framework's own exact import lines and comment (the bridge imports the same
  two files, and a kept import would load each twice), and prints one `NOTICE:` on every update, while the
  session start and the health check (`Leftover Claude instruction files`, pending, never a failure) say
  the file is still there. Claude Code 2.1.332 or newer is needed to read `AGENTS.md` through the bridge
  (`claude --version`). Review the file once, then delete it:

  1. For each line or block, decide where it goes, following the adoption command's merge rules, and show
     your decision before anything is written. Nothing here is Claude-only: every agent reads `AGENTS.md`,
     so a note for the team goes there, under the section it fits.

     | The line is | It goes to |
     |---|---|
     | a convention | `AGENTS.md` > Conventions |
     | a build or test command | `AGENTS.md` > Verification Commands, only with evidence (where it is run, what it printed) |
     | what the system does | `AGENTS.md` > Codebase Context |
     | where code lives | `AGENTS.md` > Repository Structure |
     | a decision and its reason | `AGENTS.md` > Architecture Decisions, and `docs/architecture-decisions.md` |
     | a fact about other repositories, or a risky area | `FRAMEWORK-CONTEXT.md` |
     | a gotcha or a recipe | a wiki draft under `docs/wiki/` (`/remember-for-team`) |
     | a dated observation | `LEARNINGS.md` |
     | debt | `TECH_DEBT.md` |
     | a personal preference | the developer's own notes: `CLAUDE.local.md`, or the agent's own memory |
     | an import of another file | a link to that file in the section that matches |
     | the framework's import lines, text that repeats the framework rules, stale text | dropped; name each drop |

  2. Ask the person about: a line that contradicts a rule already in `AGENTS.md`, a command with no
     evidence, and any drop that is not an exact repeat of text already there. Do not guess.
  3. Write the lines into `AGENTS.md` (or the file the table names), then delete `CLAUDE.md`, only after
     the person agrees. An AI agent running the update does the delete itself after that yes. With nobody to ask, it leaves
     the file and says so.

  A `CLAUDE.md` with only whitespace or only the import lines left is removed by the next update.
  `-RemoveLeftovers` never removes an edited `CLAUDE.md`. `.claude/CLAUDE.md` and `CLAUDE.local.md` are
  yours and are never changed, not even by `-Reinstall`; Claude Code's documentation says that while either
  exists it does not read `AGENTS.md` by itself, and `.claude/rules/framework.md` loads it either way. If
  `.claude/rules` is a link, or a file of yours is already at `.claude/rules/framework.md`, the update does not
  write the bridge and keeps `CLAUDE.md` as Claude Code's route; its output says how to finish.

- **An old seeded file you never edited.** `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, `LEARNINGS.md`,
  `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md`, `docs/architecture-decisions.md`, `docs/wiki/INDEX.md`
  and `.claude/guard-allowlist.txt` are created once. An update now replaces one whose text, line endings
  aside, is exactly a text an earlier release shipped there, so nothing in it is yours, with this
  release's text, and a `NOTICE:` line names it and where the original is (the last commit, with the
  `git show` line that prints it, or a copy under `.claude/framework-update-backup/seed-files/`). To keep
  the old text, restore it and change any line: a file that differs from every released text, by one
  character or more, is never replaced, and the update says nothing about replacing it. A file the update cannot write is kept and
  named on a `CANT-VERIFY:` line. `-Reinstall` replaces such a file too, when your last commit holds it as
  it is on disk. It saves no copy, so a file that commit does not hold (Git ignores it, or is told not to
  see its changes) is kept and named on a `CANT-VERIFY:` line; commit the reinstall and run the installer
  again without `-Reinstall`, and that update saves a copy and replaces it. A first install does not do this.

- **An old seeded file you edited keeps a line an earlier release shipped there.** An update now
  rewrites such a line to this release's wording when it is exactly what an earlier release shipped
  there and nothing else of the file changes: the two `/security-review` lines at the top of
  `SECURITY_FINDINGS.md` and its `Findings` placeholder row, the `CLAUDE.md` line at the top of
  `FRAMEWORK-CONTEXT.md` and of `docs/architecture-decisions.md`, the two lines at the top of
  `FRAMEWORK-CONTEXT.md` that named the package table, the opening line of
  `docs/wiki/INDEX.md`, and in `AGENTS.md` the old placeholder lines under `Codebase Context`,
  `Repository Structure` and `Conventions`, the old `Common Tasks` opening, `/bootstrap`, `add-tests` and
  `dependency-audit` lines, the `Registers` line that named `/security-review`, and the comment line
  under `Architecture Decisions`. The two `CLAUDE.md` lines of `FRAMEWORK-CONTEXT.md`
  and `docs/architecture-decisions.md`, in a file you edited, change only once the `## Architecture
  Decisions` section is in `AGENTS.md` and no longer in `CLAUDE.md`, each read outside code fences: the
  same update moves it there, or you merged by hand. Before that they stay as they are, with nothing said
  about them; where the update prints a `LAYOUT:` line, that line names the merge that is waiting, and
  where it prints none the lines simply wait until the section has moved. A later update rewrites them
  once it has. This waiting applies only to
  lines inside a file you edited: a file that is still exactly a released text is replaced whole with this
  release's text in any layout (see the item above), also while a `LAYOUT:` line still asks for the merge,
  so until you merge it names `AGENTS.md` ahead of you. A `NOTICE:` line names each file, how many lines changed
  and where the original is, as that line says: the last commit, or a copy under
  `.claude/framework-update-backup/seed-files/`. By hand
  stays only a line your team reworded, which the update leaves and does not mention; a line inside a
  fenced block or in another section; a shipped line a line of yours leans on, which a `NOTICE:` line
  names; and a mention your team wrote, which a `MIGRATION:` line names (it names the file that will
  hold the text, `AGENTS.md` after the layout move, and never asks for a change the update made).
  A team's own `## Detected Framework Packages` section in `FRAMEWORK-CONTEXT.md` is left as it is
  and can be deleted.
  A real update whose clean-up leaves things in place ends its summary with `the clean-up of old framework
  text and copies left <n> item|items in place, named above (<by kind>); each line above that names one
  says what to do with it.` It counts only what that clean-up left; a retired file kept because you
  changed it has its own `CANT-VERIFY:` line and is not in the count, and neither are `MIGRATION:` lines
  or the `LAYOUT:` line. `-Reinstall` rewrites these lines too, outside `AGENTS.md` (which it replaces),
  when your last commit holds the file as it is on disk, and otherwise keeps the file and names it on a
  `CANT-VERIFY:` line; a `CLAUDE.md` it moves to `docs/pre-adoption/` or deletes counts as gone, so the
  two `CLAUDE.md` lines change in the same run. It prints no summary count. A first install does not do this.

- **`AGENTS.md > Conventions` holds a rule an earlier `/bootstrap` copied from `docs/defaults.md`.**
  An earlier `/bootstrap` could copy its release's greenfield defaults into `Conventions` word for
  word, such as "every injected service is depended on through an interface (SOLID mandatory)". This
  release words most of those rules otherwise and no longer sets some. An update now gives a line that
  is byte for byte such a rule this release's line from `docs/defaults.md`, or removes it where this
  release sets none, and leaves every other line; a `NOTICE:` line counts the lines, says where they
  came from and where the original is (the last commit, or a copy under
  `.claude/framework-update-backup/instruction-files/`). A rule your team reworded, by one character or more,
  is never changed; one with a line of yours indented under it stays as it is and a `NOTICE:` line names
  it. To keep an old rule, reword it, or restore it from the commit the `NOTICE:` line names and reword
  it: the next update leaves it. A first install does not do this.

- **`.claude/ai-audit.log` is tracked by Git.** From the repository root, run
  `git ls-files -- .claude/ai-audit.log`. A non-zero exit means tracking could not be examined;
  resolve that first. If it prints the path, add `ai-audit.log` to `.claude/.gitignore`, then run
  `git rm --cached -- .claude/ai-audit.log`, which keeps your local file. If Git refuses, inspect the
  staged and working copies rather than forcing the removal. Commit the ignore change and the removal
  together with intended work. This stops future telemetry commits; it does not remove history. An old
  log header may still say to keep the file in version control: this guidance supersedes it.

- **`SECURITY_FINDINGS.md` has a `File:line` or `Description` column.** A register created before
  0.52.1 has the old layout, and `/security-gate` will not write to it: its verdict ends
  `Recorded: none (legacy schema)` and the finding stays in the chat. Old rows may hold more than the
  register now allows, so a person with authority over security incidents first reads every row in
  all three tables, removes or redacts any that records a credential or names a secret's location or
  any part of it, and handles that incident outside Git (rewriting the file does not remove it from
  history). Then replace the findings table's two header lines with:

  ```markdown
  | ID | Severity | Category | Affected area (redacted when sensitive) | Repository-safe summary | Discovered | Due | Status | Owner role/team (optional) | Internal reference (optional) | Resolved |
  |----|----------|----------|-----------------------------------------|-------------------------|------------|-----|--------|----------------------------|-------------------------------|----------|
  ```

  In each row, `File:line` becomes the path without its line number, `Description` one sentence
  naming the defect and the fix, and `Assigned` an owning role or team; add an empty
  `Internal reference (optional)` cell before `Resolved`, and keep each row's ID, dates and status.
  Give `Accepted risks` and `Resolved findings` the headers in the new release's
  `SECURITY_FINDINGS.md` and map their rows the same way; a resolved row's area is the path its fix
  touched, and its `Fix PR` moves to `Internal reference (optional)` or is dropped. Commit the
  register, then re-run `/security-gate` on the change whose finding was not recorded.

- **`.claude/rules/framework.md` is not delivering the framework rules, or `AGENTS.md` still holds old copies of the
  framework rules.** An update now removes these itself: a `Verification Rules`, `Leanness`, `SOLID`
  or `Agentic Workflow` section of `AGENTS.md` (or of a kept `CLAUDE.md`) whose text
  is exactly one an earlier release shipped goes, a `NOTICE:` line names each one and where the
  original is, and nothing else in the file changes. It removes nothing while the rules do not reach Claude Code
  (the update could not write the bridge and `CLAUDE.md` lacks the line below). The hand step is for what it left, each named in a `CANT-VERIFY:` line: a section that
  differs from every shipped copy, or a file it could not check. Where the bridge could not be written, make sure `CLAUDE.md` has this line:

  ```markdown
  @.github/instructions/framework-rules.instructions.md
  ```

  Do not edit that framework-owned file. Compare only the four old framework headings, keep deliberate
  project-specific additions, and remove only the superseded framework copies. Keep `Conventions` and
  `Boy Scout Rule`; neither is one of the four headings. Do not remove customised sections wholesale.

- **The old Boy Scout mandate.** An update now rewrites each line of the `Boy Scout Rule` section
  that is exactly one an earlier release (0.76.0 or later) shipped and today's template words otherwise:
  the opening line, the `Always apply` heading and the numbered items get the current text (an item
  keeps its number), and the "Apply only entries whose technology exists here" line and the
  **When to skip** paragraph go; a `NOTICE:` line says what changed and where the original is. A line
  your team reworded stays, and so does the same text outside that section (the section ends at the
  next `## ` or `# ` heading). A shipped line also stays, named in a `NOTICE:` line, when a line of
  yours leans on it with no empty line between: one right under it that is indented, or that is not
  itself a list item or heading, or one right above a shipped paragraph line (the opening line, the
  "Apply only entries" line, the **When to skip** paragraph). A list item or heading of your own right
  under a shipped item does not keep it, and only the lines right next to it are looked at. To keep an
  old line on purpose, put it back with any change of wording: a line whose wording differs from the
  shipped text is never changed (trailing spaces, an item's number and the spaces after it are not
  wording), and a line put back word for word is rewritten again by the next update. The hand step
  is for those lines. This BEFORE text is an example, not an exact match; inspect your own wording and keep the team
  mandates and numbered items you intend:

  ```markdown
  When touching any file, leave it cleaner than you found it.
  ### Always apply (low-effort, low-risk — do these on every touched file):
  **When to skip**: ... add a comment `// TODO: Boy Scout skipped — [reason]` ...
  ```

  Change it as one unit; changing only the introduction leaves contradictory instructions. To adopt the
  shipped boundary on outcome, compatibility and verification, use:

  ```markdown
  **Bug-fix scope.** See the framework-owned workflow scope.
  ### Always apply (low-effort, low-risk — subject to Bug-fix scope above):
  ```

  Remove the old skipped-cleanup TODO requirement. This keeps bug-fix cleanup within the requested
  outcome, caller or extension compatibility, and meaningful verification; it neither requires copying
  every fresh-template convention nor erases a stricter policy your team keeps on purpose.

  An older Boy Scout interface item may still end "are required by SOLID/DIP even with one
  implementation; never inline those". The framework rules no longer require an interface or
  abstraction for every service. An update replaces an exact copy of that item with the text below,
  keeping its number, and says so in a `NOTICE:` line. If your team keeps that rule on purpose, put
  the old line back with any change of wording, since an exact copy is replaced again by the next
  update. For an item your team reworded, which the update leaves, keep the item's number
  and replace its text with:

  ```markdown
  Inline single-consumer interfaces or abstract bases that are not a project-evidenced DI service seam — per Leanness. Preserve an existing project boundary when its evidence or correctness need requires it.
  ```

- **Instructions still in `CLAUDE.md`.** When `AGENTS.md` is still the generated copy, the first
  update to this layout moves `CLAUDE.md`'s text into `AGENTS.md` and removes `CLAUDE.md` (the bridge `.claude/rules/framework.md` gives Claude Code `AGENTS.md`),
  and the `LAYOUT:` line names the commit that holds both originals (an original that commit does
  not hold as it is on disk is kept under `.claude/framework-update-backup/instruction-files/`); review the moved
  `AGENTS.md`'s opening note. If the `LAYOUT:` line reported a hand-written `AGENTS.md`, merge
  `CLAUDE.md`'s content into it and delete `CLAUDE.md`. Give the merged
  `AGENTS.md` the template's **Framework rules** line as the second line of its opening note, so agents
  that read only `AGENTS.md` find the framework rules:

  ```markdown
  > **Framework rules** (Verification Rules, Leanness, SOLID, Agentic Workflow) are in [.github/instructions/framework-rules.instructions.md](./.github/instructions/framework-rules.instructions.md). If your agent has not already loaded that file, read it before planning or editing.
  ```

- **`.github/skills/` exists.** Releases 0.76.0 to 0.81.0 copied every skill under `.claude/skills/` to
  `.github/skills/` with `scripts/sync-agent-files`, which the framework retired in 0.82.0; the health check
  (`scripts/docs-sync-check.ps1`) fails while `.github/skills` holds a file, because a copy there can
  shadow the skill. An update removes a file there that is byte for byte the file at the same path under
  `.claude/skills/`, once the last commit or a copy under `.claude/framework-update-backup/github-skills/`
  holds it, and a `NOTICE:` line names it and where the original is, as that line says: the last commit
  or the saved copy; the emptied folders go with it. A file that is not such a copy stays byte for byte
  and a `NOTICE:` line names it: one that was edited, one with no counterpart under `.claude/skills/`,
  and a copy that is identical to its original but that the update cannot open for writing (it names the
  reason). Move what your team uses under `.claude/skills/`, or delete it. If `.github/skills` is itself a
  symbolic link or a junction, the update does not read it or follow it, and one `NOTICE:` line says so
  (a `.github` that is itself a link makes the update stop with an error, as before): `scripts/docs-sync-check.ps1` fails while it is there, so move any skill you
  still use from behind it under `.claude/skills/`, then remove the link. A folder the update could not read in full (nested deeper than it reads) is named in one `NOTICE:` line and counted as one item. `-Reinstall` does not look for
  copies: its own sweep deletes every file Git tracks under `.github/skills/`, copies and your own files
  alike, names them in its summary and leaves them in the commit it names as HEAD; a file Git does not
  track there stays, and a link there makes it stop with an error before anything is deleted.

- **A sentence of yours names `/generate-copilot` or `scripts/sync-agent-files`.** The command (retired in
  0.90.0) and the script (retired in 0.82.0, named with or without `.ps1`) have no successor. The update
  does not edit your text; a `MIGRATION:` line names the file, says the framework retired the command
  (or the script) and that it has no successor, and asks you to remove the sentence or say what your team
  does instead.

- **The health check fails on a hazard row.** A row in `FRAMEWORK-CONTEXT.md > Known Hazard Areas` written
  by set-up before 0.78.0 has no file path, and `scripts/docs-sync-check.ps1` runs `hazard-check.ps1`, which
  prints `FAIL: hazard row must include at least one exact resolving repository-root-relative path:` and
  the row's first cell. Put a path that exists in that cell, or refresh the set-up with `/rebootstrap`.
  The update does not change these rows.

- **`.github/copilot-instructions.md` exists.** Releases up to 0.89.2 shipped this file, and their
  `/generate-copilot` rewrote it from your instruction file; the framework no longer ships, refreshes
  or checks it. GitHub documents that Copilot loads it on every request, beside `AGENTS.md` where
  Copilot reads that file too (VS Code chat, the Copilot CLI, the cloud agent, code review on
  GitHub.com), so rules in it may compete with the current ones. GitHub also lists Copilot Chat on
  GitHub.com and in Visual Studio, JetBrains IDEs, Eclipse and Xcode, and Copilot code review in VS
  Code, Visual Studio, JetBrains IDEs and Xcode, as reading it and not `AGENTS.md`, so a team that uses
  one of those may rely on it. An update therefore keeps a copy whose text, line endings aside, is one
  a release shipped, and a copy that only opens with "When generating code in this repo, follow these
  rules." or carries a `<!-- GENERATED by /generate-copilot` comment (it may hold your team's edits),
  and names it in a `NOTICE:` line on every update and in every preview. Whether it goes is your team's
  decision: the update tells an AI agent running it to ask you, and not to pass `-RemoveLeftovers`
  unless you say yes. To remove it, apply the update with `-RemoveLeftovers` (after an update already applied
  without it: commit, then run it again with the switch): the file goes once the last commit holds it
  or a copy is saved under `.claude/framework-update-backup/instruction-files/`, and a `NOTICE:` line
  says where. To keep it, do nothing, and the next update names it again; to keep a file there that no update names as the
  framework's, replace its first line and any such comment, and bring its rules up to date. Any other
  file there is yours: the update keeps it and names it in a `NOTICE:` line, and `-RemoveLeftovers`
  never removes it; keep it in step with `AGENTS.md` or delete it.

## Remove the framework

The installer wrote only inside your repository and changed no Git configuration.

1. **Nothing changed since the install (or update) commit?** Revert that commit and stop. It leaves
   `.claude/ai-audit.log`, and `.claude/.state/` if present, for you to delete by hand.
2. **Otherwise,** delete every path that `framework-ownership.json` (at the repository root) marks
   `framework-owned/overwritten`; the list includes both manifests, `.claude/framework-version.json`,
   `.claude/.gitignore` and `.github/hooks/hooks.json`. Paths marked `consumer-owned/protected` are yours
   to keep or delete; they may still hold template text. A brownfield install moved your earlier files
   to `docs/pre-adoption/`; move back what you want. `.claude/framework-update-backup/` holds an
   update's backups and is not needed after.
3. In `.claude/settings.json` (shared with you), remove every entry under `hooks` whose command names
   `.claude/hooks/`, and the framework's `_comment`, `env` and `defaultShell` unless you use them; keep keys of
   your own, and delete the file if nothing of yours is left. If you added your own hooks to
   `.github/hooks/hooks.json`, restore the file from Git and remove only the entries naming `.claude\hooks\`.
   Do steps 2 and 3 yourself: the write guard refuses an agent's file-tool change to the hook files and to
   its own entry in `.claude/settings.json`.
4. Delete `.claude/rules/framework.md`, the framework's two-line bridge (it imports `AGENTS.md` and the framework rules). In a
   `CLAUDE.md` you kept, remove the framework's import lines too, if one is still there.
5. Delete `.claude/.state/` and `.claude/ai-audit.log`, then any directory left empty.
6. Check: `git grep -n ".claude/hooks/"` (PowerShell: `git grep -n '.claude/hooks/'`) prints nothing.

`.claude/.state/settings.json.pre-update` still holds the framework's hook registrations, so restoring it
brings them back; copy only your own entries from it.
