# ax.py <describe-ui.json> [label] [minwidth]: print labelled elements, or the first match as "x y w h"
import json, sys
d = json.load(open(sys.argv[1]))
want = sys.argv[2] if len(sys.argv) > 2 else None
minw = float(sys.argv[3]) if len(sys.argv) > 3 else 0
out = []
def walk(n):
    if isinstance(n, list):
        for x in n: walk(x)
        return
    lab = n.get("AXLabel") or ""
    f = n.get("frame") or {}
    if lab and f.get("width", 0) > 0: out.append((n.get("type"), lab, f))
    for c in n.get("children", []): walk(c)
walk(d)
if want is None:
    for t, l, f in out: print(t, repr(l), {k: round(v) for k, v in f.items()})
else:
    for t, l, f in out:
        if l == want and f["width"] >= minw:
            print(round(f["x"]), round(f["y"]), round(f["width"]), round(f["height"])); break
