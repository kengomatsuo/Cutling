#!/usr/bin/env python3
"""Writes the label words of every language (docs/research/ondevice-ml/labels/<code>.json, one per language, written from the
meaning by native-level writers with a back-check beside each) into Cutling/FillInValueKind.swift between its GENERATED markers.
Run after changing a list: python3 scripts/label-words.py"""
import json, os, unicodedata, glob
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
kinds = ["name", "phone", "email", "address", "date", "order", "amount"]
out = ["    // BEGIN GENERATED label words (scripts/label-words.py)", "    static let labelWordsByLanguage: [String: [FillInValueKind: [String]]] = ["]
for path in sorted(glob.glob(os.path.join(root, "docs/research/ondevice-ml/labels/*.json"))):
    code = os.path.basename(path)[:-5]
    data = json.load(open(path, encoding="utf8"))
    assert set(data) == set(kinds), (code, set(data) ^ set(kinds))
    out.append('        "%s": [' % code)
    for k in kinds:
        words = []
        for w in data[k]:
            w = unicodedata.normalize("NFC", w.strip().lower()).replace("ς", "σ").replace("ي", "ی").replace("ك", "ک")
            if any(0x0370 <= ord(c) <= 0x03FF or 0x1F00 <= ord(c) <= 0x1FFF for c in w):
                w = unicodedata.normalize("NFC", "".join(c for c in unicodedata.normalize("NFD", w) if unicodedata.category(c) != "Mn"))
            if w and w not in words: words.append(w)
        out.append("            .%s: [%s]," % (k, ", ".join(json.dumps(w, ensure_ascii=False) for w in words)))
    out.append("        ],")
out += ["    ]", "    // END GENERATED label words"]
p = os.path.join(root, "Cutling/FillInValueKind.swift")
s = open(p, encoding="utf8").read()
a = s.index("    // BEGIN GENERATED label words"); b = s.index("    // END GENERATED label words") + len("    // END GENERATED label words")
s = s[:a] + "\n".join(out) + s[b:]
open(p, "w", encoding="utf8").write(s)
print("languages:", len(glob.glob(os.path.join(root, "docs/research/ondevice-ml/labels/*.json"))))
