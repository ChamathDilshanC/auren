# AUREN — Design System

Two surfaces share one restrained, Helvetica-style visual language:

- **Storefront lookbook** — editorial, motion-led, specified to the pixel.
- **Admin panel** — a calm work tool built from suiss/ui (Base UI) components, themed
  with the same ink/grey palette and blue price accent.

Status labels follow [docs/README.md](README.md#evidence-legend). The tokens and rules
below are **Implemented** in both modules and mirrored in
`apps/storefront/src/app/globals.css` (plus `lookbook.css`) and
`apps/admin/src/app/globals.css`. Items marked **Proposed** are not built.

## 1. Design principles

1. **The look is the interface.** The model fills the stage; chrome is tiny, black and
   pushed to the edges.
2. **Motion explains state.** Every change (slide, price, count, panel) moves with a
   masked roll, wipe or glide — never an opacity cross-fade for slides.
3. **One hover from the bag.** Commerce controls live on the garment itself.
4. **Quiet precision.** Thin weights, tight tracking, hairlines, tabular figures.
5. **Accessible by default.** Keyboard paths, focus rings, reduced-motion alternatives.

## 2. Brand and visual direction

- Store name: **AUREN** (default; editable in admin settings). Logo is the word set in
  Inter Tight 600, 13.5 px, +.02em — no symbol.
- Collaborations are invented (`Asker × KODA`, `Vesper × RUNE`, `Morrow × TEKTON`,
  `Lumen × AISO`, `Nord × HALE`). Never use real brand names or logos.
- Palette: studio greys, near-black ink, a single saturated blue reserved for prices.
- No Brand Book exists (opt-in only, see [AGENTS.md §25](../AGENTS.md#25-brand-book--explicit-opt-in-only)).

## 3. Design tokens

### 3.1 Colour (storefront)

| Token | Value | Role |
|---|---|---|
| `--bg` | `#e4e4e4` | Page/stage base |
| `--ink` | `#0d0d0d` | Text, icons, primary buttons, active states |
| `--mute` | `#8b8b8b` | Secondary text, hint, inactive dots |
| `--line` | `rgba(0,0,0,.12)` | Hairlines, chip borders, progress track |
| `--blue` | `#1747e6` | **All prices**, add-to-bag sweep |
| `--tag` | `rgba(250,250,250,.78)` | Frosted hotspot tags |
| wordmark | `#dadada` (× in `#d2d2d2`) | Background collab wordmark |
| collab mark | `#9a9a9a` | Bottom-right stacked collab |
| drawer | `#f2f2f2` | Quick view and bag drawers |
| search panel | `#efefef` | Search overlay |
| index panel | `#e9e9e9` | Index overlay |
| scrim | `rgba(20,20,20,.18)` | Behind drawers |
| toast | ink pill, green dot `#2fd46b` | Add/checkout feedback |
| error | `#d0312d` | "Select a size" validation |

Stage background: `radial-gradient(120% 90% at 50% 45%, #ececec 0%, #e4e4e4 55%, #d9d9d9 100%)`
plus a grain overlay (`feTurbulence` fractalNoise, baseFrequency .9, 2 octaves, grey at
alpha .18, `opacity .35`, `mix-blend-mode: multiply`). Selection: ink background, grey text.

### 3.2 Colour (admin)

The admin maps the same palette onto suiss/ui's semantic variables
(`--background`, `--foreground`, `--primary`, `--muted`, `--border`, …): background
`#f4f4f4`, foreground/primary ink `#0d0d0d`, muted text `#6f6f6f`, borders
`rgba(0,0,0,.12)`, accent blue `#1747e6` for prices and focus rings, destructive red
`#d0312d` for deletes. The admin's muted text is darker than the storefront's `--mute`
(`#8b8b8b`, 3.1:1 on `#f4f4f4`) because admin secondary text is working copy that must
meet WCAG AA: `#6f6f6f` measures 4.57:1 on the page and 5.02:1 on white cards.
Light theme only (dark theme is **Proposed**, not planned for MVP).

### 3.3 Typography

| Use | Spec |
|---|---|
| Family | **Inter Tight** 200/300/400/500/600 via `next/font/google`, fallback `"Helvetica Neue", Helvetica, Arial, sans-serif`; antialiased; the only typeface |
| Wordmark | 500, `clamp(120px, 21vw, 420px)`, −.065em, line-height .8, fitted to ≤ 94 % vw |
| Counter | 200, `clamp(46px, 5.6vw, 84px)`, −.04em; "/05" 300, `clamp(16px, 1.6vw, 22px)` |
| Search input | 300, `clamp(34px, 5vw, 72px)`, −.04em |
| Loader letters | 500, `clamp(48px, 9vw, 150px)`, −.05em |
| Info titles | 500, `clamp(17px, 1.45vw, 21px)`, line-height 1.18 (16 px on phones) |
| Quick-view name | 500, 24 px, −.025em |
| Nav / body | 13 px; logo 600 13.5 px |
| Tag | name 500 12.5 px; price 12.5 px tabular figures (11 px on phones) |
| Micro labels | 10–11 px uppercase, +.14–.24em tracking (hint, seam label, code line, collab mark, cursor label) |

Prices always use `font-variant-numeric: tabular-nums` so counting animations don't jitter.

### 3.4 Spacing and layout

- Side padding `--pad: clamp(16px, 2.6vw, 38px)`; nav padding `24px var(--pad)`.
- No outer margins: stage and figures are full-bleed; the page never scrolls.
- Counter top `clamp(86px, 11.5vh, 120px)`; info bottom `clamp(26px, 4.2vh, 44px)`,
  width `clamp(210px, 18vw, 270px)`; total row `clamp(26px, 5vh, 54px)` below sub-lines.
- Admin: 4 px base grid, 240 px sidebar, content max-width 1200 px.

### 3.5 Radii and elevation

| Element | Radius | Shadow |
|---|---|---|
| Hotspot tag | 3 px | `0 10px 30px -12px rgba(0,0,0,.35)` (deeper on open) |
| Currency menu | 3 px | frosted `rgba(250,250,250,.86)` + `blur(14px)` |
| Round buttons (arrows, close, qty, icon) | 50 % | none; hover tint |
| Lens | 50 % | `0 26px 60px -16px rgba(0,0,0,.55), 0 0 0 4px rgba(255,255,255,.9), 0 0 0 5px rgba(0,0,0,.18)` |
| Hotspot dot | 50 % | `0 1px 6px rgba(0,0,0,.25)` |
| Admin cards/dialogs | suiss/ui defaults | suiss/ui defaults |

### 3.6 Motion

| Token | Curve | Use |
|---|---|---|
| `--ease` | `cubic-bezier(.77,0,.18,1)` | Slides, wipes, drawers |
| `--out` | `cubic-bezier(.16,1,.3,1)` | Reveals, glides |
| exit | `cubic-bezier(.7,0,.84,0)` | Things leaving |
| fly | `cubic-bezier(.5,0,.3,1)` | Fly-to-bag arc |
| count | ease-out quart (JS) | Price counting (900 ms) |

Signature durations: slide transition **1150 ms**; wordmark out 520 ms (18 ms stagger) /
in 900 ms (28 ms); info out 420 ms (55 ms) / in 760 ms; counter reels 1000 ms (+70 ms
second digit); progress 1.1 s; drawers .85 s; scrim .8 s; search .9 s; index 1 s;
fly-to-bag 950 ms; toast 2.2 s hold. All timings live in one constants module in the
storefront (`src/lib/lookbook/constants.ts`).

**Reduced motion** (`prefers-reduced-motion: reduce`): durations collapse to ~0,
parallax, ping, close-up pan and blur are disabled; state still changes correctly.

### 3.7 Responsive breakpoints

| Breakpoint | Changes |
|---|---|
| ≤ 1100 px | Hide "Drag to browse" in the hint |
| ≤ 900 px | Hide "Hold to zoom"; tighten Fullscreen and logo gaps |
| ≤ 640 px (phone) | Nav padding 18/16 px, hide Account + Fullscreen; counter top 70 px, progress 118 px; info spans bottom (16/16/20) with 16 px titles; collab mark hidden; hint = dots only at top-right; tags 150 px / 11 px / 18 px leg / 24 px offset; arrows at 44 % height; figure 60 % vh with feet at 78 %; index = horizontal scroll-snap row (72 % cards) |
| `pointer: coarse` | Custom cursor hidden; drag via pointer events |

## 4. Navigation patterns

- **Storefront:** single page. Top nav (logo · index · search · Fullscreen ⟶ currency ·
  Account · Bag (n)); slide navigation via arrows, keys, dots, wheel, drag and index.
  Overlays (quick view, bag, search, index) close with ×, Esc or the scrim.
- **Admin:** persistent left sidebar (Dashboard, Looks, Currencies, Settings, View
  storefront ↗, Sign out); breadcrumbs inside the look editor.

## 5. Component inventory

### 5.1 Storefront

| Component | States | Notes |
|---|---|---|
| Nav text link | rest · hover (1 px underline scales in from left, out to right) · focus | Masked for the intro drop |
| Round icon button (grid, search) | rest · hover tint `rgba(0,0,0,.06)` · focus | 26 px |
| Currency selector | closed · open (clip-path menu, caret 180°) · selected | Code label rolls on change |
| Bag counter | idle · change (old −110 %, new from +110 %, "Bag" pulses 1.18) | |
| Slide counter + progress | per-look | Digit reels |
| Arrow button | rest · hover (white tint, triangle nudges 3 px) | 44 px |
| Info block | per-look; line-masked swap | "+" rotates 90° on hover |
| Collab mark | per-look; wipe swap | |
| Hint + dots | active dot ink 2 px | dot click = jump |
| Hotspot (dot, ring, leg, tag) | hidden · in · idle · open (size chips) · out · flipped/shifted | Tag is a `<button>` |
| Size chip | rest · hover · pressed (squish .85) | adds to bag |
| Quick-view drawer | closed · opening (staggered rise) · open | dialog semantics |
| Swatch | rest · active (outer ring) | flash on change |
| Size grid cell | rest · selected (ink fill) · shake (error) | |
| Add-to-bag button | rest · error ("Select a size") · success (blue sweep, "Added ✓") | |
| Accordion row | closed · open (+ rotates 45°) | native `<details>` |
| Bag drawer row | entering · idle · removing (collapse + slide 40 px) | |
| Empty bag | — | copy in §7 |
| Toast | hidden · shown (slides up) | `role="status"` |
| Search overlay | closed · open; results empty/non-empty | |
| Index overlay | closed · open; active card outline | |
| Lens | hidden · open (scale-in) | pointer-events none |
| Custom cursor | dot · ring (over buttons) · pressed · labelled | fine pointers only; `?rec` enlarges |
| Loader | counting · exiting | skipped with `?rec` |

### 5.2 Admin (suiss/ui)

Button, Input, Label, Textarea, Switch, Select/Native Select, Dialog, Alert Dialog,
Card, Badge, Table, Tabs, Separator, Skeleton, Tooltip and Toast/Sonner-style
notifications — installed from the `@esuiss` registry into `components/ui/`.
Custom admin components: `LookCanvas` (image + subject box + hotspot overlay editor),
`CropPreview` (same crop math as the storefront), `SwatchEditor`, `PriceInput`.

## 6. Forms and validation (admin)

- Inline field errors under inputs; submit disabled while saving; server errors shown
  in a toast with the API's error message.
- Fractions (box, hotspot) are clamped to [0, 1] and shown with 4 decimals.
- Prices ≥ 0 with 2 decimals; crop zoom 1–6; swatches are `#rrggbb` hex.
- Destructive actions (delete look/product) use a confirmation dialog naming the item.

## 7. Notifications, feedback and copy

| Situation | Copy |
|---|---|
| Added to bag | "Added — AK 07 Tech Trench, M" |
| Demo checkout | "Checkout is a demo — no payment was taken" |
| Empty bag | "Your bag is empty. Hover a hotspot and tap a size to add." |
| Missing size | "Select a size" (red, replaces "Size guide") |
| Search counter | "12 PIECES ACROSS 5 LOOKS" · `3 PIECES MATCHING "BOOT"` |
| Admin save | "Look saved" / "Product saved" / API error message |

## 8. Accessibility

- Semantic buttons for every interactive element (tags, chips, dots, arrows).
- Drawers and overlays use `role="dialog"`, `aria-modal`, a labelled heading, focus moves
  to the close button on open and returns to the trigger on close; Esc closes.
- A visually hidden live region announces "Look 2 of 5 — Vesper × RUNE" on slide change.
- Visible `:focus-visible` rings (2 px ink, 2 px offset) on all controls.
- Status never relies on colour alone ("Added ✓", "Select a size" text accompany colour).
- Decorative wordmark, grain and collab mark are `aria-hidden`.
- Admin: suiss/ui components provide accessible primitives (Base UI); every form field
  has a `<Label>`.

## 9. Screen inventory

| Surface | Screens / overlays |
|---|---|
| Storefront | Loader · Stage (5 looks) · Quick view · Bag · Search · Index · Lens · Fullscreen mode |
| Admin | Login · Not authorised · Dashboard · Looks list · Look editor (details, canvas, products) · Product dialog · Currencies · Settings |

## 10. User flows

See [PRD §11](PRD.md#11-user-workflows) for the visitor and admin flow diagrams.

## 11. Reusable component structure

- Storefront: a React shell (`Lookbook.tsx`) renders static chrome; a typed imperative
  engine (`src/lib/lookbook/*`) owns choreography ([ADR-0003](ADR/0003-imperative-lookbook-engine.md)).
  Pure logic (layout, money, bag, search, tag placement) is isolated and unit-tested.
- Admin: route-level pages compose suiss/ui primitives and a small set of domain
  components; data access goes through one typed API client.

## 12. Design consistency checklist

- [ ] Uses only tokens in §3 (no ad-hoc colours, fonts, easings).
- [ ] Prices in `--blue` with tabular figures.
- [ ] Slide-level motion uses clip-path/transform only.
- [ ] Reduced-motion path verified.
- [ ] Layout checked at desktop (≥ 1280), tablet (~900) and phone (~390) widths.
- [ ] Focus visible and keyboard path complete.
- [ ] Copy matches §7.
