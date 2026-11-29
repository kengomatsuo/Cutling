# Pinning: draft cards for direction A (waiting for the owner's pick)

Draft cards for the recommended direction, so a tester can write failing tests the day the owner picks A. If he
picks B or C, these are rewritten from that direction's frames; nothing is built before the pick. Sizes come from
`mocks/spec.json`; frames are in `~/Downloads/Claude/cutling-pinning/`. Contexts and Neighbours follow
`~/claude-house-rules/docs/design-questions.md` sections 1, 2, 5, 6 and 7.

## PIN-1 · A pin is one synced flag on a cutling

**Change.** `Cutling.pinned: Bool?` (nil = saved before pinning existed; read via `isPinned`). `CutlingStore.setPinned(_ pinned: Bool, for ids: Set<UUID>)`. One ordering rule, `Cutling.pinnedFirst(_:) -> (pinned: [Cutling], rest: [Cutling])`, stable by `sortOrder`, used by every list. CloudKit field `pinned` (Int64 0/1) in the three record builders behind `CloudKitSchema.writesPinnedField`; read optional in `cutling(from:)`; merged in `Cutling.merging`.

**Contexts:** data: 0, 1, 4, 30 and all 5,000 pinned, and a cutling decoded from JSON written before this field (reads as not pinned) · client: a 2.0 build without pinning on a second device saves a pinned cutling (the field survives, since records start from `lastKnownRecord`) · a record from that build read here keeps the local pin · iCloud off: pins stay local · processes: the keyboard and share extension load the same JSON (Darwin notification) · plan: pinning is free at any count, the free limit never counts pins.

**Neighbours:** unpin is the exit and writes 0, never removes the field · delete keeps the flag inside `DeletedCutling`, so Restore brings it back pinned; permanent delete drops it · Duplicate makes an unpinned copy · expiry purges a pinned cutling like any other · a new cutling from the keyboard, the share sheet, an App Intent or the text-replacement import is unpinned · pinning an already pinned cutling saves nothing and enqueues nothing · two devices: the later CloudKit write wins, and an explicit 0 from one device unpins on the other · Reorder's sort menu (Name, Text First, …) sorts inside each group because every list reads `pinnedFirst` · list closed: grid, keyboard, Mac picker; Shortcuts and Siri read the store's order too (`CutlingAppEntity.suggestedEntities` offers the first 10, `SearchCutlingsIntent` the first 25 matches), so both call `pinnedFirst` and pins lead there; Recently Deleted (n/a: shows deleted cutlings, no groups); widgets (n/a: the three controls list no cutlings).

**Acceptance criteria**
1. Pinning one cutling of 5,000 enqueues exactly one record for sync, and no `sortOrder` changes.
2. `lastModifiedDate` is unchanged by pin and unpin.
3. A Lists JSON file written without `pinned` decodes with every cutling unpinned and saves back without error.
4. A remote record with no `pinned` field merged onto a pinned local cutling leaves it pinned; one with `pinned = 0` unpins it.
5. Pinning a pinned cutling writes no file and enqueues nothing.
6. Delete then Restore returns the cutling pinned; Duplicate's copy is unpinned.
7. `pinnedFirst` keeps `sortOrder` inside each group, for an input already sorted and one reversed.
8. With 12 cutlings pinned, the Shortcuts picker's suggested cutlings are the first 10 pins.

## PIN-2 · The grid shows a Pinned group (iPhone and iPad)

**Mock:** `A-1-grid.png`, `A-5-ipad.png`, `A-6-folded.png`. **Proof:** the builder's iPhone and iPad screenshots of the seed in `spec.json` (`seed2`, pinned set `four`; iPad `seed1Pad`, set `seed1`) compared against those frames, with the table below filled with measured values.

| Part | Mock value | Built (measured) |
|---|---|---|
| "Pinned" / "Cutlings" header | 20 pt bold, #000, x 20 pt, line 25 pt | |
| Header to first card | 12 pt | |
| Last pinned card to "Cutlings" header | 24 pt | |
| Fold chevron | `chevron.down` / `chevron.right`, 15 pt semibold, #007350, centred 34 pt in from the last column's right edge (on the ••• centres) | |
| Folded count | 20 pt regular, #8A8A8E, 8 pt after "Pinned" | |
| Cards | unchanged: 140 pt, radius 24, spacing 12, padding 16, white on #F2F2F7 | |

**Contexts:** nothing pinned: no headers, the grid is today's pixel for pixel · iPhone portrait and landscape, iPad full, split and slide-over widths, iPhone Duo outer and inner screens (columns from `CardGrid`) · accessibility text sizes (one card per row on iPhone; headers grow with Dynamic Type) · right-to-left languages (headers and chevron mirror) · dark mode · search typed: one grid, pins first, no headers · Select mode: headers stay, selection spans both groups · Reorder mode: two groups (frame still to draw) · tutorial running: unchanged, the walkthrough's cards are not pinned · VoiceOver: headers carry the header trait; the chevron reads "Hide Pinned" / "Show Pinned".

**Neighbours:** fold state is per device (`@AppStorage`), not synced · pin and unpin move the card between groups with the grid's existing spring (0.35 s, bounce 0.2), opacity only under Reduce Motion · the last unpin removes both headers in the same animation · the scroll position stays on the card the person was looking at.

**Text field drawn:** the grid's search field, unchanged: on iPhone it rises above the keyboard as it does today. Android: n/a, Cutling has no Android app.

**Acceptance criteria**
1. With no cutling pinned, a screenshot of the grid equals today's for the same seed.
2. With pinned cutlings, the first header reads "Pinned", the pinned cards follow in `sortOrder`, then "Cutlings" and the rest.
3. Tapping the chevron hides the pinned cards, shows the count, and survives a relaunch; tapping again shows them.
4. With search text, no header shows and matching pinned cards come first.
5. Every value in the table above measures within 1 pt of the mock on iPhone and iPad.

## PIN-3 · Pin and Unpin in the long-press menu

**Mock:** `A-2-menu.png`. **Proof:** screenshot of the open menu on iPhone and iPad against the frame. The menu is the system's; only its items are specified.

**Change.** `CardView.cardContextMenu`: the `ControlGroup` holds Copy, Share and **Pin** (`pin.fill`); on a pinned card the third item is **Unpin** (`pin.slash.fill`). The rest of the menu is unchanged.

**Contexts:** text and image cards · rich cards (Copy as Plain Text still follows the top row) · Select mode and the tutorial: no menu, as today · iPad pointer right-click opens the same menu · VoiceOver: Pin/Unpin are also offered as custom actions on the card.

**Neighbours:** the menu closes, then the card moves (PIN-2) · there is no confirm: Unpin is the undo.

**Acceptance criteria**
1. Long-pressing an unpinned card shows Copy, Share, Pin in the top row; choosing Pin moves it under "Pinned".
2. Long-pressing a pinned card shows Unpin in the same place; choosing it moves the card back to its `sortOrder` place among the rest.
3. Edit, Duplicate, Get Info and Delete keep their order and wording.

## PIN-4 · The keyboard shows a Pinned section

**Mock:** `A-3-keyboard.png`, `A-7-mail.png`. **Proof:** before/after keyboard screenshots of the same seeded store on the same simulator (`keyboard-look-frozen`), plus a Face ID iPhone shot.

| Part | Mock value (the existing Suggestions part) | Built (measured) |
|---|---|---|
| Title row | "Pinned", 12 pt semibold, #7B7D81 on #DFE1E5, 6 pt above, 4 pt below, 10 pt from the edge; row 24.3 pt | |
| Keys | unchanged: 64 pt, radius 10, spacing 6, two columns on iPhone portrait | |
| Hairline after the section | 0.5 pt, rgba(60,60,67,0.2), inset 14 pt, cell 12.5 pt | |

**Change.** `KeyboardViewController.cutlingGrid`: `sections: [Suggestions, CutlingKeySection(title: Text("Pinned"), cutlings: pinned, dividerAfter: true), CutlingKeySection(cutlings: rest)]`. `CutlingKeyGrid` is not changed; it already shows a cutling once, in its first section.

**Contexts:** no pins: today's keyboard exactly · a field with Suggestions (email, URL, phone): Suggestions first, then Pinned · a word typed that matches a pinned name: it shows in Suggestions, not twice · iPhone landscape (120 pt grid) and iPad (240 pt grid) · fill-in screen open: unchanged, the grid is replaced as today · Full Access off: unchanged · memory: no new views per key, the cells are reused as today · VoiceOver reads "Pinned" as a header.

**Neighbours:** pinning in the app reaches an open keyboard through the existing Darwin notification · a pinned cutling that expires leaves the section like any key.

**Text fields drawn:** Messages' and Mail's fields belong to those apps; the keyboard is Cutling's, and its height and rows are unchanged. Android: n/a.

**Acceptance criteria**
1. With nothing pinned, before and after screenshots of the keyboard are identical.
2. With pins and no Suggestions, the grid's first row is the "Pinned" title, then the pinned keys in `sortOrder`, a hairline, then the rest.
3. In an email field, Suggestions come before Pinned, and a cutling in both shows once, under Suggestions.
4. Tapping a pinned key types it exactly as any key does (Inserted mark, fill-ins, formatting).

## PIN-5 · The Mac picker shows Pinned and offers Pin/Unpin

**Mock:** `A-4-mac.png`. **Proof:** the picker's screenshot (the snapshot run's `01_Picker` route) against the frame, with this table filled.

| Part | Mock value | Built (measured) |
|---|---|---|
| Section header | the existing `sectionHeader`: 11 pt semibold #808080, count 11 pt #B0B0B0, 22 pt tall, 12 pt side padding | |
| Rows | unchanged: 47 pt plus a 1 pt divider inset 42 | |
| Row menu | Copy, (Copy as Plain Text), **Pin** or **Unpin**, Edit…, Duplicate, divider, Delete | |

**Contexts:** the menu-bar popover and the ⌘⇧V panel (same view) · Saved tab with no pins: today's list · search text: the Saved section lists pins first, no inner header · History tab: unchanged, no Pin · the fill-in form open: unchanged · the window keeps its fixed height (420 pt content).

**Neighbours:** a pin made on the Mac reaches iPhone and iPad through PIN-1's sync · the popover reloads the store on open, as today.

**Text field drawn:** the picker's search field: a Mac has no on-screen keyboard (n/a); unchanged.

**Acceptance criteria**
1. Right-clicking a saved row shows Pin after Copy (and Copy as Plain Text); on a pinned row it shows Unpin.
2. With pins, the Saved tab shows "Pinned n" above the pinned rows and "Cutlings n" above the rest; with none, it shows no header.
3. History rows offer no Pin.

## PIN-6 · Words in every language

Pin, Unpin, Pinned (app, keyboard, Mac) and Cutlings (header) in all 76 `Localizable.strings` of each target that shows them, written in each language from the meaning (the term each language's Notes uses for its own Pinned is the reference), never translated from English; the Mac keys pass `check_mac_ui_strings.py`.

**Contexts:** the longest language's "Pinned" fits the keyboard's title row on one line at 12 pt; right-to-left languages. **Neighbours:** n/a: words only.

**Acceptance criteria:** every target that shows a new word has a key for it in all 76 locales; `check_mac_ui_strings.py` passes.
