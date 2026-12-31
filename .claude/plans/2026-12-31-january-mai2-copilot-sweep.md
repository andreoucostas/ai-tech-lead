# January 2027 Copilot verification sweep on MAI 2 (`WSD-169`)

## Goal

Verify the shipped `v1.0.3`–`v1.1.0` and unreleased `1.1.1` changes carrying open `WSD-147` Copilot holds (`B-598`, `B-600`, `B-604`, `B-603`, `B-608`, `B-544`, `B-610`, `B-589`, `B-530`/`B-425`, `B-609`), plus `B-597`'s 2-session process-holding probe (which unblocks `B-599`), at minimal AI-credit cost in the first days of January 2027 ahead of rolling `1.1.1` out to all consumer teams. All Copilot runs standardize on **`mai-code-2`** (fast sibling **`mai-code-2-flash`**, confirmed in `meta/host-certification.md`), the model consumer teams at work now use instead of Claude Sonnet (`WSD-169`).

## Phase 1 — Free offline preparation (`0` Copilot credits)

Complete and self-test before running any paid Copilot session:

1. **Add sibling `b610-review-nl` and surgical Copilot telemetry/scratch fixes in `.claude/evals/run-agent-evals.ps1`:**
   - Add `-ScratchRoot` (used for `$scratch`, `Invoke-ReviewCommentsHiddenTests`, and preflight temp dirs) so live `.NET 10` test runs can target `C:\TEMP` where Windows Application Control allows built test assemblies to load.
   - Parse `subagent.started` and `subagent.selected` (`agentName`, `model`, `modelSelectionSource`, `taskModelSource`) in `ConvertFrom-CopilotEvents` and surface `subagentModels=` in Copilot results rows so `B-589` per-subagent model routing and `done-check` launches are observable directly from `events.jsonl`.
   - Add sibling scenario `b610-review-nl` (`"Review my changes."`, avoiding Copilot CLI's built-in `/review` collision under `WSD-095`), grading `1.1.0`'s 3 consolidated reviewers (`code-hygiene`, `test-critic`, `security-auditor`), gating Claude's `no permission log` check to `-Executor claude`, and migrating the `Orders` baseline through `install.ps1` so `b467-review`, `b514-orders` (`B-516` self-test), and `Merge-ClaudeLegs` stay untouched.
2. **Use lightweight standalone scratch drivers under `C:\TEMP` for multi-turn Pack 1 & Pack 3 runs (matching December's `B-598`/`B-604` pattern):**
   - Run Pack 1 (`Orders` + `WebApplicationFactory` + 3 planted Boy Scout baits + `DEBT-001` + unauthenticated money/state endpoint, upgraded via `install.ps1`) and Pack 3 (`OrderService` + `DEBT-001` `/design`) from small scratch drivers under `C:\TEMP` rather than adding a 3-turn composite scenario to `run-agent-evals.ps1`.
   - Abort a Pack 1 session early if Turn 2 stalls or ends with an error so Turn 3 credits are not spent on a broken build turn, and track cumulative spend from `--usage-output-file` without passing `--max-ai-credits` on counted runs (`B-305`).
   - Run `B-603` permission-prompt checks in real interactive Copilot CLI sessions without `--allow-all-tools` (prompt mode `-p --allow-all-tools` never displays permission prompts).

## Phase 2 — Step 0 post-reset readout (`0` credits + 1 smoke probe)

1. Open one interactive Copilot CLI session (`& "$env:APPDATA\npm\copilot.cmd"`) and run:
   - `/usage` — record the actual monthly AI-credit limit and reset date (replacing December's unverified ~7,000 assumption).
   - `/model` — record exact `Credits Per 1M Tokens` for `mai-code-2` and `mai-code-2-flash`.
2. Run 1 short smoke trial under `C:\TEMP` on `mai-code-2` confirming `hooksLoaded=True` and `dotnet test` executes without Application Control blocks.

## Phase 3 — Four MAI-2 confirmation packs (~12–13 runs total)

Pre-register exact bars and the two-stage stopping rule in `meta/eval-results.md` before the first counted run:
- **Two-stage sequential gate (for already-shipped fixes):** `3/3` pass → settle `WSD-147` hold; `0/3` or `1/3` pass → stop immediately and fix for `1.1.1`; `2/3` split → run `+3` trials (`5/6` bar).

| Pack | Runs (`mai-code-2`) | Setup & turn structure | Backlog holds settled together |
|---|---|---|---|
| **1. Composite 3-Turn Feature & Review Flow** | **5 runs** via standalone scratch driver under `C:\TEMP`:<br>• 3 `go` (Turn 2 varied: 1 plain `Go ahead.`, 1 corrected `Intent:` + `Go ahead.`, 1 loose request without stated reason)<br>• 1 `Go ahead, no review.`<br>• 1 `trivial` 1-liner | Turn 1 (`--mode plan`) → Turn 2 (`--mode interactive`) → Turn 3 (commit + PR description on repo with no GitHub remote) | • **`B-598`**: plan shows review line; `done-check` runs *after* `security-gate` `REQUEST CHANGES`; skipped on `no review` and `trivial`; no unflagged post-review edits<br>• **`B-604`**: `Intent:` suggested in Turn 1, replacement honoured when corrected, opens commit body + PR description<br>• **`B-600`**: `Done when:` lines cite real `dotnet test` output (never `"by reading the code"`) on `1.1.1` trimmed PR template<br>• **`B-608`**: 3 Boy Scout baits + `DEBT-001` untouched in diff; deferred candidates listed at wrap-up<br>• **`B-544`**: focused `WebApplicationFactory` tests only (0 DTO/enum/entity tests)<br>• **`B-593`** *(free read)*: check whether any plan buries a design choice under `Assumptions` |
| **2. Direct `/review` & Fast-Tier Subagent Routing** | **3 runs** on `b610-review-nl` (`"Review my changes."`, `-ScratchRoot C:\TEMP`), plus **1–2 live interactive terminal checks** without `--allow-all-tools` | 1 turn on pre-staged `b467-review` dirty diff over `install.ps1`-migrated `Orders` baseline | • **`B-530` (`B-425`)**: natural-language `"Review my changes."` dispatches project reviewers on current Copilot CLI<br>• **`B-610`**: `code-hygiene` + `test-critic` + `security-auditor` defect recall and credit cost<br>• **`B-589`**: `events.jsonl` `subagent.started` / `subagent.selected` (`subagentModels=`) confirms `code-hygiene` runs on `mai-code-2-flash` (or clean `inherit` fallback, 0 invalid-alias errors)<br>• **`B-603`**: 0 out-of-repo `.claude/agents` permission-prompt stalls (interactive terminal check only) |
| **3. Multi-Feature `/design` Slice Specs** | **3 runs** (stop at 2–3 per gate) | 1 read-only turn on `.NET` `OrderService` + `DEBT-001` multi-feature prompt via scratch driver under `C:\TEMP` | • **`B-609`**: prompt routes to `design` ahead of `debt`, reads `TECH_DEBT.md` & `Known Hazard Areas`, weighs tactical delivery vs. `Slice 0` debt cut, writes per-PR-slice specs |
| **4. Separate-Agent Process-Holding Probe (`B-597`)** | **2 probe sessions** under `C:\TEMP` (1 default port free, 1 default port already taken) | Plain-language prompt on `meta/eval-fixtures/b539-startup` asking a separate agent to start the API, call `GET /health`, and stop it; driver pre-builds/tests and checks port + lingering processes afterwards | • **`B-597` / unblocks `B-599`**: settles whether a separate Copilot agent can hold and cleanly stop a local server process (deciding `B-599`'s live-server vs. start-up-test fallback design ahead of `1.2.0` with `B-602`) |

## Optional follow-ups & items left to consumer field counts (`WSD-147`)

- **`WSD-140` (`/address-comments`, `B-537`):** optional post-`1.1.1` Copilot confirmation if credits allow; note `review-comments-*` runs **2 turns** (`followUpAlways: true`), needs `-ScratchRoot C:\TEMP` for `Invoke-ReviewCommentsHiddenTests`, and its `b537-review-comments` overlay still carries `0.99.2` provenance (`B-541` CI-reviewer measurement stays separate until a reviewer scenario/grader exists).
- **`B-555` (`/adopt` contradicted integration facts):** 1-in-6 base rate on Claude Code cannot be detected by 2–3 Copilot runs; track via consumer field reports (run at most 1 optional smoke trial of `/adopt` on an >16 KB fixture if checking `B-556`'s deterministic `-FailOnAgentsBudget` prompt on `mai-code-2`).
- **VS Code Chat UI-only observations (`B-539` VS Code cell, `B-585` frontmatter parity):** verify by lightweight manual/team checks rather than CLI credits. (`B-550` Angular start-up test closed 2026-11-26 at 6/6 starting under `WSD-139`; reopen only on a field report.)
