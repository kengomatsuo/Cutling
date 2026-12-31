#!/bin/bash
# Shoots store frame 04 (the setup guide's Try It page, dark, Cutling keyboard up) in every store
# language on the device queue's simulator, after a build-for-testing into $UI_TEST_BUILD:
#
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --form iphone --tree "$PWD" --cap 120 \
#     --cmd 'UI_TEST_BUILD=<dir> scripts/frame04.sh [locale ...]'
#
# Shots land in $DEVICE_QUEUE_OUT/<locale>.png; copy them to fastlane/screenshots/<locale>/<Device>-04_KeyboardGuide.png
# and run ./deploy.sh frame. FRAME_TEST=testMainGridFrame shoots capture 02_MainGrid instead (no keyboard needed);
# copy those to fastlane/screenshots/<locale>/<Device>-02_MainGrid.png. Store sizes need a 6.9-inch iPhone and a 13-inch iPad in the pool
# (docs/aso/frame04.md). Prints each step of a test, since the queue ends a job whose log stays quiet for a minute.
set -u
repo="$(cd "$(dirname "$0")/.." && pwd)"
build="${UI_TEST_BUILD:?build-for-testing folder}"
xctestrun="$(ls -t "$build"/DerivedData/Build/Products/*.xctestrun | head -1)"
out="${DEVICE_QUEUE_OUT:?run as a device-queue job}"
udid="${DEVICE_QUEUE_UDID:?}"
# The 50 store languages App Store Connect holds: fastlane/screenshots' folders (the Snapfile also lists 10 it lacks).
locales=("$@")
[ ${#locales[@]} -eq 0 ] && locales=($(cd "$repo/fastlane/screenshots" && ls -d */ | tr -d /))

test="${FRAME_TEST:-testTryItFrame}"
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false
if [ "$test" = testTryItFrame ]; then
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences AutomaticMinimizationEnabled -bool NO
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences HardwareKeyboardLastSeen -bool NO
# Writing Cutling into iOS's keyboard list directly left the store simulators with only the Emoji key, and General >
# Keyboard > Add New Keyboard did not list it (2026-11-22); the buyer's own path through the guide does.
kb=com.matsuokengo.Cutling.CutlingKeyboard
# A fresh install with Cutling out of iOS's keyboard list, then the guide's own way into Settings (testAddKeyboard).
xcrun simctl uninstall "$udid" com.matsuokengo.Cutling 2>/dev/null
keep=($(xcrun simctl spawn "$udid" defaults read -g AppleKeyboards 2>/dev/null | sed -n 's/^ *"\{0,1\}\([^",()]*\)"\{0,1\},\{0,1\}$/\1/p' | grep -v '^$' | grep -v "^$kb"))
[ ${#keep[@]} -gt 0 ] && xcrun simctl spawn "$udid" defaults write -g AppleKeyboards -array "${keep[@]}"
TEST_RUNNER_FORMAT_TEST_SHOTS="$out" xcodebuild test-without-building -xctestrun "$xctestrun" -destination "id=$udid" -parallel-testing-enabled NO \
  -only-testing:CutlingUITests/TryItFrameUITests/testAddKeyboard 2>&1 | tee "$out/add-keyboard.log" \
  | grep -E --line-buffered "Test Case .*(passed|failed)|error:|^ +t = " | cut -c1-240; status=${PIPESTATUS[0]}
[ $status -eq 0 ] && echo "keyboard added" || { echo "adding the keyboard FAILED"; grep -E 'error:' "$out/add-keyboard.log" | grep -v debugger | head -3; }
# Other keyboards put Cutling beyond the globe test's taps (kana, romaji, Indonesian on the iPad; English variants and Emoji
# still on the iPhone, 2026-11-22): keep US English and Cutling, so each globe tap flips between the two.
xcrun simctl spawn "$udid" defaults write -g AppleKeyboards -array "en_US@sw=QWERTY;hw=Automatic" "$kb"
echo "keyboards: $(xcrun simctl spawn "$udid" defaults read -g AppleKeyboards 2>/dev/null | tr -d '\n ')"
fi
xcrun simctl ui "$udid" appearance light
# Apple's marketing status bar, as fastlane snapshot's override_status_bar sets it.
xcrun simctl status_bar "$udid" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
xcrun simctl io "$udid" screenshot "$out/screen-size.png" >/dev/null 2>&1 && sips -g pixelWidth -g pixelHeight "$out/screen-size.png" | tail -2

failed=()
for loc in "${locales[@]}"; do
 for try in 1; do
  log="$out/$loc.log"
  if [ "$test" = testTryItFrame ] && [ -n "${FRAME_OPEN_ON_CUTLING:-}" ]; then
    # The field opens on Cutling itself; a keyboard iOS gives an empty accessibility tree is tapped by place in the test.
    xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences KeyboardLastUsed -string "$kb"
    xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences KeyboardLastUsedForLanguage -dict-add en_US "$kb" ASCIICapable "$kb"
  elif [ "$test" = testTryItFrame ]; then
    # The field opens on Apple's US keyboard, whose keys are always in the accessibility tree; one globe tap then brings up
    # Cutling. Opened on Cutling (the keyboard used last), iOS sometimes drew it with no accessibility tree after the
    # relaunch, so no keyboard was found and the language failed both tries (about half of them, 2026-12-01).
    us="en_US@sw=QWERTY;hw=Automatic"
    xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences KeyboardLastUsed -string "$us"
    xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences KeyboardLastUsedForLanguage -dict-add en_US "$us" ASCIICapable "$us"
  fi
  start=$SECONDS
  TEST_RUNNER_FRAME_LANGUAGE="$loc" TEST_RUNNER_FRAME_SHOTS="$out" xcodebuild test-without-building -xctestrun "$xctestrun" \
    -destination "id=$udid" -parallel-testing-enabled NO -only-testing:CutlingUITests/TryItFrameUITests/$test \
    2>&1 | tee "$log" \
    | grep -E --line-buffered "Test Case .*(passed|failed)|error:|^ +t = " | cut -c1-240; status=${PIPESTATUS[0]}
  if [ $status -eq 0 ] && [ -f "$out/$loc.png" ]; then
    # The queue keeps only a device's two newest runs' folders, so each shot is copied out at once.
    [ -n "${FRAME_KEEP:-}" ] && mkdir -p "$FRAME_KEEP" && cp "$out/$loc.png" "$FRAME_KEEP/"
    echo "$loc ok $((SECONDS - start)) s"; break
  fi
  echo "$loc try $try FAILED: $(grep -h 'error:' "$log" | grep -v debugger | head -1 | sed 's/.*\] : //' | cut -c1-120)"
  failed+=("$loc")
 done
done
xcrun simctl status_bar "$udid" clear
echo "done: $(( ${#locales[@]} - ${#failed[@]} ))/${#locales[@]}; failed: ${failed[*]:-none}"
[ ${#failed[@]} -eq 0 ]
