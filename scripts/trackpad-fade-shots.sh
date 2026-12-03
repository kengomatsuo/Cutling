#!/bin/bash
# A device-queue job: runs TrackpadFadeFilmUITests while taking simulator screenshots as fast as simctl gives them,
# since the run's video skips the frames where both keyboards go blank. Shots land in $DEVICE_QUEUE_OUT/seq/.
repo="$(cd "$(dirname "$0")/.." && pwd)"
seq="${DEVICE_QUEUE_OUT:?}/seq"; mkdir -p "$seq"
( i=0; while :; do i=$((i+1)); xcrun simctl io "$DEVICE_QUEUE_UDID" screenshot "$seq/$(date +%s.%N | cut -c1-14)-$i.png" >/dev/null 2>&1; done ) &
shooter=$!
"$repo/scripts/ui-test.sh" TrackpadFadeFilmUITests
status=$?
kill $shooter
exit $status
