# ADR-0001 — Parent repository with submodules

- **Status:** Accepted (2026-12-24)
- **Deciders:** ChamathDilshanC

## Context

AUREN has three deployable applications in two languages (two Next.js apps and one
FastAPI service) plus shared database assets. The maintainer asked for a "main repo +
submodule" architecture.

## Decision

- `auren` is the **parent repository**. It owns governance (`AGENTS.md`, `CLAUDE.md`),
  the documentation suite, the Supabase project (`supabase/`) and the submodule wiring.
- Each application is its own private GitHub repository, mounted as a submodule:
  `apps/storefront` → `auren-storefront`, `apps/admin` → `auren-admin`,
  `services/api` → `auren-api`.
- Every submodule has its own CI, lockfile, README, `AGENTS.md` and `CLAUDE.md`.
- The parent pins each submodule to a commit on that submodule's `main`.

## Alternatives considered

| Option | Why not |
|---|---|
| Single monorepo with pnpm/uv workspaces | Simpler, but not what the maintainer asked for; couples CI and access control |
| Fully separate repos without a parent | Loses one place for docs, schema and the pinned set of versions that work together |
| Git subtree | History mixing; harder to keep module history independent |

## Consequences

- Positive: independent CI and deploys; clear ownership; each module can be cloned alone.
- Negative: cross-module changes need several PRs and a parent pointer bump;
  contributors must clone with `--recurse-submodules`.
- The merge order and pointer rules are in [AGENTS.md §22](../../AGENTS.md#22-submodule-and-multi-repository-workflow).
- Parent CI cannot check out private submodules with the default token, so it only
  validates parent content (docs links). Module CI runs in each submodule.

## Implementation status

Repositories created 2026-12-24 (private). **Implemented** (2026-12-25): the three
submodules are registered in the parent (`.gitmodules`), each pointing at its first merged
`main` commit.
