#!/usr/bin/env python3
"""Appends the smart fill-in strings (docs/plans/smart-fill-ins, SF10) to every language folder that has a translation in the data
modules given on the command line (each defines T: language -> the 57 strings in /tmp/sf10keys.json order). A regional folder takes its
base language's text; only keys the folder lacks are added. Usage: scripts/apply-sf10.py sf10_a.py sf10_b.py ..."""
import json, os, re, sys, importlib.util
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
keys = json.load(open(os.path.join(root, 'docs/plans/smart-fill-ins/sf10/keys.json')))
T = {}
for path in sys.argv[1:]:
    spec = importlib.util.spec_from_file_location('m', path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    T.update(m.T)
for k, v in T.items(): assert len(v) == len(keys), (k, len(v), len(keys))
base = {'ar-SA': 'ar', 'bn-BD': 'bn', 'de-DE': 'de', 'es-ES': 'es', 'es-MX': 'es', 'fr-CA': 'fr', 'fr-FR': 'fr', 'gu-IN': 'gu', 'kn-IN': 'kn', 'ml-IN': 'ml',
        'mr-IN': 'mr', 'nl-NL': 'nl', 'or-IN': 'or', 'pa-IN': 'pa', 'pt-BR': 'pt', 'pt-PT': 'pt', 'sl-SI': 'sl', 'ta-IN': 'ta', 'te-IN': 'te', 'ur-PK': 'ur'}
def have(p):
    return {m.group(1) for l in open(p, encoding='utf8') for m in [re.match(r'^"((?:[^"\\]|\\.)*)"\s*=', l)] if m}
def esc(s): return s.replace('\\', '\\\\').replace('"', '\\"')
done = []
for folder in sorted(os.listdir(os.path.join(root, 'Cutling'))):
    if not folder.endswith('.lproj'): continue
    code = folder[:-6]
    lang = base.get(code, code)
    if lang.startswith('en'): continue
    if lang not in T: continue
    p = os.path.join(root, 'Cutling', folder, 'Localizable.strings')
    present = have(p)
    lines = ['"%s" = "%s";' % (esc(k), esc(v)) for k, v in zip(keys, T[lang]) if k not in present]
    if lines:
        with open(p, 'a', encoding='utf8') as f: f.write('\n/* MARK: - Smart fill-ins */\n' + '\n'.join(lines) + '\n')
    # the keyboard's two keys
    kp = os.path.join(root, 'CutlingKeyboard', folder, 'Localizable.strings')
    if os.path.exists(kp):
        kh = have(kp)
        extra = ['"%s" = "%s";' % (esc(k), esc(v)) for k, v in zip(keys, T[lang]) if k in ('Look in Copied Text', 'Nothing Found in Copied Text') and k not in kh]
        if extra:
            with open(kp, 'a', encoding='utf8') as f: f.write('\n' + '\n'.join(extra) + '\n')
    done.append(code)
print(len(done), 'folders:', ' '.join(done))
