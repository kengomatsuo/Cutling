# Feedback draft 05: A supported way for a keyboard to open its own app, and come back

**Title:** Custom keyboards need a documented way to open their containing app, without Full Access, and return the user to the field they were typing in

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** While typing, I tap "Edit snippets" or "Unlock" on my keyboard, do it in the app, and get straight back to the message I was writing.

**What happens today.**
- `NSExtensionContext.open(_:completionHandler:)` is documented only for Today widgets ("A Today widget (and no other app extension type) can ask the system to open its containing app", App Extension Programming Guide).
- App Review confirmed to DTS that a keyboard *may* launch its containing app (https://developer.apple.com/forums/thread/812091), but the route DTS offers walks the responder chain to `UIApplication` and calls `open(_:)`, which is not documented API.
- Since iOS 26 that call fails without Full Access (`NSOSStatusErrorDomain` -54 from `_LSIsRequestAllowed`; same thread). DTS believes the change is intentional and asks for feedback where requiring Full Access "doesn't make sense".
- After the app opens, there is no way back except the small system back button at top left (same thread); FB22247647 tracks host identification, and DTS suggests filing the round trip as a goal (https://developer.apple.com/forums/thread/826851).

**Our case.** Cutling's keyboard has two links into its app: one to add or edit snippets, and one to the purchase screen when a free user reaches the limit (a keyboard cannot make In-App Purchases; open-access keyboards only take part "through the containing app"). For users without Full Access on iOS 26 and later, both links do nothing, so a user who wants to pay us has no path from the keyboard (GUESS that SwiftUI `Link` in an extension hits the same check; we see the documented failure for `open(_:)`).

**Cost.** Lost purchases, confusing dead buttons, and every keyboard relying on undocumented behaviour that has already changed once.

**Proposed API (one possible shape).**

```swift
extension UIInputViewController {
    /// Opens the keyboard's own containing app with a URL it registered.
    /// Allowed without Full Access: it starts only the keyboard's own app,
    /// and passes nothing from the host or the document.
    func openContainingApp(_ url: URL, completion: ((Bool) -> Void)? = nil)
}

extension UIApplication {   // in the containing app
    /// When launched by its keyboard, returns the user to the app and field
    /// they came from, without revealing which app that was.
    func returnToKeyboardHost()
}
```

The return call keeps the host's identity private, which DTS named as the concern with FB22247647.

**Related.**
- FB22247647 (identify host app, open), FB24570791 (keyboard microphone)
- https://developer.apple.com/forums/thread/812091
- https://developer.apple.com/forums/thread/826851
- https://developer.apple.com/forums/thread/843118
- App Store Review Guideline 4.4.1
