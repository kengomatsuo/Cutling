#!/bin/bash
# Sends keys to the Mac picker of a Debug build through the app's own event path and prints the picker's state after each:
#   scripts/mac-picker-keys.sh <Cutling.app> "down down return" [app arguments ...]
set -u
app="${1:?Cutling.app}"; keys="${2:?keys}"; shift 2
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
out="$(mktemp)"
"$bin" -SNAPSHOT_MODE -SNAPSHOT_STORE "mp$$" -SNAPSHOT_SCREEN picker -SNAPSHOT_KEYS "$keys" "$@" >/dev/null 2>"$out" &
pid=$!
# The app writes one line per key once it has acted on it; a `wait` writes none.
n=$(tr ' ' '\n' <<<"$keys" | grep -cvE '^(wait)?$')
bun ~/.claude/scripts/wait-for.ts change "$out" --pid $pid -- "[ \$(grep -cE '^PICKERKEYS (.* \| tab=|(pace|gap|pause):)' '$out') -ge $n ]"
kill $pid 2>/dev/null; wait $pid 2>/dev/null
grep PICKERKEYS "$out" | sed 's/^PICKERKEYS //' || echo "no log"
