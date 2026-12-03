#!/bin/bash
# A device-queue job: runs the 5,000-cutling speed walk and, once Cutling's keyboard process has drawn its first frames,
# samples it for 10 s with macOS `sample`, so a keyboard that stalls before it appears shows what its main thread does.
#
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --tree "$PWD" --cap 40 \
#     --cmd 'MEMTEST_BUILD=<folder holding DerivedData> scripts/keyboard-sample.sh 5000x0'
repo="$(cd "$(dirname "$0")/.." && pwd)"
out="${DEVICE_QUEUE_OUT:?run as a device-queue job}"; mkdir -p "$out"
"$repo/scripts/keyboard-speed.sh" "${1:-5000x0}" &
walk=$!
keyboard="Devices/$DEVICE_QUEUE_UDID/.*CutlingKeyboard.appex/CutlingKeyboard"
# Once the walk switches to Cutling's keyboard (its phases file says so): a keyboard process from before the walk is ended
# by it, so one found earlier is the wrong one.
size="${1:-5000x0}"
for _ in $(seq 1 1500); do
  grep -q switch_start "$out/$size/phases.txt" 2>/dev/null && break
  sleep 1
done
for _ in $(seq 1 120); do
  pid="$(pgrep -f "$keyboard" | tail -1)"
  [ -n "$pid" ] && break
  sleep 1
done
if [ -n "$pid" ]; then
  sleep 12
  echo "sampling keyboard pid $pid"
  sample "$pid" 10 -file "$out/keyboard-sample.txt" 2>&1 | tail -2
  sleep 20
  pid2="$(pgrep -f "$keyboard" | head -1)"
  [ -n "$pid2" ] && sample "$pid2" 10 -file "$out/keyboard-sample-2.txt" >/dev/null 2>&1
fi
wait $walk
