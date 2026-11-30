# Cutling against Apple: measured

Every number below is read by a script from a simulator screenshot, never by eye. Shots are taken at the device's
native resolution (iPhone 18 Pro Max: 1320 x 2868 px, 3x, 440 x 956 pt; iPad Air 13-inch (M4): 2048 x 2732 px, 2x,
1024 x 1366 pt), iOS 27.2 simulator, from the shared device queue, Cutling build `~/Builds/cutling-journey` (has the
`secondarySystemBackground` Try It fill, commit e10691115). Values are points (pixels / scale). A sub-pixel step is
1/3 pt on iPhone and 1/2 pt on iPad, so a difference of one step or less is measurement noise; anything larger is a
real difference.

Scripts: `scripts/sheet.py` (sheet, title, rows, button), `scripts/keyboard.py` (keyboard panel and keys),
`scripts/kbsum.py` and `scripts/shsum.py` print their summaries. Run with
`uv run --with pillow --with numpy --with scipy python scripts/<name>.py <png> <scale>`.

How each number is taken:
- Text sizes: the height of the same capital letter in both shots (both sheets start with "Welcome to", so the W is
  the same glyph). Ink is any pixel more than 60 (sum of RGB) off the background, so a measured height is about 2 px
  (0.67 pt on iPhone) taller than the glyph's true cap height. SF Pro's cap height is 0.705 em, so
  font size = (measured - 0.67) / 0.705.
- Weight: the share of the same glyph's box that is ink (same letter, same size, so more ink is a heavier weight).
- Corner radius: a circle fitted to the left edge of the shape's top rows. Apple and Cutling both draw continuous
  (squircle) corners, so the fit reads above the nominal radius; Cutling's keys, nominally 10, fit at 11.0. Compare
  fit with fit.
- Keyboard panel: the largest connected area of the keyboard backdrop colour. Keys: blobs inside it, each boxed by its
  own fill colour, so a shadow would be read separately (the four pixels under each key are listed).

## iPhone 18 Pro Max

### Keyboard, light

Pair: `shots/iphone/apple-keyboard-light.png` (Apple's English keyboard in Cutling's Try It field) and
`shots/iphone/cutling-keyboard-light.png` (Cutling's keyboard in the same field, the follow-up run). Side by side:
`shots/iphone/pair-keyboard-light.png`.

| Property | Apple | Cutling | Difference | Set in Cutling |
|---|---|---|---|---|
| Keyboard panel height (backdrop top to screen bottom) | 346.0 | 368.0 | +22.0 taller | `KeyStyle.keyboardHeight`, `CutlingKeyboard/KeyboardViewController.swift:1100-1104` (grid 180 at :1094, key 44 at :1081, spacing 6 at :1125) |
| Panel top (y on screen) | 610.0 | 588.0 | -22.0 (higher) | same |
| Panel height right after switching, first run only | 346.0 | 385.0 (top 571.0) in `shots/iphone/cutling-keyboard-light-first-run.png`, 2 s after the switch; 368.0 in every later shot (both runs, light and dark, Try It before and after typing) | +17.0 more for a moment | the input view's height before `heightConstraint` settles, :474 and :575 |
| Panel colour | #E2E3E8 | #E2E3E8 | none (iOS draws it) | - |
| Panel top corner fit | 27.67 | 27.67 | none (iOS draws it) | - |
| Panel side inset | 0 / 0.67 | 0 / 0.67 | none | - |
| Key height (bottom row) | 45.0 | 44.0 | -1.0 | `KeyStyle.keyHeight`, `KeyboardViewController.swift:1081` |
| Letter key width | 37.33 | no letter keys | - | - |
| Bottom row widths | 123: 102.0, space 210.67, return 102.33 | delete 52.0, add 52.0, space 214.0, return 92.0 | return -10.33; side keys are 52 against Apple's 102 | `smallKeyWidth` :1116 (52), return 92 in `bottomRowWidths` :1701-1704 |
| Gap between keys, across | 6.0 | 6.0 | none | `keySpacing` :1125 |
| Gap between key rows | 11.0 | 178.0 grid to bottom row (one card, the rest of the grid empty) | Apple's rows are 11 apart; Cutling's grid and bottom row are set 6 apart in code (`VStack(spacing: keySpacing)` :1422) | :1422 |
| Key edge to panel side | left 6.67, right 5.67 | left 6.0, right 5.33 | -0.67 / -0.33 | `KeyStyle.horizontalPadding` :1068 (6) |
| Panel top to first key row | 51.0 (suggestion bar above the keys) | 5.0 (first cutling; 23.33 when the top row shows) | -46.0 | grid's own top inset, `CutlingKeyboard/CutlingKeyGrid.swift:133` and the hidden top row's place in `shownGridHeight` :1414-1416 |
| Last key row bottom to globe row top | 28.67 | 23.67 | -5.0 (Cutling's bottom row sits 5 pt lower) | `.padding(.bottom, 2)` :1461 with the panel height above |
| Bottom key row top (y) | 829.0 | 835.0 | +6.0 lower | same |
| Key fill | #FFFFFF | #FFFFFF | none | `UIColor.keyBackground` :46-50 |
| Key shadow (4 px under a key) | none: #E2E3E8 x4 | none: #E2E3E8 x4 | none | - |
| Key corner (fit) | 8.5 | 11.0 | +2.5 rounder | `KeyStyle.cornerRadius = 10`, :1067 |
| Globe key centre | (42.5, 915.8), size 26.33 | (42.5, 915.8), size 26.33 | none: iOS draws it under both keyboards | - |
| Dictation key centre | (397.4, 915) | (397.4, 915) | none | - |

### Sheet, light

Apple: `shots/iphone/apple-reminders-welcome-light.png` (Welcome to Reminders) and
`shots/iphone/apple-passwords-welcome-light.png` (Welcome to the Passwords App), first launches on this simulator.
Calendar showed no What's New on iOS 27.2 (it opened on its day view), so Reminders and Passwords are the references.
Cutling: `shots/iphone/cutling-setup-welcome-light.png` (setup guide's first page) and
`shots/iphone/cutling-whatsnew-light.png` (What's New, `-WHATSNEW_MOCK new`). All four side by side:
`shots/iphone/pair-sheets-light.png`. Positions are screen points; the sheet starts at y 62.0 in all four.

| Property | Apple (Reminders / Passwords) | Cutling (welcome / What's New) | Difference | Set in Cutling |
|---|---|---|---|---|
| Sheet top, side inset, width | 62.0, 0, 440.0 | 62.0, 0, 440.0 | none (iOS) | - |
| Sheet corner (fit) | 39.0 / 39.0 | 39.0 / 39.0 | none (iOS) | - |
| Sheet colour | #FFFFFF | #FFFFFF | none | `.background(Color(.systemBackground))`, `AppleSheet.swift:98` |
| Title size (height of its W; font size) | 16.0 / 16.0, so 22 pt (Title 2) | 20.33 / 20.0, so 28 pt (Title 1) | +4.3 cap height, +6 pt font | `.font(.title.bold())`, `Cutling/AppleSheet.swift:172` |
| Title weight (ink share of the W) | 0.534 / 0.534, bold | 0.523 / 0.539, bold | none | :172 |
| Title cap top (y) | 147.67 / 250.33 (under the app icon) | 150.67 / 124.67 | welcome +3.0, What's New -23.0 against Reminders | `topPadding` 8 under an inline bar (`setupPageTopPadding`, `Cutling/SetupPages.swift:17`) for the guide; 56 for What's New, `AppleSheet.swift:138` and :74 |
| Title left (x of the W) | 38.67 / 38.67 | 36.67 / 36.67 | -2.0 | `.padding(.horizontal, 36)`, `AppleSheet.swift:73` |
| Subtitle | none in either Apple sheet | What's New: 22 pt regular (T height 16.0), #8A8A8E, two lines | Apple shows no subtitle line | `.font(.title2)`, `AppleSheet.swift:176`; text at :283 |
| Title cap top to first row title top | 51.0 / 50.33 | 59.33 / - | +8.3 | `.padding(.bottom, 28)`, `AppleSheet.swift:69` |
| Row title | 17 pt semibold: E 12.0 high, ink 0.639 | 17 pt semibold: E 12.0 high, ink 0.639 | none | `.font(.headline)`, :195 |
| Row detail colour and line pitch | #8A8A8E, 22.0 | #8A8A8E, 22.0 | none | :197 |
| Row title top to detail top | 22.33 / 22.67 | 21.67 / 22.67 | none (within 1 px) | `VStack(spacing: 2)`, :194 |
| Row pitch (last detail line top to next row title top) | 42.0 / 36.0 | 46.0-47.0 / 46.0-47.0 | +4 to +5 against Reminders, +10 to +11 against Passwords | `VStack(spacing: 26)`, `AppleSheet.swift:154` |
| Icon size | carrot 33.33 x 33.33, people 34.0 x 22.67, grid 40.0 x 37.67 / 34.67 x 22.33, 16.0 x 23.0, 29.0 x 24.0 | 29.33 x 30.67, 36.67 x 29.67, 20.0 x 28.67 | Apple's are drawn per app; Cutling's single glyphs at 30 pt sit about 3 pt smaller than Reminders' | `.font(.system(size: 30))`, :190 |
| Icon centre x | 62.0 (Reminders) / 61.8-64.3 | 56.0 | -6.0 | `.frame(width: 40)` :192 starting at x 36 (:73) |
| Icon colour | each app's own multicolour symbols | Cutling green (`.tint`) | different by design of each app | :191 |
| Row text left (x) | 97.0 / 87.0 | 93.0 | -4.0 against Reminders, +6.0 against Passwords | 36 + 40 + 16 = 92, `HStack(spacing: 16)` :188 |
| Button height | 53.33 / 51.67 | 55.67 | +2.3 / +4.0 | `.padding(.vertical, 10)` around `.headline`, `AppleSheet.swift:214-216`, in `.glassProminent` :227 |
| Button shape | capsule (edge offsets 15.0, 7.33, 3.67, 1.33 at 5/15/25/35 % height) | capsule (16.0, 8.0, 4.0, 1.33) | none | :227 |
| Button left and right inset | 37.33 | 35.33 | -2.0 | `.padding(.horizontal, 36)`, `AppleSheet.swift:94` |
| Button bottom to sheet bottom | 37.33 | 45.33 | +8.0 (Cutling's sits higher) | `.padding(.bottom, 12)` :95 on top of the safe area |
| Button colour | #0088FE (system blue) | #00BE86 (brand green) | Apple tints with the app's accent; Cutling's accent is green | `.tint(.brandGreen)`, :227 |
| Button label | 17 pt semibold, cap 13.0, white | 17 pt semibold, cap 13.33, white | none | `.font(.headline)` :214 |
| Button label top gap | 19.67 / 19.0 | 21.0 | +1.3 / +2.0 | :216 |

### Text field on the sheet, light

Apple shows no field on a welcome sheet, so the reference is Apple's own field on a white page: the search field in
Shortcuts (`shots/iphone/apple-shortcuts-search-field-light.png`). Cutling: the Try It field
(`shots/iphone/cutling-try-it-light.png`). Side by side: `shots/iphone/pair-field-light.png`.

| Property | Apple (Shortcuts search) | Cutling (Try It) | Difference | Set in Cutling |
|---|---|---|---|---|
| Fill on a #FFFFFF page | #EFEFF0 (tertiarySystemFill: 118,118,128 at 12 %) | #F2F2F7 (secondarySystemBackground) | +3, +3, +7 (Cutling's is lighter and bluer; contrast against white is 1.149:1 for Apple and 1.116:1 for Cutling) | `.background(Color(.secondarySystemBackground), ...)`, `Cutling/SetupFlows.swift:127` |
| Height | 44.0 (one line) | 70.33 (two lines, `lineLimit(2...4)`) | +26.3 | `.lineLimit(2...4)` :123, `.padding(14)` :124 |
| Corner | capsule (radius 22) | 16, continuous | different shape | `RoundedRectangle(cornerRadius: 16, ...)` :127 |
| Side inset | 20.0 | 36.0 | +16.0 | page padding `AppleSheet.swift:73` |

## iPad Air 13-inch (M4)


### Sheet, light

Apple: `shots/ipad/apple-reminders-welcome-light.png` and `shots/ipad/apple-passwords-welcome-light.png`. Cutling:
`shots/ipad/cutling-setup-welcome-light.png` and `shots/ipad/cutling-whatsnew-light.png`. All four side by side:
`shots/ipad/pair-sheets-light.png`. x values are measured from the sheet's own left edge; y values from the sheet's top.

| Property | Apple (Reminders / Passwords) | Cutling (welcome / What's New) | Difference | Set in Cutling |
|---|---|---|---|---|
| Sheet size and place | 624 x 786 at (200, 290) / 580 x 660 at (222, 353) | 580 x 660 at (222, 353), both | none against Passwords (iOS form sheet); Reminders sets its own larger size | - |
| Sheet corner (fit) | 33.0 / 33.0 | 33.0 / 33.0 | none (iOS) | - |
| Title size (height of its W; font size) | 16.0 / 16.0, so 22 pt | 20.5 / 20.0, so 28 pt | +6 pt font | `AppleSheet.swift:172` |
| Title cap top from sheet top | 76.0 / 212.5 (under the app icon) | 78.5 / 62.5 | welcome +2.5, What's New -13.5 against Reminders | `setupPageTopPadding` `SetupPages.swift:17`; 56 at `AppleSheet.swift:138` |
| Title left from sheet edge | 88.5 / 88.5 | 36.5 / 36.5 | -52.0 | `.padding(.horizontal, 36)`, `AppleSheet.swift:73` (one value for every width) |
| Title cap top to first row title top | 50.5 / - | 59.0 / - | +8.5 | `.padding(.bottom, 28)`, :69 |
| Row title, detail colour and pitch | 17 pt semibold, #8A8A8E, 22.0 | 17 pt semibold, #8A8A8E, 22.0 | none | :195, :197 |
| Row pitch (last detail line top to next title top) | 42.0-42.5 / 36.0-36.5 | 46.5-47.5 / 46.5 | +4.5 to +5 against Reminders | `VStack(spacing: 26)`, :154 |
| Icon column (x from sheet edge, centre) | 92-132, centre 112 / 97-131.5, centre 114 | 38-74.5, centre 56 | -56 | :192 inside :73 |
| Row text left from sheet edge | 147.0 / 137.5 | 93.0 | -54.0 / -44.5 | :188 inside :73 |
| Button width and side inset | 327.0, 148.5 / 405.0, 87.5 | 509.0, 35.5 | +182 / +104 wider; inset -113 / -52 | `.frame(maxWidth: .infinity)` :215 with `.padding(.horizontal, 36)` :94 |
| Button height | 53.0 / 51.5 | 55.5 | +2.5 / +4.0 | :214-216 |
| Button bottom to sheet bottom | 37.5 / 37.5 | 11.5 | -26.0 (Cutling's sits low in the sheet) | `.padding(.bottom, 12)` :95; the form sheet has no bottom safe area |
| Button shape | capsule | capsule | none | :227 |
| Button colour | #0088FE | #00BE86 | app accent | :227 |
| Button label top gap | 19.0 / 18.5 | 20.5 | +1.5 / +2.0 | :216 |

### Text field, light and dark

The Try It field on iPad is filled #F2F2F7 on a #FFFFFF sheet, as on iPhone (`shots/ipad/cutling-try-it-light.png`).
In dark (`shots/iphone/cutling-try-it-dark.png`, `shots/ipad/cutling-try-it-dark.png`) the sheet is #1C1C1E and the
field #2C2C2E on both. Apple's reference field fill is tertiarySystemFill: measured #EFEFF0 on white in light (iPhone
table above). No Apple field on a dark sheet was shot in this run, so the dark reference is not measured here.

### Keyboard, light

Pair: `shots/ipad/apple-keyboard-light.png` and `shots/ipad/cutling-keyboard-light.png`, side by side in
`shots/ipad/pair-keyboard-light.png`. Both in Cutling's Try It field, same run.

| Property | Apple | Cutling | Difference | Set in Cutling |
|---|---|---|---|---|
| Keyboard panel height | 402.0 | 476.0 | +74.0 taller | `KeyStyle.keyboardHeight` `KeyboardViewController.swift:1100-1104` (iPad: key 64 :1074, grid 240 :1087, spacing 8 :1122) |
| Panel top (y) | 964.0 | 890.0 | -74.0 | same |
| Panel colour | #DADCE1 | #DADCE1 | none (iOS) | - |
| Panel top corner fit | 27.75 | 27.75 | none (iOS) | - |
| Shortcut bar (undo, redo, paste) | top 978.5 | top 904.5 | iOS draws it over both; moves with the panel | - |
| Key height, letter rows | 61.0 (number row 45.5) | 64.0 (bottom row) | +3.0 | `keyHeight` iPad, :1074 |
| Gap between keys, across | 7.0 | 8.0 | +1.0 | `keySpacing` iPad, :1122 |
| Gap between key rows | 7.0 | 8.0 in code between grid and bottom row (:1422) | +1.0 | :1122, :1422 |
| Key edge to panel side | left 3.5, right 3.0 | left 6.0, right 5.5 | +2.5 | `KeyStyle.horizontalPadding` :1068 (one value for both idioms) |
| Last key row bottom to panel bottom | 24.0 | 22.0 | -2.0 | `.padding(.bottom, 2)` :1461 and the panel height |
| Bottom row top (y) | 1281.0 | 1280.0 | -1.0 | - |
| Bottom row widths | globe 93.5, .?123 93.5, mic 94.0, space 411.5, .?123 145.0, hide 144.5 | globe 72.0, delete 72.0, add 72.0, space 672.0, return 92.0 | globe -21.5; Apple's iPad has no return in the bottom row (return is 101.5 wide in the second row) | `smallKeyWidth` iPad 72 :1109, return 92 :1704 |
| Globe key | a key at the bottom left: x 3.5, w 93.5, centre (50.25, 1311.5) | Cutling's own key: x 6.0, w 72.0, centre (42.0, 1312.0) | centre -8.25 across, +0.5 down | globe in `bottomRowKeys` :1709-1720 |
| Key fill | #FEFFFF | #FFFFFF | 1 in red | `UIColor.keyBackground` :46-50 (white 1.05 at 75 %) |
| Key shadow | none (4 px under: #DADCE1) | none | none | - |
| Key corner (fit) | 13.0 | 11.5 | -1.5 (Apple's iPad keys are rounder) | `KeyStyle.cornerRadius` :1067 (one value for both idioms) |

### Keyboard, dark

Pair: `shots/ipad/apple-keyboard-dark.png` and `shots/ipad/cutling-keyboard-dark.png`, side by side in
`shots/ipad/pair-keyboard-dark.png`. Every size above repeats exactly in dark (panel 402.0 against 476.0, keys 61.0
against 64.0, gaps 7.0 against 8.0, margins 3.5 against 6.0). What changes:

| Property | Apple | Cutling | Difference | Set in Cutling |
|---|---|---|---|---|
| Panel colour | #202020 | #202020 | none (iOS) | - |
| Key fill | #444444 | #424242 | 2 darker in each channel | `UIColor.keyBackground` dark: white 145/255 at 30 %, `KeyboardViewController.swift:48` |
| Key shadow | none (#202020 under) | none | none | - |
| Key corner (fit) | 13.25 | 11.75 | -1.5 | :1067 |

## iPhone 18 Pro Max, keyboard, dark

Pair: `shots/iphone/apple-keyboard-dark.png` (Apple's keyboard in the Try It field, dark) and
`shots/iphone/cutling-keyboard-dark.png`, side by side in `shots/iphone/pair-keyboard-dark.png`. Every size repeats
the light table exactly (panel 346.0 against 368.0, keys 45.0 against 44.0, gaps 6.0, Apple's rows 11.0 apart,
Cutling's bottom row 5.0 lower against the globe row). What changes:

| Property | Apple | Cutling | Difference | Set in Cutling |
|---|---|---|---|---|
| Panel colour | #222223 | #222223 | none (iOS) | - |
| Key fill | #464646 | #434344 | -3, -3, -2 (Cutling's keys are darker) | `UIColor.keyBackground` dark: white 145/255 at 30 %, `KeyboardViewController.swift:48` |
| Key shadow | none (#222223 under) | none | none | - |
| Key corner (fit) | 8.83 | 11.33 | +2.5 | :1067 |
| Globe and dictation | (42.5, 915.8) and (397.4, 915) | same | none (iOS) | - |

## Every difference, with where Cutling sets it

Numbers are Apple's then Cutling's. iPhone is the 18 Pro Max, iPad the Air 13-inch (M4). Lines are as of commit
e10691115.

Keyboard (`CutlingKeyboard/KeyboardViewController.swift`):
1. Keyboard height. iPhone panel 346 against 368 (+22); iPad 402 against 476 (+74). `KeyStyle.keyboardHeight` :1100-1104,
   from `gridHeight` :1084-1095 (180 iPhone, 240 iPad), `keyHeight` :1071-1082 and `keySpacing` :1119-1126.
2. Right after a switch on the first run the iPhone keyboard stood 385 tall (17 more) before settling at 368
   (`shots/iphone/cutling-keyboard-light-first-run.png`). Height set at :474 from :575.
3. Key height. iPhone 45 against 44 (`keyHeight` :1081); iPad 61 against 64 (:1074).
4. Gap between keys. iPhone 6 against 6 (equal); iPad 7 against 8 (`keySpacing` :1122).
5. Gap between key rows. Apple 11 (iPhone) and 7 (iPad); Cutling's grid and bottom row are `keySpacing` apart
   (`VStack(spacing: keySpacing)` :1422), 6 and 8.
6. Key edge to panel side. iPhone 6.67 / 5.67 against 6.0 / 5.33 (-0.67 / -0.33); iPad 3.5 / 3.0 against 6.0 / 5.5 (+2.5).
   `KeyStyle.horizontalPadding = 6` :1068, the same for both idioms.
7. Bottom row position. iPhone: Apple's last row ends 28.67 above the globe row, Cutling's 23.67 (5 lower). iPad: Apple's
   ends 24 above the panel bottom, Cutling's 22. `.padding(.bottom, 2)` :1461 under the keyboard height above.
8. Bottom row widths. iPhone: Apple 123 102 / space 210.67 / return 102.33; Cutling delete 52 / add 52 / space 214 /
   return 92. iPad: Apple globe 93.5, .?123 93.5, mic 94, space 411.5, .?123 145, hide 144.5; Cutling globe 72,
   delete 72, add 72, space 672, return 92. `smallKeyWidth` :1106-1117 (52 iPhone, 72 iPad), return 92 at :1704.
9. Key corner. Fitted radius iPhone 8.5 (light) / 8.83 (dark) against 11.0 / 11.33; iPad 13.0 / 13.25 against
   11.5 / 11.75. One `KeyStyle.cornerRadius = 10` :1067 for both idioms: rounder than Apple's on iPhone, squarer on iPad.
10. Key colour, dark. iPhone #464646 against #434344; iPad #444444 against #424242. `UIColor.keyBackground` dark
    (white 145/255 at 30 %) :48.
11. Key colour, light. iPhone #FFFFFF against #FFFFFF (equal); iPad #FEFFFF against #FFFFFF (1 in red). :49.
12. iPad globe key. Apple's is 93.5 wide at x 3.5, centre (50.25, 1311.5); Cutling's is 72 wide at x 6, centre
    (42.0, 1312.0). Globe key :1709-1720 with width from 8. On iPhone iOS draws the globe under both keyboards at the
    same place.
13. Equal, no change needed: panel colour and corners (iOS draws them), no key shadow on either, iPhone gap between
    keys, iPhone light key colour, iPhone globe and dictation keys.

Sheets (`Cutling/AppleSheet.swift` unless named):
14. Title size. Apple 22 pt bold (W 16.0 high on both devices); Cutling 28 pt bold (W 20.0-20.5). `.font(.title.bold())` :172.
15. Title place. iPhone cap top: Apple 147.67, Cutling welcome 150.67 (+3), What's New 124.67 (-23). iPad from sheet
    top: Apple 76.0, Cutling 78.5 / 62.5. What's New's `topPadding` 56 (:138, :74); the guide's 8 under its inline bar
    (`setupPageTopPadding`, `Cutling/SetupPages.swift:17`).
16. Title and content left inset. iPhone: Apple's title at 38.67, Cutling's 36.67 (-2). iPad: Apple 88.5 from the sheet
    edge, Cutling 36.5 (-52). `.padding(.horizontal, 36)` :73, one value for both widths.
17. Subtitle. Neither Apple sheet has one; What's New has a 22 pt grey two-line subtitle. `.font(.title2)` :176, text :283.
18. Title to first row. Apple 51.0 (iPhone) / 50.5 (iPad); Cutling 59.33 / 59.0 (+8). `.padding(.bottom, 28)` :69.
19. Row pitch. Apple Reminders 42, Passwords 36; Cutling 46-47.5 on both devices. `VStack(spacing: 26)` :154.
20. Row icon column. iPhone icon centre x: Apple 62, Cutling 56 (-6); row text at 97 (Reminders) / 87 (Passwords)
    against 93. iPad from the sheet edge: icon centre 112-114 against 56, text 147 / 137.5 against 93.
    `.frame(width: 40)` :192, `HStack(spacing: 16)` :188, 36 inset :73.
21. Row icon size. Apple's symbols are 33-40 wide and 22-38 high in Reminders; Cutling's 30 pt glyphs are 20-37 wide
    and 29-31 high. `.font(.system(size: 30))` :190.
22. Button height. Apple 51.67-53.33 (iPhone), 51.5-53.0 (iPad); Cutling 55.67 / 55.5 (+2.3 to +4).
    `.padding(.vertical, 10)` :216 around `.headline` :214 in `.glassProminent` :227.
23. Button side inset. iPhone 37.33 against 35.33 (-2). iPad 148.5 (Reminders) / 87.5 (Passwords) against 35.5, so
    Apple's iPad button is 327-405 wide against Cutling's 509. `.padding(.horizontal, 36)` :94 with
    `.frame(maxWidth: .infinity)` :215.
24. Button bottom gap. iPhone: 37.33 from the sheet bottom against 45.33 (+8). iPad: 37.5 against 11.5 (-26).
    `.padding(.bottom, 12)` :95 added to the bottom safe area, which measures 33.33 on iPhone (45.33 - 12) and 0 in an iPad form sheet.
25. Button label top gap. 19.0-19.67 against 20.5-21.0 (+1.3 to +2). Follows from 22.
26. Button colour. Apple #0088FE (its accent), Cutling #00BE86 (`.tint(.brandGreen)` :227). The owner's call whether
    the accent stays green.
27. Equal, no change needed: sheet size, place and corner (iOS), sheet colour, title weight, row title and detail
    fonts and grey, title-to-detail gap inside a row, button capsule shape, label font.

Try It field (`Cutling/SetupFlows.swift`):
28. Fill. Apple's field on white is #EFEFF0 (tertiarySystemFill); Cutling's #F2F2F7 (secondarySystemBackground), lighter
    and bluer: contrast 1.149:1 against 1.116:1. `.background(Color(.secondarySystemBackground), ...)` :127.
29. Shape and height. Apple's search field is a 44 high capsule; Cutling's is 70.33 high with a continuous 16 corner.
    `.lineLimit(2...4)` :123, `.padding(14)` :124, `RoundedRectangle(cornerRadius: 16, ...)` :127. Apple puts no field on
    a welcome sheet, so a search field is the nearest Apple field, not a like-for-like page.

## After: the same scripts, the same devices (iPhone 18 Pro Max, iPad Air 13-inch, iOS 27.2)

Shots: `shots/<device>/after-*.png` (taken by `CutlingUITests/AppleMatchShotsUITests.swift`), pairs
`shots/<device>/after-pair-keyboard-{light,dark}.png`. Build `~/Builds/cutling-applematch`. A step is 1/3 pt on iPhone and
1/2 pt on iPad. Row numbers are the list above.

| # | Property | Apple | Before | After | State |
|---|---|---|---|---|---|
| 1 | Keyboard height, iPhone / iPad | 346 / 402 | 368 / 476 | 346 / 402 | equal |
| 3 | Key height, iPhone / iPad | 45 / 61 | 44 / 64 | 45 / 61 | equal |
| 4 | Gap across, iPad | 7 | 8 | 7 | equal |
| 5 | Gap between rows, iPad / iPhone | 7 / 11 | 8 / 6 | 7 / 10 (grid to bottom row; the grid takes the rest of the 11) | within 1 pt, see notes |
| 6 | Key edge to side, iPhone / iPad | 6.67, 5.67 / 3.5, 3.0 | 6.0, 5.33 / 6.0, 5.5 | 6.67, 5.66 / 3.5, 3.0 | equal |
| 7 | Bottom row top, iPhone / iPad | 829 / 1281 | 835 / 1280 | 829 / 1281 | equal |
| 7 | Last row to globe row (iPhone) / to panel bottom (iPad) | 28.67 / 24 | 23.67 / 22 | 28.67 / 24 | equal |
| 8 | iPad globe key width | 93.5 | 72 | 93.5 | equal |
| 8 | Return, iPhone / iPad's last bottom key | 102.33 / 144.5 | 92 / 92 | 102 / 144.5 | equal |
| 9 | Key corner fit, iPhone light / dark | 8.5 / 8.83 | 11.0 / 11.33 | 8.67 / 9.0 | within one step |
| 9 | Key corner fit, iPad light / dark | 13.0 / 13.25 | 11.5 / 11.75 | 13.0 / 13.0 | equal / within half a step |
| 10 | Key fill, dark, iPhone / iPad | #464646 / #444444 | #434344 / #424242 | #464646 / #444444 | equal |
| 14 | Title size (What's New, W height) iPhone / iPad | 16.0 / 16.0 | 20.33 / 20.5 | 15.67 / 15.5 | equal (22 pt) |
| 16 | Title left, iPhone / iPad from sheet edge | 38.67 / 88.5 | 36.67 / 36.5 | 38.67 / 88.5 | equal |
| 19 | Row pitch (Reminders), iPhone | 42.0 | 46-47 | 42.0 | equal |
| 20 | Row text left, iPhone / iPad from sheet edge | 97.0 / 147.0 | 93.0 / 93.0 | 97.3 / 147.5-148.5 | within 1.5 |
| 20 | Icon centre, iPhone | 62.0 | 56.0 | 61.8 | equal |
| 21 | Icon width (carrot-sized glyph) | 33.3 | 29.3 | 33.3 | equal |
| 22 | Button height, iPhone / iPad | 53.33 / 51.67, 53.0 / 51.5 | 55.67 / 55.5 | 52.67 / 52.5 | between Reminders and Passwords |
| 23 | Button side inset, iPhone / iPad (Passwords) | 37.33 / 87.5 | 35.33 / 35.5 | 37.33 / 87.5 | equal |
| 24 | Button bottom to sheet bottom, iPhone / iPad | 37.33 / 37.5 | 45.33 / 11.5 | 37.33 / 37.0 | equal |
| 25 | Button label top gap | 19.67 / 19.0 | 21.0 / 20.5 | 19.67 (iPhone) / 19.0 (iPad) | equal |
| 28 | Try It fill (light) | #EFEFF0 | #F2F2F7 | tertiarySystemFill (`Color(.tertiarySystemFill)`), shot `after-*` Try It page | by construction, not re-measured |
| 29 | Try It shape and height | capsule, 44 | 16 corner, 70.33 | corner 22, one line = 44 (lineLimit 1...4) | by construction, visible in `iphone/after-cutling-keyboard-light.png` |

Not changed, with the reason:
- Row 2 (first run only): the iPhone panel still stands 363 (17 more than 346) on the first keyboard of a fresh install
  (`shots/iphone/after-cutling-keyboard-dark.png`, the first test run); every later shot is 346. Not touched.
- Row 5: the iPhone grid-to-bottom-row gap reads 10 against Apple's 11 because the grid's own bottom inset sits inside it.
- Rows 15 and 17 (title place under an app icon; subtitle): Apple's sheets have an icon above the title and no subtitle,
  Cutling's have neither; left as designed. The subtitle stays 22 pt regular.
- Row 26: the button stays green.
- Row 11: iPad light key #FEFFFF against #FFFFFF is one step, left.
- The setup guide's welcome page was not re-shot: the test's launch arguments could not bring back the first page after an
  earlier run, so only What's New (the same `AppleSheetPage`) measures the sheet.
- The keyboard's whole-key count at rest: iPhone 6 before and 6 after (2 columns, 3 rows); iPad 15 before (5 columns,
  3 rows) and 10 after (2 rows). The iPad grid has 236 pt where 3 rows of 80 need 261: Apple's 402 pt panel leaves no room.

### Follow-up: row 5 fixed, row 2 explained but not fixed

Row 5, iPhone gap from the grid's last card to the bottom row: Apple 11.0, before 10.0, after 11.0
(`shots/iphone/after-cutling-keyboard-light.png`, `row_gaps [6.0, 11.0, 28.67]`; dark the same). The cards end 4 pt above the
grid's bottom and the stack adds 6, so the grid is lifted 1 pt with its frame taller by 1 (`gridLift`,
`KeyboardViewController.swift`); the bottom row stays at 829 and the iPad (rows 7 apart, no lift) is unchanged.

Row 2, the first keyboard of a run on the iPhone: the panel is 363 (17 more than 346) in `shots/iphone/after-cutling-keyboard-dark.png`
(the first keyboard of that run), 346 in every later one (light, same run: 346.0, top 610.0). A probe logged in
`viewDidLayoutSubviews` of the keyboard on that cold start: the input view's own height goes 956, 245 (the system's default
for a cold switch), then 272 at 0.4 s and stays 272; the constraint and `KeyStyle.keyboardHeight` read 272 at the first
layout (size class known: horizontal compact, vertical regular), and the safe area is 0. So Cutling's input view is 272 from
0.4 s on, and the extra 17 pt sits above it, in the system's part of the panel on a cold process (the keys stand where they
should; the strip above the first card is empty). It is not Cutling's height, constraint or size class, and nothing in the
extension sets it; the probe is removed and the row stays open.
