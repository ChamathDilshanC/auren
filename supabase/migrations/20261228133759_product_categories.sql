-- File: 20261228133759_product_categories.sql
-- Description: Gives every product a category. The category decides which sizes the API and
--   the admin offer (letters for garments, EU sizes for footwear, "One size" for accessories).
--   Existing products are categorised from their titles, and footwear that still carries
--   letter sizes moves to EU 40-45.
-- Author: ChamathDilshanC
-- Created: 2026-12-28
-- Last Modified: 2026-12-28
--
-- Impact: adds one column with a constant default (a catalog-only change) and rewrites the
-- few product rows once. Older API versions ignore the column, so it is safe to apply before
-- the code that uses it deploys.
-- Rollback (manual): alter table public.products drop column category. The sizes of
-- re-sized footwear are not restored; set them again in the admin.

-- EU 36-47 is twelve sizes; the old limit was eight.
alter table public.products drop constraint products_sizes_check;
alter table public.products
  add constraint products_sizes_check check (cardinality(sizes) between 1 and 16),
  add column category text not null default 'tops'
    constraint products_category_check
    check (category in ('outerwear', 'tops', 'dresses', 'bottoms', 'footwear', 'accessories'));

comment on column public.products.category is
  'Decides which sizes the product may use; see services/api/app/services/sizing.py.';

update public.products
   set category = case
     when title ~* '\m(boots?|shoes?|sneakers?|trainers?|runners?|loafers?|sandals?|heels?|clogs?|mules?)\M'
       then 'footwear'
     when title ~* '\m(dress|dresses|gown|jumpsuits?|overalls?|playsuits?)\M' then 'dresses'
     when title ~* '\m(trousers?|pants?|jeans?|shorts|skirts?|cargos?|joggers?|leggings?|chinos?)\M'
       then 'bottoms'
     when title ~* '\m(coats?|jackets?|trench|parkas?|capes?|blazers?|bombers?|anoraks?|ponchos?|gilets?|windbreakers?)\M'
       then 'outerwear'
     when title ~* '\m(bags?|backpacks?|belts?|caps?|hats?|beanies?|gloves?|scarf|scarves|sunglasses|wallets?|socks?)\M'
       then 'accessories'
     else 'tops'
   end;

-- Footwear sold as S-XL told shoppers nothing about fit.
update public.products
   set sizes = array['40', '41', '42', '43', '44', '45']
 where category = 'footwear'
   and not exists (select 1 from unnest(sizes) as s (label) where s.label ~ '^[0-9]{2}$');
