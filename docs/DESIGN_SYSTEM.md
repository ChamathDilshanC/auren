# AUREN — Design System

Three surfaces share one restrained, Helvetica-style visual language:

- **Storefront lookbook** — editorial, motion-led, specified to the pixel.
- **Storefront checkout** (`/checkout`) — a white, quiet form surface built with Tailwind
  on the same tokens: ink buttons, hairlines, blue prices.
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
| toast | goey-toast light theme: white pill, green check (success), blue (info), red (error) | Add-to-bag and checkout feedback |
| `--error` | `#d0312d` | "Select a size", "Only 2 left", bag and checkout errors |

Checkout (white surface) adds:

| Token | Value | Role |
|---|---|---|
| `--soft` | `#6b6b6b` | Secondary text on white (WCAG AA) |
| `--paper` | `#f6f6f6` | Order summary panel, empty state |
| `--ok` / `--ok-bg` | `#17703c` / `#edf7f0` | Savings box ("Free delivery unlocked") |
| test mode | dot `#e0a100`; badge `#fff4d6` / `#7a5600`; notice `#fff8e6` / `#6b4c00` | "Test mode" pill, card "TEST" badge, test-card notice |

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

| Token | Value | Role |
|---|---|---|
| `--chart-1` | `#1747e6` | First chart series: revenue, units in, ranked bars |
| `--chart-2` | `#f47230` | Second chart series: units out. Under 3:1 on white, so every chart has a table view |
| `--warning` | `#a15c00` | Low-stock text and icons (5.2:1 on white) |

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
- Checkout: the header and page share one centred column with up to 1560 px of content, so
  wide screens keep space on both sides. **From 1100 px the checkout fits one screen:** three
  columns (contact and delivery · payment · summary) with the pay button in the summary. The
  form starts at a fixed distance from the sticky header, so changing an option never moves
  it; the confirmation and the empty bag are centred. From 900 px the summary (340 px) is a
  sticky sidebar holding the pay button; below 900 px a fixed pay bar sits at the bottom. The
  document still never scrolls: the checkout scrolls inside its own fixed container.
- **Checkout sizes grow with the screen.** `--co-room` is the height a desktop window has to
  spare above 657 px (0 to 380 px, held back on narrow windows; a fixed 200 px on phones and
  tablets). Every checkout size (`--co-*` in the storefront's `globals.css`) adds a share of
  it to a minimum:

  | Size | From | To |
  |---|---|---|
  | Text · small text · section title | 14 · 12 · 16 px | 16 · 13.7 · 22 px |
  | Inputs | 40 px | 55 px |
  | Label · field · section gap | 5 · 12 · 28 px | 8 · 23 · 58 px |
  | Column gap | 36 px | 88 px |
  | Summary width · padding | 340 · 20 px | 440 · 40 px |
  | Header | 56 px | 72 px |

  The `compact:` variant (from 1100 px wide, under 960 px tall) only puts the delivery options
  side by side and trims the bottom padding. Measured with two items: no scrolling at
  2304 × 1029 (67 % zoom), 1920 × 937, 1536 × 864, 1536 × 730, 1440 × 789, 1366 × 657 and
  1280 × 720.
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
| Checkout inputs, buttons, option boxes and payment tiles | 3 px | none; the selected option is tinted `--paper` |
| Checkout summary panel | 4 px | none |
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
fly-to-bag 950 ms. All lookbook timings live in one constants module in the storefront
(`src/lib/lookbook/constants.ts`). Toasts hold 2.2 s, or 4 s with a second line
(`src/lib/notify.ts`). The checkout's receipt prints and tears with the vendored receipt
printer's own motion. Drop countdowns change once a second, without animation.

**Reduced motion** (`prefers-reduced-motion: reduce`): durations collapse to ~0,
parallax, ping, close-up pan and blur are disabled; state still changes correctly.

### 3.7 Responsive breakpoints

| Breakpoint | Changes |
|---|---|
| ≤ 1100 px | Hide "Drag to browse" in the hint; hide the look's drop line above 640 px (an open tag reaches it and shows the same countdown) |
| ≤ 900 px | Hide "Hold to zoom"; tighten Fullscreen and logo gaps |
| ≤ 640 px (phone) | Nav padding 18/16 px, hide Account + Fullscreen; counter top 70 px, progress 118 px; info spans bottom (16/16/20) with 16 px titles; collab mark hidden; hint = dots only at top-right; tags 150 px / 11 px / 18 px leg / 24 px offset; arrows at 44 % height; figure 60 % vh with feet at 78 %; index = horizontal scroll-snap row (72 % cards) |
| `pointer: coarse` | Custom cursor hidden; drag via pointer events |

Checkout: below 900 px the order summary collapses into a "Show order summary" bar above
the form, and the receipt sits below the confirmation details. Field pairs inside the form
follow each **column's** width through container queries (two-up from 280 px; name and phone
stay full width on phones). Only the delivery options pair up, at 900–1099 px and on compact
screens once the column is 340 px wide. Inputs use 16 px text below 640 px so iOS does not zoom. Toasts sit
`clamp(60px, 8vh, 80px)` above the bottom edge, clear of the lookbook's hint and total rows.
On checkout phones they sit 80 px up, above the fixed pay bar (`--toast-offset`), or 164 px
while the bar shows why an order was refused.

## 4. Navigation patterns

- **Storefront:** single page. Top nav (logo · index · search · Fullscreen ⟶ currency ·
  Account · Bag (n)); slide navigation via arrows, keys, dots, wheel, drag and index.
  Overlays (quick view, bag, search, index) close with ×, Esc or the scrim.
- **Admin:** persistent left sidebar (Dashboard, Orders, Stock, Drops, Looks, Currencies,
  Settings, View storefront ↗, Sign out); breadcrumbs inside the look editor, an order and a
  product's stock.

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
| Info block | per-look; line-masked swap; with or without a drop line | "+" rotates 90° on hover. The drop line (blue dot, name, countdown) takes its height from the gap below, so the title never moves |
| Collab mark | per-look; wipe swap | |
| Hint + dots | active dot ink 2 px | dot click = jump |
| Hotspot (dot, ring, leg, tag) | hidden · in · idle · open (size chips) · out · flipped/shifted | Tag is a `<button>` |
| Tag status | empty · "Drops in 04:12:33" · "Ends in 1d 02h 10m" · "Sold out" | under the price; no chips open while the piece cannot be bought |
| Size chip | rest · hover · pressed (squish .85) · sold out (struck through, disabled) | adds to bag; at most six per row (four on phones), spread over even rows |
| Quick-view drawer | closed · opening (staggered rise) · open | dialog semantics |
| Swatch | rest · active (outer ring) | flash on change |
| Size grid cell | rest · selected (ink fill) · shake (error) · sold out (struck through, disabled) | under it, a line with the UK / US / foot length of a shoe size and "Only n left" |
| Drop panel (quick view) | upcoming · live · ended or sold out (grey edge) | 2 px blue left edge; name and countdown, note, limit per order |
| Shoe size guide | closed · open | table: EU, UK, US men, US women, foot in cm |
| Add-to-bag button | rest · error ("Select a size") · success (blue sweep, "Added ✓") · disabled (countdown, "Sold out" or "Drop ended") | |
| Accordion row | closed · open (+ rotates 45°) | native `<details>` |
| Bag drawer row | entering · idle · at the limit ("+" disabled) · with an issue (red line) · removing (collapse + slide 40 px) | |
| Empty bag | — | copy in §7 |
| Toast (goey-toast on Sonner) | success · info · error · progress (loading → success) · with a second line | bottom centre; announced through hidden `role="status"` / `role="alert"` regions |
| Search overlay | closed · open; results empty/non-empty | |
| Index overlay | closed · open; active card outline | Card figures are placed by the look's subject box: 82 % of the card high, feet at 90 %, centred, so every model is the same size |
| Lens | hidden · open (scale-in) | pointer-events none |
| Custom cursor | dot · ring (over buttons) · pressed · labelled | fine pointers only; `?rec` enlarges |
| Loader | counting · exiting | skipped with `?rec` |

### 5.1a Storefront checkout

| Component | States | Notes |
|---|---|---|
| Header | sticky, translucent white + blur, 56–72 px | ← store name (back to the lookbook) · "Checkout" (`h1`) · "Test mode" pill |
| Section | numbered (`01`–`03`), 16–22 px title, no rule | Contact · Delivery (options, then address) · Payment |
| Option group (radios) | rest · hover · selected (tinted `--paper`, filled radio) · keyboard focus ring on the row | one box with a 1 px `--line` rule, options divided by hairlines; native radio, visually hidden; radio, icon, title and aside on one row, description under it, clamped to three lines; the selected option opens its content in place; delivery options sit two-up at 900–1099 px and on compact screens (column ≥ 340 px); a paired option under 230 px hides its icon |
| Text / select field | rest · hover · focus (ink border + ring) · invalid (red border, message) | 40–55 px tall; checked when the shopper leaves it (an empty one only on submit), then live; "(optional)" after the label; `aria-invalid` + `aria-describedby` |
| Payment details | card · cash on delivery · pay at pickup | open inside the selected option. Card: amber line with the test number and "Use test card", then number (detected network logo inside), expiry, code, name. Cash and pickup: one line with the amount to pay |
| Payment logos | — | official logos: card networks at the end of the Card row; Koko, Mintpay, Payzy, Apple Pay, Google Pay, PayPal as one row of six 36 px `--paper` tiles with 11–17 px logos (3 × 2 when the column is under 330 px) under "More ways to pay · Under development" (`aria-disabled`, toast on click). Kept small: extras must not compete with the methods that work |
| Order summary | collapsed · open (phones); sticky (≥ 900 px) | 58–88 px tall thumbnails (the list scrolls past two items), the full product name with the blue price on the size row, currency select, totals, rate note, savings box or a progress bar towards free delivery, "Add a coupon code" (opens the placeholder field), pay button and note. A line that cannot be ordered moves to the top with its reason and "Change to n" or "Remove", and opens the summary on phones |
| Order refusal | — | red-tinted alert (`#fdf0ef`) above the pay button, in the summary or the phone bar; `role="alert"` |
| Pay button | rest · hover · processing (spinner) · disabled | 46–61 px in the summary, 48 px in the phone bar, ink, label + total; outside the form, submits it through `form` |
| Empty bag | — | centred heading, one line of help, "Back to the lookbook" |
| Confirmation | — | centred beside the receipt (details up to 600 px wide): check badge, focused heading, details list, "Continue shopping" |
| Receipt printer (vendored, MIT) | printing · ready to tear · torn ("Print another") | Kokonut UI; stays light (`dark:` variants need an explicit `.dark`) |

### 5.2 Admin (suiss/ui)

Button, Input, Label, Textarea, Switch, Toggle Group, Select/Native Select, Dialog,
Alert Dialog, Card, Badge, Chart (Recharts), Table, Tabs, Separator, Skeleton, Tooltip and
Toast/Sonner-style notifications — installed from the `@esuiss` registry into `components/ui/`.
Custom admin components: `LookCanvas` (image + subject box + hotspot overlay editor),
`HotspotPicker` (click, drag or arrow keys to place a hotspot; a dashed blue frame shows
the part the quick view crops), `CropPreview` (same crop math as the storefront; `stacked`
puts the quick view above the bag thumbnail), `CurrencyPicker` (sidebar with the rate under it,
code only in the phone top bar), `SwatchEditor`, `PriceInput`, `SizeToggles`.
Image fields read the subject box from each new image (`detectSubjectBox`: transparent
pixels, or a plain studio background) and say whether it was found.

Dialog widths: the product dialog is `min(76rem, 100% − 2rem)` wide and at most the screen
high, with one column on phones, two from 768 px (fields · hotspot) and three from 1280 px
(fields · swatches and descriptions · hotspot). It needs no scrolling from 1280 × 720. The "New look"
dialog is `2xl` (42 rem). Confirmation dialogs keep the small suiss/ui default.

`SizeToggles` shows one box per size the product's category allows (XS to XXL, EU 36–47 for
footwear, "One size" for accessories, plus any other size already stored).
Click, or arrow keys and Space, turns a size on or off. **On** is an ink fill with light
text; **off** is an outline. When no size is chosen, every box gets the error border and the
field says "Choose at least one size". The look's size range and a product's sizes use the
same control. Changing the category keeps the sizes both share, otherwise it starts with a
usual set.

**Shop screens** (orders, stock, drops):

| Component | States | Notes |
|---|---|---|
| `ChartCard` | loading · empty · chart · table | One axis per chart. Hover or focus shows a tooltip; a button switches to a table of the same numbers. While another period loads, the old one stays, dimmed |
| Revenue per day | — | Bars in `--chart-1`, with the period picker (7 / 30 / 90 days) |
| Units in and out | — | Two series: `--chart-1` in, `--chart-2` out, with a legend |
| Ranked bars | — | Best sellers and stock value by product: one hue, value at the bar's end |
| `Stat` | loading · value | Headline figures above the charts |
| `SizeLevels` | ok · low (≤ 3, triangle, `--warning`) · sold out (cross, `--destructive`) | Size on a shaded cell, units beside it. Never colour alone |
| `OrderStatusBadge` | new (ink fill) · packed · shipped · delivered · cancelled (muted) | Each with its own icon and a word; pickups read "Ready for pickup" and "Collected" |
| Drop card | upcoming · live · ended | Countdown, products, limit |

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
| Checkout errors | "Check the highlighted fields" (error toast) · inline: "Enter your full name", "Enter a valid email address", … |
| Non-test card | "Test mode: only test cards are accepted" |
| Upcoming payment | "Koko is under development" / "Choose another option for now." |
| Coupon | "Coupons are under development" / "Codes cannot be applied yet." |
| Paying | "Placing your order…" → "Order confirmed" / "Order AUR-XXXX-XXXX" |
| Order refused | "Order not placed" / "The note by the pay button says why." · note: "Only 1 left of VR 03 Track Runner in 42. Update your bag and try again." |
| Outcome unknown | "Order not confirmed" · note: "We could not confirm your order. Try again: the same order is never placed twice." |
| Drop | "Drops in 1d 03h 27m" · "Ends in 04:12:33" · "Drop ended" · "Limit 1 per order" |
| Stock | "Sold out" · "Only 2 left" |
| Whole look with shoes | "Choose your size: Track Runner" |
| Confirmation | "Thank you, {first name}. Your order is confirmed." |
| Rate note | "Converted from USD at the 27 Dec 2026 rate." |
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
- Status never relies on colour alone ("Added ✓", "Select a size" text accompany colour;
  sold-out sizes are struck through and named; stock levels and order statuses carry icons).
- Every chart has a table view with the same numbers.
- Decorative wordmark, grain and collab mark are `aria-hidden`.
- Checkout: native radios inside the option rows (arrow keys work), a label on every
  field, errors linked with `aria-describedby`, focus moved to the first invalid field on
  submit and to the confirmation heading after an order.
- Admin: suiss/ui components provide accessible primitives (Base UI); every form field
  has a `<Label>`.

## 9. Screen inventory

| Surface | Screens / overlays |
|---|---|
| Storefront | Loader · Stage (5 looks) · Quick view · Bag · Search · Index · Lens · Fullscreen mode · Checkout · Order confirmation · Empty-bag checkout |
| Admin | Login · Not authorised · Dashboard · Orders · Order · Stock · Product stock · Receive and write-off dialogs · Drops · Drop dialog · Looks list · Look editor (details, canvas, products) · Product dialog · Currencies · Settings |

## 10. User flows

See [PRD §11](PRD.md#11-user-workflows) for the visitor and admin flow diagrams.

## 11. Reusable component structure

- Storefront: a React shell (`Lookbook.tsx`) renders static chrome; a typed imperative
  engine (`src/lib/lookbook/*`) owns choreography ([ADR-0003](ADR/0003-imperative-lookbook-engine.md)).
  Pure logic (layout, money, bag, search, tag placement) is isolated and unit-tested.
- Checkout: `src/components/checkout/` composes small field primitives
  (`checkout-fields.tsx`) on pure rules in `src/lib/checkout/` (cards, totals, validation,
  payment methods, order requests). Stock, drop and size rules live in
  `src/lib/catalog/availability.ts`, shared with the lookbook. Toasts always go through `src/lib/notify.ts`.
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
