# Feedback draft 06: Let custom keyboards appear in phone-number fields

**Title:** Allow a custom keyboard to opt in to UIKeyboardType.phonePad and .namePhonePad fields instead of always being replaced by the system keypad

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** I saved my work number, my partner's number and a customer's number in my snippet keyboard. When a form asks for a phone number, that is exactly when I want them.

**What happens today.** "Your custom keyboard is also ineligible to type into so-called phone pad objects" (`UIKeyboardTypePhonePad`, `UIKeyboardTypeNamePhonePad`); "the system temporarily replaces your keyboard with the appropriate, standard system keyboard" (App Extension Programming Guide, Custom Keyboard). The system keypad has no way to switch back.

**Our case.** Cutling can mark snippets to show first in phone fields (it reads `keyboardType` and `textContentType == .telephoneNumber`). In `.phonePad` fields the keyboard never appears, so the feature works only in fields that use `.numberPad` or a text keyboard for phone numbers. Our users copy the number in the Cutling app and paste it by hand instead.

**Cost.** The one field where a saved number helps most is the one field a keyboard can't reach.

**Proposed API.** An Info.plist key in the keyboard extension, for example `SupportsPhonePadFields = YES`, after which the system shows the custom keyboard in phone pad fields with its own keypad and the globe key available, as it does for `.numberPad`. The keyboard must still offer digits (App Review can require it, as 4.4.1 requires typed input). Secure text fields stay excluded: this request is not about passwords.

**Related.**
- https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/CustomKeyboard.html ("System Keyboard Features Unavailable to Custom Keyboards")
- No public FB number found (GUESS: others have filed it).
