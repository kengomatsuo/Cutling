#!/bin/sh
# Look-only pass: Home Screen and Shortcuts library on the pool iPhone, screenshots and accessibility tree.
set -x
U="$DEVICE_QUEUE_UDID"; D=/Users/hafang/Repositories/Cutling/docs/research/grid-drag/sim/explore
mkdir -p "$D"
simslim enable "$U" widgets
axe displays --udid "$U"
xcrun simctl ui "$U" appearance
axe button home --udid "$U"; sleep 2
xcrun simctl io "$U" screenshot "$D/01-home.png"
axe describe-ui --udid "$U" > "$D/01-home-ax.json"
axe swipe --start-x 380 --start-y 500 --end-x 40 --end-y 500 --duration 0.4 --udid "$U"; sleep 1.5
xcrun simctl io "$U" screenshot "$D/02-home-page2.png"
axe button home --udid "$U"; sleep 1.5
xcrun simctl launch "$U" com.apple.shortcuts; sleep 5
xcrun simctl io "$U" screenshot "$D/03-shortcuts-launch.png"
axe describe-ui --udid "$U" > "$D/03-shortcuts-ax.json"
echo done
