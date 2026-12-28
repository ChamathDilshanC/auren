-- File: 20261228062412_lkr_default_currency_live_rates.sql
-- Description: Adds Sri Lankan rupees (LKR) as a display currency and makes it the store's
--   default, and adds the switch for live exchange rates. store_settings gains
--   default_currency (a foreign key to currencies) and live_exchange_rates.
-- Author: ChamathDilshanC
-- Created: 2026-12-28
-- Last Modified: 2026-12-28
--
-- Impact: adds one currency row and two columns to the single store_settings row. Adding a
-- column with a constant default is a catalog-only change; the foreign key is validated
-- against that one row, so the locks are held only for a moment. Existing readers are
-- unaffected: the API reads settings with select=* and gives both columns defaults.
-- Rollback (manual): alter table public.store_settings drop column live_exchange_rates,
-- drop column default_currency; then delete the LKR row if nothing else uses it.

-- LKR first in the menu. Its stored rate is the fallback when the live feed is unavailable.
insert into public.currencies (code, symbol, rate, decimals, sort_order, is_active)
values ('LKR', 'Rs', 333, 2, 0, true)
on conflict (code) do nothing;

-- The API also requires the default to be active (it cannot be deactivated while it is the
-- default); a plain foreign key cannot express that, so the API enforces it.
alter table public.store_settings
  add column default_currency text not null default 'USD'
    references public.currencies (code),
  add column live_exchange_rates boolean not null default true;

comment on column public.store_settings.default_currency is
  'Currency a first-time storefront visitor sees. The API keeps it an active currency.';
comment on column public.store_settings.live_exchange_rates is
  'When true the API converts the public catalog with daily market rates; currencies.rate is the fallback.';

update public.store_settings set default_currency = 'LKR' where id;
