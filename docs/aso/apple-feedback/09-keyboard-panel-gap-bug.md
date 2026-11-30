# Feedback draft 09: third-party keyboard panel first appears 17 pt too tall (bug, duplicate of FB24460699)

**Title:** Third-party keyboard's panel first appears 17 pt taller than its input view, with an empty strip above it, until the next keyboard switch (dup of FB24460699)

**Topic:** Developer Technologies & SDKs, platform iOS, technology UIKit
**Type:** Incorrect/Unexpected Behavior

## Description

Duplicate of FB24460699 (Developer Forums thread https://developer.apple.com/forums/thread/843093), filed with measurements from our keyboard.

Summary. On iOS 27.2, the first time a third-party keyboard appears in a fresh keyboard process, the keyboard panel is 17 pt taller than the extension's input view. The extra 17 pt is an empty strip in the system's part of the panel, above the extension's view. It stays until the user switches keyboards; every later appearance is the right height.

Steps to reproduce.
1. Install a third-party keyboard (ours: Cutling) and enable it in Settings > General > Keyboard > Keyboards.
2. Launch an app with a text field and make sure the keyboard extension is not running (fresh install, or after the process has ended).
3. Tap the field, touch and hold the globe key and choose the third-party keyboard.
4. Measure the panel (backdrop top to screen bottom).
5. Switch away and back, or dismiss and show the keyboard again, and measure again.

Expected. The panel is the input view's height plus the system's bottom row every time: 346 pt on iPhone 18 Pro Max for our 272 pt input view.

Actual. On the first appearance the panel is 363 pt (17 pt taller), with an empty strip above the extension's first row. Every later appearance is 346 pt.

What we measured (iOS 27.2 simulator runtime 24B8117, iPhone 18 Pro Max, 440 x 956 pt, read from screenshots by script):
- First appearance on a cold process: panel 363.0 pt. Later appearances in the same run: 346.0 pt (panel top at 610.0).
- A probe in the extension's `viewDidLayoutSubviews` on that cold start: the input view's height goes 956, then 245 (the system default for a cold switch), then 272 at 0.4 s and stays 272. Our height constraint reads 272 from the first layout, the size class is already known (horizontal compact, vertical regular) and the safe area insets are 0.
- So the extension's view is the right height from 0.4 s on; the extra 17 pt is outside it, in the part of the panel the system draws. Nothing in the extension sets it.

The forum thread reports the same 17 pt gap after switching apps, reproduced with every third-party keyboard tried, which fits a system cause.

Attached: first appearance (363 pt panel, empty strip above the first row) and a later appearance in the same run (346 pt), both full-resolution simulator screenshots.
