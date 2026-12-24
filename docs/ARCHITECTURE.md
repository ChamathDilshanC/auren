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

  shopper -->|HTML| SF
  SF -->|GET /v1/catalog| API
  shopper -->|img| IMG
  shopper -->|img| ST
  admin --> AD
  AD -->|sign-in, session| AUTH
  AD -->|Bearer JWT /v1/admin/*| API
  API -->|service role · PostgREST| DB
  API -->|service role · upload| ST
  API -->|JWKS / HS256 verify| AUTH
```

**System boundary:** the three AUREN applications plus one Supabase project. External
dependencies: Google Fonts (via `next/font`, self-hosted at build time) and the image
host for the reference cut-outs.

## 2. Containers and responsibilities — Proposed

| Container | Responsibility | Holds secrets? |
|---|---|---|
| **Storefront** (`auren-storefront`) | Server-renders the lookbook shell with the catalog; client engine runs all interactions; bag kept in `localStorage` | No (only the public API URL) |
| **Admin** (`auren-admin`) | Supabase Auth sign-in (cookie session via `@supabase/ssr`), CRUD UIs, visual hotspot/box editor; calls the API with the user's access token | No (publishable/anon key only) |
| **API** (`auren-api`) | Public catalog, admin endpoints, JWT + role verification, validation, image upload; the **only writer** | Yes — Supabase service-role key |
| **Supabase Postgres** | Catalog data, constraints, RLS | — |
| **Supabase Auth** | Admin identities; `app_metadata.role = "admin"` marks admins | — |
| **Supabase Storage** | Public `look-images` bucket for operator uploads | — |

Rationale: [ADR-0002](ADR/0002-api-as-the-single-writer.md).

## 3. Repository and module map — Proposed

```text
auren (parent)
├── supabase/                      config.toml · migrations/ · seed.sql
├── apps/storefront  (submodule)   auren-storefront
│   └── src/
│       ├── app/                   layout.tsx · page.tsx · globals.css
│       ├── components/lookbook/   Lookbook.tsx (React shell) · lookbook.css
│       └── lib/
│           ├── catalog/           types · fetch-catalog (API + seed fallback) · seed snapshot
│           └── lookbook/          engine + feature modules (hotspots, panels, cursor, lens, …)
│                                  pure modules: layout · money · bag · search · placement
├── apps/admin       (submodule)   auren-admin
│   └── src/
│       ├── app/(auth)/login       sign-in
│       ├── app/(panel)/…          dashboard · looks · looks/[id] · currencies · settings
│       ├── components/ui/         suiss/ui registry components (vendored)
│       ├── components/admin/      LookCanvas · CropPreview · forms
│       └── lib/                   api-client · supabase (browser/server) · validation
└── services/api     (submodule)   auren-api
    └── app/
        ├── main.py                app factory, CORS, error handlers
        ├── core/                  config (pydantic-settings) · security (JWT) · errors · logging
        ├── api/routes/            public.py · admin.py · health.py
        ├── schemas/               Pydantic request/response models
        ├── services/              catalog_service.py (business rules)
        ├── repositories/          base (Protocol) · memory · supabase (httpx/PostgREST)
        ├── storage/               base · supabase storage · local (dev)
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
- **Services** own rules (slug uniqueness, reorder semantics, publish filtering).
- **Repositories** own persistence; selected by `DATA_BACKEND=memory|supabase`.
- Storefront: React shell → engine → pure modules. Admin: pages → domain components →
  `api-client` → API.

## 5. Data flows

### 5.1 Storefront catalog read — Proposed

```mermaid
sequenceDiagram
  participant B as Browser
  participant SF as Storefront (server)
  participant API
  participant DB as Postgres
  B->>SF: GET /
  SF->>API: GET /v1/catalog (revalidate 30 s)
  API->>DB: select published looks + products, active currencies, settings
  DB-->>API: rows
  API-->>SF: Catalog JSON
  SF-->>B: HTML shell + catalog props
  B->>B: Engine preloads images, runs intro, binds interactions
```

If `API_URL` is unset or the request fails, the storefront renders the bundled seed
snapshot and logs the failure server-side (FR-023).

### 5.2 Admin write — Proposed

```mermaid
sequenceDiagram
  participant A as Admin browser
  participant AUTH as Supabase Auth
  participant API
  participant DB as Postgres
  A->>AUTH: signInWithPassword (anon key)
  AUTH-->>A: session (access JWT in cookies)
  A->>API: PATCH /v1/admin/products/{id} · Bearer JWT
  API->>API: verify signature (JWKS or HS256), aud, exp, app_metadata.role == admin
  API->>DB: PATCH via PostgREST (service role)
  DB-->>API: updated row
  API-->>A: 200 product
```

### 5.3 Image upload — Proposed

Admin posts `multipart/form-data` to `POST /v1/admin/uploads`; the API checks MIME
type (PNG/WebP/JPEG) and size (≤ 10 MB), stores the object under
`look-images/<uuid>.<ext>` and returns the public URL; the admin saves it on the look.

## 6. Database relationships — Proposed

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
    bool is_published
  }
  CURRENCIES {
    text code PK
    text symbol
    numeric rate
    smallint decimals
    int sort_order
    bool is_active
  }
  STORE_SETTINGS {
    bool id PK
    text store_name
    numeric free_shipping_threshold_usd
    numeric shipping_fee_usd
    text shipping_note
  }
```

Full column definitions, constraints and policies will live in
`docs/DATABASE_SCHEMA.md` when the migration lands.

## 7. API contract summary — Proposed

| Method | Path | Auth |
|---|---|---|
| GET | `/health` | public |
| GET | `/v1/catalog` | public |
| GET | `/v1/admin/me` | admin |
| GET/POST | `/v1/admin/looks` | admin |
| GET/PATCH/DELETE | `/v1/admin/looks/{look_id}` | admin |
| POST | `/v1/admin/looks/reorder` | admin |
| POST | `/v1/admin/looks/{look_id}/products` | admin |
| PATCH/DELETE | `/v1/admin/products/{product_id}` | admin |
| GET | `/v1/admin/currencies` · PUT `/v1/admin/currencies/{code}` | admin |
| GET/PATCH | `/v1/admin/settings` | admin |
| POST | `/v1/admin/uploads` | admin |

The full contract will be documented in `docs/API_SPEC.md`; FastAPI also serves
OpenAPI at `/docs` (disabled when `APP_ENV=production`).

## 8. Authentication and authorisation — Proposed

- Supabase Auth issues access JWTs (`aud = authenticated`).
- The API verifies: signature (HS256 with `SUPABASE_JWT_SECRET` **or** asymmetric keys from
  `<SUPABASE_URL>/auth/v1/.well-known/jwks.json`), expiry, audience, and that
  `app_metadata.role == "admin"`. `app_metadata` is writable only with the service role,
  so users cannot grant themselves admin.
- The admin app's server-side session refresh (`@supabase/ssr`) only gates navigation;
  **authorisation is enforced by the API**.
- RLS: anon/authenticated may `select` published looks/products, active currencies and
  settings; no insert/update/delete policies exist, so only the service role writes.

## 9. Caching strategy — Proposed

- Storefront catalog fetch revalidates every 30 s (Next.js data cache); admin changes
  appear within that window.
- Images are served by their host/CDN with their own cache headers; the storefront
  preloads all look images before the intro.
- No server-side cache in the API (catalog is small; Postgres + PostgREST suffice).

## 10. Configuration and secrets boundaries — Proposed

| Module | Variables (placeholders in `.env.example`) | Secret? |
|---|---|---|
| API | `APP_ENV`, `DATA_BACKEND`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_JWT_SECRET` (optional), `CORS_ORIGINS`, `STORAGE_BUCKET`, `LOG_LEVEL` | service role key, JWT secret |
| Storefront | `API_URL` | No |
| Admin | `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `NEXT_PUBLIC_API_URL`, `NEXT_PUBLIC_STOREFRONT_URL` | No (public by design) |

## 11. Error handling, retries and idempotency — Proposed

- One error envelope: `{"error": {"code": "not_found", "message": "Look not found"}}`.
- Validation errors → 422 with field details; auth 401/403; conflicts (duplicate slug) 409.
- Outbound PostgREST/Storage calls use a 10 s timeout; failures map to 502 without leaking
  upstream bodies.
- `PUT /currencies/{code}` and `PATCH` endpoints are idempotent; `POST` creates are not
  retried automatically.

## 12. Observability — Proposed

Structured `logging` (JSON-like key/value) in the API with request method, path,
status and duration; no tokens or bodies logged. Storefront logs catalog fetch failures
server-side. Metrics/tracing are out of MVP scope.

## 13. Testing architecture — Proposed

| Layer | Tooling |
|---|---|
| API unit/integration | pytest + FastAPI TestClient against the memory backend; JWT tests with generated HS256 and ES256 keys; storage tests with a fake |
| Storefront logic | Vitest on pure modules (layout, money, bag, search, placement, crop) |
| Admin logic | Vitest on validation and API-client helpers |
| UI | Manual browser verification (desktop + phone) via Claude in Chrome; Playwright e2e is **Proposed** |
| Database | `supabase db reset` applies migrations + seed on a local stack |

See [QUALITY_GATES.md](QUALITY_GATES.md).

## 14. Deployment topology — Proposed / Open Question

```mermaid
flowchart LR
  V1[Vercel · storefront] --> R[Container host · API]
  V2[Vercel · admin] --> R
  R --> SB[Supabase Cloud]
  V2 --> SB
```

Hosting is not decided (PRD OQ-3). No deployment configuration exists yet.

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

## 17. Risks

See [PRD §16](PRD.md#16-risks).

## 18. Architectural decisions

- [ADR-0001 — Parent repository with submodules](ADR/0001-parent-repo-with-submodules.md)
- [ADR-0002 — API as the single writer](ADR/0002-api-as-the-single-writer.md)
- [ADR-0003 — Imperative lookbook engine inside a React shell](ADR/0003-imperative-lookbook-engine.md)
- [ADR-0004 — suiss/ui (Base UI) for the admin panel](ADR/0004-suiss-ui-for-admin.md)
