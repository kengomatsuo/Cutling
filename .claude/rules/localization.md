---
paths:
  - "*/*.lproj/*.strings"
  - "Cutling/Mac/**"
  - "translate_release_notes.py"
  - "fastlane/metadata*/**/release_notes.txt"
---

- `Localizable.strings` is hand-translated in every locale, keeping the terms that locale already uses (including how it writes "Cutling"). Release notes are written as `docs/release-workflow.md` step 3 says.
- Every UI literal in `Cutling/Mac/*.swift` has a key in all 76 `Localizable.strings` (`check_mac_ui_strings.py`, run by `./deploy.sh build|dist|mas`); its locales are written from `docs/mac-strings-brief.md`, never from the English.
- A view property shown with `Text(x)` is `LocalizedStringKey`, never `String`, which skips lookup and ships English.
