#!/usr/bin/env python3
"""Element-level measurements of the built Mac windows against docs/plans/mac-windows/mocks/spec.json.

  scripts/mac-measure.py <captures dir> <spec.json>        (needs /tmp/mac-px: swiftc -O scripts/mac-px.swift -o /tmp/mac-px)

Positions and sizes come from the Accessibility dump of each state (<id>.ax.txt, screen points) and from pixel runs along a line of
its capture (<id>-light.png, 2 px per point). A row is a defect when it differs by more than 1 pt (2 % for lengths over 50 pt).
"""
import json, re, subprocess, sys
d, spec_path = sys.argv[1], sys.argv[2]
T = json.load(open(spec_path))["tokens"]
rows = []

def ax(sid):
    items, win = [], None
    for line in open(f"{d}/{sid}.ax.txt", encoding="utf-8"):
        if line.startswith("--- AXMenuBar"): break
        m = re.match(r"^(\s*)(\w+) \| (.*?) \| (.*?) \| (.*?) \| (.*?) \| ([\-\d\. ]+)$", line.rstrip("\n"))
        if not m or m.group(7).strip() == "-": continue
        x, y, w, h = map(float, m.group(7).split())
        it = dict(depth=len(m.group(1)), role=m.group(2), title=m.group(3), desc=m.group(4), value=m.group(5), id=m.group(6), x=x, y=y, w=w, h=h)
        if win is None and it["role"] == "AXWindow": win = it
        items.append(it)
    for it in items: it["rx"], it["ry"] = it["x"] - win["x"], it["y"] - win["y"]
    return items, win

def find(items, **kw):
    for it in items:
        if all((v in it[k]) if k in ("value",) else (it[k] == v) for k, v in kw.items()): return it
    raise KeyError(kw)

def px(sid, axis, at, minlen=4):
    out = subprocess.run(["/tmp/mac-px", axis, f"{d}/{sid}-light.png", str(at), str(minlen)], capture_output=True, text=True).stdout
    return [(float(a), float(b), c) for a, b, c in (re.match(r"([\d.]+)-([\d.]+) (#\w+)", l).groups() for l in out.splitlines())]

def extent(runs, at):
    """The contiguous non-white span of a pixel-run list around <at>."""
    white = lambda c: all(int(c[i:i + 2], 16) >= 0xf9 for i in (1, 3, 5))
    k = next(i for i, r in enumerate(runs) if r[0] <= at < r[1])
    lo = hi = k
    while lo > 0 and not white(runs[lo - 1][2]): lo -= 1
    while hi < len(runs) - 1 and not white(runs[hi + 1][2]): hi += 1
    return runs[lo][0], runs[hi][1]

def row(win, el, spec, built):
    tol = max(1.0, abs(spec) * 0.02) if spec > 50 else 1.0
    rows.append((win, el, spec, round(built, 1), "ok" if abs(spec - built) <= tol else "DEFECT"))

# ---- Recently Deleted
items, w = ax("R-01-list")
row("Recently Deleted", "window width", T["del"]["w"], w["w"]); row("Recently Deleted", "window height", T["del"]["h"], w["h"])
more = find(items, title="More"); row("Recently Deleted", "More button", 36, more["w"])
row("Recently Deleted", "More button centre, from the top", T["del"]["barH"] / 2, more["ry"] + more["h"] / 2)
cap = next(i for i in items if i["value"].startswith("Cutlings stay")); row("Recently Deleted", "caption left inset", T["del"]["captionPadX"], cap["rx"])
tile = next(i for i in items if i["role"] == "AXImage" and i["w"] == 30 and i["h"] == 30); row("Recently Deleted", "row tile", 30, tile["w"])
row("Recently Deleted", "row tile left (list inset 8 + row inset 8)", 16, tile["rx"])
names = [i for i in items if i["role"] == "AXStaticText" and i["value"] in ("Home Address", "Guest Wi-Fi QR", "Old Signature", "Promo Code", "Untitled")]
row("Recently Deleted", "name left (tile 30 + gap 10)", 56, names[1]["rx"])
row("Recently Deleted", "row pitch", 48, names[2]["y"] - names[1]["y"])
days = next(i for i in items if i["value"] == "21 days left"); row("Recently Deleted", "days right inset (list 8 + row 8)", 16, w["w"] - (days["rx"] + days["w"]))

# ---- Settings (General)
for sid, label in (("S-02-general-unlocked", "Settings General"),):
    items, w = ax(sid)
    row(label, "window width", T["pane"]["w"], w["w"])
    t = find(items, value="Show Cutling"); dsc = find(items, value="Opens Cutling")
    row(label, "row text left (pane 20 + card 14)", T["pane"]["padX"] + T["card"]["padX"], t["rx"])
    row(label, "name line to sentence line (17 + 2)", T["card"]["titleLine"] + T["card"]["descGap"], dsc["y"] - t["y"])
    rec = find(items, desc="Show Cutling", role="AXButton"); row(label, "shortcut field height", T["rec"]["h"], rec["h"]); row(label, "shortcut field min width", T["rec"]["w"], rec["w"])
    a = find(items, value="Launch Cutling at login"); b = find(items, value="Show menu bar icon")
    row(label, "two-line row pitch (9 + 17 + 2 + 15 + 9)", 2 * T["card"]["padY"] + T["card"]["titleLine"] + T["card"]["descGap"] + T["card"]["descLine"], b["y"] - a["y"])
    runs = px(sid, "v", 33, 0.5)
    cards = [r for r in runs if not all(int(r[2][i:i + 2], 16) >= 0xf9 for i in (1, 3, 5)) and r[1] - r[0] > 20]
    gaps = [round(cards[i + 1][0] - cards[i][1], 1) for i in range(len(cards) - 1)]
    for g in gaps[:3]: row(label, "gap between cards", T["pane"]["gap"], g)
    hr = px(sid, "h", items[0]["ry"] + 40 if False else t["ry"] + 8, 0.5)
    nonwhite = lambda c: not all(int(c[i:i + 2], 16) >= 0xf9 for i in (1, 3, 5))
    lo = next(r[0] for r in hr if nonwhite(r[2]) and r[0] < 60); hi = max(r[1] for r in hr if nonwhite(r[2]) and r[1] > 440)
    row(label, "card left edge", T["pane"]["padX"], lo); row(label, "card width", T["pane"]["w"] - 2 * T["pane"]["padX"], hi - lo)

# ---- Settings (Storage)
items, w = ax("S-30-storage")
row("Settings Storage", "window width", T["pane"]["w"], w["w"])
runs = px("S-30-storage", "v", 40, 6)
bar = [r for r in runs if r[2] in ("#00c49b", "#49c9a3", "#17bb8a", "#16bb8a")]
if bar: row("Settings Storage", "bar height", T["sbar"]["h"], bar[0][1] - bar[0][0])

# ---- Editor
items, w = ax("E-01-edit-text")
E = T["ed"]
row("Editor", "window width", E["w"], w["w"]); row("Editor", "window height", E["h"], w["h"])
tile = find(items, desc="Change Icon"); hr = px("E-01-edit-text", "h", tile["ry"] + 22)
# The tile button's frame includes its 4 pt chevron badge past the corner.
row("Editor", "tile width", E["tile"], tile["w"] - 4); row("Editor", "tile height", E["tile"], tile["h"] - 4); row("Editor", "tile left", E["padX"], tile["rx"])
name = find(items, role="AXTextField")
save = find(items, desc="Save", role="AXButton"); cancel = find(items, desc="Cancel", role="AXButton")
row("Editor", "name text left (tile 44 + gap 12 + field inset 10)", E["padX"] + E["tile"] + E["identGap"] + E["namePadX"], name["rx"])
row("Editor", "Save and Cancel height", 30, save["h"]); row("Editor", "gap Cancel to Save", E["barGap"], save["x"] - (cancel["x"] + cancel["w"]))
row("Editor", "foot: button bottom inset ((60 - 30) / 2)", 15, w["h"] - (save["ry"] + save["h"]))
row("Editor", "Save right inset", E["padX"], w["w"] - (save["rx"] + save["w"]))
paste = find(items, desc="Paste", role="AXButton"); row("Editor", "strip button height", E["sbH"], paste["h"])
# Pixel runs: the focused name field carries a 3 pt ring centred on its edge, so it reads 1.5 pt larger on each side.
vr = px("E-01-edit-text", "v", name["rx"] - 3, 0.5); flo, fhi = extent(vr, name["ry"] + 10)
row("Editor", "name field height (36 + 3 ring)", E["nameH"] + 3, fhi - flo)
hr2 = px("E-01-edit-text", "h", name["ry"] + 10, 0.5); lo2, hi2 = extent(hr2, name["rx"] - 3)
row("Editor", "name field left (16 + 44 + 12 - 1.5 ring)", E["padX"] + E["tile"] + E["identGap"] - 1.5, lo2)
row("Editor", "name field right inset (16 - 1.5 ring)", E["padX"] - 1.5, w["w"] - hi2)
vr3 = px("E-01-edit-text", "v", 400, 0.5); top, bot = extent(vr3, 200)
row("Editor", "tile bottom to text card top (gap)", E["gap"], top - (tile["ry"] + E["tile"]))

# ---- Welcome
for sid, lab in (("W-01-welcome", "Welcome page 1"), ("W-02-set-up", "Welcome page 2")):
    items, w = ax(sid)
    W = T["wel"]
    row(lab, "window width", W["w"], w["w"]); row(lab, "window height", W["h"], w["h"])
    icon = find(items, desc="application icon")
    row(lab, "icon size", W["icon"] if sid.startswith("W-01") else W["setIcon"], icon["w"])
    row(lab, "icon top", W["padTop"], icon["ry"])
    cta = find(items, desc="Continue") if sid.startswith("W-01") else find(items, desc="Get Started")
    row(lab, "button height", W["cta"], cta["h"]); row(lab, "button bottom inset", W["padBottom"], w["h"] - (cta["ry"] + cta["h"]))
    if sid.startswith("W-01"):
        row(lab, "button left inset", W["padX"], cta["rx"])
        title = find(items, value="Welcome to Cutling", role="AXStaticText"); lead = find(items, value="Your clipboard", role="AXStaticText")
        row(lab, "icon bottom to title", W["titleTop"], title["y"] - (icon["y"] + icon["h"]))
        row(lab, "title to tagline", W["leadTop"], lead["y"] - (title["y"] + title["h"]))
        f1 = find(items, value="It lives in your menu bar"); row(lab, "tagline to first row", W["featsTop"], f1["y"] - (lead["y"] + lead["h"]))
        row(lab, "row text left (44 + glyph 28 + 14)", W["padX"] + W["glyph"] + W["featInner"], f1["rx"])
        f2 = find(items, value="Press"); f1d = find(items, value="The Cutling icon at the top")
        row(lab, "gap between rows", W["featGap"], f2["y"] - (f1d["y"] + f1d["h"]))
    else:
        back = find(items, desc="Back"); row(lab, "Back width", W["backW"], back["w"]); row(lab, "button left inset", W["padX"], back["rx"])
        row(lab, "gap Back to Get Started", W["ctaGap"], cta["x"] - (back["x"] + back["w"]))
        title = find(items, value="Almost there", role="AXStaticText"); row(lab, "icon bottom to title", T["pane"]["gap"], title["y"] - (icon["y"] + icon["h"]))

# ---- Hint
items, w = ax("H-01-hint")
H = T["hint"]
row("Hint", "card width", H["w"], w["w"]); close = find(items, desc="Close"); row("Hint", "close button", H["close"], close["w"])
title = find(items, value="Cutling is up here"); row("Hint", "text left (inset 14 + tile 26 + gap 12)", 14 + 26 + H["gap"], title["rx"])

# ---- Unlock
items, w = ax("U-01-ask"); U = T["unl"]
row("Unlock", "window width", U["w"], w["w"])
unlock = find(items, id="unlockButton"); notnow = find(items, id="notNowButton")
row("Unlock", "button height", T["cta"]["h"], unlock["h"]); row("Unlock", "foot: button bottom inset ((60 - 30) / 2)", 15, w["h"] - (unlock["ry"] + unlock["h"]))
row("Unlock", "foot: right inset", U["footPadX"], w["w"] - (unlock["rx"] + unlock["w"])); row("Unlock", "gap Not Now to Unlock", U["footGap"], unlock["x"] - (notnow["x"] + notnow["w"]))
hr = px("U-01-ask", "h", 12 + 0, 0.5)
colourful = lambda c: max(int(c[i:i + 2], 16) for i in (1, 3, 5)) - min(int(c[i:i + 2], 16) for i in (1, 3, 5)) > 40
vr = px("U-01-ask", "v", 60, 1); tops = [r for r in vr if colourful(r[2]) and r[0] > 20]
row("Unlock", "hero tiles top (padTop)", U["padTop"], tops[0][0]); row("Unlock", "hero tile height", U["tile"], tops[0][1] - tops[0][0])
hr = px("U-01-ask", "h", 52, 0.5); tiles = [r for r in hr if colourful(r[2]) and r[1] - r[0] > 20][:2]
row("Unlock", "hero tile width (edge shading joined)", U["tile"], tiles[0][1] - tiles[0][0] + 1); row("Unlock", "hero tile gap", U["gap"], tiles[1][0] - tiles[0][1] - 1)

# ---- Popovers (the system draws a 13 pt border around the content, which is the spec's width)
P = T["pop"]
for sid, lab, key in (("E-04-ask-each-time", "Ask Each Time popover", "wAsk"), ("E-05-all-variables", "All Variables popover", "wVars"),
                      ("E-09-icon-colour", "Icon and colour popover", "wIcon"), ("E-10-suggest", "Suggest popover", "wSuggest")):
    try: items, w = ax(sid)
    except OSError: continue
    pop = next((i for i in items if i["role"] == "AXPopover"), None)
    if not pop: continue
    row(lab, "content width", P[key], pop["w"] - 26)
    at = items.index(pop); inner = []
    for i in items[at + 2:]:
        if i["depth"] <= pop["depth"]: break
        if i["role"] in ("AXStaticText", "AXTextField", "AXButton", "AXImage") and i["w"] < pop["w"]: inner.append(i)
    if inner: row(lab, "content left inset (12)", P["pad"], min(i["x"] for i in inner) - pop["x"] - 13)
    if key == "wIcon": row(lab, "content right overflow (none)", 0, max(0, max(i["x"] + i["w"] for i in inner) - (pop["x"] + pop["w"] - 13 - P["pad"])))

print("| Window | Element | Mock (spec.json) | Built | |")
print("|---|---|---|---|---|")
for r in rows: print(f"| {r[0]} | {r[1]} | {r[2]} | {r[3]} | {r[4]} |")
print(f"\n{sum(1 for r in rows if r[4] == 'DEFECT')} defects in {len(rows)} measurements")
