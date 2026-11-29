#!/bin/bash
# Runs StressUITests (the stress seed's walk of every iOS surface) on the queue's simulator in light and dark and copies the
# shots out of the job's folder:
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --model 'iPhone 18 Pro Max' --tree "$PWD" --cap 60 \
#     --cmd 'scripts/stress-sim.sh <DerivedData folder> <out folder> [test ...]'
# The DerivedData folder holds the build-for-testing products. STRESS_MAX=1 seeds up to the store's caps; STRESS_PAGES=n sets
# how many grid pages are shot. Shots are <surface>_<light|dark>.png.
set -u
dd="${1:?DerivedData folder}"; out="${2:?out folder}"; shift 2
tests=("$@"); [ ${#tests[@]} -eq 0 ] && tests=(StressUITests)
udid="${DEVICE_QUEUE_UDID:?run as a device-queue job}"
mkdir -p "$out"
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences AutomaticMinimizationEnabled -bool NO
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences HardwareKeyboardLastSeen -bool NO
( while sleep 30; do echo "  . $(date +%H:%M:%S)"; done ) & beat=$!
trap 'kill $beat 2>/dev/null' EXIT
only=(); for t in "${tests[@]}"; do only+=(-only-testing:"CutlingUITests/$t"); done
for tag in light dark; do
  shots="$DEVICE_QUEUE_OUT/$tag"; mkdir -p "$shots"
  TEST_RUNNER_STRESS_SHOTS="$shots" TEST_RUNNER_STRESS_TAG="$tag" TEST_RUNNER_STRESS_MAX="${STRESS_MAX:-0}" TEST_RUNNER_STRESS_PAGES="${STRESS_PAGES:-10}" \
    xcodebuild test-without-building -project Cutling.xcodeproj -scheme Cutling -destination "id=$udid" -derivedDataPath "$dd" \
    -resultBundlePath "$DEVICE_QUEUE_OUT/$tag.xcresult" "${only[@]}" 2>&1 | tee "$out/$tag.log" \
    | grep -E --line-buffered "Test Case .*(passed|failed)|error:|Executed .* tests|TEST (SUCCEEDED|FAILED)" | cut -c1-300
  cp "$shots"/*.png "$out"/ 2>/dev/null
done
xcrun simctl ui "$udid" appearance light
ls "$out" | wc -l
