# Web fetches, 2026-11-29 (WebFetch extractions; the pages are JS shells to curl, so this is the extracted text)

## F1 forum thread 833575 "Using FoundationModels framework in Extensions" (Jun 2026)
URL: https://developer.apple.com/forums/thread/833575
DTS Engineer Ziqiao Chen (accepted answer): "The system language model (`SystemLanguageModel`) is not loaded into the app / extension's memory, and so using it doesn't count on the memory limit of your extension. If you are using your own on-device model, the model will be loaded to the memory of your app / extension, and so you will need to test if that is fine for your extension. Note that some extensions don't allow XPC due to privacy reason, and hence can't use a model via the Foundation Models framework."
OP follow-up asks whether the XPC limit covers SystemLanguageModel: unanswered. Keyboard extensions not mentioned.

## F2 forum thread 795044 "Memory Attribution for Foundation Models in iOS 26" (Jul 2025)
URL: https://developer.apple.com/forums/thread/795044
Apple Frameworks Engineer (accepted): "The on-device foundation model and the inference resources are managed centrally by the operating system and shared by all Apple Intelligence system features, so the increase to your app's memory usage will be very minimal." Parallel requests "will actually end up running serially on the Apple Neural Engine."

## F3 WWDC26 session 241 "What's new in the Foundation Models framework"
URL: https://developer.apple.com/videos/play/wwdc2026/241/
- on-device model rebuilt (2:34); contextSize example prints 8192 (2:46); tokenCount APIs came in 26.4
- image attachments in prompts (3:21); larger images cost more tokens and latency, no numbers given
- PrivateCloudComputeLanguageModel, 32,000-token window (4:20) -- NOT used by Cutling
- LanguageModel protocol, third-party models (6:46); BarcodeReaderTool, OCRTool, Spotlight search tool for local RAG (9:40); DynamicProfile (10:57); Evaluations framework (15:30); fm CLI (16:02); open source (17:55)
- Not covered in the talk: latency, memory, app extensions, supported languages, embeddings.

## F4 WWDC26 session 382 (Inside Apple Intelligence and Xcode)
URL: https://developer.apple.com/videos/play/wwdc2026/382/
- "Because Apple Intelligence has a datastore for entities: the semantic index. Siri can search not just based on keywords, but based on the meanings of words..." and "adopting the 'IndexedEntity' protocol. And then I call 'indexAppEntities'..." (App Intents chapter 0:26:47-0:43:24)
- Core AI: "a brand new framework ... the best way to bring and run models on-device in your apps" (1:01:20-1:13:46)
- Core ML and Natural Language not mentioned.

## F5 https://www.apple.com/apple-intelligence/ (fetched 2026-11-29)
- Devices: iPhone 15 Pro/Pro Max and later (16 series incl. 16e, 17 series incl. 17e, Air, 18 Pro/Max, Duo); iPad Pro and Air with M1+, iPad mini A17 Pro+; Macs M1+; Vision Pro M2+.
- Languages (Siri and device language): Chinese (Simplified), Chinese (Traditional), Danish, Dutch, English, French, German, Italian, Japanese, Korean, Norwegian, Portuguese, Spanish, Swedish, Turkish, Vietnamese. Footnote: "Some features may not be available in all regions or languages."
- Not in the list: Indonesian, Thai, Arabic, Russian, Hindi, Polish, Czech etc.

## F6 forum thread 806542 (search-result summary only, NOT fetched): a DTS answer said the token limit is a fixed 4096 -- this is the iOS 26.0-26.3 figure; contradicted for 27 by the SDK (see README).
## F7 forum thread 840737 (search-result summary only): SystemLanguageModel reportedly works in a widget extension; no official answer.
