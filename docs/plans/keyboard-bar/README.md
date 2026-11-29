# The keyboard without its top bar: a design for the owner to pick

Nothing here is built. Today the Cutling keyboard spends a full row on "Add from Clipboard" and the open-app
arrow: 62 of its 294 points on iPhone, 88 of 402 on iPad. This note names the design I recommend, says where each
thing on that row goes, and what the change costs. What other keyboards do is in [research.md](research.md); build
cards for the recommended design are in [cards.md](cards.md).

**Pictures:** `~/Downloads/Claude/cutling-keyboard-bar/`

| File | Shows |
|---|---|
| `00-start-here.png` | The decision on one page: the counts, today beside the recommendation on iPhone and iPad in light and dark, what each control becomes, the costs, the two alternatives |
| `sheet-iphone-light.png`, `sheet-iphone-dark.png`, `sheet-ipad-light.png`, `sheet-ipad-dark.png` | Today and the three designs side by side in six states: at rest with Full Access on and off, reaching Add from Clipboard with it on and off, the toast, the free-limit hand-off |
| `iphone-light/`, `iphone-dark/`, `ipad-light/`, `ipad-dark/` | Every cell of the sheets as a whole frame at the capture's own pixel size, labelled, plus `side-by-side-*.png`: the four designs abreast at full size for each of the six states |
| `add-key-glyph.png` | The Add key with Cutling's own add symbol and with a bare plus |
| `calibration-iphone-light.png`, `calibration-ipad-light.png` | The real capture beside the same state drawn by the mock's code |

Light frames are the store's own captures (`fastlane/screenshots/en-US/…01_KeyboardInMessages.png`); "Today, Full
Access on" is that capture untouched. Dark frames stand on the only real dark captures of the keyboard (iOS 27.2,
taken mid fill-in on the Try It page). In every other picture only the keyboard's own view is drawn, from
`mocks/spec.json` by `mocks/build.mjs`; the app above it, the keyboard's rim and the globe row are the capture.
Drawn keys, labels and glyphs sit within 2 px of the real ones (1290 px wide frame). To draw them again:
`cd mocks && bun build.mjs && bun sheet.mjs` (about 8 minutes).

## Recommended: the Add key

The top bar goes and the grid takes its row. A small Add key sits beside delete, the same size and surface, with
Cutling's add symbol on it (the one the Control Center control "Add from Clipboard" already carries). A tap opens
a two-line system menu: **Add from Clipboard** and **Open Cutling**. The top row comes back only while it has
something to say: the free-limit hand-off, the Full Access line, a fill-in. The keyboard keeps its height in every
state, so nothing in the app above it moves.

The key is small because Apple's own keyboards keep their now-and-then keys small in the bottom row (emoji,
dictation); with the Add key, Cutling's row has the same outline of two small keys, a space bar and a wide return.
It opens a menu because a key cannot carry a label and a first, curious tap should save nothing, which is how the +
beside the Messages field works.

## Cutlings in view at rest

| | Today | Recommended | A: Add key in the grid | B: tucked bar |
|---|---|---|---|---|
| iPhone, 440 pt wide, 2 columns | 4 whole + 2 cut off | **6 whole + 2 cut off** | 5 whole + 2 cut off | 6 whole + 2 cut off |
| iPad Air 13-inch, 5 columns | 10 whole + 5 cut off | **15 whole + 5 cut off** | 14 whole + 5 cut off | 15 whole + 5 cut off |
| iPad Air 11-inch, 4 columns | 8 whole + 4 cut off | **12 whole + 4 cut off** | 11 whole + 4 cut off | 12 whole + 4 cut off |

The grid grows from 180 to 242 pt on iPhone (120 to 170 in landscape) and from 240 to 328 pt on iPad. On iPhone the
cut-off row shows 26 of its 64 points, which is the icon and the name.

## What each control becomes

| Today | Recommended design |
|---|---|
| Add from Clipboard | The first line of the Add key's menu. It does what it does today: saves the clip, shows the toast, scrolls to the new cutling, pulses a duplicate. |
| Enable Full Access for Clipboard | Shown when it is needed, no longer all the time. With Full Access off it is the first line of the Add key's menu, and it takes the top row (today's line, unchanged) after someone taps an image cutling, until the keyboard closes or a cutling is typed. |
| The open-app arrow | Open Cutling, the menu's second line. The empty keyboard ("Open Cutling to add snippets") becomes tappable. The hand-off keeps its own arrow. |
| "5 of 5 free used. Unlock to save this." | Unchanged. It takes the top row while it shows, and the grid is at today's height until it leaves. |
| Toasts: Added!, the two free-count toasts, Clipboard Empty, the two limits | The same capsule in the same place, floating over the first row for its 1.5 seconds and only as wide as its words. "Full Access Required" gives way to the Full Access line, which stays and can be tapped. |
| The fill-in bar | Unchanged. The Add key is dimmed until the fill-in ends. |

## What it costs

- Saving a clip takes two taps, or one press, slide and release. Today it takes one.
- Nothing on the keyboard says "clipboard" until the Add key is tapped. No numbers exist on how often it is.
- With Full Access off the prompt stops showing all the time, so fewer people may turn it on.
- The space bar is 58 pt narrower on iPhone (214 pt on a 440 pt phone, 149 on a 375 pt one) and 80 pt narrower on
  iPad. At 320 pt with Cutling's own globe drawn (iPhone SE with Display Zoom) the small keys go to 44 pt and
  return to 76, so the space bar keeps 76.
- A toast covers part of the first row while it shows. The hand-off and the Full Access line push the grid down by
  62 pt when they arrive. A typed cutling clears the row but keeps its place, and the grid goes back up when the
  keyboard next closes, so no key ever moves under the thumb.
- Two new strings in the keyboard's 76 languages (Open Cutling, the Add key's VoiceOver name), and the setup
  guide's line "tap the 'Add from Clipboard' button" is rewritten in all 76.
- The store's frame 1 on iPhone and iPad shows the bar, so it is captured again.
- KB1, proved on 2026-11-30: a tap on the Add key opens the system menu (Add from Clipboard, Open Cutling) inside
  the keyboard, and the keyboard stays up, on the iOS 27.2 simulator on an iPhone 18 Pro Max and an iPad Air 11-inch,
  light and dark (integration run 1:
  `~/Downloads/Claude/cutling-keyboard-bar/built/integration-{iphone,ipad}-27.2/after-*-02-menu-full-access.png`,
  and `after-*-12-menu-no-full-access.png` with Full Access off). iOS 17.2 is still to run. The fallback was not
  needed.

## The alternatives

**A · Add key in the grid.** Add from Clipboard becomes the grid's first key, labelled, as Apple puts Add Stickers
among the stickers. One tap, and its words are always in view. It takes the best place in the grid (5 whole
cutlings on iPhone, every cutling one place along), it scrolls away with the list, and Open Cutling has no home.

**B · Tucked bar.** Today's bar, unchanged, hidden above the first row; pulling the grid down brings it out.
Nothing new to build or translate, and the same room as the recommendation. Nothing on screen says it is there, so
for anyone not told, saving from the clipboard is gone.

Weighed and dropped: a thinner bar (a 30 pt row is under Apple's 44 pt touch target), and showing the bar only
after something is copied, as iOS 27 and Gboard show their paste button (people copy all day, and a row that comes
and goes moves every cutling under the thumb). A + key that saves on the first tap was dropped too: a slip beside
delete would save whatever was copied, and a free person has five places.

## The owner's calls

1. Recommended, A or B.
2. The Add key's glyph: Cutling's add symbol or a bare plus (`add-key-glyph.png`). A bare plus on a keyboard can
   read as a key that types +.
3. Whether Open Cutling stays. Without it the menu has one line, and the Add key should then save on a tap.

One thing outside this design: on the iPhone Duo's inner screen the keyboard is 402 pt of a 669 pt screen. The
row freed here could shorten the keyboard there instead of adding a row; that is a separate decision.
