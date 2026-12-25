# AUREN — Coding Standards

Policy-level rules (headers, authorship, comments, clean-code principles) are canonical
in [AGENTS.md §10–§13](../AGENTS.md#10-source-documentation-standards-mandatory). This
document adds the stack-specific detail, so the two don't drift.

## 1. TypeScript and React (storefront, admin)

- `strict: true`; no `any` (use `unknown` and narrow); no non-null `!` unless an
  invariant is documented next to it.
- Server components by default; add `"use client"` only for interactivity. The header
  comment goes **after** the directive.
- Props interfaces named `<Component>Props`; components in `PascalCase.tsx`, everything
  else `kebab-case.ts`.
- Data types for the catalog mirror the API's `snake_case` JSON; keep them in one
  `types.ts` per app and never redefine a shape inline.
- Side effects live in `useEffect` (or the lookbook engine) and always return a cleanup.
  React Strict Mode mounts effects twice in development — cleanup must be complete.
- No `console.log` in committed code; use `console.error` only for genuine server-side
  failures (e.g. catalog fetch fallback) with a short, secret-free message.
- Imports: framework → third-party → `@/` aliases → relative; no deep relative chains
  (`../../../`) — use the `@/` alias.

```tsx
"use client";
/**
 * @file PriceInput.tsx
 * @description Numeric USD price field that normalises input to two decimals.
 * @author ChamathDilshanC
 * @created 2026-12-24
 * @lastModified 2026-12-24
 * @module admin/components
 */

interface PriceInputProps {
  /** Current value in USD. */
  value: number;
  /** Called with the normalised value (≥ 0, 2 decimals) on blur. */
  onChange: (value: number) => void;
}
```

### 1.1 Lookbook engine specifics

- All durations, delays, easings and geometry constants come from
  `src/lib/lookbook/constants.ts`; a magic number in a module needs a comment citing the spec.
- Animate with WAAPI (`element.animate`) or CSS transitions on `transform` and
  `clip-path`; never animate layout properties (`top/left/width/height`) per frame,
  except the bag-row collapse (one-off, documented).
- Every listener, `requestAnimationFrame` loop, timer and `Animation` created by the
  engine is tracked and released in `destroy()`.
- Respect `prefers-reduced-motion` through the shared `motion` helper, not ad-hoc checks.

## 2. Python (API)

- Python ≥ 3.12, full type hints, `mypy --strict` clean.
- `ruff` handles lint **and** formatting (line length 100). Rule sets: `E, F, W, I, B, UP, N, S, ASYNC, RUF`.
- FastAPI routes are thin `async def` functions; dependencies (`Depends`) provide the
  service and the authenticated admin. Business rules live in `services/`, persistence in
  `repositories/`.
- Pydantic v2 models: `model_config = ConfigDict(extra="forbid")` on request bodies so
  unknown fields are rejected; responses use explicit models.
- Raise `AppError` subclasses (`NotFoundError`, `ConflictError`, …) from services; the
  app maps them to the error envelope. Never return raw upstream error bodies.
- Google-style docstrings on public functions and classes.

```python
async def get_look(self, look_id: UUID) -> Look:
    """Return one look with its products.

    Args:
        look_id: Identifier of the look.

    Returns:
        The look, including unpublished products (admin view).

    Raises:
        NotFoundError: If no look has this identifier.
    """
```

## 3. SQL (Supabase migrations)

- One concern per migration; file header per [AGENTS.md §10.1](../AGENTS.md#101-file-headers).
- Lowercase keywords are acceptable; identifiers `snake_case`; tables plural.
- Every table: primary key, `created_at`/`updated_at timestamptz not null default now()`,
  explicit `check` constraints for ranges, RLS enabled, policies named
  `"<table>: <who> can <what>"`.
- Functions set `search_path = ''` and schema-qualify references.

## 4. CSS

- Tailwind v4 utilities for the admin and general storefront markup.
- The lookbook stylesheet is plain CSS using the design tokens as custom properties;
  class names are short, BEM-ish (`.hs-tag`, `.qv-media`), scoped under `.lb`.
- No `!important`, with two documented exceptions: the storefront's cursor override for
  fine pointers (`cursor: none`), and the `prefers-reduced-motion: reduce` blocks in both
  apps' `globals.css`, which must beat component-level animation and transition timings.

## 5. Naming quick reference

| Kind | Example |
|---|---|
| Boolean | `isPublished`, `hasSizeM`, `is_active` |
| Function | `computeFigureLayout`, `formatMoney`, `verify_access_token` |
| Constant | `SLIDE_DURATION_MS`, `MAX_UPLOAD_BYTES` |
| Env var | `SUPABASE_SERVICE_ROLE_KEY`, `NEXT_PUBLIC_API_URL` |
| Branch | `feat/admin-hotspot-editor` |
| Test | `test_admin_routes_reject_missing_token`, `it("flips a tag that overflows the left edge")` |
