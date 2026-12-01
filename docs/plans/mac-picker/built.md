# Mac picker (ASG271): what is built, and how each of the 60 features was checked

Built in `~/Builds/cutling-mac-picker` (Debug, macOS 27.2 SDK, deployment target 15.0). The first batch is on main as 2eefdafe; the
second batch (menu bar icon, glass, menus, tour, Paste Directly) is uncommitted.

**Checks used**
- **shot**: a capture of the real panel window (`scripts/mac-picker-shot.sh`, `screencapture -l`, the owner's screen untouched), light and
  dark, in `~/Downloads/Claude/cutling-mac-picker/built/`, with before/after pairs (mock | light | dark) in `built/pairs/`.
- **keys**: keys sent through the app's own event path, so the real key monitor handles them (`scripts/mac-picker-keys.sh`), with the
  picker's state printed after each.
- **logic**: `scripts/mac-picker-logic-tests/run.sh` (25 checks of the view-free rules; four mutations of the code were each caught).
- **code**: read in code, not exercised here.
- **not run**: needs the owner's pointer, a status-item click or a system permission; stated as such.

## Opening and closing
| # | Result | How |
|---|---|---|
| 1 | The icon is an `NSStatusItem` with an `NSPopover` (`MenuBarPopover.swift`), 400 wide; SwiftUI's `MenuBarExtra` is gone | shot: the popover opened by an accessibility press on the real status item (`built/popover/`). A physical mouse click is **not** shown: CGEvent clicks reached no status item on this Mac, not even a bare test `NSStatusItem`. macOS 15 **not run** (no macOS 15 machine here; `NSStatusItem` and `NSPopover` are old APIs) |
| 2 | Unchanged (`GlobalHotkey.swift` untouched) | code |
| 3 | Panel 400 by 560, glass (`NSGlassEffectView`, radius 24) with a `NSVisualEffectView` popover material below macOS 26; placement code unchanged | shot over a real picture, light and dark (`built/glass/`); the popover is glass too. The `NSVisualEffectView` fallback is **not run** (needs macOS 15 to 25) |
| 4 | Esc clears a search first, then closes | keys (`-SNAPSHOT_QUERY alex`, `esc`: search cleared, picker open); Esc on a clean list passes to the panel |
| 5 | Unchanged (`show()` still dismisses the popover) | code |
| 6 | Unchanged | code |
| 7 | `opened()` runs on each open; `store.load()` and the hint's dismissal stay in MacApp | code |
| 8 | Fixed 400 by 560 on both surfaces | shot |
| 9 | Unchanged (`reopenSource`) | code |

## Search and scope
| # | Result | How |
|---|---|---|
| 10 | Capsule field, focused on open | shot |
| 11 | Saved and History together under headers, the scope in use first, the scope bar stays | shot (A-04), code |
| 12 | Clear button; Esc clears | shot, keys |
| 13 | `ContentUnavailableView.search` | shot (A-05) |
| 14 | Saved (with its count) and History; ⌥⌘1, ⌥⌘2; ⌘1 to ⌘9 paste rows 1 to 9 | shot, keys |

## Saved list
| # | Result | How |
|---|---|---|
| 15 | Pinned first by `Cutling.pinnedFirst`; "Pinned n" and "Cutlings n" only when something is pinned | shot (A-02), keys (⇧⌘P pins) |
| 16 | 30 pt tile, symbol white (dark on yellow, mint, cyan); a picture fills the tile; a missing file draws the photo symbol | shot (A-02, A-08); missing file: code |
| 17 | Name and one line of the value, line breaks as spaces, pills for blanks, "Empty", picture shows its age | shot; "a\nb" reads "a b": logic |
| 18 | Click or Return copies | keys (Return copies; clipboard checked) |
| 19 | ⌥Return plain | keys sent; the pasteboard type was not inspected, so plain versus rich is **code** |
| 20 | Hover is a neutral fill, the keyboard's row is green | shot (the owner's pointer happened to rest on a row in several shots) |
| 21 | Eye when `previewQualifies`; popover with text and length, or picture with size, date and Save as File… | shot (A-08, A-09), keys (⌘Y opens, moves with the selection, closes on a row that does not qualify) |
| 22 | No preview while a tip shows | code (`tourActive`); the tour itself **not run** (tips are hidden in snapshot mode) |
| 23 | Row menu: Copy, Copy as Plain Text, Pin/Unpin, Preview, Save as File…, Edit…, Duplicate, Delete, each with its key | shot (`built/menus/row-menu.png`, `hist-menu.png`), opened by AXShowMenu on the row |
| 24 | Edit… and ⌘E go through `AppActivationManager.showWindow` | code; the editor window not opened in this run |
| 25 | Duplicate, ⌘D: `unlockFirst` | code |
| 26 | Delete moves to Recently Deleted, arms its tip, the selection goes to the next row | keys (⌘⌫: next row selected), code |
| 27 | No hairlines | shot |
| 28 | `PromoTakeDirector` hover and press kept | code |

## History
| # | Result | How |
|---|---|---|
| 29 | Two lines, kind and time, grouped by day (Today, Yesterday from the system's formatter) | shot (A-03); kinds: logic. The mock's "git push ..." reads Text here, not Code, because the app's own `looksLikeCode` does not call it code |
| 30, 31, 32 | Unchanged (`PasteboardMonitor`, `CutlingPasteboard`, `didPick`) | code |
| 33 | History menu; Save as Cutling also as + on hover and ⌘S | shot (hover +), keys (⌘S moves the row to Saved) |
| 34 | `promoteHistoryToSaved` behind `unlockFirst` | keys, code |
| 35 | Clear History in the first day's header and in More; the first press arms it ("Clear History?" in red), the second clears; Esc, scope change, search and closing disarm | shot (A-20); second press: code; More: code |
| 36 | Empty and off texts; off gains Settings… | shot (A-15, A-16) |

## Fill-ins
| # | Result | How |
|---|---|---|
| 37 | The search becomes the blank's field with its name as a pill and "1 of 2" | shot (A-06) |
| 38 | Options, then recent values, listed under the text; ↑ ↓ or a click takes one | shot for options; ↑ ↓ on empty memory: keys (no change, as expected); with recent values: logic (`choice`) and code |
| 39 | Text with blanks drawn in place (typing: ring; filled: tint; waiting: grey) | shot. Formatting of a formatted cutling is **not** shown (plain text only) |
| 40 | Return next, last finishes; a choice starts on its first option; ⇥ ⇧⇥; ⌘Return finishes with defaults | keys (Return → 2/2 with "Basic"; ⌘Return: "Hi , your Basic order ships 2026-11-29. Thanks!"). ⇥ **code** |
| 41 | Back, Esc, Next then Copy or Paste | shot; keys (Esc returns to the list with the row still selected) |
| 42 | `copyText` and `Cutling.filled` kept | keys, code |
| 43 | Plain stays plain | code |

## Copy and paste
| # | Result | How |
|---|---|---|
| 44 | Unchanged | code |
| 45 | The row says Paste only in the panel with Paste Directly on and access granted | shot (`built/paste/1-panel-says-Paste.png`); the paste itself run into TextEdit (`scripts/mac-picker-paste.sh`): "Best regards, Alex Chen alex@example.com" landed in an empty document; a fill-in with `{cursor}` landed with the caret at "2026-11-29.\| Thanks!" after a fix in `PasteService` (the arrow keys carried ⌘ and moved to the line start) |
| 46 | Access bar, same words, 1.5 s check, list fades over it, never in a promo take | shot (A-17) |
| 47 | Copied with a check, then the popover closes after 0.6 s | shot (A-19, in the popover); the close: code |

## Commands
| # | Result | How |
|---|---|---|
| 48 | + menu, ⌘N, ⇧⌘N | code; ⌘N goes through the same key monitor as the tested keys |
| 49–53 | More menu: Recently Deleted, Clear History, Settings… ⌘,, Help, Quit ⌘Q; DEBUG greyed first in debug builds | shot (`built/menus/more-menu.png`, `plus-menu.png`); the items' actions: code |
| 54 | Tooltips on +, More, the eye, the hover buttons | code |

## Tour and free limit
| # | Result | How |
|---|---|---|
| 55 | Six tips, anchors on the Saved and History segments, Clear History, +, More (Settings and, once the tour is idle, Recently Deleted) | shot, all six in order (`built/tour/`), on a throwaway TipKit datastore. The + and More tips hang from a clear view behind the button: a tip on the Menu itself did not present |
| 56 | `unlockFirst` / `openAddWindow` unchanged | code |

## Capture and promo modes
| # | Result | How |
|---|---|---|
| 57 | Old switches kept; new: `-SNAPSHOT_QUERY`, `-SNAPSHOT_SELECT`, `-SNAPSHOT_PREVIEW`, `-SNAPSHOT_ACCESS_BAR`, `-SNAPSHOT_EMPTY`; also `-SNAPSHOT_CLEAR_ARMED`, `-SNAPSHOT_COPIED`, `-SNAPSHOT_IMAGES`, `-SNAPSHOT_LONG`, `-SNAPSHOT_MANY`, `-SNAPSHOT_KEYS`, `-SNAPSHOT_STORE` | shot, keys |
| 58 | `requestedTab` drives the scope | code |
| 59 | The panel is 400 by 560, taller than wide: the window finder still finds it | shot (the same finder) |
| 60 | Store shots `01_Picker` and `02_History` **not reshot** in the 76 store languages | not done |

## Measured against `spec.json` (shots at 2x, `~/Builds/mp-tools/measure.swift`)
| Part | Spec | Built |
|---|---|---|
| Panel | 400 by 560 | 400.0 by 560.0 |
| Search field | height 36, 10 from the edges | y 10..46 (36), x from 10 |
| New and More | 36 circles, 6 apart, 10 from the right | 36 high; right edge 390; the pair spans 312..390 |
| Scope bar | 28 high, 8 under the field, 10 inset | y 54..82 (28), x 10..390 |
| Selected row | 48 high, 8 inset | x 8..392, y 162..210 (48) |
| Tile | 30 | 30 wide |
| Header | 26 high | the first row's top sits 26 under the header's top |
| Hover circles | 26, 4 apart | 55 by 25 including the antialiased edge (26 + 4 + 26 = 56) |
| Access bar | 52 high, 10 inset | 379 by 51 incl. edge, 10.5 from the bottom |
| Fill-in title tile | 20 | 20 by 20 |
| Colours | `spec.json` palette | from `MacPickerStyle.Palette`; accent is the asset's `#17BB8A` (measured 0,190,134 in the P3 capture) |
| Fonts | 13 / 11.5 / 12.5 / 15 | set from the spec's tokens; **not** measured from pixels |

Not measured: the Return key cap (18), the peek popover's radius (the system's), the empty state's icon and button against the mock, and
type sizes; each is set from the token and was compared by eye on the pairs.

## Timings (Debug build, 5,500 cutlings, `-SNAPSHOT_MANY 5500 -SNAPSHOT_TIME_ENTRIES`)
| Path | Cost |
|---|---|
| An arrow key or redraw (cached list) | 0.002 ms |
| The list rebuilt after a change, no search | 19.4 ms |
| Rebuilt for a search, text index already built | 39.7 ms |

An unoptimised build; the rebuild happens on a keystroke or a new copy, not on arrow keys. Before the cache it was 38 ms and 146 ms on every body.

## Not done, or different from the plan
- Reduce Transparency and Increase Contrast were not run: both are system-wide settings, and changing them is the owner's. A per-app high-contrast appearance (`-SNAPSHOT_HIGH_CONTRAST`) draws the borders but does not switch the accent to the asset's `#007350`, so it proves nothing about Increase Contrast.
- A physical mouse click on the status item and macOS 15 were not run (see row 1).
- The open and close animation (220 ms spring) is the panel's system animation; the scope thumb and fill-in slide use springs of the spec's
  response and damping, with a 120 ms cross-fade under Reduce Motion.
- Strings added in all 76 `Localizable.strings`: "Settings…", "Clear History?" and "More" (the last is an addition to the plan: the tooltip and VoiceOver label of More).
- `FillInForm.swift`'s macOS branch is now unused (the picker was its only caller) and was left in place.
- `AppActivationManager.openMenuBarPopover()` finds the status item's button, but on this macOS the button has no action, so a click through it opens nothing: found while trying to capture the popover; not touched.
