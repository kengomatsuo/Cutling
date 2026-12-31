# deploy.sh commands

```bash
./deploy.sh bump [patch|minor|major]  # Bump MARKETING_VERSION across every shipping build config
./deploy.sh build          # Build IPA for App Store (output: $(./build-dir.sh)/ios/Cutling.ipa, a temp folder)
./deploy.sh binary         # Upload the already-built IPA to App Store Connect (binary only, no submit; run build first)
./deploy.sh snap           # Capture missing locale screenshots
./deploy.sh snap --all     # Recapture all screenshots
./deploy.sh frame          # Render the store frames (every language) into fastlane/frames: iPhone and iPad Don't type it (fastlane/compose/creative/cpp), Mac and iPhone Duo direction C (fastlane/compose/creative/v2)
./deploy.sh frame_cpp      # Caption the site's link preview and the old plain green page shots (fastlane/compose, CoreText); the custom product pages on the store are built by fastlane/compose/creative/cpp
./deploy.sh screenshots    # Upload the iPhone and iPad store frames to App Store Connect
./deploy.sh screenshots_mac # Upload the Mac store frames to the editable macOS version
./deploy.sh metadata       # Upload iOS metadata/release notes to App Store Connect
./deploy.sh metadata_mac   # Upload macOS metadata (fastlane/metadata_mac: release notes, promo text, description, keywords, support URL) to App Store Connect (platform osx)
./deploy.sh upload         # Upload metadata + framed screenshots together
./deploy.sh all            # Full pipeline: metadata → screenshots → build → upload
./deploy.sh release_notes  # Translate iOS release_notes.txt to all locales (fastlane/metadata)
./deploy.sh release_notes_mac # Translate macOS release notes to all locales (fastlane/metadata_mac)
./deploy.sh web            # Deploy website to Cloudflare, Worker cutling-site (serves cutling.matsuokengo.com)
./deploy.sh dist           # Build/notarize/publish the macOS Developer ID app (direct download) + Sparkle appcast (retired 2026-12-04: not run)
./deploy.sh mas            # Build the clean "Cutling" target for the Mac App Store (no Sparkle) and upload the .pkg via fastlane (build_mac_app + deliver, platform osx)
./deploy.sh resubmit_notes # Correct notes on a version already in review (see release-workflow.md)
./deploy.sh event 2.0 [--readback|--submit] # Build or update the In-App Event in fastlane/events/2.0 (event.json + art) in every locale; --submit joins the open review submission, after the owner's yes (docs/aso/in-app-events.md)
```
