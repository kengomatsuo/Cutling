#!/bin/bash
# A device-queue job: runs UI test classes or tests (as scripts/ui-test.sh takes them) while taking simulator screenshots
# as fast as simctl gives them, about 25 a second, since the run's video drops frames in a fast motion. Shots land in
# $DEVICE_QUEUE_OUT/seq/, named by their own time, so they line up with a test's "MARK <epoch> <label>" lines.
# APPEARANCE=dark films dark mode; PREDICTIVE=off turns Apple's predictive row off. Usage: film-shots.sh <Class[/test]> ...
repo="$(cd "$(dirname "$0")/.." && pwd)"
seq="${DEVICE_QUEUE_OUT:?}/seq"; mkdir -p "$seq"
# FILM_DISPLAY names the screen on a simulator with two (the iPhone Duo: "primary"), where simctl takes no screenshot without one.
( i=0; while :; do i=$((i+1)); xcrun simctl io "$DEVICE_QUEUE_UDID" screenshot ${FILM_DISPLAY:+--display "$FILM_DISPLAY"} "$seq/$(date +%s.%N | cut -c1-14)-$i.png" >/dev/null 2>&1; done ) &
shooter=$!
[ "${APPEARANCE:-light}" = dark ] && xcrun simctl ui "$DEVICE_QUEUE_UDID" appearance dark
if [ "${PREDICTIVE:-on}" = off ]; then
  for d in com.apple.keyboard.preferences com.apple.Preferences; do xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write $d KeyboardPrediction -bool NO; done
fi
"$repo/scripts/ui-test.sh" "$@"
status=$?
kill $shooter
xcrun simctl ui "$DEVICE_QUEUE_UDID" appearance light
for d in com.apple.keyboard.preferences com.apple.Preferences; do xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults delete $d KeyboardPrediction 2>/dev/null; done
exit $status
