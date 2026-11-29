# Feedback draft 04: Let custom keyboards insert formatted text (and Genmoji)

**Title:** UITextDocumentProxy needs insertAttributedText so a keyboard can insert bold, links, lists and adaptive image glyphs

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** I saved an email signature with my name in bold and a link to my site, or a reply with a bulleted list. When I insert it from my snippet keyboard into Mail or Notes, I expect it to look the way I saved it.

**What happens today.** `UIKeyInput.insertText(_:)` takes a plain `String`. The host side has had `UITextInput.insertAttributedText(_:)` since iOS 12, `replaceRange(_:withAttributedText:)` since iOS 13 and `insertAdaptiveImageGlyph(_:replacementRange:)` since iOS 18, which the system keyboard uses for Genmoji. None is reachable from `UITextDocumentProxy` (iOS 27.2 SDK).

**Our case.** Cutling stores Formatted snippets (bold, italic, strikethrough, monospace, links). The keyboard types them as plain text, losing the formatting; a long press offers "Copy" to put the styled version on the pasteboard so the user can paste it, which needs Full Access and the paste steps from draft 01.

**Cost.** Formatting is silently dropped on the main path; keeping it costs Full Access and four extra steps, and overwrites the clipboard.

**Proposed API.**

```swift
extension UITextDocumentProxy {
    /// Whether the focused field keeps attributes (a rich UITextView), so the keyboard
    /// can choose between styled and plain insertion.
    var acceptsAttributedText: Bool { get }
    /// Forwards to the host's UITextInput.insertAttributedText(_:). Hosts that store
    /// plain text receive the string without attributes, as with paste today.
    func insertAttributedText(_ text: AttributedString)
}
```

Attributes could be limited to a safe set (font traits, links, lists, adaptive image glyphs), with no custom attributes or attachments of arbitrary data (GUESS at where Apple would draw the line). Like `insertText`, it only sends content into the field and reads nothing, so it needs no Full Access.

**Related.**
- iOS 27.2 SDK `UITextInput.h:262-271` (host-side attributed and adaptive-glyph insertion)
- https://developer.apple.com/forums/thread/759496 (Genmoji come from the system keyboard)
- Draft 01 (images), draft 03 (accepted types)
