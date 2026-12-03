#!/usr/bin/env python3
"""Measures Apple's and Cutling's keyboards from a trackpad-fade-shots.sh run (a device-queue job's out/ folder):
the bottom row's key edges, its top and bottom, the key fill at rest and while the space bar is a trackpad, and the
keyboard's background, in points. Usage: keyboard-geometry.py <job out folder> [scale]

The job's test log carries MARK lines with each hold's wall-clock start; shots in seq/ are named by their own time.
A rest shot is the last one before the first hold of each keyboard; a blank shot is the darkest one during a hold."""
import glob, os, re, subprocess, sys

out = sys.argv[1]
log = open(glob.glob(os.path.join(out, '*', 'test.log'))[0]).read()
marks = {m.group(2): float(m.group(1)) for m in re.finditer(r'MARK ([0-9.]+) (\w+ hold \d)', log)}
shots = sorted(glob.glob(os.path.join(out, 'seq', '*.png')), key=lambda p: float(os.path.basename(p).split('-')[0]))
when = lambda p: float(os.path.basename(p).split('-')[0])
size = subprocess.run(['magick', shots[0], '-format', '%w %h', 'info:'], capture_output=True, text=True).stdout.split()
W, H = int(size[0]), int(size[1])
scale = float(sys.argv[2]) if len(sys.argv) > 2 else 3.0

def pixels(path, geometry):
    txt = subprocess.run(['magick', path, '-crop', geometry, '+repage', '-depth', '8', 'txt:-'], capture_output=True, text=True).stdout
    return [tuple(int(float(v)) for v in l.split('(')[1].split(')')[0].split(',')[:3]) for l in txt.splitlines()[1:]]

def mean(path, x, y, w, h):
    out = subprocess.run(['magick', path, '-crop', f'{w}x{h}+{x}+{y}', '+repage', '-format', '%[fx:mean.r*255],%[fx:mean.g*255],%[fx:mean.b*255]', 'info:'],
                         capture_output=True, text=True).stdout
    return tuple(round(float(v)) for v in out.split(','))

def runs(px, is_key, minimum):
    found, start = [], None
    for i, p in enumerate(px + [None]):
        on = p is not None and is_key(p)
        if on and start is None: start = i
        if not on and start is not None:
            if i - start >= minimum: found.append((start, i))
            start = None
    return found

def measure(path):
    bg = mean(path, 2, H - int(120 * scale), 6, 6)  # the panel beside the bottom row's first key, under the globe
    def is_key(p): return sum(abs(a - b) for a, b in zip(p, bg)) > 18
    # The bottom row: the lowest band of rows where one line crosses three or more long keys.
    best = None
    for y in range(H - 1, int(H * 0.55), -2):
        r = runs(pixels(path, f'{W}x1+0+{y}'), is_key, int(30 * scale))
        if len(r) >= 3:
            best = (y, r); break
    if not best: return None
    y, r = best
    space = max(r, key=lambda ab: ab[1] - ab[0])
    cx = (space[0] + space[1]) // 2
    colpx = pixels(path, f'1x{H}+{cx}+0')
    col = runs(colpx, is_key, int(30 * scale))
    top, bottom = next(((a, b) for a, b in reversed(col) if a <= y <= b), (None, None))
    if top is None: return None
    # The key edges read across the row's middle, clear of the rounded corners.
    r = runs(pixels(path, f'{W}x1+0+{(top + bottom) // 2}'), is_key, int(30 * scale)) or r
    space = max(r, key=lambda ab: ab[1] - ab[0])
    fill = mean(path, (space[0] + space[1]) // 2 - 20, (top + bottom) // 2 - 4, 8, 8)
    # The keyboard's top edge: up the panel's side from the bottom row while the pixels stay the panel's colour or a key's.
    side = pixels(path, f'1x{H}+{int(1.5 * scale)}+0')
    y0 = top
    while y0 > 0 and (sum(abs(a - b) for a, b in zip(side[y0 - 1], bg)) < 30 or min(side[y0 - 1]) > 240 and bg[0] > 150):
        y0 -= 1
    return {'top': round(y0 / scale, 2), 'keys': [(round(a / scale, 2), round(b / scale, 2)) for a, b in r],
            'space': (round(space[0] / scale, 2), round(space[1] / scale, 2)),
            'row': (round(top / scale, 2), round(bottom / scale, 2)),
            'screen': round(H / scale, 2), 'bg': bg, 'fill': fill}

for who in ('apple', 'cutling'):
    first = marks.get(f'{who} hold 1')
    if first is None: continue
    rest = [p for p in shots if when(p) < first][-1]
    held = [p for p in shots if first + 0.9 < when(p) < first + 2.4]
    print(who, 'rest ', measure(rest), os.path.basename(rest))
    for p in held:
        m = measure(p)
        if m: print(who, 'blank', {k: m[k] for k in ('fill', 'bg', 'row', 'space')}, os.path.basename(p))
