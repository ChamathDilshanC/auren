# AUREN — Product Requirements Document

| Field | Value |
|---|---|
| Product | AUREN interactive lookbook store + admin panel |
| Maintainer | [@ChamathDilshanC](https://github.com/ChamathDilshanC) |
| Document status | Living document — statuses updated with each merged task |
| Last reviewed | 2026-12-29 |

Status legend: **Implemented** · **Verified** · **Proposed** · **Assumption** · **Open Question**
(see [docs/README.md](README.md#evidence-legend)).

## 1. Executive summary

AUREN is a fashion e-commerce storefront presented as a **full-viewport, extremely
interactive techwear lookbook**. Each slide is one invented collaboration "look"
(for example *Asker × KODA, AW26*): a transparent cut-out model on a light-grey
seamless studio floor, a giant pale wordmark behind them, and frosted, shoppable
hotspot tags pointing at each garment. Visitors browse looks with a masked wipe
transition, pick sizes straight from hover tags, open a quick-view drawer, build a
bag, search the archive, switch currencies (LKR by default, at live daily rates) and order
through a test-mode checkout that ends with a printed receipt. Stock, shoe sizes and timed
drops decide what can be bought.

An **admin panel** gives the store operator full control of what the storefront
shows: looks, their order and publication, cut-out images, the subject bounding box
that drives figure layout, every garment with its hotspot position, tag side, price,
colour swatches, crop zoom and copy, plus currencies and store settings. It also runs the
shop: orders, first-in-first-out stock and drops, with charts.

## 2. Problem statement

Standard product grids flatten fashion collaborations into thumbnails and lose the
styling context — how pieces are worn together. Editorial lookbooks keep that
context but are rarely shoppable and usually require a developer for every change.
AUREN needs an editorial, shoppable lookbook whose content is fully operator-managed.

## 3. Product vision

"An editorial lookbook you can shop without leaving the look." Motion and
typography carry the brand; every piece is one hover away from the bag; operators
publish a new collaboration in minutes without touching code.

## 4. Target users and personas

| Persona | Needs | Status |
|---|---|---|
| **Visitor / shopper** — style-conscious, desktop or phone | Browse looks quickly, understand each garment, pick size, see price in own currency | Assumption |
| **Store operator (admin)** — merchandiser or owner | Add/edit looks and garments, place hotspots visually, set prices and currencies, publish/unpublish | Assumption |
| **Developer / maintainer** | Clear architecture, reproducible setup, strict governance | Implemented ([AGENTS.md](../AGENTS.md)) |

## 5. Goals and non-goals

**Goals**

- G1 — A lookbook storefront matching the interaction specification exactly (§8).
- G2 — An admin panel that controls every storefront-visible datum (§9).
- G3 — A secure, typed API that is the only writer to the database (§10).
- G4 — A documented, reproducible, governed multi-repository codebase.

**Non-goals (current phase)**

- Real payment or invoicing. Orders are saved and handled in the admin (FR-040), but the
  checkout runs in **test mode**: it takes test cards only and charges nothing.
- Customer accounts — "Account" in the nav is a placeholder link.
- Emails to customers, discounts, taxes, shipping carriers, returns after delivery.
- Internationalised copy (documentation and UI are English).
- A Brand Book (opt-in only, [AGENTS.md §25](../AGENTS.md#25-brand-book--explicit-opt-in-only)).

## 6. MVP scope

Storefront lookbook with all interactions in §8; admin panel with authentication,
looks, products/hotspots, image upload, currencies and settings; FastAPI service
with public catalog and admin endpoints; Supabase schema, RLS and seed containing the
five reference looks and twelve garments.

## 7. Roles and permission boundaries

| Role | Can | Cannot |
|---|---|---|
| Anonymous visitor | Read **published** looks/products, active currencies, store settings (via API `GET /v1/catalog`); keep a bag in their own browser; place an order | Read any order, or write anything else server-side |
| Authenticated non-admin | Same as anonymous | Use any admin endpoint (API returns 403) |
| Admin (`app_metadata.role = "admin"`) | All admin endpoints: CRUD looks/products, upload images, edit currencies and settings, handle orders, stock and drops | Change auth/roles through the panel (granting admin is a documented SQL/CLI step) |
| API service (service-role key) | Full database and storage access on behalf of verified admins | Be reached by browsers with its key (key never leaves the server) |

## 8. Storefront functional requirements

Priority: **P0** must-have for MVP, **P1** should-have, **P2** nice-to-have.

| ID | Requirement | Priority | Status |
|---|---|---|---|
| FR-001 | Full-bleed stage (no margins, page never scrolls) with radial grey gradient and SVG grain overlay; one layer per published look in admin order | P0 | Implemented · Verified |
| FR-002 | Figure layout: subject height = 80 % vh, feet line at 90.5 % vh, subject centred at 50 vw, width cap 50 % vw; phones < 640 px use 60 % / 78 % / 62 %; recomputed on resize; elliptical floor shadow | P0 | Implemented · Verified |
| FR-003 | Background wordmark (collab in caps) with per-character masks, fitted to ≤ 94 % vw (125 % in fullscreen), rolling letter swap on slide change | P0 | Implemented · Verified |
| FR-004 | Signature slide transition (1150 ms): coincident clip-path wipes, figure transforms + blur, seam hairline with "02 — VESPER" label; no opacity fades | P0 | Implemented · Verified |
| FR-005 | Navigation by arrows, ←/→ keys, dots, wheel (> 18 delta, 1.3 s lock), index overlay and drag (> 70 px, figure follows at 0.35×, spring-back); wraps around | P0 | Implemented · Verified |
| FR-006 | Slide counter with two digit reels, "/05" total and progress line `scaleX(n/total)` | P1 | Implemented · Verified |
| FR-007 | Info block (collab, season, "This look N positions", size range, look total) with line-masked swaps; "+" adds every available item in size M (or the closest available size), 220 ms apart, then opens the quick view of a shoe so the shopper picks its size; a drop adds a line with its name and countdown | P0 | Implemented · Verified |
| FR-008 | Collab mark (bottom-right) with clip-path wipe swap | P2 | Implemented · Verified |
| FR-009 | Hint row with "Drag to browse", five dot buttons, "Hold to zoom" | P1 | Implemented · Verified |
| FR-010 | Hotspots: pinging dot, leg, frosted tag (name, blue price, caret); hover reveals the product's size chips (sold-out sizes struck through and disabled); a drop's countdown or "Sold out" under the price; chip adds to bag; tag click opens quick view; staged in/out animations; tags flip/shift to stay on screen | P0 | Implemented · Verified |
| FR-011 | Quick-view drawer: close-up crop with zoom-in and slow pan, code line, name, price, description, colour swatches (flash on change), size grid, add button (shake + "Select a size" without size; blue sweep + "Added ✓" with size), accordion (Composition, Fit & care, Shipping) | P0 | Implemented · Verified |
| FR-012 | Fly-to-bag: 120×150 crop clone arcs to the Bag label (950 ms); bag count rolls; success toast "Added — <name>, <size>" for 2.2 s (goey-toast, bottom centre, clear of the hint row) | P0 | Implemented · Verified |
| FR-013 | Bag drawer: rows with thumbnail, meta, quantity −/+, line price, Remove (collapse + slide); empty state; subtotal, shipping (free over threshold, otherwise flat fee — both admin-set), total, "Checkout →" to `/checkout`; bag persists in `localStorage` | P0 | Implemented · Verified |
| FR-014 | Search overlay: huge input, live filtering, "12 PIECES ACROSS 5 LOOKS" / "3 PIECES MATCHING "BOOT"" counter, 4:5 crop results; result click goes to the look then opens its quick view | P1 | Implemented · Verified |
| FR-015 | Index overlay: five columns with full-model cards (each figure placed by its subject box: 82 % of the card high, feet at 90 %, so every model shows head to feet at the same size), number and meta, active outline, staged reveal; card click goes to that look; horizontal scroll-snap on phones | P1 | Implemented · Verified |
| FR-016 | Hold-to-zoom lens (200 ms hold, < 6 px movement): 230 px circle at 2.4× following the pointer | P1 | Implemented · Verified |
| FR-017 | Currency selector (LKR, USD, EUR, GBP, JPY in the seed — admin-managed) with clip-path menu; every visible price counts to the new currency over 900 ms; the first-visit currency is the store default (LKR); symbols ending in a letter get a no-break space (`Rs 412,920.00`) | P1 | Implemented · Verified |
| FR-018 | Fullscreen focus mode (button or F): layers scale 1.1 from 50 % 60.5 % (5.5 % headroom, 6.5 % below the feet), chrome clips away, wordmark refits | P2 | Implemented · Verified |
| FR-019 | Custom cursor on fine pointers with contextual labels; enlarged recording mode via `?rec` (also skips the loader) | P2 | Implemented · Verified |
| FR-020 | Intro: ink loader with rising store-name letters and 000→100 counter, wipe-up, then the choreographed reveal of look 01 | P1 | Implemented · Verified |
| FR-021 | Mouse parallax (lerp 0.06) on figures and the opposing wordmark | P2 | Implemented |
| FR-022 | Responsive rules at ≤ 1100, ≤ 900 and ≤ 640 px; touch drag via pointer events; custom cursor hidden on coarse pointers | P0 | Implemented · Verified |
| FR-023 | Catalog loaded from the API (`GET /v1/catalog`) and cached; admin changes refresh it on demand, so they show on the next page load (15 s background refresh as the fallback); bundled seed snapshot used when the API is not configured or unreachable | P0 | Implemented · Verified (local end to end) |
| FR-024 | Store name (logo, loader, page title) comes from admin settings; default **AUREN** | P1 | Implemented |
| FR-025 | Checkout page `/checkout` (demo, `noindex`): delivery (admin fee, free over threshold) or store pickup (free); contact first, then delivery and payment; a field is checked when it is left and everything on submit, then live; first invalid field focused; order summary with thumbnails, currency switch, savings and the rate source. From 1100 px the whole checkout fits one screen (contact and delivery, payment, summary with the pay button), with type and spacing that grow with the screen; sticky summary with the pay button from 900 px; below that a collapsible summary and a fixed pay bar | P0 | Implemented · Verified |
| FR-026 | Payment methods: card in **test mode** (allowlisted test numbers only, "Use test card" fills one; Visa, Mastercard and Amex logos), cash on delivery, pay at pickup; Koko, Mintpay and Payzy (buy now, pay later) and Apple Pay, Google Pay and PayPal shown in one small row with their official logos as **under development**; coupon field is a placeholder | P0 | Implemented · Verified |
| FR-027 | Confirm: the order is saved through the API with a progress toast (never with card data), then the bag is cleared (in every tab) and the card fields are emptied; confirmation with the order number and a printed, tear-off receipt. A refusal names the piece, refreshes the stock and offers "Change to n" or "Remove"; an unclear outcome is reported as unconfirmed, and a retry cannot order twice | P0 | Implemented · Verified (local end to end) |
| FR-028 | Toasts for the lookbook and checkout through goey-toast (success, info, error, progress), announced to screen readers | P1 | Implemented · Verified |
| FR-029 | What can be bought: sold-out sizes disabled, "Only n left" from 3 units, quantities stop at the stock (at most 10 per line); a drop counts down, unlocks by itself, ends and limits units per order; shoes use EU sizes with a UK / US / foot-length guide and never get a default size | P0 | Implemented · Verified (local) |

### Storefront acceptance criteria (selected)

- **AC-001** At 1440×900 the look-01 subject occupies 720 px of height with its feet
  at y = 814.5 px (±1 px) and is horizontally centred.
- **AC-004** During a transition both clip edges coincide (single seam); no element of
  the slide transition animates `opacity`.
- **AC-005** A horizontal drag of 71 px or more changes the look; 69 px or less springs back.
- **AC-010** With a tag whose preferred side would overflow the viewport by more than
  the 12 px margin, the tag renders on the other side.
- **AC-011** Clicking "Add to bag" without a size shakes the size grid and shows
  "Select a size"; with a size it adds exactly one unit.
- **AC-013** Shipping is "Free" when the subtotal (USD) ≥ the admin threshold
  (default 500), otherwise the admin flat fee (default 25), converted to the active currency.
- **AC-014** Typing "boot" shows `3 PIECES MATCHING "BOOT"` with the seed catalog.
- **AC-017** Switching USD → JPY shows prices with no decimals (e.g. `¥187,240`).
- **AC-018** A first-time visitor sees LKR prices. With live rates the order summary
  says "shown in LKR at the daily rate of <date>".
- **AC-025** Submitting an empty checkout shows inline errors, an error toast and focuses
  "Email".
- **AC-026** Card number `4111 1111 1111 1111` is rejected with "Test mode: only test cards
  are accepted"; `4242 4242 4242 4242` with a future date and 3 digits is accepted.
- **AC-027** After confirming, the bag count is 0 and the receipt shows the order number,
  lines, totals and the payment method.
- **AC-029** With one unit left of a size, a bag holding two is refused at checkout without
  saving anything; "Change to 1" lets the order through. Sending the same order twice places
  it once.
- **AC-030a** Before a drop starts, its pieces show "Drops in …" and cannot be added. At the
  start time they unlock without a reload.
- **AC-022** At 390 px wide, Account, Fullscreen and the collab mark are hidden and the
  info block spans the bottom with 16 px margins.

## 9. Admin panel functional requirements

| ID | Requirement | Priority | Status |
|---|---|---|---|
| FR-030 | Email/password sign-in with Supabase Auth; session refreshed server-side; signed-out users redirected to `/login`; non-admin users see an "not authorised" state | P0 | Implemented · Verified |
| FR-031 | Dashboard: 30 days of sales, orders to pack, sizes running out, counts (looks, products, average price) and quick links | P1 | Implemented · Verified |
| FR-032 | Looks list: thumbnail, collab, season, product count, published toggle, move up/down ordering, create (dialog), delete (confirmation dialog) | P0 | Implemented · Verified |
| FR-033 | Look editor: collab names, season, slug, size range as click-to-toggle size boxes (XS to XXL, at least one), published flag, image by upload or URL (natural size detected), subject bounding box set automatically from each new image (transparent cut-out or plain studio background) and re-detectable with "Detect from image", drawn visually on the image with numeric fine-tuning | P0 | Implemented · Verified |
| FR-034 | Product editor inside a look: code (suggested for a new product: the look's existing code, otherwise the collaboration initials and the next number after the store's highest, for example `AA 12`), title, USD price, hotspot placed by clicking/dragging on the image (in the product dialog too, with the quick-view frame outlined), tag side, colour name, swatches (colour pickers), crop zoom with live crop preview, description, composition, fit & care, a category that decides the sizes on offer (letters, EU 36–47 for footwear, "One size" for accessories), sizes as click-to-toggle boxes (pre-set from the look's size range), a live preview, published flag, ordering, delete with confirmation. The product dialog uses the screen width (two columns from 768 px, three from 1280 px) so it needs no scrolling from 1280 × 720 | P0 | Implemented · Verified |
| FR-035 | Currencies: symbol, rate vs USD, decimals, active flag, sort order; the default currency is marked and stays active; with live rates on, each row shows the live rate the storefront uses | P1 | Implemented · Verified (live-rate and default additions: Vitest only, browser pending) |
| FR-036 | Settings: store name, free-shipping threshold (USD), flat shipping fee (USD), shipping note shown in the quick-view accordion, default currency (active only), live-exchange-rates switch | P1 | Implemented · Verified (new fields: Vitest only, browser pending) |
| FR-037 | Every save surfaces success/error feedback; destructive actions require a suiss/ui confirmation dialog; forms validate before submitting | P0 | Implemented · Verified |
| FR-038 | Amounts are shown in the store's default currency (LKR) on every admin page and chart, with a picker for the other active currencies, remembered in the browser. An order shown in the shopper's currency uses the rate stored with it. Prices, costs and shipping are still entered in USD, with the converted amount beside the field | P1 | Implemented · Verified (local) |
| FR-040 | Orders: revenue, orders, average order and profit for 7, 30 or 90 days with charts (suiss/ui); list with status filter, search and paging; order page with lines, FIFO cost, profit, customer, history, next status and cancel (units return to stock) | P0 | Implemented · Verified (local) |
| FR-041 | Stock: units per size with low (≤ 3) and sold-out markers and stock value; receive a delivery (several sizes, unit cost, arrival time); write off with a reason; the first-in-first-out queue; movement history; units in and out per day | P0 | Implemented · Verified (local) |
| FR-042 | Drops: name, note, start, optional end, limit per order and the products released; state (upcoming, live, ended) shown; deleting a drop puts its products on sale | P0 | Implemented · Verified (local) |

### Admin acceptance criteria (selected)

- **AC-030** Calling any `/v1/admin/*` endpoint without a token returns 401; with a
  valid non-admin token returns 403.
- **AC-033** Drawing a box on the image stores fractions within [0, 1] with
  `x0 < x1`, `y0 < y1`; the storefront layout uses the new box after revalidation.
- **AC-035** Uploading a transparent cut-out sets the subject box to the model's visible
  pixels (for example 0.3107 / 0.0031 → 0.7440 / 0.9938 for a 1060 × 1484 portrait), so
  the storefront stands the feet on the floor line with the head in view.
- **AC-034** Clicking on the image while a product is selected moves that product's
  hotspot to the clicked point (4-decimal fractions).
- **AC-032** Unpublishing a look removes it from `GET /v1/catalog` immediately.
- **AC-036** With the refresh configured, a change saved in the admin shows on the
  storefront's next page load; without it, within the 15 s fallback. A failed refresh
  never fails the save.
- **AC-037** Clicking a size box turns that size on or off; saving with no size selected
  shows "Choose at least one size". A new product in a look whose products carry
  `AK 07` is suggested the same code.

- **AC-040** Cancelling an order returns each unit to the lot it came from and removes the
  order from revenue. Two admins acting on the same order: the second is told it changed.
- **AC-041** With lots of 5 at $40 and 5 at $50, selling 6 costs 5 × 40 + 1 × 50 = $250.
- **AC-042** Choosing Footwear offers EU sizes only; the API refuses `M` for a shoe (`422`).

## 10. API and data requirements

| ID | Requirement | Priority | Status |
|---|---|---|---|
| FR-050 | `GET /v1/catalog` returns store settings, active currencies and published looks with published products, ordered | P0 | Implemented · Verified |
| FR-051 | Admin REST endpoints for looks, products, reorder, currencies and settings under `/v1/admin`, protected by Supabase JWT verification (HS256 secret or JWKS) and the admin role claim | P0 | Implemented · Verified |
| FR-052 | `POST /v1/admin/uploads` stores PNG/WebP/JPEG ≤ 10 MB in the public `look-images` bucket and returns its public URL | P0 | Implemented · Verified |
| FR-053 | `GET /health` reports service status and active data backend | P1 | Implemented · Verified |
| FR-054 | In-memory data backend (seeded) for local development and automated tests; Supabase backend for real deployments | P0 | Implemented · Verified |
| FR-060 | Postgres schema with PK/FK/unique/check constraints, `updated_at` triggers, indexes for ordering, RLS enabled on every table with public read of published content only | P0 | Implemented · Verified |
| FR-055 | With `live_exchange_rates` on, `GET /v1/catalog` converts with the day's market rate (free, keyless feed, cached 1 h, stored rates as fallback) and reports `exchange_rates` (`live` + date, or `stored`) | P0 | Implemented · Verified (local) |
| FR-056 | `store_settings.default_currency` must be an active currency; the default cannot be deactivated (`422`) | P1 | Implemented · Verified |
| FR-057 | `POST /v1/orders` prices the order from the catalog, is idempotent per key, accepts no card data and refuses with a reason (`409`); orders, stock and drops have admin endpoints | P0 | Implemented · Verified |
| FR-058 | `GET /v1/size-guide` and the catalog carry the sizes per category and the footwear chart, computed in the API | P1 | Implemented · Verified |
| FR-062 | Orders, stock lots and the movement ledger change only through atomic, first-in-first-out database functions; browser roles have no access to them | P0 | Implemented · Verified (local, pgTAP) |
| FR-061 | Seed with the five reference looks, twelve garments, five currencies (LKR default) and default settings | P0 | Implemented · Verified |

## 11. User workflows

```mermaid
flowchart LR
  V[Visitor opens store] --> L[Loader → look 01 reveal]
  L --> B{Browse}
  B -->|drag / arrows / keys / wheel / dots| L2[Next look]
  B -->|hover tag → size chip| BAG[Fly to bag + toast]
  B -->|click tag| QV[Quick view] -->|size + Add| BAG
  B -->|search / index| PICK[Pick piece or look] --> QV
  BAG --> BD[Bag drawer] --> CO[Checkout: delivery or pickup, contact, payment]
  CO -->|confirm| OK[Order saved, confirmation + receipt]
  CO -->|sold out, price changed, drop over| FIX[Reason + one-click fix] --> CO
```

```mermaid
flowchart LR
  A[Admin signs in] --> D[Dashboard]
  D --> LK[Looks list] --> E[Look editor]
  E -->|upload cut-out, draw subject box| E
  E -->|add product, click image to place hotspot| E
  E -->|publish| S[Storefront shows look after revalidation]
  D --> C[Currencies] & ST[Settings]
  D --> OR[Orders] -->|pack, ship, deliver or cancel| OR
  D --> SK[Stock] -->|receive, write off| SK
  D --> DR[Drops] -->|schedule products| S
```

## 12. Edge cases

- No published looks → storefront shows an empty-state message instead of the stage.
- A look with zero products → info shows "This look 0 positions", total 0, "+" disabled.
- A product without size "M", or with "M" sold out → the "+" button adds the closest
  available size. Shoes are never added without a chosen size.
- A size removed from a product while in a bag → dropped from the bag on load.
- Stock or drops cannot be read → the catalog is served without them; placing an order still
  checks both.
- Units left in a size the product no longer offers → still listed on the stock page.
- A product deleted after it was sold → the order keeps its code, title, colour and price.
- Images failing to load → loader proceeds after a timeout; the figure area stays empty.
- Unknown product IDs in a persisted bag (product deleted) → silently dropped on load.
- Inactive currency persisted as preference → falls back to the store default, then USD.
- Default currency deactivated or missing → the API reports USD as the default.
- Rate feed unreachable → the last good snapshot, else the stored rates
  (`exchange_rates.source = "stored"`).
- Checkout opened with an empty bag (or only unpublished items) → empty state with a link
  back to the lookbook.
- Admin deletes a look → its products cascade-delete.
- Concurrent admin edits → last write wins (**Assumption**; no optimistic locking in MVP).

## 13. Non-functional requirements

| ID | Requirement | Status |
|---|---|---|
| NFR-001 | Storefront never scrolls; `html, body { height: 100%; overflow: hidden }`. The checkout scrolls inside its own fixed container | Implemented · Verified |
| NFR-002 | Slide transitions use clip-path and transforms only | Implemented · Verified |
| NFR-003 | `prefers-reduced-motion: reduce` collapses choreography to near-instant state changes and disables parallax, ping and pan loops | Implemented · Verified |
| NFR-004 | Keyboard: every control reachable and operable; visible focus; Esc closes overlays; drawers are labelled dialogs that move and restore focus | Implemented · Verified |
| NFR-005 | Text contrast ≥ WCAG AA for body copy in drawers and admin (decorative wordmark exempt) | Implemented |
| NFR-006 | Performance target: transitions at display refresh rate on a mid-range laptop; storefront LCP < 2.5 s on fast 4G (**targets, not yet measured**) | Proposed (not measured) |
| NFR-007 | Security: service-role key only on the API server; JWT verified on every admin call; uploads validated; CORS allowlist | Implemented · Verified |
| NFR-008 | No real brand names or logos; all collaborations are invented | Implemented |
| NFR-009 | Reproducible setup documented per module; lockfiles committed | Implemented |

## 14. Dependencies

Next.js + React, Tailwind CSS v4, suiss/ui registry (Base UI), `@supabase/ssr` +
`@supabase/supabase-js`, goey-toast (+ motion), the Kokonut UI receipt printer (vendored,
MIT), FastAPI, Pydantic v2, httpx, PyJWT, Supabase (Postgres, Auth, Storage), the
fawazahmed0 exchange-api (daily rates, [ADR-0006](ADR/0006-live-exchange-rates.md)), Google
Fonts *Inter Tight* (via `next/font`), five cut-out images hosted at `images.higgs.ai`
(reference assets supplied with the specification).

## 15. Constraints

- The lookbook specification fixes timings, easings, sizes and copy; deviations need a
  documented reason.
- Only the five supplied images (or operator-uploaded replacements) are used; all
  thumbnails are crops of the look image.
- Multi-repository layout: parent + three submodules ([ADR-0001](ADR/0001-parent-repo-with-submodules.md)).

## 16. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Reference images are hot-linked from a third-party image proxy | Availability/licensing in production | Re-upload cut-outs to Supabase Storage via the admin panel before launch (**Open Question**: asset rights) |
| Heavy `filter: blur()` and large images on low-end devices | Dropped frames | Blur only during transitions; reduced-motion path; measure before launch |
| Submodule workflow complexity | Pointer drift, confusing clones | Strict merge order and pointer bumps ([AGENTS.md §22](../AGENTS.md#22-submodule-and-multi-repository-workflow)) |
| Float money in transport | Rounding drift | Prices stored `numeric(10,2)`; rounded to 2 decimals at API boundary; totals computed per render |
| Free exchange-rate feed disappears or changes | Prices fall back to stored rates | Two fixed hosts, cached snapshot, stored rates editable in the admin ([ADR-0006](ADR/0006-live-exchange-rates.md)) |

| Public order endpoint without a rate limit | A bot could take stock with false orders | Recommended: a Vercel Firewall rate-limit rule on `POST /v1/orders` and `/api/orders`; cancelling returns the units |
| Orders hold personal data | Privacy obligations | Service role only, no personal data in logs; retention is open (OQ-6) |

## 17. Assumptions

- Operators are few and trusted; role management happens outside the panel.
- Daily market rates are precise enough for display; the stored rates are a manually
  maintained fallback.
- Visitors use evergreen browsers supporting `clip-path`, WAAPI, `backdrop-filter`.

## 18. Open questions

- OQ-1 Payment provider and real payments. The checkout lists Koko, Mintpay, Payzy
  and wallets as under development; choosing and integrating real providers is open.
- OQ-2 What "Account" should do (customer accounts are out of scope today).
- OQ-3 Production hosting. **Resolved 2026-12-28:** Vercel for all three applications
  and Supabase Cloud, on the `auren.chamathdilshan.com` domains
  ([ADR-0005](ADR/0005-vercel-and-supabase-hosting.md)).
- OQ-4 Rights and long-term hosting of the reference cut-out images.
- OQ-5 Live FX rates vs manual rates. **Resolved 2026-12-28:** live daily rates applied by
  the API, stored rates as the fallback, switchable in Settings
  ([ADR-0006](ADR/0006-live-exchange-rates.md)).
- OQ-6 How long orders and their personal data are kept, and how a customer asks for
  deletion.
- OQ-7 Order emails to customers and to the store (none are sent today).

## 19. Success indicators (proposed, unmeasured)

- Look-to-quick-view rate and add-to-bag rate per look (needs analytics — not in MVP).
- Time for an operator to publish a new look (target < 10 minutes).
- Zero failing quality gates on `main`.

## 20. Phased roadmap

| Phase | Scope | Status |
|---|---|---|
| 0 — Governance | AGENTS/CLAUDE, documentation suite, repositories | Implemented |
| 1 — Platform MVP | API, storefront lookbook, admin panel, schema + seed | Implemented · Verified · Deployed (2026-12-28) |
| 2 — Commerce | Saved orders, stock, drops and sales charts | Implemented · Verified (local, 2026-12-28) |
| 2b — Commerce | Real payments, order emails, customer accounts, analytics | Proposed |
| 3 — Operations | Deployment pipelines, monitoring, asset CDN | Proposed (live FX implemented 2026-12-28) |
