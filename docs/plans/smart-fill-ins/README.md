# Smart fill-ins (ASG273): Cutling fills the blanks from what you are doing

Nothing here is built. The owner picked **A** (fill what is sure, name the source) and **both Mac routes** (text
through Accessibility in the direct download, a picture of the window in both builds). This page holds the design,
how and when the feature is explained and asks for a yes, where every suggested value comes from on each OS version
with its fallback, what still needs the owner's yes, and the cards for a tester and a builder.

It rests on four other pages, each read whole:

- what is possible: [docs/research/smart-fill-ins/README.md](../../research/smart-fill-ins/README.md) (numbers in
  square brackets are its note rows);
- how to explain it: [docs/research/fill-in-consent/README.md](../../research/fill-in-consent/README.md) ("consent
  research" below);
- what the first version got wrong: [engineering-review.md](engineering-review.md) (W1 to W17, R1 to R10);
- how three people who had never seen it reacted: [user-tests/](user-tests/).

Then the owner cut it: the line under Fill a Cutling's title was junk text, and every string was audited with the
`ui-copy` skill against one rule. **Text that repeats on every use to reassure or explain goes. The explanation
lives once, in the first fill-in's question, and in Settings. The line under the text stays because it carries
data.** The audit is the section "The copy cut" below.

**Pictures.** `~/Downloads/Claude/cutling-smart-fill-ins/` holds the first version, one flow per picture
(`00 Contact sheet.png` is all of them). Its `v2/` folder holds the redesigned explanation and consent flow, twelve
pictures, each a Before (first version) and After pair. Its `v3/` folder holds the copy cut, seven pictures, each
version 2 beside version 3. Where they disagree the later one is the design: v3 over v2 over the first. First-version pictures 01, 03, 05, 07, 08, 13,
15 and 16 still stand, and 10 and 11 still show the way into and out of the share sheet; 02, 04, 06, 09, 12 and 14,
and the sheet inside 10 and 11, are replaced by v2. In turn v3 replaces the words in v2's 01, 03, 05, 07, 09, 10
and 12, and the "never read" tile of first-version picture 05.

## The job

A person answering customers keeps replies as cutlings with blanks: `Hi {Name}, I've checked order {Order number}…`.
The name and the number are on the screen in front of them, in the email or the chat they are answering. Today they
read them off and type them, every time. The job is to hand them the right value so they only look and confirm, and
to let them see where the value came from before it is sent to a customer.

## What is wrong today

Read from `Cutling/Mac/MacPickerFillIn.swift`, `CutlingKeyboard/FillInPanel.swift`, `Cutling/FillInForm.swift`.

1. A blank offers only its own choices and the last five values typed into it (`FillInMemory`). For a customer's name
   or an order number those are never the right value: each customer is new.
2. A blank has a label and nothing else (`Placeholders.Field`), so Cutling cannot tell a name from a date.
3. A date blank cannot say Today. The person types the date, though `{date}` stamps already know it.
4. On the iPhone keyboard, Paste puts the whole copied message into a blank, when the person wanted the order number
   inside it.

## The design in nine rules

1. **A blank has a kind.** Name, Phone Number, Email, Address, Date, Order Number (any reference: invoice, ticket,
   booking, tracking), Amount, or Nothing. Cutling works the kind out from the blank's label in the person's
   language; the editor shows what it took and lets the person change it (picture 15).
2. **Cutling reads only when a fill-in opens.** On the Mac, the window that was in front, and only for a cutling with
   at least one blank of a known kind. At the shortcut it notes which window that was and reads nothing (W2). On the
   iPhone, text the person copied is looked at when they tap, and text or a picture when they share it.
3. **Values are found on the device.** Rules and Apple's data detectors find emails, phones, addresses, dates, order
   numbers and amounts in under a second. Apple's on-device model finds names in running text, in 2 to 5 seconds,
   where the device has it. What Cutling reads is not sent anywhere.
4. **One sure value fills; anything less is listed.** A blank is filled when exactly one value of its kind was found
   in text the app shared and exactly one empty blank wants that kind. Two forms of one name (Sari, Sari Wulandari)
   are one candidate. With two candidates the blank stays empty and lists both.
5. **A picture is only ever listed from.** A picture of a window also holds its sidebar and chat list, so another
   customer's number can be in it (W4). Values read from a picture are rows with the words they were found beside;
   none is filled for the person (v2 picture 06).
6. **Every value says where it came from.** A line under the text names what was read: "From Mail · Re: Where is my
   order?", or "From a picture of WhatsApp". The line is data, never reassurance. Each suggested row carries the place ("To") or the sentence it was
   found in. On the iPhone a value key carries a small mark: calendar, clipboard, or share.
7. **Return sends when nothing is empty.** Return pastes (or copies) when no blank is empty; otherwise it moves to the
   next empty blank. Tab and Shift-Tab step through every blank. A filled value sits in the field selected, so typing
   replaces it. On the iPhone the green key is Insert as soon as nothing is empty.
8. **What arrives late is a row, never a fill.** The fill-in opens at once with what the rules found. A value found
   afterwards (a name from the model, a picture's values) fades in as a row and never changes the field (v2 picture
   08). After 8 seconds the search stops quietly. When nothing is found the fill-in is exactly today's, with one
   quiet line saying so.
9. **What it reads is not kept.** The text read is released when the fill-in closes. A value that came from a
   suggestion is not remembered as a recent value; typed values are, as today. The person's own details (a value
   equal to one of their own cutlings, or the From line) are never offered.

Full wording for the build is in `mocks/spec.json` (`rules`, `timing`, `motion`).

## Surface by surface

### Mac picker (pictures 01, 03, 05, 07; v2 pictures 01 to 08)

The fill-in keeps the shape built for ASG271: the blank typed where the search was, the text with its blanks drawn in
place, a list under it, Cancel and one green button. Four things are added.

| Part | What it is | Picture |
|---|---|---|
| Filled blanks | Suggested values are drawn in the sentence as filled pills; the blank being edited shows its value in the field, selected | 01 |
| The line | One line under the text, 26 pt high, always the same height. It says what was read, that nothing was found, or what is missing, with one link when a click fixes it. Nine worded states | v3 04 |
| Suggestion rows | Two-line rows above the recent values: the value, then where it was found. 44 pt, the source's glyph on a disc, the selected row green with the Return key cap | 01 right, 03 |
| Next Blank hint | A Tab key cap in the foot when blanks are filled, because Return now pastes | 01 |

A date blank always lists Today, Tomorrow and In a Week under any date found in the text, each written out as the
date it will type (picture 03). A date found in words ("next Friday") is shown as the date it means with the words
beside it, because the system detector reads some phrases wrongly in some languages [23].

### iPhone keyboard (pictures 08; v2 picture 11)

iOS shows a keyboard only the text field it types into: not the chat above it, not who it is with [28]. So the
keyboard's context is the clock, the text the person copied, and what they shared with Cutling. The keyboard's look
is frozen (house rule), so nothing is added but a mark on Cutling's own value key and one key of the existing green
kind.

- **Date blank:** Today, Tomorrow, In a Week as value keys with a calendar mark. No permission, no Full Access.
- **Copied text:** a key under Type with Your Keyboard, **Look in Copied Text**, shown when something that could fit
  was copied. A tap looks once, the way Paste pastes once: values found come first with a clipboard mark, the single
  candidate ticked and in the sentence. Nothing found: the key reads Nothing Found in Copied Text for that fill-in.
  No setting changes on a tap.
- **Shared with Cutling:** values from Fill a Cutling come first with a share mark, for 10 minutes, if the person
  turned that on in the sheet.
- **A name on the keyboard** comes only from what was shared, or from typing it before tapping the cutling, which
  works today.

### Fill a Cutling, in the share sheet (v3 picture 01; flow in pictures 10 and 11)

Cutling has two entries in the iOS share sheet today, and both save a cutling. The second becomes **Fill a
Cutling**. Select a message, or share a screenshot of a chat, and the sheet shows what was found as chips, then every
cutling whose blanks those values fit, drawn filled. A row with nothing missing has a Copy button; a row with a blank
left opens today's fill-in sheet for the rest. At the foot, one switch, off until the person turns it on: Offer in
the Keyboard for 10 Minutes. The sheet holds no sentence.

### iPhone and iPad app (picture 13), editor (picture 15, v3 07), Settings (v3 pictures 05, 06)

Today's fill-in sheet gains the same suggestions as chips in front of the recent values. The blank's editor gains
one row, **Suggest**, showing "Automatic · Order Number", with nothing under it. Settings gains one section per
platform and per build.

## How it is explained, and when

The owner's question. The answer comes from the consent research, checked against what each build can truthfully
promise (engineering review, section 2) and against what three people said they would need to hear.

### The answer in seven lines

1. **Explain it, always, in Cutling's own words.** macOS's prompts say what, never why, and describe Accessibility
   and Screen Recording at their most alarming. All three testers stopped at those two words.
2. **When: at the first fill-in with a blank Cutling could fill.** Never at launch, never in onboarding. People
   cannot weigh a benefit they have not seen.
3. **Where: inside the picker, in the place the suggestions will fill.** A card, not an alert, so it cannot be taken
   for the system's.
4. **Then, every time it reads: the line under the text.** It names what was read, which is data, and it is where a
   missing permission is said, with the link that fixes it. It never repeats a promise.
5. **Any time: Settings,** where a label is the setting and a sentence stands under it only when it adds a fact the
   label cannot carry. Everything that reads another app is off until the person turns it on.
6. **Before any macOS prompt: one more card that says what macOS is about to say, and why.** The fill-in is kept
   through the prompt, System Settings and a relaunch, and nothing on screen says so: it is simply there.
7. **Nowhere else.** No sentence on a surface the person sees on every use: not in the picker, not on the keyboard,
   not in Fill a Cutling.

### The moments

| Moment | What appears | Picture |
|---|---|---|
| Launch, onboarding | Nothing about reading other apps. The keyboard guide's Full Access sentence gains one clause (below) | none |
| First fill-in with a blank of a known kind, direct download | The question card in the list's place: Not Now, Turn On | v3 02 |
| Not Now | The card never returns. For the rest of that one fill-in the line reads "Suggestions are off" with a Settings… link | v2 01 |
| Turn On, Accessibility already on | Read at once, the fill-in fills. The question is still asked, because that grant was explained as "does not read other apps" (W8) | v2 01 |
| Turn On, Accessibility not on | A second card, one button: what macOS will say and why. Then macOS's prompt and System Settings. The fill-in is saved first and reopens with the next ⌘⇧V within 10 minutes | v3 02, v2 02 |
| First time the app in front shares no text, if the first switch is on | The picture question, asked once, app named; then its own "what macOS will ask" card; then macOS, the reopen, and "Getting ready to read pictures" | v3 03, v2 04 |
| First fill-in with a blank of a known kind, App Store build | Its own question (a picture is its only route), only if SF0 proves the route works there. If not: no question, dates and copied text only | v3 03 |
| Every read | The line: what was read, or that nothing was found | v3 04 |
| Permission denied, never granted, or revoked later | The line says what is missing, with a link to the right page of System Settings. No bar, no second card, nothing outside a fill-in that could use it | v3 04 |
| An app on the Never Read list, or a password field, in front | Nothing is read and nothing is said: today's fill-in | v3 04 |
| Settings, any time | A switch per source, per build, a sentence only where it adds a fact; a status under a switch macOS is refusing | v3 05, 06 |
| iPhone keyboard, something copied | The Look in Copied Text key. Tapping it is the yes, each time | v2 11 |
| Fill a Cutling | Invoking it is the yes. No sentence in the sheet; storing values for the keyboard is a switch in it | v3 01 |
| The practice changes (a new source, a new purpose) | Asked again | none |

### The words

All in `mocks/spec.json` (`strings`); the first version's are kept beside them as `stringsV1` only to draw the
Before tiles. `mocks/check.mjs` counts the words and fails on a phrase the review found untrue.

**Direct download, the question** (title 7 words, body 35):

> **Fill blanks from the app in front?**
> When you open a fill-in, Cutling can read the window you were in and fill the names, dates and numbers it finds. It
> is read **on this Mac**. What it reads isn't saved or sent.
> Fields marked as passwords are never read.
> [Not Now] [Turn On]

**Direct download, before macOS's Accessibility prompt** (5 and 28):

> **Next, macOS will ask you**
> It will say Cutling wants to control this computer. Cutling uses that only to read the window in front and to
> paste. Turn Cutling on in the list.
> [Continue]

**The picture question, direct download** (5 and 36; asked once, the app in front named):

> **Read WhatsApp from a picture?**
> WhatsApp shares no text with other apps. Cutling can take one picture of its window when you open a fill-in, read
> it **on this Mac**, and list what it finds. The picture isn't saved or sent.
> Apps on your Never Read list are never pictured.
> [Not Now] [Turn On]

**App Store build, its one question** (7 and 36):

> **Fill blanks from the window in front?**
> When you open a fill-in, Cutling can take one picture of the window you were in, read it **on this Mac**, and list
> the names, dates and numbers it finds. The picture isn't saved or sent.
> Apps on your Never Read list are never pictured.
> [Not Now] [Turn On]

**Both builds, before macOS's Screen Recording prompt** (5 and 39):

> **Next, macOS will ask you**
> It calls this Screen & System Audio Recording and warns about your whole screen. Cutling takes one picture, of the
> window you were in, and no sound. macOS will ask to reopen Cutling, and may ask again each month.
> [Continue]

"Will ask to reopen" and "each month" are what the engineering review expects (W7); both are confirmed on a real Mac
in SF0 (items 7 and 8) before the sentence ships, and the sentence loses a clause if either is not so.

**The line under the text** (every state, v3 picture 04). Each is data, a state, or the control that fixes it:

| Line | Link | When |
|---|---|---|
| From Mail · Re: Where is my order? | | Text the app shared was read |
| From a picture of WhatsApp | | A picture was read; values are listed |
| Nothing found in Notes | | Read; nothing of a wanted kind. The only sign that Notes was read |
| Suggestions are off | Settings… | Once, in the fill-in where Not Now was pressed |
| Needs Accessibility access | Open System Settings | Switch on; grant missing, denied or revoked |
| Needs Screen Recording access | Open System Settings | Picture switch on; grant missing or revoked; the app in front shares no text |
| On after Cutling reopens | Reopen | Screen Recording turned on, Cutling not yet relaunched |
| Getting ready to read pictures, about 2 minutes | | Vision's first run (W17) |
| Reading WhatsApp… | | A picture being read, or Chrome's first read |
| (no line) | | Feature off, no blank of a known kind, or a Never Read app or password field in front |

**Settings, direct download** (off until turned on; v3 picture 05). A blank cell means the label is enough:

| Switch | Under it | Default |
|---|---|---|
| Suggest from the App in Front | Reads the window you were in when you open a fill-in. Read on this Mac, not saved or sent. | Off until Turn On |
| Read Windows That Share No Text | Takes one picture of that window when you open a fill-in and reads it on this Mac. The picture isn't saved. Needs Screen & System Audio Recording. | Off |
| Suggest from Copied Text | | Follows the History setting (W12) |
| Find Names with Apple Intelligence | Runs on this Mac. Nothing is sent to Apple or used to train a model. | On, shown only where the model is available |
| (under the group) | Reading Chrome and apps built like Slack turns on their accessibility support, which can slow them until they quit. | |
| Never Read (a list, Add App…) | Fields marked as passwords are never read. | Passwords, 1Password, Keychain Access, matched by bundle ID |

A switch that is on while macOS refuses it stays on and shows, under itself, the picker's own three words and
link: "Needs Accessibility access · Open System Settings". The fix for a grant that shows on and does not work (one
bundle ID, two signatures) is a Help page, not text in Settings.

**Settings, App Store build:** one switch in place of the first two, Suggest from a Picture of the Window in Front:
"Takes one picture of the window in front when you open a fill-in and reads it on this Mac. The picture isn't saved
or sent. Needs Screen & System Audio Recording." Nothing under its Never Read list.

**Settings, iPhone** (v3 picture 06). Under a switch: what off means, or the one constraint:

| Switch | Under it | Default |
|---|---|---|
| Suggest Dates | | On |
| Look in Copied Text Automatically | Off: only when you tap Look in Copied Text. Needs Full Access. | Off; absent unless SF0 item 11 shows no paste notice |
| Offer Shared Values in the Keyboard | For 10 minutes after Fill a Cutling. Stores the values found, not the text or picture. | Off until turned on in the sheet |
| Find Names with Apple Intelligence | Runs on this iPhone. Nothing is sent to Apple or used to train a model. | On where available |

**iPhone keyboard:** Look in Copied Text; after a tap that finds nothing, Nothing Found in Copied Text.

**Fill a Cutling:** the header Found over the values; the switch Offer in the Keyboard for 10 Minutes; when nothing
fits, Nothing here fits a blank. No other words.

**The editor:** the row Suggest and its value. Nothing under it.

**Strings already shipped that change** (in 76 languages, SF10):

| Where | Today | Becomes |
|---|---|---|
| Mac Settings footer under Paste Directly, direct download only (W8) | "…only to send the ⌘V keystroke… It does not read other apps' UI." | "Accessibility lets Cutling paste into the app you were using and, with Suggest from the App in Front on, read that window." The App Store build keeps today's sentence, which stays true there |
| Welcome window's Accessibility row (W8) | "Lets Cutling paste a cutling straight into…" | Unchanged. It is still true, and the Welcome window says nothing about reading: that is asked at the first fill-in |
| iPhone keyboard guide, Full Access (W15) | "…lets the keyboard copy images to your clipboard" | adds "and find a name or number in text you copied, when you ask." |

### Why these words (version 2's reasoning, still in force unless the copy cut says otherwise)

| Finding | From | What the words do |
|---|---|---|
| A title up to 7 words, a body up to about 35, one line for the exception; the benefit first, then what is read and when, then where it goes | Consent research | Every card is counted by `check.mjs`: 7/35, 5/28, 5/36, 7/36, 5/39 |
| The fact that must sit where the eye lands is "on this Mac" | Consent research; the teacher: "say this on the screen, in big letters" | Bold in each body; the card's type is 13 pt, one size up from the first version |
| "Nothing is kept or sent" is false three ways | W1, R4; the support agent: "a claim I'd need proven" | "What it reads isn't saved or sent", made true by rule 9: suggested values are not remembered, and the keyboard's saved session holds only accepted values |
| "Password fields are never read" overclaims; a picture cannot tell at all | W4; consent research | "Fields marked as passwords" for the text route; the Never Read list for pictures |
| "When you opened it" meant every picker open | W2 | "When you open a fill-in", and the build reads then, not at the shortcut |
| "Delete the picture at once" cannot be proved; memory cannot be wiped on demand | W1 | "The picture isn't saved or sent" |
| "Allow" before Apple's prompt is Apple's word | Consent research; HIG | Turn On for Cutling's own choice; Continue, alone, on the card that leads into the prompt |
| macOS says "control this computer", and "record the screen and system audio", then asks to reopen, and may ask again monthly | W7, W9; all three testers would stop there | Said first, in Cutling's words, on the card before each prompt |
| The system prompt closes the picker and the reply is lost | W11, R6 | The fill-in is saved before the prompt and reopens within 10 minutes. Nothing says so in advance |
| People who refuse need to know they can change their mind | Consent research | "Suggestions are off · Settings…" once, after Not Now. The card does not say it: a sentence that announces a control is a layout fault |
| "Then forgotten" promises a deletion iOS will not let the keyboard perform | W5; two testers asked where the values sit | Nothing is stored unless the person turns on Offer in the Keyboard for 10 Minutes; Settings says what is stored |
| "The picture is not kept": the screenshot stays in Photos | W16; the support agent | The sheet no longer claims anything about the picture, so there is nothing untrue to correct |
| Nobody would press a key that turns a setting on | All three testers | The key looks once; no setting changes |
| "Apple Intelligence: does it send my names away?" | The teacher, the shop owner | "Nothing is sent to Apple or used to train a model." |
| The switch drawn on while the caption said off | The teacher | Settings is drawn off, as it is before a yes |

### What each build may say

From the engineering review's table, as the redesign applies it. A sentence appears only in a build where it holds.

| Promise | Direct download | App Store Mac | iPhone |
|---|---|---|---|
| Read only when a fill-in opens | Yes | Yes | On a tap, or on sharing |
| Read on this device | Yes | Yes | Yes |
| What it reads isn't saved or sent | Yes, with rule 9 | Yes | Not said in the sheet; Settings says what the keyboard switch stores |
| Fields marked as passwords are never read | Yes (text route) | Not said | Not needed: iOS swaps the keyboard |
| Only the conversation, not the chat list | Yes on the text route; not said for pictures | Not said. Listed, never filled | n/a |
| A visible sign every time | The line | The line, and macOS's own capture indicator if SF0 item 6 finds one | The mark on the key or chip |

The App Privacy label does not change: nothing is collected. App Store screenshots and the description must not
show the direct download's Mail reading (2.3.1); the Review Notes carry a demo cutling and the statement that no
picture or text is stored or sent (2.5.14).

### The copy cut (version 3)

Every string in `spec.json` was read as the person, not the builder, under the `ui-copy` rules. What went:

| Cut | Where it showed | Why |
|---|---|---|
| "Read on this iPhone. Cutling doesn't keep a copy of what you share." | Fill a Cutling, every use | The owner: junk text. It repeated a promise to reassure |
| "For 10 minutes. Cutling stores these values on this iPhone, not the text or picture you shared." | Fill a Cutling, under the switch, every use | An explanation on every use. The switch's label carries the 10 minutes; Settings says what is stored |
| "Your screenshot stays in Photos until you delete it." | Fill a Cutling, every screenshot | Not about Cutling, and said each time |
| "Found in What You Shared", "Found in Your Screenshot" | Fill a Cutling, headers | "Found" names the list; the person knows what they shared |
| "Cutling found no name, date, number or amount in what you shared." | Fill a Cutling, nothing found | A second sentence that is not a way out |
| "Passwords is never read" | The Mac's line, whenever such an app was in front | Reassurance. With a Never Read app in front the fill-in is simply today's |
| "You can turn this off in Settings." | Three question cards | A sentence that says a control exists |
| "Your fill-in will be waiting." | The card before the Accessibility prompt | Reassurance; the fill-in is there when the person returns |
| "Looks in the text you last copied when you open a fill-in." | Mac Settings | Restated its label |
| "Cutling never reads or pictures any window of these apps." | Mac Settings, Never Read | Restated its header |
| "On there and still not working? Remove Cutling from the list…" | Mac Settings, under a refused switch | Troubleshooting for a rare fault, shown to everyone. A Help page |
| "Cutling offers a value of this kind when it finds one in what you are doing." | The editor, under Suggest | Narrated its own row |
| The Welcome row's added clause | Welcome window | The explanation lives at the first fill-in, not at launch |

What was shortened: "Nothing to suggest from Notes" to "Nothing found in Notes"; "Screen Recording is off for
Cutling" to "Needs Screen Recording access"; "Reopen Cutling to finish turning this on" to "On after Cutling
reopens"; "Nothing to Use in Copied Text" to "Nothing Found in Copied Text"; every Settings sentence, to what off
means, the constraint, or the fact a label cannot carry.

What stayed, and why. The line under the text: each state is data (which app was read, by which route), a state
the person could not otherwise see (nothing found, a two-minute wait), or the link that fixes a refusal. The
question cards and the two "Next, macOS will ask you" cards: the one place the explanation is given, once.
"Fields marked as passwords are never read." and "Apps on your Never Read list are never pictured.": the one
exception each card owes, once. Settings' remaining sentences.

`copy-audit.mjs` (the skill's script) run on version 3's 88 strings lists 18. All 18 are in the question cards and
Settings, the two places allowed to speak; one of its flags ("narrates history" on "used to train a model") is a
false match. None of the 18 strings a person sees on every use is flagged, and `mocks/check.mjs` now fails if one
of them ends as a sentence or passes 8 words. The middot in "From Mail · subject" and "Automatic · Order Number"
joins two pieces of data at run time, as the picker's "URL · 10:38 AM" already does; it is in no string.

### How the words are tested

Not by how many say yes: an explanation raises the yes rate even when it is not understood. After a tester sees a
card, ask three things: what will Cutling read, when, and where does it go. The words pass when the tester answers
"the window I was in, when I open a fill-in, it stays on my Mac" unprompted, and can find the switch again after
Not Now. Card SF12.

### Permissions, in the order they are asked

Nothing is asked at launch, in onboarding, or in a fill-in whose blanks are all Nothing or choices. The engineering
review's section 4 has the calls behind each step.

| Build | Step | Asked when | Without it |
|---|---|---|---|
| Direct download | Cutling's question | First fill-in with a blank of a known kind | Dates and copied text only |
| Direct download | Accessibility (macOS) | After Turn On, if not already on; announced by the second card | The line says so; dates and copied text still work |
| Direct download | Cutling's picture question, then Screen & System Audio Recording (macOS) | First time the app in front shares no text, first switch on | Such apps give "Nothing to suggest" |
| App Store Mac | Cutling's question, then Screen & System Audio Recording | First fill-in with a blank of a known kind, only if SF0 item 1 says yes | Dates and copied text only |
| iPhone | Full Access | Already asked by the keyboard guide for Paste; its sentence gains one clause | Dates and shared values still work |
| iPhone | Nothing else | Look in Copied Text and Fill a Cutling are each the person's own act | n/a |
| Any | Contacts, Calendar, Location | Not in this design; no usage string or entitlement is added | n/a |

## Where each value comes from, per OS version, with its fallback

Cutling's floors are macOS 15.0 and iOS 17.0. "26+" means macOS or iOS 26 and 27. Every newer API sits behind
`#available` with the older path kept (house rule). Marked UNSURE where the research could not confirm it; card SF0
settles each before anything is built on it.

### Reading the text (Mac)

| Route | Build | macOS 15 | macOS 26+ | If it gives nothing |
|---|---|---|---|---|
| Accessibility text of the front window: Mail To, Cc, Subject and body by identifier [9, 59]; Safari page [56]; Notes [62]; TextEdit; Chrome and Electron after `AXManualAccessibility` (about 2 to 3 s the first time [57, 58]) | **Direct build only, with the sandbox off.** Apple does not support these APIs in a sandbox [1, 2] | Yes | Yes | The picture route, if its switch is on |
| The selection, when text is selected: `AXSelectedText`, Safari text markers [64] | Direct | Yes | Yes | The whole window's text |
| A picture of the front window: `SCScreenshotManager.captureImage` (macOS 14) then Vision. **Values from a picture are listed, never filled** | Both builds; **in the sandboxed App Store build this is UNSURE** [README 13.4]. The whole window is in the picture; the direct download crops to the content pane when Accessibility can find it | `RecognizeTextRequest` (0.8 s warm) | `RecognizeDocumentsRequest`, which also returns detected data [65, 78] | No suggestion; quiet line |
| Copied text, read when a fill-in opens | Both | Yes. Its switch follows the History setting: with History off this is a new pasteboard read, and whether macOS then shows a paste alert is UNSURE (SF0 item 10) | Yes | n/a |
| The clock | Both | Yes | Yes | n/a |

Vision's first run takes 87 to 108 seconds [65, 67]. It runs once, in the background, after the person has said yes
and macOS has reopened Cutling; the line under the text says "Getting ready to read pictures" until it is done.
Nothing is read when the picker opens: at the shortcut Cutling notes only which window was in front, and reads it
when a fill-in opens on a cutling with a blank of a known kind. A simulated ⌘C to read the selection in the sandboxed build is left out:
it beeps in apps with nothing selected, lands in Cutling's own History, and has drawn a 2.4.5 rejection [3].

### Reading the text (iPhone)

| Route | iOS 17 | iOS 18 | iOS 26+ |
|---|---|---|---|
| Keyboard: the clock | Yes | Yes | Yes |
| Keyboard: copied text, with Full Access | When a fill-in opens, only `hasStrings` and `detectPatterns(for:)`, which do not expose the text, decide whether to show the Look in Copied Text key. The text is read on the tap. Reading it as the fill-in opens is a Settings switch, off, offered only if SF0 item 11 shows no paste notice | same | same |
| Keyboard: values shared in the last 10 minutes | An App Group file holding the values and its own expiry time, written only if the person turned on Offer These in the Keyboard | same | same |
| Fill a Cutling: shared text, a web page's text [82] | Yes | Yes | Yes |
| Fill a Cutling: a picture | `VNRecognizeTextRequest` | `RecognizeTextRequest` | `RecognizeDocumentsRequest` [78, 81] |

### Finding the values (every platform; the engine is one Foundation-only file set)

| Kind | Floor OS (macOS 15, iOS 17) | 26+ | Known gaps, and what the design does about them |
|---|---|---|---|
| Name | Structure first: Mail's To line and a chat's title, cleaned by rules (drop the address, honorifics; 7 of 10 right, instant [22]). Sign-offs ("Thanks, Sari"). `NLTagger` for English only [70] | The on-device model, one message at a time, 2 to 5 s, when `availability == .available` and `supportsLocale()` [15, 17, 68] | No model, or a language it does not support: names come only from structure. The blank then lists recent values, as today |
| Phone, email, address | `NSDataDetector` (9 to 187 ms) | `DataDetector` (2 to 5 ms; types emails, splits street, city, postcode) [68, 79] | Japanese landline missed; Indonesian address found in part [68]. The row quotes the sentence, so a part-address is seen |
| Date | `NSDataDetector` with the message's date and the person's locale | `DataDetector` | "besok jam 3 sore" read as 03:00, "in 2 weeks" missed [23]. Only the day is used; the row shows the date it means and the words; the clock's dates are always listed |
| Order Number | Rules: letters and digits with a dash, a number after "order", "invoice", "no." and their words in the person's language. Run before the detectors, which read tracking numbers as phones [68] | Rules, then the model for what rules miss | Glued text from a picture ("番号A-20481を") [68]: the rule allows a number bounded by non-Latin letters |
| Amount | Rules: a currency sign or code and a number in the locale's grouping ("Rp 1.500.000" is missed by every system detector [68]) | Rules, then `DataDetector` money, then the model | None known beyond locales not tested |

Which blank gets which value: by kind, then by rule 4. In a chat the newest incoming message wins; in a reply the
message being answered wins over older quoted ones.

## For the owner's yes or no

Settled: A, and both Mac routes. Still open:

1. **A value taken from a suggestion is not remembered as a recent value** (this page's rule 9; the first version
   proposed the opposite). It is what makes "isn't saved" true, and a customer's name is of no use as a recent value.
2. **The direct download drops the sandbox** so it can read other apps with Accessibility. Settings stored in the
   sandbox container move, so that release needs a one-time migration (R2, R3, card SF11).
3. **"Add to Cutling" in the share sheet's action list becomes "Fill a Cutling".** The share-sheet icon still saves.
4. **Return pastes when no blank is empty** (today Return always goes to the next blank first).
5. **Two cards before a macOS prompt** (the question, then what macOS will say). One more click, once, for people
   who would otherwise stop at the prompt. Under the copy cut these are the only sentences outside Settings.
6. **On the iPhone, copied text is looked at on a tap** (Look in Copied Text), not as the fill-in opens.
7. **"Nothing found in Notes" stays.** It shows whenever a read found nothing. It is kept as the only sign that
   the window was read; if the owner reads it as junk too, it goes and that case shows no line.
8. **The App Store build's question depends on SF0.** If a sandboxed build cannot take the picture, that build ships
   dates and copied text only, and the website says which build does what.

## How it maps to the code

Read this session, with the engineering review's file reads; nothing was compiled.

- **Kind.** `Placeholders.Field` gains `kind: FillInValueKind?`. It is stored in the token in Raycast's attribute
  form, which the parser already reads and which ignores attributes it does not know (`attributes()` in
  `Placeholders.swift`): `{⁠argument name="Order number" suggest="order"}`. A build from before this change reads that
  token as a plain blank named Order number. A blank with no attribute is Automatic.
- **Finder.** A new Foundation-only group beside `Placeholders.swift`: text in,
  `[FillInCandidate(kind, value, quote, rank, route)]` out, plus the fill rule, which refuses candidates whose route
  is a picture. The corpus in `docs/research/smart-fill-ins/code/corpus/` is its first test.
- **Mac, when it reads.** `PickerPanel.swift:148` records the front app before the panel takes focus; record the
  focused window beside it and read nothing. The read starts in the model when a fill-in opens on a cutling with a
  blank of a known kind (W2). No ScreenCaptureKit or `CGWindowListCreateImage` call exists on any path before the
  picture question was answered yes: any of them makes macOS prompt with no word from Cutling.
- **Mac, across prompts.** `PickerPanel`'s click-outside monitor (line 223) closes the panel when a system dialog is
  clicked. Before Continue leads to a prompt, save the fill-in (cutling, blank, typed and accepted values, the
  remembered target app) and restore it on the next open within 10 minutes (W11).
- **Mac, what is pasted.** A paste that carries a suggested value is written `.currentHostOnly` and marked
  `org.nspasteboard.TransientType`, so it does not travel by Universal Clipboard or land in clipboard managers
  (W6); `PasteboardMonitor` already skips that type.
- **Per build.** The reader, its cards and its strings are compiled out of the App Store target (a `DIRECT_BUILD`
  condition), so a binary review finds no call that reads another app's interface (W8, 2.4.5).
- **Keyboard.** `FillInKeys.values` takes suggestions in front of `FillInMemory.recent`; a `Value` gains a source.
  `FillSession.values` holds only accepted values, never unaccepted suggestions (W1).
- **Share sheet.** `CutlingAction/ActionViewController.swift` hosts a new view instead of `ShareView`; its
  `CFBundleDisplayName` changes in 76 `InfoPlist.strings`. Both extensions gain a `PrivacyInfo.xcprivacy`; the App
  Group defaults reason `1C8F.1` is added where missing.
- **Strings.** 88 in `spec.json`, 19 already in the app, 69 new (`mocks/check.mjs` lists them).

## Files

- `mocks/spec.json`: every size, colour, string, rule, timing and seed value the pictures draw. `strings` is
  version 3; `stringsV2` and `stringsV1` hold the earlier words for the Before tiles only. The Mac picker's own tokens and
  colours are read from `../mac-picker/mocks/spec.json` at build time, never copied.
- `mocks/product.css`, `product.js`: Cutling's own surfaces, drawn only from those two files.
- `mocks/scene.css`, `scene.js`: scenery (other apps, the phone, macOS's own prompts as labelled placeholders, the
  dashed notes). Not the design, not checked.
- `mocks/flows.js`: the 16 first-version pictures. `mocks/flows2.js`: the 12 consent pictures. `mocks/flows3.js`:
  the 7 copy-cut pictures.
  `build.mjs` renders them, `sheet.mjs` writes the owner's folders.
- `mocks/check.mjs` output on this tree (its 69 lines naming each new string are left out here):

  ```
    offerTitle 7 words, offerBody 35 words
    axNextTitle 5 words, axNextBody 28 words
    pictureTitle 5 words, pictureBody 36 words
    srNextTitle 5 words, srNextBody 39 words
    storeTitle 7 words, storeBody 36 words
  strings: 88 in spec.json, 19 already in the app's en.lproj, 69 new
    in spec.json and not drawn (kept for the build): srcSender, srcSelection, srcCopied, srcShared, srcScreenshot, accessFooterDirect, fullAccessAdd
    section headers and footnotes in the iPhone sheets are the system's own Form styles (3.30:1 here); not Cutling's to set
  contrast: lowest new text ratio 4.70:1 (floor 4.5:1)
    the keyboard's own green on a key is 2.37:1 today (Type with Your Keyboard, the tick, and so the new mark); frozen look, reported, not failed
  every use: 18 strings checked, none a sentence, longest 8 words
  pictures: 35; variables used 155, defined 299
  OK: every size, colour, variable and string Cutling's own surfaces draw is in spec.json or the Mac picker's spec.json
  ```

  It also fails if any string says "Nothing is kept", "Nothing is saved", "then forgotten", "at once", "Password
  fields are never", "Allow", "You can", "will be waiting", "doesn't keep a copy" or "stays in Photos".
- References with a comparing line each: `~/Shared/inspo/cutling-smart-fill-ins/notes.md` (8 rows, all on disk); the
  consent research's own shots are in `docs/research/fill-in-consent/shots/`.

## Not done, not verified

- Nothing is built. No Swift was compiled or run for this page.
- **The words were not tested on people.** The three user tests reacted to the first version's pictures; nobody has
  yet read the cards as they stand after the copy cut. Card SF12 does that before the strings are translated.
- **macOS's own prompts are drawn as labelled placeholders,** not as Apple draws them: no capture of them was taken,
  and their wording is Apple's. What they say (control this computer; record the screen and system audio; quit and
  reopen; a monthly ask) is from the engineering review and is confirmed in SF0.
- **The iPhone keyboard is drawn from the code** (`FillInPanel.swift`, `KeyStyle`) and one real capture of the grid,
  not from a capture of the fill-in panel: no simulator was touched. The builder's first proof shot is the real panel
  beside the mock.
- The iPhone sheets are drawn as plain grouped forms; the real ones are SwiftUI `Form` and `List`. iPad, landscape,
  dark iPhone, right-to-left and long translations are stated in the cards and not drawn.
- The Mac Settings window is drawn as a plain grouped form; its look belongs to card ASG272.
- Whether WhatsApp, Messages, Slack and Telegram expose an open conversation to Accessibility is UNSURE [60, 61].
  If they do, the direct download fills from them (first-version picture 02); if not, it lists from a picture
  (v2 picture 06).
- A sandboxed build capturing another app's window is UNSURE (R1). The App Store build's question exists only if it
  can.
- The App Store build then lists from a picture only, and names need the model: it is the weaker of the two builds
  by design, and the website and store text must say so.
- The contrast of the keyboard's green on a white key is 2.37:1 today. The new mark and key inherit it; changing it
  would change the frozen keyboard, so it is reported, not changed.
- B and C (first-version picture 16) are one tile each; the owner picked A.

## Cards

Each card is small enough for one tester and one builder. Mocks are the pictures in
`~/Downloads/Claude/cutling-smart-fill-ins/` and its `v2/` and `v3/` folders (rendered from `mocks/flows.js`,
`flows2.js` and `flows3.js`, ids in brackets). Where a v2 picture and a v3 picture show the same screen, the After
tiles of v3 are the mock; a card's strings are `spec.json` `strings`, never a picture's pixels. A card that changes a screen is proved by the builder's screenshots set beside its mock, with a
table of the mock's values (size, type, spacing, radius, colour, surface, from `spec.json`) against the built
screen's measured values. Mac cards shoot light and dark; iPhone cards shoot iPhone and iPad. Cutling has no Android
app, so Android is n/a on every card. Where a card and the engineering review differ, the review's file-level detail
wins and this page is corrected.

### SF0 · Settle the twelve unknowns on real builds

Before any screen. Each is one probe with a saved output in `docs/research/smart-fill-ins/code/`.

- **Contexts:** direct download with the sandbox off; App Store build sandboxed and signed through TestFlight; macOS
  15, 26 and 27; iPhone on iOS 17 and 27; keyboard with and without Full Access. Plan, role, country, data: n/a,
  probes read test windows only.
- **Neighbours:** n/a: nothing is written; test windows hold the research corpus, never a real conversation.
- **Done when** a table answers each, with the error text where the answer is no:
  1. Sandboxed, signed, Screen Recording granted: does `SCScreenshotManager` return another app's window?
  2. WhatsApp, Messages, Slack and Telegram on macOS 27: does Accessibility return the open conversation's title and
     its last incoming message (test accounts)?
  3. iPhone keyboard with Full Access: does reading `UIPasteboard.general.string` show a paste notice? (Today's
     Paste key already does this read.)
  4. Does the action extension answer one `LanguageModelSession` request, and how fast?
  5. `NSDataDetector` and the order and amount rules on the three corpus messages on iOS 17 and macOS 15: the same as
     the macOS 27 run, or the differences listed.
  6. Does a one-shot capture show macOS's capture indicator, and for how long, on 15, 26, 27?
  7. After a Screen Recording grant, does capture work without relaunching, on 15 and 27?
  8. The re-approval alert's real cadence on 15, 26, 27, and what `captureImage` does while it is up.
  9. Do Accessibility grants survive the update that turns the sandbox off, and is the old container's preferences
     file still readable?
  10. With History off, does a Mac pasteboard read show a paste alert on 26 and 27?
  11. Does the iOS keyboard's `detectPatterns(for:)` stay silent where `.string` notifies?
  12. `SCContentSharingPicker`: does it capture another app's window with no standing grant and no monthly alert?
- **Verify:** the twelve outputs exist; README's UNSURE marks, the sentence `srNextBody` and the strings listed in
  `spec.json` `strings.dependsOnSF0` are corrected to what was found.

### SF1 · The finder: text in, typed candidates out

- **Contexts:** every locale Cutling ships (dates and amounts use the person's locale; order-number words per
  language come from SF10); macOS 15, 26, 27 and iOS 17, 18, 26, 27, the newer detector behind `#available`; text of
  0, 1, 8,000 and 50,000 characters (cut at 8,000, at a word); text holding the person's own cutling values; the
  keyboard's memory limit (the finder allocates no model and no image).
- **Neighbours:** n/a: pure functions, nothing stored. Replay: the same text and date give the same candidates.
- **Done when:**
  1. For each of the three corpus messages the candidates equal `truth.txt` for phone, email, address, date, order
     number and amount, except the gaps the README's table names, each pinned by a test that states the gap.
  2. "next Friday" with a document date of Sunday 29 November 2026 gives 4 December 2026; "Rp 1.500.000" gives an
     amount; "A-20481" gives an order number and no phone.
  3. A value equal to any saved cutling's text is not returned.
  4. `fill(blanks, candidates)` fills a blank only when exactly one candidate of its kind exists, exactly one empty
     blank wants it, and the candidate's route is not a picture; "Sari" and "Sari Wulandari" from one source count as
     one; two order numbers fill nothing; one order number from a picture fills nothing.
  5. Recipient strings from the research's ten samples give the names its rule baseline gave [22].
  6. On an OS below 26 the same tests pass with the older detectors.
- **Verify:** a `Tests/FillInFinder/run.sh` beside `Tests/Placeholders/run.sh`.

### SF2 · A blank's kind, in the token and the editor

- **Mock:** picture 15 (`editor-blank-kind`); v3 picture 07 for the row with nothing under it
  (`v3-07-keyboard-and-editor`).
- **Contexts:** iPhone, iPad and the Mac editor window; 76 languages (the kind's name and the Automatic guess); a
  cutling made before this change (no attribute: Automatic); a cutling synced to a device on the previous build
  (reads as a plain blank, types correctly); a choice blank (`Plan: Basic | Pro`): the row is absent, a choice is
  never suggested; a formatted cutling (the token survives Markdown escaping); code cutlings: n/a, no blanks.
- **Neighbours:** the token is the record. Exit: choosing Automatic removes the attribute and the token returns to
  `{Name}` form. Old client: pinned by a test that parses the new token with the previous parser's rules. Every
  reader of a field is walked: `FillInPills`, `FillInEdit.init(token:)`, `FillSession` (Codable: a session saved by
  the old keyboard still decodes), Shortcuts' Get Cutling Text (blanks stay as written, the attribute form included).
- **Text field:** the blank's Name field, as today. iPhone: the field is the first row of the form and does not move
  when the keyboard rises; the Suggest row is directly under it and stays above the keyboard on the smallest iPhone.
  Android: n/a.
- **Done when:**
  1. The editor shows a Suggest row under the name for a blank without choices, reading "Automatic · <kind>" or
     "Automatic" when no kind was inferred, with no footnote under it.
  2. The menu lists Automatic, the seven kinds each with its example, and Nothing; the current one is ticked.
  3. Choosing a kind writes `suggest="…"` into the token; choosing Automatic removes it; choosing Nothing writes
     `suggest="none"`.
  4. Labels "Name", "Order number", "Delivery date", "Amount" infer name, order, date, amount in English, and their
     SF10 words do in two other languages.
  5. The previous build's parser reads `{⁠argument name="Order number" suggest="order"}` as a blank labelled Order
     number.
- **Proof:** iPhone and iPad screenshots beside picture 15, and the values table.

### SF3 · Mac picker: the fill-in with suggestions and its line

No permission: this card ships with the clock's dates and copied text only, and shows every state from seeds.

- **Mock:** pictures 01, 03, 07 (`mac-1-mail`, `mac-3-date`, `mac-7-dark`); v3 picture 04 for the line
  (`v3-04-mac-line-states`); v2 picture 08 (`v2-08-mac-late-name`).
- **Contexts:** opened by the shortcut and from the menu bar icon (Copy in place of Paste); Paste Directly on and
  off; light, dark, Reduce Transparency, Increase Contrast; 76 languages and right-to-left (the line and the rows
  mirror, the link stays at the trailing end; a quoted sentence keeps its own direction); a cutling with 1, 2 and 6
  blanks; a blank with 0, 1, 2 and 12 suggestions (the list scrolls, the selected row stays in view); a suggestion
  of 200 characters (one line, cut with an ellipsis); a line too long for 380 pt (the text is cut, the link is never
  cut); a choice blank (unchanged); the feature off (no line: pixel-equal to today); History off (the copied-text
  switch off with it, W12); snapshot and promo modes (a `-SNAPSHOT_SUGGEST` seed and a `-SNAPSHOT_LINE <state>` seed;
  no reading in a promo take).
- **Neighbours:** `FillInMemory.remember` runs on finish and skips every value that came from a suggestion (rule 9);
  a suggestion the person then edited counts as typed. Every route to finish (Return, ⌘Return, a click on the
  button, a click on a row) applies the same rule. Cancel leaves no trace. Two presses of Return in quick succession
  paste once. A paste that carries a suggested value is written host-only and transient (W6); a test reads the
  pasteboard's types after such a paste. The `captureClipboardHistory` default mismatch (Settings shows on,
  `UserDefaults` reads off) is fixed first, with a test, because this card's switch follows it.
- **Text field:** the picker's field, hardware keyboard only; nothing moves. iPhone and Android: n/a.
- **Done when:**
  1. A Date blank lists Today, Tomorrow and In a Week as suggestion rows, each showing the date it will type in the
     person's locale and its weekday, above the recent values.
  2. With every blank filled at open, the button reads Paste (or Copy), Return finishes, and the foot shows the Tab
     hint; with one blank empty, Return moves to it and the button reads Next.
  3. A filled value is in the field, selected; typing a character replaces it; Tab and Shift-Tab move through blanks.
  4. The line is 26 pt high in each of its nine worded states and the list's top does not move between them; no
     state of it ends in a full stop or runs past 8 words.
  5. A line with a link draws the link at the trailing end in the accent text colour; a click, or Return while the
     line has keyboard focus, does what the link says.
  6. A suggestion row is 44 pt with value and source; the selected row is green with the Return key cap; ↑ and ↓ move
     through suggestions and recent values as one list.
  7. A value delivered after the fill-in opened appears as a row within 180 ms, is not selected, and the field's text
     and selection are unchanged, whether or not the person has typed.
  8. With the feature off, the fill-in matches today's capture pixel for pixel.
  9. After a paste with a suggested value, that value is not in `FillInMemory.recent` for its blank.
  10. VoiceOver reads the line when it changes, reads a suggestion row as value then source, and reads the link as a
      button.
- **Proof:** Mac shots light and dark beside the pictures, and the values table (`spec.json` `tokens.sug`, `cap`,
  `sel`, `hint`).

### SF4 · Mac, direct download: the question, the hand-off, and reading the window

Needs SF11 (the sandbox) and SF0 items 2 and 9.

- **Mock:** v3 pictures 02, 05 for the cards and Settings (`v3-02-mac-question-and-handoff`, `v3-05-settings-mac`);
  v2 pictures 01, 02 for the flow around them (`v2-01-mac-first-question`, `v2-02-mac-accessibility-handoff`);
  pictures 01, 02 (`mac-1-mail`, `mac-2-whatsapp`) for what a read looks like.
- **Contexts:** the direct download only: in the App Store build the reader, the cards, the switch and their strings
  are compiled out, not disabled. Accessibility already allowed for Paste Directly, never asked, denied at the
  prompt, granted then revoked while running, and the stale grant (shows on, `AXIsProcessTrusted` false). Front app:
  Mail compose, Mail viewer, Safari, Chrome (first read after `AXManualAccessibility` may take 3 s: the line reads
  "Reading Chrome…" and rows arrive late, as rows), Notes, an Electron app, an app on the Never Read list, Cutling
  itself, no app. A window of 30,000 elements (stops at 3,000 elements or 300 ms). A password field focused. Two
  displays, a full-screen app, the picker opened twice in a row. The switch turned off while the picker is open. A
  cutling with no blank of a known kind (nothing is read and no question is shown). The person quits Cutling between
  Continue and the grant (the saved fill-in still restores within 10 minutes; after that it is deleted).
- **Neighbours:** the setting and the "asked" flag live in the App Group like the picker's others. Not Now writes
  "asked" once and the card never returns; turning the switch on in Settings later shows the "what macOS will ask"
  card only if the grant is missing. The saved fill-in is one record: written before Continue leads to a prompt,
  restored by the next open, deleted on restore, on Cancel, and when older than 10 minutes; it holds typed and
  accepted values only, and the target app, never text that was read. What was read is released when the fill-in
  closes on every way out (paste, copy, Cancel, Esc, a click outside, the shortcut again, a system dialog taking
  focus). Nothing is written to the log; a test greps the unified log of a run for the corpus's order number.
  `AXManualAccessibility` is set on an app only when a fill-in opens on it, never at launch. The Never Read list is
  matched by bundle ID before any read.
- **Text field:** none new. Android, iPhone: n/a.
- **Done when:**
  1. Opening the picker reads nothing: a test with an instrumented reader shows zero reads until a fill-in opens on
     a cutling with a blank of a known kind.
  2. Before the person has answered, that first fill-in shows the question card with the strings `offerTitle`,
     `offerBody`, `offerFoot` and the buttons Not Now and Turn On, the recent values under it; never at launch.
  3. Not Now: the card is gone, the line reads "Suggestions are off" with Settings…, and no later fill-in shows the
     card or that line.
  4. Turn On with Accessibility allowed reads the remembered window at once and the blanks fill without closing the
     fill-in.
  5. Turn On without Accessibility shows the second card (`axNextTitle`, `axNextBody`) with the single button
     Continue; Continue calls the system prompt once per launch.
  6. A UI test clicks through the system dialog: the picker closes, and the next ⌘⇧V within 10 minutes opens the same
     fill-in with the same typed values; with the grant made it is read and filled, without it the line reads "Needs
     Accessibility access" with Open System Settings.
  7. Revoking Accessibility while Cutling runs: the next fill-in shows that same line, no alert and no retry loop.
  8. In a Mail reply to the corpus message, Name is the To line's first name, with the full name as the second row,
     Order number is the corpus's number, and the line reads "From Mail · <subject>".
  9. In Safari on the research's test page, no other tab's title appears in any row.
  10. With a password field focused, or an app from Never Read in front, nothing is read and no line is drawn: the
      fill-in matches today's.
  11. The Settings section holds the rows of v3 picture 05 (direct download) with `spec.json`'s sentences, no
      sentence under Suggest from Copied Text, every reading switch off on a fresh install, and "Needs Accessibility
      access" with its link under a switch that is on while trust is false.
  12. The Paste Directly footer reads as the README's "Strings already shipped that change" in this build, and as
      today in the App Store build; the Welcome window is unchanged in both.
- **Proof:** Mac shots light and dark beside the pictures; the values table (`tokens.offer`, `set`, `cap`); the log
  grep; the App Store binary searched for the reader's symbols and found without them.

### SF5 · Mac: reading a window from its picture (both builds)

Needs SF0 items 1, 6, 7, 8 and 12.

- **Mock:** v3 picture 03 for the two question cards (`v3-03-mac-picture-questions`) and v3 picture 04 for the
  line's words; v2 pictures 03, 04, 05, 06 for the flow (`v2-03-mac-picture-question`, `v2-04-mac-picture-return`,
  `v2-05-mac-app-store-build`, `v2-06-mac-whatsapp`).
- **Contexts:** the direct download (asked the first time an app shares no text, only with the first switch on) and
  the App Store build (its own first question, only if SF0 item 1 says yes; if no, this card ships nothing there);
  macOS 15.0 and 15.1 (crop after capture), 15.2+ (`captureImage(in:)`), 26+ (`RecognizeDocumentsRequest`); Screen
  Recording never asked, denied, granted and not yet relaunched, revoked later, the monthly alert appearing mid-read;
  Vision not warmed yet; a window on another Space, minimised, or closed between the shortcut and the fill-in
  (nothing read); a window that refuses capture (blank: nothing found); a window showing a video (text only); the
  person choosing Later on macOS's reopen.
- **Neighbours:** no ScreenCaptureKit, `CGWindowList…Image` or `CGRequestScreenCaptureAccess` call exists on any path
  before the picture question was answered yes and Continue pressed; a test fails the build if one is reachable
  earlier. The image lives in memory and is released when recognition returns, on success, failure and cancel; a
  test fails if any file is written under the app's container during a read. Never Read is checked by bundle ID
  before capture. The fill-in is saved before Continue and restored after the relaunch, by the same record as SF4.
  A capture has a 2 s deadline; past it no rows are added and the fill-in is unaffected. The picture question is
  asked once, whatever the app.
- **Done when:**
  1. Direct download: with the picture switch off and an app that returned no text, the line reads "Nothing found
     in <app>" and the question card (`pictureTitle`, `pictureBody`, `pictureFoot`) appears once.
  2. App Store build: the first fill-in with a blank of a known kind shows `storeTitle`, `storeBody`, `pictureFoot`.
  3. Turn On shows the second card (`srNextTitle`, `srNextBody`) with the single button Continue; Continue opens
     macOS's own prompt. No button anywhere reads Allow.
  4. After the grant and the relaunch, the next ⌘⇧V opens the saved fill-in; the line reads "Getting ready to read
     pictures, about 2 minutes" until Vision is warm, and the fill-in is usable throughout.
  5. Granted and not relaunched: the line reads "On after Cutling reopens" with Reopen, which saves the fill-in and
     relaunches.
  6. Denied or revoked: the line reads "Needs Screen Recording access" with Open System Settings; the request
     API is not called again.
  7. Values from a picture are rows with the words beside them; none is filled and none is selected when the
     fill-in opens; the line reads "From a picture of <app>".
  8. On the research's test page the picture route lists the same order number and date as the text route.
  9. With a second customer's order number in the window's sidebar, both numbers are rows, each with its own words,
     and neither is filled.
  10. In the direct download, when Accessibility can find the content pane, the capture is cropped to it and no
      sidebar text is in any row.
- **Proof:** Mac shots beside the pictures; timings printed for capture and recognition; the test that searches for
  an early capture call.

### SF6 · Names with Apple's on-device model

- **Mock:** picture 06 first and last tiles (`mac-6-slow-model`); v2 picture 08 (`v2-08-mac-late-name`).
- **Contexts:** macOS and iOS 26+ with the model available; device not eligible, Apple Intelligence off, model not
  ready (each: no waiting row, rules only); a language `supportsLocale()` refuses; a guardrail error (no row); the
  first call of a session (15.8 s measured: the 8-second limit applies, and the session is prewarmed when a fill-in
  opens); below 26 (code absent behind `#available`). App, action extension and keyboard: the keyboard never calls
  the model.
- **Neighbours:** one request per message, newest first, cancelled when the fill-in closes or the blank is filled by
  the person. A late answer for a closed fill-in is dropped. Private Cloud Compute is never called; a test fails on
  any reference to `PrivateCloudComputeLanguageModel`.
- **Done when:**
  1. A Name blank with no structural name shows "Finding the name…" as the first row, not selectable, while a
     request runs.
  2. When the name arrives it is a row above the recent values; the field's text and selection do not change and no
     row is selected, whether or not the person has typed.
  3. After 8 seconds, or on any model error, the waiting row is removed and nothing else on screen moves.
  4. With the Settings switch off, no request is made.
  5. On the three corpus messages the addressed person is returned in English, Indonesian and Japanese, honorific
     dropped.
- **Proof:** a screen recording of the three states beside the pictures.

### SF7 · iPhone keyboard: dates, Look in Copied Text, shared values

- **Mock:** picture 08 (`iphone-1-dates`); v2 picture 11 (`v2-11-iphone-copied-text`) with the nothing-found key as
  in v3 picture 07 (`v3-07-keyboard-and-editor`); picture 11 last tile (`iphone-4-screenshot`) for shared values.
- **Contexts:** iPhone portrait and landscape, iPad (regular size class: `KeyStyle`'s iPad values); with and without
  Full Access (without: dates and shared values only, no Look key, no Paste); Face ID iPhone and the iPhone Duo (its
  own globe row); light and dark; 76 languages (a long translation of the key's label shortens with an ellipsis; the
  key never grows); a blank with 0 to 9 values (the grid holds six value keys; with the Look key shown it holds
  three, suggestions first, Paste last); a choice blank (unchanged); a session resumed after the person typed on
  their own keyboard; the keyboard's memory limit; iOS 17; the clipboard holding an image, a URL, nothing.
- **Neighbours:** the keyboard's look is frozen: a shot of the same seeded fill-in with nothing copied matches a shot
  from the build before this card pixel for pixel, on iPhone and iPad. When a fill-in opens the keyboard calls only
  `hasStrings` and `detectPatterns(for:)`; `UIPasteboard.general.string` is read only inside the tap handlers of
  Look in Copied Text and Paste, unless the Settings switch is on; a test fails on any other read. The shared-values
  file is read, never written, by the keyboard; its expiry is read from inside the file, never from the file's
  dates. `FillSession.values` holds accepted values only. `FillInMemory.remember` skips suggested values (rule 9).
- **Text field:** none: the person's own keyboard is reached with Type with Your Keyboard, unchanged. Android: n/a.
- **Done when:**
  1. A Date blank shows Today, Tomorrow and In a Week as the first value keys with a calendar mark; tapping one fills
     the blank with the locale's medium date and ticks the key.
  2. With Full Access and something copied that `detectPatterns` says could fit, a second green key "Look in Copied
     Text" sits under Type with Your Keyboard; with nothing copied, or no Full Access, it is absent.
  3. Tapping it with "…order A-20517…" copied shows A-20517 first with a clipboard mark, ticked, the bar shows it in
     the sentence, the return key is the Insert checkmark, and the Look key is gone for that fill-in.
  4. Tapping it when nothing fits turns it into "Nothing Found in Copied Text", not tappable, for that fill-in.
  5. No setting is written by a tap: the next fill-in shows the Look key again.
  6. Within 10 minutes of Fill a Cutling with its switch on, a Name blank shows the shared name first with the share
     mark; after 10 minutes, or with the switch off, it does not.
  7. The mark is an SF Symbol at `KeyStyle.iconSize` in the keyboard's green, before the value; the Look key uses
     the Type with Your Keyboard key's height, surface, radius, weight and colour; nothing else differs from
     `KeyStyle`.
  8. VoiceOver reads a suggested key as its value, then "from copied text", "from what you shared", or the day name.
- **Proof:** iPhone and iPad shots beside the pictures; the frozen-look pair; the values table (`spec.json` `kb`).

### SF8 · Fill a Cutling in the share sheet

Needs the owner's yes on point 3.

- **Mock:** v3 picture 01 (`v3-01-iphone-fill-a-cutling`); pictures 10, 11 for the way in and out
  (`iphone-3-share-text`, `iphone-4-screenshot`).
- **Contexts:** iPhone and iPad (the Mac has no Fill a Cutling: the extension is embedded for iOS only, and the Mac
  picker reads the window itself); shared plain text, a web page from Safari, one picture, 25 pictures (the first is
  read), a URL only (nothing to read: the nothing-found line); no cutling has a blank (the sheet says so and offers
  Add to Cutling); the free limit (filling is not limited: nothing is saved); 0, 1, 3 and 40 cutlings with blanks
  (ranked by blanks filled, then by pin, a scrolling list); a 20,000-character page (cut at 8,000); iOS 17 (older
  text recognition); the extension's memory limit with a 12-megapixel screenshot (downscaled before recognition);
  the first use (switch off) and later uses (the switch as the person left it).
- **Neighbours:** the kept values are one App Group file, written only while the switch is on: written whole on each
  use, replaced by the next share, carrying its own expiry time, excluded from backup, deleted by the app and by
  both extensions on launch when expired, and deleted at once when the switch is turned off here or in Settings. It
  holds values, kinds and a source word, never the text or the picture; a test reads the file after sharing the
  corpus and finds none of its sentences. Copy uses `CutlingPasteboard.copyFilled` with a local-only pasteboard
  item (W6); counters advance; suggested values are not remembered (rule 9). Cancel writes nothing. Both extensions
  gain a privacy manifest, and the App Group defaults reason is declared wherever those defaults are read.
- **Text field:** none in the sheet; a row with a blank left pushes today's `FillInForm`. iPhone: its focused field
  and that field's chip row both stay above the keyboard on the smallest iPhone, the form scrolling if it must.
  Android: n/a.
- **Done when:**
  1. The share sheet's action list shows Fill a Cutling in all 76 languages; the share icon still opens Add.
  2. The sheet draws no sentence. Its only words are the title, Found, Cutlings, each cutling's name and text, Copy
     or Copied, and the switch's label; a test counts the strings on screen that end in a full stop outside a
     cutling's own text and finds none.
  3. Sharing the corpus's English message shows its name and order number as chips and lists Order shipped filled,
     with Copy.
  4. Copy puts the finished text on the clipboard, shows Copied, and closes the sheet.
  5. A cutling with one blank unfilled shows a chevron and opens the fill-in with the found values already in.
  6. The switch Offer in the Keyboard for 10 Minutes is off on first use; with it off no file exists after the sheet closes;
     with it on the file exists and holds values only.
  7. Sharing a screenshot of the test chat finds the chat's name, the order number and the date.
  8. Nothing found shows "Nothing here fits a blank" and nothing else.
- **Proof:** iPhone and iPad shots beside the pictures; the values table (`spec.json` `ios`); the file test.

### SF9 · The app's fill-in sheet and Settings page (iPhone, iPad)

- **Mock:** picture 13 (`iphone-6-app-form`); v3 picture 06 (`v3-06-settings-iphone`).
- **Contexts:** iPhone, iPad; the Mac's app window does not use this sheet; light and dark; Dynamic Type to the
  largest size (chips wrap to a second line rather than shrink); right-to-left; a blank with 12 chips (the row
  scrolls sideways, suggestions first); the settings page reached from Settings and from the keyboard guide; SF0
  item 11 saying no (the Look in Copied Text Automatically row is absent).
- **Neighbours:** the iPhone switches are App Group keys the keyboard reads on its next appearance; turning Offer
  Shared Values in the Keyboard off deletes the kept values at once; the switch in Fill a Cutling and the one here
  are one setting.
- **Text field:** today's fields. iPhone: the focused field and its chip row stay above the keyboard; tapping a chip
  fills the field and moves focus to the next blank, as a recent chip does today. Android: n/a.
- **Done when:**
  1. A Date blank's chip row starts with Today, Tomorrow, In a Week with a calendar mark; tapping one fills the field
     and the preview.
  2. Values shared in the last 10 minutes (switch on) are the first chips of a blank of their kind, with the share
     mark.
  3. The Settings page holds the rows and sentences of v3 picture 06, nothing under Suggest Dates, with Look in
     Copied Text Automatically and Offer Shared Values in the Keyboard off on a fresh install.
  4. The keyboard guide's Full Access sentence carries the added clause.
- **Proof:** iPhone and iPad shots beside the pictures; the values table.

### SF10 · The words, in 76 languages, per build

After SF12.

- **Contexts:** every language the app ships, composed in each, never translated from English (`blind-translation`);
  right-to-left; the longest translation of each string fits its place (the question card at 380 pt wide, the
  keyboard's key, the line with its link, the Suggest row); the two Mac builds (the direct download's strings are
  absent from the App Store build's bundle).
- **Neighbours:** n/a: strings only. The unused-key check and `mocks/check.mjs` agree on the 69 new keys. The two
  shipped strings that change are changed in all 76 languages in the same commit as the code that makes the old
  sentence untrue.
- **Done when:**
  1. Each new string exists in all 76 `Localizable.strings` of the target that draws it, and Fill a Cutling in the
     action extension's 76 `InfoPlist.strings`.
  2. In each language the five card titles are short enough to sit on one line at 380 pt, and each body is no longer
     than its English by more than a third.
  3. For each language a list of label words per kind (name, order, date…) exists, written by a native-level pass,
     and SF2's inference test passes in three languages chosen by the tester.
  4. The consent sentences were read back from each language into English by a second pass and say: when a fill-in
     opens; on this Mac (or iPhone); what it reads isn't saved or sent; fields marked as passwords; the Never Read
     list. No language says "never kept", "deleted", "forgotten" or uses the system's word for Allow on a button.
  5. In every language the 18 strings seen on every use (`check.mjs` `everyUse`) are a phrase, not a sentence: no
     full stop, no added clause of reassurance, and none more than a third longer than its English.
- **Verify:** `docs/fill-ins-strings-check.md`'s method, rerun for these keys.

### SF11 · The direct download without the sandbox

Needs the owner's yes on point 2. Clears R2 and R3.

- **Contexts:** a Mac updating by Sparkle from the last sandboxed direct download; a fresh install; a Mac that has
  both the App Store build and the direct download; macOS 15 and 27; iCloud sync on and off.
- **Neighbours:** every setting kept in `UserDefaults.standard` (Paste Directly, History, iCloud sync, the hotkey,
  Welcome state) is carried over once from the old container's preferences, and the migration is replay-safe: a
  second launch changes nothing. The cutlings are in the App Group and are not touched. The App Store target's
  entitlements and sandbox setting do not change; the direct download gets its own entitlements file.
- **Done when:**
  1. The direct download's target has `ENABLE_APP_SANDBOX = NO` and its own entitlements file; the App Store target's
     build settings are byte-identical to before.
  2. After the update, Paste Directly, History, iCloud sync, the hotkey and the Welcome state are as they were.
  3. The App Group still opens with no "access data from other apps" prompt on macOS 15 and 27.
  4. Sparkle updates the unsandboxed build from itself.
  5. Accessibility granted before the update still works after it, or the stale-grant help line is shown (SF0 item
     9 says which).
- **Verify:** a walk on a Mac with the last sandboxed build installed, updated in place.

### SF12 · Read the words back

Before SF10. The consent research's test: understanding, not the yes rate.

- **Contexts:** five people who have not seen Cutling's fill-ins, at least two who are not at ease with computers;
  the cards shown in a build or in the v2 pictures at full size; English first, then the tester's own language where
  it is one Cutling ships.
- **Neighbours:** n/a: nothing is written by the app. The answers are kept in `user-tests/` beside the first three.
- **Done when:**
  1. After the question card alone, each person is asked what Cutling will read, when, and where it goes; at least
     four of five answer "the window I was in", "when I open a fill-in", "it stays on this Mac" without prompting.
  2. After the "Next, macOS will ask you" card, at least four of five can say what macOS is about to show and what
     Cutling uses it for.
  3. After Not Now, at least four of five find the switch in Settings.
  4. After the picture card, at least four of five say that a picture is taken of one window, and that values are
     listed, not filled.
  5. On the iPhone, at least four of five say what a tap on Look in Copied Text does, and that nothing was read
     before the tap.
  6. Any sentence two people misread is rewritten in `spec.json` and the test repeated for that card.
- **Verify:** five new files in `user-tests/`, each with the answers word for word.
