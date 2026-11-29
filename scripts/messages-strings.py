#!/usr/bin/env python3
"""Writes CutlingMessages/<locale>.lproj/{Localizable,InfoPlist}.strings: every key the Messages app shows, copied from the
app's and the keyboard's catalogues in that locale, plus the strings only Messages has, from
docs/plans/imessage/strings-new.json. Run it again whenever a catalogue changes."""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM_APP = ["Images", "Text", "Search cutlings", "Search", "Close", "Cancel", "Next", "Inserted", "No Cutlings Yet",
            "Text Cutling", "Image Cutling", "Image", "Pinned", "Open Cutling"]
FROM_KEYBOARD = ["Insert", "%@, %lld of %lld"]
NEW = ["All", "Create Cutling", "Open Cutling to load this image", "Couldn’t add this to your message"]
# Where an app catalogue entry is wrong for this surface: Serbian's app catalogue still has the Latin "Tekst", and the
# three segments (All, Images, Text) must share one script.
OVERRIDES = {"sr": {"Text": "Текст"}}
LINE = re.compile(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";\s*$')

def read(path):
    out = {}
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            m = LINE.match(line.strip())
            if m: out[m.group(1)] = m.group(2)
    return out

def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"')

new = json.load(open(os.path.join(ROOT, "docs/plans/imessage/strings-new.json"), encoding="utf-8"))
locales = sorted(d[:-6] for d in os.listdir(os.path.join(ROOT, "Cutling")) if d.endswith(".lproj"))
missing = []
for loc in locales:
    app = read(os.path.join(ROOT, "Cutling", loc + ".lproj", "Localizable.strings"))
    kb = read(os.path.join(ROOT, "CutlingKeyboard", loc + ".lproj", "Localizable.strings"))
    lines = []
    for key in FROM_APP:
        if key in OVERRIDES.get(loc, {}): lines.append((key, esc(OVERRIDES[loc][key])))
        elif key in app: lines.append((key, app[key]))
        else: missing.append(f"{loc}: {key} (app)")
    for key in FROM_KEYBOARD:
        if key in kb: lines.append((key, kb[key]))
        else: missing.append(f"{loc}: {key} (keyboard)")
    for key in NEW:
        value = new.get(loc, {}).get(key)
        if value: lines.append((key, esc(value)))
        else: missing.append(f"{loc}: {key} (new)")
    folder = os.path.join(ROOT, "CutlingMessages", loc + ".lproj")
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "Localizable.strings"), "w", encoding="utf-8") as f:
        f.write("/* Cutling in Messages. Written by scripts/messages-strings.py from the app's and keyboard's catalogues. */\n")
        for key, value in lines: f.write(f'"{key}" = "{value}";\n')
    plist = read(os.path.join(ROOT, "Cutling", loc + ".lproj", "InfoPlist.strings"))
    with open(os.path.join(folder, "InfoPlist.strings"), "w", encoding="utf-8") as f:
        f.write(f'"CFBundleDisplayName" = "{plist.get("CFBundleDisplayName", "Cutling")}";\n')
print(f"{len(locales)} locales written")
if missing:
    print("MISSING:\n  " + "\n  ".join(missing)); sys.exit(1)
