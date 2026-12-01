#!/usr/bin/env python3
"""Turns a walk of Shortcuts' Choose Icon into SF Symbol names, by shape.

uv run --with pillow --with numpy scripts/match-shortcuts-symbols.py <walk test.log> <shots dir> <sym64.bin> <sym64.txt> <out.tsv>

The walk (ChooseIconWalkUITests) prints each page's section titles and 50 pt symbol buttons with their frames and
screenshots each page; Shortcuts names its symbols only by spoken names, so each button is cut from its screenshot and
matched against every SF Symbol drawn at 64 px (RunCodeSnippet), both trimmed to their ink and fitted the same way.
Writes section, spoken name, best symbol, score, runner-up per line, in Shortcuts' order.
"""
import re, sys, os, glob
import numpy as np
from PIL import Image

log, shots, binf, txtf, out = sys.argv[1:6]
S = 3
N = 64

def norm(gray):  # gray uint8 array, ink dark -> 64x64 float ink in [0,1], trimmed and fitted into 56
    ink = 255 - gray.astype(np.int16)
    ys, xs = np.where(ink > 60)
    if len(xs) == 0: return None
    ink = ink[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = ink.shape; k = 56 / max(h, w)
    im = Image.fromarray(ink.clip(0, 255).astype(np.uint8)).resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
    canvas = np.zeros((N, N), np.float32)
    x0 = (N - im.width) // 2; y0 = (N - im.height) // 2
    canvas[y0:y0 + im.height, x0:x0 + im.width] = np.asarray(im, np.float32) / 255
    return canvas

names = open(txtf).read().split('\n')
raw = np.fromfile(binf, np.uint8).reshape(-1, N, N)
cands, cnames = [], []
for n, g in zip(names, raw):
    v = norm(g)
    if v is not None: cands.append(v.ravel()); cnames.append(n)
C = np.array(cands); C = C / (np.linalg.norm(C, axis=1, keepdims=True) + 1e-6)

files = sorted(glob.glob(os.path.join(shots, 'shortcuts_page_*.png')), key=lambda p: int(re.search(r'_(\d+)\.png$', p).group(1)))
pages = {}
for line in open(log, errors='replace'):
    m = re.match(r'ICONWALK shortcuts page (\d+) ([BTO]) id=(.*?) label=(.*?) frame=(-?\d+),(-?\d+),(\d+),(\d+)', line)
    if m: pages.setdefault(int(m.group(1)), []).append((m.group(2), m.group(4), *map(int, m.group(5, 6, 7, 8))))

rows, seen, section, order = [], set(), '', []
for k in sorted(pages):
    if k >= len(files): break
    img = np.asarray(Image.open(files[k]).convert('L'))
    items = sorted(pages[k], key=lambda e: (e[3], e[2]))
    heads = [e for e in items if e[0] in 'TO' and e[4] > 300 and e[5] < 50 and 'scroll bar' not in e[1]]
    for h in heads:
        if h[1] not in order: order.append(h[1])
    # Symbols above the page's first title belong to the section before that title (the previous page showed them).
    if heads and order.index(heads[0][1]) > 0: section = order[order.index(heads[0][1]) - 1]
    for kind, label, x, y, w, h in items:
        if kind in 'TO' and w > 300 and h < 50 and 'scroll bar' not in label: section = label; continue
        if kind != 'B' or w != 50 or h != 50: continue
        if y < 130: continue  # under the top bar's blur: seen whole on the page before
        key = (section, label)
        if key in seen: continue
        seen.add(key)
        crop = img[y * S + 12:(y + h) * S - 12, x * S + 12:(x + w) * S - 12]
        v = norm(crop)
        if v is None: continue
        v = v.ravel(); v = v / (np.linalg.norm(v) + 1e-6)
        sc = C @ v; top = list(np.argsort(-sc)[:12])
        # Shapes within 0.03 of the best are a tie the spoken name breaks: the most of its words among the name's parts.
        words = [w_ for w_ in re.split(r'[^a-z0-9]+', label.lower()) if w_]
        def told(i): return sum(w_ in cnames[i].split('.') for w_ in words)
        best = sc[top[0]]
        near = [i for i in top if sc[i] >= best - 0.03]
        pick = max(near, key=lambda i: (told(i), sc[i]))
        other = next(i for i in top if i != pick)
        how = 'shape'
        if sc[pick] < 0.88:
            named = [n for n in cnames if words and all(w_ in n.split('.') or w_.replace('-', '') in n.split('.') for w_ in words)]
            if named:
                named.sort(key=lambda n: (not n.endswith('.fill'), len(n)))
                pick = cnames.index(named[0]); how = 'name'
            elif sc[pick] < 0.8:
                how = 'none'
        rows.append((section, label, cnames[pick], float(sc[pick]), cnames[other], float(sc[other]), how))

with open(out, 'w') as f:
    for r in rows: f.write('%s\t%s\t%s\t%.3f\t%s\t%.3f\t%s\n' % r)
from collections import Counter
print(len(rows), 'symbols;', dict(Counter(r[6] for r in rows)), len({r[0] for r in rows}), 'sections')
