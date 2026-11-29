# Feedback draft 07: Document the keyboard extension memory limit and let a keyboard read it

**Title:** Document the memory limit for custom keyboard extensions and expose the remaining headroom at runtime

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** My keyboard should not vanish and drop me back to the Apple keyboard in the middle of typing.

**What happens today.** No Apple document states how much memory a keyboard extension gets. When it goes over, the system kills it and switches to the system keyboard without telling the user why (Developer Forums thread 743534: on iOS 17+ keyboards are "silently killed and changed to the default keyboard"). Developers trade numbers in forums: about 30 MB in 2015 (Stack Overflow 33703247), "~30–48 MB" in 2026 (https://developer.apple.com/forums/thread/826851).

**Our case.** We measured Cutling's keyboard on the simulator and found the limit at 77 MB of phys_footprint (jetsam limit for `com.apple.keyboard-service`) on every iPhone we support. We cap the store at 5,000 text and 500 image snippets, draw thumbnails from disk, and keep a digest instead of the full store, all tuned against a number we had to find by crashing. If the limit differs on a device or OS version we didn't test, users lose the keyboard and we get no report (GUESS: the limit is the same across devices; we measured simulator iPhones only).

**Cost.** Users see a keyboard that disappears; developers ship guesses and lower limits than needed.

**Proposed change.**
1. Document the limit per device class in the custom keyboard guide.
2. Let the keyboard read its headroom, as `os_proc_available_memory()` already does for apps (whether it returns a useful value inside a keyboard extension is untested by us, GUESS).
3. Send keyboard jetsam events to the developer through MetricKit or Xcode Organizer, so they show up like crashes.

**Related.**
- https://developer.apple.com/forums/thread/826851
- Stack Overflow 33703247 (2015, ~30 MB)
