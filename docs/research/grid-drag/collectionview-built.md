# The main grid on UICollectionView, built (ASG276, parent ASG264)

Built and measured 2026-11-29 on the queue's simulators: iPhone 18 Pro Max (iOS 27.2, 440 x 956 pt, 3x), iPad (iOS 27.2) and iPhone 15 Pro (iOS 17.2). Every claim names its run; artefacts are copied out of the queue to `~/Shared/cutling-frames/grid-cv/<run>/` and the pictures that matter to `~/Downloads/Claude/cutling-grid/`. UNSURE marks what was seen but not settled; NOT RUN marks what was not tried.

## What was built

| Piece | File | What it is |
|---|---|---|
| The grid | `Cutling/CutlingGrid.swift` | `UIViewControllerRepresentable` around a `UICollectionView`: diffable data source (sections tip, Pinned header, Pinned, Cutlings header, Cutlings), compositional layout (columns from `GridColumns`, 12 pt gaps, 16 pt insets, the card height scaled with Dynamic Type), cells that host `CardView` through `UIHostingConfiguration` |
| Column maths | `Cutling/GridColumns.swift`, `Tests/GridColumns` | what SwiftUI's `.adaptive(minimum: 160, maximum: 240)` did, as a pure function with its own test |
| The card | `Cutling/CardView.swift` | the card's look only: no menu, no drag, no tap, no sheets (all of that moved up), the ••• a button, in Select mode a picture the collection view's selection toggles |
| What a card does | `Cutling/MainContentView+Cards.swift` | copy, share, pin, copy as plain text, edit, duplicate, info, delete, the fill-in and info sheets' state |
| The screen | `Cutling/MainContentView.swift` | title, search, toolbars, sheets, the tutorial, two modes (browse, select), Sort inside the More menu; 2,260 lines became about 1,200 |
| Order rules | `Cutling/GridReorder.swift`, `Tests/GridReorder` | `moved(sources:before:)` and `sortOrders`, which the drop uses; the live-order helpers of the SwiftUI drag are gone |

What UIKit does now, and was SwiftUI's or hand-made before:

- **Carrying and reordering**: `dragDelegate` (`itemsForBeginning`, `dragPreviewParametersForItemAt` with the card's continuous-corner path and a clear background), `dropDelegate` (`dropSessionDidUpdate` answers `.move` inside the card's own group and `.cancel` elsewhere, `performDropWith` writes the new order through `GridReorder` and calls `coordinator.drop`), `reorderingCadence = .immediate`.
- **Select mode**: `isEditing`, `allowsMultipleSelectionDuringEditing`, `shouldBeginMultipleSelectionInteractionAt`; the hand-made pan gesture, the frame map and the 5 ms auto-scroll timer are gone.
- **The menu**: `contextMenuConfigurationForItemsAt` with a `UIMenu` (Copy, Share, Pin in one medium-size row, then the rest), a hosted preview and a rounded targeted preview.
- **The Reorder list** (separate mode) is gone; its Sort menu moved into the More menu as a submenu.

## Findings on the way (each cost a run)

- `contextMenuConfigurationForItemAt` (deprecated in iOS 16) is never asked on iOS 27.2; a card then lifts and nothing else happens. `contextMenuConfigurationForItemsAt` is.
- A drag to the search field no longer types text: the collection view's drop interaction spans the screen under the bars, claims the session and refuses it off the cards. Dragging out to another app's window is not changed (same item provider as before) and NOT RUN.
- `keyboardLayoutGuide.usesBottomSafeArea = false`, or the cards stop above the bottom bar instead of running under it.
- The editor's push and pop left the grid 52 pt away from where it was scrolled; the controller now keeps the offset from the top across `viewWillDisappear` and `viewDidAppear`.
- Cards in the accessibility tree: a button whose identifier starts with `cutlingCard` (the icon, name and ••• inside it carry the plain identifier). Tests find the card by that prefix and its size.

## Measured so far (iPhone 18 Pro Max, iOS 27.2 unless said; runs under `~/Shared/cutling-frames/grid-cv/`)

| What | Result | Run |
|---|---|---|
| Rest frames of every card and header, light and dark, against the build before | 92 frames, 0 beyond 1 pt (cards the old build drew off screen are not in a collection view) | `base-iphone2`, `new-iphone2` |
| Screenshots of the 14 states against the build before (3 % fuzz, status bar cut) | rest, scrolled, folded, search: 0 differing pixels; Select empty and with two selected 4 %: 8 pt extra gap above the cards from the tip's inset (fixed in `f1c3b24a4`, not re-shot); search with no results: the keyboard differs; menu, copied: under 0.1 % (animation phase) | `new-iphone3` |
| Two-finger slide in Select mode | selects the 6 cards from card 0 to card 5 on iPhone, 5 on iPad; a tap on a selected card deselects it | `new-iphone3`, `slide-ipad` |
| Select by tap, trash with its confirmation, tip above the cards, editor round trip with scroll kept | pass on iPhone (round trip after the fix) | `new-iphone4` |
| Drag three places and relaunch, release in place, edge scroll, flick, pinned boundary, hold opens the menu | pass on iPhone and iPad | `drag-iphone-1`, `drag-ipad-1`, `drag-ipad-2` |
| Walkthrough, Pinning | `PinningUITests` passes (iPad); the walkthrough tests fail at typing the name in the old build and the new one alike (iPad seat), so the grid's spotlight steps are NOT RUN | `tutorial-ipad`, `tutorial-base-ipad` |
| Timing, 5,000 text and 500 image cutlings | the first build took 330 ms per grid update (every update rebuilt a 5,500-item snapshot); the next commit applies the snapshot only when order or grouping changes. Not re-measured | `new-iphone4` |

## Open defects (fail until fixed, not rows)

1. **Hold lift is x1.035, Shortcuts' is x1.06.** The green banknote icon of the held card measures 88 x 53 px against 85 x 52 at rest (`drag-iphone-1/run.mp4`, 30 fps, icon colour mask); the card's white outline 612 against 594 px. Shortcuts' tile: 195 to 206 pt (`cutling-vs-shortcuts.md`). Suspect the custom `UITargetedPreview` of the menu's highlight; a variant with the system's own is queued (`dbg-iphone`, `testHoldVariant0` / `1`).
2. **Across a row on iPhone nothing swaps** (`testAcrossRow` fails on iPhone, passes on iPad), and `testCancelOffTheGrid` reads a changed first row. `dropdbg` logging is built into `cutling-grid-dbg` and queued.
3. **iOS 17.2: a drag three places does not move the card** (`new-ios17`), and a search typed crashes the app in XCTAutomationSupport after a burst of fault logs (`new-ios17`, `Cutling-2026-11-29-215737.ips`). Both queued with fault capture (`dbg-ios17`).
4. **The stress seed's drag moved nothing** (`stress-iphone`; the slide selected 6 of 6). Queued with drop logging.
5. The carried card's place showed a 25 % ghost where Shortcuts leaves it empty: fixed in the last commit (hidden while carried), not yet filmed.
6. A drag let go on the search field types the card's text on iPhone (the field sits outside the grid) and nothing on iPad.

## Not done

Per-frame comparison against Shortcuts of the carry, slide and drop; Select against Photos and Files; the walkthrough's grid steps; drag out to another app and drop in; Reduce Motion and VoiceOver; the before and after sets in `~/Downloads/Claude/cutling-grid/`; iOS 17.2 states. All need the iPhone seat, which other sessions' tickets hold for hours.
