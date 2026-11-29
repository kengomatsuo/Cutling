# Cutling in Messages: design and build spec

Cutling 2.0 gains an iMessage app extension. A person taps + in a Messages conversation, picks Cutling, and one tap puts a saved picture or text into the message field. A keyboard cannot insert a picture; a Messages app can, and the picture goes in as the saved file, so a GIF still moves. Cutlings with blanks ask for them first. It runs from iOS 17.

The owner's pictures are in `~/Downloads/Claude/cutling-imessage/` (README.png, then 01 to 08). They are drawn from `docs/plans/imessage/mocks/spec.json`, which holds every size, colour, timing, symbol and word Cutling's own surface draws. Where this page and `spec.json` disagree, `spec.json` wins and this page is wrong.

| File | What it is |
|---|---|
| `mocks/spec.json` | The data file. Groups `layout`, `tile`, `image`, `scope`, `circle`, `search`, `fill`, `mark`, `toast`, `empty`, `colors`, `motion`, `symbols`, `strings`, `seed`; `messages` is Apple's Messages, measured, never built. |
| `mocks/product.css`, `mocks/product.js` | Cutling's own surface, drawn only from `spec.json`. |
| `mocks/scene.css`, `mocks/scene.js`, `mocks/flows.js`, `mocks/readme.js` | The phone, Messages around the panel, the captions. Scenery. |
| `mocks/build.mjs` | `bun build.mjs [id-prefix]` renders `mocks/out/*.png` and copies them to the owner's folder. |
| `mocks/check.mjs` | `bun check.mjs` fails on any size, colour, symbol or word in the drawing that `spec.json` lacks, on text under 4.5:1 and on a tap target under 44 pt. Its last output is at the end of this page. |
| `research-sdk.md`, `research-apps.md`, `notes.md` | What Messages.framework allows and how other apps behave. |

## What was decided, and why

1. **Messages draws the room and Cutling draws only its cutlings.** The panel, the grabber, the field and Send are Messages' own. Cutling's view has a clear background, no header and no glass of its own. Apple's Stickers and #images do the same on that panel (`messages-ios26-stickers-compact-empty.jpg`, `messages-images-flow-3.jpg`), and glass on glass is what Apple's Materials guide says to avoid. Liquid Glass reaches Cutling through Messages' panel and through the one system control Cutling uses, the segmented control.
2. **One tap stages, the person sends.** `insertText` and `insertAttachment` put the cutling in the field; Cutling never calls a `send…` method. #images and GIPHY work the same way (research-apps.md, D).
3. **The keyboard's cutlings, order and words.** Tiles hold what `CutlingKeyView` holds: icon, name, two lines of text, the pin. The order is `Cutling.pinnedOrdered` over cutlings that have not expired. 14 of the 17 catalogue strings already exist in the app.
4. **The surface is new, the content is the keyboard's.** Messages' panel measures #FAFAFA; the keyboard's white keys vanish on it. Tiles are a system fill (grey on light), and their text is darker than `.secondary`, which measures 3.2:1 on a fill.
5. **One top row: All, Images, Text, and search.** Apple's Stickers puts a row of tabs at the top of this same panel. All is the keyboard's grid. Images shows pictures as squares, four across, because a 64 pt tile cannot show a payment code or a chart. Cutling reopens on the scope the person left.
6. **In All, a picture is a small thumbnail with its name.** The keyboard's full-bleed image key puts a name over a 176 by 64 crop, which reads on neither. A 44 pt square beside the name reads on both, and the row of tiles stays even.
7. **A fill-in asks in the panel with the keyboard's screen.** The sentence with the waiting blank in green, values used before as keys, a field for a new value. Picking a value needs no keyboard, so it happens at compact height in two taps. Typing needs the keyboard, and Apple's guideline reads "In general, let people edit text only in the expanded view", so a tap on the field expands the panel first.
8. **Expanded is the same page, taller.** No second layout. Search takes the top row's place and always searches everything, by name and text, as the app's grid does.
9. **Pick only.** No Add from Clipboard, no editing, no long-press preview. A Messages app cannot draw outside its panel, so a preview at compact height would be smaller than the tile's own picture, and the message field already shows what was picked. The empty state's Create Cutling opens the app straight into a new text or image cutling.
10. **Nothing in the look depends on iOS 26.** Before iOS 26 the same layout runs with that system's segmented control and no glass. The only availability check is the tick's draw-on effect.

Rejected, with the reason:

- A shelf of pictures above the text tiles: good with three pictures, useless with sixty, and it needed a second way to see all of them anyway.
- The keyboard's tile surface as it is: invisible on the light panel.
- Search as a full row at compact height: it costs 44 of about 224 pt for a library that mostly fits on one screen.
- `MSSticker` for pictures: capped at 500 KB and meant for peeling onto bubbles (research-apps.md, B).
- Always expanding for a fill-in: the common case is a name used before, and it should not move the sheet.

## What is measured and what is not

Messages' parts were measured at 3 px per pt from real iOS 26 captures saved in `~/Shared/inspo/cutling-imessage/mobbin/` (Messages on a 393 by 852 pt iPhone): the #images flow, seven screens, and Stickers at compact height. The header, field and keyboard on iOS 27.2 were read from `fastlane/compose/creative/assets/screens/phone/fillin.png`. The numbers are in `spec.json` under `messages`.

| Measured | Value |
|---|---|
| Compact panel | 8 pt from each side, top at y 548, 8 pt above the bottom, so 377 by 296 pt; corner radius 40 |
| Grabber | 36 by 5 pt, 7 pt under the panel's top |
| Apple's own first row in the panel | starts 29 pt under the panel's top, 8 pt inside its sides |
| Field | 40 pt tall, + button 40 pt, 20 pt above the panel |
| Staged picture | fits 244 by 131 pt, radius 16, remove button top right, "Add comment or Send" under a rule, Send 38 by 28 pt |
| Expanded sheet | full width, top at y 69, corner radius 40; #images' search row 31 pt under the top |
| Panel colour, light | #FAFAFA |

Not measured, and walked by card IM1 before anything is built on it: the frame and safe-area insets Messages gives a third-party extension's view on iOS 27.2 and 17.2, the ground behind a clear view on each, whether Messages draws a title row over a third-party app when expanded, and the look of the drawer on iOS 17 and 18. The simulator queue was full on 2026-11-29. No picture of iOS 17 is drawn, because it would be drawn from memory.

## The page

One page at every height. Everything is laid out from the top of the view Messages gives the extension.

| Part | Size (spec key) | Notes |
|---|---|---|
| Side inset | 8 (`layout.side`) | Inside the view, both presentations. Apple's #images uses 8 in both. |
| Top inset | top safe-area inset + 8 | The mock draws 28 (`layout.topInset`): Messages' grabber zone of 20, plus 8. IM1 records the real inset. |
| Row A | 36 tall (`layout.rowA`) | Fixed, never scrolls. Holds the scope and Search, or the search field and Close, or Cancel, the sentence and Next or Insert. |
| Gap | 8 (`layout.gap`) | Between row A and the grid, and between tiles. |
| Grid | fills the rest | Scrolls under the panel's bottom edge. Bottom content inset 8 (`layout.bottomInset`) plus the bottom safe-area inset, plus the keyboard's height when it is up. |

**Compact.** On the measured panel the grid has 224 pt: three rows of text tiles and the top of a fourth, or two rows of image squares and the top of a third. Vertical drags on the grid scroll it; Messages' grabber resizes the panel.

**Expanded.** The same row A and the same grid in the taller view. After a cutling goes in, the panel returns to compact so the field and Send are in view.

**Columns.** Text tiles: as many columns of at least 150 pt (`tile.minW`) as fit, so two on every iPhone in portrait. Image squares: columns of at least 80 pt (`image.minW`), four on a 393 pt iPhone. iPad and landscape follow the same rule with more columns. Nothing reads the device idiom.

### Row A

| State | Leading to trailing |
|---|---|
| Both kinds saved | Scope (`Picker`, `.segmented`: All, Images, Text) filling the row, 8 gap, Search button |
| One kind saved | The search field alone, full width, as a button until it has focus |
| Searching | Search field with clear button inside, 8 gap, Close button |
| A fill-in | Cancel button, the sentence, green Next or Insert button |
| Nothing saved | No row A |

The round button is 36 pt (`circle.size`) with a 15 pt semibold glyph, on a 44 pt hit area (`circle.hit`). Search, Close and Cancel are `Button` with `.buttonStyle(.bordered)` and `.buttonBorderShape(.circle)`, which gives a fill circle on iOS 17 and later; the mock's fill is `colors.control`. Next or Insert is `.borderedProminent`, circle, tinted `Color.brandGreen` with the glyph in `colors.onGreen` (#04130D): white on Cutling's green is 2.4:1, as `FillInForm` already notes. Cutling does not use `.glass` or `.glassProminent` here, since the buttons sit on Messages' glass.

The scope is the system's control and takes the system's height and type on each iOS; `scope.*` only draws the mock. Its segments are equal width. The search field is a `TextField` in a capsule filled with `colors.control`, 36 pt tall, 17 pt text (`search.font`), magnifier 15 pt, placeholder "Search cutlings" in `colors.previewInk`.

### Tiles

| | Text tile | Image tile in All | Image square in Images |
|---|---|---|---|
| Size | 64 tall (`tile.h`) | 64 tall | square, column width |
| Corner | 16 continuous (`tile.radius`) | 16 | 16 (`image.radius`) |
| Fill | `colors.tile` | `colors.tile` | the picture; `colors.placeholder` behind it |
| Padding | 10 (`tile.pad`) | 10 | none |
| Line 1 | icon 13 pt in the cutling's tint, 4 gap, name 14 pt semibold, one line; pin 12 pt at the trailing edge | thumbnail 44 pt square, radius 8 (`image.thumb`, `thumbRadius`), 8 gap, then name and pin as a text tile | none |
| Under it | the text, 12 pt, two lines, `colors.previewInk`, 4 pt under the name; blanks and dates as pills | "Image", or "GIF" for an animated one, 12 pt, `colors.previewInk` | "GIF" badge for an animated one: 10 pt bold on `colors.badge`, 16 tall, 5 pt in from the bottom leading corner |

The text is `cutling.displayText(pillSize:)`, the same call the keyboard's key makes, so pills, dates and Formatted text draw as they do there. A pill's ink is `colors.greenText` (#006647 light, #66E6B3 dark), darker than the app's pill ink in light mode, because the tile is grey where the app's card is white. The thumbnail and the square are `store.loadThumbnail(named:)`, the 200 px square the keyboard already reads from disk. At 84 pt on a 3x iPhone that is a 1.26 times enlargement. It was accepted for the first build; raising `maxThumbnailSize` changes the keyboard's memory and is not part of this work.

An animated picture is one whose saved file is a GIF (`UTType.gif`). Thumbnails do not move in the grid. The staged picture and the sent one do.

### The fill-in page

Row A as above, then:

| Part | Size | Notes |
|---|---|---|
| Sentence | 16 pt (`fill.barFont`), centred, one line | `FillInBar`'s rule: when it does not fit, whole words drop from the far end of the longer side, an ellipsis marks each cut, and the waiting blank always shows whole. The waiting blank is in `colors.greenText` with a 2 pt underline in `colors.green`, 3 pt under the text; another empty blank is in `colors.previewInk` with a 1 pt underline; a filled one reads as its value. |
| Field | 52 tall (`fill.fieldH`), tile fill and radius, 17 pt text, 14 pt side padding | Placeholder: the blank's own label. At compact height it shows the `keyboard` symbol at its trailing edge and has no focus. With focus it shows the caret, and a clear button once there is text. |
| Value keys | 44 tall (`fill.valueH`), three columns, 8 gap, tile fill and radius, 16 pt text | At most six keys (`fill.valueMax`). A choice shows its options, the chosen one with a tick in `colors.greenText`. Any other blank shows up to five values, then Paste, or six values when there is nothing to paste. |

The values and their order are `FillInKeys.values` with the Look key hidden: the current value, values Fill a Cutling shared in the last 10 minutes, Today, Tomorrow and In a Week for a date blank when `FillInShared.suggestDates` is on (each with the `calendar` mark), the blank's options, then `FillInMemory.recent(for:)`.

Paste is a `UIPasteControl` styled as a value key (label and icon, the tile's fill as `baseBackgroundColor`, label colour as `baseForegroundColor`, corner radius 16). The system supplies and translates its word, and using it raises no paste prompt. It shows only when `UIPasteboard.general.hasStrings` is true.

### Nothing saved, nothing found

Nothing saved: `ContentUnavailableView` with the app's own title "No Cutlings Yet", the `tray` symbol the app's grid uses, and one action, "Create Cutling" with the `plus` symbol, a `.borderedProminent` capsule in `Color.brandGreen` with the label in `colors.onGreen`. It is a `Menu` holding the app's own + menu items, "Text Cutling" (`doc.text`) and "Image Cutling" (`photo`), which open `cutling://addText` or `cutling://addImage` through `extensionContext.open`, so the app opens straight into a new cutling of that kind. If IM1 finds that `open` cannot reach the app, the button is a plain "Open App" instead (owner, 2026-11-29). No row A.

Nothing found: `ContentUnavailableView.search(text:)`, the system's view and words.

## Parts and what they reuse

| Part | From | How |
|---|---|---|
| Store, order, expiry | `CutlingStore`, `Cutling.pinnedOrdered`, `isExpired` | Compiled into the new target as the keyboard compiles them. The store's own load may save (it removes duplicates and expired cutlings), exactly as in the keyboard; the extension adds no write to the lists. |
| Grid | `CutlingKeyboard/CutlingKeyGrid.swift` | The file added to the new target, with one new setting the keyboard leaves off (dismiss the keyboard on drag): `cardHeight` 64, `cardMinWidth` 150, `spacing` 8, `horizontalPadding` 8 for tiles; for squares `cardMinWidth` 80 and `cardHeight` set to the column width, worked out from the view's width. One untitled section. Reused cells keep memory flat at 5,500 cutlings. |
| Tile content | `CutlingKeyView.textContent`, `displayText(pillSize:)`, `shownName` | The content is the keyboard's. The surface is new, so the tile is a new view in the new target. `CutlingKeyView` does not change. |
| Press | `KeyboardButtonStyle` | The same flat highlight on touch-down, `colors.press`, no scale, a light impact. No key sound: this is not a keyboard. |
| Inserted mark | `CutlingKeyView.markShown`, `AppliedCheckmark` (private to the keyboard's file today) | Same veil (`.ultraThinMaterial`), same label, same draw-on tick on iOS 26 and later. On a square the tick alone, 22 pt (`mark.iconOnly`), chosen by `ViewThatFits`. |
| Toast | `KeyboardView.toastOverlay` | Same capsule over row A, same in and out. |
| Fill-in rules | `FillSession`, `FillInBar.trims`, `FillInKeys.values`, `KeyboardViewController.render(_:values:)`, `advance`, `finish`, `fillPick` | One copy of each rule. The rules that live inside `KeyboardViewController` move to a file both targets compile; the keyboard's look and behaviour stay as they are, shown by before and after shots of the same seed (memory: keyboard-look-frozen). `FillSession.typed` and `anchor` are not used here. |
| Filled text | `cutling.filled(.now(values:clipboard:)).cutling.plainValue` | As `FillACutlingView.copy` builds it, so the Fill-ins switch (`FillIns.isOn`), dates and counters behave as everywhere else. |
| Green button | `Color.brandGreen`, `ProminentCapsuleButton` for the reasoning only | `.borderedProminent` on every iOS; no `.glassProminent` on Messages' panel. |
| Search rule | `MainContentView` line 172 | `name.localizedCaseInsensitiveContains(q) \|\| plainValue.localizedCaseInsensitiveContains(q)`, moved to one function both call. |
| Empty state | `ContentUnavailableView` | As `.claude/rules/app-code.md` asks. |

## What a tap does

| Tap | Result |
|---|---|
| A text tile with no blanks | `conversation.insertText(text)`. On success the tile shows Inserted for 1.2 s. |
| An image tile or square | `conversation.insertAttachment(url, withAlternateFilename:)` with the saved file's URL in the App Group's image folder and the cutling's name plus the file's extension. On success the tile shows the mark. |
| A tile with blanks | The fill-in page replaces the grid at once. |
| A tile while its mark shows | Nothing. One tap is one insert. |
| A tile whose picture file is missing | Nothing is inserted. A toast reads "Open Cutling to load this image" for 2 s, with a warning haptic. The tile is drawn at 0.4 opacity with the `photo` symbol. |
| A scope segment | The grid shows that scope from its top, at once. The choice is saved in the extension's own defaults. |
| Search | At compact height, `requestPresentationStyle(.expanded)`; when the panel has expanded, row A becomes the field with focus. |
| Close (search) | The text clears, row A returns, the panel stays expanded. |
| Create Cutling | Shows Text Cutling and Image Cutling; either opens the app into a new cutling of that kind. |

Completion handlers arrive on a background queue; everything after them runs on the main actor. On success: the mark, `FillInCounters.advance(after:)`, one more on `keyboardPasteCount` (the app's review prompt reads it), and, if the panel is expanded, `requestPresentationStyle(.compact)`. On an error from Messages: nothing is counted, and a toast reads "Couldn’t add this to your message" for 2 s with a warning haptic.

Text goes in plain. `insertText` takes a `String`, so a Formatted cutling goes in without its styles, as the keyboard types it. `{cursor}` is dropped, because Messages offers no way to place the cursor. Cutling adds no space before or after: it cannot read the field, and a guessed space at the start of a new message is worse than two cutlings that touch. A cutling that reads the clipboard reads `UIPasteboard.general.string` when it goes in; iOS may show its own paste notice.

When the panel becomes compact, a search ends and its text clears. When Messages hides the extension (`willResignActive`), a search ends; a fill-in stays in memory and shows again if the extension is still alive. When the extension becomes active it reloads the store the way the keyboard does each time it appears.

## Fill-ins, step by step

1. The person taps a tile with blanks. Dates and other stamps are filled now, as the keyboard's session does; the first blank waits.
2. A tap on a value key sets the blank and moves on. On the last blank it inserts the finished text and the grid returns with the tile's mark.
3. A tap on the field at compact height expands the panel; once expanded, the field takes focus and the keyboard comes up. The sentence shows what is typed, in green, as it is typed. Return moves on (`.submitLabel(.next)`, or `.done` on the last blank).
4. The green button does what Return does: it takes what is in the field, or the chosen value, or the blank's default, and moves on. It is `arrow.forward` until the last blank and `checkmark` on it. VoiceOver reads it as Next or Insert.
5. Cancel returns to the grid at once, at the height the fill-in started from. Nothing went into the field, so there is nothing to undo.
6. On insert: `FillInMemory.remember` for values the person typed or picked (never for a clock date or a shared value, as the keyboard), then the success steps above.

An empty blank takes its default, as in the app's form and on the keyboard. A typed value is cut at `FillInMemory.maxValueLength`.

## Search

Search covers every cutling, whatever scope was showing, and draws results as tiles with names (the All layout), because a search by name needs the names. Closing it returns to the scope that was showing. The field is the only place in browsing where the keyboard comes up, and it exists only at expanded height.

## States

| State | What shows |
|---|---|
| Before the store has been read | The empty panel: no tiles and no empty state. "No Cutlings Yet" is said only after a read that found none. |
| No cutlings | The empty state. |
| Text only, or images only | Row A is the search field; the grid is that kind. |
| Both kinds | Row A is the scope and Search. |
| The saved scope's kind has gone | All. |
| 5,500 cutlings | The grid reuses its cells; nothing else changes. |
| A 10,000-character text | Two lines on the tile; all of it goes in. |
| A picture file missing | Dimmed tile, placeholder, the toast on a tap. |
| Fill-ins switched off in Settings | A tile with braces goes in as written, as on the keyboard; no fill-in page. |
| A Code cutling | Monospaced on the tile, as the keyboard; goes in as written. |
| An expired cutling | Not shown. |
| Messages refuses an insert | The toast. The tile shows no mark. |
| Free copy with five cutlings | The same as any five: the extension only reads. |
| Dark, Increase Contrast, Reduce Transparency | Colours from `colors.dark`; with Increase Contrast each tile gains a 1 pt border in `colors.contrastStroke`; Reduce Transparency changes Messages' panel, not Cutling. |

## Motion

All of it is in `spec.json` under `motion`. Messages moves its own panel and sheet. Cutling lays itself out from the view's size and animates nothing while the size changes.

| What | How |
|---|---|
| Press | Highlight on at touch-down and off at release, with no fade. Light impact. |
| Inserted mark | In with `.smooth(duration: 0.3)`, held 1.2 s, out with `.smooth(duration: 0.3)`. The tick draws on from iOS 26 (`symbolEffect(.drawOn)`). Reduce Motion: opacity only. |
| Scope change | The grid reloads without item animation. The thumb's slide is the system's. |
| Grid to fill-in and back | At once, as the keyboard swaps. |
| Search opens and closes | Row A cross-fades in place, `.easeInOut(duration: 0.2)`. |
| Collapse after an insert | `requestPresentationStyle(.compact)`; Messages animates. |
| Toast | In with `.spring(duration: 0.35, bounce: 0.2)` from scale 0.85 and clear; held 2 s; out with `.easeOut(duration: 0.25)`. |

Nothing loops, so there is no seam to plot.

## Accessibility

- Every tile is one button. Its label is the cutling's name; its value is the start of its text, or "Image", with "GIF" for an animated one; "Pinned" is spoken where the pin shows.
- After an insert, VoiceOver announces "Inserted". A toast's words are announced when it shows.
- The sentence is one element and reads whole, values in place, as `FillInBar.spokenSentence`. Each new blank is announced with the existing "%@, %lld of %lld". The round buttons are labelled Search, Close, Cancel, Next and Insert.
- Type follows Dynamic Type. The point sizes above are the default size; they scale with `@ScaledMetric(relativeTo: .subheadline)`, and tile, field and key heights scale with them. From the first accessibility size, text tiles go one to a row with three lines of text, value keys two to a row, image squares three to a row.
- Text measures at least 4.88:1 and glyphs at least 3.12:1 on every ground in `colors.panelUnder`, light and dark (check.mjs, 108 pairs).
- Tap targets are 44 pt or more. The round buttons draw at 36 and take touches on 44.
- Right to left: the layout mirrors. Next is `arrow.forward`, which mirrors too.
- A hardware keyboard: Return moves a fill-in on, Escape closes search or cancels a fill-in.
- Reduce Motion: as the motion table says.

## Strings

Three are new. Each goes through the blind translation the other catalogues used, into all 76 languages. "GIF" is drawn as it is in every language. The extension's name under the + menu is "Cutling" (`CFBundleDisplayName`).

| Key in spec.json | English | Where | Already in the app |
|---|---|---|---|
| `scopeAll` | All | Scope | new |
| `scopeImages` | Images | Scope | yes |
| `scopeText` | Text | Scope | yes |
| `search` | Search cutlings | Search field | yes |
| `inserted` | Inserted | The mark, VoiceOver | yes |
| `emptyTitle` | No Cutlings Yet | Empty state | yes |
| `create` | Create Cutling | Empty state | new |
| `textCutling`, `imageCutling` | Text Cutling, Image Cutling | Empty state menu | yes |
| `image` | Image | Image tile in All, VoiceOver | yes |
| `imageNotHere` | Open Cutling to load this image | Toast | new |
| `insertFailed` | Couldn’t add this to your message | Toast | new |
| `searchButton`, `close`, `cancel`, `next`, `insert`, `pinned` | Search, Close, Cancel, Next, Insert, Pinned | VoiceOver labels | yes |
| `blankOf` | %@, %lld of %lld | VoiceOver, each new blank | yes |

Supplied by iOS and never added to the catalogue: Paste, "No Results for …" and its second line, and the keyboard's Return key.

## Text fields and the keyboard

Two fields exist, and both take focus only at expanded height. There is no Android build of this: Messages.framework is iOS and iPadOS only.

| Field | Where it sits with the keyboard up | What moves |
|---|---|---|
| Search | Row A, at the top of the expanded sheet, 8 pt under the top safe-area inset | Nothing moves. The grid's bottom inset grows by the keyboard's height, so the last row scrolls clear. Dragging the grid dismisses the keyboard (`keyboardDismissMode = .interactive` on the grid's collection view). |
| A blank's field | Under row A, at the top of the expanded sheet. On the measured sheet its bottom edge is at y 193 and the keyboard's top at y 516 | Nothing moves. The two rows of value keys end at y 297, also above the keyboard. |

On iPad with a hardware keyboard no on-screen keyboard appears and the page is the same.

## The target

From research-sdk.md and research-apps.md; lines marked there as unsure stay unsure until IM1 or the Xcode template confirms them.

- A new extension target in the Cutling app, extension point `com.apple.message-payload-provider`, principal class a subclass of `MSMessagesAppViewController` that hosts the SwiftUI page in a `UIHostingController`, as the keyboard hosts its view.
- `MSSupportedPresentationContexts`: `MSMessagesAppPresentationContextMessages` only. Declaring both contexts moves the app out of the + menu's list.
- The App Group `group.com.matsuokengo.Cutling`, for the store, the images, fill-in memory and counters.
- An iMessage App Icon set; archive validation fails without one (card IM7).
- Deployment target as the app's, iOS 17.0. The insertion API is unchanged since iOS 11, so one code path serves every version.
- No iCloud sync in the extension, as in the other extensions (`#if MAIN_APP`).

## Plan cards

Each card that changes a screen names its mock. Its proof is the builder's iPhone and iPad screenshots compared with that mock, light and dark, and a table of the mock's values (size, type, spacing, radius, colour, surface, from `spec.json`) against the values measured on the built page. A difference over 1 pt or 2% is a defect to fix before the card is done. iPad has no drawn mock; its shots are held to the same table and to the column rule.

Contexts and Neighbours follow `~/claude-house-rules/docs/design-questions.md`, sections 1, 2 and 6.

### IM1. Walk Messages on iOS 27.2 and 17.2

A bare extension with a clear, empty view, installed on both simulators through the device queue. No Cutling screen changes. Its result is `docs/plans/imessage/walk.md` and, where a number differs, a corrected `messages` block in `spec.json` with the pictures rebuilt.

Contexts: device, iPhone and iPad each walked; system, iOS 27.2 and 17.2 each walked; appearance, light and dark each sampled; entry, the + menu and its More page, each written down; plan, role, language, settings, data: n/a, an empty view reads nothing.
Neighbours: n/a: the walk writes no record. Its one output file is checked by the criteria below.

Acceptance:
- `walk.md` gives, for each system, presentation style and device, the extension view's frame in screen points and its four safe-area insets.
- It gives the RGB of the ground behind the clear view in light and dark, sampled from a screenshot, per system.
- It says whether Messages draws a title row or a close button over a third-party app when expanded, with a screenshot of each system.
- It records the field's text after `insertText("a")` followed by `insertText("b")`.
- It records whether `insertAttachment` accepts a URL in the App Group's image folder, and whether a second call adds a picture or replaces the first.
- A GIF inserted and sent is shown still moving in the conversation, by screen recording.
- It records what `extensionContext.open` returns for `cutling://addText`.
- It records what Messages does when a text field takes focus at compact height.
- It records the extension's peak memory with the memory seed (500 pictures, 5,000 texts) scrolled end to end, and the limit if the process is killed.
- If a sampled ground is outside `colors.panelUnder`, `spec.json` gains the ground or the decision "paint `systemBackground` on that system", and `bun check.mjs` passes.
- If a frame or inset differs from `messages`, `spec.json` is corrected and `bun build.mjs` has been run.

### IM2. The grid

The target, the store, row A with the scope, text tiles, image tiles, image squares, the remembered scope, the empty state, the one-kind row.

Mock: `01 Opened from the + menu.png` (tiles 2 and 3), `03 A text cutling.png` (tile 3), `06 Expanded and search.png` (tile 1), `07 Nothing saved yet, and the edges.png` (tiles 1 and 2), `08 Dark.png` (tile 1). Proof: iPhone and iPad screenshots against these, and the values table.

Contexts: plan, a free copy and an unlocked one show the same grid; who acts, n/a, one person and no roles; where, tile text and names draw in any of the 76 languages and mirror right to left; settings, Fill-ins off shows braces as the keyboard does; device, iPhone portrait and landscape and iPad follow the column rule, light and dark; data, none, one, one kind only, 5,500, a 10,000-character text and a 4032 by 3024 picture each have a criterion; client, n/a, the extension ships inside the app and reads with the app's own code; entry, opening from the + menu and becoming active again after Messages hid it both reload the store.
Neighbours: the scope choice is the only write, in the extension's own defaults, owned by this device, and a scope whose kind is gone reads as All; the store's own load may save exactly as in the keyboard and the extension adds no write to the lists; thumbnails are read through `loadThumbnail`, which writes a missing one as it does for the keyboard; absent and failing differ, a read that fails shows no empty state; replay, lock order, holds: n/a, nothing is created.

Acceptance:
- With the Every-app seed, All shows the cutlings in `Cutling.pinnedOrdered` order, the same order as the keyboard on the same seed.
- A text tile's frame is 64 pt tall with a 16 pt continuous corner; the name is 14 pt semibold and the text 12 pt in two lines at the default text size.
- An image tile in All shows a 44 pt thumbnail, the name, and "Image" or "GIF".
- Images shows only pictures, as squares, four across on a 393 pt wide iPhone; Text shows only text.
- The scope shows only when the store holds at least one picture and one text. With one kind, row A is the search field.
- With no cutlings the panel shows "No Cutlings Yet" and "Create Cutling", and no row A. Its Text Cutling and Image Cutling open the app into a new cutling of that kind.
- While the store has not been read, neither tiles nor the empty state show.
- The scope chosen is the scope showing the next time Cutling opens in Messages.
- An expired cutling does not show.
- The extension's view has no background colour of its own on a system whose ground IM1 found inside `colors.panelUnder`.
- Peak memory with the memory seed scrolled end to end stays under the limit IM1 recorded.
- `CutlingKeyView` and `KeyboardView` are unchanged: the keyboard's before and after shots of the same seed are identical.

### IM3. A tap stages a cutling

`insertText`, `insertAttachment`, the mark, the collapse, the two toasts, the counters.

Mock: `02 A picture in one tap.png`, `03 A text cutling.png` (tiles 1 and 2), `07 Nothing saved yet, and the edges.png` (tiles 3 and 4), `08 Dark.png` (tile 2). Proof: iPhone and iPad screenshots against these, the values table, and a screen recording of a GIF sent and moving.

Contexts: plan, n/a, inserting is not limited; where, the text goes in as saved in any language; settings, with Fill-ins off a cutling with braces goes in as written; device, iPhone and iPad; data, a picture whose file is missing, a GIF, a Formatted cutling, a Code cutling and a cutling that reads the clipboard each have a criterion; client, n/a; entry, compact and expanded both stage, and expanded collapses afterwards.
Neighbours: every exit, a staged picture or text is removed with Messages' own control, and Cutling holds nothing to give back; replay, a second tap while the mark shows does nothing; partial failure, counters and the mark are written only in a successful completion; ownership, `keyboardPasteCount` and `FillInCounters` are shared with the keyboard and the app and are incremented the same way; a refusal says what happened in words and leaves the tile as it was; lock order, holds, old client: n/a.

Acceptance:
- A tap on a text tile puts exactly the cutling's plain text in the field; nothing is sent.
- A tap on a picture puts the saved file in the field. For a GIF, the sent bubble is animated.
- Cutling calls no `send…` method anywhere in the target.
- On success the tile shows the mark for 1.2 s; on a square the mark is the tick alone.
- A tap on a tile whose mark shows inserts nothing.
- Inserting at expanded height returns the panel to compact once Messages reports success.
- A picture with no file shows dimmed with the placeholder; a tap shows "Open Cutling to load this image" for 2 s and inserts nothing.
- When Messages returns an error, "Couldn’t add this to your message" shows for 2 s and no mark shows.
- After a success `keyboardPasteCount` is one higher and the cutling's counters have advanced; after a failure neither changed.
- A Formatted cutling goes in as its plain text; a `{cursor}` marker does not appear in the field.

### IM4. Search

Mock: `06 Expanded and search.png` (tiles 2 and 3), `07 Nothing saved yet, and the edges.png` (tile 2), `08 Dark.png` (tile 4). Proof: iPhone and iPad screenshots against these with the keyboard up, and the values table.

Keyboard: the field is row A at the top of the expanded sheet. With the keyboard up nothing moves; the grid's bottom inset grows by the keyboard's height. Android: n/a, there is no Android build.

Contexts: where, matching is case-insensitive in the person's language, as the app's; device, iPhone, and iPad with and without a hardware keyboard; data, no match, one match, and a query that matches a name only or a text only each have a criterion; entry, Search from compact and from expanded, and the one-kind row's field; plan, settings, client: n/a.
Neighbours: n/a: search writes nothing. Its exits are in the criteria: Close, a collapse to compact, and Messages hiding the extension each end it.

Acceptance:
- Search at compact height expands the panel, and the field has focus once it is expanded.
- Results are the cutlings whose name or plain text contains the query, by the same function the app's grid calls.
- Results cover pictures and text whatever scope was showing, and draw as tiles with names.
- No match shows the system's No Results view.
- Close clears the query and shows the scope that was showing before.
- When the panel becomes compact the query clears and row A returns.
- With the keyboard up, the last result can be scrolled clear of it.
- A tap on a result stages it and returns the panel to compact, as IM3.

### IM5. Fill-ins

Mock: `04 A fill-in asks for its blank.png`, `05 Typing a blank, and two blanks.png`, `08 Dark.png` (tile 3). Proof: iPhone and iPad screenshots against these, one with the keyboard up, and the values table.

Keyboard: the field sits under row A at the top of the expanded sheet. With the keyboard up nothing moves, and both rows of value keys stay above it. The field never has focus at compact height. Android: n/a.

Contexts: where, dates fill in the person's locale and calendar through the shared stamp code, and the sentence trims by whole words in any language; settings, Fill-ins off shows no fill-in page, and Suggest Dates off shows no clock dates; device, iPhone compact and expanded, iPad, a hardware keyboard; data, one blank, several blanks, a choice, a date blank, a blank with no values used before, a sentence too long for the row, and an empty blank each have a criterion; entry, a fill-in started at compact and one started at expanded each return to that height on Cancel; plan, client: n/a.
Neighbours: every exit, Cancel inserts nothing and leaves nothing behind; `FillInMemory` is written once, on insert, with typed and picked values and never with a clock date or a shared value, as the keyboard writes it; ownership, the memory is shared with the keyboard, the app and the Mac picker and keeps its five values per blank; replay, a second press of Insert while the insert is in flight does nothing; partial failure, if Messages refuses, memory and counters are not written and the fill-in page stays with its values; one copy of each rule, proven by the keyboard's before and after shots; old client, a `FillSession` saved by the keyboard is not read here.

Acceptance:
- A tap on a tile with blanks shows the fill-in page with no animation, and nothing in the field.
- The sentence shows dates already filled and the waiting blank in green; a sentence too long for the row loses whole words from its ends, each cut marked with an ellipsis, and the waiting blank shows whole.
- A tap on a value key on the last blank puts the finished text in the field, returns to the grid and shows the tile's mark.
- A tap on the field at compact height expands the panel; the field has focus only once it is expanded.
- Typing shows in the sentence as it is typed. Return on the last blank inserts; before it, Return shows the next blank.
- The green button is `arrow.forward` before the last blank and `checkmark` on it, and does what Return does.
- A choice shows its options with the first ticked; the green button alone takes it.
- An empty blank goes in as its default.
- Cancel shows the grid at the height the fill-in started from; the field is unchanged.
- After an insert, a typed value is the first value offered for that blank next time, on the keyboard as well.
- Paste shows only when the clipboard holds text, and using it shows no paste prompt.
- The keyboard's fill-in screen is unchanged: before and after shots of the same seed are identical.

### IM6. Text size, VoiceOver, right to left

Mock: all eight pictures at the default size; the rules in Accessibility for the rest. Proof: iPhone and iPad screenshots at the default size, at the largest standard size and at the first accessibility size, light and dark, each against the values table scaled by the text size; a VoiceOver recording of one insert and one fill-in.

Contexts: device and settings, each text size, Increase Contrast, Reduce Motion, Reduce Transparency, right to left, a hardware keyboard, each with a criterion; where, an Arabic and a German run check truncation and mirroring; plan, data, client, entry: n/a, covered by IM2 to IM5.
Neighbours: n/a: nothing is written.

Acceptance:
- At every text size no text is clipped by its tile, field or key.
- From the first accessibility size, text tiles are one to a row, value keys two to a row, image squares three to a row.
- VoiceOver reads a tile as its name, then its text or "Image". It announces "Inserted" after an insert and each toast as it shows.
- VoiceOver announces each new blank as its label and its place.
- With Increase Contrast every tile has a visible border.
- With Reduce Motion the mark and the toast change by opacity only.
- In a right-to-left language the layout mirrors and Next points the other way.
- Every control answers a touch on at least 44 by 44 pt.
- Apple's Accessibility Inspector audit of each page reports no contrast or hit-region issue in Cutling's view.

### IM7. Icon, name and the three strings

Mock: `01 Opened from the + menu.png` (tile 1). Proof: a screenshot of the + menu on iOS 27.2 and 17.2 against it.

The icon is the app icon's artwork on its green, centred in the iMessage icon sizes. The exact pixel sizes are re-read from Apple's page first: the table in research-apps.md lost its row labels. It is a recrop of the existing icon; any new drawing goes through the brand skill.

Contexts: where, each of the 76 languages has the three new strings, written from the screen in that language; device, the icon is checked in the + menu, in Settings and in the store listing sizes; plan, who acts, data, client: n/a.
Neighbours: the catalogue is the only thing written; a language counts as done only when it holds all three keys; the existing strings are reused by key, never copied.

Acceptance:
- The archive validates with the iMessage icon set.
- The + menu shows Cutling's icon and the name "Cutling" on both systems.
- All 76 catalogues hold "All", "Open Cutling to load this image" and "Couldn’t add this to your message", each checked back by a second reader.
- No other new string is in the target; every other word is an existing key.

### IM8. The floor

Contexts: system, the lowest runtime installed (17.2 today; memory ios-min-walk-runtime) and 27.2 each walked; plan, who acts, where, settings, data, client, entry: n/a, the walk repeats IM2 to IM5 on another system and adds no context of its own.
Neighbours: n/a: the walk writes what IM3 and IM5 already write, by the same code, and nothing else.

Acceptance:
- `scripts/walk-oldest-ios.sh` passes with a step that opens Cutling in Messages, stages one text and one picture and completes one fill-in on the lowest runtime.
- On that runtime the page shows no glass of Cutling's own and matches the values table.
- If the 17.0 runtime is not back, the deployment target and this page say 17.2.

## The check script's output

`bun docs/plans/imessage/mocks/check.mjs`, 2026-11-29:

```
strings: 17 drawn from the catalogue, 14 already in the app's en.lproj, 3 new
  new scopeAll: "All"
  new imageNotHere: "Open Cutling to load this image"
  new insertFailed: "Couldn’t add this to your message"
  in spec.json for VoiceOver, not drawn: searchButton, close, cancel, next, insert, blankOf, pinned
contrast: 108 pairs; lowest text 4.88:1 (floor 4.5:1), lowest glyph 3.12:1 (floor 3:1)
tap targets: a tile 64, a value key 44, the fill-in field 52, a round button's hit area 44, an image square (narrowest) 80; the scope is the system's segmented control
drawing: 111 variables read, 117 defined (7 for the builder only: --layout-bottomInset, --tile-minW, --image-minW, --scope-h, --circle-hit, --fill-valueMax, --c-contrastStroke); 44 stylesheet literals, all of 0, 1, 2, 50%, 100%, 1fr; 50 files on disk; 17 motion values
pictures: 8 flows, 26 phone states, plus the README sheet
OK: every size, colour, timing and word Cutling's own surface draws is in spec.json
```

With a planted `17px`, `#123456`, an unknown variable, the number 37 and the words "Hello There" in the drawing, the same script printed five MISSING lines and failed.
