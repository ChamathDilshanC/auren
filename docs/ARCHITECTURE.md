# AUREN — Architecture

Status labels follow [docs/README.md](README.md#evidence-legend). Section headers carry
the status of what they describe. Decisions are recorded in [ADRs](ADR/).

## 1. System context

```mermaid
flowchart LR
  shopper([Shopper browser])
  admin([Admin browser])
  subgraph AUREN
    SF[Storefront<br/>Next.js :3000]
    AD[Admin panel<br/>Next.js :3001]
    API[AUREN API<br/>FastAPI :8000]
  end
  subgraph Supabase
    DB[(Postgres)]
    AUTH[Auth]
    ST[(Storage<br/>look-images)]
  end
  IMG[(images.higgs.ai<br/>reference cut-outs)]
  FX[(Exchange-rate feed<br/>jsDelivr · Cloudflare mirror)]

  shopper -->|HTML| SF
  SF -->|GET /v1/catalog<br/>POST /v1/orders| API
  API -->|POST /api/revalidate<br/>after admin changes| SF
  shopper -->|img| IMG
  shopper -->|img| ST
  admin --> AD
  AD -->|sign-in, session| AUTH
  AD -->|Bearer JWT /v1/admin/*| API
  API -->|service role · PostgREST| DB
  API -->|service role · upload| ST
  API -->|JWKS / HS256 verify| AUTH
  API -->|daily rates, cached 1 h| FX
```

**System boundary:** the three AUREN applications plus one Supabase project. External
dependencies:

- Google Fonts, through `next/font` (self-hosted at build time);
- the image host for the reference cut-outs;
- the free exchange-rate feed, which only the API reads
  ([ADR-0006](ADR/0006-live-exchange-rates.md)).

## 2. Containers and responsibilities — Implemented · Verified

| Container | Responsibility | Holds secrets? |
|---|---|---|
| **Storefront** (`auren-storefront`) | Server-renders the lookbook shell and the test-mode checkout with the catalog; client engine runs all interactions; bag and currency kept in `localStorage`; its server forwards orders to the API, without card data | Only `REVALIDATE_SECRET`, which can do nothing but refresh the cached catalog |
| **Admin** (`auren-admin`) | Supabase Auth sign-in (cookie session via `@supabase/ssr`), CRUD UIs, visual hotspot/box editor, orders, stock and drops with charts; calls the API with the user's access token | No (publishable key only) |
| **API** (`auren-api`) | Public catalog (with live daily exchange rates, stock and drops), order placement, admin endpoints, JWT + role verification, validation, image upload; the **only writer** | Yes — Supabase service-role key |
| **Supabase Postgres** | Catalog, orders and stock; constraints, RLS, and the functions that change stock atomically | — |
| **Supabase Auth** | Admin identities; `app_metadata.role = "admin"` marks admins | — |
| **Supabase Storage** | Public `look-images` bucket for operator uploads | — |

Rationale: [ADR-0002](ADR/0002-api-as-the-single-writer.md).

## 3. Repository and module map — Implemented

```text
auren (parent)
├── supabase/                      config.toml · migrations/ · seed.sql · tests/ (pgTAP)
├── apps/storefront  (submodule)   auren-storefront
│   └── src/
│       ├── app/                   layout.tsx (toaster) · page.tsx · checkout/page.tsx · globals.css
│       │                          api/revalidate · api/orders (route handlers)
│       ├── components/lookbook/   Lookbook.tsx (React shell) · lookbook.css
│       ├── components/checkout/   Checkout · OrderSummary · OrderConfirmation · fields
│       ├── components/ui/         vendored Kokonut UI receipt printer (MIT)
│       └── lib/
│           ├── catalog/           types · normalize · availability (stock, drops, sizes) · get-catalog
│           │                      ('use cache', API + seed fallback) · seed
│           ├── checkout/          rules: test cards · order totals · validation · payment methods · order requests
│           ├── lookbook/          engine + feature modules (hotspots, panels, cursor, lens, …)
│           │                      pure modules: layout · money · bag · search · placement · crop
│           └── notify.ts          toasts (goey-toast)
├── apps/admin       (submodule)   auren-admin
│   └── src/
│       ├── proxy.ts               session refresh + optimistic route protection
│       ├── app/login · app/not-authorised
│       ├── app/(admin)/…          dashboard · orders · orders/[id] · stock · stock/[id] · drops ·
│       │                          looks · looks/[id] · currencies · settings
│       ├── components/ui/         suiss/ui registry components (vendored)
│       ├── components/admin/      charts · orders · stock · drops · look canvas · hotspot picker ·
│       │                          crop preview · product dialog · tables · forms
│       └── lib/                   api/ (client, types) · supabase/ · auth/ · validation · geometry · subject (box detection) · …
└── services/api     (submodule)   auren-api
    └── app/
        ├── main.py                app factory, CORS, error handlers
        ├── core/                  config (pydantic-settings) · security (JWT) · errors · logging
        ├── api/routes/            public.py (health, catalog, size guide) · admin.py · commerce.py
        ├── schemas/               Pydantic request/response models
        ├── services/              catalog_service · order_service · stock_service · drop_service ·
        │                          sizing (size guide) · fx_rates (live rates) · storefront_cache
        ├── repositories/          catalog and commerce Protocols · memory · supabase (httpx/PostgREST)
        ├── storage/images.py      ImageStorage protocol · Supabase Storage · local (memory mode)
        └── data/seed_catalog.json seed source of truth
```

Module structure rationale: [ADR-0001](ADR/0001-parent-repo-with-submodules.md).

## 4. Application layers

```mermaid
flowchart TB
  subgraph API[FastAPI]
    R[Routes<br/>thin: auth deps, status codes] --> S[Services<br/>business rules, ordering, validation beyond schema]
    S --> RP[Repository Protocol]
    RP --> MEM[MemoryRepository<br/>dev/tests]
    RP --> SUP[SupabaseRepository<br/>httpx → PostgREST]
    S --> STO[ImageStorage Protocol]
    STO --> SS[SupabaseStorage]
    STO --> LS[LocalStorage dev]
  end
```

- **Routes** translate HTTP ⇄ schemas and depend on `require_admin`.
- **Services** own rules (slug uniqueness, reorder semantics, publish filtering, order
  pricing, drop windows, order statuses, sizes per category).
- **Repositories** own persistence; selected by `DATA_BACKEND=memory|supabase`. What must be
  atomic (placing or cancelling an order, receiving or writing off stock) is one database
  function call, and the memory backend mirrors it.
- Storefront: React shell → engine → pure modules. Admin: pages → domain components →
  `api-client` → API.

## 5. Data flows

### 5.1 Storefront catalog read — Implemented · Verified

```mermaid
sequenceDiagram
  participant B as Browser
  participant SF as Storefront (server)
  participant API
  participant DB as Postgres
  B->>SF: GET /
  SF->>API: GET /v1/catalog (cached under the catalog tag)
  API->>DB: select published looks + products, active currencies, settings, stock levels, drops
  DB-->>API: rows
  API-->>SF: Catalog JSON
  SF-->>B: HTML shell + catalog props
  B->>B: Engine preloads images, runs intro, binds interactions
```

If `API_URL` is unset or the request fails, the storefront renders the bundled seed
snapshot and logs the failure server-side (FR-023).

### 5.1a Live exchange rates — Implemented · Verified (local)

```mermaid
sequenceDiagram
  participant SF as Storefront (server)
  participant API
  participant FX as Rate feed (jsDelivr → Cloudflare mirror)
  SF->>API: GET /v1/catalog
  API->>API: settings.live_exchange_rates?
  alt snapshot older than FX_RATES_TTL_SECONDS
    API->>FX: GET usd.min.json (2.5 s timeout per host)
    FX-->>API: {"date", "usd": {"lkr": …}}
  end
  API-->>SF: currencies with live rates where known + exchange_rates {source, as_of}
```

The rates are cached in the API process. On a failure the API serves the last good
snapshot, or the stored rates, and retries after 5 minutes. Live rates are never written to
the database. Rationale: [ADR-0006](ADR/0006-live-exchange-rates.md).

### 5.1b Checkout and orders — Implemented · Verified (local)

The bag drawer's **Checkout** asks the engine to navigate (`router.push("/checkout")`).
`/checkout` is a server page that reads the same cached catalog. The client form reads the
bag and currency from `localStorage` and computes totals from catalog prices. Card details
(test numbers only) stay in component state and are never sent.

```mermaid
sequenceDiagram
  participant B as Browser
  participant SF as Storefront (server)
  participant API
  participant DB as Postgres
  B->>SF: POST /api/orders (lines, contact, total seen, idempotency key)
  SF->>API: POST /v1/orders (known fields only, 12 s limit)
  API->>API: price from the catalog, check sizes, drop windows and limits, compare the total
  API->>DB: place_order() in one transaction
  DB->>DB: lock products, take the oldest lots first, write the ledger
  DB-->>API: order id, or insufficient_stock
  API-->>SF: 201 number · 409 reason
  SF->>SF: expire the catalog tag (a sale, or a refusal that proves it stale)
  SF-->>B: number, or the reason
  B->>B: receipt, or a fix ("Change to 1", "Remove") with fresh stock
```

- **Retries:** the same key returns the first order. After a timeout the storefront says the
  order is unconfirmed, and trying again is safe.
- **Concurrency:** products are locked in id order, so two orders cannot deadlock or both
  take the last unit.

### 5.1c Stock, drops and order handling — Implemented · Verified (local)

```mermaid
stateDiagram-v2
  [*] --> new: place_order (stock out)
  new --> packed
  packed --> shipped: delivery
  packed --> delivered: pickup
  shipped --> delivered
  new --> cancelled
  packed --> cancelled
  shipped --> cancelled
  cancelled --> [*]: units back in their lots
  delivered --> [*]
```

- **Lots.** Each delivery adds a lot per size with its unit cost and arrival time. Sales and
  write-offs consume the oldest first, which gives every order line its cost.
- **Tracking.** A product is limited by stock only after its first delivery.
- **Drops.** A time window over a set of products, checked by the API's clock when an order
  is placed. The storefront counts down with the browser's clock.
- **Status changes** name the status the admin was looking at. If it has changed, the API
  answers 409 `order_changed`.

Rationale: [ADR-0008](ADR/0008-saved-orders-fifo-stock-timed-drops.md).

### 5.2 Admin write — Implemented · Verified

```mermaid
sequenceDiagram
  participant A as Admin browser
  participant AUTH as Supabase Auth
  participant API
  participant DB as Postgres
  A->>AUTH: signInWithPassword (publishable key)
  AUTH-->>A: session (access JWT in cookies)
  A->>API: PATCH /v1/admin/products/{id} · Bearer JWT
  API->>API: verify signature (JWKS or HS256), aud, exp, app_metadata.role == admin
  API->>DB: PATCH via PostgREST (service role)
  DB-->>API: updated row
  API->>SF: POST /api/revalidate · Bearer shared secret (≤ 3 s)
  SF-->>API: 200 (catalog tag expired)
  API-->>A: 200 product
```

The refresh call runs after every 2xx admin `POST`, `PUT`, `PATCH` or `DELETE` except
uploads, and never fails the write (see section 9 and
[ADR-0007](ADR/0007-on-demand-storefront-refresh.md)).

### 5.3 Image upload — Implemented · Verified

The admin posts `multipart/form-data` (field `file`) to `POST /v1/admin/uploads`. The API
reads at most 10 MB, identifies the type from the file's bytes (PNG/WebP/JPEG), stores the
object as `looks/<random>.<ext>` in the `look-images` bucket and returns the public URL.
The admin measures the image's natural size and saves both on the look.

## 6. Database relationships — Implemented · Verified

```mermaid
erDiagram
  LOOKS ||--o{ PRODUCTS : contains
  LOOKS {
    uuid id PK
    text slug UK
    int sort_order
    text collab_primary
    text collab_partner
    text season
    text image_url
    int image_width
    int image_height
    numeric box_x0
    numeric box_y0
    numeric box_x1
    numeric box_y1
    text size_range
    bool is_published
  }
  PRODUCTS {
    uuid id PK
    uuid look_id FK
    int sort_order
    text code
    text title
    numeric price_usd
    numeric hotspot_x
    numeric hotspot_y
    text tag_side
    text colour_name
    text_array swatches
    numeric crop_zoom
    text description
    text composition
    text fit_care
    text_array sizes
    text category
    bool track_stock
    uuid drop_id FK
    bool is_published
  }
  DROPS ||--o{ PRODUCTS : releases
  DROPS {
    uuid id PK
    text name
    timestamptz starts_at
    timestamptz ends_at
    smallint max_per_order
  }
  PRODUCTS ||--o{ STOCK_LOTS : "received in"
  STOCK_LOTS {
    uuid id PK
    uuid product_id FK
    text size
    int quantity_received
    int quantity_remaining
    numeric unit_cost_usd
    timestamptz received_at
  }
  STOCK_LOTS ||--o{ STOCK_MOVEMENTS : "changed by"
  ORDERS ||--|{ ORDER_ITEMS : contains
  ORDERS ||--|{ ORDER_EVENTS : history
  PRODUCTS |o--o{ ORDER_ITEMS : "snapshot of"
  ORDER_ITEMS |o--o{ STOCK_MOVEMENTS : "took units by"
  ORDERS {
    uuid id PK
    text number UK
    uuid idempotency_key UK
    text status
    numeric total_usd
  }
  CURRENCIES {
    text code PK
    text symbol
    numeric rate
    smallint decimals
    int sort_order
    bool is_active
  }
  CURRENCIES ||--o{ STORE_SETTINGS : "default of"
  STORE_SETTINGS {
    bool id PK
    text store_name
    numeric free_shipping_threshold_usd
    numeric shipping_fee_usd
    text shipping_note
    text default_currency FK
    bool live_exchange_rates
  }
```

Full column definitions, constraints, functions and policies:
[DATABASE_SCHEMA.md](DATABASE_SCHEMA.md).

## 7. API contract summary — Implemented · Verified

| Method | Path | Auth |
|---|---|---|
| GET | `/` (HTML documentation page) | public |
| GET | `/health` | public |
| GET | `/v1/catalog` | public |
| GET | `/v1/size-guide` | public |
| POST | `/v1/orders` | public |
| GET | `/v1/admin/me` | admin |
| GET/POST | `/v1/admin/looks` | admin |
| GET/PATCH/DELETE | `/v1/admin/looks/{look_id}` | admin |
| POST | `/v1/admin/looks/reorder` | admin |
| POST | `/v1/admin/looks/{look_id}/products` | admin |
| PATCH/DELETE | `/v1/admin/products/{product_id}` | admin |
| GET | `/v1/admin/currencies` · PUT `/v1/admin/currencies/{code}` | admin |
| GET/PATCH | `/v1/admin/settings` | admin |
| POST | `/v1/admin/uploads` | admin |
| GET | `/v1/admin/orders` · `/v1/admin/orders/stats` · `/v1/admin/orders/{order_id}` | admin |
| POST | `/v1/admin/orders/{order_id}/status` | admin |
| GET | `/v1/admin/stock` · `/v1/admin/stock/activity` · `/v1/admin/stock/{product_id}` | admin |
| POST | `/v1/admin/stock/{product_id}/receipts` · `/v1/admin/stock/{product_id}/write-offs` | admin |
| GET/POST | `/v1/admin/drops` · PUT/DELETE `/v1/admin/drops/{drop_id}` | admin |

The full contract, with error codes and models, is in [API_SPEC.md](API_SPEC.md).
`GET /` serves a static documentation page of the public contract in every environment.
It is excluded from OpenAPI, protected by a hash-based CSP, and never lists admin routes
or configuration. FastAPI also serves OpenAPI at `/docs` (disabled when
`APP_ENV=production`).

## 8. Authentication and authorisation — Implemented · Verified

- Supabase Auth issues access JWTs (`aud = authenticated`).
- The API verifies: signature (HS256 with `SUPABASE_JWT_SECRET` **or** asymmetric keys from
  `<SUPABASE_URL>/auth/v1/.well-known/jwks.json`), expiry, audience, and that
  `app_metadata.role == "admin"`. `app_metadata` is writable only with the service role,
  so users cannot grant themselves admin.
- The admin's `proxy.ts` refreshes the session cookie (`@supabase/ssr`) and redirects from
  the verified claims (`getClaims()`): signed-out users to `/login`, non-admins to
  `/not-authorised`. This only gates navigation; **authorisation is enforced by the API**.
- RLS: anon/authenticated may `select` published looks/products, active currencies and
  settings; no insert/update/delete policies exist, so only the service role writes.
- Orders, stock and drops have RLS on, **no policies and no privileges** for the browser
  roles. Orders hold personal data, so only the API's service role can read them.
- `POST /v1/orders` is public. It accepts known fields only, and its answer holds no personal
  data, so replaying a key reveals none. It has no rate limit of its own; a Vercel Firewall
  rule is **Proposed**.

## 9. Caching strategy — Implemented · Verified

- **On demand.** The storefront's catalog function is a `'use cache'` entry tagged
  `catalog`. After every successful admin change the API calls the storefront's
  `POST /api/revalidate` with a shared secret, which runs
  `revalidateTag("catalog", { expire: 0 })`. The next page load fetches the current
  catalog; later ones are cache hits. Verified locally with a production build: an edit
  showed on the very next request.
- **After an order.** The storefront's `POST /api/orders` expires the same tag after a sale,
  and after a refusal that proves the cached stock wrong, so stock shows without waiting.
- **Fallback.** `cacheLife({ stale: 300, revalidate: 15, expire: 300 })`: refreshed in the
  background after 15 s, never older than 5 minutes. 300 s is the shortest expiry that
  keeps the page prerendered.
- **Headers.** The API sends `Cache-Control: public, max-age=0, must-revalidate` on
  `GET /v1/catalog`, so no CDN keeps a copy from before a change, and `no-store` on every
  admin response.
- Rationale: [ADR-0007](ADR/0007-on-demand-storefront-refresh.md).
- Images are served by their host/CDN with their own cache headers; the storefront
  preloads all look images before the intro.
- The API caches nothing from the database (the catalog is small; Postgres + PostgREST
  suffice). Its one in-process cache is the exchange-rate snapshot (1 h, per serverless
  instance; see 5.1a).

## 10. Configuration and secrets boundaries — Implemented

| Module | Variables (placeholders in `.env.example`) | Secret? |
|---|---|---|
| API | `APP_ENV`, `DATA_BACKEND`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_JWT_SECRET` (optional), `JWT_AUDIENCE`, `STORAGE_BUCKET`, `PUBLIC_BASE_URL`, `MAX_UPLOAD_BYTES`, `CORS_ORIGINS`, `LOG_LEVEL`, `HTTP_TIMEOUT_SECONDS`, `FX_RATES_ENABLED`, `FX_RATES_TTL_SECONDS`, `FX_RATES_TIMEOUT_SECONDS`, `STOREFRONT_REVALIDATE_URL`, `STOREFRONT_REVALIDATE_SECRET`, `STOREFRONT_REVALIDATE_TIMEOUT_SECONDS` (all optional) | service role key, JWT secret, storefront refresh secret |
| Storefront | `API_URL`, `REVALIDATE_SECRET` (optional) | `REVALIDATE_SECRET` (same value as the API's `STOREFRONT_REVALIDATE_SECRET`) |
| Admin | `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `NEXT_PUBLIC_API_URL`, `NEXT_PUBLIC_STOREFRONT_URL` | No (public by design) |

## 11. Error handling, retries and idempotency — Implemented · Verified

- One error envelope: `{"error": {"code": "not_found", "message": "Look not found"}}`;
  validation errors add `details` (`[{loc, msg, type}]`). Codes: [API_SPEC.md](API_SPEC.md#errors).
- Validation errors → 422 with field details; auth 401/403; conflicts (duplicate slug) 409.
- Outbound PostgREST/Storage calls use a 10 s timeout (`HTTP_TIMEOUT_SECONDS`); failures
  (unreachable, timeout or unexpected response) map to 502 without leaking upstream bodies.
  503 means admin authentication is not configured.
- The exchange-rate feed never fails a request. Each host has a 2.5 s timeout. A failure is
  logged as one warning (host and error type only), and the catalog falls back to the last
  snapshot or the stored rates.
- The admin's API client times out after 20 s and shows every failure as a toast or an
  inline field error.
- `PUT /currencies/{code}` and `PATCH` endpoints are idempotent; `POST` creates are not
  retried automatically. `POST /v1/orders` is idempotent per `idempotency_key`.
- Business conflicts answer 409 with `details.reason` (for example `insufficient_stock`), so
  clients never parse messages.
- If stock or drops cannot be read, `GET /v1/catalog` is still served without them. Placing an
  order checks both again.

## 12. Observability — Implemented

Structured `logging` (key/value) in the API with request method, path, status and
duration; no headers, tokens or bodies logged. The same middleware adds
`X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `X-Frame-Options: DENY`
and `Content-Security-Policy: frame-ancestors 'none'` to every response. Storefront logs catalog fetch failures
server-side. Metrics/tracing are out of MVP scope.

## 13. Testing architecture — Implemented · Verified

| Layer | Tooling |
|---|---|
| API unit/integration | pytest + FastAPI TestClient against the memory backend; JWT tests with generated HS256 and ES256 keys; storage tests with a fake; exchange-rate tests with a mock transport and a fake clock |
| Storefront logic | Vitest on pure modules (layout, money, bag, search, placement, crop, format, catalog normalisation, checkout cards/order/validation/payment methods) and DOM helpers |
| Admin logic | Vitest on validation, the API client, auth routing, geometry and helpers |
| UI | Manual browser verification (desktop + phone) via Claude in Chrome; Playwright e2e is **Proposed** |
| Database | The local Supabase stack applies migrations + seed (`supabase start` / `supabase db reset`); pgTAP tests of the stock and order functions (`supabase test db`); exercised through the API's Supabase backend |

See [QUALITY_GATES.md](QUALITY_GATES.md).

## 14. Deployment topology — Implemented

```mermaid
flowchart LR
  shopper([Shopper browser])
  admin([Admin browser])
  subgraph Vercel["Vercel · bom1"]
    SF[auren.chamathdilshan.com<br/>storefront]
    AD[admin.auren.chamathdilshan.com<br/>admin]
    API[api.auren.chamathdilshan.com<br/>API + docs page]
  end
  subgraph Supabase["Supabase Cloud · ap-south-1"]
    AUTH[Auth]
    DB[(Postgres)]
    ST[(Storage)]
  end

  shopper --> SF
  SF -->|server-side GET /v1/catalog · POST /v1/orders| API
  admin --> AD
  AD -->|browser · CORS + CSP| API
  AD -->|browser · CSP| AUTH
  API -->|service role| DB
  API -->|service role| ST
```

Hosting decision: [ADR-0005](ADR/0005-vercel-and-supabase-hosting.md). The runbook,
variables and post-deploy checks are in [DEPLOYMENT.md](DEPLOYMENT.md#production-implemented-2026-12-28).

**Browser security boundary — Implemented · Verified (headers on the live domains, 2026-12-28)**

| Header | Storefront | Admin | API |
|---|---|---|---|
| `Content-Security-Policy` | `default-src 'self'`; `connect-src 'self'`; `img-src` adds `https:`; `frame-ancestors 'none'` (production builds) | As the storefront, but `connect-src` adds the API and Supabase origins (production builds) | Docs page: `default-src 'none'` plus SHA-256 hashes of its own inline script and style. Other responses: `frame-ancestors 'none'` |
| `X-Frame-Options` | `DENY` (production builds) | `DENY` (production builds) | `DENY` |
| `X-Content-Type-Options` | `nosniff` | `nosniff` | `nosniff` |
| `Referrer-Policy` | `strict-origin-when-cross-origin` | `strict-origin-when-cross-origin` | `no-referrer` |
| `Permissions-Policy` | camera, microphone, geolocation, topics off | Same | Same (docs page) |
| `Cross-Origin-Opener-Policy` | `same-origin` | `same-origin` | `same-origin` (docs page) |
| `X-Robots-Tag` | — | `noindex, nofollow` | — |
| `Strict-Transport-Security` | From Vercel | From Vercel | From Vercel |

The Next.js apps allow `'unsafe-inline'` scripts and styles. Partial Prerendering serves
static shells whose inline bootstrap cannot carry per-request nonces; this follows the
Next.js 16 CSP guide, section "Without Nonces". `eval` is never allowed.

Cross-origin access is limited at three layers:

- the API's CORS allowlist (only the storefront and admin origins; production refuses
  `*` and `http://` origins);
- each app's `connect-src`;
- Supabase Auth's redirect allowlist (admin origin only).

## 15. Scalability and reliability

The catalog is tiny (tens of rows); the storefront is cacheable; the API is stateless
and horizontally scalable. The main runtime cost is client-side animation of large
images, handled by preloading, GPU-friendly transforms and blur only during transitions.

## 16. Trade-offs

| Decision | Benefit | Cost |
|---|---|---|
| Separate repos as submodules | Independent CI, ownership, deploys | Pointer bumps, more ceremony |
| API as single writer | One place for auth, validation, secrets | Extra hop vs direct Supabase writes |
| Imperative animation engine | Exact choreography, 60 fps-friendly | Less idiomatic React; needs careful cleanup |
| Flat snake_case JSON | Mirrors DB columns, less mapping code | TS types use snake_case |
| Float money in JSON | Simple client math | Must round at boundaries |
| Free daily exchange-rate feed, applied by the API | No key, no browser request, LKR covered | Daily (not real-time) rates; the cache lives in each serverless instance |
| API calls the storefront to refresh after admin changes | Edits show on the next page load while pages stay cached | One shared secret pair; each admin write waits for the refresh call (≤ 3 s) |
| Stock logic in database functions | Atomic, cannot oversell, real FIFO cost | Business logic in two languages; pgTAP tests needed besides pytest |
| Orders in payment test mode | The whole order flow works without handling cards | No money is taken; other providers are listed as under development |
| Stock taken at order time, not when added to the bag | No reservations to expire, nobody can block a drop | A shopper can lose the last unit at checkout |
| Size chart computed in the API | No external dependency, no extra request | Approximate: makers cut lasts differently |

## 17. Risks

See [PRD §16](PRD.md#16-risks).

## 18. Architectural decisions

- [ADR-0001 — Parent repository with submodules](ADR/0001-parent-repo-with-submodules.md)
- [ADR-0002 — API as the single writer](ADR/0002-api-as-the-single-writer.md)
- [ADR-0003 — Imperative lookbook engine inside a React shell](ADR/0003-imperative-lookbook-engine.md)
- [ADR-0004 — suiss/ui (Base UI) for the admin panel](ADR/0004-suiss-ui-for-admin.md)
- [ADR-0005 — Vercel and Supabase Cloud hosting on custom domains](ADR/0005-vercel-and-supabase-hosting.md)
- [ADR-0006 — Live exchange rates from a free, keyless daily feed](ADR/0006-live-exchange-rates.md)
- [ADR-0007 — On-demand storefront refresh after admin changes](ADR/0007-on-demand-storefront-refresh.md)
- [ADR-0008 — Saved orders, FIFO stock and timed drops](ADR/0008-saved-orders-fifo-stock-timed-drops.md)
