# Changelog

All notable changes to the AUREN platform are recorded here. Categories: Added, Changed,
Fixed, Improved, Security, Deprecated, Removed. Versions follow
[Semantic Versioning](https://semver.org), and the four repositories share one version number
([CONTRIBUTING.md](CONTRIBUTING.md#13-changelog-and-versioning)).

## [Unreleased]

## [1.0.0] - 2026-12-29

First public release: the lookbook storefront, the admin panel, the API and the database.
Payments run in test mode, so no money is taken.

### Added

- Engineering governance: canonical `AGENTS.md` (governance v3.2) and `CLAUDE.md`.
- Documentation suite: PRD, architecture, design system, coding standards, quality gates,
  ADR-0001 to ADR-0004, contribution guide and maintainer roster.
- Markdown relative-link checker (`scripts/check-docs.mjs`) and its CI workflow.
- Platform MVP, integrated as submodules at their merged `main` commits:
  - `services/api` (auren-api): FastAPI catalog and admin API with Supabase JWT and
    role verification, image uploads, and memory and Supabase backends.
  - `apps/storefront` (auren-storefront): the interactive lookbook storefront.
  - `apps/admin` (auren-admin): the admin panel for looks, products, hotspots,
    currencies and settings.
- Supabase project: local configuration (ports 554xx, sign-up disabled), the catalog
  schema migration with RLS and the `look-images` bucket, and the generated seed.
- `scripts/create-admin-user.mjs` to create or promote an admin user.
- Documentation: API specification, database schema, and deployment and local runbook.
- Production hosting on Vercel (region `bom1`) and Supabase Cloud (`ap-south-1`) under
  `auren.chamathdilshan.com`, `admin.auren.chamathdilshan.com` and
  `api.auren.chamathdilshan.com` (ADR-0005). The production runbook is in
  `docs/DEPLOYMENT.md`.
- API: Vercel entry point (`app/asgi.py`, `[tool.vercel] entrypoint`).
- API: a public documentation page at `/`, styled like a modern docs site, with search,
  copyable examples and live "Send request" buttons. It covers the public contract only.
- Sri Lankan rupee (LKR, `Rs`) as the store's default currency. A new
  `store_settings.default_currency` setting chooses the currency a first-time visitor sees
  (migration `20261228062412_lkr_default_currency_live_rates.sql`).
- Live exchange rates (ADR-0006): the API applies the day's USD rates from the free,
  keyless fawazahmed0 exchange-api (jsDelivr, with a Cloudflare Pages fallback), caches
  them for an hour, and falls back to the stored rates when the feed fails. The catalog
  reports `exchange_rates.source` (`live` or `stored`) and `as_of`. A new
  `store_settings.live_exchange_rates` switch turns it off. Optional API variables:
  `FX_RATES_ENABLED`, `FX_RATES_TTL_SECONDS`, `FX_RATES_TIMEOUT_SECONDS`.
- Storefront checkout (`/checkout`): contact and delivery details, delivery or store
  pickup, and payment by test card or cash on delivery. Koko, Payzy and Mintpay are shown
  as "under development". It includes an order summary with a currency switch, an order
  confirmation, and a printed receipt (Kokonut UI Receipt Printer, MIT, vendored).
- Storefront: toast notifications through `goey-toast` for add-to-bag, checkout errors
  and order progress.
- Admin: "Default currency" and "Live exchange rates" settings. The currencies table
  marks the default currency, cannot deactivate it, and shows each currency's live rate
  next to its stored rate.
- Admin: the subject box is read from each new image, either from its transparent pixels
  or from a plain studio background. The Subject box section has a "Detect from image"
  button for existing looks.
- Admin: the product dialog has a hotspot picker. Click, drag or use the arrow keys on the
  look, and a dashed blue frame shows the part the quick view crops.
- Admin: sizes are click-to-toggle boxes (XS to XXL) for a look's size range and a
  product's sizes, replacing the typed text. At least one size is required.
- Admin: a new product gets a suggested code: the look's existing code, or the
  collaboration initials with the next number after the store's highest. Its sizes start
  from the look's size range.
- On-demand storefront refresh (ADR-0007): after every successful admin change the API
  calls the storefront's new `POST /api/revalidate`, so the change shows on the next page
  load. New variables: `STOREFRONT_REVALIDATE_URL`, `STOREFRONT_REVALIDATE_SECRET` and
  `STOREFRONT_REVALIDATE_TIMEOUT_SECONDS` (API), `REVALIDATE_SECRET` (storefront).
- Orders (ADR-0008): the checkout saves orders through `POST /v1/orders`, in payment test
  mode. Orders are priced by the API, never accept card details, and cannot be placed twice
  by a retry. A refused order says why and offers a fix.
- Admin: an Orders page with charts of revenue per day and best sellers (suiss/ui), search,
  filters and paging, and an order page with costs, profit, history, status steps and
  cancellation. The dashboard shows 30 days of sales, orders to pack and sizes running out.
- Stock with first in, first out costing: deliveries by size with a unit cost, write-offs, the
  queue, a movement history and charts. Sold-out and low sizes show on the storefront. A
  product is limited by stock only after its first delivery.
- Drops: timed releases with a countdown on the storefront, an optional end and a limit per
  order, managed in the admin.
- Product categories. The category decides the sizes on offer: letters, EU 36–47 for footwear,
  or "One size" for accessories. Shoppers see a UK / US / foot-length guide, computed by the
  API (`GET /v1/size-guide`).
- Database: migrations `20261228133759_product_categories.sql` and
  `20261228133802_stock_orders_drops.sql`, with pgTAP tests (`supabase test db`).
- Admin: amounts are shown in the store's default currency (LKR) instead of always in dollars.
  "Show amounts in" (sidebar; top bar on phones) picks another active currency and is
  remembered in the browser. Orders match what the shopper saw, and fields that take USD say
  what the amount comes to.
- Documentation: a [feature tour](docs/FEATURES.md) with a picture and an explanation of every
  storefront and admin feature, and the project film in the root and storefront READMEs.

### Fixed

- Admin: after creating a look, the "New look" form still held that look's names, slug and
  image, so the next look could be saved with the wrong picture. The form now opens empty.
- Fullscreen on the storefront cut off the top of the model's head. It now leaves 5.5 % of
  headroom (zoom 1.1× instead of 1.14×).
- A newly published look or other admin edit could stay missing from the storefront: the
  first visitor after a change was served the old cached page, and a CDN could keep the
  old catalog as well. Changes now refresh the cache at once.
- A new look kept the default subject box (0.2 / 0.04 → 0.8 / 0.96) whatever the image.
  With a tightly framed cut-out this cut through the model in the editor and sank the
  feet below the storefront's floor shadow. The box now comes from the image.
- Storefront index cards always cut off the top 12 % of the image, which cropped the head
  of tightly framed models. Each card figure is now placed by its subject box (82 % of the
  card high, feet at 90 %).

### Security

- Orders hold personal data: the new tables have RLS on, no policies and no privileges for
  browser roles. Order endpoints log no customer data.
- API: every response refuses framing (`X-Frame-Options: DENY`,
  `frame-ancestors 'none'`). The documentation page runs under a hash-based CSP with
  `default-src 'none'`.
- API: with `APP_ENV=production`, `CORS_ORIGINS` must list explicit `https://` origins;
  `*` and `http://` entries stop startup.
- Storefront and admin: security headers on every route (`nosniff`, a strict referrer
  policy, `Permissions-Policy`, `Cross-Origin-Opener-Policy`). Production builds add a
  Content-Security-Policy and `X-Frame-Options: DENY`. The admin's `connect-src` allows
  only itself, the API and Supabase, and the admin also sends
  `X-Robots-Tag: noindex, nofollow`.
- Production CORS, the admin CSP and the Supabase Auth redirect allowlist are limited to
  the custom domains.

### Changed

- All four repositories are public, and every version has a tag and a GitHub release.
- Footwear that carried letter sizes is sold in EU 40–45 after the category migration.
- "Add whole look" adds only pieces that are on sale, and asks for the shoe size instead of
  guessing one.
- The bag drops sizes that a product no longer offers.
- `GET /v1/catalog` sends `Cache-Control: public, max-age=0, must-revalidate` (was
  `max-age=15, s-maxage=30`). The storefront's time-based fallback is 15 s, with a 5 minute
  limit (was 30 s and 1 hour).
- Requirement and architecture statuses now reflect the implemented and verified platform.
- The admin's Supabase key variable is `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` (was
  documented as `…_ANON_KEY`).
- The API dev command is `uvicorn app.main:create_app --factory`.
- The admin needs Node.js ≥ 22 (`@supabase/supabase-js`).
- Admin muted text is `#6f6f6f` for WCAG AA contrast; `!important` is allowed in the
  reduced-motion override.
- The seed lists LKR first and sets it as the default currency. `supabase/seed.sql`
  inserts currencies before settings, because settings now reference a currency.
- The admin settings form sends only the fields that changed, so stores whose database
  does not have the new settings columns yet can still save their other settings.
- The bag's Checkout button now opens `/checkout` instead of showing a demo message.
- The checkout fits one screen on desktop (from 1100 px; no scrolling at 1366 × 657 and
  larger): delivery and contact, payment, and the order summary with the pay button in
  three columns within a centred 1440 px column. Tablets keep a sticky summary with the pay
  button; phones get a fixed pay bar.
- The checkout is roomy by default: larger inputs, type and gaps, and the page is centred
  vertically on tall desktops. The tight sizing now applies only to short desktop screens
  (from 1100 px wide, under 900 px tall), which still need no scrolling. Delivery and
  payment options stack as a list outside tablets and short screens. On phones, toasts sit
  above the fixed pay bar, and the back link and "Use test card" have larger hit areas.
- The checkout is roomier and easier to follow. Type, inputs and gaps now grow with the
  screen instead of switching between two tiers, and it still needs no scrolling from
  1280 × 720. Contact comes first (email at full width), then delivery and payment, and card
  fields open inside the Card option. A field shows its error as soon as the shopper leaves
  it. "More ways to pay" is one small row of logos, the coupon field opens from a link, a bar
  shows how close free delivery is, and product names are no longer cut off in the summary.
  The confirmation and the empty bag are centred.
- Payment options show official logos: Visa, Mastercard and Amex on the card option, and
  Koko, Mintpay, Payzy, Apple Pay, Google Pay and PayPal under "More ways to pay · Under
  development".
- The admin product dialog uses the screen width: one column on phones, two from 768 px
  and three from 1280 px. It needs no scrolling at 1280 × 720 and larger. The "New look"
  dialog is wider too.

[Unreleased]: https://github.com/ChamathDilshanC/auren/compare/v1.0.0...main
[1.0.0]: https://github.com/ChamathDilshanC/auren/releases/tag/v1.0.0
