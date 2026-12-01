# Making Cutling's UI test walk fast

Researched 2026-11-30. Every source named here is saved under `docs/research/fast-ui-tests/sources/`, and `docs/research/fast-ui-tests/notes.md` maps each one to what we take from it. A claim without a saved source is marked UNSURE. Evidence only; the decision is the owner's.

Two things to know before reading:

- `gh` answers HTTP 403 "Your account was suspended" for every call. Project liveness below was read from the same public GitHub API without a token (`sources/repos-liveness.txt`). The GitHub account needs the owner's attention.
- I did not find a published account of how Grammarly, Gboard or SwiftKey test their iOS keyboards. Searches returned nothing primary. Stage 5 says what could be found.

## What the numbers say first

The one keyboard test in the brief took 492 s. Its parts add to 303 s: 93 counting keys, 62 "Find the Target Application", 57 existence polling, 55 Settings, 36 relaunches. The same logs show 26 test cases totalling 4,717 s, and 24 of them run over 200 s (`sources/local-cutling-test-analysis.txt`). So the cost sits in the keyboard tests, and inside them in how the test looks at the screen, not in the app.

Two facts about the machine change how to read every timing:

- This Mac has 8 cores and 16 GB. When I looked, its load average was 65 to 83, `swift-frontend`, `tsc` and other sessions took most of the CPU, and swap was 8.66 of 9.2 GB used (`sources/local-load-snapshot.txt`, `sources/local-memory-measure.txt`). The 492 s test may have been measured on this. Nothing in the logs says what it costs on a quiet Mac. UNSURE, and cheap to settle (step 0 of the plan).
- The queue's iPhone simulator is carrying 13.8 GB of app-group data for Cutling: 1,720 entries in `Images`, the largest 9.46 MB PNGs, with entries written at 15:13 and 15:17 today (`sources/local-sim-appgroup-size.txt`). `KeyboardTestSupport.swift` itself says that with 5,500 cutlings in the store every query of the app's UI takes many seconds. Whether the `-FILLIN_TEST` style seeds clear that Images folder before each test is UNSURE.

The suite is also not what "about 100 XCUITests" suggests. There are 193 `func test` in 54 files. 72 of them sit in film, capture and clip classes (Promo*, RevampFilm, AppleFeedbackClips, TryItFrame, Keyboard*Compare, KeyboardPressFeel, KeyboardColdLaunch, and similar). They exist to produce videos and store frames, not to pass or fail. The files hold 844 `sleep()` calls totalling 1,602 s if each ran once, 138 `launch()` calls and 91 `terminate()` calls.

## 1. Scheduling across simulators

What Apple provides:

- `xcodebuild` can run tests in parallel on clone simulators: `-parallel-testing-enabled`, `-parallel-testing-worker-count N`, `-maximum-parallel-testing-workers N`, and `-parallelize-tests-among-destinations` to spread classes over several named destinations (`sources/xcodebuild-man.txt`). WWDC19 session 413 shows turning it on for a UI test target "to run a lot faster" on multiple clone simulators (`sources/wwdc19-413.txt`).
- In an `.xctestrun` file the switch is `ParallelizationEnabled` per test target, next to `OnlyTestIdentifiers`, `SkipTestIdentifiers` and `UITargetAppCommandLineArguments` (`sources/xctestrun-man.txt`). `scripts/ui-test.sh` already runs from an xctestrun with `-parallel-testing-enabled NO`.
- `-only-testing` and `-skip-testing` take an `@file` of identifiers, and `-testPlan` picks a test plan (`sources/xcodebuild-man.txt`). So the walk, the films and the keyboard set can be three selections of one build, with no rebuild.

What the large teams say:

- Xcode hands out whole classes, not methods. All tests of a class run on one simulator. Grab measured the imbalance this causes and splits classes to cure it (`sources/grab-imbalance.txt`). For Cutling this matters: `KeyboardBarUITests` has 6 tests that took 2,343 s together in the logs, so as one class it would hold about 2,300 s of wall time on its own.
- Square's XCKnife balances shards from timing history and works at class level (`sources/square-xcknife.txt`), 30% faster CI on their largest project. Last push 2024-05, 74 stars, Apache-2.0. Take the idea (a timing table feeding `-only-testing` lists), not the tool, which was written around xctool.
- LinkedIn's Bluepill exists because 2,000 UI tests would have taken about 15 hours on one simulator (`sources/linkedin-bluepill-blog.txt`). The repo now lives at MobileNativeFoundation/bluepill, BSD-2-Clause, 3,203 stars, last push 2024-08-12; its README defaults to iOS 13.3 and four simulators (`sources/bluepill-readme.md`). It predates Xcode's own clones. Reject: its value is now inside `xcodebuild`.
- Tuist's sharding makes a plan on a server and gives each CI runner a shard index (`sources/tuist-sharding.txt`). It needs their service. Reject; the idea is the same as XCKnife.
- fastlane `scan` only forwards the same xcodebuild flags (`concurrent_workers`, `max_concurrent_simulators`, `xctestrun`) (`sources/scan-options.rb`). Nothing to add.

How many simulators fit on 16 GB: there is no Apple number. What exists is anecdote:

- An M1 Pro 16 GB owner says the iOS 26 simulator "consumes all available memory"; Apple asked for a Feedback report and gave no figure (`sources/forum-787337.txt`).
- Owners of 16 GB Macs report swap climbing to 12 GB with Xcode 27 beta 2 (`sources/forum-836196.txt`); that thread is about Device Hub, not parallel testing.
- Here two simulators are already booted all day (the queue's SIMS = 2, set by the owner on 2026-11-11, `sources/device-queue-limits.ts`) and the Mac already swaps. A third or fourth clone is not safe to assume. It has to be measured with `vm_stat` and `sysctl vm.swapusage` while a clone run goes.

Conflicting evidence that decides nothing yet: an Apple engineer wrote in 2023 that UI tests run on one device at a time, while the reporter showed his Intel machine running them on clones (`sources/forum-733374.txt`). Xcode 27.0 lists a known issue where parallel clones run but do not show in Device Hub (`sources/forum-844485.txt`, `sources/apple-xcode-27-release-notes.md`). Whether Xcode 27.2 on this Mac clones an iPhone for UI tests when the destination is a booted device is UNSURE. One experiment answers it: run two classes with `-parallel-testing-enabled YES -parallel-testing-worker-count 2` and count the devices in `xcrun simctl list` and in `~/Library/Developer/XCTestDevices` (empty right now).

The device queue says "no clones". That is a house rule of the queue, not an Xcode limit. A clone is a third simulator and each is a boot of a 19 GB device directory on a disk that is 86% full; whether `simctl clone` uses copy-on-write is UNSURE (not found in the man text). A second route needs no clones: the queue already has an iPhone and an iPad seat. Classes that are not layout-specific could run on both at once with `-parallelize-tests-among-destinations`, if the tests do not assume iPhone. The tests with the keyboard are written for iPhone (Cutling's iPad run is a separate job), so this halves only the plain tests. UNSURE until tried.

## 2. Device state without a Settings walk

Today `addCutlingKeyboardInSettings()` walks General, Keyboard, Keyboards, Add New Keyboard, Cutling, Allow Full Access, and costs about 55 s once per test process. `ui-test.sh` runs one process per class, so every keyboard class pays it.

Findings:

- `ui-test.sh` already writes `AppleKeyboards` in the global preferences. The keyboard list is not what needs the walk. My read of the queue's iPhone 18 Pro Max shows the key holds `en_US@sw=QWERTY;hw=Automatic` and `com.matsuokengo.Cutling.CutlingKeyboard` (`sources/local-sim-fullaccess-tcc.txt`).
- Full Access is stored as two rows in the simulator's `Library/TCC/TCC.db`: service `kTCCServiceKeyboardNetwork`, client `com.matsuokengo.Cutling` and client `com.matsuokengo.Cutling.CutlingKeyboard`, `auth_value` 2, `auth_reason` 4 (same file). Apple's text says the person turns "Allow Full Access" on in Settings (`sources/apple-open-access-keyboard.txt`); the TCC rows are what that switch leaves.
- `simctl privacy` has no keyboard service. Its list is calendar, contacts, location, photos, media-library, microphone, motion, reminders, siri (`sources/simctl-help.txt`). Appium's current simulator code also leaves keyboard-network out of its supported services (`sources/appium-ios-simulator-permissions.ts`). So it is a custom insert.
- There is prior art for writing TCC rows directly. Wix's AppleSimulatorUtils opens the simulator's `TCC/TCC.db` and runs `DELETE` then `INSERT INTO access (service, client, client_type, auth_value, auth_reason, auth_version, flags)` (`sources/applesimutils-SetServicePermission.m.txt`), and its README says setting permissions "restarts SpringBoard for the changes to take effect" (`sources/applesimutils-README.md`). Appium's list of services it restarts after a change includes `com.apple.tccd` (`sources/appium-ios-simulator-settings.ts`). AppleSimulatorUtils: 687 stars, last push 2025-06-18, license NOASSERTION. Appium's `appium-ios-simulator` is archived and has moved into the appium repo (last push 2026-09-29, archived true); the TCC logic is the same.
- What I could not confirm: whether iOS 27.2's `tccd` reads a row inserted behind its back, with or without `launchctl stop com.apple.tccd` or a reboot, and whether the keyboard process then sees Full Access. UNSURE. Test: shut the simulator down, `sqlite3 TCC.db "INSERT ..."` with the columns of the existing rows, boot, open a field on Cutling and see whether the keyboard's Full Access line is gone. This is half a day at most.
- The better route if the insert is accepted: build a golden simulator once (keyboard added, Full Access on, English locale, Cutling installed), then give every class a `simctl clone` of it, or `simctl erase` plus a restore of the golden's `data/`. `simctl` has `clone`, `erase`, `get_app_container`, `pbcopy`, `launch --terminate-running-process` (`sources/simctl-help.txt`, `sources/simctl-help2.txt`). It also removes the stale 13.8 GB store. The cost of clone on a 19 GB device is UNSURE; the golden has to be small.
- The globe-key switching: the plist holds `KeyboardLastUsed` and `KeyboardLastUsedForLanguage` set to the Cutling keyboard on the queue's simulator, and `KeyboardTestSupport.swift` already notes that a field that comes up on Cutling counts as a keyboard. Writing those two keys (domain `com.apple.keyboard.preferences`, which `ui-test.sh` already writes to) before a test should make the field open on Cutling without holding the globe. The tests that are about switching still hold the globe. UNSURE whether iOS 27 honours the key after a SpringBoard restart.
- Seeding data: Cutling already seeds through launch arguments (`-FILLIN_TEST`, `-PROMO_SEED`, `-STRESS_TEST`, `-hasCompletedSetup YES`). The keyboard walk instead opens the in-app setup guide and clicks to its Try It page. A launch argument that opens the Try It field directly would skip that walk; this is app code, no research source needed. `xctestrun` lets the same arguments be set per target (`UITargetAppCommandLineArguments`, `sources/xctestrun-man.txt`).
- Pasteboard: `simctl pbcopy` exists (`sources/simctl-help2.txt`).
- One warning from Apple's forums, device-only: on physical iOS 27 devices, `typeText` drops characters since Xcode 27 GA because `testmanagerd` falls back to a virtual hardware keyboard (`sources/forum-849249.txt`). Simulators are not mentioned. Cutling's `ui-test.sh` already turns off `AutomaticMinimizationEnabled` and `HardwareKeyboardLastSeen` for the same family of cause.

## 3. Making each test fast

Snapshot cost and queries:

- Appium's own troubleshooting says the same thing the Cutling logs show: an element lookup or page source needs a snapshot of the whole accessibility hierarchy with all attributes, which is slow when the tree has hundreds of elements, and the fixes are a smaller tree, `snapshotMaxDepth`, `snapshotMaxChildren`, native predicates instead of XPath, and fewer lookups (`sources/appium-wda-slowness.md`, `sources/appium-settings.md`: default depth 50, range 1 to 62, "Lower values can help speed up source retrieval").
- The Cutling keyboard shows every key as an element, so the tree behind `app.keys.count` is large. The log lines `Find the Target Application 'com.matsuokengo.Cutling'` repeat about once a second (`KeyboardBarUITests/test.log`, t = 269.9 s to 279.5 s), which is one snapshot per poll of `waitForExistence`. `openKeyboardTestField` loops up to 20 times, each pass taking `app.keyboards.firstMatch.exists` and a whole `app.snapshot()` through `cutlingKeys`.
- Apple's XCUITest API gives no way to limit snapshot depth for tests we own; WDA gets it by calling a private client (`snapshotMaxDepth` in `sources/wda-fbconfiguration.h.txt`). Using private API is the house's call. UNSURE whether it works on iOS 27.2.
- What the tests can do with public API: take one `app.snapshot()` per decision and read everything from that value (the `cutlingKeys(tree:)` helper already accepts one), and never use `.count` on `app.keys` or other broad queries. A test also does not need to ask whether the keyboard is up many times if the host app tells it: a 1-point staticText whose label the host sets from the keyboard-frame notification would be one cheap, identifier-scoped lookup. UNSURE how much cheaper an identifier lookup is than a full snapshot under XCUITest; Appium says native predicates beat XPath, not by how much. Measure on the 93 s block.
- The tree can be made smaller from our side: the keyboard extension already reads a per-run seed. During a test run it could mark purely decorative views as non-accessibility elements. App code, UNSURE of the gain.

Idle and animation waits:

- `AnimationIdleWait.swift` is the same swizzle Appium's WebDriverAgent uses on `XCUIApplicationProcess` (`sources/wda-quiescence.m.txt`). WDA also puts a limit on the wait: `waitForIdleTimeout` 10 s and `animationCoolOffTimeout` 2 s, either set to 0 to disable (`sources/wda-fbconfiguration.h.txt`, `sources/appium-settings.md`). Cutling keeps the run-loop wait at Xcode's own length (its comment says 60 s). Bounding it at 5 to 10 s would cap one failure mode. How often the logs hit the 60 s is UNSURE; it needs a grep of the `waitForQuiescence` time in `test.log`.
- Appium turns on Reduce Motion in the simulator (`com.apple.Accessibility`, `ReduceMotionEnabled` 1) and calls it a flakiness measure (`sources/appium-ios-simulator-settings.ts`, `sources/appium-capabilities.md`). Cheap to set in `ui-test.sh` for the behaviour walk only: the films need the real motion. Whether it shortens iOS 27's Liquid Glass match animations is UNSURE.

Launch cost:

- Apple's doc: `launch()` terminates a running app first; `activate()` "doesn't terminate the existing instance" (`sources/apple-xcuiapplication-launch.json`, `sources/apple-xcuiapplication-activate.json`). The tests call `launch()` 138 times; the 36 s on relaunches in the measured test is the price. A test that only needs the app in front can `activate()`. A test that needs fresh state needs a launch.
- Fixed sleeps: 844 `sleep()` calls, 1,602 s if each ran once. `PromoTakesUITests` alone has 226 s. The film files are the bulk, but `UnlockUITests` and `PictureShareUITests` hold 59 s each, `FillInUITests` and the keyboard support add more. Replace the ones in behaviour tests with waits for an element.
- `ui-test.sh` records the whole run with `simctl io recordVideo --codec h264`; the `KeyboardBarUITests` run left a 526,052,865-byte `run.mp4`. Recording takes CPU on a Mac that is already at load 65 or more. Whether that is a large part of the cost is UNSURE; making it opt-in is one line.
- One `xcodebuild test-without-building` per class pays the runner start for every class; one call with several `-only-testing` ids (or an `@file`) pays it once. The cost per start is UNSURE (the logs hold the timestamps to compute it: gap between process start and the first `Test Suite 'Selected tests' started`).

## 4. In-process options, and which tests should not be UI tests

The in-process frameworks, with what they cannot do for Cutling:

| Tool | Facts | For Cutling |
|---|---|---|
| EarlGrey 2 (google/EarlGrey, earlgrey2 branch) | Apache-2.0, 5,704 stars, last push 2026-11-25. Combines EarlGrey with XCUITest, runs as a UI Testing target, reaches the app through eDistantObject (`sources/earlgrey2-readme.md`). | Reject for the keyboard: still XCUITest out of process; the keyboard is another process. No saving found. |
| Detox (wix/Detox) | MIT, 12,058 stars, last push 2026-11-19. JavaScript tests for React Native apps; "built from the ground up" for them (`sources/detox-readme.md`). | Reject: Cutling is native Swift. |
| KIF (kif-framework/KIF) | 6,247 stars, last push 2026-10-20, licence NOASSERTION. Drives the UI from a unit-test target inside the app (`sources/kiF-readme.md`). | The app's own screens could be driven in-process. Cannot see the keyboard, which runs "in an isolated process" (`sources/apple-creating-custom-keyboard.txt`). Take only if the app screens alone are slow; they are not. |
| ViewInspector (nalexn) | MIT, 2,642 stars, last push 2026-10-15. Unit-tests SwiftUI views (`sources/ViewInspector-README.md`). | Fits the grid, editor form and Text page checks that only read what a view shows. |
| swift-snapshot-testing (pointfreeco) | MIT, 4,401 stars, last push 2026-10-21. Reference images must be taken on the same simulator (`sources/swift-snapshot-testing-README.md`). | Fits `GridLayoutUITests`, `PreviewPillsUITests`, `StressUITests`: layout at sizes and in light and dark, with no driver. |

There is no unit-test target. `CLAUDE.md` says "no unit test suite exists"; `Cutling.xcodeproj` has only `CutlingUITests`. The 25 folders under `Tests/` are `main.swift` plus `run.sh` scripts compiled by hand, not XCTest. Apple's own testing pyramid is the argument for a base layer: unit tests "short, simple, and run very quickly", UI tests at the top (`sources/wwdc19-413.txt`).

Sorting the 193 tests, judged from each file's header comment (`sources/local-cutling-test-analysis.txt`). Borderline calls are marked.

| Group | Tests | What to do |
|---|---|---|
| Films, captures, clips, press-feel and cold-launch recordings, store frames | 72 | Not tests. Put in their own test plan or scheme, never in the walk. |
| Measurements and state sweeps: `KeyboardMemory` (1), `StressUITests` (4), `GridStatesUITests` (9, shots in light and dark), `KeyboardSwitchUITests` (1), `KeyboardMotionUITests` (5, repro of two filmed defects), `AccessibilityAuditUITests` (2) | 22 | Keep as a nightly or on-demand plan. Grid states and stress screens are snapshot candidates. |
| Layout and look with no keyboard: `GridLayout` (3), `PreviewPills` (1), `SetupChecks` (3), `SetupMock` (3), `Tutorial*` (3) | 13 | Snapshot or ViewInspector candidates (UNSURE: some walk Settings). |
| Behaviour inside the app, a few touching the keyboard helpers: `GridDrag` (15), `Pinning` (1), `DateEditor` (2), `TextPage` (3), `TextPageGesture` (3), `Unlock` (15), `FormatVariables` (1), `Formatting` (2), `OnDeviceML` (3) | 45 | Stay UI tests, after the cheap-wait fixes. `Unlock` and `GridDrag` carry 30 of them; check their sleeps first. |
| Behaviour that needs the keyboard in a host field: `FillIn` (7), `SmartFillIn` (8), `KeyboardBar` (6), `Programmable` (1), `PictureShare` (10), `LongInsert` (1), `KeyboardOnly` (4) | 37 | The slow set. About a third checks what the keyboard types or shows (fill-in kinds, programmable results, formats, dates), which is logic. Move that part into a host test that builds the keyboard view controller with a fake text proxy. Keep a short real-keyboard set. |
| Needs a real other process: `MessagesApp` (2), `CutlingUITests` (2). Safari in `LongInsert` and the share sheet in `PictureShare` are inside the keyboard row above | 4 | Stay UI tests. |

How the keyboard logic is tested elsewhere (stage 5 below) is the model for the in-process move.

## 5. How keyboard extensions are tested by teams that ship one

- I found no primary source for Grammarly, Gboard or SwiftKey. Not found, so not claimed.
- KeyboardKit, the open-source iOS keyboard framework (1,916 stars, last push 2026-11-23, licence NOASSERTION), has no UI test target. Its `Tests/KeyboardKitTests` folders cover actions, autocomplete, layout, proxy, feedback and so on, with `MockKeyboardInputViewController` and `MockTextDocumentProxy` standing in for the system (`sources/keyboardkit-tests-tree.txt`, `sources/keyboardkit-MockKeyboardInputViewController.swift`, `sources/keyboardkit-MockTextDocumentProxy.swift`). Its README names no UI test practice. Take: the tests run without a simulator keyboard because the keyboard's logic sits behind `UITextDocumentProxy`. That is the seam Cutling would need.
- Apple's own description: the keyboard process is isolated, has a memory limit, and Full Access is a per-keyboard switch (`sources/apple-creating-custom-keyboard.txt`, `sources/apple-open-access-keyboard.txt`). Nothing there supports a shortcut for UI tests.
- Appium issue threads on typing into a third-party keyboard exist (found by search, not fetched); not claimed.

## Ranked plan

Savings are minutes taken off one full walk on this suite and Mac. The walk today is "hours" per the brief; I cannot say how many from the logs (the 26 logged tests sum to 79 min, and they are only four classes). Every saving below is an estimate (UNSURE as a figure); the "why" column is the evidence for the direction.

Assumptions used: 37 to 46 keyboard-using behaviour tests; 193 - 72 = 121 tests left once films leave; about 13 behaviour classes use the keyboard helpers (26 including the film classes); per keyboard test 212 s of the 492 s is counting, finding and polling.

| # | Change | Expected saving | Cost to build | Why believed | Source |
|---|---|---|---|---|---|
| 0 | Run `KeyboardBarUITests/testHandOff` alone on a quiet Mac (no builds, no other session) and compare with 492 s. | Unknown. If the quiet figure is half, the Mac is the biggest line. | 20 min | Load 65 to 83 and swap full at read time. | `sources/local-load-snapshot.txt`, `sources/local-memory-measure.txt` |
| 1 | Move the 72 film, capture and clip tests, and the 22 measurement tests, out of the walk into their own test plans; run the walk with `-testPlan` or `-skip-testing`. | At least 10 min from their literal sleeps (Promo and Revamp files hold 574 s). Their run time is not in the logs; at 60 s each it would be 72 min. UNSURE. | 1 to 2 h, no app code | Apple's CLI selects by plan and by `@file`; the films are not assertions. | `sources/xcodebuild-man.txt`, `sources/wwdc19-413.txt`, `sources/local-cutling-test-analysis.txt` |
| 2 | Pay for one snapshot per decision: no `app.keys.count`, no 20-pass polling of `keyboards.exists` plus a snapshot; wait on one identifier-scoped element the host sets when the keyboard is up. | About 150 to 190 s of 492 s per keyboard test; times 37 to 46 tests = roughly 90 to 145 min. | 1 to 2 days | The three costly blocks (93, 62, 57 s) are snapshot polls; Appium says the cost scales with elements in the tree. | `sources/appium-wda-slowness.md`, `sources/local-cutling-test-analysis.txt`, `KeyboardBarUITests/test.log` |
| 3 | Seed Full Access with two TCC rows and the keyboard order with `AppleKeyboards` and `KeyboardLastUsed`, in `ui-test.sh`, then restart SpringBoard. Drop `addCutlingKeyboardInSettings`. | 55 s x 13 classes, about 12 min; also removes a flaky 8-step walk. | Half a day, after the experiment below | Full Access is exactly those two rows on the queue's simulator; AppleSimulatorUtils inserts rows the same way. UNSURE whether `tccd` accepts it on iOS 27.2. | `sources/local-sim-fullaccess-tcc.txt`, `sources/applesimutils-SetServicePermission.m.txt`, `sources/appium-ios-simulator-settings.ts` |
| 4 | Two workers: let each walk run its classes on two simulators at the same time (either Xcode clones with `-parallel-testing-worker-count 2`, or two classes per job on the iPhone and iPad seats), and split `KeyboardBarUITests` so no class holds more than a few minutes. | Halves what remains: if steps 1 to 3 leave 60 min, about 30 min. | 1 day, plus a queue rule change (SIMS = 2) the owner must approve | Xcode runs classes on clones; Grab shows class granularity and how to split; Bluepill and Square show the same gain at scale. Memory on 16 GB unmeasured. | `sources/xcodebuild-man.txt`, `sources/grab-imbalance.txt`, `sources/linkedin-bluepill-blog.txt`, `sources/square-xcknife.txt`, `sources/device-queue-limits.ts` |
| 5 | Replace fixed `sleep()` in behaviour tests with waits for the element; `activate()` instead of `launch()` where fresh state is not needed. | Up to about 20 min (1,602 s upper bound, half of it in films that leave in step 1); the 36 s per relaunch in the measured test. | 1 to 2 days, spread | The 844 sleeps are counted; `activate()` does not terminate. | `sources/local-cutling-test-analysis.txt`, `sources/apple-xcuiapplication-activate.json` |
| 6 | Move the keyboard's logic checks (what it types for each format, fill-in kinds, programmable results, dates) to a host test with a fake text document proxy. Add snapshot tests for grid and pill layouts. | A UI test costs 35 s to 300 s; 20 to 30 tests moved = about 15 to 60 min. | 3 to 5 days, and a new test target | KeyboardKit tests its keyboard this way with no UI target; Apple's pyramid puts logic at the base. | `sources/keyboardkit-tests-tree.txt`, `sources/keyboardkit-MockKeyboardInputViewController.swift`, `sources/wwdc19-413.txt`, `sources/swift-snapshot-testing-README.md` |
| 7 | Start every class from a golden simulator clone, not the shared one; stop the shared simulator keeping 13.8 GB of images. | Not countable from the logs; protects steps 2 and 3 from slowdowns of "many seconds a query" with a big store. | 1 day | Cutling's own comment and the measured folder. UNSURE that tests do not already clear the store. | `sources/local-sim-fullaccess-tcc.txt`, `sources/simctl-help.txt` |
| 8 | Behaviour walk only: Reduce Motion on, bound the run-loop idle wait to 5 to 10 s, `ui-test.sh` recording off unless asked. | Unknown, small. Do last. | 2 h | Appium and WDA do the first two; recording size seen in the logs. UNSURE gain on iOS 27.2. | `sources/appium-ios-simulator-settings.ts`, `sources/wda-fbconfiguration.h.txt`, `sources/wda-quiescence.m.txt` |

Rough sum, taking the middle of each range and not counting overlap: step 0 might alone explain a large part of the hours; steps 1, 2, 3 and 5 together remove about 2 to 3 hours of a 5 to 6 hour model; step 4 halves the rest; step 6 takes what is left toward 15 to 30 minutes. The 5 to 6 hour model is mine (about 46 keyboard tests at 200 to 300 s, 75 plain at 35 s, 72 films at 60 s) and is UNSURE. Getting under 10 minutes is not supported by any source I found; 15 to 30 minutes for the behaviour walk is the believable target.

First experiments, in order, each under a day: step 0, then the TCC insert on a shut-down throwaway simulator, then two classes with `-parallel-testing-worker-count 2` while watching swap.
