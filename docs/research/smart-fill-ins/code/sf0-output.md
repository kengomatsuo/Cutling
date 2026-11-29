# SF0 results, run on this Mac (macOS 27.2.1, 2026-11-29), test windows only

The probes read only a TextEdit window made for the run (`sf0-test-en.txt`, the research corpus's English message).
The shell that ran them already held Accessibility and Screen Recording, and a child process is attributed to it, so
every "granted" below is inherited: it shows what a process can do once a grant exists, not what the prompt looks like.

| # | Question | Answer | Evidence |
|---|---|---|---|
| 1 | Sandboxed and signed, Screen Recording granted: does `SCScreenshotManager` return another app's window? | **Yes**, on macOS 27.2.1. Signed with an Apple Development identity, `com.apple.security.app-sandbox` the only entitlement, hardened runtime, run as a bundle (`sandboxed: true`). Listed 22 windows in 38 ms, captured the window in 128 ms, and the picture is not blank. **Not shown:** an App Store or TestFlight signature, and a grant made through the prompt rather than inherited | `sf0-capture-probe.swift`, run with `PROBE_NOOCR=1` |
| 1b | Same, not sandboxed | Captured 1312x844 in 384 ms; Vision read the 5 lines, the order number and the address correctly | below |
| 5 | The finder on the corpus on the older detector | `NSDataDetector` path run on macOS 27 gives the same candidates as the newer detector, except the two gaps pinned in `Tests/FillInFinder/main.swift` (Indonesian address stops at "RT", Japanese landline missed). **Not run** on macOS 15 or iOS 17 themselves | `bash Tests/FillInFinder/run.sh` |
| 17 (W17) | Vision's first run | **238.6 s** for `RecognizeTextRequest` on the first call of a process while the Mac was at load 40 to 80 (the research measured 87 to 108 s on a quiet Mac). Later calls are fast | unsandboxed run below |
| 2, 3, 4, 6, 7, 8, 9, 10, 11, 12 | | **Not done.** 2 needs WhatsApp, Messages, Slack and Telegram accounts for tests; 3, 4 and 11 need the iPhone keyboard with Full Access on a device or the simulator through the device queue; 6 to 8 and 12 need the macOS prompts and a monthly cadence, which a grant inherited from the host cannot show; 9 needs the last sandboxed build installed beside the new one, signed with the Developer ID | |

```
sandboxed: false preflight: true
windows listed: 23 in 158 ms
window: sf0-test-en.txt (291.0, 216.0, 656.0, 422.0)
captured 1312x844 in 384 ms
recognised 5 lines in 238624 ms
  | sfO-test-en.txt v
  | Hi Bu Sari, this is Budi Santoso from PT Maju Jaya. Order #INV-2026-0042 (JNE tracking
  | 0012345678901) shipped to Jl. Jenderal Sudirman No. 12, Senayan, Jakarta 10270. Call me on +62
  | 812-3456-7890 or write to budi.santoso@example.co.id. Payment of Rp 1.500.000 is due 3 Dec 2026,
  | delivery next Friday at 3pm.

sandboxed: true preflight: true
windows listed: 22 in 38 ms
window: sf0-test-en.txt (291.0, 216.0, 656.0, 422.0)
captured 1312x844 in 128 ms
pixels non-blank: true
```
