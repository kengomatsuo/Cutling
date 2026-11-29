# Cutling's grid drag beside Shortcuts, frame by frame

Card ASG264, measured 2026-11-29 on the queue's simulators with `CutlingUITests/GridDragUITests.swift` (one gesture, `XCUICoordinate.press(forDuration:thenDragTo:withVelocity:thenHoldForDuration:)`, the same call on a Cutling card and on a Shortcuts tile). Every number below is read from a screen recording of the run, frame by frame at the recording's own timestamps (about 60 fps while something moves, none while nothing does), points are the 440 pt wide phone (iPhone 18 Pro Max, iOS 27.2). UNSURE marks what was not settled; NOT RUN marks what was not tried.

## What was built

| Path | Used on | What it is | Source it was built from |
|---|---|---|---|
| System reorder | iOS 27 and macOS 27 and later | `ForEach(...).reorderable(collectionID: isPinned)` on each group's cards, `reorderContainer(for: CutlingPayload.self, in: Bool.self, isEnabled:)` and `dragContainer(for: CutlingPayload.self)` on the `LazyVGrid`; the outer `.dropDestination` for what other apps drop in is unchanged and encloses the container | Apple page `pages/apple_swiftui_reordering-items-in-lists-stacks-grids-and-custom-layouts.md` (multiple collections: "Reorder items across multiple collections"; custom transfer: "Support drag and drop outside your container"; drop destination enclosing the container); `pages/apple_swiftui_view_reordercontainer_for_isenabled_move__.md`, `..._dragcontainer_for_in____.md`; WWDC26 session 271 transcript (`pages/wwdc26_271_drag_drop_swiftui.txt`: "3:40 Add reorderable", "4:40 reorder container in a multi-collection layout", "7:50 Add dragContainer"); the SDK's own interface, `SwiftUI.swiftmodule/arm64e-apple-ios.swiftinterface` of the Xcode 27 SDK, lines 12665-12766 (`reorderable`, `reorderContainer` overloads, `ReorderDifference`, `Destination.Position` = `.before(ID)` or `.end`) and 32170-32205 (`draggable(containerItemID:)`, `dragContainer`) |
| Fallback | iOS 17 to 26, macOS 14 to 26 | `onDrag` on the card (item provider from `NSItemProvider.register(_:)`), `onDrop(of: [.cutling], delegate:)` on every card and on the grid, live order in `@State` while held, one write on release | the idea of a held card trading places with the card it enters is `docs/research/grid-drag/code/visfitness-reorderable--ReorderableStack.swift` and `--Position.swift` (MIT, a 1-D stack); its drag gesture, offset and zIndex were NOT used, because a hand-made `DragGesture` would replace the system's drag session and with it drag-out to other apps. The `DropDelegate` is Apple's API (SwiftUI interface line 2879, `validateDrop`, `dropEntered`, `dropUpdated`, `performDrop`). |
| Order rules | both | `Cutling/GridReorder.swift`, checked by `Tests/GridReorder` (`./Tests/GridReorder/run.sh`, all pass): `moved` (swap with the card entered), `moved(sources:before:)` (what the system reports), `shown` (live order of one group), `sortOrders` (only the cutlings whose number changes) | written for this card |
| Save | both | `CutlingStore.setSortOrders` saves once and calls `enqueueSave` for the changed cutlings only (the Reorder list's `moveCutlings` still re-enqueues all) | `setPinned` in the same file |

## The recordings

| What | Recording (queue artefacts copied out, kept outside git) |
|---|---|
| Cutling, system reorder path, iOS 27.2 | `~/Shared/cutling-frames/grid-drag/ios27-set-r1/run.mp4` (+ `test.log`, `shots/`) and `ios27-search-r2/` |
| Cutling, fallback path, iOS 27.2 | `~/Shared/cutling-frames/grid-drag/cutling-drag-r7/run.mp4` (three places) and `cutling-set-r1/run.mp4` (the other rows) |
| Cutling, fallback path, iOS 17.2 (iPhone 15) | `~/Shared/cutling-frames/grid-drag/ios17-set-r1/` (the recording on this simulator is short: only the last 3 s of the run were kept, so its numbers come from `test.log` and `shots/`) |
| Shortcuts, iOS 27.2 | `~/Shared/cutling-frames/grid-drag/shortcuts-set-r1/run.mp4` |
| PinningUITests (the ASG262 walk, to the end, passes) | `~/Shared/cutling-frames/grid-drag/pinning-final/` , keyboard shot `pinning-final/shots/07_keyboard_pinned_first.png` |

Frame strips (repo, `docs/research/grid-drag/frames/drag/`, 4 frames a second, left to right, `scripts/drag-strip.sh`): `ios27-drag3.png`, `ios27-flick.png`, `ios27-across-row.png`, `ios27-release-in-place.png`, `ios27-cancel-off-grid.png`, `ios27-edge-scroll.png`, `ios27-pinned-boundary.png`, `fallback27-drag3.png`, `shortcuts-drag3.png`, `shortcuts-flick.png`, `shortcuts-release-in-place.png`, `shortcuts-cancel-off-grid.png`.

## The numbers: hold, lift, carry, slide, drop

Shortcuts is the library's two-column grid of 195 x 112 pt tiles; Cutling's card is 198 x 139 pt. The hold is `press(forDuration:)` of 0.45 s on a tile (a longer hold opens the tile's menu first, and moving then slides over the menu items, `shortcuts-set-r1` first run) and 0.6 s on a card; the drag is `.slow` (250 px/s).

| | Shortcuts (Apple) | Cutling, system reorder (iOS 27) | Cutling, fallback (iOS 27.2) |
|---|---|---|---|
| Lift: size at the first frame that changes, then at the top | 195 -> 207 pt wide on the left edge going 20 -> 14 pt (x1.06); earlier session measured x1.07 over 490 ms (`README.md`) | 198 x 139 -> 202 x 143 -> 210 x 149 pt (x1.06 wide, x1.07 high) | 198 x 139 -> 204 x 143 (+34 ms) -> 210.7 x 149.3 pt (x1.064, x1.066) |
| Lift: time from the first changed frame to the top | at least 450 ms (it was moving at the first frame) | 370 ms (first frame already x1.02) | 240 ms |
| Lift shadow, luminance 2 / 6 / 12 pt under the card (rest: 240 / 240 / 253 on a 243-253 ground) | tile shadow #E0E2E6 -> #D1D1D1 (`README.md`; not re-measured) | 207 / 212 / 231 (about 33 darker at 2 pt, gone by 20 pt) | 210 / 216 / 235 |
| **FAIL** Carried, size against rest | 206 x 119 pt = the lifted size, x1.06 (`carry-shortcuts-iOS27.2-fullres.png`: 619 x 356 px of 585 x 336) | 172 x 121 pt, x0.87 of the card (`carry-cutling-iOS27-reorder-fullres.png`: 516 x 364 px); the table's earlier x0.85 came from the same carry | 170 x 120 pt, x0.854 |
| The held card's place | the place stays, the tiles around it close up at once | the place empties at once (a gap, no ghost) | the place stays as the card at 25 % |
| A neighbour slides one place (travel) | 205 pt: 90 % after 183 ms, within 1 pt after 233 ms, no overshoot | 210 pt: from 13 % to 93 % in 235 ms, within 1 pt about 580 ms after the first visible frame, no overshoot | 210 pt: 90 % after 131 ms, within 1 pt after 360 ms, overshoot 2.3 pt (the grid's `spring(duration: 0.35, bounce: 0.2)`) |
| Drop: from release to settled | tile lightens while held over the slot, settles after release (not timed: UNSURE) | the preview shrinks into the slot in about 0.1 s (system) | the preview shrinks in 0.14 s (system) |

Reading: the lift (x1.06) and its shadow match Shortcuts'. The carry does not: Shortcuts carries its tile at the lifted size (x1.06, a translucent tile with a thin edge and a soft shadow), Cutling's card shrinks to x0.85-0.87 on both paths. That is a FAIL, not a difference to note (section "Carry: FAIL" below). The neighbours' slide is the place where the three differ: Shortcuts' neighbours move in about 0.2 s without bounce; the system reorder on iOS 27 takes the same first 0.24 s with a longer tail (about 0.58 s to rest); the fallback is faster to the first 90 % but bounces 2.3 pt, because it uses the grid's own spring. No haptic was recorded: the simulator plays none.

## Carry: FAIL (open)

Target, from the Shortcuts recording at the moment the tile is carried over the others (full-resolution crop in `~/Downloads/Claude/cutling-drag/carry-shortcuts-iOS27.2-fullres.png`, 1320 px wide): tile 206 x 119 pt (rest 195 x 112, x1.058 wide and x1.060 high), translucent (a measured alpha of about 0.76 to 0.89; the tiles under it show through), a one-pixel lighter edge, corner radius as at rest, the shadow of the lift; it sits under the finger where it was picked up. Cutling carries a card of 172 x 121 pt (rest 198 x 139): x0.87 wide, x0.87 high, nearly opaque, the lift's shadow (`carry-cutling-iOS27-reorder-fullres.png`, `carry-cutling-fallback-fullres.png`).

What the SDK gives, read in this session:
- iOS 27 path: the carried preview of `reorderable` / `reorderContainer` has no modifier for its size, opacity or shadow. `dragPreviewsFormation` and `dropPreviewsFormation` are `@available(macOS 26.0, *) @available(iOS, unavailable)` in the Xcode 27 SDK's `SwiftUI.swiftmodule/arm64e-apple-ios.swiftinterface`, lines 25116-25127 (a build for iOS fails with "'DragDropPreviewsFormation' is unavailable in iOS"). `draggable(containerItemID:)`, `dragContainer`, `dragConfiguration` (lines 32190-32232, 19624-19720) take no preview. `contentShape(.dragPreview, shape)` is already set on the card (`CardView.swift`) and changes the outline only.
- iOS 17-26 path: `onDrag(_:preview:)` (interface line 32183) takes a preview view, so the carried card can be drawn. Tried in this session: the card itself as the preview at its grid size, at x1.06, and at alpha 0.8 (`-DRAGVARIANT 1..3`, `testCarry*`). The first attempt (the modifier's own `content` as the preview) draws an empty shape; a real card view as the preview opened the long-press menu instead of lifting in the recordings I could read, and the screen recorder kept no frames of the lift in most of these runs (`carry27-r3`), so the screenshot loop (`carry27-r4`, `carry17-r4`) was added; its frames did not settle whether the system rescales a custom preview. Not settled, and the experiment code is removed again (the tree holds nothing of it).
- What would carry the card exactly: a drag of Cutling's own (gesture, offset, shadow, live neighbours), which drops the system drag session and so drag-out to other apps and the Apple reorder container; or the system drag session kept for leaving the app with its preview hidden inside the app. Both are decisions for the owner; neither was built.

Per-frame data that exists (from the recordings, every frame the recorder kept, lift to settle of the three-place drag): `frames/drag/data/cutling-ios27-drag3-perframe.txt` (the held card's white bounding box and the Home Address icon's x), `frames/drag/data/cutling-fallback27-drag3-perframe.txt` (the same, fallback), `frames/drag/data/shortcuts-drag3-leftedge-perframe.txt` (the left edge of the leftmost tile in the first row). The aligned per-frame comparison of every interaction (box, scale, opacity, shadow profile, corner radius against the 1 pt / 2 % rule) was NOT done: the carry fails it, and the recorder lost the gesture frames in several runs.

## Which native API carries a tile at the lifted size (UIKit, read and probed)

Shortcuts' library is a `UICollectionView`: its accessibility tree shows a `CollectionView` of `Cell` elements labelled "New Shortcut, No actions" (`~/Shared/cutling-frames/grid-drag/shortcuts-r1/test.log`, the TREE dump from line 23). Its carry (206 x 119 pt, x1.06, translucent) therefore comes from UIKit's own drag lift, not from SwiftUI's.

Headers read (iOS 27.2 SDK, `UIKit.framework/Headers`): `UICollectionView.h` line 382 `dragInteractionEnabled`, 389 `reorderingCadence`, 478-480 `beginInteractiveMovementForItemAtIndexPath` / `updateInteractiveMovementTargetPosition` / `endInteractiveMovement`, 560 `dragPreviewParametersForItemAtIndexPath`, 616 `dropSessionDidUpdate:withDestinationIndexPath:` (returns a `UICollectionViewDropProposal`, line 656), 632 `dropPreviewParametersForItemAtIndexPath`; `UIDropInteraction.h` lines 98-109 `precise` and `prefersFullSizePreview` ("wants the preview to be shown at its full original size, not scaled smaller", same-app drags only); `UIDragPreviewParameters.h`. (`installsStandardGestureForInteractiveMovement` is on `UICollectionViewController`, not on the view.)

Probe: a `UICollectionView` of 11 cards, each a SwiftUI card in a `UIHostingConfiguration` cell at Cutling's card size (`code/uikit-probe--DragProbe.swift`, run on the iOS 27.2 simulator with the same slow drag, `code/uikit-probe--DragProbeUITests.swift`, recording `probe27-r1/run.mp4`). Carried card at full resolution in `~/Downloads/Claude/cutling-drag/carry-uikit-collectionview-*-fullres.png`:

| Mechanism | Carried card against its rest size | Corners, shadow, opacity |
|---|---|---|
| Interactive movement (own long-press gesture, `beginInteractiveMovement...`) | the real cell, about x1.0 | rounded, opaque, no lift scale |
| Collection view drag and drop, default preview | square-cornered translucent snapshot | square corners |
| Collection view drag and drop with `dragPreviewParametersForItemAt` (rounded `visiblePath`, clear background) | **210 x 140 pt of 198 x 139: x1.06-1.07**, as Shortcuts' x1.06 | rounded, lifted shadow, slightly translucent |
| Cutling's grid with one `UIDragInteraction` and one `UIDropInteraction` on its scroll view (`code/uikit-probe--WindowCardDrag.swift.txt`; a snapshot preview with its own `UIDragPreviewParameters`, `prefersFullSizePreview = true`) | **169 x 121 pt: x0.86** (`carry-cutling-uikit-window-drag-fullres.png`) | rounded, shadow, slightly translucent |
| Same, the preview made from a rendered `UIImageView` | the drag did not start | |

So the mechanism that reaches Shortcuts' carry is a collection view's own drag and drop with `UIDragPreviewParameters`. The same parameters on a drag interaction of my own, on SwiftUI's scroll view, did not: the carried card stayed at x0.86 with or without `prefersFullSizePreview`. What differs is the preview's source (a live cell inside a collection view against a snapshot of a SwiftUI region) and the drop target (the collection view's own); which of the two sets the scale is UNSURE.

Not built: the grid as a `UICollectionView` with `UIHostingConfiguration` cells. It would replace `gridScrollContent`'s `LazyVGrid` and everything that rests on it: the Pinned header and fold, the section headers, drag-to-select with the cards' global frames, the tutorial's anchors and spotlight, the zoom transitions, iOS 18 scroll position, the tip banner, the large title and search collapsing with the scroll view, and the cards' context menus; macOS would keep the SwiftUI grid (no `UICollectionView`). It is the only route found that reaches the lifted carry on iOS 17-27 with drag-out to other apps and drop-in kept, and it is a rewrite of the main screen, not a patch.

## Every interaction

Pass is what the test asserts; "same" means Cutling does what Shortcuts does in the recording.

| Interaction | What Apple does (Shortcuts, iOS 27.2) | Cutling, iOS 27 system reorder | Cutling, fallback (27.2 / 17.2) |
|---|---|---|---|
| Long press, lift | grows x1.06, shadow, menu at about 0.7 s (`README.md`) | pass: grows x1.06, shadow, menu opens with a hold and no move (`testHoldStillOpensMenu`) | pass on both |
| Drag three places along, slowly | tile 0 to place 3: tiles shift one by one as the preview passes, lands in place 3 (`shortcuts-drag3.png`; the library order afterwards 6,5,4,[tile],3,2) | pass: 0 to 3, order saved, the same after a relaunch (`testDragThreePlaces`, strip `ios27-drag3.png`) | pass on both, saved and kept after a relaunch |
| Fast flick, five places | lands in the last place (`shortcuts-flick.png`) | pass (`testFlick`) | pass on both |
| Across a row (neighbour) | not run on Shortcuts | pass (`testAcrossRow`) | pass on both after `dropUpdated` was made to retry once per card (on 17.2 the first try did not swap: the neighbour can be entered before the drag's item is asked for; `ios17-set-r2`, `ios17-final-r3`) |
| Across the Pinned / Cutlings boundary | not applicable | handled by refusing on release: a pinned card dropped among the others goes back (`testPinnedBoundary`). While held, the other group's cards still make room for it (a collection of its own is a drop place for the system): UNSURE if that can be switched off | refused the same way on release; the other group does not make room (the fallback only trades inside the dragged card's group) |
| Drag out to another app, and back in | NOT RUN (a second app cannot be driven with this gesture) | the card leaves as text: dropped on the search field it types its value (`testDragOutAsText` passes); other apps, Mac windows and Split View NOT RUN | the same test passes on both |
| Drop text or an image in from another app | NOT RUN | not changed: the outer `dropDestination` that adds a cutling still encloses the grid; NOT RUN | not changed: the card's drop delegate takes only the app's own `.cutling` drag |
| Edge: held at the bottom edge | not run on Shortcuts (six tiles fit) | pass: the grid scrolls (`testEdgeScroll`, strip `ios27-edge-scroll.png`) | pass on both |
| Release in place | nothing moves (`shortcuts-release-in-place.png`) | pass (`testReleaseInPlace`) | pass on both |
| Cancel: dragged up over the title and let go | the tile goes back to its place (`shortcuts-cancel-off-grid.png`) | pass: nothing changed (`testCancelOffTheGrid`, strip `ios27-cancel-off-grid.png`; again in `ios27-final-r4`) | pass on 17.2 after the fix below (`ios17-dragend-r1`, `ios17-dragend-r2`); before it, FAIL on 17.2 and 27.2: a release over the title reached no drop handler, so the cards the held card had passed stayed in the order it left them. Fix: `LegacyDragEnd` (MainContentView.swift), a `UIDropInteraction` on the whole window that takes only the app's own `.cutling` drags (`localDragSession` and the `.cutling` type), answers `.cancel`, and calls `dragCancelled` from `dropInteraction(_:sessionDidEnd:)`; a landed card was saved before that, so ending again changes nothing. Not run on iOS 17-26 other than 17.2 |
| Search typed | not run on Shortcuts | pass after one fix: the container's `isEnabled` did not stop a drop with a search typed on 27.2, so the move closure checks too (`testSearchBlocksReorder`) | pass on both |
| Select mode | NOT RUN | NOT RUN (`reorderContainer(isEnabled:)` is false in Select, same trace as the search case) | NOT RUN (the card's drag is off in Select, as before) |
| Second finger during a drag | NOT RUN | NOT RUN | NOT RUN |
| Rotation or iPad split width mid-drag | NOT RUN | NOT RUN | NOT RUN |
| VoiceOver move | NOT RUN | gap, not tested: the card has a Pin action and no move action; the system reorder may add its own (UNSURE) | gap: no move action |
| Reduce Motion | NOT RUN | the system animation | the grid's animation is `easeOut(0.15)` instead of the spring (read, not run) |

A repeat run of `testDragThreePlaces` on 27.2 failed once (`ios27-final-r3`): the press never lifted the card (almost no frames in the recording during the gesture) and nothing moved; the next runs pass (`ios27-final-r4`). Treated as the simulator's flake, not as a defect; UNSURE.

## Defects found on the way (all fixed)

- `onDrag`'s item closure is called again while the drag is held and again after the drop: the first version cleared the live order each time (nothing moved) and then left the placeholder dimmed. It now ignores a call for the card already held and any call within 0.6 s of a drop (`beginDrag`).
- A grid-wide touch recogniser added to catch a cancelled drag stopped the system drag from starting (lift, then scroll); removed. A drag that ends where nothing of the grid takes it is cleared on search text change or when the scene leaves the foreground.
- The long-press menu of a card that moved into the Pinned group still said Pin: the menu now reads the pinned state from the store and has one button per state. PinningUITests passes to the end (`pinning-final`).
- The pinned fold shot (`04_folded.png`) that showed the group open was taken while the app was not idle (below); in the runs where the app answered it shows the fold.

## What keeps the app from going idle (UNSURE)

On iOS 27.2, in most runs XCTest waited its 60 s for the app to idle ("App animations complete notification not received") at the first element query after launch and after each long press on a card; the screen was static in those 60 s (no frames in the recording) and the app answered at once afterwards. The same stalls are in the run of the commit before this work (`pinning/test.log`), so they are not from the drag. They did not occur on the iOS 17.2 simulator, and not in two runs that had a touch recogniser on the grid (which cannot stay). Not found: what animation XCTest sees. Every run costs minutes from it.

## Owner-readable versions

`~/Downloads/Claude/cutling-drag/`: `drag-three-places.png`, `flick.png`, `release-in-place.png`, `cancel-off-the-grid.png` (Shortcuts in the top row, Cutling's iOS 27 reorder in the bottom row, frames 360 px wide with their time in ms from the first changed frame), `across-row.png`, `edge-scroll.png`, `pinned-boundary.png` (Cutling only), and for the four interactions that have both sides a side-by-side MP4 at real speed and a `-0.25x.mp4` copy (Shortcuts left, Cutling right, same start; no time counter inside the videos). Script: `scripts/drag-strip.sh` makes the small strips; the large sheets and videos were made with one-off scripts in the session scratchpad (ffmpeg, no drawtext filter in this ffmpeg, so the times are only on the sheets).

## Not done

- A recording on iOS 17.2 of the Shortcuts side (its library menu has no Duplicate for the test to use) and a usable recording of Cutling there (3 s kept).
- A Shortcuts row for across-a-row, edge, search and Select.
- Drag to and from other apps, drops in, two fingers, rotation, split width, VoiceOver, Reduce Motion (listed above).
- Haptics.
