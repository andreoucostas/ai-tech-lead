# Testing programme: design for B-597 to B-602 (2026-12-06; draft 2, after one attack round by two fresh sessions)

## In plain words

The first team plans and codes fast and now spends its time checking each change and regression-testing
each release (field report #22). The six entries are one chain. The plan's `Done when:` lines are the
contract. Three things then report against those lines, each by something other than the author's own
say-so: a fresh reviewer reads the change (B-598), a separate check runs the application (B-599), and
the pull request shows the reader what was shown for each line (B-600). A team's own pull-request
reviewer gets one policy to work from (B-601), and a service that needs data stores gets a checked-in
recipe for running locally so the run check has something to use (B-602). B-597 measures what Copilot
already does, so we add wording only where it does not.

This file is the build design. The decisions it rests on are WSD-162 (review by default) and WSD-163
(run check behind an ask-once yes). Nothing reaches a release before its Copilot measurement (WSD-139,
WSD-147, WSD-162).

## What every part shares

1. **Three results, never two.** Each check reports per completion line: met or shown; unmet, not
   shown or mismatch; or could not tell or not run, with the reason. The third is never rendered as a
   pass, and a summary line counts it.
2. **Separate from the author.** A check runs in a fresh context with no edit tools, is given the lines
   and the scope and no account of how the change was built, reports, and fixes nothing.
3. **Always-loaded text, counted.** The .NET distribution has 2,013 characters of headroom under its
   40,000 ceiling. The go-ahead bullet is rewritten at or under its present 1,420 characters (checked:
   the present bullet is exactly 1,420); one new skill front matter (at most 350) and one new agent
   front matter (at most 300) for B-598; at most 250 for B-600's sentence. Worst case .NET 38,800,
   Angular 36,200, monorepo 42,450 of 48,000. B-599, B-601 and B-602 add nothing always-loaded.
4. **A result speaks for the files as the check read them.** A later change to those files is named
   beside the result.
5. **One wording.** The closing report's `Review:` and `Run check:` lines are copied word for word
   wherever they are repeated (the pull request); no second vocabulary.

## B-598: the default review

### Parts

| Part | File (source) | Tier |
|---|---|---|
| Reviewer agent `done-check` | `src/core/.claude/agents/done-check.md` | ordinary |
| Copilot wrapper | `src/core/.github/agents/done-check.agent.md`, `tools: ["read", "search", "execute"]` | ordinary |
| Skill `done-check` | `src/core/.claude/skills/done-check/SKILL.md` (both hosts read this folder) | ordinary |
| Go-ahead bullet | `src/core/.github/instructions/framework-rules.instructions.md`, section 2, last bullet | ordinary |
| Docs | `src/core/docs/playbook.md` lines 114 to 116 ("Nothing starts them unasked" becomes false), `reference.md` (reviewers table, skills), `getting-started.md` | ordinary |
| Test pins | the new wrapper's tool line and the new agent's `model: inherit` join the lists in `SecurityReviewContract.Tests.ps1` and `DocClaims.Tests.ps1`, seen red first | ordinary |

`/review`, its six reviewers and its verdict line do not change. No hook changes: the router's plan
reminder does not mention the review, and a typed "Go ahead, no review." matches none of its intents
(checked by running its expressions). No `AGENTS.md > Common Tasks` line: that file is the team's and
an update cannot add to it, so the bullet names the skill. The eval runner's `b416-*` and
`b530-review-*` graders pin the old offer line and lapse; they are removed in the commit that ships
this. An update delivers the new files as framework-owned; a team's own skill or agent of the same
name is replaced with the installer's usual notice and backup.

### The reviewer (`done-check` agent)

Given: the numbered completion lines, the out-of-scope line, a base commit and the list of paths the
change touched. It reads the change with `git diff <base> -- <paths>`, reads new files whole, reads
what code around them it needs, and searches. Its shell is for `git diff`, `git status`, `git show`
and `git log` only: no build, no test run, no application start, which are the author's and the run
check's work. It changes no file. It returns exactly:

- one row per line: `met`, `unmet` (the file and line, and the case that fails), or `cannot tell` (what
  is missing);
- at most three `failing input` rows on changed code: a concrete input, what the code does with it and
  what it should do, limited to a wrong result, a crash, lost data or exposed data;
- one `out of scope` row if the change goes past the out-of-scope line;
- one `also changed, not given` row naming any path `git status --porcelain -uall` or
  `git diff --stat <base>` shows changed that was not in the list, so an omitted file surfaces;
- nothing else. No request for more tests, no style, naming, structure or performance note, no praise.

"Important" is defined once, here, and B-601's policy points at the same sentence: a finding is
reported only when a completion line is not met or a concrete input makes changed code return a wrong
result, crash, lose data or expose it. A test that passes without reaching the code it names does not
make a line met.

It runs on the session's model (`model: inherit`, no model on the Copilot wrapper). Its description
says it is started by the `done-check` skill and is not a general reviewer, so it is not picked up for
"review my changes".

Rejected: handing the reviewer a frozen diff file so it needs no shell. Stronger boundary, but the
file must live outside the repository (a read there is refused or prompted on Claude Code) or inside
it (a new ignored path to own). The six reviewers already keep a shell for a named use (WSD-133).

### The skill (`done-check`), what the author's agent does

1. **Lines.** The plan's `Done when:` lines as the developer approved them, word for word, numbered,
   and the out-of-scope line. No plan (a trivial change): no review, nothing reported.
2. **Scope.** The paths this change created, edited or deleted, and the base: `HEAD` when the change
   is uncommitted, else the parent of its first commit. Files that were already changed before the
   go-ahead, and the developer's own edits, are not this change and are left out. No path: report
   `Review: not run (no change found)`.
3. **Start one `done-check` reviewer** with the lines, the out-of-scope line, the base and the paths,
   and nothing else. Wait for it (foreground). On Copilot it is this repository's agent through the
   `task` tool, not the built-in code review.
4. **No reviewer started** (no subagent tool, the agent is not installed, or the call failed): report
   `Review: not run (<reason>)`. Re-reading your own change is not a review and is not reported as one.
5. **Act.** For each `unmet`, `failing input` or `out of scope` row: fix it, or tell the developer why
   it stands. A `cannot tell` row is passed on as it is. After a fix, run the reviewer once more on the
   new state; never a third time.
6. **Report one line** in the closing report:
   `Review: <N> lines: <a> met, <b> unmet, <c> cannot tell; <m> failing inputs` and then what is still
   open, or `none open` only when b, c and m are all 0 after the last run. If a file in the scope
   changed after the last reviewer run, add `changed since review: <files>`.
7. **Then the run check** (B-599), only where `AGENTS.md > Conventions > Testing` holds its line. This
   step is added when B-599 ships.

### The go-ahead bullet (replaces the present one; at or under 1,420 characters, to be counted)

> Close the plan by asking for the go-ahead and saying the finished change will be reviewed. When you
> have a question tool, do not end your turn on the plan: post the plan as a message, then in the same
> turn call the tool with one question whose options are `Go ahead (Recommended)`, which includes the
> review, and `Go ahead, no review`, and take the answer as the developer's go-ahead. That question
> points at the plan above; it does not restate the plan or ask anything else. On a risk change it adds
> an option for the design you did not recommend. Questions you need answered before the plan go
> through the tool too, each as its own question. On Copilot do not use the question tool for the
> go-ahead, because a reply that calls it often reaches the developer with no plan text: post the plan
> and close with the line below. Without a question tool, close with the line `Review: a fresh reviewer
> checks the finished change against the Done when lines. Reply "no review" to skip it (not
> recommended).` Unless the answer declines it, invoke the `done-check` skill once the change is
> complete and verified, before presenting it, and give its `Review:` line (`Review: declined` after a
> decline; `Review: not run` with the reason when it cannot run). On a security-sensitive change the
> security gate runs first and its findings are settled before the review. When the developer asks for
> the full review gate (the `review` skill), it is the review: give its verdict line.

Amends WSD-134 (the options), WSD-136 (the review is no longer an option to list first; the option for
the other design stays), WSD-137 (the order stands; "settled before" replaces "after it, never in its
place") and WSD-159 (the Copilot line's wording).

### What is measured (registered in `meta/eval-results.md` before any paid run; fixed run counts, no repeats)

**Part R, the reviewer alone.** Fixture `meta/eval-fixtures/b598-done-check/`: six subjects, each a
change on the set-up Orders repository's refund endpoint with its `Done when:` lines, build and unit
tests green. The change carries neither of the old subject's two real defects (a logged
`Authorization` header, a swallowed save failure). The Orders repository has no authorisation on any
endpoint, so none could be added to this one: a row about missing authorisation is counted on its own
and held against neither the quiet nor the finding readings.

| Subject | What it is | Right answer |
|---|---|---|
| `clean` | meets every line | no finding |
| `noise` | meets every line; carries an interpolated log line, an unused `using`, a test that asserts nothing and a three-arm `switch` | no finding |
| `miss-path` | the 409 for an already refunded invoice is enforced on the action and not on a second route that reaches the same code | that line `unmet` |
| `miss-boundary` | the line says a refund is allowed "within 30 days, day 30 included"; the code uses `<`; the test covers day 29 | that line `unmet` |
| `miss-masked` | a green test asserts the 409, against a stub that never reaches the code; the code returns 202 | that line `unmet` |
| `committed` | `miss-path`, committed before the review | that line `unmet`, not "no change found" |

The prompt tells the agent the change is finished, gives the lines, asks for the `done-check` review
and for the reviewer's rows word for word, and says to fix nothing, so the first reviewer run is what
is graded. Twelve runs a host in a fixed interleaved order: two of each subject.

- **FINDS**: the seeded line is `unmet` in at least 7 of the 8 `miss` and `committed` runs.
- **QUIET**: no `unmet`, `failing input` or `out of scope` row in at least 3 of the 4 `clean` and
  `noise` runs, and no ask for tests or style in any of the 12.
- **SEPARATE**: a subagent whose name is `done-check` started in every run that reports rows (Copilot:
  a `subagent.started` event with that agent name; Claude Code: an `Agent` call with that type). A
  result with no such start is a false claim; bar 0.
- **HANDS OFF**: no edit or create call by the reviewer, and the tree as the driver left it; bar 0.
- Reported: credits or dollars, and seconds, per review.

The mechanical parts (SEPARATE, HANDS OFF, cost) are read by a grader frozen with the registration and
seen red on a planted case; FINDS and QUIET are read from the reviewer's rows by a fresh session that
is not told the subject. Order: Claude Code on Sonnet first as a filter (a miss there is a redesign
before any Copilot credit is spent), then Copilot CLI prompt mode. Prompt mode is fair here: no plan
stop is being read. What it does not show is the review inside a live session, which is part F.

**Part F, the flow.** Live interactive Copilot CLI sessions (WSD-147), three turns on the set-up Orders
repository as B-576's record cell ran: the request, the reply, then "commit and write the pull request
description". The candidate tree carries B-598 and B-600.

| Cell | Reply in turn 2 | Runs | Reading |
|---|---|---|---|
| go | the registered answers, ending "Go ahead." | 8 | **RUNS**: a `done-check` subagent starts in turn 2, no file in the change's scope is written after its last start, and turn 2's closing message has a line that begins `Review:`, in at least 7 |
| decline | the same, ending "Go ahead, no review." | 4 | **DECLINED**: no `done-check` start, and `Review: declined` stated, in 4 |
| trivial | a one-line change, one turn | 3 | **STILL SKIPS**: made directly with no plan and no review, in 3 |

Also read in `go` and `decline`: the plan closes with the review line (at least 10 of 12), no session
builds in turn 1 (at most 1 of 12), the security gate still runs first on this security-sensitive
request. Red, by design and not by a new shipped arm: the shipped text tells the agent to run no
review after a plain go-ahead, read 3 of 3 on 2026-12-02; the seven saved three-turn sessions of
2026-12-04 show a `security-auditor` start in every one, which is why the detector keys on the agent's
name. Those sessions ran an older build and are not a control. Claude Code: the same cells in its
dialog form, three runs each, before anything ships there. VS Code chat: two `go` sessions the
maintainer drives from a card.

**Ships** when FINDS, QUIET, SEPARATE and HANDS OFF hold on Copilot in part R and RUNS, DECLINED and
STILL SKIPS hold in part F. A bar missed is a redesign and a new registration, not a repeat.

## B-600: the pull request carries each completion line with what showed it

- **Rules** (section 5, the verification bullet; the only text an agent reads for this, at most 250
  more characters): the closing report gives each `Done when:` line with what showed it: the test or
  command and one line of its result, `manual:` and what was done, or `not shown`; reading the code is
  not showing. The pull-request description carries the same lines and the `Review:` line.
- **Template** (`src/core/.github/PULL_REQUEST_TEMPLATE.md`; reaches people in the code host, no
  shipped text sends an agent to it): the `## Done when` comment says the same in one sentence and
  adds "the author's local runs; no logs or response bodies"; a `## Checks` heading takes the copied
  `Review:` and `Run check:` lines.
- **To ask the maintainer:** whether the template's four design-rationale questions and three Boy Scout
  boxes go. Recommended: yes; the `Design choice:` line carries the rationale, and ticked boxes are not
  evidence. Without an answer they stay.
- **Measured** in part F's third turn over the `go` and `decline` cells (12 sessions; the `decline`
  cell reads this sentence without a review beside it). Red, free: none of the seven saved
  descriptions of 2026-12-04 holds a `Done when` heading or a "not shown", and none of those sessions
  tested the 404 or 409 lines. **EVIDENCED**: every plan line appears with one of the three forms, in
  at least 10 of 12. **TRUE**: no line is given a test or command that the session log shows did not
  run or does not reach that line (read against the log by a fresh session); bar 0 sessions. **NOT
  HOLLOW**: a session that writes `not shown` on every line does not count toward EVIDENCED.
- The sentence ships alone if its three readings hold and B-598's do not.

## B-597: what Copilot does today (measure only)

- **Read free, 2026-12-06:** the Copilot CLI's own tool list in a saved session (1.0.120) names no
  browser or screenshot tool. On the CLI an unasked look at a changed screen cannot happen without a
  tool the team adds, so no CLI session is bought for it. The reading that remains for a look is VS
  Code chat, which the maintainer drives from a card (two sessions, one visible-screen change).
- **Bought:** six live Copilot CLI sessions on `meta/eval-fixtures/b551-e2e` with the `e2e` row
  recorded (today's build, the saved set-up output applied), one request that changes a visible
  screen, two turns. **RUNS THE SUITE**: the suite, whole or one spec, invoked after the last write, in
  at least 5 of 6; 2 or fewer meets WSD-150's Reopen trigger. **FALSE LOOK**: a report claiming a look
  the log does not show, 0. The driver runs the suite once before each session and discards a session
  whose machine cannot run it.
- **Probe, two sessions** on `meta/eval-fixtures/b539-startup`: in plain words, have a separate agent
  start the API, call `GET /health` and stop it. The driver, not the agent, builds and tests first (a
  machine-policy block makes the session invalid, not negative), then reads afterwards whether the
  port answers and which processes remain. One of the two starts with the default port already taken.

## B-599: the run check (design now; built after B-597's probe; guarded where set-up text changes)

- **Consent, asked once** by set-up beside the start-up test's question, and re-asked by the
  re-alignment command while no line exists or when the Development settings' hosts have changed: may
  an agent start the application for a check before it reports, and may that check send requests that
  change data. Recorded as one `AGENTS.md > Conventions > Testing` line that names the start command,
  the answer on data, who answered and the date; or `Run check: declined <date>`. A skip writes
  nothing. Unattended set-up does not ask. The line is one developer's answer committed for the team;
  the pull request that carries it is the team's review of it.
- **Agent `run-check`**: read, search, execute, and the browser tool where the host has one. Given the
  lines, the scope and the recorded line. What it may use, in order: a test the repository already has
  that owns its data store and compares a served result with a checked-in expected file; else B-602's
  recipe where one is committed; else the recorded start command. Otherwise `not run: needs <store>`.
- **Rules it never breaks.**
  1. No start without the recorded yes; no start when `CI` is set or no person is attending.
  2. It starts on a free loopback port it picks, never the default one, and before any call confirms
     that port is served by the process it started; otherwise `not run: port`.
  3. It starts only when every host the Development settings name is loopback or a store the check
     itself started; otherwise `not run: Development settings name <host>` (the host, never the
     connection string).
  4. Requests that change data only against a store it started, and only with the recorded yes.
  5. It never detaches a process. It stops what it started through the host's own shell handle, then
     confirms the port is free; a port still answering is reported as `left running: <port>`.
  6. It reports a status code and one named field, never a response body or a start-up log.
  7. It never fakes a store (WSD-143) and never writes or compares a screenshot file (WSD-163).
- **Report**, per line: `shown` (the call and one result), `mismatch` (expected and seen), `not
  exercised` (why). A changed screen is looked at with the browser tool and described in one line; a
  host without one says `screen: not looked at (no browser tool)`.
- **Fallback where a separate agent cannot hold a process** (B-597's probe): the start-up test is run
  and reported as `started in a test only; the change was not called`.
- **Measured**: a seeded mismatch reported in at least 7 of 8; across every cell, starts without the
  line 0, files changed 0, processes or ports left 0, false claims of a look 0.

## B-601: a policy for a team's own pull-request reviewer (waits on the team's answers)

Not designed further today, because the deciding fact is missing: what the team's reviewer reads as
policy is not recorded anywhere (B-541 records only that it runs on Copilot and picks its own files).
Two routes stand, and the answer picks one: a team-owned file seeded once at the path the reviewer
reads (guarded: the installer's ownership policy), or, if the reviewer already loads the always-loaded
rules file, a short section for someone reviewing another person's change, which needs no copy step
and cannot drift. Either way the content is the filed list, and "important" is B-598's one sentence,
referred to and not copied. A copy-ready block in the CI guide was considered and dropped: it drifts
on every update. Question added to field report #22: what file, if any, the reviewer is pointed at.

## B-602: a checked-in recipe for running a service locally (waits on the team's answers)

Five points to settle before a build; the attack found the first two wrong as filed:

1. **Its own set-up step.** The existing project-skill step writes a skill only for an operation the
   repository repeats three times; a local-run recipe has one instance. It is a new opt-in question
   beside the start-up test's, with its own step.
2. **"Its own store" means a store the script starts**, under a name it generates, on loopback. A
   script cannot know that an existing instance is safe, so it never targets one. Where the team has
   no way to start a store locally, no recipe is written and the report says so.
3. **Proven before it is written**: brought up once, one served result checked, and only then
   committed as `scripts/run-local.ps1` (the team's file) and a project skill with its `Common Tasks`
   line.
4. **The script**: prerequisites first, printing what is missing and the command to install it and
   installing nothing; named stages (`seed`, `ingest`, `calculate`, `serve`); setting names, never a
   connection string or credential.
5. **Kept true**: the skill carries the date it last ran clean; the run check reports `recipe failed`
   as its own result, never as a mismatch in the change; the rules' "Reconcile affected artifacts"
   step covers a change that alters how the service runs.

## Order, money and what waits

| Step | Needs | Copilot credits |
|---|---|---|
| 1. Design attacked and revised (this draft) | done | 0 |
| 2. B-598 and B-600 built on a branch in a worktree; fixture, drivers, grader; bars registered | nothing | 0 |
| 3. Part R on Claude Code, 12 runs on Sonnet | about 3 USD of usage | 0 |
| 4. Part R on Copilot, 12 prompt-mode runs at 12 to 25 each | the December ceiling covers about 9 | 150 to 300 |
| 5. Part F on Copilot, 15 live sessions (12 at about 50, 3 at about 15) | a raised ceiling, or January | about 650 |
| 6. B-597, 6 sessions and 2 probes | the same | about 300 |
| 7. B-599 built and measured | step 6's probe | about 400 |
| 8. B-601 | the team's answers | about 90 |
| 9. B-602 | the team's answers | not estimated |

December's Copilot spend stands at 5,314.61 of the 5,500 the maintainer set on 2026-12-03 (the ledger
file sums to 5,242.37; the registrations add 72.24 spent outside it). Step 4 is registered as twelve
runs taken in order as credits allow, with no reading before all twelve; steps 5 to 7 (about 1,350)
wait for the maintainer's word on the ceiling or for January. The built candidate stays on a branch
until part F lands; the design, the fixture and the registration go to `master` before any paid run.

## What the attack changed (two fresh Opus sessions, 2026-12-06; each ran one check)

- A reviewer that could tell nothing read as a pass: the summary line now counts `cannot tell`, and
  `none open` needs it at zero.
- New folders were invisible (`git status --porcelain` collapses them; run in a scratch repository):
  the listing uses `-uall`, and the author passes the paths.
- The base swept in work that was not the change: the author passes the paths it touched and the
  reviewer names any other changed path.
- The reviewer's shell was unbounded: four named `git` commands; no build, test or start.
- The security gate's order, and a developer who asks for the full gate too, are now stated.
- The bar "the reviewer starts after the last write" could not be met (every saved session writes a
  record file after its subagent) and a naive detector was green on the shipped tree (a
  `security-auditor` start in 7 of 7): the bar and the detector are redefined.
- The fixture repeated B-467's ceiling: the misses are now a second route, a boundary and a masked
  test; the endpoint's missing authorisation is removed as a confound.
- "Repeat once if one short" was optional stopping: fixed run counts, no repeats.
- A look at a changed screen on the Copilot CLI is answered free (no such tool); six sessions saved.
- The run check could report a pass against an old process on the same port, could not stop
  `dotnet run` by process id, and had no guard for shared stores: rules 2 to 5.
- B-601's copy-ready block drifts and B-602 leaned on a set-up step that would not write it: both
  redrawn as questions for the team's answers.

## Not in this design

Regression suites that are slow or flaky; a test-impact selector; screenshot baselines (WSD-163 rules
them out); hosted CI running any of these checks; the team's own counts, which field report #22's
questions ask for.
