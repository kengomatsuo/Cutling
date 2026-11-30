"""Measures the keyboard panel and its keys in a simulator screenshot.

Usage: python keyboard.py <png> <scale>
The panel colour is the commonest colour in the bottom 1.5 % of the screen (under the last key row). Keys are the blobs inside
the panel that differ from it; each key's box is the box of its fill colour (so a shadow under it is
reported separately). Prints JSON in points.
"""
import json, sys
from collections import Counter
import numpy as np
from PIL import Image
from scipy import ndimage

path, scale = sys.argv[1], float(sys.argv[2])
im = np.asarray(Image.open(path).convert("RGB")).astype(int)
H, W, _ = im.shape
pt = lambda v: round(float(v) / scale, 2)
hexc = lambda c: "#%02X%02X%02X" % tuple(int(x) for x in c)

bottom = im[int(H * 0.985):, :, :].reshape(-1, 3)
P = np.array(Counter(map(tuple, bottom[:: 7])).most_common(1)[0][0])
near = lambda a, c, tol: np.abs(a - c).sum(axis=-1) <= tol
pan = near(im, P, 6)

# the panel: the largest connected area of the panel colour (it surrounds every key)
plab, pn = ndimage.label(pan)
sizes = ndimage.sum(pan, plab, range(1, pn + 1))
big = int(np.argmax(sizes)) + 1
pan = plab == big
sl = ndimage.find_objects(plab)[big - 1]
ptop, pbot, pleft, pright = sl[0].start, sl[0].stop - 1, sl[1].start, sl[1].stop - 1
def edge_profile(y_range, from_left=True):
    out = []
    for y in y_range:
        r = np.where(pan[y])[0]
        out.append((r.min() - pleft) if len(r) else None)
    return out
def fit_radius(prof):
    prof = np.array([p for p in prof if p is not None], float)
    best = None
    for R in np.arange(4, 200, 0.5):
        d = np.arange(0, min(int(R), len(prof)))
        if len(d) < 3: continue
        model = R - np.sqrt(np.maximum(R * R - (R - d - 0.5) ** 2, 0))
        err = ((model - prof[: len(d)]) ** 2).mean()
        if best is None or err < best[1]: best = (R, err)
    return best
top_prof = edge_profile(range(ptop, ptop + 200))
bot_prof = edge_profile(range(pbot, pbot - 200, -1))

# keys
inside = np.zeros_like(pan); inside[ptop:pbot + 1, pleft:pright + 1] = True
blob = inside & ~near(im, P, 10)
lab, n = ndimage.label(blob)
keys, glyphs = [], []
for i, sl in enumerate(ndimage.find_objects(lab), 1):
    h = sl[0].stop - sl[0].start; w = sl[1].stop - sl[1].start
    if sl[0].start <= ptop or sl[0].stop > pbot or sl[1].start <= pleft or sl[1].stop > pright:
        continue  # outside the panel's rounded corners
    region = im[sl][lab[sl] == i]
    fill = np.array(Counter(map(tuple, region[:: 3])).most_common(1)[0][0])
    if h < 20 * scale or w < 18 * scale:
        if h > 6 * scale: glyphs.append(dict(top=pt(sl[0].start), left=pt(sl[1].start), height=pt(h), width=pt(w), cx=pt((sl[1].start + sl[1].stop) / 2), cy=pt((sl[0].start + sl[0].stop) / 2)))
        continue
    m = (lab[sl] == i) & near(im[sl], fill, 10)
    ys, xs = np.where(m)
    y0, y1, x0, x1 = ys.min() + sl[0].start, ys.max() + sl[0].start, xs.min() + sl[1].start, xs.max() + sl[1].start
    # corner: left edge of the fill in its top rows
    prof = []
    for y in range(y0, y0 + int(20 * scale)):
        r = np.where(near(im[y, x0:x1 + 1], fill, 10))[0]
        prof.append(r.min() if len(r) else None)
    R = fit_radius(prof)
    cx = (x0 + x1) // 2 + int(0.3 * (x1 - x0))  # off-centre, away from the glyph
    below = [im[min(y1 + k, H - 1), cx].tolist() for k in range(1, 5)]
    keys.append(dict(top=pt(y0), left=pt(x0), height=pt(y1 - y0 + 1), width=pt(x1 - x0 + 1),
                     fill=hexc(fill), corner_fit=pt(R[0]) if R else None, below_px=[hexc(c) for c in below]))
keys.sort(key=lambda k: (round(k["top"] / 8), k["left"]))
# rows of keys
krows = []
for k in keys:
    if krows and abs(krows[-1][0]["top"] - k["top"]) < 6: krows[-1].append(k)
    else: krows.append([k])
row_info = []
for r in krows:
    gaps = [round(b["left"] - (a["left"] + a["width"]), 2) for a, b in zip(r, r[1:])]
    row_info.append(dict(top=r[0]["top"], height=r[0]["height"], n=len(r), widths=[k["width"] for k in r], gaps=gaps,
                         left_margin=round(r[0]["left"] - pt(pleft), 2), right_margin=round(pt(pright + 1) - (r[-1]["left"] + r[-1]["width"]), 2)))
vgaps = [round(b["top"] - (a["top"] + a["height"]), 2) for a, b in zip(row_info, row_info[1:])]
last = krows[-1] if krows else []
lowest_key_bottom = max((k["top"] + k["height"]) for k in keys) if keys else None
print(json.dumps(dict(file=path, px=[W, H], scale=scale, panel=dict(colour=hexc(P), top=pt(ptop), bottom=pt(pbot + 1), height=pt(pbot + 1 - ptop),
    left=pt(pleft), right_inset=pt(W - 1 - pright), screen_bottom_gap=pt(H - 1 - pbot),
    top_corner_fit=pt(fit_radius(top_prof)[0]), bottom_corner_fit=pt(fit_radius(bot_prof)[0])),
    first_row_top_gap=round(row_info[0]["top"] - pt(ptop), 2) if row_info else None,
    last_key_to_panel_bottom=round(pt(pbot + 1) - lowest_key_bottom, 2) if keys else None,
    rows=row_info, row_gaps=vgaps, keys=keys, glyphs_outside_keys=glyphs), indent=1))
