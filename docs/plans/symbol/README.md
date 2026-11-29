# Cutling's own symbol (ASG274)

The owner picked the fan, and Apple's open-app arrow for the Open Cutling tile. Nothing here is built into the app
yet. This folder holds the symbol as SF Symbols templates and asset-catalog symbolsets, the measurements of what sits
beside it on each surface, the before and after pictures, and every place in the code it replaces. Cards for a builder
are in [cards.md](cards.md).

**Build spec:** `src/spec.json` (every number of the drawing, per weight and scale, written from `src/params.mjs`) and
`src/places.data.js` (per surface: what the neighbours measure, which variant matches, size and weight). The pictures
are drawn only from those two files; `src/check.mjs` fails on a size written anywhere else.

**Pictures:** `~/Downloads/Claude/cutling-symbol/v3/`, 2 pixels per point, each surface before and after.

| File | Shows | Real or drawn |
|---|---|---|
| `00-contact-sheet.png` | every picture on one page | |
| `crops/*.png` | every Cutling glyph of each picture, cut from the finished PNG at 3 pixels per point | |
| `01-symbol.png` | the symbol beside the app icon at 96, 48, 28 and 16 pt; four variants, nine weights, three scales | the template's own paths |
| `02-mac-menu-bar.png` | this Mac's menu bar before and after, each neighbour's opacity levels, light and dark bars | the first strips are a real capture (macOS 27.2.1) with AppKit's own render of the new symbol set in; the light and dark bars are drawn |
| `03-control-center-iphone.png` | Control Center and the controls gallery | drawn |
| `04-share-sheet-iphone.png` | the share sheet, and iOS 27.2's own toolbar glyphs with their measurements | sheets drawn; the toolbar strip is a real capture |
| `05-mac-welcome-window.png` | welcome step two and the first-launch hint | drawn from the code's sizes |
| `06-shortcuts.png` | Cutling's page in Shortcuts | drawn |

## What the shape is

Cutling keeps the things a person types again and again, cut once and held together within reach of any text field.
The app icon draws that as long tags hung on one pin and fanned, the front one dark and ready. The symbol is the same
object in one colour: **the front tag leaning with its pin, and two more tags swinging out behind it, each showing its own
round end.** `01-symbol.png` sets it beside the app icon at four sizes.

What changed from the first drawing, so it reads as the icon at a glance:

- **The tag is the icon's long tag** (1 : 1.74 outside; the icon's is 1 : 1.72). The first drawing's was stouter and
  read as a price tag.
- **Each end of a tag is one half circle.** The icon's tags have rounded corners with a short straight between them;
  at 13 pt that straight, and the join between a corner and it, read as a cut. A half circle has no straight and no
  join, so no end can read as cut off. This is the one place the symbol leaves the icon's outline.
- **The tags stand at 54, 31 and 8 degrees** (the icon's front tag leans 50, its tags step 10). 23 degrees apart,
  each back tag shows its own round end and keeps flat pixels of its own opacity at 13 pt. The last tag stops at 8
  degrees on purpose: a tag hanging straight lays its long side along the symbol's box, where it reads as cut off.
- **In the menu bar it is filled and layered like the icon**: the front tag at full strength, the tags behind it
  paler, one step each. Where a surface draws outlines in one colour (the share sheet, the control), the outline
  variant is used: a back tag is an outline wherever its counter stays open and solid only where the stroke would
  close it.

The symbol takes no colour of its own. The system tints it, as it tints Apple's.

## Which rendering each surface uses

| Surface | Neighbours render | Evidence | Cutling's |
|---|---|---|---|
| Mac menu bar | mixed: Apple's battery in two opacity levels (hierarchical), a third-party picture with a soft fill, the rest in one level | pixels of a real capture | `cutling.fill`, **hierarchical** |
| Mac welcome window | a drawing of that bar | the code | the same glyph and mode as the bar |
| iPhone share sheet action | outline, one level | iOS 27.2's toolbar measured; the rows themselves not captured | `cutling`, **monochrome** outline, Regular |
| Control Center | outline with a solid badge (Cutling's two sibling controls) | Apple's symbols; not captured | `cutling.badge.plus`, **monochrome** |
| Shortcuts tile | Apple's symbols only | the SDK | `arrow.up.forward.app` |

Tools: `src/measure-layers.swift` finds the flat opacity levels of each glyph in a capture (coverage of the glyph
colour over the bar, counting only pixels whose four neighbours agree); `src/layer-ruler.swift` draws an Apple symbol
monochrome and hierarchical for comparison; `src/measure-capture.swift` and `src/weight-ruler.swift` give size and weight.

### Mac menu bar: real, measured on this Mac (macOS 27.2.1, 2 px per point)

| Neighbour | Ink, pt | Flat opacity levels in the pixels | So it renders |
|---|---|---|---|
| Third-party app (a burst of lines) | 16.0 × 16.0 | 0.90 | one level: monochrome |
| Third-party app (rounded square) | 16.0 × 16.0 | 0.30 to 0.87, a gradient | a picture with a soft fill; no symbol mode |
| Cutling today (`doc.on.clipboard`) | 13.0 × 16.0 | 0.90 | one level: monochrome, 13 pt Medium (the bar did not layer it) |
| Input source (Apple) | 22.0 × 16.0 | 0.90 | one level: monochrome |
| Battery, charging (Apple) | 25.5 × 14.0 | 0.94 and 0.50 | two levels: hierarchical |
| Wi-Fi (Apple) | 16.5 × 12.0 | 0.90 | one level in this capture (full signal) |
| Control Centre (Apple) | 13.5 × 13.5 | 0.90 | one level: filled knobs and outlines in one opacity |
| Focus, Siri, Spotlight | | | not in this Mac's bar |

What the pixels say, plainly: one neighbour is layered (the battery, whose lighter level is 0.50 / 0.94 = 0.53 of its
full level; AppKit draws a symbol's secondary layer at 0.50), one is a soft-filled picture, and four are a single
opacity. None is an outline only: all carry solid mass, which is why the outline fan looked thin beside them. No
palette or multicolour rendering is in the bar.

**So:** `cutling.fill`, hierarchical, at the bar's own 13 pt. The front tag is the primary layer at the bar's full
level; the back tags are the secondary and tertiary layers. AppKit draws them at **1.00 / 0.50 / 0.30**, measured
from its own render of the compiled symbol at 13, 14, 15 and 16 pt (`src/hier-proof.swift`). Ink at 13 pt Medium is
13.3 by 14.2 pt.

**How the bar gets the mode.** Each symbolset now carries `"symbol-rendering-intent": "hierarchical"`, and AppKit
draws all three levels with no colour configuration at all (the check proves it). Today's glyph is drawn in one
level because `doc.on.clipboard` has no such intent. Whether `MenuBarExtra` passes the asset's intent through is not
proved here; if SYM-2's capture shows one level, the label closure sets it
(`Image("cutling.fill").symbolRenderingMode(.hierarchical)`, `SwiftUICore.swiftinterface` lines 8784 and 8793), or
the status item's button does (`NSButton.symbolConfiguration`, `NSButton.h:146`, with
`NSImage.SymbolConfiguration.preferringHierarchical()`, `NSImage.h:585`, macOS 13).

**What Apple says.** The HIG's page on the menu bar suggests a symbol for a menu bar extra, drawn in black and clear
so the system can colour it for light and dark bars and for the selected state, and gives the bar's height as 24 pt.
Its page on SF Symbols defines hierarchical rendering as one colour whose opacity varies with each layer's level, and
says a symbol can carry a preferred rendering mode that the automatic setting uses. `NSImage.h:585` adds that a
symbol with no hierarchical variant falls back to monochrome, which is why the layers had to be annotated.

### iPhone share sheet: iOS 27.2's toolbar measured; the action rows not captured

Safari's toolbar on the iOS 27.2 simulator, real:

| Neighbour | Ink, pt | Flat opacity levels | So it renders |
|---|---|---|---|
| Sidebar | 25.0 × 19.5 | 1.00 | one level: monochrome outline |
| Share (`square.and.arrow.up`) | 19.0 × 24.0 | 1.00 | one level: monochrome outline, 22 pt Regular (stroke 1.9 pt) |
| New tab (`plus`) | 17.5 × 17.5 | 1.00 | one level: monochrome, 22 pt Regular |
| Tabs | 23.0 × 22.5 | 1.00 | one level: monochrome outline |
| Back, disabled | | 0.30 | one level; the dimming is the disabled state, not a layer |

Every glyph is one opacity: iOS 27 draws its bar glyphs monochrome, as outlines, at Regular.

**So:** the action extension's icon is `cutling` (outline), monochrome, at Regular, an outline among outlines
(`action-icon/AppIcon.png`). Its size in the row is set on a device against Copy's glyph.

**Not measured:** the share sheet's own action rows. The pool's iOS 27.2 simulator took screenshots but not taps, so
the sheet could not be opened. That the rows are outlines is the owner's observation and Apple's symbols for them
(`doc.on.doc`, `eyeglasses`, `book`, `star`); their weight and size are taken from the toolbar measurement and are
SYM-5's first check.

### Control Center: not captured (same reason)

Beside the Add from Clipboard control sit Cutling's own two: Apple's `text.badge.plus` and `photo.badge.plus`, an
outline with a solid plus badge. Today's `doc.on.clipboard` is an outline in front of a solid shape.

**So:** `cutling.badge.plus`, monochrome: the outline fan with Apple's solid plus badge (disc 49.5 units across at Regular,
measured from `folder.fill.badge.plus`), the same construction as its two siblings. The system sets size and weight;
all nine weights are drawn. SYM-4's proof is a device capture beside its siblings and beside Apple's controls.

### Mac welcome window: read from the code

The drawn bar's other items are `wifi`, `battery.75percent` and `switch.2` at 12 pt Regular; Cutling's is 12 pt
Semibold in brand green (`WelcomeWindow.swift:213` to `:215`).

**So:** `cutling.fill`, hierarchical, at the 12 pt Semibold and tint already set there (ink 12.3 by 13.2 pt): the
same glyph and mode as the real bar's, since this is a drawing of it.

## The symbols

Four names, one geometry (`src/params.mjs`):

| Name | Drawn as | Used for |
|---|---|---|
| `cutling.fill` | front tag solid with its pin hole cut out, back tags solid; drawn hierarchical | menu bar, welcome window |
| `cutling` | front tag outlined with the pin as a dot, back tags outlined | action extension icon |
| `cutling.badge.plus` | `cutling` with Apple's solid plus badge at the lower right | the Add from Clipboard control |
| `cutling.fill.badge.plus` | `cutling.fill` with the badge | nowhere yet |

- **Stroke, gap and badge are Apple's own numbers** for all nine weights, measured from SF Pro's symbols on this Mac at
  100 pt (`src/measure.swift`, `src/measure-gap.swift`, `src/apple-metrics.json`): Regular stroke 7.88, gap between
  overlapped shapes 6.5, plus badge 49.5 across.
- **The pin is a dot in the outline and a hole in the fill**, the way Apple draws `tag` and `tag.fill`.
- **Layers are annotated** in all four templates: front tag primary, middle tag secondary, back tag tertiary, badge
  primary, and each symbolset asks for hierarchical rendering. AppKit draws them at 1.00 / 0.50 / 0.30, and at 1.00
  alone when monochrome is asked for (the action icon and the control are one colour).
- **It does not mirror** in right-to-left languages; the app icon does not.

## Every place in the code

| Place | File and line | Today | Becomes |
|---|---|---|---|
| Mac menu bar icon | `Cutling/Mac/MacApp.swift:284` | `MenuBarExtra("Cutling", systemImage: "doc.on.clipboard", …)` | `MenuBarExtra("Cutling", image: "cutling.fill", …)`, hierarchical |
| Welcome window, the ringed icon | `Cutling/Mac/WelcomeWindow.swift:213` | `Image(systemName: "doc.on.clipboard")` | `Image("cutling.fill")`, hierarchical, same font and tint |
| Welcome window, the sentence | `Cutling/Mac/WelcomeWindow.swift:180` | "The clipboard icon at the top of your screen opens Cutling any time. …" | "The Cutling icon at the top of your screen opens Cutling any time. …" |
| First-launch hint | `Cutling/Mac/MenuBarHintWindow.swift:214` | "Click the clipboard icon, or press … from any app to open the picker." | "Click the Cutling icon, or press … from any app to open the picker." |
| Control Center, Add from Clipboard | `CutlingWidgets/AddFromClipboardControl.swift:18` | `Label("Add from Clipboard", systemImage: "doc.on.clipboard")` | `Label("Add from Clipboard", image: "cutling.badge.plus")` |
| Share sheet, the action "Add to Cutling" | `CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png` | Apple's `doc.on.clipboard.fill` as a 1024 px picture | `action-icon/AppIcon.png` (`cutling`, Regular) |
| Shortcuts, the Open Cutling tile | `Cutling/CutlingAppShortcutsProvider.swift:145` | `systemImageName: "scissors"` | `systemImageName: "arrow.up.forward.app"` |

Both sentences change in all 76 `Localizable.strings` and in `docs/mac-strings-brief.md` (row M57 and the welcome
sentence's row); each language is written from the meaning, "Cutling's own icon in the menu bar".

**Already Cutling's:** the share extension in the share sheet's row of apps, the welcome window's first step
(`WelcomeWindow.swift:118`), and the headers of Cutling's sections in Shortcuts and the controls gallery all show
the app icon.

**Stays Apple's**, because the glyph names the clipboard, pasting or a kind of thing, not Cutling:

| File and line | Glyph | Names |
|---|---|---|
| `Cutling/Mac/MacSettingsView.swift:53`, `:99`, `:226` | `doc.on.clipboard` | the Paste tab, "Paste directly into other apps", "Capture clipboard history" |
| `Cutling/CutlingAppShortcutsProvider.swift:35` | `doc.on.clipboard` | the Add from Clipboard tile, under Cutling's icon and name |
| `Cutling/SetupPages.swift:36`, `CutlingKeyboard/KeyboardViewController.swift:1236`, `:1271`, `CutlingKeyboard/FillInPanel.swift:283` | `doc.on.clipboard` | Add from Clipboard and Paste inside Cutling's own screens |
| `Cutling/ImageDetailView.swift:321`, `Cutling/TextDetailView.swift:928`, `:943`, `Cutling/TextPageView.swift:60`, `:77`, `Cutling/FillInKinds.swift:106` | `doc.on.clipboard` | Paste from Clipboard and the Clipboard Text fill-in |
| `Cutling/CutlingStore.swift:1142`, `CutlingKeyboard/KeyboardViewController.swift:1659` | `doc.on.clipboard` | the icon saved on a cutling that came from the clipboard |
| `CutlingWidgets/NewTextCutlingControl.swift:18`, `NewImageCutlingControl.swift:18` | `text.badge.plus`, `photo.badge.plus` | a kind of new thing; they also tell the three controls apart |
| `Cutling/TextDetailView.swift:465` | `scissors` | "Trimmed to fit" |

The Settings window has no symbol standing for Cutling.

**A second tier the card does not ask for.** Apple's stack stands for "your cutlings" in five places
(`Cutling/Mac/MacUnlockWindow.swift:209`, `:472`, `Cutling/UnlockView.swift:236`, `Cutling/AppleSheet.swift:258`,
`CutlingShare/ShareView.swift:195`). The fan is a drawing of exactly that and could take them later; they are not
drawn in the pictures and not in the cards.

## What Apple does not allow

- **Shortcuts tiles take Apple's symbols only**: `AppShortcut`'s initialisers accept `systemImageName` and no image
  (`AppIntents.swiftinterface` lines 123 to 129, iOS 27.2 SDK).
- **Controls draw symbols only, in one colour.** A custom symbol works with `Label("…", image: "name")` on Xcode 16.2
  and iOS 18 by developers' reports (Apple Developer Forums thread 762618; no Apple engineer states it there). The
  same thread reports custom symbols not drawing on iOS 18.0, and one case that needed the asset's rendering mode
  set to Hierarchical. The symbolset goes in `CutlingWidgets/Assets.xcassets` because the extension resolves the
  name in its own bundle (an inference, not Apple's statement).
- **The action extension's glyph is its app icon used as a mask**, and iOS 26 draws it smaller than before for the
  same artwork (thread 792583, unanswered).

## Files

```text
docs/plans/symbol/
  README.md  cards.md
  templates/     cutling.svg  cutling.fill.svg  cutling.badge.plus.svg  cutling.fill.badge.plus.svg
  Symbols/       the same four as .symbolset folders
  action-icon/   AppIcon.svg  AppIcon.png   (1024 px, black on clear)
  src/           params.mjs  spec.json  places.data.js  build.mjs  check.mjs  pictures.mjs  real/ (the two captures) …
```

Dropping them in: `cutling.fill.symbolset` and `cutling.symbolset` into `Cutling/Assets.xcassets/`;
`cutling.badge.plus.symbolset` into `CutlingWidgets/Assets.xcassets/`; `action-icon/AppIcon.png` over the file of the
same name in `CutlingAction/Media.xcassets/AppIcon.appiconset/`.

To change the drawing, edit `src/params.mjs`, then `bun build.mjs`, `bun check.mjs --system`, `bun pictures.mjs`.
`src/sym/` (Apple's symbols as tiles for the pictures) is not kept in git; `sh src/tiles.sh` renders it again.
`src/real/menubar-*.png` is a strip of the owner's own menu bar (status items and clock only). The folder sits under
`docs/*`, which `.gitignore` excludes, so committing it needs `git add -f docs/plans/symbol`.

## Checks

`bun src/check.mjs --system`, run 2026-11-29 with Xcode 27.2 on macOS 27.2.1:

```text
templates: 4 symbols, 108 variants checked against spec.json
ends, drawn: 788 straight pieces of outline, every one along a tag's side; no tag has a straight edge across its end
edges, drawn: every layer inside its margins; the longest flat run of ink along the ink box is 11% of the box (limit 14%)
pictures: 36 glyph names resolved
pictures: 37 glyph calls in places.js, 0 with a size not from places.data.js
pictures 01-symbol.png: 182 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 02-mac-menu-bar.png: 6 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 03-control-center-iphone.png: 4 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 04-share-sheet-iphone.png: 2 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures 05-mac-welcome-window.png: 2 glyphs, 0 with ink on the edge of their box (most edge pixels with ink on any glyph: 0, limit 2)
pictures: 196 glyphs in 6 pictures, none in a box that can cut it (clipping ancestor, see-through layer, tight viewport)
actool macosx: compiled, 0 warnings, 0 errors
actool iphoneos: compiled, 0 warnings, 0 errors
AppKit edges: 1080 renders, 0 cut by the canvas; least clear margin 6.2 units
AppKit layers: 4 symbols draw 1.00 / 0.50 / 0.30 by default and 1.00 in monochrome; cutling.fill keeps all three levels at 13, 14, 15 and 16 pt
AppKit: 48 weight and scale renders match spec.json within 0.4 units (drawn at 400 pt); hierarchical and 13 pt renders written to src/out/sys
all checks pass
```

What the cut checks cover:

- **The drawing** (templates): no straight piece of a tag's outline runs across a tag's end; no ink runs flat along
  the symbol's box for more than 14 % of it; every layer is inside its margin guides, 9 weights by 3 scales.
- **AppKit's renders** (`src/edge-proof.swift`): 13, 14, 15, 16 and 400 pt, every weight and scale, monochrome and
  hierarchical, 1080 renders, each on a canvas of exactly the image's size; ink on the outermost row or column fails.
- **The finished pictures.** Two real cuts were found in them and fixed, neither in the symbol files: a glyph inside
  a see-through layer was shaved at its right edge (the removed variant strip), and a glyph whose box was not on
  whole pixels lost a sliver where its curve touched the box. Every glyph is now drawn with at least 1.5 px of clear
  room in its box. When a picture is rendered, each glyph is tested for a box that can cut it (a clipping ancestor
  it pokes out of, a see-through layer, a tight viewport); then `src/picture-proof.swift` reads the finished PNG and
  fails any glyph with ink on the rim of its box. Narrowing one glyph's box by 8 pt makes it fail, as it should.
- **By eye:** `~/Downloads/Claude/cutling-symbol/v3/crops/` holds every glyph of every picture cut from the finished
  PNG at 3 pixels per point (196 crops on five sheets).

**Not verified:**

- The symbol inside the running app on any surface. The "after" menu bar strip is the real capture with AppKit's own
  hierarchical render of the compiled symbol set in at the measured place and at the bar's measured level (0.90),
  not a running build; whether `MenuBarExtra` keeps the layers is SYM-2's first check.
- The share sheet's action rows and Control Center on iOS 27 (see above). The iPhone itself was not used.
- The light and dark menu bars are drawn; only this Mac's current wallpaper and appearance were captured.

## Sources

- Neighbour measurements: two captures of this Mac's menu bar (one with Cutling running) and one of Safari on the
  iOS 27.2 iPad simulator (device queue lease), measured with `src/measure-layers.swift`, `src/measure-capture.swift`
  and the two rulers.
- Apple's Human Interface Guidelines, "The menu bar" (menu bar extras) and "SF Symbols" (rendering modes):
  https://developer.apple.com/design/human-interface-guidelines/the-menu-bar and
  https://developer.apple.com/design/human-interface-guidelines/sf-symbols
- Symbol configuration: `NSImage.h` lines 578 to 614, `NSButton.h:146`, `NSStatusBarButton.h:17`, `NSStatusItem.h:64`,
  `SwiftUICore.swiftinterface` lines 8782 to 8804, macOS 27.2 SDK.
- Apple's stroke, gap, badge and scale steps: measured from SF Pro's symbols with AppKit (`src/measure.swift`, `src/measure-gap.swift`).
- Template structure: read from a custom symbol template exported by Apple's SF Symbols app (the IINA project's
  `liquid.glass.symbolset`, structure only), then proved by compiling and drawing ours.
- `MenuBarExtra(_:image:isInserted:content:)`: `SwiftUI.swiftinterface` line 2442, macOS 27.2 SDK.
- `AppShortcut` initialisers: `AppIntents.swiftinterface` lines 123 to 129, iOS 27.2 SDK.
- Controls and custom symbols, developers' reports: https://developer.apple.com/forums/thread/762618 and https://developer.apple.com/forums/thread/762146
- Action extension glyph on iOS 26: https://developer.apple.com/forums/thread/792583
