#!/bin/bash
# Times the Cutling keyboard's own work with a full store: card taps, space-bar trackpad steps and Suggestions-row
# refreshes, as the keyboard logs them (Logger category "speed", debug level, kept only while streamed). A device-queue job:
#
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --tree "$PWD" --cap 30 \
#     --cmd 'MEMTEST_BUILD=<folder holding DerivedData> scripts/keyboard-speed.sh 5000x0'
#
# Prints, per kind, how many were logged and the median, 95th percentile and slowest, in milliseconds. One frame at
# 60 Hz is 16.7 ms: work under that keeps the keyboard at Apple's pace.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
udid="${DEVICE_QUEUE_UDID:?not inside a device-queue job}"
size="${1:-5000x0}"
out="${DEVICE_QUEUE_OUT:-$(mktemp -d)}"; mkdir -p "$out"
xcrun simctl spawn "$udid" log stream --level debug --style compact \
  --predicate 'subsystem == "com.matsuokengo.Cutling" AND category IN {"speed", "launch"}' >"$out/speed.log" 2>&1 &
stream=$!
MEMTEST_SPEED=1 MEMTEST_FLINGS="${MEMTEST_FLINGS:-6}" MEMTEST_OUT="$out" "$repo/scripts/keyboard-memory.sh" queue "$size" || true
sleep 2; kill "$stream" 2>/dev/null || true
python3 - "$out/speed.log" <<'PY'
import re, sys
times = {}
for line in open(sys.argv[1], errors='replace'):
    m = re.search(r'\b(tap|step|suggest) (\d+) us', line)
    if m: times.setdefault(m[1], []).append(int(m[2]) / 1000)
print(f"{'kind':8} {'n':>4} {'median':>8} {'p95':>8} {'max':>8}  (ms)")
for kind, v in sorted(times.items()):
    v.sort(); p = lambda q: v[min(len(v) - 1, int(q * len(v)))]
    print(f"{kind:8} {len(v):4} {p(0.5):8.2f} {p(0.95):8.2f} {v[-1]:8.2f}")
if not times: print("no speed lines logged")
launches = [l.strip() for l in open(sys.argv[1], errors='replace') if 'viewDidAppear at' in l]
print(f"keyboard appeared {len(launches)} times" + (f"; last: {launches[-1][-90:]}" if launches else ""))
PY
