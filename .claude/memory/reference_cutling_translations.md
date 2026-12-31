---
name: Cutling name translations across all locales
description: How "Cutling" (brand/concept) is localized in each language — critical for any new translated strings
type: reference
---

Each locale's form is `CFBundleDisplayName` in `Cutling/<locale>.lproj/InfoPlist.strings`.

1. **Keep Latin "Cutling"**: the Latin-script languages, el, zh-Hans and zh-Hant. Some decline it (cs, sk, pl, et, fi) or suffix it (hu, tr).
2. **Transliterate to local script**: ar, bg, bn, fa, gu, he, hi, ja, kn, ko, ml, mr, or, pa, ru, sr, ta, te, th, uk, ur

**How to apply:** When creating any new translated string that includes "Cutling", use the locale's own form. Never assume "Cutling" stays in Latin script for all languages.
