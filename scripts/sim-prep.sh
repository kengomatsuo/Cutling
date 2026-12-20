#!/bin/bash
# Puts the device queue's simulator ($DEVICE_QUEUE_UDID) in the state every keyboard walk starts from: the software keyboard
# shown, English, one US keyboard and Cutling's in the list, the slide-to-type introduction marked seen, Full Access and paste
# granted. Sourced by scripts/ui-test.sh and scripts/keyboard-memory.sh, so a new simulator works for both. Leaves $kb, $kb_id
# and $ready (1 when Full Access was granted) for the caller. UI_TEST_LANG, CUTLING_KEYBOARD and EXTRA_KEYBOARD as in ui-test.sh.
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
# The whole list, not its first entry: a new simulator takes the Mac's languages (en-GB, ja-ID, ...), and iOS then offers
# each one's keyboard (Japanese kana) on the globe however AppleKeyboards reads.
lang=$(xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults read -g AppleLanguages 2>/dev/null | tr -d '()", \n')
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
# The globe switches through KeyboardsCurrentAndNext, not AppleKeyboards: a film job's list (id_ID twice, no Cutling) outlived a correct
# AppleKeyboards on the iOS 17.2 iPhone, whose Apple keyboard then showed the emoji key instead of the globe. iOS builds it again from the list.
for k in $(xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults read com.apple.keyboard.preferences KeyboardsCurrentAndNext 2>/dev/null | tr -d '()",'); do
  case " $want_keyboard $extra $kb " in *" $k "*) ;; *)
    xcrun simctl spawn "$DEVICE_QUEUE_UDID" defaults delete com.apple.keyboard.preferences KeyboardsCurrentAndNext
    keyboards=""; break ;;
  esac
done
# iOS drops a keyboard from the list it reads when that keyboard's app is not installed yet (a new simulator, whose app the
# test run installs later): the app goes in first from the build ($build, set by the caller), and the list is written again.
app="$(ls -d "${build:-/nonexistent}"/DerivedData/Build/Products/Debug-iphonesimulator/Cutling.app 2>/dev/null | head -1)"
if [ -n "$kb" ] && [ -n "$app" ] && ! xcrun simctl get_app_container "$DEVICE_QUEUE_UDID" com.matsuokengo.Cutling >/dev/null 2>&1; then
  xcrun simctl install "$DEVICE_QUEUE_UDID" "$app" && keyboards=""
fi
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
