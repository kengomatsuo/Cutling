#!/bin/bash
# Runs scripts/frame04.sh for every store language on store-size simulators (iPhone 18 Pro Max for the 6.9-inch
# set, iPad Air 13-inch (M4) for the 13-inch set), then hands the device queue back its usual pool.
#
#   [FRAME_TEST=testMainGridFrame] [IPHONE_LOCALES="it hu"] UI_TEST_BUILD=<build-for-testing dir> scripts/frame04-store.sh
#
# The queue keeps one iPhone and one iPad booted (~/claude-house-rules/docs/device-queue.md) and refuses a third,
# and its pool (an iPhone Duo and an iPad Pro 11-inch) is no App Store screenshot size. A runner picks its pool
# once, from DEVICE_QUEUE_SIM_SOURCE and DEVICE_QUEUE_IPAD, when it starts with tickets queued and none running.
# So this waits until no runner is alive, submits with the store simulators named, and once those tickets are
# done and the runner has left, submits a no-op with the usual pool named. Each wait polls once a minute.
set -u
repo="$(cd "$(dirname "$0")/.." && pwd)"
build="${UI_TEST_BUILD:?build-for-testing folder}"
dq() { bun ~/.claude/scripts/device-queue/device-queue.ts "$@"; }
runner_alive() { dq status ios-sim 2>/dev/null | head -1 | grep -q 'runner pid'; }
STORE_IPHONE=626CECA3-66AF-4284-921F-C7A8FD05FA08 STORE_IPAD=178ED08A-840F-43D6-8261-D3C4D641E295
POOL_IPHONE="${POOL_IPHONE:-$(python3 -c 'import json,os;print(json.load(open(os.path.expanduser("~/Shared/device-queue/ios-sim/pool.json")))[0])')}"
POOL_IPAD="${POOL_IPAD:-$(python3 -c 'import json,os;print(json.load(open(os.path.expanduser("~/Shared/device-queue/ios-sim/pool.json")))[1])')}"
locales=($(cd "$repo/fastlane/screenshots" && ls -d */ | tr -d /))
half=$(( ${#locales[@]} / 2 ))

# The runner keeps its pool for its life: wait for it to leave only when the pool is not the store simulators already,
# since other sessions' jobs keep a runner alive and the wait otherwise lasts as long as they keep submitting.
pool_now() { python3 -c 'import json,os;print(" ".join(json.load(open(os.path.expanduser("~/Shared/device-queue/ios-sim/pool.json")))))'; }
if [ "$(pool_now)" != "$STORE_IPHONE $STORE_IPAD" ]; then
  until ! runner_alive; do echo "$(date +%H:%M) waiting for the queue runner to leave"; sleep 60; done
fi
submit() { DEVICE_QUEUE_SIM_SOURCE=$STORE_IPHONE DEVICE_QUEUE_IPAD=$STORE_IPAD dq submit ios-sim --form "$1" --tree "$repo" \
  --who cutling-2-release --cap "$2" --cmd "FRAME_TEST=${FRAME_TEST:-testTryItFrame} FRAME_KEEP=$HOME/Shared/cutling-frames/${FRAME_TEST:-testTryItFrame}/$1 UI_TEST_BUILD=$build scripts/frame04.sh $3" | awk 'NR==1{print $1}'; }
# One language first on each form: a failure here stops the run before it holds the queue for two hours.
tickets=($(submit iphone 15 en-US) $(submit ipad 15 en-US))
for t in "${tickets[@]}"; do dq wait "$t" --timeout 60 >/dev/null 2>&1; echo "trial $t: $(dq status "$t" | head -1)"; done
trial_ok=1; for t in "${tickets[@]}"; do dq status "$t" | head -1 | grep -q 'exit 0' || trial_ok=0; done
locales=("${locales[@]/en-US}"); locales=(${locales[@]}); half=$(( ${#locales[@]} / 2 ))
[ $trial_ok -eq 1 ] && for form in iphone ipad; do
  # IPHONE_LOCALES / IPAD_LOCALES shoot only those languages on that device (a rerun of the ones that failed).
  want="$(eval echo "\${$(echo $form | tr a-z A-Z)_LOCALES:-}")"
  if [ -n "$want" ]; then set -- $want; parts=("${*:1:$(( ($# + 1) / 2 ))}" "${*:$(( ($# + 1) / 2 + 1 ))}"); else parts=("${locales[*]:0:$half}" "${locales[*]:$half}"); fi
  for part in "${parts[@]}"; do
    [ -z "$part" ] && continue
    t=$(submit $form 120 "$part")
    echo "submitted $form $t: $part"; tickets+=("$t")
  done
done
for t in "${tickets[@]}"; do dq wait "$t" --timeout 300 >/dev/null 2>&1; echo "$t: $(dq status "$t" | head -1)"; done

# Handed back only when the usual pool is another pair of simulators.
if [ "$POOL_IPHONE $POOL_IPAD" != "$STORE_IPHONE $STORE_IPAD" ]; then
  until ! runner_alive; do echo "$(date +%H:%M) waiting to hand the pool back"; sleep 60; done
  t=$(DEVICE_QUEUE_SIM_SOURCE=$POOL_IPHONE DEVICE_QUEUE_IPAD=$POOL_IPAD dq submit ios-sim --tree "$repo" --who cutling-2-release --cap 5 --cmd true | awk 'NR==1{print $1}')
  dq wait "$t" --timeout 30 >/dev/null 2>&1
fi
echo "pool now: $(cat ~/Shared/device-queue/ios-sim/pool.json)"
echo "shots: ~/Shared/cutling-frames/${FRAME_TEST:-testTryItFrame}/{iphone,ipad}/<locale>.png"
