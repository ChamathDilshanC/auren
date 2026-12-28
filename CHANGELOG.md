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
- Production hosting on Vercel (region `bom1`) and Supabase Cloud (`ap-south-1`) under
  `auren.chamathdilshan.com`, `admin.auren.chamathdilshan.com` and
  `api.auren.chamathdilshan.com` (ADR-0005). The production runbook is in
  `docs/DEPLOYMENT.md`.
- API: Vercel entry point (`app/asgi.py`, `[tool.vercel] entrypoint`).
- API: a public documentation page at `/`, styled like a modern docs site, with search,
  copyable examples and live "Send request" buttons. It covers the public contract only.

### Security

- API: every response refuses framing (`X-Frame-Options: DENY`,
  `frame-ancestors 'none'`). The documentation page runs under a hash-based CSP with
  `default-src 'none'`.
- API: with `APP_ENV=production`, `CORS_ORIGINS` must list explicit `https://` origins;
  `*` and `http://` entries stop startup.
- Storefront and admin: security headers on every route (`nosniff`, a strict referrer
  policy, `Permissions-Policy`, `Cross-Origin-Opener-Policy`). Production builds add a
  Content-Security-Policy and `X-Frame-Options: DENY`. The admin's `connect-src` allows
  only itself, the API and Supabase, and the admin also sends
  `X-Robots-Tag: noindex, nofollow`.
- Production CORS, the admin CSP and the Supabase Auth redirect allowlist are limited to
  the custom domains.

### Changed

- Requirement and architecture statuses now reflect the implemented and verified platform.
- The admin's Supabase key variable is `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` (was
  documented as `…_ANON_KEY`).
- The API dev command is `uvicorn app.main:create_app --factory`.
- The admin needs Node.js ≥ 22 (`@supabase/supabase-js`).
- Admin muted text is `#6f6f6f` for WCAG AA contrast; `!important` is allowed in the
  reduced-motion override.
