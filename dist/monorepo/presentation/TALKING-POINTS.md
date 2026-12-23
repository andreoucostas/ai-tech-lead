# Talking Points — The AI Tech Lead Framework

Companion to **`framework-briefing.html`**. The deck is self-contained: double-click to open in any
browser, no internet required. Navigate with **← →** or **Space**; press **N** for the built-in
speaker-notes overlay, **F** for fullscreen, **P** to print or export to PDF.

You're presenting to two audiences. Use the **same deck**, but change emphasis and pace per the two
"runs of show" below.

---

## How to run it

| Audience | Length | Lead with | Go light on | Skip if short |
|----------|--------|-----------|-------------|---------------|
| **Tech leads** (decision) | 20–25 min | Governance, enforcement (7), the current-state snapshot (10), tradeoffs (13), the ask (14) | Live workflow detail | 9 (developer detail) |
| **Teams** (enablement) | 15–20 min | Daily workflow (9), what's enforced (6–7), demo | Governance/audit, ROI | 8, 13 |

> **Golden rule:** to leads, you're selling *governance they can inspect*. To teams, you're selling
> *a plan they approve before code and guardrails that catch slips early* (design intent), and being
> honest about the constraints. Do not promise speed or fewer review cycles: nothing measured supports either.

---

## Pre-meeting checklist (do this once, before the leads session)

1. **Run a pilot adoption** on one real repo and inspect the archive plus generated project context.
2. **Run the doctor and actual-host canaries.** Record which instruction, hook, and CI surfaces are live.
3. Optionally run `scripts/metrics.ps1` for a descriptive current-state scorecard. Do **not**
   present it as an adoption baseline, before/after, or behavioral A/B.
4. Have the repo open in VS Code in case someone wants to see AGENTS.md or run a command live.
5. Decide your concrete ask (slide 14): which repo, which sprint, who champions it.

---

## Per-slide talking points

These mirror the in-deck speaker notes (press **N**), collected here for printing or rehearsal.

### 1 · Title
- Open: *"AI is already writing a meaningful share of our code. This gives it **our** standards,
  adds bounded machine backstops, and makes the remaining gaps explicit."*
- Frame the two audiences and that this is rails over the tools we already use, not a new tool.

### 2 · The shift
- Speed is real and good; the lack of governance is the risk.
- Example: *"Three developers ask for 'a service to do X' and get three different shapes."*
- Punchline: **AI accelerates whatever you point it at — including our mistakes.**

### 3 · The problem
- Walk the six failure modes; ask *"how many have you seen in a PR this month?"*
- These six map 1:1 to the countermeasures on the next slides.

### 4 · What it is
- The reframe that relaxes the room: **not another AI tool** — a layer over Copilot/Claude/etc.
- Hammer **"authored once."** Everything hangs off one file.

### 5 · One source of truth
- AGENTS.md → read by every tool (Claude Code through `.claude/rules/framework.md`). We maintain **one** rule set and project it.
- The **CI drift check** is what stops this rotting in six months.

### 6 · Four pillars
- Verification, Leanness, SOLID, Boy Scout — the standards a good lead enforces in review, now
  enforced continuously.
- SOLID is three concrete rules, not a slogan: one reason to change, polymorphism at the third arm,
  a seam only where project evidence needs one. `code-hygiene` reviews it on request; a deterministic
  direction check (NetArchTest, dependency-cruiser) exists only once the team wires it into blocking CI.
- If challenged on "leanness vs SOLID": SOLID governs *structure*, leanness governs *ceremony beyond
  that structure* — they're reconciled, not in conflict.

### 7 · Enforced, not documented  *(leads' favourite)*
- On supported hosts with hooks available, the editor/file-write guard blocks defined suppressions
  and secrets; shell/terminal writes and unavailable hooks remain blind spots.
- Subagents review; wired CI can block drift and configured architecture violations; supported hooked
  editor events append mutable local telemetry.
- **Bitbucket:** guardrails run in Bamboo/Jenkins on self-hosted Windows agents and gate PRs as a
  required build. Copilot coding-agent cloud hooks are unsupported.
- Punchline: **rules that aren't enforced are just suggestions.**

### 8 · For tech leads
- The framework **amplifies you** — your standards at machine scale and consistency.
- Honest cost: **you own AGENTS.md.** It's small and budgeted, drift-checked, but it's a living doc.
- Land it: less review time on "you forgot a CancellationToken," more on "is this the right design." (design intent)

### 9 · For developers  *(teams' core slide)*
- Lead with what's easier: slash commands run the workflow; skills auto-trigger; the AI already knows
  our conventions; guardrails catch slips before review (design intent).
- Then the constraints, framed as rails: state intent, don't silence failures, SOLID/leanness enforced.
- **Demo idea:** run `/feature` on a small change live — plan → verified subtasks → self-review.
- Pre-empt "enforced on a deadline?": yes, friction is cheaper than cleanup — but there's a documented
  escape hatch for genuine hotfixes.

### 10 · Inspect, don't overclaim  *(credibility)*
- `scripts/metrics.ps1` reports a descriptive current-state scorecard of the codebase on request.
- It is a snapshot only. There is no before/after arm and no behavioral A/B to claim from it.
- Be honest about **stochasticity**: read distributions, not single runs.
- **Do not turn current-state counts into an adoption-impact claim.**

### 11 · Fits our environment
- Kills the "but we're on local Bitbucket, not GitHub cloud" objection up front.
- GitHub Actions / Copilot cloud agent / Rovo Dev are **not** required. Supported execution is
  Windows-only, under PowerShell 7 (Windows PowerShell 5.1 is not supported).
- VS Code hooks depend on the harness (Local: Preview, on by default; Copilot: both hook files run), can be turned off by the organization, and the full lifecycle remains uncertified;
  use the actual-host canaries before claiming the hooks are live.

### 12 · Adoption path
- The word that matters: **reversible.** Adoption **archives** originals, never deletes.
- Recommend piloting one active-but-not-critical repo for a sprint — low blast radius, real signal.
- Adoption archives existing AI material, reconciles it, and invokes `/bootstrap`; it does not
  automatically run the retired comparative runner.

### 13 · Honest tradeoffs  *(credibility)*
- Name the costs yourself — it disarms skeptics who've seen silver-bullet pitches.
- Token cost: managed (cheap agents for cheap checks, heavy model only where it matters, tight base
  file). Discipline cost: the friction is the point. Learning curve: a handful of commands.
- ROI line: cost is tokens + discipline; return is consistency you can inspect (design intent). No saving in time or review cycles has been measured.

### 14 · The ask
- Small and concrete: **one repo, one sprint, then we look at the numbers.**
- If the room is warm, offer to run the pilot adoption this week and book the report review.

---

## Anticipated questions & answers

**"Does this lock us into Claude / one vendor?"**
No. The source is `AGENTS.md`, the open standard.
Supported Copilot agent surfaces, GitHub code review, Codex, and Cursor read `AGENTS.md`; Claude
Code reads it through `.claude/rules/framework.md`. Gemini and Aider can join when configured for the
appropriate carrier, so changing assistants does not require rewriting the rules.

**"We already have a coding-standards doc. How is this different?"**
A doc is advisory and goes stale. This is *executable and enforced* — hooks block violations in real
time, CI fails on drift, and the standards travel with the repo into the AI's context on every task.

**"What does it cost us in AI spend?"**
More context per turn, but actively managed: cheaper models handle cheap checks, the expensive model
runs only where it matters, and the per-turn base file is budgeted and prompt-cache-stable.
Measured on one task type: at three repository sizes, 6 runs each, the framework answer was good 6 of 6
and the bare agent's 0 of 6, at about 2.2 to 2.6 times the cost per run.

**"Will it slow developers down?"**
Yes, somewhat, and we have not measured a net saving: in our two comparison runs on one task each
(one void, one no detectable difference) the framework runs took longer. You pay minutes per change for
the plan gate, and for `/review` when you ask for it. You get a plan you approve before code (seen in one
team's sessions: most plans opened with Done-when lines and were answered before code) and guardrails
(design intent).

**"Can it run on our Bitbucket Data Center / behind the firewall?"**
Yes — on supported Windows hosts. CI uses a required build on Bamboo/Jenkins Windows agents.
Copilot coding-agent cloud hook execution is unsupported.

**"How do we know it actually helps?"**
`scripts/metrics.ps1` reports current-state metrics for discussion. `/adopt` does not run it
automatically, and nothing in the output supports a comparative claim.

**"What's the maintenance burden?"**
Mainly keeping AGENTS.md current as conventions evolve — kept under a 16 KB budget, with drift
checks that flag when the docs fall behind. The tech lead owns it; it's a first-class artifact.

**"What if someone needs to ship a hotfix right now?"**
The Boy Scout / cleanup rules have a documented skip for hotfixes and incidents; unrelated deferred
cleanup needs no TODO marker. `/debt` tracks only separately owned debt. The hard blocks (secrets,
suppressions) stay on by design.

---

## One-line summary (for the calendar invite / Slack)

> A repo-level standard that delivers shared conventions through client-specific carriers and adds
> scoped hooks and wireable CI controls — built for local Bitbucket on Windows.
