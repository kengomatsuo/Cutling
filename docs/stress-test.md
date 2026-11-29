# Stress test: content that breaks layouts

One seed holds the content a real clipboard produces and a layout is likely to get wrong: `Cutling/StressSeedData.swift` (Debug builds only).

- **Texts (30):** 10,000 characters, one unbroken 10,000-character word and URL, thousands of newlines, only newlines, only whitespace, Zalgo, right-to-left override and mixed bidi, Hebrew and Arabic, ZWJ families and flags, Tibetan, Thai, Devanagari, Burmese, CJK, control characters, NUL, tabs, a 500-character name, an unbroken name, a name with line breaks, no name, 300 fill-in blanks, malformed blanks, rich text with a very long heading and link, unterminated rich text, code with a 3,600-character identifier, emoji in the name.
- **Pictures (13):** 1 by 20,000, 20,000 by 1, 1,170 by 30,000, 30,000 by 1,170, 12,000 by 12,000, 1 by 1, transparent, HEIC, animated GIF, corrupt file, empty file, a file that is missing, a very long name.
- **Recently Deleted:** 14 of the above. **Mac History:** the texts plus a 1,170 by 30,000 screenshot.
- `-STRESS_MAX` adds filler up to the store's caps (5,000 texts of 9,999 characters, 500 photos).

## Launch

| Where | How |
|---|---|
| iOS Simulator | launch Cutling with `-STRESS_TEST` (the app's own store; a relaunch keeps the set) |
| Mac | `Cutling.app/Contents/MacOS/Cutling -SNAPSHOT_MODE -SNAPSHOT_STRESS` (throwaway store); `-SNAPSHOT_SCREEN picker\|editor\|editImage\|deleted\|settings`, `-SNAPSHOT_EDIT_AT n` picks the cutling the editor opens |

## Captures

- iOS: `StressUITests` through `scripts/stress-sim.sh` (device queue job): grid pages, select mode, every editor, Recently Deleted, light and dark.
- iOS keyboard memory with the seed: `scripts/keyboard-memory.sh queue -1x0 -2x0` (`-1` the set, `-2` up to the caps).
- Mac: `scripts/stress-mac.sh <Cutling.app> <out> [light|dark]`. Windows are parked below the desktop picture and read with `screencapture -l`.

## Rules the seed taught

- A read-only line draws `Cutling.previewSource` and `Cutling.shownName` (`DisplayText.swift`): at most six combining marks per letter, no control characters, a name on one line. The stored text is never changed.
- A picture a view draws goes through `loadDisplayImage` (`DisplayImage.swift`), at most 3,000 pixels on its long side; copy and save read the file's own bytes.
- A thumbnail decodes at most 4,096 pixels on its long side before its centre square is cut.
- Tests: `Tests/DisplayText/run.sh`, `Tests/DisplayImage/run.sh`.
