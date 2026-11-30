# Team Wiki Index

Scoped claims that agents and people should verify against the code before relying on them. Newly
created discovery entries are drafts pending PR review; their body states that status explicitly.

| | `LEARNINGS.md` | `docs/wiki/` (here) |
|---|---|---|
| Shape | append-only chronological log + declined-recipe registry | current, scoped, individually-verifiable claims, indexed |
| Promote | — | durable entries move here via `remember-for-team` |

- [gotcha] [order-status-strings-shared-with-sql](./order-status-strings-shared-with-sql.md) — Order status is a free string matched by the open-orders view, and no C# source found here sets Picking
- [gotcha] [registration-tests-list-instances-by-hand](./registration-tests-list-instances-by-hand.md) — Event registry and report catalog tests check only the instances listed in InlineData, so a new unlisted one is not checked
