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
| REL-3 zoom opens and closes from and into the card | **differs**: after an icon change the closing zoom carries the card with its old icon (iPhone 17 and iPad). Against Shortcuts' own zoom: not compared, iPhone run queued | `REL-3.png` |
| REL-17 zoom as smooth as Shortcuts' | **not proved**: Cutling's frames are measured, Shortcuts' zoom is not filmed yet (iPhone run queued) | `REL-17.png` |
| REL-4 menu and Choose Icon on three devices | **differs** on iPad (ten differences below); iPhone 17 and Duo queued | `REL-4.png` |
| REL-16 lifted preview's corners | **match** on iPad (measured in light; dark read by eye from REL-4's dark frames); iPhone 17 and Duo queued | `REL-16.png` |
| REL-5 Shortcuts' symbols and sections | **differs**: 53 of Shortcuts' 972 symbols are not offered; wide symbols are drawn larger | `REL-5.png` |
| REL-6 search behaviour | **differs** on iPad in six ways | `REL-6.png` |
| REL-58 every symbol Cutling ever offered | Documents and Layout are in the running app; **one duplicate drawing** in Math; the git-history claim is not something a screen proves | `REL-58.png` |
| REL-59 search field's motion | **differs** on iPad: Cutling's rise takes 745 ms in three stages, Shortcuts' 408 ms in one; the fall 598 ms against 426 ms | `REL-59.png` |
| REL-10 tap opens the editor, the button copies | **match** on iPad for what was filmed (tap opens with the zoom, the button copies and shows a check); the walkthrough was not run | `REL-10.png` |
| REL-18 copy button's colour, pressed look, feedback | **differs**: size, colour, pressed strength, what happens on lifting | `REL-18.png` |
| REL-21 copy glyph and check never together | **match** to its own done-when (57 of 57 changed frames show one glyph or none); its timing differs from Shortcuts' | `REL-21.png` |

iPhone 17 and iPhone Duo are not on the sheets yet. Three tries failed for reasons outside the app: the first iPhone 17
run filmed Shortcuts sideways (the seat had been left in landscape by `TrackpadFadeFilmUITests.swift:30`, which sets
landscape and never sets portrait back); the first Duo run's test runner crashed before any test while the Mac's load
average was 850; the second iPhone 17 run was ended by the queue as idle because the job's own script held back its
output. Both are queued again: iPhone 17 as t1796361564122-5045, Duo as t1796362388421-1204. Their shots, log and
recording land in the scratch folders `proof64/runs/iphone17-portrait` and `proof64/runs/duo-portrait`.

## REL-3 and REL-17: the zoom

Runs so far: `CardRevampShotsUITests` on iPhone 17 (t1796349518380-e0e1, Cutling's half; portrait) and iPad
(t1796349518416-f687); the card tapped by hand on iPad (t1796350632243-44b0).

Differed (REL-3, "the card as it now is after an edit"): the test changes the card's icon from a star to a heart in the
editor and goes back. The editor's Choose Icon row shows the heart, but the card the editor closes into is drawn with
the star in every frame of the zoom: iPhone 17, 17 frames over 180 ms (recording times 110.995 to 111.175 s), heart on
the card at 111.250 s; iPad, frames 216.893 to 217.015 s, heart at 217.050 s. The zoom lands on the card as it was,
then the icon swaps.

Matched to the card's own words: the editor opens out of the card and closes into it with rounded corners on iPad
(tapped) and iPhone 17 (Edit in the menu).

Cutling's own numbers, no Shortcuts beside them yet:
- iPad, card tapped: half of the change at 121 ms, 90 % at 216 ms, still at 300 ms; ms between frames 43, 40, 38, 32,
  22, 16, 25, 17, 15, 15, 18, 19 (the first four frames come at about 25 a second).
- iPad, Back: 90 % at 257 ms, still at 399 ms; 34 frames, none more than 23 ms after the one before.
- iPhone 17, Edit in the menu: 90 % at 325 ms, still at 454 ms; ms between frames 32, 33, 34, 23, 23, 17, 20, 20, 22,
  26, 24, 25, 26, 24, 25, 23, 23, 19, 15 (5 of 19 longer than 25 ms).

Against Shortcuts: not compared yet. Shortcuts has no zoom on iPad (a tile opens in a column). Its iPhone zoom was
filmed sideways in the first run (the simulator had been left in landscape) and the frames of that stretch are too few
to read (the Mac's load was above 100); the portrait run is queued as t1796361564122-5045, the Duo as
t1796362388421-1204.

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

Run: a hand-driven lease on iPad (t1796351023591-481d), one screen recording, the buttons pressed through the
simulator's touch input. Shortcuts' tile ran a shortcut holding one action, Wait 1 second (an empty shortcut shows an
alert instead of a check). Running a shortcut needs the simulator's Siri services, which the queue's slim simulator
has off: they were switched on for this lease and the slim set put back after it.

Matched:
- A tap on the button acts (copies, runs); a tap elsewhere on the card or tile opens it (REL-10).
- Finger down dims the glyph within one frame in both.
- A long hold that starts on the button lifts the card or tile and opens its menu in both, and neither copies or runs.
- The check draws on from its left end in both, 13.5 x 13.0 pt in Cutling and 13.5 x 12.5 pt in Shortcuts.
- Never two glyphs in one frame, in either app (REL-21: 57 of Cutling's 57 changed frames show one glyph or none).
- The circle's edge is 16 pt from the card's top and right edges, 15.5 pt in Shortcuts.

Differed:
- Circle 36.0 pt across in Cutling, 29.0 pt in Shortcuts. Glyph 15.5 x 19.0 pt against 10.5 x 12.0 pt.
- Colour: Shortcuts draws a white glyph on a circle of the tile's own colour lightened (#9D67DC on #935CD2). Cutling
  draws a grey glyph (#838387) on a grey circle (#EEEDF1) on the white card; the card's colour is not used. The card's
  plan line says "in the card's colour on a tinted circle"; the code comment in `CardView.swift` says neutral greys.
- Pressed: Shortcuts' glyph drops to 0.80 of its rest contrast and its circle darkens with it (157,103,220 to
  152,99,216). Cutling's glyph drops to 0.50 and its circle stays. `CardView.swift:382` says Shortcuts fades to half;
  the frames say 0.80.
- On lifting, Shortcuts eases the glyph back to full over about 380 ms before the run begins; Cutling's dimmed glyph
  shrinks and fades straight into the check.
- Check: draws on in about 215 ms in Cutling, 280 ms in Shortcuts; stays about 1,130 ms against 530 ms; fades in about
  135 ms against 170 ms.
- Return: Cutling leaves the circle empty for about 85 ms and grows the copy glyph back over about 165 ms; Shortcuts
  shows play whole in the frame after the check is gone.
- Shortcuts shows a stop square and a filling ring while the shortcut runs; a copy has no such state.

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
