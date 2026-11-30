# Tech Debt Register

> One block per item. Sort by severity then effort. Reference items by ID in commit messages and PRs.
> Run `/debt [area]` to find and fix items. Run `/docs-sync` to check for staleness.

---

## DEBT-001: Queued events can be lost

- **Key**: messaging::non-durable-outbox
- **Category**: Architecture
- **Severity**: Critical
- **Effort**: XL (needs spike)
- **Files**: `src/Orders.Infrastructure/Messaging/InMemoryOutbox.cs:7`, `src/Orders.Infrastructure/Messaging/OutboxProcessor.cs:18`, `src/Orders.Api/Controllers/CheckoutController.cs:25`

### Issue
Order status is saved first and the event is then queued in memory, so a restart loses it. The processor dequeues before dispatch and catches nothing; an unhandled publish or handler exception loses that event and, under the .NET 8 default background-service behaviour, stops the host.

### Recommended fix
Write a durable outbox record in the same transaction as the state change, with retry and duplicate handling. Needs a schema and delivery-semantics decision.

---

## DEBT-002: API binds and returns domain entities

- **Key**: api::entity-binding
- **Category**: API Design
- **Severity**: High
- **Effort**: M (half day)
- **Files**: `src/Orders.Api/Controllers/OrdersController.cs:25`, `src/Orders.Api/Controllers/InvoicesController.cs:25`, `src/Orders.Api/Controllers/CustomersController.cs:25`, `src/Orders.Api/Controllers/ProductsController.cs:25`

### Issue
Create endpoints persist whatever the client sends, including `Id`, `Status`, `Total`, `Amount` and `Paid`, with no validation.

### Recommended fix
Add request and response types with validation. This changes a public contract.

---

## DEBT-003: Checkout actions have no state guard

- **Key**: checkout::unguarded-transitions
- **Category**: Architecture
- **Severity**: High
- **Effort**: M (half day)
- **Files**: `src/Orders.Api/Controllers/CheckoutController.cs:21`, `src/Orders.Application/Orders/OrderLifecycle.cs:11`

### Issue
Place and ship overwrite `Status` from any state, with no concurrency token. Issuing an invoice records nothing and emits a new event with a new `EventId` on every call. `Place` does not set `PlacedAt`.

### Recommended fix
Confirm the allowed transitions, then enforce them atomically and record invoice issue.

---

## DEBT-004: Publisher does not send messages

- **Key**: messaging::stub-publisher
- **Category**: Architecture
- **Severity**: High
- **Effort**: L (1-2 days)
- **Files**: `src/Orders.Infrastructure/Messaging/ServiceBusPublisher.cs:10`

### Issue
`ServiceBusPublisher` only logs the topic and reports success, including for dead-letter publishes. No Service Bus package is referenced.

### Recommended fix
Implement the transport, or confirm the stub is intended and name it accordingly.

---

## DEBT-005: Feature-flag file is not part of the API project

- **Key**: reporting::flags-file-not-deployed
- **Category**: Architecture
- **Severity**: High
- **Effort**: S (<1hr)
- **Files**: `src/Orders.Api/Controllers/ReportsController.cs:17`, `src/Orders.Api/Orders.Api.csproj`, `tests/Orders.Tests/Orders.Tests.csproj:17`

### Issue
`ReportsController` reads `config/feature-flags.json` under the content root, but only the test project copies that file. Unless something outside this repo places it there, report requests throw while tests pass.

### Recommended fix
Confirm how deployment supplies the file; otherwise include it in the API project's output and content root.

---

## DEBT-006: Target framework is past end of support

- **Key**: dependencies::net8-end-of-support
- **Category**: Dependencies
- **Severity**: High
- **Effort**: L (1-2 days)
- **Files**: `src/Orders.Api/Orders.Api.csproj:3`, `src/Orders.Domain/Orders.Domain.csproj:3`, `src/Orders.Application/Orders.Application.csproj:3`, `src/Orders.Infrastructure/Orders.Infrastructure.csproj:3`, `src/Orders.Reporting/Orders.Reporting.csproj:3`, `tests/Orders.Tests/Orders.Tests.csproj:3`

### Issue
All projects target `net8.0`, whose published Microsoft support ended on 2026-11-10 (not checked online in this run).

### Recommended fix
Upgrade with the `dependency-audit` skill.

---

## DEBT-007: Money columns have no declared precision

- **Key**: persistence::money-precision
- **Category**: Data Access
- **Severity**: Medium
- **Effort**: S (<1hr)
- **Files**: `src/Orders.Infrastructure/Persistence/Configurations/OrderConfiguration.cs:9`, `src/Orders.Infrastructure/Persistence/Configurations/InvoiceConfiguration.cs:9`, `src/Orders.Infrastructure/Persistence/Configurations/ProductConfiguration.cs:9`

### Issue
`Total`, `Amount` and `Price` rely on provider defaults for precision and scale. The required rule is not recorded, and the deployed column types are not visible here.

### Recommended fix
Confirm the rule and the deployed schema, then declare precision explicitly.

---

## DEBT-008: Quote clients block threads and create their own HttpClient

- **Key**: services::quote-client-sync-http
- **Category**: Async
- **Severity**: Medium
- **Effort**: S (<1hr)
- **Files**: `src/Orders.Application/Services/PricingClient.cs:5`, `src/Orders.Application/Services/ShippingClient.cs:5`, `src/Orders.Application/Services/TaxClient.cs:5`

### Issue
Each call creates an undisposed `HttpClient`, blocks on `.Result` and puts an unescaped id in a hard-coded URL. No registration or caller was found.

### Recommended fix
Delete them if unused; otherwise use injected typed clients, async calls and configured URLs.

---

## DEBT-009: Scheduled jobs have no runner here

- **Key**: jobs::no-scheduler
- **Category**: Architecture
- **Severity**: Medium
- **Effort**: M (half day)
- **Files**: `src/Orders.Application/Jobs/JobSchedule.cs:9`, `src/Orders.Application/Jobs/NightlyReconciliationJob.cs:6`, `src/Orders.Application/Jobs/PurgeStaleCartsJob.cs:6`

### Issue
Nothing in this repo reads the schedule or lock names, and both job bodies are empty. An external runner is neither shown nor ruled out.

### Recommended fix
Confirm the runner, then wire the jobs or remove them.

---

## DEBT-010: CSV export output is not valid for all data

- **Key**: reporting::unescaped-csv
- **Category**: API Design
- **Severity**: Medium
- **Effort**: M (half day)
- **Files**: `src/Orders.Reporting/IReportReader.cs:23`

### Issue
Rows are joined with commas without a header, escaping or invariant formatting, and the whole result is buffered in memory.

### Recommended fix
Write escaped, culture-invariant CSV as a stream. Check consumers before changing the format.

---

## DEBT-011: Main behaviour is untested and no CI runs the tests

- **Key**: testing::behaviour-and-ci-gap
- **Category**: Testing
- **Severity**: Medium
- **Effort**: L (1-2 days)
- **Files**: `tests/Orders.Tests/EventRegistryTests.cs`, `tests/Orders.Tests/ReportCatalogTests.cs`, `.github/workflows/docs-sync-check.yml`

### Issue
The two test classes cover event registration and report visibility only. Checkout, dispatch, version mismatch and report grants are untested, and the one committed workflow is the framework's docs check.

### Recommended fix
Add dispatcher and checkout tests with the `add-tests` skill and run `dotnet test Orders.sln` in CI.

---

## DEBT-012: List endpoints are unbounded

- **Key**: api::unbounded-lists
- **Category**: Performance
- **Severity**: Medium
- **Effort**: M (half day)
- **Files**: `src/Orders.Api/Controllers/OrdersController.cs:16`, `src/Orders.Api/Controllers/InvoicesController.cs:16`, `src/Orders.Api/Controllers/CustomersController.cs:16`, `src/Orders.Api/Controllers/ProductsController.cs:16`

### Issue
Each list loads the whole table with change tracking and no `CancellationToken`.

### Recommended fix
Add `AsNoTracking`, cancellation and paging. Paging changes the response contract.

---

## DEBT-013: Unused contracts and flag

- **Key**: application::unused-declarations
- **Category**: Architecture
- **Severity**: Low
- **Effort**: S (<1hr)
- **Files**: `src/Orders.Application/Contracts/MoneyDto.cs`, `src/Orders.Application/Contracts/AddressDto.cs`, `src/Orders.Application/Contracts/OrderLineDto.cs`, `src/Orders.Application/Contracts/PagedResultDto.cs`, `src/Orders.Application/Contracts/ShippingQuoteDto.cs`, `config/feature-flags.json:5`

### Issue
No reference to these records or to `orders.checkout.v2` was found in source or tests.

### Recommended fix
Confirm no outside consumer, then remove them.

---

## Dismissed proposals — do not re-propose without materially changed evidence

> These are reviewed claims the team determined are not debt. Keep every row for auditability.
> A later scan may reopen one only by naming the concrete evidence delta in a new active item.

| Key | Affected paths / symbols | Evidence reviewed | Dismissed | Reason |
|-----|--------------------------|-------------------|-----------|--------|
| _(none)_ | _ | _ | _ | _ |

---

## Trojan Horse Opportunities

- **Checkout and messaging**: DEBT-001, DEBT-003, DEBT-004
- **API**: DEBT-002, DEBT-012, DEBT-013
- **Reporting**: DEBT-005, DEBT-010
- **Platform**: DEBT-006, DEBT-011
