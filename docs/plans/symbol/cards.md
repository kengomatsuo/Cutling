# Cutling's symbol: cards for direction A

These stand once the owner picks A (the fan); until then nothing is built. If he picks B, every `cutling` name below
becomes `tag` after `FAMILY` in `src/build.mjs` gains B's names. Numbers come from `src/spec.json` (per weight and
scale) and `src/places.data.js` (per place); pictures are in `~/Downloads/Claude/cutling-symbol/`. Contexts and
Neighbours follow `~/claude-house-rules/docs/design-questions.md` sections 1, 2 and 6.

No card draws a text field, so one line serves all of them: **keyboard on iPhone and Android: n/a, no field is
drawn; Cutling has no Android app.**

Order: SYM-1, then SYM-2, SYM-3, SYM-4 and SYM-5 in any order, then SYM-6 if the owner wants it. One tester writes
the failing checks from the acceptance criteria before a builder starts each card.

## SYM-1 · The symbols are in the asset catalogs

**Mock:** `01-symbol.png`. **Proof:** `bun docs/plans/symbol/src/check.mjs --system` passes, and a capture of each
symbol in Xcode's asset catalog viewer at Regular, medium scale, set beside the top row of `01-symbol.png`.

| Part | Spec value (`spec.json`, Regular-M) | Built (measured) |
|---|---|---|
| `cutling.fill` ink box | 98.742 by 107.506 units, advance 123.742 | |
| `cutling` stroke, gap | 7.88, 6.5 | |
| `cutling.fill.badge.plus` ink box, badge | 116.067 by 121.861; disc radius 24.75, plus 31 long, arm 9.3 | |
| Variants per symbol | 27 (nine weights, three scales) | |
| Layers | back tag tertiary, middle secondary, front primary, badge primary | |

**Change.** Copy `Symbols/cutling.symbolset` and `Symbols/cutling.fill.symbolset` into `Cutling/Assets.xcassets/`,
and `Symbols/cutling.fill.badge.plus.symbolset` into `CutlingWidgets/Assets.xcassets/`. No code changes.

**Contexts:** both app targets (`Cutling`, `Cutling (Direct)`) read the same catalog · iOS 17.0 and macOS 14.0
floors: the catalog compiles for both (check.mjs compiles with those targets) and a build runs on each floor's
simulator before it ships · Bold Text on: the heavier weight is one of the 27 drawn variants, never a synthesised
one · right-to-left languages: the symbol does not mirror (the app icon does not) · Increase Contrast, Reduce
Transparency: n/a, the symbol has no colour or material of its own · data, roles, plans, offline: n/a, static assets.

**Neighbours:** n/a for writes: no record, setting or file on a device is written · the closed list: no code names
the symbols yet, so nothing reads them until SYM-2 to SYM-5 · the keyboard extension (77 MB limit) does not gain
the catalog entries unless a later card needs them there.

**Acceptance.**
1. `Image("cutling")`, `Image("cutling.fill")` resolve in the app target on iOS and macOS; `Image("cutling.fill.badge.plus")` resolves in the widget extension.
2. Each symbol follows `.font(.system(size:weight:))` and `.imageScale` (a Semibold request draws the Semibold variant: ink box 100.925 by 108.748 units scaled to the point size, within half a point).
3. `.symbolRenderingMode(.hierarchical)` draws the back tags lighter than the front tag.
4. `check.mjs --system` prints "all checks pass" with the installed Xcode.
5. The symbolset files in the catalogs are byte-identical to `docs/plans/symbol/Symbols/`.

## SYM-2 · The Mac menu bar icon is Cutling's

**Mock:** `03-mac-menu-bar.png`, rows "A · Fan, filled". **Proof:** the builder's captures of the real menu bar in
light, dark and over a colourful wallpaper, on a Retina display and on a 1x external display, set beside those rows,
and the table below filled with measured values.

| Part | Mock value (`places.data.js` `menuBar`, `spec.json`) | Built (measured) |
|---|---|---|
| Glyph | `cutling.fill`, the bar's default symbol size (13 pt, Regular, medium scale) | |
| Image size | 17 by 17 pt (AppKit's size for the symbol at its default configuration) | |
| Ink | 12.8 by 14.0 pt | |
| Gap between tags | 0.85 pt (1.7 px at 2x) | |
| Colour | the bar's own (template image); white while the item is open on a dark bar | |
| Rendering | one colour, never hierarchical | |

**Change.** `Cutling/Mac/MacApp.swift:284`: `MenuBarExtra("Cutling", image: "cutling.fill", isInserted: $showMenuBarIcon)`
(`SwiftUI.swiftinterface` line 2442). Nothing else on that line changes.

**Contexts:** light, dark, clear bar over any wallpaper, Reduce Transparency, Increase Contrast: the glyph takes the
bar's colour in each · the item pressed (popover open): highlighted as the system draws it · "Show menu bar icon"
off in Settings: no item, as today · a notch Mac with a crowded bar: the item hides as any other does, unchanged ·
a 1x display: both back tags still separate from the front tag · macOS 14, 15, 26 and 27 · VoiceOver reads
"Cutling" (the title stays) · both Mac builds (App Store and Direct) · languages: n/a, no words.

**Neighbours:** n/a for writes · the closed list of everything that shows or names the menu bar icon: the welcome
window's drawn bar and its sentence, the first-launch hint (all SYM-3), `docs/mac-strings-brief.md` rows for those
sentences (SYM-3), the Mac store screenshots under `fastlane/frames/*/mac-0*.png` wherever the bar is in frame
(re-shot when the Mac screenshots are next taken) · the hint's
arrow is positioned from the status item's frame, not from the glyph, so it does not move.

**Acceptance.**
1. With Cutling running, the menu bar shows the fan; no Apple clipboard glyph is in the bar.
2. The glyph is black on a light bar and white on a dark or clear-over-dark bar, with no tint of its own.
3. At 2x, the pin hole and both back tags are visible in a 100 % capture; at 1x, both gaps are still lighter than the tags.
4. Clicking the item opens the picker, and the keyboard shortcut still opens it, as before.
5. Hiding and showing the icon in Settings removes and restores the same glyph.
6. The captured ink box is 12.8 by 14.0 pt within half a point.

## SYM-3 · The welcome window and the hint show and name Cutling's icon

**Mock:** `07-mac-welcome-window.png`, column "A · Fan", light and dark. **Proof:** the builder's captures of the
welcome window's second step and of the hint, light and dark, set beside that column, and the table filled in.

| Part | Mock value (`places.data.js` `welcome`) | Built (measured) |
|---|---|---|
| Ring | 28 by 22 pt, radius 5, BrandGreen at 25 % fill and 1.5 pt stroke (unchanged) | |
| Glyph | `cutling.fill`, 12 pt Semibold, tinted | |
| Glyph ink | 12.1 by 13.0 pt | |
| Welcome sentence | "The Cutling icon at the top of your screen opens Cutling any time. Click it to see your saved cutlings and recent clipboard history." | |
| Hint sentence | "Click the Cutling icon, or press %@ from any app to open the picker." | |

**Change.** `Cutling/Mac/WelcomeWindow.swift:213`: `Image("cutling.fill")` with the font and tint it has now.
`WelcomeWindow.swift:180` and `Cutling/Mac/MenuBarHintWindow.swift:214`: the two sentences above. The old keys
leave all 76 `Localizable.strings` and the new keys enter them; `docs/mac-strings-brief.md` (row M57 and the row for
the welcome sentence) changes its meaning from "the clipboard icon" to "Cutling's own icon in the menu bar", and
each language is written from that meaning.

**Contexts:** light and dark · every one of the 76 languages, including the longest (the window is 520 by 460 pt and
the sentence has three lines of room; the hint is 320 pt wide and grows downward) · right-to-left languages: the
drawn bar mirrors as it does today, the glyph does not · a hotkey with a long name in the hint (`%@`) · the hint's
show and dismiss rules: unchanged · Bold Text: the glyph is already Semibold.

**Neighbours:** n/a for writes (the hint's "dismissed" flag is untouched) · the closed list: `check_mac_ui_strings.py`
gates `./deploy.sh build`, `dist` and `mas` on every literal having a key in all 76 files, and no file
keeps the two old keys · the Mac store screenshot that shows the welcome window, if any frame
does, is re-shot with SYM-2's.

**Acceptance.**
1. The ringed glyph in the drawn menu bar is the same symbol as the real menu bar item (SYM-2).
2. No string in any `Localizable.strings` says "clipboard icon" or its translation for the menu bar item; both new keys exist in all 76 files.
3. `python3 check_mac_ui_strings.py` passes.
4. In each of five spot-checked languages (one right-to-left, one CJK, German, Indonesian, one Indic) the two sentences fit their boxes without truncation.
5. The hint still opens the picker when its body is clicked and dismisses on ✕.

## SYM-4 · The Add from Clipboard control carries Cutling's symbol

**Mock:** `04-control-center-iphone.png`, column "A · Fan": Control Center over bright and dark wallpaper, and the
gallery light and dark. **Proof:** the builder's iPhone and iPad captures of Control Center and of the controls
gallery, on the oldest iOS 18 the device queue has and on the newest iOS, set beside that column, and the table
filled in. Simulator runs go through the device queue.

| Part | Mock value (`places.data.js` `controlCenter`) | Built (measured) |
|---|---|---|
| Glyph | `cutling.fill.badge.plus` | |
| Small control | 72 pt circle; the system sets the symbol's size and weight (drawn here at 25 pt Medium: ink 29.4 by 30.7 pt) | |
| Colour | white on the control's glass, one colour | |
| Other two controls | `text.badge.plus`, `photo.badge.plus`, unchanged | |
| Title | "Add from Clipboard", unchanged | |

**Change.** `CutlingWidgets/AddFromClipboardControl.swift:18`: `Label("Add from Clipboard", image: "cutling.fill.badge.plus")`.

**Contexts:** iOS 17: no controls exist, unchanged · iOS 18.0 and 18.1: developers report custom symbols not drawing
in controls there (Apple Developer Forums thread 762618); if the capture on the oldest iOS 18 shows an empty
control, that OS range keeps `systemImage: "doc.on.clipboard"` behind `if #available` and the card says which
version was the first to draw it · iOS 26 and 27 glass · the control placed in Control Center, on the Lock Screen
and on the Action button: one glyph in all three · small, medium and large control sizes · the gallery's preview
(reports say it can lag a new symbol until the extension reloads; reinstall before judging) · iPad · Bold Text ·
languages: n/a, the title is unchanged.

**Neighbours:** n/a for writes: the control still sets `pendingControlAction` exactly as today · the control's
`kind` string does not change, so controls people already placed keep working and pick up the new glyph · the closed
list: nothing else reads this glyph; the Shortcuts tile of the same name keeps Apple's clipboard (README).

**Acceptance.**
1. In Control Center the placed control shows the fan with a plus badge; no clipboard glyph.
2. A control placed before the update shows the new glyph after it, without being re-added.
3. Tapping it adds the clipboard's content as a new cutling, as before.
4. In the gallery, Cutling's three controls show three different glyphs, the first being the fan with a plus.
5. On the oldest supported iOS 18 the control is never blank: it shows either the new glyph or Apple's clipboard.
6. With Bold Text on, the glyph is heavier and its two back tags are still separate.

## SYM-5 · "Add to Cutling" in the share sheet's action list carries Cutling's symbol

**Mock:** `05-share-sheet-iphone.png`, column "A · Fan", light and dark. **Proof:** the builder's iPhone and iPad
captures of Safari's share sheet on iOS 17, iOS 18 and the newest iOS, light and dark, set beside that column, and
the table filled in.

| Part | Mock value (`places.data.js` `shareSheet`, `action-icon/`) | Built (measured) |
|---|---|---|
| Artwork | `action-icon/AppIcon.png`, 1024 px, black on clear, `cutling.fill` at Semibold | |
| Ink in the square | 742 by 800 px, centred | |
| Glyph in the row | the same optical height as Copy's glyph on that iOS (drawn here at 22 pt) | |
| Colour | the row's label colour, one colour | |
| Row title | "Add to Cutling", unchanged | |

**Change.** Replace `CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png` with `action-icon/AppIcon.png`.
If the glyph is smaller or larger than Copy's on any of the three iOS versions, change `800` in `src/build.mjs`
(the ink's longest side), run `bun build.mjs` and `swift svg2png.swift ../action-icon/AppIcon.svg ../action-icon/AppIcon.png 1024`, and record the value that fits all three.

**Contexts:** iOS 17, 18 and 26 or later (iOS 26 draws action glyphs smaller for the same artwork, thread 792583) ·
light and dark · iPhone and iPad (popover form) · the row in "Edit Actions" · every content type the extension
accepts (text, up to 25 images, up to 25 links): same row · the share extension in the row of apps: untouched, it
already wears the app icon · languages: n/a, the title is unchanged.

**Neighbours:** n/a for writes · the closed list: the action extension's icon is read only by the share sheet and by
Settings' extension lists · the Mac builds do not ship this extension.

**Acceptance.**
1. The "Add to Cutling" action row shows the fan; no clipboard glyph.
2. Its height is within 1 pt of Copy's glyph in the same sheet on each of the three iOS versions.
3. It is dark on a light sheet and light on a dark sheet, with clear background and no square behind it.
4. The row still opens the same sheet and saves as before.

## SYM-6 · Shortcuts: Open Cutling stops using scissors (owner's call)

**Mock:** `06-shortcuts.png`, "Proposed". **Proof:** the builder's iPhone capture of Cutling's page in the Shortcuts
app beside it. This card changes no layout, so it has no values table beyond the one glyph.

| Part | Mock value | Built (measured) |
|---|---|---|
| Open Cutling tile | Apple's `arrow.up.forward.app` | |
| Other nine tiles | unchanged | |

**Change.** `Cutling/CutlingAppShortcutsProvider.swift:145`: `systemImageName: "arrow.up.forward.app"`.

**Contexts:** Shortcuts on iPhone, iPad and Mac; Spotlight's suggestion for the same shortcut: one glyph everywhere ·
iOS 17 and macOS 14: the builder confirms the symbol draws on both floors · languages: n/a.

**Neighbours:** n/a for writes · the closed list: the phrase list and short titles do not change, so Siri phrases
people already use keep working.

**Acceptance.**
1. The Open Cutling tile shows the open-app arrow in Shortcuts and in Spotlight.
2. No tile shows scissors.
3. "Open Cutling" by voice still opens the app.
