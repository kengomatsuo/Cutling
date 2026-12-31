#!/bin/bash
set -euo pipefail

export RUBYOPT="-EUTF-8"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

FASTLANE="${FASTLANE:-$(command -v fastlane || echo /Users/hafang/.rbenv/shims/fastlane)}"

REPO_ROOT="$(cd "$(dirname "$0")" && pwd)"
# Every archive, export, DMG, site and tool build goes here, in the temp folder, never in the repo.
BUILD_DIR="$("$REPO_ROOT/build-dir.sh")"
. "$HOME/.claude/scripts/at-commit.sh"

usage() {
  cat <<EOF
Usage: ./deploy.sh [command]

App Store binaries come from Xcode Cloud (docs/release-workflow.md, step 4); 'all',
'build' and 'mas' archive on this Mac, only when Xcode Cloud cannot.

Commands:
  bump [part]       Bump MARKETING_VERSION across every shipping build config
                    (part = patch (default) | minor | major)
  web               Build website and deploy it to Cloudflare (cutling.matsuokengo.com)
  all               Full pipeline: metadata + screenshots + build + upload
  release_notes     Translate iOS release notes from en-US to all languages
  release_notes_mac Translate macOS release notes (fastlane/metadata_mac) to all languages
  metadata          Upload iOS metadata to App Store Connect (all languages)
  metadata_mac      Upload macOS release notes to App Store Connect (platform osx)
  snap [--all]      Capture screenshots (missing only, or --all from scratch)
  frame             Render the store frames, every language, into fastlane/frames: iPhone and iPad from
                    fastlane/compose/creative/cpp, Mac and iPhone Duo from fastlane/compose/creative/v2
  frame_cpp         Caption the site's link preview (fastlane/compose)
  screenshots       Upload the iPhone and iPad store frames to App Store Connect
  screenshots_mac   Upload the Mac store frames to the editable macOS version
  event <name> [--readback|--submit]
                    Build or update the In-App Event in fastlane/events/<name>; --submit
                    sends it to review with the open submission (owner's yes first)
  upload            Upload metadata + framed screenshots together
  build             Build IPA for App Store (output: $BUILD_DIR/ios/Cutling.ipa)
  binary            Upload the already-built IPA to App Store Connect (binary
                    only; run 'build' first; does not submit for review);
                    deletes the IPA and its archive once uploaded
  dist              Build, notarize & publish the macOS Developer ID app to a
                    GitHub Release (direct download; "Cutling (Direct)" target,
                    the only one that links Sparkle)
  mas               Build the clean "Cutling" target for the Mac App Store
                    (no Sparkle) and upload the signed .pkg to App Store
                    Connect via fastlane (build_mac_app + deliver, platform osx)
  help              Show this help

Individual steps (run in order for a full deploy):
  1. Write every locale's release notes (docs/release-workflow.md, steps 2 and 3)
  2. ./deploy.sh metadata
  3. ./deploy.sh snap [--all]
  4. ./deploy.sh frame
  5. ./deploy.sh screenshots
  6. ./deploy.sh build

Direct-download (Developer ID) release:
  ./deploy.sh dist
  One-time setup, store the notary credential in the keychain first:
    xcrun notarytool store-credentials "$NOTARY_PROFILE" \\
      --apple-id "kennethfang1000@gmail.com" --team-id "$TEAM_ID" \\
      --password "<app-specific-password from appleid.apple.com>"
EOF
}

# --- Developer ID direct-download release -----------------------------------
TEAM_ID="PM3K35YS39"
NOTARY_PROFILE="cutling-notary"       # keychain profile created via notarytool store-credentials
# The direct-download build is the ONLY target that links Sparkle. The App
# Store builds (iOS + macOS) come from the clean `Cutling` target/scheme.
DIST_SCHEME="Cutling (Direct)"

dist_release() {
  local build_dir="$BUILD_DIR/dist"
  local archive="$build_dir/Cutling.xcarchive"
  local export_dir="$build_dir/export"
  local app="$export_dir/Cutling.app"
  local dmg_dir="$build_dir/dmg"

  # Version + build number drive the DMG name and the git tag, so they must be
  # the values this scheme will actually build with. Ask xcodebuild rather than
  # grepping project.pbxproj: `grep -m1 MARKETING_VERSION` just takes whichever
  # config appears first in the file (CutlingUITests still sits at 1.0, so a
  # reordering would silently tag the release "v1.0-mac"), and the old
  # CURRENT_PROJECT_VERSION[sdk=macosx*] pattern matches nothing at all — the
  # build number printed below has been empty this whole time.
  local settings
  settings="$(xcodebuild -project "$REPO_ROOT/Cutling.xcodeproj" -scheme "$DIST_SCHEME" -showBuildSettings 2>/dev/null)"
  local version build_num
  version="$(awk -F' = ' '/ MARKETING_VERSION = /{gsub(/ /,"",$2); print $2; exit}' <<<"$settings")"
  build_num="$(awk -F' = ' '/ CURRENT_PROJECT_VERSION = /{gsub(/ /,"",$2); print $2; exit}' <<<"$settings")"
  [ -n "$version" ] || { echo "ERROR: could not read MARKETING_VERSION for scheme '$DIST_SCHEME'." >&2; exit 1; }
  # Lowercase, version-embedded asset name. Because the filename changes per
  # version, the website links to the releases/latest PAGE rather than a fixed
  # asset URL.
  local dmg="$build_dir/cutling-$version-macos.dmg"
  local tag="v$version-mac"

  # `Cutling (Direct)` defines no CURRENT_PROJECT_VERSION, so build_num can be
  # empty here. Sparkle compares CFBundleVersion (the appcast's
  # <sparkle:version>), so if that value ever stops increasing between
  # releases, installed apps will not be offered the update.
  echo "==> Building Cutling $version (${build_num:-build number unset}) for Developer ID distribution"

  # Verify the notary credential exists before spending minutes on a build.
  if ! xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1; then
    echo "ERROR: notary keychain profile '$NOTARY_PROFILE' not found." >&2
    echo "Create it once with:" >&2
    echo "  xcrun notarytool store-credentials \"$NOTARY_PROFILE\" \\" >&2
    echo "    --apple-id \"kennethfang1000@gmail.com\" --team-id \"$TEAM_ID\" \\" >&2
    echo "    --password \"<app-specific-password>\"" >&2
    exit 1
  fi

  rm -rf "$build_dir"
  mkdir -p "$build_dir"

  echo "==> Archiving (this can take a few minutes)..."
  nice -n 10 xcodebuild archive \
    -project "$REPO_ROOT/Cutling.xcodeproj" \
    -scheme "$DIST_SCHEME" \
    -destination 'generic/platform=macOS' \
    -archivePath "$archive" \
    -derivedDataPath "$build_dir/DerivedData" \
    -allowProvisioningUpdates

  echo "==> Exporting Developer ID app..."
  xcodebuild -exportArchive \
    -archivePath "$archive" \
    -exportOptionsPlist "$REPO_ROOT/ExportOptions-DeveloperID.plist" \
    -exportPath "$export_dir" \
    -allowProvisioningUpdates

  [ -d "$app" ] || { echo "ERROR: exported app not found at $app" >&2; exit 1; }

  echo "==> Packaging DMG..."
  rm -rf "$dmg_dir"; mkdir -p "$dmg_dir"
  cp -R "$app" "$dmg_dir/"
  ln -s /Applications "$dmg_dir/Applications"
  # Ship the license terms alongside the binary so the direct-download build
  # carries its terms (the App Store build is covered by Apple's EULA + listing).
  cp "$REPO_ROOT/LICENSE" "$dmg_dir/LICENSE.txt"
  hdiutil create -volname "Cutling" -srcfolder "$dmg_dir" -ov -format UDZO "$dmg"

  echo "==> Notarizing DMG (waits for Apple)..."
  xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait

  echo "==> Stapling ticket..."
  xcrun stapler staple "$dmg"
  xcrun stapler validate "$dmg"

  echo "==> Publishing GitHub release $tag..."
  if gh release view "$tag" >/dev/null 2>&1; then
    gh release upload "$tag" "$dmg" --clobber
  else
    # Drop any stale local tag that isn't on the remote; otherwise
    # `gh release create` refuses ("tag exists locally but has not been
    # pushed"). With no local tag, gh creates and pushes the tag itself.
    git tag -d "$tag" >/dev/null 2>&1 || true
    gh release create "$tag" "$dmg" \
      --title "Cutling $version (macOS, direct download)" \
      --notes "Direct-download build of Cutling for macOS, signed with Developer ID and notarized by Apple. Includes direct paste (Accessibility). Download the DMG, drag Cutling to Applications."
  fi

  echo "==> Generating Sparkle appcast..."
  ensure_sparkle_tools
  local appcast_dir="$build_dir/appcast"
  rm -rf "$appcast_dir"; mkdir -p "$appcast_dir"
  cp "$dmg" "$appcast_dir/"
  # Single-item appcast: Sparkle compares the running version to the newest
  # item, so listing only the latest release is enough to update everyone.
  # Enclosure URLs point at this release's permanent GitHub asset path.
  "$SPARKLE_TOOLS/bin/generate_appcast" \
    --download-url-prefix "https://github.com/kengomatsuo/Cutling/releases/download/$tag/" \
    "$appcast_dir"
  cp "$appcast_dir/appcast.xml" "$REPO_ROOT/web/appcast.xml"
  echo "    Wrote web/appcast.xml. Run './deploy.sh web' to publish it so"
  echo "    installed apps can see the update."

  # The DMG is on the GitHub release and the appcast is in web/, so no built copy stays behind.
  rm -rf "$build_dir"
  echo "==> Done: $tag is published; the local build in $build_dir is deleted."
}

# Download + cache the Sparkle CLI tools (generate_appcast, sign_update).
# Sets SPARKLE_TOOLS to a dir containing bin/.
SPARKLE_TOOLS=""
ensure_sparkle_tools() {
  local cache="$BUILD_DIR/sparkle-tools"
  if [ -x "$cache/bin/generate_appcast" ]; then
    SPARKLE_TOOLS="$cache"
    return
  fi
  echo "    Fetching Sparkle tools..."
  mkdir -p "$cache"
  local url
  url="$(gh api repos/sparkle-project/Sparkle/releases/latest \
    --jq '.assets[] | select(.name|test("Sparkle-.*\\.tar\\.xz$")) | .browser_download_url' | head -1)"
  curl -sL "$url" -o "$cache/sparkle.tar.xz"
  tar -xf "$cache/sparkle.tar.xz" -C "$cache"
  SPARKLE_TOOLS="$cache"
}


# Bump MARKETING_VERSION across every shipping config. Only rewrites configs
# that currently hold the app's version, so CutlingUITests (pinned at 1.0) and
# any other unrelated target are left alone.
bump_version() {
  local part="${1:-patch}"
  local pbx="$REPO_ROOT/Cutling.xcodeproj/project.pbxproj"

  local current
  current="$(xcodebuild -project "$REPO_ROOT/Cutling.xcodeproj" -scheme Cutling -showBuildSettings 2>/dev/null \
    | awk -F' = ' '/ MARKETING_VERSION = /{gsub(/ /,"",$2); print $2; exit}')"
  [ -n "$current" ] || { echo "ERROR: could not read the current MARKETING_VERSION." >&2; exit 1; }

  local major minor patch
  IFS='.' read -r major minor patch <<<"$current"
  minor="${minor:-0}"; patch="${patch:-0}"

  case "$part" in
    major) major=$((major + 1)); minor=0; patch=0 ;;
    minor) minor=$((minor + 1)); patch=0 ;;
    patch) patch=$((patch + 1)) ;;
    *) echo "ERROR: bump takes major|minor|patch (got '$part')." >&2; exit 1 ;;
  esac
  local next="$major.$minor.$patch"

  local count
  count="$(grep -c "MARKETING_VERSION = $current;" "$pbx" || true)"
  [ "$count" -gt 0 ] || { echo "ERROR: no config found at version $current." >&2; exit 1; }

  sed -i '' "s/MARKETING_VERSION = $current;/MARKETING_VERSION = $next;/g" "$pbx"
  echo "==> Bumped $current -> $next across $count build configs."

  # The build number MUST increase too. App Store Connect rejects an upload
  # whose CFBundleVersion was already used ("The bundle version must be higher
  # than the previously uploaded version"), and Sparkle compares CFBundleVersion
  # to decide whether the direct-download build has an update. Bumping only
  # MARKETING_VERSION leaves both broken.
  local build_current build_next build_count
  build_current="$(xcodebuild -project "$REPO_ROOT/Cutling.xcodeproj" -scheme Cutling -showBuildSettings 2>/dev/null \
    | awk -F' = ' '/ CURRENT_PROJECT_VERSION = /{gsub(/ /,"",$2); print $2; exit}')"
  if [ -n "$build_current" ]; then
    build_next=$((build_current + 1))
    build_count="$(grep -c "CURRENT_PROJECT_VERSION = $build_current;" "$pbx" || true)"
    if [ "$build_count" -gt 0 ]; then
      sed -i '' "s/CURRENT_PROJECT_VERSION = $build_current;/CURRENT_PROJECT_VERSION = $build_next;/g" "$pbx"
      echo "==> Bumped build number $build_current -> $build_next across $build_count build configs."
    else
      echo "    WARNING: build number is $build_current but no config literally holds it; bump it by hand." >&2
    fi
  else
    echo "    WARNING: could not read CURRENT_PROJECT_VERSION; bump the build number by hand." >&2
  fi
  echo "    Next: edit fastlane/metadata/en-US/release_notes.txt (iOS) and"
  echo "          fastlane/metadata_mac/en-US/release_notes.txt (macOS), then"
  echo "          write the other locales as docs/release-workflow.md step 3 says."
}

deploy_web() {
  DIST="$BUILD_DIR/site"
  WEB="$REPO_ROOT/web"

  echo "==> Checking website translations..."
  python3 "$WEB/_generator/validate_translations.py" > /dev/null || { python3 "$WEB/_generator/validate_translations.py" | grep ERROR; exit 1; }

  echo "==> Building website into $DIST..."
  python3 "$WEB/_generator/generate.py" --output-dir "$DIST"

  echo "==> Copying static assets..."
  cp "$WEB/style.css" "$DIST/"
  cp "$WEB/locale-router.js" "$DIST/"
  cp "$WEB/fuzzy-redirect.js" "$DIST/"
  cp "$WEB/favicon.ico" "$DIST/"
  cp "$WEB/favicon-192.png" "$DIST/"
  cp "$WEB/icon.png" "$DIST/"
  cp "$WEB/icon-192.webp" "$DIST/"
  cp "$WEB/cutling-app-icon.png" "$DIST/"  # the named icon the JSON-LD and llms.txt point at
  # The link preview: Mac frame 01 at 1200x630, written by fastlane/compose/render_all.py.
  cp "$WEB/og.png" "$DIST/"
  # Posters are static assets. The MP4s are published to R2 for byte-range playback.
  rm -f "$DIST"/film/*.mp4
  mkdir -p "$DIST/film"
  cp "$WEB"/film/*.avif "$WEB"/film/*.vtt "$DIST/film/"
  # Per-locale screenshots from the App Store captures, as WebP.
  python3 "$WEB/_generator/build_images.py" --output-dir "$DIST"
  cp "$REPO_ROOT/locales.json" "$DIST/"
  # Sparkle appcast (written by `./deploy.sh dist`). Served at
  # https://cutling.matsuokengo.com/appcast.xml (matches SUFeedURL).
  [ -f "$WEB/appcast.xml" ] && cp "$WEB/appcast.xml" "$DIST/"

  echo "==> Checking generated search metadata and captions..."
  python3 "$WEB/_generator/validate_site.py" "$DIST"
  python3 "$WEB/_generator/test_indexnow.py"

  python3 "$WEB/_generator/generate.py" --output-dir "$DIST" --prepare-indexnow

  echo "==> Deploying to Cloudflare (Worker cutling-site, static assets, web-host/wrangler.jsonc)..."
  # GitHub Pages served the site until GitHub suspended the account on 2026-11-29; the domain
  # is now a Custom Domain of the Worker. Piped through cat so wrangler runs non-interactive.
  [ -d "$REPO_ROOT/web-host/node_modules" ] || bun install --cwd "$REPO_ROOT/web-host" >/dev/null
  (
    cd "$REPO_ROOT/web-host"
    for language in en id ja; do
      file="film/cutling-$language.mp4"
      bunx --no-install wrangler r2 object put "product-site-films/$file" --remote --file "$WEB/$file" --content-type video/mp4
    done
    bunx --no-install wrangler deploy --assets "$DIST" | cat
  )
  echo "==> Deployed!"
  python3 "$WEB/_generator/generate.py" --output-dir "$DIST" --indexnow
}

# A UI literal with no key ships English in every locale
check_strings() {
  python3 check_mac_ui_strings.py && python3 check_localizations.py --summary >/dev/null
}

check_closures() {
  bun "$HOME/.claude/scripts/swift-thread-closures.ts" "$REPO_ROOT" \
    || { echo "not built: a callback Apple calls off the main thread is a plain closure (swift.md)"; exit 1; }
}

case "${1:-help}" in
  bump)             bump_version "${2:-patch}" ;;
  web)              deploy_web ;;
  all)              at_commit && check_closures && nice -n 10 $FASTLANE ios deploy ;;
  # uv brings deep-translator itself; the old docs/_generator venv no longer has it.
  release_notes)    uv run --no-project --with deep-translator python3 translate_release_notes.py ;;
  release_notes_mac) uv run --no-project --with deep-translator python3 translate_release_notes.py --mac ;;
  event)            python3 fastlane/create_event.py "${@:2}" ;;
  metadata)         $FASTLANE ios upload_metadata ;;
  metadata_mac)     $FASTLANE mac upload_metadata_mac ;;
  snap)
    if [ "${2:-}" = "--all" ]; then
      $FASTLANE ios screenshots
    else
      $FASTLANE ios new_screenshots
    fi
    ;;
  frame)
    # iPhone and iPad: Don't type it (creative/cpp, page "main"); Mac and iPhone Duo: direction C (creative/v2)
    python3 fastlane/compose/creative/v2/build.py --store C --publish
    python3 fastlane/compose/creative/v2/build.py --publish-duo
    python3 fastlane/compose/creative/cpp/build.py main --all
    python3 fastlane/compose/creative/cpp/build.py publish main --all
    ;;
  frame_cpp)
    # CoreText captions: frameit's ImageMagick has no shaping for Arabic, Indic, Thai
    mkdir -p "$BUILD_DIR"
    swiftc -O fastlane/compose/compose.swift -o "$BUILD_DIR/compose"
    python3 fastlane/compose/render_all.py "$BUILD_DIR/compose"
    ;;
  screenshots)      $FASTLANE ios upload_screenshots ;;
  screenshots_mac)  $FASTLANE mac upload_screenshots_mac ;;
  upload)           $FASTLANE ios upload ;;
  build)            at_commit && check_strings && check_closures && nice -n 10 $FASTLANE ios build ;;
  binary)           $FASTLANE ios upload_binary && rm -rf "$BUILD_DIR/ios" ;;
  resubmit_notes)   $FASTLANE ios resubmit_notes ;;
  dist)             at_commit && check_strings && check_closures && dist_release ;;
  mas)              at_commit && check_strings && check_closures && nice -n 10 $FASTLANE mac upload_mas ;;
  help|*)           usage ;;
esac
