# ADR-0005 — Vercel and Supabase Cloud hosting on custom domains

- **Status:** Accepted (2026-12-28)
- **Deciders:** ChamathDilshanC

## Context

PRD OQ-3 left production hosting open. It proposed Vercel for the two Next.js apps and a
container host for the API. The platform needs:

- three public origins;
- a hosted Postgres with Auth and Storage;
- previews per pull request;
- as little infrastructure to run as possible.

## Decision

- **All three applications run on Vercel** (team `chamath-dilshans-projects`, Hobby plan),
  one project per repository: `auren-storefront`, `auren-admin`, `auren-api`.
  - Pushing to `main` deploys production.
  - Pull requests get preview deployments, which Vercel Authentication keeps private.
- **The API runs on Vercel's Python runtime** with the FastAPI preset. Vercel imports a
  module-level ASGI object, so `services/api/app/asgi.py` builds the app and
  `pyproject.toml` declares `[tool.vercel] entrypoint = "app.asgi:app"`.
- **Functions run in one region, `bom1` (Mumbai)**, next to the database. The Hobby plan
  allows one region.
- **Supabase Cloud** hosts Postgres, Auth and Storage in `ap-south-1` (Mumbai).
- **Custom domains** are canonical:

| Origin | Serves |
|---|---|
| `https://auren.chamathdilshan.com` | Storefront |
| `https://admin.auren.chamathdilshan.com` | Admin panel |
| `https://api.auren.chamathdilshan.com` | API, with its documentation page at `/` |

- **Browser access is limited to these origins:**
  - the API's `CORS_ORIGINS` lists only the storefront and admin origins; production
    refuses `*` and `http://` entries;
  - the admin's Content-Security-Policy may connect only to itself, the API and Supabase;
  - the storefront's may connect only to itself;
  - Supabase Auth redirects only to the admin origin.

## Alternatives considered

| Option | Why not |
|---|---|
| Container host (Render, Fly.io) for the API | A second platform to operate, with no per-PR previews out of the box. Kept as the fallback if the limits below start to matter |
| Self-hosted Postgres and auth | Re-implements what Supabase already provides (RLS, Auth, Storage) |
| Vercel default `*.vercel.app` URLs only | Not the store's brand; harder to lock CORS and Auth redirects to stable origins |

## Consequences

- **Request bodies are capped at 4.5 MB by Vercel.** The API runs with
  `MAX_UPLOAD_BYTES=4194304`. The admin's own 10 MB client check is looser, so the API's
  413 response is what users see between 4 and 10 MB.
- **Serverless API.** It may cold-start, and it keeps no state between requests (it
  holds none).
- **Some changes need a redeploy.** `NEXT_PUBLIC_*` values and the admin's CSP are fixed
  at build time, and changes to API or storefront variables also apply only after a
  redeploy. Vercel may ask the account owner to verify with a passkey before a dashboard
  redeploy.
- **Public variable type.** Vercel refuses to save a `NEXT_PUBLIC_*` variable stored as a
  Secret. Store these as **Config**: they are public by design.
- **The `*.vercel.app` production aliases still respond.** Browsers cannot use the admin
  through them, because CORS and the Auth redirects allow only the custom domains.
  Redirecting the aliases is **Proposed**.

## Implementation status

**Implemented** (2026-12-28). Verified the same day:

- all three custom domains serve over HTTPS;
- `GET /health` reports the Supabase backend;
- each app sends its security headers.

Signing in to the deployed admin is left to the maintainer (credentials are never handled
by automation).
