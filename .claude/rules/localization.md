---
paths:
  - "*/*.lproj/*.strings"
  - "Cutling/Mac/**"
  - "translate_release_notes.py"
  - "fastlane/metadata*/**/release_notes.txt"
---

- `Localizable.strings` is hand-translated in every locale, keeping the terms that locale already uses (including how it writes "Cutling"). The Google-translate flow of `./deploy.sh release_notes` and `release_notes_mac` is for fastlane release notes only.
- Every UI literal in `Cutling/Mac/*.swift` has a key in all 76 `Localizable.strings` (`check_mac_ui_strings.py`, run by `./deploy.sh build|dist|mas`); its locales are written from `docs/mac-strings-brief.md`, never from the English.
- A view property shown with `Text(x)` is `LocalizedStringKey`, never `String`, which skips lookup and ships English.
