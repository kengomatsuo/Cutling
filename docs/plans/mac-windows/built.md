# Mac windows: what is built (ASG272)

Built in `~/Builds/cutling-mac-windows`, uncommitted. Captures (light and dark, window only, `screencapture -l`) are in
`~/Downloads/Claude/cutling-mac-windows/built/<state id>-<light|dark>.png`; `built/pairs/<state id>.png` sets the mock state
(today and new, from `states/`) above the two captures. Debug Mac build, `-SNAPSHOT_MODE`, macOS 27.2.1.

Legend: [x] built and captured, [~] built, not captured or differs from the mock (reason given), [ ] not built.

## Settings (MW-2, MW-3)
- [x] S1 four tabs General, Clipboard, iCloud, Storage, 500 wide, each as tall as its content up to 640 (`MacSettingsView`)
- [x] S2 "!" badge on Clipboard while Paste Directly is on and Accessibility is missing, polled every 1.5 s
- [x] S3 the picker's More opens the Recently Deleted window (`MacPickerModel.showRecentlyDeleted`)
- [x] S5 `SNAPSHOT_SETTINGS_TAB` takes general, clipboard, icloud, storage (hotkey, paste, sync still work)
- [x] S6 no symbol on rows; a 28 pt tile on Free Cutlings / Cutling Unlocked, Paste directly, iCloud Sync, Recently Deleted
- [x] G1, G2 Free Cutlings card (tile, five-segment meter, Restore Purchases, Unlock Cutling…) and the unlocked row (App Store build)
- [x] G3 the Purchase Didn't Go Through alert is unchanged
- [x] G4, G5 the shortcut field with keycaps, click to record, Esc or the x cancels, ⌘/⌥/⌃ rule kept; Reset only when not ⇧⌘V
- [x] G6 refused chord: field snaps back, beep, the row's sentence names the kept shortcut for four seconds (not captured: needs a chord another app owns)
- [x] G7 sentence "Opens Cutling beside the pointer, from any app."; the collision advice is the field's tooltip
- [x] G8 Launch at login read back after each change; "Waiting for you to allow…" when macOS holds it for approval
- [x] G9 "Login Items…" link at the end of the sentence
- [x] G10 Show menu bar icon, the sentence names the person's shortcut
- [x] G11 Auto-detect input types
- [~] G12 Updates card with the version (direct-download build; code written under `#if canImport(Sparkle)`, that target was not built)
- [x] G13 Welcome to Cutling / Show Again; Tips / Reset
- [x] C1-C12 Clipboard pane: Paste directly, Accessibility row (check or triangle), Grant Access… and Show Cutling.app in Finder only while access is missing, debug note, plain text, capture history, one pop-up for image saving (Ask each time, folder, Change Folder…)
- [x] I1-I3 iCloud Sync with tile; Status row (Syncing… / Up to date)
- [x] T1-T7 Storage: counts, Clear History armed by the first click (4 s), one bar with legend and the disk total, Orphaned files segment and Clean Up only when present, "No images stored", Recently Deleted row with Open
- [~] captures not taken: S-03 (direct build), S-04 to S-06 (recording and refused states need key events), S-12 (needs Accessibility revoked), S-13 (an open menu), S-21/S-22 (would start CloudKit sync), S-31 (orphaned files)

## Recently Deleted (MW-4)
- [x] R1-R8, R10 its own 400-wide window (`RecentlyDeletedWindow.swift`): count in the title, caption, picker rows, tile, days (amber, bold, clock at 3 or fewer), the selected row says Recover with a Return keycap, hover shows Recover and Delete, More holds Delete All, confirms are the system's, empty state
- [x] ↑ ↓ move, Return recovers (at the free limit the unlock window opens first), ⌘⌫ asks to delete forever, Esc closes
- [~] R-02, R-03, R-04 (menu, confirms): system dialogs, not captured

## Editor (MW-5, MW-6, MW-7)
- [x] E1-E8 one window 460 by 596 (min 420 by 480): tile, name, text card, options card, foot; title Edit Cutling / New Text Cutling / New Image Cutling; Undo and Redo in the title bar; Save (⌘S, ⌘Return), Cancel (Esc); Delete Cutling on edits
- [x] E9, E11 the tile opens one popover: colour swatches (default and twelve) and a wheel, search, eight categories, grid
- [x] E12, E13, E14-E17, E21-E24 sensitive-text sentence, native editor, Add Variable and Paste on the strip, count (amber and bold near the limit), trimmed line, format chip
- [x] E25 Suggest for Input Types as tags and a popover that stays open while ticking; manual tick sets `userSetInputType`
- [x] E26 Auto-Delete with the date beside the switch
- [x] E30-E33 image editor: tile shows the picture, a well with Photos Library, Choose File, Paste and the pixel size, drop a file on the well
- [ ] E18, E19, E20 Ask Each Time, All Variables and a clicked pill still open today's alert and sheets, not popovers (not built)
- [ ] E29 "Cutling not found" empty state is today's text
- [~] Close behaviour: the window closes without writing (Save writes). The text window used to write nothing on close already; the image window's non-sheet branch (unused by the app) still autosaves.
- [~] iPhone/iPad: `TextDetailView` and `ImageDetailView` iOS branches untouched (only `valueChanged` was extracted from `formContent`); the iOS Simulator target compiles (`xcodebuild -destination generic/platform=iOS Simulator`); no iOS captures were taken

## Welcome (MW-8)
- [x] W1-W9 two pages, Continue, then Back and Get Started (← goes back), page two rows: iCloud Sync, Launch at login, Accessibility (Grant, then a check; the title becomes "You're all set"), Automatic updates (direct build); Get Started sets `hasOnboarded` and shows the hint
- [~] row two's shortcut is the person's own, drawn as text ("⇧ ⌘ V"), not 18 pt keycaps inside the sentence

## Unlock (MW-9)
- [x] U1, U2, U5, U6 glass surface (opaque under Reduce Transparency), filled tiles with white symbols on the Mac only (`UnlockStage` macOS branch), no footer strip or hairline, 30 pt capsules, a spinner in the button while buying
- [x] U3, U4, U7, U8 untouched

## Menu bar hint (MW-10)
- [x] N1-N5 304 wide, glass, radius 18, a beak under the icon's middle (follows the icon when the card is held at the screen edge), tile, title and sentence, a 22 pt x, settles once; the status item's frame comes from `MenuBarPopoverController.statusItemFrame`
- [~] the sentence's shortcut is text, not keycaps

## Strings (MW-11)
- [~] 25 new strings are in all 76 `Localizable.strings` in English; they are not translated. The two welcome and hint sentences for the Cutling icon are translated in all 76 files (part 1). Removed strings (old footers, "Show picker", "Record") are still in the files.
- [ ] store captures 03_Editor, 04_Hotkey, 05_Sync not reshot; `.claude/rules/app-code.md` and website pictures not updated

## Symbol (part 1, held)
- Wiring is in: menu bar status item (13 pt Medium, hierarchical), welcome row, hint tile, Control Center control, action icon, Shortcuts arrow. It waits for the redrawn hierarchical symbolsets.

## Measured against the mock (window sizes from the captures, points; other sizes are the spec's constants in code)
| Window | Mock | Built |
|---|---|---|
| Recently Deleted | 400 by 520 | 400 by 520 |
| Settings, every pane | 500 wide, content tall | 500 by 575 (General unlocked), 526 (Clipboard, paste on), 232 (iCloud), 553 (Storage) |
| Editor, text and image | 460 by 596 | 460 by 596 |
| Welcome | 480 by 600 | 480 by 600 (the layout subtracts the hidden title bar's 32 pt) |
| Hint | 304 wide | 304 by 98 |
| Unlock | 480 wide | 480 by 490 (5 used), 490 (3 used) |
Row, tile, card, capsule, keycap, bar and swatch sizes are the spec's own constants (`MacDesign.swift`, `Pane`, `Wel` and `RecentlyDeletedWindow`); element-level `getBoundingClientRect`-style measurement of the built windows was not done.
