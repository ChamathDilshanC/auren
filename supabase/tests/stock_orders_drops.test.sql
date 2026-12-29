-- File: stock_orders_drops.test.sql
-- Description: pgTAP tests of the stock and order functions: FIFO consumption and cost,
--   all-or-nothing orders, idempotent retries, restocking on cancellation, and that browser
--   roles cannot reach any of it. Runs in one transaction that is rolled back.
--   Run with `supabase test db` against the local stack.
-- Author: ChamathDilshanC
-- Created: 2026-12-28
-- Last Modified: 2026-12-28

begin;
create extension if not exists pgtap with schema extensions;
select plan(32);

-- A look with one tracked and one untracked product, away from the seed data.
insert into public.looks
  (id, slug, collab_primary, collab_partner, season, image_url, box_x0, box_y0, box_x1, box_y1)
values
  ('00000000-0000-4000-8000-0000000000a1', 'pgtap-look', 'Test', 'TAP', 'AW26',
   'https://example.com/a.png', 0.1, 0.1, 0.9, 0.9);
insert into public.products
  (id, look_id, code, title, price_usd, hotspot_x, hotspot_y, colour_name, category, sizes)
values
  ('00000000-0000-4000-8000-0000000000b1', '00000000-0000-4000-8000-0000000000a1',
   'TT 01', 'Test Boot', 100, 0.5, 0.5, 'Black', 'footwear', '{42,43}'),
  ('00000000-0000-4000-8000-0000000000b2', '00000000-0000-4000-8000-0000000000a1',
   'TT 01', 'Test Shirt', 50, 0.5, 0.5, 'White', 'tops', '{S,M}');

create function pg_temp.order_json(key text, num text, subtotal numeric) returns jsonb
language sql as $$
  select jsonb_build_object(
    'idempotency_key', key, 'number', num, 'fulfilment', 'pickup', 'payment_method', 'pickup',
    'customer_name', 'Test Shopper', 'email', 'shopper@example.com', 'phone', '0771234567',
    'currency_code', 'USD', 'currency_rate', 1, 'units', 1,
    'subtotal_usd', subtotal, 'delivery_usd', 0, 'total_usd', subtotal);
$$;
create function pg_temp.item_json(line int, product text, size text, qty int) returns jsonb
language sql as $$
  select jsonb_build_object(
    'line_no', line, 'product_id', product, 'code', 'TT 01', 'title', 'Test', 'size', size,
    'colour_name', 'Black', 'quantity', qty, 'unit_price_usd', 100);
$$;
create function pg_temp.on_hand(product text, wanted text) returns integer
language sql as $$
  select coalesce((select on_hand from public.stock_levels
                    where product_id = product::uuid and size = wanted), 0);
$$;

-- ------------------------------------------------------------ receiving
select is(
  (select track_stock from public.products where id = '00000000-0000-4000-8000-0000000000b1'),
  false, 'stock is not tracked before the first receipt');
-- The newer lot is inserted first, so only received_at can put the older one ahead.
select lives_ok($$select public.receive_stock('00000000-0000-4000-8000-0000000000b1',
  '[{"size":"42","quantity":5}]', 30, '2026-12-02', 'second lot')$$, 'receives a lot');
select lives_ok($$select public.receive_stock('00000000-0000-4000-8000-0000000000b1',
  '[{"size":"42","quantity":3},{"size":"43","quantity":1}]', 20, '2026-12-01', 'first lot')$$,
  'receives several sizes at once');
select is(
  (select track_stock from public.products where id = '00000000-0000-4000-8000-0000000000b1'),
  true, 'the first receipt turns stock tracking on');
select is(pg_temp.on_hand('00000000-0000-4000-8000-0000000000b1', '42'), 8, 'on hand adds up');
select throws_ok($$select public.receive_stock('00000000-0000-4000-8000-0000000000ff',
  '[{"size":"42","quantity":1}]', 1, now(), '')$$, 'PT404', 'product_not_found',
  'refuses an unknown product');
select throws_ok($$select public.receive_stock('00000000-0000-4000-8000-0000000000b1',
  '[{"size":"42","quantity":0}]', 1, now(), '')$$, '23514', null, 'refuses a zero quantity');

-- ------------------------------------------------- orders consume first in, first out
select lives_ok($$select public.place_order(
  pg_temp.order_json('00000000-0000-4000-8000-0000000000c1', 'AUR-TEST-0001', 400),
  jsonb_build_array(pg_temp.item_json(1, '00000000-0000-4000-8000-0000000000b1', '42', 4)))$$,
  'places an order');
select is(
  (select array_agg(quantity_remaining order by received_at) from public.stock_lots
    where product_id = '00000000-0000-4000-8000-0000000000b1' and size = '42'),
  array[0, 4], 'empties the older lot before touching the newer one');
select is(
  (select i.cost_usd from public.order_items i join public.orders o on o.id = i.order_id
    where o.number = 'AUR-TEST-0001'),
  90.00, 'cost is 3 x 20 + 1 x 30');
select is(
  (select sum(quantity)::int from public.stock_movements
    where product_id = '00000000-0000-4000-8000-0000000000b1' and kind = 'sale'),
  -4, 'the ledger records the sale');
select is(
  (select count(*)::int from public.order_events e join public.orders o on o.id = e.order_id
    where o.number = 'AUR-TEST-0001' and e.status = 'new'), 1, 'the timeline starts at new');

-- ---------------------------------------------------------- retries
select is(
  public.place_order(
    pg_temp.order_json('00000000-0000-4000-8000-0000000000c1', 'AUR-TEST-0002', 400),
    jsonb_build_array(pg_temp.item_json(1, '00000000-0000-4000-8000-0000000000b1', '42', 4))),
  (select id from public.orders where number = 'AUR-TEST-0001'),
  'a retry returns the first order');
select is(pg_temp.on_hand('00000000-0000-4000-8000-0000000000b1', '42'), 4,
  'a retry takes no more stock');

-- ----------------------------------------------------- all or nothing
select throws_ok($$select public.place_order(
  pg_temp.order_json('00000000-0000-4000-8000-0000000000c2', 'AUR-TEST-0003', 300),
  jsonb_build_array(
    pg_temp.item_json(1, '00000000-0000-4000-8000-0000000000b1', '43', 1),
    pg_temp.item_json(2, '00000000-0000-4000-8000-0000000000b1', '42', 9)))$$,
  'PT409', 'insufficient_stock', 'refuses more than there is');
select is(pg_temp.on_hand('00000000-0000-4000-8000-0000000000b1', '43'), 1,
  'a refused order keeps the stock of its other lines');
select is((select count(*)::int from public.orders where number = 'AUR-TEST-0003'), 0,
  'a refused order is not saved');
select throws_ok($$select public.place_order(
  pg_temp.order_json('00000000-0000-4000-8000-0000000000c3', 'AUR-TEST-0004', 100),
  jsonb_build_array(pg_temp.item_json(1, '00000000-0000-4000-8000-0000000000ff', '42', 1)))$$,
  'PT409', 'product_unavailable', 'refuses a product that no longer exists');

-- ------------------------------------------------------ untracked products
select lives_ok($$select public.place_order(
  pg_temp.order_json('00000000-0000-4000-8000-0000000000c4', 'AUR-TEST-0005', 100),
  jsonb_build_array(pg_temp.item_json(1, '00000000-0000-4000-8000-0000000000b2', 'M', 50)))$$,
  'an untracked product is always available');
select is(
  (select i.cost_usd from public.order_items i join public.orders o on o.id = i.order_id
    where o.number = 'AUR-TEST-0005'), null, 'and has no known cost');

-- --------------------------------------------------- status and cancelling
select lives_ok($$select public.transition_order(
  (select id from public.orders where number = 'AUR-TEST-0001'),
  'new', 'packed', '', 'admin@example.com')$$, 'packs the order');
select throws_ok($$select public.transition_order(
  (select id from public.orders where number = 'AUR-TEST-0001'),
  'new', 'packed', '', 'admin@example.com')$$, 'PT409', 'order_changed',
  'refuses a change based on an outdated status');
select lives_ok($$select public.transition_order(
  (select id from public.orders where number = 'AUR-TEST-0001'),
  'packed', 'cancelled', 'changed mind', 'admin@example.com')$$, 'cancels the order');
select is(
  (select array_agg(quantity_remaining order by received_at) from public.stock_lots
    where product_id = '00000000-0000-4000-8000-0000000000b1' and size = '42'),
  array[3, 5], 'cancelling returns each unit to its own lot');

-- ------------------------------------------------------------ write-offs
select lives_ok($$select public.write_off_stock('00000000-0000-4000-8000-0000000000b1',
  '42', 4, 'damaged')$$, 'writes stock off');
select is(
  (select array_agg(quantity_remaining order by received_at) from public.stock_lots
    where product_id = '00000000-0000-4000-8000-0000000000b1' and size = '42'),
  array[0, 4], 'a write-off is first in, first out too');
select is(
  (select sum(quantity)::int from public.stock_movements
    where product_id = '00000000-0000-4000-8000-0000000000b1' and size = '42'),
  pg_temp.on_hand('00000000-0000-4000-8000-0000000000b1', '42'),
  'the ledger always equals the stock on hand');

-- ------------------------------------------------------- deleted products
delete from public.products where id = '00000000-0000-4000-8000-0000000000b2';
select is(
  (select i.title from public.order_items i join public.orders o on o.id = i.order_id
    where o.number = 'AUR-TEST-0005' and i.product_id is null),
  'Test', 'an order stays readable after its product is deleted');

-- --------------------------------------------------------------- access
set local role anon;
select throws_ok('select * from public.orders', '42501', null, 'visitors cannot read orders');
select throws_ok('select * from public.stock_levels', '42501', null, 'visitors cannot read stock');
select throws_ok($$select public.place_order('{}', '[]')$$, '42501', null,
  'visitors cannot call place_order directly');
set local role authenticated;
select throws_ok('select * from public.order_items', '42501', null,
  'a signed-in user without the API cannot read order items');
reset role;

select * from finish();
rollback;
