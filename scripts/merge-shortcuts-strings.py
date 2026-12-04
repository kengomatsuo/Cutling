#!/usr/bin/env python3
"""Adds the Shortcuts teaching's strings (REL-66), written per language from the section "Shortcuts teaching
(REL-66)" of docs/onboarding-strings-brief.md into docs/research/onboarding/strings-shortcuts/<language>.json,
to each of that language's Cutling/<folder>.lproj/Localizable.strings. A key a folder already has is replaced,
so a corrected language file can be merged again.

    python3 -I scripts/merge-shortcuts-strings.py
"""
import json, pathlib, re, sys

repo = pathlib.Path(__file__).resolve().parent.parent
# Brief ID -> the key the Swift code looks up (its English literal, %@ for each interpolation).
KEYS = {
    "S1": "Shortcuts", "S2": "Siri Tips", "S3": "Save and copy by asking Siri or searching.",
    "S4": "Nothing to set up.", "S5": "Start with this one",
    "S6": "Copy something, then say this to Siri. Cutling opens with it, ready to save.",
    "S7": "Not tried yet", "S8": "You ran it. You\u2019re set.", "S9": "Ways to run it", "S10": "Ask Siri",
    "S11": "Say the words above.",
    "S12": "Swipe down on the Home Screen, type Cutling, then tap Add from Clipboard.",
    "S13": "Action Button", "S14": "Press and hold it to save what you copied.", "S15": "Set It Up",
    "S16": "More shortcuts", "S17": "Find",
    "S18": "In the Shortcuts app, each of these is a tile to run, add to your Home Screen or build on.",
    "S19": "Apple\u2019s Shortcuts app isn\u2019t installed.", "S20": "Get Shortcuts",
    "S21": "One press saves what you copied.", "S22": "Open **Settings** and tap **Action Button**.",
    "S23": "Swipe to **Shortcut**.",
    "S24": "Tap **Choose a Shortcut**, search for **Cutling**, then tap **Add from Clipboard**.",
    "S25": "It ran. You\u2019re set.", "S26": "Then copy some text and press and hold the Action button.",
    "S27": "Or swipe down on the Home Screen and type Cutling.",
    "S28": "Say %@ to save what you copied. For more, tap %@ in Cutling, then Shortcuts.",
    "S29": "Nothing to save from the clipboard", "S30": "Already saved",
    "S31": "Or swipe down on the Home Screen and type its name.",
}
BUDGET = {"S1": 20, "S2": 24, "S3": 70, "S4": 34, "S5": 30, "S6": 110, "S7": 24, "S8": 34, "S9": 28, "S10": 20,
          "S11": 40, "S12": 120, "S13": 24, "S14": 60, "S15": 20, "S16": 28, "S17": 16, "S18": 110, "S19": 60,
          "S20": 24, "S21": 50, "S22": 80, "S23": 50, "S24": 120, "S25": 34, "S26": 90, "S27": 80, "S28": 130,
          "S29": 44, "S30": 24, "S31": 80}
HEADER = "/* Shortcuts teaching (REL-66, docs/onboarding-strings-brief.md) */"

def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")

def check(name, strings):
    problems = []
    for i in KEYS:
        v = strings.get(i)
        if not v: problems.append(f"{name}: no {i}"); continue
        if v.count("%@") != KEYS[i].count("%@"): problems.append(f"{name} {i}: %@ count")
        if v.count("**") != KEYS[i].count("**"): problems.append(f"{name} {i}: ** count")
        if len(v) > BUDGET[i]: problems.append(f"{name} {i}: {len(v)} > {BUDGET[i]}")
    return problems

def main():
    source = "".join(p.read_text() for p in (repo / "Cutling").glob("*.swift"))
    missing = [k for k, v in KEYS.items() if not all(part in source for part in v.split("%@") if part)]
    if missing: sys.exit(f"keys not found in Cutling/*.swift: {missing}")
    files = sorted((repo / "docs/research/onboarding/strings-shortcuts").glob("*.json"))
    langs = {p.stem: json.loads(p.read_text()) for p in files}
    problems = [x for n, d in langs.items() for x in check(n, d["strings"])]
    if problems: sys.exit("nothing written:\n" + "\n".join(problems))
    folders = 0
    for name, data in langs.items():
        for folder in data["folders"]:
            strings = {**data["strings"], **data.get("overrides", {}).get(folder, {})}
            target = repo / "Cutling" / f"{folder}.lproj" / "Localizable.strings"
            text = target.read_text()
            for i, key in KEYS.items():
                text = re.sub(r'^"' + re.escape(esc(key)) + r'"\s*=.*\n', "", text, flags=re.M)
            text = text.replace("\n" + HEADER + "\n", "\n")
            lines = [f'"{esc(KEYS[i])}" = "{esc(strings[i])}";' for i in KEYS]
            target.write_text(text.rstrip("\n") + "\n\n" + HEADER + "\n" + "\n".join(lines) + "\n")
            folders += 1
    print(f"{len(langs)} languages, {folders} folders")

main()
