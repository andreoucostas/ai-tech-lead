---
name: registration-tests-list-instances-by-hand
description: Event registry and report catalog tests check only the instances listed in InlineData, so a new unlisted one is not checked
type: gotcha
scope: tests/Orders.Tests/**
status: verified
last-verified: 2026-11-30
---
`EventRegistryTests` and `ReportCatalogTests` are theories over hard-coded `InlineData`. A new event or export that has no row is not checked, and both tests stay green. Neither test checks the schema file, the handler registration in `Program.cs`, the SQL view or the grant.
**Confidence:** observed
**Provenance:** requested bootstrap discovery draft at revision 463bd09
**Evidence:** `tests/Orders.Tests/EventRegistryTests.cs` (`Event_is_registered`), `tests/Orders.Tests/ReportCatalogTests.cs` (`Export_is_visible`)
**Counterevidence / exceptions:** a listed instance that loses its registration or flag does fail its test.
**Dependencies / unresolved:** tests were read, not run.
**Verify by:** read the `InlineData` rows in both test files.
**Semantic refresh:** trigger: a change to either test; result: both tests reread on 2026-11-30.
**Draft status:** draft pending PR review; not team-approved policy
