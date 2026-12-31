#!/bin/bash
# Runs scripts/frame04.sh for every store language on store-size simulators (iPhone 18 Pro Max for the 6.9-inch
# set, iPad Air 13-inch (M4) for the 13-inch set).
#
#   [FRAME_TEST=testMainGridFrame] [IPHONE_LOCALES="it hu"] UI_TEST_BUILD=<build-for-testing dir> scripts/frame04-store.sh
set -u
repo="$(cd "$(dirname "$0")/.." && pwd)"
build="${UI_TEST_BUILD:?build-for-testing folder}"
dq() { bun ~/.claude/scripts/device-queue/device-queue.ts "$@"; }
locales=($(cd "$repo/fastlane/screenshots" && ls -d */ | tr -d /))
half=$(( ${#locales[@]} / 2 ))

model() { [ "$1" = ipad ] && echo "iPad Air 13-inch (M4)" || echo "iPhone 18 Pro Max"; }
submit() { dq submit ios-sim --model "$(model "$1")" --tree "$repo" \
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

echo "shots: ~/Shared/cutling-frames/${FRAME_TEST:-testTryItFrame}/{iphone,ipad}/<locale>.png"
