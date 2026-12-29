# AUREN — Quality Gates

Required checks before any merge. Results are always reported as **Passed / Failed /
Not applicable / Not run / Blocked** — never assumed. Policy: [AGENTS.md §16](../AGENTS.md#16-testing-and-quality-gates).

## 1. Gate matrix

| Gate | API (`services/api`) | Storefront (`apps/storefront`) | Admin (`apps/admin`) | Parent |
|---|---|---|---|---|
| Format | `uv run ruff format --check .` | via ESLint rules | via ESLint rules | `git diff --check` |
| Lint | `uv run ruff check .` | `pnpm lint` | `pnpm lint` | — |
| Type check | `uv run mypy` | `pnpm typecheck` | `pnpm typecheck` | — |
| Unit/integration tests | `uv run pytest` | `pnpm test` (Vitest) | `pnpm test` (Vitest) | — |
| Build | n/a (interpreted) | `pnpm build` | `pnpm build` | — |
| Docs links | — | — | — | `node scripts/check-docs.mjs` |
| Migrations | — | — | — | `supabase db reset` on a local stack (when Docker is available) |
| Database tests | — | — | — | `supabase test db` on a local stack: pgTAP tests in `supabase/tests/` (when Docker is available; not in CI) |
| Visual check | — | Browser at desktop, ~900, ~390 px | Browser at desktop, ~900, ~390 px | — |

Status of the tooling: **Implemented · Verified**. The code gates and the docs link check run
in CI for their repository and passed on each module's first merged pull request (2026-12-25).
The migration, database and visual checks are run by hand. Each module README lists its
commands.

## 2. CI

| Repository | Workflow | Runs |
|---|---|---|
| `auren` | `.github/workflows/docs.yml` | docs link check on every PR and push to `main` |
| `auren-api` | `.github/workflows/ci.yml` | ruff, ruff format, mypy, pytest |
| `auren-storefront` | `.github/workflows/ci.yml` | install (frozen lockfile), lint, typecheck, test, build |
| `auren-admin` | `.github/workflows/ci.yml` | install (frozen lockfile), lint, typecheck, test, build |

Workflow rules: `permissions: contents: read`; `concurrency` cancels superseded runs on
the same ref; no secrets or environment values are used (the storefront builds from its
bundled seed, and the admin reads its public variables only at runtime); actions are
pinned to major versions — pinning to commit SHAs is **Proposed** hardening. GitGuardian's
GitHub app also scans every pull request for secrets.

## 3. Thresholds

- Zero lint errors, zero type errors, zero failing tests, successful build.
- Coverage: no numeric threshold yet (no baseline). Critical logic must be tested:
  API auth/role checks, validation, catalog filtering, reorder; storefront layout math,
  money conversion/formatting, bag totals and shipping rule, search filtering, tag placement;
  FIFO consumption and cost, order pricing and refusals, idempotent retries, restocking on
  cancellation, drop windows and limits.
- Performance budgets are **Proposed** (PRD NFR-006) and not enforced until measured.

## 4. Security checks

| Check | How | Status |
|---|---|---|
| Secret hygiene | Review `git diff --cached`; `.env*` ignored except `.env.example` | Manual, every commit |
| Python static security | `ruff` rule set `S` (bandit rules) | With API |
| Dependency audit | `pnpm audit --prod`, `uv pip list --outdated` reviewed when deps change | Manual |
| Auth regression | pytest cases for 401/403/expired/wrong-audience tokens | With API |

Gitleaks, CodeQL and OSV-Scanner are **Proposed**, not installed.

## 5. Manual verification checklist (UI changes)

- [ ] Intro plays; look 01 reveals; hotspots enter.
- [ ] Transition via arrows, keys, dots, wheel, drag, index — single seam, no opacity fade.
- [ ] Hover tag → chips; chip adds; tag opens quick view; tag flips near edges.
- [ ] Quick view: no-size shake, add with size, accordion.
- [ ] Bag: qty ± , remove, shipping rule, checkout toast; persists after reload.
- [ ] Stock: sold-out size disabled, "Only n left", "+" stops at the limit; an order for more
      than is left is refused with a fix, and goes through after it.
- [ ] Drop: countdown on the look, tag and quick view; locked before the start, open after it.
- [ ] Order: appears in the admin; pack, ship, deliver; cancel returns the units.
- [ ] Charts: tooltip, table view, empty and loading states.
- [ ] Search "boot" → 3 results; result opens look + quick view.
- [ ] Currency switch counts prices; JPY has no decimals.
- [ ] Fullscreen toggle; lens hold; custom cursor labels; `?rec`.
- [ ] Phone width (~390 px) layout per DESIGN_SYSTEM §3.7.
- [ ] Reduced motion: state changes without long animations.
- [ ] Admin: sign-in, create/edit/delete look and product, place hotspot, upload image,
      currencies, settings — and the storefront reflects changes.
