# Cutling

A SwiftUI clipboard manager for iOS and macOS, sold on the App Store, with no third-party dependencies (Apple frameworks only; Sparkle only in the `Cutling (Direct)` target).

- Swift errors arrive from the language server after each edit (`buildServer.json`, xcode-build-server, build root `~/Builds/dd/Cutling`).
- `./deploy.sh <command>` wraps every fastlane lane (bump, build, binary, snap, frame, screenshots, metadata, metadata_mac, upload, release_notes, release_notes_mac, web, mas); fastlane is not called directly. Commands: `docs/deploy-commands.md`; release steps: `docs/release-workflow.md`.
- No App Store binary contains Sparkle (guideline 2.4.5 bars a self-updater): the `Cutling` target builds iOS (`build`, `binary`) and macOS (`mas`) without it, and every Sparkle call is behind `#if canImport(Sparkle)`.
- The minimum iOS is the oldest one the app and keyboard run on; `scripts/walk-oldest-ios.sh` walks them on that iOS's simulator.
- No XCTest unit target: `Tests/<name>/run.sh` holds per-feature checks, and `CutlingUITests` (XCUITest + fastlane snapshot) makes the screenshots.
- Every target shares the App Group `group.com.matsuokengo.Cutling`: cutling lists as JSON in its `Lists/` folder (UserDefaults caps near 4 MB), images in `Images/`, settings in shared UserDefaults. A target that writes the store posts the Darwin notification `com.matsuokengo.Cutling.cutlingsChanged`, and the others reload on it.
