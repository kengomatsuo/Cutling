# activity.py <frames dir> <crop WxH+X+Y> : for each real frame, the mean absolute change from the previous frame
# inside the crop (0-255 scale). Runs of non-zero change mark when something moves, so phases can be timed.
import os, subprocess, sys

d, crop = sys.argv[1], sys.argv[2]
fs = sorted(f for f in os.listdir(d) if f.startswith("t") and f.endswith(".png"))
prev = None
for f in fs:
    p = os.path.join(d, f) + f"[{crop}]"
    if prev:
        r = subprocess.run(["magick", prev, p, "-compose", "difference", "-composite", "-colorspace", "gray",
                            "-format", "%[fx:mean*255]", "info:"], capture_output=True, text=True).stdout.strip()
        print(int(f[1:-4]), r)
    prev = p
