# AUREN

**An interactive techwear lookbook store with a full admin panel.**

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
├── docs/                      PRD, architecture, API spec, database schema, deployment,
│                              design system, standards, ADRs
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

Start at [docs/README.md](docs/README.md). Key documents: [PRD](docs/PRD.md) ·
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
