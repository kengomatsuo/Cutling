# Mac windows: cards

These stand once the owner picks; until then nothing is built. Sizes, colours, strings, the rows of each Settings
pane and the timings come from `mocks/spec.json` (checked by `mocks/check.mjs`); frames are in
`~/Downloads/Claude/cutling-mac-windows/states/` (one picture per state, light and dark, today beside new). Contexts
and Neighbours follow `~/claude-house-rules/docs/design-questions.md` sections 1, 2, 4 and 6. Feature numbers (S, G,
C, I, T, R, E, W, U, N) are the rows of the inventory in [README.md](README.md).

These are Mac windows used with a hardware keyboard, so every card's on-screen keyboard line reads the same:
**iPhone and Android: n/a, these windows have no iPhone or Android surface.** Each text field still says what the
keyboard does to it on the Mac. Where a card touches a file iOS shares (`TextDetailView`, `ImageDetailView`,
`FillInSheets`, `UnlockStage`), the iPhone's and iPad's screens must not change, and the card says how that is shown.

**Proof for every card:** the builder's captures of each named state, light and dark, taken as `mocks/capture/cap.py`
takes today's (the Debug build in `-SNAPSHOT_MODE`, `screencapture -l`, no focus taken), set beside the card's frames,
and the card's table filled with values measured from those captures. "It compiles" and "the walk passes" are not
proof.

Order: MW-1 (shared parts and capture hooks; depends on the picker's build for the tile and glass if that has
landed), then MW-2 and MW-3 (Settings), MW-4 (Recently Deleted, which MW-2's Storage row opens), MW-5 to MW-7 (the
editor), MW-8, MW-9, MW-10, and MW-11 last (strings in 76 languages, store captures). One tester writes the failing
tests from the acceptance criteria before a builder starts each card.

## MW-1 · Shared parts and capture hooks

**Mock:** every frame uses them; `E-01-edit-text.png`, `R-01-list.png`, `U-01-ask.png` show all four.

| Part | Mock value (`spec.json`) | Built (measured) |
|---|---|---|
| Tile | 28 pt radius 7 glyph 15 (`card`), 30 pt radius 8 glyph 15 (picker `row`), 40 pt radius 10 glyph 19 (`unl`), 44 pt radius 12 glyph 22 (`ed`); the cutling's colour with the picker's sheen (`tile.sheen`), white symbol, dark on yellow, mint, cyan | |
| Capsule button | height 30, 16 pt side inset, 13 pt medium; the default one green with dark text, semibold (`cta`) | |
| Round button | 36 pt circle, 15 pt glyph (picker `circle`) | |
| Keycap | 22 pt, radius 6, 12 pt medium; inside a sentence 18 pt and 11 pt (`key`) | |
| Glass surface | the picker's (`glass`, `colors.*.glass`), window radius 20 (`win.radius`) | |
| Traffic lights | the system's | |

**Change.** New `Cutling/Mac/MacDesign.swift` holding these four views and styles; the picker's row tile becomes the
same view. Debug capture flags: `-SNAPSHOT_SCREEN` gains `welcome`, `deleted`, `newText`, `newImage`, `editImage`
(the first seeded image cutling); `-SNAPSHOT_SETTINGS_TAB` takes `general`, `clipboard`, `icloud`, `storage` and
still takes `hotkey`, `paste`, `sync`; every window a flag opens is parked as `parkWindowsForCapture` parks today's.

**Contexts:** light and dark · Reduce Transparency (glass windows become opaque, same layout) · Increase Contrast ·
macOS below 26 (a material in place of glass behind `#available`, down to the deployment target in
`project.pbxproj`) · App Store build and direct-download build · snapshot mode and promo mode · right-to-left
(keycaps keep their order; everything else mirrors).

**Neighbours:** the picker reads the same tile, so a change here changes the picker: its captures are reshot with
this card · today's capture scripts (`scripts/mac-captures.sh`, `fastlane/capture_mac_windows.py`) keep finding
their windows · no flag is read outside `#if DEBUG`.

**Text field drawn:** none.

**Acceptance criteria**
1. One tile view draws all four sizes; the picker's rows use it and their captures match the picker's frames as
   before.
2. Each new `-SNAPSHOT_SCREEN` value opens its window without taking keyboard focus, and `screencapture -l` reads it.
3. The old `-SNAPSHOT_SETTINGS_TAB` values open General, Clipboard and iCloud.
4. With Reduce Transparency on, text on every glass window measures at least 4.5:1.
5. Below macOS 26 no glass call is reached.
6. Every value in the table measures within 1 pt of the mock.

## MW-2 · Settings in four panes

**Mock:** `S-01-general`, `S-02-general-unlocked`, `S-03-general-direct`, `S-10-clipboard`, `S-11-clipboard-paste-on`,
`S-12-clipboard-not-granted`, `S-13-clipboard-folder-menu`, `S-20-icloud-off`, `S-21-icloud-on`, `S-22-icloud-syncing`,
`S-30-storage`, `S-31-storage-orphaned`, `S-32-storage-empty`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Window | 500 pt wide; as tall as the pane, to 640, then it scrolls (`pane.w`) | |
| Tabs | the system's Settings tabs: General, Clipboard, iCloud, Storage with `gearshape`, `doc.on.clipboard`, `icloud`, `internaldrive` (`settings.tabs`) | |
| Pane | 20 pt side inset, 12 pt between cards (`pane`) | |
| Card | radius 14, rows at least 40 pt, 14 pt side inset, hairline between rows (`card`); the system's grouped form | |
| Row | name 13 pt; sentence 11.5 pt secondary on a 15 pt line, 2 pt under the name | |
| Leading tile | 28 pt, only on Free Cutlings or Cutling Unlocked, Paste directly, iCloud Sync, Recently Deleted | |
| Switch, push button, pop-up | the system's | |
| Free cutlings meter | five segments, 8 pt tall, 4 pt apart, filled ones green (`meter`) | |
| Storage bar | 18 pt tall, radius 6, segments 2 pt apart; saved green, history blue, deleted orange, orphaned grey; legend 11.5 pt with an 8 pt dot (`sbar`, `colors.*.seg*`) | |
| Badge | "!" on the Clipboard tab, 15 pt, white on `colors.*.armed` | |

**Change.** S1 to S6, G1 to G3, G8 to G13, C1 to C12, I1 to I3, T1 to T7. The rows of each pane, their strings and
their order are `settings.panes` in `spec.json`. Footers become each row's second line. Clear History arms on the
first click and clears on the second (`motion.clearArmed`).

**Contexts:** App Store build locked (G1), unlocked by purchase, unlocked as an early buyer; direct-download build
(no unlock card, an Updates card) · Paste Directly off, on and granted, on and not granted · the folder never
chosen, chosen, chosen then removed from disk (the pop-up falls back to Ask each time; `savedFolderURL` is nil) ·
iCloud off, on, syncing, the Apple Account signed out · history on with 0, 37 and 50 entries; history off (the
count still shows what is kept) · 0 images, some, orphaned files present · macOS holding the login item for
approval · light, dark, Reduce Transparency, Increase Contrast · right-to-left · the longest translation of each
row's name beside its control (the name wraps to two lines; the control never shrinks) · a 13-inch screen (General
on the App Store build is the tallest pane and must fit 640 or scroll) · opened from the picker's More, from ⌘, and
while an editor window is open.

**Neighbours:** every control of the six old tabs has one home in the four new ones and none has two (the list is
closed by the inventory rows above) · `alwaysPastePlainText` still writes the App Group key the keyboard reads ·
turning Paste Directly on still asks for Accessibility once · turning iCloud Sync on or off still starts or stops
sync at once · choosing a folder and cancelling leaves Ask each time selected · Clear History and Clean Up Orphaned
Files re-measure the bar · the armed Clear History disarms after four seconds and when the pane is left · the
Recently Deleted row opens MW-4's window and Settings stays open · the picker's Clear History and this one clear
the same list · welcome's "Settings → Paste" and "Settings → iCloud" lines are gone (MW-8), so no text names a tab
that no longer exists · `scripts/` and `fastlane/` captures that name tabs (04_Hotkey, 05_Sync) are reshot in MW-11.

**Text field drawn:** none in this card (the shortcut field is MW-3).

**Acceptance criteria**
1. Settings has exactly the tabs General, Clipboard, iCloud, Storage, in that order.
2. Each row in `settings.panes` exists in its pane with its string, in order; no row has a footer outside its card.
3. The direct-download build shows no unlock card and shows Updates with the app's version; the App Store build
   shows the reverse.
4. The Clipboard tab shows "!" exactly while Paste Directly is on and Accessibility is not granted, and it clears
   within 1.5 s of access being granted in System Settings.
5. Show Cutling.app in Finder and Grant Access… show only while access is missing.
6. The image pop-up offers Ask each time, the chosen folder by name (when one is set) and Change Folder…; cancelling
   the chooser with no folder set leaves Ask each time selected.
7. Clear History needs two clicks within four seconds; one click and a wait clears nothing; it is off at 0 entries.
8. The bar's segments are in proportion to the four measured sizes; with no images it is empty and reads "No images
   stored"; the Orphaned files row and segment exist only when the size is above zero.
9. No row has a leading symbol except the four tiles named in the table.
10. Every state named under Mock is captured light and dark, and every value in the table measures within 1 pt.

## MW-3 · The shortcut recorder

**Mock:** `S-01-general` (at rest), `S-04-shortcut-recording`, `S-05-shortcut-refused`, `S-06-shortcut-custom`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Field | 30 pt tall, at least 132 wide, radius 9 (`rec`) | |
| Keycaps in it | 22 pt, 3 pt apart, modifiers in the order ⌃ ⌥ ⇧ ⌘ then the key | |
| Recording | "Press a key combination…" in secondary, a 3 pt ring in `colors.*.focus`, a 14 pt x at the end | |
| Reset | a push button before the field, only when the shortcut is not ⇧⌘V | |
| Refused | the row's sentence becomes "Another app uses that shortcut. Cutling kept [keys]." in `warnText` for 4 s (`motion.shortcutRefused`) | |

**Change.** G4 to G7. `HotkeyRecorderView` keeps its event monitor, its modifier rule and `GlobalHotkey.set`.

**Contexts:** the default shortcut, a custom one, one whose key has a long name (Space, an arrow) · a chord with no
⌘, ⌥ or ⌃ (ignored, recording goes on) · a chord another app owns · Esc, the x, leaving the pane or closing Settings
while recording · VoiceOver (the field is a button named "Show Cutling", its value the shortcut; recording is
announced) · right-to-left (keycaps keep ⌃ ⌥ ⇧ ⌘ order) · Reduce Motion.

**Neighbours:** a new shortcut reaches every place that prints it: the menu bar row's sentence, the Clipboard
pane's first sentence, welcome's second row, the hint · the picker opens on the new chord at once and no longer on
the old · a refused chord leaves the old one registered · Reset re-registers ⇧⌘V and hides itself.

**Text field drawn:** the recorder. On the Mac it is a button, not a text field: a click starts recording, the next
chord with ⌘, ⌥ or ⌃ is taken, Esc cancels, nothing is typed into it and it never moves. iPhone and Android: n/a.

**Acceptance criteria**
1. A click on the field starts recording; a second control named Record does not exist.
2. A valid chord is saved, shown as keycaps and opens the picker from another app.
3. A chord another app owns leaves the previous shortcut shown and working, beeps, and shows the sentence for four
   seconds.
4. Reset is visible exactly when the shortcut differs from ⇧⌘V.
5. Esc, the x, switching pane and closing Settings each end recording with the shortcut unchanged.
6. Every value in the table measures within 1 pt.

## MW-4 · Recently Deleted as a window

**Mock:** `R-01-list`, `R-02-menu`, `R-03-confirm-one`, `R-04-confirm-all`, `R-05-empty`, `R-06-many`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Window | 400 by 520 pt, glass, radius 20, titled, resizable in height only (`del`) | |
| Title | "Recently Deleted" 14 pt semibold, the count after it in tertiary; More is a 36 pt circle at the right | |
| Caption | 11.5 pt secondary on a 15 pt line, 18 pt side inset | |
| Rows | the picker's: 48 pt, radius 12, 30 pt tile, name 13 pt medium, line 11.5 pt | |
| Days | 11.5 pt secondary at the right; at 3 or fewer `warnText`, semibold, a 10 pt clock before it | |
| Selected row | green, dark text, "Recover" and a Return keycap at the right; its days move to the start of the second line | |
| Hovered row | the picker's hover fill; two 26 pt round buttons, Recover and Delete (the trash in `dangerText`) | |
| Confirms | the system's `confirmationDialog` | |

**Change.** R1 to R10, S3. A `Window("Recently Deleted", id: "recentlyDeleted")` scene. Keys: ↑ ↓ move, Return
recovers, ⌘⌫ asks to delete forever, Esc closes.

**Contexts:** 0, 1, 5, 40 and 500 deleted cutlings · text, empty text ("Empty"), a picture, a cutling with
fill-ins (its line shows pills as the picker's rows do) · 30, 3, 1 and 0 days left · at the free limit with fewer
than five saved, exactly five, and unlocked · iCloud on (a deletion or recovery made on another device arrives
while the window is open: the list updates, the selection stays on the same cutling or moves to the next) and off
(the caption's second sentence is still true of this Mac only; it stays, as today) · opened from the picker's More
(popover and panel), from Settings, from the Window menu; opened twice (the one window comes forward) · light, dark,
Reduce Transparency · right-to-left · the longest translation of "n days left" beside a long name (the name
truncates first).

**Neighbours:** recover gives the cutling back its place and its count against the free limit; at the limit the
unlock window opens first and the recovery runs when it unlocks, and closing the unlock window leaves the cutling
here · delete forever removes the image file too (`permanentlyDelete`) and Storage's bar re-measures · Delete All
removes every row and the window shows its empty state, never an empty list with a caption · a cutling that
expires out of the 30 days while the window is open leaves the list · the "Undo deletes" tip still fires after the
first delete in the picker · the window is titled, so the Dock icon shows while it is open and goes when it and
every other window close · the picker's row is one view shared with this list.

**Text field drawn:** none.

**Acceptance criteria**
1. The picker's More → Recently Deleted and Settings → Storage → Open both open this window; Settings has no
   Recently Deleted tab.
2. The window is 400 pt wide and cannot be made wider.
3. The first row is selected on open; ↑ and ↓ move the selection and keep it in view; Return recovers the selected
   cutling; ⌘⌫ shows "Delete this cutling forever?" with the cutling's name.
4. Hovering a row shows Recover and Delete; each does what the key does.
5. More → Delete All… shows "Permanently delete all recently deleted cutlings?"; Empty All empties the list; Cancel
   changes nothing.
6. At the free limit Recover opens the unlock window and the cutling stays listed until the unlock arrives.
7. A row with three days or fewer shows the clock and bold amber text; one with more shows neither.
8. With nothing deleted the window shows the trash, "No recently deleted cutlings" and the 30-day line, and no More
   button.
9. Every value in the table measures within 1 pt, light and dark.

## MW-5 · The editor: one window for a text cutling

**Mock:** `E-01-edit-text`, `E-02-new-text`, `E-06-code`, `E-07-formatted-sensitive`, `E-08-near-limit`,
`E-11-fetching-title`, `E-16-auto-delete`, `E-14-limit`, `E-15-not-found`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Window | 460 by 596 pt by default, 420 by 480 at least, resizable; title Edit Cutling or New Text Cutling (`ed`) | |
| Title bar | Undo and Redo in one 36 pt capsule at the right | |
| Tile button | 44 pt, radius 12, the cutling's colour, 22 pt symbol, a 16 pt chevron badge at its corner | |
| Name | 17 pt semibold in a 36 pt field, radius 10, 12 pt after the tile | |
| Text card | radius 14, fills the height left; 13 pt text on a 19 pt line, 12 pt inset; code in 12 pt monospaced | |
| Strip | 38 pt at the card's foot: Add Variable and Paste as 26 pt capsules, then the format chip (22 pt) and the count (12 pt, tabular) at the right | |
| Focus | a 3 pt ring in `colors.*.focus` on the name or the text card | |
| Notes | 11.5 pt secondary with a 13 pt orange glyph, under the card | |
| Options card | Settings' card: Suggest for Input Types, Auto-Delete | |
| Foot | 60 pt: Delete Cutling as red text at the left; Cancel and Save capsules at the right, 8 pt apart | |

**Change.** E1 to E8, E12 to E16, E21 to E24, E26 to E29. The Mac branch of `TextDetailView.page` gets its own
layout over the same state; `formContent` stays the iOS layout, untouched.

**Contexts:** new, edit, edit of a cutling deleted elsewhere while the window is open (E29) · plain, formatted,
code, text with variables · empty name, empty text, both (Save off) · a name suggested by detection, then typed
over · a link whose title is loading, loads, or never answers · 0, 42, 9,712 and 10,000 characters; a paste that is
trimmed; the 5,000,000 total nearly used (the limit shown is what is left) · sensitive text of each of the five
kinds; a warning the person has dismissed for good · the clipboard empty, holding text, holding formatted text ·
Auto-Delete off, on, on with a date already passed when the window opens · at the text limit of 5,000 cutlings; at
the free limit · the window at its smallest and stretched to the screen's height · two edit windows for two
cutlings; the same cutling opened twice (the one window comes forward) · opened from the popover and from the panel
· light, dark · right-to-left (the tile leads, the strip mirrors, code stays left-to-right) · iPhone and iPad: the
same file's iOS branch, unchanged.

**Neighbours:** Save writes exactly the fields today's `saveAndDismiss` writes, including `userSetInputType` and the
format rule that turns hand-typed code into Code at save · Cancel, Esc and the close button discard the draft and
write nothing · after Save the surface that opened the window comes back; after Cancel it does not · Delete Cutling
moves the cutling to Recently Deleted, closes the window and arms the picker's tip · undo steps are named as today
and cleared when the window closes · a New window opened again after closing starts empty
(`ResetOnWindowCloseHost`) · at the free limit Save opens the unlock window and runs again when it unlocks; the
draft is still in the window if the unlock is declined · a sync that changes this cutling on another device while
it is open: the window keeps the draft and Save writes it, as today · the iPhone's editor is captured before and
after this card and the two sets match.

**Text fields drawn:** the name (Return moves to the text; Tab moves to the text; ⌘S saves from either) and the
text (Return types a line break; ⌘Return and ⌘S save; Esc cancels; the system's Format menu styles the selection).
Neither field moves when focused. iPhone and Android: n/a for this layout; the iPhone's own editor keeps its
keyboard behaviour because its branch is untouched.

**Acceptance criteria**
1. Nothing in the window scrolls except the text; making the window taller makes only the text taller.
2. The title bar reads Edit Cutling or New Text Cutling, never Edit or New.
3. Save is off until the name and the text both hold something; ⌘S and ⌘Return do what Save does; Cancel, Esc and
   the close button discard.
4. Delete Cutling shows on edits only and the cutling appears in Recently Deleted.
5. The count reads "n / limit", turns amber and bold within 500 of the limit, and the trimmed line shows after a
   paste was cut and goes when the text is edited.
6. The format chip shows only when the text is not plain and lists Plain Text, Formatted (only when it is
   formatted) and Code; code shows its language when known.
7. Add Variable is absent for code.
8. The sensitive-content sentence shows under the text for each of the five kinds and not once dismissed.
9. A cutling saved through this window is byte for byte what today's window saves for the same input (name, value,
   icon, colour, expiry, input types, format).
10. The iPhone and iPad editor's captures before and after are the same.
11. Every value in the table measures within 1 pt, light and dark.

## MW-6 · The editor's popovers: icon and colour, variables, input types

**Mock:** `E-09-icon-colour`, `E-03-variables-menu`, `E-04-ask-each-time`, `E-05-all-variables`, `E-10-suggest`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Popover | the picker's popover glass, radius 16, 12 pt inset, 10 pt between parts (`pop`) | |
| Icon and colour | 316 pt wide: "Color", 13 swatches of 20 pt and a wheel, 8 pt apart, the chosen one ringed; a 28 pt search capsule; eight categories as a segmented strip 24 pt tall; a grid of seven 36 pt cells, the chosen one green | |
| Add Variable | the system's pull-down menu, no symbols: the heading, five items, a separator, All Variables… | |
| Ask Each Time | 264 pt wide: title and a green Done; Name; Choices as fields with a tick at the end of each, the first one's tick lit; Add Choice; the line about the ticked choice | |
| All Variables | 300 pt wide: search, then groups; a row is a 22 pt tinted glyph tile, the name, and its sample at the right in secondary | |
| Suggest for input types | 232 pt wide: five rows of glyph and name, a tick on the picked ones | |
| In the row | the picked types as green tags (20 pt), or "None", and the pop-up chevron | |

**Change.** E9 to E11, E17 to E20, E25. `IconPickerView` gains a compact layout for the popover and a swatch row;
`fillInSheets` gets a Mac variant that uses popovers; the "Fill-in Field" alert goes; the Mac text view answers a
click on a pill.

**Contexts:** every colour of the palette, a custom colour from the wheel (no swatch is ringed; the wheel is) ·
icon search with results, with none · each of the eight categories · a variable inserted at the cursor, over a
selection, at the very end · Ask Each Time with no choices, one, five; an empty name (Done off); a name holding
`{`, `}`, `:` or `|` (dropped, as today) · a clicked pill of each kind (blank, choice, date, time) · code (no
variables, so no menu and no pill) · the popover near the window's bottom edge and with the window against the
screen's edge (it flips, as the system's do) · light, dark · right-to-left · iPhone and iPad: sheets as today.

**Neighbours:** picking an icon marks it as the person's choice, so detection stops changing it; picking a colour
does not · the default swatch is today's reset arrow · every change is one undo step with today's names · a
variable inserted or edited is redrawn as a pill and the cursor lands after it · editing a pill replaces that pill
and no other with the same name · ticking an input type sets `userSetInputType`, so auto-detect stops for this
cutling; unticking all shows None and keeps it set, as today · the popover closing by a click outside keeps what
was picked; Esc in Ask Each Time discards the draft variable · the iPhone's sheets are captured before and after.

**Text fields drawn:** the icon search (typing filters at once, Esc clears then closes), the variable's Name and
each Choice (Return adds the next choice, Tab moves down, Esc cancels), All Variables' search (typing filters, ↑ ↓
move, Return inserts). Popovers do not move when a field takes focus. iPhone and Android: n/a.

**Acceptance criteria**
1. A click on the tile opens one popover holding colours and icons; no sheet opens anywhere in the editor.
2. Picking a colour and then an icon needs no second opening of the popover.
3. The wheel opens the system colour panel and a colour chosen there is saved as today's hex.
4. Add Variable lists what it lists today, in order; Ask Each Time opens a popover, not an alert.
5. A variable made in the popover with choices Basic and Pro, Basic ticked, saves the same token today's alert saves
   for "Basic, Pro".
6. A click on a pill opens that pill's editor; Done changes that pill only.
7. The input-type list stays open while rows are ticked; the row shows the ticked types as tags in the list's order.
8. The iPhone and iPad captures of the icon picker and variable sheets before and after are the same.
9. Every value in the table measures within 1 pt, light and dark.

## MW-7 · The editor for an image cutling

**Mock:** `E-12-new-image`, `E-13-edit-image`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Window, name, foot | as MW-5; the tile shows the picture, or a photo glyph on grey when there is none, and is not a button | |
| Well | fills the middle, at least 232 pt tall, radius 14; empty: a 1 pt outline, a 34 pt glyph, "No image selected", "Drop an image here"; filled: the picture fitted inside on white, radius 10 | |
| Buttons | Photos Library, Choose File, Paste as push buttons under the picture (inside the well when it is empty); the pixel size at the right in 11.5 pt | |
| Options | Auto-Delete only | |

**Change.** E30 to E33, and dropping a file on the well (new).

**Contexts:** new, edit · PNG, JPEG, GIF (kept as GIF), a very wide picture, a very tall one, a transparent one
(shown on white, as the picker's tile) · the clipboard empty, holding a picture, holding text · a dropped file that
is not a picture (refused, the well does not change) · the image limit of 500; the free limit · light, dark ·
right-to-left.

**Neighbours:** replacing a picture on an edit deletes the old file when saved, not before, so Cancel keeps the old
picture · each replacement is one undo step ("Change Image") · Save is off until there is a name and a picture ·
Delete Cutling keeps the file until Recently Deleted lets it go · Storage's bar counts the new file after Save.

**Text field drawn:** the name, as MW-5. iPhone and Android: n/a.

**Acceptance criteria**
1. The three buttons do what today's three do, and a file dropped on the well does what Choose File does with it.
2. A GIF pasted or chosen is saved as the same bytes.
3. Cancel after replacing a picture leaves the saved cutling's picture as it was.
4. The pixel size shown is the picture's own.
5. Every value in the table measures within 1 pt, light and dark.

## MW-8 · Welcome in two pages

**Mock:** `W-01-welcome`, `W-02-set-up`, `W-03-all-set`, `W-04-direct`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Window | 480 by 600 pt, glass, no title bar text, placed as today (`wel`) | |
| Page one | icon 88 pt, 54 pt from the top; title 27 pt bold; tagline 14 pt secondary; three rows 30 pt under it, 20 pt apart: a 28 pt glyph in `accentIcon`, a 14 pt semibold name, a 13 pt sentence on an 18 pt line | |
| Shortcut in row two | the person's shortcut as 18 pt keycaps inside the name | |
| Page two | icon 56 pt; title 22 pt bold ("Almost there", or "You're all set" once access is granted); the lead sentence; one card of rows, each a 28 pt tile, name, sentence and a switch, a green Grant button or a green check | |
| Buttons | 38 pt capsules at the foot: Continue across the width; on page two Back (96 pt) and Get Started | |

**Change.** W1 to W9.

**Contexts:** first launch; reopened from Settings (the switches show what is on now) · App Store build (three
rows) and direct-download build (four) · iCloud signed out (the switch turns on and sync waits, as today) · login
item refused by macOS (the switch reads back off) · Accessibility granted before the page opens, granted while it
is open (the row changes within 1.5 s), never granted · a custom shortcut (reopened from Settings) · the window
closed with the red button on page one (shown again next launch, as today) · Reduce Motion (pages cross-fade, the
icon does not scale) · light, dark · right-to-left · the longest translation of each row (the window does not
grow; a row may take a third line, and the card is the part that scrolls if all four do).

**Neighbours:** Get Started sets `hasOnboarded`, closes the window and shows the hint, as today · Grant turns Paste
Directly on, as today; nothing here turns it off again · turning iCloud on here starts sync at once · Back keeps
every switch as set · reopening from Settings does not show the hint again · no line names a Settings tab.

**Text field drawn:** none.

**Acceptance criteria**
1. The welcome has two pages; Return presses Continue and then Get Started; ← goes back from page two.
2. Row two of page one shows the shortcut registered at that moment, not a fixed ⇧ ⌘ V.
3. Page two shows iCloud Sync, Launch at login and Accessibility access on the App Store build, plus Automatic
   updates on the direct-download build; each does what today's control does.
4. The title of page two is "You're all set" exactly while Paste Directly is on and access is granted.
5. After Get Started the hint appears under the menu bar icon.
6. Every value in the table measures within 1 pt, light and dark.

## MW-9 · The unlock window on the picker's glass

**Mock:** `U-01-ask`, `U-02-ask-3`, `U-03-buying`, `U-04-done`, `U-05-restored`, `U-06-error`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Window | 480 pt wide, the same height through the whole moment, glass (`unl`) | |
| Hero tiles | 40 pt, 8 pt apart, radius 10: filled with the cutling's colour, white 19 pt symbol; the waiting sixth in `pill` with a 1.5 pt green outline; spare slots a 1 pt outline | |
| Words and rows | unchanged from today (`Metrics` in `MacUnlockWindow`) | |
| Foot | 60 pt, no strip and no hairline: Restore Purchases as green text at the left, Not Now and Unlock for the price as capsules at the right | |
| Buying | a 13 pt spinner in the Unlock button; the other two dimmed to 45% | |

**Change.** U1, U2, U5, U6. Nothing in U3, U4, U7 or U8 changes.

**Contexts:** 0, 3 and 5 of 5 used · something waiting (a duplicate, a history item, a new cutling) and nothing ·
buying, restoring, an error, a purchase approved elsewhere while the window is open · the price loaded and not yet
loaded ("Unlock") · Reduce Motion · light, dark, Reduce Transparency (opaque, today's `underPageBackgroundColor`) ·
the direct-download build (never shown) · iPhone and iPad: the same `UnlockStage`, white tiles, unchanged.

**Neighbours:** the moment's clock, the room, the saving of what waits and Continue are untouched · the filled tile
is a style the stage takes; its default is today's white, so the iPhone's sheet and its recordings do not change ·
Settings' Unlock Cutling… opens this window.

**Text field drawn:** none.

**Acceptance criteria**
1. The window's size, words, buttons and keys are today's; its background is the glass and its foot has no strip.
2. The hero's five tiles are filled in each cutling's colour with a white symbol.
3. The celebration recorded before and after this card matches frame for frame apart from surface and tile fill.
4. The iPhone and iPad unlock sheet's captures before and after are the same.
5. Every value in the table measures within 1 pt, light and dark.

## MW-10 · The hint as a tip

**Mock:** `H-01-hint`.

| Part | Mock value | Built (measured) |
|---|---|---|
| Card | 304 pt wide, glass, radius 18, 14 pt inset, 8 pt under the menu bar (`hint`, picker `tip`) | |
| Beak | 14 pt, on the top edge, its middle under the icon's middle; 26 pt from the leading edge unless the card is held 8 pt inside the screen, when it follows the icon | |
| Content | a 26 pt green tile with the clipboard glyph; "Cutling is up here" 13 pt semibold; the sentence 12 pt on a 16 pt line with the shortcut as keycaps; a 22 pt round x | |
| Motion | settles once from 8 pt above (`motion.hint`); no bobbing | |

**Change.** N1 to N5.

**Contexts:** the icon near the right edge of the screen (the card is clamped, the beak moves) · the icon hidden
(no hint; the picker opens, as today) · more than one display (the display the icon is on) · a custom shortcut ·
Reduce Motion (it fades in) · light, dark · right-to-left · macOS 27, where the status item's window has to be found
as today's lookup finds it (check first; see README).

**Neighbours:** a click anywhere but the x opens the popover and retires the hint; the x retires it; it leaves
after ten seconds; opening the popover any other way retires it · it never takes keyboard focus · it shows once per
Mac.

**Text field drawn:** none.

**Acceptance criteria**
1. The beak's tip is within 2 pt of the icon's middle with the icon anywhere on the menu bar.
2. The card never moves after it settles.
3. The sentence shows the registered shortcut.
4. Click, x, ten seconds and opening the popover each retire it, and it does not show on the next launch.
5. Every value in the table measures within 1 pt, light and dark.

## MW-11 · Strings in 76 languages, store captures, docs

**Mock:** every frame; the strings are `strings` in `spec.json` and `mocks/out/check.txt` lists the ones that are
not keys today.

**Change.** The 24 new strings get a line each in `docs/mac-strings-brief.md` (the meaning, not the English) and
are written in all 76 `Localizable.strings` from that brief. Strings no window shows any more are removed (the five
footers that were rewritten, "Show picker", "Record", "Rebind it later in Settings → Hotkey.", "You can change this
later in Settings → iCloud.", "You can skip Accessibility and grant it later from Settings → Paste.", the three
welcome page titles and paragraphs that became rows, "Fill-in Field", "Choices (optional)", "Separate choices with
commas."). Store captures `03_Editor`, `04_Hotkey` and `05_Sync` are reshot in every store language
(`fastlane/capture_mac_windows.py` takes the new tab names). `.claude/rules/app-code.md` and the website's Mac
pictures are brought in line.

**Contexts:** all 76 languages · right-to-left (Arabic, Hebrew, Persian, Urdu) · the longest and the shortest
translation of each row · languages whose plural of "n days left" and "n cutlings" has more than two forms · the
direct-download build's strings.

**Neighbours:** `check_mac_ui_strings.py` passes (it gates `./deploy.sh build`, `dist` and `mas`) · a removed key
is removed from all 76 files in the same change and nothing else reads it (the iPhone shares
`Localizable.strings`) · the store pictures' frames are rebuilt with `./deploy.sh frame`.

**Text field drawn:** none.

**Acceptance criteria**
1. `check_mac_ui_strings.py` passes and no window shows an English string in another language.
2. Each new string exists in all 76 files, written from the brief.
3. No removed key is read anywhere in the app, the keyboard or the extensions.
4. Each window is captured in Arabic and German, light, and nothing is clipped or overlaps.
5. The three store captures are reshot in every store language and framed.
