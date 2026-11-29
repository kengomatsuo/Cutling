# Smart fill-ins: what is built (ASG273)

Built in `~/Builds/cutling-fillins` on macOS 27.2.1 (this Mac). Captures are in `~/Downloads/Claude/cutling-smart-fill-ins/built/`
beside the v3 and first-version pictures. The Mac panel is captured with `scripts/mac-picker-shot.sh` (its own throwaway store, the
owner's data untouched), so the glass sits on a grey desktop; compare layout, type and colour, not the backdrop.
Every probe read only windows made for the run (a TextEdit file, a local web page in Safari, a Mail compose window from a `mailto:`
with a made-up address, closed without saving).

Legend: **done** = built and checked here; **partly** = what is said; **not done** = nothing built, reason given.

## Cards

| Card | State | What is true |
|---|---|---|
| SF0 settle the unknowns | **partly** | `docs/research/smart-fill-ins/code/sf0-output.md`: item 1 yes (sandboxed signed process captured another app's window, 128 ms), Vision's first run 238 s on a loaded Mac, finder on NSDataDetector equals the newer detector on the corpus. Items 2, 3, 4, 6 to 12 not run: they need accounts, a device, the prompts or the Developer ID build |
| SF1 the finder | **done** | `Cutling/FillInFinder.swift`, `FillInSuggestions.swift`; `bash Tests/FillInFinder/run.sh`: 84 checks on the newer detector and on `NSDataDetector`; one message 2 to 13 ms, 8,000 characters 38 to 187 ms. Gaps pinned: Indonesian address stops at "RT", Japanese landline missed. Names from the model are SF6 |
| SF2 a blank's kind | **done** (Mac and iOS compile; editor not shot) | token `{⁠argument name="Order number" suggest="order"}`, the previous parser reads it as a plain blank (compiled from `git show HEAD:Cutling/Placeholders.swift` and run); `Tests/Placeholders`. Label words exist for English, Indonesian and Japanese only; the rest are SF10 |
| SF3 Mac picker with suggestions and its line | **done** for the clock's dates and copied text, the line, rows, hint, Return rule, rule 9, transient paste; **not done**: VoiceOver check by ear, 76-language fit, right-to-left, 12-row and 200-character cases, pixel-equal check of "feature off" |
| SF4 direct download reads the window | **partly** | reader `Cutling/Mac/FrontWindowReader.swift` (Mail compose To/Subject/body, Safari, TextEdit; 3,000 elements, 300 ms, 8,000 characters, password fields skipped, Never Read bundle IDs, `AXManualAccessibility` only when a fill-in opens on Chromium or Electron), the question card, the "macOS will ask" card, the saved fill-in (10 minutes), the Settings switch and the Paste Directly footer. The App Store build (`Cutling` scheme, Debug, own DerivedData) holds 0 symbols matching FrontWindowReader, SavedFillIn, FillInCard or LegacyPrefsMigration; the direct build holds 343. **Not done**: the UI test that clicks through macOS's own dialog, the log grep, the Chrome 3 s first-read line, WhatsApp, Slack, Telegram, Messages (SF0 item 2), the Never Read list's Settings editor, the stale-grant help |
| SF5 pictures | **partly** | `Cutling/Mac/WindowPictureReader.swift` (the only ScreenCaptureKit calls; `bash Tests/NoEarlyCapture/run.sh` fails on any other), both questions, the "macOS will ask" card, saved fill-in, Reopen, Settings switches, line states, rows from a picture never filled. Run in the sandboxed App Store build on a TextEdit test window with the shell's inherited grant: the line read "Getting ready to read pictures" at 90 s and no rows within 300 s (Vision's first run, SF0). **Not done**: the real prompt and a signed build (granting Screen Recording is a privacy setting the owner has to click), crop to the content pane, `RecognizeDocumentsRequest`, a rows capture |
| SF6 names with Apple's model | **done** on this Mac | `Cutling/FillInNameModel.swift`, the "Finding the name…" row, late rows only, 8 s limit, Settings switch shown where the model is. `bash Tests/FillInNameModel/run.sh`: Sari, Andi and 田中健二 from the three corpus messages (3 to 5 s each once warm; the model keeps "Bu" and "Pak" and answers an address for a name now and then, so the answer is cleaned by rule). Not shot |
| SF7 iPhone keyboard | **partly** | dates with the calendar mark; Look in Copied Text (shown after `hasStrings` and `detectPatterns(.number)`, text read only on the tap, found values first with a clipboard mark, nothing found turns the key off for that fill-in); shared values with the share mark; none remembered. Compiles for the simulator; **not run** on the iOS 27 simulator, no shots. `detectPatterns` is asked only for `.number`: the SDK's other pattern names are refined for Swift and did not compile as `.phoneNumber` |
| SF8 Fill a Cutling | **partly** | `CutlingAction/FillACutlingView.swift` (chips, filled rows with Copy or a chevron to the fill-in, the 10-minute switch, nothing-fits state, on-device text recognition of a screenshot, local-only copy) and `Cutling/FillInShared.swift` (`bash Tests/FillInShared/run.sh`). Compiles; **not run**, no shots. **Not done**: the action's name "Fill a Cutling" in the 76 `InfoPlist.strings` (left as "Add to Cutling" rather than renaming one language), the two privacy manifests, the memory check with a 12-megapixel screenshot |
| SF9 iPhone app sheet and Settings | **partly** | the app's fill-in sheet lists the clock's dates and shared values as chips first with marks, not remembered. **Not done**: the iPhone Settings page, the guide's Full Access clause |
| SF10 76 languages | **not done** | waits for SF12 (it needs five people or subagents; this session has no way to start them); `check_localizations.py` lists 3,979 missing key occurrences for the new keys; English keys are in `Cutling/en.lproj/Localizable.strings`, other languages fall back to English |
| SF11 direct download unsandboxed | **partly** | `ENABLE_APP_SANDBOX = NO`, `CutlingDirect/CutlingDirect.entitlements`, `DIRECT_BUILD`, one-time settings migration with `Tests/LegacyPrefs`; the App Store target's settings are untouched. **Not done**: the Sparkle update from the last sandboxed build, the App Group prompt check on macOS 15, whether the Accessibility grant survives (SF0 item 9) |
| SF12 read the words back | **not done** | needs five people |

## The done-sentence, on this Mac

- The direct build filled a reply's **name and order number from a test Mail compose window** and named the source:
  `built/sf4-mail-read-light.png` ("From Mail · Re: Where is my order?", Name Sari with Sari Wulandari under it, order A-20481).
  The reader on the corpus and on a test Safari page: `bash Tests/FrontWindowReader/run.sh com.apple.mail` (223 ms read, 17 ms find),
  `com.apple.Safari` (75 ms, 7 ms), `com.apple.TextEdit` (90 ms, 38 ms).
- Not done: a WhatsApp window, the macOS prompts and the relaunch with the fill-in kept (the save and restore code exists; the
  walk through the real prompt was not run), the App Store build's behaviour per SF0 (SF5 not built), the iOS 27 simulator checks.

## Measured against the mock (SF3, SF4)

Mock values from `docs/plans/smart-fill-ins/mocks/spec.json`; built values from the accessibility frames of the running panel
(`~/Builds/sf0/ax-frames.swift`, points).

| Element | Mock | Built |
|---|---|---|
| Suggestion row height | `sug.h` 44 | 44 |
| Row inset from the panel edge | list inset 8 + `sug.padX` 8 | 8 (row frame x 543, panel x 535) |
| Line box | `cap.h` 26, `cap.top` 4 | box 288 to 314 (text frame 294, h 14), the list starts at 314: 4 + 26 |
| Line text size | `cap.font` 11.5 | 11.5 (code, `Style.Cap`) |
| Question card width | panel 400 minus 2 x pad 10 | 380 |
| Card top gap | `offer.top` 8 | 8 (card 292, text card ends 284) |
| Card buttons | `offer.button` 28 | 28 high; Turn On 76.5 wide = label + 2 x 14 |
| Card pad, radius, icon, type | 14, 14, 30 / 15 / 9, 14 / 13 / 18 / 11.5 | the same, from `Style.Offer` |
| Return key cap, Tab key cap | `Trailing.keycap` 18 | 18 |

Differences found and left: the card's "Not Now" reads "Not now" because the app already ships that string with a lowercase n
(the picture and the spec want "Not Now"); the line for copied text reads "From Copied text" (spec has `srcCopied` "Copied text"
and no line wording for it); the mock's Mail glyph is Mail's icon, the build draws an SF Symbol envelope. The body text weight of
the card was not compared pixel by pixel.

## Captures

`built/`: `sf3-mail-light|dark`, `sf3-date-light|dark` (date step), `sf3-line-<off|access|recording|reopen|warming|reading|nothing|picture>-light`,
`sf3-line-access-dark`, `sf4-mail-read-light` (the real reader), `sf4-card-<offer|ax>-<light|dark>`. The tablet size and iPhone
captures do not exist: no iOS screen was shot.

## Words changed after the five-persona read-back (strings version 4)

`user-tests/sf12/*.md` (five personas) found that nobody understood "fill-in", "blanks", "Accessibility access", "control this computer" or
"the app in front"; that nobody could see where to turn it off; that "From a picture of" and "Getting ready to read pictures" confused everyone;
that "Fill blanks" and "Suggestions" read as two switches; and that the administrator could not check "not saved or sent".
Changed in `mocks/spec.json`, `Cutling/en.lproj/Localizable.strings` and the Swift: plain words (a reply with blanks to fill, the window you were
typing in, screenshot), the clause "You can turn this off in Settings." on each question (the copy check no longer bans "You can"; body limit
now 52 words), macOS's "control this computer" explained on its card, one name (Fill from Other Windows, Fill from a Screenshot of the Window,
Fill from Copied Text), the lines "Filling from other windows is off", "Needs permission to read windows", "Needs permission to see the window",
"Read from a screenshot of WhatsApp", "Setting up screenshot reading, about 2 minutes". A managed preference `BlockFillFromOtherWindows` keeps both
switches off and disabled, and `docs/help/fill-from-other-windows.md` says how to check what is read. Recaptured: `built/v4-*.png` (offer, macOS card,
Mail read, five line states, the App Store question and recording card, the warming line). The words are not yet in the other 75 languages.

## Round 2 of the read-back (strings version 5)

`user-tests/sf12-v4/*.md`: after Turn On nobody could find the switch; the screenshot path never said password fields are skipped; "the window you
were typing in" and "one screenshot" read as two things; the setup line did not say where the 2 minutes go; the Never Read list was named and never shown.
Changed: the source line (From Mail, Read from a screenshot of, Nothing found in, off) carries a **Settings…** link, and the picker's More menu has
Fill from Other Windows… (Fill from a Screenshot of the Window… in the App Store build); each question's foot has a **Never Read…** link to the list and
says what is skipped (direct, text: password fields; direct, screenshot: a window with a password field in focus, which the code now checks through
Accessibility before capturing, plus the list; App Store: password managers and the list, because that build cannot see a field); the offer says Cutling
"reads the words in the window you were typing in" and the screenshot card says it uses one screenshot of that window instead; the macOS card and the line say
Apple's on-device text reader is getting ready, with nothing downloaded from Cutling (also in `docs/help`). Recaptured `built/v5-*.png`. The selected row in
`v5-mail-light.png` shows darker than in earlier shots because the merged picker restyle changed the accent on the glass; not touched here.

## Round 3 (strings version 6) and SF10 so far

Changed: "Cutling Settings" named wherever a card or the line points there (link: Cutling Settings…); the screenshot option is a dependent switch under the one
Fill from Other Windows switch (disabled while it is off); the macOS cards name Privacy & Security › Accessibility and › Screen & System Audio Recording; the
screenshot password rule is as true as the code (direct: no screenshot while Accessibility sees a password field with the cursor; App Store: Cutling cannot see
password fields in a screenshot, so it names the Never Read list); an administrator can force `NeverReadBundleIDs` (locked rows in Settings). Recaptured `built/v6-*.png`.

SF10: `scripts/apply-sf10.py` adds the 57 new keys (and the keyboard's 2) to each language folder from the data modules; written from meaning, not blind-checked, in
German, French, Spanish, Italian, Portuguese, Dutch, Swedish, Danish, Norwegian, Finnish, Japanese, Simplified and Traditional Chinese, Korean, Russian and Turkish
(24 of the 76 folders: the regional ones take their base language's text; the five English folders use the English keys). **Not done: 36 languages** (ar, bg, bn, ca, cs, el,
et, fa, fil, gu, he, hi, hr, hu, id, kn, lt, lv, ml, mr, ms, or, pa, pl, ro, sk, sl, sr, sw, ta, te, th, uk, ur, vi and their regional folders), which show these keys in English
until written; the blind read-back, the length-fit check at 380 pt and right-to-left have not been run for any language; the action extension's own strings and its
`InfoPlist.strings` name are untouched.


## Round 4 (ASG273 finish): what is checked and what is open

**Checked, with proof**
- [x] **SF8 name and strings:** `scripts/apply-action-strings.py` wrote `CutlingAction/*/InfoPlist.strings` (each language's own "Fill a Cutling": 71 of 77 folders differ from English because
  every language now has it) and `CutlingAction/*/Localizable.strings` (85 keys the extension uses). On the iOS 27.2 simulator the share sheet listed **Fill a Cutling** and opened the sheet
  (`built/ios27-iphone/smart_light-share-text-1-fill.png`, test `testFillACutlingFromText` passed).
- [x] **Privacy manifests** for `CutlingAction` and `CutlingShare` (UserDefaults CA92.1, the only required-reason API those targets use: grep of file times, disk space and uptime found none).
- [x] **SF9 iPhone page:** `Cutling/FillInSuggestionsSettings.swift` (Suggest Dates on, Look in Copied Text Automatically off, Offer Shared Values off, Find Names where the model exists), reached from the Keyboard page;
  `testSettingsPage` passed on iOS 27.2 (`built/ios27-iphone/smart_light-set-2-page.png`; fresh values 1, 0, 0). The Full Access clause is in the About Full Access sheet (English only until translated).
- [x] **Chrome first read:** "Reading Chrome…" while the tree builds, re-read every 0.5 s up to 6 times (`readFront`); on a test page it was not timed against a real 3 s first read.
- [x] **Real read paths** (App Store build with Screen Recording granted; direct build with Accessibility): store build listed `INV-2026-0042` and the tracking number from a screenshot of a TextEdit test file and filled nothing
  (`built/sf5-store-picture-real-order-dark.png`); direct build filled the order number and listed Sari and Budi Santoso, "From TextEdit" (`built/sf4-direct-text-real-dark.png`). The macOS prompt was raised by launching the build through LaunchServices (`open -n -a`);
  launched as a child of a shell it raised none.
- [x] **Chat header as a person:** `FillInFinder.chatName` (14 checks in `Tests/FillInFinder`), a header text from the top sixth of the window or page, never a web page's title, rank 2 so it is listed and never fills.
  Probe (`bash Tests/FrontWindowReader/run.sh <bundle id> --summary`, booleans only): Mail compose yes (To line, order x1); WhatsApp yes (title and header, value not checked against the screen, no kinds: the open chat had no values); TextEdit no recipient
  (address, amount, date x2, email, order x2, phone found); Chrome: its one window was not Instagram or TikTok, so **not proven there**. Not running, so not probed: Discord, Messages, Notes, Telegram, Slack. Instagram and TikTok need the owner to open a thread.
  The probe set `AXManualAccessibility` on Chrome, which stays on until Chrome quits.
- [x] **Languages, from runs** (`Tests/FillInLanguages/last-run.txt`): of 76 folders, dates are read in 51 (with the process's locale set to the language: NSDataDetector follows the system language), phones in 76 (international form), picture text in 55 (Vision's 33
  languages; not read: bn, el, fa, gu, he, kn, ml, or, pa, ta, te, ur), the Apple model supports 28. Addresses are not tested per language (no samples exist outside en, id, ja). Not read as dates: ar-SA, bn, et, fa, fil, gu, kn, lv, ml, mr, or, pa, sw, ta, te, ur.
- [x] **380 pt cards in the longest languages** (bg, pl, uk, ro, kn, ml, ta, te, ar, he, fa, ur, five cards each, `built/lang/sheet-*.png`): two defects, the title cut with an ellipsis (bg) and the password line cut after four lines (ml, ta); both wrap now and nine languages were shot again, nothing clipped. Arabic, Hebrew, Persian and Urdu mirror and fit.

**Open**
- [ ] **iOS 27 keyboard dates and Look in Copied Text:** the first run found no Look key with a message copied. The keyboard now waits a second for `detectPatterns` and logs booleans in Debug; re-run queued as tickets in `/tmp/sf-ticket-27b` (iOS 27.2) and `/tmp/sf-ticket-17b` (iOS 17.2), out folders `built/ios27-iphone-r2` and `built/ios17-iphone`.
- [ ] **App's fill-in sheet chips:** the seed's date blank was a built-in stamp, now "Delivery date"; re-run with the jobs above.
- [ ] **Fill a Cutling from a screenshot:** the action row had not loaded in 5 s for an image; the test now waits 25 s. Text sharing: the first run shared text as data and found nothing, fixed in `FillACutlingView.string(from:)`, to be confirmed in the re-run.
- [ ] **iPad (1180 x 820) and iPhone captures beside v3/v6 with pixel measurement:** not done. The Mac card captures are in `built/lang/`.
- [ ] **SF11:** not run. No Developer ID identity is in the keychain, the last sandboxed direct build is only the published 1.5.4 DMG (downloading it needs the owner's yes), and an in-place update would touch the owner's real container and App Group. `bash Tests/LegacyPrefs/run.sh`: ALL PASS. The debug direct build is now signed with team PM3K35YS39 and unsandboxed with the App Group entitlement; the snapshot run opened no App Group container, so "opens with no prompt on macOS 27" is not proven, and macOS 15 was not available.
- [ ] Instagram and TikTok in Chrome, Messages, Discord, Slack, Telegram, Notes (see above).

### Update after the iOS 27.2 run (`built/ios27-iphone-r2/`)
- [x] **Keyboard Look in Copied Text on iOS 27.2:** the key shows under Type with Your Keyboard with a message copied (`smart_light-kb-1-name.png`) and not with nothing copied (`testKeyboardWithNothingCopied` passed). The first run had no key because `detectPatterns` did not answer in the extension; it now waits one second (log: `matched=0 wantsName=true`).
  Open: the tap turned the key into "Nothing Found in Copied Text", so the text read on the tap came back empty in the simulator (iOS's paste permission); not shown to work yet.
- [x] **App's fill-in sheet:** the Delivery date blank lists the clock's dates first with the calendar mark (`smart_light-app-2-date.png`: Nov 29, Nov 30, Dec …, chips scroll sideways).
- [x] **Settings page:** passes in light (fresh values 1, 0, 0); the dark run failed because the keyboard process crashed (`CutlingKeyboard` aborts in an ExtensionKit host callback, no Cutling frame in the stack; seven such reports since 18:44 on the shared simulator).
- [ ] **Picture share:** the actions of an image share sit under View More; the test now opens it. Text share passes (`Fill a Cutling` opens and ran).
- [ ] Re-runs queued after these test fixes: iOS 27.2 `t1795956686646-24fa` (`built/ios27-iphone-r3`), iOS 17.2 `t1795956686707-5006` (`built/ios17-iphone`).
