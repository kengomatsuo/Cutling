#!/usr/bin/env python3
"""The Keywords rename (ASG121): adds "Keywords", its footer and "Suggest by Keywords" to every Cutling/<lang>.lproj/Localizable.strings
from docs/research/ondevice-ml/strings/group_kw.py (regional folders take their base language, pt-PT its own when given), and drops the
two keys they replace. Usage: python3 scripts/apply-keywords-strings.py"""
import os, re, glob, importlib.util
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
keys = ["Keywords", "Type one of these and this cutling comes first.", "Suggest by Keywords"]
old = ["Suggest for Words", "Type one of these words and this cutling comes first."]
spec = importlib.util.spec_from_file_location("m", os.path.join(root, "docs/research/ondevice-ml/strings/group_kw.py"))
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
T = dict(m.T); T["en"] = keys
def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"')
missing = []
for folder in sorted(glob.glob(os.path.join(root, "Cutling/*.lproj"))):
    code = os.path.basename(folder)[:-6]
    if code == "Base": continue
    lang = "en" if code.startswith("en") else code if code in T else code.split("-")[0]
    if lang not in T: missing.append(code); continue
    p = os.path.join(folder, "Localizable.strings")
    lines = open(p, encoding="utf8").read().split("\n")
    lines = [l for l in lines if not any(l.startswith('"%s" =' % esc(k)) for k in old)]
    present = {mm.group(1) for l in lines for mm in [re.match(r'^"((?:[^"\\]|\\.)*)"\s*=', l)] if mm}
    add = ['"%s" = "%s";' % (esc(k), esc(v)) for k, v in zip(keys, T[lang]) if esc(k) not in present]
    text = "\n".join(lines)
    if add: text = text.rstrip("\n") + "\n\n/* MARK: - Keywords (ASG121) */\n" + "\n".join(add) + "\n"
    open(p, "w", encoding="utf8").write(text)
print("missing:", missing or "none")
