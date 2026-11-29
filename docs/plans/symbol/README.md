# Cutling's own symbol (ASG274)

The owner picked the fan, and Apple's open-app arrow for the Open Cutling tile. Nothing here is built into the app
yet. This folder holds the symbol as SF Symbols templates and asset-catalog symbolsets, the measurements of what sits
beside it on each surface, the before and after pictures, and every place in the code it replaces. Cards for a builder
are in [cards.md](cards.md).

**Build spec:** `src/spec.json` (every number of the drawing, per weight and scale, written from `src/params.mjs`) and
`src/places.data.js` (per surface: what the neighbours measure, which variant matches, size and weight). The pictures
are drawn only from those two files; `src/check.mjs` fails on a size written anywhere else.

**Pictures:** `~/Downloads/Claude/cutling-symbol/`, 2 pixels per point, each surface before and after.

| File | Shows | Real or drawn |
|---|---|---|
| `00-contact-sheet.png` | every picture on one page | |
| `01-symbol.png` | the symbol beside the app icon at 96, 48, 28 and 16 pt; four variants, nine weights, three scales | the template's own paths |
| `02-mac-menu-bar.png` | this Mac's menu bar before and after, the neighbours' measurements, light and dark bars | the first strips are a real capture (macOS 27.2.1); the light and dark bars are drawn |
| `03-control-center-iphone.png` | Control Center and the controls gallery | drawn |
| `04-share-sheet-iphone.png` | the share sheet, and iOS 27.2's own toolbar glyphs with their measurements | sheets drawn; the toolbar strip is a real capture |
| `05-mac-welcome-window.png` | welcome step two and the first-launch hint | drawn from the code's sizes |
| `06-shortcuts.png` | Cutling's page in Shortcuts | drawn |

## What the shape is

Cutling keeps the things a person types again and again, cut once and held together within reach of any text field.
The app icon draws that as long tags hung on one pin and fanned, the front one dark and ready. The symbol is the same
object in one colour: **the front tag leaning 50 degrees with its pin, and two more tags swinging out behind it, each
showing its own rounded end.** `01-symbol.png` sets it beside the app icon at four sizes.

What changed from the first drawing, so it reads as the icon at a glance:

- **The tag is the icon's long tag** (1 : 1.8 outside; the icon's is 1 : 1.72). The first drawing's was stouter and read as a price tag.
- **The back tags swing 26 degrees apart**, down to one hanging almost straight, so each shows a whole rounded end
  as the icon's do. The first drawing's showed thin wedges.
- **The outline is the symbol; the fill is its variant.** A back tag is an outline wherever its counter stays open
  and solid only where the stroke would close it (the heavy weights).

The symbol takes no colour of its own. The system tints it, as it tints Apple's.

## Matching the neighbours

Each surface was measured for what sits beside Cutling: outline or fill, size, how much of the glyph's box is inked,
and stroke. The measuring tools are `src/measure-capture.swift` (a real capture) and `src/weight-ruler.swift` (the
same Apple symbol drawn at known weights, to name the weight a measured glyph has).

### Mac menu bar: real, measured on this Mac (macOS 27.2.1)

| Neighbour | Ink, pt | Inked | Stroke, pt | Drawn as |
|---|---|---|---|---|
| Third-party app (a burst of lines) | 16.0 × 16.0 | 42% | 1.6 | outline |
| Third-party app (rounded square) | 16.0 × 16.0 | 47% | 1.9 | outline, part filled |
| Cutling today (`doc.on.clipboard`) | 13.0 × 16.0 | 55% | 1.2 on the outlined page | outline in front, solid behind; 13 pt Medium |
| Input source (Apple) | 22.0 × 16.0 | 27% | 1.3 | outline |
| Battery, charging (Apple) | 16.5 × 14.0 | 61% | n/a | outline, part filled |
| Wi-Fi (Apple) | 16.5 × 12.0 | 38% | 2.0 | solid arcs; `wifi` at about 15 pt |
| Control Centre (Apple) | 13.0 × 13.5 | 56% | 1.8 | outline, part filled |

Today's Cutling glyph matches Apple's own `doc.on.clipboard` drawn at 13 pt Medium (55% inked against 56% on the
ruler; Regular gives 53%), so that is the size and weight the bar gives a symbol.

**So:** `cutling` (outline) at the bar's own size and weight. At 13 pt Medium its ink is 15.0 by 15.4 pt, inside
the neighbours' 12 to 16 pt, and its stroke is 1.24 pt, the weight today's glyph has, beside the neighbours' 1.3 to 2.0. The first drawing was 12.8 by 14.0 pt and
filled. The symbol was enlarged 9% for this, to the height of Apple's taller symbols (118 units; `doc.on.clipboard`
is 122).

### iPhone share sheet: iOS 27.2's own outline glyphs measured; the action rows not captured

Safari's toolbar on the iOS 27.2 simulator, real:

| Neighbour | Ink, pt | Inked | Stroke, pt | Drawn as |
|---|---|---|---|---|
| Share (`square.and.arrow.up`) | 19.0 × 24.0 | 30% | 1.9 | outline; 22 pt Regular |
| New tab (`plus`) | 17.5 × 17.5 | 22% | 2.4 mean, arms about 2.0 | outline; 22 pt Regular |
| Tabs | 23.0 × 22.5 | 34% | 2.2 | outline |

The ruler puts share and plus at Regular: Apple's share glyph at Regular, scaled from the ruler's 21 pt to 22 pt, is
18.9 × 24.1 with a 1.8 pt stroke, where Medium would be 19.4 × 24.6 and 2.2; plus at 22 pt Regular is 17.5 across.

**So:** the action extension's icon is `cutling` (outline) at Regular, an outline among outlines
(`action-icon/AppIcon.png`). Its size in the row is set on a device against Copy's glyph.

**Not measured:** the share sheet's own action rows. The pool's iOS 27.2 simulator took screenshots but not taps, so
the sheet could not be opened. That the rows are outlines is the owner's observation and Apple's symbols for them
(`doc.on.doc`, `eyeglasses`, `book`, `star`); their weight and size are taken from the toolbar measurement and are
SYM-5's first check.

### Control Center: not captured (same reason)

Beside the Add from Clipboard control sit Cutling's own two: Apple's `text.badge.plus` and `photo.badge.plus`, an
outline with a solid plus badge. Today's `doc.on.clipboard` is an outline in front of a solid shape.

**So:** `cutling.badge.plus`: the outline fan with Apple's solid plus badge (disc 49.5 units across at Regular,
measured from `folder.fill.badge.plus`), the same construction as its two siblings. The system sets size and weight;
all nine weights are drawn. SYM-4's proof is a device capture beside its siblings and beside Apple's controls.

### Mac welcome window: read from the code

The drawn bar's other items are `wifi`, `battery.75percent` and `switch.2` at 12 pt Regular; Cutling's is 12 pt
Semibold in brand green (`WelcomeWindow.swift:213` to `:215`).

**So:** `cutling` at the 12 pt Semibold already set there (ink 14.0 by 14.3 pt), the same glyph as the real bar's.

## The symbols

Four names, one geometry (`src/params.mjs`):

| Name | Drawn as | Used for |
|---|---|---|
| `cutling` | front tag outlined with the pin as a dot, back tags outlined | menu bar, action extension icon, welcome window |
| `cutling.badge.plus` | `cutling` with Apple's solid plus badge at the lower right | the Add from Clipboard control |
| `cutling.fill` | front tag solid with its pin hole cut out, back tags solid | nowhere yet: for a place whose neighbours are filled |
| `cutling.fill.badge.plus` | `cutling.fill` with the badge | nowhere yet |

- **Stroke, gap and badge are Apple's own numbers** for all nine weights, measured from SF Pro's symbols on this Mac at
  100 pt (`src/measure.swift`, `src/measure-gap.swift`, `src/apple-metrics.json`): Regular stroke 7.88, gap between
  overlapped shapes 6.5, plus badge 49.5 across.
- **The pin is a dot in the outline and a hole in the fill**, the way Apple draws `tag` and `tag.fill`.
- **Layers are annotated**: front tag primary, middle secondary, back tertiary, badge primary. In one colour nothing
  changes; in hierarchical rendering the back tags step down as in the app icon.
- **It does not mirror** in right-to-left languages; the app icon does not.

## Every place in the code

| Place | File and line | Today | Becomes |
|---|---|---|---|
| Mac menu bar icon | `Cutling/Mac/MacApp.swift:284` | `MenuBarExtra("Cutling", systemImage: "doc.on.clipboard", …)` | `MenuBarExtra("Cutling", image: "cutling", …)` |
| Welcome window, the ringed icon | `Cutling/Mac/WelcomeWindow.swift:213` | `Image(systemName: "doc.on.clipboard")` | `Image("cutling")`, same font and tint |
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

Dropping them in: `cutling.symbolset` (and `cutling.fill.symbolset`, unused so far) into `Cutling/Assets.xcassets/`;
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
pictures: 36 glyph names resolved
pictures: 37 glyph calls in places.js, 0 with a size not from places.data.js
actool macosx: compiled, 0 warnings, 0 errors
actool iphoneos: compiled, 0 warnings, 0 errors
AppKit: 48 weight and scale renders match spec.json within 0.4 units (drawn at 400 pt); hierarchical and 13 pt renders written to src/out/sys
all checks pass
```

**Not verified:**

- The symbol inside the running app on any surface. The "after" menu bar strip is the real capture with the new glyph
  drawn in at the measured place, size and weight, not a running build.
- The share sheet's action rows and Control Center on iOS 27 (see above). The iPhone itself was not used.
- The light and dark menu bars are drawn; only this Mac's current wallpaper and appearance were captured.

## Sources

- Neighbour measurements: a capture of this Mac's menu bar and one of Safari on the iOS 27.2 iPad simulator (device
  queue lease), measured with `src/measure-capture.swift` against `src/weight-ruler.swift`.
- Apple's stroke, gap, badge and scale steps: measured from SF Pro's symbols with AppKit (`src/measure.swift`, `src/measure-gap.swift`).
- Template structure: read from a custom symbol template exported by Apple's SF Symbols app (the IINA project's
  `liquid.glass.symbolset`, structure only), then proved by compiling and drawing ours.
- `MenuBarExtra(_:image:isInserted:content:)`: `SwiftUI.swiftinterface` line 2442, macOS 27.2 SDK.
- `AppShortcut` initialisers: `AppIntents.swiftinterface` lines 123 to 129, iOS 27.2 SDK.
- Controls and custom symbols, developers' reports: https://developer.apple.com/forums/thread/762618 and https://developer.apple.com/forums/thread/762146
- Action extension glyph on iOS 26: https://developer.apple.com/forums/thread/792583
