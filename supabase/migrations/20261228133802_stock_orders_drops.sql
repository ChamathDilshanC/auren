-- File: 20261228133802_stock_orders_drops.sql
-- Description: Stock, orders and drops. Stock is received in lots and consumed first in,
--   first out, with every change in a movement ledger. Orders keep a snapshot of what was
--   bought. A drop limits when, and how many of, its products can be ordered. The functions
--   place_order, transition_order, receive_stock and write_off_stock are the only code that
--   changes stock, each in one transaction.
-- Author: ChamathDilshanC
-- Created: 2026-12-28
-- Last Modified: 2026-12-28
--
-- Impact: new tables, plus two columns on products (constant defaults, no table rewrite).
-- track_stock is false for every existing product, so nothing sells out when this is applied:
-- a product is limited by stock only after its first stock is received.
-- Security: orders hold personal data. None of the new tables has a policy, and the browser
-- roles have no privileges on them, so only the service role (the AUREN API) can reach them.
-- Rollback (manual): drop the four functions and consume_stock_fifo, the view, the new tables,
-- then products.drop_id and products.track_stock. This deletes all orders and stock history.

-- ---------------------------------------------------------------- drops
create table public.drops (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 60),
  note text not null default '' check (char_length(note) <= 300),
  starts_at timestamptz not null,
  ends_at timestamptz,
  max_per_order smallint check (max_per_order between 1 and 10),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint drops_window_ordered check (ends_at is null or ends_at > starts_at)
);
comment on table public.drops is
  'Timed releases. Products of a drop can be ordered only from starts_at until ends_at.';
create trigger drops_set_updated_at before update on public.drops
  for each row execute function public.set_updated_at();

alter table public.products
  add column drop_id uuid references public.drops (id) on delete set null,
  add column track_stock boolean not null default false;
create index products_drop_id_idx on public.products (drop_id) where drop_id is not null;
comment on column public.products.track_stock is
  'False: always available. True: limited by stock_lots. Receiving stock turns it on.';

-- --------------------------------------------------------------- orders
create table public.orders (
  id uuid primary key default gen_random_uuid(),
  number text not null unique check (number ~ '^AUR-[A-Z0-9]{4}-[A-Z0-9]{4}$'),
  -- Chosen by the shopper's browser per checkout, so a retried request cannot order twice.
  idempotency_key uuid not null unique,
  status text not null default 'new'
    check (status in ('new', 'packed', 'shipped', 'delivered', 'cancelled')),
  fulfilment text not null check (fulfilment in ('delivery', 'pickup')),
  payment_method text not null check (payment_method in ('card', 'cod', 'pickup')),
  customer_name text not null check (char_length(customer_name) between 2 and 60),
  email text not null check (char_length(email) between 6 and 254),
  phone text not null check (phone ~ '^\+?[0-9]{7,15}$'),
  address_line1 text check (char_length(address_line1) between 3 and 100),
  address_line2 text check (char_length(address_line2) <= 100),
  city text check (char_length(city) between 2 and 60),
  postal_code text check (char_length(postal_code) between 2 and 12),
  country text check (char_length(country) between 2 and 60),
  -- What the shopper saw. All amounts are stored in USD, like every price.
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  currency_rate numeric(14, 6) not null check (currency_rate > 0),
  units integer not null check (units > 0),
  subtotal_usd numeric(12, 2) not null check (subtotal_usd >= 0),
  delivery_usd numeric(12, 2) not null check (delivery_usd >= 0),
  total_usd numeric(12, 2) not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint orders_total_adds_up check (total_usd = subtotal_usd + delivery_usd),
  constraint orders_delivery_has_address check (
    fulfilment = 'pickup'
    or (address_line1 is not null and city is not null
        and postal_code is not null and country is not null)
  )
);
comment on table public.orders is 'Placed orders. Holds personal data: service role only.';
create index orders_created_at_idx on public.orders (created_at desc, id);
create index orders_status_created_at_idx on public.orders (status, created_at desc, id);
create trigger orders_set_updated_at before update on public.orders
  for each row execute function public.set_updated_at();

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  -- Null once the product is deleted; the snapshot below keeps the order readable.
  product_id uuid references public.products (id) on delete set null,
  line_no smallint not null check (line_no > 0),
  code text not null,
  title text not null,
  colour_name text not null,
  size text not null check (char_length(size) between 1 and 8),
  quantity integer not null check (quantity between 1 and 99),
  unit_price_usd numeric(10, 2) not null check (unit_price_usd >= 0),
  -- FIFO cost of the units sold; null when the product's stock was not tracked.
  cost_usd numeric(12, 2) check (cost_usd >= 0),
  unique (order_id, line_no)
);
create index order_items_product_id_idx on public.order_items (product_id);

create table public.order_events (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.orders (id) on delete cascade,
  status text not null,
  note text not null default '' check (char_length(note) <= 300),
  actor text not null default 'storefront',
  created_at timestamptz not null default now()
);
create index order_events_order_id_idx on public.order_events (order_id, id);

-- ---------------------------------------------------------------- stock
create table public.stock_lots (
  id uuid primary key default gen_random_uuid(),
  -- Breaks ties between lots received at the same moment.
  seq bigint generated always as identity,
  product_id uuid not null references public.products (id) on delete cascade,
  size text not null check (char_length(size) between 1 and 8),
  quantity_received integer not null check (quantity_received between 1 and 100000),
  quantity_remaining integer not null,
  unit_cost_usd numeric(10, 2) not null default 0 check (unit_cost_usd between 0 and 1000000),
  received_at timestamptz not null default now(),
  note text not null default '' check (char_length(note) <= 200),
  created_at timestamptz not null default now(),
  constraint stock_lots_remaining_in_range
    check (quantity_remaining between 0 and quantity_received)
);
comment on table public.stock_lots is
  'Received stock. Consumed oldest first (received_at, seq) by consume_stock_fifo.';
create index stock_lots_product_id_idx on public.stock_lots (product_id, size, received_at, seq);
-- Emptied lots only grow in number; the queue itself stays small.
create index stock_lots_open_idx on public.stock_lots (product_id, size, received_at, seq)
  where quantity_remaining > 0;

create table public.stock_movements (
  id bigint generated always as identity primary key,
  product_id uuid references public.products (id) on delete set null,
  lot_id uuid references public.stock_lots (id) on delete set null,
  order_item_id uuid references public.order_items (id) on delete set null,
  size text not null,
  kind text not null check (kind in ('receipt', 'sale', 'return', 'write_off')),
  -- Signed: receipts and returns add, sales and write-offs remove.
  quantity integer not null,
  unit_cost_usd numeric(10, 2) not null,
  note text not null default '' check (char_length(note) <= 200),
  created_at timestamptz not null default now(),
  constraint stock_movements_sign check (
    (kind in ('receipt', 'return') and quantity > 0)
    or (kind in ('sale', 'write_off') and quantity < 0)
  )
);
comment on table public.stock_movements is 'Append-only ledger of every stock change.';
create index stock_movements_product_id_idx on public.stock_movements (product_id, id desc);
create index stock_movements_lot_id_idx on public.stock_movements (lot_id);
create index stock_movements_order_item_id_idx on public.stock_movements (order_item_id);
create index stock_movements_created_at_idx on public.stock_movements (created_at);

create view public.stock_levels with (security_invoker = true) as
  select product_id,
         size,
         sum(quantity_remaining)::integer as on_hand,
         sum(quantity_remaining * unit_cost_usd)::numeric(14, 2) as value_usd
    from public.stock_lots
   where quantity_remaining > 0
   group by product_id, size;
comment on view public.stock_levels is 'Units on hand and their cost, per product and size.';

-- ------------------------------------------------------------ functions
-- Errors use PostgREST's PTxyz states, which it returns as HTTP status xyz.

-- Takes units from the oldest lots first and returns their cost. Callers must already hold
-- the product's row lock, which is what makes concurrent orders for the last unit safe.
create function public.consume_stock_fifo(
  p_product_id uuid,
  p_size text,
  p_quantity integer,
  p_kind text,
  p_order_item_id uuid,
  p_note text
)
returns numeric
language plpgsql
set search_path = ''
as $$
declare
  v_lot record;
  v_need integer := p_quantity;
  v_take integer;
  v_cost numeric := 0;
begin
  for v_lot in
    select l.id, l.quantity_remaining, l.unit_cost_usd
      from public.stock_lots as l
     where l.product_id = p_product_id and l.size = p_size and l.quantity_remaining > 0
     order by l.received_at, l.seq
       for update
  loop
    exit when v_need = 0;
    v_take := least(v_need, v_lot.quantity_remaining);
    update public.stock_lots
       set quantity_remaining = quantity_remaining - v_take
     where id = v_lot.id;
    insert into public.stock_movements
      (product_id, lot_id, order_item_id, size, kind, quantity, unit_cost_usd, note)
    values
      (p_product_id, v_lot.id, p_order_item_id, p_size, p_kind, -v_take, v_lot.unit_cost_usd, p_note);
    v_cost := v_cost + v_take * v_lot.unit_cost_usd;
    v_need := v_need - v_take;
  end loop;

  if v_need > 0 then
    raise sqlstate 'PT409' using
      message = 'insufficient_stock',
      detail = json_build_object(
        'product_id', p_product_id, 'size', p_size, 'available', p_quantity - v_need
      )::text;
  end if;
  return v_cost;
end;
$$;

create function public.receive_stock(
  p_product_id uuid,
  p_lines jsonb,
  p_unit_cost_usd numeric,
  p_received_at timestamptz,
  p_note text
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  -- Locks the product and, on its first receipt, starts limiting it by stock.
  update public.products set track_stock = true where id = p_product_id;
  if not found then
    raise sqlstate 'PT404' using message = 'product_not_found';
  end if;

  with received as (
    insert into public.stock_lots
      (product_id, size, quantity_received, quantity_remaining, unit_cost_usd, received_at, note)
    select p_product_id, r.size, r.quantity, r.quantity, p_unit_cost_usd, p_received_at, p_note
      from jsonb_to_recordset(p_lines) as r (size text, quantity integer)
    returning id, size, quantity_received
  )
  insert into public.stock_movements
    (product_id, lot_id, size, kind, quantity, unit_cost_usd, note)
  select p_product_id, received.id, received.size, 'receipt', received.quantity_received,
         p_unit_cost_usd, p_note
    from received;
end;
$$;

create function public.write_off_stock(
  p_product_id uuid,
  p_size text,
  p_quantity integer,
  p_note text
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  perform 1 from public.products where id = p_product_id for no key update;
  if not found then
    raise sqlstate 'PT404' using message = 'product_not_found';
  end if;
  perform public.consume_stock_fifo(p_product_id, p_size, p_quantity, 'write_off', null, p_note);
end;
$$;

-- Saves an order and takes its stock, or does neither. The API has already checked prices,
-- sizes and drop windows; this function owns what must be atomic.
create function public.place_order(p_order jsonb, p_items jsonb)
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_order_id uuid;
  v_key uuid := (p_order ->> 'idempotency_key')::uuid;
  v_item record;
  v_item_id uuid;
  v_cost numeric;
begin
  insert into public.orders (
    number, idempotency_key, fulfilment, payment_method, customer_name, email, phone,
    address_line1, address_line2, city, postal_code, country,
    currency_code, currency_rate, units, subtotal_usd, delivery_usd, total_usd
  )
  values (
    p_order ->> 'number', v_key, p_order ->> 'fulfilment', p_order ->> 'payment_method',
    p_order ->> 'customer_name', p_order ->> 'email', p_order ->> 'phone',
    p_order ->> 'address_line1', p_order ->> 'address_line2', p_order ->> 'city',
    p_order ->> 'postal_code', p_order ->> 'country',
    p_order ->> 'currency_code', (p_order ->> 'currency_rate')::numeric,
    (p_order ->> 'units')::integer, (p_order ->> 'subtotal_usd')::numeric,
    (p_order ->> 'delivery_usd')::numeric, (p_order ->> 'total_usd')::numeric
  )
  on conflict (idempotency_key) do nothing
  returning id into v_order_id;

  if v_order_id is null then
    -- The same checkout was submitted before: return that order, take no more stock.
    select id into strict v_order_id from public.orders where idempotency_key = v_key;
    return v_order_id;
  end if;

  -- Lock every product in id order first, so two orders can never deadlock.
  perform 1
     from public.products as p
    where p.id in (select (i ->> 'product_id')::uuid from jsonb_array_elements(p_items) as i)
    order by p.id
      for no key update;

  for v_item in
    select r.*, p.track_stock
      from jsonb_to_recordset(p_items) as r (
        line_no smallint, product_id uuid, code text, title text, colour_name text,
        size text, quantity integer, unit_price_usd numeric
      )
      join public.products as p on p.id = r.product_id
     order by r.line_no
  loop
    insert into public.order_items
      (order_id, product_id, line_no, code, title, colour_name, size, quantity, unit_price_usd)
    values
      (v_order_id, v_item.product_id, v_item.line_no, v_item.code, v_item.title,
       v_item.colour_name, v_item.size, v_item.quantity, v_item.unit_price_usd)
    returning id into v_item_id;

    if v_item.track_stock then
      v_cost := public.consume_stock_fifo(
        v_item.product_id, v_item.size, v_item.quantity, 'sale', v_item_id, '');
      update public.order_items set cost_usd = v_cost where id = v_item_id;
    end if;
  end loop;

  if (select count(*) from public.order_items where order_id = v_order_id)
     <> jsonb_array_length(p_items)
  then
    raise sqlstate 'PT409' using message = 'product_unavailable';
  end if;

  insert into public.order_events (order_id, status) values (v_order_id, 'new');
  return v_order_id;
end;
$$;

-- Moves an order from one status to the next. p_from guards against two admins acting on the
-- same order. Cancelling returns every unit to the lot it came from.
create function public.transition_order(
  p_order_id uuid,
  p_from text,
  p_to text,
  p_note text,
  p_actor text
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  update public.orders set status = p_to where id = p_order_id and status = p_from;
  if not found then
    raise sqlstate 'PT409' using message = 'order_changed';
  end if;

  if p_to = 'cancelled' then
    perform 1
       from public.products as p
      where p.id in (select product_id from public.order_items where order_id = p_order_id)
      order by p.id
        for no key update;

    -- A lot disappears only with its product, and then there is nothing to restock.
    with sold as (
      select m.product_id, m.lot_id, m.order_item_id, m.size, m.unit_cost_usd,
             -m.quantity as quantity
        from public.stock_movements as m
        join public.order_items as i on i.id = m.order_item_id
       where i.order_id = p_order_id and m.kind = 'sale' and m.lot_id is not null
    ),
    restocked as (
      update public.stock_lots as l
         set quantity_remaining = l.quantity_remaining + s.quantity
        from (select lot_id, sum(quantity)::integer as quantity from sold group by lot_id) as s
       where l.id = s.lot_id
    )
    insert into public.stock_movements
      (product_id, lot_id, order_item_id, size, kind, quantity, unit_cost_usd, note)
    select product_id, lot_id, order_item_id, size, 'return', quantity, unit_cost_usd,
           'Order cancelled'
      from sold;
  end if;

  insert into public.order_events (order_id, status, note, actor)
  values (p_order_id, p_to, p_note, p_actor);
end;
$$;

-- ----------------------------------------------------------- privileges
alter table public.drops enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.order_events enable row level security;
alter table public.stock_lots enable row level security;
alter table public.stock_movements enable row level security;

revoke all on public.drops, public.orders, public.order_items, public.order_events,
  public.stock_lots, public.stock_movements, public.stock_levels
  from anon, authenticated;
grant select, insert, update, delete on public.drops, public.orders, public.order_items,
  public.order_events, public.stock_lots, public.stock_movements
  to service_role;
grant select on public.stock_levels to service_role;

revoke all on function
  public.consume_stock_fifo(uuid, text, integer, text, uuid, text),
  public.receive_stock(uuid, jsonb, numeric, timestamptz, text),
  public.write_off_stock(uuid, text, integer, text),
  public.place_order(jsonb, jsonb),
  public.transition_order(uuid, text, text, text, text)
  from public, anon, authenticated;
grant execute on function
  public.consume_stock_fifo(uuid, text, integer, text, uuid, text),
  public.receive_stock(uuid, jsonb, numeric, timestamptz, text),
  public.write_off_stock(uuid, text, integer, text),
  public.place_order(jsonb, jsonb),
  public.transition_order(uuid, text, text, text, text)
  to service_role;
