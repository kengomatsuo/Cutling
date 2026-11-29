# Cutling's symbol: cards

The owner picked the fan and the open-app arrow. Numbers come from `src/spec.json` (the drawing, per weight and
scale) and `src/places.data.js` (per surface: neighbours, variant, size, weight); pictures are in
`~/Downloads/Claude/cutling-symbol/v3/`. Contexts and Neighbours follow
`~/claude-house-rules/docs/design-questions.md` sections 1, 2 and 6.

**The rule every card keeps:** on each surface the symbol is drawn the way its neighbours are: rendering mode
(monochrome or hierarchical), outline or fill, weight and size. Each card's proof therefore includes the neighbours
in the same capture, measured with `src/measure-layers.swift` and `src/measure-capture.swift`.

| Surface | Glyph | Mode |
|---|---|---|
| Mac menu bar, welcome window | `cutling.fill` | hierarchical (1.00 / 0.50 / 0.30) |
| Share sheet action | `cutling` | monochrome |
| Control Center | `cutling.badge.plus` | monochrome |

No card draws a text field: **keyboard on iPhone and Android: n/a, no field is drawn; Cutling has no Android app.**

Order: SYM-1, then SYM-2 to SYM-6 in any order. One tester writes the failing checks from the acceptance criteria
before a builder starts each card. Simulator work goes through the device queue.

## SYM-1 · The symbols are in the asset catalogs

**Mock:** `01-symbol.png`. **Proof:** `bun docs/plans/symbol/src/check.mjs --system` passes, and a capture of each
symbol in Xcode's asset catalog viewer at Regular, medium scale, beside the top row of `01-symbol.png`.

| Part | Spec value (`spec.json`, Regular-M) | Built (measured) |
|---|---|---|
| `cutling` ink box, advance | 102.37 by 108.566 units, 127.37 | |
| Stroke, gap | 7.88, 6.5 | |
| Tag (outside), pin below its top | 59.88 by 103.88, each end a half circle of radius 29.94; 17.247 | |
| Fan | 54, 31 and 8 degrees at every weight | |
| Straight edge across a tag's end | none | |
| Flat ink along the ink box | at most 11 % of the box on any side (limit 14 %) | |
| Clear canvas round the ink, as AppKit draws it | at least 1 pt on every side at 13 to 16 pt | |
| Variants per symbol | 27 (nine weights, three scales) | |
| Layers | back tag tertiary, middle secondary, front primary, badge primary | |
| Rendering intent | hierarchical (`Contents.json`); AppKit draws 1.00 / 0.50 / 0.30 | |

**Change.** Copy `Symbols/cutling.fill.symbolset` and `Symbols/cutling.symbolset` into `Cutling/Assets.xcassets/`,
and `Symbols/cutling.badge.plus.symbolset` into `CutlingWidgets/Assets.xcassets/`. No code changes.
`cutling.fill.badge.plus` stays in `docs/` until a place needs it.

**Contexts:** both app targets (`Cutling`, `Cutling (Direct)`) read the same catalog · iOS 17.0 and macOS 14.0
floors: the catalog compiles for both (check.mjs compiles with those targets) and a build runs on each floor's
simulator before it ships · Bold Text: the heavier weight is one of the 27 drawn variants · right-to-left languages:
the symbol does not mirror · Increase Contrast, Reduce Transparency: n/a, no colour or material of its own · data,
roles, plans, offline: n/a, static assets.

**Neighbours:** n/a for writes: nothing on a device is written · the closed list: no code names the symbols until
SYM-2 to SYM-5 · the keyboard extension (77 MB limit) does not gain the catalog entries.

**Acceptance.**
1. `Image("cutling")` and `Image("cutling.fill")` resolve in the app target on iOS and macOS; `Image("cutling.badge.plus")` resolves in the widget extension.
2. Each follows `.font(.system(size:weight:))` and `.imageScale`: a Medium request draws ink 102.41 by 109.273 units scaled to the point size, within half a point.
3. With no rendering mode set, each symbol draws three opacity levels (1.00 / 0.50 / 0.30 of its colour); with `.symbolRenderingMode(.monochrome)` it draws one.
4. `check.mjs --system` prints "all checks pass" with the installed Xcode, including "0 cut by the canvas".
5. The symbolset files in the catalogs are byte-identical to `docs/plans/symbol/Symbols/`.

## SYM-2 · The Mac menu bar icon is Cutling's: filled and hierarchical

**Mock:** `02-mac-menu-bar.png`: the real strip "After" (this Mac's bar with AppKit's render of the symbol set in) and
the drawn light and dark bars. **Proof:** the builder's captures of the real menu bar with the build running, on
this Mac's appearance and in light and dark, on a Retina display and a 1x external display, each measured with
`src/measure-layers.swift` and `src/measure-capture.swift` and set beside the mock, and the table filled in.

| Part | Mock value (`places.data.js` `menuBar`, `spec.json` Medium-M) | Built (measured) |
|---|---|---|
| Glyph | `cutling.fill` | |
| Mode | hierarchical | |
| Opacity levels, as shares of the bar's full level | 1.00 (front tag), 0.50 (middle tag), 0.30 (back tag) | |
| The bar's full level in the capture | the same as the items beside it (0.90 on this Mac's wallpaper) | |
| Size and weight | the bar's own, 13 pt Medium (what it gives `doc.on.clipboard` today) | |
| Ink | 13.3 by 14.2 pt, no part of it cut: every tag shows a round end | |
| Vertical centre | the same line as the items beside it (14.5 pt from the top on this Mac) | |
| Colour | the bar's own (template image); no tint of its own | |

**Change.** `Cutling/Mac/MacApp.swift:284`: `MenuBarExtra("Cutling", image: "cutling.fill", isInserted: $showMenuBarIcon)`
(`SwiftUI.swiftinterface` line 2442). The symbolset asks for hierarchical rendering itself. **First check:** measure
the capture. If it shows one level, the bar ignored the asset's intent (it draws today's Apple glyph in one level),
and the label form sets the mode: `MenuBarExtra(isInserted:content:label:)` (line 2379) with
`Image("cutling.fill").symbolRenderingMode(.hierarchical)`. The card records which form shipped.

**Contexts:** light, dark, clear bar over any wallpaper: three levels of the bar's colour in each · Reduce
Transparency and Increase Contrast: the back tag (0.30) is still told from the bar; if it is not under Increase
Contrast, that setting draws the symbol in one colour · the item pressed: highlighted as the system draws it, layers
kept or flattened by the system · "Show menu bar icon" off: no item, as today · a notch Mac with a crowded bar:
hides as any item does · a 1x display: both gaps are still lighter than the tags · macOS 14, 15, 26 and 27
(`preferringHierarchical` is macOS 13) · VoiceOver reads "Cutling" · both Mac builds · languages: n/a, no words.

**Neighbours:** n/a for writes · the closed list of everything that shows or names the menu bar icon: the welcome
window's drawn bar and sentence and the first-launch hint (SYM-3), `docs/mac-strings-brief.md` (SYM-3), the Mac
store screenshots under `fastlane/frames/*/mac-0*.png` wherever the bar is in frame (re-shot when the Mac
screenshots are next taken) · the hint's arrow is placed from the status item, not from the glyph, so it does not move.

**Acceptance.**
1. With Cutling running, the bar shows the filled fan; no Apple clipboard glyph is in the bar.
2. `measure-layers.swift` on a capture finds three levels in Cutling's glyph, within 0.07 of 1.00, 0.50 and 0.30 of the level its neighbours show.
3. Its ink is 13.3 by 14.2 pt within half a point, centred on the neighbours' line, and no tag ends in a straight cut at the image's edge in a 3x view of the capture.
4. It takes the bar's colour in light, dark and over a colourful wallpaper, with no tint of its own.
5. Clicking it opens the picker, the shortcut still opens it, and hiding and showing the icon in Settings removes and restores the same glyph.

## SYM-3 · The welcome window and the hint show and name Cutling's icon

**Mock:** `05-mac-welcome-window.png`, "After", light and dark. **Proof:** the builder's captures of the welcome
window's second step and of the hint, light and dark, beside it, and the table filled in.

| Part | Mock value (`places.data.js` `welcome`) | Built (measured) |
|---|---|---|
| Ring | 28 by 22 pt, radius 5, BrandGreen at 25 % fill and 1.5 pt stroke (unchanged) | |
| Glyph | `cutling.fill`, hierarchical, 12 pt Semibold, tinted (the font already set at `WelcomeWindow.swift:214`) | |
| Opacity levels | 1.00 / 0.50 / 0.30 of the tint | |
| Glyph ink | 12.3 by 13.2 pt | |
| Neighbours in the drawn bar | `wifi`, `battery.75percent`, `switch.2` at 12 pt Regular (unchanged) | |
| Welcome sentence | "The Cutling icon at the top of your screen opens Cutling any time. Click it to see your saved cutlings and recent clipboard history." | |
| Hint sentence | "Click the Cutling icon, or press %@ from any app to open the picker." | |

**Change.** `Cutling/Mac/WelcomeWindow.swift:213`: `Image("cutling.fill")` with the font and tint it has now, and
`.symbolRenderingMode(.hierarchical)` if SYM-2 needed it.
`WelcomeWindow.swift:180` and `Cutling/Mac/MenuBarHintWindow.swift:214`: the two sentences above. The old keys leave
all 76 `Localizable.strings` and the new keys enter them; `docs/mac-strings-brief.md` (row M57 and the welcome
sentence's row) changes its meaning from "the clipboard icon" to "Cutling's own icon in the menu bar", and each
language is written from that meaning.

**Contexts:** light and dark · every one of the 76 languages, including the longest (the window is 520 by 460 pt;
the hint is 320 pt wide and grows downward) · right-to-left: the drawn bar mirrors as today, the glyph does not · a
hotkey with a long name in the hint (`%@`) · the hint's show and dismiss rules: unchanged · Bold Text: the glyph is
already Semibold.

**Neighbours:** n/a for writes (the hint's "dismissed" flag is untouched) · the closed list: `check_mac_ui_strings.py`
gates `./deploy.sh build`, `dist` and `mas` on every literal having a key in all 76 files, and no file keeps the two
old keys.

**Acceptance.**
1. The ringed glyph is the same symbol in the same mode as the real menu bar item (SYM-2): three levels of the tint.
2. No string in any `Localizable.strings` says "clipboard icon" or its translation for the menu bar item; both new keys exist in all 76 files.
3. `python3 check_mac_ui_strings.py` passes.
4. In five spot-checked languages (one right-to-left, one CJK, German, Indonesian, one Indic) both sentences fit without truncation.
5. The hint still opens the picker when its body is clicked and dismisses on ✕.

## SYM-4 · The Add from Clipboard control carries Cutling's symbol

**Mock:** `03-control-center-iphone.png`, "After". The mock is drawn, so this card's first step is the measurement
the design could not take: a capture of Control Center and the gallery **before** the change, measured with
`src/measure-capture.swift`, recording how the system draws `text.badge.plus` and `photo.badge.plus` there (size,
weight, outline or fill). **Proof:** iPhone and iPad captures after the change, on the oldest iOS 18 the queue has
and on the newest iOS, beside the mock, with Cutling's glyph measured against its two siblings.

| Part | Mock value (`places.data.js` `controlCenter`) | Built (measured) |
|---|---|---|
| Glyph | `cutling.badge.plus`: outline fan, Apple's solid plus badge | |
| Mode | monochrome, as the system draws every control (one level; if the capture shows layers, `.symbolRenderingMode(.monochrome)` is set) | |
| Size and weight | the system's, the same as it gives the two siblings (drawn here at 25 pt Medium: ink 30.0 by 31.0 pt) | |
| Stroke | equal to `photo.badge.plus`'s in the same capture, within 0.3 pt | |
| Colour | the control's own, one colour | |
| Other two controls, title | unchanged | |

**Change.** `CutlingWidgets/AddFromClipboardControl.swift:18`: `Label("Add from Clipboard", image: "cutling.badge.plus")`.

**Contexts:** iOS 17: no controls, unchanged · iOS 18.0 and 18.1: developers report custom symbols not drawing in
controls (Apple Developer Forums thread 762618); if the oldest iOS 18 shows an empty control, that range keeps
`systemImage: "doc.on.clipboard"` behind `if #available` and the card names the first version that draws it · iOS 26
and 27 glass · the control in Control Center, on the Lock Screen and on the Action button · small, medium and large
control sizes · the gallery's preview (reinstall before judging; reports say it can lag a new symbol) · iPad · Bold
Text · languages: n/a.

**Neighbours:** n/a for writes: the control sets `pendingControlAction` as today · its `kind` string does not change,
so controls already placed keep working and pick up the new glyph · the closed list: nothing else reads this glyph.

**Acceptance.**
1. The placed control shows the outline fan with a solid plus badge; no clipboard glyph.
2. In one capture with its two siblings, the three glyphs share stroke weight (within 0.3 pt) and badge size (within 1 pt).
3. A control placed before the update shows the new glyph after it, without being re-added, and tapping it still adds the clipboard's content.
4. On the oldest supported iOS 18 the control is never blank.
5. With Bold Text on, the glyph is heavier and its back tags are still told apart.

## SYM-5 · "Add to Cutling" in the share sheet's action list is an outline like the rest

**Mock:** `04-share-sheet-iphone.png`, "After", light and dark. The sheets are drawn, so this card's first step is
the measurement the design could not take: a capture of Safari's share sheet **before** the change on the newest
iOS, measured with `src/measure-capture.swift` for Copy's glyph (ink, stroke, weight against
`src/weight-ruler.swift`). If the rows are not Regular, `"Regular"` in `src/build.mjs` (the action icon's weight)
changes to the measured weight before the icon is rebuilt. **Proof:** iPhone and iPad captures after the change on
iOS 17, iOS 18 and the newest iOS, light and dark, beside the mock, with the table filled in.

| Part | Mock value (`places.data.js` `shareSheet`, `action-icon/`) | Built (measured) |
|---|---|---|
| Artwork | `action-icon/AppIcon.png`, 1024 px, black on clear, `cutling` outline at Regular, one opacity | |
| Ink in the square | 754 by 800 px, centred | |
| Glyph height in the row | Copy's, within 1 pt (drawn here at 21 pt against Copy's 20 pt symbol) | |
| Stroke in the row | Copy's, within 0.3 pt | |
| Colour | the row's label colour, one colour | |
| Row title | "Add to Cutling", unchanged | |

**Change.** Replace `CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png` with `action-icon/AppIcon.png`. To
fit Copy's height, change `800` in `src/build.mjs` (the ink's longest side), run `bun build.mjs` and
`swift svg2png.swift ../action-icon/AppIcon.svg ../action-icon/AppIcon.png 1024`, and record the value that fits all three iOS versions.

**Contexts:** iOS 17, 18 and 26 or later (iOS 26 draws action glyphs smaller for the same artwork, thread 792583) ·
light and dark · iPhone and iPad (popover form) · the row in "Edit Actions" · every content type the extension
accepts: same row · the share extension in the row of apps: untouched · languages: n/a.

**Neighbours:** n/a for writes · the closed list: the action extension's icon is read only by the share sheet and by
Settings' extension lists · the Mac builds do not embed this extension (`platformFilter = ios`).

**Acceptance.**
1. The "Add to Cutling" row shows the outline fan; no clipboard glyph and no filled glyph.
2. Its height is within 1 pt and its stroke within 0.3 pt of Copy's glyph in the same sheet, on each of the three iOS versions.
3. It is dark on a light sheet and light on a dark sheet, with a clear background.
4. The row still opens the same sheet and saves as before.

## SYM-6 · Shortcuts: Open Cutling takes the open-app arrow

**Mock:** `06-shortcuts.png`, "After". **Proof:** the builder's iPhone capture of Cutling's page in Shortcuts beside it.

| Part | Mock value | Built (measured) |
|---|---|---|
| Open Cutling tile | Apple's `arrow.up.forward.app` | |
| Other nine tiles | unchanged | |

**Change.** `Cutling/CutlingAppShortcutsProvider.swift:145`: `systemImageName: "arrow.up.forward.app"`.

**Contexts:** Shortcuts on iPhone, iPad and Mac; Spotlight's suggestion for the same shortcut: one glyph everywhere ·
iOS 17 and macOS 14: the builder confirms the symbol draws on both floors · languages: n/a.

**Neighbours:** n/a for writes · the closed list: phrases and short titles do not change, so Siri phrases keep working.

**Acceptance.**
1. The Open Cutling tile shows the open-app arrow in Shortcuts and in Spotlight; no tile shows scissors.
2. "Open Cutling" by voice still opens the app.
