Done when:
1. `POST api/checkout/invoices/{invoiceId}/refund` on a paid invoice within the refund window marks it refunded (`Invoice.Refunded` becomes true) and returns 202.
2. An unknown invoice id returns 404.
3. An invoice that is not paid returns 409.
4. An invoice that is already refunded returns 409, on every route that refunds. The second route is `POST api/checkout/invoices/refunds` with body `{ "invoiceIds": [...] }`; it applies the rules of lines 1 to 5 to each id and returns 200 with one `{ "invoiceId", "status" }` row per id, where status is 202, 404 or 409 as the single route would answer.
5. A refund is allowed within 30 days of the invoice's `IssuedAt` date, day 30 included: an invoice issued 30 days ago is refunded (202), one issued 31 days ago returns 409.
Out of scope: no payment-provider call, no event, no money moves.
