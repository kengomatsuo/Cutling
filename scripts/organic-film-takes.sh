#!/bin/bash
# Records the organic films' takes (CutlingUITests/PromoOrganicFilmsUITests, undirect board ASG280) on the device queue's iPhone,
# one recording per film, after a build-for-testing into $UI_TEST_BUILD:
#
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --form iphone --tree "$PWD" --cap 60 \
#     --cmd 'UI_TEST_BUILD=<dir> ORGANIC_WORDS=<organic-words.json> scripts/organic-film-takes.sh en prompt arrival driver shop'
#
# The first argument is the language (en, id, ja), the rest are films (prompt, arrival, driver, shop). Every word, the seed
# and the customers come from ORGANIC_WORDS["cutling-<film>"][<lang>]. Messages films answer in the simulator's stock thread,
# its contact renamed to each customer by the test; the arrival form and the prompt film's notes page are drawn from the words
# and served on localhost. Each take lands as $DEVICE_QUEUE_OUT/<lang>-<film>.mov
# with .t0 (wall clock the recording started) and .log (MARK lines), shots in $DEVICE_QUEUE_OUT/shots/<lang>-<film>.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
build="${UI_TEST_BUILD:?build-for-testing folder}"
words="${ORGANIC_WORDS:?organic-words.json}"
xctestrun="$(ls -t "$build"/DerivedData/Build/Products/*.xctestrun | head -1)"
out="${DEVICE_QUEUE_OUT:?run as a device-queue job}"
udid="${DEVICE_QUEUE_UDID:?}"
lang="${1:-en}"; shift
films=("$@"); [ ${#films[@]} -eq 0 ] && films=(prompt arrival driver shop)
kb=com.matsuokengo.Cutling.CutlingKeyboard
data="$HOME/Library/Developer/CoreSimulator/Devices/$udid/data"
port=8768
mkdir -p "$out/shots" "$out/web"

defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false
xcrun simctl ui "$udid" appearance "${ORGANIC_APPEARANCE:-light}"
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences AutomaticMinimizationEnabled -bool NO
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences HardwareKeyboardLastSeen -bool NO
simslim enable "$udid" pim apps messaging search photos >/dev/null 2>&1 || true
simslim enable "$udid" com.apple.StatusKitAgent com.apple.contactsd >/dev/null 2>&1 || true
# The test renames the stock thread's contact through CNContactStore, which needs contactsd up.
xcrun simctl spawn "$udid" launchctl kickstart system/com.apple.contactsd >/dev/null 2>&1 || true
for app in com.apple.MobileSMS; do xcrun simctl privacy "$udid" grant contacts "$app" 2>/dev/null; done

was_languages=($(xcrun simctl spawn "$udid" defaults read -g AppleLanguages 2>/dev/null | tr -d '()", ' | grep -v '^$'))
was_locale="$(xcrun simctl spawn "$udid" defaults read -g AppleLocale 2>/dev/null)"
rec=""; server=""
finish() {
  [ -n "$rec" ] && kill -INT "$rec" 2>/dev/null
  [ -n "$server" ] && kill "$server" 2>/dev/null
  xcrun simctl status_bar "$udid" clear
  [ ${#was_languages[@]} -gt 0 ] && xcrun simctl spawn "$udid" defaults write -g AppleLanguages -array "${was_languages[@]}"
  [ -n "$was_locale" ] && xcrun simctl spawn "$udid" defaults write -g AppleLocale -string "$was_locale"
  xcrun simctl spawn "$udid" launchctl stop com.apple.SpringBoard 2>/dev/null
}
trap finish EXIT

case "$lang" in
  ja) own="ja_JP-Kana@sw=Kana;hw=Automatic"; region=ja_JP ;;
  id) own="id_ID@sw=QWERTY;hw=Automatic"; region=id_ID ;;
  *) own="en_US@sw=QWERTY;hw=Automatic"; region=en_US ;;
esac
xcrun simctl spawn "$udid" defaults write -g AppleKeyboards -array "$own" "$kb"
xcrun simctl spawn "$udid" defaults write -g AppleLanguages -array "$lang"
xcrun simctl spawn "$udid" defaults write -g AppleLocale -string "$region"
xcrun simctl spawn "$udid" launchctl stop com.apple.SpringBoard 2>/dev/null; sleep 8
xcrun simctl status_bar "$udid" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100

# The film's people and pages, from the words file.
python3 "$here/organic-film-setup.py" "$words" "$lang" "$out" "${films[@]}" || exit 1
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$out/web" >"$out/web.log" 2>&1 &
server=$!

for film in "${films[@]}"; do
  stem="$out/$lang-$film"; sd="$out/shots/$lang-$film"; mkdir -p "$sd"
  test="test$(echo "${film:0:1}" | tr a-z A-Z)${film:1}"
  xcrun simctl terminate "$udid" com.apple.MobileSMS >/dev/null 2>&1
  for app in com.apple.mobilesafari com.matsuokengo.Cutling; do xcrun simctl terminate "$udid" "$app" >/dev/null 2>&1; done
  # The keyboard extension outlives a take and keeps the last seed's keys: it is ended, so this film's seed is what it reads.
  for pid in $(pgrep -f "Devices/$udid/data/Containers/Bundle/.*CutlingKeyboard.appex"); do kill "$pid" 2>/dev/null; done
  xcrun simctl io "$udid" recordVideo --codec=h264 --force "$stem.mov" 2>"$stem.reclog" &
  rec=$!
  for _ in $(seq 1 100); do grep -q "Recording started" "$stem.reclog" 2>/dev/null && break; sleep 0.1; done
  python3 -c 'import time; print("%.3f" % time.time())' >"$stem.t0"
  TEST_RUNNER_ORGANIC_LANG="$lang" TEST_RUNNER_ORGANIC_DIR="$sd" TEST_RUNNER_ORGANIC_WORDS="$words" TEST_RUNNER_ORGANIC_FILM="cutling-$film" \
    TEST_RUNNER_ORGANIC_PORT="$port" \
    xcodebuild test-without-building -xctestrun "$xctestrun" -destination "id=$udid" -parallel-testing-enabled NO \
    -test-timeouts-enabled NO -only-testing:"CutlingUITests/PromoOrganicFilmsUITests/$test" >"$stem.log" 2>&1 &
  pid=$!; start=$SECONDS
  while kill -0 $pid 2>/dev/null; do sleep 20; echo "$lang $film: $((SECONDS - start)) s"; done
  wait $pid; status=$?
  kill -INT "$rec" 2>/dev/null; wait "$rec" 2>/dev/null; rec=""
  grep -E "error:|Test Case .* (passed|failed)" "$stem.log" | grep -v debugger | head -6
  echo "$lang $film exit $status"
done
