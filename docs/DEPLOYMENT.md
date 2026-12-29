# Deployment and local environment

This document explains how to run the whole AUREN platform locally, and how production is
hosted. Production runs on Vercel and Supabase Cloud under the `auren.chamathdilshan.com`
domains since 2026-12-28 ([ADR-0005](ADR/0005-vercel-and-supabase-hosting.md)).

## Local environment (Implemented · Verified 2026-12-25)

### Ports

The local Supabase stack uses the 554xx range so it can run beside other Supabase
projects on the default 543xx ports.

| Service | URL |
|---|---|
| Supabase API (Auth, PostgREST, Storage) | `http://127.0.0.1:55421` |
| Postgres | `postgresql://…@127.0.0.1:55422/postgres` |
| Supabase Studio | `http://127.0.0.1:55423` |
| Local mail inbox (auth emails) | `http://127.0.0.1:55424` |
| AUREN API | `http://localhost:8000` |
| Storefront | `http://localhost:3000` |
| Admin | `http://localhost:3001` |

### Start order

Run from the parent checkout (`git clone --recurse-submodules …`).

1. **Database.** Docker must be running. Start the stack, which applies the migrations and
   `supabase/seed.sql`, then read the URL and keys:

   ```bash
   supabase start
   supabase status -o env      # API_URL, PUBLISHABLE_KEY, SERVICE_ROLE_KEY / SECRET_KEY, …
   ```

   Keep these values out of the repository and out of logs.

2. **API** (`services/api`). Copy `.env.example` to `.env` and set:
   - `DATA_BACKEND=supabase`
   - `SUPABASE_URL=http://127.0.0.1:55421`
   - `SUPABASE_SERVICE_ROLE_KEY=<service role or secret key>`

   Leave `SUPABASE_JWT_SECRET` empty. The local stack signs tokens with asymmetric keys,
   which the API verifies through JWKS. Then run:

   ```bash
   uv sync
   uv run uvicorn app.main:create_app --factory --reload --port 8000
   curl http://localhost:8000/health   # {"status":"ok",…,"backend":"supabase"}
   ```

   Without Supabase, `DATA_BACKEND=memory` serves the seed catalog from memory.

3. **Admin account.** Sign-up is disabled (`supabase/config.toml`), so create or promote an
   admin with the service role. Choose a password of at least 12 characters, and do not
   commit or share it:

   ```bash
   SUPABASE_URL=http://127.0.0.1:55421 SUPABASE_SERVICE_ROLE_KEY=… \
   ADMIN_EMAIL=you@example.com ADMIN_PASSWORD='…' \
   node scripts/create-admin-user.mjs
   ```

4. **Admin** (`apps/admin`, Node ≥ 22). Create `.env.local` from `.env.example` with the
   Supabase URL, the **publishable** key, `NEXT_PUBLIC_API_URL=http://localhost:8000` and
   `NEXT_PUBLIC_STOREFRONT_URL=http://localhost:3000`. Then run `pnpm install` and
   `pnpm dev`.

5. **Storefront** (`apps/storefront`). Create `.env.local` with
   `API_URL=http://localhost:8000`, then run `pnpm install` and `pnpm dev`. Without
   `API_URL` it renders the bundled seed catalog.

Without the refresh settings, admin edits show on the storefront within the 15-second
fallback (the first visit after that refreshes the page in the background). To see them on
the next page load, as in production, set the same secret (at least 32 characters) as
`REVALIDATE_SECRET` for the storefront and `STOREFRONT_REVALIDATE_SECRET` for the API,
and `STOREFRONT_REVALIDATE_URL=http://localhost:3000/api/revalidate` for the API. Test
with a production build (`pnpm build && pnpm start`).

### Reset

`supabase db reset` rebuilds the local database from the migrations and the seed. It
deletes local admin accounts, orders and stock too, so re-run step 3 afterwards.
`supabase test db` runs the pgTAP tests of the stock and order functions; they roll back. `supabase stop` stops the
stack.

## Production (Implemented 2026-12-28)

### Hosts and domains

| Component | Host | Public URL |
|---|---|---|
| Storefront | Vercel project `auren-storefront` | <https://auren.chamathdilshan.com> |
| Admin | Vercel project `auren-admin` | <https://admin.auren.chamathdilshan.com> |
| API and its documentation page | Vercel project `auren-api` (Python runtime, FastAPI preset) | <https://api.auren.chamathdilshan.com> |
| Database, Auth, Storage | Supabase Cloud project `auren`, region `ap-south-1` | Not linked publicly |

- All Vercel functions run in `bom1` (Mumbai), next to the database.
- Each repository's `main` deploys to production. Pull requests get private preview
  deployments (Vercel Authentication).
- The custom domains are canonical. The projects' `*.vercel.app` aliases still answer;
  redirecting them to the custom domains is **Proposed**.
- The GitHub repositories' website fields point at the same three URLs.

### Environment variables

Values live only in Vercel. This list gives names and the non-secret values.

| Project | Variable | Value or rule |
|---|---|---|
| API | `APP_ENV` | `production` (exactly; disables `/docs` and `/openapi.json`) |
| API | `DATA_BACKEND` | `supabase` (production refuses `memory`) |
| API | `SUPABASE_URL` | The Supabase project URL |
| API | `SUPABASE_SERVICE_ROLE_KEY` | The project's **secret** key (`sb_secret_…`), stored as a Secret. Never the publishable key |
| API | `SUPABASE_JWT_SECRET` | Optional; unused, because the project signs tokens with ES256 keys (JWKS) |
| API | `CORS_ORIGINS` | `https://auren.chamathdilshan.com,https://admin.auren.chamathdilshan.com`. Production refuses `*` and `http://` entries |
| API | `MAX_UPLOAD_BYTES` | `4194304`: Vercel rejects request bodies over 4.5 MB |
| API | `STORAGE_BUCKET`, `JWT_AUDIENCE`, `LOG_LEVEL`, `HTTP_TIMEOUT_SECONDS` | As in `.env.example` |
| API | `FX_RATES_ENABLED`, `FX_RATES_TTL_SECONDS`, `FX_RATES_TIMEOUT_SECONDS` | Optional; defaults `true`, `3600`, `2.5`. Live exchange rates (ADR-0006). The feed needs no key. Operators can also switch live rates off in the admin settings |
| API | `STOREFRONT_REVALIDATE_URL` | `https://auren.chamathdilshan.com/api/revalidate` (production requires `https://`) |
| API | `STOREFRONT_REVALIDATE_SECRET` | A random secret of at least 32 characters (for example `openssl rand -hex 32`), stored as a Secret. Must equal the storefront's `REVALIDATE_SECRET`. Set it together with the URL, or neither |
| API | `STOREFRONT_REVALIDATE_TIMEOUT_SECONDS` | Optional; default `3`, at most `10` |
| Storefront | `API_URL` | `https://api.auren.chamathdilshan.com` (server-only). Needed for the catalog and for placing orders |
| Storefront | `REVALIDATE_SECRET` | The same value as the API's `STOREFRONT_REVALIDATE_SECRET`, stored as a Secret. Unset → `POST /api/revalidate` answers 404 and edits show within the 15 s fallback |
| Admin | `NEXT_PUBLIC_SUPABASE_URL` | The Supabase project URL |
| Admin | `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | The **publishable** key (public by design) |
| Admin | `NEXT_PUBLIC_API_URL` | `https://api.auren.chamathdilshan.com` |
| Admin | `NEXT_PUBLIC_STOREFRONT_URL` | `https://auren.chamathdilshan.com` |

Store `NEXT_PUBLIC_*` variables as **Config**, not Secret. Vercel refuses to save a new
value into a `NEXT_PUBLIC_*` Secret, and a Secret cannot be switched to Config; the
variable has to be deleted and added again.

### Supabase Auth

- **Site URL:** `https://admin.auren.chamathdilshan.com`.
- **Redirect URLs:** `https://admin.auren.chamathdilshan.com/**` only.
- Sign-up is disabled.
- Tokens are signed with asymmetric (ES256) keys, which the API verifies through JWKS.
- Admins are created with `scripts/create-admin-user.mjs`.

### Who may talk to whom

| Control | Allows | Where it is set |
|---|---|---|
| API CORS | Browser calls from the storefront and admin origins only | `CORS_ORIGINS` (API) |
| Admin CSP `connect-src` | The admin itself, the API and Supabase | Built from `NEXT_PUBLIC_API_URL` and `NEXT_PUBLIC_SUPABASE_URL` at build time |
| Storefront CSP `connect-src` | The storefront itself; the catalog is fetched, and orders are forwarded, on the server | `apps/storefront/src/lib/security-headers.ts` |
| Storefront refresh | The API, holding the shared secret, may expire the storefront's cached catalog (nothing else) | `STOREFRONT_REVALIDATE_*` (API) and `REVALIDATE_SECRET` (storefront) |
| Auth redirects | The admin origin | Supabase Auth URL configuration |
| Framing | Nobody: every app and every API response refuses it | Each module's security headers |
| HTTPS | Enforced; Vercel sends `Strict-Transport-Security: max-age=63072000` | Vercel |

The full header list is in each module's README and in
[ARCHITECTURE.md §14](ARCHITECTURE.md#14-deployment-topology--implemented).

### When a redeploy is needed

Saving a variable in Vercel changes nothing until the project redeploys. Open the
project's Deployments page and redeploy the current production deployment; Vercel may
ask the account owner to verify with a passkey. Alternatively, merge a change to `main`.

- **Admin:** after any `NEXT_PUBLIC_*` change. The values and the CSP's allowed origins
  are fixed at build time.
- **API:** after any change. Settings are read when an instance starts.
- **Storefront:** after changing `API_URL`.

### Checks after a deployment

```bash
curl -s https://api.auren.chamathdilshan.com/health          # {"status":"ok",…,"backend":"supabase"}
curl -sI https://auren.chamathdilshan.com/ | grep -i content-security-policy
curl -s -o /dev/null -D - -X OPTIONS https://api.auren.chamathdilshan.com/v1/catalog \
  -H "Origin: https://admin.auren.chamathdilshan.com" -H "Access-Control-Request-Method: GET"
  # expect 200 and Access-Control-Allow-Origin: https://admin.auren.chamathdilshan.com
```

Then sign in to the admin, make a small edit, and confirm it shows on the storefront's next
page load. For the shop, check that `GET /v1/catalog` has `drops` and `size_guide`, that
Orders, Stock and Drops open in the admin, and that a test order (test card or pickup)
appears under Orders; cancel it afterwards. If the edit takes up to 15 seconds instead, the refresh is off or failing: check both
secrets and `STOREFRONT_REVALIDATE_URL`, and look for `storefront revalidation` in the API
logs. `GET /v1/catalog` should send `Cache-Control: public, max-age=0, must-revalidate`.

### Release checklist

Before a release:

- run every module's quality gates;
- check the Supabase security advisors;
- review the `look-images` bucket limits;
- apply any new migration with `supabase link` and `supabase db push --remote`, after review
  and a `--dry-run`. Without `--remote`, version 3 of the CLI targets the local database.
  Never edit an applied migration.

`20261228062412_lkr_default_currency_live_rates.sql` adds LKR and the
`default_currency` and `live_exchange_rates` settings. It only adds rows and columns, so it
is safe to apply after the code deploys. Until it is applied, the API serves its model
defaults (USD, live rates on), and the admin cannot save the two new settings. After
`supabase db push`, check that `GET /v1/catalog` returns `"default_currency": "LKR"` and an
`exchange_rates` object. Applied to production on 2026-12-28.

**Orders, stock and drops ([ADR-0008](ADR/0008-saved-orders-fifo-stock-timed-drops.md)):**
the order matters. Steps 1 and 2 were done in production on 2026-12-29.

1. `supabase db push --remote --dry-run --skip-vault`, then the same without `--dry-run`, for
   `20261228133759_product_categories.sql` and `20261228133802_stock_orders_drops.sql`. The
   running applications ignore the new tables and columns. One change is visible at once:
   footwear that carried letter sizes is sold in EU 40–45 instead.
2. Merge and deploy the API, then the admin and the storefront. Before step 1 the new API
   still serves the catalog, but it cannot save orders or products.
3. In the admin, check each product's category (it was guessed from the title) and the sizes
   of the shoes. Then receive the first deliveries: a product is limited by stock only after
   its first one.
4. **Recommended before real trading:** a Vercel Firewall rate-limit rule for
   `POST /v1/orders` on the API and `POST /api/orders` on the storefront. Both are public.

**Open Questions:**
- how long orders, which hold personal data, are kept;
- redirecting the `*.vercel.app` aliases to the custom domains;
- lowering the admin's client-side upload limit (10 MB) to the API's 4 MB on Vercel.
