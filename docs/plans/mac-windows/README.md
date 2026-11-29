# The rest of the Mac app (ASG272): reimagined, for the owner to pick

Nothing here is built. The picker was reimagined in ASG271 and the owner picked direction A
([../mac-picker/README.md](../mac-picker/README.md)). This page does the same for every other window the Mac app
opens: Settings and its panes, the cutling editor (text and image), Recently Deleted, the welcome window, the unlock
window and the menu bar hint. For each it holds what the window does today (read from the code, every feature), the
new design drawn in every state in light and dark beside today's real window, where each feature lives in it, what it
learned from, and how it maps to the code. Cards for a builder are in [cards.md](cards.md); they stand once the owner
has picked.

**Pictures:** `~/Downloads/Claude/cutling-mac-windows/`. One picture per window (Settings has one per pane, the editor
three), each row a state: today light, new light, today dark, new dark.

| Picture | Window |
|---|---|
| `settings-general.png` | Settings: General, the shortcut recorder |
| `settings-clipboard.png` | Settings: Clipboard (Paste Directly, plain text, history, image saving) |
| `settings-icloud-storage.png` | Settings: iCloud, Storage, and the other shape (one page, no tabs) |
| `editor-text.png` | Editor: text cutlings |
| `editor-popovers.png` | Editor: icon and colour, variables, input types |
| `editor-image-and-other.png` | Editor: image cutlings, the limit alert, a missing cutling |
| `recently-deleted.png` | Recently Deleted |
| `welcome.png` | Welcome |
| `unlock.png` | Unlock |
| `menu-bar-hint.png` | Menu bar hint |
| `states/<id>.png` | The same pairs one state at a time, at twice the size (50 of them) |

Today's side is the Debug build of 29 November 09:24 in `-SNAPSHOT_MODE`, read with `screencapture -l`. Where a state
could not be shown without taking the screen or changing this Mac, the picture says why in place of a capture.

## What the Mac app opens

Read from `Cutling/Mac/MacApp.swift` and every file it reaches.

| Window | Today | New |
|---|---|---|
| Settings | 520 by 440, six tabs | 500 wide, four tabs, each as tall as its content |
| Edit Cutling, New Text Cutling, New Image Cutling | 480 by 520, a scrolling form | 460 by 596, one window with the text in the middle |
| Recently Deleted | a tab of Settings, 520 wide | its own window, 400 by 520 |
| Welcome to Cutling | 520 by 460, five pages | 480 by 600, two pages |
| Unlock Cutling | 480 wide, opaque | 480 wide, the picker's glass |
| Menu bar hint | 320 wide card with a bobbing arrow | 304 wide tip with a beak |
| Sheets and alerts | icon picker sheet, variables sheet, Fill-in Field alert, two confirms, Limit Reached, Purchase Didn't Go Through | popovers for icon, colour, variables, input types; the confirms and alerts stay the system's |
| Main window | none: `_persistenceAnchor` is an invisible 1 by 1 window that keeps the process alive when the menu bar icon is hidden | unchanged, never seen |
| File panels | Choose Image Folder (open panel), Save Image (save panel), Photos picker | the system's, unchanged |

## The language, from picker A

`mocks/spec.json` inherits the picker's `spec.json`, so these are the picker's own values and not look-alikes.

- **Tiles.** A cutling is a tile filled with its colour and its symbol in white: 30 pt in a list, 44 pt as the
  editor's icon button, 40 pt in the unlock hero. A pane of Settings opens with a 28 pt tile on the row the pane is
  about, as System Settings does.
- **Rows.** Two lines, no hairlines in lists; the keyboard's row is green with dark text and names what Return does.
- **Glass for what floats, paper for what you work in.** Recently Deleted, Welcome, Unlock and the hint are the
  picker's glass sheet. Settings and the editor are opaque windows with glass controls, as macOS 27 draws its own.
- **Round glass buttons and capsules.** One button is a circle (More), related buttons share a capsule (Undo and
  Redo), the act that finishes a window is a green capsule (Save, Continue, Unlock).
- **No footers.** An explanation sits inside the card, under the row it explains.
- **Never colour alone.** A status is a glyph and a word; an expiring cutling gets a clock and bold text as well as
  amber.

## Settings

**The job:** decide how Cutling opens, what picking a cutling does, what it keeps and where, without hunting.

**What is wrong today.** Three of six tabs hold one control each (Hotkey, Paste when off, iCloud). General scrolls
through seven sections, four of them a single switch with a grey paragraph under it. Paste Directly is on one tab and
"Always paste plain text" on another. Recently Deleted is a tab, though it is a list of cutlings and not a setting.
Every row carries an SF Symbol, which macOS 27's own settings rows do not.

**The shape: four panes.** General (how Cutling opens and starts), Clipboard (what copying and pasting does), iCloud,
Storage. The shortcut is the first thing in General. Recently Deleted becomes a window; Storage keeps a row that opens
it. The other shape, one page with no tabs, is drawn once in `settings-icloud-storage.png`: nothing to hunt for, but
about 1,200 pt of form in a window a laptop shows 700 of.

### Where each feature lives

| # | Today (code) | New | Frame |
|---|---|---|---|
| S1 | `Settings` scene, `TabView` fixed at 520 by 440, tabs General, Hotkey, Paste, iCloud, Storage, Recently Deleted (`MacSettingsView`) | Tabs General, Clipboard, iCloud, Storage; 500 wide; the window takes each pane's height and scrolls past 640 | every S frame |
| S2 | Paste tab shows a "!" badge while Paste Directly is on and Accessibility is not granted, checked every 1.5 s | The same badge and rule on the Clipboard tab | S-12 |
| S3 | `.cutlingShowRecentlyDeleted` (posted by the picker) selects the Recently Deleted tab | It opens the Recently Deleted window | R-01 |
| S4 | Opened through `AppActivationManager.showWindow` (regular policy, lifted, popover dismissed) | Unchanged | |
| S5 | Debug: `SNAPSHOT_SETTINGS_TAB` takes `hotkey`, `sync`, `paste` | Takes `general`, `clipboard`, `icloud`, `storage`; the three old names keep working (`hotkey` opens General) | |
| S6 | An SF Symbol before every row's name | None on rows; a tile on the row a pane is about | S-10, S-20 |

**General**

| # | Today (code) | New | Frame |
|---|---|---|---|
| G1 | "Cutling" section, App Store build only (`MacUnlockSettingsSection`): "Free Cutlings", "n of 5", a progress bar, Restore Purchases ("Restoring…" while it runs), Unlock Cutling…, footer "One purchase unlocks…" | The first card: a tile, the same words, five segments for the five free cutlings, the same two buttons | S-01 |
| G2 | Unlocked: "Cutling Unlocked" with a seal; the footer says whether it was bought early or unlocked on this Apple Account | One row with a tile; the sentence under the name | S-02, S-04 |
| G3 | Alert "Purchase Didn't Go Through" when a restore or purchase fails | The system alert, unchanged | U-06 |
| G4 | Hotkey tab: "Show picker", the shortcut in a monospaced box, Record, Reset (`HotkeyRecorderView`) | First card of General (second on the App Store build, under G1): "Show Cutling" and a field with the shortcut as keycaps. Click the field to record. Reset shows only when the shortcut is not ⇧⌘V | S-01, S-06 |
| G5 | Recording: "Press a key combination…", a green border, Cancel (Esc). A chord needs ⌘, ⌥ or ⌃ | The same words in the field with a green ring; Esc or the x cancels; same rule | S-04 |
| G6 | A chord another app owns: the field snaps back and the Mac beeps | The same, and the row says "Another app uses that shortcut. Cutling kept ⇧⌘V." for four seconds (new) | S-05 |
| G7 | Footer: summon the picker from anywhere; if it does not fire, check System Settings for a collision | "Opens Cutling beside the pointer, from any app." The collision advice becomes the field's tooltip | S-01 |
| G8 | "Launch Cutling at login", read back from `SMAppService` after each change so a refusal shows | Same switch and read-back. When macOS holds the item for approval the row says so (new) | S-01, S-02 |
| G9 | Button "Open Login Items in System Settings…" | The link "Login Items…" at the end of the row's sentence | S-01 |
| G10 | "Show menu bar icon" with a footer about the hotkey | Same switch; the sentence names the person's own shortcut | S-01 |
| G11 | "Auto-detect input types" with its footer | Same switch and sentence, a card of its own | S-01 |
| G12 | Updates, direct-download build only: "Check for updates automatically", Check for Updates… (`UpdaterController`) | An Updates card: the switch, and the version beside the button (the version is new) | S-03 |
| G13 | Help & Tips: Show Welcome Again, Reset Tips (`Tips.resetDatastore`) | Two rows: "Welcome to Cutling" with Show Again, "Tips" with Reset | S-01 |

**Clipboard** (today's Paste tab and three sections of General)

| # | Today (code) | New | Frame |
|---|---|---|---|
| C1 | "Paste directly into other apps"; turning it on asks for Accessibility if it is not granted | The pane's first row, with its tile; same behaviour | S-10 |
| C2 | A footer of four sentences on what direct paste does | Two sentences, naming the person's shortcut | S-10 |
| C3 | When on, a Permission section: "Accessibility access" with a green or orange shield and Granted or Not granted | A row under the switch: a check and Granted, or a triangle and Not granted | S-11, S-12 |
| C4 | Grant Access… (asks, then opens System Settings) while not granted | Same button, green | S-12 |
| C5 | "Show Cutling.app in Finder", always shown while Paste Directly is on | Shown only while access is missing: it exists to drag the app into the Accessibility list | S-12 |
| C6 | Footer: what Accessibility is used for | The row's sentence, same words | S-11 |
| C7 | A note for debug builds on re-granting after each rebuild | The same note under the buttons, debug builds only (not drawn) | |
| C8 | "Always paste plain text" (App Group key, read by the keyboard too) with its footer | A card of its own, same words | S-10 |
| C9 | "Capture clipboard history" with its footer | A card of its own, same words | S-10 |
| C10 | "When saving images": a menu of Ask each time and Save to folder. Choosing the folder option with none set opens the folder chooser; cancelling goes back to Ask each time | One pop-up: Ask each time, the chosen folder, Change Folder…. Same rule on cancel | S-10, S-13 |
| C11 | A Folder row with the path, cut in the middle, the whole path as its tooltip | The pop-up shows the folder's name and glyph; the tooltip is the whole path | S-11 |
| C12 | Change Folder… as a button | A menu item | S-13 |

**iCloud**

| # | Today (code) | New | Frame |
|---|---|---|---|
| I1 | "iCloud Sync" starts and stops sync at once | Same, with a tile | S-20, S-21 |
| I2 | Status, when on: a spinner and "Syncing…", or a green check and "Up to date" | Same row | S-21, S-22 |
| I3 | Footer: saved cutlings sync, history stays on this Mac | The row's sentence | S-20 |

**Storage**

| # | Today (code) | New | Frame |
|---|---|---|---|
| T1 | Saved Cutlings: Text n / 5,000, Images n / 500, Total n / 5,500 | Same three rows | S-30 |
| T2 | Clipboard History: Entries n / 50 and Clear History, which clears on one click and is off when empty | Same row. The first click arms it ("Clear History?"), the second clears, as in the picker (new) | S-30, S-31 |
| T3 | Image Storage on Disk: sizes for saved cutlings, clipboard history, recently deleted; a bold total; measured off the main thread | One bar with a legend, the total in the header, measured the same way | S-30 |
| T4 | Orphaned files in orange with Clean Up Orphaned Files, only when there are some | A fourth segment, and a row with its size and the button, only when there are some | S-31 |
| T5 | A footer on where image files live | One sentence in the card | S-30 |
| T6 | Nothing stored: every size reads Zero KB | An empty bar and "No images stored" | S-32 |
| T7 | Recently Deleted is the sixth tab | A row with a red tile, the count, and Open | S-30 |

## Recently Deleted

**The job:** get back a cutling deleted by mistake, or make one gone for good.

**What is wrong today.** It is a pane of Settings, so it is as wide as Settings (520 pt) for rows that need half of
that, and it is reached through a notification that flips a tab. Rows are form rows with two bordered buttons each.
Empty All sits in a card of its own under the list.

**The shape.** Its own window, 400 by 520, the width of the picker, drawn as the picker's list. The first row is
selected: Return recovers it. Hovering a row shows Recover and Delete as round buttons. The More button holds Delete
All….

| # | Today (code) | New | Frame |
|---|---|---|---|
| R1 | `RecentlyDeletedTab`: a list of `store.recentlyDeleted`, header "Deleted cutlings" and the count | A window titled Recently Deleted with the count beside the title | R-01 |
| R2 | Row: symbol in the cutling's colour, name, one line of text ("Empty" for none, "Image" for a picture) | The picker's row: a colour tile, the name, the line. A picture fills the tile | R-01 |
| R3 | "n days left" or "1 day left", orange at three days or fewer | At the right of the row; at three or fewer it is amber, bold and has a clock | R-01 |
| R4 | Restore; at the free limit the unlock window opens first and the cutling is restored when it unlocks | Recover: Return on the selected row, the round button on hover, the row's menu. Same rule at the limit. The word is the iPhone's (today's Mac says Restore, which also names Restore Purchases) | R-01 |
| R5 | Delete, then "Delete this cutling forever?" with the cutling's name, Delete Forever, Cancel | The round trash on hover, ⌘⌫, the row's menu; the same confirm | R-03 |
| R6 | Empty All in its own card, then "Permanently delete all recently deleted cutlings?", "This cannot be undone." | More, Delete All…; the same confirm | R-02, R-04 |
| R7 | Footer: 30 days, and iCloud syncs deletions | The line under the title | R-01 |
| R8 | Empty: a trash and "No recently deleted cutlings" | The same, as `ContentUnavailableView`, with the 30-day line | R-05 |
| R9 | The "Undo deletes" tip after the first delete, on the picker's trash | Unchanged in the picker (its More button) | |
| R10 | Reached from the picker's trash icon | From the picker's More menu and from Settings, Storage. It is a `Window` scene, so it is in the Window menu too | |

## The editor

**The job:** write or fix one cutling: its text first, then what it is called, how it looks, and when it is offered or
removed.

**What is wrong today.** It is the iPhone's form in a 520 pt window: seven grouped sections that scroll, with the
text, the thing being edited, in a 120 pt box in the middle of them. Changing the icon opens a sheet and the colour is
a separate well. Five input types take five rows. Save is a check mark in the title bar with no Cancel beside it, and
Delete is the last thing in the scroll. On the Mac, Ask Each Time is an alert with two text fields.

**The shape.** One window, nothing scrolls. On top: the cutling's tile (its icon and colour, and the button that
changes both) and its name. In the middle: the text, which takes whatever height the window has, with Add Variable,
Paste, the format and the count on a strip at its foot. Under it: one card with Suggest for Input Types and
Auto-Delete. At the foot: Delete Cutling on the left, Cancel and Save on the right.

| # | Today (code) | New | Frame |
|---|---|---|---|
| E1 | Scenes `addText`, `addImage` (single windows whose state is wiped on close) and `editCutling` (a window per cutling), 480 by 520 (`MacApp`) | Same scenes; 460 by 596, resizable, 420 by 480 at least | E-01 |
| E2 | Title bar says "New" or "Edit" (`navigationTitle`) | It says the window's name: Edit Cutling, New Text Cutling, New Image Cutling | E-01, E-02 |
| E3 | Undo and Redo in the title bar, each on only when there is something to undo or redo; changes within half a second undo as one | Same buttons in one capsule; same rules | E-01, E-03 |
| E4 | Save: a green check in the title bar on macOS 26 and later, off until there is a name and text (or a picture) | Save at the bottom right, ⌘S or ⌘Return, same rule | E-01, E-02 |
| E5 | No Cancel: the red close button throws the draft away | Cancel beside Save; Esc and the close button do the same (Cancel is new) | E-01 |
| E6 | After a save, the picker or popover it was opened from comes back (`cutlingDidSaveFromMacWindow`) | Unchanged | |
| E7 | Name field, "e.g. Email"; Return moves to the text | The field beside the tile; same placeholder and Return | E-02 |
| E8 | The name is suggested from what the text is (Email, URL…), numbered if taken, and from a link's page title; a spinner beside the Name header while the title loads; only while the person has not typed their own | Unchanged; the spinner sits at the end of the name field | E-11 |
| E9 | Icon section: the symbol in its colour and Change Icon, which opens a sheet (`IconPickerView`): search, eight categories, a grid; picking closes it | The tile is the button. One popover: colours, search, categories, grid. It stays open until clicked away, so icon and colour are set in one visit | E-09 |
| E10 | The icon follows the detected type until the person picks one | Unchanged | |
| E11 | Color: the system colour well (any colour) and an arrow back to the default | Thirteen swatches (the default green and the twelve named colours) and a wheel that opens the system colour panel. The default swatch is the way back | E-09 |
| E12 | A warning section when the text looks like a card number, private key, API key, token or recovery phrase | The same sentence with its triangle, under the text | E-07 |
| E13 | The text: a plain editor, or the native one when the text is formatted, is code, or has fill-ins; 120 to 450 pt tall | The middle of the window, as tall as the window allows | E-01 |
| E14 | Bold, italic, lists and links through the system's Format menu; variables are redrawn in the new style | Unchanged | E-07 |
| E15 | Variables draw as pills | Same | E-03 |
| E16 | Paste from Clipboard, off when the clipboard has no text or was just pasted; a formatted clipboard makes the cutling Formatted; one undo | "Paste" on the strip, the long name as its tooltip; same rules | E-01 |
| E17 | Add Variable (not for code): Ask Each Time, Today's Date, Time, Cursor Position, Clipboard Text, All Variables, under the heading "Filled in each time you use it" | The same menu in the same place | E-03 |
| E18 | Ask Each Time on the Mac: an alert, "Fill-in Field", with Name and "Choices (optional)" typed with commas | A popover with Name and a list of choices, the ticked one filled in first: the iPhone's editor (`FillInEditorForm`) | E-04 |
| E19 | All Variables: a sheet with a searchable, grouped list, each with a sample read now | A popover with the same list | E-05 |
| E20 | The date and time format editor exists (`FillInEditorForm`) but nothing on the Mac opens it: a pill cannot be clicked | Clicking a pill opens its editor in the same popover (new on the Mac; the date page is not drawn) | E-04 |
| E21 | Count "n / limit", orange within 500 of it; the limit is 10,000 or what is left of 5,000,000 | On the strip; amber and bold near the limit | E-01, E-08 |
| E22 | "Trimmed to fit n characters" with scissors after a paste was cut | Under the text | E-08 |
| E23 | A format chip when the text is not plain: Plain Text, Formatted, Code, with the language ("Code: Swift") | Same chip on the strip | E-06, E-07 |
| E24 | Code is detected on paste and on large edits, never while typing; switching format keeps what a reader sees | Unchanged | |
| E25 | Suggest for Input Types: Email, URL, Phone Number, Name, Address as five rows with ticks; a manual tick stops auto-detection for this cutling; a footer sentence | One row: the picked types as tags and a pop-up button. The list of five opens from it and stays open while ticking. Same sentence, same rule | E-01, E-10 |
| E26 | Auto-Delete; when on, Delete At with a date and time no earlier than now, and a sentence | Same row; the date sits beside the switch, the sentence under the name | E-16 |
| E27 | Delete Cutling, last in the form, on edits only: to Recently Deleted, window closes | Bottom left, edits only | E-01 |
| E28 | At a limit: "Limit Reached" with the reason; at the free limit the unlock window opens and the save runs when it unlocks | Unchanged | E-14 |
| E29 | A window whose cutling is gone: grey "Cutling not found", 320 by 160 | The same words as an empty state with one more line and Close | E-15 |
| E30 | Image: Name, "e.g. Signature, QR Code" | Same field beside a tile that shows the picture | E-12 |
| E31 | Image: the picture fitted in the form, or a grey box with "No image selected" | A well that takes the middle of the window | E-12, E-13 |
| E32 | Image: Photos Library, Choose File, Paste from Clipboard (GIF, PNG and JPEG are kept as they are) | The same three under the well; the picture's pixel size beside them | E-12, E-13 |
| E33 | Image: Auto-Delete, Delete Cutling, Save off until there is a name and a picture | Same | E-12 |

## Welcome

**The job:** learn where Cutling is and how to open it, and make the choices it needs, in under a minute.

**What is wrong today.** Five pages, three of them one idea each with a paragraph: a drawn menu bar with an arrow
that bounces, three keycaps, a cloud. The keycaps are always ⇧ ⌘ V, whatever the person's shortcut is. The last page
is titled "Almost there" over rows in bordered boxes.

**The shape.** Two pages in the iPhone guide's layout. Page one: the icon, the name, three rows (it lives in the menu
bar, press the shortcut from any app, save what you reuse). Page two: the choices on one card, each a row with a
switch or a button. The real pointing at the menu bar icon is the hint's job, a second later.

| # | Today (code) | New | Frame |
|---|---|---|---|
| W1 | `Window` "Welcome to Cutling", no title bar, 520 by 460, placed a little above centre, shown at launch until `hasOnboarded`, reopened from Settings | Same scene and rules; 480 by 600 | W-01 |
| W2 | Five pages that slide, five dots, Back (←), Continue, Next, Get Started (Return) | Two pages that slide; Continue, then Back and Get Started; same keys; no dots | W-01, W-02 |
| W3 | Page 1: the icon at 128 pt, "Welcome to Cutling", "Your clipboard, organised.", a paragraph, an entrance with blur and scale | The icon at 88 pt, the same two lines; the paragraph is the third row; the entrance without the blur | W-01 |
| W4 | Page 2: a drawn menu bar with the icon ringed, a bouncing arrow, "Look up. Cutling lives in your menu bar", a paragraph | Row 1, with the paragraph's words | W-01 |
| W5 | Page 3: keycaps ⇧ ⌘ V, "Summon Cutling from anywhere", a paragraph, "Rebind it later in Settings → Hotkey." | Row 2: "Press ⇧ ⌘ V from any app", drawn from the person's own shortcut | W-01 |
| W6 | Page 4: a cloud, "Sync Across Devices", "Enable iCloud Sync" (starts sync at once), "You can change this later in Settings → iCloud." | Page two, row 1; same behaviour | W-02 |
| W7 | Page 5: "Almost there", or "You're all set" once access is granted; Launch at login (read back live); Accessibility access with Grant, which turns Paste Directly on, asks and opens System Settings, and becomes a check when granted; checked every 1.5 s | Page two, rows 2 and 3; same behaviour, same titles | W-02, W-03 |
| W8 | Direct-download build: a row for Automatic updates, and other wording for the lead sentence | A fourth row; one lead sentence for both builds | W-04 |
| W9 | Get Started sets `hasOnboarded`, closes the window and shows the hint | Unchanged | H-01 |

## Unlock

**The job:** decide whether to pay once to keep saving, knowing what is kept either way.

The ask and its celebration were designed and approved three days ago ([../unlock/README.md](../unlock/README.md)).
They are kept: the same tiles, words, buttons, clock and end. What changes is what makes the window look unlike the
picker beside it.

| # | Today (code) | New | Frame |
|---|---|---|---|
| U1 | An `NSWindow` of its own, 480 wide, clear title bar, moved by its background, as tall as the ask for the whole moment (`MacUnlockWindow`) | Same window; the picker's glass in place of `underPageBackgroundColor` | U-01 |
| U2 | Hero: the person's first five cutlings as white tiles with coloured symbols, the sixth (what is waiting, or +), dashed spare slots, a bracket and "5 free" | Same hero; the tiles are the picker's (filled, white symbol) | U-01, U-02 |
| U3 | "Keep Saving" and a line that depends on how many are used | Same | U-01, U-02 |
| U4 | Three rows: Room for 5,000; iPhone, iPad and Mac; Pay Once | Same | U-01 |
| U5 | Footer on a grey strip under a hairline: Restore Purchases, Not Now, Unlock for the price (Return); Esc closes | Same three controls on the glass, no strip, no hairline | U-01 |
| U6 | While buying or restoring the other controls dim; "Restoring…"; a failed purchase shows an alert | Same; a spinner in the button while buying (new) | U-03, U-06 |
| U7 | The moment: tiles fly into a room of slots, "It's All Yours", thanks or "Welcome back", Done or Continue; a click jumps to the end; Reduce Motion; VoiceOver is told | Unchanged (`UnlockMotion`, `UnlockStage`) | U-04, U-05 |
| U8 | What waits is saved the moment the unlock arrives; Continue opens the add window | Unchanged | |

## Menu bar hint

**The job:** show a person who has just finished the welcome where the icon is.

| # | Today (code) | New | Frame |
|---|---|---|---|
| N1 | Shown once: after Get Started, or 1.5 s after launch for someone onboarded who has never opened the popover. It waits up to 2 s for the status item; with none it opens the picker instead | Unchanged | |
| N2 | A borderless panel that never takes focus, above everything, on every Space, under the icon and kept 8 pt inside the screen | Same panel and placement | H-01 |
| N3 | An arrow glyph inside the card that bobs for ever, "Cutling is up here", a sentence with the shortcut, an x | A beak on the card's top edge under the icon's middle (it follows the icon when the card is held at the screen's edge); a tile; the same words with the shortcut as keycaps; an x. It settles once and holds still | H-01 |
| N4 | A click opens the popover and retires the hint; the x retires it; it leaves after 10 s; opening the popover retires it | Unchanged | |
| N5 | 320 wide, opaque, radius 12 | 304 wide, glass, radius 18: the picker's tip | H-01 |

## New, for the owner's yes or no

None of these exists today. Each can be dropped without touching the rest.

1. Cancel in the editor, and Save by ⌘S.
2. Clicking a variable pill opens its editor on the Mac.
3. Clear History in Settings asks once.
4. The row that says a shortcut was refused, and the row that says macOS is holding the login item.
5. Recently Deleted is driven by the keyboard (↑ ↓, Return recovers, ⌘⌫ deletes).
6. Dropping an image file on the image editor's well.
7. The version beside Check for Updates….
8. Show Cutling.app in Finder only while access is missing.

## Choices the owner may want reversed

- **Four tabs and not one page.** The one-page shape is drawn; it trades tabs for scrolling.
- **"Recover" for "Restore"** in Recently Deleted, after the iPhone.
- **"Show Cutling" for "Show picker"**, and the pane called Clipboard. Welcome's "Settings → Hotkey" and "Settings →
  Paste" lines go, since page two says the choices can be changed in Settings.
- **Swatches for the colour well.** Any colour is still one click away through the wheel.
- **The unlock hero's filled tiles.** `UnlockStage` is shared with the iPhone, whose tiles stay white; the Mac's fill
  is a style the stage takes. If the two should match, the Mac keeps white tiles and only the surface changes.
- **Welcome in two pages.** The drawn menu bar and the big keycaps go.

## What it learned from

[research.md](research.md) has a line for each. Six panes of System Settings on macOS 27.2.1 were captured on this Mac
for this job (`~/Shared/inspo/cutling-mac-windows/shots/`); the rest are the picker's saved references and Cutling's
own earlier screens.

| Reference | What these windows took |
|---|---|
| System Settings, Spotlight pane | A tile on the row a pane is about; explanations inside the card; a link at the end of a sentence; buttons on the right |
| System Settings, Storage pane | One bar with a legend and the total in the header |
| System Settings, Login Items, Keyboard and Menu Bar panes | Status as glyph and word; the pop-up's shape; sentence-case rows without leading symbols |
| Mail's toolbar in macOS 27 | Undo and Redo in one capsule |
| macOS 27 document windows and the Siri panel | Paper for windows you work in, glass for what floats |
| Raycast snippets | The whole text in view; keys on every act |
| Cutling's unlock ask, iPhone setup guide and fill-in editor | Kept, or brought to the Mac as they are |
| Picker A | Every shared size and colour |

## How it maps to the code

Read this session: every file under `Cutling/Mac/`, `TextDetailView`, `ImageDetailView`, `IconPickerView`,
`InputTypePickerSection`, `ExpirationPicker`, `FillInSheets`, `FillInKinds`, `LimitAlert`, the Mac half of
`CodeTextEditor`, `PurchaseManager`, and the parts of `CutlingStore` these call. Nothing below was compiled.
`RecentlyDeletedView.swift` and `PreferencesView.swift` are not built for the Mac (`#if !os(macOS)`).

- **Shared parts first.** A small `Cutling/Mac/MacDesign.swift`: the tile (one view for 28, 30, 40 and 44 pt, which
  the picker's rows use too), the capsule button styles, the keycap, the glass surface with its fallback. The glass is
  the same decision as the picker's (`glassEffect` on macOS 26 and later behind `#available`, a material below; names
  to confirm in the SDK's interface before use). CLAUDE.md gives the Mac floor as 14.0; `project.pbxproj` says 14.6
  and 15.0.
- **Settings** stays `Settings { TabView }` so the system draws the tabs and sizes the window. `MacSettingsTab` loses
  `hotkey`, `paste` and `recentlyDeleted` and gains `clipboard`; the fixed `.frame(width: 520, height: 440)` becomes a
  width of 500 with each pane sizing itself. Panes stay `Form` with `.formStyle(.grouped)`: the cards and hairlines
  are the system's. Footers become the second line of each row's label (`VStack` of title and caption text, or
  `LabeledContent`). The trust timer and the badge move with the Paste tab's content to the Clipboard pane.
- **Shortcut recorder.** `HotkeyRecorderView` keeps its monitor, its modifier rule and `GlobalHotkey.set`. The box
  becomes the button; Record goes; Reset is shown when `combo != .default`. The refused branch sets a flag that the
  row reads for four seconds. `HotkeyCombo` gains the keys as an array for keycaps (today `displayString` joins them).
- **Login row.** `LaunchAtLoginService` gains a read of `SMAppService.mainApp.status == .requiresApproval`.
- **Image folder pop-up.** One `Picker` whose tags are ask, folder and a third that runs
  `ImageSaveService.chooseFolder()` and then selects folder or falls back, which is today's `onChange` logic.
- **Storage.** `DiskUsageBreakdown`, `measure` and `cleanOrphans` are kept. The bar is a `Canvas` or an `HStack` of
  four rectangles sized by the four numbers. `store.clearHistory()` sits behind the armed state.
- **Recently Deleted** becomes `Window("Recently Deleted", id: "recentlyDeleted")` in `MacApp`, built from
  `RecentlyDeletedTab`'s logic (`restore` with the unlock rule, the two `confirmationDialog`s) and the picker's row.
  The notification's receiver calls `openWindow(id:)` through `AppActivationManager.showWindow`. The window is titled,
  so `hasUserFacingWindow` already counts it. Arrow keys and Return follow whatever the picker's build proves for its
  own list.
- **Editor.** `TextDetailView` and `ImageDetailView` are shared with iOS. The Mac branch of `page` (today
  `NavigationStack { formContent }`) becomes a Mac layout that reads the same `@State`: the functions that hold the
  behaviour (`saveAndDismiss`, `runAutoDetect`, `changeFormat`, `pasteFromClipboard`, `insertPlaceholder`,
  `detectCodeFormat`, the `onChange(of: value)` limit rules) are not touched, and `formContent` stays the iOS layout.
  The icon sheet becomes `.popover` on the tile showing `IconPickerView`'s grid with a swatch row over it;
  `ColorPicker` stays reachable as the wheel. `fillInSheets` gets a Mac variant that presents `FillInPicker` and
  `FillInEditorForm` in popovers; `askingFieldName` and its alert go. A click on a pill needs the Mac
  `NSTextViewDelegate` to answer `textView(_:clickedOn:in:at:)` for `FillInAttachment` and call `onEditPill`, as the
  iOS coordinator does. The three scenes take `.defaultSize(width: 460, height: 596)` and a minimum size.
- **Welcome.** `WelcomeView` keeps `finish`, the poll timer and every binding. `totalSteps` becomes 2; `StepWelcome`
  gains the rows; `StepMenuBar`, `StepHotkey` and their mock views go; `StepiCloud` and `StepAccessibility` become
  rows of one card (`PermissionRow` already is one).
- **Unlock.** `MacUnlockView.window` changes its background and its footer's background and divider; nothing in the
  moment changes. The tiles' fill is a style on `UnlockStage` (shared), default white.
- **Hint.** `MenuBarHintView` only: the arrow glyph and its `pulse` go, a beak shape is drawn at
  `arrowCenterX`, which the controller already computes; when the panel is clamped the controller passes the icon's
  offset so the beak moves. On this Mac (macOS 27.2.1) the snapshot build's status item did not appear in the
  process's window list, yet the hint did show under the icon after Get Started; the `NSStatusBarWindow` lookup is
  worth a check on 27 before it is relied on.
- **Strings.** `mocks/check.mjs` reads `en.lproj/Localizable.strings`: of 188 strings drawn, 154 are keys there. Of
  the 34 others, eight are words today's code already shows (`Add Variable`, `All Variables`, `Choices`,
  `Add Choice`, the two counts, "Trimmed to fit…", "The ticked choice…"), one is the system's (Search), one belongs to
  the one-page alternative, and 24 are new copy for all 76 languages.
- **Capture hooks** for the build's proof shots: `-SNAPSHOT_SCREEN` gains `welcome`, `deleted`, `newText`, `newImage`
  and `editImage`; `-SNAPSHOT_SETTINGS_TAB` takes the four new names. Today those windows were reached by pressing
  the Window menu and buttons through Accessibility (`mocks/capture/`).
- **Not touched:** `GlobalHotkey`, `PasteService`, `PasteboardMonitor`, `CutlingStore`, `PurchaseManager`,
  `UnlockMotion`, `AppActivationManager` (beyond the notification's receiver), the picker.

## Files

- `mocks/spec.json`: every size, colour, string, the rows of each Settings pane, the seed data, the timings and the 50
  frames. It inherits the picker's tokens and colours. `mocks/windows.css` and `windows.js` draw from it and hold no
  value of their own.
- `mocks/check.mjs`: fails on a size or colour in the drawing code that neither file has, a string or symbol that is
  named and missing, or text under 4.5:1 on its surface. Its output on this tree (`mocks/out/check.txt`):

  ```
  strings: 188 drawn, 154 already keys in en.lproj/Localizable.strings, 34 not in that file:
    (the 34, listed in out/check.txt)
  contrast: lowest text ratio 4.62:1 (dark dangerText on an alert's red button over rgb(255,255,255); floor 4.5:1)
  frames: 50, each light and dark; variables used 403, defined 486; symbols 85
  OK: every size, colour, variable, string and symbol the windows draw is in spec.json
  ```

- `mocks/build.mjs` renders the frames to `mocks/out/`; `mocks/sheet.mjs` writes the before-and-after pictures.
- `mocks/today/`: today's windows, 78 captures. `mocks/capture/cap.py` shot them: flags open a window, `ax.swift`
  presses tabs and buttons through Accessibility without taking focus, windows it opens are moved off the screen.
- `mocks/scene.*`: wallpaper, the menu bar strip and the drawings for image cutlings. Scenery, not checked.

## Not done, not verified

- Nothing is built, and no Swift was compiled or run for this page.
- The glass and the system's own parts (tabs, form cards, alerts, pop-up buttons) are drawn in a browser from this
  Mac's macOS 27 windows. A build decides how they really look, and with Reduce Transparency and Increase Contrast.
- Twenty-five of the 50 states have no capture of today's app; each picture says why. The direct-download build was not built,
  so its Updates section and its welcome row are drawn from the code.
- Today's captures are from the build of 09:24, which is older than the tree in places (its unlock window says "Keep
  Saving Cutlings"; the tree says "Keep Saving"). The new side follows the tree.
- Right-to-left, the 76 languages and long strings are stated in the cards and not drawn.
- The date and time editor for a variable, the row menu in Recently Deleted and the debug note on the Clipboard pane
  are described and not drawn.
- Capturing had three side effects on this Mac, all in the app's own state: the welcome's Get Started was pressed
  twice to bring up the hint, which writes `hasOnboarded = true` to the app's preferences; the unlock captures used
  `-UnlockAsNewUser`, which records "not unlocked" in the App Group until the next run, and the last run of each set
  recorded it unlocked again (checked: Settings reads Unlocked); and a few cutlings were deleted in the throwaway
  snapshot store. System Settings was opened hidden for the reference pictures and quit.
