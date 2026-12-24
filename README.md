# AUREN

**An interactive techwear lookbook store with a full admin panel.**

Each slide of the AUREN storefront is one invented collaboration "look": a cut-out model
on a seamless studio floor, a giant pale wordmark behind them and frosted, shoppable
hotspot tags on every garment. Visitors browse with a masked wipe transition, pick sizes
from hover tags, open quick views, build a bag, search the archive and switch currencies.
Store operators manage everything the storefront shows from the admin panel.

> **Status:** governance bootstrap. The documentation suite and engineering policy are in
> place; the API, storefront and admin are being implemented in their submodule
> repositories (see [PRD roadmap](docs/PRD.md#20-phased-roadmap)).

## Architecture at a glance

| Module | Path | Repository | Stack | Status |
|---|---|---|---|---|
| Storefront | `apps/storefront` | `auren-storefront` | Next.js · Tailwind CSS v4 · TypeScript | Proposed |
| Admin panel | `apps/admin` | `auren-admin` | Next.js · Tailwind CSS v4 · suiss/ui (Base UI) · Supabase Auth | Proposed |
| API | `services/api` | `auren-api` | FastAPI · Pydantic v2 · httpx · PyJWT | Proposed |
| Database | `supabase/` | this repo | Supabase Postgres · Auth · Storage | Proposed |

The storefront reads one public catalog endpoint; the admin authenticates with Supabase
and writes only through the API, which alone holds the service-role key. Details:
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Repository structure

```text
auren/
├── AGENTS.md · CLAUDE.md      engineering governance (canonical) + Claude Code entry point
├── CONTRIBUTING.md · CONTRIBUTORS.md · CHANGELOG.md
├── docs/                      PRD, architecture, design system, standards, ADRs
├── scripts/check-docs.mjs     relative-link checker for Markdown
├── supabase/                  (planned) migrations and seed
├── apps/storefront/           (planned submodule) auren-storefront
├── apps/admin/                (planned submodule) auren-admin
└── services/api/              (planned submodule) auren-api
```

## Prerequisites

Git ≥ 2.40, Node.js ≥ 20 with pnpm ≥ 10, Python ≥ 3.12 with uv, optionally Supabase CLI
and Docker for a local database. Full list: [CONTRIBUTING.md](CONTRIBUTING.md#1-prerequisites).

## Getting started

```bash
git clone --recurse-submodules https://github.com/ChamathDilshanC/auren.git
cd auren
node scripts/check-docs.mjs   # validate documentation links
```

Module run, test and build commands will be documented here and in each module README as
the modules land.

## Documentation

Start at [docs/README.md](docs/README.md). Key documents: [PRD](docs/PRD.md) ·
[Architecture](docs/ARCHITECTURE.md) · [Design system](docs/DESIGN_SYSTEM.md) ·
[Coding standards](docs/CODING_STANDARDS.md) · [Quality gates](docs/QUALITY_GATES.md).

## Contributing

Every change goes through a dedicated branch, quality gates, a pull request and a merge
commit; branches are never deleted. See [CONTRIBUTING.md](CONTRIBUTING.md) and
[AGENTS.md](AGENTS.md).

## License

No license has been chosen yet. All rights reserved by the maintainer until one is added.
