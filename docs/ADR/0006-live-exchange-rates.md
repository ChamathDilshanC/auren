# ADR-0006 — Live exchange rates from a free, keyless daily feed

- **Status:** Accepted (2026-12-28)
- **Deciders:** ChamathDilshanC

## Context

The store's prices are kept in USD. Until now every display currency used a rate typed
in the admin. The maintainer asked for Sri Lankan rupees (LKR) as the default currency,
with prices converted at a real market rate. The requirements were:

- free, with good performance;
- LKR coverage;
- no API key, so no new secret on Vercel;
- no request from shoppers' browsers to a third party: the storefront CSP allows
  `connect-src 'self'` only.

## Decision

- **Provider:** the [fawazahmed0 exchange-api](https://github.com/fawazahmed0/exchange-api)
  (`@fawazahmed0/currency-api`, CC0 data). It covers more than 280 currencies, LKR
  included, with USD as the base. It needs no key and has no rate limit.
- **Hosts:** jsDelivr is the primary host and the Cloudflare Pages mirror is the fallback.
  Both URLs are fixed in code (`services/api/app/services/fx_rates.py`), so configuration
  cannot point the API at another host.
- **Where:** the **API** applies the rates to `GET /v1/catalog` when the store setting
  `live_exchange_rates` is on. The storefront and admin never call the feed, so the browser
  CSPs stay unchanged.
- **Caching and failure:**
  - one snapshot is cached in process for `FX_RATES_TTL_SECONDS` (default 1 h), with a
    2.5 s timeout per fetch;
  - after a failure the API serves the last good snapshot, or the stored rates, and retries
    after 5 minutes;
  - the response says which rates were used (`exchange_rates.source`, `as_of`).
- **Stored rates stay authoritative for the fallback.** Live rates are never written to
  the database, and the admin endpoints always return the stored rates.
- **Default currency:** `store_settings.default_currency` must be an active currency. The
  API enforces this.

## Alternatives considered

| Option | Why not |
|---|---|
| Frankfurter (ECB rates) | Free and keyless, but has no LKR |
| open.er-api.com (ExchangeRate-API open access) | Covers LKR, but asks for attribution and limits request rates; the hosted CDN files above are simpler to fall back between |
| Keyed providers (exchangerate.host, Open Exchange Rates, Fixer) | Need an API key (a new secret) and have small free quotas |
| Fetching rates in the browser | Breaks the storefront CSP, leaks shopper IPs to a third party and slows the first render |
| A scheduled job that writes rates into `currencies.rate` | Needs a scheduler and a writer path outside the API; it would also overwrite the admin's fallback values |

## Consequences

- **Rates are daily, not tick-by-tick.** The UI says "daily rate of <date>". Checkout
  totals are indicative: no real payment is taken.
- **The cache lives in each serverless instance.** A cold instance fetches once, which
  adds up to about one second, then serves from memory. Instances do not share the cache.
- **Free-feed risk.** If both hosts disappear, the API keeps working on the stored rates,
  and admins can still edit those rates.
- **Pre-migration databases** have no `default_currency` / `live_exchange_rates` columns.
  The API then reports USD and live rates on (model defaults) until migration
  `20261228062412_lkr_default_currency_live_rates.sql` is applied.

## Implementation status

**Implemented** in auren-api#4, auren-storefront#3 and auren-admin#3 (2026-12-28).
**Verified** locally: unit tests cover parsing, caching, fallback and back-off, and a live
fetch from the API returned LKR 332.953956 as of 2026-12-27. The migration is not yet
applied in production.
