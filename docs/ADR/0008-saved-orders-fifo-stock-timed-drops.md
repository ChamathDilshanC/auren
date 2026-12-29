# ADR-0008 — Saved orders, FIFO stock and timed drops

- **Status:** Accepted (2026-12-28)
- **Deciders:** ChamathDilshanC

## Context

The checkout was a demo: it stored nothing, and nothing in the store could run out. The
maintainer asked for sizes that fit the product (shoes are bought by foot size), stock
management with first in, first out (FIFO) costing, releases in the style of a streetwear
drop, and an order management page with charts. Payments stay in test mode.

Two properties are hard to get right outside the database. Two shoppers may buy the last
unit at the same moment, and an order must either be saved with its stock taken or not
happen at all.

## Decision

- **Postgres functions own every stock change.** `place_order`, `transition_order`,
  `receive_stock` and `write_off_stock` each run in one transaction and lock the affected
  products in id order. The API checks prices, sizes and drop windows first; the functions
  own what must be atomic.
- **Stock is a queue of lots with a ledger.** A delivery adds one lot per size with its unit
  cost. Sales and write-offs consume the oldest lot first. Each change is also written to
  `stock_movements`, so every order line has a real cost and a cancellation returns units to
  the lots they came from.
- **Tracking is opt-in per product.** A product can always be bought until its first
  delivery is received, which turns `track_stock` on. Nothing sells out on the day the
  migration is applied.
- **The API prices the order.** The browser sends products, sizes, quantities and the total
  it showed. A different total is refused (`price_changed`). Unknown fields are refused, so
  card details cannot be submitted.
- **An idempotency key makes retries safe.** The browser chooses it per checkout. A repeated
  request returns the first order and takes no more stock.
- **Refusals are machine-readable.** A 409 carries `details.reason`, so the storefront can
  name the piece and offer a fix.
- **The browser orders through the storefront's own origin.** `POST /api/orders` on the
  storefront forwards an allowlist of fields. The strict CSP stays as it is, and the
  storefront can expire its cached catalog after a sale.
- **A drop is a time window** (`starts_at`, optional `ends_at`) with an optional limit per
  product and order. Its products stay visible, with a countdown. The API's clock decides.
- **Sizes come from the category, and the chart is computed.** The API defines the sizes of
  each category and converts EU footwear sizes to UK, US and foot length from the definitions
  of the size systems (Paris points, barleycorns).
- **Published stock is capped at 10 per size**, so the catalog does not reveal the inventory.

## Alternatives considered

| Option | Why not |
|---|---|
| A free size-conversion API | The conversion never changes. A remote call would add latency, a limit and a way to fail, for data that fits in twelve rows |
| Stock logic in Python over several PostgREST calls | No transaction across calls: concurrent orders could oversell, and a failure half-way would leave stock taken without an order |
| One stock counter per size | Cannot give a FIFO cost or show where units went |
| Weighted average cost | Simpler, but the maintainer asked for FIFO |
| Reserving stock when a piece enters the bag | Bags live in the browser and are often abandoned. Reservations need expiry jobs, and they let one visitor block a drop |
| The browser calling the API directly | Needs a wider CSP and CORS use, and the storefront would not know when to refresh its cache |
| Hiding the products of a drop until it starts | A drop lives from its announcement; the countdown is the point |

## Consequences

- **The database holds personal data for the first time** (name, email, phone, address). The
  new tables have RLS on, no policies and no privileges for the browser roles: only the API's
  service role can read them. Retention and deletion rules are an **Open Question**.
- **The migrations come first.** They only add tables and columns, apart from re-sizing
  footwear that carried letter sizes. They must be applied before the API that uses them
  deploys ([DEPLOYMENT.md](../DEPLOYMENT.md#release-checklist)).
- **Stock is taken when the order is placed**, not when something enters the bag. A shopper
  can lose the last unit at checkout, and is told so before anything is saved.
- **`POST /v1/orders` is public and has no rate limit of its own.** A bot could take stock
  with false orders. A Vercel Firewall rate-limit rule is recommended before real trading.
- **The shop sends no email.** The confirmation page and receipt are the only notice.
- Verified locally: 20 parallel orders for 5 units placed exactly 5 orders.
