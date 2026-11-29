# Feedback draft 01: Let custom keyboards insert images and files into the text field

**Title:** Custom keyboards need a way to insert an image, GIF or file at the insertion point, as the system keyboard does with stickers and Genmoji

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** I keep pictures I send again and again: a QR code for my payment details, a map of how to find my shop, a signature, a size chart, a GIF my friends know. I switch to my snippet keyboard, tap the picture, and expect it to appear in the message or email I'm writing, the way a sticker does from the Apple emoji keyboard.

**What happens today.** A custom keyboard can only insert text. `UITextDocumentProxy` adds nothing for content beyond `UIKeyInput.insertText(_:)`, and has not changed since iOS 13 (checked in the iOS 27.2 SDK, `UIInputViewController.h`). Apple's keyboard guide describes a keyboard's output as "an unattributed NSString object".

**Our case.** Cutling is a snippet keyboard that stores text and image snippets (PNG, JPEG, animated GIF, up to 500 images). Tapping an image key cannot insert it. With Full Access we write the image's original bytes to `UIPasteboard.general` under its own type identifier, show "Copied", and the person has to:

1. notice the toast,
2. long-press the text field,
3. find and tap Paste in the edit menu,
4. possibly answer a paste prompt in some hosts (GUESS: not observed in this research).

Without Full Access we can do nothing at all: the keyboard can read its own images from the App Group (read-only access is allowed), but has no channel to deliver them. Every large keyboard ships the same workaround: Gboard copies GIFs for the user to paste, iMore's Bitmoji guide says that outside Messages "you need to copy and paste it". People read it as the keyboard being broken (GUESS: from the design of the flow, not from a user count).

**Cost of the workaround.**
- Four steps instead of one tap, and a toast the user has to understand.
- It needs Full Access, which App Review Guideline 4.4.1 says a keyboard must work without, and which users are right to be wary of.
- It overwrites whatever the person had copied.
- Some hosts paste a GIF as one still frame.

**Apple already does this.** The system emoji keyboard enters "emoji, Memoji, and stickers... in messages and documents" (iPhone User Guide, iOS 27) and Genmoji, using host-side API (`UITextInput.insertAdaptiveImageGlyph(_:replacementRange:)`, `insertAttributedText(_:)`) that the proxy does not expose.

**Proposed API (one possible shape).** Android has shipped this since 7.1 as the Commit Content API (`EditorInfo.contentMimeTypes` plus `InputConnection.commitContent`), and Gboard and Google Messages use it. On iOS:

```swift
extension UITextDocumentProxy {
    /// UTTypes the focused field accepts, from the host's pasteConfiguration
    /// or its text view's attachment support. Empty when the field takes text only.
    var acceptedContentTypes: [UTType] { get }

    /// Inserts content at the insertion point as if the user had pasted it there,
    /// through the host's normal paste path. The system hands the data to the host
    /// directly; the keyboard learns nothing about the document beyond success.
    func insertItemProvider(_ provider: NSItemProvider,
                            completion: @escaping (Bool) -> Void)
}
```

- It goes through the host's existing paste handling (`UITextPasteDelegate`, `pasteConfiguration`), so apps that accept pasted images work with no change, and apps that don't simply refuse.
- It does not read the pasteboard or the document, so it can be allowed **without Full Access**: content flows only from the keyboard into the field the user is typing in, which is the guarantee no-Full-Access keyboards already make.
- A system-drawn confirmation or rate limit would stop a keyboard from flooding a field (GUESS that this would be wanted).

**Related.**
- Android Commit Content API: https://developer.android.com/develop/ui/views/touch-and-input/image-keyboard
- App Store Review Guideline 4.4.1 (keyboards must work without Full Access; must follow Sticker guidelines when they include images)
- No FB number found for this request in public threads; please treat it as the high-level goal (Quinn's advice in https://developer.apple.com/forums/thread/826851 to describe the goal, not the mechanism).

**Attach before sending:** `clip-01-image-copy-paste.mp4` (about 28 s, iOS 27.2 simulator, Messages): the keyboard's image key is tapped, "Copied" shows, the field is long-pressed, Paste is chosen and the image appears. No paste prompt appeared in Messages on the simulator, so step 4 stays a GUESS for other hosts. The same tap in Notes is not filmed.
