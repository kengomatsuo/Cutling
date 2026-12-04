# 2.0 proof: keyboard cards

Each card below was run on the device queue's simulators from the build of main in `trackpad31` (2026-12-04) and is shown
beside its reference in a sheet under `~/Downloads/Claude/cutling-2.0-proof/`. A sheet holds whole frames, each labelled
with its keyboard, device, appearance and time. No real Apple Intelligence device and no physical iPhone took part: these
are simulator readings. A verdict is "match" or the measured difference; a difference is a defect on its card.

How the numbers were taken: lossless simulator screenshots for positions and colours (points = pixels / scale); the
simulator's own recording (`run.mp4`, up to 60 frames a second, a frame only when the screen changes) for motion, each
frame placed on the test log's clock.

Status of this file: written as each run lands; a card marked "so far" still has phones in the queue.

## REL-34 Space-bar trackpad: keys go blank exactly as Apple's (fill, label fade, timing)

Verdict: **differs in timing; the blank look matches.** Measured on the iPhone 17 (this build, light and dark) and on the
iPhone 16e, 17 Pro Max and SE (the build before, light).

Sheets: `~/Downloads/Claude/cutling-2.0-proof/REL-34.png` (light), `REL-34-dark.png` (dark). Run: queue ticket
t1796349611237-0c05, `scripts/trackpad-fade-shots.sh` light then dark, two holds per keyboard.

What matched: every key, card and section title goes blank and comes back; the blank key shade (see REL-41); nothing else
on the keyboard moves while it is blank.

What differed (film frames, time from the last frame at rest; "left" is how far the keys' area still is from blank):

| iPhone 17 | Apple | Cutling |
|---|---|---|
| Going blank, half gone | 60, 72 ms (light) 64, 77 ms (dark) | 83, 56 ms (light) 23, 52 ms (dark) |
| Going blank, 10% left | 159, 159 ms (light) 156, 159 ms (dark) | 134, 108 ms (light) 85, 107 ms (dark) |
| Coming back, half back | 62, 59 ms (light) 70 ms (dark) | 56, 47 ms (light) 30, 44 ms (dark) |
| Coming back, 90% back | 165, 157 ms (light) 187 ms (dark) | 94, 86 ms (light) 48, 84 ms (dark) |
| Space bar darkens to keys starting to blank | 0.30, 0.41 s (light) 0.36, 0.30 s (dark) | 0.57, 0.44 s (light) 0.63, 0.47 s (dark) |

The earlier build's films (trackpad30, at most one keyboard commit older, light only, tickets t1796346395878-c54d, -926-f53d,
-021-2c06) read the same way:

| Earlier build, light | Apple | Cutling |
|---|---|---|
| iPhone 16e: 10% left / 90% back / bar darkens to blank | 151, 165 ms / 132, 130 ms / 0.39, 0.39 s | 88 ms / (film too thin) / 0.46 s |
| iPhone 17 Pro Max | 163, 154 ms / 124, 123 ms / 0.39, 0.40 s | 102, 103 ms / 71, 74 ms / 0.53, 0.46 s |
| iPhone SE (3rd generation) | 155, 143 ms / 133, 132 ms / 0.37, 0.38 s | 131, 92 ms / 57, 90 ms / 0.45, 0.53 s |

- Cutling's keys are blank about 50 ms (three frames) sooner than Apple's and are back about 75 ms (four to five frames)
  sooner: 100 ms after the finger lifts Apple's labels are 74 to 76% back, Cutling's 98%. Apple's return has a long tail
  (90% at about 160 ms, 97% only at 280 to 390 ms); Cutling's ends at about 115 ms.
- Cutling's keys start to blank 0.44 to 0.63 s after its space bar darkens, Apple's 0.30 to 0.41 s: about 0.19 s (11
  frames) later on average over four holds each on the iPhone 17, and 0.07 to 0.15 s later on the three phones of the
  earlier build's quieter films (Apple 0.37 to 0.40 s there, the 383 ms the card names). The code waits 383 ms (`SpaceTrackpad.holdTime`); the rest is lost between
  that wait ending and the first changed frame.
- These are simulator recordings on a loaded Mac (one dark Apple hold stalled 130 ms before coming back; the recorder's
  clock stepped back once in each dark film and was mended in order). The owner's 60 fps phone film set the 0.15 s and
  0.135 s the code uses; this run measures Apple on the simulator at about 0.16 s to 10% left and 0.16 s to 90% back.

## REL-22 A key's Inserted mark comes and goes smoothly, never over the key's words

Verdict: **the mark and the key's own words take turns in every frame; the grid's reorder during the mark is a difference
to judge.**

Sheets: `~/Downloads/Claude/cutling-2.0-proof/REL-22.png` (light, a tap), `REL-22-dark.png` (dark, a held press).
Run: ticket t1796349611520-669d, `KeyboardPressFeelUITests/testCutlingPresses` light and dark, iPhone 17. No Apple
counterpart exists (Apple's keys show no typed mark).

What matched the card: on the tapped key, no frame shows the mark and the key's words legible together. Dark, held press,
time after the last frame at rest: words blur out from +872 ms (the release) and are gone by +960 ms; the mark blurs in
from +1028 ms and is whole by +1227 ms; it blurs out from +2128 ms and is gone by +2195 ms; the words are back by
+2358 ms. Light, tap: words gone by +202 ms, mark whole by +803 ms, mark gone by +1535 ms, words coming back at +1602 ms.

What differed from "smoothly":
- Between the words going and the mark arriving the key is a blank plate: about 14 frames (233 ms) in light, 4 frames
  (68 ms) in dark. Read strictly, "every filmed frame shows one of them clearly" fails for those frames.
- The typed cutling changes what the keyboard suggests, so the grid reorders while the mark is on screen and the marked
  key travels to another place: light +303 to +435 ms (8 frames), dark +1443 to +1623 ms (11 frames). During the flight
  the keys pass over one another. Dark, frame 573 (+1498 ms): the mark lies over the words of Plain and Legacy. Light,
  frames 530 and 535 (+378, +435 ms): the Rich key overlaps the marked key, the mark directly above Rich's words.

## REL-7 Space-bar trackpad moves the cursor as Apple's keyboard does

Verdict: **differs.** 6 of 12 drags leave the caret on Apple's character; 3 leave Cutling's caret where it started.

Sheet: `~/Downloads/Claude/cutling-2.0-proof/REL-7.png`. Run: ticket t1796349611376-d76a, `TrackpadParityUITests` on
iPhone 17, light (the run printed all 24 results and was then stopped by its 30-minute cap during teardown; the Mac was
under a load of 100 to 400).

| Drag on the space bar (pt across, down) | Apple's caret (character of 110) | Cutling's caret | |
|---|---|---|---|
| -3, 0 | 110 | 110 | match |
| -5, 0 | 109 | 109 | match |
| -8, 0 | 109 | 109 | match |
| -12, 0 | 108 | 108 | match |
| -20, 0 | 106 | 110 | Cutling did not move (4 off) |
| -40, 0 | 102 | 102 | match |
| -80, 0 | 91 | 94 | 3 off (Cutling 16 characters, Apple 19) |
| -140, 0 | 84 | 84 | match |
| 0, -14 | 83 | 110 | Cutling did not move (27 off) |
| 0, -26 | 60 | 110 | Cutling did not move (50 off) |
| 0, -50 | 25 | 26 | 1 off |
| 30, -26 | 66 | 67 | 1 off |

- The three drags that left Cutling's caret at 110: the film holds no blank stretch of 0.5 s or more for them, so the
  trackpad either started after the slide was over or not at all. The test presses 0.9 s and then slides; the trackpad
  counts the slide from where the finger is when it starts (`origin = offset` in `SpaceTrackpad`), so a start later
  than 0.9 s after touch-down loses the whole slide. Where the film shows Cutling's blank it is shorter than Apple's
  for the same drag (0.98, 0.69, 1.16, 1.52 s against 1.57, 1.14, 1.41, 1.53 s; for Cutling's other eight drags the
  film holds no blank stretch of 0.5 s or more, five of them drags whose caret did land right), the same late start
  REL-34's films measure (0.44 to 0.63 s after the bar darkens, Apple 0.30 to 0.41 s).
- Whether a phone shows the late start is not proved here: a simulator on a loaded Mac delays the keyboard extension
  more than Apple's own keyboard. The card's own note from 2026-12-02 had 10 of 12.

## REL-40 Bottom row at Apple's exact x, y and height on every iPhone size, light and dark

Verdict: **differs on the 844 to 874 pt phones: the row is Apple's width, height and x, and 4.0 pt higher (iPhone 17 on
this build, light and dark; iPhone 16e on the build before). iPhone 17 Pro Max and iPhone SE match to 0.06 pt, measured
on the build before, light only.**

Sheet: `~/Downloads/Claude/cutling-2.0-proof/REL-40.png`. Runs: `scripts/trackpad-fade-shots.sh`, lossless shots, Apple's
keyboard and then Cutling's after the globe switch in the same field. iPhone 17: build trackpad31, light and dark, ticket
t1796349611237-0c05; the Try It shots of t1796349611734-3267 read the same. iPhone 16e, 17 Pro Max, SE: the films of the
build before (trackpad30, built at 08:02, the minute the keyboard's last commit 935c94e67 landed, so it may lack that
commit), light only, tickets
t1796346395878-c54d, t1796346395926-f53d, t1796346396021-2c06. This pass's own runs on iPhone 18 Pro Max, 17 Pro Max, 16e
and SE did not happen: the 18 Pro Max job spent its whole 20-minute cap setting the simulator up under a Mac load of 600 to
1000, and the other three were withdrawn so that no further simulator had to boot. Edges are read where the shade is
half-way between panel and key.

| Phone (screen pt), appearance, build | Row top to bottom: Apple | Cutling | Space bar: Apple | Cutling | Return: Apple | Cutling | Left keys' outer edges: Apple | Cutling |
|---|---|---|---|---|---|---|---|---|
| iPhone 17 (402 x 874), light, trackpad31 | 760.0 to 803.0 | **756.0 to 799.0** | 105.92 to 296.08 | 105.86 to 296.14 | 303.25 to 395.08 | 303.19 to 395.14 | 7.25 to 98.75 | 7.19 to 98.81 |
| iPhone 17, dark, trackpad31 | 760.0 to 803.0 | **756.0 to 799.0** | 105.94 to 296.06 | 105.88 to 296.12 | 303.27 to 395.06 | 303.21 to 395.12 | 7.27 to 98.73 | 7.21 to 98.79 |
| iPhone 16e (390 x 844), light, trackpad30 | 730.0 to 773.0 | **726.0 to 769.0** | 102.92 to 287.08 | 102.86 to 287.14 | 294.25 to 383.08 | 294.19 to 383.14 | 7.25 to 95.75 | 7.19 to 95.81 |
| iPhone 17 Pro Max (440 x 956), light, trackpad30 | 829.0 to 874.0 | 829.0 to 874.0 | 115.25 to 324.75 | 115.19 to 324.81 | 331.92 to 433.08 | 331.86 to 433.14 | 7.25 to 108.08 | 7.19 to 108.14 |
| iPhone SE 3rd generation (375 x 667), light, trackpad30 | 621.0 to 663.0 | 621.0 to 663.0 | 136.0 to 276.0 | 135.98 to 276.02 | 283.0 to 368.0 | 282.98 to 368.02 | 7.0 to 129.0 (three keys) | 6.98 to 129.02 (three keys) |

- Height is Apple's on every phone (43.0, 43.0, 45.0, 42.0 pt) and every x edge is within 0.06 pt of Apple's.
- On the iPhone 17 and 16e the row stands 4.0 pt above Apple's, at rest and while the keys are blank (756.0 to 799.0 in
  every blank shot). The card's own note already carries it ("852-874 pt phones sit ~4.5 pt above Apple"); it is not
  closed on this build. Globe and microphone under the row stand where Apple's do, so the space between the row and
  them is 4 pt larger than Apple's.

## REL-41 Blank keys are Apple's shade, light and dark

Verdict: **match** (within 2 levels on every phone measured; dark measured on the iPhone 17 only).

Sheet: `~/Downloads/Claude/cutling-2.0-proof/REL-41.png`. Same runs and builds as REL-40; RGB read from lossless shots at
the space bar's middle while the keys had settled blank.

| Phone, appearance, build | Apple's blank key | Cutling's blank key | Panel | Largest difference |
|---|---|---|---|---|
| iPhone 17, light, trackpad31 | 242, 242, 247 (8 shots) | 243, 244, 247 (2 shots) | 226, 227, 232 | 2 |
| iPhone 17, dark, trackpad31 | 55, 55, 56 (9 shots) | 54, 54, 54 (7 shots) | 34, 34, 35 | 2 |
| iPhone 16e, light, trackpad30 | 242, 242, 247 (5 shots) | 243, 244, 247 (8 shots) | 226, 227, 232 | 2 |
| iPhone 17 Pro Max, light, trackpad30 | 242, 242, 247 (11 shots) | 243, 244, 247 (8 shots; one 244, 244, 247) | 226, 227, 232 | 2 |
| iPhone SE, light, trackpad30 | 242, 242, 247 (13 shots) | 243, 244, 247 (2 shots) | 226, 227, 232 | 2 |

At rest both keyboards' keys are 255, 255, 255 (light) and 70, 70, 70 (dark). When the keys start to blank is REL-34's
table: the card's note that the 500 ms hold "is now matched" to Apple's 383 ms does not hold on these films (Cutling 0.44
to 0.63 s, Apple 0.30 to 0.41 s).

## REL-8 The grid peeks its next row and fades at both edges

Verdict: **iPad matches; iPhone differs from the card's count: two whole rows and a cut third, cards 70 pt tall, where
the card says three whole rows and a cut fourth with 56 pt cards.** The fades hold on both.

Sheet: `~/Downloads/Claude/cutling-2.0-proof/REL-8.png`. Runs: `SoftEdgeShotsUITests` on the iPad Air 13-inch (ticket
t1796349612096-5324, passed); the grid scrolled by hand-off taps in the Try It field with the journey seed, light and
dark (iPad t1796350739031-c1d3; iPhone 17 t1796356445856-c7dd, stopped by its cap after its last needed shot); iPhone 17 at rest from `KeyboardTopRowShotsUITests`
(t1796349611734-3267). The card names a mock and holds none ("mock: none needed"), so the reference is its own
"done when" line.

| | iPad Air 13-inch, light and dark | iPhone 17, light and dark |
|---|---|---|
| Rows at the top of the grid | 3 whole rows of 70.0 pt (1025 to 1095, 1102 to 1172, 1179 to 1249), a fourth cut at 17 pt (1256 to 1273) | 2 whole rows of 70.0 pt (574 to 644, 650 to 720), a third cut at 22.67 pt (726 to 748.67) |
| Bottom fade at the top of the grid | the cut row falls from 242 to the panel's 218 over its 17 pt (dark: 54 to 36 on 32) | the cut row falls from 253 to 229 on the panel's 226 over 22.67 pt (dark: 64 to 37 on 34) |
| Top fade at the top of the grid | none: first row's top edge is full white 255 (dark 68) | none: first row's top edge is 255 (dark 69) |
| Scrolled part-way | cut row at the top (1019 to 1045) fading to 223 on 218, cut row at the bottom (1206 to 1273) fading to 222: both edges fade | cut row at the top (568 to 618; dark 568 to 624) fading into the panel, one whole row, cut row at the bottom (700 to 747.33; dark 706 to 749.67) fading: both edges fade |
| Scrolled to the end | last row whole (1197 to 1267) at full white, no bottom fade; top row cut and faded (1018 to 1036) | last two rows whole (598 to 668, 674 to 744) at full white, no bottom fade; top row cut and faded (569 to 592) |

- `SoftEdgeShotsUITests` does not scroll the iPad's grid: its drags start at y 1306, which is the bottom row of keys
  (1281 to 1342), so its "mid" shot equals its "rest" shot (90 pixels differ of 5.6 million). The scrolled iPad frames
  on the sheet come from the tap job. On the iPhone 17 the test run hit its 20-minute cap before its first shot (the
  Mac's load was over 300).
- Seen beside the card: on the first show after an install the picture cutling (Chat) drew a placeholder glyph instead
  of its picture, 6 s and 10 s after the keyboard came up, and its picture once scrolled away and back (iPad, light,
  tap job frames 1-top, 2-part-way, 5-top-again).
- Seen beside the card: in the dark `KeyboardTopRowShotsUITests` rest shot a tip from the main screen ("More options")
  lies over the Try It page's title (the iPhone 17 dark frame on the sheet).

## REL-20 Apple Intelligence keyword suggestions

Verdict: **the states are there (a working line, suggestions under Apple Intelligence's mark, the card growing and
shrinking); the motion differs from "smoothly" in four frames, and one of the four motions and the real model are not
shown.**

Sheet: `~/Downloads/Claude/cutling-2.0-proof/REL-20.png` (dark). Run: ticket t1796358822654-8641, the app launched with
`-KEYWORDS_DEMO` on iPhone 17 and the simulator's recording kept (237 frames in 15.7 s). No Apple film stands beside it.

What the film shows, time from each motion's first changed frame:
- The card opens on "Finding keywords…" beside Apple Intelligence's mark (frame 76).
- Suggestions arrive: the card grows first and its new space stays empty for about 180 ms (frames 84 to 91, +192 to
  +370 ms), then "Suggested" and the eight words are in by +467 ms (frame 95). The recorder left a 358 ms hole inside
  this motion, so not every frame of it was seen.
- Three are taken (three lines to two): frame 186 (+157 ms): "swift" and "salary" hang over the card's bottom edge,
  the card having shrunk ahead of them. Frame 190 (+257 ms): "transfer" and "swift" overlap, and "salary" and "payment
  details" overlap. Landed by +355 ms.
- They come back (two lines to three): frame 219 (+138 ms): "swift" lies over "transfer" and "payment details" over
  "salary". Frame 222 (+210 ms): "swift", "rekening bca" and "salary" overlap. Landed by +308 ms.

Not shown:
- The fourth motion (a kept keyword removed, the demo's 8 s mark): the app took 7.5 s to draw after launch on the loaded
  Mac and the recording ended first. A longer recording is queued as ticket t1796366245226-bfc4 (script
  `jobs/kwdemo.sh` in the session's scratch folder `proof/`).
- Light: its launch call took 99 s and the film holds the launch only.
- A tap that keeps or dismisses a suggestion, and the real model writing words: the demo plays fixed words by itself,
  and no simulator and no attached phone (the owner's iPhone 15) runs Apple Intelligence. The card's own note asks for
  that device check; it is still open.

