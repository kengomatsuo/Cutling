# strip.py <frames dir> <out.png> <crop WxH+X+Y in pt> <cols> <t0 ms> <ms,ms,...> [tile WxH]
# Picks the real frame nearest each time (frames are named t<ms>.png from ffmpeg passthrough),
# crops it, labels it with its time relative to t0, and tiles them into one strip.
import os, subprocess, sys

d, out, crop, cols, t0, times = sys.argv[1:7]
tile = sys.argv[7] if len(sys.argv) > 7 else "220x150"
t0 = int(t0)
fs = sorted(f for f in os.listdir(d) if f.startswith("t") and f.endswith(".png"))
ms = [(int(f[1:-4]), f) for f in fs]
args = ["magick", "montage", "-font", "/System/Library/Fonts/Supplemental/Arial.ttf", "-pointsize", "11"]
for w in times.split(","):
    w = int(w)
    m, f = min(ms, key=lambda p: abs(p[0] - w))
    args += ["-label", f"{m - t0:+d} ms", os.path.join(d, f) + f"[{crop}]"]
args += ["-geometry", f"{tile}+3+3", "-tile", f"{cols}x", "-background", "white", out]
subprocess.run(args, check=True)
print(out)
