#!/usr/bin/env python3
"""Shoots today's Mac windows from the Debug build in -SNAPSHOT_MODE without taking focus: flags open the window,
accessibility presses move between tabs and steps, screencapture -l reads the window. cap.py <set> [light|dark]"""
import json, os, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
BIN = os.path.expanduser("~/Builds/cutling-captures/dd-mac/Build/Products/Debug/Cutling.app/Contents/MacOS/Cutling")
OUT = os.path.join(HERE, "today"); os.makedirs(OUT, exist_ok=True)
AX = os.path.join(HERE, "ax")
def sh(*a): return subprocess.run(a, capture_output=True, text=True).stdout.strip()
def wins(pid):
    out = []
    for line in sh(AX, "wins", str(pid)).splitlines():
        p = line.split(None, 7)
        out.append(dict(id=p[0], w=int(p[1]), h=int(p[2]), layer=int(p[3]), on=p[4] == "on", x=int(p[5]), y=int(p[6]), name=p[7] if len(p) > 7 else ""))
    return out
def candidates(pid, hint=False):
    c = [w for w in wins(pid) if w["on"] and w["w"] >= 200 and w["h"] >= 80 and not (w["w"] == 500 and w["h"] == 500)]
    if hint: return [w for w in c if w["layer"] == 25 and w["w"] > 250]
    return [w for w in c if w["layer"] != 25 and w["layer"] != 3 and w["layer"] != 101]
def run(name, args, steps, theme):
    full = [BIN, "-SNAPSHOT_MODE", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", *args]
    if theme == "dark": full += ["-SNAPSHOT_DARK", "YES"]
    proc = subprocess.Popen(full, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    pid = proc.pid
    try:
        if steps and steps[0][0] == "fastaway":
            for _ in range(12): time.sleep(0.5); sh(AX, "move", str(pid), "2400", "120")
            steps = steps[1:]
        else: time.sleep(5)
        for s in steps:
            op = s[0]
            if op == "sleep": time.sleep(s[1])
            elif op == "press": print("  ", sh(AX, "press", str(pid), *map(str, s[1:]))); time.sleep(1.2)
            elif op == "pressrole": print("  ", sh(AX, "pressrole", str(pid), s[1], str(s[2]))); time.sleep(1.2)
            elif op == "menu": print("  ", sh(AX, "menu", str(pid), s[1], s[2])); time.sleep(2.0)
            elif op == "scroll": print("  ", sh(AX, "scroll", str(pid), str(s[1]))); time.sleep(0.8)
            elif op == "away": sh(AX, "move", str(pid), "2400", "120"); time.sleep(0.4)
            elif op == "dump": print(sh(AX, "dump", str(pid), str(s[1] if len(s) > 1 else 12)))
            elif op == "shot":
                c = candidates(pid, hint=len(s) > 2 and s[2] == "hint")
                c.sort(key=lambda w: -w["w"] * w["h"])
                if len(s) > 2 and s[2] == "all":
                    for i, w in enumerate(c):
                        f = os.path.join(OUT, "%s-%s-%d.png" % (s[1], theme, i))
                        subprocess.run(["screencapture", "-x", "-o", "-l", w["id"], f])
                    json.dump(c, open(os.path.join(OUT, "%s-%s.json" % (s[1], theme)), "w"))
                    print("  shot", s[1], [(w["w"], w["h"], w["x"], w["y"], w["name"]) for w in c])
                elif len(s) > 2 and s[2].startswith("named:"):
                    c = sorted([w for w in c if w["name"] == s[2][6:]], key=lambda w: -int(w["id"]))
                    if c:
                        subprocess.run(["screencapture", "-x", "-o", "-l", c[0]["id"], os.path.join(OUT, "%s-%s.png" % (s[1], theme))])
                        print("  shot", s[1], c[0]["w"], c[0]["h"], c[0]["name"], c[0]["x"], c[0]["y"])
                    else: print("  NO NAMED WINDOW", s[2], [(w["name"], w["w"], w["h"], w["layer"], w["on"]) for w in wins(pid)])
                elif c:
                    f = os.path.join(OUT, "%s-%s.png" % (s[1], theme))
                    subprocess.run(["screencapture", "-x", "-o", "-l", c[0]["id"], f])
                    print("  shot", s[1], c[0]["w"], c[0]["h"], c[0]["name"], "of", len(c))
                else: print("  NO WINDOW for", s[1], wins(pid))
    finally:
        proc.kill(); proc.wait(); time.sleep(0.6)
S = lambda tab=None, *extra: ["-SNAPSHOT_SCREEN", "settings"] + (["-SNAPSHOT_SETTINGS_TAB", tab] if tab else []) + list(extra)
SETS = {
 "settings": [
  ("general", S(), [("shot", "settings-general"), ("scroll", 0.5), ("shot", "settings-general-2"), ("scroll", 1.0), ("shot", "settings-general-3")]),
  ("general-folder", S(None, "-imageSaveBehavior", "autoFolder"), [("scroll", 0.72), ("shot", "settings-general-folder")]),
  ("hotkey", S("hotkey"), [("shot", "settings-hotkey")]),
  ("paste", S("paste"), [("shot", "settings-paste-off")]),
  ("paste-on", S("paste", "-pasteDirectly", "YES"), [("shot", "settings-paste-on"), ("scroll", 1.0), ("shot", "settings-paste-on-2")]),
  ("sync", S("sync", "-iCloudSyncEnabled", "NO"), [("shot", "settings-icloud-off")]),
  ("sync-on", S("sync", "-iCloudSyncEnabled", "YES"), [("shot", "settings-icloud-on")]),
  ("storage", S(), [("press", "Storage"), ("shot", "settings-storage"), ("scroll", 1.0), ("shot", "settings-storage-2"), ("press", "Recently Deleted"), ("shot", "settings-deleted-empty")]),
 ],
}
if __name__ == "__main__":
    which = sys.argv[1]; themes = sys.argv[2:] or ["light", "dark"]
    extra = os.path.join(HERE, "sets.py")
    if os.path.exists(extra): exec(open(extra).read())
    for theme in themes:
        for name, args, steps in SETS[which]:
            print(name, theme, flush=True); run(name, args, steps, theme)
