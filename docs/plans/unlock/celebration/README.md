# The unlock celebration (ASG240)

What happens on the unlock sheet in the 2.2 seconds after someone buys Cutling's one-time unlock.
It replaces the "unlocked" state of `../README.md` (the green check in the sixth tile, "Cutling Is
Unlocked", a success haptic). Nothing here is built yet.

| File | What it is |
|---|---|
| `celebration-light-dark.mp4` | The moment at 60 fps, light and dark side by side, 0.6 s of the ask before t0 and 0.7 s after the end |
| `celebration-light-dark-quarter-speed.mp4` | The same at a quarter speed, for watching each beat |
| `celebration-light.mp4`, `celebration-dark.mp4` | Each theme alone, 60 fps, every frame rendered (211 frames) |
| `contact-sheet.png` | 18 key frames in light and dark, each captioned with what is happening |
| `strip.png` | Every fourth frame (15 a second), light |
| `motion-plots.png` | Value, speed and acceleration per frame of every moving thing, hand-offs shaded, haptics marked |
| `reduce-motion.png` | The Reduce Motion version, five steps, light and dark |
| `variants.png` | The finished state from +, from Settings, after a restore, on a 4.7-inch iPhone, on iPad and on Mac |
| `spec.json` | Every value: copy, colours, sizes, curves, springs, timings, haptics, the room formula |
| `celebration.ahap`, `celebration-reduce-motion.ahap` | The haptic patterns, generated from the motion |
| `fixtures.json` | The motion sampled at 60 fps on the reference iPhone, for the builder to compare a port against |
| `cards.md` | Build cards with acceptance criteria |
| `references.md` | The 15 references and what each taught; screens in `refs/` |
| `src/` | `motion.js` (the motion as pure functions of time), `frame.js` (draws a frame), `build.mjs` (renders everything), `check-spec.mjs` (the check) |

## The idea in one line

The camera pulls back from the person's own five tiles while a ring of empty slots spreads out from
the cutling they just saved, until the whole room they bought is on screen, 5,000 slots with their
six as coloured dots in the corner; the count under it lands on 5,000 and the title says "It's All
Yours".

## Why it looks like this

1. **What they bought is room, so the moment shows the room at its true size.** One slot per cutling
   the unlock makes room for (`CutlingStore.maxTextCutlings`, 5,000), laid out to fill the space the
   sheet already has. The last row stops exactly at 5,000 (on the reference iPhone: 75 columns, 66
   full rows and a last row of 50), so the picture keeps the ask's promise of real numbers, never
   "unlimited". (Resident Evil 4's case upgrade, R2.)
2. **It grows out of the "5 free" picture instead of repeating it.** The five tiles stay where they
   were; the bracket and its "5 free" fade, the new tile settles in as the sixth, and the camera pulls
   back from that corner in log space, so the zoom reads at a steady rate and the person's tiles are
   the anchor (Powers of Ten, R1). Their tiles become dots of their own colour once they are too small
   for an icon, so their six can still be found in the field.
3. **It celebrates what they get, not the payment.** No confetti, no burst, no second "Payment
   successful": Apple's sheet has already confirmed it (R5), and a burst on a purchase celebrates the
   sale (house rule; Telegram, Yazio and FocusFlight do it, M1 and M2). The celebration is the ring:
   each green pop is one more cutling of room, and the green cools to grey once the slot is there.
4. **The congratulation is said once, in words.** "It's All Yours": ownership, which is what a one-time
   purchase is, in the same voice as "Pay Once" on the ask and "Yours to Keep" for past buyers. The
   subtitle keeps the existing thanks and says the waiting cutling is saved.
5. **Order, not unison.** The tile settles first (0 to 300 ms), the room opens (from 284 ms), the
   count runs with it and lands (1,650 ms), the words come last (from 1,420 ms). Each starts before the
   last ends.
6. **The sheet never changes height.** Its detent is frozen at t0 and the room takes exactly the
   space the three rows and the restore link leave, so no system resize spring that nobody can time
   runs during the moment, and the button stays under the thumb.
7. **Nothing waits.** Done (or Continue) is live from t0; a tap anywhere else on the sheet finishes
   the moment in 150 ms (CRED, R7).
8. **It is felt as well as seen, and felt differently from a copy.** Cutling already plays the system
   success haptic on every copy, many times a day, so the rarest moment in the app gets its own pattern
   (`celebration.ahap`): a light tap as the tile lands, taps that speed up with the count, a gap, and one
   strong hit as it lands on 5,000.

## The beats

Times are milliseconds from **t0**: the purchase (or restore, or an Ask to Buy approval while the
sheet is open) has succeeded, the scene is active again after Apple's sheet, and a 250 ms beat
has passed (`motion.beat`). Until t0 the button keeps its purchase-in-flight look (disabled, "Unlock
for $4.99"). Every track below is a pure function of t - t0 from one clock (`src/motion.js`).

Curves: `bezier(a, b, c, d)` is SwiftUI `UnitCurve.bezier(startControlPoint: (a, b), endControlPoint: (c, d))`;
`Spring(d, b)` is SwiftUI `Spring(duration: d, bounce: b)`, moved from a to b as
`a + spring.value(target: b - a, initialVelocity: 0, time: t)`; smoothstep is 3x² - 2x³ and
smootherstep 6x⁵ - 15x⁴ + 10x³.

| ms | What moves | Exactly how | Felt |
|---|---|---|---|
| 0 to 200 | The button | Fill from `disabled` to `brand` on bezier(0, 0, 0.58, 1) over 200; "Unlock for $4.99" fades out over 0 to 100, "Done" (or "Continue") fades in over 100 to 200, never both at once | |
| 0 to 200 | The grid header behind the sheet | "5 of 5 free" cross-fades to "6 Cutlings", linear | |
| 0 to 200 | The bracket, "5 free" and the two dashed spare slots | Fade out on bezier(0, 0, 0.58, 1) | |
| 0 to 310 | The ask's words | Title, subtitle, the three rows and Restore Purchases fade out in reading order, each over 160 on bezier(0.42, 0, 1, 1), 30 apart (title 0, subtitle 30, rows 60, 90, 120, link 150) | |
| 0 to 300 | The sixth tile settles | Tilt 5° to 0 and the lift shadow (y 4 pt, blur 12) to nothing on Spring(0.45, 0.15); the dashed brand border fades over 150 on bezier(0, 0, 0.58, 1); the fill goes from `brandWash` to the tile grey over 200, linear (from +, it stays `brandWash`); scale rises to 1.10 on smootherstep over 100, then Spring(0.4, 0.4) back to 1 from rest | Tap at 0 (intensity 0.45, sharpness 0.5) |
| 60 to 1,650 | The ring | A circle centred on the sixth tile, radius R(t) = Rfill · bezier(0.25, 0, 0.4, 1) over 60 to 1,200 + (Rend - Rfill) · smootherstep over 1,100 to 1,650, with Rfill = min(H - pitchEnd, Rend) (H the room's height, Rend the screen distance to the farthest slot once the camera has stopped). A slot appears the first instant its grid distance times the pitch is inside R; that instant is solved once per slot. The fill part ends with the zoom, so no slot is ever drawn below the room while the camera moves | |
| from 284 | Each slot as the ring reaches it | Scale 0.25 to 1 about its centre on Spring(0.38, 0.3); opacity 0 to 1 over 90, linear; colour `brand`, held 40, then to `slot` over 300 on bezier(0, 0, 0.58, 1). The first slots appear at full tile size beside and under the new tile | |
| 284 to 484 | The count under the room | Fades in on bezier(0, 0, 0.58, 1) as the first slot appears; from then on it reads "Room for" and the number of slots shown (6, 8, 12 ... 5,000) in tabular digits | |
| 300 to 1,200 | The camera | Cell (0,0) stays pinned to the hero's top leading corner; pitch from 58 (tile 48 + gap 10) to pitchEnd (4.706 on the reference iPhone) as 58 · (pitchEnd / 58)^u, u = smootherstep over 300 to 1,200; tile size = pitch · (0.828 to 0.72, linear in u); corner radius = tile / 4 | |
| about 583 to 767 | The person's tiles become dots | As a tile shrinks from 30 pt to 12 pt (`field.dotFrom`, `dotTo`) its icon fades out and its fill turns into the cutling's own colour (the new one: brand green), so their six read as coloured dots at the end | |
| 648, 805, 924, 1,020, 1,219, 1,350 | | | Taps as the count passes 2, 10, 30, 55, 80 and 93 percent: intensity 0.25 to 0.62, sharpness 0.35 to 0.6, rising |
| 1,100 to 1,650 | The tail sweep | The ring sweeps the last corner of the room with the camera still | |
| 1,420 to 1,720 | "It's All Yours" | Opacity 0 to 1 over 300 on bezier(0, 0, 0.58, 1); rises 10 pt to its place on Spring(0.5, 0) | |
| 1,480 to 1,780 | The subtitle | The same, 60 later | |
| 1,650 | The count lands on 5,000 | Scale to 1.08 (leading anchor) on smootherstep over 90, then Spring(0.4, 0.4) back | Hit (intensity 1, sharpness 0.75) and a 400 ms tail fading from 0.5 |
| 2,200 | Everything has settled | The finished room | |

The plots in `motion-plots.png` show every object track (camera, the sixth tile's position, rotation and
scale, the ring, the count, the title) with continuous speed through every hand-off. The only
acceleration steps are where a spring or ease-in starts from rest (rotation at 0, the ring at 60, the
title at 1,420, the subtitle at 1,480), which every SwiftUI spring has. The count's rate is jagged
because slots are whole.

## The room on each device

The room's frame is whatever the sheet has left once the done words are laid out: from the hero's
top to `ios.done.roomGap` (10 pt) above the count. `cols = round(sqrt(5000 · W / H))`,
`rows = ceil(5000 / cols)`, `lastRow = 5000 - (rows - 1) · cols`, `pitchEnd = min(W / (cols - 1 + 0.72), H / (rows - 1 + 0.72))`.
During the zoom the room may run past the content edge into the sheet's trailing padding, where the
sheet's own rounded edge clips it.

| Where | Room frame (W x H pt) | Sheet height | Grid | Last row | Pitch |
|---|---|---|---|---|---|
| iPhone 17 Pro Max, waiting item (reference) | 352 x 314 | 658 | 75 x 67 | 50 | 58 to 4.706 |
| iPhone 17 Pro Max, from + | 352 x 342 | 658 | 72 x 70 | 32 | 58 to 4.905 |
| iPhone 17 Pro Max, from Settings (3 used) | 352 x 314 | 630 | 75 x 67 | 50 | 58 to 4.706 |
| iPhone, 4.7-inch | 303 x 311 | 647 | 70 x 72 | 30 | 58 to 4.336 |
| iPad, form sheet 580 wide | 508 x 302 | 618 | 92 x 55 | 32 | 62 to 5.519 |
| Mac window, 480 wide | 416 x 181 | 401 | 107 x 47 | 78 | 48 to 3.874 |

These are the mock's measurements with SF Pro at default Dynamic Type; the built app measures its own.
At large Dynamic Type sizes the room shrinks to its 120 pt floor and the done content scrolls.

## Every word on screen

Before t0 the sheet is the ask exactly as `../README.md` specifies; these are the words after it.
`{count}` is the live number of slots shown, formatted like every number in Cutling.

| Key | English | Status |
|---|---|---|
| `done.room` | Room for {count} | existing (`Room for %@`, the ask's row title); lands on "Room for 5,000" |
| `done.title` | It's All Yours | **new**, replaces "Cutling Is Unlocked" |
| `done.subtitle.waiting` | Thank you. Your new cutling is saved. | as `../README.md` (keyboard, Share, Duplicate, Recently Deleted, Shortcuts, Mac History) |
| `done.subtitle.plain` | Thank you for supporting Cutling. | existing (from + and from Settings) |
| `done.subtitle.restored` | Welcome back. Your purchase is restored. | as `../README.md` (after Restore Purchases) |
| `done.done` | Done | existing (a waiting item, Settings, restore) |
| `done.continue` | Continue | existing (from +: opens the new cutling's editor) |
| `grid.header.unlocked` | {used} Cutlings | existing (the grid behind the sheet) |
| `done.announce` | Cutling is unlocked. Room for 5,000. | **new**, VoiceOver announcement at t0, never on screen |
| `done.room.a11y` | {used} cutlings saved. Room for 5,000. | **new**, VoiceOver label of the room, never on screen |

Three new strings for all 76 locale folders, each composed in its own language from the meaning,
never translated (`.claude/rules/localization.md`). "It's All Yours" means: this is yours now, to keep.

## States and entries

| Situation | What plays |
|---|---|
| A waiting item (keyboard clip, Share, Duplicate, Recently Deleted, Shortcuts) | The full moment; the sixth tile keeps the item's icon and colour; Done |
| From + | The full moment; the sixth stays a brand + on `brandWash` and ends as a brand dot; Continue opens the editor |
| From Settings (fewer than 5 used) | No sixth tile; the hero's empty slots become slots of the room; the ring starts from the fifth; the count starts at 5; Done |
| Restore Purchases on the sheet | The same as Settings with `done.subtitle.restored` |
| Ask to Buy approved while the sheet is open | The full moment, from the approval |
| Ask to Buy approved while the sheet is closed, or a restore from the Settings row | Nothing plays; Settings updates as `../README.md` says |
| The purchase result and `Transaction.updates` both arrive | It plays once |
| Cancelled or failed | No celebration: the states in `../README.md` |
| A tap on the sheet (not the X or the button) during the moment | Every element takes 150 ms to its end value; the haptic pattern stops, and the hit plays then if it had not |
| Done, Continue or the X during the moment | Acts at once; the sheet leaves with the moment wherever it was |
| The app leaves the foreground during the moment | The haptic player stops; on return the end state shows, never a replay |
| Reduce Motion | See below |
| Prefer Cross-Fade Transitions (iOS 26.4+) | The same as Reduce Motion |
| VoiceOver | `done.announce` at t0; the room is one element labelled `done.room.a11y`; the running count is hidden from VoiceOver; focus moves to the title at the end |
| Right-to-left languages | The whole room mirrors: cell (0,0) at the top trailing corner, the ring and the zoom anchored there |
| Large Dynamic Type | The room shrinks to its 120 pt floor, then the done content scrolls with the button pinned |
| Small iPhone with the ask scrolled at purchase | The done layout starts unscrolled; tiles that were off screen fade in with the room |
| iPad, Mac, phones without a haptic engine | The picture alone; the same timings |
| Low Power Mode, Dim Flashing Lights | Unchanged: one 2.2 s moment, no flashes (the green is a hue change on small dots, no luminance flash) |

## Reduce Motion

No tilt in the ask. At t0 the ask's content and the buy label fade out over 125 ms on
bezier(0.42, 0, 1, 1); then the finished room (every slot in place, the six coloured dots, "Room for
5,000", the title and subtitle) and the done label fade in over the next 125 ms on bezier(0, 0, 0.58, 1).
The sheet, the X and the button's shape never move, and no two sets of words are ever on screen
together. The hit and its tail (`celebration-reduce-motion.ahap`) play at 125 ms, as the room appears.
No zoom, no ring, no count, no pop.

## Sound

None. Cutling has no sound family, and the house rule is that a purchase gets none of an app's
celebration sounds. If the owner wants one, it is a separate decision about the whole app's sound.

## Rebuild and check

```sh
cd docs/plans/unlock/celebration/src
PLAYWRIGHT=/path/to/playwright/index.js FRAMES_DIR=/tmp/celebration-frames node build.mjs
node check-spec.mjs
node check-spec.mjs --selftest
```

`check-spec.mjs` output on the final build:

```
Room on the reference iPhone: 75 x 67 (last row 50) = 5000 slots, pitch 58 to 4.706 pt, lands at 1650 ms
Lowest slot ever drawn: 0.37 pt below it at 1167 ms
Haptic events (ms): 0, 648, 805, 924, 1020, 1219, 1350, 1650
Motion, sampled every 1 ms:
  camera zoom (log2 p0/p)      top speed      7.5/s   speed jumps: none    acceleration steps at ms: none
  sixth tile centre x (pt)     top speed    773.7/s   speed jumps: none    acceleration steps at ms: none
  sixth tile rotation (deg)    top speed     28.5/s   speed jumps: none    acceleration steps at ms: 1
  sixth tile scale             top speed      1.9/s   speed jumps: none    acceleration steps at ms: none
  first tile size (pt)         top speed    121.4/s   speed jumps: none    acceleration steps at ms: none
  ring radius (pt)             top speed    505.0/s   speed jumps: none    acceleration steps at ms: 61
  count scale                  top speed      1.7/s   speed jumps: none    acceleration steps at ms: none
  title offset (pt)            top speed     46.2/s   speed jumps: none    acceleration steps at ms: 1421
  subtitle offset (pt)         top speed     46.2/s   speed jumps: none    acceleration steps at ms: 1481
Literals checked in motion.js, frame.js, build.mjs; 58 drawn texts checked.

spec covers every value: no stray number, colour or word; no speed jump; the room never overflows; haptics match the motion
```

The selftest plants a stray number, colour and phrase and passes only if all three are reported
(it does). The 0.37 pt is under the 0.5 pt allowed (`check.overflowPt`): about one pixel, for a few
frames, at the room's bottom edge.

## What changes from `../README.md`

| `../README.md` today | This design |
|---|---|
| Unlocked: `done.title` "Cutling Is Unlocked" | "It's All Yours" |
| The sixth tile loses its dash and tilt and settles (450 ms, bounce 0.15), turning into a green check | It settles the same way (the same spring) but keeps the saved cutling's icon; then the room opens |
| A success haptic | `celebration.ahap`; the system success pattern stays the copy's |
| The sheet fits the unlocked content (a shorter sheet) | The detent is frozen at t0; the room fills the freed space |
| Reduce Motion: a 200 ms cross-fade | Out 125 ms, then in 125 ms, so no words overlap |

Everything else in `../README.md` (the ask, its states, the counts, the hand-offs) stands.

## Checked, and not checked

Checked by script and by looking: every frame of both clips was rendered and the key frames, the
strip, the Reduce Motion steps and every variant were looked at in light and dark; speed and
acceleration of every moving thing are plotted and checked for jumps at 1 ms; no slot is drawn
outside the room; the count lands exactly on 5,000 with the hit; every number, colour and word in the
drawing code is in `spec.json`.

Not checked, and only the owner can: how the moment feels at speed on a real phone (a session sees
frames, not motion); how the haptic pattern feels in the hand (the Simulator and iPad play none, and
nothing here can feel one; the AHAP's JSON was generated but not loaded on a device); how SF Pro's
real metrics and the system sheet change the room's measured size. No reference clip was downloaded,
so the motion references are cited, not cut into frame sheets beside these frames; saying yes to
downloading a few clips would let that be done.

## For the owner to decide

- **The title.** "It's All Yours" is recommended. The alternative is to keep "Cutling Is Unlocked",
  which states the fact but is the line you said carries no congratulation.
- **The haptic pattern**, on a phone in the hand: the six rising taps can be dropped to leave only the
  landing tap and the hit if they feel busy.
