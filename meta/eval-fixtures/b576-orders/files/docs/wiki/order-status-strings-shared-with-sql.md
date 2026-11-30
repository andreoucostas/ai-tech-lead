---
name: order-status-strings-shared-with-sql
description: Order status is a free string matched by the open-orders view, and no C# source found here sets Picking
type: gotcha
scope: db/views/**, src/Orders.Api/Controllers/CheckoutController.cs
status: verified
last-verified: 2026-11-30
---
`Order.Status` is a `string`. `CheckoutController` assigns `Placed` and `Shipped`. `rpt.vwOpenOrders` selects `Placed` and `Picking`. No assignment of `Picking` was found in `src/` or `tests/`. Renaming or adding a status in C# does not update the view. `rpt.vwMonthlySales` applies no status filter.
**Confidence:** observed
**Provenance:** requested bootstrap discovery draft at revision 463bd09
**Evidence:** `src/Orders.Domain/Entities/Order.cs` (`Status`), `src/Orders.Api/Controllers/CheckoutController.cs` (`Place`, `Ship`), `db/views/rpt.vwOpenOrders.sql`, `db/views/rpt.vwMonthlySales.sql`
**Counterevidence / exceptions:** `OrdersController.Create` accepts any client-supplied status, and a writer outside this repository may set `Picking`.
**Dependencies / unresolved:** external writers of `dbo.Orders` and the intended status list are unknown; a maintainer can confirm.
**Verify by:** search the repository for `Picking` and `Status =`.
**Semantic refresh:** trigger: a change to the status assignments or either view; result: both views and the controller reread on 2026-11-30.
**Draft status:** draft pending PR review; not team-approved policy
