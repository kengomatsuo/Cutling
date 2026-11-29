# Feedback draft 02: Let a keyboard without Full Access hand its own content to the user

**Title:** Keyboards without Full Access need a write-only way to place their own content (image or styled text) on the pasteboard or in the field

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** Many people keep Full Access off on third-party keyboards, as Apple's documentation encourages: without it "users know that keystrokes go only to the app that's currently using the keyboard". They still expect the keyboard's own content, a picture they saved in it or formatted text they wrote in it, to reach the field.

**What happens today.** Without Full Access a keyboard can read its containing app's shared container (Configuring open access for a custom keyboard: "reading is permitted"), so it has the user's own images and styled snippets in hand, but it cannot use `UIPasteboard` (App Extension Programming Guide: `UIPasteboard` is an open-access capability) and the proxy inserts plain text only. The content is there and cannot be delivered.

**Our case.** Cutling's keyboard shows the user's image snippets either way. Without Full Access, tapping one shows a "Full Access Required" toast; that is the only thing we can do. Guideline 4.4.1 says keyboards must "Remain functional without full network access and without requiring full access"; for image and formatted snippets, we can't.

**Cost.** Users must grant a permission that also lets a keyboard send keystrokes off the device, only so it can copy its own picture. That trades privacy for a feature that carries no privacy risk.

**Proposed API.** Either of:

1. Draft 01's `insertItemProvider(_:completion:)` allowed without Full Access (preferred: no pasteboard involved), or
2. a write-only pasteboard for keyboards without Full Access:

```swift
extension UIInputViewController {
    /// Places items on the general pasteboard. Available without Full Access:
    /// the keyboard can write but never read, so nothing leaves the field or the device.
    func copyToPasteboard(_ items: [NSItemProvider])
}
```

Writing cannot leak what the user typed or copied, so it fits the no-Full-Access promise. A system "Copied" banner would make it visible to the user (GUESS that Apple would want one).

**Attach before sending:** `clip-02-no-full-access.mp4` (about 26 s, iOS 27.2 simulator, Messages, Allow Full Access off): the same image key is tapped, "Full Access Required" shows, and nothing is inserted; a long-press on the field offers only AutoFill, no Paste.

**Related.**
- https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard
- https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/CustomKeyboard.html (open access list includes "Ability to use the UIPasteboard class")
- Draft 01 (insert images and files)
