# Pinning: research log (ASG262)

Written as each finding landed, 2026-11-29. Saved reference images live outside the repo in
`~/Shared/inspo/cutling-pinning/shots/` (named in each row); what they taught is here.

## What Cutling has today (read from the code)

| Where | What is there | What it means for pinning |
|---|---|---|
| `Cutling.swift` struct, line ~436 | `sortOrder: Int`, no pin field | A pin is a new synced field, not a sortOrder trick |
| `CutlingStore.moveCutlings` / `sortCutlings` | rewrite every `sortOrder`, then `enqueueAllForSync()` | Dragging one cutling to the top today re-uploads all of them (5,000 records at the cap); a pin flag uploads one |
| `CutlingStore.add` | new cutlings get `sortOrder = count` and go to the **end** | The cutlings someone uses most are the oldest or the ones they dragged up; nothing brings a new favourite near the top |
| `MainContentView` grid | one `LazyVGrid` of `CardView`s, no sections, no swipe (a grid has none on iOS 17) | A Pinned group is a second `ForEach` with a header; swipe-to-pin exists only where a `List` exists |
| `MainContentView.orderingListView` | Reorder mode is a `List` in edit mode with `.onMove` | The one list on iOS; edit mode turns swipe actions off, so swipe-to-pin cannot live here either |
| `CardView.cardContextMenu` | `ControlGroup{Copy, Share}`, Copy as Plain Text, Edit, Duplicate, Get Info, Delete | Pin/Unpin goes into this menu (and the Mac picker's) |
| `CutlingKeyboard/CutlingKeyGrid.swift` | `CutlingKeySection(title:, cutlings:, dividerAfter:)`; drops a cutling already shown in an earlier section | **The keyboard already owns a titled section with a hairline** (Suggestions). A Pinned section is that same part with another title: no new key, colour or label |
| `KeyboardViewController.cutlingGrid` | sections `[Suggestions (title, divider), remaining]` | Pinned slots in between: Suggestions, Pinned, the rest |
| `KeyStyle` | grid 180 pt tall on iPhone portrait, keys 64 pt, spacing 6 | Two full rows (four keys) show without scrolling; a title row costs about 22 pt |
| `Mac/MacPickerView.swift` | Saved and History tabs; search shows `sectionHeader("Saved", count)` / `("History", count)`; rows sorted by `sortOrder` | The Mac has no grid: the menu-bar picker and the ⌘⇧V panel are the app. Its own section header is the Pinned header |
| `CloudKitSyncManager` + `.claude/rules/cloudkit-sync.md` | a new field is written by three record builders, read in `cutling(from:)`, merged in `Cutling.merging` | The pin syncs the way `format` does; an older build's record lacks it, so the local pin survives |

## Apple and other products

Measured numbers come from the saved files at 1179 px wide (3x), divided by 3.

| # | Product | What it does | Saved file | What Cutling takes, and what it leaves |
|---|---|---|---|---|
| R1 | Apple Notes, iOS 26 list | Large title "Notes" with a count under it ("2 Notes"), then a **Pinned** header (bold, about 20 pt: the "Pinned" glyphs are 47 px tall, 17 pt from the left edge) with a chevron at the right that collapses the group, measured **#E0B243** (Notes' yellow); then "Previous 7 Days". No pin glyph on the pinned rows: the header alone says it | `notes-ios26-pinned-section.jpg` (Mobbin ff5bb02d) | Cutling's grid already opens the same way (large "Cutlings", "5,000 Cutlings" under it). Take the bold header, the collapse chevron in the app's tint (Cutling green, not Notes yellow), and no glyph on pinned cards |
| R2 | Apple Notes, iOS 26 note's ••• menu | The menu's top row is three quick actions with the icon above the label: **Scan · Pin Note · Lock**, then a plain list (Find in Note, Move Note, …, Delete) | `notes-ios26-note-menu-pin-row.jpg` (Mobbin 8cb63dab) | Cutling's long-press menu already opens with a `ControlGroup` row (Copy, Share). Pin is the third item of that row, the way Notes puts it there; Unpin replaces it on a pinned card |
| R3 | Apple Notes, support pages | "Touch and hold the note, then tap Pin Note. Or swipe right on the note, then tap the pin." Unpin is the same menu with "Unpin Note" and a slashed pin. On Mac: Control-click → Pin Note, File → Pin Note, a trackpad swipe, or **drag a note into the Pinned section**. Pins sync over iCloud | support.apple.com/118442; idownloadblog.com 2020/08/03 organize-pinned-notes-section | Long-press menu on iPhone/iPad, context menu on Mac. Swipe needs a list row; Cutling's grid has none, and Notes' own gallery view pins from the long-press menu too, so the grid goes without swipe; whether Notes' gallery view offers a swipe was not checked on a device |
| R4 | Apple Messages | Pinned conversations leave the list and become large round avatars above it; swipe right shows a yellow pin (**#F8CE46**, measured); Edit → Edit Pins; up to **nine** pins | `messages-pinned-circle-swipe-pin.jpg` (Mobbin 4c545070); macrumors.com how-to pin-unpin-conversations | The "shelf" idea: pinned things take a different, smaller shape and a hard cap, so they all fit in one glance. Direction B |
| R5 | Apple Reminders | Touch and hold a list → Pin, or swipe right → pin; pinned lists move up beside the smart lists as tiles; **maximum nine**. Mac: Control-click → Pin List, pinned lists move to the sidebar's top | support.apple.com guide iphone iph2c6cf708e; reminders/mac remnee767c58 | Second Apple product with a nine cap and a tile shape for pins. Direction B's cap comes from R4 and R5 |
| R6 | Apple Music, iOS 26 "Music pins" | Up to **six** pinned albums, playlists or artists as artwork tiles at the top of Library; touch and hold → Unpin; on Mac a Pins section in the sidebar | macrumors.com 2025/06/09 apple-music-pins-ios-26 | Newest Apple pin (2025) is again a capped tile shelf, not a list section |
| R7 | Apple Files | Favorites: touch and hold a folder → Favorite; it appears in Browse → Favorites (the sidebar on iPad); remove from that list | support.apple.com guide iphone iphc61044c11 | A favourite that lives somewhere else (a sidebar) rather than at the top of the same list. Rejected for Cutling: the keyboard and the picker have no sidebar to put it in |
| R8 | Apple Mail | No pin. The nearest is Flag, a mark that changes no order until you open the Flagged mailbox (not captured; from use) | none saved | A mark that sorts nothing does not get the most-used cutlings within reach; rejected as the whole answer, kept as a lesson for Direction C, whose glyph is a mark that also sorts |
| R9 | Gboard clipboard (Android keyboard) | Inside the keyboard: touch and hold a clip → **Pin**; the clip moves to a **"Pinned" section** of the clipboard panel; unpinned clips clear after about an hour, pinned ones stay | support.google.com/gboard/answer/10742542 | The closest thing to Cutling's keyboard in the market: pinned items as a titled section inside a keyboard. Cutling's keyboard already draws a titled section (Suggestions), so the same reads at once. Cutling's keyboard does **not** pin from a long press (its long press is Copy on a formatted key, and the look is frozen); pinning stays in the app |
| R10 | Raycast clipboard history (Mac) | Action "Pin Entry" ⌘. ; pinned entries are not removed with history; 1…9 select pinned items | manual.raycast.com/clipboard-history; raycast.com changelog | Pinned first and numbered for the keyboard. Taken for the Mac picker in Direction B (⌘1…⌘9) |
| R11 | Maccy (Mac) | ⌥P pins the selected item; it moves to the top with a permanent letter shortcut | github.com/p0deje/Maccy README | Same lesson as R10; a letter is harder to remember than a digit, so B uses digits |
| R12 | Paste (Mac/iOS) | Pinboards: named collections beside the history, switched with a shortcut; ⌘1–9 paste recent items; synced over iCloud | apps.apple.com id967805235; macstories.net review | Collections are a different feature (folders). Rejected for pinning: a pin is one tap on one cutling, a pinboard is a place to manage |
| R13 | ChatGPT, Grok, Cursor, Raycast iOS | "Pinned" header with a small chevron to fold it, then "Chats"/"Recents"/"This Week" | `chatgpt-pinned-collapsible.jpg`, `grok-pinned-conversations.jpg`, `cursor-pinned-recents.jpg`, `raycast-ios-pinned-thisweek.jpg` | The Notes pattern is now the market's default; people already read "Pinned" + chevron without help |
| R14 | Bevel, Bluesky | A separate "Edit Pins" screen with Pinned / Unpinned groups and drag handles | `bevel-edit-pins.jpg`, `bluesky-pinned-feeds.jpg` | Cutling's Reorder mode is already that screen; it gains a Pinned group instead of a new screen |

### What the research settles

1. **Every Apple pin is a long-press menu item named "Pin …" with the `pin` glyph, and "Unpin …" with `pin.slash`** (Notes, Messages, Reminders, Music, Gboard too). Swipe is a second route only where the item is a list row.
2. **Two shapes exist.** Notes, Gboard and the chat apps keep pinned items the same shape in a titled group (no cap; Notes lets it fold). Messages, Reminders and Music turn pins into a different, smaller shape with a cap of six or nine.
3. **No Apple app marks a pinned row with a glyph inside the Pinned group.** The header says it. A glyph alone, with no group, is what Mail's flag does, and it sorts nothing.
4. **The keyboard answer is already in Cutling.** Gboard's in-keyboard "Pinned" section is the same part as Cutling's own "Suggestions" section (`CutlingKeySection` with a title and a hairline). Pinned can be added without one new pixel kind.
5. **Sync cost favours a flag.** Dragging a cutling to the top today rewrites every `sortOrder` and re-uploads every record; pinning writes one field on one record.

## How the directions were cut from this (written after drawing)

The core jobs, one line each: (1) keep the few cutlings I use most within reach among thousands, in the app and
where I paste; (2) pin and unpin in one move from where I already am; (3) see the same pins on every device.

| Structural choice | A · Pinned group | B · Pinned shelf | C · Pinned first, marked |
|---|---|---|---|
| Grid shape | same cards under a "Pinned" header, then "Cutlings" (R1) | a second, smaller tile shape, no header (R4, R5, R6) | one grid, pinned cards first (R10, R11) |
| How a pin is shown | the group's header (R1, finding 3) | the tile shape | a small pin mark on the card (original; R8 is why it is paired with the sort) |
| Limit | none; the group folds (R1, R13) | nine (R4, R5) | none, no fold |
| Menu | Pin as the third item of the top row (R2) | Pin as a row with "n of 9" under it | Pin/Unpin as the first row |
| Keyboard | "Pinned" title row + hairline = the Suggestions part (R9) | pinned keys first + hairline, no title | pinned keys first, nothing added |
| Mac picker | the picker's own section header "Pinned n" | ⌘1…⌘9 beside the first nine (R10) | a pin mark after the name |

No two columns share more than one row (the Mac row of C and the keyboard row of B are each one part away from A's),
so they are three directions, not one restyled.

### Rejected, with the reason

- **A "Pinned" filter or tab** (Files' Favorites, R7; Paste's pinboards, R12): the keyboard cannot gain a control (its
  look is frozen) and a filter hides the other 4,990 cutlings behind a tap.
- **Pinning from the keyboard** (Gboard does it, R9): the keyboard's long press is Copy on a formatted key, and a new
  gesture there changes its behaviour, which the owner ruled out. Pins are made in the app and the picker.
- **Swipe to pin on the grid** (Notes' list, Messages, Reminders): a `LazyVGrid` on iOS 17 has no swipe actions, and
  the one `List` (Reorder mode) is in edit mode, where swipe actions are off. Long press is the route, as in every
  grid Apple ships.
- **Pin in the History tab on Mac** (Raycast pins history entries, R10): Cutling's keep is already "Save as Cutling";
  a pin there would be a third tier between history and saved.
- **Pin by dragging to the top** (today's Reorder): rewrites every `sortOrder` and re-uploads every record.

### Calibration of the drawing

The mocks draw cards, keys and rows in HTML over the real captures. Drawing today's screens the same way and
comparing them with the captures (`magick compare -fuzz 8%`): iPhone grid 0.57% of pixels differ, iPad grid 0.18%,
keyboard 0.38%, Mac picker 0.38%; text and icon ink boxes land within 1 to 2 px at 3x. What differs is antialiasing.
Two things learned on the way: Chrome already applies SF Pro's own tracking (adding Apple's table made names 4%
narrow), and the app's previews cut at a character, except where a fill-in pill moves to the hidden second line.

### Contrast of what the mocks add

| Part | Colours | Ratio |
|---|---|---|
| A's fold chevron, light AccentColor | #00BC88 on #F2F2F7 | 2.2:1, under 3:1 for a control, so the mock uses the dark green |
| A's fold chevron, dark green (drawn) | #007350 on #F2F2F7 | 5.3:1 |
| Notes' own chevron, for comparison | #E0B243 on #F3F2F7 | 1.8:1 |
| "Pinned" header | #000 on #F2F2F7 | 18.8:1 |
| Keyboard "Pinned" title (the existing Suggestions style) | #7B7D81 on #DFE1E5 | 3.2:1, unchanged part |
| Mac section header | #808080 on #F5F5F5 | 3.6:1 |
| B's ⌘ digits | #808080 on #FFF | 3.9:1 |
| C's pin mark | #8A8A8E on #FFF | 3.4:1 |

### Found while writing the cards

- **Shortcuts and Siri already list cutlings in the store's order.** `CutlingAppEntity.suggestedEntities` offers the
  first 10 live cutlings and `SearchCutlingsIntent` the first 25 matches. Sent through the same `pinnedFirst` rule,
  the Shortcuts picker opens on the person's pins without any new screen.
- **Widgets list no cutlings** (`CutlingWidgets/` holds three controls: Add from Clipboard, New Text, New Image), so
  pinning has nothing to change there today.
