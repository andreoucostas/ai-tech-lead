---
name: done-check
description: Runs after a planned change is complete and verified, by the plan's go-ahead rule, unless the developer answered "no review". One fresh reviewer checks it against the `Done when:` lines. A request for a full review is the `review` skill.
---

# Check the finished change against its `Done when:` lines

1. **Lines.** Take the plan's `Done when:` lines as the developer approved them, word for word, numbered, and the out-of-scope line. No plan (a trivial change): no review, report nothing.
2. **Scope.** Run this last: first finish every file the change touches, the records it updates included (`AGENTS.md`, `TECH_DEBT.md`, `SECURITY_FINDINGS.md`, a changelog). List the paths this change created, edited or deleted, and the base: `HEAD` when the change is uncommitted, else the parent of its first commit. Files already changed before the go-ahead, and the developer's own edits, are not this change; leave them out. No path: report `Review: not run (no change found)`.
3. **Start one `done-check` reviewer** with the lines, the out-of-scope line, the base and the paths, and nothing else. Wait for it (foreground). On Copilot it is this repository's agent through the `task` tool, not the built-in code review.
4. **No reviewer started** (no subagent tool, the agent is not installed, or the call failed): report `Review: not run (<reason>)`. Re-reading your own change is not a review and is not reported as one.
5. **Act.** For each `unmet`, `failing input` or `out of scope` row: fix it, or tell the developer why it stands. Pass a `cannot tell` row on as it is. After a fix, run the reviewer once more on the new state; never a third time.
6. **Report one line** in the closing report: `Review: <N> lines: <a> met, <b> unmet, <c> cannot tell; <m> failing inputs`, then what is still open, or `none open` only when b, c and m are all 0 after the last run. If you wrote any file of the change after the last reviewer run, a record included, add `changed since review: <files>`.
