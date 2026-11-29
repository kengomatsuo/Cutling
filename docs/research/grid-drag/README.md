# Grid drag: how Apple moves and resizes items, and how Cutling can do the same

Card ASG264. Research only, 2026-11-29: no app source was changed. Every claim below names its source; the numbered sources are rows in `notes.md`. UNSURE marks what was seen but not settled. Recordings: iOS 27.2 simulator, iPhone 18 Pro Max (440 x 956 pt @3x), light mode.

## The open question, settled: Shortcuts tiles do not resize

- **Apple's guide, every version from Shortcuts 2.0 (iOS 12) to the iOS 27 guide, describes reorder only**: hold or tap Edit/Select, drag, "wait until the rectangles rearrange", Done (sources 1 to 4). The only layout choice is Grid or List (5, 6). Sizes exist only for the Shortcuts *Home Screen widget* (7).
- **On iOS 27.2 itself**: holding a tile grows it about 7 % and opens a context menu (Edit, Rename, Choose Icon, Details, Share, Duplicate, Move, Delete) with no size item; Select mode puts a check circle on each tile with a Duplicate / Move / Delete bar and no handle; pulling a tile's corner in Select mode changed nothing (sources 53, 54, `frames/04-*`, `frames/05-*`).
- **What does resize by dragging is the Home Screen widget**: since iOS 18, jiggle mode puts a handle on the lower-right corner of every widget that offers more than one size (press: 21, 22, 23, 24, dated to the iOS 18 beta in July 2024). Apple's own iPhone guide never names the handle: the iOS 18 and 26 pages have no resize section, and the iOS 27 page describes only the long-press size row (11, 12, 13). The handle is still there on iOS 27.2 (recorded, 48 to 50).

So the model for "drag to resize, live" is the Home Screen widget; the model for "long-press, drag to a new place" is the Home Screen icon and the Shortcuts tile, which share one pattern.

## Drag to resize (Home Screen widget, iOS 27.2), measured

![small to medium](frames/01-home-resize-small-to-medium.png)
`frames/01-home-resize-small-to-medium.png` (from `sim/video4/r1-resize-small-medium.mp4`). Also `frames/02-home-resize-medium-to-large.png` and `frames/03-home-resize-large-to-small.png`.

| Phase | What happens | Numbers |
|---|---|---|
| Rest (jiggle mode) | Corner handle: a glassy bean hugging the widget's lower-right corner, only on widgets with more than one size | Bean about 31 pt across (`frames/01b-*`) |
| Touch down on the handle | The handle swells; the widget does not scale and gets no shadow | Swell settles in about 170 ms (frame-to-frame change gone by +170 ms) |
| Drag starts | The widget's content goes white, then becomes a blurred snapshot drawn at the size it will snap to | White at +480 ms (r1) and +485 ms (r2) after touch |
| Dragging | The widget's edge follows the finger continuously, overlapping its neighbours; it is not stepped | Edge moved about 0.06 pt/ms in a 206 pt, 2.4 s injected drag. UNSURE whether it tracks 1:1 or lags: the finger's own timeline could not be recorded |
| Crossing a size | Neighbours reflow once, all together, while the finger is still down; the blurred content switches to the next size's layout | Reflow at +2075 ms (r1), +2305 ms (r2), +2132 ms (r3); duration 430, 420, 440 ms; fast start then long ease-out. In r1 the trigger came at a live width of about 268 pt, 45 % of the way from small (177) to medium (378) |
| Lift | The widget settles on the snap size; the sharp content cross-fades in | Sharp content at about +3.3 s (r1) and +3.4 to +4.0 s (r2) |
| Snap sizes on this 440 pt phone | Small 176.7 x 176.7, medium about 378 x 177, large about 378 x 395 pt (large height UNSURE ±2). Accessibility frames including the 26 pt label: 181 x 203, 382 x 203, 382 x 421 (51). Apple's HIG table stops at 430 pt wide: 170, 364 x 170, 364 x 382 (18) | |
| Grid | Icon columns 100.7 pt apart, rows 109 pt; a small widget is 2 x 2 cells, medium 4 x 2, large 4 x 4 (51) | |

Haptics: no Apple source says which haptic the Home Screen plays on resize (UNSURE; a simulator plays none). The HIG's rule is an impact haptic "when a view snaps into place" and a selection haptic while a value steps (20).

## Drag to move, what is known

- **Shortcuts tile, hold phase, measured** (`frames/04-shortcuts-tile-hold-menu.png`): the tile grows steadily from 195 x 112 to 209 x 120 pt (x1.07, centred) over the first 490 ms of the hold; its shadow deepens and lengthens (just under the tile: #E0E2E6 at rest, #D1D1D1 lifted, on #F7F7FA; it fades out over about 20 pt at rest and about 30 pt lifted); at about +705 ms the context menu opens and the page dims. Moving the finger at that point turns it into a drag (Apple guide: drag, then "wait until the rectangles rearrange before you lift", 1 to 4).
- **Home Screen**: hold the background (or an item) until everything jiggles, drag an app or widget anywhere, to the right edge for the next page, Done by tapping the background (8). MacStories: resizing "reflowing surrounding app icons and widgets" (23).
- **SwiftUI's system reorder (iOS 27)**: the dragged view "lifted from its position", "an empty placeholder" takes its spot and moves to where it will land (32).
- **UIKit**: the wait before neighbours make room is `reorderingCadence`: `.immediate`, `.fast` ("short delay"), `.slow` ("after a delay") (34).

### What is not measured, and why

The lift scale, shadow, carry and drop of a *move*, and how neighbours slide during one, were not filmed. Every injected touch (AXe legacy input, AXe selected input, and the simulator MCP's `touch_path`, holds of 0.6 to 1.0 s) either paged the Home Screen or left the Shortcuts menu open: none started a system drag session (55, `frames/06-home-move-injected-touch-pages-instead.png`). Two ways to get it: the owner screen-records a move on a phone (Control Centre, Screen Recording) and drops the file in `docs/research/grid-drag/owner-recording/`; or a UI test drives `XCUICoordinate.press(forDuration:thenDragTo:)` (UNSURE whether XCTest's events start a drag session; not tried).

## What reproduces it

| Need | Use | Source | Notes |
|---|---|---|---|
| Move on iOS 27 | `ForEach { }.reorderable()` + `.reorderContainer(for: Cutling.self) { diff in }` on the `LazyVGrid` | 25 to 28, 32 | System lift, placeholder and drop. Apply `ReorderDifference` (`sources`, `.before(id)` / `.end`) to `sortOrder`. iOS 27 only. |
| Keep drag-out to other apps | `.dragContainer(for: Cutling.self) { id in ... }` on the same grid, in place of the per-card `.draggable` | 25, 29 | Apple: a standalone `.draggable` does not customise the reorder container. |
| Keep drops from other apps | `.dropDestination(for:)` placed after `reorderContainer`, with `session.reorderDestination(for:)` | 25 | Matches today's `.dropDestination` at MainContentView.swift ~634. |
| Turn reorder off while searching or selecting | `reorderContainer(for:isEnabled:move:)` | 25, 27 | Search filters the grid; reorder only on the full list. |
| Move on iOS 17 to 26 | Hand-rolled: long press then `DragGesture`, offset the lifted card, `zIndex`, swap on crossing a slot, `sensoryFeedback` per index change | 41 (visfitness/reorderable, MIT) | Its stacks are 1-D; Cutling needs the slot maths for a grid. |
| UIKit route | `UICollectionView` drag and drop delegates, `reorderingCadence`, `UIDragPreviewParameters` for the rounded lift preview | 33 to 38 | Only if SwiftUI cannot do the resize gesture alongside. |
| Resize with snap and reflow | A span per card (1 x 1, 2 x 1, 2 x 2 columns), a corner handle `DragGesture`, live frame during the drag, snap on release with a spring, neighbours placed by a packing pass | 43 (react-grid-layout, MIT), 44 (gridstack.js, MIT) | Both are web engines: read for the algorithm (collision push, then compaction toward the top), not for code to paste. No SwiftUI library found that does resize; exyte/Grid (MIT, seen in search, not saved) spans cells but has no gestures. |
| Jiggle | Rotation plus a small vertical bounce with slightly different periods, travel relative to size | 42 (JiggleKit, MIT) | iOS 27.2 jiggle frames were not measured here. |
| Haptics | `.sensoryFeedback(.selection, trigger:)` per slot crossed, `.impact` on snap | 20, 40 | Apple's exact choice for the Home Screen: UNSURE. |

## How this maps onto Cutling's grid

Cutling today (read 2026-11-29): `MainContentView.gridScrollContent` is a `LazyVGrid` of `GridItem(.adaptive(minimum: 160, maximum: 240), spacing: 12)` with cards of one height (`CardGrid.cardHeight`, 140 pt scaled); `CardView` has a long-press context menu with a preview and `.draggable` that exports a payload; reorder exists only as a separate List in `.ordering` mode with `.onMove`; `Cutling.sortOrder` holds the order.

1. **Move, iOS 27**: put `.reorderable()` on the grid's `ForEach(filtered)` and `.reorderContainer(for: Cutling.self, isEnabled: searchText.isEmpty && mode == .browsing)` on the `LazyVGrid`; write the move closure to renumber `sortOrder`. Replace `CardDraggableModifier`'s `.draggable` with one `.dragContainer` so cards still drag out to other apps. The long-press menu and the drag then live on one card the way a Shortcuts tile does: hold grows the card about 7 % with a deeper shadow, the menu opens near 0.7 s, moving turns it into a drag (53).
2. **Move, iOS 17 to 26**: keep the `.ordering` list as the way to reorder, or hand-roll the grid drag (41). A hand-rolled lift should copy the measured hold: scale 1.07 over about 0.5 s, shadow from about 20 to 30 pt.
3. **Resize**: Cutling cards have no size today, so this needs a stored span per cutling (a new field beside `sortOrder`, a schema change to plan with the owner) and a grid that can lay out spans (`LazyVGrid` cannot span columns; a custom `Layout` can). Copy the widget's behaviour: a handle on the lower-right corner shown only in an edit mode; the frame follows the finger with the content shown as a blurred or static snapshot; neighbours reflow once per size crossed, about 430 ms ease-out, while the finger is down; on release, snap to the nearest span with a spring and fade the real content in. Snap set by analogy with widgets: 1 x 1 (one column), 2 x 1 (full width on a 2-column phone), 2 x 2.
4. **Haptics**: selection tick when a size or slot is crossed, light impact on snap (20); say in the plan that Apple's own haptics here are unverified.

## Left on the shared simulator

The pool iPhone's Home Screen is back in its first layout (Maps and Calendar small widgets, `sim/video7/l-09-home-end.jpg`). Its Maps widget's location prompt was answered Don't Allow. Its Shortcuts library holds one empty "New Shortcut" made for this run.
