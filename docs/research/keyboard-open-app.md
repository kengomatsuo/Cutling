# Opening Cutling from the keyboard

Question: on the iPad in Safari the Add key's "Open Cutling" line sometimes does nothing on iOS 27.2 (the menu stays open, Cutling stays behind). Is the open route at fault, and is the responder-chain route to `UIApplication` a safe replacement?

## What the keyboard does today

`CutlingKeyboard/KeyboardViewController.swift` opens the app with SwiftUI `Link(destination: URL(string: "cutling://open")!)` (also `cutling://settings`, `cutling://unlock`). It calls neither `extensionContext.open` nor a responder-chain `UIApplication.open`. (The coordinator's note named `extensionContext`; the code does not use it.)

## Evidence from runs (iPad Air 13-inch and iPhone 18 Pro Max, iOS 27.2 simulators, `KeyboardJourneyUITests`)

A mistake to state first: for a stretch of this work the test builds went to the wrong derived-data folder, so several runs used the first build (the responder-chain route, no menu settle) and not the one they were meant to. The table lists only runs whose build is known.

| Keyboard route | Menu tap | Device | Open Cutling |
| --- | --- | --- | --- |
| Link (the code as committed) | quick tap | iPad | failed once: after 20 s the menu was still open with "Open Cutling" under the tap point, Cutling not in front (`t1796059199313-8a9a`, `kj_fail-open-cutling.png`); worked once (`t1796059199362-702d`) |
| Responder chain (written, then removed) | quick tap | iPad, iPhone | iPad worked in `t1796057800230-bb7b`, `t1796060087838-63a4`, `t1796059876009-0e1e` (that run stopped earlier); iPhone failed once, `t1796061142047-962a`: menu still open, Cutling not in front |
| Link | line's place held 0.5 s, then a 0.15 s press | iPad | worked in all 4 runs that reached it (`t1796061640133-5c47`, `t1796062429413-893a`, `t1796062812326-0ecc`, `t1796063167533-bae3`) |
| Link | same | iPhone | worked in all 5 runs that reached it |

Two runs submitted with the same command are merged by the device queue; the early "3 runs" of the Link route were 2.

What the failures show: the tap landed on the line (the log's tap point is the line's centre) and the menu stayed open. A line that had been activated closes its menu whether or not the open then succeeds, so a failed run is a tap the menu did not take, not an open that was refused. The same symptom appeared with the responder-chain route, and on a menu with no open route at all (the Copy line of a card's long-press menu on the iPhone, `t1796059875963-1c38`). The time between the Add tap and the Open Cutling tap was 0.62 s in the failing and the passing Link run alike.

Not shown: why a keyboard-process menu drops a tap now and then, and a log line of a failed attempt (the simulator's log did not keep that minute). 4 + 5 passes after the settle against 1 failure in 2 before it, on the Link route, is too few to call the settle a proved fix.

## Decision

- The route stays `Link`. The responder-chain code was written, run and removed: the same dropped tap showed with it, and its record without Full Access is the worse one (below). `CutlingKeyboard/KeyboardViewController.swift` is unchanged.
- The journey presses menu lines for 0.15 s once the line's place has held for 0.5 s (`tapKeyboardLabel`, and the Copy line of the formats step), instead of tapping after two equal reads.
- Without Full Access Cutling keeps the Open Cutling line, and the journey's last step now opens Cutling from Safari with Full Access off and asserts it comes to the front (simulator only; see the limits).

## Sources

- Apple Developer Forums, Activating a Container App from a Custom Keyboard Extension, https://developer.apple.com/forums/thread/812091 (read 2026-12-01). DTS: App Review confirmed that a keyboard may open its own containing app (guideline 4.4.1's "other apps" excludes it). The route DTS gives is walking the responder chain to the `UIApplication` and calling `open(_:options:completionHandler:)`; the thread never mentions `extensionContext.open`. A reply reports that from iOS 26 this call fails without Full Access (sandbox extension error, `NSOSStatusErrorDomain` -54) and worked on iOS 18; a DTS reply calls the change intentional, since sharing data with the app needs Full Access. No iOS 27 report in the thread.
- `docs/aso/apple-feedback/research.md` (same thread, and the clip `clip-05-open-app.mp4`): on the iOS 27.2 simulator with Full Access off, `Link` to `cutling://open` opened the app. So the `Link` route is the one with a recorded success without Full Access; the responder-chain call is the one reported to fail there on iOS 26.
- App Extension Programming Guide, Understand How an App Extension Works (archived): only a Today widget can use `NSExtensionContext open`; no other extension type is documented to.
- App Store Review Guidelines 4.4.1: a keyboard must work without Full Access and may not launch other apps besides Settings; DTS reads Cutling's own app as outside "other apps" (thread above).
- KeyboardKit (https://github.com/KeyboardKit/KeyboardKit, cloned 2026-12-01): its keyboard-side URL opening (`actionHandler.handle(.url(url))`, `deepLinks: .init(app: ...)`) is in its closed binary; the repository's `Demo/Keyboard/DemoMenu.swift` only calls it. No source showing which route it takes, so nothing is claimed about iOS 26 or 27 behaviour from KeyboardKit. `gh search code` was refused (account suspended), so no wider code search was run.

## Limits

- No iOS 26 or 27 device run: the simulator does not enforce the Full Access sandbox the forum thread describes, so the simulator test of Open Cutling without Full Access proves the menu and the link work there, not that a device without Full Access opens the app. Unproven on device.
- The drop of a tap in a keyboard menu is observed 2 times (Open Cutling on the iPad, Copy on the iPhone), not explained, and the 0.5 s hold is not proved to remove it; the runs after the change are listed in the report.

## Two more findings from the same runs (2026-12-01)

- Keyboard crash on restart: `t1796064221144-f875` ended with "Critical process CutlingKeyboard crashed"; the report (`~/Library/Logs/DiagnosticReports/CutlingKeyboard-2026-12-01-015254.ips`) is `EXC_BAD_ACCESS` in `-[_UITextDocumentInterface _controllerState]` under `needsInputModeSwitchKey`, called from `viewWillAppear` (`KeyboardViewController.swift:451`). The earlier fix moved the field reads to `viewDidAppear` but left this one. It now reads the last answer from the keyboard's own defaults in `viewWillAppear` and refreshes it in `viewDidAppear`.
- iPad keyboard visibly up with an empty accessibility tree (`t1796064221096-2900`, earlier `t1796059876009-0e1e`): the app's tree holds the system shortcut bar and empty containers where the keyboard's elements should be, and SpringBoard's tree holds only empty `inputView` nodes. No crash, no accessibility override in the keyboard (`AudioFeedbackInputView` sets none; the hosting controller is added in `viewDidLoad`). In the failing keyboard process the log shows only "Loading PDFKit" from `AXCommon`; the passing keyboard process of the next run also logs "Read Per-App on Init", so accessibility never started in the failing process. `AXAppAccessibility: Got a keyboard will change frame notification, but keyboard was not even present` appears in InputUI for passing and failing runs alike. Cause not found; not compared with Apple's keyboard under the same restart.
