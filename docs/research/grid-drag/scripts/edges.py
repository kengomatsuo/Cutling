# edges.py <frames dir> <axis row|col> <line pt> <from pt> <to pt> [min jump]
# For every frame t<ms>.png (440 px wide = 1 px per pt), prints the positions along one row or column
# where brightness jumps by more than <min jump> (sum of RGB), to track a card's edges frame by frame.
import os, subprocess, sys

d, axis, line, a, b = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
jump = int(sys.argv[6]) if len(sys.argv) > 6 else 90
for f in sorted(x for x in os.listdir(d) if x.startswith("t") and x.endswith(".png")):
    p = os.path.join(d, f)
    crop = f"{b - a}x1+{a}+{line}" if axis == "row" else f"1x{b - a}+{line}+{a}"
    raw = subprocess.run(["magick", p, "-crop", crop, "-depth", "8", "rgb:-"], capture_output=True).stdout
    px = [sum(raw[i:i + 3]) for i in range(0, len(raw), 3)]
    hits = [a + i for i in range(1, len(px)) if abs(px[i] - px[i - 1]) > jump]
    # merge hits closer than 3 pt
    merged = []
    for h in hits:
        if not merged or h - merged[-1] > 3: merged.append(h)
    print(f[1:-4], merged)
