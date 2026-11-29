# On-device intelligence for Cutling 2.0: facts

Researched 2026-11-29. Nothing here uses Private Cloud Compute.

How to read the Source column:
- `SDK` is `Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS27.2.sdk/System/Library/Frameworks/`. A path after it is relative to that folder, followed by the line.
- `PROBE` is a program I compiled and ran on this Mac (macOS 27.2.1, arm64, Xcode 27.2). Sources are in `sources/probes/`, output in `sources/probe-output.txt`.
- `F1`..`F7` are saved web fetches in `sources/web-fetches.md`. `DOC-JSON` is Apple's docs JSON saved in `sources/*.json`.
- GUESS means not proved.

Caveat for every PROBE number. It ran in a macOS command-line process, not on an iPhone and not inside an extension. "Footprint" is `phys_footprint` of that process, which is the number jetsam counts on iOS. The Mac's model is `AFM 3 Core Advanced`, and an iPhone may be given a different variant (the `variant` property exists for that reason), so latency and `supportedLanguages` on an iPhone are GUESS until run on a phone.

## 0. The five facts that decide the design

1. Foundation Models runs out of process, so the extension footprint is small, but whether a keyboard extension is even allowed to call it is unproved. Apple staff say the system model "is not loaded into the app / extension's memory" (F1), and my probe grew the process by about 5 MB (section 1). The same Apple answer warns that "some extensions don't allow XPC" and does not say whether keyboards are among them (F1). Needs a 1-hour spike on a real device before anything depends on it.
2. It is slow and not on every device: 0.6 s for a trivial answer and 1.9 to 5 s for a structured fill-in extraction. It needs an Apple Intelligence iPhone (15 Pro and later), and the language list on this Mac has 24 locales with no Indonesian, Thai, Arabic, Russian or Hindi. So it can power the one-time "find the blanks in a saved snippet" job in the main app, never the per-keystroke suggestion in the keyboard.
3. For ranking snippets as someone types, use `NLEmbedding.sentenceEmbedding` or plain text matching, computed for every snippet in the main app and stored. Sentence embeddings cost 2 to 4 MB resident, 512 numbers per snippet, about 29 ms per string here. But they exist for only 7 languages (de, en, es, fr, it, pt, zh-Hans). Cutling's other languages need a text-match fallback.
4. Apple's name tagger is not a basis for "turn names into blanks". `NLTagger .nameType` is offered for en and it only, and even in English it tagged "Cupertino CA" as a person; it missed "Budi", "Sari", "Schmidt", "Marta". The new `DataDetector` does better for dates, money, phone, address, tracking numbers, but missed German "3. Juni", Spanish "martes 5 de mayo", and Indonesian "Rp 2.500.000". Names have to come from the contacts the person types or the model, and dates and amounts from `DataDetector` plus our own patterns.
5. There is no Apple API for a custom keyboard to publish suggestions to the system, and nothing in the 27.2 SDK lets us read what the system predicts. `UIInputSuggestion` is a receiving hook for text views (iOS 18.4), and `UITextDocumentProxy` gives us only 3 strings (before, after, selected). The suggestion must be our own ranking over `documentContextBeforeInput`. Shipping our own Core ML model buys nothing the system models above do not already give, and costs disk and memory inside a 77 MB budget.

## 1. Foundation Models (`SystemLanguageModel`)

| Fact | Value | Source |
|---|---|---|
| First OS | iOS 26.0, macOS 26.0, visionOS 26.0. iOS 27 additions apply to iOS 27.0, macOS 27.0, visionOS 27.0 (some also watchOS 27) | SDK `FoundationModels.framework/Modules/FoundationModels.swiftmodule/arm64e-apple-ios.swiftinterface` lines 261-300; DOC-JSON `foundationmodels_systemlanguagemodel.json` (introducedAt 26.0) |
| Model versions | 3: OS 26.0-26.3, OS 26.4, OS 27.0 | DOC-JSON `foundationmodels_systemlanguagemodel.json` abstract |
| Device eligibility | Needs Apple Intelligence: iPhone 15 Pro/Pro Max and later, iPad Pro/Air M1+, iPad mini A17 Pro+, Mac M1+, Vision Pro M2+. Cases `deviceNotEligible`, `appleIntelligenceNotEnabled`, `modelNotReady` (model still downloading) | F5; SDK interface lines 353-375 |
| Ever unavailable | Yes: three reasons above, so the feature must have a non-AI path | SDK interface lines 353-375 |
| `supportedLanguages` on this Mac, iOS/macOS 27.2 | 24 locales: da, de, en, en-AU, en-GB, en-IN, es, es-419, es-US, fr, fr-CA, it, ja, ko, nb, nl, pt, pt-PT, sv, tr, vi, zh, zh-HK, zh-TW. No id, th, ar, ru, hi, pl | PROBE `fm.swift` |
| Apple's marketing list (device+Siri language) | 16 languages: zh-Hans, zh-Hant, da, nl, en, fr, de, it, ja, ko, nb, pt, es, sv, tr, vi | F5 |
| `supportedLanguages` on iOS 26.x | NOT PROVED. I have no iOS 26 device. GUESS: a subset of the 27.2 list, because the 26.0 launch list was shorter. Check with `supportedLanguages` on the 26 simulator | GUESS |
| Check call | `supportedLanguages`, `supportsLocale(_:)` (26.0) | SDK interface lines 398-401 |
| Use cases | `.general`, `.contentTagging` | SDK interface lines 282-288 |
| Context window | iOS 26.0-26.3: 4096 (back-deployed constant). iOS 27: read from system, 8192 on this Mac. Read `contextSize` at run time. `contextSize` and `tokenCount(for:)` are 26.4 | SDK interface lines 441-462; F3 (8192 example); PROBE `fm.swift` (8192) |
| Model variant | iOS 27 `variant` (`core3`, `coreAdvanced3`). This Mac reports "AFM 3 Core Advanced". An iPhone could report a different variant: UNSURE | SDK interface lines 476-500; PROBE |
| Capabilities (27) | vision, guidedGeneration, reasoning, toolCalling. On-device here: vision yes, guided yes, reasoning no, tool calling yes | SDK interface lines 1517-1551; PROBE `fm.swift` |
| New in 27 | Image attachments in prompts; `LanguageModel` protocol (third-party and PCC models); `PrivateCloudComputeLanguageModel` (32k window, not used by us); `BarcodeReaderTool`, `OCRTool` (Vision) and `SpotlightSearchTool` (CoreSpotlight); DynamicProfile; Evaluations framework; framework going open source | SDK `_Vision_FoundationModels`, `_CoreSpotlight_FoundationModels`, `_FoundationModels_UIKit` swiftinterfaces; F3 |
| Embeddings in Foundation Models | None found. No embedding type in the 27.2 interface (grep "embedding" returns only PCC/other unrelated hits) and the sessions do not mention one | SDK interface (grep); F3; F4 |
| Latency, measured | Structured fill-in extraction (`@Generable`, `.contentTagging`) on a 1-line English snippet: 5.0 s first call, 1.9 s and 2.1 s for the next two (Spanish, German). Trivial 1-word answer on a prewarmed session: 0.59 s. Parallel calls run one after another | PROBE `fm2.swift`; F2 |
| Memory in the calling process | Process footprint 1.7 MB before, 8.6 MB after four calls: the weights are not in our process | PROBE `fm2.swift`; F1; F2 |
| Out of process? | Yes per Apple: "not loaded into the app / extension's memory ... doesn't count on the memory limit of your extension" | F1 |
| Usable in an app extension? | Not proved. Apple: "some extensions don't allow XPC due to privacy reason, and hence can't use a model via the Foundation Models framework." The asker's follow-up "does this include SystemLanguageModel?" is unanswered. Keyboards, which have no network unless Full Access is on, are not mentioned anywhere. A widget extension is reported to work (F7, search summary only) | F1; F7 |
| Quality note | Unprompted tagging over-spans (returned whole clauses such as "your invoice 2024-118 of Rp 2.500.000 is due on 12 March" as one span, and invented labels). Needs narrow `@Guide` instructions and an Evaluations run before we trust it | PROBE `fm2.swift` |
| Battery | No Apple figure. Apple only says inference "is compute-intensive and consumes power" | F2. GUESS for numbers |
| Disk | Model is a system asset, not in our app bundle. Size not published | UNSURE |

Decision input: use it in the main app and Mac app only, as an optional upgrade over the data detectors, after checking `availability` and `supportsLocale`. Keep the key-by-key path free of it until the spike in section 8 passes.

## 2. Natural Language

### 2a. `NLEmbedding` (static word and sentence embeddings)

| Fact | Value | Source |
|---|---|---|
| OS | Word: iOS 13 / macOS 10.15. Sentence: iOS 14 / macOS 11 | SDK `NaturalLanguage.framework/Headers/NLEmbedding.h` lines 22-26 |
| Sentence languages (27.2) | 7: de, en, es, fr, it, pt, zh-Hans. Revision 1 only | PROBE `nl.swift` |
| Second probe, same Mac, same day | Only en, it, zh-Hans returned a model (de, es, fr, pt nil): the other four look like on-demand assets, so a device may have fewer than 7 until it downloads them | PROBE `s.swift` (main session) |
| Ranking quality (en) | "where is my package" ranked "My bank account: BCA 1234567" above "Your order shipped today, tracking number below"; "thanks, see you tomorrow" found "Thank you, have a nice day". Too weak to rank snippets alone | PROBE `s.swift` (main session) |
| Word languages (27.2) | The same 7, revision 1 only | PROBE `nl.swift` |
| Vector size | Sentence 512, word 300 | PROBE `nl.swift` |
| Load cost | 12.6 ms and +2.3 MB for English sentence model; first vector +1.9 MB; after 200 vectors 7.9 MB total footprint | PROBE `nl.swift` |
| Time per sentence | 28.6 ms average (200 distinct sentences, English), 19 ms for the first one | PROBE `nl.swift` |
| Disk | Bundled with the OS, not downloaded. Per-language size UNSURE | UNSURE |
| In a keyboard extension within ~77 MB | Footprint is small (single-digit MB), so it fits. 28 ms per query is within a keystroke only if the snippet vectors are precomputed (embedding the typed text, not every snippet). The extension's own limit still has to be measured on device. Whether the asset loads inside the extension sandbox is UNSURE | PROBE; GUESS for the extension |
| Gap | Cutling's other languages (id, nb, sv, da, nl, tr, vi, ja, ko, th, ...) get no sentence embedding. `NLLanguageRecognizer` works for all 57 listed languages, so we can detect and fall back | PROBE `nl.swift` |

### 2b. `NLContextualEmbedding`

| Fact | Value | Source |
|---|---|---|
| OS | iOS 17 / macOS 14 | SDK `NaturalLanguage.framework/Headers/NLContextualEmbedding.h` line 39 |
| Languages | iOS 17: 27 languages in 3 models (Latin script: hr, cs, da, nl, en, fi, fr, de, hu, id, it, nb, pl, pt, ro, sk, sv, es, tr, vi; Cyrillic: bg, kk, ru, uk; and CJK). iOS 18 adds Arabic, Indic and Thai models | same header lines 88-100 |
| Models on 27.2 | Latin `5C45D94E`, CJK `12784592` (hans, hant, jpan, kore), Cyrillic `FCDCF262`, Arabic `8D8CD1B6`, Indic `FC4A7469`, Thai `54877656` | PROBE `ce.swift` |
| Assets | Downloaded over the air: `hasAvailableAssets`, `requestAssets()`. On this Mac Latin and CJK present, Cyrillic, Arabic, Indic, Thai NOT present. So a keyboard in Russian would first need a download (network, which a keyboard without Full Access cannot do) | header lines 160-190; PROBE `ce.swift` |
| Vector size | 512 per token, subword tokens; the app must pool them (mean pooling suggested by Apple) | PROBE `ce.swift`; header lines 213-250 |
| Max sequence | 256 tokens, longer inputs are cut off | PROBE `ce.swift`; header line 132 |
| Memory | Loading: +16 MB (3.9 to 19.9 MB footprint; my reading, includes earlier allocations), then 20.5 to 21.2 MB while embedding | PROBE `nl.swift` |
| Time | First `load()` 1.5 s; first embedding 107 ms, then 83 ms average per short sentence | PROBE `nl.swift` |
| Apple's own advice | "For semantic similarity tasks, consider using NLEmbedding" because contextual embedding is meant for training classifiers | header lines 18-20 |
| In a keyboard extension | Loads fine in memory (~20 MB) but 1.5 s load plus 83 ms per query is too slow for typing and needs a download. Use in main app only: GUESS on iOS numbers | PROBE; GUESS |

### 2c. `NLTagger` and `NLLanguageRecognizer`

| Fact | Value | Source |
|---|---|---|
| `.nameType` languages | Only en and it report the scheme for word unit (from the 57 `NLLanguage` constants tested). `.lexicalClass`: en, it, zh-Hans | PROBE `nl.swift` |
| Accuracy | English: "John" found; "Cupertino CA" tagged as a person; "$" tagged. id, de, ja, es: no name found at all ("Budi", "Schmidt", "Marta", "田中") | PROBE `dd.swift` |
| Time and memory | About 48 ms for a 14-word sentence; +0.5 MB | PROBE `nl.swift` |
| `NLLanguageRecognizer` | Fast (32 ms the first call), identified Indonesian correctly; 57 languages in the header | PROBE `nl.swift`; SDK `NaturalLanguage.framework/Headers/NLLanguage.h` |
| In extension | Light enough to run (single-digit MB). Not tested inside one: GUESS | GUESS |

## 3. Data detection

| Fact | Value | Source |
|---|---|---|
| `NSDataDetector` | Old API: date, address, link, phone number, transit, ... (Foundation `NSTextChecking.h` types) | SDK `Foundation.framework/Headers/NSTextCheckingResult.h` lines 20-40 |
| New `DataDetector` | `import DataDetection`, iOS 26 / macOS 26 (not iOS 18). Kinds: link, email, phone, postal address, calendar event, money amount, measurement, flight number, shipment tracking number, payment identifier. Options `documentDate`, `documentTimeZone`, `documentLanguageCode`, `documentRegion`. Returns `AsyncSequence<Match>` with typed details (amount and currency, start date, parts of an address) | SDK `DataDetection.framework/Modules/DataDetection.swiftmodule/arm64e-apple-ios.swiftinterface` lines 12-121 |
| 27 additions | `Codable`, `Hashable` for matches | same, `@available(iOS 27.0` extensions |
| Languages | No list published. Probe results below | UNSURE |
| en | Found money, date+time, phone, email, address, tracking number (6 of 6) | PROBE `dd.swift` |
| id | Found date "12 Maret jam 15.00", phone, address; missed "Rp 2.500.000" in both APIs | PROBE `dd.swift` |
| de | Found only money "1.250,50 €" (new API); missed "3. Juni" and the postal address; old API found only the phone | PROBE `dd.swift` |
| ja | Found money, date, address (new); old API found date and address | PROBE `dd.swift` |
| es | Found "10:30" and money "45,90 €"; missed "martes 5 de mayo" | PROBE `dd.swift` |
| Speed and memory | 1 to 13 ms new API, 1 to 123 ms old API (Japanese slowest), footprint 6.5 MB for the whole run | PROBE `dd.swift` |
| In a keyboard extension | Small and quick: fits. Not tested inside one: GUESS | GUESS |
| Gap | Names are not covered by either API (they detect `Contacts` shaped data only: phone, email, address) | SDK interface lines 12-121 |

## 4. Vision text recognition

| Fact | Value | Source |
|---|---|---|
| `supportedRecognitionLanguages` accurate (27.2, this Mac) | en-US, fr-FR, it-IT, de-DE, es-ES, pt-BR, zh-Hans, zh-Hant, yue-Hans, yue-Hant, ko-KR, ja-JP, ru-RU, uk-UA, th-TH, vi-VT, ar-SA, ars-SA, tr-TR, id-ID, cs-CZ, da-DK, nl-NL, no-NO, nn-NO, nb-NO, ms-MY, pl-PL, ro-RO, sv-SE, fi-FI, hi-IN, mr-IN (33) | PROBE `nl.swift`; SDK `Vision.framework/Headers/VNRecognizeTextRequest.h` line 47 |
| Fast level | 6: en-US, fr-FR, it-IT, de-DE, es-ES, pt-BR | PROBE `nl.swift` |
| `RecognizeDocumentsRequest` | iOS 26 / macOS 26, struct in the new Swift Vision API with text and barcode options | SDK `Vision.framework/Modules/Vision.swiftmodule/arm64e-apple-ios.swiftinterface` lines 596-641 |
| Link to FM | iOS 27 `OCRTool` (Vision) can be given to a `LanguageModelSession` | SDK `_Vision_FoundationModels` swiftinterface; F3 |
| Memory and time | Not measured (no picture in the probe). UNSURE |  |
| Relevance | Cutling already reads pictures with Vision. Nothing new is needed for the suggestion feature |  |

## 5. Core ML: ship our own model?

| Fact | Value | Source |
|---|---|---|
| Needed for suggesting a snippet? | No. `NLEmbedding` covers 7 languages for free; the fallback for the rest is lexical match. A bundled multilingual sentence model (for example a quantized MiniLM-class, about 20 to 120 MB, GUESS) would cost more than the whole keyboard's 77 MB budget in memory and the app's size on disk | GUESS for size; section 2a |
| Needed for finding blanks? | No. `DataDetector` + `SystemLanguageModel` + regex cover it | sections 1 and 3 |
| Apple's note | An extension that runs "your own on-device model" loads it into its own memory, "you will need to test" | F1 |
| New in 27 | `CoreAI` framework ("the best way to bring and run models on-device") and open-source `CoreAILanguageModel`/`MLXLanguageModel`. It does not change the memory arithmetic for a keyboard | SDK `CoreAI.framework`; F4; F3 |
| Verdict | Do not ship a model in 2.0. Revisit only if the 7-language gap in `NLEmbedding` proves to matter in usage data |  |

## 6. iOS 27 / macOS 27 APIs that could help "suggest the right snippet"

| API | What it does | Fit | Source |
|---|---|---|---|
| `UITextDocumentProxy` | In a keyboard: `documentContextBeforeInput`, `documentContextAfterInput`, `selectedText`, `documentIdentifier`, `documentInputMode`. Nothing about the field's purpose beyond `textContentType` hints from traits | The only context signal a keyboard gets. Use the last few words or sentence before the cursor | SDK `UIKit.framework/Headers/UIInputViewController.h` lines 20-32 |
| `UIInputSuggestion`, `UISmartReplySuggestion` | iOS 18.4. A text field or text view receives a callback `insertInputSuggestion:` when the person taps a system suggestion; the class has no properties | Receiving side only. A keyboard cannot add suggestions to Apple's bar. No | SDK `UIKit.framework/Headers/UIInputSuggestion.h`, `UISmartReplySuggestion.h`, `UITextInput.h` line 277 |
| `CSUserQuery` (Core Spotlight) | iOS 16; iOS 18 adds semantic search (`disableSemanticSearch`, ranked results, `userEngagedWithItem`). Finds items an app indexed, by meaning | Good for the Mac picker and the main app search. Cutling would have to index every snippet in Spotlight, which has a privacy cost (snippets visible to system search). From a keyboard extension: UNSURE | SDK `CoreSpotlight.framework/Headers/CSUserQuery.h` lines 8-60 |
| `IndexedEntity` and `indexAppEntities` (App Intents) | Puts app entities in Apple's semantic index so Siri can find them by meaning (WWDC26 382) | Possible for Siri and Spotlight. Does not insert text into another app. Optional extra | SDK `AppIntents.framework/Modules/AppIntents.swiftmodule/arm64e-apple-ios.swiftinterface` line 6207; F4 |
| `SpotlightSearchTool` | New in 27: a Foundation Models tool that searches Core Spotlight for the model | Heavy, needs Foundation Models, 2 to 5 s per answer. No | SDK `_CoreSpotlight_FoundationModels` swiftinterface; F3 |
| Writing Tools | Applies to text fields (`writingToolsBehavior` traits, lines 212-215). Rewrites a person's text; has no hook to choose our snippets | No | SDK `UIKit.framework/Headers/UITextInputTraits.h` lines 212-215 |
| "Apple Intelligence Predictions" | I found no public API with this name in the 27.2 headers (grep of UIKit, CoreSpotlight, AppIntents) | No | SDK grep |

## 7. Cost and place summary, per task

| Task | Where it works | Cost |
|---|---|---|
| Rank snippets for what is being typed | `NLEmbedding.sentenceEmbedding` on iOS 14+/macOS 11+ for de, en, es, fr, it, pt, zh-Hans; text match elsewhere | About 4 MB resident, 29 ms per typed phrase (Mac). Store snippet vectors (512 floats = 2 KB each, 1000 snippets about 2 MB) computed in the app |
| Same, better quality | `NLContextualEmbedding`, 27 + more languages, iOS 17+ | About 20 MB, 1.5 s load, 83 ms per query, may need a download. Main app/Mac only |
| Find dates, money, phone, address in a snippet | `DataDetector` iOS 26+, `NSDataDetector` before. Strong for en and ja, uneven for de, es, id | 1 to 13 ms |
| Find names in a snippet | Not available outside en/it (and unreliable in en). Foundation Models on Apple Intelligence devices (24 locales); or the person's contacts | 2 to 5 s per snippet, one-off at save time. Out-of-process memory |
| Suggest from inside the keyboard | Only the cheap path: precomputed vectors + `NLEmbedding` or text match | Fits in the 77 MB if loading adds under about 10 MB: measure on device |

## 8. Open items (not proved) and the spike that closes them

1. Does `SystemLanguageModel` respond inside a custom keyboard extension (with and without Full Access)? Build a throwaway keyboard target that calls `respond` once, on an iPhone 15 Pro or later, and log the error and `phys_footprint`. Until then the keyboard must not depend on it.
2. `supportedLanguages` on iOS 26.x and on an actual iPhone (this list is from a Mac).
3. Latency and battery on an iPhone; the numbers here are from an M-series Mac.
4. Sentence-embedding and contextual-embedding memory and load time inside the extension.
5. Disk size of the Foundation Models, `NLEmbedding`, and contextual-embedding assets.
6. Whether Core Spotlight queries are allowed from the keyboard extension.
