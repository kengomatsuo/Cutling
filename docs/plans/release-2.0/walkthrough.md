# The walkthrough for Cutling 2.0: build spec

Card REL-69. Written 2026-12-04 from the ranked research in
[docs/research/onboarding/walkthrough.md](../../research/onboarding/walkthrough.md) ("row N" below is a row of its ledger,
`walkthrough/notes.md`; P1 to P9 are its patterns). Not approved yet: the owner picks from the images first. Nothing in the
app has been changed and no device was touched for this design.

Scope: everything a person meets under the name How to Use Cutling. It replaces `Cutling/TutorialOverlay.swift` whole.
The setup guide ([keyboard-setup.md](keyboard-setup.md)) and the Shortcuts teaching
([shortcuts-teaching.md](shortcuts-teaching.md)) are not changed; where this design meets them is said under Fit.

## What is delivered

| What | Where |
|---|---|
| Mocks: every screen whole, light and dark, today's beside the best app's and the new one, 20 sheets | `~/Downloads/Claude/cutling-walkthrough/` |
| Start here: the whole walkthrough in order, 18 screens | `00-the-walkthrough-light.png`, `-dark.png` |
| One sheet per lesson, and where it starts, leaving and returning, small iPhone and iPad | `01` to `08` in that folder |
| What moves, frame by frame | `09-motion-light.png`, `-dark.png` |
| Each new screen alone, for the builder's side-by-side | `screens/<id>-light.png`, `-dark.png` in that folder (25 screens) |
| Data file: every word, size, colour, symbol, time, state, rule and storage key | [walkthrough/spec.json](walkthrough/spec.json) |
| The mock, drawn only from that file | [walkthrough/mock.html](walkthrough/mock.html) |
| Check script | [walkthrough/check.mjs](walkthrough/check.mjs) |
| Renderer | [walkthrough/render.mjs](walkthrough/render.mjs) |
| Today's frames as shot, the references, the symbols | `walkthrough/shots/`, `refs/`, `sym/` |

`node render.mjs <folder>` redraws every image. `node check.mjs --images <folder> --doc ../walkthrough.md` prints any number
or sentence the mock or this page's value tables hold that `spec.json` lacks; its output is at the end of this page. The
two changes of state play in a browser: serve the folder and open `mock.html?motion=strip&play=1` (or `tick`).

`spec.json` is the source. Where this page and the file disagree, the file wins and this page is wrong.

`.gitignore` keeps only the `.md` files under `docs/plans/`, so the `walkthrough/` folder is on this Mac's disk and in no
commit. Whoever commits this page adds the folder with `git add -f`.

Today's frames (`shots/t13` to `t15`) were shot on 2026-11-21 and only in light, so the dark sheets show the same light
shot and say so. Two of today's steps have no shot; those are redrawn from `TutorialOverlay.swift` and labelled as drawn.
In every mock the library, the editor, Recently Deleted, both keyboards, the keyboard's fill-in screen and the tip are
stand-ins for screens that exist (`spec.json` `chrome`): the builder measures the real ones, never these.

## The design in one paragraph

The thirteen locked steps become four lessons, each done by hand and each done or not done: Use a Cutling, Fill a Blank,
Make Your Own, and Edit, Delete and Recover. They live in one sheet in the setup guide's own layout, under the name the
app already uses, How to Use Cutling, and a card in the library offers them after setup. The first three happen on a
page that is a field with the keyboard up, the page the setup guide built for Switch to Cutling: one line follows what
the keyboard is doing, and the way on appears only when the field holds the result. Setup's own try is lesson 1, so a
new person arrives with one of four already done. Lesson 2 adds one sample cutling whose last words are a blank and has
the person fill it on the real keyboard. Lesson 3 offers three things worth saving, opens the real editor with nothing
laid over it, and then has the person type their own cutling from the keyboard. Lesson 4 goes to the real library: one
slim line under the bar names the task (change Try Me, delete it, bring it back), ticks when the store shows it done and
names the next. Nothing is dimmed, nothing is disabled, and nothing has to be resumed.

## Where and when a person meets it

| Step | When | Screen | Image |
|---|---|---|---|
| 1 | The library, after the setup guide's last page, on an install that began on 2.0 | C0 Library, the lessons card | `01-where-it-starts` |
| 2 | A tap on the card, or How to Use Cutling in Keyboard settings, at any time | L0 How to Use Cutling | `01` |
| 3 | Lesson 1, from its row or Continue. Most people have done it in setup | U1 to U3 Use a Cutling | `02-use-a-cutling` |
| 4 | Lesson 2 | F1 to F3 Fill a Blank | `03-fill-a-blank` |
| 5 | Lesson 3 | M1 to M4 Make Your Own | `04-make-your-own` |
| 6 | Lesson 4, its page | E1 Edit, Delete and Recover | `05-edit-delete-recover` |
| 7 | Lesson 4, in the library, the editor and Recently Deleted | S1 to S6 the strip | `05`, `06-delete-and-recover` |
| 8 | The card's close button | C1 Library, card closed | `07-leaving-and-coming-back` |
| 9 | A lesson that needs the keyboard, opened while the keyboard is not added | U0 | `07` |
| 10 | All four done | L0d | `07` |
| iPhone SE, iPad | The same pages | U1s, F2s, L0p | `08-small-iphone-and-ipad` |

Nothing starts by itself. Someone updating from 1.x never sees the card; they find the same list under How to Use
Cutling.

## Lesson by lesson

| | 1. Use a Cutling | 2. Fill a Blank | 3. Make Your Own | 4. Edit, Delete and Recover |
|---|---|---|---|---|
| Pattern (research) | Practice page with the keyboard up (P1, P9) | The same | Practice page, the real editor between | A strip that waits for the real action (P3), on a sample (P2) |
| Where | A page in the lessons sheet | A page in the lessons sheet | A page, the real New Text Cutling sheet, the page again | The real library, editor and Recently Deleted |
| What the person does | Taps a cutling on Cutling's keyboard | Taps On My Way, picks an answer, taps Insert | Picks Email, Phone Number, Address or a blank start, types it, saves, then taps it on the keyboard | Changes Try Me's text, deletes it from its card's menu, recovers it from Recently Deleted |
| How it is confirmed | The field holds a text cutling's value | The field holds a cutling's sentence with its blank filled | The editor the lesson opened saved a cutling | The store: text changed, then id in Recently Deleted, then id back in the library |
| What says so | Green line, then how to switch back | Green line, then where blanks come from | Saved in the bar; after typing, a green line and where + is | A green check in the strip after each task, then the next line |
| Leaving | Back | Back | Back, or Cancel in the editor | The strip's close button; or just walk away |
| Coming back | Its row. Done stays done | Its row | Its row. Making another is allowed | Its row. It starts at the task the store shows |
| A mistake | The field's clear button | The keyboard's own close button cancels, as it does for real; the field's clear button | Cancel is Cancel | Try Me is the app's sample, there to be broken. It is added again if it is gone |
| Without the keyboard | Says so, offers Keyboard Setup | The same | Runs; the typing afterwards is left out | Runs |
| Already done when | Setup's try worked (`setupTypedOnce`) | Never | The library holds a cutling the person made | Never |

## What the owner is choosing

Each row can be answered alone. The mocks draw the first answer.

| Choice | Drawn | The other way |
|---|---|---|
| Where it lives | A sheet of four lessons, with a card in the library | Only the row in Keyboard settings, no card |
| Lesson 1 | Counted as done by setup's Switch to Cutling page | Always open, so the count starts at 0 of 4 |
| The fill sample | On My Way, a choice of three, so the first blank is two taps | A typed blank ("Hi Name"), which needs a trip to the person's own keyboard and back |
| Samples afterwards | Try Me and On My Way stay as ordinary cutlings that do not count toward the free five | A last step that offers to delete them |
| Lesson 4's place | The real library with one line under the bar | A page of pictures to read |
| The keyboard speaking in other apps (research rank 6) | Left out | One line in the keyboard's top row the first time it opens outside Cutling |

## Fit with the setup guide and the Shortcuts teaching

- **One layout.** Every page of the sheet is `AppleSheetPage` with `topPadding` 8 inside a `NavigationStack`, as the setup
  guide's pages are: the title starts at the same height on each, rows are `AppleSheetRowView`'s shape, and the one
  button is at the bottom or absent.
- **One practice page.** The field, the line that follows the keyboard and `GlobeDemo` are the parts built for Switch to
  Cutling (REL-65c). They become one view that Switch to Cutling and every practice page use; none is copied.
- **Nothing is said twice.** Setup's try is lesson 1 and is never asked again. The touch-and-hold line and its picture
  show on a lesson only while another keyboard is up, which is exactly when they are needed.
- **Tips stay tips.** `FillInTip` (adding a blank), the Shortcuts teaching's two Siri tips and `MoreMenuTip` keep their
  own rules and wait while a lesson page or the strip is up (`rules.quiet`). The six tips today's walkthrough drives as
  steps are deleted. One new tip is added, shown once (C1).
- **Apple's interface is never drawn.** Every system thing on these screens is the real one: the keyboard, the keyboard's
  own fill-in screen, the editor, the card's menu, the More menu, the TipKit popover.

## Decisions, and what is left out

| Decision | Why |
|---|---|
| Four lessons, never a count of steps | The longest forced chain in any app looked at is 3; every good one teaches 2 to 5 things (research, "What the good ones share") |
| Using before making | Wispr Flow, ClipKeyboard, Arc and Duolingo all hand over something ready first; ClipKeyboard dropped its version that began with making (row 28) |
| The list's name and title are How to Use Cutling | The row in Keyboard settings already has that name in 76 languages, and one thing keeps one name |
| No subtitle on a practice page | The room above the keyboard goes to the line that changes. The list's rows carry each lesson's one sentence |
| The line is in the page, not in the keyboard | Switch to Cutling puts it there, in body type, and the same person has just used that page. Wispr puts it in the keyboard; one place is enough |
| The keyboard tells the app when it is asking for a blank | So the line can change from "tap" to "choose, then Insert" at the moment the keyboard changes. Two Darwin notices, posted as `keyboardShown` is today |
| The fill sample is a choice, and its answers are whole phrases | A choice is filled in two taps on Cutling's own keys. Whole phrases ("in 10 minutes") spare 76 languages from bending a number |
| Lesson 3 offers three starts | Today's walkthrough asks a person to invent a cutling on the spot. An email address, a phone number and an address are what most people type again and again, and the app has all three words already |
| Lesson 3 is done at the save, not at the typing | Making is the lesson. Typing it afterwards is the reward and is skipped where there is no keyboard |
| Lesson 4 is taught where it happens | Where Delete and Recently Deleted are is the lesson. A practice copy of the library would teach the gestures and not the places |
| Lesson 4 works on Try Me | It is the app's and exists to be thrown away; nobody is asked to delete what they just made |
| The strip is at the top | The search field, the editor's own bar and the keyboard are at the bottom. At the top nothing covers it and nothing moves it |
| Delete is taught from the card's menu | Two taps on a control every card shows. Delete Cutling at the foot of the editor counts too |
| No celebration beyond a check and a haptic | The unlock has the app's one celebration. A lesson ends with a tick, as Things, Discord and Apple's own end theirs |
| Reused strings wherever one fits | Each new sentence is hand-translated 75 times. 25 are new; 22 are reused as they are, four of them lines of today's walkthrough |

Left out, with where it goes:

- **A hint inside the keyboard in other apps** (research rank 6). Setup's Switch to Cutling page already ends with
  "Cutling works this way in every app", the keyboard's top row is already shared by Add from Clipboard and the Full
  Access bar, and the research could not say how a third line would share it. Not needed for a person to learn the five
  basics; a card of its own if the owner wants it.
- **Pictures, keywords, pinning, Select, sort, Shortcuts.** Tips and their own teaching, days apart (research rank 5).
  Nothing here teaches them.
- **Images in the lessons.** A picture cutling needs Full Access to be used from the keyboard, which is optional. Welcome
  and What You Can Do say it; no lesson depends on it.
- **The Mac.** The walkthrough is iPhone and iPad only, as today.
- **Putting a blank into a cutling.** One sentence at the end of lesson 2 says where (Ask Each Time in the editor), and
  `FillInTip` shows there from the second time an editor opens. It is two taps and is a tip by Apple's own test.

## Words

New strings, each hand-translated into all 76 locale folders (card REL-69h). `%@` and `%lld` are as Swift writes them;
a `%@` that is a symbol is `Image(systemName:)` set inside the `Text`.

| Key in `spec.json` | Swift key | Where |
|---|---|---|
| `lessons.count` | `%lld of %lld done` | L0, subtitle; VoiceOver value of the card's ring |
| `card.next` | `Next: %@` | C0, second line; `%@` is a lesson's title |
| `card.where` | `Find the lessons here, under How to Use Cutling.` | C1, the tip's title |
| `lesson.use.title` | `Use a Cutling` | L0 row 1; title of U0 to U3 |
| `lesson.fill.title` | `Fill a Blank` | L0 row 2; title of F1 to F3 |
| `lesson.fill.detail` | `One cutling, a different answer each time.` | L0 row 2 |
| `lesson.make.title` | `Make Your Own` | L0 row 3; title of M1, M3, M4 |
| `lesson.make.detail` | `Save something you type again and again.` | L0 row 3 |
| `lesson.edit.title` | `Edit, Delete and Recover` | L0 row 4; title of E1 |
| `lesson.edit.detail` | `Change a cutling, remove it and bring it back.` | L0 row 4 |
| `practice.tapNamed` | `Tap **%@** on the keyboard.` | F1, M3; `%@` is the cutling's name |
| `practice.needsKeyboard` | `This lesson needs Cutling’s keyboard.` | U0 |
| `fill.choose` | `Choose an answer for the blank, then tap **Insert**.` | F2 |
| `fill.worked` | `Filled in and typed.` | F3, green line |
| `fill.next` | `A blank asks each time, so one cutling fits many replies. Add one to your own with **Ask Each Time** in the editor.` | F3, under it |
| `sample.fill.name` | `On My Way` | The fill sample's name |
| `sample.fill.value` | `On my way! See you {When: soon \| in 10 minutes \| in an hour}.` | The fill sample's text |
| `make.lead` | `Start with one of these, or anything you like.` | M1 |
| `make.worked` | `Typed. It’s on your keyboard in every app.` | M4, green line |
| `make.next` | `To make another, tap %@ in your library.` | M4, under it; `%@` is `plus` |
| `edit.button` | `Practice in Your Library` | E1, button |
| `strip.edit` | `Tap **%@** and change its text.` | E1 row 1; S1 |
| `strip.delete` | `Tap %@ on **%@**, then **Delete**.` | E1 row 2; S3; first `%@` is `ellipsis` |
| `strip.recover` | `It’s not gone. Tap %@ at the top, then **Recently Deleted**.` | E1 row 3; S4; `%@` is `ellipsis` |
| `field.clear` | `Clear` | VoiceOver label of the field's clear button; never drawn |

Notes for the translator (`spec.json` `copyNotes`): **Insert** is the keyboard's own key and is written as
`CutlingKeyboard`'s strings write it in that language; **Ask Each Time**, **Delete** and **Recently Deleted** as the
app's strings write them. In `sample.fill.value` the whole sentence, the blank's label and its three answers are
translated; the braces, the colon and the bars stay. `card.where` is a TipKit title: plain, no bold.

Reused as they are (`spec.json` `existingCopy`; `check.mjs` finds each in all 71 other locales): "How to Use Cutling",
"Continue", "Done", "Tap a cutling and it's typed where you're writing." (row 1's sentence and U2's line), "Touch and hold
the globe key on your keyboard, then choose Cutling.", "Tap here", "Cutling typed it. You're set.", "Try Me", "Cutling
typed this for me.", "Saved", "Email", "Phone Number", "Address", "New Text Cutling", "Nice! Your cutling is saved.",
"Keyboard Setup", "Edit", "Delete", "Recover", and three more of today's walkthrough's own lines, kept on the strip: "Edit the
text, then tap Back. Your changes save automatically.", "Touch and hold a deleted cutling, then tap Recover." and
"Recovered! Your cutling is back.". One sentence is the setup guide's new one (`fromOtherCards` `try.next`).

No longer shown once every card is built (`spec.json` `retired`): eight of today's thirteen step lines, the two tip
titles that are not also step lines, Skip Tutorial, Leave Tutorial?, Leave, Continue Tutorial and the sentence under that alert. They stay in the
strings files until the unused-key check says no other screen uses them.

## Screens

Every screen applies to iPhone and iPad on iOS 17 through 27. The Mac shows none of it.

### C0. Library, the lessons card

- **Where:** the library (`MainContentView`), above the first row of cards, as wide as the grid.
- **When:** `rules.offer`: `lessonsOffered` is true, `lessonsCardClosed` is false, a lesson is not done. Hidden while
  searching and in Select mode.
- **System controls:** a `Button` holding the card; inside it a second `Button` for close. The ring is a SwiftUI `Circle`
  trimmed into as many parts as there are lessons.
- **Words:** "How to Use Cutling"; `card.next` with the next lesson's title (`rules.next`).
- **States:** shown; gone. A tap opens L0. Close sets `lessonsCardClosed` and shows C1's tip. The last lesson done
  removes it.
- **Motion:** it leaves as a card leaves the grid (`motion.card`).

### C1. Library, card closed

- **Where:** a TipKit popover on the toolbar's Keyboard button, which opens Keyboard settings, where How to Use Cutling is.
- **When:** once, right after the card's close button is pressed. Never after the lessons were finished.
- **System controls:** `popoverTip` with a new `LessonsWhereTip` (`MaxDisplayCount(1)`), title `card.where`, no message,
  no image.

### L0. How to Use Cutling

- **Where:** a sheet over the library holding a `NavigationStack`. From the card it opens directly; from Keyboard
  settings, the settings sheet closes first and this opens, as today's walkthrough starts.
- **System controls:** `AppleSheetPage`; a new `LessonRow` (`AppleSheetRowView` in a `Button` with a trailing mark); a
  close button in the bar (`ToolbarItem(placement: .cancellationAction)`, `xmark`).
- **Words:** title "How to Use Cutling"; subtitle `lessons.count`; four rows (three while fill-ins are off); button
  "Continue", or "Done" when all are done.
- **States:** each row not done (chevron) or done (green `checkmark.circle.fill`). Every row opens its lesson either way.
- **Confirming:** `rules.alreadyDone` is read each time the list is drawn.
- **Leaving and returning:** close, swipe down, or Done. Nothing is asked and nothing is lost: the four flags are all
  there is.
- **Motion:** `motion.tick` when a lesson has just been done.

### U0 to U3. Use a Cutling

- **Where:** pushed in the sheet from row 1, or by Continue while it is the next lesson.
- **System controls:** `AppleSheetPage` with `buttonHidden` until confirmed; `TryField`; `GlobeDemo`; the real keyboards.
- **States** (`practice.states`): U1 another keyboard is up (touch-and-hold line and the picture); U2 Cutling is up (the
  tap line); U3 the field holds a text cutling's value (green line, the setup guide's how-to-switch-back sentence,
  Continue); U0 the keyboard is not added (one line, and the button reads Keyboard Setup and opens the setup guide).
- **Confirming:** the same rule as Switch to Cutling (`typedACutling`). Sets `lessonDone.use`.
- **Leaving and returning:** Back at any time. Continue goes back to the list.

### F1 to F3. Fill a Blank

- **Where:** pushed from row 2. Absent while fill-ins are off.
- **On opening:** if no cutling in the store has a blank, the sample On My Way is added, first in the list
  (`samples.fill`).
- **States:** another keyboard up (as U1); F1 Cutling up: `practice.tapNamed` with the name of the cutling to tap (the
  sample, or the person's first cutling with a blank); F2 the keyboard has posted `fillInShown`: `fill.choose`; F3 the
  field holds a cutling's sentence with its blank filled: `fill.worked`, `fill.next`, Continue. Not added: as U0.
- **System controls:** as U, and the keyboard's own `FillInPanel`, unchanged.
- **Confirming:** `lessons[1].confirm`. Any way of filling counts: an answer key, Type with Your Keyboard, Paste.

### M1 to M4. Make Your Own

- **Where:** pushed from row 3.
- **M1:** `make.lead`, three rows (Email, Phone Number, Address) in the status list's row shape with chevrons, and the
  button New Text Cutling.
- **M2:** the real New Text Cutling sheet, presented over the lessons sheet exactly as + presents it. From a row its Name
  holds the row's label and the cursor is in Text; from the button it is empty, as from +. Nothing is laid over it.
- **M3:** after a save, the page is a practice field: the bar shows a green check and "Saved", the line is
  `practice.tapNamed` with the new cutling's name.
- **M4:** the field holds it: `make.worked`, `make.next`, Continue.
- **Confirming:** the save. Sets `lessonDone.make`. Cancel returns to M1 with nothing changed.
- **Without the keyboard:** after the save, no field: "Nice! Your cutling is saved.", `make.next`, Continue at once.

### E1. Edit, Delete and Recover

- **Where:** pushed from row 4.
- **System controls:** `AppleSheetPage`, three `AppleSheetRowView` rows.
- **Words:** rows Edit, Delete, Recover, each with the strip's own line for that task as its sentence; button
  `edit.button`.
- **States:** a task finished in this run shows a green check on its row.
- **The button** closes the sheet and starts the strip (`rules.editLesson`).

### S1 to S6. The strip

- **Where:** pinned under the bar with `safeAreaInset(edge: .top)` on the library, on the editor it pushes and on Recently
  Deleted. Content scrolls under it.
- **System controls:** a new `LessonStrip`: a symbol, one line, a close button, on `glassEffect(.regular)` (iOS 26 and
  later) or `regularMaterial`.
- **Lines:** the table under The strip's lines.
- **Confirming:** read from the store, never from a tap.
- **Leaving and returning:** the close button ends the practice and leaves the lesson not done. Nothing else is needed:
  every control on every screen works while it is up (`rules.stripScope`).
- **Motion:** `motion.strip`.

## The strip's lines

| Task | On | Symbol | Line |
|---|---|---|---|
| Edit | the library | `pencil` | `strip.edit` |
| Edit | the editor | `pencil` | "Edit the text, then tap Back. Your changes save automatically." |
| Delete | the library, or the editor if opened again | `trash` | `strip.delete` |
| Recover | the library | `arrow.uturn.backward` | `strip.recover` |
| Recover | Recently Deleted | `arrow.uturn.backward` | "Touch and hold a deleted cutling, then tap Recover." |
| Done | wherever the person is | `checkmark.circle.fill`, green | "Recovered! Your cutling is back." |

The name in a line is the sample's name as it is now, read by id, so a renamed Try Me is called by its new name.

## Samples, storage, notices and rules

**Samples** (`spec.json` `samples`). Try Me is added by setup as today. On My Way is new: icon `figure.walk`, a fixed id
in code (`Cutling.fillSampleID`) so every device knows it without a stored key. Both are the app's: neither counts toward
the free five, and recovering either never opens the unlock sheet. Both stay in the library afterwards as ordinary
cutlings the person can change or delete.

**Storage** (`spec.json` `storage`): `lessonDone.use`, `.fill`, `.make`, `.edit`, `lessonsOffered` and
`lessonsCardClosed`, all `Bool` in `UserDefaults.standard`, each written once. `hasSeenInteractiveTutorial` stays as the
flag that lets the contextual tips show, and `SetupGuide.finish()` still sets it.

**Notices** (`spec.json` `notices`): the keyboard posts `com.matsuokengo.Cutling.fillInShown` when its fill-in screen
opens and `fillInHidden` when it closes. A notice that never arrives leaves the page on its tap line, which still reads
true.

**Rules** (`spec.json` `rules`), in short: which lesson is next; what Continue does; how lesson 4 picks its starting
task from the store; that a different cutling tapped on a practice page is typed and nothing is said (`wrongKey`); that
tips wait (`quiet`); the free limit; fill-ins off; and the More menu's triangle (`triangle`).

## System controls and assets

| Need | Where |
|---|---|
| `AppleSheetPage`, `AppleSheetRowView`, `AppleSheetButton`, unchanged | Every page |
| `sheet` with a `NavigationStack`; `ToolbarItem(placement: .cancellationAction)` | L0 |
| `TryField`, `GlobeDemoFitted`, `SystemKeyboardRecorder.cutlingUp`, `typedACutling`, moved into one shared view | U, F, M3 |
| A clear button in `TryField`: `Image(systemName: "xmark.circle.fill")` in a `Button`, shown while the field holds text | U3, F3, M4 |
| Two Darwin notices from `KeyboardViewController`; `SystemKeyboardRecorder` gains `fillInUp` | F2 |
| `ToolbarItem(placement: .principal)` holding a green `Label` | M3, M4 |
| The New Text Cutling sheet (`NewCutlingSheet`, `TextDetailView`), given a starting name and reporting the id it saved | M2 |
| `safeAreaInset(edge: .top)`; `glassEffect` or `regularMaterial` | The strip |
| `contentTransition(.symbolEffect(.replace))`, `contentTransition(.numericText())`, `sensoryFeedback(.success, trigger:)` | Row marks, the count, the strip's symbol |
| `UIAccessibility.post(notification: .announcement, ...)` | Each new strip line |
| TipKit `popoverTip` | C1 |
| SF Symbols: `hand.tap`, `character.textbox`, `plus`, `arrow.uturn.backward`, `checkmark.circle.fill`, `chevron.right`, `globe`, `keyboard`, `xmark.circle.fill`, `envelope`, `phone`, `house`, `pencil`, `trash`, `xmark`, `chevron.left`, `ellipsis`, `figure.walk`, `hand.wave.fill` | `spec.json` `symbols` |
| New files: Swift views and strings only. No picture, no recording | |
| Removed: `Cutling/TutorialOverlay.swift`; six tips and `EditorTipAnchor` in `Cutling/IOSTips.swift`; `docs/tutorial.md` | REL-69g |

Text fields (`spec.json` `keyboardBehaviour`). The practice field, iPhone: it takes focus as the page appears, sits 25 pt
under the title and never moves; the page's bottom inset is the keyboard; when the keyboard's fill-in screen opens the
keyboard grows and the inset follows it, the field and the line staying where they are; when the lesson is confirmed,
Continue appears 4 pt above the keyboard, which stays up. iPad: the form sheet moves up with the keyboard as iOS moves
every form sheet; with a hardware keyboard no keyboard is on screen, the hold line shows and Back is the way out. Name
and Text in New Text Cutling are the editor's own and behave as today. The strip is at the top, so no keyboard covers it.
Android: n/a, Cutling ships on iOS and macOS only.

## Motion

Nothing added here loops, so there is no seam to plot. The one loop on these pages is `GlobeDemo`, built for the setup
guide and reused unchanged; `check.mjs` measures its touch mark across the seam again (speed 0, acceleration 0, jump 0).
Frames of the two changes of state are on `09-motion`; the strip's growth from one line to two is drawn frame by frame
there.

| `motion.tick`, a lesson row when its lesson has just been done | Mock |
|---|---|
| The list is back; wait | 0.35 |
| The chevron shrinks to 0.8 and fades | 0.15 |
| The check grows from 0.8 and appears; the count rolls; success haptic | 0.2 |

| `motion.strip` | Mock |
|---|---|
| Arrives: fades in while moving down 8 | 0.3 |
| A task is done: the symbol is replaced by the green check; success haptic | 0.2 |
| The check stays | 0.9 |
| The line fades out | 0.12 |
| The next line fades in, its symbol takes the check's place, and the strip's height follows the line | 0.13 |
| After the last task the strip stays, then leaves | 3 |
| Leaves: fades out | 0.25 |

Built with the system's own transitions (`symbolEffect(.replace)`, `.smooth`); the times are what the mock draws. With
Reduce Motion nothing slides or scales: marks, lines and the strip cross-fade.

## Cards

Each card's proof is the builder's own screenshots, on an iPhone and an iPad in light and dark, set beside the named mock
image at the same scale, with the card's value table filled in: the mock's value beside the value measured on the built
page. Any difference is a defect on the card. Cards that change no layout say so.

Build order: REL-69a first; REL-69b next, since c and d stand on its page; c, d, e and f in any order; REL-69g with e,
which replaces the last of the old modifiers; REL-69h beside everything; REL-69i alone.

### REL-69a. How to Use Cutling opens a list of four lessons, each done or not done

New `Cutling/Lessons.swift` (the lesson list, its stored flags, `LessonRow`). Touches `Cutling/KeyboardView.swift` (the
About row), `Cutling/MainContentView.swift` (presents the sheet). Mock: `screens/L0`, `L0d`, `L0p`; sheets `01`, `07`,
`08`, `09`.

Acceptance:
- How to Use Cutling in Keyboard settings closes settings and opens the lessons sheet over the library. No overlay
  starts.
- The title is "How to Use Cutling" and the subtitle counts the lessons done, "1 of 4 done".
- The rows are, in order, Use a Cutling, Fill a Blank, Make Your Own, Edit, Delete and Recover, each with its symbol in
  the brand colour, its title and its sentence. While `FillIns.isOn` is false Fill a Blank is absent and the count is of 3.
- A row not done ends in a chevron; a done row ends in a green `checkmark.circle.fill`. Both open the lesson.
- Each time the list is drawn, Use a Cutling is done if `setupTypedOnce` is true and Make Your Own is done if the store
  holds a cutling that is not a sample.
- Continue opens the first lesson that is not done and can run here (`rules.next`). With every lesson done the button
  reads Done and closes the sheet.
- The close button and a swipe down close the sheet without asking.
- The four flags survive a force-quit, and nothing sets one back to false.
- Coming back from a lesson finished a moment ago, that row's mark changes as `motion.tick` gives it, with a success
  haptic.
- VoiceOver reads a row as its title, its sentence and, when done, "Done".

| Element | Mock | Built |
|---|---|---|
| Rows | 22 apart; symbol 34 pt in a 48 column; 11 to the text; 2 between title and sentence | |
| Mark | Check 22 pt `systemGreen`; chevron 14 pt `tertiaryLabel`; in a 22 frame, 10 from the text, centred on the row | |
| Header | Title `title2` bold; subtitle `title2` `secondaryLabel`, 2 under it; 25 to the first row | |
| Button | 52 high, 37.5 above the sheet's bottom edge | |

Contexts: what the account bought (n/a: the list is the same free or unlocked); language (76; a long title wraps and the
mark stays centred on the row; `lessons.count` has no noun to pluralise); switches (fill-ins off: three rows; Reduce
Motion: the mark cross-fades; the largest Dynamic Type: the page scrolls and the button stays); device (iPhone SE: four
rows fit above the button; iPad form sheet, `L0p`); data (none done, some, all; a 1.x library of hundreds: Make Your Own
arrives done); client (iOS 17: `symbolEffect(.replace)` and `numericText` exist from 17.0); entry (the card and the
settings row open the same sheet); way out (close, swipe, Done). Who acts: n/a, one person.

Neighbours: every route to the same outcome (a lesson is done by its own page, by setup's page for lesson 1, or by a
cutling made anywhere for lesson 3; all three write the same flag); replay (a done lesson done again writes nothing and
shows no second tick); a resume finds its work (the flags are in `UserDefaults`, read on every drawing); the list is
closed (the About row's `TutorialCoordinator.shared.start()` is the only caller that started the old walkthrough;
`hasSeenInteractiveTutorial` keeps its readers in `CutlingApp` and `MainContentView`); absent differs from failing (a
missing flag reads false, which shows the lesson as not done: the safe side). Exits, ownership, partial failure: n/a,
four flags each written once.

### REL-69b. Use a Cutling: the practice page, shared with Switch to Cutling

New `PracticePage` in `Cutling/Lessons.swift`. Touches `Cutling/SetupFlows.swift` (`SetupGuide.tryPage`, `TryField`,
`typedACutling` move into the shared view; Switch to Cutling keeps its look, its Skip and its identifiers). Mock:
`screens/U0`, `U1`, `U2`, `U3`, `U1s`; sheets `02`, `07`, `08`.

Acceptance:
- The page's title is "Use a Cutling". It has no subtitle, a Back button, and no bottom button until the lesson is
  confirmed.
- While the field is empty and another keyboard is up: the touch-and-hold sentence led by `globe`, and `GlobeDemo` under
  it by the same room rule as Switch to Cutling (absent under 120 pt of room).
- While Cutling's keyboard is up: "Tap a cutling and it's typed where you're writing." led by `hand.tap`. No picture.
- When the field holds the value of any text cutling: the green line "Cutling typed it. You're set.", the setup guide's
  `try.next` sentence under it, and Continue 4 pt above the keyboard. `lessonDone.use` is set.
- While the field holds text it shows a clear button at its trailing edge; pressing it empties the field and the page
  returns to the line for the keyboard that is up. The lesson stays done.
- Continue goes back to the list.
- While the keyboard is not added (`KeyboardStatus`): no field; one line led by `keyboard`, `practice.needsKeyboard`; the
  button reads "Keyboard Setup" and opens the setup guide. Returning with the keyboard added shows the field.
- If the store holds no text cutling when the page opens, Try Me is added again, as setup adds it.
- Switch to Cutling in the setup guide looks and behaves as its own card (REL-65c) says, on the same view.

| Element | Mock | Built |
|---|---|---|
| Field | 44 high on one line, radius 22, 16 side padding, 11 above and below its text | |
| Clear button | 17 pt `tertiaryLabel`, 8 from the text | |
| Field to line | 12 | |
| Line | Symbol column 24, symbol 20 pt, 12 to the text, `body` | |
| Line to picture | 12 | |
| Green line | Symbol 15 pt, 6 to the text; the next sentence 6 under it, `subheadline` `secondaryLabel` | |
| Continue | 52 high, 4 above the keyboard | |

Keyboard: as under System controls. The field never moves; nothing rides the keyboard until Continue does.

Contexts: language (one new title, one new sentence; everything else exists); switches (Full Access off: the try works
without it; Reduce Motion: the picture holds its still); device (iPhone SE: the line alone, `U1s`; iPad; a hardware
keyboard: no keyboard on screen, the hold line shows and Back is the way out; landscape: under 120 pt of room, so the
line alone); data (a library of pictures only: Try Me is added so there is something to tap; a library of hundreds: any
of them counts); client (a keyboard process still running the previous build posts `keyboardShown` as today); entry (row
1, Continue, and a replay from a done row); way out (Back, Continue). Account, who acts: n/a.

Neighbours: every route to the same outcome (the keyboard reaches the field by the globe, by cycling, or by being the
last one used: the state reads which keyboard is up, never how; lesson 1 is done here or in setup, one flag); replay
(typed again, nothing more is written); absent differs from failing (no Darwin notice ever arriving reads as "another
keyboard is up" and shows the hold line: the safe side); the list is closed (`KeyboardJourneyUITests` and
`OnboardingCaptureUITests` find Switch to Cutling by `keyboardTestField` and `continueButton`, which the shared view
keeps). Exits, ownership, old client: n/a.

### REL-69c. Fill a Blank: a sample with a blank, and a line that follows the keyboard into it

Touches `Cutling/Lessons.swift`, `Cutling/CutlingStore.swift` (the sample's id; the free-limit count; recover),
`CutlingKeyboard/KeyboardViewController.swift` (two notices), `Cutling/SystemKeyboardHeight.swift`
(`SystemKeyboardRecorder.fillInUp`). Mock: `screens/F1`, `F2`, `F3`, `F2s`; sheets `03`, `08`.

Acceptance:
- Opening the page while no cutling in the store has a blank adds On My Way: its name and text in the person's language,
  the blank a choice of three with the first picked, icon `figure.walk`, first in the list. If it is in Recently Deleted
  it is recovered instead. The keyboard shows it without a relaunch.
- Opening the page while a cutling with a blank exists adds nothing, and the line names that cutling.
- Cutling's keyboard up: the line is `practice.tapNamed` with that name in bold, led by `hand.tap`.
- When the keyboard's fill-in screen opens, the line becomes `fill.choose`, led by `character.textbox`. When it closes
  with nothing typed, the tap line returns.
- When the field holds the text of a cutling that has a blank, every blank filled: the green line `fill.worked`,
  `fill.next` under it, Continue. `lessonDone.fill` is set. Filling by an answer key, by Type with Your Keyboard or by
  Paste all count.
- Neither sample counts toward the free limit anywhere the count is read, and recovering either never opens the unlock
  sheet or the limit alert.
- On My Way stays in the library afterwards. Changing or deleting it does not undo the lesson.
- While `FillIns.isOn` is false the lesson is absent and no sample is added.
- The keyboard's fill-in screen itself is unchanged.

Layout: the page is REL-69b's; its value table applies. No new element.

Keyboard: the keyboard grows when its fill-in screen opens. The field and the line stay where they are and stay visible
on an iPhone SE (`F2s`).

Contexts: language (`sample.fill.value` is written per language with its three answers as whole phrases; **Insert** and
**Ask Each Time** as the keyboard's and the app's own strings write them; right-to-left: the keyboard already mirrors
its sentence); switches (fill-ins off; Full Access off: answer keys work without it); device (iPhone SE, `F2s`; iPad); data
(the person already has cutlings with blanks: theirs is named and none is added; the named cutling is first in the list,
so it is on the keyboard's first row); client (a keyboard process on the previous build posts no fill-in notice: the tap
line stays, which still reads true); entry (row 2, Continue, replay); way out (Back, Continue). Account: the sample is
free of the limit. Who acts: n/a.

Neighbours: every exit (the sample deleted goes to Recently Deleted like any cutling and leaves after 30 days; the
lesson recovers or re-adds it only when its page opens and no cutling has a blank); every route to the same outcome (see
the three ways of filling above); ownership (the fixed id means two devices that each add the sample make one synced
record; on any device the count leaves that id out); replay (opening the page twice adds once: the id is looked for
first); partial failure (the store refusing the add at its text limit leaves the page with the first cutling that has a
blank, or with lesson 1's line if there is none); the list is closed (every reader of `starterCutlingID` also leaves out
the fixed id: `countedCount`, the counted list, `needsUnlock` on a recover, the keyboard's "of free" toast, and the Mac,
which shares `CutlingStore`); absent differs from failing (no notice: the tap line). Old client: an earlier build that
syncs the sample down counts it as an ordinary cutling, as it counts a synced Try Me today.

### REL-69d. Make Your Own: three starts, the real editor, then their own cutling typed

Touches `Cutling/Lessons.swift`, `Cutling/NewCutlingSheet.swift` and `Cutling/TextDetailView.swift` (a starting name; the
saved id handed back). Mock: `screens/M1`, `M2`, `M3`, `M4`; sheet `04`.

Acceptance:
- M1 shows `make.lead`, then three rows, Email, Phone Number and Address, each with its symbol and a chevron, and the
  button "New Text Cutling".
- A row opens the same New Text Cutling sheet + opens, over the lessons sheet, with Name holding the row's label and the
  cursor in Text. The button opens it empty.
- In that editor nothing is overlaid, nothing is disabled, Cancel and swipe-down behave as they do from +, and no TipKit
  or Siri tip shows.
- Saving goes through the same path as +: the same limits, the same unlock sheet at the free limit.
- After a save, `lessonDone.make` is set and the page shows: a green check and "Saved" in the bar's centre; the practice
  field; the line `practice.tapNamed` with the saved cutling's name.
- When the field holds that cutling's text: the green line `make.worked`, `make.next` under it, Continue.
- With the keyboard not added: after a save there is no field; "Nice! Your cutling is saved.", `make.next`, and Continue
  at once.
- After Cancel the page is M1 again and nothing has changed.

| Element | Mock | Built |
|---|---|---|
| Lead | `body` `secondaryLabel`, 12 above the first row | |
| Row | 44 high; symbol 22 pt in the 48 column; 11 to the label; label `body`; chevron 13 pt `tertiaryLabel`; separator 0.5 from the text column | |
| Bar status | Symbol 15 pt, 5 to the text, `subheadline` semibold `systemGreen` | |

Keyboard: Name and Text are the editor's own fields and are not changed. The practice field after the save is REL-69b's.

Contexts: what the account bought (at the free limit the save opens the unlock sheet, as from +; after unlocking the
save completes and the lesson is done); language (the three labels and the button exist; three new strings); switches
(the keyboard not added: the typing is left out); device (iPhone SE: three rows and the button fit; iPad: the editor is
the form sheet it is from +); data (a name already in use: allowed, as from +; a cutling saved with a blank in it: the
typed check is REL-69c's rule); entry (row 3, Continue, replay, which makes another cutling if the person saves one);
way out (Back, Cancel, Continue). Who acts: n/a.

Neighbours: every route to the same outcome (a cutling made with + outside the lessons marks this lesson done the next
time the list is drawn); every exit (the cutling is the person's: it counts toward the free five and deleting it does
not undo the lesson); replay (a second save is a second cutling, which is what the person asked for); the list is closed
(every caller of `NewCutlingSheet` and of `TextDetailView`'s initialiser is walked when the starting name is added: +,
the Shortcuts draft, the Control Center control, Add from Clipboard); partial failure (a save the store refuses shows
the store's own alert and leaves the editor open, as from +). Ownership, old client: n/a.

### REL-69e. Edit, Delete and Recover: three tasks in the real library, named by one line under the bar

Touches `Cutling/Lessons.swift` (the page, `LessonStrip`, the practice's state), `Cutling/MainContentView.swift`,
`Cutling/TextDetailView.swift`, `Cutling/RecentlyDeletedView.swift` (the strip in place of the old bar),
`Cutling/CutlingGrid.swift` (scroll to the sample once). Mock: `screens/E1`, `S1` to `S6`; sheets `05`, `06`, `09`.

Acceptance:
- E1 shows three rows, Edit, Delete and Recover, each with the strip's line for that task, and the button
  `edit.button`. A task finished in this run shows a green check on its row.
- The button closes the sheet. The task to start is read from the store (`rules.editLesson`); Try Me is added again if
  it is in neither the library nor Recently Deleted. The strip arrives under the library's bar and the grid scrolls once
  so Try Me's card is in view.
- The strip shows the symbol and line the table The strip's lines gives for the task and the screen the person is on.
- Edit is done when Try Me's text differs from what it was when the task began. Delete is done when its id is in
  `recentlyDeleted`, by any road: the card's menu, Delete Cutling in the editor, Select and Delete. Recover is done when
  its id is back in `cutlings`.
- When a task is done the strip's symbol becomes a green check with a success haptic, stays 0.9 s, and the next line
  takes its place, the old line gone before the new one appears. VoiceOver announces each new line.
- After Recover the strip reads "Recovered! Your cutling is back." for 3 s and leaves; `lessonDone.edit` is set; the
  library card leaves.
- While the strip is up no control on any screen is disabled, dimmed, hidden or intercepted: search, Select, the More
  menu, Delete All, the system Back button and the swipe back all work.
- The strip's close button ends the practice. The lesson stays not done and nothing is put back.
- If Try Me is deleted for good during Recover, the strip leaves and the lesson stays not done.
- Sending the app to the background and returning keeps the strip. After a relaunch there is no strip; starting the
  lesson again begins at the task the store shows.
- Recovering Try Me never opens the unlock sheet or the limit alert.
- On an iPad and in landscape the strip is at most 560 pt wide, centred.

| Element | Mock | Built |
|---|---|---|
| Strip | 16 from each side, 4 under the bar, 8 above the content; at least 52 high, 58 with two lines; radius 26; 1 pt edge; shadow 4 down, 16 blur | |
| Inside | 14 side padding, 10 above and below; symbol 20 pt in a 28 frame, brand colour; 10 to the line; line `subheadline`; 10 to the close button | |
| Close button | 30 circle `tertiarySystemFill`, `xmark` 11 pt `secondaryLabel` | |
| Check | 20 pt `systemGreen`, in the symbol's place | |

Keyboard: the strip is at the top; the editor's keyboard never covers it. No new text field.

Contexts: language (in a long language a line runs to three lines: the strip grows and the content's inset follows; the
name in the line is the sample's own); switches (Reduce Motion: cross-fades; Reduce Transparency and Increase Contrast:
the system's material answers them); device (iPhone SE; iPad; landscape; a narrow Split View: the strip takes the width
it has); data (a library of hundreds: the grid scrolls to Try Me once; search hiding Try Me: the line still names it and
nothing forces search shut; Try Me renamed: the line uses the new name; Try Me pinned: it is in Pinned and the scroll
finds it there); client (iOS 17 to 25: `regularMaterial`); entry (E1's button only); way out (the close button,
finishing, or simply leaving the library, after which the strip is where the person left it). Account: Try Me is free of
the limit. Who acts: n/a.

Neighbours: every exit (each task's state is the store's own, so undoing it by hand, such as recovering Try Me before
Delete is noticed, simply leaves the task where the store says it is); every route to the same outcome (the three roads
to a delete above; a recover from the card's menu; a delete arriving from another device by sync also counts, since the
store is what is read); replay (the lesson done again runs the same three tasks and writes nothing new); a resume finds
its work (the starting task is read from the store, which survives a relaunch; no step number is stored); the list is
closed (every `tutorialOverlay`, `tutorialHUD`, `tutorialFirstRecoverCard`, `tutorialGuardsDismiss`,
`tutorialInterceptsBack`, `allowsSearch` and `recoverRowEnabled` call on these three screens goes, with REL-69g); absent
differs from failing (Try Me in neither list is absent and is added again; a store that cannot add it leaves the sheet
open with the store's own alert); a recheck at the delete (n/a: the lesson deletes nothing itself). Ownership, partial
failure, old client: n/a, the lesson writes one flag.

### REL-69f. A card in the library offers the lessons, and says where they live when it is closed

Touches `Cutling/MainContentView.swift` and `Cutling/CutlingGrid.swift` (the card above the grid), `Cutling/IOSTips.swift`
(`LessonsWhereTip`), `Cutling/SetupFlows.swift` (`finish()` sets `lessonsOffered`). Mock: `screens/C0`, `C1`; sheets `01`,
`07`.

Acceptance:
- On an install that began on 2.0, after the setup guide's last page, the library's first item is the card: a ring in
  as many parts as there are lessons with the done ones in the brand colour, "How to Use Cutling", and "Next: " with the
  next lesson's title.
- A tap on the card opens the lessons sheet. A tap on its close button removes it, sets `lessonsCardClosed`, and shows
  the tip `card.where` once on the toolbar's Keyboard button.
- When the last lesson is done the card leaves the next time the library is shown, and no tip follows.
- The card is not counted in "N Cutlings", cannot be selected, dragged or pinned, and is absent while searching and in
  Select mode.
- With the library empty the card stands above the empty state.
- Someone who updated from 1.x never sees the card.
- VoiceOver reads the card as "How to Use Cutling", the count, and the next lesson; its close button reads "Close".

| Element | Mock | Built |
|---|---|---|
| Card | The grid's width, 76 high, radius 24, the cards' own surface, 12 above the first row of cards | |
| Inside | 16 side padding; ring 36 across, 4 thick, round ends; 12 to the text; title `headline`, next line `subheadline` `secondaryLabel`, 2 apart | |
| Close button | 30 circle `tertiarySystemFill`, `xmark` 11 pt `secondaryLabel` | |

Contexts: language (a long lesson title on the second line truncates at the tail; the title wraps to two lines and the
card grows); switches (Dynamic Type: the card grows with its text); device (iPad and landscape: the card is as wide as
the grid up to 560 pt, at the leading edge); data (an empty library; a library of hundreds: the card is first and
scrolls away with the grid); client (n/a); entry (the library only); way out (its close button, or finishing). Account,
who acts: n/a.

Neighbours: every exit (closed is for good; the lessons stay under How to Use Cutling, which the tip says); replay (the
close pressed twice in a row writes once and shows one tip, `MaxDisplayCount(1)`); the list is closed (the card is a
header above the grid's sections, not an item, so the diffable data source, drag and drop, Select and the count never
see it); a later writer (`lessonsCardClosed` is written after the card's removal is committed); absent differs from
failing (`lessonsOffered` missing reads false: no card, the quiet side). Ownership, partial failure, old client: n/a.

### REL-69g. Today's walkthrough is removed

Deletes `Cutling/TutorialOverlay.swift`; removes `EditorNameTip`, `EditorTextTip`, `EditorSaveTip`, `EditorBackTip`,
`EditorDeleteTip`, `RecoverWhereTip` and `EditorTipAnchor` from `Cutling/IOSTips.swift`; removes every use in
`MainContentView`, `CutlingGrid`, `CardView`, `TextDetailView`, `RecentlyDeletedView`, `KeyboardView` and `CutlingApp`. Replaces `docs/tutorial.md` with a page for the lessons and corrects `.claude/rules/app-code.md` and
`docs/onboarding-strings-brief.md` (TU1), which describe the old one. No mock: nothing new is drawn.

Acceptance:
- No type or modifier named for the tutorial remains in the app, and the app builds for iOS and for the Mac.
- With no lesson running and with one running, every control behaves the same: Delete All in Recently Deleted is live
  whenever there is something to delete, search opens, the editor's Cancel and Back are the system's.
- `FillInTip`'s transient flag is named `lessonActive` and is true exactly while a lesson page or the strip is up
  (`rules.quiet`); the Shortcuts teaching's "the walkthrough is not running" reads the same flag.
- `SetupGuide.finish()` still sets `hasSeenInteractiveTutorial`, and every tip gated on it shows as before.
- `TutorialFillInUITests` and `TutorialLeftoverTipUITests` are replaced by one walk of the four lessons; every other UI
  test that mentions the tutorial is read and either left (it only sets the flag) or corrected.
- The retired strings are still in the strings files.

Contexts: n/a, nothing new is shown. Client: someone part-way through the old walkthrough when they update finds no
overlay and the lessons under How to Use Cutling; nothing of theirs was held by it.

Neighbours: the list is closed (the 38 files under `CutlingUITests` that mention the tutorial, most only to pass
`-hasSeenInteractiveTutorial`, which keeps its meaning; the two documents above;
the strings the unused-key check will later name); the old client (the walkthrough stored one flag, which keeps its
meaning). Writes: none.

### REL-69h. The new words exist in all 76 languages

Touches every `Cutling/*.lproj/Localizable.strings`. No mock.

Acceptance:
- The 25 keys in the Words table are keys in all 76 locale folders, hand-translated from the meaning with the screen in
  view (the `blind-translation` skill), never machine-translated.
- In each language **Insert** in `fill.choose` is that language's `Insert` in `CutlingKeyboard`'s strings, and **Ask Each
  Time**, **Delete** and **Recently Deleted** are the app's own.
- `sample.fill.value` keeps its braces, colon and bars in every language, parses to one blank with three answers, and
  reads as a sentence with each answer in place.
- `plutil -lint` passes on every file, and `node check.mjs` no longer needs the 25 as new.

Contexts: language (all of it; `lessons.count`, `card.next` and the longest lesson title are checked on L0 and C0 at
375 pt wide in the three longest languages). Others n/a. Neighbours: the list is closed (the lessons are iPhone and iPad
only, so the Mac's strings need none; the sample's text syncs to a Mac in the language of the device that added it).

### REL-69i. Keyboard Setup's warning triangle shows only while the keyboard is not added

Touches `MainContentView.refreshKeyboardStatus`. Parked here by the setup guide's spec (its Left out, first item). No
mock: one symbol in an existing menu row.

Acceptance:
- With the keyboard added and Full Access off, the More menu's Keyboard Setup row shows `keyboard.badge.ellipsis` and no
  second warning row.
- With the keyboard not added, it shows `exclamationmark.triangle` as today.

Contexts: switches (the four combinations of keyboard and Full Access). Others n/a. Neighbours: the list is closed
(`keyboardNeedsAttention` has two readers, both in the More menu; You're All Set shows Full Access off as a plain word,
which this now agrees with).

## Not confirmed

- Nothing was built or run. The stand-ins for the library, the editor, Recently Deleted and the keyboard's fill-in screen
  are drawn from captures of 2026-11-22 and from the source, not measured.
- That the New Text Cutling sheet can be given a starting name and hand back the id it saved was read from its callers,
  not tried.
- That two devices each adding the fixed-id sample end as one synced record needs a check on two devices.
- The iPhone SE artboards (`U1s`, `F2s`) use estimated sheet and keyboard heights, as the setup guide's do.
- That a Darwin notice posted from the keyboard's fill-in screen reaches the app with Full Access off was not tried;
  `keyboardShown` does today, by the same call.
- In German the keyboard's `Insert` is "Text einfügen"; `fill.choose` must carry that exact word there, and the same
  check is owed in every language.
- Today's frames are from 2026-11-21, in light only, and on a screen of another shape than the mocks' iPhone 17.

## Check output, 2026-12-04

The 33 reused strings counted are the 22 this design shows, 9 that only the stand-ins draw (the library's and the
editor's own labels) and 2 of today's walkthrough's lines drawn in the Now columns. With a number and a sentence planted
in a copy of `mock.html` the script printed both ("number not in spec.json: 317", "words not in spec.json: "Tap here to
begin now"") and exited 1.

```text
$ node check.mjs --images ~/Downloads/Claude/cutling-walkthrough --doc ../walkthrough.md
numbers in mock.html: 170, all in spec.json: true
sentences in mock.html: 0
new strings: 25, each on a screen: true, already in the app under the same words: 0
reused strings in every one of the app's 71 other locales: 33 of 33; the keyboard's own in its 71: 3 of 3
lessons: 4, strip lines: 8, text styles: 36, screens: 25, sheets: 10, numbers in the build spec's value tables: 79
loops added: 0; GlobeDemo's seam, reused: speed 0, acceleration 0, jump 0
images found: 70 of 70
nothing in the mock that spec.json lacks
```
