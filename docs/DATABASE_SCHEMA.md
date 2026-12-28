# Database schema

AUREN stores its catalog in Supabase Postgres. The schema is defined by the migrations in
[`supabase/migrations/`](../supabase/migrations/). The seed data is
[`supabase/seed.sql`](../supabase/seed.sql), generated from the API's
`app/data/seed_catalog.json` (never edit it by hand). This document describes the
schema after all migrations:

| Migration | Adds |
|---|---|
| `20261224000000_catalog_schema.sql` | Tables, constraints, triggers, the reorder function, RLS and the image bucket |
| `20261228062412_lkr_default_currency_live_rates.sql` | The LKR currency, `store_settings.default_currency` (set to LKR) and `store_settings.live_exchange_rates` |
| `20261228133759_product_categories.sql` | `products.category` (existing products are categorised from their titles), up to 16 sizes, and EU 40–45 for footwear that carried letter sizes |
| `20261228133802_stock_orders_drops.sql` | Drops, orders, stock lots and the movement ledger, the `stock_levels` view, the functions that change them, `products.drop_id` and `products.track_stock` |

Status: **Implemented · Verified** on the local Supabase stack through the API's Supabase
backend, the admin and the storefront. The first two migrations also run in production. The
two `202612281337…`/`202612281338…` migrations were verified locally on 2026-12-28 (pgTAP,
API end-to-end run, browser); production needs the maintainer's approval before each push.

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
    text category
    boolean track_stock
    uuid drop_id FK
    boolean is_published
  }
  drops |o--o{ products : "releases (on delete set null)"
  drops {
    uuid id PK
    text name
    text note
    timestamptz starts_at
    timestamptz ends_at
    smallint max_per_order
  }
  products ||--o{ stock_lots : "received in"
  stock_lots {
    uuid id PK
    bigint seq
    uuid product_id FK
    text size
    integer quantity_received
    integer quantity_remaining
    numeric unit_cost_usd
    timestamptz received_at
    text note
  }
  stock_lots |o--o{ stock_movements : "changed by"
  products |o--o{ stock_movements : "ledger of"
  order_items |o--o{ stock_movements : "caused"
  stock_movements {
    bigint id PK
    uuid product_id FK
    uuid lot_id FK
    uuid order_item_id FK
    text size
    text kind
    integer quantity
    numeric unit_cost_usd
    text note
  }
  orders ||--|{ order_items : "has (on delete cascade)"
  orders ||--|{ order_events : "history"
  products |o--o{ order_items : "sold as (on delete set null)"
  orders {
    uuid id PK
    text number UK
    uuid idempotency_key UK
    text status
    text fulfilment
    text payment_method
    text customer_name
    text email
    text phone
    text currency_code
    numeric currency_rate
    integer units
    numeric subtotal_usd
    numeric delivery_usd
    numeric total_usd
  }
  order_items {
    uuid id PK
    uuid order_id FK
    uuid product_id FK
    smallint line_no
    text code
    text title
    text colour_name
    text size
    integer quantity
    numeric unit_price_usd
    numeric cost_usd
  }
  order_events {
    bigint id PK
    uuid order_id FK
    text status
    text note
    text actor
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

Catalog tables, `drops` and `orders` also have `created_at` and `updated_at` (`timestamptz`).
A `before update` trigger (`set_updated_at`) maintains `updated_at` whichever client writes the
row. `stock_lots`, `stock_movements` and `order_events` have `created_at` only.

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
| `sizes` | `text[]` | 1–16 labels, default `{S,M,L,XL}`. The API checks them against the category |
| `category` | `text` | `outerwear`, `tops`, `dresses`, `bottoms`, `footwear` or `accessories`; default `tops` |
| `track_stock` | `boolean` | default `false` (always available); the first delivery turns it on |
| `drop_id` | `uuid` | FK → `drops.id`, `on delete set null` |
| `is_published` | `boolean` | default `true` |

Index: `products_look_sort_idx (look_id, sort_order, id)`. It serves both the foreign-key
lookup and the per-look ordering of every catalog read. `products_drop_id_idx` covers the drop
foreign key (rows with a drop only).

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

### `drops`: timed releases

| Column | Type | Constraint |
|---|---|---|
| `name`, `note` | `text` | 1–60 chars · ≤ 300 chars |
| `starts_at`, `ends_at` | `timestamptz` | `ends_at` null (open-ended) or after `starts_at` |
| `max_per_order` | `smallint` | null, or 1–10 units of each product per order |

### `orders`, `order_items`, `order_events`

**`orders` holds personal data** (name, email, phone, address).

| Column | Type | Constraint |
|---|---|---|
| `number` | `text` | unique, `AUR-XXXX-XXXX`; random, so it does not reveal how much is sold |
| `idempotency_key` | `uuid` | unique; a repeated checkout request finds its first order |
| `status` | `text` | `new`, `packed`, `shipped`, `delivered` or `cancelled` |
| `fulfilment`, `payment_method` | `text` | `delivery`/`pickup` · `card`/`cod`/`pickup` |
| `address_*`, `city`, `postal_code`, `country` | `text` | required for a delivery (`orders_delivery_has_address`) |
| `currency_code`, `currency_rate` | `text`, `numeric(14,6)` | what the shopper saw; amounts are stored in USD |
| `units`, `subtotal_usd`, `delivery_usd`, `total_usd` | `integer`, `numeric(12,2)` | `total = subtotal + delivery` (`orders_total_adds_up`) |

`order_items` keeps a snapshot (code, title, colour, size, quantity 1–99, unit price), so an
order stays readable after its product is deleted. `cost_usd` is the first-in-first-out cost
of its units, or null when stock was not tracked. `order_events` is the order's history: status,
note, and who acted (`storefront`, or the admin's email).

Indexes: orders by date and by status and date; items by product; events by order.

### `stock_lots` and `stock_movements`

| Table | Meaning |
|---|---|
| `stock_lots` | One row per delivery, product and size, with its unit cost. `quantity_remaining` stays between 0 and `quantity_received`. Consumed by `received_at`, then `seq` |
| `stock_movements` | Append-only ledger. `kind` is `receipt` or `return` (positive), `sale` or `write_off` (negative) |

A partial index on lots with units left keeps the queue lookup small as emptied lots pile up.
The view `stock_levels` (`security_invoker`) sums units and value per product and size.

## Functions

| Function | Does, in one transaction |
|---|---|
| `place_order(p_order, p_items)` | Saves the order, locks its products in id order, takes stock for tracked products, records costs. Returns the existing order for a known key |
| `transition_order(p_order_id, p_from, p_to, p_note, p_actor)` | Moves the status only if it is still `p_from`. Cancelling returns units to the lots they came from |
| `receive_stock(p_product_id, p_lines, p_unit_cost_usd, p_received_at, p_note)` | Adds the lots and ledger rows, and turns tracking on |
| `write_off_stock(p_product_id, p_size, p_quantity, p_note)` | Takes units out, oldest first, with a reason |
| `consume_stock_fifo(…)` | Used by the others: takes units from the oldest lots and returns their cost |

They raise `PT404` and `PT409`, which PostgREST returns as HTTP 404 and 409, with details in
JSON. They are `security invoker` with an empty `search_path`, and only `service_role` may
execute them. `supabase/tests/stock_orders_drops.test.sql` tests them (32 pgTAP tests).

`reorder_looks(look_ids uuid[])` sets `looks.sort_order` from the array order in one
statement, so the storefront never sees a half-applied order. It raises SQLSTATE `22023`
unless the array lists every look exactly once. `EXECUTE` is revoked from `public`,
`anon` and `authenticated` and granted only to `service_role`. Every function uses
`set search_path = ''`.

## Row level security

RLS is enabled on every table. Browsers (the `anon` and `authenticated` roles) can
**read only what the storefront may show**, and nobody but the service role can write.

| Table | Policy (`select`, to `anon, authenticated`) |
|---|---|
| `store_settings` | always readable |
| `currencies` | `is_active` |
| `looks` | `is_published` |
| `products` | `is_published` and the parent look `is_published` |
| `drops`, `orders`, `order_items`, `order_events`, `stock_lots`, `stock_movements` | none: no policy, and all privileges are revoked. Shoppers see drops and capped stock through the API's catalog |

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
supabase test db                     # pgTAP tests in supabase/tests/ (rolled back at the end)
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

For `20261228133759_product_categories.sql`: `alter table public.products drop column
category;`. The letter sizes of re-sized footwear are not restored; set them again in the
admin. For `20261228133802_stock_orders_drops.sql`: drop its functions, the view, the new
tables, then `products.drop_id` and `products.track_stock`. **This deletes every order and the
stock history.** Prefer rolling back the applications: the old versions ignore the new tables
and columns.
