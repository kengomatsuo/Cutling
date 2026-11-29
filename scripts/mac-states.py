#!/usr/bin/env python3
"""Drives a Debug Mac build into one state and captures every window of it, light and dark, without taking the screen.

  scripts/mac-states.py <Cutling.app> <out dir> <id> [--wait S] [--step name[:n]]... [--ax] [--light] -- <app arguments>

Steps press an element through Accessibility (`/tmp/mac-ax`, built from scripts/mac-ax.swift). Each window the app has on screen is
captured with screencapture -l: the largest is <id>-<mode>.png, the others (popovers, menus, sheets) <id>-<mode>-<n>.png.
--ax also writes <id>.ax.txt, the element frames of the light run.
"""
import os, subprocess, sys, time, tempfile

def main():
    argv = sys.argv[1:]
    app, out, sid = argv[0], argv[1], argv[2]
    rest = argv[3:]
    wait, steps, ax, light_only, app_args = 5.0, [], False, False, []
    i = 0
    while i < len(rest):
        a = rest[i]
        if a == "--wait": wait = float(rest[i + 1]); i += 2
        elif a == "--step": steps.append(rest[i + 1]); i += 2
        elif a == "--ax": ax = True; i += 1
        elif a == "--light": light_only = True; i += 1
        elif a == "--": app_args = rest[i + 1:]; break
        else: i += 1
    os.makedirs(out, exist_ok=True)
    exe = subprocess.check_output(["defaults", "read", f"{app}/Contents/Info", "CFBundleExecutable"], text=True).strip()
    for mode in (["light"] if light_only else ["light", "dark"]):
        extra = ["-SNAPSHOT_DARK", "YES"] if mode == "dark" else []
        proc = subprocess.Popen([f"{app}/Contents/MacOS/{exe}", "-SNAPSHOT_MODE", "-SNAPSHOT_STORE", f"st{os.getpid()}"] + app_args + extra,
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            time.sleep(wait)
            for step in steps:
                name, _, nth = step.partition(":")
                r = subprocess.run(["/tmp/mac-ax", "press", str(proc.pid), name] + ([nth] if nth else []), capture_output=True, text=True)
                if r.returncode != 0: print(f"  step {step}: {r.stdout.strip()}")
                time.sleep(1.5)
            wins = []
            for line in subprocess.check_output(["/tmp/mac-ax", "wins", str(proc.pid)], text=True).splitlines():
                wid, x, y, w, h, layer = map(int, line.split())
                wins.append((w * h, wid, w, h))
            wins.sort(reverse=True)
            for n, (_, wid, w, h) in enumerate(wins):
                path = f"{out}/{sid}-{mode}" + ("" if n == 0 else f"-{n}") + ".png"
                subprocess.run(["screencapture", "-x", "-o", "-l", str(wid), path])
                print(path, f"{w}x{h}")
            if ax and mode == "light":
                with open(f"{out}/{sid}.ax.txt", "w") as f:
                    f.write(subprocess.check_output(["/tmp/mac-ax", "dump", str(proc.pid)], text=True))
        finally:
            proc.terminate(); proc.wait()

main()
