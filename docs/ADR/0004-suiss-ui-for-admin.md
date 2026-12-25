# ADR-0004 — suiss/ui (Base UI) for the admin panel

- **Status:** Accepted (2026-12-24)
- **Deciders:** ChamathDilshanC

## Context

The maintainer asked for the suiss/ui Dialog
(<https://suiss.app/ui/docs/components/dialog>) in a Next.js + Tailwind stack. suiss/ui
is a shadcn-style registry (`@esuiss` namespace): components are copied into the
project as source, built on **Base UI** (`@base-ui/react`) with Phosphor icons.

## Decision

- Initialise the admin with the shadcn CLI (`--base base`) and install components from
  the `@esuiss` registry (`pnpm dlx shadcn@latest add @esuiss/<name>`), starting with
  `dialog`, `button`, `input`, `label`, `textarea`, `switch`, `card`, `badge`, `table`
  and toast/notification components as available.
- Components land in `src/components/ui/` and are treated as **vendored**: modified only
  deliberately, without AUREN author headers (they are not ours).
- Theme variables are mapped to the AUREN palette ([DESIGN_SYSTEM §3.2](../DESIGN_SYSTEM.md#32-colour-admin)).

## Alternatives considered

| Option | Why not |
|---|---|
| Plain shadcn/ui (Radix) | Works, but the maintainer chose suiss/ui |
| Hand-written components | Re-implements accessible primitives (focus trap, dismissal) for no gain |

## Consequences

- Accessible dialogs, focus management and dismissal behaviour from Base UI.
- Registry updates are pulled manually (re-run `add` and review the diff).
- Base UI uses a `render` prop instead of Radix `asChild` — documented in the admin README.

## Implementation status

**Implemented · Verified** (2026-12-25) in `auren-admin`.
