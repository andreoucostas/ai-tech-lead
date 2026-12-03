# Architecture Decisions

Append-only ADR log. Entries are added by the `create-adr` skill (format: `## ADR-NNN: <title>` with Date / Status / Decision / Context / Alternatives considered / Consequences). The one-line index lives in `AGENTS.md > Architecture Decisions`.

## ADR-001: Integration events are versioned by schema file

- **Date**: 2026-11-30 (recorded from code; decision date unknown)
- **Status**: Observed, not ratified
- **Decision**: Each event declares `[EventVersion(n)]` and is registered with `contracts/events/<topic>.v<n>.schema.json`. `OutboxDispatcher` publishes to `<topic>.dlq` when the two versions differ.
- **Context**: Not recorded.
- **Alternatives considered**: Not recorded.
- **Consequences**: The check compares version numbers taken from the attribute and the file name; it does not validate the payload against the schema. An unregistered event is dropped without a log.
- **Review notes**: Evidence: `src/Orders.Infrastructure/Messaging/EventRegistry.cs`, `src/Orders.Infrastructure/Messaging/OutboxDispatcher.cs`.

## ADR-002: Reports read SQL views through a dedicated login

- **Date**: 2026-11-30 (recorded from code; decision date unknown)
- **Status**: Observed, not ratified
- **Decision**: Exports read `rpt.*` views with the `Reporting` connection string, which a code comment says signs in as `ReportReader`; grants are per view.
- **Context**: Not recorded.
- **Alternatives considered**: Not recorded.
- **Consequences**: A new view needs its own grant, applied after the views.
- **Review notes**: Evidence: `src/Orders.Reporting/IReportReader.cs`, `db/security/reporting-grants.sql`.

## ADR-003: The outbox is an in-process in-memory queue

- **Date**: 2026-11-30 (recorded from code; decision date unknown)
- **Status**: Observed, not ratified; intent unknown
- **Decision**: `IOutbox` is implemented by `InMemoryOutbox` and drained by the `OutboxProcessor` hosted service.
- **Context**: Not recorded.
- **Alternatives considered**: Not recorded.
- **Consequences**: Queued events do not survive a restart and are not written in the same transaction as the order change (DEBT-001).
- **Review notes**: Evidence: `src/Orders.Infrastructure/Messaging/InMemoryOutbox.cs`, `src/Orders.Api/Program.cs`.
