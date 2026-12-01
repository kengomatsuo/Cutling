#!/usr/bin/env python3
"""Side-by-side pixel comparison of a reference screenshot and Cutling's, for the owner.

Usage: uv run --with pillow scripts/compare-shots.py <out.png> "<title>" <reference.png> "<ref label>" <cutling.png> "<cutling label>"

Each screenshot is shown whole at one height with its label above it; the third panel marks every pixel that differs
by more than 24 levels in any channel (red) over a faint copy of Cutling's screen, and the caption gives the share of
the screen that differs. Screenshots of different sizes are compared at the reference's size.
"""
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFont

out, title, ref_path, ref_label, cut_path, cut_label = sys.argv[1:7]
ref = Image.open(ref_path).convert("RGB")
cut = Image.open(cut_path).convert("RGB")
cut_at_ref = cut.resize(ref.size, Image.LANCZOS) if cut.size != ref.size else cut

diff = ImageChops.difference(ref, cut_at_ref).convert("L").point(lambda v: 255 if v > 24 else 0)
changed = diff.histogram()[255] / (ref.size[0] * ref.size[1])
faint = Image.blend(cut_at_ref, Image.new("RGB", ref.size, "white"), 0.75)
red = Image.new("RGB", ref.size, (230, 30, 40))
marked = Image.composite(red, faint, diff)

H = 1400
def fit(im):
    return im.resize((round(im.size[0] * H / im.size[1]), H), Image.LANCZOS)
panels = [(fit(ref), ref_label), (fit(cut), cut_label), (fit(marked), f"Differs: {changed:.1%} of the screen")]

try:
    font = ImageFont.truetype("/System/Library/Fonts/SFNS.ttf", 40)
    big = ImageFont.truetype("/System/Library/Fonts/SFNS.ttf", 52)
except OSError:
    font = big = ImageFont.load_default()
gap, top, cap = 40, 110, 70
W = sum(p.size[0] for p, _ in panels) + gap * (len(panels) + 1)
sheet = Image.new("RGB", (W, top + cap + H + gap), "white")
draw = ImageDraw.Draw(sheet)
draw.text((gap, 30), title, fill="black", font=big)
x = gap
for im, label in panels:
    draw.text((x, top), label, fill=(60, 60, 67), font=font)
    sheet.paste(im, (x, top + cap))
    draw.rectangle([x - 1, top + cap - 1, x + im.size[0], top + cap + H], outline=(200, 200, 205))
    x += im.size[0] + gap
sheet.save(out)
print(f"{out}: {changed:.2%} differs")
