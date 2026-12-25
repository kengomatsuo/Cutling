# Build cards for the unlock ask (ASG240)

Written from the design in `README.md`. Each card can be tested before it is built: a tester writes
the failing tests from the acceptance criteria, a builder makes them pass. Values come from
`spec.json` (keys in brackets); copy keys are in `README.md`. `Contexts:` and `Neighbours:` follow
`~/claude-house-rules/docs/design-questions.md` sections 1 and 2 (and 3 or 6 where the card touches
counts or screens).

A screen card's proof is the builder's own screenshots on an iPhone (6.9-inch and 4.7-inch
simulators), an iPad (13-inch) and, for Mac cards, the Mac App Store build, in light and dark,
compared against the named mock, plus the card's value table with the measured column filled in.
Any difference is a defect in the build, never a reason to edit the mock.

Cutling ships on Apple platforms only, so every Android keyboard line is "n/a: no Android app".

---

## U1. One rule for "may this person add a cutling"

The built `Unlock` enum and `CutlingStore.needsUnlock` (commit 67fe38881) hold the rule; every add
path calls them and no screen keeps its own copy. Two changes to what is built: the starter "Try Me"
cutling stops counting, and an answer not known yet allows the save after `FreeLimit.freeSince` too
(today `Unlock.isUnlocked` falls back to locked once the free day has passed).

- **Contexts:** bought the unlock on this device / on another device with the same Apple Account /
  bought Cutling before it went free (AppTransaction original purchase before the free date) / got it
  through Family Sharing / refunded / entitlement not known yet (offline first launch) / iCloud sync on
  and off / two free devices merged to more than 5 / the direct-download Mac build (never gated) /
  keyboard and Share extensions, which cannot call StoreKit purchase but read the shared flag.
- **Neighbours:** every exit: a refund or revocation returns to free and deletes nothing; deleting a
  cutling frees a slot and restoring it from Recently Deleted takes one; the shared App Group flag is
  written by the app only after a verified transaction or AppTransaction, and every extension reads it
  (one writer, many readers); two devices buying at once land as one entitlement; a replayed
  `Transaction.updates` entry changes nothing the second time. Counts (section 3): the count is the
  live list minus the starter "Try Me" cutling, never a stored number; history and Recently Deleted
  are never counted.

Acceptance criteria:
- [ ] `canAdd` returns true for an unlocked person at any count up to `CutlingStore`'s own caps.
- [ ] It returns false for a free person with 5 counted cutlings and true with 4.
- [ ] The starter "Try Me" cutling, Mac clipboard history and Recently Deleted items do not count.
- [ ] A person whose AppTransaction shows a purchase before the free date is unlocked with no StoreKit purchase.
- [ ] A verified purchase on device A unlocks device B with the same Apple Account after `Transaction.updates` or a restore, with no other step.
- [ ] A revoked transaction returns the person to free and leaves every cutling in place.
- [ ] When `PurchaseManager` has not answered yet (no recorded `Unlock.defaultsKey`), `canAdd` returns true, before and after `FreeLimit.freeSince`.
- [ ] The direct-download build (`canImport(Sparkle)`) is always unlocked.
- [ ] The App Group key the extensions read changes only from the app, after verification.
- [ ] Every add path (app +, Duplicate, restore from Recently Deleted, keyboard, Share, Action, each save intent, Mac +, Mac Save as Cutling, Mac drop) calls `CutlingStore.canAdd`; a test lists them and fails if one is missing.

---

## U2. The unlock sheet on iPhone and iPad

The built `UnlockView` (an `AppleSheetPage`) becomes this design: a hero over the title, the three
rows and copy below, Restore as the footer link, the X as the close. Presented with a height detent
that fits its content on iPhone, as a form sheet on iPad. README's "Built today" table lists each change.

- **Mock:** `iphone-light.png`, `iphone-dark.png`, `iphone-states.png`, `ipad.png`.
- **Contexts:** each entry in README's "Where it shows up" table / light and dark / iPhone 6.9-inch and
  4.7-inch (content scrolls, button stays) / iPad / Dynamic Type up to AX5 (rows scroll, button
  stays) / VoiceOver / Reduce Motion / every state in README's "States" table / image cutlings among
  the five / fewer than 5 used (from Settings).
- **Neighbours:** closing the sheet discards a waiting item and changes nothing else; the waiting item
  is saved once even if the purchase completes twice (`Transaction.updates` plus the purchase result);
  a purchase finished while the sheet is closed still saves nothing on its own; the price shown is the
  price charged (StoreKit `displayPrice`, never a literal). Screens (section 6): the X is visible and
  works from the first frame; the button is never disabled without a note saying why.
- **Text fields:** none.

Acceptance criteria:
- [ ] The title is `sheet.title`; the subtitle is `sheet.subtitle.atLimit` at 5 and `sheet.subtitle.belowLimit` below.
- [ ] The first five tiles show the person's five counted cutlings in their own icons and colours (thumbnails for images), in grid order.
- [ ] The sixth tile shows the waiting item's icon (or + from the grid), dashed in brand green, tilted 5 degrees (`ios.hero.tilt`); from Settings there is no sixth tile.
- [ ] The bracket under the five reads `sheet.hero.free`.
- [ ] The three rows are, in order, Room, devices, Pay Once, with the copy keys in README, the room numbers read from `CutlingStore.maxTextCutlings` and `maxImageCutlings`.
- [ ] The button reads `sheet.buy` with StoreKit's display price; before the price loads it reads `sheet.buy.noPrice`.
- [ ] Offline, restricted, Ask to Buy, failed, cancelled, unlocked and restore-found-nothing each match README's "States" table.
- [ ] After unlocking with a waiting item, that item is in the grid exactly once and the subtitle is `done.subtitle.waiting`.
- [ ] After unlocking from +, Continue opens the new cutling editor of the kind chosen.
- [ ] The X, swipe-down and (iPhone) tapping the dimmed grid all close it; VoiceOver reads the X as `sheet.close.a11y`.
- [ ] The hero is one VoiceOver element reading `sheet.hero.a11y`, plus `sheet.hero.waiting.a11y` when something waits.
- [ ] With Reduce Motion on, the hero cross-fades in 200 ms with no tilt and no stagger.
- [ ] The sheet never opens at launch, during setup, or more than once per add attempt.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Sheet, iPhone | inset, corner radius | 8 pt, 54 pt (`ios.sheet.floatInset`, `floatRadius`) | |
| Sheet, iPad | width, corner radius | 580 pt, 34 pt (`ipad.sheet.w`, `radius`) | |
| Sheet | surface light / dark | #FFFFFF / #252528 (`colors.*.sheet`) | |
| Close button | size, inset, fill | 44 pt, 20 pt, rgba(120,120,128,0.16) light (`ios.sheet.closeSize`, `closeInset`, `colors.light.fill`) | |
| Content | side padding | 36 pt (`ios.sheet.padH`) | |
| Hero tile | size, radius, gap, glyph | 48, 12, 10, 22 pt; iPad 52 (`ios.hero.*`, `ipad.hero.tile`) | |
| Hero tile | fill light / dark | #F2F2F7 / #36363A (`colors.*.tile`) | |
| Sixth tile | dash, tilt, shadow | 1.5 pt dashed #00BE86, 5 deg, 0 4 12 (`ios.hero.dash`, `tilt`, `liftY`, `liftBlur`) | |
| Bracket | gap, leg, stroke, label | 6, 8, 1 pt, 13/16 regular secondary (`ios.hero.bracket*`, `type.ios.caption`) | |
| Hero to title | gap | 24 pt (`ios.hero.afterGap`) | |
| Title | type | 28/34 bold (`type.ios.title`) | |
| Subtitle | type, colour | 22/28 regular, secondary (`type.ios.subtitle`) | |
| Header to rows | gap | 28 pt (`ios.sheet.headerGap`) | |
| Row | icon box, glyph, gap, row gap | 40, 30, 16, 26 pt (`ios.sheet.row*`) | |
| Row text | title / detail | 17/22 semibold / 17/22 regular secondary | |
| Restore link | type, colour light / dark | 15/20, #00875F / #00BE86 (`type.ios.link`, `colors.*.brandText`) | |
| Button | height, radius, fill, label | 52, 26 pt, #00BE86, 17/22 semibold white (`ios.sheet.button*`) | |
| Footer | gaps, bottom padding | 12 pt, 20 pt (`ios.sheet.footerGap`, `floatBottomPad`) | |

---

## U3. Entry points in the app and the waiting item

- **Mock:** `iphone-light.png` (from +), `iphone-dark.png` (from the keyboard), `ipad.png` (Duplicate).
- **Contexts:** + Text, + Image, Duplicate, restore from Recently Deleted, the walkthrough's first step
  (which today opens a text cutling directly), `cutling://unlock` from the keyboard or Share
  extension with a waiting item, a cold launch from that URL, a second URL arriving while the sheet is up.
- **Neighbours:** a waiting item is written by the extension to the App Group (`Pending/`) and read
  once by the app; it is deleted when the sheet closes without unlocking, when it is saved, and after
  24 hours; a second arrival replaces the first; the item is saved through the same `store.add` as any
  other cutling (sync and Spotlight included).
- **Text fields:** none.

Acceptance criteria:
- [ ] At 5 of 5, + Text and + Image open the sheet and no editor; at 4 they open the editor as today.
- [ ] Duplicate and Recently Deleted restore at 5 open the sheet with that cutling waiting.
- [ ] The "Limit Reached" alert no longer shows for the free limit; it stays for `CutlingStore`'s own caps.
- [ ] `cutling://unlock` opens the sheet with the waiting item from `Pending/`, on a cold launch too.
- [ ] Closing the sheet deletes the waiting item; nothing else changes.
- [ ] A waiting item older than 24 hours is deleted on launch and the sheet shows a + instead.

---

## U4. Keyboard: the count in the toast and the hand-off bar

- **Mock:** `keyboard.png` (first and second phone).
- **Contexts:** Full Access on (Add from Clipboard works) and off (the bar already reads "Enable Full
  Access for Clipboard"; no change) / text and image clips / a duplicate clip (the existing "already
  saved" highlight, no ask) / iPhone portrait, landscape, iPad / light and dark / unlocked users (no
  change at all).
- **Neighbours:** the hand-off bar writes the clip to `Pending/` before opening the URL, so a failed
  open loses nothing; the bar reverts when the keyboard hides or a cutling is typed; typing any saved
  cutling works at every count.
- **Text fields:** the host app's field (iMessage in the mock). iPhone: the Cutling keyboard stays up
  in its normal place; the hand-off bar takes the keyboard's top row, which is empty at rest since the keyboard-bar change (docs/plans/keyboard-bar), until the keyboard hides, so
  nothing in the host app moves. Android: n/a: no Android app.

Acceptance criteria:
- [ ] Saving the 4th from the keyboard toasts `kb.added.oneLeft`; the 5th toasts `kb.added.last`; under 4 it toasts `kb.added` as today.
- [ ] At 5 of 5, Add from Clipboard turns the bar into `kb.limitStrip` with the open-app arrow, with a warning haptic, and saves nothing.
- [ ] The bar stays until the keyboard hides or a cutling is typed; no timer removes it.
- [ ] Tapping the bar writes the clip to `Pending/` and opens `cutling://unlock`.
- [ ] Every saved cutling still types at 5 of 5 and after the ask is closed.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Hand-off bar | height, radius | 46, 23 pt (`ios.keyboard.barH`, `stripRadius`) | |
| Hand-off bar | fill, edge | rgba(0,190,134,0.12), 1.5 pt #00BE86 inset (`colors.light.brandWash`, `ios.hero.dash`) | |
| Hand-off bar | label | 17/22 semibold #00875F light (`type.ios.kbTitle`, `brandText`) | |
| Hand-off bar | padding left / right, arrow glyph | 20 / 12 pt, 22 pt (`barPadLeft`, `cardPad`, `openIcon`) | |
| Toast | height, radius, label, check glyph | 46, 23 pt, 15/20 semibold, 15 pt (`toastRadius`, `type.ios.toast`, `toastIcon`) | |

---

## U5. Share sheet and Action extension at the limit

- **Mock:** `keyboard.png` (third phone).
- **Contexts:** one item and several (several that would pass 5: the same notice, nothing is saved
  partly, all of them wait) / text, URL, image / light and dark / the extension unable to open the app on some OS
  version (then `share.fallback` and Done).
- **Neighbours:** Unlock writes the item, with the name as edited, to `Pending/` before opening the
  app; X cancels as today and writes nothing.
- **Text fields:** Name and Text. iPhone: when Name or Text is focused the iOS keyboard rises, the form
  scrolls so the focused field sits above it, the notice row scrolls away, and the X and Unlock stay in
  the navigation bar. Android: n/a: no Android app.

Acceptance criteria:
- [ ] At 5 of 5 the form opens with the `share.notice` row first and an Unlock capsule where the checkmark was.
- [ ] Unlock stores the item with its edited name in `Pending/` and opens `cutling://unlock`.
- [ ] If the app cannot be opened, the notice changes to `share.fallback` and the button to Done.
- [ ] Under the limit the extension looks and works exactly as today.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Unlock capsule | size, label | 84 x 36 pt, 17/22 semibold white on #00BE86 (`ios.share.unlockW`, `unlockH`) | |
| Notice row | glyph, text | 21 pt, 13/18 regular (`ios.settings.icon`, `type.ios.footnote`) | |
| Groups | radius, inset | 26, 20 pt (`ios.settings.groupRadius`, `groupInset`) | |

---

## U6. Shortcuts and Siri at the limit

- **Contexts:** iOS 26 and later (`needsToContinueInForegroundError`), iOS 18 to 25 (error dialog), run
  from Siri with no screen, run from a Home Screen widget, unlocked users.
- **Neighbours:** iOS 26+: the item goes to `Pending/` before the intent asks to continue; declining
  writes nothing.
- **Text fields:** none.

Acceptance criteria:
- [ ] On iOS 26+, Save Text, Save Image and Add from Clipboard at 5 of 5 ask to continue in Cutling with `intent.continue`, and continuing opens the sheet with the item waiting.
- [ ] On iOS 18 to 25 they stop with `intent.legacy` and save nothing.
- [ ] Intents that read or copy cutlings are never limited.

---

## U7. Settings row, grid header and Storage

- **Mock:** `settings.png`.
- **Contexts:** free (0 to 5 and over), bought, bought before free, Family Sharing, the Keyboard
  Setup section shown above it when setup is incomplete, light and dark, iPhone and iPad.
- **Neighbours:** the count shown in the header, the Settings row and the sheet is one number from
  `CutlingStore`; Restore runs `AppStore.sync()` and re-reads AppTransaction.
- **Text fields:** none.

Acceptance criteria:
- [ ] For a free person the grid subtitle reads `grid.header.free`, or `grid.header.over` above 5; unlocked it reads `grid.header.unlocked` as today.
- [ ] The Keyboard screen's first section for a free person holds the count row with its bar, Unlock Cutling with the price on the right, and Restore Purchase, with `settings.footer.free`.
- [ ] Unlock Cutling opens the sheet; Restore Purchase restores in place and shows the result.
- [ ] Bought: one row `settings.unlocked` with `settings.footer.bought`; bought before free: `settings.footer.early`; no Restore row in either.
- [ ] For a free person the Storage section hides the Text and Image counts against 5,000 and 500.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Count row | height, bar height, bar radius, bar fill | 70, 4, 2 pt, #00BE86 on rgba(120,120,128,0.16) (`ios.settings.meterRowH`, `barH`, `barRadius`) | |
| Action rows | height, label colour | 52 pt, #00875F light (`rowH`, `brandText`) | |
| Row glyph | box, size | 30, 21 pt (`iconBox`, `icon`) | |
| Group | radius, inset | 26, 20 pt (`groupRadius`, `groupInset`) | |
| Footer | type | 13/18 regular secondary (`type.ios.footnote`) | |
| Grid subtitle | type | 13/16 regular secondary (`type.ios.gridSubtitle`) | |

---

## U8. Mac: the unlock window, its entry points, and Settings

- **Mock:** `mac.png`, `mac-settings.png`.
- **Contexts:** Mac App Store build only (the direct build shows none of it) / opened from the picker
  popover, the app menu, the hotkey picker, Settings / the popover closing as the window activates /
  light and dark / a second trigger while the window is open (brings it forward, replaces the waiting
  item).
- **Neighbours:** a singleton `Window` like New Text Cutling, so it never duplicates; the waiting item
  follows U3's rules; closing the window discards it.
- **Text fields:** none.

Acceptance criteria:
- [ ] At 5 of 5, +, Duplicate, Save as Cutling and dropping an image open the Unlock Cutling window in front with the item waiting.
- [ ] Return triggers the Unlock button; Escape triggers Not Now; Restore Purchase sits at the footer's left.
- [ ] General in Settings starts with the Cutling section: count row, Restore Purchase, Unlock Cutling…, and `settings.footer.free`; bought shows `settings.unlocked`.
- [ ] The direct-download build shows no section and never opens the window.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Window | width, radius, padding | 480, 16, 32 pt (top 44) (`mac.window.*`) | |
| Hero tile | size, radius, gap, glyph, fill | 40, 10, 8, 18 pt, #FFFFFF (`mac.hero.*`, `colors.mac.tile`) | |
| Title / subtitle | type | 22/28 bold / 13/17 regular secondary (`type.mac.title`, `subtitle`) | |
| Rows | width, gap, glyph | 336, 16, 20 pt (`mac.rows.*`) | |
| Footer | height, fill, buttons | 60 pt, #ECECEC, 28 pt tall, radius 14 (`mac.window.footerH`, `buttonH`, `buttonRadius`) | |

---

## U9. Past buyers: What's New and the release

- **Mock:** `settings.png` (fifth phone).
- **Contexts:** every current user (all bought Cutling), a past buyer on a new device, a Family Sharing
  member of a past buyer.
- **Neighbours:** `WhatsNewKind.releaseID` changes in the release that goes free, so every existing
  user sees What's New once.
- **Text fields:** none.

Acceptance criteria:
- [ ] The first row of What's New in the free release is `whatsnew.buyer.title` / `whatsnew.buyer.detail` with `checkmark.seal.fill`.
- [ ] A new free user never sees that row.
- [ ] A past buyer never sees the unlock sheet from any entry point.
