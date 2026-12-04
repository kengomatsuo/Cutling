# How the best apps teach their basics in the app, and what Cutling's walkthrough should become (REL-69)

Written 2026-12-04. Every screen named here was looked at that day and is a file in `walkthrough/`; the source of each is a row in `walkthrough/notes.md` (42 rows: 40 on disk, 2 looked at and not usable). Frames come from Mobbin (whole flows, full size), from recordings cut into frames, from Apple's pages and from pages read in Chrome. Other apps' on-screen sentences are described, not copied, apart from short labels. UNSURE marks what I could not confirm. No app source was changed.

## The short answer

None of the apps that teach well do what Cutling does today, which is to dim the real screen, lock every control but one, and count thirteen steps out loud. The good ones do four things instead, and the best do them together:

1. **They build a small stage for the lesson** (Craft, Apple's Try Scribble, Wispr Flow, Tinder, Duolingo). A blank page with one made-up thing on it, whose own words say what to do with it. Nothing real can be broken, a mistake is undone with one button, and the lesson is two to five skills.
2. **They put lessons in the library as things the person keeps** (Things' tutorial project, Notion, ClipKeyboard). Each sample item's name is a lesson and its text says what to try. Nothing is locked, it survives a quit, and it can be thrown away or made again.
3. **They keep a short list the person can leave and come back to** (Discord, Coinbase, monday.com). Three or four tasks on a card on the home screen; each opens the real place with one slim strip naming the task, which ticks itself and offers the next.
4. **They leave everything else to single tips, days apart** (Apple's TipKit guidance, WhatsApp).

Two more facts decide the rebuild. First, the closest rival with source to read (ClipKeyboard) and the best keyboard app seen (Wispr Flow) both teach **using** before **making**, on samples the app supplies, on a page inside the app where the keyboard is up. Cutling teaches making first and never teaches the keyboard at all. Second, Cutling's fill-in lesson teaches putting a blank in from the editor, while what a person has to learn is filling one on the keyboard, which the walkthrough never shows (`docs/fill-ins-flow.md`).

The ranked recommendation is at the end.

## What is being compared: Cutling today

![Cutling today](walkthrough/cutling/t14-add-step.png)

`Cutling/TutorialOverlay.swift`, described in `docs/tutorial.md` (notes row 1). Started only from How to Use Cutling. The library is dimmed, a green ring marks the one control to press, a floating card carries one line, and a bar at the bottom shows a progress line, "2 / 12" and Skip Tutorial. Thirteen steps (twelve with fill-ins off): intro, add, name, fill-in, save, celebrate, open, save the edit, open, delete, go to Recently Deleted, recover, celebrate. Each waits for the real action. Everything but the target is disabled. It makes, edits and deletes a real cutling in the person's own library. Leaving is Skip Tutorial or a "Leave Tutorial?" alert; coming back starts again from step one. A wrong tap does nothing and says nothing. Frames: `walkthrough/cutling/t13-first-step.png`, `t14-add-step.png`, `t15-name-step.png` (shot 2026-11-21). A fresh run of `TutorialFillInUITests` was queued on the device queue (ticket `t1796352942107-d41c`) and had not run when this was written.

Setup already has one practice page, Try It: a field, one line, and the keyboard holding a starter cutling named Try Me that setup adds to the library; a green line appears when it typed (`keyboard-setup-compare/cutling/c13-try-it-cutling-keyboard-up.png`, `c14-try-it-worked.png`, row 39).

## P1. A practice page built for the lesson

![P1](walkthrough/sheets/P1-practice-page.jpg)

Left to right: Craft before, Craft done, Craft with the real panel open, Apple's Try Scribble, Arc Search, Tinder, Duolingo's wrong answer.

**Ships it:** Craft (rows 2, 3; `walkthrough/sheets/craft-tutorial.jpg`), Apple's Try Scribble in iPadOS Settings (row 33; `walkthrough/shots/v-apple-try-scribble-0084.jpg` to `-0104.jpg`), Wispr Flow (row 13; `walkthrough/sheets/wispr-setup.jpg`), Arc Search (row 14), Tinder (row 15), Duolingo (row 8; `walkthrough/sheets/duolingo-lesson-ko.jpg`), Turo's replica calendar (row 17).

| | What the apps do |
|---|---|
| How it starts | Craft: one greeting page with one button, straight after sign-in. Tinder: a card with Start tutorial and Skip. Duolingo: the lesson is the first thing, before any account. Arc: the try is a page of onboarding. Apple: a row in Settings, opened by choice |
| How a step is shown | One page per skill. A title naming the skill, one sentence, and one made-up object whose own text is the instruction: Craft's block says to long press it and move it to the top; Apple's practice line says to scratch out a word to delete it. Arc draws "Try it!" by hand with an arrow to the one lit button beside five ready-made examples. Tinder uses three large words and a hand glyph on an empty stage. No overlay, no spotlight, nothing dimmed |
| How a step is confirmed | Craft: Next is grey until the person has done it, then blue (`mobbin/craft-tutorial-02.jpg`, `-05.jpg`). Wispr: the keyboard's strip says it worked and only then Next appears (`mobbin/wispr-setup-10.jpg`). Arc: a check mark over the played result. Tinder: the words tilt and a heart grows while the finger is still moving. Duolingo: a green panel with one word and Continue. Apple: nothing at all; the word vanishing is the confirmation |
| Leaving and coming back | Skip top right on every page (Craft, Wispr, Arc from the second lesson). Duolingo: an x beside a bar that shows length without a number. Apple: Done, and the sheet stays in Settings for good. UNSURE whether Craft's or Tinder's can be opened again later; no frame of that |
| Mistakes | Craft: Reset, top left, puts the block back. Apple: Replay plays the gesture. Duolingo: a red panel says try again, and the missed item comes back at the end under a "Previous mistake" label until it is right (`mobbin/duolingo-lesson-ko-12.jpg`, `-15.jpg`). Turo: a red panel that says which part was right (`mobbin/turo-checklist-08.jpg`). In all of them the thing practised on is made up, so nothing real is harmed |
| How long | Craft 2 skills. Apple 5, in any order. Tinder 2 practised and 3 only listed on one closing page. Wispr 2 tries, the second a real use. Arc 2 |

**Why it works:** the person looks at one thing and the instruction is on that thing. Apple built its own the same way as Craft, which is the strongest sign this is the house shape on the platform.

**Cutling beside it:** Cutling practises on the real library with the rest of the screen greyed. Its one practice page (Try It) has the right build and stops after one tap.

## P2. Sample content the person keeps

![P2](walkthrough/sheets/P2-sample-content.jpg)

Left to right: Things asks whether to keep the tutorial project; the project; a lesson opened; a lesson with its control lit; Notion's first library; Craft's first library.

**Ships it:** Things 3 (rows 4, 5, 31, 32; `walkthrough/sheets/things-tutorial-project.jpg`), Notion (row 19), Craft (row 3), ClipKeyboard (row 28, code in `competitors/code/clipkeyboard-TutorialFlow.swift`), TextExpander's ready-made groups (row 29, a 2019 recording, UNSURE for 2026), monday.com's sample board (row 9), Atoms' sample habit (row 6).

| | What the apps do |
|---|---|
| How it starts | Things: the last of four first-run callouts points at a project already in the list, says a tutorial project was made, and asks whether to keep it: Sure! or No Thanks (`mobbin/things-onboarding-05.jpg`). Notion and Craft: the pages are simply there. ClipKeyboard: a welcome that says the samples are ready to try and making can wait, with start and "not now" |
| How a step is shown | Things: each to-do's title is the lesson (tap this to-do, create a new to-do, put this to-do in Today, reorder, and so on, eight in all). Opening one shows two lines in its note that begin "Your turn", and the control the lesson is about is lit in the to-do's own bar (`mobbin/things-tutorial-project-02.jpg`, `-04.jpg`). ClipKeyboard: a chip points at the one sample key and says what pressing it does |
| How a step is confirmed | Things: the person ticks the to-do; ticked ones sink to the bottom and the project's pie fills. The app checks nothing. ClipKeyboard: the sample types |
| Leaving and coming back | It is an object in the library. Ignore it, finish it next week, delete it. Things makes it again from Settings, Help, Create Tutorial Project (`mobbin/things-help-02.jpg`, `pages/things-support-tutorial-project.txt`) |
| Mistakes | There are none to make. The project's own note says to play around in it and that a new one can be made |
| How long | Things: 8 small lessons under one heading, then a second heading for setup. ClipKeyboard: 3 samples (a snippet, a template with a blank, a stack). Notion: 1 how-to page and 3 examples |

**Why it works:** the lesson is made of the app's own objects, so learning it is using the app. It needs no mode, no locking and no resume logic.

**Cutling beside it:** the starter cutling Try Me is already one sample. Nothing else in the first library teaches, and the walkthrough asks the person to invent and type a cutling as its third step.

## P3. A guided real task: a strip that waits for the real action

![P3 and P5](walkthrough/sheets/P3-P5-guided-task-and-checklist.jpg)

Left to right: Cutling today; Discord's card in the sidebar; its three tasks; the strip over the message box; the strip offering the next task; Coinbase's card.

**Ships it:** Discord (row 16; `walkthrough/sheets/discord-checklist.jpg`), Plants vs. Zombies level one as the game form (row 24), Wispr's hint inside its keyboard (row 13), Arc's one pointer on first real use (row 14), and Cutling today (row 1).

| | Discord | Plants vs. Zombies | Cutling today |
|---|---|---|---|
| How it starts | A small card in the sidebar, "Get Started 0/3", that the person opens | Level one is the lesson; it is never called a tutorial | A row in settings |
| How a step is shown | The real screen, undimmed and unlocked, with one slim strip above the message box naming the task | One line of at most eight words in a band at the bottom and a bouncing arrow on the object | Dimmed screen, ring, caption card, and a bar with a count |
| How a step is confirmed | The strip shows a green check, then turns into "Next:" with the next task and an arrow that goes there | The line changes when the action is done; play never stops | It moves on silently |
| Leaving and coming back | Walk away anywhere; the card and its count wait in the sidebar | n/a | Skip Tutorial ends it; replay starts from step one |
| Mistakes | Any message counts, so there is no wrong move | Hints are shown only to players doing the wrong thing (row 25, "adaptive messages") | Every other control is disabled; a wrong tap does nothing and says nothing |
| How long | 3 tasks | 5 lines in the level | 13 steps |

**Why Discord's works and Cutling's does not:** both wait for the real action. Discord's leaves the app usable and puts its words beside the control; Cutling's takes the app away. NN/g's page on overlays (row 30, `pages/nng-instructional-overlays.txt`) says a chain of hints overflows memory and makes an app look hard, and that one hint at a time at the place it applies is the cure.

## P4. A tour of pointers: read, Next, Done

![P4](walkthrough/sheets/P4-tour-of-pointers.jpg)

Left to right: Things (two callouts), Atoms (offer, callout), monday.com, Headspace.

**Ships it:** Things' first run (row 4; `walkthrough/sheets/things-onboarding.jpg`), Atoms (row 6; `walkthrough/sheets/atoms-tutorial.jpg`), monday.com (row 9), Headspace (row 22), Mesh and TradingView (row 23), Notion's two tips (row 19).

| | What the apps do |
|---|---|
| How it starts | Things: a small card, one sentence, one button. Atoms: a card offering Start interactive tutorial or Skip, with a line on where to find it later |
| How a step is shown | An outline round a region and a callout: a bold title of two or three words, one or two sentences, one button. Atoms adds Previous tip. monday.com and Headspace show "2 of 3" |
| How a step is confirmed | By pressing Next. Nothing is done |
| Leaving and coming back | An x on each callout (Atoms, Headspace, monday.com), Skip (Mesh). Things has neither, and only four callouts. Atoms ends on a card saying the tour lives in the profile |
| Mistakes | None possible |
| How long | Things 4 (it groups four rows into one callout to stay there). Every other tour seen: 3 |

**Fit:** good for naming three or four places, useless for teaching a skill, since the person reads and does nothing. Three is the longest chain in the set.

## P5. A checklist the person leaves and returns to

Frames are on the P3 sheet above and in `walkthrough/sheets/discord-checklist.jpg`, `coinbase-getstarted.jpg`, `monday-tutorial.jpg`, `turo-checklist.jpg`.

**Ships it:** Discord (row 16), Coinbase (row 18), monday.com (row 9), Turo (row 17), Alto's Odyssey's three goals per level (row 27), Apple's Tips app, whose home has a Setup checklist row with a count (row 36), My BMW (row 10).

| | What the apps do |
|---|---|
| How it starts | A card on the home screen that is there from the first minute: a title, a bar or gauge, a count (0/3, 2/4, 33%) |
| How a step is shown | A row with an empty circle, a short name, and where it happens. Coinbase's card shows only the next step by name; the full list is one tap away |
| How a step is confirmed | A green check, a struck-through title (monday.com, Alto), the bar moves. At the end one line of praise, and the card leaves the home screen (Discord `mobbin/discord-checklist-11.jpg`, `-13.jpg`; Turo's banner turns green) |
| Leaving and coming back | That is its whole purpose. The card waits with its count |
| Mistakes | Not applicable to the list; each task handles its own |
| How long | 3 (Discord, monday.com, Turo, Alto) or 4 (Coinbase) |

## P6. Tips at the moment (TipKit)

![P6 and P7](walkthrough/sheets/P6-P7-tips-and-lesson-shelf.jpg)

Left to right: Apple's popover tip, WhatsApp's one-line tip, Atoms' list of tutorials, Things' Help page, Apple's Tips app.

**Ships it:** Apple's own apps (a tip in FaceTime, `walkthrough/shots/v-wwdc23-tipkit-0064-tip-in-facetime.jpg`), WhatsApp (row 23), Arc's first-use pointer (row 14), and Cutling's editor tips. Guidance: Apple's HIG (rows 11, 12) and the two TipKit sessions (rows 34, 35).

| | What Apple says and ships |
|---|---|
| How it starts | By rule, never at launch: after the person has been somewhere a few times, when a state is true. One tip a day or a week, so people can find the feature themselves first |
| How a step is shown | A popover pointing at the control, or an inline card. A short title, one or two sentences, a filled symbol, a close x (`shots/apple-hig-tip-popover.png`, `-annotation.png`, `-hint.png`) |
| How a step is confirmed | The tip is invalidated the moment the person does the thing, and never shows again. States sync through iCloud |
| Leaving and coming back | Close it and it is gone. There is no coming back; that is P7's job |
| Mistakes | Tips are held back from people who already did it. Promotions, error messages and steps too long to remember are named as not tips (`shots/v-wwdc23-tipkit-0168-not-recommended.jpg`) |
| Limits | A feature that takes more than three actions is too much for a tip; multistep tasks may deserve a tutorial (`pages/hig-offering-help.txt`). Two tips in order are a TipGroup with ordered priority (`pages/wwdc24-10070-tipkit-transcript.txt`) |

**Cutling beside it:** the walkthrough drives TipKit popovers as forced steps in a sequence, which is the opposite of what a tip is, and is the source of the anchor bugs listed in `docs/tutorial.md`.

## P7. A place where lessons can be replayed

**Ships it:** Atoms' profile sheet of six short tutorials by topic (row 7, `mobbin/atoms-tutorials-menu-02.jpg`), My BMW's list with a check and START on each (row 10), Things' Help page (row 5), Halide's "10 lessons, 10 days" card at the top of settings (row 20; UNSURE what a lesson looks like), Apple's Tips app (row 36, `shots/apple-tips-appstore-1.jpg` to `-3.jpg`), Apple's Try Scribble in Settings (row 33), Alma's pictured how-to for a task outside the app (row 21).

What they share: lessons are **several short named things in a list**, each with its own done mark, each startable alone. Apple's shape for one lesson is a framed phone picture, a title of three or four words, and two sentences. Cutling has the place (How to Use Cutling) and one thirteen-step item in it.

## P8. Teaching without words: games

![P8](walkthrough/sheets/P8-games.jpg)

Top: Plants vs. Zombies (pick up the seed, plant it), Monument Valley (first instruction). Bottom: Monument Valley (second instruction), Alto's Odyssey (a crash, the goal list).

**Ships it:** Plants vs. Zombies level one and its designer's ten rules (rows 24, 25; `pages/gdc-pvz-10-tutorial-tips-notes.md`), Monument Valley chapter one (row 26), Alto's Odyssey's first run (row 27).

| | What the games do |
|---|---|
| How it starts | The first level is the lesson and is never named one. Monument Valley shows its own title only after the first puzzle is solved |
| How a step is shown | The world is cut down to what the lesson needs: one strip of lawn, one plant. One line of at most eight words in a fixed band or beside the object, and an arrow on the object itself. Monument Valley uses five words, then three more when the person reaches the handle |
| How a step is confirmed | The thing happens. The reward is a new piece of the game (a new plant) |
| Leaving and coming back | Alto lists three goals per level; a done one is struck through, the open ones show progress |
| Mistakes | Alto: three words and "tap to continue". Plants vs. Zombies: a hint appears only for players doing it wrong |

**What to take:** show less of the screen instead of dimming it; eight words; do it once; say nothing to someone who is already doing it right; spread the side mechanics out over days.

## P9. The keyboard part, which happens in another app

![P9](walkthrough/sheets/P9-keyboard-in-another-app.jpg)

Left to right: Cutling's Try It; Wispr Flow's first try, its success, its second try; ClipKeyboard's pretend conversation; Wispr's card floating over Settings; Alma's pictures of a place outside the app.

**Ships it:** Wispr Flow (row 13), ClipKeyboard (rows 28, 37), Cutling's Try It (row 39), TextExpander's Notes tab (row 29, 2019, UNSURE for 2026), Wispr's floating card over Settings (row 38), Alma (row 21). Grammarly ends setup with one sentence naming apps to go and type in (`keyboard-setup-compare/shots/v-grammarly-keyboard-installed-0129.png`); UNSURE whether Grammarly, Gboard or SwiftKey teach anything in the app after that, since no readable frame was found (row 41).

Every app that teaches a keyboard teaches it **inside its own app, on a page that is a field and the keyboard**. None of them tries to teach while the person is in Messages.

| | Wispr Flow | ClipKeyboard | Cutling's Try It |
|---|---|---|---|
| The stage | A page whose title is the task, a large field holding grey sample words, the keyboard up | A made-up chat thread with one incoming message, a field, the keyboard with its sample keys | A field and one grey line, the keyboard with Try Me |
| Where the instruction is | Inside the keyboard, with an arrow to the key | A chip pointing at the one sample key | In the page, above the keyboard |
| How it is confirmed | The keyboard's strip says so; Next appears under the field only then | The sample types into the thread | A green line under the field |
| What comes next | A second, richer try: a whole sample email to dictate | A template with a blank to fill, then a stack | Nothing. The walkthrough never returns here |
| Leaving | Skip, top right | "Not now" | Continue is always on |

What iOS allows for the real other-app moment (Apple's page saved by the earlier run, `apple/pages/dev-configuring-open-access-for-a-custom-keyboard.txt`): a keyboard extension can draw only inside its own frame, and without Full Access it can read the app's shared container but not write to it. So in Messages the only place Cutling's words can appear is Cutling's own keyboard, and without Full Access the app cannot learn that a cutling was used there. A hint inside the keyboard can still remember by itself that it was shown, in the keyboard's own storage. Wispr's floating card (row 38) is the one way seen for words to follow a person into another app; it was rejected as heavy in `README.md` and is not needed here.

## What the good ones share

- **Two to five things, never thirteen.** Craft 2, Tinder 2, Wispr 2, Discord 3, monday.com 3, Alto 3, Coinbase 4, Things 4 callouts, Apple's Try Scribble 5 in free order. The longest forced chain of read-and-Next callouts is 3.
- **Using comes before making.** Wispr, ClipKeyboard, Arc and Duolingo hand over something ready and let the person press it. ClipKeyboard's source comments say an earlier version that asked for three blank creations was dropped (row 28).
- **The instruction is on the thing**, or in one fixed band, in about eight words. Nothing is dimmed in any practice page, sample or checklist seen. Only the read-and-Next tours dim.
- **It is offered, and says where it lives.** Things asks whether to keep the project. Atoms and Tinder offer Start or Skip, and Atoms says twice where to find it again.
- **A mistake costs one tap.** Reset, Replay, try again, tap to continue. Because the practice object is made up, nothing real is at risk.
- **The app is never taken away.** Discord, Things and the tips leave every control working.

## Ranked recommendation for Cutling

Ranked by how much each teaches a new person for what it costs to build, and by fit with what Cutling already has. Nothing here is built; these are patterns to mock on the canvas for the owner to pick from.

**1. A practice conversation with the keyboard up, for using a cutling and for filling a blank (P1 with P9).** Take Wispr's page and ClipKeyboard's stage: a made-up message to answer, a field, Cutling's keyboard. Two or three tries, each one screen:
   - answer with a plain sample cutling (the Try It page already does this once);
   - answer with a sample that has one blank: the strip shows the sentence, the person fills the blank, the return key reads Next then Insert. This is the fill-in lesson, taught by filling one, as ClipKeyboard's template chapter does;
   - a third try for a picture only when Full Access is on, since the keyboard needs it to copy an image; otherwise leave it out.
   The words for each try sit inside the keyboard's own strip (Wispr, `mobbin/wispr-setup-08.jpg`). The page's button changes only when the field holds the result, which the app can read itself, with Full Access off, as Try It does today. A Reset link refills the stage (Craft). Skip top right. This is the only pattern here that teaches the keyboard, which is the part of Cutling a person cannot work out in the library.

**2. Sample cutlings that are the lessons, kept or refused (P2).** Take Things' project. Beside Try Me, a few samples whose names are the lessons and whose text says what to try, for the library skills: change me, delete me and bring me back from Recently Deleted. Editing, deleting and recovering are then practised on things that are meant to be thrown away, not on the person's own cutling. Ask once whether to keep them (Things, `mobbin/things-onboarding-05.jpg`), and make them again from How to Use Cutling (Things, `mobbin/things-help-02.jpg`). No locking, no resume logic, and it survives a force-quit, which removes the reason `hasSeenInteractiveTutorial` has to be set when the walkthrough starts.

**3. A short list of lessons with a card that waits (P5, P7).** Take Discord's card and Atoms' list. Four lessons, each startable alone, each with its own done mark: use a cutling, fill a blank, make your own, change, delete and recover. A small card in the library shows the next one and how many remain, and leaves when all are done. How to Use Cutling shows the same four rows. This replaces "2 / 12" with a count a person will finish, and gives the walkthrough a way to be left and resumed that it lacks today.

**4. One slim strip for the one real task, making your own cutling (P3 as Discord builds it).** Making a cutling has to happen in the real editor. Take Discord's strip and the game band: one line of about eight words that names the task, sits clear of the control, ticks when a cutling is saved, and offers the next lesson. The screen stays undimmed and every control stays live. Search need not be forced shut and the Back button need not be intercepted, because nothing is locked.

**5. Single tips, days apart, for everything else (P6).** Today's Date, Time, Clipboard Text, keywords, Shortcuts and Ask Each Time's place in the editor bar are tips by Apple's own test: one or two actions each. Show each once, by rule, a day or more apart, and never to someone who already used it. Where two belong in order, use a TipGroup with ordered priority.

**6. In the other app, let the keyboard speak once (P9, P8's adaptive rule).** The first time Cutling's keyboard opens outside the app, one line in its own strip saying to tap a cutling to type it, gone after the first tap and never shown to someone who has already used it there. Pair it with one closing sentence on the practice page naming where to go and type (Grammarly). UNSURE how this strip should share its row with the existing Full Access bar; that is a design question for the canvas.

**Not recommended:**
- The dimmed, locked, counted overlay (today's build). No app seen ships a chain longer than three of these, NN/g argues against it, and Apple's line is that tips are single and optional.
- A read-and-Next tour of the library (P4). Cutling's library has one obvious control; there is nothing to tour.
- A course with a quiz (Turo), a floating card over other apps (Wispr), a ten-day course (Halide). All heavier than four small lessons need.

**How the four lessons answer the brief's five questions**

| | Use a cutling | Fill a blank | Make your own | Change, delete, recover |
|---|---|---|---|---|
| Pattern | Practice conversation (1) | Practice conversation (1) | Strip over the real editor (4) | Sample cutlings (2) |
| How it starts | Setup's Try It, or its row in the list | Its row, or Next after the first try | Its row or the card | Its row; the samples are in the library |
| How a step is shown | Words in the keyboard's strip | The keyboard's fill-in strip | One line in a slim strip | The sample's own name and text |
| How it is confirmed | The field holds the text; the button turns | The field holds the filled sentence | A cutling is saved; the strip ticks | The sample changed, went, came back; the row ticks |
| Leaving and coming back | Skip; the row stays open in the list | Skip; the row stays open | Nothing to leave; the strip goes when the editor closes | Ignore the samples; make them again later |
| Mistakes | Reset refills the stage | ✕ on the strip cancels, as it does for real; Reset | None possible; Cancel is Cancel | The samples are made to be broken |

## Not found, and unsure

- No readable frame of any teaching inside Grammarly, Gboard or SwiftKey after setup (row 41). The claim that keyboard apps teach inside their own app rests on Wispr Flow, ClipKeyboard, TextExpander's 2019 Notes tab and Cutling.
- Mobbin had no Superhuman or Grammarly teaching flow on iOS and no Apple app's tip popover; Linear, Raycast, Procreate, Paste, Freeform and Journal were not searched one by one (row 42). Nothing above rests on them.
- UNSURE whether Craft's and Tinder's practice pages can be reopened later, and what a Halide lesson looks like.
- TextExpander's Notes tab and sample groups are from a 2019 recording.
- The Plants vs. Zombies recording is the PC build (its lines say click); the level is the same one the designer's talk describes. The Monument Valley recording is from 2014 and low resolution.
- Cutling's own walkthrough frames are from 2026-11-21. A fresh run was queued (`t1796352942107-d41c`) and had not started.
- Mobbin's frames of Discord and Tinder show other people's names and blurred photos as Mobbin published them.
