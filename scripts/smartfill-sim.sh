#!/bin/bash
# Runs SmartFillInUITests on the queue's simulator in light and dark and copies the shots out of the job's folder:
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --model 'iPhone 18 Pro Max' --tree "$PWD" --cap 60 \
#     --cmd 'scripts/smartfill-sim.sh <DerivedData folder> <out folder> [test ...]'
# The DerivedData folder holds the build-for-testing products (xcodebuild build-for-testing -derivedDataPath ...).
set -u
dd="${1:?DerivedData folder}"; out="${2:?out folder}"; shift 2
tests=("$@"); [ ${#tests[@]} -eq 0 ] && tests=(SmartFillInUITests)
udid="${DEVICE_QUEUE_UDID:?run as a device-queue job}"
mkdir -p "$out"
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences AutomaticMinimizationEnabled -bool NO
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences HardwareKeyboardLastSeen -bool NO
( while sleep 30; do echo "  . $(date +%H:%M:%S)"; done ) & beat=$!
# The keyboard logs booleans only (Debug builds): whether Full Access, a blank with a kind and copied text were seen.
xcrun simctl spawn "$udid" log stream --predicate 'subsystem == "com.matsuokengo.Cutling.fillin"' --level info > "$out/look.log" 2>&1 & logger=$!
trap 'kill $beat $logger 2>/dev/null' EXIT
only=(); for t in "${tests[@]}"; do only+=(-only-testing:"CutlingUITests/$t"); done
for tag in light dark; do
  xcrun simctl ui "$udid" appearance "$tag"
  shots="$DEVICE_QUEUE_OUT/$tag"; mkdir -p "$shots"
  TEST_RUNNER_FORMAT_TEST_SHOTS="$shots" TEST_RUNNER_FILLIN_SHOT_TAG="$tag-" \
    xcodebuild test-without-building -project Cutling.xcodeproj -scheme Cutling -destination "id=$udid" -derivedDataPath "$dd" \
    -resultBundlePath "$DEVICE_QUEUE_OUT/$tag.xcresult" "${only[@]}" 2>&1 | tee "$out/$tag.log" \
    | grep -E --line-buffered "Test Case .*(passed|failed)|error:|Executed .* tests|TEST (SUCCEEDED|FAILED)|KEYS " | cut -c1-300
  cp "$shots"/*.png "$out"/ 2>/dev/null
done
xcrun simctl ui "$udid" appearance light
ls "$out"
