# Shortcuts teaching for Cutling 2.0: build spec

Card REL-66. Written 2026-12-04 from the research in
[docs/research/onboarding/shortcuts-teaching.md](../../research/onboarding/shortcuts-teaching.md) ("row N" below is a row of
its ledger, `shortcuts-teaching/notes.md`). Not approved yet: the owner picks from the images first. Nothing in the app has
been changed.

## What is delivered

| What | Where |
|---|---|
| Mocks, every screen whole, light and dark, 28 images | `~/Downloads/Claude/cutling-shortcuts-teaching/` |
| Start here: one sheet of where a person meets each piece | `00-where-each-piece-appears-light.png`, `-dark.png` in that folder |
| Data file: every word, size, colour, symbol, storage key and show rule | [shortcuts-teaching/spec.json](shortcuts-teaching/spec.json) |
| The mock, drawn only from that file | [shortcuts-teaching/mock.html](shortcuts-teaching/mock.html) |
| Check script | [shortcuts-teaching/check.mjs](shortcuts-teaching/check.mjs) |
| Renderer | [shortcuts-teaching/render.mjs](shortcuts-teaching/render.mjs) |
| Symbols the mock draws with | `shortcuts-teaching/sym/` |

`node render.mjs <folder>` redraws every image. `node check.mjs --images <folder> --doc ../shortcuts-teaching.md` prints any
number or sentence the mock or this page's value tables hold that `spec.json` lacks. Its output on 2026-12-04 is at the end
of this page.

`spec.json` is the source. Where this page and the file disagree, the file wins and this page is wrong.

`.gitignore` keeps only the `.md` files under `docs/plans/`, so the `shortcuts-teaching/` folder is on this Mac's disk and in no
commit. Whoever commits this page adds the folder with `git add -f`, as `docs/plans/imessage/mocks/` was.

## The design in one paragraph

Cutling's shortcuts need no setup, so the teaching is "say this" or "type this", shown where the person has just done the
same thing by hand (Apple's stated placement, rows 1, 29, 30). One shortcut is taught first, Add from Clipboard, because it
is the one a person repeats. The feature gets a home, a Shortcuts page built from `AppleSheetPage`, which shows that one
shortcut with its phrase set large, the ways to run it, the other nine, and Apple's own link last (Halide's order, rows 4
to 6). The page knows when the shortcut has been run and says so, the way the setup guide's Try It page knows when the
keyboard typed. The only real setup, the Action button, has its own three-step guide (Spokenly's format, rows 45, 46, 55),
shown only on iPhones that have the button.

## Where a person meets each piece

| Step | When | Screen | Image |
|---|---|---|---|
| 1 | During setup | E1 Setup guide row | `10-setup-guide-row` |
| 2 | The first three times they paste by hand into a new cutling | A1 Tip at the save | `01-tip-at-save` |
| 3 | On a cutling they open, from the fourth time an editor opens | A2 Tip on a cutling | `02-tip-on-a-cutling` |
| 4 | Any time, in Keyboard settings | B1 Settings entry | `03-settings-entry` |
| 5 | From that row | C1 to C4 Shortcuts page | `04` to `07` |
| 6 | From Set It Up on the page, iPhones with an Action button | D1, D2 Action Button guide | `08`, `09` |
| 7 | When the shortcut runs and nothing new was copied | F1, F2 banner | `11`, `12` |
| iPad | The page in the form sheet, no Action Button row | G1 | `13-shortcuts-page-ipad` |

## Decisions, and what is left out

| Decision | Why |
|---|---|
| The Siri tip leaves Keyboard settings | A tip belongs beside the action it repeats (rows 1, 30, 40). Settings gets a row that opens the page instead |
| Search is always taught beside Siri | People will not talk to a phone in public; "swipe down and type Cutling" is silent (rows 31, 36) |
| No button on the hero. The page marks the shortcut as run | Nothing needs adding (row 29). A button that ran it in the app would teach a tap that exists nowhere else |
| The page's subtitle is "Nothing to set up." | It answers the first fear of someone who has never opened Shortcuts |
| Phrases are read from `AppShortcuts.strings`, never retyped | A screen can then never show words Siri does not know, in any language |
| Rows keep each shortcut's `shortTitle` and symbol | The same names appear in Search and in the Shortcuts app |
| No "without opening Cutling", no "from a locked iPhone" | Add from Clipboard opens the app, and Siri asks to unlock first (row 33) |
| Dropped: a What's New row | Siri and Shortcuts were announced in an earlier What's New; the 2.0 sheet holds five rows; existing owners meet steps 2 to 4 like anyone else |
| Dropped: automations | The steps changed in iOS 27 (row 37) and Apple's page for them is per version; the last line of the page hands builders to the Shortcuts app |
| Dropped: Back Tap | Five taps deep in Accessibility, and no saved source confirms its list shows App Shortcuts. Phones without the Action button keep Siri and Search |
| Dropped: a ready-made iCloud shortcut, a web page of examples | Upkeep per iOS version and language (rows 9 to 11, 43); nothing in this design needs one |
| Dropped: the Mac | Apple's HIG says App Shortcuts are not supported in macOS (row 1), and Mac strings need all 76 locales. The owner decides after a check on macOS 27 |
| Dropped: the tip in the image editor | One placement to prove first |

## Device checks before the build

No saved source settles these, and no simulator was touched for this design. Each has its answer written, so the build does
not wait on a decision.

| # | Check | If it passes | If it fails |
|---|---|---|---|
| DC1 | On an iPhone with an Action button, on each of iOS 17, 18, 26 and 27: Settings, Action Button, Shortcut, Choose a Shortcut, search "Cutling" lists Add from Clipboard | The Action Button row and guide ship on that iOS | The row and guide are absent on that iOS major version; nothing else changes |
| DC2 | Swipe down on the Home Screen and type "Cutling": Add from Clipboard is offered | `ways.search.detail` ships as written | The card for the page waits for new words |
| DC3 | Say "Copy NAME from Cutling" for a cutling made a minute ago, without relaunching | A2 ships | Add `CutlingAppShortcutsProvider.updateAppShortcutParameters()` when the list changes (no call exists today) and retest; if it still fails, the A2 card is dropped and nothing else depends on it |
| DC4 | Delete Apple's Shortcuts app, then say the hero phrase | Only the page's last block changes (C4) | The same block also moves above the hero, and A1 and A2 do not show while the app is missing |
| DC5 | Say the hero phrase from a locked iPhone | Record what Siri does; the words promise nothing | A draft lost after unlocking is a defect on card 66-1 |
| DC6 | `UIImage(systemName: "siri")` on iOS 17.0 | Use `siri` | Use `mic.fill` on that iOS |
| DC7 | Settings, Action Button can be recorded (simulator, or the owner's iPhone) | The guide shows the recording | The guide ships with its steps and no picture; the stand-in is never shipped |

## Screens

Every screen applies to iOS and iPadOS 17 through 27. Nothing here differs by iOS version except what DC1 and DC6 decide.
The Mac shows none of it.

### A1. Tip at the save

- **Where:** the New Text Cutling editor (`TextDetailView`, new), in the Form, directly under the Text section and its
  character count.
- **When:** `rules.saveTip` in `spec.json`. In short: the text came from the clipboard (Paste from Clipboard was tapped
  here, or the Control Center control opened the draft), the shortcut has never been run, the tip has shown in fewer than 3
  editor sessions, Siri Tips is on, the walkthrough is not running. It does not show when the shortcut itself opened the
  draft.
- **System controls:** `SiriTipView(intent: AddFromClipboardIntent(), isVisible:)` as iOS draws it, in its own `Section`
  with zero row insets and a clear row background (as `KeyboardView` holds it today). The caption is that Section's
  `footer`.
- **Words:** the phrase is Apple's to draw. Footer: `tip.save.caption`.
- **States:** hidden; shown. Its close button sets `siriTipDismissed.save`.
- **Motion:** the row enters with the Form's own insertion inside `withAnimation(.smooth)`. Nothing custom.

### A2. Tip on a cutling

- **Where:** the Edit editor of a saved text cutling, same position as A1.
- **When:** `rules.copyTip`. The cutling is saved and named, an editor has been opened at least 4 times (so `FillInTip`,
  which shows on the second, is gone), "Copy NAME from Cutling" has never been run, Siri Tips is on.
- **System controls:** `SiriTipView(intent: OpenCutlingByIDIntent(target:), isVisible:)` with this cutling as the target,
  so iOS fills its name into the phrase (Apple's Food Truck does the same, row 40). Footer as A1.
- **Words:** footer `tip.copy.caption`. The name in the phrase is the saved name, never the draft being typed.
- **States:** hidden; shown. Its close button sets `siriTipDismissed.copy`, for every cutling.

### B1. Settings entry

- **Where:** Keyboard settings (`KeyboardView`), a new Section between Storage and iCloud. The Section that held the old
  `SiriTipView` is removed.
- **System controls:** `NavigationLink` with `Label(settings.row, systemImage: "square.2.layers.3d.fill")`; `Toggle` with
  `Label(settings.toggle, systemImage: "siri")` bound to `showSiriTips`; Section `footer`.
- **Words:** `settings.row`, `settings.toggle`, `settings.footer`.
- **States:** switch on (default); off hides A1 and A2. Turning it on again clears both dismissals and the A1 session
  count, so "on" always means the tips can show.

### C1 to C4. Shortcuts page

- **Where:** pushed inside Keyboard settings' `NavigationStack` from the B1 row. `AppleSheetPage(topPadding:
  setupPageTopPadding)`, inline bar, back button, bottom button `page.button` which pops the page.
- **System controls:** `AppleSheetPage`, `AppleSheetRowView`, `NavigationLink` (Set It Up), `ShortcutsLink()` with
  `.shortcutsLinkStyle(.automatic)` and nothing else changed, `Link` (Get Shortcuts).
- **Order, top to bottom:**
  1. Header: `page.title`, grey `page.subtitle`.
  2. Hero card (new view): a 36-point tile in brand green with `doc.on.clipboard.fill`; the shortcut's `shortTitle`;
     `hero.kicker`; the phrase in curly quotes; `hero.explain`; a hairline; the state line.
  3. `ways.header`, then rows in the app's own row shape: Ask Siri, Search, and Action Button with the link
     `ways.action.link`. The Action Button row exists only under `rules.actionButtonRow`.
  4. `more.header`, then the other nine under `more.group.save`, `more.group.copy`, `more.group.find`
     (`shortcutsList` in `spec.json`): symbol, `shortTitle`, first phrase in quotes. Rows are not buttons.
     Copy Cutling and Get Cutling Text show the name of the person's first cutling in their phrase and are absent while
     the library is empty.
  5. `link.text`, then `ShortcutsLink`. When Apple's Shortcuts app is not installed: `missing.text` and the link
     `missing.link` to the App Store in their place (C4).
- **States:** hero `hero.state.idle` with an empty circle, grey; `hero.state.ran` with a filled check, system green, once
  `shortcutRunCount.addFromClipboard` is at least 1. The state is read when the page appears and when the scene becomes
  active. Which rows exist is decided when the page appears and does not change while it is open.
- **iPad (G1):** the same page; `AppleSheetPage` already insets 88 when the sheet is 500 wide or more. No Action Button
  row.

### D1, D2. Action Button guide

- **Where:** pushed from Set It Up. iPhones for which `ScreenFillSetup.hasActionButton` is true and DC1 passed.
- **System controls:** `AppleSheetPage`; `SetupStepLine` 1 to 3; the setup guide's looping player
  (`SettingsDemoVideo`'s `LoopingVideoView`, given a file name) under its 210-point cap, 24-point corners and separator
  stroke.
- **Words:** `guide.title`, `guide.subtitle`, `guide.step1` to `guide.step3` (control names bold, as the guide's other
  steps), `guide.try.idle`, `guide.try.ran`, `guide.button`, and `guide.video.label` as the player's accessibility label.
- **The picture:** a recording of Apple's real Settings, never a drawing: the owner asked for the real, moving page after
  a drawn one looked pressable (ASG105). The mock's dark panel is a stand-in that marks its place. Storyboard and loop are
  in `component.video` in `spec.json`: five beats, at most 12 seconds, the last frame held 1 second, then a cut to the
  first. The loop is not meant to read as seamless. With Reduce Motion on or autoplay off the player shows a still and a
  play button, as it does today.
- **No Open Settings button:** no link opens Settings at Action Button, and the app's own Settings page is two levels
  away from it.
- **States:** `guide.try.idle` in grey; `guide.try.ran` with a green check once `shortcutLastRun.addFromClipboard` is later
  than the moment the guide appeared. The line keeps two lines of height in both states.

### E1. Setup guide row

- **Where:** setup guide, What You Can Do (`SetupWhatYouCanDoPage`), one new `AppleSheetRow` after Add from Clipboard.
  Every existing row keeps its words.
- **Words:** `setup.siri.title`; `setup.siri.detail`, where `{keyboard}` is `Image(systemName: "keyboard")` inline, as
  `SetupDonePage` already writes "tap [keyboard] in Cutling".

### F1, F2. Nothing to save, Already saved

- **Where:** the library, in the Copied banner's place and shape (`copiedBanner` in `MainContentView`), when Add from
  Clipboard arrives (shortcut or Control Center control) and no draft opens.
- **Words:** `banner.nothing` with `clipboard` in grey when the clipboard is empty or cannot be read; `banner.duplicate`
  with `checkmark.circle.fill` in the tint when what was copied is already a cutling.
- **Why it is here:** today the app opens and shows nothing, so a first try with nothing copied looks broken.

### Text fields and the keyboard

A1 and A2 draw two text fields, Name and the text box. Both exist today and neither changes. On iPhone and iPad, when
either has focus the keyboard is up and the Form scrolls the focused field above it as now; the tip is an ordinary row,
scrolls with the Form, may sit under the keyboard, and nothing is pinned above the keyboard for it. Paste from Clipboard
does not raise the keyboard, so the tip arrives in view. Android: n/a, Cutling has no Android app. No other screen here
has a text field.

## Words

40 new strings. Each is written by hand in every language from the meaning below, never from the English
(`.claude/rules/localization.md`); the meaning rows go into `docs/onboarding-strings-brief.md` as a new section and each
language is written by the process in `docs/research/onboarding/strings-2.0/WRITER.md`. Apple's style: "Shortcuts" and
"App Shortcuts" capitalised, a single "shortcut" lowercase (row 1).

| Key | English | Meaning for the writer |
|---|---|---|
| `settings.row` | Shortcuts | The feature's name; Apple's own word for it in this language |
| `settings.toggle` | Siri Tips | A switch for the small hints that show a phrase to say |
| `settings.footer` | Save and copy by asking Siri or searching. | What the feature gives, in one line |
| `page.title` | Shortcuts | As `settings.row` |
| `page.subtitle` | Nothing to set up. | Reassurance: these work already |
| `page.button` | Done | Closes the page |
| `hero.kicker` | Start with this one | Of all ten, begin here |
| `hero.explain` | Copy something, then say this to Siri. Cutling opens with it, ready to save. | The two steps and what happens. Do not say the app stays closed |
| `hero.state.idle` | Not tried yet | A state, not an instruction |
| `hero.state.ran` | You ran it. You're set. | It worked; nothing more to do. Same register as "Cutling typed it. You're set." |
| `ways.header` | Ways to run it | Header over the two or three ways |
| `ways.siri.title` | Ask Siri | |
| `ways.siri.detail` | Say the words above. | "Above" is the phrase in the card |
| `ways.search.title` | Search | Apple's name for the Home Screen search in this language |
| `ways.search.detail` | Swipe down on the Home Screen, type Cutling, then tap Add from Clipboard. | Apple's own wording for opening Search; the shortcut's name as this language's `shortTitle` |
| `ways.action.title` | Action Button | Apple's name for the button in this language |
| `ways.action.detail` | Press and hold it to save what you copied. | |
| `ways.action.link` | Set It Up | Opens the guide |
| `more.header` | More shortcuts | Header over the other nine |
| `more.group.save` | Save | Group of shortcuts that put something in |
| `more.group.copy` | Copy | Group that takes something out |
| `more.group.find` | Find | Group that searches or opens |
| `link.text` | In the Shortcuts app, each of these is a tile to run, add to your Home Screen or build on. | What the person will see after tapping Apple's button |
| `missing.text` | Apple's Shortcuts app isn't installed. | |
| `missing.link` | Get Shortcuts | Opens the App Store |
| `guide.title` | Action Button | As `ways.action.title` |
| `guide.subtitle` | One press saves what you copied. | The outcome |
| `guide.step1` | Open **Settings** and tap **Action Button**. | Bold words are the labels iOS shows in this language |
| `guide.step2` | Swipe to **Shortcut**. | |
| `guide.step3` | Tap **Choose a Shortcut**, search for **Cutling**, then tap **Add from Clipboard**. | |
| `guide.try.idle` | Then copy some text and press and hold the Action button. | The test |
| `guide.try.ran` | It ran. You're set. | |
| `guide.video.label` | Video of the Settings steps: tap Action Button, swipe to Shortcut, tap Choose a Shortcut, then Add from Clipboard. | Read by VoiceOver |
| `guide.button` | Done | |
| `tip.save.caption` | Or swipe down on the Home Screen and type Cutling. | The silent way, under the spoken phrase |
| `tip.copy.caption` | Or swipe down on the Home Screen and type its name. | "Its" is this cutling |
| `setup.siri.title` | Ask Siri | |
| `setup.siri.detail` | Say "Save clipboard to Cutling" to save what you copied. For more, tap [keyboard] in Cutling, then Shortcuts. | The phrase is this language's phrase from `AppShortcuts.strings`, inserted, not retyped |
| `banner.nothing` | Nothing to save from the clipboard | No full stop, as the Copied banner |
| `banner.duplicate` | Already saved | |

In `spec.json` the English uses curly quotes and apostrophes; the table above writes them straight only for this page.

## Values

The Mock column is what `spec.json` holds and the images show. The builder fills Built from the running app.

### Shortcuts page

| Element | Property | Mock | Built |
|---|---|---|---|
| Page | side inset, phone / sheet 500 or wider | 38 / 88 | |
| Page | top padding in the navigation stack | 8 | |
| Header | title: title2 bold, label; subtitle: title2, secondaryLabel; gap 2; space under 25 | 22 | |
| Hero card | surface secondarySystemBackground, corner radius | 24 | |
| Hero card | padding | 20 | |
| Hero tile | size / corner radius / glyph, brandGreen with a white glyph | 36 / 9 / 18 | |
| Hero | tile to text gap | 12 | |
| Hero name | headline, label | 17 | |
| Hero kicker | footnote, secondaryLabel | 13 | |
| Hero phrase | title2 semibold, label; space above | 16 | |
| Hero explanation | subheadline, secondaryLabel; space above | 8 | |
| Hero hairline | height; space above | 0.5 / 16 | |
| Hero state | subheadline semibold; glyph / gap / space above; grey idle, systemGreen run | 17 / 6 / 12 | |
| Section header | subheadline semibold, secondaryLabel; space above / under | 28 / 14 | |
| Way rows | spacing between rows | 22 | |
| Way rows | symbol size / symbol column / gap to text, brandGreen | 34 / 48 / 11 | |
| Way rows | title headline, detail body secondaryLabel, gap | 2 | |
| Set It Up | subheadline, brandGreen; space above / touch height | 6 / 44 | |
| List group header | subheadline semibold, secondaryLabel; space above / under | 18 / 4 | |
| List row | symbol column / glyph / gap, brandGreen | 28 / 20 / 12 | |
| List row | vertical padding; title body, phrase subheadline secondaryLabel | 10 | |
| List row | separator height / leading inset | 0.5 / 40 | |
| Link block | space above / gap between the line and Apple's button | 28 / 12 | |
| Bottom button | height / distance from the sheet's bottom edge | 52 / 37.5 | |

### Action Button guide

| Element | Property | Mock | Built |
|---|---|---|---|
| Recording | height cap / corner radius / stroke | 210 / 24 / 1 | |
| Steps | space above / between steps | 16 / 12 | |
| Step | disc / gap, brandGreen with a white caption bold number; text subheadline | 24 / 12 | |
| Try line | space above; lines of height reserved | 16 / 2 | |
| Try line, run | glyph / gap, systemGreen, subheadline semibold | 17 / 6 | |

### Tips, settings rows and banner

The tip, the Form rows and the switch are drawn by iOS; only their placement is Cutling's.

| Element | Property | Mock | Built |
|---|---|---|---|
| Tip Section | row insets | 0 | |
| Tip caption | the Form's footer: footnote, secondaryLabel | 13 | |
| Settings rows | the Form's own row; label body | 17 | |
| Banner | height / horizontal padding / glyph / gap | 44 / 16 / 17 / 8 | |
| Banner | text subheadline medium, label | 15 | |

## Storage and rules

New keys, exact names and types in `storage` in `spec.json`. Run counts live in the App Group defaults because an intent
can run outside the app's process: `shortcutRunCount.addFromClipboard`, `shortcutLastRun.addFromClipboard`,
`shortcutRunCount.copyCutling`. Tip settings live in standard defaults: `showSiriTips`, `siriTipDismissed.save`,
`siriTipDismissed.copy`, `siriTipSessions.save`. The old `hasDismissedSiriTip` is no longer read; a true value does not turn
Siri Tips off.

Show rules are `rules` in `spec.json`, one list per piece. Each list is one function that every caller uses.

The Shortcuts app's presence needs `shortcuts` in `LSApplicationQueriesSchemes` (the app has no such list today) and
`canOpenURL`.

For UI tests, DEBUG launch arguments in the style of `SetupMock`: `-SHORTCUTS_MOCK idle|ran|missing`,
`-ACTION_BUTTON yes|no`, `-SIRI_TIP save|copy`. Accessibility identifiers: `shortcutsRow`, `siriTipsToggle`,
`shortcutsPage`, `shortcutHeroState`, `actionButtonSetUp`, `actionButtonGuide`, `actionButtonTryState`, `saveSiriTip`,
`copySiriTip`, `clipboardBanner`.

## Plan cards

Seven cards under REL-66, in build order. Not on the board yet: they go on once the owner has picked. `Contexts` and
`Neighbours` follow `~/claude-house-rules/docs/design-questions.md` sections 1, 2 and 6; each item is a criterion below or
"n/a" with its reason. A tester writes the failing UI tests from the criteria before a builder starts.

### 66-1. Running Add from Clipboard is counted, and says so when there is nothing to save

Mock: F1 `11-nothing-to-save-banner`, F2 `12-already-saved-banner`. Proof: the builder's iPhone and iPad screenshots, light
and dark, beside those images, and the banner rows of the value table with Built filled in.

- Contexts: plan: at the free limit the draft leads to the unlock sheet as + does, and the run still counts (criterion 5).
  who: n/a, one person, no roles. where: banner words in every language (66-7); right-to-left mirrors with the Copied
  banner. settings: clipboard access refused reads as empty (criterion 3). device: iPhone, iPad, landscape, both Duo
  screens use the Copied banner's own placement. data: empty clipboard, text, image, a duplicate (criteria 2 to 4).
  client: a count written by 2.0 is ignored by an older build; a missing count reads as 0 (criterion 6). entry: Siri,
  Search, the Shortcuts app and the Action button all pass through `AddFromClipboardIntent.perform`; the Control Center
  control does not and does not count (criterion 1).
- Neighbours: exits: counts only rise; nothing takes them back, and nothing depends on them falling. routes: all four
  routes above write the same keys. ownership: n/a, one device's own defaults, not synced. replay: `perform` can be
  retried by the system, so a run may count twice; every rule asks "at least 1" (criterion 7). partial failure: the
  count is written before the app opens; a run that opens no draft still counts. old client: criterion 6. closed list:
  the only readers are the rules in `spec.json`. absent or failing: App Group defaults that cannot be read give 0, never
  a crash (criterion 6). items 6 to 8, 12 to 20: n/a, no locks, holds, roles, deletes or reports.
- Done when:
  1. Running the shortcut raises `shortcutRunCount.addFromClipboard` by at least 1 and sets `shortcutLastRun.addFromClipboard`; using the Control Center control changes neither.
  2. With text or an image on the clipboard that is not yet a cutling, the draft opens exactly as today and no banner shows.
  3. With an empty or unreadable clipboard, the library shows `banner.nothing` for as long as the Copied banner shows.
  4. With a clipboard that equals a saved cutling, the library shows `banner.duplicate`.
  5. At the free limit, the run counts and the unlock sheet appears as it does from +.
  6. With the three keys absent, every rule that reads them behaves as if they were 0.
  7. Two runs in a row leave every screen in the same state as one run.
  8. Copying a cutling through `OpenCutlingByIDIntent` raises `shortcutRunCount.copyCutling` only after the copy succeeded.
  9. No other library behaviour changes: the Copied banner, the grid and search read as before.
- Verify: UI tests for 2 to 4 through the existing `pendingControlAction` path; a simulator run of the shortcut from the Shortcuts app for 1, 5, 7.

### 66-2. A Shortcuts page, opened from Keyboard settings, teaches one shortcut first

Mock: B1 `03-settings-entry`; C1 `04-shortcuts-page`; C2 `05-shortcuts-page-after-a-run`; C3 `06-shortcuts-page-end`; C4
`07-shortcuts-page-end-no-shortcuts-app`; G1 `13-shortcuts-page-ipad`. Proof: the builder's iPhone and iPad screenshots of
each, light and dark, beside those images, and the Shortcuts page value table with Built filled in.

- Contexts: plan: n/a for what is shown; free and unlocked see the same page. who: n/a. where: every string in every
  language; phrases and short titles come from the tables the system uses (criteria 4, 5); right-to-left mirrors rows,
  tile and chevron (criterion 14). settings: Siri Tips off changes nothing on the page; Siri itself off cannot be read by
  an app, which is why Search is always beside it. device: iPhone with and without an Action button, iPad, iPhone SE
  width, landscape, both Duo screens, the largest text size (criteria 7, 12, 13). data: empty library, one cutling, 5,000
  (criterion 6). client: the old `hasDismissedSiriTip` is not read (criterion 10). entry: the Settings row is the only way
  in; the setup guide's row names it; back and Done both leave (criterion 2).
- Neighbours: exits: the switch's off has an on that restores both tips (criterion 9). routes: n/a, one writer per key.
  replay: n/a. old client: criterion 10. closed list: every reader of the old tip flag is removed with the old Section
  (criterion 10). absent or failing: Shortcuts app missing is its own state (criterion 8). The rest: n/a, the page writes
  only `showSiriTips`.
- Screens and controls: a row whose presence depends on data or hardware is decided when the page appears and stays
  (criterion 6, 7). A control never available is absent, not disabled (criterion 7). The same thing keeps the same words
  everywhere (criterion 5). Each capability the words claim is built: the draft opening (today), Search (DC2), the Action
  button (DC1).
- Done when:
  1. Keyboard settings shows a Section with a Shortcuts row and a Siri Tips switch between Storage and iCloud, with `settings.footer` under it, and no `SiriTipView` anywhere in settings.
  2. The row pushes the page; the page shows a back button and a Done button, and each returns to Keyboard settings.
  3. The page shows, in order: title and subtitle, the hero card, Ways to run it, More shortcuts, the link block.
  4. The hero phrase and every row's phrase equal the first phrase of that shortcut in `AppShortcuts.strings` for the app's language, with the app's name filled in, inside that language's quotation marks.
  5. Each row's title and symbol equal that shortcut's `shortTitle` and `systemImageName` in `CutlingAppShortcutsProvider`; the page lists all ten, each once.
  6. With an empty library, Copy Cutling and Get Cutling Text are absent; with one or more cutlings they show the first cutling's name in their phrase. Nothing appears or disappears while the page is open.
  7. On an iPad, and on an iPhone without an Action button, there is no Action Button row and no gap where it would be; on an iPhone with one (and DC1 passed) the row shows with Set It Up, whose touch area is at least 44 points tall.
  8. With Apple's Shortcuts app not installed, the link block shows `missing.text` and Get Shortcuts, which opens the App Store's page for Shortcuts; `ShortcutsLink` is not shown.
  9. The hero state reads `hero.state.idle` while the run count is 0 and `hero.state.ran` once it is at least 1, without leaving the page: after a run made while the page is open, the draft opens as usual and, when it closes, the page is back in front showing the run state.
  10. Turning Siri Tips off hides A1 and A2; turning it on clears `siriTipDismissed.save`, `siriTipDismissed.copy` and `siriTipSessions.save`. A stored `hasDismissedSiriTip` of true changes nothing.
  11. `ShortcutsLink` is Apple's control with the automatic style and no other modifier, and opens Cutling's page in the Shortcuts app.
  12. At the largest accessibility text size the phrase wraps and nothing is cut off or overlaps on a 375-point-wide iPhone.
  13. The page reads correctly in dark mode, landscape and both Duo screens, using `AppleSheetPage` unchanged.
  14. In a right-to-left language the layout mirrors.
  15. VoiceOver reads the hero as one element: name, phrase, explanation, state.
- Verify: UI tests on the launch arguments above for 1 to 3, 6 to 10; `RenderPreview` of the page for 12 to 14; a simulator run for 9 and 11.

### 66-3. An Action Button guide: three steps, the real Settings screen, and a line that knows it ran

Mock: D1 `08-action-button-guide`, D2 `09-action-button-guide-after-a-run`. Proof: the builder's iPhone screenshots, light
and dark, beside those images, and the Action Button guide value table with Built filled in. Tablet: n/a, an iPad has no
Action button and never reaches this page.

- Contexts: plan, who: n/a. where: step words name iOS's own labels in each language (66-7); the recording shows English
  Settings in every language, as the setup guide's does. settings: Reduce Motion on or autoplay off shows a still and a
  play button (criterion 4). device: only iPhones with the button, per iOS version that passed DC1 (criterion 1); SE
  width n/a (no SE has the button); landscape scrolls. data: n/a. client: n/a, new page. entry: only Set It Up; back and
  Done leave (criterion 2).
- Neighbours: n/a throughout: the guide writes nothing. It reads `shortcutLastRun.addFromClipboard` (66-1); absent reads
  as "not run".
- Screens and controls: a block that changes without the person's input keeps its space (criterion 5).
- Done when:
  1. The guide opens only from Set It Up, and Set It Up exists only where `rules.actionButtonRow` holds.
  2. It shows title, subtitle, the recording, steps 1 to 3 with the control names bold, the try line and Done; back and Done return to the Shortcuts page.
  3. The recording is of Apple's Settings and shows the five beats of `component.video.storyboard`, holds its last frame 1 second, runs at most 12 seconds and never shows a drawn stand-in. If no recording exists the guide ships without a picture.
  4. With Reduce Motion on, or Auto-Play Video Previews off, it shows a still frame and a play button.
  5. The try line reads `guide.try.idle` until the shortcut runs while the guide is open, then `guide.try.ran` with a green check when the person is back on the guide; the content under it does not move between the two.
  6. A run made before the guide opened leaves the try line idle.
  7. The player's accessibility label is `guide.video.label`.
- Verify: UI tests for 1, 2, 5, 6 with `-ACTION_BUTTON` and a set run date; DC1 on a device for each iOS; the recording watched frame by frame against the storyboard.

### 66-4. The phrase appears under Paste from Clipboard the first times a person pastes by hand

Mock: A1 `01-tip-at-save`. Proof: the builder's iPhone and iPad screenshots, light and dark, beside that image, and the
tip rows of the value table with Built filled in.

- Contexts: plan: shows the same at the free limit. who: n/a. where: Apple draws the phrase in the app's language;
  caption in every language (66-7). settings: Siri Tips off (criterion 4). device: iPhone, iPad, landscape, Duo: an
  ordinary Form row. data: empty clipboard means no paste and no tip. client: the old flag is not read. entry: + then
  Text Cutling then Paste; the Control Center control; never the shortcut itself (criteria 1, 3).
- Neighbours: exits: dismissal is undone by the Siri Tips switch (66-2). replay: opening the same editor twice counts two
  sessions (criterion 5). The rest: n/a.
- Screens and controls: the tip never appears or leaves on its own while the person reads; it enters on their tap and
  leaves on theirs (criterion 2). Keyboard: see "Text fields and the keyboard".
- Done when:
  1. In a New Text Cutling editor the tip is absent until Paste from Clipboard is tapped, then shows directly under the Text section with `tip.save.caption` as its footer.
  2. Its close button hides it and it never returns until Siri Tips is switched off and on.
  3. A draft opened by the Control Center control shows the tip from the start; a draft opened by the shortcut never shows it.
  4. It never shows when Siri Tips is off, when the shortcut has run at least once, during the walkthrough, or in the Edit editor.
  5. It shows in at most 3 editor sessions in total.
  6. The Name field and the text box behave with the keyboard exactly as before; the tip is not pinned above the keyboard.
- Verify: UI tests with `-SIRI_TIP save` and seeded counts.

### 66-5. A cutling's own phrase appears in its editor (droppable: waits on DC3)

Mock: A2 `02-tip-on-a-cutling`. Proof: as 66-4, against that image.

- Contexts: as 66-4, and: data: a cutling with no name never shows it; a long name wraps inside Apple's view; an image
  cutling's editor never shows it (criterion 3). entry: every way of opening Edit reaches the same rule.
- Neighbours: the name shown is the saved name, read when the editor opened, never the draft (criterion 2). The rest as
  66-4.
- Done when:
  1. From the fourth time a text editor is opened, the Edit editor of a saved, named text cutling shows the tip under the Text section with that cutling's name in the phrase and `tip.copy.caption` as its footer.
  2. Typing a new name does not change the phrase until the cutling is saved and reopened.
  3. It never shows for a new cutling, a cutling with an empty name, an image cutling, when Siri Tips is off, after "Copy NAME from Cutling" has run once, or during the walkthrough.
  4. Its close button hides it for every cutling.
  5. On a device, saying the phrase it shows copies that cutling (DC3).
- Verify: UI tests with `-SIRI_TIP copy`; criterion 5 by hand on a device.

### 66-6. The setup guide names the phrase once

Mock: E1 `10-setup-guide-row`. Proof: the builder's iPhone and iPad screenshots, light and dark, beside that image; values
are `AppleSheetRowView`'s own, unchanged.

- Contexts: where: every language (66-7). device: the page already scrolls and already asks to be read to its end.
  entry: first launch and Keyboard Setup Guide show the same page. The rest: n/a.
- Neighbours: n/a, a row of words.
- Done when:
  1. What You Can Do shows one new row, Ask Siri, directly after Add from Clipboard, and every other row's words are unchanged in every language.
  2. Its detail shows the hero phrase taken from `AppShortcuts.strings` and the keyboard symbol inline.
  3. Continue still waits for the end of the page on iOS 18 and later.
- Verify: the existing setup UI test with one more row asserted.

### 66-7. Every new string is written in every language

Mock: none; the words table above. Proof: `check_mac_ui_strings.py` untouched (no Mac strings); a count of 40 new keys in
each of the 76 locale folders; one screenshot of C1 per language in a contact sheet, each phrase whole inside the card.

- Contexts: where: 59 languages, 76 folders; languages with long words (German, Finnish), right-to-left (Arabic, Hebrew,
  Persian, Urdu), scripts with taller lines (Thai, Hindi). The rest: n/a.
- Neighbours: n/a.
- Done when:
  1. Each of the 40 keys exists in every locale's `Localizable.strings`, written from the meaning column, with that language's existing words for cutling, keyboard and Shortcuts.
  2. No locale file contains the English sentence for a key other than the English locales.
  3. In every language the hero phrase on C1 is the phrase Siri accepts and fits the card without clipping.
  4. Step words in bold match the labels iOS shows in that language for Settings, Action Button, Shortcut and Choose a Shortcut.
- Verify: a script that counts keys per folder; the contact sheet read language by language.

## Check script output

```text
$ node check.mjs --images ~/Downloads/Claude/cutling-shortcuts-teaching --doc ../shortcuts-teaching.md
numbers in mock.html: 2, all in spec.json: true
sentences in mock.html: 0
new copy keys: 40, each on a screen: true
shortcuts listed: 10 of 10
text styles: 25, numbers in the build spec's value tables: 62
screens: 13, map steps: 10, images found: 28 of 28
nothing in the mock that spec.json lacks
```
