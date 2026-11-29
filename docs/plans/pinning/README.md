# Pinning (ASG262): three directions for the owner to pick from

Nothing here is built. A person pins a cutling so it stays at the top, in the app on iPhone, iPad and Mac, and
sees it first where they paste: the Cutling keyboard and the Mac picker. The research behind every choice is in
[research.md](research.md) (R1 to R14 below are its rows).

**Pictures:** `~/Downloads/Claude/cutling-pinning/contact-sheet.png` (every direction on every surface, with its
sources and tradeoffs printed above its row), and one labelled picture per screen beside it. Each mock is drawn on
the real capture of that screen; drawing today's screens the same way matches the captures to within 0.2 to 0.6% of
pixels (research.md, "Calibration").

## The directions

### A · Pinned group, like Notes (recommended)

A "Pinned" header above the grid with a fold arrow, the pinned cards under it, then a "Cutlings" header over the rest
(R1). Pin and Unpin are the third item of the long-press menu's top row, beside Copy and Share, where Notes puts Pin
Note (R2). The keyboard shows a "Pinned" section: the same title row and hairline it already draws for Suggestions
(R9). The Mac picker's Saved tab gets "Pinned 4" and "Cutlings 4" headers, the picker's own header style from search.
With nothing pinned, every screen is exactly today's.

- Works the way Notes does; the owner asked for that, and people already read it (R13).
- No new keyboard part, so the frozen keyboard look holds.
- No limit; the fold hides a long group (frame A-6 shows 30 pinned, folded, with the count).
- The two headers take about 100 pt (37 above the pins, 61 between the groups); in an email field Suggestions come first, so pinned keys
  start below the keyboard's fold (frame A-7); outside the group (search results) a pinned card has no mark.

### B · Pinned shelf, nine slots, like Messages

Pins leave the grid and become round tiles in a shelf above it, three to a row on iPhone, one row on iPad, at most
nine (R4, R5, R6). The menu's Pin row says "5 of 9"; at nine it is greyed with "9 of 9 pinned". On the Mac the first
nine saved rows are pins with ⌘1 to ⌘9 beside them (R10, R11). The keyboard, which cannot draw a shelf, shows pinned
keys first with a hairline after them and no title.

- Pins look unlike anything else and nine fit in one glance; ⌘1 to ⌘9 on the Mac skip the search.
- A second tile shape with no preview: same-icon cutlings look alike. The app and the keyboard show pins differently.
  A tenth pin needs an unpin. The most to build (a new tile on three platforms).

### C · Pinned first, with a pin mark

One grid; pinned cards come first and carry a small grey pin beside the ••• button. Unpin is the first row of the
menu. The keyboard puts pinned keys first and adds nothing; the Mac picker puts a pin after the name.

- The smallest change, and the keyboard looks exactly as it does today.
- Where pins end shows only as a small mark (frame C-6, ten pinned); no fold; pins are invisible in the keyboard.

## Why A

The owner asked for Notes' pinning, and A is Notes' structure measured from Notes itself (R1, R2). It is also the
only direction whose keyboard is already built: `CutlingKeySection(title:cutlings:dividerAfter:)` draws the
Suggestions section today, and Pinned is that part with another word, so the keyboard changes no pixel kind
(keyboard-look-frozen). B's shelf has to be invented three times and still cannot reach the keyboard; C saves the
headers but leaves no visible edge to the pins and no way to hide thirty of them.

One part can move between directions if the owner wants it: B's ⌘1 to ⌘9 on the Mac would suit A's Pinned rows too.

## How each maps to the code

**All three (the data):** `Cutling.pinned: Bool?`, nil on cutlings saved before pinning and read through `isPinned`,
decoded with `decodeIfPresent` like `format`. One store call, `CutlingStore.setPinned(_:for:)`, saves and enqueues
**only the changed records**, never `enqueueAllForSync()` (Reorder's cost today). One shared rule,
`Cutling.pinnedFirst(_:)`, stable by `sortOrder`, is what the grid, the keyboard and the picker all call. Sync, per
`.claude/rules/cloudkit-sync.md`: a CloudKit field `pinned` (Int64, always 0 or 1, never left unset on unpin) written
by `CloudKitSyncManager.record(for:)`, `KeyboardSyncHelper.buildRecord` and `ShareView.buildRecord` behind a new
`CloudKitSchema.writesPinnedField` (on in debug; on in release once the field is deployed in the CloudKit Console);
read in `cutling(from:)` as optional; `Cutling.merging` keeps the local pin when the remote record lacks the field.
Records are built from `lastKnownRecord`, so an older build's save keeps the field. Pinning does not touch
`lastModifiedDate` (Get Info's dates stay the content's).

| Surface | A · Pinned group | B · Pinned shelf | C · Pinned first, marked |
|---|---|---|---|
| iPhone/iPad grid, `MainContentView.gridScrollContent` | `LazyVGrid` with two `Section`s and headers when anything is pinned; fold state in `@AppStorage`; search shows one grid, pins first, no headers | new `PinnedShelf` view above the grid; cap 9 enforced in `setPinned` | `filtered` sorted by `pinnedFirst`; `CardView` gains the mark |
| Long-press menu, `CardView.cardContextMenu` | third button in the `ControlGroup` | a row with a subtitle, disabled at 9 | first row |
| Reorder, `orderingListView` | two `Section`s, each with its own `.onMove` (not drawn yet) | shelf order is the pins' `sortOrder` | two sections, as A |
| Keyboard, `KeyboardViewController.cutlingGrid` | sections `[Suggestions, Pinned (title, divider), rest]`; `CutlingKeyGrid` unchanged | `[Suggestions, Pinned (divider), rest]`; `CutlingKeyGrid`'s inset rule must give the first non-empty section the top inset today's lone section has | `remaining` sorted by `pinnedFirst` |
| Mac picker, `MacPickerView.singleSectionContent` | `sectionHeader("Pinned", n)` and `("Cutlings", n)` in the Saved tab; Pin/Unpin after Copy in the row menu | ⌘1 to ⌘9 on the first nine rows (`onKeyPress`), a divider after them | mark after the name |
| Shortcuts and Siri, `CutlingAppEntity.suggestedEntities`, `SearchCutlingsIntent` | the first 10 suggestions and the first 25 matches come through `pinnedFirst` | same | same |
| New words | Pin, Unpin, Pinned, Cutlings (header) | Pin, Unpin, "n of 9", "9 of 9 pinned" | Pin, Unpin |

Words go into every `Localizable.strings` the surface reads (app, keyboard, and the Mac keys that
`check_mac_ui_strings.py` gates), each written in its language from the meaning, never translated.

## Not drawn yet

- Reorder mode with two groups (no capture of Reorder exists to draw on).
- Select mode: a Pin action in the bottom bar for many cutlings at once would suit 5,000 cutlings; it is a later card.
- Dark mode and the iPad keyboard; A's parts are the system's and the keyboard's own, so they follow.

## Rebuilding the pictures

```
cd docs/plans/pinning/mocks
swift symbols.swift sym <names>      # SF Symbols as masks (already in sym/)
bun build.mjs                        # out/html, out/png (and the four cal-* calibration frames)
bun sheet.mjs                        # labelled pictures and contact-sheet.png into ~/Downloads/Claude/cutling-pinning
```

`spec.json` holds every size, colour, word and seed the mocks draw, each measured value naming its capture.
`base/` holds the three captures that live only in an untracked folder; the other two are read from
`fastlane/`. `render.mjs` is `fastlane/compose/creative/v2/render-batch.mjs`, copied so this folder renders alone.
Once the owner picks, that direction's values become the build spec with its check script, and its cards in
[cards.md](cards.md) are finished.
