# Database schema

AUREN stores its catalog in Supabase Postgres. The schema is defined by the migrations in
[`supabase/migrations/`](../supabase/migrations/). The seed data is
[`supabase/seed.sql`](../supabase/seed.sql), generated from the API's
`app/data/seed_catalog.json` (never edit it by hand). This document describes the
schema after both migrations:

| Migration | Adds |
|---|---|
| `20261224000000_catalog_schema.sql` | Tables, constraints, triggers, the reorder function, RLS and the image bucket |
| `20261228062412_lkr_default_currency_live_rates.sql` | The LKR currency, `store_settings.default_currency` (set to LKR) and `store_settings.live_exchange_rates` |

Status: the first migration and its seed are **Implemented · Verified**: they were
applied to the local Supabase stack and exercised through the API's Supabase backend, the
admin and the storefront on 2026-12-25. The second migration is **Implemented**. It has not
yet been applied to a local stack (Docker was off), nor to production; production needs the
maintainer's approval.

## Entity relationships

```mermaid
erDiagram
  looks ||--o{ products : "has (on delete cascade)"
  looks {
    uuid id PK
    text slug UK
    integer sort_order
    text collab_primary
    text collab_partner
    text season
    text image_url
    integer image_width
    integer image_height
    numeric box_x0
    numeric box_y0
    numeric box_x1
    numeric box_y1
    text size_range
    boolean is_published
  }
  products {
    uuid id PK
    uuid look_id FK
    integer sort_order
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
    boolean is_published
  }
  currencies ||--o{ store_settings : "is the default of"
  currencies {
    text code PK
    text symbol
    numeric rate
    smallint decimals
    integer sort_order
    boolean is_active
  }
  store_settings {
    boolean id PK
    text store_name
    numeric free_shipping_threshold_usd
    numeric shipping_fee_usd
    text shipping_note
    text default_currency FK
    boolean live_exchange_rates
  }
```

Every table also has `created_at` and `updated_at` (`timestamptz`). A `before update`
trigger (`set_updated_at`) maintains `updated_at` whichever client writes the row.

## Tables

### `looks`: one lookbook slide

| Column | Type | Constraint |
|---|---|---|
| `id` | `uuid` | PK, `gen_random_uuid()` |
| `slug` | `text` | unique; `^[a-z0-9]+(-[a-z0-9]+)*$`, 2–64 chars |
| `sort_order` | `integer` | display order (ties broken by `id`) |
| `collab_primary`, `collab_partner` | `text` | 1–60 chars |
| `season` | `text` | `^[A-Z]{2}[0-9]{2}$` |
| `image_url` | `text` | `^https?://`, ≤ 2048 chars |
| `image_width`, `image_height` | `integer` | 1–20,000; defaults 1744 × 2336 |
| `box_x0`, `box_y0`, `box_x1`, `box_y1` | `numeric(6,4)` | 0–1; `looks_box_ordered`: `x0 < x1` and `y0 < y1` |
| `size_range` | `text` | 1–60 chars, default `S-M-L-XL` |
| `is_published` | `boolean` | default `true` |

Index: `looks_sort_order_idx (sort_order, id)`.

### `products`: garments shown as hotspots

| Column | Type | Constraint |
|---|---|---|
| `id` | `uuid` | PK |
| `look_id` | `uuid` | FK → `looks.id`, `on delete cascade` |
| `sort_order` | `integer` | tag order within the look |
| `code`, `title`, `colour_name` | `text` | 1–60 chars |
| `price_usd` | `numeric(10,2)` | 0–1,000,000 |
| `hotspot_x`, `hotspot_y` | `numeric(6,4)` | 0–1 |
| `tag_side` | `text` | `left` or `right` |
| `swatches` | `text[]` | ≤ 8 values, each `#RRGGBB` |
| `crop_zoom` | `numeric(4,2)` | 1–6, default 2.6 |
| `description`, `composition`, `fit_care` | `text` | ≤ 800 chars |
| `sizes` | `text[]` | 1–8 labels, default `{S,M,L,XL}` |
| `is_published` | `boolean` | default `true` |

Index: `products_look_sort_idx (look_id, sort_order, id)`. It serves both the foreign-key
lookup and the per-look ordering of every catalog read.

### `currencies`: display currencies

| Column | Type | Constraint |
|---|---|---|
| `code` | `text` | PK, `^[A-Z]{3}$` |
| `symbol` | `text` | 1–4 chars |
| `rate` | `numeric(14,6)` | > 0; displayed price = `price_usd × rate` |
| `decimals` | `smallint` | 0–4 |
| `sort_order` | `integer` | menu order |
| `is_active` | `boolean` | inactive currencies are hidden from the storefront |

`currencies_usd_is_base`: the USD row must keep `rate = 1` and stay active, because every
stored price is in USD.

When live exchange rates are on, the API replaces `rate` in the **public catalog response**
with the day's market rate wherever the feed has one. The stored `rate` is never
overwritten; it is the fallback. The seed lists LKR first (`sort_order` 0, stored rate 333).

### `store_settings`: singleton

A single row, enforced by a boolean primary key fixed to `true`.

| Column | Type | Constraint |
|---|---|---|
| `store_name` | `text` | 1–40 chars, default `AUREN` |
| `free_shipping_threshold_usd`, `shipping_fee_usd` | `numeric(10,2)` | ≥ 0 |
| `shipping_note` | `text` | ≤ 800 chars |
| `default_currency` | `text` | FK → `currencies.code`, default `USD` (the migration sets `LKR`) |
| `live_exchange_rates` | `boolean` | default `true` |

The default currency must also be **active**. A foreign key cannot express that, so the API
enforces it: it rejects an inactive default and refuses to deactivate the default currency
(both `422`).

## Functions

`reorder_looks(look_ids uuid[])` sets `looks.sort_order` from the array order in one
statement, so the storefront never sees a half-applied order. It raises SQLSTATE `22023`
unless the array lists every look exactly once. `EXECUTE` is revoked from `public`,
`anon` and `authenticated` and granted only to `service_role`. Both functions use
`set search_path = ''`.

## Row level security

RLS is enabled on all four tables. Browsers (the `anon` and `authenticated` roles) can
**read only what the storefront may show**, and nobody but the service role can write.

| Table | Policy (`select`, to `anon, authenticated`) |
|---|---|
| `store_settings` | always readable |
| `currencies` | `is_active` |
| `looks` | `is_published` |
| `products` | `is_published` and the parent look `is_published` |

There are no insert, update or delete policies. As defence in depth, those table
privileges are also revoked from `anon` and `authenticated`. The API writes with the
service role, which bypasses RLS, so it alone can change the catalog
([ADR-0002](ADR/0002-api-as-the-single-writer.md)).

## Storage

The migration creates the public bucket `look-images` (10 MB limit; `image/png`,
`image/webp`, `image/jpeg`). Objects are world-readable by URL. Uploads happen only
through `POST /v1/admin/uploads`, which uses the service role and checks the file's real
type.

## Working with migrations

```bash
supabase start                       # local stack (API on :55421, DB on :55422)
supabase db reset                    # re-apply all migrations, then supabase/seed.sql
supabase migration new <name>        # create the next migration; never edit applied ones
```

Regenerate the seed from the API's seed JSON (run from `services/api`):

```bash
uv run python -m scripts.generate_seed_sql > ../../supabase/seed.sql
```

**Rollback.** Locally, `supabase db reset` rebuilds the database from the migrations. A
deployed database changes only through new forward migrations, each with rollback notes in
its header and pull request. For `20261228062412_lkr_default_currency_live_rates.sql`:
`alter table public.store_settings drop column live_exchange_rates, drop column
default_currency;`, then delete the LKR row if nothing else uses it. The API keeps working
without the columns (it falls back to USD and live rates on).
