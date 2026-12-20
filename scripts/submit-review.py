#!/usr/bin/env python3
"""Sends a version to App Review, iOS with the custom product pages that wait for submission, the Mac on its own.

  submit-review.py 2.1.0            lists what would go and what is open (sends nothing)
  submit-review.py 2.1.0 --submit   sends it, once; the owner's yes comes first
"""
import os, sys
sys.path.insert(0, os.path.expanduser("~/Repositories/Undirect/Support/AppStore"))
import asc_api as api

APP, version, go = "6759476314", sys.argv[1], "--submit" in sys.argv
WAITS = "PREPARE_FOR_SUBMISSION"


def send(platform, items):
    sub = api.call("POST", "/v1/reviewSubmissions", {"data": {"type": "reviewSubmissions", "attributes": {"platform": platform},
        "relationships": {"app": {"data": {"type": "apps", "id": APP}}}}})["data"]["id"]
    for kind, name, row in items:
        api.call("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub}}, name: {"data": {"type": kind, "id": row}}}}})
    done = api.call("PATCH", f"/v1/reviewSubmissions/{sub}", {"data": {"type": "reviewSubmissions", "id": sub, "attributes": {"submitted": True}}})
    print(platform, "submission", sub, done["data"]["attributes"]["state"])


plan = {}
for platform in ("IOS", "MAC_OS"):
    rows = api.call("GET", f"/v1/apps/{APP}/appStoreVersions?filter[platform]={platform}&filter[versionString]={version}&include=build")
    v = rows["data"][0]
    build = [b["attributes"]["version"] for b in rows.get("included", [])]
    print(platform, version, v["attributes"]["appVersionState"], "build", build, "release", v["attributes"]["releaseType"])
    assert v["attributes"]["appVersionState"] == WAITS and build, "not ready"
    plan[platform] = [("appStoreVersions", "appStoreVersion", v["id"])]
for page in api.pages(f"/v1/apps/{APP}/appCustomProductPages?limit=50"):
    for pv in api.call("GET", f"/v1/appCustomProductPages/{page['id']}/appCustomProductPageVersions?limit=50")["data"]:
        if pv["attributes"]["state"] == WAITS:
            print("page", page["attributes"]["name"], "version", pv["attributes"]["version"])
            plan["IOS"].append(("appCustomProductPageVersions", "appCustomProductPageVersion", pv["id"]))
for s in api.call("GET", f"/v1/reviewSubmissions?filter[app]={APP}&limit=20")["data"]:
    if s["attributes"]["state"] != "COMPLETE": sys.exit(f"a submission is already open: {s['id']} {s['attributes']}")
if go:
    for platform, items in plan.items(): send(platform, items)
