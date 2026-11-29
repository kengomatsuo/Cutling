# Cutling's own symbol (ASG274): for the owner to pick

Nothing here is built into the app. This folder holds Cutling's symbol as SF Symbols templates and asset-catalog
symbolsets, the pictures of it in each real place beside today's, and every place in the code it replaces. Cards for
a builder are in [cards.md](cards.md); they stand once the owner has picked.

**Pictures:** `~/Downloads/Claude/cutling-symbol/`, drawn at 2 pixels per point.

| File | Shows |
|---|---|
| `00-contact-sheet.png` | every picture on one page |
| `01-symbol.png` | the symbol beside the app icon, nine weights, three scales, 13 to 64 pt, light and dark |
| `02-directions.png` | the six ideas drawn, the two kept, Apple's nearest symbols |
| `03-mac-menu-bar.png` | menu bar among other items: light, dark, clear bar over a colourful wallpaper; real size and 3x |
| `04-control-center-iphone.png` | Control Center over bright and dark wallpaper, and the controls gallery light and dark |
| `05-share-sheet-iphone.png` | share sheet light and dark |
| `06-shortcuts.png` | Cutling's page in Shortcuts, today and proposed |
| `07-mac-welcome-window.png` | welcome window step two and the first-launch hint, light and dark |

**Recommended: A, the fan, filled** (`cutling.fill`) in the menu bar, the share sheet's action list and the welcome
window, and with Apple's plus badge (`cutling.fill.badge.plus`) on the Add from Clipboard control.

## What the mark says

Cutling keeps the things a person types again and again (an address, a reply, a link, a picture), cut once and held
together within reach of any text field. The app icon already draws that: small tags fanned on one pin, the front one
dark and ready, the others pale behind it. The symbol is that drawing reduced to what survives 13 points in one
colour: **many cuttings, held at one point, one in front.**

The symbol takes no colour of its own. The system tints it wherever it sits, as it tints Apple's. Brand green
(`BrandGreen`) appears only where the app already tints a glyph, such as the ringed icon in the welcome window.

## The symbol

Three names, one geometry (`src/params.mjs`):

| Name | Drawn as | Used for |
|---|---|---|
| `cutling.fill` | front tag solid with its pin hole cut out, two back tags as solid slivers | menu bar, action extension icon, welcome window, hint |
| `cutling` | front tag outlined with the pin as a dot, back tags outlined | beside Apple's outline symbols in lists (no place needs it yet) |
| `cutling.fill.badge.plus` | `cutling.fill` with Apple's plus badge at the lower right | the Add from Clipboard control |

Decisions, each with its reason:

- **Three tags for the icon's four.** At 13 pt four tags leave slivers under half a point, which blur into one. Apple
  also draws "many" with three (`square.stack.3d.up`, `rectangle.stack`).
- **The front tag keeps the icon's 50 degree lean**, and the back tags step 20 degrees (the icon steps 10) so each
  shows as its own sliver. From Medium weight up the step widens a little, since thicker gaps eat the slivers.
- **The tag is stouter than the icon's** (1 : 1.6 against 1 : 1.72) and its hole is larger, so both survive small sizes.
- **The pin is a dot in the outline and a hole in the fill**, the way Apple draws `tag` and `tag.fill`.
- **Stroke, gap and badge are Apple's own numbers**, measured from SF Pro's symbols on this Mac at 100 pt for all nine
  weights (`src/measure.swift`, `src/measure-gap.swift`, results in `src/apple-metrics.json` and `src/params.mjs`):
  Regular stroke 7.88, gap between overlapped shapes 6.5, plus badge 49.5 across. The symbol therefore sits beside
  Apple's at the same weight without looking lighter or heavier.
- **Outline weights from Medium up draw the back tags solid**, because their counters close at that stroke.
- **Layers are annotated**: front tag primary, middle tag secondary, back tag tertiary, badge primary. In one colour
  nothing changes. Where a view asks for hierarchical rendering, the back tags step down as they do in the app icon
  (`01-symbol.png`, top right). The menu bar should stay one colour: at 13 pt a tertiary sliver nearly vanishes.

## Directions

Six ideas were drawn (`02-directions.png`). Two hold up at menu bar size and are shown in every place.

- **A · Fan (recommended).** It is the app icon, so the Dock, the Home Screen, the menu bar and Control Center show
  one thing. No other clipboard app has it. Risk: it is a cousin of Apple's `swatchpalette` and `tag`; the leaning
  front tag, its pin hole and the slivers behind it tell it apart (bottom row of `02-directions.png`).
- **B · One tag.** The front tag alone. The plainest shape at 13 pt. Risk: it reads as a price tag or a label, which
  Apple's `tag` already means, and it says "one thing" where Cutling is the place many are kept.

Set aside: a **sprout** (the name taken literally; drawn three times, tags are too wide at the stem to read as leaves,
and it would leave the app icon behind), a **ring** of hanging tags (reads as a backpack), a **C** of tags (a flower or
a spinner) and a **cut tag** (reads as broken).

Templates and symbolsets exist for A only. B's drawings come from the same code (`src/symbols.mjs`, names `tag` and
`tag.fill`); if the owner picks B, `FAMILY` in `src/build.mjs` gains those names and `bun build.mjs` writes its files.

## Every place in the code

**Changes** (A's names shown):

| Place | File and line | Today | Becomes |
|---|---|---|---|
| Mac menu bar icon | `Cutling/Mac/MacApp.swift:284` | `MenuBarExtra("Cutling", systemImage: "doc.on.clipboard", …)` | `MenuBarExtra("Cutling", image: "cutling.fill", …)` |
| Welcome window, the ringed icon in the drawn menu bar | `Cutling/Mac/WelcomeWindow.swift:213` | `Image(systemName: "doc.on.clipboard")` | `Image("cutling.fill")`, same font and tint |
| Welcome window, the sentence under it | `Cutling/Mac/WelcomeWindow.swift:180` | "The clipboard icon at the top of your screen opens Cutling any time. …" | "The Cutling icon at the top of your screen opens Cutling any time. …" |
| First-launch hint | `Cutling/Mac/MenuBarHintWindow.swift:214` | "Click the clipboard icon, or press … from any app to open the picker." | "Click the Cutling icon, or press … from any app to open the picker." |
| Control Center, Add from Clipboard | `CutlingWidgets/AddFromClipboardControl.swift:18` | `Label("Add from Clipboard", systemImage: "doc.on.clipboard")` | `Label("Add from Clipboard", image: "cutling.fill.badge.plus")` |
| Share sheet, the action "Add to Cutling" | `CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png` | Apple's `doc.on.clipboard.fill` as a 1024 px black picture | `action-icon/AppIcon.png` (`cutling.fill`, same format) |
| Shortcuts, the Open Cutling tile | `Cutling/CutlingAppShortcutsProvider.swift:145` | `systemImageName: "scissors"` | `systemImageName: "arrow.up.forward.app"` (see "What Apple does not allow") |

Both sentences change in all 76 `Localizable.strings` (`.claude/rules/mac-localization.md`); each language is written
from the meaning, which is "the app's own icon in the menu bar", never from the English.

**Already Cutling's, no change:** the share extension in the share sheet's row of apps wears the app icon
(`CutlingShare`, no symbol involved); the welcome window's first step shows the app icon
(`WelcomeWindow.swift:118`); Shortcuts and the controls gallery head Cutling's section with the app icon.

**Stays Apple's**, because the glyph names the clipboard, pasting or a kind of thing, not Cutling:

| File and line | Glyph | Names |
|---|---|---|
| `Cutling/Mac/MacSettingsView.swift:53`, `:99` | `doc.on.clipboard` | the Paste tab and "Paste directly into other apps" |
| `Cutling/Mac/MacSettingsView.swift:226` | `doc.on.clipboard` | "Capture clipboard history" |
| `Cutling/CutlingAppShortcutsProvider.swift:35` | `doc.on.clipboard` | the Add from Clipboard tile, under Cutling's icon and name |
| `Cutling/SetupPages.swift:36`, `CutlingKeyboard/KeyboardViewController.swift:1236`, `:1271`, `CutlingKeyboard/FillInPanel.swift:283` | `doc.on.clipboard` | Add from Clipboard and Paste inside Cutling's own screens |
| `Cutling/ImageDetailView.swift:321`, `Cutling/TextDetailView.swift:928`, `:943`, `Cutling/TextPageView.swift:60`, `:77`, `Cutling/FillInKinds.swift:106` | `doc.on.clipboard` | Paste from Clipboard and the Clipboard Text fill-in |
| `Cutling/CutlingStore.swift:1142`, `CutlingKeyboard/KeyboardViewController.swift:1659` | `doc.on.clipboard` | the icon saved on a cutling that came from the clipboard |
| `CutlingWidgets/NewTextCutlingControl.swift:18`, `NewImageCutlingControl.swift:18` | `text.badge.plus`, `photo.badge.plus` | a kind of new thing; they also tell the three controls apart |
| `Cutling/TextDetailView.swift:465` | `scissors` | "Trimmed to fit" |

**The Settings window** has no symbol standing for Cutling: every row there is in the table above or names a system
thing (`menubar.rectangle`, `power`, `icloud`).

**A second tier the card does not ask for.** Apple's stack stands for "your cutlings" in five places:
`Cutling/Mac/MacUnlockWindow.swift:209` and `:472`, `Cutling/UnlockView.swift:236`, `Cutling/AppleSheet.swift:258`,
`CutlingShare/ShareView.swift:195` (`square.stack.3d.up` and its fill). The fan is a drawing of exactly that, so
`cutling` and `cutling.fill` could take those places later. They are not drawn in the pictures and not in the cards.

## What Apple does not allow

- **Shortcuts tiles take Apple's symbols only.** `AppShortcut`'s initialisers accept `systemImageName` and no image
  (`AppIntents.swiftinterface` lines 123 to 129, iOS 27.2 SDK; the repo's own comment at
  `CutlingAppShortcutsProvider.swift:13` says the same). Cutling's symbol cannot appear on a tile. The proposal
  changes one tile: scissors was a picture standing for Cutling itself, so Open Cutling takes Apple's open-app arrow,
  which names the action. If the owner prefers scissors as a pun on the name, that line stays as it is.
- **Controls draw symbols only, in one colour.** A plain picture does not render in a control; a custom symbol does,
  with `Label("…", image: "name")`, on Xcode 16.2 and iOS 18 by developers' reports (Apple Developer Forums thread
  762618; no Apple engineer states it there). The same thread has reports of custom symbols not drawing on iOS 18.0
  and one where it worked only after the asset's rendering mode was set to Hierarchical. The extension looks the
  name up in its own bundle, so the symbolset goes in `CutlingWidgets/Assets.xcassets` (an inference from how
  bundles resolve names, not a statement by Apple). The proof for that card is therefore taken on the oldest iOS 18
  and on the newest iOS, in Control Center and in the gallery.
- **The action extension's glyph is its app icon used as a mask.** iOS 26 draws it smaller than before for the same
  artwork (Apple Developer Forums thread 792583, unanswered), so the padding in `action-icon/AppIcon.png` is checked
  against Copy's glyph on iOS 17, 18 and 26 or later.

## Files

```text
docs/plans/symbol/
  README.md  cards.md
  templates/            cutling.svg  cutling.fill.svg  cutling.fill.badge.plus.svg   (SF Symbols templates, 9 weights x 3 scales)
  Symbols/              cutling.symbolset  cutling.fill.symbolset  cutling.fill.badge.plus.symbolset
  action-icon/          AppIcon.svg  AppIcon.png   (1024 px, black on clear)
  src/                  params.mjs (every number)  spec.json (the same, printed per variant)  build.mjs  check.mjs  pictures.mjs …
```

Dropping them in: `cutling.symbolset` and `cutling.fill.symbolset` go into `Cutling/Assets.xcassets/`;
`cutling.fill.badge.plus.symbolset` goes into `CutlingWidgets/Assets.xcassets/`; `action-icon/AppIcon.png` replaces
the file of the same name in `CutlingAction/Media.xcassets/AppIcon.appiconset/`. Code reaches them with
`Image("cutling.fill")` and `Label(…, image: "cutling.fill.badge.plus")`.

The templates are written by code. To change the drawing, edit `src/params.mjs` and run `bun build.mjs`, then
`bun check.mjs --system`, then `bun pictures.mjs`. `src/sym/` (Apple's symbols as tiles for the pictures) is not kept
in git; `sh src/tiles.sh` renders it again. The folder itself sits under `docs/*`, which `.gitignore` excludes, so
committing it needs `git add -f docs/plans/symbol`, as `docs/plans/mac-picker` was added.

## Checks

`bun src/check.mjs --system`, run 2026-11-29 with Xcode 27.2 on macOS 27.2.1:

```text
templates: 3 symbols, 81 variants checked against spec.json
pictures: 41 glyph names resolved
actool macosx: compiled, 0 warnings, 0 errors
actool iphoneos: compiled, 0 warnings, 0 errors
AppKit: 36 weight and scale renders match spec.json within 0.4 units (drawn at 400 pt); hierarchical and 13 pt renders written to src/out/sys
all checks pass
```

So Xcode's asset compiler accepts the three symbolsets for both platforms, and AppKit loads each as a template image,
draws the right variant for each weight and scale, and honours the layers in hierarchical rendering.

**Not verified:** the symbol inside the running app. The menu bar, Control Center, the controls gallery and the share
sheet are drawn here, not captured; the share sheet follows its long-standing layout. Whether `MenuBarExtra` honours
hierarchical rendering was not tried, and the recommendation does not use it.

## Sources

- Apple's stroke, gap, badge, scale steps and default menu bar symbol size (13 pt): measured on this Mac from SF Pro's
  own symbols with AppKit (`src/measure.swift`, `src/measure-gap.swift`).
- Template structure: read from a custom symbol template exported by Apple's SF Symbols app (the IINA project's
  `liquid.glass.symbolset`, structure only), then proved by compiling and drawing ours.
- `MenuBarExtra(_:image:isInserted:content:)`: `SwiftUI.swiftinterface` line 2442, macOS 27.2 SDK.
- `AppShortcut` initialisers: `AppIntents.swiftinterface` lines 123 to 129, iOS 27.2 SDK.
- Controls and custom symbols, developers' reports: https://developer.apple.com/forums/thread/762618 and https://developer.apple.com/forums/thread/762146
- Action extension glyph on iOS 26: https://developer.apple.com/forums/thread/792583
