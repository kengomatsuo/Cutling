# Programmable cutlings (ASG156): snippets that think

Nothing here is built yet. This is the design that goes to the owner. The build starts when he says yes.

A cutling can already hold blanks, dates, the clipboard and counters (`docs/fill-ins.md`). 2.0 adds three tokens.

1. **Shortcut result**: runs one of the person's Shortcuts and types what it returns. That might be a tracking status, today's rate or the next free slot in the calendar.
2. **If / Otherwise / End If**: text that is typed only when a condition holds. A condition reads a blank, a Shortcut result, the weekday or the time.
3. **Lookup table**: a value picked by another value. Courier JNE gives the JNE tracking link, plan Pro gives "Rp 99.000".

The words are Shortcuts' own. Apple's Shortcuts app says *If*, *Otherwise* and *End If*, and its people already know them.

## What each platform allows (read from the SDKs, 2026-11-29)

| Fact | Source |
|---|---|
| iOS 27.2 SDK has no API that runs a person's shortcut and returns its output to an app or extension. | `AppIntents.swiftinterface`, `Intents` headers in `iPhoneOS27.2.sdk`, grep for run/shortcut/workflow |
| `RunSystemShortcutIntent(shortcut:)` (iOS 27) returns `Never` and works only behind a widget's `Button(intent:)`. `SystemShortcut` has no public initializer. | `AppIntents.swiftinterface` lines 7750-7775, 9225-9260; `app-intents-whats-new-27/references/system-shortcuts.md` |
| App Review 4.4.1: a keyboard must not launch other apps besides Settings and must work without Full Access. | `docs/developer_apple_com_app-store_review_guidelines_.txt` |
| Without Full Access, a keyboard can read the App Group but not write to it. | `docs/research/smarter-typing.md` (Apple's Open Access page) |
| macOS: `Shortcuts Events` has `run shortcut … with input …`, which returns "the result of the shortcut", in access group `com.apple.shortcuts.run`. A sandboxed app can reach it with `com.apple.security.scripting-targets` → `com.apple.shortcuts.events: [com.apple.shortcuts.run]`. It runs in the background and doesn't open the Shortcuts app. | `sdef "/System/Library/CoreServices/Shortcuts Events.app"` on this Mac (macOS 27.2) |
| **Proved on this Mac (macOS 27.2):** an ad-hoc-signed app with only `app-sandbox` and that scripting-targets entitlement ran a test shortcut through `NSAppleScript` and read back its text (`Rate EUR`, one-item list, no error, 5.9 s first run). Unsandboxed Apple Events took 0.5 s warm, and `shortcuts run` took 28 s cold and 0.25 s warm. The forum reports of a nil result (prior-art.md) match a cold first call returning `missing value`, so the runner retries once and reads the list's items. | `scratchpad/sc/SBTest.app` test, 2026-11-29 |
| Listing the person's shortcuts through Shortcuts Events took 4.5 s cold on this Mac. | `osascript -e 'tell application "Shortcuts Events" to get name of every shortcut'` |
| The App Store `Cutling` target is sandboxed; `Cutling (Direct)` is not. | `ENABLE_APP_SANDBOX` in `project.pbxproj` |
| iOS 17+ personal automations, including "App is opened" and "Time of Day", can run immediately without asking. | [Cassinelli](https://matthewcassinelli.com/automations-run-immediately-shortcuts-notifications/), [Apple guide](https://support.apple.com/guide/shortcuts/apd690170742/ios) |
| iOS: `shortcuts://x-callback-url/run-shortcut?name=…&input=text&text=…&x-success=…` runs a shortcut and calls back with its text output in `result`. `x-error` carries `errorMessage`. | Apple's Shortcuts guide (`prior-art.md`) |
| No competitor runs a Shortcut from an iOS keyboard. TextExpander's Mac script snippets time out at 5 s by default (28 s at most) and offer Optional and Conditional Sections as fill-ins. Alfred and Keyboard Maestro type a Shortcut's output on the Mac through workflows. Snippety claims `{@if}` conditionals. | `prior-art.md` |
| App Review: Apple "rarely approves" temporary-exception entitlements. `scripting-targets` is not one: it's the sandbox's own key for a named access group. No shipped App Store app using it was found, so this is the one review risk. | `prior-art.md` |

## How a Shortcut result gets its value, per place

The root idea is that every Shortcut result has a **latest value** on the device. Places that can run the shortcut refresh that value first. Places that can't, type the latest value with its age.

| Place | What happens | Fresh? |
|---|---|---|
| **Mac picker (both builds)** | Runs the shortcut live through Shortcuts Events, with the blank it reads from as input. The result fills in a second or two later, after the blanks it reads from are filled. The first run shows macOS's own "Cutling wants to control Shortcuts Events" question. | Live |
| **iPhone and iPad app** (tap a card) | Opens Shortcuts by x-callback-url. The shortcut runs, and Shortcuts returns to Cutling with the result. The hop to Shortcuts is visible for about a second. | Live |
| **Keyboard** | Can't open Shortcuts (4.4.1). Types the latest value and shows its age on the key ("12 min ago"). A value older than the blank's freshness limit (one hour unless set) is offered as a key but doesn't fill. With no value, it behaves as an ordinary blank you type into. | Latest |
| **Share and Action extensions** | Same as the keyboard: neither can open another app. | Latest |
| **Siri and Shortcuts actions** (Copy Cutling, Get Cutling Text) | Use the latest value. A shortcut that wants a fresh one runs the other shortcut first and hands it in (below). | Latest |

**Keeping it fresh on iPhone: the "Update Cutling Value" action.** This is a new App Intent that runs in the background without opening Cutling. It takes a name and text and stores them as that Shortcut result's latest value. The editor shows how to put it at the end of the shortcut and run it from an automation, for example when WhatsApp opens or every morning at 8. The keyboard then always has today's rate, and the person never sees Cutling run.

A Shortcut result that takes an input (tracking status for *this* order) can only be fresh where it runs live (Mac, iPhone app). In the keyboard it's offered from the latest result for that same input, or typed by hand.

What a result is: text, trimmed of its last line break and cut at 2,000 characters. A run that takes longer than 20 seconds, fails or returns nothing leaves the blank for the person to type, with one line saying so. Results stay on the device in the App Group (`ShortcutResults.json`), keyed by shortcut name and input, and never sync. Sending another device's calendar or balance through iCloud is the person's call, not ours.

## Tokens (stored marked, like every fill-in)

```
{shortcut name="Today's rate" input="Currency" fresh="1h"}
{#if Plan is "Pro"} … {:else if day is weekend} … {:else} … {/if}
{#lookup Courier: JNE = https://jne.co.id/track | J&T = https://jet.co.id/track | * = our tracking page}
```

- Every new token starts with `#`, `:`, `/` or carries `="…"`. None of those is a label, so a 1.6 device reading a 2.0 cutling shows the token as plain text instead of a fake blank called "if Plan is Pro".
- Conditions: `is`, `is not`, `contains`, `is empty`, `is not empty`. A condition reads a blank, a Shortcut result, `day is weekday|weekend|Monday…`, or `time before 12:00` / `time after 17:00`. Conditions can nest.
- A lookup's keys become the choices of the blank it reads, so `{Courier}` offers JNE and J&T without being written twice. `*` is the row used when nothing matches. A lookup token may run to 4,000 characters. Every other token stays at 120.
- The editor never shows this syntax. It shows pills: a Shortcuts-coloured **Shortcut result** pill, **If Plan is Pro** / **Otherwise** / **End If** pills, and a **Courier → Lookup (3)** pill. Tapping a pill opens its sheet: the shortcut picker, the condition builder, or the two-column table.

## What fails where (to tell the owner)

- **Keyboard and extensions never run a shortcut.** That's Apple's rule, not ours. Results there are as fresh as the last run or the last "Update Cutling Value".
- **iPhone app runs jump to Shortcuts and back.** It's the only way iOS gives a result back. macOS has no hop.
- **The Mac's first run asks for permission** (Automation → Shortcuts Events). If the person says no, every Shortcut result on the Mac becomes a blank you type, and Settings explains how to turn it back on.
- **A Mac on 1.6 reading 2.0 cutlings through iCloud** shows the new tokens as text until it updates.
- **No network in the keyboard without Full Access** doesn't matter here: the keyboard never fetches anything itself.

## Build plan (after yes)

1. `Placeholders`: parse the three tokens into a tree (branches, lookups, shortcut results). Rendering and chunks take a `results` map. Tests in `Tests/Placeholders`.
2. `ShortcutResults` (Foundation, App Group): the latest value per name and input, its date, and the freshness check.
3. Runners: `ShortcutRunner` on macOS (Apple Events to Shortcuts Events, scripting-targets entitlement, `NSAppleEventsUsageDescription`), on iOS app (x-callback with a `cutling://shortcut-result` handler), and none in extensions.
4. `UpdateCutlingValueIntent` (background mode) beside the other intents.
5. Fill-in surfaces: Mac picker (running state, Tab-able result), iPhone `FillInForm`, keyboard bar and keys with age, share/action.
6. Editor: insert menu entries, pills, three sheets, on iOS and Mac.
7. Check on simulators through the device queue and on the Mac, with a test shortcut, then commit only these paths.
