# tiles.py <describe-ui.json> <label prefix> [min width]: print "cx cy w h" of every element whose label starts
# with the prefix, top to bottom then left to right (centres in pt).
import json, sys
d = json.load(open(sys.argv[1]))
pre = sys.argv[2]
minw = float(sys.argv[3]) if len(sys.argv) > 3 else 60
seen, out = set(), []
def walk(n):
    if isinstance(n, list):
        for x in n: walk(x)
        return
    lab = n.get("AXLabel") or ""
    f = n.get("frame") or {}
    if lab.startswith(pre) and f.get("width", 0) >= minw:
        key = (round(f["x"]), round(f["y"]))
        if key not in seen:
            seen.add(key); out.append((round(f["y"]), round(f["x"]), round(f["width"]), round(f["height"])))
    for c in n.get("children", []): walk(c)
walk(d)
for y, x, w, h in sorted(out):
    print(x + w // 2, y + h // 2, w, h)
