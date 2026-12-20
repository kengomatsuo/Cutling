#!/usr/bin/env python3
"""Puts the frames of `out/<page>/<locale>/<iphone|ipad>` on the store's custom product pages, replacing only those that changed.

  publish.py [--from N] <page> [<page> ...]     (personal-details, notes-you-paste, quick-replies, clipboard-history, text-expander)

`--from 6` leaves frames 1 to 5 as the store has them: a render of the same page is never the same file twice.
A page whose newest version is approved gets a new one (Apple copies every language and frame into it). A changed frame is
replaced only when it and all after it can be sent again in order. Nothing is submitted. Safe to run again.
"""
import hashlib, os, sys, time, urllib.request
from pathlib import Path
sys.path.insert(0, os.path.expanduser("~/Repositories/Undirect/Support/AppStore"))
import asc_api as api

APP, OUT = "6759476314", Path(__file__).parent / "out"
KINDS = {"APP_IPHONE_67": "iphone", "APP_IPAD_PRO_3GEN_129": "ipad"}


def version(page):
    vs = api.call("GET", f"/v1/appCustomProductPages/{page}/appCustomProductPageVersions?limit=50")["data"]
    last = max(vs, key=lambda v: int(v["attributes"]["version"]))
    if last["attributes"]["state"] == "PREPARE_FOR_SUBMISSION":
        return last["id"]
    return api.call("POST", "/v1/appCustomProductPageVersions", {"data": {"type": "appCustomProductPageVersions", "relationships": {
        "appCustomProductPage": {"data": {"type": "appCustomProductPages", "id": page}}}}})["data"]["id"]


def send(set_id, path, delete=None):
    if delete: api.call("DELETE", f"/v1/appScreenshots/{delete}")
    data = path.read_bytes()
    shot = api.call("POST", "/v1/appScreenshots", {"data": {"type": "appScreenshots", "attributes": {"fileName": path.name, "fileSize": len(data)},
        "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}}}})["data"]
    for op in shot["attributes"]["uploadOperations"]:
        req = urllib.request.Request(op["url"], data=data[op["offset"]:op["offset"] + op["length"]], method=op["method"],
                                     headers={h["name"]: h["value"] for h in op["requestHeaders"]})
        urllib.request.urlopen(req, timeout=180).read()
    api.call("PATCH", f"/v1/appScreenshots/{shot['id']}", {"data": {"type": "appScreenshots", "id": shot["id"], "attributes": {
        "uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
    return shot["id"]


def main():
    ids = {p["attributes"]["name"].lower().replace(" ", "-"): p["id"] for p in api.pages(f"/v1/apps/{APP}/appCustomProductPages?limit=50")}
    args = sys.argv[1:]
    first = int(args[1]) - 1 if args[0] == "--from" else 0
    for page in args[2 if first else 0:]:
        v = version(ids[page]); sent = same = 0
        for loc in api.pages(f"/v1/appCustomProductPageVersions/{v}/appCustomProductPageLocalizations?limit=200"):
            code = loc["attributes"]["locale"]
            d = api.call("GET", f"/v1/appCustomProductPageLocalizations/{loc['id']}/appScreenshotSets?include=appScreenshots&limit=50")
            shots = {x["id"]: x["attributes"] for x in d.get("included", [])}
            for s in d["data"]:
                files = sorted((OUT / page / code / KINDS[s["attributes"]["screenshotDisplayType"]]).glob("0?.png"))
                have = [k["id"] for k in s["relationships"]["appScreenshots"].get("data", [])]
                assert files, f"no frames on disk for {page} {code}"
                n = first
                while n < min(len(files), len(have)) and hashlib.md5(files[n].read_bytes()).hexdigest() == shots[have[n]]["sourceFileChecksum"]: n += 1
                same += n
                for k in have[n:]: api.call("DELETE", f"/v1/appScreenshots/{k}")
                for f in files[n:]: send(s["id"], f); sent += 1
            print(page, code, "sent", sent, "unchanged", same, flush=True)


if __name__ == "__main__":
    main()
