# ADR-0002 — API as the single writer

- **Status:** Accepted (2026-12-24)
- **Deciders:** ChamathDilshanC

## Context

Supabase lets browsers write directly through PostgREST with RLS. The stack also
includes FastAPI. We need one place for authorisation, validation and secrets.

## Decision

- The FastAPI service is the **only component that writes** to Postgres and Storage. It
  alone holds the Supabase service-role key.
- The admin panel authenticates users with Supabase Auth and sends the access token to
  the API. The API verifies the JWT and requires `app_metadata.role == "admin"`.
- The storefront reads the catalog from the API (`GET /v1/catalog`), not from Supabase
  directly, so the public contract is one stable JSON shape.
- RLS is still enabled on every table (defence in depth): public `select` of published
  content only; no write policies.

## Alternatives considered

| Option | Why not |
|---|---|
| Admin writes straight to Supabase with RLS policies for admins | Splits validation between SQL policies and UI; business rules (reorder, slug checks) end up in the browser or in SQL functions |
| Storefront reads Supabase directly | Leaks the table shape into the public client; two read paths to keep in sync |

## Consequences

- One validation layer (Pydantic + DB constraints) and one audit point.
- An extra network hop for admin writes and catalog reads (negligible at this scale).
- The API must be deployed and reachable for admin work; the storefront degrades to a
  bundled seed snapshot when the API is unavailable.

## Implementation status

**Implemented · Verified** (2026-12-25) by `auren-api` and consumed by the two Next.js apps.
