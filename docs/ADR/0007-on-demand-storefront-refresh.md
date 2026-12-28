# ADR-0007 — On-demand storefront refresh after admin changes

- **Status:** Accepted (2026-12-28)
- **Deciders:** ChamathDilshanC

## Context

The storefront caches the catalog with Next.js Cache Components (`'use cache'`). Until now
it relied on time alone (`revalidate: 30`, `expire: 3600`), and the API also let CDNs keep
`GET /v1/catalog` for 30 s (`s-maxage=30`). Under stale-while-revalidate the first visitor
after a change was served the old page while the new one was built in the background. A
look published in the admin was missing from the live store until a later visit. The
maintainer asked for fast, reliable updates without giving up the cached, prerendered
page.

## Decision

- **The API tells the storefront when the catalog changes.** After a 2xx `POST`, `PUT`,
  `PATCH` or `DELETE` under `/v1/admin/` (uploads excepted), the API calls
  `POST STOREFRONT_REVALIDATE_URL` (the storefront's `/api/revalidate`).
- **A shared secret authorises the call.** The API sends
  `Authorization: Bearer STOREFRONT_REVALIDATE_SECRET`. The storefront compares it in
  constant time with `REVALIDATE_SECRET`. Both must be at least 32 characters, and the
  endpoint answers 404 when the storefront has no usable secret.
- **The refresh is immediate.** The storefront calls `revalidateTag("catalog", { expire: 0 })`,
  so the next request waits for fresh data instead of receiving the stale page. Later
  requests are cache hits.
- **A failed refresh never fails the change.** The call is awaited with a bounded timeout
  (`STOREFRONT_REVALIDATE_TIMEOUT_SECONDS`, default 3 s), and failures are logged without
  the secret.
- **Time stays as the fallback, made shorter.** `cacheLife({ stale: 300, revalidate: 15,
  expire: 300 })`. 300 s is the shortest expiry that keeps the page prerendered.
- **There is no second cache in between.** `GET /v1/catalog` sends
  `Cache-Control: public, max-age=0, must-revalidate`.

## Alternatives considered

| Option | Why not |
|---|---|
| Shorter time-based revalidation only | Still serves one stale page per change. A very short `expire` turns the page dynamic, losing the prerendered shell |
| Admin calls the storefront directly from the browser | Puts the secret in the browser, or leaves the endpoint open; it also misses changes made through the API by other clients |
| Forward the admin's access token to the storefront for verification | The storefront would handle user tokens and need Supabase configuration; a single-purpose secret is narrower (least privilege) |
| Dynamic rendering on every request | Every page view would hit the API and database; slower first paint, higher cost |
| Fire-and-forget background call | Serverless functions may stop after the response, so the call could be lost silently |

## Consequences

- **One new secret pair** to set in Vercel: `STOREFRONT_REVALIDATE_SECRET` on the API and
  the same value as `REVALIDATE_SECRET` on the storefront. Without them, edits still show
  within the 15 s / 5 min fallback.
- **An admin write takes slightly longer**: the refresh call adds about one round trip.
  Locally the whole `PATCH` took 66 ms.
- **The worst case of a leaked secret is extra cache refreshes**: the endpoint can only
  expire the catalog tag.
- **Every storefront cache refresh reads the API.** The catalog is small, and the
  storefront's own cache absorbs the traffic.
