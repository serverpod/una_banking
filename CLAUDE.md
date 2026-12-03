# Working notes for `una_banking`

**Una Banking** is a fictional money app built entirely from
[`una`](https://github.com/serverpod/una) widgets: one of the example apps
that show the package in a real product. It deploys to
<https://banking.unakit.dev/> on every push to `main`.

`una`'s own `CLAUDE.md` is the reference for the package — theme
architecture, motion, glass, overlays, Flutter gotchas, test habits. Una
Social, Una Cowork, Una Dating and Una Scaffolding are sibling apps set up
the same way.

## Depending on una

- `pubspec.yaml` takes `una` from git (`main`); `pubspec.lock` pins the
  commit. Move it with `flutter pub upgrade una` and commit the lock.
- A **gitignored** `pubspec_overrides.yaml` points it at a local checkout.
  With it in place the lock records a path: never commit that lock.
- Only the public barrel (`package:una/una.dart`); no Material.

## The app

- `main.dart` builds the themes once per (brightness, Liquid Glass) pair:
  the default style on `UnaColorScheme.fromSeed(brandSeed, neutral:
  brandNeutral)` (a coral and warm graphite), text in Inter through a
  static `GoogleFonts` tear-off, charts in `UnaChartPalette.orange` rather
  than una's default green. Dark is the default theme mode, on purpose
  (`themeModeProvider` in `app_state.dart`). On the web it disables the
  browser's own context menu.
- `money.dart`: `Currency` (code, symbol, identity colour, decimals),
  the euro rates, `money()` (every amount is written by it) and
  `.tabular` for figures that line up. `CurrencyBadge` is the app's flag.
- `data.dart` is all the seed content (people, merchants and their logo
  colours, cards, vaults, budgets, subscriptions, the rate history). Dates
  are counted from `today`. The category enum is `TxnCategory`: Flutter's
  foundation library already exports a `Category`.
- `session.dart`: `BankSession`, a `ChangeNotifier` with balances, the
  statement (immutable `Txn`s), cards (`BankCard`, mutable), vaults,
  requests, scheduled payments and notifications, and every move
  (`send`, `exchange`, `addMoney`, `addToVault`, `setFrozen`, `split`…).
  **`SessionScope`** (an `InheritedNotifier`, put in by `App`'s builder,
  above the navigator) is what `context.bank` reads, and it is how this
  app rebuilds on a change: a widget that reads the session in `build`
  depends on it. Many readers here are `const` (the shell's eye and bell,
  Home's and Payments' sections), and a `ListenableBuilder` around a page
  would skip them when it rebuilt, so no page has one.
- `shell.dart` is a `UnaNavigationScaffold`: the top bar from 1024 wide
  (`BankShell.topBarFrom`, read from a `LayoutBuilder`: the package's
  `auto` layout would switch at 768), otherwise its own phone app bar
  (portrait, logo, eye and bell) and the floating bottom bar. Profile is a
  destination hidden from the desktop's top bar (the account menu reaches
  it). `?tab=` picks the first destination on the web.
- `widgets/flows.dart`: every flow (send, request, exchange, add money,
  vault money, new card, PIN, a transaction, split, open an account,
  More) goes through `showFlow` — a sheet on a phone, a dialog on a
  desktop — and ends on `FlowSuccess`. `ExchangePanel` is also a card on
  the desktop's Payments page.
- `widgets/bank_card.dart` draws a card: five designs painted in code, a
  chip, the network mark ("orbit", fictional), and a frost that springs in
  when the card is frozen (desaturation through a colour matrix and a
  veil).
- `widgets/keypad.dart`: `AmountInput` and `AmountEntry`, the big amount
  and the keypad, which also takes the keyboard's digits. The PIN change
  is a `UnaOtpField(obscureText: true)`.

## Rules the screens follow

- Copy theme text styles, never a bare `TextStyle(fontWeight:)` for a
  whole text. Amounts go through `AmountText`/`BalanceText` (tabular, and
  dots while balances are hidden).
- **A `SignalBuilder` must read its signals in its own builder**, not in a
  builder nested inside it, or it asserts that it found none.
- Nothing is a dead end: a control with nowhere to go answers with a toast
  (`showDemoToast`).
- **Photographs are `UnaRevealImage`s** (the vaults' photos, wherever they
  show). The shell precaches the portraits and every vault photo when it
  first builds, so Home and a vault's page open with their pictures. The
  cards are painted in code and have no pictures to load.

## Tests

- `test/screens_test.dart` builds every destination, the cards page for
  every card, the pushed pages and every flow at a phone's, a tablet's and
  a desktop's size, light and dark; an overflow fails it. Tests set text
  in the test font, which is wider than the real one.
- `test/interactions_test.dart` covers the session's moves and, in the
  app: sending from a person to done, an amount over the balance, freezing
  a card, hiding balances, notifications, and the desktop's exchange.
- `test/keyboard_test.dart` gives a phone (390 × 844) a keyboard and
  types in every text field there is: the statement's search, and in
  their sheets Send (the search for a person, the note), Request,
  Exchange, New card and Change PIN. Each field has to end above the keys
  with nothing overflowing (`expectFieldsClearTheKeyboard`, from una's
  keyboard guide). A new page or flow with a text field gets a test
  there.
- `test/app_icons_test.dart` paints the logo's mark at each web icon
  size; `UPDATE_APP_ICONS=1` writes them to `web/`.
- `test/support.dart` holds the helpers: the three window sizes,
  `pumpApp`, `settle` and `appContext`. `pumpAndSettle` is not used; pump
  fixed frames with `settle`.

## Screenshots

`tool/screenshot.py URL OUT WIDTH HEIGHT SCALE WAIT` starts headless
Chrome, sets the window size and pixel ratio over the DevTools protocol
(needs `pip install websocket-client`), loads the page, waits WAIT
seconds of *real* time and captures it. Chrome's own `--screenshot` with
`--virtual-time-budget`, which the sibling apps use, does not do here:
it catches Analytics' donut and bars halfway through their entrance. On
a local build (`flutter build web`, then
`python3 -m http.server 8793 --directory build/web`):

```bash
python3 tool/screenshot.py http://localhost:8793/ docs/desktop.png 1200 750 1 12
python3 tool/screenshot.py "http://localhost:8793/?tab=cards" /tmp/phone.png 390 844 2 12
```

and `docs/phone.jpg` is the second saved as a JPEG.
