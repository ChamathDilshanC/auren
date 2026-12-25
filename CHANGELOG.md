# Changelog

All notable changes to the AUREN platform are recorded here. Categories: Added, Changed,
Fixed, Improved, Security, Deprecated, Removed. No versions have been released yet.

## [Unreleased]

### Added

- Engineering governance: canonical `AGENTS.md` (governance v3.2) and `CLAUDE.md`.
- Documentation suite: PRD, architecture, design system, coding standards, quality gates,
  ADR-0001 to ADR-0004, contribution guide and maintainer roster.
- Markdown relative-link checker (`scripts/check-docs.mjs`) and its CI workflow.
- Platform MVP, integrated as submodules at their merged `main` commits:
  - `services/api` (auren-api): FastAPI catalog and admin API with Supabase JWT and
    role verification, image uploads, and memory and Supabase backends.
  - `apps/storefront` (auren-storefront): the interactive lookbook storefront.
  - `apps/admin` (auren-admin): the admin panel for looks, products, hotspots,
    currencies and settings.
- Supabase project: local configuration (ports 554xx, sign-up disabled), the catalog
  schema migration with RLS and the `look-images` bucket, and the generated seed.
- `scripts/create-admin-user.mjs` to create or promote an admin user.
- Documentation: API specification, database schema, and deployment and local runbook.

### Changed

- Requirement and architecture statuses now reflect the implemented and verified platform.
- The admin's Supabase key variable is `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` (was
  documented as `…_ANON_KEY`).
- The API dev command is `uvicorn app.main:create_app --factory`.
- The admin needs Node.js ≥ 22 (`@supabase/supabase-js`).
- Admin muted text is `#6f6f6f` for WCAG AA contrast; `!important` is allowed in the
  reduced-motion override.
