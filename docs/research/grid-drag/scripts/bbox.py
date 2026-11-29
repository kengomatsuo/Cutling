# bbox.py <frames dir> <crop WxH+X+Y> <luma threshold 0-100> [dark|light] [from ms] [to ms]
# Per frame, the bounding box (in pt, screen coordinates) of pixels darker (or lighter) than the threshold
# inside the crop: tracks a card's size and position frame by frame.
import os, subprocess, sys

d, crop, thr = sys.argv[1], sys.argv[2], sys.argv[3]
mode = sys.argv[4] if len(sys.argv) > 4 else "dark"
lo = int(sys.argv[5]) if len(sys.argv) > 5 else 0
hi = int(sys.argv[6]) if len(sys.argv) > 6 else 10**9
ox, oy = [int(v) for v in crop.split("+")[1:3]]
for f in sorted(x for x in os.listdir(d) if x.startswith("t") and x.endswith(".png")):
    t = int(f[1:-4])
    if not lo <= t <= hi: continue
    args = ["magick", os.path.join(d, f), "-crop", crop, "+repage", "-colorspace", "gray", "-threshold", f"{thr}%"]
    if mode == "dark": args += ["-negate"]
    args += ["-bordercolor", "black", "-border", "1", "-format", "%@", "info:"]
    g = subprocess.run(args, capture_output=True, text=True).stdout.strip()
    try:
        wh, x, y = g.split("+")[0], int(g.split("+")[1]) - 1, int(g.split("+")[2]) - 1
        w, h = [int(v) for v in wh.split("x")]
        print(t, f"x={ox + x} y={oy + y} w={w} h={h}")
    except Exception:
        print(t, "none", g)
