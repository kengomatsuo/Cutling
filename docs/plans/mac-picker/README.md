# Mac picker (ASG271): reimagined, for the owner to pick

Nothing here is built. The picker is the panel that opens from the menu bar icon and from the shortcut (⌘⇧V by
default). This page holds what the picker does today (read from the code, every feature), four shapes for a new one,
the recommended shape drawn in every state, where each of today's features lives in it, what it learned from, and how
it maps to the code. Cards for a builder are in [cards.md](cards.md); they stand once the owner has picked.

**Pictures:** `~/Downloads/Claude/cutling-mac-picker/contact-sheet.png` (today beside the new picker, every state,
the other shapes, the references), and one labelled picture per state beside it (`A-01-saved.png` and so on; today's
captures are `today-*.png`).

**Recommended: A, one glass panel, keyboard first.**

## The job

From anywhere on the Mac, put one saved cutling or one recent copy into the text being written, in a few keystrokes,
and tidy the collection (pin, save a copy, edit, remove) on the way past.

One person, at a Mac, hands on the keyboard when the shortcut opened it and on the mouse when the menu bar icon did.
The Mac app has no main window: the picker is where cutlings are made, edited and deleted.

## What is wrong with today's picker

Read from `Cutling/Mac/MacPickerView.swift` and the captures in `mocks/out/today/`.

1. **It cannot be used from the keyboard.** The shortcut puts the cursor in the search field, and then nothing
   reaches a row: there is no selection, no arrow keys and no Return. The only key the list answers is ⌘Q. A picker
   opened with a shortcut has to be finished with the mouse.
2. **Five unlabelled icons stay on screen for commands used rarely** (+, gear, trash, question mark, power). The
   trash opens Recently Deleted, though it reads as "delete this".
3. **It says nothing after copying from the menu bar.** The popover stays open and unchanged
   (`CutlingPickerController.handleDidPick` hides only the shortcut's panel).
4. **A value with a line break shows only its first line** ("123 Main Street, Apt 4B…", capture `today-saved.png`),
   so the second line of an address is never seen.
5. **History rows are one line with the same glyph and no time**, so two copies of like text cannot be told apart.
   Save as Cutling exists only in the right-click menu (`MacPickerRow.onPromote` is passed in and never drawn).
6. **The fill-in form sits under an idle search field** (`today-fill-in.png`): the field is still on screen, takes
   no part, and the form below it is a plain form.
7. **Clear History clears on one click**, with no way back.
8. **It is an opaque white rectangle** with hairlines and a grey footer: `.background(.background)` covers the
   system's own panel material, so nothing of the macOS 26 and 27 look reaches it.

## The four shapes

Each is a different kind of answer to the job. A is drawn in every state; B, C and D are drawn once to compare.

### A · One glass panel, keyboard first (recommended)

One panel, 400 by 560 points, the same under the menu bar icon and beside the pointer. On top: the search field as a
capsule, then **New** (+) and **More** (…) as round buttons. Under it: **Saved** and **History** as a segmented
control. Then the list, to the bottom edge. No footer.

- The first row is selected when the picker opens. ↑ ↓ move, Return copies or pastes, and the selected row says
  which ("Copy ↩" or "Paste ↩").
- ⌘1 to ⌘9 paste the first nine rows; ⌥⌘1 and ⌥⌘2 switch between Saved and History. Search forgives typos when the letters as typed find nothing.
- Rows are two lines with a solid tile in the cutling's colour; pictures take the tile's place.
- History rows say what the copy is and when ("URL · 10:38 AM"), grouped under Today and Yesterday.
- A cutling with blanks turns the search field into the blank's field. The text sits under it with its blanks drawn
  in place, the saved values under that. Return moves to the next blank and, on the last, pastes.
- Preview opens beside the row (⌘Y or the eye), as today's popover does.
- Today's footer becomes the More menu; today's + menu stays a menu.
- The Accessibility notice is a bar over the foot of the list, so the list does not move when it comes and goes.

Learned from Spotlight in macOS 26 and 27 and the Siri panel of macOS 27 (references below). Its own: the labelled
scope bar, the fill-in typed where the search was, the bar that never moves the list.

### B · Two panes, list and detail

List on the left, the whole cutling and its facts on the right, as Raycast and Alfred do. The whole text is always in
view and the fill-in sits beside the list. It is 720 points wide: beside the pointer it covers the text being
written, and under the menu bar icon it is wider than anything else on the bar. For a one-line cutling the detail
pane repeats the row.

### C · A menu

A plain menu with one-line rows and ⌘1 to ⌘9, as Maccy. The smallest and most familiar. It shows names only, and has
no place for a fill-in, a picture or a preview, so three of today's features would open somewhere else.

### D · Cards, like the iPhone app

Two columns of the iPhone card. One look on both devices. Six cutlings in view where A shows nine, arrow keys in two
directions, and text cutlings look alike as cards.

## Why A

The job is a few keystrokes beside the text being written. A is the only shape that is small enough to sit beside
the pointer, shows the value as well as the name, and still has room for the fill-in, pictures and a preview. It is
also the shape Apple gives its own clipboard list in Spotlight, so it reads as part of the system. B wins when
people browse long cutlings; A answers that with ⌘Y. C wins on size and loses three features. D wins on likeness to
the iPhone and loses on rows in view.

One part can move: B's facts (created, edited, suggested in) could join A's preview if the owner wants them.

## Where each of today's features lives in A

Every feature read from the code. "Frame" is the picture in `~/Downloads/Claude/cutling-mac-picker/`.

### Opening and closing

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 1 | Menu bar icon `doc.on.clipboard`, a window-style `MenuBarExtra`, 360 pt wide (`MacApp.swift`) | Same icon; the panel is 400 pt wide | A-00-in-place-menu-bar |
| 2 | Shortcut ⌘⇧V, rebindable, kept in the App Group; a refused chord rolls back (`GlobalHotkey.swift`) | Unchanged | A-00-in-place-shortcut |
| 3 | The shortcut opens a floating panel 12 pt right of and below the pointer, clamped to the screen, on every Space and over full-screen apps, movable by its background (`PickerPanel.swift`) | Same panel and placement; corner radius 24 in place of 12; glass in place of an opaque fill | A-00-in-place-shortcut |
| 4 | The shortcut again, Esc, or a click outside closes it | Same; Esc first clears a search (new) | |
| 5 | Opening the panel closes the menu bar popover, so two never show | Unchanged | |
| 6 | The app in front is remembered for direct paste | Unchanged | |
| 7 | Each popover open reloads the store and retires the first-launch hint (`MenuBarHintWindow.swift`) | Unchanged | |
| 8 | Fixed size, so the window never resizes as rows come and go | Fixed 400 by 560 | every frame |
| 9 | After a save in the add or edit window, the surface that opened it comes back (`AppActivationManager.reopenSource`) | Unchanged | |

### Search and scope

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 10 | Search field, focused on open | The capsule on top; same focus | A-01 |
| 11 | Search matches name or text, in Saved and History together, shown as two headed sections with sticky headers; the tabs hide while searching | Same search and sections. The scope bar stays (nothing jumps) and the scope you are in comes first | A-04 |
| 12 | A clear button in the field when it holds text | Same; Esc also clears | A-04 |
| 13 | No results: `ContentUnavailableView.search` | Same view | A-05 |
| 14 | Tabs Saved (with its count) and History | A segmented control; Saved keeps its count; ⌥⌘1 and ⌥⌘2 (⌘1 to ⌘9 paste the first nine rows) | A-01, A-03 |

### The saved list

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 15 | Pinned first by one rule (`Cutling.pinnedOrdered`, `pinnedFirst`); "Pinned n" and "Cutlings n" headers when anything is pinned | Same rule and headers, without the grey bars | A-02 |
| 16 | Row: the cutling's symbol in its colour, or a 22 pt thumbnail | A 30 pt tile filled with the colour, the symbol in white; a picture fills the tile | A-01, A-08 |
| 17 | Row: name, and one line of the text with each fill-in drawn as a pill (`FillInPills.inline`); code shown as written; "Empty" for no text; a picture shows how long ago it was made | Same content. Line breaks become spaces so the line carries the whole value (new) | A-01, A-21 |
| 18 | Click a row: copy | Click, or Return on the selected row | A-01 |
| 19 | ⌥-click copies as plain text | ⌥-click, or ⌥Return | keys |
| 20 | Hover tints the row green | Hover is a neutral rounded fill; the keyboard's row is green | A-02 |
| 21 | An eye on hover when the text is longer than a line (a line break or over 45 characters) or it is a picture; it opens a popover beside the row: the whole text, selectable, with its length and date, or the picture with its pixel size, date and Save as File… | The same popover and rule. Also ⌘Y, and Preview in the row menu | A-08, A-09 |
| 22 | The preview is held back while a tour tip shows (one popover at a time) | Same rule | |
| 23 | Right-click: Copy, Copy as Plain Text (formatted cutlings), Pin or Unpin, Save as File… (pictures), Edit…, Duplicate, Delete | The same items in the same cases, each with its key, plus Preview. The … on a hovered row opens the same menu | A-10 |
| 24 | Edit… opens the editor window and hides the picker | Unchanged; ⌘E | A-10 |
| 25 | Duplicate; at the free limit the unlock window opens first (`unlockFirst`) | Unchanged; ⌘D | A-10 |
| 26 | Delete moves the cutling to Recently Deleted and arms that tip | Unchanged; ⌘⌫ | A-10 |
| 27 | Hairlines between rows, none under the last | None: each row has its tile and the selection is a rounded fill, as in Spotlight's list. Easy to put back | A-01 |
| 28 | A promo take can show a row hovered or pressed without the pointer (`PromoTakeDirector`) | Same hooks: hovered is the hover fill, pressed is 55% opacity | |

### History

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 29 | The last 50 copies, newest first, kept on this Mac; one line each; text with a clipboard glyph, pictures with their file or screenshot name | Two lines: the copy, then what it is and when. Kind comes from what the app already detects (URL, Email, Phone Number, Code, Image, else Text). Grouped by day | A-03 |
| 30 | Copies are caught every half second; items a password manager marks as concealed are skipped; switched by a setting (`PasteboardMonitor.swift`) | Unchanged | |
| 31 | A history item is copied back exactly as it was, never filled in | Unchanged | |
| 32 | Picking a row does not add it to history again | Unchanged | |
| 33 | Right-click: Copy, Copy as Plain Text (formatted), Save as File… (pictures), Save as Cutling, Remove from History | Same menu with keys; Save as Cutling also as a + on hover and ⌘S | A-03, A-11 |
| 34 | Save as Cutling moves the item to Saved; the unlock window opens first at the free limit | Unchanged | |
| 35 | Clear History, text in the footer, only on History with items; one click | In the Today header on History, and in the More menu. The first click arms it ("Clear History?" in red), the second clears (new) | A-03, A-20 |
| 36 | Empty: "Copy something to see it here"; switched off: "Clipboard history is off. Enable it in Settings." | Same words; the second gains a Settings… button | A-15, A-16 |

### Fill-ins

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 37 | A cutling with blanks opens a form in place of the list: its symbol and name, a labelled field per blank, the first focused (`FillInForm.swift`) | The search field becomes the blank's field, with the blank's name as a pill in it and "1 of 2" at its end. The cutling's symbol and name sit under it | A-06 |
| 38 | Under each field, chips with the blank's options and its last five values (`FillInMemory`) | A list under the text: options first, then recent values; ↑ ↓ or a click takes one | A-06, A-07 |
| 39 | The finished text shown as it will paste, in the primary colour | The text with each blank drawn in place: the one being typed outlined in green, filled ones tinted, the rest grey. Clicking a blank jumps to it | A-06, A-07 |
| 40 | Return goes to the next blank and finishes on the last; a choice starts on its first option; an empty blank takes its default; values are remembered | Same rules. ⇥ and ⇧⇥ also move; ⌘Return finishes at once (new) | A-07 |
| 41 | Cancel (Esc), and Copy or Paste (Return) | Back at the top left and Esc; one green button: Next, then Copy or Paste | A-06, A-07 |
| 42 | Dates are stamped, counters step, `{clipboard}` reads the clipboard, `{cursor}` is reached by ← presses after a direct paste; code cutlings carry no blanks | Unchanged (`copyText`, `Cutling.filled`) | |
| 43 | A plain-text copy (⌥) stays plain through the form | Unchanged | |

### Copy and paste

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 44 | Text is copied with formatting unless plain is asked or the setting forces it; a picture is copied as an image | Unchanged | |
| 45 | Paste Directly (a setting, off at first): from the shortcut's panel, with Accessibility granted, the picker hides, the app that was in front comes back and ⌘V is sent. From the menu bar it only copies | The same rule, and the selected row states it: "Paste ↩" only where it will paste | A-02, A-01 |
| 46 | Notice when Paste Directly is on and Accessibility is not granted, in the shortcut's panel only: "Direct paste needs Accessibility access." with Grant…, checked again every 1.5 s; never in a promo take | The same words and button in a bar over the foot of the list | A-17 |
| 47 | Nothing shows after a copy from the menu bar | The row says Copied with a check, then the popover closes (new) | A-19 |

### Commands (today's footer)

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 48 | + menu: New Text Cutling, New Image Cutling; the unlock window first at the free limit | The + button, same menu; ⌘N and ⇧⌘N | A-13 |
| 49 | Gear: Settings | More → Settings… ⌘, | A-12 |
| 50 | Trash: Recently Deleted (in Settings) | More → Recently Deleted | A-12 |
| 51 | Question mark: opens cutling.matsuokengo.com | More → Help | A-12 |
| 52 | "DEBUG" in debug builds | First line of the More menu, greyed, debug builds only (not drawn) | |
| 53 | Power: Quit, ⌘Q | More → Quit Cutling ⌘Q | A-12 |
| 54 | A tooltip on each icon | Tooltips on +, More, the eye and the hover buttons | |

### The tour and the free limit

| # | Today (code) | In A | Frame |
|---|---|---|---|
| 55 | Five tips in order: Saved, History (switches to History), Clear History (only when it is on screen), +, Settings; a sixth, Recently Deleted, after the first delete (`CutlingTips.swift`) | The same six tips and rules. Anchors: the Saved and History segments, Clear History in the header, the + button, and More for both Settings and Recently Deleted | A-18 |
| 56 | Free limit: Duplicate, Save as Cutling and New open the unlock window first | Unchanged | |

### Capture and promo modes (debug builds)

| # | Today (code) | In A |
|---|---|---|
| 57 | `-SNAPSHOT_MODE` with `-SNAPSHOT_SCREEN picker`, `editor`, `settings` or `fillin`; `-SNAPSHOT_PICKER_TAB history`; `-SNAPSHOT_PINNED n`; `-SNAPSHOT_DARK`; `-FILLIN_TEST`; `-SNAPSHOT_FILL_COPY` | All keep working. New, for the build's proof shots: `-SNAPSHOT_QUERY <text>`, `-SNAPSHOT_SELECT <n>`, `-SNAPSHOT_PREVIEW`, `-SNAPSHOT_ACCESS_BAR`, `-SNAPSHOT_EMPTY` |
| 58 | `-PROMO_MODE`, `-PROMO_SYNC`, `-PROMO_EVERY`, `PromoTakeDirector.requestedTab` | Unchanged; the tab request sets the scope |
| 59 | `scripts/mac-captures.sh` finds the picker as the on-screen window taller than it is wide | Still true at 400 by 560 |
| 60 | Store screenshots `01_Picker` and `02_History` in every store language | Reshot after the build |

## New in A, for the owner's yes or no

None of these exists today. Each can be dropped without touching the rest.

1. Arrow keys, Return, and the keys in the table on the contact sheet (`spec.json`, `keys`).
2. The row states Copy or Paste.
3. The popover closes after a copy from the menu bar, with "Copied" first.
4. Clear History asks once.
5. History rows show kind and time, under day headers.
6. Line breaks in a value show as spaces in the row.
7. Save as Cutling on hover; Preview in the row menu.
8. In search results, the scope you are in comes first, and a pinned cutling carries a small pin.

## Choices the owner may want reversed

- **Tiles.** Rows draw the symbol white on a tile of the cutling's colour, where the iPhone card draws the symbol in
  the colour on white. On glass a thin coloured glyph loses contrast; a tile holds. The iPhone's way is one token
  away.
- **No hairlines** between rows (the last-row fix of 76008d0d3 would have nothing to act on).
- **The green selection has dark text**, as the fill-in chips do, because white on Cutling's green is 2.5:1.
- **⇧⌘P for Pin**, after Raycast; Notes has no key for it.

## What it learned from

Saved in `~/Shared/inspo/cutling-mac-picker/` (`shots/` the pictures); [research.md](research.md) has a comparing line for each.

| Reference | What A took |
|---|---|
| Spotlight's clipboard list, macOS 26 and 27 (`spotlight-clipboard-tahoe.jpg`) | Field on top; More holds Clear History; two-line rows with kind and time; a round action on a row; no hairlines; no footer |
| Spotlight filling an action's blanks (`spotlight-action-tahoe.jpg`) | The blank is typed in the field; candidates list below; the chosen row is a rounded fill in the accent |
| Spotlight's modes (`spotlight-search-tahoe.jpg`) | ⌥⌘1 and ⌥⌘2 for the scopes (⌘1 to ⌘9 paste rows, as Maccy) |
| The Siri panel and windows of macOS 27 (`macos27-macstories-1.png`, `-2.png`, `macos27-9to5-a.jpg`) | One glass sheet with a large radius; a capsule field with round buttons; rounded selection; pictures in rounded tiles |
| macOS 27 release notes, by way of mjtsai.com, 9 June 2026 | Menus without symbols; glass drawn more frosted, checked at 4.5:1 |
| Raycast snippets and clipboard history (`raycast-snippets.png`, `raycast-clipboard-history.png`) | A key printed beside every action: Return, ⌘E, ⌘D, ⇧⌘P; direction B whole |
| Alfred's clipboard viewer (`alfred-clipboard-viewer.png`) | A Return glyph on the selected row; the copy time with the preview |
| Maccy (`maccy-instructions.png`) | ⌥ for plain text, which Cutling already has; direction C whole |
| Paste (`paste-hero.png`) | Direction D |
| Cutling on iPhone (`cutling-ios-grid.png`) | Symbol and colour identify a cutling; + and More as glass buttons |

The Apple pages are press and how-to captures; no macOS 27 system panel was captured from this Mac, because opening
Spotlight or Control Center would have taken the owner's screen.

## How it maps to the code

Read this session: every file the brief named. Nothing below was compiled.

- **`MacPickerView.swift`** is rewritten around the same state plus four values: `selection: Cutling.ID?`,
  `previewing: Cutling.ID?`, `clearArmed: Bool`, `copied: Cutling.ID?`. `tab`, `searchText`, `filling`,
  `isAccessibilityTrusted`, the trust timer, the tip group and the snapshot driver stay. `copy`, `copyText`,
  `didPick`, `duplicate`, `saveFromHistory`, `unlockFirst`, `openAddWindow` and `saveImageToDisk` are kept as they
  are; the new views call them.
- **Header.** The field keeps `@FocusState` and its deferred focus. `footer` goes: its + `Menu` moves beside the
  field; its other buttons become the items of a second `Menu`. `.keyboardShortcut` on those items gives ⌘N, ⇧⌘N,
  ⌘, and ⌘Q, the way today's Quit button already takes ⌘Q in both surfaces.
- **Scope bar.** `tabBar` and `tabButton` stay two buttons (not a segmented `Picker`), because each segment
  carries its own `.popoverTip`.
- **List.** Still `ScrollView` and `LazyVStack` with pinned section headers; `MacPickerRow` gains `isSelected` and
  loses the hairline. The selected row is kept in view with a `ScrollViewReader`. History's day comes from
  `createdDate` (set when the copy is caught, `Cutling.init`); its kind from `InputTypeCategory.detect`,
  `TextFormat.looksLikeCode` and `kind`, worked out once per item and cached by id, never in `body`.
- **Keys.** Return is the field's `onSubmit`. Arrow keys while the field has focus are the one part to prove
  first: SwiftUI's `onKeyPress` on the field if the field editor lets ↑ and ↓ through, otherwise a local key-down
  monitor that the surface installs while it is visible (the panel already installs a mouse monitor that way).
  Row actions take their keys from hidden buttons with `.keyboardShortcut`, acting on `selection`.
- **Fill-in.** `FillInForm`'s macOS branch has one caller, this picker (`CardView` uses the iOS branch), so it is
  replaced by a picker view that keeps its rules: `start`, `advance`, `finish`, `FillInMemory.choices` and
  `remember`, the accessibility identifiers `fillInField`, `fillInPreview`, `fillInDone`. The text with blanks in
  place is drawn from `FillInPills.split`, which the row preview already uses.
- **Preview.** The two popovers (`TextPreviewPopover`, `ImagePreviewPopover`) and `previewQualifies` stay; the
  popover is driven by `previewing` so ⌘Y can open it for the selected row.
- **Glass.** Both hosts stop painting `.background(.background)`. On macOS 26 and later the panel takes the
  system's glass (SwiftUI `glassEffect`, AppKit `NSGlassEffectView`: names to confirm in the SDK's interface
  before use); below that, a popover material. Both paths sit behind `#available`, with the older one kept down to
  the deployment target. `CutlingPickerPanel` keeps its style mask and level; `makePanel` clips at 24 and sizes to
  400.
- **After a copy from the popover**, `AppActivationManager.dismissMenuBarPopover()` runs after the Copied beat.
- **`MacApp.swift`**: the popover's `.frame(width: 360)` becomes 400. The snapshot driver gains the new switches.
- **Strings.** 42 of the 43 strings A draws are already keys in all 76 `Localizable.strings`
  (`mocks/check.mjs` reads `en.lproj`). One is new: "Settings…". The no-results lines and the day headers are the
  system's. "Paste Filled Text" (whose English is "Paste") stays the fill-in's paste label.
- **Not touched:** `GlobalHotkey`, `PasteService`, `PasteboardMonitor`, `ImageSaveService`, `CutlingStore`,
  `Cutling`, the tips' texts, the hint window, the unlock window.

## Files

- `mocks/spec.json`: every size, colour, string, key, menu item and seed row the pictures draw, and the list of
  frames. `mocks/picker.css` and `picker.js` draw direction A from it and hold no value of their own.
- `mocks/check.mjs`: fails on a size or colour in the drawing code that the file lacks, a string the app has no
  key for (printed as new), or text under 4.5:1 on its surface. Its output on this tree:

  ```
  strings: 43 drawn, 42 already in en.lproj/Localizable.strings, 1 new:
    new string settings: "Settings…"
  contrast: lowest text ratio 4.68:1 (floor 4.5:1)
  frames: 34; variables used 154, defined 165
  OK: every size, colour and variable direction A draws is in spec.json
  ```

- `mocks/build.mjs` renders the frames; `mocks/sheet.mjs` writes the labelled pictures and the contact sheet;
  `mocks/capture-today.sh` shot today's fill-in and dark states from the Debug build of 29 November.
- `mocks/scene.*` and `mocks/alt.*` draw the scenery and directions B, C and D; they are sketches and are not
  checked.

## Not done, not verified

- Nothing is built, and no Swift was compiled or run for this page.
- The glass is drawn in a browser. How the real material looks over a busy window, and with Reduce Transparency
  and Increase Contrast on, shows only in a build.
- Arrow keys in a focused search field are unproven in this app (see Keys above).
- Right-to-left, the 76 languages and long strings are stated in the cards and not drawn.
- B, C and D are one or two frames each.
- CLAUDE.md gives the Mac floor as 14.0; the `MACOSX_DEPLOYMENT_TARGET` lines read in `project.pbxproj` say 15.0.
  The fallback path follows whichever is true.
