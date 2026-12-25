# ADR-0003 — Imperative lookbook engine inside a React shell

- **Status:** Accepted (2026-12-24)
- **Deciders:** ChamathDilshanC

## Context

The lookbook specification is choreography-heavy: per-character staggered rolls,
coincident clip-path wipes, WAAPI arcs, rAF parallax with lerp, counting prices,
pointer-driven drag and lens, and timing-sensitive sequencing (for example hotspots
entering at `D − 380 ms`). Driving this through React state would cause re-renders on
every frame and make the exact timings hard to guarantee.

## Decision

- `Lookbook.tsx` (client component) renders the static chrome and empty containers once,
  then mounts a typed **imperative engine** (`src/lib/lookbook/engine.ts`) on a root
  element, and destroys it on unmount.
- The engine is split into feature modules (wordmark, hotspots, transition, panels,
  cursor, lens, intro, currency) sharing one context object; all timings and easings live
  in `constants.ts`.
- Pure logic (figure layout, money formatting/conversion, bag state, search filtering,
  tag placement, crop geometry) lives in side-effect-free modules with unit tests.
- Styles live in `components/lookbook/lookbook.css` (plain CSS within Tailwind v4's
  layers) because the specification fixes exact values; Tailwind tokens (`@theme`)
  expose the same palette, fonts and easings to the rest of the app.

## Alternatives considered

| Option | Why not |
|---|---|
| Pure React state + Framer Motion | Re-render pressure per frame; library abstractions fight per-letter masks and clip-path seams |
| A single vanilla HTML file | Matches the original brief but cannot consume admin-managed data or share the Next.js build |
| Canvas/WebGL renderer | Overkill; loses accessible DOM controls |

## Consequences

- Exact control of timing; animations run on the compositor (transforms, clip-path).
- The engine must clean up listeners, rAF loops and animations on destroy (React Strict
  Mode mounts twice in development).
- Less idiomatic React; mitigated by strong typing, module boundaries and tests on pure logic.

## Implementation status

**Implemented · Verified** (2026-12-25) in `auren-storefront`.
