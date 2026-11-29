Source: https://developer.apple.com/forums/thread/794253 , read in Claude in Chrome (get_page_text) 2026-11-29. Thread "AXIsProcessTrusted returns true, but AXUIElementCopyAttributeValue fails with .cannotComplete", created Jul 2025, tags App Sandbox, Accessibility.

Question (JetForMe): a sandboxed LSUIElement app checks the frontmost process and reads the focused window's title with AXUIElementCopyAttributeValue(kAXFocusedWindowAttribute / kAXTitleAttribute). AXIsProcessTrusted() prints true, TCC row has auth_value 2, com.apple.security.accessibility entitlement set; the call returns .cannotComplete.

Accepted answer, Apple DTS Engineer (Quinn), Jul 2025, verbatim: "We do not support the Accessibility APIs in sandboxed apps. See Review functionality that is incompatible with App Sandbox. I'm not sure how this ever worked, but the behaviour you're currently seeing is correct."
Same reply: use CoreGraphics CGWindow.h instead; kCGWindowName is now only populated with the Screen Recording privilege.
