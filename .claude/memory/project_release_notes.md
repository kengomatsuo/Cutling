---
name: Release notes workflow
description: How to write App Store release notes for Cutling — Claude does this autonomously
type: project
---

English release notes sources: `fastlane/metadata/en-US/release_notes.txt` (iOS) and `fastlane/metadata_mac/en-US/release_notes.txt` (Mac App Store)

## Claude's responsibility

When asked to write or update release notes, Claude should:

1. **Determine the current version** from the Xcode project:
   ```
   grep MARKETING_VERSION Cutling.xcodeproj/project.pbxproj | head -1
   ```

2. **Find the relevant commits** — take the commit that set the last released version, then list all commits since then:
   ```
   git log --oneline -S'MARKETING_VERSION = <last released version>;' -- Cutling.xcodeproj/project.pbxproj   # the oldest line set it
   git log --oneline <that-hash>..HEAD
   ```

3. **Inspect each commit** for user-facing changes (skip pure metadata, localization-only, or internal tooling commits). Check diffs with `git show <hash> -- "*.swift"`.

   **One platform per file — critical:** the commit diffs mix iOS + macOS + web changes, so filter every bullet: does this feature exist in that platform's app? NEVER list macOS-only features (Mac welcome screen, global hotkey, menu bar picker) in the iOS file, or web-only changes in either. (A stray "On Mac, turn on iCloud from the welcome screen" line once shipped into an iOS submission — do not repeat.)

4. **Write the release notes** to the platform's en-US file — bullet points, plain language, user-facing framing.

5. **Write the other locales** as `docs/release-workflow.md` step 3 says.

**How to apply:** Do all of the above autonomously when asked to write release notes.
