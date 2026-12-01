# Mac picker: cards for direction A

These stand once the owner picks A; until then nothing is built. Sizes, colours, strings, keys and menu items come
from `mocks/spec.json` (checked by `mocks/check.mjs`); frames are in `~/Downloads/Claude/cutling-mac-picker/`.
Contexts and Neighbours follow `~/claude-house-rules/docs/design-questions.md` sections 1, 2, 4 and 6. The feature
numbers (F1 to F60) are the rows of the inventory in [README.md](README.md).

The picker is a Mac panel used with a hardware keyboard, so every card's on-screen keyboard line reads the same:
**iPhone and Android: n/a, the picker has no iPhone or Android surface.** Each text field still says what the
keyboard does to it on the Mac.

Order: MP-3 first (it proves the one unknown, arrow keys in a focused field), then MP-1, MP-2, MP-4, MP-5, MP-6,
MP-7, MP-8. One tester writes the failing tests from the acceptance criteria before a builder starts each card.

## MP-1 · The panel: glass, top bar, scope bar, no footer

**Mock:** `A-01-saved.png`, `A-00-in-place-shortcut.png`, `A-00-in-place-menu-bar.png`, `A-12-more-menu.png`,
`A-13-new-menu.png`, `A-30-dark-pinned.png`. **Proof:** the builder's captures of both surfaces (menu bar popover
and shortcut panel), light and dark, set beside those frames, and the table below filled with measured values.

| Part | Mock value (`spec.json` tokens) | Built (measured) |
|---|---|---|
| Panel | 400 by 560 pt, radius 24, padding 10 (`panel`) | |
| Surface | system glass on macOS 26 and later; popover material below; drawn here as `colors.*.glass` over a 56 pt blur | |
| Search field | height 36, capsule, 15 pt text, 14 pt glyph, 12 pt inset (`search`) | |
| New and More | 36 pt circles, 15 pt glyph, 6 pt apart (`circle`) | |
| Scope bar | 8 pt under the field, height 28, capsule, 12.5 pt labels, thumb inset 2, 6 pt above the list (`scope`) | |
| Saved's count | after the label, 5 pt gap, secondary colour | |
| List | 8 pt side inset, to the bottom edge (`list`) | |
| Text colours | `label`, `secondary`, `tertiary`, `accentText` per appearance (`colors`) | |

**Change.** F1, F3, F8, F10, F12, F14, F48 to F54. The footer is removed. + keeps its menu; the gear, trash,
question mark, DEBUG label and power become the More menu (`menus.more`, `menus.plus`). Both hosts stop painting an
opaque background.

**Contexts:** both surfaces: popover under the icon, panel beside the pointer · the icon hidden in Settings (the
shortcut still opens the panel) · light and dark · Reduce Transparency (an opaque surface, same layout) · Increase
Contrast (accent `#007350` from the asset, borders shown) · macOS below 26 (material in place of glass, behind
`#available`) · 0, 1, 8, 40 and 5,500 saved cutlings · right-to-left languages (field, buttons and scope bar
mirror) · the longest translations of Saved and History (the two segments share the width equally and truncate in
the middle before they overlap) · a small screen: the panel is clamped inside the visible frame, as today · a
debug build shows DEBUG as the first, greyed line of More · snapshot mode.

**Neighbours:** every command of today's footer has a new home and none has two: the list is closed by F48 to F54
· Clear History in More is greyed when history is empty · Quit keeps ⌘Q · opening Settings, Recently Deleted or a
New window still goes through `AppActivationManager.showWindow`, so the picker hides and the window comes forward ·
the free limit still opens the unlock window before a New window · after a save, the surface that opened the window
comes back.

**Text field drawn:** the search field. On the Mac it keeps focus from open to close; typing filters at once; the
field never moves. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. Both surfaces show the same view at 400 by 560 pt and neither resizes while rows, searches or scopes change.
2. No footer exists. More lists, in order: Recently Deleted, Clear History, a separator, Settings…, Help, a
   separator, Quit Cutling; + lists New Text Cutling, New Image Cutling.
3. Each of those items does what today's footer control does (F48 to F53), from both surfaces.
4. ⌘N, ⇧⌘N, ⌘, and ⌘Q work while the picker is open, from both surfaces.
5. Saved shows its count as today (`filteredSaved.count`).
6. With Reduce Transparency on, every text on the panel measures at least 4.5:1 against what is behind it.
7. On macOS below 26 the panel draws with a material and no glass call is reached.
8. Every value in the table measures within 1 pt of the mock on both surfaces.

## MP-2 · Rows, groups and history

**Mock:** `A-01-saved.png`, `A-02-pinned.png`, `A-03-history.png`, `A-04-search.png`, `A-05-search-none.png`,
`A-20-clear-history.png`, `A-21-many.png`, `A-31-dark-history.png`, `A-35-dark-search.png`. **Proof:** captures of
the same seeds (`-SNAPSHOT_PINNED 3`, `-SNAPSHOT_PICKER_TAB history`, `-SNAPSHOT_QUERY alex`) beside the frames, and
the table filled.

| Part | Mock value | Built (measured) |
|---|---|---|
| Row | height 48, radius 12, 8 pt inner inset, 10 pt between tile and text (`row`) | |
| Tile | 30 pt, radius 8, the cutling's colour, symbol 15 pt white (dark on yellow, mint, cyan: `colors.darkGlyphOn`) | |
| Name | 13 pt medium, 16 pt line | |
| Second line | 11.5 pt, 14 pt line, secondary | |
| Group header | height 26, 11 pt semibold secondary, count tertiary, 10 pt inset (`header`) | |
| Hover | `colors.*.hover` fill; two 26 pt circles, 12 pt glyph, 4 pt apart (`hoverCircle`) | |
| History tile | `colors.*.historyTile`, glyph secondary | |
| Clear History, armed | white on `danger`, capsule | |

**Change.** F15 to F17, F20, F23, F27 to F29, F33, F35, F36, F11, F13. Pictures fill the tile. Line breaks in a
value draw as spaces. History rows gain a second line (kind and time) and day headers. Hover shows Preview (when
F21's rule says so) and …, or + (Save as Cutling) and … on history. Clear History moves to the first day header.

**Contexts:** nothing pinned: no headers · 1, 3, 30 and all pinned · 0, 1, 50 history items; history off; history
on and empty · a history item from before this build (its `createdDate` is still its copy time) · text of one
character, of 10,000, with only line breaks, in a right-to-left script, with emoji · a code cutling (second line
in the code face) · a cutling whose text is all fill-ins (pills only) · a picture whose file is missing (the photo
symbol on a tile, as today) · names as long as 60 characters (truncate at the tail; the hover buttons and the
Copy label never shrink) · searching: sections Saved and History, the scope in use first, a pin after the name of
a pinned cutling · no results · the clock passing midnight while the picker is open (headers follow on the next
open, not under the reader) · a 12 or 24 hour clock and any calendar, through the system's formatter · dark.

**Neighbours:** Pin and Unpin move the row between groups; the last unpin removes both headers · Delete goes to
Recently Deleted and arms its tip; the selection moves to the next row · Remove from History and Save as Cutling
take the row out of History; a day header with no rows left goes with it · Save as Cutling at the free limit
opens the unlock window and leaves the row where it is until unlocked · Clear History armed is disarmed by any
other click, by Esc, by changing scope and by closing the picker; armed never survives a close · clearing removes
the history pictures' files, as `clearHistory` does · the kind of a history item is worked out once and cached by
id; two items with the same text show the same kind · a copy caught while the picker is open appears at the top
without moving the selection off its item.

**Text field drawn:** none new. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. With nothing pinned, the saved list has no header; with pins it has Pinned n and Cutlings n in that order, by
   `Cutling.pinnedFirst`.
2. A cutling whose text is "a\nb" shows "a b" on its second line.
3. Each history row's second line is its kind, a middle dot and its copy time in the system's short style; kinds
   are URL, Email, Phone Number, Code, Image, and Text for everything else.
4. History is headed by day; today's header carries Clear History when history is not empty.
5. One click on Clear History changes it to "Clear History?" and clears nothing; a second click clears; Esc or a
   click elsewhere disarms it.
6. Hovering a saved row shows … always and the eye exactly when `previewQualifies` is true; hovering a history row
   shows + and …. … opens the same menu as a right-click.
7. Searching "alex" on the snapshot seed lists Saved 2 then History 1 from Saved, and History 1 then Saved 2 from
   History.
8. No per-row work (detection, sorting, formatters) runs inside a row's `body` for a list of 5,500.
9. Every value in the table measures within 1 pt of the mock.

## MP-3 · The keyboard

**Mock:** `A-02-pinned.png` (the selected row and its label), `A-10-row-menu.png`, `A-11-history-menu.png`, the
key table on the contact sheet. **Proof:** a recorded walk of the list with the keyboard alone on both surfaces,
and a capture of the selected row beside the frame.

| Part | Mock value | Built (measured) |
|---|---|---|
| Selected row | `accent` fill, radius 12; name `onAccent`, second line `onAccentSecondary` | |
| Its label | "Copy" or "Paste", 11.5 pt medium, then a Return key cap 18 pt, radius 5 (`trailing`) | |

**Change.** F18, F19, F23, F33, F45 and new item 1. A row is always selected when the list is not empty; ↑ ↓ move
it; Return acts on it. The keys are `keys.list` in `spec.json`; the menus show them (`menus.row`,
`menus.historyRow`).

**Contexts:** both surfaces · the search field focused (always) · an empty list (no selection, Return does
nothing) · the list longer than the panel (the selection scrolls into view) · the selection at the first and last
row (↑ and ↓ stop; they do not wrap) · a search that removes the selected row (the first result is selected) ·
changing scope (the first row is selected) · the tour showing (keys still work; a tip does not take Return) · a
menu open (the menu takes the keys) · VoiceOver and Full Keyboard Access (rows stay buttons; the menu's items are
also offered as the row's actions) · an input method composing text (Return and arrows belong to it until it
commits) · Paste Directly off, on with access, on without access · right-to-left (the Return glyph mirrors).

**Neighbours:** the label says Paste only when `handleDidPick` will paste: the shortcut's panel, Paste Directly
on, Accessibility granted; otherwise Copy · ⌥Return is today's ⌥-click (`copy(_:plainOnly:)`) · Return on a
cutling with blanks opens the fill-in (MP-4) · ⌘⌫ on a saved row is Delete, on a history row Remove from History ·
⌘S and ⇧⌘P, ⌘E, ⌘D apply only where today's menu offers the item; elsewhere the key does nothing · Esc with text
clears it and keeps the picker open; Esc with none closes · the mouse and the keyboard each have their own
highlight; a click acts on the clicked row and does not move the selection first.

**Text field drawn:** the search field. Typing goes to it at all times; ↑ ↓ and Return leave the text and the
caret where they are. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. On open, with at least one row, the first row is selected, on both surfaces.
2. ↓ then Return copies the second row; with Paste Directly on and access granted, from the shortcut's panel, it
   is pasted into the app that was in front.
3. The label reads Paste exactly in that case and Copy in every other.
4. ⌥Return copies a formatted cutling as plain text.
5. ⌥⌘1 and ⌥⌘2 change scope, and ⌘1 to ⌘9 paste the first nine rows; ⌘Y opens and closes the preview of the selected row when it qualifies.
6. ⇧⌘P pins and unpins the selected saved row; ⌘E opens its editor; ⌘D duplicates it; ⌘⌫ deletes it; ⌘S saves
   the selected history row; none of them acts on a row of the other kind.
7. Esc clears a search first and closes second.
8. While a Japanese or Chinese input method is composing in the field, Return commits the text and copies
   nothing.
9. The whole of MP-3 works with the pointer never moved.

## MP-4 · Fill-in, typed where the search was

**Mock:** `A-06-fill-in-1.png`, `A-07-fill-in-2.png`, `A-32-dark-fill-in.png`; today's is
`today-fill-in.png`. **Proof:** captures from `-SNAPSHOT_SCREEN fillin -FILLIN_TEST` beside the frames, and the
table filled.

| Part | Mock value | Built (measured) |
|---|---|---|
| Back | 36 pt circle, `chevron.left` | |
| Field | the search capsule; the blank's name as a pill (12.5 pt semibold, `accentText` on `pill`, radius 6); "1 of 2" at the end, 11.5 pt secondary | |
| Cutling's name | 28 pt row, 20 pt tile, 12.5 pt semibold (`fill.title*`) | |
| Text | card radius 14, padding 14, 14 pt text on a 22 pt line (`fill.card*`) | |
| Blank in the text | being typed: `pill` fill, 1.5 pt `accent` ring; filled: `pill` fill; waiting: `pillIdle`, secondary text | |
| Choice row | height 34, radius 9, 13 pt (`choice`) | |
| Button | height 30, capsule, 13 pt semibold, `onAccent` on `accent`, Return key cap | |

**Change.** F37 to F43. `FillInForm`'s macOS branch (its only caller is this picker) is replaced by this view; its
rules stay.

**Contexts:** 1 blank, 2, and 12 (the text scrolls to the blank being typed) · a text of 10,000 characters · a
blank used twice in one text (one field, both places fill) · a choice with 2 and with 9 options · a blank with no
saved values (the list is empty, nothing is drawn) · saved values of 200 characters (one line, truncated) · a
formatted cutling (the text shows its formatting) · a cutling that also holds dates, a counter, `{clipboard}` and
`{cursor}` (shown as their values now; the cursor shows nothing) · opened with ⌥ (the result is plain) · both
surfaces: the button reads Copy from the menu bar and Paste where MP-3's rule says Paste · dark · right-to-left ·
`-FILLIN_OFF` (no form; the braces are copied as written).

**Neighbours:** Return takes the blank and moves on; on the last it finishes · ⇥ and ⇧⇥ move without finishing ·
⌘Return finishes from any blank, empty blanks taking their default · a choice opens on its first option · ↑ ↓
walk the options and saved values and write the one under them into the field · typing after choosing replaces
the choice · Esc or Back returns to the list with the same scope, search and selection, and remembers nothing ·
finishing remembers the values (`FillInMemory.remember`), steps the counters once and leaves no half-filled
state · the picker closing mid-form (a click outside) drops the form; the next open shows the list · the
identifiers `fillInField`, `fillInPreview`, `fillInDone` stay on the field, the text and the button.

**Text field drawn:** the blank's field, in the search field's place. It has focus for the whole form; the text
card and the list under it never move it. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. Return on "Reply" from `-FILLIN_TEST` shows the field with a "Name" pill and "1 of 2", and no search field.
2. Typing "Sarah" shows "Sarah" in the text where Name stands.
3. Return moves to Plan with "Basic" already in the field; Return again copies "Hi Sarah, your Basic order ships
   <today>. Thanks!".
4. With Paste Directly on and access granted, from the shortcut's panel, the same text is pasted and the cursor
   lands where `{cursor}` stands.
5. ↓ on Name writes the newest saved value into the field.
6. ⌘Return on the first blank with nothing typed copies the text with every default.
7. Esc returns to the list with the row still selected and saves no value.
8. Every value in the table measures within 1 pt of the mock.

## MP-5 · Preview beside the row

**Mock:** `A-08-image.png`, `A-09-text-preview.png`, `A-33-dark-image.png`. **Proof:** captures with
`-SNAPSHOT_PREVIEW` beside the frames, and the table filled.

| Part | Mock value | Built (measured) |
|---|---|---|
| Popover | 300 pt wide, radius 18, padding 12, 8 pt between parts, 14 pt from the panel (`peek`) | |
| Name | 13 pt semibold | |
| Text | 12.5 pt on an 18 pt line, selectable | |
| Picture | fitted, radius 10 | |
| Facts | 11 pt: size or length, then the date in tertiary | |
| Save as File… | 26 pt capsule, 12 pt label | |

**Change.** F21, F22. The two popovers keep their content; the eye, ⌘Y and the menu's Preview all open the same
one.

**Contexts:** a picture wider than tall and taller than wide, 4K and tiny · a missing file (a spinner never
ends: draw the photo symbol and no facts) · text of 46 characters, of 10,000 (scrolls inside 280 pt, as today),
code · the panel at the screen's right edge (the popover opens on the other side) · both surfaces · the tour
showing (no preview, as today) · dark.

**Neighbours:** moving the selection moves the preview to the new row when it qualifies and closes it when it
does not · Save as File… closes the picker and follows the Image Saving setting (ask, or the chosen folder), as
`ImageSaveService.save` does · copying closes the preview with the picker · one popover at a time: a tip, a menu
and the preview never show together.

**Text field drawn:** none. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. ⌘Y on a selected picture shows it with its pixel size and date and Save as File…; ⌘Y again closes it.
2. The eye shows on hover exactly when `previewQualifies` is true, and opens the same popover.
3. With the panel against the right edge of the screen, the popover is fully on screen.
4. While a tour tip shows, no preview opens.
5. Every value in the table measures within 1 pt of the mock.

## MP-6 · Access bar, Copied, empty states

**Mock:** `A-17-permission.png`, `A-34-dark-permission.png`, `A-19-copied.png`, `A-14-empty-saved.png`,
`A-15-empty-history.png`, `A-16-history-off.png`, `A-36-dark-empty.png`. **Proof:** captures with
`-SNAPSHOT_ACCESS_BAR` and `-SNAPSHOT_EMPTY` beside the frames, and the table filled.

| Part | Mock value | Built (measured) |
|---|---|---|
| Bar | 10 pt from the left, right and bottom, height 52, radius 16, `bar` fill (`bar`) | |
| Its symbol | 26 pt circle, system blue, the Accessibility figure in white | |
| Its text | 12 pt medium, wraps to two lines | |
| Grant… | 26 pt capsule, `onAccent` on `accent` | |
| List under it | fades out over the 70 pt above the bar | |
| Copied | a check and "Copied" in the label's place | |
| Empty | symbol 40 pt tertiary, title 15 pt semibold, button 30 pt capsule (`empty`) | |

**Change.** F46, F47, F36 and new items 3 and 4's neighbour. The notice keeps its words, its rule and its 1.5 s
check. Empty states stay `ContentUnavailableView`, with a button where there is a next step.

**Contexts:** the bar only in the shortcut's panel, Paste Directly on, access missing, not a promo take · access
granted while the picker is open (the bar goes within 1.5 s and no row moves) · the longest translation of the
notice (two lines; the bar grows upward, the button keeps its size) · a list shorter than the panel (the bar
covers nothing) · a list whose last row is under the bar (the list's bottom inset grows by the bar's height, so
the last row scrolls clear of it) · Copied from the menu bar only; from the shortcut's panel the picker has
already closed · empty Saved, empty History, History off, each light and dark.

**Neighbours:** Grant… asks the system and opens the Accessibility pane, as today · while the bar shows, Return
says Copy (MP-3) · Copied holds 0.6 s, then the popover closes; a second pick inside that time is ignored · the
empty Saved button opens New Text Cutling through the same door as the + menu (free limit included) · the History
off button opens Settings.

**Text field drawn:** none new. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. The bar shows exactly when today's banner shows, with the same string and button.
2. Granting access removes the bar within 2 s and the first row's position does not change.
3. With 40 cutlings, the last one can be scrolled fully above the bar.
4. A click on a row in the menu bar popover shows Copied on that row, then closes the popover within 1 s.
5. Empty Saved offers New Text Cutling; History off offers Settings…; empty History offers nothing.
6. Every value in the table measures within 1 pt of the mock.

## MP-7 · The tour on the new controls

**Mock:** `A-18-tour.png`. **Proof:** a capture of each of the six tips after Reset Tips, on the popover.

**Change.** F55. The tips, their texts and their order do not change. Anchors: `SavedTabTip` on the Saved segment,
`HistoryTabTip` on History, `ClearHistoryTip` on Clear History in the day header, `AddButtonTip` on +,
`SettingsButtonTip` and `RecentlyDeletedButtonTip` on More.

**Contexts:** first run from the popover; first run with the icon hidden (the tour runs in the panel, as today) ·
History empty (the Clear History tip is skipped by its rule) · snapshot mode (no tips) · after Reset Tips.

**Neighbours:** the History tip still switches the scope to History · Settings and Recently Deleted now share an
anchor: the Recently Deleted tip waits until the ordered tour has no current tip · while any tip shows, no
preview opens and the hover buttons do nothing (F22) · the Saved tip's words ("Your pinned snippets live here")
predate pinning; they are left as they are and flagged to the owner.

**Text field drawn:** none. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. After Reset Tips, the five ordered tips appear one at a time on the anchors above, in today's order.
2. The Recently Deleted tip appears on More after the first delete, and never while an ordered tip shows.
3. With history empty the tour goes from History straight to +.

## MP-8 · Capture switches, store shots, strings

**Mock:** none (no screen changes). **Proof:** the output of `scripts/mac-captures.sh` on one language, and
`check_mac_ui_strings.py` passing.

**Change.** F57 to F60. New debug switches: `-SNAPSHOT_QUERY <text>`, `-SNAPSHOT_SELECT <n>`,
`-SNAPSHOT_PREVIEW`, `-SNAPSHOT_ACCESS_BAR`, `-SNAPSHOT_EMPTY`. One new string, "Settings…", in all 76
`Localizable.strings`, written from `docs/mac-strings-brief.md`. The two Mac store captures are reshot in every
store language.

**Contexts:** every existing switch still gives its screen · promo takes: `requestedTab`, `hoveredRow`,
`pressedRow` still drive the scope, the hover fill and the 55% press · the window finder in
`scripts/mac-captures.sh` (taller than wide) still finds the picker.

**Neighbours:** strings no longer drawn ("Search cutlings" stays; the footer tooltips "New Cutling", "Settings",
"Recently Deleted", "Help", "Quit Cutling" stay as the tooltips and menu labels) are not removed from the
catalogue in this card · one locale is timed before the reshoot and the total stated (aso-screenshots rule) ·
`./deploy.sh frame` rebuilds the Mac frames after it.

**Text field drawn:** none. iPhone and Android: n/a (see top).

**Acceptance criteria**
1. Each of `-SNAPSHOT_SCREEN picker`, `fillin`, `editor`, `settings`, `-SNAPSHOT_PICKER_TAB history`,
   `-SNAPSHOT_PINNED 3` and `-SNAPSHOT_DARK YES` opens the screen it names.
2. Each new switch opens the state it names with no pointer or key from the owner.
3. `check_mac_ui_strings.py` passes with "Settings…" present in 76 languages.
4. `scripts/mac-captures.sh` returns a 800 by 1120 pixel capture for one language.
