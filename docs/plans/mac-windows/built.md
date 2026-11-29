# Mac windows: what is built (ASG272)

Built in `~/Builds/cutling-mac-windows` on top of fd5ce075 / c51d5687, uncommitted. Captures are in
`~/Downloads/Claude/cutling-mac-windows/`: `built/<state id>-<light|dark>[-n].png` (the window; `-1` is a popover, menu or
sheet of it), `built/<id>.ax.txt` (Accessibility frames), `before/` (the build before the rebuild, same states, reached the way
the old app allows), `pairs/<id>.png` (before and after, light and dark). All Debug builds, `-SNAPSHOT_MODE`, macOS 27.2.1;
the direct-download states come from a Debug build of the `Cutling (Direct)` target.
Scripts: `scripts/mac-all-states.sh` (every state), `mac-states.py`, `mac-ax.swift`, `mac-px.swift`, `mac-measure.py`, `mac-pairs.sh`.

Legend: [x] built and captured, [~] built, with a note, [ ] not built.

## Settings (MW-2, MW-3)
- [x] S1-S6, G1-G13, C1-C12, I1-I3, T1-T7 as listed in the inventory; four panes, 500 wide, content-tall to 640
- [x] G4-G7 shortcut field with keycaps, recording (S-04), refused row for four seconds (S-05, held by `-SNAPSHOT_SHORTCUT_REFUSED`), custom shortcut (S-06), Reset only when not ⇧⌘V
- [x] G10, C2 the sentences name the person's own shortcut as inline keycaps
- [x] G12 Updates card with the version (S-03, captured from the Direct build)
- [x] C3-C5 Accessibility granted (S-11) and not granted (S-12, `-SNAPSHOT_NO_ACCESS`)
- [x] C10-C12 image pop-up and its menu (S-13)
- [x] I2 iCloud on (S-21) and syncing (S-22, `-SNAPSHOT_SYNCING`; the toggle state shown, no CloudKit started)
- [x] T4 orphaned files (S-31, `-SNAPSHOT_ORPHAN`), T6 empty (S-32)
- [~] G5, G6 are driven by Accessibility and the debug flag; a real chord from another app was not tried

## Recently Deleted (MW-4)
- [x] R1-R10, S3: window, rows, days (amber, bold, clock at 3 or fewer), selected row says Recover with a Return keycap, hover Recover and Delete, ↑ ↓ Return ⌘⌫ Esc, More → Delete All; menu (R-02), both confirms (R-03, R-04), empty (R-05), 40 rows (R-06)
- [~] hover state not captured (needs a pointer); Return, ⌘⌫ and arrows were not driven in this run (no key events)

## Editor (MW-5, MW-6, MW-7)
- [x] E1-E8, E12-E17, E21-E27, E30-E33: window, tile, name, text card with strip, options card, foot; text states code (E-06), sensitive (E-07), near the limit (E-08), auto-delete (E-16), image new and edit (E-12, E-13)
- [x] E9, E11 icon and colour popover (E-09): ten swatches to a row, wheel, search, eight categories, grid
- [x] E17, E18, E19 the Add Variable pull-down has no symbols (E-03); Ask Each Time is a popover with Name, Choices, the ticked first one, Add Choice (E-04); All Variables is a popover with search and groups (E-05); a blank or choice made there is typed at the cursor; a date or time opens the iPhone's editor form inside the popover
- [x] E25 input types as tags and a popover that stays open (E-10)
- [x] E29 "Cutling not found" as an empty state with one more line and Close (E-15)
- [~] E20 a click on a pill opens its popover: the click recogniser (`FormattedTextEditor` macOS coordinator) and the replace path are written and compile; no pointer click was driven, so it has not been exercised end to end
- [ ] E-11 (link title loading) and E-14 (Limit Reached alert) not captured: the first needs the network, the second is the system's alert at 5,000 cutlings
- [~] close without Save writes nothing (the Mac windows' sheet branch); the non-sheet branch (unused by the app) keeps autosave unless Cancel was pressed
- [~] iOS: only `valueChanged` was extracted from `formContent`; the iOS Simulator target compiles; no iOS captures

## Welcome (MW-8)
- [x] two pages (W-01, W-02), all set (W-03), direct build with Automatic updates (W-04, Direct build); row two names the person's shortcut as inline keycaps

## Unlock (MW-9)
- [x] glass surface drawn behind the content (an `NSHostingController` window takes no `containerBackground`; the first version had none and drew transparent), opaque under Reduce Transparency; filled hero tiles on the Mac only; 30 pt capsules; spinner in the button
- [x] the window is as tall as the ask: before, a 32 pt blank band sat under the footer (it was there in the old build too); hero top 46 as in the spec
- [~] U-03 caught the celebration under way: the demo store buys in well under a second, so the "buying" spinner was not caught; U-05 (restored) and U-06 (error alert) not captured

## Menu bar hint (MW-10)
- [x] 304 wide, glass, beak under the icon, tile, title and sentence with inline keycaps, 22 pt x (H-01)

## Strings (MW-11)
- [x] 30 new or changed strings written in all 76 files, one language at a time from the meaning (`docs/mac-strings-brief.md` M69-M98); regional variants written for en, es-MX, fr-CA, pt-PT and the rest share their base
- [x] 25 keys the windows no longer show removed from all 76 files (old footers, "Show picker", the welcome's three old pages, "Global Shortcut", "Direct Paste"…); "Fill-in Field", "Choices (optional)" and "Separate choices with commas." stay (the iPhone's `formContent` still reads them)
- [~] `check_mac_ui_strings.py` passes; `check_localizations.py` still reports keys missing elsewhere (456 occurrences, none of them these)
- [ ] store captures 03_Editor, 04_Hotkey, 05_Sync not reshot; `.claude/rules/app-code.md` and the website pictures not updated

## Symbol (part 1, held)
- Wiring is in and takes the hierarchical symbolsets when they arrive; the symbolsets in the catalogs are still the outline ones.

## Measured against the mock
Window sizes, positions and sizes of controls and text come from Accessibility; card, tile, field and bar edges from pixel runs
along a line of the capture; the focused name field's 3 pt ring is accounted for in its rows. Fonts, radii and colours are the
spec's constants in `MacDesign.swift`, `Pane`, `Wel` and `RecentlyDeletedWindow` and were not measured from pixels.
Defects found and fixed on the way: Recently Deleted's bar sat 32 pt low (hidden title bar), Welcome's buttons and card were
inset 24 pt not 44 and its rows were centred, Settings rows were 1 pt short per line, the unlock window had no surface and a
32 pt blank band, its hero was 2 pt high, the icon popover's swatches ran off the popover.

| Window | Element | Mock (spec.json) | Built | |
|---|---|---|---|---|
| Recently Deleted | window width | 400 | 400.0 | ok |
| Recently Deleted | window height | 520 | 520.0 | ok |
| Recently Deleted | More button | 36 | 36.0 | ok |
| Recently Deleted | More button centre, from the top | 26.0 | 26.0 | ok |
| Recently Deleted | caption left inset | 18 | 18.0 | ok |
| Recently Deleted | row tile | 30 | 30.0 | ok |
| Recently Deleted | row tile left (list inset 8 + row inset 8) | 16 | 16.0 | ok |
| Recently Deleted | name left (tile 30 + gap 10) | 56 | 56.0 | ok |
| Recently Deleted | row pitch | 48 | 48.0 | ok |
| Recently Deleted | days right inset (list 8 + row 8) | 16 | 16.0 | ok |
| Settings General | window width | 500 | 500.0 | ok |
| Settings General | row text left (pane 20 + card 14) | 34 | 34.0 | ok |
| Settings General | name line to sentence line (17 + 2) | 19 | 18.5 | ok |
| Settings General | shortcut field height | 30 | 30.0 | ok |
| Settings General | shortcut field min width | 132 | 132.0 | ok |
| Settings General | two-line row pitch (9 + 17 + 2 + 15 + 9) | 52 | 52.5 | ok |
| Settings General | gap between cards | 12 | 12.5 | ok |
| Settings General | gap between cards | 12 | 12.5 | ok |
| Settings General | gap between cards | 12 | 12.5 | ok |
| Settings General | card left edge | 20 | 20.0 | ok |
| Settings General | card width | 460 | 460.0 | ok |
| Settings Storage | window width | 500 | 500.0 | ok |
| Settings Storage | bar height | 18 | 17.0 | ok |
| Editor | window width | 460 | 460.0 | ok |
| Editor | window height | 596 | 596.0 | ok |
| Editor | tile width | 44 | 44.0 | ok |
| Editor | tile height | 44 | 44.0 | ok |
| Editor | tile left | 16 | 16.0 | ok |
| Editor | name text left (tile 44 + gap 12 + field inset 10) | 82 | 82.0 | ok |
| Editor | Save and Cancel height | 30 | 30.0 | ok |
| Editor | gap Cancel to Save | 8 | 8.0 | ok |
| Editor | foot: button bottom inset ((60 - 30) / 2) | 15 | 15.0 | ok |
| Editor | Save right inset | 16 | 16.0 | ok |
| Editor | strip button height | 26 | 26.0 | ok |
| Editor | name field height (36 + 3 ring) | 39 | 38.0 | ok |
| Editor | name field left (16 + 44 + 12 - 1.5 ring) | 70.5 | 70.5 | ok |
| Editor | name field right inset (16 - 1.5 ring) | 14.5 | 14.5 | ok |
| Editor | tile bottom to text card top (gap) | 12 | 12.0 | ok |
| Welcome page 1 | window width | 480 | 480.0 | ok |
| Welcome page 1 | window height | 600 | 600.0 | ok |
| Welcome page 1 | icon size | 88 | 88.0 | ok |
| Welcome page 1 | icon top | 54 | 54.0 | ok |
| Welcome page 1 | button height | 38 | 38.0 | ok |
| Welcome page 1 | button bottom inset | 28 | 28.0 | ok |
| Welcome page 1 | button left inset | 44 | 44.0 | ok |
| Welcome page 1 | icon bottom to title | 18 | 18.0 | ok |
| Welcome page 1 | title to tagline | 6 | 6.0 | ok |
| Welcome page 1 | tagline to first row | 30 | 30.5 | ok |
| Welcome page 1 | row text left (44 + glyph 28 + 14) | 86 | 86.0 | ok |
| Welcome page 1 | gap between rows | 20 | 20.0 | ok |
| Welcome page 2 | window width | 480 | 480.0 | ok |
| Welcome page 2 | window height | 600 | 600.0 | ok |
| Welcome page 2 | icon size | 56 | 56.0 | ok |
| Welcome page 2 | icon top | 54 | 54.0 | ok |
| Welcome page 2 | button height | 38 | 38.0 | ok |
| Welcome page 2 | button bottom inset | 28 | 28.0 | ok |
| Welcome page 2 | Back width | 96 | 96.0 | ok |
| Welcome page 2 | button left inset | 44 | 44.0 | ok |
| Welcome page 2 | gap Back to Get Started | 10 | 10.0 | ok |
| Welcome page 2 | icon bottom to title | 12 | 12.0 | ok |
| Hint | card width | 304 | 304.0 | ok |
| Hint | close button | 22 | 22.0 | ok |
| Hint | text left (inset 14 + tile 26 + gap 12) | 52 | 52.0 | ok |
| Unlock | window width | 480 | 480.0 | ok |
| Unlock | button height | 30 | 30.0 | ok |
| Unlock | foot: button bottom inset ((60 - 30) / 2) | 15 | 15.0 | ok |
| Unlock | foot: right inset | 16 | 16.0 | ok |
| Unlock | gap Not Now to Unlock | 8 | 8.0 | ok |
| Unlock | hero tiles top (padTop) | 46 | 46.5 | ok |
| Unlock | hero tile height | 40 | 39.0 | ok |
| Unlock | hero tile width (edge shading joined) | 40 | 39.0 | ok |
| Unlock | hero tile gap | 8 | 9.0 | ok |
| Ask Each Time popover | content width | 264 | 264.0 | ok |
| Ask Each Time popover | content left inset (12) | 12 | 12.0 | ok |
| All Variables popover | content width | 300 | 300.0 | ok |
| All Variables popover | content left inset (12) | 12 | 12.0 | ok |
| Icon and colour popover | content width | 316 | 316.0 | ok |
| Icon and colour popover | content left inset (12) | 12 | 12.0 | ok |
| Icon and colour popover | content right overflow (none) | 0 | 0 | ok |
| Suggest popover | content width | 232 | 232.0 | ok |
| Suggest popover | content left inset (12) | 12 | 12.0 | ok |

0 defects in 81 measurements
