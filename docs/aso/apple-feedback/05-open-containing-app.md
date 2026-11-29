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

**Our case.** Cutling's keyboard has two links into its app: one to add or edit snippets, and one to the purchase screen when a free user reaches the limit (a keyboard cannot make In-App Purchases; open-access keyboards only take part "through the containing app"). We tested a SwiftUI `Link` in the keyboard with Full Access off on the iOS 27.2 simulator: it opened our app (see the clip). So the failure the forum thread reports for `open(_:)` through the responder chain did not show for `Link` in that test (not tried on a device or on iOS 26). The request stands: `Link` from a keyboard is itself undocumented for extensions, and there is no supported way back.

**Cost.** Every keyboard relies on undocumented behaviour that has already changed once (the `open(_:)` failure), and on a device without Full Access a user who wants to pay may meet it.

**Attach before sending:** `clip-05-open-app.mp4` (about 10 s, iOS 27.2 simulator, Messages, Allow Full Access off): the open arrow on the keyboard's top bar is tapped and Cutling opens on its grid, with only the small "Messages" back link at top left to return.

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
