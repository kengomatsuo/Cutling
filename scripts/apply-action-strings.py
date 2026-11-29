#!/usr/bin/env python3
"""Writes, for every language folder of CutlingAction: InfoPlist.strings with the share-sheet name (the language's own "Fill a Cutling"
from Cutling's Localizable.strings; English until that language has it) and Localizable.strings with the keys the extension's compiled
sources use (a key is used when its fixed parts appear in order inside one string literal of those sources). Safe to rerun after
languages gain translations. Usage: scripts/apply-action-strings.py [--check]"""
import os, re, sys, glob
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXC = ['ColorPaletteSection','Cutling','CutlingStore','FreeLimit','FillInPills','Placeholders','FillInValueKind','FillIn','FillInEdit','FillInForm',
       'FillInFinder','FillInSuggestions','FillInShared','FillInNameModel','RichText','ExpirationPicker','IconPickerView','InputTypePickerSection','SfSymbolCatalog']
sources = glob.glob(root + '/CutlingAction/*.swift') + [root + '/Cutling/%s.swift' % n for n in EXC] + [root + '/CutlingShare/ShareView.swift']
literals = []
for p in sources:
    for m in re.finditer(r'"((?:[^"\\\n]|\\.)*)"', open(p, encoding='utf8').read()):
        literals.append(m.group(1))
def parse(p):
    d = {}
    for l in open(p, encoding='utf8'):
        m = re.match(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";', l)
        if m: d[m.group(1)] = m.group(2)
    return d
def esc(s): return s
def used(key):
    parts = [x for x in re.split(r'%(?:\d\$)?(?:@|lld|d|ld|f)', key) if x]
    for lit in literals:
        lit = re.sub(r'\\\([^)]*\)', '\x00', lit)
        pos = 0; ok = True
        for part in parts:
            i = lit.find(part, pos)
            if i < 0: ok = False; break
            pos = i + len(part)
        if ok and (len(parts) > 1 or lit.replace('\x00', '%@') == key or lit == key): return True
    return False
en = parse(root + '/Cutling/en.lproj/Localizable.strings')
keys = [k for k in en if used(k)]
if '--check' in sys.argv:
    print(len(keys), 'keys'); print('\n'.join(keys)); sys.exit()
for folder in sorted(os.listdir(root + '/CutlingAction')):
    if not folder.endswith('.lproj'): continue
    lp = root + '/Cutling/' + folder + '/Localizable.strings'
    tr = parse(lp) if os.path.exists(lp) else {}
    d = root + '/CutlingAction/' + folder
    with open(d + '/InfoPlist.strings', 'w', encoding='utf8') as f:
        f.write('CFBundleDisplayName = "%s";\n' % tr.get('Fill a Cutling', 'Fill a Cutling'))
    if folder == 'Base.lproj': continue
    with open(d + '/Localizable.strings', 'w', encoding='utf8') as f:
        for k in keys:
            if k in tr: f.write('"%s" = "%s";\n' % (k, tr[k]))
