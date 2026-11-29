# Smart fill-ins (ASG273): engineering review of consent, permissions and App Review

This is a review of `README.md` in this folder, pictures 04, 12 and 14, the research's section 13 and `notes.md`. It is checked against the code as it stands: `Cutling/Mac/PasteService.swift`, `PickerPanel.swift`, `MacPickerModel.swift`, `MacSettingsView.swift`, `WelcomeWindow.swift`, `PasteboardMonitor.swift`, `Cutling/FillIn.swift`, `CutlingKeyboard/FillInPanel.swift` and `KeyboardViewController.swift`, every `.entitlements` and `Info.plist`, `project.pbxproj` and the two `PrivacyInfo.xcprivacy` files. Nothing was built or run for this review.

Labels:
- **Fact (code):** read in this repo.
- **OS:** platform behaviour I'm confident of.
- **VERIFY:** platform behaviour that has to be confirmed on a signed build. Each one is added to SF0.

## 1. Summary

The design is sound and its main promise can be kept: reading only on request, processing on the device, and showing where each value came from. Four parts of the current wording or flow are not true as specified and must change before release:

1. **"Nothing is kept" is false in three places.** Used suggestions go into `FillInMemory`, which is stored on disk (owner point 5). The keyboard saves the session that's in progress, values included, to the App Group for 15 minutes. The iPhone share file outlives its 10 minutes whenever nothing runs to delete it.
2. **"Only when the picker opens" is weaker than the build plan.** SF5 starts the capture at the shortcut, so every picker open reads the window, even when the person pastes a cutling with no blanks.
3. **The App Store Mac build has no way into the feature.** The design's only route there is the picture route, but its question is shown "only if the first switch is on", and that switch is absent from the App Store build.
4. **The picture route can't keep "never the chat list" or "cropped to its content" in a sandboxed build.** Without Accessibility, Cutling doesn't know where the content is. A WhatsApp capture includes other customers' names and order numbers.

Two existing shipped strings also become false in the Direct build as soon as reading ships (section 3, W8).

## 2. What each build can truthfully promise

| Promise | Direct (Accessibility, sandbox off) | App Store Mac (Screen Recording + Vision, sandboxed) | iPhone (keyboard, share, action) |
|---|---|---|---|
| Read only when you ask | True **if** the content is read when a fill-in with a suggestible blank opens, not when the picker opens (W2) | Same | True: a keyboard fill-in, or the person invoking Fill a Cutling |
| Read on this device | True. AX, `NSDataDetector`/`DataDetector`, Vision and `SystemLanguageModel` all run locally; PCC is never referenced (SF6 test) | True | True. Live Text and Vision are local. The model inside an extension is VERIFY |
| Nothing is sent | True of what Cutling reads. The finished text then goes into another app, and through Universal Clipboard to nearby devices (W6) | Same | Same; the App Group values are in the device backup (W5) |
| Nothing is kept | **False as written.** Read text is released when the picker closes (freed, not wiped). Used values are remembered (owner point 5) | Same; the image is released after recognition | **False as written.** FillSession is saved for 15 min; the share values file waits for the next app or extension run to be deleted |
| Password fields are never read | True. Skip `AXSecureTextField`, and skip the whole read when the focused element is one | **Not provable.** No AX means no focused-field check. A capture shows dots, but a *revealed* password, a 2FA code or a card number on a web page is read. Only the bundle-ID Never Read list is enforceable | True. iOS swaps in the system keyboard for secure fields |
| One window only, not the chat list | True. Read the web area or message pane by role and identifier (research 13.1) | **False.** Whole-window OCR includes sidebars and chat lists | n/a |
| A visible sign every time | Source line only; macOS shows no AX indicator | Source line, plus macOS's own capture indicator (VERIFY that it appears for `SCScreenshotManager` one-shots) | Mark on the key or chip |
| App Privacy label unchanged ("Data Not Collected") | n/a (not reviewed) | True: nothing leaves the device | True |

## 3. Wording and flow problems, each with its fix

**W1. "Nothing is kept or sent" (question card), "Nothing is saved, and nothing leaves it" (Settings), "then forgotten" (iPhone).**
- What happens: `FillInMemory.remember` writes up to five values per blank into App Group `UserDefaults` (`FillIn.swift:101-140`), on disk, with no expiry. With owner point 5 a customer's name typed from a suggestion stays there. `FillSession.save` writes the keyboard session, values included, to App Group defaults for up to 15 minutes (`FillInPanel.swift:40-60`).
- Fix the wording. Mac card: "Cutling reads it on this Mac and forgets it when the fill-in closes. Values you use are remembered as recent values, as typed ones are today." Settings: "What Cutling reads is not saved and is not sent anywhere. Values you use are kept as recent values on this Mac." Never say "deleted" or "erased" for memory: Swift strings can't be zeroed. "Not kept" is fine.
- Fix the code. Keep only accepted values in `FillSession.values`, never unaccepted suggestions; hold suggestions in memory only. If owner point 5 goes the other way, `FillInMemory.remember` needs a source flag so suggested values are skipped.

**W2. "Only when the picker opens" against SF5 Done when 5, "the capture starts at the shortcut".**
- At the shortcut, record only *which* window was in front. That's the pid from `NSWorkspace.frontmostApplication` (already done at `PickerPanel.swift:148`), plus that app's focused window: an `AXUIElement` in Direct, or the top layer-0 window number of that pid from `CGWindowListCopyWindowInfo(.optionOnScreenOnly)`, which needs no permission because names aren't requested.
- Read the content, by AX or by capture, only when a fill-in opens on a cutling with at least one blank whose kind isn't Nothing or a choice. AX reads take 0.02 to 0.04 s for Mail and Safari [59, 56], and OCR takes about 1.1 s warm with the fill-in not waiting, so latency doesn't justify reading on every open.
- Wording: "when you open a fill-in" rather than "when you open the picker". Change the Settings sentence the same way.

**W3. The App Store build can never reach the picture route.**
- The README gives the picture route as the only route in the App Store build, but shows its question only when the first switch is on, which is absent there.
- Fix: the App Store build has one question of its own, shown in the first fill-in with a suggestible blank, and only if SF0 item 1 says yes. If SF0 says no, the App Store build shows no question at all: dates and copied text only. Proposed words:
  > **Fill blanks from a picture of the window in front?**
  > When you open a fill-in, Cutling can take one picture of the window you were in, read its words on this Mac, and offer the names, dates and numbers it finds. The picture is not saved. macOS calls this Screen & System Audio Recording, and will ask you to allow it in System Settings and to reopen Cutling. It may ask you again each month.
  > [Not Now] [Continue…]

**W4. "Password fields are never read", "never other windows, tabs or the chat list", and "cropped to its content" on the picture route.**
- In the sandbox the capture is the whole window. The chat list puts other customers' names and numbers into the candidates. That is a wrong-customer risk, which is worse than a privacy wording problem.
- Fixes:
  - For the picture route, **never fill a blank automatically.** List the candidates only (the B behaviour). Each row quotes its line, so the person sees it came from the sidebar.
  - In Direct, where AX can locate the conversation pane, crop to that pane's frame with `captureImage(in:)` (macOS 15.2) or a crop after capture.
  - Scope the password line: "Password fields are never read" applies to the Direct build's text route. For the picture route, say "Apps on the Never Read list are never read", and seed that list with bundle IDs (`com.apple.Passwords`, `com.1password.1password`, `com.apple.keychainaccess`) checked before capture.
  - A window with `sharingType = .none` (1Password does this) captures blank. That's harmless but expected.

**W5. iPhone "Suggest from What You Share … for 10 minutes, then forgotten".**
- Without Full Access the keyboard's App Group access is read-only [29]. So the keyboard can *ignore* a file older than 10 minutes but can't delete it, and the file stays on disk until the app or an extension runs again. App Group containers are also in iCloud and device backups.
- Fixes:
  - Wording: "offered in the keyboard for 10 minutes".
  - Store the expiry time *inside* the file. Checking a file's modification date is a required-reason API (`NSPrivacyAccessedAPICategoryFileTimestamp`); a timestamp in the file avoids that.
  - Set `isExcludedFromBackup` on the file.
  - Delete it in the app's and both extensions' launch paths.

**W6. "Nothing leaves this Mac / iPhone".**
- What Cutling reads doesn't leave. The finished text does: it goes to the pasteboard (Universal Clipboard to nearby devices, other clipboard managers) and into the other app, which sends it.
- Fixes: scope the claim to "what Cutling reads". When the pasted text contains a suggested value, write it with `NSPasteboard.prepareForNewContents(with: .currentHostOnly)` on the Mac and `UIPasteboard` `.localOnly` on iOS, and mark it `org.nspasteboard.TransientType` so History managers skip it. `PasteboardMonitor` already honours that type.

**W7. "macOS will ask for Screen Recording" undersells what the person will see.**
- The system prompt says Cutling wants to record the screen and system audio, and sends the person to System Settings. After they enable it, macOS offers **Quit & Reopen**: Cutling generally can't capture until it relaunches. On macOS 15 and later, a later capture can bring up the periodic prompt about bypassing the private window picker, with "Allow For One Month". The README's "Sequoia re-asks monthly" is press-sourced; VERIFY the cadence on 15, 26 and 27.
- Fix: say all three in Cutling's words before the ask (see the W3 text): whole-screen wording, reopen, and the monthly ask. Also change SF5 Done when 2. "After the grant the next open reads the window" becomes: "after the grant and relaunch, the next fill-in reads the window, and the picker's state is not lost across the relaunch."

**W8. Existing strings that become false in the Direct build.**
- `MacSettingsView.swift` footer, also `Localizable.strings:436`, in 76 languages: "Cutling uses Accessibility access only to send the ⌘V keystroke … It does not read other apps' UI." Once SF4 ships, the Direct build needs its own version: "Cutling uses Accessibility to paste into the app you were using and, if you turn on Suggest from the App in Front, to read that window's text when you open a fill-in."
- The Welcome row subtitle ("Lets Cutling paste a cutling straight into …") needs the same treatment.
- Keep the old string in the App Store build, where it stays true. Use the compile-time gate `#if canImport(Sparkle)`, or better a new `DIRECT_BUILD` condition, so the App Store binary contains neither the reader nor the Direct strings.

**W9. The Accessibility prompt's own words.**
- macOS describes the grant as letting the app *control this computer*. The card should prepare the person for that: "macOS will ask to let Cutling control this computer. Cutling uses it to read the window's text and to paste, nothing else."

**W10. Chrome, Slack and other Electron apps (`AXManualAccessibility`).**
- Setting this changes the *other* app's state: it builds its full accessibility tree until it quits, which costs it CPU and memory.
- Set it only when a fill-in opens on that app, never at launch, and say so in Settings: "To read Chrome and apps built like Slack, Cutling turns on their accessibility support, which can slow them slightly until they quit."

**W11. The system prompt dismisses the picker and loses the fill-in.**
- `PickerPanel` installs a global left- and right-mouse-down monitor (`installClickOutsideMonitor`, line 223) that hides the panel.
- Clicking the Accessibility or Screen Recording system dialog, or System Settings, therefore closes the fill-in. Paste-directly would then target System Settings, because `previousFrontmostBundleID` is re-recorded on the next `show()`.
- Fix: when Turn On or Continue… leads to a system prompt, save the in-progress `FillSession` and the remembered target pid first, restore both on the next open within N minutes, and add SF4 and SF5 tests that click through the system dialog.

**W12. Default for Mac "Suggest from Copied Text" is On, justified by "Cutling's History already holds it".**
- History capture is opt-in. `MacApp.swift:227` starts `PasteboardMonitor` only if `captureClipboardHistory` is true.
- There's also an existing mismatch: `@AppStorage("captureClipboardHistory")` defaults to `true` in Settings, while `UserDefaults.standard.bool(...)` reads `false` until the key is written. So Settings can show History on while nothing is captured. Fix that first.
- With History off, this feature makes a new pasteboard read. On recent macOS, programmatic reads can bring up a paste-permission alert (`NSPasteboard.accessBehavior`; the research saw `alwaysAllow` only for a shell [63]). VERIFY on 15.4+, 26 and 27.
- Fix: default this switch to the History setting, and read the pasteboard only when a fill-in opens.

**W13. The iPhone switch default conflicts with the picture.**
- Picture 14 draws iPhone "Suggest from Copied Text" On; the README says off until the keyboard's key is tapped. Draw it off.

**W14. The iPhone keyboard reads the clipboard "when a fill-in opens".**
- If iOS shows a paste notice or banner for that read, the person sees it on every fill-in, which is a 2.5.14 and 4.4.1 problem.
- Today's code already reads `UIPasteboard.general.string` from the keyboard: on a Paste tap (line 717) and for `{clipboard}` cutlings (line 644). A tester can see today's behaviour on any device with Full Access, so it's a cheap SF0 step.
- Design it safe either way:
  - On fill-in open, call only `UIPasteboard.general.hasStrings` and `detectPatterns(for:)`. Pattern detection doesn't expose content, and Apple documents it as not notifying. Use it to decide whether to show the first-time key or the clipboard-marked keys.
  - Read the string (`detectValues` or `.string`) only on a tap.
  - The first-time key "Suggest from Copied Text" is that tap. After consent, read on fill-in open only if SF0 shows no notice; otherwise keep a "From Copied Text" key.

**W15. The iPhone Full Access explanation is out of date.**
- Onboarding says Full Access "lets the keyboard copy images to your clipboard" (`Localizable.strings:176, 218`). Reading copied text for suggestions is a new use, and 4.4.1 and 5.1.1 expect the stated purpose to cover it.
- Add: "and, if you turn it on, offer names and numbers from text you copied while you fill a cutling."

**W16. "The shared picture is not kept".**
- The screenshot the person shared stays in Photos; that's iOS, not Cutling.
- Wording: "Cutling doesn't keep a copy of the text or picture you share."

**W17. Vision cold start.**
- The first recognition takes 87 to 108 s [65, 67]. Warm up in the background after consent, show "Getting ready to read pictures…" on the source line until it's done, and never promise results right after Allow.

## 4. The order permissions are asked, per build

Nothing is asked at launch, in onboarding, or in a fill-in whose blanks are all Nothing or choices. Dates and the clock never ask.

### Direct build (Developer ID, sandbox off)

1. **First fill-in with a suggestible blank:** Cutling's own card (W1, W2, W9 wording). Not Now writes `asked` and the card never returns; the switch stays in Settings.
2. **Turn On, Accessibility already granted (for Paste Directly):** read at once. The card is still required, because the earlier grant was explained as "does not read other apps" (W8).
3. **Turn On, not granted:** save the fill-in (W11), then call `AXIsProcessTrustedWithOptions(prompt: true)` *once*. macOS shows its prompt only once per launch (`PasteService.swift:31-33`). The picker's bar reads "Suggestions need Accessibility access." with Open System Settings, and the existing 1.5 s trust poll (`MacPickerModel.swift:109-114`) picks up the grant. No relaunch is needed for AX (VERIFY on 15 and 27).
4. **Screen Recording, only after step 2 or 3 has succeeded,** and only when the app in front gave no text: the second card (W3/W7 wording, app-named). Continue… → `CGRequestScreenCaptureAccess()` (prompts only the first time) → System Settings → Quit & Reopen → Vision warm-up → ready. On later asks, deep-link to `x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture`.
5. **Apple Intelligence:** no prompt. Check `availability` and `supportsLocale()`; the switch is hidden where the model isn't available.

Never call `SCShareableContent`, `SCScreenshotManager` or `CGWindowListCreateImage` before step 4's consent: any of them makes macOS prompt for Screen Recording with no explanation from Cutling.

### App Store Mac build (sandboxed)

1. No AX reading, ever. The existing paste ask is unchanged, and the reader code is compiled out.
2. **If SF0 item 1 says yes,** on the first fill-in with a suggestible blank, show the single W3 card. Continue… then follows step 4 of the Direct build.
3. **If SF0 says no,** show no card. Dates and copied text only, with the source line absent.

### iPhone

1. **Keyboard dates:** nothing asked, no Full Access.
2. **Keyboard copied text:** needs Full Access, which is already asked in the app's keyboard guide (update its words, W15). Then the in-keyboard first-time key, shown only when `detectPatterns` finds a relevant pattern. That tap is the consent and the first read.
3. **Fill a Cutling** (action extension): invoking it is the consent; no permission is needed. Live Text, Vision and a shared image need no Photos permission. The values file is written only while the Suggest from What You Share switch is on.
4. **Contacts, Calendar, Location:** not in this design. Make sure no usage string or entitlement is added by accident: the App Privacy label and review scope would change.

## 5. Denial and revocation

| Event | What macOS or iOS does | What Cutling must do |
|---|---|---|
| Not Now on Cutling's card | n/a | Write `asked`; never show the card again; Settings switch off |
| Accessibility prompt dismissed or denied | No callback; `AXIsProcessTrusted()` stays false; no second prompt this launch | Bar with Open System Settings, shown only in fill-ins with a suggestible blank. Switch stays on but does nothing; the source line reads "Needs Accessibility access" |
| Accessibility revoked while running (Direct) | AX calls fail (`.apiDisabled` / `.cannotComplete`); paste posts are silently dropped (`performPaste` guard) | Treat any AX error as "no text": no retry loop, no log. Show the bar again; don't nag outside fill-ins |
| Toggle shows on but doesn't work (same bundle ID `com.matsuokengo.Cutling` for Direct and App Store, different signatures; also Debug builds) | TCC keys the grant to the signing requirement; System Settings shows one "Cutling" row | Support text: "Remove Cutling from the list with −, then add it again." Detect it (switch on, trusted false, user says it's granted) and show that text. Already a problem for Paste Directly today |
| Screen Recording denied | `CGPreflightScreenCaptureAccess()` false; SCK errors (user declined) | Source line "Nothing to suggest from <App>", and once per app a link to the Screen Recording pane. Never call the request API again (it won't prompt) |
| Screen Recording granted, not relaunched | Capture still fails | "Reopen Cutling to finish turning this on" with a Reopen button, after saving the fill-in |
| Monthly re-approval appears mid-read (15+, VERIFY cadence) | System alert; capture waits or fails | Capture has a deadline (2 s). On timeout, show no suggestions; the fill-in is unaffected. Save the fill-in in case the alert's click closes the picker (W11). SF0 can simulate it on a test Mac by back-dating the approval record |
| Screen Recording revoked | As denied | As denied; the switch stays on |
| Full Access turned off (iPhone) | Pasteboard reads return nothing; App Group becomes read-only | Copied-text keys and the first-time key disappear; dates and shared values stay |
| Apple Intelligence off or model not ready | `availability` not `.available` | No "Finding the name…" row; rules only |
| Suggest from What You Share turned off | n/a | Delete the values file at once (app side). The keyboard also ignores it by flag |

## 6. App Review, guideline by guideline

**2.4.5(i), sandbox.** The App Store build stays sandboxed, with no AX reading. Compile the reader out of the `Cutling` target so a binary review finds no `AXUIElementCopyAttributeValue`-on-other-pid code path. The research notes a separate 2.4.5 risk for `CGEvent.post` paste [3]; that exists today and this feature doesn't increase it, provided no simulated ⌘C is added (the README already drops it, correctly).

**2.5.14, consent and a visible indication.** The in-picker card is the explicit consent. The source line on every read, plus macOS's capture indicator, is the visible indication. Put a demo in the Review Notes: the steps, a test cutling with `{Name}` and `{Order number}`, and a statement that no image or text is stored or sent.

**2.3.1, accurate metadata.** App Store screenshots and the description must not show Mail-by-Accessibility (pictures 01 and 02 are the Direct build's route). Use the picture route, or dates and copied text, for App Store marketing. The website must say which build does what.

**4.4.1, keyboards.** Works without Full Access (dates, shared values). Collects activity only to improve the keyboard on the device: true. Launches no other app: the first-time key changes a setting inside the keyboard and opens nothing. The containing app's Full Access explanation must be updated (W15).

**5.1.1, data and consent.** The privacy policy must describe the reads, per platform and build, including the remembered recent values. Purpose: there's no Info.plist usage key for Screen Recording or Accessibility, so Cutling's own card *is* the purpose string, and reviewers will look for it.

**5.1.1(iii), minimisation.** One window, read on request, bounded (8,000 characters, 3,000 elements, 300 ms), picture discarded.

**5.1.2.** No third-party AI; PCC is never called (SF6's test makes sure).

**Privacy manifests.**
- Both existing manifests declare `UserDefaults` with reason `CA92.1` only, but the app and keyboard read App Group defaults, which needs `1C8F.1`. The feature adds more App Group reads, from the keyboard and the action extension.
- `CutlingAction` and `CutlingShare` have no `PrivacyInfo.xcprivacy`. Add them in the same card, or expect an ITMS-91053 email.
- Avoid file-timestamp APIs (W5).

## 7. Risks that block release

| # | Blocks | Risk | What clears it |
|---|---|---|---|
| R1 | App Store Mac feature | Sandboxed capture of another app's window is unproven (13.4) | SF0 item 1 on a signed, sandboxed, App Store-signed (TestFlight) build. If no: the App Store build ships dates and copied text only |
| R2 | Direct release | Turning the sandbox off moves `UserDefaults.standard` from `~/Library/Containers/com.matsuokengo.Cutling/Data/Library/Preferences` to `~/Library/Preferences`. `pasteDirectly`, `captureClipboardHistory`, `iCloudSyncEnabled`, the hotkey and Welcome state reset on update. The cutlings themselves are in the App Group (`CutlingStore.swift:97`) and survive | A one-time migration that reads the old container plist (VERIFY that macOS's app-data protection allows the same app to read its own former container), plus a test updating via Sparkle from the last sandboxed build |
| R3 | Direct release | Both Mac targets share `Cutling/Cutling.entitlements` and `ENABLE_APP_SANDBOX = YES` (pbxproj 948, 1086, 1154) | A separate `CutlingDirect/CutlingDirect.entitlements`; `ENABLE_APP_SANDBOX = NO` on the Direct target only; check the App Group still resolves with no "access data from other apps" prompt on 15 and 27; confirm the Sparkle installer and downloader services still update an unsandboxed build |
| R4 | Every build | "Nothing is kept" wording (W1, W5) | The wording changes in W1 and W5, and `FillSession` keeping only accepted values |
| R5 | Picture route | Wrong-customer values from sidebars (W4) | Offer-only for the picture route; crop in Direct |
| R6 | Picture route UX | System dialogs close the picker; relaunch needed; monthly alert (W7, W11) | Save and restore the fill-in across dialogs and relaunch, with tests |
| R7 | iPhone copied text | Paste notice on the keyboard's read (W14) | SF0 item 3 using today's Paste key; pattern-first design |
| R8 | App Store build | The question is unreachable there (W3) | The App Store build's own card |
| R9 | Direct | Shipped strings saying Accessibility "does not read other apps' UI" (W8) | Per-build strings in all 76 languages (SF10) |
| R10 | Review | Metadata and screenshots showing Direct-only reading; missing privacy manifests | Section 6 |

Not blocking, but schedule it: `AXManualAccessibility` side effects (W10); the `captureClipboardHistory` default mismatch (W12); a same-bundle-ID TCC support article; the Never Read list matched by bundle ID, not app name.

## 8. Additions to SF0

On top of the README's five items:

6. Does a `SCScreenshotManager.captureImage` one-shot show the menu bar capture indicator, and for how long, on 15, 26 and 27?
7. After a Screen Recording grant, does capture work without relaunching, on 15 and 27?
8. The monthly re-approval alert's real cadence on 15, 26 and 27, and how `captureImage` behaves while the alert is up (it blocks, errors, or times out).
9. Do AX grants survive the sandbox-off update with the same Developer ID? Does the old container's preferences plist stay readable?
10. Does a Mac pasteboard read with History off show a paste alert on 26 and 27 (`NSPasteboard.accessBehavior`)?
11. Does the iOS keyboard's `detectPatterns(for:)` stay silent while `.string` notifies, with and without Full Access?
12. `SCContentSharingPicker` as an App Store fallback: does it capture another app's window with no Screen Recording grant and no monthly alert? If so, a "Read a window…" button is a lower-risk App Store route than a standing grant.

### Critical files for implementation
- /Users/hafang/Repositories/Cutling/docs/plans/smart-fill-ins/README.md
- /Users/hafang/Repositories/Cutling/Cutling/Mac/PickerPanel.swift
- /Users/hafang/Repositories/Cutling/Cutling/Mac/MacSettingsView.swift
- /Users/hafang/Repositories/Cutling/Cutling.xcodeproj/project.pbxproj (Direct target sandbox and entitlements)
- /Users/hafang/Repositories/Cutling/CutlingKeyboard/KeyboardViewController.swift and /Users/hafang/Repositories/Cutling/CutlingKeyboard/FillInPanel.swift