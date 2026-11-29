# Cutling's symbol: cards

The symbol has been in the app since commit `2b23780b8`: cards SYM-1 to SYM-6 are built (the symbolsets, the menu
bar item, the welcome row and hint, the control, the action icon, the Shortcuts tile). This sheet holds what the
redraw of 2026-11-29 leaves for a builder. The redrawn symbolsets and the action icon are already in the asset
catalogs (`sh src/ship.sh`); **one number in the code has to change**, and each surface needs its proof.

Numbers come from `src/spec.json` (the drawing, per weight and scale), `src/places.data.js` (per surface: variant,
size, weight), `src/bar.data.js` (this Mac's real menu bar, measured), `src/win.data.js` (the real welcome window and
hint) and `src/match.data.js` (the compiled symbol against Apple's own). Pictures are in
`~/Downloads/Claude/cutling-symbol/v4/`. Contexts and Neighbours follow `~/claude-house-rules/docs/design-questions.md`
sections 1, 2 and 6.

**The rule every card keeps:** on each surface the symbol is drawn the way Apple's own glyphs beside it are: point
size, weight, rendering mode. Each card's proof therefore includes those neighbours in the same capture.

| Surface | Glyph | Size and weight | Mode |
|---|---|---|---|
| Mac menu bar | `cutling.fill` | 14 pt Medium, the bar's own (today the code says 13) | hierarchical, two levels (1.00 / 0.50) |
| Mac welcome row | `cutling.fill` | 22 pt Regular (unchanged) | hierarchical |
| Mac menu bar hint | `cutling.fill` | 14 pt Medium (unchanged) | hierarchical |
| Control Center | `cutling.badge.plus` | the system's | monochrome |
| Share sheet action | `cutling`, as a 1024 px picture | the system's | monochrome |

No card draws a text field: **keyboard on iPhone and Android: n/a, no field is drawn; Cutling has no Android app.**

Order: SYM-7, then SYM-8. One tester writes the failing checks from the acceptance criteria before a builder starts
each card. Simulator work goes through the device queue.

## SYM-7 · The menu bar item is drawn at the bar's own 14 pt

**Mock:** `02-mac-menu-bar.png`, the strip "After" (also `menubar/after@2x.png` and `menubar/after-8x.png`). It is
this Mac's real bar with the pixels of a live status item (AppKit's own status bar button, the new symbol at 14 pt
Medium, hierarchical) set where today's item is. The strip "If the code stays at 13 pt" shows what the new assets
give with no code change.

**Proof:** the builder's captures of the real menu bar with the build running: on this Mac as it is (its bar takes
the wallpaper's tint), over a plain light wallpaper and a plain dark one (the two appearances the design could not
capture), on the Retina display and on a 1x external display. Each is measured with `findGlyphs`, `cutGlyph` and
`measureGlyph` in `src/bar.mjs` (the functions `src/bar-shoot.mjs` measures the mock with), set beside the mock, and
the table filled in. Phone and tablet: n/a, the menu bar is on the Mac only.

| Part | Mock value (`bar.data.js` `cutling.new`, `spec.json` Medium-M) | Built (measured) |
|---|---|---|
| Glyph | `cutling.fill`, the drawing of 2026-11-29 (tags with Apple's card corner) | |
| Size and weight | 14 pt Medium: what the bar draws its own Control Centre symbol at (Apple's `switch.2`, pixel for pixel) | |
| Ink | 15.0 by 16.0 pt (measured live: 14.99 by 16.04) | |
| Top and bottom | 8.4 to 24.4 pt from the top of a 33 pt bar: the rows the input source frame takes (8.5 to 24.5) | |
| Full-level ink (the front tag) | 14.5 by 13.9 pt | |
| Opacity levels, as shares of the bar's full level | 1.00 (front tag) and 0.50 (both tags behind it); no third level | |
| Corner radius, pin hole, gap between tags | 1.93 pt, 1.96 pt, 0.99 pt (13.76, 14.01 and 7.05 units at 14 pt) | |
| Status item width | 35 pt (a 19 pt image and the bar's 8 pt each side); today's is 34 | |
| Colour | the bar's own (template image); no tint of its own | |

**Change.** `Cutling/Mac/MenuBarPopover.swift:57`: `NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)`
(today `pointSize: 13`). The comment above it (lines 54 and 55) says the bar gives its neighbours 13 pt Medium; it
becomes what was measured: the bar draws its own symbol (Control Centre's `switch.2`) at 14 pt Medium, and a status
item whose symbol carries no size is drawn at 13. Nothing else in the file changes: `.preferringHierarchical()` stays, and the symbol's own
layers give the two levels.

**Contexts:** light, dark and wallpaper-tinted bars: two levels of the bar's colour in each · Reduce Transparency and
Increase Contrast: the back tags (0.50) are still told from the bar; under Increase Contrast the system may draw the
symbol in one level, which is accepted · the item pressed: highlighted as the system draws it · "Show Cutling's icon"
off: no item, as today · a notch Mac with a crowded bar: hides as any item does · a Mac without a notch (24 pt bar):
the 16 pt glyph has 4 pt above and below, as the input source frame has · a 1x display: 15 by 16 px, the pin hole 2 px,
both gaps still clear · macOS 14, 15, 26 and 27 · both Mac builds (`Cutling`, `Cutling (Direct)`) · VoiceOver reads
"Cutling", unchanged · plan, role, data, offline: n/a, a static image · languages: n/a, no words.

**Neighbours:** n/a for writes: nothing is stored · the closed list of everything that reads the status item: the
hint's beak is placed from `statusItemFrame`, so it follows the item when it grows a point wider; `dumpSymbol`
(DEBUG, `-SNAPSHOT_SYMBOL_DUMP`) draws the same configured image; the Mac store screenshots under
`fastlane/frames/*/mac-0*.png` show the bar wherever it is in frame and are re-shot when the Mac screenshots are next
taken · the previous build: n/a, no stored value depends on the size.

**Acceptance.**
1. `MenuBarPopover.swift` configures the status item's image at point size 14, weight medium, preferring hierarchical; no other point size for it remains in the file or its comments.
2. In a 2x capture of the real bar, Cutling's glyph measures 15.0 by 16.0 pt within half a point, and its top and bottom are within half a point of the input source frame's.
3. `measureGlyph` finds two levels in it, within 0.05 of 1.00 and 0.50 of the level the Control Centre glyph shows in the same capture, and no third.
4. A status item made with Apple's `tag.fill` at 14 pt Medium beside it (`src/bar-live.swift`) has the same ink-box diagonal within 2 %.
5. It takes the bar's colour over a light wallpaper, a dark one and a colourful one, with no tint of its own.
6. On a 1x display the pin hole and both gaps are visible in the capture at 4x.
7. Clicking it opens the picker, the shortcut still opens it, and hiding and showing the icon in Settings removes and restores the same glyph; the hint's beak still points at it.

## SYM-8 · The redrawn symbol is proved on every surface that draws it

No code changes here. The assets are in the catalogs; this card is the captures the design could not take, and the
check that nothing shifted.

**Mock:** `05-mac-welcome-window.png` (real captures of the welcome window and the hint with AppKit's render of the
new symbol in place, light and dark), `03-control-center-iphone.png` and `04-share-sheet-iphone.png` (drawn: the
simulator's Control Center came up empty and its share sheet could not be opened). **Proof:** the builder's captures
after building with the new assets: the Mac welcome window and hint, light and dark; iPhone and iPad captures of
Control Center, the controls gallery and Safari's share sheet on the oldest iOS 18 the queue has and on the newest
iOS, light and dark; each beside its mock, with the table filled in. For the two iPhone surfaces the first step is a
capture **before** the new build, measured with `src/measure-capture.swift`, recording how the system draws
`text.badge.plus`, `photo.badge.plus` and Copy's glyph there (size, weight).

| Part | Mock value | Built (measured) |
|---|---|---|
| Welcome row glyph | `cutling.fill`, hierarchical, 22 pt Regular, accent green: ink 23.1 by 24.8 pt (23.5 by 25.0 at whole pixels) | |
| Welcome row, its frame | 28 pt, unchanged; the ink is at least 1 pt clear of it on every side (2, 2, 2.5, 1) | |
| Welcome row, Apple's glyphs under it | `command` 20.5 by 20.5 pt, `tray.and.arrow.down.fill` 25.5 by 25.0 pt, 22 pt Regular (unchanged) | |
| Hint glyph | `cutling.fill`, hierarchical, 14 pt Medium, white on the 26 pt brand tile: ink 15.0 by 16.1 pt, at least 4.5 pt clear on every side | |
| Welcome and hint levels | 1.00 and 0.50 of the glyph's colour | |
| Control glyph | `cutling.badge.plus`, monochrome, the system's size and weight (drawn at 25 pt Medium: ink 31.2 by 32.3 pt) | |
| Control, stroke | equal to `photo.badge.plus`'s in the same capture, within 0.3 pt (the same units: 9.55 at Medium) | |
| Control, badge | disc, plus and arm equal to `photo.badge.plus`'s within 0.3 pt (50.25, 31.83 and 6.67 units at Medium) | |
| Share sheet artwork | `action-icon/AppIcon.png`, 1024 px, black on clear, `cutling` at Regular: ink 744 by 800 px, centred | |
| Share sheet, glyph height and stroke in the row | Copy's, within 1 pt and 0.3 pt (drawn at 21 pt against Copy's 20 pt symbol) | |

**Change.** None in code. If Copy's glyph in the real sheet is not Regular, `"Regular"` in `src/build.mjs` (the
action icon's weight) changes to the measured weight; to fit Copy's height, `800` there (the ink's longest side)
changes; then `bun src/build.mjs` and `sh src/ship.sh`.

**Contexts:** Mac: light and dark, both builds, macOS 14 to 27; the welcome window at its fixed size, every one of the
76 languages (the row's text wraps, the glyph does not move) · iPhone and iPad; iOS 17 (no controls: unchanged), the
oldest iOS 18 (custom symbols in controls have been reported not to draw on 18.0: the control is never blank, or that
range keeps Apple's glyph behind `if #available`), iOS 26 and 27 glass · the control in Control Center, on the Lock
Screen and on the Action button; small, medium and large · the share sheet's action row, "Edit Actions", iPad popover
· Bold Text: the heavier weight is one of the 27 drawn variants and its back tags are still told apart · right-to-left:
the symbol does not mirror · plan, role, data, offline: n/a, static images · a control placed before the update shows
the new glyph without being re-added.

**Neighbours:** n/a for writes · the closed list of what names these assets: `Image("cutling.fill")` in
`WelcomeWindow.swift:139` and `MenuBarHintWindow.swift:239`, `NSImage(named: "cutling.fill")` in
`MenuBarPopover.swift:56`, `Label(…, image: "cutling.badge.plus")` in `AddFromClipboardControl.swift:18`, and the
action extension's `AppIcon`; nothing reads `cutling` or `cutling.fill.badge.plus` by name · the keyboard extension
does not gain the catalog entries · the control's `kind` string does not change.

**Acceptance.**
1. `bun docs/plans/symbol/src/check.mjs --system` prints "all checks pass" with the installed Xcode, including "0 cut by the canvas", "catalogs: 7 shipped files … byte for byte this folder's" and the line "against Apple".
2. In a 2x capture of the welcome window, the first row's glyph is the tag fan in two levels of the accent green, its ink 23.1 by 24.8 pt within half a point, and no part of it is cut; the same in dark.
3. In a 2x capture of the hint, the tile's glyph is the tag fan in two levels of white, 15.0 by 16.1 pt within half a point, centred in the tile within half a point.
4. In one capture with its two siblings, the control's glyph has their stroke (within 0.3 pt) and their badge (disc and plus arm within 0.3 pt); on the oldest supported iOS 18 the control is never blank.
5. In Safari's share sheet the "Add to Cutling" row shows the outline tag fan, its height within 1 pt and its stroke within 0.3 pt of Copy's, dark on a light sheet and light on a dark one.
6. With Bold Text on, the control's glyph is heavier and its three tags are still told apart.
