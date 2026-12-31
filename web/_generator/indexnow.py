"""Notify IndexNow of changes between two published sitemap asset manifests."""
import hashlib
import json
import xml.etree.ElementTree as ET
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

MANIFEST = ".well-known/indexnow-pages.json"
ENDPOINT = "https://api.indexnow.org/indexnow"


def manifest(site, dist):
    pages = {}
    for node in ET.parse(dist / "sitemap.xml").findall("{*}url/{*}loc"):
        url = node.text
        path = page_path(site, url)
        pages[url] = hashlib.sha256((dist / path).read_bytes()).hexdigest()
    if not pages:
        raise ValueError("sitemap contains no pages")
    return pages


def page_path(site, url):
    address = urlsplit(url)
    path = address.path
    relative = Path(path.lstrip("/"))
    if (f"{address.scheme}://{address.netloc}" != site or address.query or
            address.fragment or not path.endswith("/") or ".." in relative.parts):
        raise ValueError(f"unexpected sitemap URL: {url}")
    return relative / "index.html"


def published_manifest(site):
    try:
        request = Request(f"{site}/{MANIFEST}", headers={"User-Agent": "site-release"})
        with urlopen(request, timeout=15) as response:
            pages = json.load(response)
        if not isinstance(pages, dict) or not pages:
            raise ValueError("invalid published IndexNow manifest")
        return pages
    except HTTPError as error:
        if error.code == 404:
            return None
        raise


def published_sitemap(site):
    request = Request(f"{site}/sitemap.xml", headers={"User-Agent": "site-release"})
    with urlopen(request, timeout=15) as response:
        nodes = ET.parse(response).findall("{*}url/{*}loc")
    urls = {node.text for node in nodes}
    if not urls or len(urls) != len(nodes):
        raise ValueError("invalid published sitemap")
    for url in urls:
        page_path(site, url)
    return urls


def prepare(site, dist, plan_file):
    current = manifest(site, dist)
    snapshot = dist / MANIFEST
    snapshot.parent.mkdir(parents=True, exist_ok=True)
    snapshot.write_text(json.dumps(current, sort_keys=True) + "\n", encoding="utf-8")
    try:
        previous = published_manifest(site)
    except (OSError, ValueError) as error:
        print(f"IndexNow: no usable prior manifest ({error}); preparing the current canonical URLs")
        previous = None
    baseline = hashlib.sha256(json.dumps(previous, sort_keys=True).encode()).hexdigest()
    retry = []
    # A missing first/previous manifest must not silently lose the URL notifications.
    # Without a trusted prior list, submit only the current canonical URLs after live verification.
    urls = sorted(current) if previous is None else []
    if previous is not None:
        for url in previous:
            page_path(site, url)
        if plan_file.exists():
            pending = json.loads(plan_file.read_text(encoding="utf-8"))
            if pending["pages"] == previous:
                retry = pending["urls"]
            elif pending["baseline"] == baseline:
                retry = pending["retry"]
        changed = {url for url in previous.keys() | current.keys() if previous.get(url) != current.get(url)}
        urls = sorted(changed | set(retry))
    plan = {"pages": current, "urls": urls, "baseline": baseline, "retry": retry}
    temporary_plan = plan_file.with_suffix(".tmp")
    temporary_plan.write_text(json.dumps(plan) + "\n", encoding="utf-8")
    temporary_plan.replace(plan_file)
    if previous is None:
        print(f"IndexNow: prepared {len(urls)} current canonical URLs (no prior baseline)")
    else:
        print(f"IndexNow: prepared {len(urls)} changed URLs")


def notify(site, key, plan_file):
    plan = json.loads(plan_file.read_text(encoding="utf-8"))
    urls = plan["urls"]
    if not urls:
        print("IndexNow: no changed URLs to send")
        plan_file.unlink()
        return
    for url in urls:
        page_path(site, url)
    if published_manifest(site) != plan["pages"]:
        raise ValueError("the live page manifest does not match this deployment")
    if published_sitemap(site) != set(plan["pages"]):
        raise ValueError("the live canonical sitemap does not match this deployment")
    key_url = f"{site}/{key}.txt"
    with urlopen(Request(key_url, headers={"User-Agent": "site-release"}), timeout=15) as response:
        if response.read().decode().strip() != key:
            raise ValueError("the published IndexNow key does not match")
    payload = json.dumps({"host": urlsplit(site).netloc, "key": key,
                          "keyLocation": key_url, "urlList": urls}).encode()
    request = Request(ENDPOINT, data=payload, method="POST",
                      headers={"Content-Type": "application/json; charset=utf-8"})
    with urlopen(request, timeout=30) as response:
        if response.status not in (200, 202):
            raise ValueError(f"IndexNow returned HTTP {response.status}")
        print(f"IndexNow: HTTP {response.status} for {len(urls)} changed URLs")
    plan_file.unlink()

