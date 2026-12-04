# 2.0 proof: the cards compared with Shortcuts (REL-64)

Filmed 2026-12-04 on the device queue's iOS 27.2 simulators with the build of main at
`/var/folders/dp/bq398n5x4nl7b6f9dt4wy50r0000gn/T/builds/cutling/trackpad31`. Sheets are in
`~/Downloads/Claude/cutling-2.0-proof/`. Every number is read from the frames by script, in points. A verdict is
**match** only when nothing measured differs; anything else lists the difference.

No real iPhone or iPad was used: the brief asked for simulators. The Mac's load average was between 8 and 340 while
these ran (other sessions' jobs and simulator boots), so every time between two frames below carries that load; the two
apps of a pair were always filmed in the same run.

## State of each card

| Card | Verdict | Sheet |
|---|---|---|
| REL-3 zoom opens and closes from and into the card | **not proved**: the fix (the grid redraws a changed card in `viewWillAppear`, before the zoom back) is in main since 302a26d; no film of the zoom back after an icon change has worked since (the XCUITest film tapped the copy button, the AXe film found no search field). Shortcuts' zoom is now filmed on iPhone 18 Pro Max and Duo | `REL-3.png` (interim) |
| REL-17 zoom as smooth as Shortcuts' | **differs, not on one device yet**: Cutling's open on iPad drops frames at its start (gaps of 43, 45, 55 ms; Shortcuts' open on iPhone and Duo at most 20 to 32 ms); Cutling's close is smooth (at most 17 ms). Cutling on iPhone and Duo not filmed | `REL-17.png` (interim) |
| REL-4 menu and Choose Icon on three devices | **differs**, second pass below: on iPad 25 of 28 measures of the sheet at rest match in light and dark; the rest are fixed in source and not filmed. iPhone 18 Pro Max (no iPhone 17 on this Mac) filmed on the second build: the icon stands 45 pt low there, fixed in source, not filmed. Duo still running | `REL-4.png` (iPad, first pass's build) |
| REL-16 lifted preview's corners | **match** on iPad (measured in light; dark read by eye from REL-4's dark frames); iPhone 17 and Duo queued | `REL-16.png` |
| REL-5 Shortcuts' symbols and sections | **differs, by what cannot be shown**: 882 of Shortcuts' 972 are shown in its places and order; 90 are Shortcuts' own drawings with no SF Symbol (named below). Sizes now match: every measured symbol on iPhone 18 Pro Max, Maps' second row on iPad | `REL-5.png` not rebuilt (the walk's Cutling half failed on both builds) |
| REL-6 search behaviour | **differs** on iPad (first pass's build); four of the differences fixed in source, not filmed; results differ by REL-58's symbols and Shortcuts' own drawings | `REL-6.png` (iPad, first pass's build) |
| REL-58 every symbol Cutling ever offered | the square root of x is shown once (Tests/ChooseIconSearch, 1200 cells, 318 of Cutling's own); Cutling's own symbols stand at the end of Shortcuts' sections, so Maps holds 22 where Shortcuts holds 20: a choice for the owner | none new |
| REL-59 search field's motion | **differs** on iPad (first pass's build): one move now, on Shortcuts' curve, but it began 177 ms late and ended 7.5 pt high; both fixed in source, not filmed | `REL-59.png` (iPad, first pass's build) |
| REL-10 tap opens the editor, the button copies | **match** on iPad for what was filmed (tap opens with the zoom, the button copies and shows a check); the walkthrough was not run | `REL-10.png` |
| REL-18 copy button's colour, pressed look, feedback | **match** at rest and pressed on iPad, light and dark (circle 29.0 pt, white glyph, light +18 levels, pressed glyph 0.80 to 0.84 and light 0.73 to 0.83 of rest); release within the noise (50 % at 88 to 125 ms, Shortcuts 103 to 145). iPhone and Duo pressed not filmed with the new build | `REL-18.png` (interim) |
| REL-21 copy glyph and check never together | **match** to its done-when (one glyph or none in every frame); timing **differed** in the build filmed: the check stayed 862 to 1,030 ms from its first stroke to its fade against Shortcuts' 843 to 846. Fixed in code (the card times its own check), not yet filmed. Draw-on and fade match (fade 181 to 194 ms against 189) | `REL-21.png` (interim) |

iPhone 17 and iPhone Duo are not on the sheets yet. Three tries failed for reasons outside the app: the first iPhone 17
run filmed Shortcuts sideways (the seat had been left in landscape by `TrackpadFadeFilmUITests.swift:30`, which sets
landscape and never sets portrait back); the first Duo run's test runner crashed before any test while the Mac's load
average was 850; the second iPhone 17 run was ended by the queue as idle because the job's own script held back its
output. Both are queued again: iPhone 17 as t1796361564122-5045, Duo as t1796362388421-1204. Their shots, log and
recording land in the scratch folders `proof64/runs/iphone17-portrait` and `proof64/runs/duo-portrait`.

## Choose Icon, second pass (REL-4, REL-5, REL-6, REL-58, REL-59)

Two builds of the working tree were filmed, each with Shortcuts in the same run (iOS 27.2 simulators, `ci/runs/` in
the session's scratch folder, every number read by `ci/proof.py` and `ci/measure.py`):
- first pass, `chooseicon-1796368396` (the previous engineer's last source): iPad Air 13-inch light and dark. The
  sheets `REL-4.png`, `REL-6.png` and `REL-59.png` are built from these runs.
- second pass, `chooseicon2-1796375622`: iPad light, iPhone 18 Pro Max light (this Mac keeps no iPhone 17; a ticket
  asking for one runs on the 18 Pro Max), iPhone Duo light (still running when this was written). Cutling's search
  could not be filmed on it: the field lost the keyboard as it took it (see below). The dark runs of this build were
  withdrawn.
Agents may no longer build; the source below is checked (`xcode-mcp check`: 0 issues) but not filmed.

Matched, measured in the same run:
- At rest on iPad, light and dark (first pass): icon 89.5 pt at (467.5, 425.0); 15 wells 48 pt at a 65.14 pt pitch,
  rows at 600.5 and 676.5; colour card 578.5, 168 pt; search field 516 x 44 at (254, 775.5), fill #EDEDED (dark
  #444446); magnifier 16.5 pt, #000000; placeholder 124.5 x 15.5 pt, #838387; first title "Maps" 48 x 18 at
  (257.5, 845); symbol ink #8E8E93 (dark #AEAEB2); the ring 3.0 pt, 60 pt across, #0088FF (dark #0091FF) on the card's
  own colour from the first frame (Shortcuts' tile is purple, Cutling's card green: each rings its own).
- At rest on iPhone 18 Pro Max (second pass): wells 6, 6, 3 at a 63.2 pt pitch, rows 319.5, 395.5, 471.5; colour card
  244 pt; field 376 x 44 at (32, 570.5); placeholder, magnifier and title as Shortcuts'; all 14 symbols of Maps' first
  two rows the same width (30.5, 29, 27.5, 22.5, 33.5, 27.5, 33; 26.5, 18.5, 27.5, 24.5, 25.5, 30, 29.5) and centres
  within 0.5 pt.
- On iPad (second pass) Maps' second row is now the same width in every symbol: 25, 26, 30, 29.5, 24, 24, 14, 23, 23.
- After the Search key: "heart" 39.0 pt wide in both, the clear button stays, 17 pt at x 679 | 678.5.

Differed, and what was done (fixed in source unless it says otherwise):
- Card corners: Shortcuts' colour card is a 32 pt continuous corner, its symbol card 36 pt (each corner fitted row by
  row against continuous corners of 26 to 40 pt); Cutling's were 26. Now 32 and 36.
- Symbols: Shortcuts draws them at 26 pt medium (ink area of Maps' second row within 1.5 % of 26 pt medium; Cutling's
  26.5 pt regular was 10 to 16 % lighter in the strokes, which put the widths up to 1.5 pt off). Now 26 pt medium,
  every scale carried over (filmed on the second build: the widths above).
- The clear button in the field: on iPad it ends Shortcuts' search (5 of 6 taps over three runs: keyboard down, colours
  back), on iPhone it only empties the field. Cutling's only emptied it. Now as Shortcuts on each.
- Typed with one row of results, Shortcuts' field stays at 347.5 pt; Cutling's fell back to 390 because its content
  became shorter than the sheet. Now held while the keyboard is up; a short page falls back as the keyboard goes
  (Shortcuts' 591 after the Search key, Cutling's 591.5, the same).
- The rise: one move in both now, but Cutling's began 177 ms after the press (half way at 274 ms against 93; from its
  own start 97 ms, 90 % at 235, at rest 472 against 218 and 417). The motion now starts as the field takes the
  keyboard. The first try (from textFieldShouldBeginEditing, the second build) opened the sheet searching on iPad and
  lost the keyboard on every press; both causes are fixed in source.
- The keyboard's scroll on iPad: Shortcuts' content goes up 42 pt, Cutling's 50 (field 340 against 347.5 while
  searching, 725.5 against 733 after). The app's log shows why: the sheet's view ends at 1013 pt, 9 pt under its
  visible edge (1004), keyboard top 963. Now measured from the sheet's bottom safe area; whether that strip is the
  safe area is not proved until filmed.
- The icon on iPhone stood 45 pt under its place (189 against 144); the overlay was laid out lower than the area the
  place is measured in. The icon is now placed by the overlay's own measured top.
- Shortcuts' icon shrinking into the bar: Shortcuts' content did not move under the collapse test's drag (it started on
  a symbol), so the eight stops compare nothing; the drag now starts in the card's margin. Not filmed.

Not fixable here, named:
- 90 of Shortcuts' 972 symbols are its own drawings with no SF Symbol and are not shown, so the sections that hold them
  (Objects, Symbols, and all of People, which is left out) are shorter than Shortcuts': People's 21 (faces, Memoji,
  hand signs, Person Giving Speech, Person Run Motion, Noise Cancellation, Transparency), Objects' 26 (Calculator,
  Music Beamed Eighth Notes, the animals, Cartoon Hearts, Fruit, Alien, Ghost, Robot, Skull, Pile Of Poop, Rocket) and
  Symbols' 43 (Podcasts, AirDrop, True Tone, Appearance, Quicknote, Bluetooth, Wallet, Macintosh Classic, Satellite,
  the USB, HDMI, Thunderbolt, Ethernet, VGA and FireWire ports, File Vault, Vaccination Card, App Store, CarPlay,
  Apple Cash and the Apple app marks). The full list is `docs/research/shortcuts-icons/choose-icon-iphone-27.2.tsv`,
  rows marked `none`.
- The microphone in the field (REL-56/57: private).
- REL-58's own symbols: at the end of each section (Maps 22 against 20, so the first screen's third row starts where
  Shortcuts' Devices title stands) and after Shortcuts' in a search ("star": Shortcuts 6, of which Face With Starry
  Eyes is its own drawing; Cutling Shortcuts' 5 and its own Wand And Stars and Moon Stars). Moving them into
  sections of their own after Shortcuts' would make every section's start match; that needs new section titles in 76
  languages and is the owner's call.
- The menu's third row (Move in Shortcuts, Pin in Cutling) and the lifted preview's size are the grid's, not Choose
  Icon's.

To film once the integration build exists (`ci/job.sh <label> <light|dark> <build> CardRevampShotsUITests
ShortcutsDragComparisonUITests/testShortcutsMenuAndChooseIcon ChooseIconWalkUITests SearchFieldFilmUITests` per seat:
iPad, iPhone 18 Pro Max and iPhone Duo, light and dark), then `ci/proof.py REL-4`, `REL-6`, `REL-59` and `REL-5`
rebuild the sheets. The app logs the keyboard and sheet frames under the category ChooseIcon; the job keeps them as
`choose-icon.log`.

## REL-3 and REL-17: the zoom

Second pass, 4 December from 15:50: `CardProofFilmUITests` (XCUITest) on iPhone 18 Pro Max, iPad and Duo, light and dark,
and `cards2/axe-job.sh` (the same steps with AXe's touches) on iPad, light and dark, all on the build of main at
bd338a4 (`builds/cutling/cards-1796364781`). The queue keeps no iPhone 17 (`KEPT_SIMULATOR` in the queue's `queue.ts`), so
the iPhone runs are on iPhone 18 Pro Max. The Mac's load average was 15 to 790 through these runs.

The XCUITest film's Cutling half failed on all three devices: the card it found was the copy button's 44 pt frame, so
"open the card" copied instead (fixed in `CardProofFilmUITests.swift`: the card is now the grid cell that holds the first
copy button). Its Shortcuts half is good and is the reference below.

Shortcuts' tile zoom (ms after the first moving frame: 90 %, still; longest gap between frames):

| Device, look | Open 1 | Open 2 | Close 1 | Close 2 |
|---|---|---|---|---|
| iPhone 18 Pro Max, light | 177, 325; 32 | 268, 405; 18 | 232, 285; 17 | 231, 293; 23 |
| iPhone 18 Pro Max, dark | 125, 345; 20 | 127, 348; 20 | 207, 284; 14 | 207, 292; 18 |
| Duo, light | 275, 406; 31 | (too few frames) | (load spike: 49 ms gaps) | 188, 361; 28 |

Cutling's card zoom on iPad (AXe film):

| Look | Open 1 | Open 2 | Close 2 |
|---|---|---|---|
| light | 286, 406; 55 | 78, 107; 30 | 203, 346; 17 |
| dark | 110, 200; 45 | 155, 236; 19 | 200, 278; 17 |

Differed (REL-17): Cutling's open drops frames as it starts, gaps of 43, 30, 28 ms (light) and 45, 42 ms (dark) in its
first frames, where Shortcuts' first frames come 10 to 32 ms apart; the close does not (at most 17 ms). Not on one device:
Shortcuts on iPad opens a tile in its detail column with no zoom, and Cutling on iPhone and Duo is not filmed yet. The
first frames of the open are where the editor is built; the editor's files were outside this pass.

Not proved (REL-3): the AXe film reached the editor and Choose Icon but found no search field by its identifier
(`iconSearch`), so no icon was changed; `axe-job.sh` now also tries the field's label and the heart by `heart.fill`,
`heart` and `Heart`, and keeps a shot of each step.

## REL-4 and REL-16: the menu, its lifted preview, Choose Icon

Runs: `CardRevampShotsUITests`, `ShortcutsDragComparisonUITests/testShortcutsMenuAndChooseIcon` on iPad Air 13-inch (M4),
light (ticket t1796349518416-f687) and dark (t1796351594025-fb03); a hand-driven lease for the colour ring
(t1796353496699-0e96).

Matched on iPad (Shortcuts | Cutling):
- Menu panel 224.0 x 375.0 pt | 224.0 x 375.0 pt, corner fit 26.6 | 26.5.
- Gap from the lifted preview to the menu 20.0 | 20.0 pt; the menu's left edge on the preview's left edge in both; the
  dimmed ground's median grey 195.3 | 195.3.
- Tile and card corner at rest: fit 24.7 | 24.7. Lifted: 29.3 | 28.6, each its own rounded shape on the dimmed ground,
  no square or differently shaded corner (REL-16).
- Choose Icon: sheet place and size, close button, icon tile 89.5 | 89.0 pt at (467.5, 425.0), 15 colour wells 48 pt
  across at a 65.14 pt pitch, both white cards 548 pt wide at x 238, search field 516 x 44 pt at x 254, magnifier
  19.5 pt, first title "Maps" 48.0 x 17.5 pt in #000000, ten symbols a row in #8E8E93 with the same centres.

Differed on iPad:
- Lifted preview's size: Shortcuts' tile grows x1.153 (157 x 112 to 181 x 129 pt), Cutling's card x1.138 (189 x 140.5
  to 215 x 159.5 pt). The card is larger than the tile to begin with.
- Menu's third row from the bottom: Move in Shortcuts, Pin in Cutling.
- Everything in Choose Icon below the icon tile sits 0.5 pt (one pixel) higher in Cutling: wells 624.0 against 624.5,
  colour card 578.0 against 578.5, search field 775.0 against 775.5, title 845.0 against 845.5.
- Selected colour: Shortcuts opens with the current colour ringed (3.0 pt ring, #0088FF, 60 pt across). Cutling opens
  with no well ringed although the card is the fifth well's green; after a well is tapped its ring is 3.0 pt, #00BE86
  (Cutling's green, not blue), 58 pt across.
- Search field fill #EDEDED in Shortcuts, #EFEFF0 in Cutling.
- Placeholder "Search Symbols" 127.0 pt wide in Shortcuts, 124.0 pt in Cutling.
- Microphone at the field's right end in Shortcuts (15.5 x 21.5 pt), none in Cutling (REL-56/57).
- Symbol sizes: bicycle 33.0 pt wide in Shortcuts, 42.5 in Cutling; six more of the first twenty differ by 0.5 to 1.0 pt.
- Maps holds 20 symbols in Shortcuts and 22 in Cutling, so Cutling's third row starts where Shortcuts' "Devices" title is.
- 3.3 % of the sheet's pixels differ by more than 24 levels (the red map on the sheet).

Dark on iPad shows the same differences (no ring, no microphone, third Maps row); it was read by eye, not measured.

iPhone 17 and iPhone Duo: queued again (see the top).

## REL-5 and REL-58: sections and symbols

Runs: `ChooseIconWalkUITests` on iPad (t1796351593935-b4a6) for Shortcuts' list; Cutling's list from
`Cutling/ShortcutsSymbolCatalog.swift`; Cutling's running sheet scrolled by hand (t1796353496699-0e96).

Matched: Shortcuts shows 31 sections; Cutling's catalog holds the same 31 in the same order. Of Shortcuts' 972
symbols, 919 are in Cutling under the same name, in the same section, in the same order.

Differed:
- 53 of Shortcuts' symbols are not offered: Devices 6 (TV And Hi-Fi Speaker, Apple Watch Waves, iPhone Radio Waves,
  Apple Watch Side Right, HomePod Mini, HomePod Stereo Pair), Objects & Tools 1 (Wrench Adjustable, the same drawing
  as Wrench), Objects 8 (Music Beamed Eighth Notes, Basketball, Two Cartoon Hearts, Tiger, Monkey, Snake, Dragon,
  Robot), People 11 (Person Giving Speech, Person Run Motion, Transparency and eight faces and gestures), Symbols 27
  (AirDrop, Bluetooth, Macintosh Classic, Satellite, the HDMI, Thunderbolt, USB-C and VGA ports, Thunderbolt, FireWire,
  Ethernet, Vaccination Card, Network Connected To Line Below, App Store, CarPlay, Apple Cash and eleven more Apple
  app marks). These are Shortcuts' own drawings with no SF Symbol.
- Cutling adds 331: 309 inside Shortcuts' sections, Documents (9) after Objects, Layout (13) after Shapes. Both new
  sections are in the running app where the catalog puts them.
- Math draws the square root of x twice (`radicand.squareroot` and the restored `x.squareroot` are one drawing).
- Wide symbols are drawn wider than Shortcuts draws its own: "123" and "Abc" in Text Formatting nearly touch; the
  bicycle is 42.5 pt against 33.0.

Not proved: that the 332 restored symbols are every symbol Cutling ever offered (a comparison with git history, not a
screen). Not walked: Cutling's pages in the running app beyond those on the sheets, because the walk's Cutling half
stops on its first page: after "heart" and the Search key Cutling's field shows no clear button, the test leaves the
word in the field and pages through the results. The test needs to end the search with the round x before it pages.

## REL-6: the search

Run: `ChooseIconWalkUITests` on iPad (t1796351593935-b4a6).

Matched: a tap lifts the sheet, the colours step aside and a round x appears beside the field; with text the field is
458 x 44 pt at x 254 (top 390.0 | 389.5); the clear button is at x 679, 17.5 | 17.0 pt; the Search key is grey when the
field is empty and blue with text; the Search key closes the keyboard and keeps the results.

Differed:
- Focused and still empty, Cutling's field is 42.0 pt lower (389.5 against 347.5) and its icon tile about 20 pt lower.
- Shortcuts' keyboard comes up with Shift on, Cutling's with Shift off.
- The clear button is black in Shortcuts (#000000), grey in Cutling (#BFBFC0).
- After the Search key Shortcuts' field keeps its clear button; Cutling's shows none.
- "star" gives 6 symbols in Shortcuts and 11 in Cutling (Cutling adds Medical ID, an inverted wand, a filled Moon
  Stars, Go To Start, Play and Home, and lacks Face With Starry Eyes); "heart" gives 7 and 9.
- The placeholder is 124.5 pt wide in Shortcuts and 121.5 pt in Cutling in this state.

Not settled: in this run Shortcuts' clear tap after "star" also ended its search, while in the film below the same
tap after one letter left the field focused. Cutling stayed focused both times.

## REL-59: the search field's motion

Run: `SearchFieldFilmUITests` on iPad (t1796351593935-b4a6), the field's top edge read from every frame of the recording.

| Move | Shortcuts | Cutling |
|---|---|---|
| Rise: field top | 775.5 to 347.5 pt | 775.0 to 389.5 pt |
| Rise: half way, 90 %, at rest | 113 ms, 205 ms, 408 ms | 280 ms, 481 ms, 745 ms |
| Rise: shape | one move; the colours fade as the field rises | three stages: the sheet rises with the colours still shown and stops near 578 pt (about +300 ms), then the colours go and the field steps to 469, 424 and 390 |
| Fall: field top | 347.5 to 733.5 pt | 389.5 to 775.0 pt |
| Fall: half way, 90 %, at rest | 116 ms, 230 ms, 426 ms | 192 ms, 310 ms, 598 ms |

Shortcuts' field ends its fall 42 pt above where it started; Cutling's returns to where it started.

The first iPad run (t1796349518416-f687) failed Cutling's half: "No Choose Icon or Edit in the card's menu". The
second run passed; the Mac's load was above 200 during the first.

## REL-10, REL-18, REL-21: the copy button

Second pass (the runs above). Presses by AXe's touch (`touch --down --up --delay 0.35`, then 0.06) on iPad, and by
XCUITest on iPhone 18 Pro Max and Duo. On the loaded Mac neither tool's touch-down time can be tied to a frame (one AXe
tap took 10.6 s to return and its frames came 3.8 s after that), so a press is read from its first dimmed frame and
nothing below times finger-to-glyph. Shortcuts' shortcut did not run in these films (no check), so its check is the one
from the first, hand-driven iPad film (frames kept in the session's `cards2/frames/s-run`).

Matched (REL-18), Shortcuts | Cutling:
- At rest, iPad light: circle 29.0 | 29.0 pt; circle `#A570E4` on the tile's `#935ED2` | `#46D96B` on the card's own
  `#34C759`, a lift of 18.2 | 18.0 levels on every channel; glyph `#FFFFFF` | `#FFFFFF`, 10.0 x 11.5 | 10.0 x 12.0 pt.
  Dark: `#9866D3` on `#8654C1` | `#42E36A` on `#30D158`, 18.2 | 18.0. iPhone 18 Pro Max light: 28.8 | 29.0 pt, lift 18.1 |
  18.0, glyph 10.3 x 11.7 | 10.0 x 12.0 pt.
- Pressed: glyph at 0.83 | 0.80 (light) and 0.84 (dark) of its rest contrast, circle's lift at 0.73 | 0.76 and 0.83.
- Lifted, back to rest: 50 % at 103 to 145 ms | 88 to 125 ms, 90 % at 220 to 298 | 177 to 243 ms after the last pressed
  frame (six films of Cutling, four of Shortcuts); both fit an ease-out of about 0.3 s. The spread within each app is
  wider than the gap between them.

Matched (REL-21): one glyph or none in every changed frame; the check draws on along the same curve (share drawn at
200 ms: 0.87 | 0.79 to 0.84); it fades on a straight line in 189 | 181 to 194 ms; the glyph is back whole in the next
frame in both.

Differed (REL-21) in the build filmed: from the check's first stroke to its fade, 846 ms in Shortcuts, 862 to 1,030 ms in
Cutling (eight films). The card's fade waited for the grid to say the card was no longer copied, which reaches the card a
few frames after the card's own steps began. Fixed in `CardView.swift`: the card's own steps now hold the check
`CopyTiming.check` (830 ms) from its first stroke and then fade; the grid's "copied" only feeds VoiceOver. Not filmed yet.

Not matched yet in the sheets: the circle's edge sits 14.4 pt from the tile's top in Shortcuts and 16.0 pt from the
card's top in Cutling (15.8 and 16.0 from the right); Shortcuts' figure is from the tile cell's frame, which may not be the
tile's drawn edge, so this one is unread rather than a difference.

## Changed on the shared simulators, and put back

- iPad: appearance set to dark and back to light in two leases (read back `light`). Siri services switched on with
  `simslim enable <udid> siri` and the slim set restored with `simslim on`, which rebooted that simulator once.
- iPad, not put back: Shortcuts' "New Shortcut 2" now holds one action, Wait 1 second. Shortcuts' library on that
  simulator showed its tiles in a narrower layout after the editor was opened.
- iPad: the Bank Account card's colour was tapped to blue and back to green in Choose Icon; the app reseeds on its
  next test launch.

## Not filmed

- iPhone 17 and iPhone Duo (queued, see the top). Until they land, REL-3 and REL-17 have no Shortcuts zoom beside
  Cutling's, and REL-4, REL-16, REL-6 and REL-59 stand on iPad alone.
- Reduced motion, on any device. Dark was filmed for the menu, Choose Icon and the buttons at rest on iPad only.
- The zoom and the search field's motion were timed while the Mac's load average was between 10 and 100; each pair
  shares one run, so the comparison holds, the absolute milliseconds less so.

## To finish when the two runs land

The scripts are in the session's scratch folder `proof64/` (`windows.txt` lists the recording and window of every frame
folder the sheets use; the frames themselves were deleted after the sheets were built):
1. `python3 vid.py marks runs/iphone17-portrait` and `python3 clusters.py runs/iphone17-portrait/run.mp4` give the
   recording times of Shortcuts' "open tap" and "close tap" and Cutling's "edit tap", "close tap" and "close after icon
   change"; check first that the recording's times run forward (`gen/<run>.pts` as made for the others: the first
   iPhone 17 recording jumped back 3.8 s once).
2. `python3 vid.py frames runs/<run> <t0> <t1> frames/<folder>` for each window, add them to `zoom.json`, run
   `rel3.py` (REL-3 and REL-17).
3. `rel4.py` (REL-4, REL-16) and `rel6.py` pick the new shots up by themselves; `rel59.py` needs the four search-field
   windows extracted as `i17p-s-rise`, `i17p-c-rise`, `i17p-s-fall`, `i17p-c-fall` and tracked with `fieldy.py`.
