-- File: 20261224000000_catalog_schema.sql
-- Description: AUREN catalog schema — store settings, currencies, looks and products,
--   integrity constraints, updated_at triggers, the atomic reorder RPC, row level
--   security (public read of published content only) and the public image bucket.
-- Author: ChamathDilshanC
-- Created: 2026-12-24
-- Last Modified: 2026-12-24

-- Keeps updated_at correct no matter which client writes the row.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Store settings: a singleton row enforced by a boolean primary key fixed to true.
create table public.store_settings (
  id boolean primary key default true check (id),
  store_name text not null default 'AUREN'
    check (char_length(btrim(store_name)) between 1 and 40),
  free_shipping_threshold_usd numeric(10, 2) not null default 500
    check (free_shipping_threshold_usd >= 0),
  shipping_fee_usd numeric(10, 2) not null default 25 check (shipping_fee_usd >= 0),
  shipping_note text not null default '' check (char_length(shipping_note) <= 800),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.store_settings is
  'Singleton (id = true) store-wide settings shown on the storefront.';

-- Display currencies. Prices are stored in USD; displayed price = price_usd * rate.
create table public.currencies (
  code text primary key check (code ~ '^[A-Z]{3}$'),
  symbol text not null check (char_length(symbol) between 1 and 4),
  rate numeric(14, 6) not null check (rate > 0),
  decimals smallint not null default 2 check (decimals between 0 and 4),
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- USD is the base of every stored price; changing it would corrupt all conversions.
  constraint currencies_usd_is_base check (code <> 'USD' or (rate = 1 and is_active))
);
comment on table public.currencies is 'Display currencies; rate converts USD to the currency.';

-- Looks: one lookbook slide. Box columns are fractions of the image (subject bounds).
create table public.looks (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug) between 2 and 64),
  sort_order integer not null default 0,
  collab_primary text not null check (char_length(collab_primary) between 1 and 60),
  collab_partner text not null check (char_length(collab_partner) between 1 and 60),
  season text not null check (season ~ '^[A-Z]{2}[0-9]{2}$'),
  image_url text not null check (image_url ~ '^https?://' and char_length(image_url) <= 2048),
  image_width integer not null default 1744 check (image_width between 1 and 20000),
  image_height integer not null default 2336 check (image_height between 1 and 20000),
  box_x0 numeric(6, 4) not null check (box_x0 between 0 and 1),
  box_y0 numeric(6, 4) not null check (box_y0 between 0 and 1),
  box_x1 numeric(6, 4) not null check (box_x1 between 0 and 1),
  box_y1 numeric(6, 4) not null check (box_y1 between 0 and 1),
  size_range text not null default 'S-M-L-XL' check (char_length(size_range) between 1 and 60),
  is_published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint looks_box_ordered check (box_x0 < box_x1 and box_y0 < box_y1)
);
comment on table public.looks is 'Lookbook slides; box_* is the subject bounding box (0-1).';
create index looks_sort_order_idx on public.looks (sort_order, id);

-- Products: garments on a look, positioned by a hotspot (fractions of the image).
create table public.products (
  id uuid primary key default gen_random_uuid(),
  look_id uuid not null references public.looks (id) on delete cascade,
  sort_order integer not null default 0,
  code text not null check (char_length(code) between 1 and 60),
  title text not null check (char_length(title) between 1 and 60),
  price_usd numeric(10, 2) not null check (price_usd between 0 and 1000000),
  hotspot_x numeric(6, 4) not null check (hotspot_x between 0 and 1),
  hotspot_y numeric(6, 4) not null check (hotspot_y between 0 and 1),
  tag_side text not null default 'left' check (tag_side in ('left', 'right')),
  colour_name text not null check (char_length(colour_name) between 1 and 60),
  swatches text[] not null default '{}'
    check (
      cardinality(swatches) <= 8
      and array_to_string(swatches, ',') ~ '^(#[0-9a-fA-F]{6}(,#[0-9a-fA-F]{6})*)?$'
    ),
  crop_zoom numeric(4, 2) not null default 2.6 check (crop_zoom between 1 and 6),
  description text not null default '' check (char_length(description) <= 800),
  composition text not null default '' check (char_length(composition) <= 800),
  fit_care text not null default '' check (char_length(fit_care) <= 800),
  sizes text[] not null default '{S,M,L,XL}' check (cardinality(sizes) between 1 and 8),
  is_published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.products is 'Garments shown as hotspots; prices in USD.';
-- Serves both the FK lookup and the per-look ordering used by every catalog read.
create index products_look_sort_idx on public.products (look_id, sort_order, id);

create trigger store_settings_set_updated_at before update on public.store_settings
  for each row execute function public.set_updated_at();
create trigger currencies_set_updated_at before update on public.currencies
  for each row execute function public.set_updated_at();
create trigger looks_set_updated_at before update on public.looks
  for each row execute function public.set_updated_at();
create trigger products_set_updated_at before update on public.products
  for each row execute function public.set_updated_at();

-- Atomic reorder used by the API: the whole statement runs in one transaction, so the
-- storefront never sees a half-applied order.
create or replace function public.reorder_looks(look_ids uuid[])
returns void
language plpgsql
set search_path = ''
as $$
begin
  if cardinality(look_ids) <> (select count(*) from public.looks)
     or cardinality(look_ids) <> (select count(distinct u.id) from unnest(look_ids) as u (id))
     or exists (
       select 1
       from unnest(look_ids) as u (id)
       left join public.looks as l on l.id = u.id
       where l.id is null
     )
  then
    raise exception 'look_ids must list every look exactly once' using errcode = '22023';
  end if;

  update public.looks as l
     set sort_order = u.ord
    from unnest(look_ids) with ordinality as u (id, ord)
   where l.id = u.id;
end;
$$;
revoke all on function public.reorder_looks(uuid[]) from public, anon, authenticated;
grant execute on function public.reorder_looks(uuid[]) to service_role;

-- Row level security: browsers may only read published content. There are no write
-- policies, so only the service role (used exclusively by the AUREN API) can write.
alter table public.store_settings enable row level security;
alter table public.currencies enable row level security;
alter table public.looks enable row level security;
alter table public.products enable row level security;

create policy "store_settings: public can read"
  on public.store_settings for select to anon, authenticated
  using (true);

create policy "currencies: public can read active"
  on public.currencies for select to anon, authenticated
  using (is_active);

create policy "looks: public can read published"
  on public.looks for select to anon, authenticated
  using (is_published);

create policy "products: public can read published on published looks"
  on public.products for select to anon, authenticated
  using (
    is_published
    and exists (
      select 1 from public.looks as l where l.id = products.look_id and l.is_published
    )
  );

-- Defence in depth on top of RLS: browser roles get read-only table privileges.
revoke insert, update, delete, truncate
  on public.store_settings, public.currencies, public.looks, public.products
  from anon, authenticated;
grant select
  on public.store_settings, public.currencies, public.looks, public.products
  to anon, authenticated;
grant all
  on public.store_settings, public.currencies, public.looks, public.products
  to service_role;

-- Public bucket for operator-uploaded look images (objects are world-readable by URL;
-- uploads happen only through the API with the service role).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'look-images',
  'look-images',
  true,
  10485760,
  array['image/png', 'image/webp', 'image/jpeg']
)
on conflict (id) do nothing;
