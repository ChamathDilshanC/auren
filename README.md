<div align="center">

# AUREN

**An interactive techwear lookbook store with a full admin panel.**

[![Latest release](https://img.shields.io/github/v/release/ChamathDilshanC/auren?label=release&color=0d0d0d)](https://github.com/ChamathDilshanC/auren/releases/latest)

[Visit the store](https://auren.chamathdilshan.com) · [Feature tour](docs/FEATURES.md) · [Architecture](docs/ARCHITECTURE.md) · [Run it locally](#getting-started)

</div>

https://github.com/user-attachments/assets/5318a03b-e8a7-4383-b9f0-c5d597044459

<p align="center"><sub>The whole project in 2 minutes 19 seconds. The player starts muted; turn the sound on for the music.</sub></p>

Each slide of the AUREN storefront is one invented collaboration "look": a cut-out model
on a seamless studio floor, a giant pale wordmark behind them and frosted, shoppable
hotspot tags on every garment. Visitors browse with a masked wipe transition, pick sizes
from hover tags, open quick views, build a bag, search the archive and switch currencies.
Prices show in Sri Lankan rupees (LKR) by default, converted at the day's live exchange
rate. The bag leads to a white checkout page with delivery, payment and a printed receipt.
Store operators manage everything the storefront shows from the admin panel, along with
orders, first-in-first-out stock and timed drops.

> **Status:** platform MVP implemented and verified (2026-12-25) and deployed on Vercel
> and Supabase Cloud (2026-12-28, [ADR-0005](docs/ADR/0005-vercel-and-supabase-hosting.md)).
> Orders are saved and take stock, but payments run in **test mode**: the checkout accepts
> test cards only, plus cash on delivery and store pickup, and no money is taken. Koko, Payzy
> and Mintpay are shown as "under development" (see the
> [PRD roadmap](docs/PRD.md#20-phased-roadmap)).

| Live | URL |
|---|---|
| Storefront | <https://auren.chamathdilshan.com> |
| Admin panel (operators only) | <https://admin.auren.chamathdilshan.com> |
| API and its documentation | <https://api.auren.chamathdilshan.com> |

## What it does

A picture and a line for each highlight. The [feature tour](docs/FEATURES.md) covers all of them
and explains what happens at every step.

### For shoppers

<table>
<tr>
<td width="50%" valign="top">

![Two looks on screen at once, in the middle of a change](docs/media/features/browse.webp)

**[Browse look by look](docs/FEATURES.md#browse)**<br>
The store opens on a full-screen look, not a grid. Drag, scroll or use the arrow keys, and the
next look is uncovered like a curtain.

</td>
<td width="50%" valign="top">

![A tag on a pair of jeans opened to show its sizes](docs/media/features/tags.webp)

**[Shop from the tag](docs/FEATURES.md#shop-from-the-tag)**<br>
Point at a garment's tag and its sizes unfold. Click one and the piece flies into the bag.

</td>
</tr>
<tr>
<td width="50%" valign="top">

![The quick view of a denim shirt with colours, sizes and an add button](docs/media/features/quick-view.webp)

**[Quick view](docs/FEATURES.md#quick-view)**<br>
Click the tag for a close-up, the description, colours and sizes, without leaving the look.

</td>
<td width="50%" valign="top">

![EU shoe sizes beside a UK, US and foot-length table](docs/media/features/sizes.webp)

**[Shoe sizes](docs/FEATURES.md#shoe-sizes)**<br>
EU sizes with the matching UK and US size and foot length. Shoes never get a guessed size.

</td>
</tr>
<tr>
<td width="50%" valign="top">

![The same jeans priced in rupees, dollars, euros and yen](docs/media/features/currencies.webp)

**[Currencies](docs/FEATURES.md#currencies)**<br>
Rupees by default, with dollars, euros, pounds and yen at the day's exchange rate. Every price
counts to its new value.

</td>
<td width="50%" valign="top">

![A look whose tags count down to the opening of a drop](docs/media/features/drop.webp)

**[Timed drops](docs/FEATURES.md#timed-drops)**<br>
A countdown shows until the release opens. Buying then unlocks by itself, with a limit per
order.

</td>
</tr>
<tr>
<td width="50%" valign="top">

![The one-screen checkout](docs/media/features/checkout.webp)

**[One-screen checkout](docs/FEATURES.md#checkout)**<br>
Contact, delivery, payment and total on one page. Cards run in test mode, so no money is taken.

</td>
<td width="50%" valign="top">

![Three phones showing the store](docs/media/features/phones.webp)

**[Made for phones](docs/FEATURES.md#phones)**<br>
The same store on a small screen: swipe the looks, tap a garment, add it to the bag.

</td>
</tr>
</table>

Also in the store: [the look](docs/FEATURES.md#the-look), [an index of every look](docs/FEATURES.md#index),
[search](docs/FEATURES.md#search), [a zoom lens](docs/FEATURES.md#zoom), [the bag](docs/FEATURES.md#bag)
and [a printed receipt](docs/FEATURES.md#receipt).

### For the store team

<table>
<tr>
<td width="50%" valign="top">

![The dashboard with revenue, orders and a chart of revenue per day](docs/media/features/admin-dashboard.webp)

**[Dashboard](docs/FEATURES.md#dashboard)**<br>
Thirty days of revenue, the orders to pack and the sizes running out, on the first page.

</td>
<td width="50%" valign="top">

![The look editor with a tag placed on a photo](docs/media/features/admin-look-editor.webp)

**[Look editor](docs/FEATURES.md#look-editor)**<br>
Click the photo to place a garment's tag. The store shows it in exactly that spot.

</td>
</tr>
<tr>
<td width="50%" valign="top">

![The list of orders with their status](docs/media/features/admin-order-list.webp)

**[Orders](docs/FEATURES.md#order-list)**<br>
Search and filter every order, then move it from new to packed, shipped and delivered.

</td>
<td width="50%" valign="top">

![The stock queue of one product, oldest delivery first](docs/media/features/admin-fifo.webp)

**[Stock, first in first out](docs/FEATURES.md#first-in-first-out)**<br>
Every sale takes the oldest units first, so the cost and profit of each order are exact.

</td>
</tr>
</table>

Also in the admin: [sales figures](docs/FEATURES.md#sales), [a page for each order](docs/FEATURES.md#one-order),
[stock levels](docs/FEATURES.md#stock), [drops](docs/FEATURES.md#drops) and
[a display currency](docs/FEATURES.md#display-currency).

<sub>Filmed on the live store and admin on 29 December 2026. Shoppers, orders and figures marked "Sample data" are invented.</sub>

## Architecture at a glance

| Module | Path | Repository | Stack | Status |
|---|---|---|---|---|
| Storefront | `apps/storefront` | `auren-storefront` | Next.js · Tailwind CSS v4 · TypeScript | Implemented · Verified |
| Admin panel | `apps/admin` | `auren-admin` | Next.js · Tailwind CSS v4 · suiss/ui (Base UI) · Supabase Auth | Implemented · Verified |
| API | `services/api` | `auren-api` | FastAPI · Pydantic v2 · httpx · PyJWT | Implemented · Verified |
| Database | `supabase/` | this repo | Supabase Postgres · Auth · Storage | Implemented · Verified |

The storefront reads one public catalog endpoint and places orders through another; the admin authenticates with Supabase
and writes only through the API, which alone holds the service-role key. Browsers may
reach the API only from the storefront and admin domains, and every app sends a
Content-Security-Policy and refuses framing. The API applies the day's exchange rates from
a free, keyless public feed and falls back to the rates stored in the admin
([ADR-0006](docs/ADR/0006-live-exchange-rates.md)). Details:
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Repository structure

```text
auren/
├── AGENTS.md · CLAUDE.md      engineering governance (canonical) + Claude Code entry point
├── CONTRIBUTING.md · CONTRIBUTORS.md · CHANGELOG.md
├── docs/                      feature tour and its pictures, PRD, architecture, API spec,
│                              database schema, deployment, design system, standards, ADRs
├── scripts/
│   ├── check-docs.mjs         relative-link checker for Markdown
│   └── create-admin-user.mjs  creates or promotes a Supabase admin user
├── supabase/                  Supabase CLI project: config (ports 554xx), migrations, seed, tests
├── apps/storefront/           submodule → auren-storefront (lookbook, port 3000)
├── apps/admin/                submodule → auren-admin (admin panel, port 3001)
└── services/api/              submodule → auren-api (FastAPI, port 8000)
```

## Prerequisites

Git ≥ 2.40, Node.js ≥ 22 (the admin needs it; the storefront runs on ≥ 20) with pnpm ≥ 10,
Python ≥ 3.12 with uv, and the Supabase CLI with Docker for the local database. Full list:
[CONTRIBUTING.md](CONTRIBUTING.md#1-prerequisites).

## Getting started

```bash
git clone --recurse-submodules https://github.com/ChamathDilshanC/auren.git
cd auren
supabase start                # local database, auth and storage (applies migrations + seed)
```

Then start the API (`services/api`), create an admin user, and run the admin
(`apps/admin`) and the storefront (`apps/storefront`). The step-by-step runbook, with the
environment variables for each module, is in [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md).
For a quick look without a database, the API's `DATA_BACKEND=memory` serves the seed
catalog, and the storefront alone renders its bundled seed.

| Module | Run | Checks |
|---|---|---|
| API | `uv run uvicorn app.main:create_app --factory --reload --port 8000` | `uv run ruff check . && uv run ruff format --check . && uv run mypy && uv run pytest` |
| Storefront | `pnpm dev` (http://localhost:3000) | `pnpm lint && pnpm typecheck && pnpm test && pnpm build` |
| Admin | `pnpm dev` (http://localhost:3001) | `pnpm lint && pnpm typecheck && pnpm test && pnpm build` |
| Parent | — | `node scripts/check-docs.mjs`; `supabase test db` after a schema change |

## Documentation

Start at [docs/README.md](docs/README.md). Key documents: [Feature tour](docs/FEATURES.md) ·
[PRD](docs/PRD.md) ·
[Architecture](docs/ARCHITECTURE.md) · [API spec](docs/API_SPEC.md) ·
[Database schema](docs/DATABASE_SCHEMA.md) · [Deployment](docs/DEPLOYMENT.md) ·
[Design system](docs/DESIGN_SYSTEM.md) · [Coding standards](docs/CODING_STANDARDS.md) ·
[Quality gates](docs/QUALITY_GATES.md). Each module also has its own README.

## Contributing

Every change goes through a dedicated branch, quality gates, a pull request and a merge
commit; branches are never deleted. See [CONTRIBUTING.md](CONTRIBUTING.md) and
[AGENTS.md](AGENTS.md).

## License

No license has been chosen yet. All rights reserved by the maintainer until one is added.
