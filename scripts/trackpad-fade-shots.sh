#!/bin/bash
# A device-queue job: runs TrackpadFadeFilmUITests while taking simulator screenshots as fast as simctl gives them,
# since the run's video skips the frames where both keyboards go blank. Shots land in $DEVICE_QUEUE_OUT/seq/; APPEARANCE=dark
# films dark mode.
repo="$(cd "$(dirname "$0")/.." && pwd)"
seq="${DEVICE_QUEUE_OUT:?}/seq"; mkdir -p "$seq"
( i=0; while :; do i=$((i+1)); xcrun simctl io "$DEVICE_QUEUE_UDID" screenshot "$seq/$(date +%s.%N | cut -c1-14)-$i.png" >/dev/null 2>&1; done ) &
shooter=$!
# APPEARANCE=dark films both keyboards in dark mode; the simulator is put back to light after.
[ "${APPEARANCE:-light}" = dark ] && xcrun simctl ui "$DEVICE_QUEUE_UDID" appearance dark
# PREDICTIVE=off turns Apple's predictive row off (Settings, General, Keyboard, Predictive), as some people keep it.
if [ "${PREDICTIVE:-on}" = off ]; then
  for d in com.apple.keyboard.preferences com.apple.Preferences; do xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write $d KeyboardPrediction -bool NO; done
fi
"$repo/scripts/ui-test.sh" TrackpadFadeFilmUITests
status=$?
kill $shooter
xcrun simctl ui "$DEVICE_QUEUE_UDID" appearance light
for d in com.apple.keyboard.preferences com.apple.Preferences; do xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults delete $d KeyboardPrediction 2>/dev/null; done
exit $status
