# Smart fill-ins: suggesting the right value from what the person is doing (card ASG273)

Read and run 2026-11-29 on macOS 27.2.1 with the Xcode 27.2 SDKs. Evidence is in `notes.md` (row numbers in brackets below, each with a saved file). **GUESS** means my opinion, **UNSURE** means no source confirms it, **observed** means I ran it on this Mac. Nothing was run on an iPhone. No app source was changed and nothing was committed.

## 1. The answer in six lines

1. **The recipient's name can be read on the Mac, from Mail, and only in a build that is not sandboxed.** Apple DTS says plainly "We do not support the Accessibility APIs in sandboxed apps" [2]; Apple's sandbox page lists accessibility APIs as incompatible [1]. Both Cutling Mac targets, the App Store build and `Cutling (Direct)`, set `ENABLE_APP_SANDBOX = YES` (`code/cutling-code-refs.txt`, pbxproj lines 948, 1017, 1086, 1154). Reading the front app means taking the sandbox off the Direct build, and the App Store build stays without it.
2. **Mail's To field is readable today** (observed [9]): identifier `Mail.toField`, the token's value is the address. Messages, Slack and WhatsApp I could not observe (WhatsApp had no window, Messages and Slack were not running): UNSURE, GUESS that the window title carries the chat name.
3. **The iPhone keyboard cannot see the recipient, the host app, or any other field.** The proxy gives text before and after the cursor, the selected text, the input mode and field traits, nothing else [28]. The only live context it has is what is already in the field and what is selected.
4. **Dates, selection, my own details and calendar are buildable on both platforms with public APIs**, mostly without Accessibility; places are buildable but cost a permission and a network call.
5. **Apple Intelligence adds little to the recipient name** (observed [22]): a rule-based reader (instant) matched the tuned on-device model on 8 of 10 test strings, the model takes 1 to 3 seconds, and it helped only on a phone number and a list. Its real use is optional polish on ambiguous strings, behind an availability check, with rules as the fallback on every OS before 26.
6. **No competitor reads the recipient.** TextExpander, Raycast, Alfred and Espanso take the name from the clipboard or a form the person fills [41 to 50]. Dictation tools (Wispr Flow, Superwhisper) do read the front app with Accessibility to spell names, and their consent wording is the template [51, 52].

## 2. What each suggestion needs, per platform

"Build" says whether it can ship with public APIs and Apple's rules as I read them. OS columns are the first OS that has the API; Cutling's targets are iOS 17.0 and macOS 15.0 (`code/cutling-code-refs.txt`, pbxproj), so anything above needs `#available` and a fallback.

| Suggestion | Mac picker | iPhone keyboard | iPhone app |
|---|---|---|---|
| **Recipient name** (To field, chat in front) | **Direct build only, unsandboxed.** AX walk of the front window: Mail by `Mail.toField` / `Mail.ccField` [9, 10]. Others UNSURE. App Store build: not supported [2]; fallback is a typed blank with recent names, or Contacts "Saved person" | **No.** No API [28]. Fallback exists today: the word typed before the cursor fills the first blank (`FillInPanel.swift:77`, `KeyboardViewController.swift:656`) | **No**, the app cannot see other apps. A shortcut can hand Cutling a name: Shortcuts passes an `IntentPerson` (iOS 16 / macOS 13, has `isMe`) to a Cutling intent [24, 25] |
| **Today's and nearby dates** | **Yes**, no permission: today, tomorrow, next weekday, in a week as chips from `Calendar`; plus dates found in selected text or the clipboard with `NSDataDetector` (iOS 4 / macOS 10.7; Swift `DataDetector` is 26) [23] | **Yes**, no permission, no Full Access: same chips; dates found in `documentContextBeforeInput` and `selectedText` [28] | **Yes**, same chips in `FillInForm` |
| **Selected text** | **Direct build:** AX `kAXSelectedTextAttribute` (observed on TextEdit [8]). **Both builds:** a Services-menu entry (GUESS works sandboxed [39]) or a simulated copy through `CGEvent`, which DTS calls sandbox-compatible [3] but which has drawn a 2.4.5 rejection for another developer [3] | **Yes**, `selectedText` (iOS 11), no Full Access [28]. UNSURE how many host apps fill it | Only through the Share or Action extension (`CutlingShare`, `CutlingAction` exist), GUESS |
| **My details and contacts** | **Yes in both builds:** `unifiedMeContactWithKeysToFetch` (macOS only) [32] plus `com.apple.security.personal-information.addressbook` [35] and a usage string; contacts matched by email with `predicateForContactsMatchingEmailAddress` | **Snapshot only.** iOS has no Me-card API [32]. Person picks their own card once in the app (`CNContactPickerViewController`, no permission prompt; guideline 5.1.1(iii) prefers it [6]); the app writes "My details" to the App Group; the keyboard reads it, no Full Access needed [29]. `textContentType` (name, email, telephone [28]) says which one to offer | **Yes**, the picker above; iOS 18 limited access and `ContactAccessButton` for more people [33, 34] |
| **Calendar** (next event, free slots) | **Yes in both builds:** EventKit full access, macOS 14+, entitlement `...personal-information.calendars` [36, 32], live read | **Snapshot only**, stale within hours. Reading the store inside the keyboard is UNSURE (earlier research) | **Yes**, EventKit iOS 17+, app refreshes the App Group snapshot |
| **Places** (city, weather) | **Yes, both builds:** CoreLocation macOS 10.15, entitlement `...personal-information.location` [37]; city via `MKReverseGeocodingRequest` (26) or `CLGeocoder` (deprecated in 26); weather needs WeatherKit entitlement and attribution (earlier research) | **Snapshot only**; live location in the keyboard needs Full Access and is UNSURE [29] | **Yes**, same APIs, snapshot to the App Group |

## 3. Reading the front app on the Mac (what I ran and found)

- **Probe:** `code/ax-probe.swift` prints roles, subroles, identifiers and attribute names, and lengths of strings, never their text (text only for windows I made). Raw output in `code/`.
- **TextEdit** [8]: focused element `AXTextArea`; `AXValue` returns the whole text, `AXSelectedText` the selection, `AXStringForRange` a range; window `AXTitle` and `AXDocument` present. Setting `AXSelectedTextRange` then reading gave the selected word.
- **Mail compose** [9]: the To field is `Mail.toField` (cc, bcc, subject likewise [10, 11]); each recipient is a child token whose value is the address. The open-source reader looks for `AXStaticText` children and falls back to the field value [10]; on 27.2.1 the token is `AXTextAttachment`, so a reader must accept both and be tested per macOS version. The focused element reported by the app was in the other window, so find the compose window by identifier, as the reader does, and skip `Mail.messageViewer.window`.
- **Name given for a known contact** is UNSURE: my test address was not in Contacts, so I do not know whether the token then shows a display name.
- **Electron apps** (Slack, many chat apps): the tree appears only after the reader sets `AXManualAccessibility` on the app [14]. Not tried.
- **Secure fields** have subrole `AXSecureTextField` [7]; skip them. Wispr Flow also skips banking apps and URL bars [51].
- **Bound the read:** `ghostwriter` reads 3,300 characters before and 1,000 after the caret and caps selections at 20,000 [12]; GUESS those are fine limits.
- **Permission:** Cutling already asks for Accessibility for direct paste (`PasteService.swift:28-37`, only when the person switches on "Paste directly", `PickerPanel.swift:105`). Reading would reuse the same grant. DTS notes that `CGEvent.post` (paste) is the PostEvent privilege and reading UI state is the Accessibility privilege, which share one row in System Settings [3]: a person who allowed paste may not have allowed reading in the sense Apple means, so ask in words.
- **What the current sandboxed build does:** `AXIsProcessTrusted()` is used as the paste gate. DTS reports it can say true while reads fail with `.cannotComplete` in a sandbox [2]. I could not reproduce a sandboxed read: a bare ad hoc sandboxed binary aborted at launch (exit 133) and a signed app with a TCC grant was out of reach; so the sandbox result rests on Apple's statements [1, 2, 3], not on my test.

## 4. Turning what was read into a name

Strings an Accessibility read returns: `Sari Wulandari <sari@example.com>`, `sari.wulandari@example.com`, a chat title such as `Bu Sari (Kantor)`, a phone number, a group.

1. **Rules first (any OS, 0 ms):** drop the part in angle brackets, split the email's local part on `. _ -`, strip digits, drop honorifics (Dr., Bu, Pak ...), take the first word, capitalise. On my ten samples [22] it was right on 7 and matched the tuned model on 8; it failed on a phone number, a list (kept only the first name) and the team name.
2. **Contacts next (needs the Contacts permission):** match the address with `predicateForContactsMatchingEmailAddress` and use the given name or nickname, which is better than any guess from the address [32].
3. **Model last, optional:** on macOS and iOS 26+ with `SystemLanguageModel.default.availability == .available` and `supportsLocale()` [15, 17], a `@Generable` struct with a call-name and a group flag. With three examples in the instructions it got 9 of 10 right in 0.9 to 3.1 s [22]: right on `+62 812-3456-7890` (empty) and `Anna, Tom, Lee` (a group), wrong on `Tim Pemasaran – Marketing Team` (returned `Tim`). With a bare instruction it returned the whole string unchanged in 8 of 10. First call after launch is slow (earlier measurement: 15.8 s, `smarter-typing.md`). Indonesian is not on Apple's supported list for the model (earlier research), though it answered in my test. Treat the model as an upgrade for oddities, never the primary path.
4. **Never type it silently.** Show the name as a chip on the blank, one tap to take (same pattern as `FillInMemory.choices` in `FillInForm.swift:118-140`); a wrong guess then costs a tap.
5. **Private Cloud Compute model (27):** exists with quota and network errors [15]; sends the text off the device. Not recommended for names; GUESS it would also trigger the "third-party AI" disclosure in 5.1.2(i) [6] if it were not Apple's own.

## 5. Dates

- **Chips from the clock:** today, tomorrow, next Monday to Sunday, in a week, end of month; formatted by the existing date engine and locale. No permission, every platform and OS. GUESS this is the single most used suggestion.
- **Dates in the text the person is looking at** (selection, clipboard, text before the cursor): `NSDataDetector` [23]. Observed: handles English well, Indonesian partly (`Besok jam 3 sore` came back as 03:00, wrong; `Jumat depan` produced two matches), misses `in 2 weeks`, German weekday, found Japanese but slowly (155 ms). Its result is the system language's reading, so it must be shown as a chip with the parsed date written out for the person to confirm.
- **Foundation Models for dates** was not tested in this run; the earlier note [smarter-typing.md] says it filled Name and Date in three languages in about 2.5 s. GUESS it is only worth it for phrases the detector misses.

## 6. Apple Intelligence, App Intents, Writing Tools: what each can and cannot do here

| Piece | What it can do for fill-ins | What it cannot | OS and fallback |
|---|---|---|---|
| **Foundation Models** [15 to 21] | Tidy an ambiguous string into a name or date, guided output with `@Generable` | Read other apps (it only sees the prompt you give it); run quickly on first call; cover every language; guaranteed in the keyboard process (UNSURE, device test needed, earlier research) | iOS/macOS 26+, Apple Intelligence device and region, `availability` and `supportsLocale()`; rules everywhere else |
| **App Intents and Siri** [24, 25] | Cutling intent takes an `IntentPerson` or text parameter, so a shortcut or Siri hands over a name or "me"; `appEntityIdentifier` makes Cutling's own screen addressable | Read what is on another app's screen (the on-screen entity API annotates the app's own content) | iOS 16 / macOS 13 for `IntentPerson`; iOS 18.2 for onscreen entities |
| **Shortcuts "Use Model"** [26] | A person's own shortcut can run Apple's model and pass the answer to a Cutling intent, with no FoundationModels import in Cutling | Run without the person building the shortcut | iOS 26+ for the action; same intent works with any other source on older OS |
| **Writing Tools** [27] | Nothing for values: it rewrites text inside the app that owns the view | Be called from a keyboard or read from another app | n/a |

## 7. Privacy and App Review

| Risk | Where | What I found |
|---|---|---|
| Reading other apps with Accessibility in a Mac App Store build | Mac, App Store | Sandbox-incompatible per Apple [1, 2]; 2.4.5(i) requires sandbox [6]. A reader's claim that two Mac App Store apps use it is unsupported [4]. Do not ship the reader in the `Cutling` target. |
| Paste by simulated key in the sandbox | Mac, both builds | Sandbox-compatible per DTS, yet one developer was rejected twice under 2.4.5 in Mar 2026 [3]. Cutling's own history with this: UNSURE (not in my sources). |
| Logging user activity | Mac | 2.5.14 asks for explicit consent and a visible indication when recording user inputs [6]. Reading one field on demand, discarding it, and saying so beside the switch is GUESS acceptable; Wispr Flow clears captured text at the end of each dictation [51]. |
| Contacts and Calendar | both | New usage strings and entitlements are needed: `Cutling/Info.plist` has none and `Cutling.entitlements` has no personal-information keys (`code/cutling-code-refs.txt`). 5.1.1(iii) prefers the picker over full access; 5.1.2(iv) bans building a contact database [6]. A "Saved people" list of a few picked contacts stays inside that. App Privacy labels change. |
| Keyboard | iPhone | 4.4.1: must work without Full Access, must not launch other apps, collect activity only to improve the keyboard [6]. Everything above for the keyboard uses the proxy or an App Group file written by the app, so it works without Full Access; contacts, calendar and places in the keyboard must be snapshots [29]. |
| Sending text to a model | both | On-device model: no transfer. PCC: leaves the device (see section 4 item 5). |

## 8. How competitors handle dynamic fields (primary pages saved)

| Product | Dynamic values | Context from the front app | iPhone |
|---|---|---|---|
| TextExpander [43 to 46] | clipboard, date/time, cursor, nested snippets, fill-in fields | none; customer name comes from the clipboard | not checked beyond the pages saved |
| Raycast [41, 42] | clipboard (with history offset), date/time/day with offsets, uuid, argument, calculator, `{selection}` for AI Commands only, `{browser-tab}` with the extension | selected text and the browser tab, not in plain snippets | dynamic placeholders are listed "Mac, Windows" only |
| Alfred [47] | query, variables, date/time, clipboard, random, snippets, cursor | none | no iPhone app |
| Espanso (open source, GPL-3.0, 14,854 stars, pushed today) [48 to 50] | date, clipboard, echo, random, shell, script, choice, form | whatever the person's script reads | no iPhone app |
| Typinator | fill-in fields and clipboard marker per a search result; official pages blocked by a Cloudflare check: gated, UNSURE [54] | not found | no iPhone app (GUESS) |
| Wispr Flow, Superwhisper (dictation) [51, 52] | read the front app with Accessibility: field text, conversation, participants, selection; full name and date | yes, with an off switch and a list of exclusions | Wispr: iOS limited to the focused field [51] |

Reading from the front app to fill a snippet's blank is therefore open ground among text expanders; the nearest precedent is the dictation tools.

## 9. Code read

All in `code/cutling-code-refs.txt`. What matters:

- `Placeholders.Field` is only `label` and `options` (`Placeholders.swift:21-26`): there is no field type, so a suggestion has to be attached by a new marker (for example a kind written in the blank, GUESS) or by matching the label ("Name", "To", "Date"), which is fragile in 80 languages.
- `FillInMemory.choices(for:)` (`FillIn.swift:109`) already feeds the chip row in `FillInForm.swift:118-140`; suggestions are a second source in front of it. The keyboard panel has the same shape (`FillInPanel.swift`).
- `FillInKinds.swift:91-118` already lists "My Name", "My Email", "Saved Person", "City", "Next Event", "Selected Text" and "Value from a Shortcut" as `soon`; this research says which of those can come true and where.
- Mac fill flow: `MacPickerView.swift:645` opens `FillInForm`, `:662` fills and copies; `PickerPanel.swift:148` records the front app's bundle id before the panel takes focus, the right moment to read the window too (read it before activation, or the front window becomes Cutling's).
- Keyboard already reads `documentContextBeforeInput` and `textContentType` (`KeyboardViewController.swift:380, 656`), so date and name chips from the text before the cursor add no new surface.

## 10. Recommended first slice (the decision is the coordinator's)

**Slice 1, every platform, no new permission, no sandbox change:** suggestion chips on blanks.
- Date chips from the clock, plus dates found by `NSDataDetector` in the selection (keyboard `selectedText`; on the Mac the clipboard or a Services entry), written out in the person's format.
- Name chips from the selection and from the words before the cursor on the iPhone (extends `wordTypedFirst`), and from the clipboard on the Mac when it looks like a name or email, using the rules in section 4.
- Done when: a blank labelled for a name or date shows one tap chips on Mac picker, iPhone keyboard and iPhone form; with Apple Intelligence off and on iOS 17 it behaves the same. This delivers "today's and nearby dates" and "the selected text" and is where the shared engine (rules, no model) gets written once.

**Slice 2, Mac only, Direct build only, behind a switch off by default:** read Mail's To field (`Mail.toField`, my observation [9]) and show the name as a chip, with a settings line saying what is read and that nothing is stored. Needs the owner's decision first: turning the sandbox off for `Cutling (Direct)` (the App Store build stays as it is and shows no chip), because that changes the security story of the downloadable app. Before building, run `code/ax-probe.swift` on Messages, Slack and WhatsApp with a window open to learn which of them expose a name at all; I could not.

**After that, in order of cost:** "My details" and "Saved person" from the contacts picker into the App Group (iPhone and Mac), then Mac calendar and city, then iPhone calendar snapshot, then the Foundation Models polish and the `IntentPerson` intent.

## 11. Not confirmed

- Messages, Slack, WhatsApp AX structure on Mac (UNSURE); name shown for a saved contact in Mail's token (UNSURE).
- A sandboxed Cutling reading another app after the person grants Accessibility: Apple says unsupported [1, 2]; I did not reproduce it.
- Services-menu entry from a sandboxed app (GUESS yes).
- Anything in the iPhone keyboard process: `selectedText` fill rate across host apps, Contacts or EventKit calls, Foundation Models from the extension (earlier research marks the last UNSURE too). Needs a device.
- Whether App Review accepts the existing simulated paste in the App Store Mac build (UNSURE; one rejection in the forums [3]). A Direct reader is outside App Review because that build is notarised, not reviewed (GUESS).
- Typinator's context variables (gated).

## 12. Cleanup note

To run the Mail probe I opened one Mail compose window with a test address through `mailto:`, then closed it with "Don't Save"; Mail was not running before and is still open. TextEdit was opened on a test file in the scratchpad and quit. Test file and built probes are in the session scratchpad, not in the repo.
