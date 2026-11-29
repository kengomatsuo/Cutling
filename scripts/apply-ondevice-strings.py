#!/usr/bin/env python3
"""Adds card ASG121's eleven strings (docs/research/ondevice-ml/strings/BRIEF.md) to every Cutling/<lang>.lproj/Localizable.strings
from the group modules there (each defines T: language -> the 11 strings in BRIEF order). A regional folder takes its base language;
English folders take the English. Only keys a folder lacks are added. Usage: python3 scripts/apply-ondevice-strings.py"""
import os, re, glob, importlib.util
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
keys = ["Suggested Blanks", "Suggest for Words", "Type one of these words and this cutling comes first.", "Add a word", "Add Blank",
        "Hide Suggested Blanks", "Remove %@", "%@: %@",
        "A cutling comes first when you type words it is about. The words stay on this device.", "From copied text", "Suggestions"]
T = {"en": keys}
for path in sorted(glob.glob(os.path.join(root, "docs/research/ondevice-ml/strings/group_*.py"))):
    spec = importlib.util.spec_from_file_location("m", path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    T.update(m.T)
# European Portuguese writes "escrever" where Brazil writes "digitar", and drops "você".
if "pt" in T:
    T["pt-PT"] = list(T["pt"])
    T["pt-PT"][2] = "Escreva uma destas palavras e este cutling aparece primeiro."
    T["pt-PT"][8] = "Um cutling aparece primeiro quando escreve palavras relacionadas com ele. As palavras ficam neste dispositivo."
for k, v in T.items(): assert len(v) == len(keys), (k, len(v))
for k, v in T.items():
    for i, s in enumerate(v): assert s.count("%@") == keys[i].count("%@"), (k, i, s)
def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"')
missing = []
for folder in sorted(glob.glob(os.path.join(root, "Cutling/*.lproj"))):
    code = os.path.basename(folder)[:-6]
    if code == "Base": continue
    lang = "en" if code.startswith("en") else code if code in T else code.split("-")[0]
    if lang not in T: missing.append(code); continue
    p = os.path.join(folder, "Localizable.strings")
    present = {m.group(1) for l in open(p, encoding="utf8") for m in [re.match(r'^"((?:[^"\\]|\\.)*)"\s*=', l)] if m}
    lines = ['"%s" = "%s";' % (esc(k), esc(v)) for k, v in zip(keys, T[lang]) if esc(k) not in present]
    if lines:
        with open(p, "a", encoding="utf8") as f: f.write("\n/* MARK: - Suggest for Words, Suggested Blanks (ASG121) */\n" + "\n".join(lines) + "\n")
print("missing languages:", missing or "none")
