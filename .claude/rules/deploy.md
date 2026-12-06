---
paths:
  - "deploy.sh"
  - "fastlane/**"
  - "CutlingDirect/**"
  - "ExportOptions-DeveloperID.plist"
---

# Deploy and targets

**The free direct download is retired: the Mac app is sold only on the Mac App Store,** because a free full copy on the site undercut the paid one. `dist` is not run and the site links no DMG; `Cutling (Direct)` stays in the project only so its Sparkle code keeps compiling.

**Only `Cutling (Direct)` links the Sparkle package:** `Cutling` builds every App Store binary, iOS (`build`/`binary`) and macOS (`mas`), without it, since guideline 2.4.5 bars a self-updater in a store build. Every Sparkle call site is gated on `#if canImport(Sparkle)`.
