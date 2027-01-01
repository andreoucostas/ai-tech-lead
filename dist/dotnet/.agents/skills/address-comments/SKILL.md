---
name: address-comments
description: "Check open PR review comments against code, propose Fix/Decline/Defer/Ask per claim, and apply fixes. Use for 'address the review comments' or 'fix the PR comments'."
argument-hint: "[PR or comments]"
---

Read `AGENTS.md` and `.claude/commands/address-comments.md` in this repository, then execute the address-comments workflow defined there for the pull request below.

`.claude/commands/address-comments.md` is the single source of truth. Follow it exactly: get every open comment → check each claim against the code → post the triage table (Fix, Decline, Defer, Ask) → make the Fix rows → report one line per claim.

## Pull request

Typed after `/address-comments`, as this host passed it: "$ARGUMENTS". Empty quotes mean nothing was typed. A placeholder still showing in the quotes means the host did not fill it in: read the developer's message instead.

The pull request is the text after `/address-comments`, or the one the developer named or pasted. Use it wherever `.claude/commands/address-comments.md` refers to the command's arguments. If there is none, use the current branch's pull request.
