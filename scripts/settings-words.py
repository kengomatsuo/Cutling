#!/usr/bin/env python3
"""Writes Cutling/SettingsWords.plist: the words iOS's own Settings shows on Cutling's page and its Keyboards page, in every
language iOS ships, read from the strings files of the installed simulator runtimes (iOS 17 and the newest), so the picture
of Settings in the setup guide (Cutling/SettingsDemo.swift) shows Settings' words and no translation of them.

  scripts/settings-words.py            writes the plist and prints what differs between the two systems
  scripts/settings-words.py --check    also compares the bold names in each locale's two guide sentences with iOS's words

Keys of the plist: "old" (iOS 17 to 25) and "new" (iOS 26 and later), each a dictionary by iOS's language name (en, en_GB,
pt_BR, zh_CN ...), each holding the words named in WORDS below ("new" also the globe list's, GLOBE_WORDS); and
"keyboardNames" > "all", each iOS keyboard's own name by its identifier (en_GB: English (UK)).
"""
import json, plistlib, re, subprocess, sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
# word: (file in the runtime, key)
WORDS = {
    "settings": ("System/Library/PrivateFrameworks/Preferences.framework/{l}.lproj/Localizable.strings", "BACK"),
    "keyboards": ("System/Library/PreferenceBundles/KeyboardSettings.bundle/{l}.lproj/Keyboard~iphone.strings", "KEYBOARDS"),
    "allowFullAccess": ("System/Library/PrivateFrameworks/Preferences.framework/{l}.lproj/PSSystemPolicy.strings", "KEYBOARD_NETWORKING"),
    "allowAccess": ("System/Library/PrivateFrameworks/Preferences.framework/{l}.lproj/PSSystemPolicy.strings", "ALLOW_ACCESS_FORMAT"),
    "backgroundAppRefresh": ("System/Library/PrivateFrameworks/Preferences.framework/{l}.lproj/PSSystemPolicy.strings", "BACKGROUND_APP_REFRESH"),
    "cellularData": ("System/Library/PrivateFrameworks/Preferences.framework/{l}.lproj/PSSystemPolicy.strings", "CELLULAR_DATA"),
    "footer": ("System/Library/PreferenceBundles/KeyboardSettings.bundle/{l}.lproj/Keyboard~iphone.strings", "APP_KEYBOARDS_INFO"),
    "footerLink": ("System/Library/PreferenceBundles/KeyboardSettings.bundle/{l}.lproj/Keyboard~iphone.strings", "APP_KEYBOARDS_INFO_LINK"),
}
# The keyboard list iOS shows when the globe key is held (GlobeDemo.swift), read from the newest runtime only: words a
# language may lack, so a language without them still keeps its Settings words.
GLOBE_WORDS = {
    "keyboardSettings": ("System/Library/PrivateFrameworks/UIKitCore.framework/{l}.lproj/Localizable.strings", "Keyboard Settings\u2026"),
    "emoji": ("System/Library/PrivateFrameworks/UIKitCore.framework/{l}.lproj/Localizable.strings", "emoji"),
    "layoutQWERTY": ("System/Library/PreferenceBundles/KeyboardSettings.bundle/{l}.lproj/KeyboardLayouts.strings", "QWERTY"),
    "layoutAZERTY": ("System/Library/PreferenceBundles/KeyboardSettings.bundle/{l}.lproj/KeyboardLayouts.strings", "AZERTY"),
    "layoutQWERTZ": ("System/Library/PreferenceBundles/KeyboardSettings.bundle/{l}.lproj/KeyboardLayouts.strings", "QWERTZ"),
}

def runtimes():
    out = json.loads(subprocess.run(["xcrun", "simctl", "list", "runtimes", "-j"], capture_output=True, text=True).stdout)
    ios = sorted((tuple(int(p) for p in r["version"].split(".")), r["runtimeRoot"]) for r in out["runtimes"]
                 if r.get("platform") == "iOS" and r.get("isAvailable"))
    old = [r for r in ios if r[0][0] < 26]
    new = [r for r in ios if r[0][0] >= 26]
    if not old or not new:
        sys.exit("needs an iOS 17 to 25 runtime and an iOS 26 or later one")
    return {"old": old[0], "new": new[-1]}

def strings(path):
    try:
        with open(path, "rb") as f:
            return plistlib.load(f)
    except Exception:
        # A text strings file: plutil turns it into a plist.
        out = subprocess.run(["plutil", "-convert", "xml1", "-o", "-", str(path)], capture_output=True)
        return plistlib.loads(out.stdout) if out.returncode == 0 else {}

def read(root, extra={}):
    root = Path(root)
    langs = sorted(p.name[:-6] for p in (root / "System/Library/PrivateFrameworks/Preferences.framework").glob("*.lproj"))
    table = {}
    for l in langs:
        words, cache = {}, {}
        for word, (file, key) in WORDS.items():
            # A regional variant that lacks a file shows its base language's words (en_IN: en), as iOS falls back.
            for name in (l, l.split("_")[0]):
                path = root / file.format(l=name)
                if path not in cache:
                    cache[path] = strings(path) if path.exists() else {}
                if key in cache[path]:
                    words[word] = cache[path][key]
                    break
        if len(words) == len(WORDS):
            for word, (file, key) in extra.items():
                for name in (l, l.split("_")[0], "en"):
                    path = root / file.format(l=name)
                    if path not in cache:
                        cache[path] = strings(path) if path.exists() else {}
                    if key in cache[path]:
                        words[word] = cache[path][key]
                        break
            table[l] = words
        else:
            print(f"  {l}: lacks {sorted(set(WORDS) - set(words))}, left out", file=sys.stderr)
    return table

def indicators(root):
    """Each iOS keyboard's own name (its UI-LanguageIndicator, "English (UK)", "Deutsch"), by keyboard identifier."""
    names = {}
    for plist in sorted((Path(root) / "System/Library/TextInput").glob("TextInput_*.bundle/Keyboard-*.plist")):
        try:
            with open(plist, "rb") as f:
                name = plistlib.load(f).get("UI-LanguageIndicator")
        except Exception:
            continue
        if name:
            names[plist.stem[len("Keyboard-"):]] = name
    return names

def bold_runs(s):
    return re.findall(r"\*\*(.+?)\*\*", s)

def check(table):
    """Each locale's sentences against the words of the iOS language that locale resolves to (its own name, or its base)."""
    bad = 0
    for lproj in sorted((REPO / "Cutling").glob("*.lproj")):
        loc = lproj.name[:-6]
        ios = next((c for c in (loc.replace("-", "_"), loc.split("-")[0],
                                {"zh-Hans": "zh_CN", "zh-Hant": "zh_TW", "nb": "no", "pt": "pt_BR"}.get(loc, "")) if c in table), None)
        text = (lproj / "Localizable.strings").read_text(encoding="utf-8", errors="replace")
        def value(key):
            m = re.search(r'^"' + re.escape(key) + r'"\s*=\s*"(.*)";\s*$', text, re.M)
            return m.group(1) if m else ""
        k = bold_runs(value("Tap **Keyboards** and enable **Cutling**."))
        f = bold_runs(value("Turn on **Allow Full Access** so the keyboard can copy images to your clipboard."))
        want = table.get(ios or "en")
        got = (k[0] if k else "", f[0] if f else "")
        if got != (want["keyboards"], want["allowFullAccess"]):
            bad += 1
            print(f"  {loc} (iOS {ios or 'has none: en'}): sentence says {got}, iOS says {(want['keyboards'], want['allowFullAccess'])}; keyboard name in sentence: {k[1] if len(k) > 1 else ''}")
    print(f"locales whose bold names differ from iOS's: {bad}")

def main():
    found = runtimes()
    out = {}
    for name, (version, root) in found.items():
        print(f"{name}: iOS {'.'.join(map(str, version))}", file=sys.stderr)
        out[name] = read(root, GLOBE_WORDS if name == "new" else {})
        print(f"  {len(out[name])} languages", file=sys.stderr)
    for l in sorted(set(out["old"]) & set(out["new"])):  # the Settings words only; the globe's are iOS 26's alone
        for w in WORDS:
            if out["old"][l][w] != out["new"][l][w]:
                print(f"  differs {l} {w}: {out['old'][l][w]!r} -> {out['new'][l][w]!r}")
    out["keyboardNames"] = {"all": indicators(found["new"][1])}
    print(f"  {len(out['keyboardNames']['all'])} keyboard names", file=sys.stderr)
    with open(REPO / "Cutling/SettingsWords.plist", "wb") as f:
        plistlib.dump(out, f, fmt=plistlib.FMT_BINARY, sort_keys=True)
    print(f"wrote Cutling/SettingsWords.plist ({(REPO / 'Cutling/SettingsWords.plist').stat().st_size} bytes)", file=sys.stderr)
    if "--check" in sys.argv:
        check(out["new"])

main()
