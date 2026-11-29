#!/bin/bash
# The keyboard without its top bar (docs/plans/keyboard-bar): KeyboardBarUITests on the build before the change and the
# build after it, each in light and dark, in one device-queue ticket, so every shot has its before on the same simulator.
#
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --form iphone --tree "$PWD" --cap 120 \
#     --cmd 'scripts/keyboard-bar.sh ~/Builds/cutling-kbbar-base ~/Builds/cutling-kbbar iphone-27'
#
# <before> and <after> are build-for-testing folders (each with DerivedData/Build/Products/*.xctestrun); <label> names
# the folder the shots are copied to: ~/Downloads/Claude/cutling-keyboard-bar/built/<label>/<before|after>-<light|dark>-*.png.
# KBBAR_TESTS limits the run to some tests (KeyboardBarUITests/testRestMenuAndAdd ...).
set -u
before="${1:?before build folder}"; after="${2:?after build folder}"; label="${3:?label, e.g. iphone-27}"
repo="$(cd "$(dirname "$0")/.." && pwd)"
dest="$HOME/Downloads/Claude/cutling-keyboard-bar/built/$label"; mkdir -p "$dest"
root="${DEVICE_QUEUE_OUT:?run as a device-queue job}"
tests="${KBBAR_TESTS:-KeyboardBarUITests}"
status=0
for build in after before; do
  dir="$after"; [ "$build" = before ] && dir="$before"
  for look in light dark; do
    echo "== $build $look"
    DEVICE_QUEUE_OUT="$root/$build-$look" UI_TEST_BUILD="$dir" UI_APPEARANCE="$look" TEST_RUNNER_KBBAR_TAG="$build-$look" \
      "$repo/scripts/ui-test.sh" $tests || status=1
    cp "$root/$build-$look"/KeyboardBarUITests/shots/*.png "$dest/" 2>/dev/null
    cp "$root/$build-$look/KeyboardBarUITests/run.mp4" "$dest/$build-$look-run.mp4" 2>/dev/null
  done
done
xcrun simctl ui "$DEVICE_QUEUE_UDID" appearance light
ls "$dest" | wc -l | xargs echo "shots in $dest:"
exit $status
