#!/usr/bin/env python3
"""Adds the programmable-cutling strings (docs/plans/programmable-cutlings/strings/BRIEF.md) to every target's
<lang>.lproj/Localizable.strings and to Cutling/<lang>.lproj/InfoPlist.strings, from the group modules beside the brief
(each defines T: language -> {ID: string}). A regional folder takes its own entry when there is one, else its base language;
English folders take the English. Only keys a file lacks are appended, in one write; no line already there is changed.

Usage: python3 scripts/apply-programmable-strings.py            add what is missing
       python3 scripts/apply-programmable-strings.py --check    report only: exits 1 on a bad string or a missing key
       python3 scripts/apply-programmable-strings.py --refresh  after a module changed: rewrite the changed values, in this script's own block only
       python3 scripts/apply-programmable-strings.py --backcheck  write strings/backcheck.md from the modules' B tables"""
import glob, importlib.util, os, re, sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
here = os.path.join(root, "docs/plans/programmable-cutlings/strings")
MARK = "/* MARK: - Programmable cutlings (docs/plans/programmable-cutlings/strings/BRIEF.md) */"

KEYS = {
    "A1": "Shortcuts and Logic", "A2": "Shortcut Result", "A3": "What a shortcut returns", "A4": "If",
    "A5": "Text typed only when…", "A6": "Lookup Table", "A7": "JNE → jne.co.id/track",
    "P1": "If %@", "P2": "Otherwise If %@", "P3": "Otherwise", "P4": "End If", "P5": "%@ → Table",
    "C1": "%@ is %@", "C2": "%@ is not %@", "C3": "%@ contains %@", "C4": "%@ is empty", "C5": "%@ is not empty",
    "C6": "time is before %@", "C7": "time is after %@", "D1": "the day is %@", "D2": "the day is not %@",
    "F1": "Running %@…", "F2": "Run Again", "F3": "No answer from Shortcuts", "F4": "Stopped in Shortcuts",
    "F5": "%@ returned nothing", "F6": "No shortcut named %@ on this Mac", "F7": "Needs permission to run shortcuts",
    "F8": "No shortcut named %@ on this iPhone", "F11": "No shortcut named %@ on this iPad", "F9": "%@ didn’t finish", "F10": "%@ took too long",
    "L1": "Name in Shortcuts", "L2": "Search Shortcuts", "L3": "Loading your shortcuts…",
    "L4": "iOS doesn’t let an app list your shortcuts, so type the name as it is in Shortcuts.",
    "L5": "Input", "L6": "Use Latest Value For", "L7": "15 Minutes", "L8": "1 Hour", "L9": "1 Day", "L10": "1 Week",
    "L11": "The keyboard and the share sheet can’t run a shortcut. They type its latest value while it is newer than this.",
    "L12": "Run Now", "L13": "Latest Value",
    "L14": "In Shortcuts, open “%@” and add Update Cutling Value as its last action.",
    "L15": "your shortcut", "L16": "Give it the shortcut’s result.",
    "L17": "Run the shortcut from an automation: when an app opens, or every morning.",
    "L18": "Open Shortcuts", "L19": "Keep It Fresh with an Automation",
    "L20": "A Blank or Shortcut Result", "L21": "The Day", "L22": "The Time", "L23": "Test",
    "O1": "is", "O2": "is not", "O3": "contains", "O4": "is empty", "O5": "is not empty", "O6": "is before", "O7": "is after",
    "L24": "Weekend", "X1": "Weekdays", "W1": "Which Day", "W2": "Time of Day",
    "L25": "The text between If and Otherwise is typed only when this is true.",
    "L26": "Pick By", "L27": "When %@ Is", "L28": "Add Row", "L29": "Anything Else",
    "L30": "%@ offers these as its choices.", "V1": "Value",
    "I1": "Update Cutling Value",
    "I2": "Keep a shortcut's result in Cutling, so the keyboard types it without running the shortcut.",
    "I3": "Shortcut Name", "I4": "For Input", "I5": "Update ${name} to ${value}",
    "M1": "From Shortcuts · %@", "M2": "Latest value · %@",
    "M3": "macOS will say Cutling wants to control “Shortcuts Events”. That is the part of macOS that runs shortcuts. Cutling uses it only to run the shortcuts your cutlings name, **on this Mac**, and type what they return.",
    "K1": "No Value Yet", "K2": "No Value for %@",
}
# FillInPills.swift draws these in every target; the day's words (Weekend, Weekdays) are among them since 2026-11-29.
PILLS = ["P1", "P2", "P3", "P4", "P5", "C1", "C2", "C3", "C4", "C5", "C6", "C7", "D1", "D2", "L24", "X1"]
FORM = ["F1", "F2", "F3", "F4", "F5", "F7", "F9"]
# ShortcutResults.swift (ShortcutRun.missingText) is compiled into every target.
DEVICE = ["F6", "F8", "F11"]
TARGETS = {
    "Cutling": [i for i in KEYS if i not in ("K1", "K2")],
    "CutlingAction": PILLS + FORM + DEVICE,
    "CutlingKeyboard": PILLS + ["K1", "K2"] + DEVICE,
    "CutlingShare": PILLS + DEVICE, "CutlingWidgets": PILLS + DEVICE, "CutlingMessages": PILLS + DEVICE,
}
# Shown on every use: a phrase of eight words at most (the designer's rule, spec.json everyUse).
EVERY_USE = PILLS[:5] + FORM + DEVICE + ["F10", "M1", "M2", "K1", "K2"]
SAME_EVERYWHERE = {"A7": KEYS["A7"]}
EXTRA = {"N1"}  # InfoPlist.strings.

T, B, builders = {}, {}, []
for path in sorted(glob.glob(os.path.join(here, "group_*.py"))):
    spec = importlib.util.spec_from_file_location("m", path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    for table, more in ((T, m.T), (B, getattr(m, "B", {}))):
        for lang, strings in more.items(): table.setdefault(lang, {}).update(strings)
    if hasattr(m, "build"): builders.append(m.build)
# A module may derive its strings from the others' (group_h writes "… on this iPad" from "… on this iPhone").
for build in builders:
    for lang, strings in build(T).items(): T.setdefault(lang, {}).update(strings)

SPEC = re.compile(r"%(?:(\d+)\$)?(@|lld|d|ld)")
def args(s): return [(m.group(1), m.group(2)) for m in SPEC.finditer(s)]

problems, notes = [], []
wanted = set(KEYS) - set(SAME_EVERYWHERE) | EXTRA
for lang, table in sorted(T.items()):
    for i in sorted(wanted - set(table)): problems.append(f"{lang} {i}: missing")
    for i in sorted(set(table) - wanted): problems.append(f"{lang} {i}: unknown ID")
    for i, s in table.items():
        if i not in wanted: continue
        if not s or s != s.strip() or "\n" in s: problems.append(f"{lang} {i}: empty, padded or multi-line")
        if i in KEYS and i != "I5":
            want, got = args(KEYS[i]), args(s)
            if len(want) != len(got) or any(t != "@" for _, t in got):
                problems.append(f"{lang} {i}: placeholders {got} for {want}")
            elif len(got) > 1:
                numbered = [n for n, _ in got]
                if any(numbered) and sorted(numbered, key=str) != [str(k + 1) for k in range(len(got))]:
                    problems.append(f"{lang} {i}: positions {numbered}")
        if "%" in s.replace("%@", "").replace("%1$@", "").replace("%2$@", ""): problems.append(f"{lang} {i}: stray %")
    if "I5" in table and (table["I5"].count("${name}") != 1 or table["I5"].count("${value}") != 1): problems.append(f"{lang} I5: needs ${{name}} and ${{value}} once each")
    if "M3" in table:
        if table["M3"].count("**") != 2: problems.append(f"{lang} M3: needs one **…** pair")
        if "Shortcuts Events" not in table["M3"]: problems.append(f"{lang} M3: needs Shortcuts Events")
        if "Mac" not in table["M3"].split("**")[1] if table["M3"].count("**") == 2 else False: problems.append(f"{lang} M3: the bold words name the Mac")
    if "I1" in table and "L14" in table and table["I1"] not in table["L14"]: problems.append(f"{lang} L14: must quote I1 word for word")
    if lang.startswith("en"):
        for i, s in table.items():
            if " · " in s or " — " in s: problems.append(f"{lang} {i}: middot or em dash in English")
    for i in EVERY_USE:
        if i in table and len(table[i].replace("%1$@", "x").replace("%2$@", "x").split()) > 8: notes.append(f"{lang} {i}: over eight words: {table[i]}")

def language(code):
    if code.startswith("en"): return "en"
    return code if code in T else code.split("-")[0]
def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"')
def present(path, quoted=True):
    pat = re.compile(r'^\s*"((?:[^"\\]|\\.)*)"\s*=' if quoted else r'^\s*"?([A-Za-z]+)"?\s*=')
    with open(path, encoding="utf8") as f: return {m.group(1) for line in f for m in [pat.match(line)] if m}
def append(path, text):
    with open(path, "rb") as f:
        f.seek(0, 2)
        if f.tell():
            f.seek(-1, 2); last = f.read(1)
        else: last = b"\n"
    with open(path, "a", encoding="utf8") as f: f.write(("" if last == b"\n" else "\n") + text)

check = "--check" in sys.argv
if "--backcheck" in sys.argv:
    out = ["# Programmable cutlings strings: back-translations", "",
           "Each sentence from the group modules put back into English without looking at the key, by ID as in `BRIEF.md`.",
           "`P1(C1)` and `P2(C2)` are the pills as composed: C1 or C2 set into P1 or P2 with the blank Plan and the value Pro;",
           "`P1(D1)` is D1 set into P1 with Monday.", ""]
    for lang in sorted(B):
        out += [f"## {lang}", ""] + [f"- {i}: {s}" for i, s in B[lang].items()] + [""]
    with open(os.path.join(here, "backcheck.md"), "w", encoding="utf8") as f: f.write("\n".join(out))
    print("wrote backcheck.md for", len(B), "languages"); sys.exit(0)

LINE = re.compile(r'^"((?:[^"\\]|\\.)*)" = "((?:[^"\\]|\\.)*)";$')
def refresh(path, wanted):
    """Rewrites, inside this script's own block only, the lines whose value no longer matches the modules. Returns how many."""
    before = os.stat(path)
    with open(path, encoding="utf8") as f: lines = f.read().split("\n")
    if MARK not in lines: return 0
    changed, i = 0, len(lines) - 1 - lines[::-1].index(MARK) + 1
    while i < len(lines) and LINE.match(lines[i]):
        key, value = LINE.match(lines[i]).groups()
        if key in wanted and wanted[key] != value: lines[i] = '"%s" = "%s";' % (key, wanted[key]); changed += 1
        i += 1
    after = os.stat(path)
    if changed and (before.st_mtime_ns, before.st_size) == (after.st_mtime_ns, after.st_size):
        with open(path, "w", encoding="utf8") as f: f.write("\n".join(lines))
        return changed
    return 0

if "--refresh" in sys.argv:
    if problems:
        for p in problems: print("PROBLEM:", p)
        sys.exit(1)
    total = {}
    for target, ids in TARGETS.items():
        for folder in sorted(glob.glob(os.path.join(root, target, "*.lproj"))):
            code = os.path.basename(folder)[:-6]
            if code == "Base" or language(code) not in T: continue
            wanted = {esc(KEYS[i]): esc(SAME_EVERYWHERE.get(i) or T[language(code)][i]) for i in ids}
            n = refresh(os.path.join(folder, "Localizable.strings"), wanted)
            if n: total[target] = total.get(target, 0) + n
    print("rewritten in this script's own block:", total or "nothing, all current"); sys.exit(0)

missing_langs, added, lacking = set(), {}, 0
for target, ids in TARGETS.items():
    for folder in sorted(glob.glob(os.path.join(root, target, "*.lproj"))):
        code = os.path.basename(folder)[:-6]
        if code == "Base": continue
        lang = language(code)
        if lang not in T: missing_langs.add(code); continue
        path = os.path.join(folder, "Localizable.strings")
        have = present(path)
        lines = []
        for i in ids:
            value = SAME_EVERYWHERE.get(i) or T[lang].get(i)
            if value is None or esc(KEYS[i]) in have: continue
            lines.append('"%s" = "%s";' % (esc(KEYS[i]), esc(value)))
        if lines:
            lacking += len(lines)
            if not check and not problems: append(path, "\n" + MARK + "\n" + "\n".join(lines) + "\n"); added[target] = added.get(target, 0) + len(lines)
for folder in sorted(glob.glob(os.path.join(root, "Cutling", "*.lproj"))):
    code = os.path.basename(folder)[:-6]
    lang = language(code)
    path = os.path.join(folder, "InfoPlist.strings")
    if code == "Base" or lang not in T or "N1" not in T[lang] or not os.path.exists(path): continue
    if "NSAppleEventsUsageDescription" in present(path, quoted=False): continue
    lacking += 1
    if not check and not problems: append(path, 'NSAppleEventsUsageDescription = "%s";\n' % esc(T[lang]["N1"])); added["InfoPlist"] = added.get("InfoPlist", 0) + 1

for n in notes: print("note:", n)
for p in problems: print("PROBLEM:", p)
print("languages written:", len(T), "| folders without a language:", sorted(missing_langs) or "none")
print(("keys still to add: %d" % lacking) if check or problems else ("added: %s" % (added or "nothing, all present")))
sys.exit(1 if problems or missing_langs or (check and lacking) else 0)
