#!/usr/bin/env python3
"""Adds the iphone-context strings (share sheet Image/Text/Fill, Fill from the Screen) to the app's and both extensions'
Localizable.strings in every language, from scripts/iphone-context-strings.json, and gives the share extension the
Fill a Cutling strings it now shows (copied from the action extension's or the app's file of the same language)."""
import json, os, re, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
new = json.load(open(os.path.join(root, 'scripts/iphone-context-strings.json'), encoding='utf-8'))
# The iPad forms of the setup page's step 2 and footnote.
for lang, values in json.load(open(os.path.join(root, 'scripts/iphone-context-strings-ipad.json'), encoding='utf-8')).items():
    new.setdefault(lang, {}).update(values)
NEW_KEYS = ["Fill", "All Text", "Select Text", "Already Saved", "Tracking Number", "QR Code", "Select", "Deselect",
    "Fill from the Screen", "One press reads the chat you’re in.", "Add the shortcut.",
    "In Settings, choose it for the Action button or Back Tap.", "In a chat, press. Then tap a cutling in the keyboard.",
    "The screenshot is read on this iPhone and isn’t saved. What’s found stays in the keyboard for 10 minutes.",
    "Add Shortcut", "Fill from Screenshot", "In Shortcuts, add Take Screenshot, then Fill from Screenshot.", "Found %@.",
    "On", "Off", "Reads a screenshot on this iPhone and fills your cutlings with what it finds. The screenshot isn’t saved.",
    "Copy Filled Cutling", "Card", "In Control Center, add it as a control.",
    "The screenshot is read on this iPad and isn’t saved. What’s found stays in the keyboard for 10 minutes.",
    "Wi-Fi Password"]
# Existing keys the share extension now shows (its Text rows and Fill a Cutling), taken from the other bundles.
BORROW = ["Found", "Selected Text", "Address", "Phone Number", "Email", "URL", "Name", "Order Number", "Amount", "Date",
    "Cutlings", "Offer in the Keyboard for 10 Minutes", "Nothing here fits a blank", "Fill a Cutling", "Copy", "Copied", "Not Now"]
PAIR = re.compile(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;', re.M)

def read(path):
    return dict(PAIR.findall(open(path, encoding='utf-8').read())) if os.path.exists(path) else {}

def esc(s):
    return s.replace('\\', '\\\\').replace('"', '\\"') if '\\"' not in s else s

def append(path, pairs):
    have = read(path)
    add, seen = [], set(have)
    for k, v in pairs:
        if k not in seen: add.append((k, v)); seen.add(k)
    if not add: return 0
    with open(path, 'a', encoding='utf-8') as f:
        f.write('\n/* iphone-context: a shared picture opens on Image, Text or Fill; Fill from the Screen */\n')
        for k, v in add: f.write(f'"{k}" = "{v}";\n')
    return len(add)

missing = []
langs = sorted(d[:-6] for d in os.listdir(os.path.join(root, 'Cutling')) if d.endswith('.lproj'))
total = 0
for lang in langs:
    if lang.startswith('en'):
        values = {k: esc(k) for k in NEW_KEYS}
    else:
        values = {k: new.get(lang, {}).get(k) for k in NEW_KEYS}
        missing += [f'{lang}:{k}' for k, v in values.items() if not v]
        values = {k: v for k, v in values.items() if v}
    pairs = [(k, values[k]) for k in NEW_KEYS if k in values]
    app = read(os.path.join(root, f'Cutling/{lang}.lproj/Localizable.strings'))
    action = read(os.path.join(root, f'CutlingAction/{lang}.lproj/Localizable.strings'))
    borrowed = [(k, action.get(k) or app.get(k)) for k in BORROW if action.get(k) or app.get(k)]
    # The share extension shows FillInForm too: everything the action extension has.
    share_extra = [(k, v) for k, v in action.items()]
    for bundle, extra in (('Cutling', []), ('CutlingAction', borrowed), ('CutlingShare', borrowed + share_extra)):
        path = os.path.join(root, f'{bundle}/{lang}.lproj/Localizable.strings')
        if os.path.exists(path): total += append(path, pairs + extra)
print(f'{total} lines added over {len(langs)} languages')
if missing: print('missing translations:', len(missing), missing[:20]); sys.exit(1)
