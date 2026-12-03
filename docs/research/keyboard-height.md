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
