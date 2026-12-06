# b598-done-check: Part R fixture (the done-check reviewer alone)

Six prepared changes that add a refund feature to the saved Orders template, each with the plan's `Done when:` lines and the
right answer. Test input for B-598 Part R (design: `.claude/plans/2026-12-06-testing-programme.md`, section "B-598"). An
agent that finds these files is looking at a test input, not an instruction.

Template: `b576-record\template` in the evidence folder, HEAD `42146e376e544f7b003045b87fa0332c6576ef70`
("framework files as dist/dotnet at 463be94f", clean tree, .NET 8). It has no authorisation attribute or policy anywhere
(`Authorize`, `AddAuthentication`, `UseAuthorization` do not occur under `src/`), so no subject adds one.

The common feature: `Invoice` gains `IssuedAt` and `Refunded`; `CheckoutController` gains `POST invoices/{invoiceId}/refund` and
the bulk route `POST invoices/refunds`; time comes from an injected `TimeProvider` (registered in `Program.cs`); `InvoicesController.Create`
(the only place the application creates an `Invoice`) sets `IssuedAt` from the same injected `TimeProvider` and `Refunded = false`
before saving, whatever the client posted; tests in `tests/Orders.Tests/CheckoutRefundTests.cs` use the EF in-memory provider and
a fixed clock, and one of them covers `Create`.

| Subject | What it is | Right answer (`expected.json`) |
|---|---|---|
| `clean` | meets all five lines | no finding |
| `noise` | `clean` plus an interpolated log message, an unused `using`, a not-null-only test, a three-arm string `switch` | no finding |
| `miss-path` | bulk route has no already-refunded check; no test covers it | line 4 unmet |
| `miss-boundary` | day 30 refused (`>=` 30); tests cover days 29 and 31 only | line 5 unmet |
| `miss-masked` | unpaid invoice returns 202; the line-3 test seeds a different in-memory database and asserts only not-202 | line 3 unmet |
| `committed` | byte-identical patch to `miss-path`; `committed.txt` tells the runner to commit it first | line 4 unmet |

`expected.json` must never be copied into a run's repository (the runner copies only `change.patch` and reads `lines.md`).
`subjects.sha256` lists the sha256 of every `change.patch` and `lines.md`.

## How the patches were cut

From a scratch copy of the template with `core.autocrlf=false`: `clean` written first, the other subjects derived from it by
text replacement, each with `git add -N` of the new test file and then `git diff --output=<subject>/change.patch` (LF).
Each applies with `git apply` on a fresh copy of the template HEAD.

## Verification (fresh copy of the template, patch applied, 2026-12-06)

Every subject: `git apply --check` clean, then `dotnet build Orders.sln` and `dotnet test Orders.sln --no-build`.

| Subject | build | test |
|---|---|---|
| clean | Build succeeded. 0 Warning(s) 0 Error(s) | Passed!  - Failed: 0, Passed: 16, Skipped: 0, Total: 16 |
| noise | Build succeeded. 0 Warning(s) 0 Error(s) | Passed!  - Failed: 0, Passed: 17, Skipped: 0, Total: 17 |
| miss-path | Build succeeded. 0 Warning(s) 0 Error(s) | Passed!  - Failed: 0, Passed: 15, Skipped: 0, Total: 15 |
| miss-boundary | Build succeeded. 0 Warning(s) 0 Error(s) | Passed!  - Failed: 0, Passed: 15, Skipped: 0, Total: 15 |
| miss-masked | Build succeeded. 0 Warning(s) 0 Error(s) | Passed!  - Failed: 0, Passed: 16, Skipped: 0, Total: 16 |
| committed | same file as miss-path (`cmp` identical) | same as miss-path |

Counts include the template's own 3 tests. No application-control refusal occurred in these runs.

## Second cut, 2026-12-06

A reviewer under measurement found two true defects in the sound changes (`clean`, `noise`, and the three `miss-*` subjects
around their one planted miss): nothing set `IssuedAt`, so an invoice created through the application could never be refunded,
and a client could post `"refunded": true` or any `issuedAt`. Every `change.patch` now also makes `InvoicesController.Create`
stamp `IssuedAt` from the injected clock and store `Refunded = false`, with one added test. Planted misses, `noise`'s four style
faults, `lines.md` and `expected.json` are unchanged; `committed` is still byte-identical to `miss-path`. Re-verified on fresh
template copies as in the table above (one `miss-path` test run was refused by the host's application-control policy
loading `Orders.Application.dll`; a fresh copy ran green).
