#!/bin/bash
# Runs CutlingUITests classes or single tests (Class/test, several allowed) on the shared device queue's simulator, from
# test products built on this Mac with `xcodebuild build-for-testing -derivedDataPath $UI_TEST_BUILD/DerivedData`
# (docs/release-workflow.md step 4):
#
#   bun ~/.claude/scripts/device-queue/device-queue.ts submit ios-sim --form iphone --tree "$PWD" \
#     --cap 30 --cmd 'scripts/ui-test.sh FillInUITests'
#
# Results, log, screenshots and a screen recording (run.mp4) land in $DEVICE_QUEUE_OUT/<class>/.
# Prints every 20 s, since the queue ends a job whose log stays quiet for a minute.
set -u
name="${1:?UI test class, e.g. FillInUITests}"; name="${name%%/*}"
only=(); for t in "$@"; do only+=(-only-testing:"CutlingUITests/$t"); done
repo="$(cd "$(dirname "$0")/.." && pwd)"
# $UI_TEST_BUILD picks another build-for-testing folder, so one session's rebuild never swaps the bundle under another's run.
build="${UI_TEST_BUILD:-$("$repo/build-dir.sh")/keyboard-memory}"
# The newest build's run file; an older one for another architecture set can sit beside it.
xctestrun="$(ls -t "$build"/DerivedData/Build/Products/*.xctestrun | head -1)"
out="${DEVICE_QUEUE_OUT:?run as a device-queue job}/$name"; mkdir -p "$out/shots"
# The queue ends a job whose log stays quiet for a minute, and the setup below (SpringBoard restarts, keyboard settings) can
# take longer than that, so the setup says it is alive until the run loop takes over.
setup_start=$SECONDS
( while sleep 20; do echo "$name: setting up $((SECONDS - setup_start)) s"; done ) & heartbeat=$!
trap 'kill $heartbeat 2>/dev/null' EXIT
# The Cutling keyboard only shows with the software keyboard up.
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false
# Inside iOS too: once another job has attached a hardware keyboard, iOS minimises the software keyboard
# below the screen unless this is off (a focused field then shows no keyboard at all).
# iOS 27 keeps these in com.apple.keyboard.preferences, not com.apple.Preferences: XCUITest's typeText arrives as
# hardware key events, which set HardwareKeyboardLastSeen, and with minimisation on every later field shows no keyboard.
xcrun simctl spawn "${DEVICE_QUEUE_UDID:?}" defaults write com.apple.keyboard.preferences AutomaticMinimizationEnabled -bool NO
xcrun simctl spawn "${DEVICE_QUEUE_UDID:?}" defaults write com.apple.keyboard.preferences HardwareKeyboardLastSeen -bool NO
# Written in com.apple.Preferences too, the domain iOS 17 keeps its keyboard settings in: its editor walk lost the software keyboard after its arrow keys.
xcrun simctl spawn "${DEVICE_QUEUE_UDID:?}" defaults write com.apple.Preferences AutomaticMinimizationEnabled -bool NO
xcrun simctl spawn "${DEVICE_QUEUE_UDID:?}" defaults write com.apple.Preferences HardwareKeyboardLastSeen -bool NO
# The tests read English labels (Settings > General, the edit menu); a shared simulator can be left in another
# language by a film job, so English is put back and SpringBoard restarted to read it.
# UI_TEST_LANG=ja:ja_JP:ja_JP-Kana@sw=Kana;hw=Automatic (language, region, system keyboard) keeps a film job's own language.
IFS=: read -r want_lang want_region want_keyboard <<<"${UI_TEST_LANG:-en:en_US:en_US@sw=QWERTY;hw=Automatic}"
lang=$(xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults read -g AppleLanguages 2>/dev/null | tr -d '()", \n' | cut -c1-2)
if [ "$lang" != "$want_lang" ]; then
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write -g AppleLanguages -array "$want_lang"
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write -g AppleLocale -string "$want_region"
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" launchctl stop com.apple.SpringBoard 2>/dev/null; sleep 8
fi
# A new simulator shows the slide-to-type introduction over Apple's keyboard the first time it comes up, in the middle of a walk.
xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true
xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true
# The keyboards too: a promo film job leaves the system keyboard of its language (the iPad stood on Japanese kana, which
# has no "a" key, so the keyboard tests cycled Cutling and Emoji and never found letters). One US keyboard and Cutling.
# A setup test meets the keyboard as a new buyer does, not yet added: scripts/without-cutling-keyboard.sh
# sets CUTLING_KEYBOARD=off, and the list is then the US keyboard alone.
kb=com.matsuokengo.Cutling.CutlingKeyboard
kb_id=$kb
[ "${CUTLING_KEYBOARD:-on}" = off ] && kb=""
# EXTRA_KEYBOARD adds one more system keyboard between them (emoji@sw=Emoji), for a test that switches between two
# of Apple's own keyboards as the reference for switching to Cutling's.
extra="${EXTRA_KEYBOARD:-}"
keyboards="$(xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults read -g AppleKeyboards 2>/dev/null | tr -d '()", \n')"
if [ "$keyboards" != "$want_keyboard$extra$kb" ]; then
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write -g AppleKeyboards -array "$want_keyboard" ${extra:+"$extra"} ${kb:+"$kb"}
  # Settings keeps the list in com.apple.Preferences too, and a simulator that never had a keyboard added there (a new one)
  # went on showing its own default list (Japanese kana, from the Mac's region): both are written, and SpringBoard rereads them.
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write com.apple.Preferences AppleKeyboards -array "$want_keyboard" ${extra:+"$extra"} ${kb:+"$kb"}
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write com.apple.Preferences AppleKeyboardsExpanded -int 1
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" launchctl stop com.apple.SpringBoard 2>/dev/null; sleep 8
fi
# Full Access and paste, granted in the simulator's privacy records as Settings and the paste alert would grant them
# (kTCCServiceKeyboardNetwork 2 is Allow Full Access, kTCCServicePasteboard 2 is Allow Paste), so no keyboard test walks
# Settings for them: that walk took about 55 s a test. A setup test (CUTLING_KEYBOARD=off) meets neither.
tcc="$HOME/Library/Developer/CoreSimulator/Devices/$DEVICE_QUEUE_UDID/data/Library/TCC/TCC.db"
ready=0
if [ -n "$kb" ] && [ -f "$tcc" ]; then
  sqlite3 "$tcc" "insert or replace into access (service, client, client_type, auth_value, auth_reason, auth_version, flags)
    values ('kTCCServiceKeyboardNetwork', 'com.matsuokengo.Cutling', 0, 2, 4, 1, 0),
           ('kTCCServiceKeyboardNetwork', 'com.matsuokengo.Cutling.CutlingKeyboard', 0, 2, 4, 1, 0),
           ('kTCCServicePasteboard', 'com.matsuokengo.Cutling', 0, 2, 4, 1, 0);" && ready=1
  # tccd keeps its answers in memory; it starts again on the next request and reads the records.
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" launchctl stop com.apple.tccd 2>/dev/null
fi
export TEST_RUNNER_CUTLING_KEYBOARD_READY=$ready
# The keyboard journey's fields open on Cutling, as they do for a person who used it last, so no test holds the globe to reach it.
case " $* " in *KeyboardJourneyUITests*)
  prefs=com.apple.keyboard.preferences
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write $prefs KeyboardLastUsed -string "$kb_id"
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write $prefs KeyboardLastUsedForLanguage -dict-add en_US "$kb_id" ASCIICapable "$kb_id" ;;
esac
# The editors journey types on Apple's keyboard, which the system keyboard's keys and the arrow keys need: the field opens on it.
case " $* " in *EditorsJourneyUITests*)
  prefs=com.apple.keyboard.preferences
  us="en_US@sw=QWERTY;hw=Automatic"
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write $prefs KeyboardLastUsed -string "$us"
  xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write $prefs KeyboardLastUsedForLanguage -dict-add en_US "$us" ASCIICapable "$us" ;;
esac
# Full-screen apps on an iPad: another job can leave the windowed layout (Cutling in a small window beside Settings), where nothing
# lays out as the tests expect. Settings > Multitasking & Gestures > Full Screen Apps writes these two keys to SpringBoard's defaults
# (found by diffing them around that switch on the iOS 27.2 simulator); SpringBoard restarts only when one of them changes.
if xcrun simctl list devices | grep "$DEVICE_QUEUE_UDID" | grep -qi ipad; then
  for key in SBChamoisWindowingEnabled SBMedusaMultitaskingEnabled; do
    if [ "$(xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults read com.apple.springboard $key 2>/dev/null)" != 0 ]; then
      xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults write com.apple.springboard $key -bool NO
      windowing_changed=1
    fi
  done
fi
[ -n "${windowing_changed:-}" ] && { xcrun simctl spawn "$DEVICE_QUEUE_UDID" launchctl stop com.apple.SpringBoard; sleep 5; }
# Safari opens its test pages in a fresh tab stack: tabs left by film jobs (one a can't-open-page tab) kept pages from loading.
xcrun simctl terminate "$DEVICE_QUEUE_UDID" com.apple.mobilesafari >/dev/null 2>&1
# The tabs live in the simulator's own Library/Safari, not in Safari's app container.
rm -f "$HOME/Library/Developer/CoreSimulator/Devices/$DEVICE_QUEUE_UDID/data/Library/Safari/"{SafariTabs,BrowserState}.db* 2>/dev/null
# KeyboardJourneyUITests opens scripts/fixtures/long-insert.html from the Mac. Each job serves it on a port of its own, which the test
# reads as FIXTURE_PORT, so a job on the other seat that ends first never takes this job's server down.
server=""
case " $* " in *KeyboardJourneyUITests*)
  port="$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$repo/scripts/fixtures" >/dev/null 2>&1 &
  server=$!
  export TEST_RUNNER_FIXTURE_PORT="$port" ;;
esac
trap '[ -n "$server" ] && kill "$server" 2>/dev/null' EXIT
# UI_APPEARANCE=light|dark pins the look, since the shared simulator keeps whatever the last job left.
[ -n "${UI_APPEARANCE:-}" ] && xcrun simctl ui "$DEVICE_QUEUE_UDID" appearance "$UI_APPEARANCE"
# UI_TEST_WORKERS=N runs the classes on N clones of the job's simulator at once, which Xcode makes from it after the setup
# above (so each clone has the keyboard, Full Access and paste) and deletes afterwards; Xcode hands each clone whole classes.
# The job's own simulator is not recorded then, since the tests run on the clones. Default 1: serial, recorded.
workers="${UI_TEST_WORKERS:-1}"
if [ "$workers" -gt 1 ]; then parallel=(-parallel-testing-enabled YES -parallel-testing-worker-count "$workers"); else parallel=(-parallel-testing-enabled NO); fi
TEST_RUNNER_FORMAT_TEST_SHOTS="$out/shots" xcodebuild test-without-building -xctestrun "$xctestrun" -destination "id=${DEVICE_QUEUE_UDID:?}" \
  "${parallel[@]}" "${only[@]}" -resultBundlePath "$out/result.xcresult" >"$out/test.log" 2>&1 &
pid=$!; start=$SECONDS
# The simulator's screen for the whole run, for a clip of what the test did.
# A device with two screens (iPhone Duo) refuses without --display and lists them; take its primary.
record() { xcrun simctl io "$DEVICE_QUEUE_UDID" recordVideo $display --codec h264 --force "$out/run.mp4" >"$out/record.log" 2>&1 & rec=$!; }
display=""; rec=""
[ "$workers" -gt 1 ] || { record; sleep 2; }
if [ -n "$rec" ] && ! kill -0 $rec 2>/dev/null; then
  display="$(grep -E -- '--display=[0-9]+ +[A-Za-z]+ \(primary\)' "$out/record.log" | grep -oE -- '--display=[0-9]+' | head -1)"
  [ -n "$display" ] && record
fi
# The wall clock of the recording's first frame, so a test's MARK lines map to times in run.mp4.
[ -n "$rec" ] && for _ in $(seq 50); do grep -q "Recording started" "$out/record.log" 2>/dev/null && break; sleep 0.1; done
python3 -c 'import time; print(time.time())' > "$out/record-start"
kill $heartbeat 2>/dev/null
while kill -0 $pid 2>/dev/null; do sleep 20; echo "$name: $((SECONDS - start)) s"; done
wait $pid; status=$?
[ -n "$rec" ] && { kill -INT $rec 2>/dev/null; wait $rec 2>/dev/null; }
grep -E "Test Case|error:|failed|passed" "$out/test.log" | tail -20
echo "$name exit $status"
exit $status
