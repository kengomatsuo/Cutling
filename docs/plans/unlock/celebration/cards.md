# Build cards for the unlock celebration (ASG240)

Written from the design in `README.md`. A tester writes the failing checks from each card's
acceptance criteria before a builder starts; a builder makes them pass. Every value is in
`spec.json` (keys in brackets). `Contexts:` and `Neighbours:` follow
`~/claude-house-rules/docs/design-questions.md` sections 1 and 2, with 4 (one clock), 6 (screens
and controls) and 8 (tests) where the card touches them. Checks read what a person sees (a
recording, a screenshot, VoiceOver's speech), never an animation function's numbers: the
fixtures are the builder's reference for a port, not a test.

Cutling ships on Apple platforms only, so every Android line is "n/a: no Android app". No card
adds a text field, so every keyboard line is "n/a: no text field on the sheet".

A screen card's proof is the builder's own screen recordings at 60 fps (120 fps on a ProMotion
phone) on an iPhone (6.9-inch and 4.7-inch simulators for the picture, a real iPhone for the
feel), an iPad (13-inch) and, for the Mac card, the Mac App Store build, in light and dark,
compared frame by frame with the named clip and boards, plus the card's value table with the
measured column filled in. Any difference is a defect in the build, never a reason to edit the mock.

---

## C1. One clock and the room's layout

The celebration's state at any instant is a pure function of the time since t0, ported from
`src/motion.js`: the room layout (columns, rows, last row, start and end pitch, each slot's reveal
time), the camera, the ring, every tile, the count and the words. One `TimelineView(.animation)`
reads the clock; nothing else times any part of the moment.

- **Contexts:** the purchase result / a restore on the sheet / an Ask to Buy approval while the sheet
  is open / each entry in `../README.md` "Where it shows up" (a waiting item, +, Settings with 0 to 4
  used) / iPhone 6.9-inch and 4.7-inch, iPad form sheet, Mac window / Dynamic Type default to AX5 /
  left-to-right and right-to-left / 60 Hz and 120 Hz displays.
- **Neighbours:** the celebration writes nothing: the entitlement and the waiting item are saved by
  `../cards.md` U1 and U3 before t0, so the moment changes no data and has nothing to undo. Every route
  to "unlocked while the sheet is open" (purchase result, `Transaction.updates`, restore, Ask to Buy)
  starts it, and a second arrival for the same unlock starts nothing (replay: one moment per sheet).
  Time (section 4): t0 is taken once, from the same clock the frames read; the end state is reached by
  that clock, never by a separate timer.
- **Text fields:** n/a: no text field on the sheet.

Acceptance criteria:
- [ ] t0 is the later of the success result and the scene becoming active again, plus 250 ms (`motion.beat.afterSheetMs`); until t0 the button keeps its disabled purchase look with "Unlock for $4.99".
- [ ] The room has exactly 5,000 slots (`field.capacity`, read from `CutlingStore.maxTextCutlings`), and its last row holds `5000 - (rows - 1) * cols`.
- [ ] The room fills the space the done words leave, with no slot drawn below its frame in any frame of a recording.
- [ ] Recorded at 60 Hz and at 120 Hz, the same instants (0, 300, 1,200, 1,650, 2,200 ms) show the same picture.
- [ ] Ported values match `fixtures.json` within its tolerance (`fixtures.tolerance`) at every sampled frame (the builder's own comparison, run before C2's recordings).
- [ ] When the purchase result and `Transaction.updates` both report the unlock, the moment plays once.
- [ ] A restore from the Settings row, or an approval while the sheet is closed, plays nothing.

---

## C2. The celebration on the iPhone and iPad sheet

`UnlockView` plays the moment in place: the sixth tile settles, the ask's words leave, the room opens
from the person's tiles, the count runs and lands, the done words arrive. Every beat is the table in
`README.md` "The beats".

- **Mock:** `celebration-light-dark.mp4` (and the quarter-speed copy), `contact-sheet.png`, `strip.png`, `variants.png` (from +, Settings, restored, 4.7-inch, iPad).
- **Contexts:** a waiting item, +, Settings with 3 used, restore on the sheet / light and dark / iPhone 6.9-inch and 4.7-inch / iPad / Dynamic Type default and AX5 / VoiceOver on / right-to-left (Arabic) / the ask scrolled on a 4.7-inch phone at purchase / the app sent to the background mid-moment.
- **Neighbours:** Done, Continue and the X act at any instant and the sheet leaves with the moment wherever it is; Continue from + opens the editor of the kind chosen; tapping the sheet anywhere else finishes the moment. Screens (section 6): the sheet does not change height during the moment (a box that changed size would move its neighbours late); the count grows on its own line with nothing beside it, so its growth moves nothing; every in-between frame is in the recording, not just the end states.
- **Text fields:** n/a: no text field on the sheet. Keyboard on iPhone: none is up while the sheet shows; on Android: n/a: no Android app.

Acceptance criteria:
- [ ] The sheet's height at 2,200 ms equals its height at t0 (the detent is frozen at t0).
- [ ] The sixth tile ends untilted with no dash and no shadow, showing the saved item's own icon (from +: the + on `brandWash`); no green check is drawn anywhere.
- [ ] The ask's title, subtitle, three rows and Restore Purchases are gone by 310 ms, in reading order.
- [ ] The first empty slots appear at full tile size beside and under the sixth tile before the camera has visibly moved.
- [ ] The five tiles stay in the top leading corner (top trailing in Arabic) through the whole zoom.
- [ ] At the end every one of the person's tiles is a dot in its own cutling colour, the new one in brand green, in the top row.
- [ ] Slots appear in brand green and turn the resting `slot` grey within half a second; no slot is green at 2,200 ms.
- [ ] The count under the room starts at 6 (5 from Settings), only rises, and reads "Room for 5,000" from 1,650 ms on, in the same frame as the hit.
- [ ] "It's All Yours" and the subtitle (`done.subtitle.waiting`, `.plain` or `.restored` for the entry) rise into place after the count is above 4,800 and are still by 2,200 ms.
- [ ] The button reads `done.done` (from +: `done.continue`) from 200 ms, and the buy and done labels are never visible in the same frame.
- [ ] A tap on the sheet outside the X and the button at any instant shows the end state within 150 ms.
- [ ] Returning from the background mid-moment shows the end state; nothing replays.
- [ ] With VoiceOver, "Cutling is unlocked. Room for 5,000." is spoken at t0, the room reads `done.room.a11y`, the running count is not read, and focus lands on the title at the end.
- [ ] At AX5 the room is at least 120 pt tall and the done content scrolls with the button pinned.
- [ ] No frame is dropped in a 60 fps recording on the oldest iPhone iOS 18 supports (Instruments, Animation Hitches: none during the 2.2 s).

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Sheet | height during the moment | frozen at its t0 height (658 pt on the 6.9-inch mock) | |
| Room | frame | from the hero's top to 10 pt above the count, content width (`ios.done.roomGap`) | |
| Room | grid on the 6.9-inch phone | 75 x 67, last row 50 (`field.*`, README table) | |
| Slot | pitch, tile, radius at the end | 4.706, 0.72 of pitch, tile / 4 (`field.tileRatioEnd`, `ios.hero.tileRadius`) | |
| Slot | colour at rest light / dark | rgba(120,120,128,0.2) / rgba(120,120,128,0.36) over the sheet (`colors.*.slot`) | |
| Slot | colour as it appears | #00BE86 (`colors.*.brand`) | |
| Hero tile | start size, gap, radius | 48, 10, 12 pt (`ios.hero.*`); iPad 52 (`ipad.hero.tile`) | |
| Sixth tile | tilt, lift, dash at -1 ms | 5°, y 4 blur 12, 1.5 pt dashed brand (`ios.hero.tilt`, `liftY`, `liftBlur`, `dash`) | |
| Sixth tile | peak scale and when | 1.10 at 100 ms (`motion.settle.bump`) | |
| Count | type, colour light / dark | 17/22 semibold, tabular digits, #00875F / #00BE86 (`type.ios.room`, `colors.*.brandText`) | |
| Count | gap below the room | 10 pt (`ios.done.roomGap`) | |
| Title | type, gap above | 28/34 bold, 24 pt (`type.ios.title`, `ios.hero.afterGap`) | |
| Subtitle | type, colour | 22/28 regular, secondary (`type.ios.subtitle`, `colors.*.secondary`) | |
| Title, subtitle | rise distance | 10 pt (`motion.words.offsetY`) | |
| Button | fill before / after | disabled rgba(120,120,128,0.24) light / #00BE86 (`colors.*.disabled`, `brand`) | |
| Timings | ring start, zoom, landing, words, end | 60, 300 to 1,200, 1,650, 1,420, 2,200 ms (`motion.*`) | |

---

## C3. The room's renderer

The 5,000 slots drawn every frame at 60 fps on every supported phone. Recommended: a Metal
`[[stitchable]]` color effect on one view the size of the room plus the trailing padding, given the
pitch, tile ratio, grid size, last row and the current time as arguments and the slots' reveal times
as a float array, computing each pixel's slot, its scale, opacity and colour from the formulas in
`README.md` "The beats". A `Canvas` that draws only revealed slots is the fallback if the shader cannot
take the array; the builder measures both with Instruments and keeps the one with no hitches.

- **Mock:** `celebration-light-dark-quarter-speed.mp4`, `strip.png`.
- **Contexts:** iPhone XS (the oldest on iOS 18) and a ProMotion iPhone / light and dark / right-to-left (mirrored) / the room's frame at each size in the README table / Low Power Mode.
- **Neighbours:** the renderer reads the layout and clock from C1 and writes nothing; the person's six tiles are SwiftUI views above it (icons, colours), never drawn by the renderer, so the tiles' accessibility and colours stay the app's own.
- **Text fields:** n/a: no text field.

Acceptance criteria:
- [ ] Every slot is a rounded square with corner radius a quarter of its side, at every zoom level, with no blur at the start (48 pt slots) or the end.
- [ ] The slots' edges are anti-aliased; no slot flickers between frames once it has appeared.
- [ ] In right-to-left layouts the room is the mirror image of the left-to-right one.
- [ ] No hitch in Instruments during the moment on iPhone XS and on a ProMotion iPhone, in Low Power Mode too.

---

## C4. The haptic pattern

One Core Haptics player starts `celebration.ahap` at t0; nothing else in the app plays a haptic for
the unlock (the system success pattern stays the copy's).

- **Contexts:** a phone with a haptic engine / iPad and Mac (no engine) / System Haptics off / Reduce Motion / a tap-through mid-pattern / the app backgrounded mid-pattern / VoiceOver on.
- **Neighbours:** one owner per event: the success notification in `UnlockView.primaryButton` is removed, so nothing buzzes twice; the engine starts lazily on the first unlock and stops when the scene leaves the foreground; a stopped or reset engine is dropped and recreated on the next use.
- **Text fields:** n/a: no text field.

Acceptance criteria:
- [ ] On an iPhone, the unlock plays a light tap as the tile lands, six taps that grow stronger as the count rises, then one strong hit as the count lands on 5,000, and no system success buzz.
- [ ] With Reduce Motion on, only the hit and its fading tail play, as the finished room fades in.
- [ ] A tap-through stops the pattern; if the hit had not played yet it plays at the tap, once.
- [ ] Backgrounding mid-pattern stops it; nothing plays on return.
- [ ] On iPad, Mac and with System Haptics off nothing fails and the picture plays unchanged.
- [ ] The owner has felt it on a phone in the hand and said yes (the session that made it could not).

---

## C5. Reduce Motion and cross-fade

- **Mock:** `reduce-motion.png`.
- **Contexts:** Reduce Motion on before the sheet opens / switched on while the sheet is open / Prefer Cross-Fade Transitions on (iOS 26.4+) / light and dark / every entry.
- **Neighbours:** the same end state as C2 (the same words, the same room), reached without movement; state changes at t0 even though nothing moves.
- **Text fields:** n/a: no text field.

Acceptance criteria:
- [ ] The ask shows no tilt on the sixth tile.
- [ ] At t0 the ask's content and the buy label fade out in 125 ms, then the finished room, its words and the done label fade in over the next 125 ms; no frame shows words from both.
- [ ] Nothing moves or scales; there is no ring and no running count.
- [ ] Prefer Cross-Fade Transitions alone gives the same as Reduce Motion.

---

## C6. The Mac window

The Mac App Store build's unlock window (`../README.md`, `mac.png`) plays the same moment with the
Mac's sizes: tiles 40 pt with an 8 pt gap, the 22 pt bold title, the count in 13 pt semibold, the
footer's "Not Now" fading with the ask's words and the default button becoming Done or Continue.

- **Mock:** `variants.png` (Mac, from History).
- **Contexts:** light and dark / each Mac entry (+, Duplicate, Save as Cutling in History, a dropped image, Settings) / the window moved between displays of different refresh rates.
- **Neighbours:** the window keeps its height for the whole moment; Return triggers the default button at any instant; Escape closes as before.
- **Text fields:** n/a: no text field.

Acceptance criteria:
- [ ] The window's frame at 2,200 ms equals its frame at t0.
- [ ] "Not Now" fades out with the ask's words; only the default button remains, reading `done.done` or `done.continue`.
- [ ] The room ends as 107 x 47 with a last row of 78 at the mock's size (or the formula's answer for the window's measured room).
- [ ] No haptic is attempted.

---

## C7. The three new strings in every language

- **Contexts:** all 76 locale folders / languages that write numbers with other separators (`{count}` formatted by the locale) / right-to-left languages / the longest translation at AX5.
- **Neighbours:** "Cutling Is Unlocked" stays only where it is still used (nowhere, once C2 lands: remove the key from every `Localizable.strings` in the same change); `Room for %@` is the existing key, unchanged.
- **Text fields:** n/a: no text field.

Acceptance criteria:
- [ ] `It's All Yours`, `Cutling is unlocked. Room for %@.` and `%lld cutlings saved. Room for %@.` exist in every locale, each composed in that language from the meaning (`.claude/rules/localization.md`), never machine-translated.
- [ ] The count reads with the locale's own digits and grouping at every step (for example "5.000" in German).
- [ ] The longest title wraps without truncation at AX5.
