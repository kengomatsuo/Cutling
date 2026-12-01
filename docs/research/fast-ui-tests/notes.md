# notes.md: sources for fast-ui-tests.md (fetched 2026-11-30)

Findings are in ../fast-ui-tests.md.

gh is unusable: `gh api` answers HTTP 403 "Sorry. Your account was suspended". Liveness below comes from the same public endpoint called without a token (repos-liveness.txt). The owner should look at the GitHub account.

| # | URL | saved file (in ./sources) | what to take |
|---|---|---|---|
| 1 | local `man xcodebuild` | sources/xcodebuild-man.txt | -parallel-testing-enabled, -parallel-testing-worker-count, -parallelize-tests-among-destinations, -only-testing/-skip-testing with @response-file, -testPlan, -test-enumeration-style |
| 2 | local `man 5 xcodebuild.xctestrun` | sources/xctestrun-man.txt | per-target ParallelizationEnabled, OnlyTestIdentifiers, SkipTestIdentifiers, UITargetAppCommandLineArguments in the run file |
| 3 | https://developer.apple.com/videos/play/wwdc2019/413/ | sources/wwdc19-413.txt | test plans; parallel UI tests on multiple clone simulators; test pyramid |
| 4 | https://engineering.grab.com/tackling-ui-test-execution-time-imbalance-for-xcode-parallel-testing | sources/grab-imbalance.txt | Xcode distributes whole classes to workers, so a long class bounds wall time; split classes |
| 5 | https://developer.squareup.com/blog/xcknife-faster-distributed-tests-for-ios/ | sources/square-xcknife.txt | balance shards from timing history; 30% faster CI; partitions at class level |
| 6 | https://engineering.linkedin.com/blog/2017/01/open-sourcing-bluepill--run-ios-tests-in-multiple-simulators | sources/linkedin-bluepill-blog.txt | 2,000 UI tests = about 15 h serial; the case for several simulators and retry on hang |
| 7 | https://github.com/MobileNativeFoundation/bluepill (was linkedin/bluepill) | sources/bluepill-readme.md, sources/repos-liveness.txt | clone-simulator option, num-sims default 4, runtime default iOS 13.3, last push 2024-08 |
| 8 | https://docs.tuist.dev/en/guides/features/test-sharding/xcode | sources/tuist-sharding.txt | shard plan then per-runner shard index; needs the Tuist service, so reject; take the idea of plan then index |
| 9 | https://github.com/fastlane/fastlane scan/lib/scan/options.rb | sources/scan-options.rb | scan only forwards the xcodebuild flags (concurrent_workers, max_concurrent_simulators); nothing extra to adopt |
| 10 | https://developer.apple.com/forums/thread/733374 | sources/forum-733374.txt | Apple engineer says UI tests run on one device at a time; reporter disagrees; conflicting, UNSURE |
| 11 | https://developer.apple.com/forums/thread/844485 | sources/forum-844485.txt | Xcode 27.0 known issue 176809181: parallel clones invisible in Device Hub but running |
| 12 | https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes.md (+27.1, 27.2) | sources/apple-xcode-27-release-notes.md, sources/apple-xcode-27_1-release-notes.md, sources/apple-xcode-27_2-release-notes.md | stdout of parallel processes can be delayed; test plan UI crash severity; nothing on speed |
| 13 | https://developer.apple.com/forums/thread/787337 and /836196 | sources/forum-787337.txt, sources/forum-836196.txt | 16 GB Macs report heavy simulator memory on iOS 26 and Xcode 27 beta 2; no per-simulator number from Apple |
| 14 | local measurement | sources/local-memory-measure.txt, sources/local-load-snapshot.txt | this Mac: 16 GB, 8 cores, load 83, swap 8.66 of 9.2 GB used while two simulators ran |
| 15 | /Users/hafang/Repositories/claude-house-rules/scripts/device-queue/limits.ts | sources/device-queue-limits.ts | SIMS = 2 was the owner's decision on 2026-11-11 |
| 16 | local `xcrun simctl help` | sources/simctl-help.txt, sources/simctl-help2.txt | privacy has no keyboard service; clone, pbcopy, launch --terminate-running-process, get_app_container exist |
| 17 | local read of the queue's iPhone 18 Pro Max simulator | sources/local-sim-fullaccess-tcc.txt | Full Access is two TCC rows: kTCCServiceKeyboardNetwork for com.matsuokengo.Cutling and for ...CutlingKeyboard, auth_value 2 |
| 18 | https://github.com/wix/AppleSimulatorUtils (SetServicePermission.m, README) | sources/applesimutils-SetServicePermission.m.txt, sources/applesimutils-README.md, sources/applesimutils-SimUtils.m.txt | prior art that INSERTs rows into the simulator's TCC.db, then restarts SpringBoard |
| 19 | https://github.com/appium/appium-ios-simulator (archived, now in the appium monorepo) lib/extensions | sources/appium-ios-simulator-settings.ts, sources/appium-ios-simulator-permissions.ts | ReduceMotionEnabled in com.apple.Accessibility; a restart list incl. tccd; keyboard-network is not a supported service |
| 20 | https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard.md | sources/apple-open-access-keyboard.txt | Full Access is a user switch per keyboard in Settings; RequestsOpenAccess |
| 21 | https://developer.apple.com/documentation/uikit/creating-a-custom-keyboard.md | sources/apple-creating-custom-keyboard.txt | the keyboard runs in its own process with a memory limit |
| 22 | https://raw.githubusercontent.com/appium/WebDriverAgent/master/WebDriverAgentLib/Categories/XCUIApplicationProcess+FBQuiescence.m and FBConfiguration.h | sources/wda-quiescence.m.txt, sources/wda-fbconfiguration.h.txt | WDA swizzles the same waitForQuiescence methods Cutling swizzles, with a bounded wait (idle 10 s, animation cool-off 2 s); snapshotMaxDepth |
| 23 | https://github.com/appium/appium-xcuitest-driver docs: wda-slowness, settings, capabilities, parallel-tests, element-lookup | sources/appium-wda-slowness.md, sources/appium-settings.md, sources/appium-capabilities.md, sources/appium-parallel-tests.md, sources/appium-element-lookup.md | snapshot cost scales with element count; depth/children limits; native predicates beat XPath; per-simulator uniqueness for parallel runs |
| 24 | https://developer.apple.com/tutorials/data/documentation/xcuiautomation/xcuiapplication/activate().json and launch().json | sources/apple-xcuiapplication-activate.json, sources/apple-xcuiapplication-launch.json | launch() terminates a running app; activate() does not |
| 25 | https://github.com/google/EarlGrey (earlgrey2 branch) | sources/earlgrey-readme.md, sources/earlgrey2-readme.md | EG2 is XCUITest plus an in-app channel; UI Testing target, not in-process alone |
| 26 | https://github.com/wix/Detox | sources/detox-readme.md, sources/detox-sync.txt | gray-box sync for React Native first; not a fit for an extension |
| 27 | https://github.com/kif-framework/KIF | sources/kiF-readme.md | KIF drives the app's UI from a unit-test target inside the app process |
| 28 | https://github.com/nalexn/ViewInspector and pointfreeco/swift-snapshot-testing | sources/ViewInspector-README.md, sources/swift-snapshot-testing-README.md | SwiftUI view tests and snapshot references with no UI driver; snapshots compare on one simulator |
| 29 | https://github.com/KeyboardKit/KeyboardKit Tests/ | sources/keyboardkit-tests-tree.txt, sources/keyboardkit-MockKeyboardInputViewController.swift, sources/keyboardkit-MockTextDocumentProxy.swift, sources/keyboardkit-readme.md | the only open-source iOS keyboard framework found tests keyboard logic with a mock input controller and mock text proxy; no UI test target |
| 30 | https://developer.apple.com/forums/thread/849249 | sources/forum-849249.txt | iOS 27 GA, physical devices: typeText drops characters because testmanagerd falls back to a virtual hardware keyboard; simulators not mentioned |
| 31 | https://developer.apple.com/forums/thread/780494 | sources/forum-780494.txt | Connect Hardware Keyboard on queues key events in UI tests; use the software keyboard |
| 32 | local Cutling files | sources/local-cutling-test-analysis.txt | counts of tests, films, sleeps, launches, keyboard helper uses; per-test durations from the queue logs |
| 33 | https://developer.apple.com/forums/thread/817089 | gated: Apple forum page body did not render through Claude in Chrome (title only); not cited |
| 34 | Grammarly, Gboard, SwiftKey, Fleksy test practice | gated: no primary source found; searches returned none; not cited |
| 35 | local read of the queue's simulator app group | sources/local-sim-appgroup-size.txt | 13.8 GB, 1,720 entries in Images, largest 9.46 MB PNG; a stale store slows every query |
