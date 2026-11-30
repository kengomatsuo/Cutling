"""Measures an iOS welcome / What's New sheet in a simulator screenshot.

Usage: python sheet.py <png> <scale> [dark]
Prints JSON in points (pixels / scale): sheet top, side inset, corner radius fit, text lines
(top, left, height, ink colour), icon boxes, and the main button box and colour.
"""
import json, sys
import numpy as np
from PIL import Image

path, scale = sys.argv[1], float(sys.argv[2])
dark = len(sys.argv) > 3 and sys.argv[3] == "dark"
im = np.asarray(Image.open(path).convert("RGB")).astype(int)
H, W, _ = im.shape
luma = (0.299 * im[..., 0] + 0.587 * im[..., 1] + 0.114 * im[..., 2])
sat = im.max(axis=2) - im.min(axis=2)
pt = lambda v: round(v / scale, 2)

# Sheet background: the colour at the middle of the screen's lower half on the left margin.
from collections import Counter
_c = im[int(H * 0.3):int(H * 0.7):3, int(W * 0.3):int(W * 0.7):3].reshape(-1, 3)
sheet_bg = np.array(Counter(map(tuple, _c)).most_common(1)[0][0])
def is_sheet(px):
    return np.abs(px - sheet_bg).sum(axis=-1) < 12

# Sheet top: first row from y=60 px down where the middle column is sheet colour, then stays so.
col = is_sheet(im[:, W // 2])
top = next(y for y in range(40, H // 2) if col[y:y + 20].all())
# Side inset: at top + 300 px, first sheet-coloured x from the left; the bottom is where the sheet-coloured run in a
# column just inside the left edge ends.
row = is_sheet(im[top + 300])
inset = int(np.argmax(row))
right = W - 1 - int(np.argmax(row[::-1]))  # the sheet's right edge
# from the screen's bottom up the middle column, the first sheet-coloured pixel
_mid = is_sheet(im[:, W // 2])
bottom = next((y for y in range(H - 1, top, -1) if _mid[y]), H - 1)
sheet_w = right - inset + 1
# Corner profile: in each of the first rows, the left edge with sub-pixel blending.
behind = im[top + 300, 0] if inset > 0 else im[max(top - 6, 0), 2]
wx0 = max(0, inset - 30)
def edge_x(y):
    r = im[y, wx0:inset + 400].astype(float)
    # fraction of sheet colour per pixel along the channel with most contrast
    c = int(np.argmax(np.abs(sheet_bg - behind)))
    a, b = float(behind[c]), float(sheet_bg[c])
    if abs(b - a) < 4:
        return None
    f = np.clip((r[:, c] - a) / (b - a), 0, 1)
    return wx0 + len(f) - f.sum()  # x where the sheet starts, sub-pixel
prof = []
for d in range(0, 260):
    x = edge_x(top + d)
    if x is None: break
    prof.append(x - inset)
prof = np.array(prof)
straight = next((d for d, x in enumerate(prof) if x < 0.5), len(prof))
# circle fit: x(d) = R - sqrt(R^2 - (R - d)^2) for d < R
best = None
for R in np.arange(10, 260, 0.5):
    d = np.arange(0, min(int(R), len(prof)))
    model = R - np.sqrt(np.maximum(R * R - (R - d - 0.5) ** 2, 0))
    err = ((model - prof[: len(d)]) ** 2).mean()
    if best is None or err < best[1]: best = (R, err)

# Button: the widest strongly saturated band in the bottom 30 %.
satmask = sat > 60
rows_sat = satmask.sum(axis=1)
btn_rows = [y for y in range(top + 300, H) if satmask[y, inset:right].sum() > sheet_w * 0.4]
button = None
if btn_rows:
    y0, y1 = btn_rows[0], btn_rows[-1]
    mid = (y0 + y1) // 2
    xs = np.where(satmask[mid])[0]
    x0, x1 = xs.min(), xs.max()
    colour = im[mid, x0 + int(20 * scale)].tolist()
    # left edge at the band's quarter heights shows the end shape: capsule ends curve all the way.
    button = dict(top=pt(y0), height=pt(y1 - y0 + 1), left=pt(x0), left_inset=pt(x0 - inset), right_inset=pt(right - x1),
                  width=pt(x1 - x0 + 1), bottom_gap=pt(H - 1 - y1), sheet_bottom_gap=pt(bottom - y1), colour=colour, sheet_w=pt(sheet_w),
                  colour_hex="#%02X%02X%02X" % tuple(colour))
    # title in the button: white pixels inside the band
    h = y1 - y0
    ix0, ix1, iy0, iy1 = x0 + h, x1 - h, y0 + 4, y1 - 4
    inner = (luma[iy0:iy1, ix0:ix1] > 235) & (sat[iy0:iy1, ix0:ix1] < 40)
    ys, xs2 = np.where(inner)
    if len(ys):
        button["label"] = dict(cap_top=pt(ys.min() + iy0), height=pt(ys.max() - ys.min() + 1),
                               left=pt(xs2.min() + ix0), width=pt(xs2.max() - xs2.min() + 1),
                               top_gap=pt(ys.min() + iy0 - y0), bottom_gap=pt(y1 - (ys.max() + iy0)))
    btn_top_px = y0
else:
    btn_top_px = int(H * 0.85)

# Text lines and icons between the sheet top and the button.
ink = (np.abs(im - sheet_bg).sum(axis=-1) > 60)
txt = ink & (sat < 40)
ico = ink & (sat >= 40)
# icons: saturated pixels and their anti-aliased rims (dilated 6 px) are not text
dil = ico.copy()
for dy in range(-6, 7, 2):
    for dx in range(-6, 7, 2):
        dil |= np.roll(np.roll(ico, dy, 0), dx, 1)
txt = txt & ~dil
lines = []
y = top + int(24 * scale)
region_x0 = inset + int(20 * scale)
while y < btn_top_px - 4:
    if txt[y, region_x0:right - 4].any():
        y0 = y
        while y < btn_top_px - 4 and txt[y, region_x0:right - 4].any(): y += 1
        band = txt[y0:y, region_x0:right - 4]
        xs = np.where(band.any(axis=0))[0] + region_x0
        sub = im[y0:y][band.any(axis=1)]
        lum = luma[y0:y, region_x0:right - 4][band]
        ink_l = np.percentile(lum, 5) if not dark else np.percentile(lum, 95)
        # the darkest (light mode) pixel colour, as the text's colour
        flat = im[y0:y, region_x0:right - 4][band]
        k = np.argmin(lum) if not dark else np.argmax(lum)
        # first glyph: columns from the line's left until the first empty column
        cols = band.any(axis=0)
        gx0 = int(np.argmax(cols)); gx1 = gx0
        while gx1 < len(cols) and cols[gx1]: gx1 += 1
        gys = np.where(band[:, gx0:gx1].any(axis=1))[0]
        glyph = dict(height=pt(gys.max() - gys.min() + 1), width=pt(gx1 - gx0), top=pt(y0 + gys.min()),
                     ink_density=round(float(band[gys.min():gys.max() + 1, gx0:gx1].mean()), 4))
        lines.append(dict(top=pt(y0), bottom=pt(y), height=pt(y - y0), left=pt(xs.min()), right=pt(xs.max() + 1), first_glyph=glyph,
                          ink=flat[k].tolist(), density=round(float(band.mean()), 4)))
    y += 1
icons = []
lab = ico[top + 30:btn_top_px - 4, : inset + sheet_w // 3].copy()
lab[:, :inset + int(20 * scale)] = False
ys = np.where(lab.any(axis=1))[0]
if len(ys):
    groups = np.split(ys, np.where(np.diff(ys) > 6)[0] + 1)
    for g in groups:
        b = lab[g[0]:g[-1] + 1]
        xs = np.where(b.any(axis=0))[0]
        icons.append(dict(top=pt(g[0] + top + 30), height=pt(g[-1] - g[0] + 1), left=pt(xs.min()), width=pt(xs.max() - xs.min() + 1)))

print(json.dumps(dict(file=path, px=[W, H], scale=scale, sheet_bg=sheet_bg.tolist(), behind=behind.tolist(),
    sheet_top=pt(top), sheet_bottom=pt(bottom + 1), sheet_height=pt(bottom + 1 - top), side_inset=pt(inset), sheet_right_inset=pt(W - 1 - right), sheet_width=pt(sheet_w), corner_fit_radius=pt(best[0]), corner_fit_rms_px=round(best[1] ** 0.5, 2),
    corner_extent=pt(straight), button=button, icons=icons, lines=lines), indent=1))
