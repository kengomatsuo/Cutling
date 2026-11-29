# Smart fill-ins (ASG273): Cutling fills the blanks from what you are doing

Nothing here is built. This page holds the design, the words that ask for consent, where every suggested value comes
from on each OS version with its fallback, what needs the owner's yes, and the cards for a tester and a builder.
What is possible was measured first: [docs/research/smart-fill-ins/README.md](../../research/smart-fill-ins/README.md)
(section 13 and `notes.md`; numbers in square brackets below are its note rows).

**Pictures:** `~/Downloads/Claude/cutling-smart-fill-ins/`, one flow per picture, each labelled Today and With
suggestions. `00 Contact sheet.png` is all of them on one page.

**Recommended: A. Cutling fills the blanks it is sure of, says where each value came from, and one Return (one tap on
iPhone) sends it.** Picture 16 sets A beside offering only (B) and pasting at once (C).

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

## The design in eight rules

1. **A blank has a kind.** Name, Phone Number, Email, Address, Date, Order Number (any reference: invoice, ticket,
   booking, tracking), Amount, or Nothing. Cutling works the kind out from the blank's label in the person's
   language; the editor shows what it took and lets the person change it (picture 15).
2. **Cutling reads only at the moment the person asks.** On the Mac, when the picker is opened, the window that was in
   front. On the iPhone, the text copied or shared by the person. Never in the background, never on a timer.
3. **Values are found on the device.** Rules and Apple's data detectors find emails, phones, addresses, dates, order
   numbers and amounts in under a second. Apple's on-device model finds names in running text, in 2 to 5 seconds,
   where the device has it. Nothing is sent anywhere.
4. **One candidate fills, more than one asks.** A blank is filled when exactly one value of its kind was found and
   exactly one empty blank wants that kind. Two forms of one name (Sari, Sari Wulandari) are one candidate. With two
   order numbers in the message, the blank stays empty and lists both, the likeliest selected.
5. **Every value says where it came from.** A line under the text names the app and window that was read ("From
   Mail · Re: Where is my order?"). Each suggested row carries the place ("To") or the sentence it was found in. On
   the iPhone a value key carries a small mark: calendar, clipboard, or share.
6. **Return sends when nothing is empty.** Return pastes (or copies) when no blank is empty; otherwise it moves to the
   next empty blank. Tab and Shift-Tab step through every blank. A filled value sits in the field selected, so typing
   replaces it. On the iPhone the green key is Insert as soon as nothing is empty.
7. **The person's own details are never offered.** A value equal to one of their own cutlings (their email, phone,
   address) or to the compose window's From line is theirs, and is dropped.
8. **It never waits and never moves what is on screen.** The fill-in opens at once with what the rules found. A name
   that arrives later fades in as a row and fills the field only if the person has not typed. After 8 seconds the
   search stops quietly. When nothing is found the fill-in is exactly today's, with one quiet line saying so.

Full wording of rules 4 to 8 for the build is in `mocks/spec.json` (`rules`, `timing`, `motion`).

## Surface by surface

### Mac picker (pictures 01 to 07)

The fill-in keeps the shape built for ASG271: the blank typed where the search was, the text with its blanks drawn in
place, a list under it, Cancel and one green button. Four things are added.

| Part | What it is | Picture |
|---|---|---|
| Filled blanks | Suggested values are drawn in the sentence as filled pills; the blank being edited shows its value in the field, selected | 01, 02 |
| Source line | One line under the text, 26 pt high, always the same height: "From Mail · subject", "Nothing to suggest from Notes", "Passwords is never read", or absent when the feature is off | 01, 05 |
| Suggestion rows | Two-line rows above the recent values: the value, then where it was found. 44 pt, the source's glyph on a disc, the selected row green with the Return key cap | 01 right, 03 |
| Next Blank hint | A Tab key cap in the foot when blanks are filled, because Return now pastes | 01 |

A date blank always lists Today, Tomorrow and In a Week under any date found in the text, each written out as the
date it will type (picture 03). A date found in words ("next Friday") is shown as the date it means with the words
beside it, because the system detector reads some phrases wrongly in some languages [23].

A name that needs the model shows a row "Finding the name…" until it arrives or 8 seconds pass (picture 06).

### iPhone keyboard (pictures 08, 09, 11, 12)

iOS shows a keyboard only the text field it types into: not the chat above it, not who it is with [28]. So the
keyboard's context is the clock, the text the person copied, and what they shared with Cutling in the last 10
minutes. The keyboard's look is frozen (house rule), so nothing is added but a mark on Cutling's own value key.

- **Date blank:** Today, Tomorrow, In a Week as value keys with a calendar mark. No permission, no Full Access.
- **Copied text:** values found in the copied text come first, with a clipboard mark, the single candidate ticked and
  already in the sentence. Paste stays, for the whole clipboard. Needs Full Access, as Paste does today.
- **Shared with Cutling:** values from Fill a Cutling come first with a share mark, for 10 minutes.
- **First time:** a second green key under Type with Your Keyboard, "Suggest from Copied Text", shown only when
  something is copied. One tap turns the setting on and the key never returns (picture 12).
- **A name on the keyboard** comes only from what was shared, or from typing it before tapping the cutling, which
  works today. Copied chat messages rarely hold the customer's name; the pictures say so.

### Fill a Cutling, in the share sheet (pictures 10, 11)

Cutling has two entries in the iOS share sheet today, and both save a cutling (`CutlingShare`, `CutlingAction`,
both titled "Add to Cutling"). The second becomes **Fill a Cutling**. Select a message, or share a screenshot of a
chat, and the sheet shows what was found as chips, then every cutling whose blanks those values fit, drawn filled.
A row with nothing missing has a Copy button; a row with a blank left opens today's fill-in sheet for the rest.
The found values (never the text or the picture) are kept 10 minutes for the keyboard.

A screenshot is the way around apps whose text cannot be selected and around the keyboard's blindness to the chat
header: Live Text reads the name at the top of the chat [81].

### iPhone and iPad app (picture 13)

Today's fill-in sheet gains the same suggestions as chips in front of the recent values, with the same marks.

### Editor (picture 15) and Settings (picture 14)

One new row in the blank's editor: **Suggest**, showing "Automatic · Order Number". The menu lists the seven kinds
with an example each, and Nothing. Settings gains one section per platform, a switch and a plain sentence per source.

## Three ways to be bold (picture 16)

| | What it does | For | Against |
|---|---|---|---|
| **A · recommended** | Fills what it is sure of, shows where from, stops once; Return pastes | No typing when Cutling is right; one look catches a wrong guess; ambiguity always asks | Return on the first blank now pastes when everything is filled, a change from today |
| B · Offers only | Lists what it found; nothing is filled until picked | Cannot send a guess unseen | A Return per blank even when there is only one possible value; reads as a longer list, not as help |
| C · Pastes at once | No fill-in at all when every blank was found; a banner offers Undo | Fastest | A wrong name reaches the customer's chat field before it is seen; Undo depends on the other app |

The research's own advice was "never type it silently" [README section 4]. A keeps that: nothing is typed into
the other app until the person presses Return on a sentence they can read whole.

## Privacy and consent

### What is read, when, and what happens to it

| | Mac | iPhone |
|---|---|---|
| When | Only when the picker is opened, and only after the person turned the feature on | Only while a fill-in is open on the keyboard (copied text), or when the person sends something to Fill a Cutling |
| What | The text of the one window that was in front, up to 8,000 characters and 3,000 elements [12]; the latest copied text | The copied text; the text or picture shared |
| Never | Password fields (`AXSecureTextField` [7]); any window of an app on the Never Read list (seeded with Passwords, 1Password, Keychain Access); Cutling's own windows; other windows, tabs or the chat list | Secure fields (iOS never shows them to a keyboard) |
| Where it goes | Memory, until the picker closes. Not written to disk, not logged, not synced, not sent | The found values are kept in the App Group for 10 minutes for the keyboard, then deleted. The shared text and picture are not kept |
| A picture of a window | One window, cropped to its content, read with Vision on the Mac, then released. Off unless the second switch is on | The screenshot the person shared, read with Live Text, not kept |
| The model | Apple's on-device model only (`SystemLanguageModel`). Private Cloud Compute is never used [15] | Same |
| What stays | A value the person actually used becomes a recent value for that blank, as a typed one does today (`FillInMemory`: five per blank, this device only, never synced) | Same |

The visible sign that something was read is the source line (Mac) and the mark on the key (iPhone), every time.
App Review 2.5.14 asks for consent and a visible indication when user activity is recorded [6]; this is both.
The App Privacy label does not change: nothing is collected.

### The words (all in `mocks/spec.json`, `strings`)

**First fill-in on the Mac with a blank Cutling could fill (picture 04):**

> **Fill blanks from the app in front?**
> Cutling can read the window you were in when you opened it, and offer the names, dates and numbers it finds. It is
> read on this Mac. Nothing is kept or sent.
> Password fields are never read.
> [Not Now] [Turn On]

Not Now does not ask again; the switch stays in Settings. If Accessibility is not yet allowed, the picker's existing
bar says "Suggestions need Accessibility access." with Grant…, as it does for Paste Directly today. Apple treats
posting a keystroke and reading another app as different privileges behind one switch [3], which is why Cutling asks
in its own words even when Accessibility is already on.

**First time an app shares no text (picture 04, last tile), only if the first switch is on:**

> **Read WhatsApp from a picture of its window?**
> WhatsApp shares no text with other apps. Cutling can take a picture of the window you were in, read the words on
> this Mac, and delete the picture at once. macOS will ask for Screen Recording.
> [Not Now] [Allow…]

**Settings, Mac:**

| Switch | Sentence under it | Default |
|---|---|---|
| Suggest from the App in Front | When you open the picker, Cutling reads the text of the window you were in and offers the names, dates, numbers and amounts it finds for your blanks. Everything is read on this Mac. Nothing is saved, and nothing leaves it. | Off until Turn On |
| Read Windows That Share No Text | Takes a picture of that one window, reads the words, then deletes the picture. Needs Screen Recording. | Off |
| Suggest from Copied Text | (none) | On |
| Find Names with Apple Intelligence | Runs on this device. Without it, Cutling still finds emails, phone numbers, addresses, dates, order numbers and amounts. | On, shown only where the model is available |
| Never Read (a list, Add App…) | Cutling never reads password fields, or any window of these apps. | Passwords, 1Password, Keychain Access |

**Settings, iPhone:** Suggest Dates (on); Suggest from Copied Text (off until the keyboard's key is tapped: "The
keyboard looks at copied text only while a fill-in is open. Needs Full Access."); Suggest from What You Share (on:
"Text or a screenshot you send to Fill a Cutling is read on this iPhone and offered in the keyboard for 10 minutes,
then forgotten."); Find Names with Apple Intelligence.

### Permissions

| Permission | Asked when | Without it |
|---|---|---|
| None | Dates from the clock; copied text on the Mac (Cutling's History already holds it) | n/a |
| Accessibility (Mac) | Turn On, if not already allowed for Paste Directly | Dates and copied text only |
| Screen Recording (Mac) | Allow… on the second question | Apps that share no text give no suggestion; the quiet line says so |
| Full Access (iPhone keyboard) | Already asked for Paste and Add from Clipboard | Dates, and values from Fill a Cutling (the App Group is readable without Full Access [29]) |
| Contacts, Calendar, Location | Not in this design | The research's "My details", "Saved person", calendar and places are later cards, each with its own ask |

## Where each value comes from, per OS version, with its fallback

Cutling's floors are macOS 15.0 and iOS 17.0. "26+" means macOS or iOS 26 and 27. Every newer API sits behind
`#available` with the older path kept (house rule). Marked UNSURE where the research could not confirm it; card SF0
settles each before anything is built on it.

### Reading the text (Mac)

| Route | Build | macOS 15 | macOS 26+ | If it gives nothing |
|---|---|---|---|---|
| Accessibility text of the front window: Mail To, Cc, Subject and body by identifier [9, 59]; Safari page [56]; Notes [62]; TextEdit; Chrome and Electron after `AXManualAccessibility` (about 2 to 3 s the first time [57, 58]) | **Direct build only, with the sandbox off.** Apple does not support these APIs in a sandbox [1, 2] | Yes | Yes | The picture route, if its switch is on |
| The selection, when text is selected: `AXSelectedText`, Safari text markers [64] | Direct | Yes | Yes | The whole window's text |
| A picture of the front window: `SCScreenshotManager.captureImage` (macOS 14) then Vision | Both builds; **in the sandboxed App Store build this is UNSURE** [README 13.4] | `RecognizeTextRequest` (0.8 s warm) | `RecognizeDocumentsRequest`, which also returns detected data [65, 78] | No suggestion; quiet line |
| Copied text | Both | Yes (`PasteboardMonitor` already has it) | Yes | n/a |
| The clock | Both | Yes | Yes | n/a |

Vision's first run takes 87 to 108 seconds [65, 67]. It runs once, in the background, when the second switch is
turned on, never when the picker opens. A simulated ⌘C to read the selection in the sandboxed build is left out:
it beeps in apps with nothing selected, lands in Cutling's own History, and has drawn a 2.4.5 rejection [3].

### Reading the text (iPhone)

| Route | iOS 17 | iOS 18 | iOS 26+ |
|---|---|---|---|
| Keyboard: the clock | Yes | Yes | Yes |
| Keyboard: copied text, with Full Access | `UIPasteboard`, read when a fill-in opens. Whether iOS shows its paste notice for that read is UNSURE (SF0); if it does, the read moves behind a key | same | same |
| Keyboard: values shared in the last 10 minutes | App Group file | same | same |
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

1. **A, B or C** (picture 16). The cards below assume A.
2. **The Direct build drops the sandbox** so it can read other apps with Accessibility. It is notarised, not
   reviewed. The App Store build stays sandboxed and gets dates, copied text and, if card SF0 proves it, the picture
   route. Without this yes, the Mac has only the picture route in both builds.
3. **"Add to Cutling" in the share sheet's action list becomes "Fill a Cutling".** The share-sheet icon still saves.
4. **Return pastes when no blank is empty** (today Return always goes to the next blank first).
5. **A suggested value that was used is remembered as a recent value**, as typed ones are today. The other choice is
   to remember only typed values.
6. **Screen Recording.** The picture route is the only way into apps with no readable text, and the only route in the
   App Store build. It is a second switch, off by default. It can be left out of the first release.

## How it maps to the code

Read this session; nothing was compiled.

- **Kind.** `Placeholders.Field` gains `kind: FillInValueKind?`. It is stored in the token in Raycast's attribute
  form, which the parser already reads and which ignores attributes it does not know (`attributes()` in
  `Placeholders.swift`): `{⁠argument name="Order number" suggest="order"}`. A build from before this change reads that
  token as a plain blank named Order number, so a cutling synced to an older device still works. A blank with no
  attribute is Automatic: the kind is inferred from the label.
- **Finder.** A new Foundation-only group beside `Placeholders.swift` (shared by app, keyboard, extensions, Mac):
  text in, `[FillInCandidate(kind, value, quote, rank)]` out, plus the fill rule. The corpus in
  `docs/research/smart-fill-ins/code/corpus/` and its `truth.txt` are its first tests.
- **Mac.** `PickerPanel.swift:148` records the front app before the panel takes focus; the reader starts there.
  `MacPickerModel` holds the suggestions; `MacPickerFillInBody` gains the source line and the suggestion rows;
  `fillAdvance` gains rule 6. `PasteboardMonitor` supplies copied text.
- **Keyboard.** `FillInKeys.values` takes suggestions in front of `FillInMemory.recent`; a `Value` gains a source.
  `FillSession` is unchanged in shape (values are already a dictionary).
- **Share sheet.** `CutlingAction/ActionViewController.swift` hosts a new view instead of `ShareView`; its
  `CFBundleDisplayName` changes in 76 `InfoPlist.strings`.
- **App.** `FillInForm` (iOS branch) puts suggestions in front of `FillInMemory.choices`.
- **Strings.** 72 in `spec.json`, 19 already in the app, 53 new (`mocks/check.mjs` lists them).

## Files

- `mocks/spec.json`: every size, colour, string, rule, timing and seed value the pictures draw. The Mac picker's
  own tokens and colours are read from `../mac-picker/mocks/spec.json` at build time, never copied.
- `mocks/product.css`, `product.js`: Cutling's own surfaces, drawn only from those two files.
- `mocks/scene.css`, `scene.js`: scenery (other apps, the phone, the dashed notes). Not the design, not checked.
- `mocks/flows.js`: the 16 pictures. `build.mjs` renders them, `sheet.mjs` writes the owner's folder.
- `mocks/check.mjs` output on this tree (its 53 lines naming each new string are left out here):

  ```
  strings: 72 in spec.json, 19 already in the app's en.lproj, 53 new
    in spec.json and not drawn (kept for the build): reading, srcSender, srcSelection, srcCopied, srcShared, srcScreenshot
    section headers and footnotes in the iPhone sheets are the system's own Form styles (3.30:1 here); not Cutling's to set
  contrast: lowest new text ratio 4.70:1 (floor 4.5:1)
    the keyboard's own green on a key is 2.37:1 today (Type with Your Keyboard, the tick, and so the new mark); frozen look, reported, not failed
  pictures: 16; variables used 154, defined 298
  OK: every size, colour, variable and string Cutling's own surfaces draw is in spec.json or the Mac picker's spec.json
  ```

- References with a comparing line each: `~/Shared/inspo/cutling-smart-fill-ins/notes.md` (8 rows, all on disk).

## Not done, not verified

- Nothing is built. No Swift was compiled or run for this page.
- **The iPhone keyboard in the pictures is drawn from the code** (`FillInPanel.swift`, `KeyStyle`) and from one real
  capture of the grid (`fastlane/compose/creative/assets/screens/phone/chat.png`), not from a capture of the fill-in
  panel: no simulator was touched. Its "Today" tiles are therefore drawings of today, not screenshots. The builder's
  first proof shot is the real panel beside this mock.
- The iPhone sheets are drawn as plain grouped forms; the real ones are SwiftUI `Form` and `List` and will take the
  system's metrics. iPad, landscape, dark iPhone, right-to-left and long translations are stated in the cards and not
  drawn.
- The Mac Settings window is drawn as a plain grouped form; its look belongs to card ASG272.
- Whether WhatsApp, Messages, Slack and Telegram expose an open conversation and its title to Accessibility is
  UNSURE [60, 61]. Picture 02 holds either way: text if it is shared, a picture if not.
- A sandboxed build capturing another app's window is UNSURE [README 13.4]. The App Store Mac build's reach depends
  on it.
- The model inside an iPhone extension is UNSURE; so is a keyboard reading the clipboard without the paste notice.
- The contrast of the keyboard's green on a white key is 2.37:1 today. The new mark inherits it; changing it would
  change the frozen keyboard, so it is reported, not changed.
- B and C are one tile each.

## Cards

Each card is small enough for one tester and one builder. Mocks are the pictures in
`~/Downloads/Claude/cutling-smart-fill-ins/` (rendered from `mocks/flows.js`, ids in brackets). A card that changes a
screen is proved by the builder's screenshots set beside its mock, with a table of the mock's values (size, type,
spacing, radius, colour, surface, from `spec.json`) against the built screen's measured values. Mac cards shoot
light and dark; iPhone cards shoot iPhone and iPad. Cutling has no Android app, so Android is n/a on every card.

### SF0 · Settle the five unknowns on real builds

Before any screen. Each is one probe with a saved output in `docs/research/smart-fill-ins/code/`.

- **Contexts:** Direct build with the sandbox off; App Store build sandboxed and signed; macOS 15 and 27; iPhone on
  iOS 17 and 27; keyboard with and without Full Access. Plan, role, country, data: n/a, probes read test windows only.
- **Neighbours:** n/a: nothing is written; test windows hold the research corpus, never a real conversation.
- **Done when:**
  1. A table says, for a sandboxed signed Cutling with Screen Recording granted, whether `SCScreenshotManager`
     returns another app's window (yes or no, with the error).
  2. A table says, for WhatsApp, Messages, Slack and Telegram on macOS 27, whether Accessibility returns the open
     conversation's title and its last incoming message (test accounts or a conversation with oneself).
  3. On an iPhone, the keyboard with Full Access reads `UIPasteboard.general.string` when a fill-in opens, and the
     result says whether iOS showed a paste notice.
  4. On an iPhone with Apple Intelligence, the action extension runs one `LanguageModelSession` request, and the
     result says whether it answered and how long it took.
  5. `NSDataDetector` and the order and amount rules run on the three corpus messages on iOS 17 and macOS 15, with
     the same results as the research's macOS 27 run or the differences listed.
- **Verify:** the five outputs exist and README's UNSURE marks are replaced by what was found.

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
  4. `fill(blanks, candidates)` fills a blank only when exactly one candidate of its kind exists and exactly one empty
     blank wants it; "Sari" and "Sari Wulandari" from one source count as one; two order numbers fill nothing.
  5. Recipient strings from the research's ten samples give the names its rule baseline gave [22].
  6. On an OS below 26 the same tests pass with the older detectors.
- **Verify:** a `Tests/FillInFinder/run.sh` beside `Tests/Placeholders/run.sh`.

### SF2 · A blank's kind, in the token and the editor

- **Mock:** picture 15 (`editor-blank-kind`).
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
     "Automatic" when no kind was inferred.
  2. The menu lists Automatic, the seven kinds each with its example, and Nothing; the current one is ticked.
  3. Choosing a kind writes `suggest="…"` into the token; choosing Automatic removes it; choosing Nothing writes
     `suggest="none"`.
  4. Labels "Name", "Order number", "Delivery date", "Amount" infer name, order, date, amount in English, and their
     SF10 words do in two other languages.
  5. The previous build's parser reads `{⁠argument name="Order number" suggest="order"}` as a blank labelled Order
     number.
- **Proof:** iPhone and iPad screenshots beside picture 15, and the values table.

### SF3 · Mac picker: the fill-in with suggestions

No permission: this card ships with the clock's dates and copied text only, and shows every state.

- **Mock:** pictures 01, 03, 05, 07 (`mac-1-mail`, `mac-3-date`, `mac-5-nothing-found`, `mac-7-dark`).
- **Contexts:** opened by the shortcut and from the menu bar icon (Copy in place of Paste); Paste Directly on and
  off; light, dark, Reduce Transparency, Increase Contrast; 76 languages and right-to-left (the source line and the
  rows mirror; a quoted sentence keeps its own direction); a cutling with 1, 2 and 6 blanks; a blank with 0, 1, 2 and
  12 suggestions (the list scrolls, the selected row stays in view); a suggestion of 200 characters (one line,
  cut with an ellipsis); a choice blank (unchanged); the feature off (no source line: pixel-equal to today);
  snapshot and promo modes (a new `-SNAPSHOT_SUGGEST` seed; no reading in a promo take).
- **Neighbours:** `FillInMemory.remember` still runs on finish and now also stores suggested values that were used
  (owner's point 5). Every route to finish (Return, ⌘Return, a click on the button, a click on a row) applies the
  same rule. Cancel leaves no trace: nothing is remembered. Two presses of Return in quick succession paste once.
- **Text field:** the picker's field, hardware keyboard only; nothing moves. iPhone and Android: n/a.
- **Done when:**
  1. A Date blank lists Today, Tomorrow and In a Week as suggestion rows, each showing the date it will type in the
     person's locale and its weekday, above the recent values.
  2. With every blank filled at open, the button reads Paste (or Copy), Return finishes, and the foot shows the Tab
     hint; with one blank empty, Return moves to it and the button reads Next.
  3. A filled value is in the field, selected; typing a character replaces it; Tab and Shift-Tab move through blanks.
  4. The source line is 26 pt high in every state and the list's top does not move between "From…", "Nothing to
     suggest from…" and "… is never read".
  5. A suggestion row is 44 pt with value and source; the selected row is green with the Return key cap; ↑ and ↓ move
     through suggestions and recent values as one list.
  6. With the feature off, the fill-in matches today's capture pixel for pixel.
  7. VoiceOver reads a suggestion row as value, then source; a filled blank is announced with its value.
- **Proof:** Mac shots light and dark beside the four pictures, and the values table (`spec.json` `tokens.sug`,
  `cap`, `sel`, `hint`).

### SF4 · Mac: read the window in front (Direct build)

Needs the owner's yes on point 2 and SF0's table.

- **Mock:** pictures 01, 02, 04, 14 (`mac-1-mail`, `mac-2-whatsapp`, `mac-4-first-time`, `settings`).
- **Contexts:** the Direct build only; in the App Store build the switch, the question and the bar are absent, not
  disabled. Accessibility already allowed, never asked, or denied. Front app: Mail compose, Mail viewer, Safari,
  Chrome (first read after `AXManualAccessibility` may take 3 s: the fill-in shows what it has and adds rows as they
  come), Notes, an Electron app, an app on the Never Read list, Cutling itself, no app (the desktop). A window of
  30,000 elements (stops at 3,000 elements or 300 ms). A password field focused. Two displays, a full-screen app, the
  picker opened twice in a row. The person turns the switch off while the picker is open (nothing more is read; rows
  already shown stay until it closes).
- **Neighbours:** the setting lives in the App Group like the picker's others. Not Now writes "asked" once and the
  question never returns; turning the switch on in Settings later needs no second question. What was read is held by
  the picker and released when it closes, on every way out (paste, copy, Cancel, Esc, a click outside, the shortcut
  again). Nothing is written to disk or to the log; a test greps the unified log of a run for the corpus's order
  number. `setNever` list: adding an app takes effect on the next open.
- **Text field:** none new. Android, iPhone: n/a.
- **Done when:**
  1. Before the person has answered, the first fill-in with a blank of a known kind shows the question in the list's
     place with the recent values under it; never at launch, never in a fill-in whose blanks are all Nothing or
     choices.
  2. Turn On with Accessibility allowed reads the remembered front window at once and the blanks fill without
     closing the fill-in.
  3. Turn On without Accessibility shows the bar "Suggestions need Accessibility access." with Grant…, and the
     suggestions appear within 2 seconds of the grant.
  4. In a Mail reply to the corpus message, Name is the To line's first name, with the full name as the second row,
     and Order number is the corpus's number; the source line reads "From Mail · <subject>".
  5. In Safari on the research's test page the Safari tab strip's other titles appear in no row.
  6. With a password field focused, or an app from Never Read in front, nothing is read and the line says so.
  7. The Settings section holds the rows of picture 14 with the sentences from `spec.json`.
- **Proof:** Mac shots beside the pictures; the values table (`tokens.offer`, `set`); the log grep.

### SF5 · Mac: read a window from its picture

Needs the owner's yes on point 6 and SF0's first result.

- **Mock:** pictures 02, 04 last tile, 06 (`mac-2-whatsapp`, `mac-4-first-time`, `mac-6-slow-model`).
- **Contexts:** both builds if SF0 says the sandbox allows it, else Direct only; macOS 15.0 and 15.1 (crop after
  capture), 15.2+ (`captureImage(in:)`), 26+ (`RecognizeDocumentsRequest`); Screen Recording never asked, denied,
  revoked later, re-asked by macOS; Vision not warmed yet (no suggestion and no wait: the quiet line; the warm-up runs
  after the switch is turned on); a window on another Space, minimised, or closed between the shortcut and the
  capture (nothing read); a window showing a video (text only).
- **Neighbours:** the image lives in memory and is released when recognition returns, on success, failure and
  cancel; a test fails if any file is written under the app's container during a read. Never Read applies before
  capture. The second question is shown once per app name and only when the first switch is on.
- **Done when:**
  1. With the second switch off and an app that returned no text, the source line reads "Nothing to suggest from
     <app>" and the question of picture 04 appears once.
  2. Allow… opens macOS's own prompt; after the grant the next open reads the window.
  3. On the research's test page the picture route returns the same order number and date as the text route.
  4. The capture is the one front window; a test with a second window on screen shows none of its text in any row.
  5. The picker opens no slower than without the feature (the capture starts at the shortcut and the fill-in never
     waits for it).
- **Proof:** Mac shots beside the pictures; timings printed for capture and recognition.

### SF6 · Names with Apple's on-device model

- **Mock:** picture 06 (`mac-6-slow-model`).
- **Contexts:** macOS and iOS 26+ with the model available; device not eligible, Apple Intelligence off, model not
  ready (each: no waiting row, rules only); a language `supportsLocale()` refuses; a guardrail error (no row); the
  first call of a session (15.8 s measured: the 8-second limit applies, and the session is prewarmed when the picker
  opens); below 26 (code absent behind `#available`). App, action extension and keyboard: the keyboard never calls
  the model.
- **Neighbours:** one request per message, newest first, cancelled when the picker closes or the blank is filled by
  the person. A late answer for a closed fill-in is dropped. Private Cloud Compute is never called; a test fails on
  any reference to `PrivateCloudComputeLanguageModel`.
- **Done when:**
  1. A Name blank with no structural name shows "Finding the name…" as the first row, not selectable, while a
     request runs.
  2. When the name arrives and the field is empty and untouched, it fills the field selected and the row appears
     selected; if the person typed or left the blank, only the row appears.
  3. After 8 seconds, or on any model error, the waiting row is removed and nothing else on screen moves.
  4. With the Settings switch off, no request is made.
  5. On the three corpus messages the addressed person is returned in English, Indonesian and Japanese, honorific
     dropped.
- **Proof:** a screen recording of the three states beside picture 06.

### SF7 · iPhone keyboard: dates, copied text, shared values

- **Mock:** pictures 08, 09, 11 last tile, 12 (`iphone-1-dates`, `iphone-2-copied-message`, `iphone-4-screenshot`,
  `iphone-5-first-time-nothing`).
- **Contexts:** iPhone portrait and landscape, iPad (regular size class: `KeyStyle`'s iPad values); with and without
  Full Access (without: dates and shared values only, no first-time key); Face ID iPhone and the iPhone Duo (its own
  globe row); light and dark; 76 languages (Today, Tomorrow, In a Week exist already; a long translation shortens with
  an ellipsis inside the key); a blank with 0 to 9 values (the grid holds six keys: suggestions first, Paste last);
  a choice blank (unchanged); a session resumed after the person typed on their own keyboard; the keyboard's memory
  limit; iOS 17.
- **Neighbours:** the keyboard's look is frozen: a shot of the same seeded fill-in with the feature off matches a
  shot from the build before this card pixel for pixel, on iPhone and iPad. The shared-values file is read, never
  written, by the keyboard; values older than 10 minutes are ignored even if the app has not yet deleted them. The
  first-time key writes one flag; it is shown again only if the setting is switched off and on in the app.
  `FillInMemory.remember` runs on Insert as today.
- **Text field:** none: the person's own keyboard is reached with Type with Your Keyboard, unchanged. Android: n/a.
- **Done when:**
  1. A Date blank shows Today, Tomorrow and In a Week as the first value keys with a calendar mark; tapping one fills
     the blank with the locale's medium date and ticks the key.
  2. With the setting on and "…order A-20517…" copied, an Order Number blank shows A-20517 first with a clipboard
     mark, ticked, and the bar shows it in the sentence; the return key is the Insert checkmark.
  3. With the setting never answered and text copied, a second green key "Suggest from Copied Text" sits under Type
     with Your Keyboard; tapping it shows the values and it is not shown again.
  4. Within 10 minutes of Fill a Cutling, a Name blank shows the shared name first with the share mark; after 10
     minutes it does not.
  5. With nothing found, the keys are today's: recent values and Paste.
  6. The mark is an SF Symbol at `KeyStyle.iconSize` in the keyboard's green, before the value; no key colour,
     height, radius or spacing differs from `KeyStyle`.
  7. VoiceOver reads a suggested key as its value, then "from copied text", "from what you shared", or the day name.
- **Proof:** iPhone and iPad shots beside the pictures; the frozen-look pair; the values table (`spec.json` `kb`).

### SF8 · Fill a Cutling in the share sheet

Needs the owner's yes on point 3.

- **Mock:** pictures 10, 11 (`iphone-3-share-text`, `iphone-4-screenshot`), 12 last tile.
- **Contexts:** iPhone and iPad (the Mac has no Fill a Cutling: the extension is embedded for iOS only, `platformFilter = ios`, and the Mac picker reads the window itself); shared plain text, a
  web page from Safari, one picture, 25 pictures (the first is read), a URL only (nothing to read: the nothing-found
  line); no cutling has a blank (the sheet says so and offers Add to Cutling); the free limit (filling is not
  limited: nothing is saved); 0, 1, 3 and 40 cutlings with blanks (ranked by blanks filled, then by pin, a scrolling
  list); a 20,000-character page (cut at 8,000); iOS 17 (older text recognition); the extension's memory limit with
  a 12-megapixel screenshot (downscaled before recognition).
- **Neighbours:** the kept values are one App Group file: written whole on each use, replaced by the next share,
  deleted by the app or the keyboard when older than 10 minutes, deleted when Suggest from What You Share is turned
  off. It holds values, kinds and a source word, never the text or the picture; a test reads the file after sharing
  the corpus and finds none of its sentences. Copy uses `CutlingPasteboard.copyFilled`, so counters advance and
  recent values are remembered as from the app. Cancel writes nothing.
- **Text field:** none in the sheet; a row with a blank left pushes today's `FillInForm`. iPhone: its focused field
  and that field's chip row both stay above the keyboard on the smallest iPhone, the form scrolling if it must.
  Android: n/a.
- **Done when:**
  1. The share sheet's action list shows Fill a Cutling in all 76 languages; the share icon still opens Add.
  2. Sharing the corpus's English message shows its name and order number as chips and lists Order shipped filled,
     with Copy.
  3. Copy puts the finished text on the clipboard, shows Copied, and closes the sheet.
  4. A cutling with one blank unfilled shows a chevron and opens the fill-in with the found values already in.
  5. Sharing a screenshot of the test chat finds the chat's name, the order number and the date.
  6. Nothing found shows "Nothing here fits a blank" and its sentence.
- **Proof:** iPhone and iPad shots beside the pictures; the values table (`spec.json` `ios`).

### SF9 · The app's fill-in sheet and Settings page (iPhone, iPad)

- **Mock:** pictures 13, 14 right (`iphone-6-app-form`, `settings`).
- **Contexts:** iPhone, iPad, the Mac's app window does not use this sheet; light and dark; Dynamic Type to the
  largest size (chips wrap to a second line rather than shrink); right-to-left; a blank with 12 chips (the row
  scrolls sideways, suggestions first); the settings page reached from Settings and from the keyboard guide.
- **Neighbours:** the three iPhone switches are App Group keys the keyboard reads on its next appearance; turning
  Suggest from What You Share off deletes the kept values at once.
- **Text field:** today's fields. iPhone: the focused field and its chip row stay above the keyboard; tapping a chip
  fills the field and moves focus to the next blank, as a recent chip does today. Android: n/a.
- **Done when:**
  1. A Date blank's chip row starts with Today, Tomorrow, In a Week with a calendar mark; tapping one fills the field
     and the preview.
  2. Values shared in the last 10 minutes are the first chips of a blank of their kind, with the share mark.
  3. The Settings page holds the four rows and sentences of picture 14 and each switch does what its sentence says.
- **Proof:** iPhone and iPad shots beside the pictures; the values table.

### SF10 · The words, in 76 languages

- **Contexts:** every language the app ships, composed in each, never translated from English (`blind-translation`);
  right-to-left; the longest translation of each string fits its place (the Mac's question card, the keyboard's
  second key, the Suggest row).
- **Neighbours:** n/a: strings only. The unused-key check and `mocks/check.mjs` agree on the 53 new keys.
- **Done when:**
  1. Each of the 53 new strings exists in all 76 `Localizable.strings` of the target that draws it, and Fill a
     Cutling in the action extension's 76 `InfoPlist.strings`.
  2. For each language a list of label words per kind (name, order, date…) exists, written by a native-level pass,
     and SF2's inference test passes in three languages chosen by the tester.
  3. The consent sentences were read back from each language into English by a second pass and say: read on this
     device, nothing kept or sent, password fields never read.
- **Verify:** `docs/fill-ins-strings-check.md`'s method, rerun for these keys.
