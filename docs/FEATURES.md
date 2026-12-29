# AUREN feature tour

Every feature of the store and its admin panel, one picture at a time, with what happens
when you use it.

https://github.com/user-attachments/assets/5318a03b-e8a7-4383-b9f0-c5d597044459

*The whole tour in 2 minutes 19 seconds. The player starts muted; turn the sound on for the
music.*

| Storefront: what shoppers see | Admin panel: what the store team sees |
|---|---|
| [The look](#the-look) · [Browse](#browse) · [Index](#index) · [Search](#search) | [Dashboard](#dashboard) · [Sales](#sales) |
| [Shop from the tag](#shop-from-the-tag) · [Quick view](#quick-view) · [Zoom](#zoom) · [Shoe sizes](#shoe-sizes) | [Order list](#order-list) · [One order](#one-order) |
| [Bag](#bag) · [Currencies](#currencies) · [Timed drops](#timed-drops) | [Look editor](#look-editor) · [Stock](#stock) · [First in, first out](#first-in-first-out) |
| [Checkout](#checkout) · [Receipt](#receipt) · [Phones](#phones) | [Drops](#drops) · [Display currency](#display-currency) |

> **About the pictures.** They were filmed on the live store and admin on 29 December 2026.
> The shopper, the orders and every figure marked "Sample data" are invented. Logos of other
> brands on the sample photos, and the logos of payment services, are removed.

## Storefront

Live at <https://auren.chamathdilshan.com>.

### The look

![A full-screen look: a model in denim on a grey studio floor, with a price tag on each garment](media/features/look.webp)

The store opens on one full-screen **look** instead of a product grid: a model on a studio
floor, with a small tag on every garment that is for sale.

- Each tag shows the garment's name and price.
- The corners show which look you are on, its season, its sizes and the price of the whole look.
- The **+** next to the total adds the whole look to the bag, in size M or the closest size in
  stock. A shoe size is never guessed: the shoe's details open so you can choose it.

### Browse

![Two looks on screen at once, separated by a thin vertical line, in the middle of a change](media/features/browse.webp)

Looks change like a curtain. A thin line crosses the screen and uncovers the next look, while
the number, the big name behind the model and the total roll over to their new values. The
picture shows the middle of a change.

- Drag, scroll, press ← or →, click the side arrows, or pick a dot at the bottom.
- After the last look the first one comes round again.

### Index

![All ten looks on one screen, each in its own numbered card](media/features/index.webp)

The grid button in the header shows the whole collection on one screen, every model at the same
size. The look you came from has an outline. Click a card to go straight to that look. On phones
the cards slide sideways.

### Search

![The word denim typed in large letters, with three matching garments below](media/features/search.webp)

Start typing and the results narrow with every letter, with a count of the matching pieces.
Click a result and the store moves to the look it belongs to and opens the garment there.

### Shop from the tag

![A tag on a pair of jeans opened to show sizes S, M, L and XL, with M selected](media/features/tags.webp)

You can buy without leaving the look. Point at a tag and its sizes unfold; click a size and it
is in the bag.

- A small picture of the garment flies to the bag, the count goes up and a message confirms the
  piece and size.
- Sizes that are sold out are struck through and cannot be chosen.

### Quick view

![The quick view of a denim shirt: a close-up on the left, and price, colours, sizes and an add button on the right](media/features/quick-view.webp)

Click a tag for the details. A panel slides in over the look with a close-up, the description,
colours, sizes, and notes on composition, care and shipping.

- **Add to bag** turns blue and says "Added" once the piece is in the bag.
- Without a size, the button shakes and asks you to choose one first.
- When three or fewer are left in your size, it says so.

### Zoom

![A round magnifying lens showing the weave of the denim](media/features/zoom.webp)

Press and hold anywhere on a look. A round lens opens, magnifies the fabric 2.4 times and
follows the pointer. Let go to close it.

### Shoe sizes

![EU size 38 selected for a boot, beside a table of EU, UK and US sizes and foot length](media/features/sizes.webp)

Shoes are sold in EU sizes. Choosing one shows the same size in UK, US men's and US women's
sizing and the foot length in centimetres. The **Size guide** link opens the full table.

### Bag

![The bag with two garments, their quantities, and the subtotal, shipping and total](media/features/bag.webp)

The bag slides in from the side with each piece, its size and its price. Change the quantity,
remove a piece, or go to the checkout.

- The totals update as you change the bag, including the delivery fee. Delivery is free above an
  amount set in the admin.
- You cannot add more than there is in stock, or more than ten of one size.
- The bag is still there when you come back in the same browser.

### Currencies

![The currency menu, and the same jeans priced in rupees, dollars, euros and yen](media/features/currencies.webp)

Prices start in Sri Lankan rupees. Pick US dollars, euros, pounds or yen and every price on the
page counts to its new value. The store uses the day's exchange rate, and falls back to the rates
saved in the admin if the daily feed is unavailable. Your choice is remembered.

### Timed drops

![A look whose tags count down to the opening of a drop](media/features/drop.webp)

A **drop** is a release with an opening time. Its garments can be seen beforehand, with a
countdown on the look, the tag and the quick view, but nobody can buy them early.

- When the countdown reaches zero, buying unlocks by itself. No reload is needed.
- A drop can also have an end time and a limit per order.

### Checkout

![The one-screen checkout: contact and delivery, payment, and the order summary with the pay button](media/features/checkout.webp)

On a desktop screen the whole checkout fits on one page: contact and delivery, payment, and the
order summary with the pay button.

- Choose delivery or free store pickup, then pay by card, by cash on delivery, or at pickup.
- **Cards run in test mode.** Only the published test card numbers work, no money is taken, and
  card details are never sent or saved.
- The order is saved and its pieces come out of stock. If a piece sold out in the meantime, the
  summary names it and offers to change the quantity or remove it.

### Receipt

![The confirmation page with the order details and a paper receipt coming out of a printer](media/features/receipt.webp)

The confirmation shows the order number and prints a paper-style receipt, line by line. Pull it
down to tear it off, or print another.

### Phones

![Three phones showing a look, a garment's details after adding it to the bag, and another look](media/features/phones.webp)

The same store, laid out for a small screen. Swipe between looks, tap a garment for its details
and add it to the bag. At the checkout the pay button stays fixed at the bottom of the screen.

## Admin panel

Live at <https://admin.auren.chamathdilshan.com>, for signed-in admins only.

### Dashboard

![The dashboard: revenue, orders, orders to pack, sizes running out and a chart of revenue per day](media/features/admin-dashboard.webp)

The first page answers "how is the store doing?" for the last 30 days: revenue, orders, orders
still to pack, sizes running out, and revenue day by day. Below are the looks in the order the
store shows them.

### Sales

![Sales for 30 days: revenue, orders, average order, gross profit, revenue per day and best sellers](media/features/admin-orders.webp)

Switch between 7, 30 and 90 days to see revenue, the number of orders, the average order, gross
profit and the best sellers. The button in a chart's corner shows the same numbers as a table.

### Order list

![The list of orders with customer, payment, units, total and status](media/features/admin-order-list.webp)

Every order with its customer, payment method, total and status. Find one by number, name, email
or phone, or show a single status, for example everything that still has to be packed.

### One order

![An order page with its garments, costs, next step, customer and history](media/features/admin-order.webp)

An order's page shows what was bought, what the shopper paid and what those exact units cost, so
the profit is real rather than estimated.

- **Next step** moves the order along: new → packed → shipped → delivered. Pickup orders go from
  packed to collected.
- An optional note, such as a tracking number, is kept in the history.
- Cancelling an order puts its units back in stock.

### Look editor

![The look editor: a photo with a tag placed on the jeans, beside the list of garments in the look](media/features/admin-look-editor.webp)

Upload a photo and the editor finds the model in it. Then choose a garment and click or drag on
the photo to place its tag. The store shows the tag in exactly that spot.

- Each garment has its own price, colours, sizes, description and care notes.
- After saving, the change shows the next time the store page is loaded.
- A look or garment can stay hidden until it is ready to publish.

### Stock

![Stock: units on hand, their value, low and sold-out sizes, and units in and out per day](media/features/admin-stock.webp)

How many units there are, what they cost, and which sizes are low (three or fewer) or sold out.
The charts show units arriving and leaving each day, and which products hold the most money.

### First in, first out

![The stock queue of one product, with the oldest delivery marked Sells next, beside its latest movements](media/features/admin-fifo.webp)

Each delivery is kept as its own batch with its own unit cost. An order always takes the oldest
units first, marked **Sells next**, so the cost and profit of every sale are exact.

- **Receive** adds a delivery. **Write off** removes damaged or lost units, with a reason.
- Every unit that arrives, sells, returns or is written off is listed under Movements.

### Drops

![A scheduled drop with its opening time, limit per order and garments](media/features/admin-drops.webp)

Schedule a release: a name, an opening time, an optional end, a limit per order and the garments
in it. The store shows the countdown and opens the drop on time. Deleting a drop puts its garments
on normal sale.

### Display currency

![The currency picker set to rupees and then dollars, with the revenue figure shown in each](media/features/admin-currency.webp)

Choose the currency for every amount in the admin, charts included. It starts in rupees, and the
choice is remembered in that browser. Prices are still entered in US dollars, with the converted
amount next to the field.

### Also in the admin

- **Currencies:** which currencies the store offers, and their saved exchange rates.
- **Settings:** the store's name, delivery fee, free-delivery amount, shipping note, default
  currency and live exchange rates.

## How the two sides work together

```mermaid
flowchart LR
  A["Admin panel<br/>looks · prices · stock · drops"] -->|saves a change| P["AUREN API"]
  P -->|refreshes the store| S["Storefront"]
  S -->|places an order| P
  P -->|takes stock and records the order| A
```

The exact rules behind each feature, and whether it has been tested, are in the
[product requirements](PRD.md). The technical side is in [ARCHITECTURE.md](ARCHITECTURE.md).
