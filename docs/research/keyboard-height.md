# How a custom keyboard should get its height

Question: how should Cutling's keyboard stand as tall as Apple's on every device (each iPhone, the iPhone Duo's two
screens, iPad, landscape, phones not yet released) without a table of measured heights per screen size?

## Findings

- Apple, App Extension Programming Guide, Custom Keyboard, "Adjusting a Custom Keyboard's Height"
  (developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/CustomKeyboard.html, read
  2026-12-03): "By default, a custom keyboard is sized to match the system keyboard, according to screen size and device
  orientation." Height is changed with a height constraint on the primary view; the width is always the screen's.
- Divvun's giellakbd-ios (shipping, Apache-2.0; saved in docs/research/iphone-duo/code/divvun_giellakbd-ios--Keyboard-
  Models-KeyboardHeightProvider.swift) sets its own height from a table keyed by screen diagonal, with device overrides
  (iPhone Duo inner screen 301/267) and a crash-logger report for any diagonal it does not know: the table approach, and
  its cost (every new device needs an entry).
- Cutling until now: its own height constraint at priority 999 from a table by screen height (327.67, 308.67, 308, 243,
  iOS 17 grid 132), each measured against Apple's keyboard on one simulator. Unmeasured sizes fall into the nearest row.
- Cutling's launch log on the iPhone SE read the keyboard view at 260 pt in viewDidAppear, where Apple's keyboard
  stands 245: whether that 260 is iOS's default for a custom keyboard is not yet known (next: log the system's own height
  constraint on every simulator).

## Measured: iOS's default height for a custom keyboard (iOS 27.2 simulators, scripts/keyboard-height-probe.sh)

iOS's own height constraint on the keyboard's view as it first appears, against Apple's keyboard above the system row
(its top edge to the screen's bottom, less the 72.67 pt globe row on Face ID phones, filmed):

| Device (points) | iOS default | Apple's keyboard |
|---|---|---|
| iPhone 18 Pro Max 440x956 | 224 | 255 |
| iPhone 17 402x874 | 226 | 236 |
| iPhone 16e 390x844 | 216 | 236 |
| iPhone SE 375x667 | 216 | 244.5 |
| iPhone Duo outer 466x678 | 245 | not filmed |
| iPad Air 13" 1024x1366 | 325 | not filmed |

Once the keyboard sets its own height, iOS's constraint takes that value. The default is not Apple's keyboard, and the
gap is not one number (31, 10, 20, 28.5), so it cannot be turned into Apple's height by a constant.

## Decision

The containing app sees Apple's keyboard's real frame whenever one of its own fields shows it
(UIResponder.keyboardWillChangeFrameNotification / keyboardFrameEndUserInfoKey). The app records that height per screen size
and orientation in the App Group, and the keyboard stands that tall: measured on the person's own device, in their own
setting (predictive row on or off), for every model, the iPhone Duo's two screens, iPad and landscape, with no table.
Cutling's own keyboard posts Darwin notices as it appears and goes, so the app records only Apple's. Until a size has a
recording, the keyboard takes iOS's default height.

## First build of the decision, and what it showed (iOS 27.2 simulators)

- A keyboard extension cannot place its view on the screen: converting its view to the screen's coordinate space gave
  the window's own coordinates (the view's bottom at 245 read as 711 pt above the screen's bottom on a Pro Max), so the
  row iOS draws under it cannot be measured from inside.
- Apple's keyboard frame depends on the field: Cutling's search field turns autocorrection off, so Apple's keyboard there
  has no predictive row, and its frame starts above the visible panel (337 pt on a Pro Max against a panel 327.67 tall).

So the keyboard uses both frames the app sees instead: Apple's tallest A (the predictive row on) and Cutling's own C,
with the view height V Cutling stood at when the app saw C. Cutling stands at V + (A - C): whatever iOS adds around a
keyboard (the globe row under a custom one, the space above the panel) is in both frames and cancels.
