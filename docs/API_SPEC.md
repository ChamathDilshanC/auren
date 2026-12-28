# API specification

The AUREN API (`services/api`, repository `auren-api`) is a FastAPI service. It is the
only component that writes catalog data and the only holder of the Supabase service-role
key ([ADR-0002](ADR/0002-api-as-the-single-writer.md)). This document is the contract
between the API, the storefront and the admin. The schemas live in
`services/api/app/schemas/catalog.py`. The API serves a human-readable reference of the
public endpoints at `/` in every environment
(<https://api.auren.chamathdilshan.com>). In development, FastAPI also serves an
interactive OpenAPI UI at `/docs`; it is disabled when `APP_ENV=production`.

Status: **Implemented · Verified**. The checks were the API test suite (pytest), a smoke
run against the local Supabase stack, and admin and storefront browser runs against that
stack on 2026-12-25.

## Conventions

| Topic | Rule |
|---|---|
| Base URL | `https://api.auren.chamathdilshan.com` in production; `http://localhost:8000` locally |
| Format | JSON, `snake_case` keys mirroring the database columns |
| Request bodies | Unknown fields are rejected (`extra="forbid"`); strings are trimmed |
| Partial updates | `PATCH` and `PUT /currencies/{code}` change only the fields sent |
| Money | USD, ≥ 0 and ≤ 1,000,000, rounded half-up to 2 decimals |
| Fractions | Hotspots and subject-box bounds are fractions (0–1) of the look image |
| IDs | Looks and products use UUIDs; currencies use ISO-style 3-letter codes |
| CORS | Explicit allowlist from `CORS_ORIGINS`: the storefront and admin origins. With `APP_ENV=production` every entry must be an `https://` origin; `*` or `http://` stops startup |
| Security headers | Every response: `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `X-Frame-Options: DENY`, `Content-Security-Policy: frame-ancestors 'none'` |
| Caching | `GET /v1/catalog`: `Cache-Control: public, max-age=0, must-revalidate` (no CDN copy). Admin responses: `no-store` |
| Storefront refresh | After a 2xx `POST`, `PUT`, `PATCH` or `DELETE` under `/v1/admin/` (except `/v1/admin/uploads`), the API calls `POST STOREFRONT_REVALIDATE_URL` with `Authorization: Bearer STOREFRONT_REVALIDATE_SECRET`, waiting at most `STOREFRONT_REVALIDATE_TIMEOUT_SECONDS` (3 s). A failed call is logged and never changes the admin response ([ADR-0007](ADR/0007-on-demand-storefront-refresh.md)) |

## Errors

Every error uses one envelope:

```json
{ "error": { "code": "validation_error", "message": "Readable summary", "details": [] } }
```

`details` is present only for request validation errors, as a list of
`{ "loc": [...], "msg": "...", "type": "..." }`. Stack traces and internal details are
never returned.

| Status | `code` | When |
|---|---|---|
| 401 | `unauthenticated` | Missing, malformed, expired or wrongly signed bearer token |
| 403 | `forbidden` | Valid token without `app_metadata.role = "admin"` |
| 404 | `not_found` | Unknown look, product or currency, or unknown route |
| 405 | `method_not_allowed` | Wrong HTTP method |
| 409 | `conflict` | Duplicate look slug |
| 413 | `payload_too_large` | Upload larger than `MAX_UPLOAD_BYTES` (10 MB) |
| 415 | `unsupported_media_type` | Upload that is not PNG, WebP or JPEG (checked by content, not by name) |
| 422 | `validation_error` | Body or parameter fails validation, or breaks a business rule (see below) |
| 502 | `upstream_error` | Supabase was unreachable, timed out or returned an unexpected response |
| 503 | `service_unavailable` | Admin authentication is not configured (no JWT secret or Supabase URL for JWKS) |

## Authentication

Admin endpoints require `Authorization: Bearer <Supabase access token>`. The API:

1. Verifies the signature. HS256 tokens are checked against `SUPABASE_JWT_SECRET` (legacy
   projects). Asymmetric tokens (ES256/RS256) are checked against the project's JWKS at
   `${SUPABASE_URL}/auth/v1/.well-known/jwks.json`. The algorithm decides the key type,
   which prevents algorithm-confusion attacks.
2. Requires `exp`, `sub` and `aud` (`JWT_AUDIENCE`, default `authenticated`). A small leeway
   allows for clock skew.
3. Requires `app_metadata.role == "admin"`. `app_metadata` can only be written with the
   service role, unlike the user-editable `user_metadata`.

The public endpoints need no token.

## Public endpoints

### `GET /` (documentation page)

HTML reference for the public endpoints, models and errors; `HEAD` is also accepted. It
is not part of the OpenAPI document and never lists admin routes or configuration.

- **CSP:** `default-src 'none'`. Only the page's own inline script and style are allowed,
  identified by their SHA-256 hashes, which are computed at startup. It may request its
  own origin only (the live status pill and the "Send request" buttons).
- **Other headers:** `X-Frame-Options: DENY`, `Cache-Control: public, max-age=300`.

### `GET /health`

Liveness. Response `200`: `{ "status": "ok", "version": "0.1.0", "backend": "supabase" }`.
`backend` is `memory` or `supabase`.

### `GET /v1/catalog`

The storefront catalog: **published** content only, in display order. Response `200`:

```json
{
  "settings": { "store_name": "AUREN", "free_shipping_threshold_usd": 500.0,
                "shipping_fee_usd": 25.0, "shipping_note": "…",
                "default_currency": "LKR", "live_exchange_rates": true },
  "currencies": [ { "code": "LKR", "symbol": "Rs", "rate": 332.953956, "decimals": 2,
                    "sort_order": 0, "is_active": true },
                  { "code": "USD", "symbol": "$", "rate": 1.0, "decimals": 2,
                    "sort_order": 1, "is_active": true } ],
  "exchange_rates": { "source": "live", "as_of": "2026-12-27" },
  "looks": [ { "id": "…", "slug": "asker-koda", "sort_order": 1, "…": "…",
               "products": [ { "id": "…", "code": "AK 07", "…": "…" } ] } ]
}
```

- `currencies`: active currencies only, ordered by `sort_order`. With
  `live_exchange_rates` on, each `rate` is the day's market rate wherever the feed has one
  (USD stays 1); otherwise it is the stored rate.
- `exchange_rates`: `source` is `live` (with `as_of`, the feed's date) or `stored` (`as_of`
  null): live rates are off, disabled on the server (`FX_RATES_ENABLED=false`), or the
  feed could not be reached and no earlier snapshot is cached.
- `settings.default_currency`: the first-visit currency. It is always an active currency:
  if the stored one is inactive the response reports `USD`.

**Live rates.** The API reads the free, keyless
[fawazahmed0 exchange-api](https://github.com/fawazahmed0/exchange-api) (jsDelivr first, then
its Cloudflare mirror; both are fixed in code). Rates are daily. The API caches a snapshot for
`FX_RATES_TTL_SECONDS` (default 3600) with a `FX_RATES_TIMEOUT_SECONDS` (default 2.5 s) limit
per fetch. After a failure it keeps serving the last good snapshot (or the stored rates) and
waits 5 minutes before trying again. The admin endpoints always return the stored rates.
- `looks`: published looks only, ordered by `sort_order`. Each look carries only its
  published products, ordered by `sort_order`.

## Admin endpoints (`/v1/admin`)

All require an admin token (see [Authentication](#authentication)).

| Method and path | Body | Success | Notes |
|---|---|---|---|
| `GET /me` | — | `200` `{ user_id, email, role }` | The signed-in admin |
| `GET /looks` | — | `200` `Look[]` | Every look and product, including unpublished |
| `POST /looks` | `LookCreate` | `201` `Look` | Appended at the end of the order; `409` on a duplicate slug |
| `POST /looks/reorder` | `{ "ids": [uuid…] }` | `200` `Look[]` | `ids` must list **every** look exactly once (`422` otherwise); applied atomically |
| `GET /looks/{look_id}` | — | `200` `Look` | `404` if unknown |
| `PATCH /looks/{look_id}` | `LookUpdate` | `200` `Look` | The box rule is re-checked after merging the patch |
| `DELETE /looks/{look_id}` | — | `204` | Deletes the look's products too |
| `POST /looks/{look_id}/products` | `ProductCreate` | `201` `Product` | Appended at the end of the look |
| `PATCH /products/{product_id}` | `ProductUpdate` | `200` `Product` | `sort_order` is patchable (ties are allowed and broken by id) |
| `DELETE /products/{product_id}` | — | `204` | |
| `GET /currencies` | — | `200` `Currency[]` | Includes inactive currencies |
| `PUT /currencies/{code}` | `CurrencyUpdate` | `200` `Currency` | USD must keep rate 1 and stay active (`422`). The default currency cannot be deactivated (`422`) |
| `GET /settings` | — | `200` `StoreSettings` | |
| `PATCH /settings` | `StoreSettingsUpdate` | `200` `StoreSettings` | Only the fields sent change. Explicit `null` is rejected (`422`). `default_currency` must name an active currency (`422`) |
| `POST /uploads` | multipart, field `file` | `201` `{ url, path, content_type, size }` | PNG/WebP/JPEG ≤ 10 MB, stored as `looks/<random>.<ext>` in the public `look-images` bucket |

## Models

Required fields have no default. Update models make every field optional.

**Look** (`LookCreate` fields, plus `id`, `sort_order` and `products: Product[]` on read)

| Field | Type and rule | Default |
|---|---|---|
| `slug` | `^[a-z0-9]+(-[a-z0-9]+)*$`, 2–64 chars, unique | — |
| `collab_primary`, `collab_partner` | text 1–60 | — |
| `season` | `^[A-Z]{2}\d{2}$` (e.g. `AW26`) | — |
| `image_url` | `http(s)://…`, ≤ 2048 chars | — |
| `image_width`, `image_height` | integer 1–20,000 (natural pixel size) | 1744, 2336 |
| `box_x0`, `box_y0`, `box_x1`, `box_y1` | fractions; `x0 < x1` and `y0 < y1` | — |
| `size_range` | text 1–60 | `S-M-L-XL` |
| `is_published` | boolean | `true` |

**Product** (`ProductCreate` fields, plus `id`, `look_id` and `sort_order` on read)

| Field | Type and rule | Default |
|---|---|---|
| `code`, `title`, `colour_name` | text 1–60 | — |
| `price_usd` | money | — |
| `hotspot_x`, `hotspot_y` | fractions | — |
| `tag_side` | `left` or `right` | `left` |
| `swatches` | up to 8 `#RRGGBB` colours | `[]` |
| `crop_zoom` | number 1–6 | 2.6 |
| `description`, `composition`, `fit_care` | text ≤ 800 | `""` |
| `sizes` | 1+ labels of 1–8 chars (the database allows up to 8 labels) | `["S","M","L","XL"]` |
| `is_published` | boolean | `true` |

**Currency**: `code` (`^[A-Z]{3}$`), `symbol` (1–4 chars), `rate` (> 0, ≤ 1,000,000; USD × rate),
`decimals` (0–4), `sort_order` (integer), `is_active` (boolean).

**StoreSettings**: `store_name` (1–40 chars), `free_shipping_threshold_usd` (money),
`shipping_fee_usd` (money), `shipping_note` (≤ 800 chars), `default_currency`
(`^[A-Z]{3}$`, an active currency; default `USD`), `live_exchange_rates` (boolean; default
`true`).

**ExchangeRates** (public catalog only): `source` (`live` or `stored`), `as_of`
(`YYYY-MM-DD` or null).

The admin's client-side validation (`apps/admin/src/lib/validation.ts`) mirrors these
rules. Change both together.
