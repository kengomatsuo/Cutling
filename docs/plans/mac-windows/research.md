# Mac windows (ASG272): references, compared

Read 29 November 2026. Pictures are in `~/Shared/inspo/cutling-mac-windows/shots/` (new this session) and
`~/Shared/inspo/cutling-mac-picker/shots/` (saved for the picker, looked at again for this job). Each line says what
the reference does, and what these windows took or left.

## macOS 27.2.1 on this Mac, captured first-hand

System Settings was opened hidden, read with `screencapture -l` and quit; the account sidebar was cropped out of every
picture. The windows were inactive when shot, so their switches draw grey.

| File | What it shows | Taken | Left |
|---|---|---|---|
| `pane-spotlight.png` | A pane opens with one card: a 28 pt tile, the subject's name, one sentence. Under it, cards of rows. A row's explanation sits inside its card in grey, under the row's name, and ends in a link ("About Search & Privacy…"). A row with a destructive or rare act has a push button on the right whose label ends in an ellipsis. | The whole pattern for Settings: explanations inside the card and not as footers; the leading tile on the row a pane is about; the trailing link ("Login Items…"); buttons on the right. | The tile on every pane: General has no single subject, so it opens with the shortcut. |
| `pane-storage.png` | Storage as one bar of coloured segments with a legend, the total in the card's header, then rows with a size on the right and a button where there is something to do. | Image Storage on Disk as a bar and legend with the total in the header; Orphaned files as a row with its button only when there are some. | The per-app list: Cutling has four kinds of image, which the legend already names. |
| `pane-login.png` | Rows of a tile, a name and a grey status line, with a switch at the end; a status line carries a coloured dot and words. | Status as glyph and words together, never colour alone (Accessibility: Granted / Not granted; iCloud: Up to date / Syncing…). | The table with + and − under it. |
| `pane-keyboard.png` | 38 pt rows; a value with a round up-and-down chevron for a pop-up; sentence-case row names under Title Case headers; "Keyboard Shortcuts…" as a button. | Row height, the pop-up's shape (When saving images), and the case of every label: rows stay in sentence case, as today's strings already are, headers in Title Case. | Sliders. |
| `pane-menubar.png` | "Show menu bar background" and its neighbours are plain switch rows with no glyph before the name. | Rows without leading SF Symbols (today every Cutling row has one). | — |
| `pane-accessibility.png` | The list a person lands on after Grant Access…: apps with a switch, Cutling among them. | Confirms where Grant Access… sends people and why Show in Finder helps only while access is missing (the app has to be in this list). | — |

## macOS 27, press pictures saved for the picker

| File | What it shows | Taken |
|---|---|---|
| `macos27-macstories-3.png` | Mail's toolbar: related buttons share one glass capsule (reply, reply all, forward), single buttons are round. | Undo and Redo share one capsule in the editor's title bar. |
| `macos27-macstories-1.png` | A document window stays an opaque sheet of paper; glass is for what floats over it (the Siri panel, toolbars). | Settings and the editor are opaque windows with glass controls; the windows that float for a moment (Recently Deleted, Welcome, Unlock, the hint) take the picker's glass. |
| `macos27-macstories-2.png` | The Siri window: rounded cards in a sidebar, round buttons, one large radius. | The window radius (20) and the round More button on Recently Deleted. |
| `spotlight-clipboard-tahoe.jpg`, `spotlight-action-tahoe.jpg` | The lists picker A learned from (not opened again this session; read from the picker's `research.md`). | Recently Deleted is the same list: rows without hairlines, a rounded selection, Return acts, the act named on the selected row. |

## The same trade

| File | What it shows | Taken | Left |
|---|---|---|---|
| `raycast-snippets.png` | Raycast's snippets: a list on the left, the whole text on the right, and an action menu where every act carries its keys (Paste ↩, Pin ⇧⌘P, Edit ⌘E, Duplicate ⌘D). | Keys on every act in Recently Deleted (Return recovers, ⌘⌫ deletes); the whole text always in view in the editor. | The second pane: an editor window holds one cutling, so there is no list to keep beside it. |

## Cutling's own earlier screens for the same jobs

| Where | What it does | Taken |
|---|---|---|
| `docs/plans/unlock/mac.png`, `README.md` | The unlock ask: the person's five tiles, a sixth waiting, three rows, Restore on the left. Designed and approved on 26 November. | Kept whole. Only the surface, the tiles' fill and the footer strip change. |
| iPhone setup guide (`AppleSheet.swift`, `SetupPages.swift`) | One layout for every onboarding page: icon, title, a few rows of glyph, name and sentence, one button. | The Mac's welcome is that layout in a window: two pages, rows with tinted glyphs, one green button. |
| iPhone fill-in editor (`FillInSheets.swift`) | Ask Each Time as a form: Name, a list of choices, the ticked one filled in first. A tapped pill opens it. | The Mac gets the same editor in a popover in place of an alert with two text fields, and a clicked pill opens it. |
| Picker A (`docs/plans/mac-picker/`) | 30 pt colour tiles, 48 pt two-line rows, rounded selection in green with dark text, round glass buttons, a capsule field, menus without symbols, a bar that never moves the list. | The tokens themselves: `mocks/spec.json` inherits the picker's file, so a tile or a row here is the picker's. |

## Not looked at

No web search was run for this job and nothing was downloaded: the platform's own windows on this Mac and the
references already saved answered the questions. Apple's Passwords, Reminders and Notes were not opened (they hold the
owner's own data); what this page says about app Settings with and without tabs comes from the System Settings panes
above and from the picker's research, not from those apps.
