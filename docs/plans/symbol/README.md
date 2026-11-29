# Cutling's own symbol (ASG274)

The symbol has been in the app since commit `2b23780b8`. On 2026-11-29 the owner looked at it in the Mac menu bar
and saw it too small, with corners far too round. This folder now holds the redrawn symbol, the measurements behind
every number in it, the pictures, and the cards for what is left to build ([cards.md](cards.md)).

**What was wrong, measured on this Mac (macOS 27.2.1):**

- **Size, from the code.** The bar draws its Control Centre glyph at 14 pt Medium: it is Apple's `switch.2` at that
  size, pixel for pixel. (Wi-Fi, the battery and the input source frame are drawings of the bar's own, none smaller.)
  A status item whose symbol carries no size is drawn at 13 pt, and Cutling's item was set to 13 on purpose. So it
  was drawn a point smaller and 7 % lighter than the bar's own symbol.
- **Size, from the drawing.** At Medium its ink box was 5 % under the box Apple gives its own `tag.fill`, and 10 %
  under at Black.
- **Corners.** Each tag ended in a half circle, so the front tag was a pill: 12.0 by 11.0 pt of full ink in a bar
  whose glyphs are 12 to 16 pt tall.
- **The third tag** was drawn at 0.30 of the bar's colour and sank into the bar.

**What is done:** the symbol is redrawn, the three symbolsets and the action icon are regenerated and in the app's
asset catalogs (`sh src/ship.sh`), and every measure of it is within 2 % of the Apple symbol it is taken from at
all 27 weights and scales: the tags within 0.6 %, the plus badge within 1.6 %.

**What is left:** one number in `Cutling/Mac/MenuBarPopover.swift:57`, `pointSize: 13` to `14` (card SYM-7). With
the new assets and 13 pt the glyph is 13.9 by 14.9 pt; at 14 pt it is 15.0 by 16.0, the height of the input source
frame beside it.

**Build spec:** `src/spec.json` (every number of the drawing, per weight and scale, written from `src/params.mjs`),
`src/places.data.js` (per surface: variant, size, weight), and three files of measurements the pictures are drawn
from: `src/bar.data.js` (this Mac's real menu bar), `src/win.data.js` (the real welcome window and hint),
`src/match.data.js` (the compiled symbol against Apple's own). `src/check.mjs` fails on a size written anywhere else.

**Pictures:** `~/Downloads/Claude/cutling-symbol/v4/`, 2 pixels per point.

| File | Shows | Real or drawn |
|---|---|---|
| `00-contact-sheet.png` | every picture on one page | |
| `01-symbol.png` | the symbol beside the app icon at 96, 48, 28 and 16 pt; four variants, nine weights, three scales; the table against Apple's symbols | the template's own paths |
| `02-mac-menu-bar.png` | this Mac's menu bar today and after, enlarged 4 times and at its own pixels; on a light and a dark bar; what every glyph in it measures | real captures; the "after" strip is the real bar with the pixels of a live status item set in; the light and dark bars are the captures' ink redrawn on flat grounds |
| `menubar/*.png` | the same strips as files of their own: `today`, `after`, `after13` (the new symbol if the code stays at 13 pt), `live` (unaltered), the light and dark redraws, and `today-over-after` (the two in one picture, for the real, light and dark bars); each at `@2x` (its own pixels) and `-8x` (enlarged, no smoothing) | as above |
| `03-control-center-iphone.png` | Control Center and the controls gallery, today's glyph and the new one | drawn |
| `04-share-sheet-iphone.png` | the share sheet's action row, today's glyph and the new one | sheets drawn; the toolbar strip is a real capture |
| `05-mac-welcome-window.png` | the welcome window's first row and the menu bar hint, today and after, light and dark | real captures of the app as built today, with AppKit's render of the new symbol set where today's is |
| `06-shortcuts.png` | Cutling's page in Shortcuts (Apple's symbols only; unchanged) | drawn |
| `crops/*.png` | every Cutling glyph of each picture, cut from the finished PNG at 3 pixels per point | |

## What the shape is

Cutling keeps the things a person types again and again, cut once and held together within reach of any text field.
The app icon draws that as long tags hung on one pin and fanned, the front one dark and ready. The symbol is the same
object in one colour: **the front tag leaning with its pin, and two more tags swinging out behind it.**
`01-symbol.png` sets it beside the app icon at four sizes.

- **The tag is the icon's long tag**: 1 : 1.71 outside at Medium (the icon's is 365.6 by 628.8, 1 : 1.72).
- **Its corners are Apple's card corner**: the outer radius of `rectangle.portrait`, `lanyardcard` and both cards of
  `rectangle.portrait.on.rectangle.portrait.angled`, which is one number at each weight (13.76 units at Medium, 1.44
  strokes). On a tag 60.7 wide that is 0.23 of the width; the icon's own tag corner is 0.26 of its width. Each end of
  a tag is now a short straight between two corners, as on the icon. That straight is what makes it a tag.
- **The tags stand at 50, 29 and 8 degrees.** The icon's front tag leans 50. The steps are 21 degrees so each back tag
  shows a wedge with its own two corners at 14 pt. The last tag stops at 8 on purpose: a tag hanging straight lays its
  long side along the symbol's box, where it reads as cut off.
- **The pin is Apple's**: the hole of `tag.fill` in the filled symbol and the dot of `tag` in the outline, which are
  the same size (14.01 units at Medium). The dot stands Apple's own gap away from the tag's top stroke.
- **It is the size of Apple's tag.** At every weight and scale the fan's ink box has the diagonal of `tag.fill`'s
  (157.0 units at Medium), so it grows with weight as Apple's symbols do. The fan is a little taller than wide where
  Apple's tag is square: 107.3 by 114.7 units at Medium against 111.0 by 111.0.
- **Hierarchical means two levels**: the front tag primary, both tags behind it secondary. AppKit draws them at 1.000
  and 0.502. That is how Apple layers its own stacks of like things (`person.3.fill`, `square.stack.3d.up.fill`,
  `square.3.layers.3d.down.right`), and the one layered glyph in the menu bar, the battery, has two levels too. Where a
  surface draws outlines in one colour (the share sheet, the control), the outline variant is used: a back tag is an
  outline where its counter stays open (Regular and lighter) and solid where the stroke would close it.

The symbol takes no colour of its own. The system tints it, as it tints Apple's.

### What changed from the drawing that shipped

| | Shipped (`2b23780b8`) | Now | Why |
|---|---|---|---|
| Tag ends | one half circle each (radius 30 on a tag 60 wide) | Apple's card corner (13.76 at Medium) | the owner read a pill; a half circle is Control Centre's switch, not a card |
| Fan | 54, 31, 8 degrees | 50, 29, 8 | the icon's front tag leans 50 |
| Levels | 1.00 / 0.50 / 0.30 | 1.00 / 0.50 / 0.50 | the third tag was 0.30 of a colour already close to the bar; Apple's stacks use two |
| Size | 102.4 by 109.3 units at Medium, a fixed tag plus stroke | 107.3 by 114.7: the diagonal of `tag.fill` at each weight and scale | the old box was 3 % under Apple's tag at Regular, 5 % at Medium and 10 % at Black |
| Stroke at Small and Large | Medium's times 0.90 and 1.094 | Apple's own table per scale | Apple's ratio is not one number: 0.92 to 0.82 at Small, 1.06 to 1.16 at Large |
| Gap between tags | 6.95 at Medium | 7.05 | the old measurement read 1.4 to 3 % low |
| Pin | hole 13.5 at Regular and shrinking with weight, dot 11.9 | 13.38 for both, growing with weight | Apple's `tag` and `tag.fill` |
| Dot to the top stroke | 3.4 units | Apple's gap (6.59 at Regular) | half a gap read as a blot at 21 pt |
| Badge plus, arm | 9.3 at Regular | 6.00 | Apple's is a third thinner than the old table said |
| Badge at Small and Large | disc 44.6 and 56.2 at Regular | 39.33 and 63.13 | measured; the old scale rule was a guess |
| Menu bar size | 13 pt Medium | 14 pt Medium | the bar's own |

## The Mac menu bar, measured

`src/bar-shoot.mjs` captures the status-item end of this Mac's bar, then puts symbols into the bar as real status
items for two seconds at a time (`src/bar-live.swift`: `NSStatusBar.system.statusItem`, the image and symbol
configuration `MenuBarPopover.swift` uses) and captures again. It finds each glyph, takes the bar's ground under it
from the clear columns beside it, and measures. Captured 2026-11-29 19:52, 2 pixels per point, bar 33 pt tall.

**What size the bar draws at.** Each candidate was drawn through AppKit at 2 pixels per point and laid over the
real Control Centre glyph:

| Apple's `switch.2` at | Mean pixel difference from the real Control Centre |
|---|---|
| **14 pt Medium** | **0.0013** |
| 14.5 pt Regular | 0.08 |
| 14 pt Semibold | 0.08 |
| 13 pt Medium | not comparable: its ink is 25 px across, the real glyph's 27 |

A live status item with `switch.2` at 14 pt Medium matches the real one within 0.0017 (worst pixel 0.017). A status
item whose symbol has no configuration came out identical to 13 pt Medium. Today's Cutling item is the shipped
symbol at 13 pt Medium (mean difference from AppKit's render 0.0021), and a live status item with the shipped symbol
at that size differs from the same render by 0.002: the live item stands in for the app's own.

**What each glyph measures.** Ink: edges where coverage crosses half of the layer that ends there. Mass: the sum of
coverage in pt², so a layer at half level counts half.

| Glyph | Ink, pt | Full-level ink alone | Mass | Levels | Top to bottom, pt |
|---|---|---|---|---|---|
| Third-party app (a burst of lines) | 16.04 × 16.04 | the same | 115 | 1.00 | 8.48 to 24.52 |
| Third-party app (rounded square) | 15.85 × 15.84 | the same | 126 | a soft gradient | 8.58 to 24.42 |
| Cutling today, 13 pt Medium | 12.55 × 14.19 | 12.04 × 10.95 | 102 | 1.00 / 0.50, and a third too thin for a flat pixel | 9.52 to 23.71 |
| Input source (Apple) | 22.01 × 16.00 | the same | 98 | 1.00 | 8.50 to 24.50 |
| Battery (Apple) | 25.29 × 13.52 | the same | 223 | 1.00 / 0.95 | 9.72 to 23.24 |
| Wi-Fi (Apple) | 16.33 × 11.99 | the same | 76 | 1.00 | 9.51 to 21.50 |
| Control Centre (Apple) | 13.12 × 13.31 | the same | 104 | 1.00 | 9.69 to 23.00 |
| **Cutling, new, 14 pt Medium (live)** | **14.99 × 16.04** | 14.49 × 13.94 | 129 | 1.00 / 0.50 | 8.37 to 24.41 |
| Cutling, new, if the code stays at 13 pt (live) | 13.88 × 14.92 | 13.44 × 12.88 | 111 | 1.00 / 0.50 | 8.99 to 23.91 |
| Apple's `tag.fill` as a status item at 14 pt Medium (live, for scale) | 15.53 × 15.53 | the same | 152 | 1.00 | 9.16 to 24.68 |

The battery was full when captured, so its second level is the nub. In a capture earlier the same day, part
charged, it showed two levels, 0.94 and 0.50.

**The new glyph against the matching Apple neighbour.** Units are hundredths of the point size.

| Measured | Cutling's | Apple's | Difference |
|---|---|---|---|
| Size and weight it is drawn at | 14 pt Medium | Control Centre: `switch.2` at 14 pt Medium, pixel for pixel | the same |
| Ink height in the bar | 16.04 pt | input source frame, 16.00 pt | 0.04 pt |
| Ink width in the bar | 14.99 pt | Apple's `tag.fill` at the bar's size, 15.53 pt | 0.54 pt |
| Ink-box diagonal in the bar | 21.95 pt | Apple's `tag.fill`, 21.96 pt | 0.0 % |
| Stroke (the outline's), Medium | 9.55 units, 1.34 pt | `rectangle.portrait`, 9.57 | −0.2 % |
| Gap between two layers | 7.03 units, 0.98 pt | `rectangle.portrait.on.rectangle.portrait.angled.fill`, 7.04 | −0.2 % |
| Corner radius | 13.78 units, 1.93 pt | `rectangle.portrait.fill`, 13.78 | 0.0 % |
| Corner radius over stroke | 1.443 | `rectangle.portrait`, 1.440 | 0.2 % |
| Pin hole | 13.98 units, 1.96 pt | `tag.fill`, 14.00 | −0.1 % |
| Layer opacities | 1.000 / 0.502 (in the bar 1.00 / 0.50 of its full level) | `person.3.fill`, 1.000 / 0.502 | the same |
| Mass in the bar | 129 pt² | Control Centre 104, `tag.fill` 152 | between them |

The bar's own glyphs do not settle the width: they run from 13.1 pt (Control Centre) to 25.3 (battery), because
Apple sizes each by its shape, a square smaller than a circle and a tag larger than both. So the fan takes the size
Apple gives its own tag, and comes out 1.3 pt narrower than Wi-Fi and 1.9 wider than Control Centre.

**Why the drawing is not enlarged instead.** A symbol drawn a fourteenth larger would fill the bar at 13 pt with no
code change, but the same symbol stands at 22 pt between Apple's `command` and tray glyphs in the welcome row, and
its outline carries Apple's badge beside `text.badge.plus` in Control Center. There it has to be Apple's size and
weight at the size asked for, so the fix belongs in the one place that asks for the wrong size.

**On a light bar and a dark bar.** This Mac's bar takes its tint from the wallpaper. Its two plain appearances were
not captured; `02-mac-menu-bar.png` shows the same strips with every glyph's measured ink redrawn on a flat light
ground and a flat dark one. A real capture over a light wallpaper and a dark one is in SYM-7's proof.

## Every weight and scale against Apple's

`src/match.mjs` compiles the symbolsets, draws ours and Apple's through AppKit the same way (600 pt at this Mac's
2 pixels per point) and measures both with the same code (`src/fit.mjs`). Medium scale:

Each cell is ours / Apple's, in units (hundredths of the point size).

| Weight | stroke | gap | corner radius | corner / stroke | pin hole | pin dot | ink-box diagonal | badge disc | badge plus | plus arm | badge gap |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Ultralight | 2.39 / 2.38 | 3.59 / 3.60 | 10.96 / 10.92 | 4.585 / 4.587 | 8.88 / 8.90 | 8.88 / 8.92 | 148.46 / 148.48 | 46.42 / 46.42 | 30.25 / 30.25 | 3.75 / 3.75 | 3.64 / 3.66 |
| Thin | 3.61 / 3.62 | 4.26 / 4.28 | 11.43 / 11.40 | 3.165 / 3.153 | 9.89 / 9.90 | 9.89 / 9.93 | 149.78 / 149.79 | 47.13 / 47.13 | 30.42 / 30.42 | 4.17 / 4.17 | 4.29 / 4.32 |
| Light | 6.03 / 6.02 | 5.58 / 5.59 | 12.35 / 12.32 | 2.047 / 2.045 | 11.87 / 11.88 | 11.87 / 11.89 | 152.32 / 152.32 | 48.50 / 48.50 | 30.75 / 30.75 | 5.25 / 5.25 | 5.61 / 5.63 |
| Regular | 7.85 / 7.84 | 6.57 / 6.58 | 13.04 / 13.02 | 1.661 / 1.660 | 13.36 / 13.37 | 13.36 / 13.38 | 154.23 / 154.24 | 49.58 / 49.58 | 31.08 / 31.08 | 6.00 / 6.00 | 6.57 / 6.60 |
| Medium | 9.55 / 9.57 | 7.03 / 7.04 | 13.78 / 13.78 | 1.443 / 1.440 | 13.98 / 14.00 | 13.98 / 14.01 | 157.02 / 157.03 | 50.25 / 50.25 | 31.83 / 31.83 | 6.75 / 6.67 | 6.83 / 6.86 |
| Semibold | 10.86 / 10.86 | 7.38 / 7.40 | 14.37 / 14.34 | 1.323 / 1.320 | 14.48 / 14.49 | 14.48 / 14.49 | 159.14 / 159.16 | 50.75 / 50.75 | 32.42 / 32.42 | 7.25 / 7.17 | 7.02 / 7.05 |
| Bold | 12.59 / 12.59 | 7.86 / 7.86 | 15.13 / 15.12 | 1.201 / 1.201 | 15.12 / 15.13 | 15.12 / 15.13 | 161.97 / 161.97 | 51.42 / 51.42 | 33.17 / 33.17 | 7.83 / 7.83 | 7.28 / 7.31 |
| Heavy | 15.10 / 15.10 | 8.54 / 8.54 | 16.23 / 16.23 | 1.075 / 1.075 | 16.04 / 16.06 | 16.04 / 16.06 | 166.03 / 166.05 | 52.33 / 52.33 | 34.25 / 34.25 | 8.83 / 8.83 | 7.65 / 7.68 |
| Black | 17.34 / 17.34 | 9.14 / 9.15 | 17.23 / 17.20 | 0.994 / 0.992 | 16.87 / 16.89 | 16.87 / 16.89 | 169.68 / 169.68 | 53.17 / 53.17 | 35.25 / 35.25 | 9.67 / 9.67 | 8.00 / 8.02 |

Apple's neighbour for each: stroke, `rectangle.portrait`; gap, the two cards of
`rectangle.portrait.on.rectangle.portrait.angled.fill`; corner, `rectangle.portrait.fill`; pin, the hole of `tag.fill`
and the dot of `tag`; diagonal, the ink box of `tag.fill`; badge, `photo.badge.plus` (its gap,
`folder.fill.badge.plus`).

Over all 27 weights and scales the worst differences are stroke 0.4 %, gap 0.6 %, corner radius 0.3 %, corner over
stroke 0.5 %, pin hole 0.3 %, pin dot 0.5 %, ink-box diagonal 0.0 %, badge disc 0.1 %, badge plus 0.0 %, plus arm
1.6 %, badge gap 0.8 %. The plus arm's 1.6 % is the measure's own grain: the arm is 6 units thick and is counted in
whole pixels. Hierarchical levels are 1.000 / 0.502 for ours and for Apple's `person.3.fill`; with no mode asked for
the symbol is drawn the same (the symbolset's rendering intent), and in monochrome it has one level.

The tables in `src/params.mjs` are Apple's numbers, measured by `src/apple-cards.mjs` (at 1000 pt) and
`src/apple-badge.mjs` (at 600 pt), nine weights at three scales. Each fails if Apple's numbers have moved from the
tables by more than 1 to 2 %.

## The other surfaces

| Surface | Glyph | Size | Evidence | What it measures |
|---|---|---|---|---|
| Mac welcome window, first row | `cutling.fill`, hierarchical, accent green | 22 pt Regular in a 28 pt frame (`WelcomeWindow.swift:171`) | real capture, AppKit's render set in (`src/window-shoot.mjs`) | ink 23.5 by 25.0 pt at whole pixels (23.1 by 24.8 by the spec); Apple's `command` under it is 20.5 by 20.5 and `tray.and.arrow.down.fill` 25.5 by 25.0; clear of the frame by 2, 2, 2.5 and 1 pt |
| Mac menu bar hint | `cutling.fill`, hierarchical, white on the brand tile | 14 pt Medium in a 26 pt tile (`MenuBarHintWindow.swift:241`) | real capture, AppKit's render set in | ink 15.5 by 16.5 pt at whole pixels (15.0 by 16.1 by the spec); clear of the tile by 5.5, 5, 5 and 4.5 pt |
| Control Center | `cutling.badge.plus`, monochrome | the system's (drawn at 25 pt Medium: ink 31.2 by 32.3 pt) | drawn: the simulator's Control Center and gallery came up empty | stroke, badge disc, plus and arm are `photo.badge.plus`'s at every weight (table above) |
| Share sheet action | `cutling` at Regular as a 1024 px picture | the system's | drawn: the sheet could not be opened on the simulator | ink 744 by 800 px, 140 px clear at the sides and 112 above and below; drawn at 21 pt beside Copy's 20 pt symbol it is 22.1 by 23.7 pt against 20.0 by 24.6 |
| Shortcuts tile | Apple's `arrow.up.forward.app` | | unchanged | |

**Edges.** Three checks for a cut glyph, all in `src/check.mjs`:

- **The drawing:** no ink runs flat along the symbol's box for more than 14 % of it (the longest run is 8 %), and
  every layer is inside its margin guides, at 9 weights by 3 scales.
- **AppKit's canvas** (`src/edge-proof.swift`): each symbol at 12, 13, 14, 15, 16, 22, 25 and 400 pt, every weight
  and scale, monochrome and hierarchical, on a canvas of exactly the image's size at 2 pixels per point; ink on the
  outermost row or column fails. 1728 renders, none cut; the least clear margin is 6 units.
- **The finished pictures** (`src/picture-proof.swift`): in each picture every Cutling glyph's box, which for the
  real captures is AppKit's own image box for it, is checked for ink on its rim.

## The symbols

Four names, one geometry (`src/params.mjs`):

| Name | Drawn as | Used for |
|---|---|---|
| `cutling.fill` | front tag solid with its pin hole cut out, back tags solid; hierarchical in two levels | menu bar, welcome row, hint |
| `cutling` | front tag outlined with the pin as a dot, back tags outlined or solid by weight | the action extension's icon |
| `cutling.badge.plus` | `cutling` with Apple's solid plus badge at the lower right | the Add from Clipboard control |
| `cutling.fill.badge.plus` | `cutling.fill` with the badge | nowhere yet; kept in `Symbols/`, not in a catalog |

- **Layers are annotated** in all four templates: front tag primary, both back tags secondary, badge primary, and
  each symbolset asks for hierarchical rendering. Monochrome draws one level (the action icon and the control).
- **It does not mirror** in right-to-left languages; the app icon does not.

## Every place in the code

| Place | File and line | Draws | Change |
|---|---|---|---|
| Mac menu bar item | `Cutling/Mac/MenuBarPopover.swift:56` | `NSImage(named: "cutling.fill")`, 13 pt Medium, preferring hierarchical | **line 57: `pointSize: 14`** (SYM-7) |
| Welcome window, first row | `Cutling/Mac/WelcomeWindow.swift:139` | `Image("cutling.fill").symbolRenderingMode(.hierarchical)`, 22 pt Regular | none |
| Menu bar hint, the tile | `Cutling/Mac/MenuBarHintWindow.swift:239` | `Image("cutling.fill")`, hierarchical, 14 pt Medium | none |
| Control Center, Add from Clipboard | `CutlingWidgets/AddFromClipboardControl.swift:18` | `Label("Add from Clipboard", image: "cutling.badge.plus")` | none |
| Share sheet, "Add to Cutling" | `CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png` | `action-icon/AppIcon.png` | none (the picture is replaced) |
| Shortcuts, the Open Cutling tile | `Cutling/CutlingAppShortcutsProvider.swift:145` | Apple's `arrow.up.forward.app` | none |

**Stays Apple's**, because the glyph names the clipboard, pasting or a kind of thing, not Cutling: `doc.on.clipboard`
in Settings, the Add from Clipboard shortcut tile, the keyboard and the detail views; `text.badge.plus` and
`photo.badge.plus` on the other two controls; `scissors` for "Trimmed to fit".

**A second tier no card asks for.** Apple's stack stands for "your cutlings" in five places across four files
(`Cutling/Mac/MacUnlockWindow.swift` twice, `Cutling/UnlockView.swift`, `Cutling/AppleSheet.swift`,
`CutlingShare/ShareView.swift`). The fan is a drawing of exactly that and could take them later.

## What Apple does not allow

- **Shortcuts tiles take Apple's symbols only**: `AppShortcut`'s initialisers accept `systemImageName` and no image
  (`AppIntents.swiftinterface` lines 123 to 129, iOS 27.2 SDK).
- **Controls draw symbols only, in one colour.** A custom symbol works with `Label("…", image: "name")` on Xcode 16.2
  and iOS 18 by developers' reports (Apple Developer Forums thread 762618; no Apple engineer states it there). The
  same thread reports custom symbols not drawing on iOS 18.0.
- **The action extension's glyph is its app icon used as a mask**, and iOS 26 draws it smaller than before for the
  same artwork (thread 792583, unanswered).

## How the measuring works, and one trap

- `src/fit.mjs` asks `src/symraw.swift` to draw a symbol through AppKit (Apple's, or ours from a compiled catalog)
  and reads back its alpha: ink box at half coverage, corner radius (how far a corner is cut back along its bisector,
  exact for a circular arc), the pin as the smallest island, the gap as the least distance between two layers' edges.
  Layers are told apart by drawing the symbol in palette mode with red, green and blue.
- **The trap:** into a bitmap of any density other than this Mac's 2 pixels per point, AppKit fits a symbol's box to
  whole points and stretches it by up to a point either way (at 100 pt the Medium tag came out 1 % too tall with
  uneven corners; at 14 pt and 64 pixels per point it was exact, at 13 pt it was 0.9 pt too tall). At 2 pixels per
  point it never does, and the live menu bar agrees. So every render is at 2 pixels per point and precision comes
  from the point size. The numbers of the shipped drawing had been measured at 6 and 8 pixels per point.
- `src/bar.mjs` reads a capture of the real bar; `src/bar-live.swift` puts a symbol in the real bar.
- `src/measure-capture.swift`, `src/measure-layers.swift`, `src/layer-ruler.swift` and `src/weight-ruler.swift` are
  the earlier tools for a plain-ground capture (the iOS toolbar strip); SYM-8 uses them on the iPhone captures.

## Files

```text
docs/plans/symbol/
  README.md  cards.md
  templates/     cutling.svg  cutling.fill.svg  cutling.badge.plus.svg  cutling.fill.badge.plus.svg
  Symbols/       the same four as .symbolset folders
  action-icon/   AppIcon.svg  AppIcon.png   (1024 px, black on clear)
  src/           params.mjs  geom.mjs  symbols.mjs  build.mjs  solve-size.mjs  spec.json  glyphs.js      the drawing
                 apple-cards.mjs  apple-badge.mjs  match.mjs  fit.mjs  symraw.swift  match.data.js    against Apple's
                 bar-shoot.mjs  bar-live.swift  bar.mjs  png-raw.swift  bar.data.js                   the real menu bar
                 window-shoot.mjs  win.data.js                                                       the real windows
                 places.data.js  places.js  places.css  pictures.mjs  render.mjs  glyphs.shipped.js   the pictures
                 check.mjs  edge-proof.swift  hier-proof.swift  system-render.swift  picture-proof.swift
                 ship.sh   real/ (the captures and the strips made from them)
                 measure-capture.swift  measure-layers.swift  layer-ruler.swift  weight-ruler.swift   plain-ground captures
                 tiles.sh  symbols.swift  svg2png.swift  grid.mjs  ready.js                           helpers
```

To change the drawing: edit `src/params.mjs`, then in `src/`

```text
bun solve-size.mjs              only if the tag, the fan or Apple's tables changed: paste its SIZE table into params.mjs
bun build.mjs                   templates, Symbols/, action-icon/AppIcon.svg, spec.json, glyphs.js
sh ship.sh                      the action icon's PNG, and the symbolsets and icon into the app's asset catalogs
bun match.mjs --all --data      ours against Apple's, 27 variants (about ten minutes); writes match.data.js
bun bar-shoot.mjs               the real menu bar: adds status items to the bar for two seconds, five times
bun window-shoot.mjs            the real welcome window and hint (from the captures in real/)
bun pictures.mjs                the pictures, into ~/Downloads/Claude/cutling-symbol/v4/
bun check.mjs --system          everything, checked
```

`src/sym/` (Apple's symbols as tiles for the drawn pictures) is not kept in git; `sh src/tiles.sh` renders it again.
`src/real/shot-*.png` are captures of the owner's own menu bar (status items and clock only). Compiled helpers and
raw renders are written to the system's temporary folder, not here. The folder sits under `docs/*`, which
`.gitignore` excludes, so committing it needs `git add -f docs/plans/symbol`.

## Checks

`bun src/check.mjs --system --all`, run 2026-11-29 with Xcode 27.2 on macOS 27.2.1:

```text
templates: 4 symbols, 108 variants checked against spec.json
corners, drawn: 216 corner arcs of the front tag read from the paths, every one the spec's radius (Apple's card corner at that weight and scale)
edges, drawn: every layer inside its margins; the longest flat run of ink along the ink box is 8% of the box (limit 14%)
pictures: 24 glyph names resolved
pictures: 27 glyph calls in places.js, 0 with a size not from places.data.js
pictures 01-symbol.png: 182 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 02-mac-menu-bar.png: 4 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 03-control-center-iphone.png: 8 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 04-share-sheet-iphone.png: 4 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 05-mac-welcome-window.png: 4 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures: 202 glyphs in 6 pictures, none in a box that can cut it (clipping ancestor, see-through layer, tight viewport)
catalogs: 7 shipped files (three symbolsets, the action icon) are byte for byte this folder's
action icon: 1024 px, black on clear, ink 744 by 800 px, clear room 140, 112, 140, 112 px (left, top, right, bottom)
menu bar, this Mac's (captured 2026-11-29 19:52): the bar draws its Control Centre glyph at 14 pt Medium (Apple's switch.2 at that size, mean pixel difference 0.0013); the new glyph live in it is 14.99 x 16.04 pt, 0.04 pt from the input source frame's height, 0.54 pt from the width of Apple's tag at that size, diagonal -0.0%, levels 1.00 / 0.50
windows: in the real welcome row the glyph is 23.5 x 25 pt beside Apple's command (20.5 x 20.5) and tray.and.arrow.down.fill (25.5 x 25); in the hint tile 15.5 x 16.5 pt; least clear room to a frame 1 pt
actool macosx: compiled, 0 warnings, 0 errors
actool iphoneos: compiled, 0 warnings, 0 errors
AppKit edges: 1728 renders, 0 cut by the canvas; least clear margin 6.0 units
AppKit layers: 4 symbols draw 1.00 / 0.50 by default and 1.00 in monochrome; cutling.fill keeps both levels at 13, 14, 15 and 16 pt
AppKit: 48 weight and scale renders match spec.json within 0.4 units (drawn at 400 pt); hierarchical and 13 pt renders written to src/out/sys
AppKit, against Apple over 27 variants, worst: stroke 0.4%, gap 0.6%, corner radius 0.3%, corner / stroke 0.5%, pin hole 0.3%, pin dot 0.5%, ink-box diagonal 0.0%, badge disc 0.1%, badge plus 0.0%, plus arm 1.6%, badge gap 0.8%
AppKit levels: cutling.fill hierarchical 1.000 / 0.502 | by default 1.000 / 0.502 | monochrome 1.000 | Apple's person.3.fill 1.000 / 0.502, square.stack.3d.up.fill 1.000 / 0.502
all checks pass
```

## Not verified

- **The running app.** No build was made. The menu bar "after" is the real bar with the pixels of a live status item
  (the same AppKit class, image and configuration the app uses), not Cutling itself; the welcome window and hint are
  real captures of today's build with AppKit's render of the new symbol set in.
- **A plain light bar and a plain dark bar.** Only this Mac's wallpaper-tinted bar was captured; the two others are
  the same ink redrawn.
- **A 1x display.** Every capture is 2 pixels per point.
- **Control Center and the share sheet's action rows on iOS.** The simulator's Control Center and gallery came up
  empty and the sheet could not be opened; both pictures are drawn. The iPhone itself was not used.
- **The Mac store screenshots** (`fastlane/frames/*/mac-0*.png`) still show the shipped glyph wherever the bar is in
  frame.

## Sources

- This Mac's menu bar, captured 2026-11-29 (`src/real/shot-*.png`); the welcome window and hint as built the same day
  (`src/real/welcome-*.png`, `src/real/hint-*.png`); Safari's toolbar on the iOS 27.2 iPad simulator
  (`src/real/ios27-toolbar.png`).
- Apple's symbols, drawn through AppKit on macOS 27.2.1 (`src/apple-cards.mjs`, `src/apple-badge.mjs`).
- The app icon's tag: `Cutling/AppIcon.icon/Assets/Layer 1.svg` to `Layer 4.svg` (365.6 by 628.8, corner 96.1, hole
  48.0 across and 47.4 below the top, tags at 20, 30, 40 and 50 degrees).
- Apple's Human Interface Guidelines, "The menu bar" and "SF Symbols":
  https://developer.apple.com/design/human-interface-guidelines/the-menu-bar and
  https://developer.apple.com/design/human-interface-guidelines/sf-symbols
- Symbol configuration: `NSImage.h` lines 578 to 614, `NSStatusItem.h:64`, macOS 27.2 SDK.
- Template structure: read from a custom symbol template exported by Apple's SF Symbols app (the IINA project's
  `liquid.glass.symbolset`, structure only), then proved by compiling and drawing ours.
- `AppShortcut` initialisers: `AppIntents.swiftinterface` lines 123 to 129, iOS 27.2 SDK.
- Controls and custom symbols, developers' reports: https://developer.apple.com/forums/thread/762618 and
  https://developer.apple.com/forums/thread/762146
- Action extension glyph on iOS 26: https://developer.apple.com/forums/thread/792583
