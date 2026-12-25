# Deployment and local environment

This document explains how to run the whole AUREN platform locally, and what a production
deployment needs. **Nothing has been deployed yet.** The hosting targets are an
**Open Question**, and the production section is **Proposed**.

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

Edits in the admin appear on the storefront within about 30 seconds (catalog
revalidation).

### Reset

`supabase db reset` rebuilds the local database from the migrations and the seed. It
deletes local admin accounts too, so re-run step 3 afterwards. `supabase stop` stops the
stack.

## Production (Proposed)

| Component | Requirement |
|---|---|
| Database | A hosted Supabase project. Apply the migrations with `supabase link` + `supabase db push` after review; never edit an applied migration |
| Auth | Keep sign-up disabled. Set `site_url` and the redirect URLs to the admin's origin. Prefer asymmetric JWT signing keys. Create admins with `scripts/create-admin-user.mjs` |
| API | Any container or Python host with `APP_ENV=production` (disables `/docs` and refuses `DATA_BACKEND=memory`), `DATA_BACKEND=supabase`, the service-role key from the host's secret store, and `CORS_ORIGINS` set to exactly the storefront and admin origins. Serve it over HTTPS |
| Storefront | A Node host for Next.js with `API_URL` (server-only) pointing at the API |
| Admin | A Node ≥ 22 host for Next.js with the four public `NEXT_PUBLIC_*` variables. Never give it a secret key |

Before a first deployment:
- run every module's quality gates;
- check the Supabase security advisors on the linked project;
- confirm the `look-images` bucket limits;
- verify sign-in, a non-admin rejection (403) and an edit-to-storefront round trip
  against the deployed URLs.

Record the hosting decision in an ADR.

**Open Questions:** hosting providers for the API and the two Next.js apps; the domain
names; whether a CDN fronts `GET /v1/catalog` (it already sends
`Cache-Control: public, max-age=15, s-maxage=30`).
