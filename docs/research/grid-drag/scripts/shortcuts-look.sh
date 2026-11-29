#!/bin/sh
# Shortcuts look pass: turn on the services Shortcuts may need, launch, and shoot every few seconds until the library draws.
set -x
U="$DEVICE_QUEUE_UDID"
R=/Users/hafang/Repositories/Cutling/docs/research/grid-drag
V=$R/sim/shortcuts; mkdir -p "$V"
shot() { xcrun simctl io "$U" screenshot "$V/$1.png" >/dev/null 2>&1; echo "shot $1"; }
simslim enable "$U" siri
simslim enable "$U" search
simslim enable "$U" icloud
xcrun simctl terminate "$U" com.apple.shortcuts
axe button home --udid "$U"; sleep 1
xcrun simctl launch "$U" com.apple.shortcuts
for i in 1 2 3 4 5 6; do sleep 4; shot sc-launch-$i; done
axe describe-ui --udid "$U" > "$V/sc-launch-ax.json"
echo done
