# iPhone and iPad: a shared image, and the chat's name and values

Nothing here is built. Two features for the owner's yes or no, drawn on the app's real look (iOS 27, as the
captures in `~/Downloads/Claude/cutling-smart-fill-ins/built/ios27-iphone-r2/`).

**Pictures:** `~/Downloads/Claude/cutling-iphone-context/`. `00 Contact sheet.png` is all of them. 01 to 05 are
goal 1, 06 to 12 are goal 2. They are drawn from `mocks/` here (`bun build.mjs`, then `bun sheet.mjs`); words,
thresholds and this session's measurements are in `mocks/spec.json`.

It builds on [smart fill-ins](../smart-fill-ins/README.md) and what is [built of it](../smart-fill-ins/built.md):
the finder, the 10-minute values, Fill a Cutling and the keyboard's value keys are reused, not redesigned.

## What the owner is asked to approve

1. **One picture shared to Cutling opens on Image or Text, already chosen**, with one control at the top to
   switch (pictures 01 to 03). The rule is picture 04. A plain photo gets today's sheet with no control.
2. **A QR code or barcode stays on Image.** People keep codes to show or send; Text holds what the code says.
3. **Each ticked value is saved as its own text cutling**, named by its kind, so it comes up in fields of that
   kind. The picture itself is not kept when Text is saved.
4. **Cutling's icon in the share sheet gets a third segment, Fill**, for a screenshot of a chat (picture 09).
   The action Fill a Cutling stays for selected text. Reason: for a picture, iOS 27 puts Fill a Cutling under
   View More, while the app's icon is always in the first row.
5. **On iPhone, a cutling may be drawn filled from a screenshot and offered with Copy** when every blank has
   exactly one candidate. Nothing is typed without that tap. Today's code never fills from a picture, so a
   shared screenshot shows "Nothing here fits a blank" (see Findings).
6. **One press** (pictures 07, 08): Cutling ships an action, Fill from Screenshot, and a setup page. The owner
   publishes one shared shortcut (Take Screenshot, then that action) and chooses its name; a name that is not a
   sentence, such as "Cutling Fill", needs no translation.
7. **Adding the shortcut is the yes to keeping what it finds in the keyboard for 10 minutes.** The setup page
   says so once; the existing switch in Settings turns it off.
8. **Visual Intelligence** (picture 10): build it third, only after a device shows where Cutling lands in
   Apple's results; or leave it out.
9. **Apple's on-device model may add a late row; Private Cloud Compute is never used**, because what Cutling
   reads is not sent anywhere.

## Goal 1: a picture, or what it says

The sheet reads the picture on the device while it shows today's loading state, for at most 1.2 seconds, then
opens. Image is today's form, untouched. Text shows the picture as a strip with each value boxed where it was
read, then the values as rows: tick, icon, kind, value. A row's chevron opens the page a shared text already
has. Tapping the strip opens the picture with Live Text, to pick words no rule knows (picture 03).

| Step | iOS 17 (floor) | iOS 18 | iOS 26 and 27 | If it gives nothing |
|---|---|---|---|---|
| Screenshot, document or photo | `VNClassifyImageRequest` | `ClassifyImageRequest` | same | treated as a photo: Image |
| Codes | `VNDetectBarcodesRequest` | `DetectBarcodesRequest` | `RecognizeDocumentsRequest.barcodes` | no code row |
| Words, with their boxes | `VNRecognizeTextRequest` | `RecognizeTextRequest` | `RecognizeDocumentsRequest` (paragraphs, tables, lists) | Image; Text absent |
| Values | `NSDataDetector` and `FillInFinder`'s rules | same | `DataDetector` through each paragraph's `detectedData`: link, email, phone, address, date, money, tracking number, payment ID | All Text only |
| A card's edges | `VNDetectDocumentSegmentationRequest` | `DetectDocumentSegmentationRequest` | same | not treated as a card |
| Picking by hand | `ImageAnalysisInteraction`, `selectedText` | same | same | the strip does not open |
| A late row or name | none | none | `SystemLanguageModel` on text (26); with the picture attached where `capabilities.contains(.vision)` (27) | nothing changes |

**Tradeoffs.** A wrong choice costs one tap, and Image is always a correct way to keep a picture, so every
doubt falls to Image. The first read after a restart is slow (76 s on this Mac, 0.4 s after), so the choice is
only made for the person when the read lands inside the budget. Three ticked values are three cutlings, which
counts against the free limit; today's Unlock hand-off already keeps all or none. Saving Text keeps no
picture; the person shares again to keep both.

**Languages** (picture 04, lower half). Of the app's 76:

| Part | Languages | What the other ones get |
|---|---|---|
| Codes; the photo or screenshot test | 76 | n/a |
| Phone numbers, emails, links, Latin order numbers | 76: read at confidence 1.00 inside Tamil, Hebrew, Greek, Bengali, Persian and Arabic text | n/a |
| The words: addresses, names, All Text, picking by hand | 64. Not bn, el, fa, gu, he, kn, ml, or, pa, ta, te, ur. Live Text has the same 33-language list | Image is chosen; only the values above are offered; All Text and Selected Text are absent |
| Dates | 60 | no date row |
| The on-device model | 28 (da de en es fr it ja ko nb nl pt sv tr vi zh), Apple Intelligence devices | nothing late; the rules' answer stands |

Tamil and Greek came back as wrong letters at confidence 0.50 and Hebrew lines were dropped, but Bengali came
back as Devanagari at 1.00: confidence alone is not a test. So text in a script the person's own languages do
not include is never ticked. Persian read correctly in Arabic letter forms (ك ى for ک ی); mapping them would
move Persian to the working side. Urdu was not tried.

## Goal 2: the name and the values, mid-chat

A keyboard is given its own text field and nothing else; an extension is given what is shared. The name of the
person in a chat is on the screen and nowhere a third-party app can read it, so it has to arrive as a picture
the person hands over (picture 06). The name is the largest text in the band under the status bar, by
position; Vision's own `title` for a chat screenshot was the clock.

| Route | Sees | Cannot see | iOS floor | Best on | Falls back to |
|---|---|---|---|---|---|
| **1. One press** (recommended): a shortcut on the Action button, Back Tap or Control Center runs Take Screenshot, then Fill from Screenshot | the screen as it is, keyboard included | anything scrolled away | 17: values go to the keyboard, a plain result names them | 26: a card over the chat with Copy on each cutling (`SnippetIntent`, `Button(intent:)`) | route 2 |
| **2. Screenshot, Share, Cutling** (the floor; built as Fill a Cutling) | the picture shared | the same | 17 | 26: one pass gives words, boxes and values | selected text shared to Fill a Cutling; Look in Copied Text; typing |
| **3. Visual Intelligence**: Search on a screenshot (`IntentValueQuery` over `SemanticContentDescriptor`, one `OpenIntent`, a `semanticContentSearch` intent for More Results) | the picture, or the part circled | the same; its `labels` are English words and are not used | 26, Apple Intelligence iPhones | 27 | routes 1 and 2 |
| Copied message (built) | one message | the name | 17, Full Access | same | typing |
| The keyboard alone (built) | its field, the clock | everything else | 17 | same | n/a |

As Messages, WhatsApp, Instagram and TikTok are laid out today, each shows the name in that band (picture 06,
lower row, drawn from memory of the apps; card IC0 proves it on real screenshots, and whether any of them
tells the other person). Where the bar holds a phone number it is offered as a phone number, never as a name. With two names, or a name in a script that reads back wrong, no row gets a Copy button (picture 11).

**Tradeoffs.** One press is three or four touches and never leaves the chat, but needs a setup of three steps
and a button the person gives up. Screenshot and share needs nothing and costs about eight touches. Visual
Intelligence needs nothing and is on the newest iPhones only, opens the app, and its place in Apple's results
is unknown. On an iPad a screenshot can hold two apps side by side: there, values are listed and no row is
drawn filled, as on the Mac.

**Left out.** A ReplayKit broadcast (sees everything, recording light on throughout). An iMessage app (one app,
participant IDs, no names). Siri's on-screen entities (only the app in front can describe itself). Reading a
copied screenshot inside the keyboard (text recognition under the keyboard's 77 MB limit).

## Findings from reading the code (read, not run)

- `FillACutlingView.rows` keeps a cutling only when `FillInFinder.fill` returns a value, and `fill` drops every
  candidate whose route is `.picture` (`FillInFinder.swift`, the `usable` filter). A shared screenshot therefore
  lists no cutling. Approval 5 is the fix: a rule for pictures on iPhone that draws the row and waits for Copy.
- In the built iOS 27 capture `smart_light-share-screenshot-0-sheet.png` the action row for a picture is Copy,
  Assign to Contact, Print, View More. Fill a Cutling is not on it.
- `SaveImageToCutlingIntent` already takes a picture from Take Screenshot, so the two-action shortcut is a shape
  the app has. Fill from Screenshot is a plain intent, not an App Shortcut: the provider's ten are used.

## Measured, and not

Measured on this Mac (macOS 27.2, iOS 27.2 SDK), 29 Nov 2026: the classifier's `screenshot 0.93` on a chat
screenshot and 0.01 on a QR; a QR read in 0.06 to 0.1 s; `RecognizeDocumentsRequest` 0.39 s warm and 76.8 s
cold; the model naming the header from the attached picture in 3.8 s and answering picture or text in 0.6 s;
the script results above. Read from the SDK's interfaces: `SemanticContentDescriptor` (`labels`,
`pixelBuffer`), `DataDetector.MatchType`, `DocumentObservation.Container`, `Attachment` for pictures in
FoundationModels, `ImageAnalysisInteraction.selectedText`. Read from the iOS 17.2 and 27.2 simulator runtimes:
Shortcuts has Take Screenshot ("Image from the device's screen"), Extract Text from Image and Get What's On
Screen.

Not verified, each an item of card IC0: anything on an iPhone; that Take Screenshot hands over the picture
from the Action button (one Apple Community post of December 2025 says it failed there); the shortcut's
first-run question; whether a screenshot tells the other person (Instagram's help says only in vanish mode;
WhatsApp and TikTok not checked); the four apps' bars on real screenshots; Visual Intelligence's result list.

## Cards

For a tester first, then a builder, after the owner's yes. Every screen's proof is the builder's iPhone and
iPad screenshots beside the named picture, and a table of the picture's values (`mocks/spec.json` `tokens`,
plus `ios` and `kb` of the smart fill-ins spec) against the built page's measured values.

### IC0 · Prove the unknowns on a device

- **Contexts:** an iPhone with an Action button and one without; iOS 17, 18, 26, 27; Apple Intelligence on and
  off; the four chat apps in light and dark, one right-to-left language, the largest text size.
- **Neighbours:** n/a: writes nothing but a results page.
- **Done when** `docs/research/iphone-context/ic0.md` answers each with a capture or a number: (1) Take
  Screenshot passes the front app's picture to a Cutling intent from the Action button, Back Tap and Control
  Center, and whether the picture holds the shortcut's own banner; (2) the first-run question's words, and that
  Always Allow silences later runs; (3) the first read's time in the share extension after a restart, and
  memory with a 12-megapixel picture there and in the intent; (4) the screenshot test on 20 real screenshots
  and 20 photos; (5) the name found by the band rule on 8 screenshots per app; (6) the model's vision
  capability and its header answer on an iPhone; (7) where Cutling's results sit in Visual Intelligence and
  how many show; (8) whether `documentIdentifier` differs between two chats in each app; (9) whether each app
  tells the other person of a screenshot; (10) what a shortcut's result looks like on iOS 17 and 18.

### IC1 · The picture reader

- **Mock:** none, no screen. The rule is `spec.json` `rule` and picture 04.
- **Contexts:** share extension, action extension, app intent and the app; iOS 17, 18, 26, 27; a 12-megapixel
  picture (read at 2,000 px on its long side); a picture with no text; two codes; the 12 unreadable languages;
  right-to-left; a screenshot with Cutling's own keyboard in it (the person's own cutlings are never values).
- **Neighbours:** n/a: pure functions, nothing stored; one function holds the rule and every screen calls it.
- **Done when:** on the corpus of IC0 item 4 it answers screenshot, document, card, code or photo as marked;
  a QR's payload equals the encoded text; each value carries its box; the chat's name equals the marked name
  and is nil for a phone number, two names, or confidence at or under 0.5; the status bar's clock is never a
  value; text in an unsupported script yields only phone, email, link and Latin order numbers; the answer for
  rule lines 1 to 6 matches `spec.json` on each corpus picture.

### IC2 · The share sheet: Image or Text

- **Mock:** pictures 01, 02, 03 (tiles 1, 2), 05.
- **Contexts:** iPhone, iPad; light, dark; largest text size; right-to-left (control and ticks mirror, the
  strip does not); one picture, many pictures (today's list); the free limit with more ticks than free places
  (today's Unlock hand-off, all or none); a value already saved; a card number (never ticked, today's warning);
  All Text over 10,000 characters (row absent); iOS 17; the read past its budget; nothing found.
- **Neighbours:** saves through today's `store.add` and upload, text cutlings only, no new field; Cancel
  writes nothing; no picture file is written when Text is saved; a second press of the checkmark saves once;
  switching segments keeps what was typed under each; nothing about the choice is remembered.
- **Text field:** Name. iPhone and iPad: the form scrolls so the field stays above the keyboard and a drag
  down dismisses it, as today; the control scrolls with the form. Android: n/a, no Android app.
- **Done when:** (1) the corpus address screenshot opens on Text with only Address ticked; (2) the corpus
  photo's sheet equals the previous build's, pixel for pixel; (3) under Image the form equals the previous
  build's below the control; (4) the corpus QR opens on Image and Text lists one row equal to its payload;
  (5) two ticked rows save two text cutlings named by kind with that kind's input types and no image; (6) a
  value equal to a saved cutling reads Already Saved and cannot be ticked; (7) with the reader held for 5 s the
  sheet draws within 1.3 s on Image, Text shows a spinner, and Image is still selected after the answer; (8)
  the Tamil corpus picture opens on Image and Text holds only its phone number; (9) the checkmark is off with
  no row ticked; (10) both labels fit at the largest text size in every language at 375 pt; (11) VoiceOver
  reads a row as its kind, its value, and selected or not.

### IC3 · Picking by hand

- **Mock:** picture 03, tiles 3 and 4.
- **Contexts:** the 33 Live Text languages (elsewhere the strip does not open); iPad; a picture with no
  selectable text; dark.
- **Neighbours:** n/a: adds a row to IC2's list, saved by IC2's path.
- **Text field:** none.
- **Done when:** tapping the strip pushes the picture with selection on; the checkmark is off until words are
  selected; it returns a first row, Selected Text, ticked, holding exactly the selected words; back without the
  checkmark adds nothing.

### IC4 · Fill, from a picture

Needs approvals 4 and 5.

- **Mock:** pictures 09 (tile 3) and 11.
- **Contexts:** iPhone; iPad with two apps on screen (rows never drawn filled); no cutling has a blank (the
  segment is absent); 0, 1 or 2 candidates per blank; a phone number in the bar; a name in an unreadable
  script; the action Fill a Cutling given a picture (same list); the switch on and off.
- **Neighbours:** the 10-minute file's rules are unchanged (smart fill-ins SF8); Copy is local-only and
  advances counters once; a value from a picture is never remembered as recent; no setting is written by
  opening the sheet.
- **Text field:** none in the sheet; a chevron row pushes today's fill-in sheet, unchanged.
- **Done when:** the corpus chat screenshot opens on Fill with the name, order number and date as chips and
  Order shipped drawn filled with Copy; with two names no row has Copy and the fill-in lists both; with a phone
  number in the bar no Name value exists; Copy puts the finished text on the clipboard and closes the sheet;
  `FillInFinder.fill` still refuses picture values everywhere on the Mac.

### IC5 · One press

Needs approvals 6 and 7, and IC0 items 1, 2, 8, 10.

- **Mock:** pictures 07, 08, 11.
- **Contexts:** iOS 17 and 18 (values and a plain result), 26 and 27 (the card); the app not running; the
  phone just unlocked; the switch off (the card still shows, nothing is kept); the shortcut run with no
  picture (Shortcuts asks for one); iPad (no Action button or Back Tap: Control Center); the link not opening
  (the page names the two actions to add by hand); 76 languages.
- **Neighbours:** the intent writes only the 10-minute file, whole, replacing the last; a second press
  replaces it; the card's own code only reads, and Copy is a separate intent, since iOS may redraw the card;
  the picture is never written to disk (a test lists the App Group after a run and finds no image); if IC0
  item 8 holds, the keyboard drops the values when the field's `documentIdentifier` changes; turning the
  Settings switch off deletes the file at once.
- **Text field:** none.
- **Done when:** the action appears in Shortcuts as Fill from Screenshot and takes an image; run on the corpus
  screenshot it returns the three values and the same rows as IC4; on iOS 26 Copy on a row copies its text and
  the card closes; within 10 minutes the keyboard's fill-in shows those values first with the viewfinder mark,
  and not after; the setup page holds the title, one grey line, three steps, one sentence and one button, and
  that sentence appears nowhere else in the app; Not Now leaves every setting as it was.

### IC6 · Visual Intelligence

Needs approval 8 and IC0 item 7.

- **Mock:** picture 10.
- **Contexts:** iOS 26 and 27 on Apple Intelligence iPhones; elsewhere nothing of it is compiled in or shown;
  the part-circled picture; no result.
- **Neighbours:** a result's identifier carries the cutling and its values, so opening one reads no file and
  writes none; the query never writes the 10-minute file.
- **Text field:** none new; the fill-in sheet is today's.
- **Done when:** the corpus screenshot returns the same cutlings in the same order as IC4; opening one shows
  the fill-in sheet with those values in and Copy as its button; More Results opens the Fill page.

### IC7 · The words, in 76 languages

- **Contexts:** the 16 new strings (`spec.json` `strings.new`), composed in each language from the meaning,
  never translated, by the process of smart fill-ins SF10 and SF12; right-to-left; the longest of each fits its
  place.
- **Neighbours:** n/a: strings only; the share extension's and the app's files both gain them.
- **Done when:** `check_localizations.py` reports none missing; the control's three labels fit at 375 pt in
  every language; five readers who have not seen the feature say what Fill, All Text and the setup page's
  sentence mean.

## References

- Apple, in its own apps: Calendar's new-item sheet (Event or Reminder, one control at the top, the form
  changing under it); the screenshot editor's Screen or Full Page; Live Text in Photos and Camera, with its
  one-tap actions for a number or a code; the screenshot suggestions of iOS 26.
- Microsoft Lens and Adobe Scan: the kind of document is picked for the person, and one strip changes it.
- Slack's Select Text sheet, with Copy all text under a hand selection:
  <https://mobbin.com/screens/9a3955d5-baef-4d92-871b-fbd5f3daac49>
- Google Lens inside YouTube, circle or highlight to search, which sends the picture away as Cutling does not:
  <https://mobbin.com/screens/09bd68fd-0659-4de8-8914-5e60d9d9cc40>
- Neo Financial's review of read-in details, one labelled value per row:
  <https://mobbin.com/screens/123ceb54-dda7-4e6c-976f-d87553d2336e>
- Apple, Integrating your app with visual intelligence:
  <https://developer.apple.com/documentation/visualintelligence/integrating-your-app-with-visual-intelligence>
- Apple, Shortcuts User Guide, Receive What's On Screen:
  <https://support.apple.com/guide/shortcuts/apd350ce757a/ios>
- MacRumors, using Visual Intelligence on screen content:
  <https://www.macrumors.com/how-to/use-visual-intelligence-screen-content/>
- The Action button report: <https://discussions.apple.com/thread/256213252>
