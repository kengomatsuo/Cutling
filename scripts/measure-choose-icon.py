#!/usr/bin/env python3
"""Measures every part of a Choose Icon sheet in two screenshots and prints them side by side in points.

uv run --with pillow --with numpy --with scipy scripts/measure-choose-icon.py <reference.png> <cutling.png>

Parts: the sheet's top, the close button, the icon (box, corner, glow reach), the colour card and its wells (count,
size, row and column pitch, first centre), the symbol card, the search field (box, fill), its magnifier and
placeholder, the first section title (box, colour) and the first symbol row (count, glyph size, pitch, colour).
Both images are read at 440 pt wide (iPhone 18 Pro Max).
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

def load(p):
    im = Image.open(p).convert('RGB')
    k = im.width / 440
    return np.asarray(im).astype(int), k

def blobs(mask, min_px=30):
    lab, n = ndimage.label(mask)
    out = []
    for sl in ndimage.find_objects(lab):
        if sl is None: continue
        h = sl[0].stop - sl[0].start; w = sl[1].stop - sl[1].start
        if h * w >= min_px: out.append((sl[1].start, sl[0].start, w, h))
    return out

def measure(p):
    a, k = load(p); H, W = a.shape[:2]; r = {}
    gray = a.mean(2); sat = a.max(2) - a.min(2)
    pt = lambda v: round(v / k, 1)
    col = lambda x: a[:, int(x * k)]
    # Sheet top: first light row under the dimmed screen, on the centre column.
    c = gray[:, W // 2]
    top = next(y for y in range(int(20 * k), H) if c[y] > 236 and c[y - 3] < 236 or y > 120 * k)
    r['sheet top'] = pt(top)
    # Close button: darker-than-sheet ink in the sheet's top-left 100 pt.
    region = gray[top:top + int(90 * k), :int(110 * k)]
    bg = np.median(region)
    ys, xs = np.where(region < bg - 8)
    r['close button'] = f'{pt(xs.min())},{pt(ys.min() + top)} {pt(xs.max() - xs.min())}x{pt(ys.max() - ys.min())}'
    # Colour card: first pure-white run at x=30 pt below the icon area.
    cx = col(30)
    white = [(cx[y] >= 252).all() for y in range(H)]
    card1 = next(y for y in range(top + int(100 * k), H) if white[y])
    card1_end = next(y for y in range(card1, H) if not white[y])
    card2 = next(y for y in range(card1_end, H) if white[y])
    r['colour card'] = f'y {pt(card1)}-{pt(card1_end)} ({pt(card1_end - card1)} tall)'
    r['gap between cards'] = pt(card2 - card1_end)
    r['symbol card top'] = pt(card2)
    # Icon: saturated pixels between the sheet top and the colour card, central half.
    sheet_bg = a[top + int(110 * k), int(8 * k)]
    differ = np.abs(a - sheet_bg).max(2)
    ys, xs = np.where(differ[top + int(40 * k):card1 - int(8 * k), int(W * .25):int(W * .75)] > 40)
    ys = ys + int(40 * k)
    iy0, iy1 = ys.min() + top, ys.max() + top; ix0, ix1 = xs.min() + int(W * .25), xs.max() + int(W * .25)
    r['icon'] = f'{pt(ix0)},{pt(iy0)} {pt(ix1 - ix0)}x{pt(iy1 - iy0)}'
    r['icon to colour card'] = pt(card1 - iy1)
    # Corner: how far in from the icon's top-left corner its fill starts, along the diagonal.
    d = next(i for i in range(0, int(40 * k)) if differ[iy0 + i, ix0 + i] > 40)
    r['icon corner inset (diagonal)'] = pt(d)
    # Glow reach: on the icon's middle row, how far right of the icon the sheet is tinted (more than 3 levels).
    row = a[(iy0 + iy1) // 2]; base = row[-int(20 * k)]
    reach = next((i for i in range(ix1 + 2, W) if abs(row[i] - base).max() <= 3), W) - ix1
    r['glow reach right'] = pt(reach)
    # Wells: saturated blobs inside the colour card.
    wells = [b for b in blobs(sat[card1:card1_end] > 70, int(500 * k * k)) if b[2] > 30 * k]
    wells.sort(key=lambda b: (round(b[1] / (10 * k)), b[0]))
    if wells:
        d = np.median([b[2] for b in wells]); xs = sorted({round(b[0] / k) for b in wells}); ys = sorted({round((b[1] + card1) / k) for b in wells})
        r['wells'] = f'{len(wells)}, {pt(d)} across'
        r['well first centre'] = f'{pt(wells[0][0] + wells[0][2] / 2)},{pt(card1 + wells[0][1] + wells[0][3] / 2)}'
        r['well column pitch'] = round(np.median(np.diff(xs)), 1) if len(xs) > 1 else '-'
        r['well row pitch'] = round(np.median(np.diff(ys)), 1) if len(ys) > 1 else '-'
        r['wells inset top'] = pt(wells[0][1])
    # Search field: the grey run on x=220 pt inside the symbol card, and its sides on its middle row.
    c2 = gray[:, int(220 * k)]
    f0 = next(y for y in range(card2, H) if c2[y] < 246)
    f1 = next(y for y in range(f0, H) if c2[y] >= 250)
    mid = (f0 + f1) // 2; rowg = gray[mid]
    fx0 = next(x for x in range(int(18 * k), W) if rowg[x] < 246)
    fx1 = W - 1 - next(x for x in range(int(18 * k), W) if rowg[W - 1 - x] < 246)
    r['search field'] = f'{pt(fx0)},{pt(f0)} {pt(fx1 - fx0)}x{pt(f1 - f0)}'
    r['field inset top / side'] = f'{pt(f0 - card2)} / {pt(fx0 - 16 * k)}'
    r['field fill'] = tuple(a[mid, int(300 * k)])
    ink = gray[f0:f1, fx0:fx0 + int(40 * k)] < 120
    ys, xs = np.where(ink)
    if len(xs): r['magnifier'] = f'{pt(xs.min() + fx0)},{pt(ys.min() + f0)} {pt(xs.max() - xs.min())}x{pt(ys.max() - ys.min())} darkest {int(gray[f0:f1, fx0:fx0 + int(40 * k)].min())}'
    txt = gray[f0:f1, fx0 + int(40 * k):fx0 + int(220 * k)] < 200
    ys, xs = np.where(txt)
    if len(xs): r['placeholder'] = f'{pt(xs.min() + fx0 + 40 * k)},{pt(ys.min() + f0)} {pt(xs.max() - xs.min())}x{pt(ys.max() - ys.min())} grey {int(gray[f0:f1, fx0 + int(40 * k):fx0 + int(220 * k)].min())}'
    # First section title: dark ink under the field.
    seg = gray[f1:f1 + int(60 * k), int(20 * k):int(250 * k)] < 100
    ys, xs = np.where(seg)
    t0 = ys.min() + f1; t1 = ys.max() + f1
    r['title'] = f'{pt(xs.min() + 20 * k)},{pt(t0)} {pt(xs.max() - xs.min())}x{pt(t1 - t0)}'
    r['field to title'] = pt(t0 - f1)
    # First symbol row: grey glyph blobs under the title.
    band = gray[t1 + int(8 * k):t1 + int(70 * k), int(18 * k):int(424 * k)] < 200
    gl = sorted(blobs(band, int(20 * k * k)), key=lambda b: b[0])
    merged = []
    for b in gl:
        if merged and b[0] < merged[-1][0] + merged[-1][2] + 6 * k:
            m = merged[-1]; x0 = m[0]; y0 = min(m[1], b[1]); x1 = max(m[0] + m[2], b[0] + b[2]); y1 = max(m[1] + m[3], b[1] + b[3])
            merged[-1] = (x0, y0, x1 - x0, y1 - y0)
        else: merged.append(b)
    if merged:
        cxs = [(b[0] + b[2] / 2) / k + 18 for b in merged]
        r['first row glyphs'] = f'{len(merged)}, median {pt(np.median([b[2] for b in merged]))}x{pt(np.median([b[3] for b in merged]))}'
        r['glyph centres'] = ' '.join(str(round(c)) for c in cxs)
        r['title to first glyph'] = pt(min(b[1] for b in merged) + int(8 * k))
        g = gray[t1 + int(8 * k):t1 + int(70 * k), int(18 * k):int(424 * k)]
        r['glyph colour (darkest)'] = int(g.min())
    r['sheet colour'] = tuple(a[top + int(110 * k), int(8 * k)])
    r['card colour'] = tuple(a[card1 + int(4 * k), W // 2])
    return r

ref, cut = measure(sys.argv[1]), measure(sys.argv[2])
w = max(len(k) for k in ref) + 2
print(f"{'part':<{w}}{'Shortcuts':<34}{'Cutling':<34}")
for key in ref:
    a, b = ref[key], cut.get(key, '-')
    mark = '' if a == b else '  ≠'
    print(f'{key:<{w}}{str(a):<34}{str(b):<34}{mark}')
