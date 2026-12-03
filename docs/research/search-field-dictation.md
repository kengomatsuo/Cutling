# Dictation mic inside a search field (iOS 17 to 27): research notes

Started 2026-12-03. Findings are appended as they land. Conclusion is at the end once written.

## 1. Installed SDK: public interfaces (read this run)

SDK: /Users/hafang/Repositories/_mac/Xcode/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS27.2.sdk
(xcode-select -p = /Users/hafang/Repositories/_mac/Xcode/Xcode.app/Contents/Developer). SwiftUI interface compiler: Swift 6.4.2.

SwiftUI interface = System/Library/Frameworks/SwiftUI.framework/Modules/SwiftUI.swiftmodule/arm64e-apple-ios.swiftinterface

| Symbol | Line | @available |
|---|---|---|
| `struct TextInputDictationBehavior` | 3455 | iOS 17.0, visionOS 1.0; macOS/watchOS/tvOS unavailable |
| `TextInputDictationBehavior.automatic` | 3460 | iOS 17.0, visionOS 1.0 |
| `TextInputDictationBehavior.inline(activation:)` | 3465 | iOS 17.0, visionOS 1.0 |
| `TextInputDictationBehavior.preventDictation` | 3471 | visionOS 1.0 only; `@available(iOS, unavailable)` |
| `struct TextInputDictationActivation` | 3478 | iOS 17.0, visionOS 1.0 |
| `.onSelect`, `.onLook` | 3483, 3488 | iOS 17.0, visionOS 1.0 |
| `View.searchDictationBehavior(_:)` | 25828 | iOS 17.0, visionOS 1.0; macOS/watchOS/tvOS unavailable |

No other line in the public SwiftUI interface contains "dictation" (grep -i, 9 hits, all the rows above).
There is no public SwiftUI `UITextInputTraits`-style dictation toggle and no trailing-accessory API for search fields.

UIKit headers (SDK .../System/Library/Frameworks/UIKit.framework/Headers):
- UITextInput.h:79 `UIDictationPhrase`; :206 `insertDictationResult:`; :209-210 `dictationRecordingDidEnd`, `dictationRecognitionFailed`; :216-219 placeholder methods. These are callbacks for a text input that RECEIVES dictation, not a way to show a mic.
- UITextInputContext.h:16 `dictationInputExpected` (read-only hint for custom inputs).
- UIInputViewController.h:53-54 `hasDictationKey` (keyboard extensions: the system dictation key; Cutling's keyboard).
- UITextInputTraits.h: no "dictation" match. UISearchBar.h / UISearchTextField.h / UITextField.h: no "dictation", "mic" or "voice" match.
- UIKit swiftinterface (.../UIKit.swiftmodule/arm64e-apple-ios.swiftinterface, 7125 lines): no "dictation" match.
So UIKit has no public API to show, hide or place a dictation mic in UISearchBar, UISearchTextField or UITextField.

## 2. Installed SDK: symbols exported but NOT in the public interface (names only)

From SwiftUI.framework/SwiftUI.tbd and UIKit.framework/UIKit.tbd (export lists, which include SPI):
- SwiftUI.tbd:5740-5746 `SwiftUI.TextInputDictation` (struct) with `enabled(forceSpelling:preferOnline:buttonVisibility:...)`, `disabled`, `hiddenButton`.
- SwiftUI.tbd ~4: `View.textInputDictation(_: TextInputDictation?)` and `EnvironmentValues.textInputDictation`.
- SwiftUI.tbd:11179-11180 `SwiftUI.SearchFieldTrailingAccessory.dictationWhenEmpty` (and, in the iOS 27.2 simulator cache, `.clearWhenEmpty`), `View.searchFieldTrailingAccessory(_:)`, `EnvironmentValues.searchFieldTrailingAccessory`.
- SwiftUI.tbd:875-880 `SwiftUI.SearchField` (a view type, `init(text:tokens:prompt:token:)`).
- UIKit.tbd:21796-21820 `UITextInputTraits.showDictationButton`, `.forceEnableDictation`, `.forceDisableDictation`, `.preferOnlineDictation`, `.forceSpellingDictation`, `.acceptsDictationSearchResults` (these are on the private UITextInputTraits class, not the public protocol).
None of these appear in either public swiftinterface or header, so an app cannot call them as public API (they are `@_spi`-style / private). The public `searchDictationBehavior` is the only dictation-related search modifier.

## 3. iOS 27.2 simulator runtime: class and selector names (names only, `strings` on the dyld shared cache)

File: /private/var/run/com.apple.security.cryptexd/mnt/com.apple.iPhoneOS.SimulatorRuntime-v24.2.8117.0.b9KPxA/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 27.2.simruntime/Contents/Resources/RuntimeRoot/System/Library/Caches/com.apple.dyld/dyld_sim_shared_cache_arm64 (+ .01 ...). Filtered list saved to docs/research/search-field-dictation-sources/runtime-dictation-names.txt.
UIKit's own search field builds the mic:
- `-[UISearchTextField _createDictationButtonForSearchBarVisualProvider:]`, `_dictationButton`, `_updateDictationButtonActiveState:`, `_cleanUpDictationButton`
- `-[_UISearchBarVisualProviderIOS canShowDictationButton]`, `dictationButtonPressed:withEvent:`, `dictationAvailabilityDidChange:`, `setShowDictationButton:forSearchField:shouldUpdateView:`, `cleanUpDictationMicsWithSearchField:`
- `-[_UISearchBarVisualProviderBase wantsDictationButton]`, `updateDictationButton`, `setDisableDictationButton:`
- `-[UISearchBar _setDisableDictationButton:]`, `_showingDictationButton`
- `-[UIDictationController _allowsMicsInSearchField]`, `dictationSearchFieldUIEnabled`, `dictationSearchFieldUISupportsTraitCollection:`, `shouldUseDictationSearchFieldBehavior`, `+isDictationSearchBarButtonVisible`
- `-[UITextInputTraits showDictationButton]` / `setShowDictationButton:`
- SwiftUI: `EnvironmentValues.searchDictationBehavior` (key `SearchDictationBehaviorKey`), `EnvironmentValues.textInputDictation`, `EnvironmentValues.searchFieldTrailingAccessory`, `SearchFieldTrailingAccessory.{dictationWhenEmpty,clearWhenEmpty}`.
- Other Apple code that shows a mic: `UIKit.IntelligenceUI.PromptEntryView.trailingButtonActivatesDictationWhenEmpty`, `-[CKMessageEntryView shouldShowDictationButton]` (Messages).
Reading: UIKit has a built-in search-field mic (a private `_dictationButton` on UISearchTextField), gated by a system check (`dictationSearchFieldUIEnabled`, trait collection support). Its public switches are not exposed. SwiftUI has a private trailing-accessory enum whose `dictationWhenEmpty` case is the likely source of Shortcuts' mic if Shortcuts is SwiftUI; UNSURE (no disassembly done; names only).

## 4. Apple documentation (fetched 2026-12-03, saved under search-field-dictation-sources/)

- apple-searchDictationBehavior.md / .json (https://developer.apple.com/documentation/swiftui/view/searchdictationbehavior(_:)): "Configures the dictation behavior for any search fields configured by the searchable modifier." Body says only visionOS starts dictation on look; `preventDictation` removes it. Platforms listed: iOS 17.0, iPadOS 17.0, Mac Catalyst 17.0, visionOS 1.0.
- apple-TextInputDictationBehavior.md (https://developer.apple.com/documentation/swiftui/textinputdictationbehavior): "A behavior that determines whether a search field offers dictation, and what starts it." Example `.searchable(text: $query).searchDictationBehavior(.inline(activation: .onSelect))` "keeps the dictation microphone in the search field, but waits for someone to select it". So the doc assumes the system already puts a mic in the field and only changes what starts it. It names no condition under which the mic appears on iOS. The SDK interface (section 1) marks `preventDictation` visionOS-only, so on iOS nothing can remove or add the mic through this API.
- apple-UISearchBar.md, apple-UISearchTextField.md: UISearchBar "Managing dictation" lists only `isLookToDictateEnabled` and `UILookToDictateCapable`. SDK header UISearchBar.h:40-42 and :172: `lookToDictateEnabled`, `API_AVAILABLE(visionos(1.0), ios(17.0))`, tvos/watchos/macos unavailable. It is the visionOS look-to-dictate switch; nothing says it shows a mic on iPhone. UISearchTextField page has no dictation entry.
- apple-hig-search-fields.md (https://developer.apple.com/design/human-interface-guidelines/search-fields): the intro image alt text shows "a search field containing placeholder text and a dictation icon"; no text on how an app gets the icon.
- No Apple sample code or WWDC session found that shows a dictation button added to a text or search field (searches this run returned none). UNSURE: I did not search transcripts of every session.

## 5. Apple Developer Forums

- forum-773494.txt (https://developer.apple.com/forums/thread/773494, SwiftUI, Jan 2025): developer sees no mic after `.searchable`, sees one in Settings, asks how. Accepted answer by a DTS Engineer: "Currently, there's no supported way to customize the searchable view and include the voice input." Asks for an enhancement request; OP filed FB16430866.
- forum-672598.txt (https://developer.apple.com/forums/thread/672598, UIKit, Jan 2021): "I want same microphone feature as Mail app"; asker knows of no API; no answer.
These two show Apple's own apps (Settings, Mail) get the mic and third parties do not, in both frameworks, and Apple's stated position in 2025.

## 6. Open-source and web (what could be read)

- https://github.com/alexruperez/SpeechRecognizerButton (README saved: gh-SpeechRecognizerButton-README.md; page gh-SRB.html): UIButton subclass for push-to-talk using `SFSpeechRecognizer`; page text mentions "Archived" (UNSURE whether it is the repo's archived banner; the GitHub API is suspended so the alive check was not run). Public API, own button, not the system mic.
- A web-search snippet (not opened; reddit.com is blocked in this browser, the redlib mirror gave an Anubis bot check) says a r/SwiftUI thread (https://www.reddit.com/r/SwiftUI/comments/1iyit20/) states `.searchable` shows a mic on iOS 15+ when dictation is available and asks how to add a custom one. UNSURE, secondhand.
- Web searches for `searchFieldTrailingAccessory`, `dictationWhenEmpty`, `showDictationButton`, `_allowsMicsInSearchField` returned no write-up and no repo using them. Searches by what the code does ("UISearchTextField rightView microphone SFSpeechRecognizer") returned only generic SFSpeechRecognizer wrappers (SwiftSpeech, SwiftSpeechCombine and similar) and no repo that shows the system's own mic through a public API. GitHub code search itself was not run (login needed).
- Result: no open-source project found that gets Apple's inline search mic through public API; the ones found draw their own button.

## 7. How Shortcuts builds its search field (iOS 27.2 runtime, names only)

`strings` on RuntimeRoot/Applications/Shortcuts.app/Shortcuts (path as in section 3): it implements `UISearchResultsUpdating`, `UISearchBarDelegate`, `searchBarTextDidBeginEditing:` etc., calls `setHidesSearchBarWhenScrolling:` and `setPreferredSearchBarPlacement:`, and has `Shortcuts.FloatingToolbarViewController` with a `UIToolbar`. So Shortcuts uses a plain UIKit `UISearchController` / `UISearchBar` (not SwiftUI `.searchable`), with the public placement API. No dictation string is in the Shortcuts binary: the mic comes from UIKit, not from app code. That matches section 3: UIKit's `_UISearchBarVisualProviderIOS` / `UISearchTextField._dictationButton` draws it when its system gate (`dictationSearchFieldUIEnabled`, `dictationSearchFieldUISupportsTraitCollection:`) passes.
Consequence for the earlier probe: UISearchBar/UISearchTextField in a plain view showed no mic, yet Shortcuts' UISearchController shows one. The difference is not an app flag; the likely gates are the search field being owned by a UISearchController in a navigation bar / iOS 26 toolbar placement, the trait collection, and Settings > Keyboard > Enable Dictation. NOT VERIFIED: a probe covering UISearchController variants (default, `.stacked`, `.integrated`, toolbar-integrated, UISearchTab, SwiftUI `.searchable` default and drawer, `searchDictationBehavior`) was built (search-field-dictation-sources/probe-main.swift; binary at the scratchpad, not committed) but not run, because a hook refused simulator use while a real device is attached and the shared simulator queue is busy. Run it on the device or through the device queue before filing.

## 8. Conclusion

Public route on iOS 17 to 27: none that adds the mic. The only public dictation symbols are `searchDictationBehavior(_:)`, `TextInputDictationBehavior` (`.automatic`, `.inline(activation:)`; `.preventDictation` is visionOS-only), `TextInputDictationActivation` (iOS 17+, `.onSelect`, `.onLook`) and `UISearchBar.lookToDictateEnabled` (iOS 17+, a visionOS look-to-dictate switch). They only change the behaviour of a mic the system already decides to draw. The mic itself, and any way to force it, is private (`UITextInputTraits.showDictationButton`, `SearchFieldTrailingAccessory.dictationWhenEmpty`, `View.textInputDictation(_:)`, `UISearchTextField._dictationButton`), absent from both swiftinterface files and the UIKit headers. An Apple DTS engineer said in Jan 2025 there is no supported way.
Caveat: the one thing still worth a test is whether a stock `UISearchController` in a navigation bar (what Shortcuts uses) draws the mic by itself with Enable Dictation on, because Cutling's earlier probes may have missed that setup. If it does, a sheet with a UIKit-hosted `UISearchController` is the public route with no extra code; if not, nothing public exists.

Exact code if the UISearchController test shows the mic (to be confirmed, otherwise discard):
```swift
let results = UISearchController(searchResultsController: nil)
results.searchResultsUpdater = self            // UISearchResultsUpdating
navigationItem.searchController = results       // no dictation API; the mic is drawn by UIKit
// optional, iOS 17+: results.searchBar.isLookToDictateEnabled = true  (visionOS look-to-dictate)
```
SwiftUI equivalent: `.searchable(text: $q)` with optional `.searchDictationBehavior(.inline(activation: .onSelect))` (iOS 17+). Neither forces the mic.

Closest public alternative (works on all of iOS 17 to 27): keep Cutling's own search field and add a trailing mic `Button`.
- Option A, open the keyboard's own dictation: no public call starts the keyboard dictation key; the button can only focus the field. Cheap but not a mic.
- Option B, `SFSpeechRecognizer` (iOS 10+; SDK Speech.framework/Headers/SFSpeechRecognizer.h:105-108): needs `NSSpeechRecognitionUsageDescription` and `NSMicrophoneUsageDescription`, two permission prompts, `AVAudioEngine` capture, on-device only where `supportsOnDeviceRecognition`; it writes partial results into the text. Works on iOS 17+. Tradeoff: new permissions and App Review text, a visual style that is Cutling's own, a recording state to draw, no Apple dictation languages UI.
- Option C, iOS 26+: `SpeechAnalyzer` with `DictationTranscriber` / `SpeechTranscriber` (Speech.swiftinterface: `@available(anyAppleOS 26, *)`, tvOS/watchOS unavailable); better on-device, model download, still needs the same permissions; iOS 17 to 25 still need option B.
Recommendation if the UISearchController test fails: do not build B or C just for the icon unless voice search is a feature; Cutling's keyboard already offers the system dictation key in the text field.

## 9. Text for a Feedback Assistant request

"On iOS 27.2 (Xcode 27 SDK), Apple's Shortcuts app shows an inline dictation microphone at the trailing end of its search field. Third-party apps cannot get it. The public SDK has `View.searchDictationBehavior(_:)`, `TextInputDictationBehavior` (`automatic`, `inline(activation:)`, `preventDictation` marked visionOS-only) and `TextInputDictationActivation` (all iOS 17.0+), and `UISearchBar.lookToDictateEnabled` (iOS 17.0+, visionOS look-to-dictate). The documentation says `inline` 'keeps the dictation microphone in the search field', but no public API adds the microphone to a `.searchable` field, a `UISearchBar` or a `UISearchTextField`, or states when the system draws it. UIKit has a private implementation (`UISearchTextField._dictationButton`, `UITextInputTraits.showDictationButton`) and SwiftUI exports private `SearchFieldTrailingAccessory.dictationWhenEmpty` and `View.textInputDictation(_:)` that are not in the public interface. An Apple DTS engineer replied on the Developer Forums (thread 773494, Jan 2025; FB16430866) that there is no supported way, and a 2021 thread (672598) asked the same for UIKit. Request: a public way for apps to show the system dictation microphone in a search field (for example a `UISearchTextField`/`UISearchBar` property and a SwiftUI `searchable` option), with documented conditions for when it appears."

## 10. Probe result (iOS 27.2 simulator, iPhone 18 Pro Max)

The probe app (search-field-dictation-sources/probe-main.swift, scene lifecycle) showed each variant at rest: a navigation
item's `UISearchController` (default, stacked, integrated, integrated button), a bare `UISearchBar`, a bare
`UISearchTextField`, SwiftUI `.searchable` (automatic, drawer always, with `searchDictationBehavior(.inline(.onSelect))`)
and a `UISearchTab`. None drew a microphone in its field; the default, integrated and tab variants kept their bar out of
view at rest. No public route found; the request in section 9 stands.
