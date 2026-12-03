#!/bin/bash
# A device-queue job: opens Cutling's keyboard (KeyboardGlobeUITests) on the queue's simulator and prints the height
# constraints the keyboard logged as it appeared: iOS's own (its default for every custom keyboard) beside Cutling's.
# docs/research/keyboard-height.md. Usage: UI_TEST_BUILD=<build folder> scripts/keyboard-height-probe.sh
repo="$(cd "$(dirname "$0")/.." && pwd)"
start="$(date '+%Y-%m-%d %H:%M:%S')"
"$repo/scripts/ui-test.sh" KeyboardGlobeUITests
xcrun simctl spawn "$DEVICE_QUEUE_UDID" log show --start "$start" --style compact \
  --predicate 'subsystem == "com.matsuokengo.Cutling" AND category == "launch" AND eventMessage CONTAINS "height"' | tail -12
