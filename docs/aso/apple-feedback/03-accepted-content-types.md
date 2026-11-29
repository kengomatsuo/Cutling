# Feedback draft 03: Tell the keyboard what the focused field accepts

**Title:** UITextDocumentProxy should expose the content types the focused field accepts (images, rich text, plain text only)

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** If I'm typing in a field that can't take a picture, such as a search box or a Wi-Fi password sheet, I don't want my keyboard to offer me pictures that won't work. In a field that can, I want them first.

**What happens today.** A host declares what it accepts through `UIPasteConfiguration.acceptableTypeIdentifiers` (UIKit, iOS 11) and, for Genmoji, `UITextInput.supportsAdaptiveImageGlyph` (iOS 18). The system keyboard can use these; the proxy forwards neither. A custom keyboard sees only the text traits (`keyboardType`, `textContentType`, `returnKeyType` and others).

**Our case.** Cutling's keyboard already adapts to the field: it puts phone-number snippets first on phone fields and blocks non-ASCII snippets in ASCII-only fields. For images it is blind. We copy an image, the user goes to paste, and in a plain-text field nothing happens or only a file name appears. We cannot tell the user beforehand, and we cannot hide image keys where they're useless.

**Cost.** Failed pastes look like Cutling failing, and the keyboard fills space with keys the field can't use.

**Proposed API.**

```swift
extension UITextDocumentProxy {
    /// Types the field accepts beyond plain text (for example .image, .gif, .rtf, .png),
    /// taken from the host's pasteConfiguration. Empty for text-only fields.
    var acceptedContentTypes: [UTType] { get }
    /// Mirrors UITextInput.supportsAdaptiveImageGlyph.
    var supportsAdaptiveImageGlyph: Bool { get }
}
```

It reveals only what kind of field this is, the same class of fact as `keyboardType`, nothing about the document or the app. Android ships this as `EditorInfo.contentMimeTypes`, which keyboards read to show only content the editor accepts.

Useful on its own (with today's pasteboard workaround) and needed by draft 01.

**Related.**
- iOS 27.2 SDK: `UIPasteConfiguration.h:18`, `UITextInput.h:262`, `UIInputViewController.h` (no such property)
- https://developer.android.com/develop/ui/views/touch-and-input/image-keyboard
