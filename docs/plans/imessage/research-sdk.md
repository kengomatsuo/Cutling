# Messages.framework on the iOS 27.2 SDK

Read from the interface files in `iPhoneOS27.2.sdk/System/Library/Frameworks/Messages.framework/Headers/` on 2026-11-29.

## What an extension can put into a conversation (`MSConversation.h`)

| Call | Since | What happens |
|---|---|---|
| `insertText(_:completionHandler:)` | iOS 10 | Text goes into the Messages input field; the person sends it. |
| `insertAttachment(_:withAlternateFilename:completionHandler:)` | iOS 10 | A file URL (must be a file URL) is staged in the input field as an attachment. `alternateFilename` names it in the UI. |
| `insertSticker(_:completionHandler:)` | iOS 10 | An `MSSticker` goes into the input field. |
| `insertMessage(_:completionHandler:)` | iOS 10 | An interactive `MSMessage` (layout + URL) is staged; a later call replaces it. |
| `sendText` / `sendAttachment` / `sendSticker` / `sendMessage` | iOS 11 | Sends at once. Needs the app visible and a recent touch since launch or last send, else `MSMessageErrorCodeSendWithoutRecentInteraction` / `SendWhileNotVisible`. |

In `MSMessagesAppPresentationContextMedia` (launched over a photo or camera, iOS 12) `insertText`, `insertMessage`, and every `send…` fail with `MSMessageErrorCodeAPIUnavailableInPresentationContext`; `insertAttachment` only succeeds with an image type `MSSticker` accepts.

## The view controller (`MSMessagesAppViewController.h`)

- `presentationStyle`: `.compact` (keyboard area), `.expanded` (most of the screen), `.transcript` (iOS 11, a live layout in the transcript).
- `requestPresentationStyle(_:)` asks Messages to change it; `willTransitionToPresentationStyle` / `didTransitionToPresentationStyle` report it.
- `dismiss()` closes the app and brings back the keyboard.
- Lifecycle: `willBecomeActive(with:)`, `didBecomeActive(with:)`, `willResignActive(with:)`, `didResignActive(with:)`; `didStartSending`, `didCancelSending`, `didReceive`, `willSelect`/`didSelect`.

## What is new since iOS 17

- iOS 26: `messageTintColor`, `messageCornerRadius`, `invalidateMessageTintColor()` — only for the transcript presentation style (an interactive `MSMessage` balloon). Cutling sends plain text and pictures, so none of them apply.
- iOS 27: `MSUPIRequest` (India's UPI device validation, managed entitlement). Not relevant.
- Nothing else in the framework changed; insertion API is the iOS 10/11 API, so one code path runs from iOS 17 to iOS 27 with no availability checks.

## Choice for Cutling

- Text and filled fill-ins: `insertText`, so the person reviews and sends (as with the keyboard, which never sends).
- Images: `insertAttachment` with a file URL of the original bytes (GIF stays animated). Stickers (`MSSticker`) are capped in size and meant for peel-and-place; a cutling is a picture to send, so attachment is the right call. Whether a URL inside the App Group container is accepted, or must be copied to the extension's temporary directory first, is checked on the simulator.
