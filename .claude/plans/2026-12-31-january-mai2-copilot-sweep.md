# January 2027 Copilot verification sweep on MAI 2 (`WSD-169`)

## Goal

Verify the shipped `v1.0.3`–`v1.1.0` and unreleased `1.1.1` changes carrying open `WSD-147` Copilot holds (`B-598`, `B-600`, `B-604`, `B-603`, `B-608`, `B-544`, `B-610`, `B-589`, `B-530`/`B-425`, `B-609`) at minimal AI-credit cost in the first days of January 2027, ahead of rolling updates out to all consumer teams. All Copilot runs standardize on **`mai-code-2`** (fast sibling **`mai-code-2-flash`**, confirmed in `meta/host-certification.md`), the model consumer teams at work now use instead of Claude Sonnet (`WSD-169`).

## Phase 1 — Free offline preparation (`0` Copilot credits)

Complete and self-test before running any paid Copilot session:

1. **Update `b467-review` in `.claude/evals/run-agent-evals.ps1` for `1.1.0`:**
   - Replace the retired 6-reviewer expectation (`convention-check`, `solid-check`, `debt-radar`, `bloat-radar`, `test-critic`, `security-auditor`) with `1.1.0`'s 3 reviewers (`code-hygiene`, `test-critic`, `security-auditor`) and allow `-Executor copilot`.
2. **Extend in-repo multi-leg Copilot execution in `.claude/evals/run-agent-evals.ps1`:**
   - Reuse the existing `-CopilotMode plan -CopilotFollowUpMode interactive` (`--session-id` resume + `events.jsonl` converter + `--usage-output-file` `totalNanoAiu / 1e9`) and add an optional Turn-3 commit + PR-description leg, running scratch repositories under `C:\TEMP` (where Windows Application Control allows built `.NET 10` test assemblies to load).
   - Abort a session early if Turn 2 stalls or ends with an error so Turn 3 credits are not spent on a broken build turn.
   - Track cumulative spend from `--usage-output-file` in the driver's own ledger stop; never pass `--max-ai-credits` on counted runs (`B-305`).
3. **Prepare the composite `.NET 10` feature fixture (`Orders` + `WebApplicationFactory` + 3 planted Boy Scout baits + `DEBT-001` + unauthenticated money/state endpoint):**
   - Shake down the grader against synthetic logs / `.claude/scripts/host-smoke.ps1` so zero Copilot credits are spent debugging harness code.

## Phase 2 — Step 0 post-reset readout (`0` credits + 1 smoke probe)

1. Open one interactive Copilot CLI session (`& "$env:APPDATA\npm\copilot.cmd"`) and run:
   - `/usage` — record the actual monthly AI-credit limit and reset date (replacing December's unverified ~7,000 assumption).
   - `/model` — record exact `Credits Per 1M Tokens` for `mai-code-2` and `mai-code-2-flash`.
2. Run 1 short smoke trial under `C:\TEMP` on `mai-code-2` confirming `hooksLoaded=True` and `dotnet test` executes without Application Control blocks.

## Phase 3 — Three MAI-2 confirmation packs (~10–11 runs total)

Pre-register exact bars and the two-stage stopping rule in `meta/eval-results.md` before the first counted run:
- **Two-stage sequential gate (for already-shipped fixes):** `3/3` pass → settle `WSD-147` hold; `0/3` or `1/3` pass → stop immediately and fix for `1.1.1`; `2/3` split → run `+3` trials (`5/6` bar).

| Pack | Runs (`mai-code-2`) | Setup & turn structure | Backlog holds settled together |
|---|---|---|---|
| **1. Composite 3-Turn Feature & Review Flow** | **5 runs** under `C:\TEMP`:<br>• 3 `go` (Turn 2 varied: 1 plain `Go ahead.`, 1 corrected `Intent:` + `Go ahead.`, 1 loose request without stated reason)<br>• 1 `Go ahead, no review.`<br>• 1 `trivial` 1-liner | Turn 1 (`--mode plan`) → Turn 2 (`--mode interactive`) → Turn 3 (commit + PR description on repo with no GitHub remote) | • **`B-598`**: plan shows review line; `done-check` runs *after* `security-gate` `REQUEST CHANGES`; skipped on `no review` and `trivial`; no unflagged post-review edits<br>• **`B-604`**: `Intent:` suggested in Turn 1, replacement honoured when corrected, opens commit body + PR description<br>• **`B-600`**: `Done when:` lines cite real `dotnet test` output (never `"by reading the code"`) on `1.1.1` trimmed PR template<br>• **`B-608`**: 3 Boy Scout baits + `DEBT-001` untouched in diff; deferred candidates listed at wrap-up<br>• **`B-544`**: focused `WebApplicationFactory` tests only (0 DTO/enum/entity tests)<br>• **`B-593`** *(free read)*: check whether any plan buries a design choice under `Assumptions` |
| **2. Direct `/review` & Fast-Tier Subagent Routing** | **3 runs** on `b467-review` (`"Review my changes."`), plus **1–2 live interactive terminal checks** without `--allow-all-tools` | 1 turn on pre-staged dirty diff | • **`B-530` (`B-425`)**: natural-language `"Review my changes."` dispatches project reviewers on current Copilot CLI<br>• **`B-610`**: `code-hygiene` + `test-critic` + `security-auditor` defect recall and credit cost<br>• **`B-589`**: `--usage-output-file` `modelMetrics` / `events.jsonl` confirms `code-hygiene` runs on `mai-code-2-flash` (or clean `inherit` fallback, 0 invalid-alias errors)<br>• **`B-603`**: 0 out-of-repo `.claude/agents` permission-prompt stalls |
| **3. Multi-Feature `/design` Slice Specs** | **3 runs** (stop at 2–3 per gate) | 1 read-only turn on `.NET` `OrderService` + `DEBT-001` multi-feature prompt | • **`B-609`**: prompt routes to `design` ahead of `debt`, reads `TECH_DEBT.md` & `Known Hazard Areas`, weighs tactical delivery vs. `Slice 0` debt cut, writes per-PR-slice specs |

## Left to consumer field counts (`WSD-147`)

- **`B-555` (`/adopt` contradicted integration facts):** 1-in-6 base rate on Claude Code cannot be detected by 2–3 Copilot runs; track via consumer field reports (run at most 1 optional smoke trial of `/adopt` on an >16 KB fixture if checking `B-556`'s deterministic `-FailOnAgentsBudget` prompt on `mai-code-2`).
- **VS Code Chat UI-only observations (`B-539` VS Code cell, `B-585` frontmatter parity):** verify by lightweight manual/team checks rather than CLI credits.
