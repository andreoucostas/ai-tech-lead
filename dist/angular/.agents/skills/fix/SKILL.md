---
name: fix
description: "Bug-fix workflow: diagnose and reproduce first, use a red regression test when an evidenced harness exists, apply the minimal fix, and Boy Scout the blast radius only. Invoke for bugs, crashes, failing tests, and regressions."
argument-hint: "[bug description or failing test]"
---

Read `AGENTS.md` and `.claude/commands/fix.md` in this repository, then execute the fix workflow defined there for the bug below.

`.claude/commands/fix.md` is the single source of truth. Follow it exactly: diagnose the root cause → write a failing regression test FIRST where supported → apply the minimal fix → derive and run only evidence-supported **build**, **test**, **format**, **lint**, **migration/deploy**, and **data-validation** commands (report unavailable categories as **not available**) → Boy Scout within blast radius → report.

Do not skip reproduction before the fix. Use a red-first regression test when an applicable repository-evidenced harness exists; otherwise use the strongest evidenced validation, report tests as **not available**, and do not introduce a foreign harness solely for this fix.

## Bug

Typed after `/fix`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

The bug is the text after `/fix`, or the bug the developer reported: symptoms, reproduction steps, expected versus actual. Use it wherever `.claude/commands/fix.md` refers to the command's arguments. If there is none, ask for it.
