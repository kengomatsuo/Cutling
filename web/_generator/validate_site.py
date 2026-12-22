"""Certify the generated website before its assets are published."""

import json
import sys
import unittest
from datetime import date
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin, urlsplit
from xml.etree import ElementTree

SITE = "https://cutling.matsuokengo.com"
SITEMAP_NS = "{http://www.sitemaps.org/schemas/sitemap/0.9}"
ALTERNATE_NS = "{http://www.w3.org/1999/xhtml}"


class PageMarkup(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []
        self.canonicals = []
        self.alternates = []
        self.robots = []
        self.structured_data = []
        self.in_json_ld = False

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if tag == "a" and "href" in attributes:
            self.links.append(attributes["href"])
        if tag == "link" and attributes.get("rel") == "canonical":
            self.canonicals.append(attributes["href"])
        if tag == "link" and attributes.get("rel") == "alternate" and "hreflang" in attributes:
            self.alternates.append((attributes["hreflang"], attributes["href"]))
        if tag == "meta" and attributes.get("name", "").lower() in ("robots", "googlebot", "bingbot"):
            self.robots.extend(attributes.get("content", "").lower().replace(",", " ").split())
        if tag == "script":
            self.in_json_ld = attributes.get("type") == "application/ld+json"

    def handle_data(self, data):
        if self.in_json_ld:
            node = json.loads(data)
            self.structured_data.extend(node.get("@graph", [node]))

    def handle_endtag(self, tag):
        if tag == "script":
            self.in_json_ld = False


class PublishedPages(unittest.TestCase):
    def test_sitemap_matches_generated_pages(self):
        entries = ElementTree.parse(self.site_dir / "sitemap.xml").findall(f"{SITEMAP_NS}url")
        sitemap = {entry.findtext(f"{SITEMAP_NS}loc"): entry for entry in entries}
        self.assertTrue(sitemap, "Empty sitemap")
        self.assertEqual(len(sitemap), len(entries), "Duplicate sitemap URL")
        self.assertIn(f"Sitemap: {SITE}/sitemap.xml", (self.site_dir / "robots.txt").read_text().splitlines())
        alternate_links = {
            url: [(link.attrib["hreflang"], link.attrib["href"]) for link in entry.findall(f"{ALTERNATE_NS}link")]
            for url, entry in sitemap.items()
        }
        alternate_targets = {url: {target for _, target in links} for url, links in alternate_links.items()}

        redirects = []
        for url, links in alternate_links.items():
            if dict(links).get("en-US") == url:
                destination = urlsplit(url).path
                alias = f"/en-us{destination}"
                redirects.extend(f"{source} {destination} 301"
                                 for source in (alias.rstrip("/"), alias, alias + "index.html"))
                redirects.append(f"{alias}index.md {destination}index.md 301")
                self.assertTrue((self.site_dir / destination.lstrip("/") / "index.md").is_file())
        rules = (self.site_dir / "_redirects").read_text(encoding="utf-8").splitlines()
        self.assertTrue(redirects, "Missing canonical US English pages")
        self.assertCountEqual(rules, redirects)
        alias_paths = {rule.split()[0] for rule in rules}

        pages = set()
        page_links = {}
        for file in self.site_dir.rglob("index.html"):
            relative = file.relative_to(self.site_dir).as_posix().removesuffix("index.html")
            url = f"{SITE}/{relative}"
            with self.subTest(url=url):
                page = PageMarkup()
                page.feed(file.read_text(encoding="utf-8"))
                page_links[url] = page.links
                pages.add(url)
                self.assertEqual(page.canonicals, [url])
                self.assertFalse({"noindex", "none"}.intersection(page.robots))
                self.assertIn(url, sitemap)

                entry = sitemap[url]
                alternates = alternate_links[url]
                self.assertCountEqual(page.alternates, alternates)
                self.assertIn("x-default", dict(alternates))
                self.assertIn(url, alternate_targets[url])
                for target in alternate_targets[url]:
                    self.assertIn(target, sitemap, "Alternate needs a canonical sitemap URL")
                    self.assertIn(url, alternate_targets[target], "Unreciprocated alternate")

                modified = entry.findtext(f"{SITEMAP_NS}lastmod")
                dates = [node["dateModified"] for node in page.structured_data
                         if node.get("url") == url and "dateModified" in node]
                self.assertEqual(dates, [modified] if modified else [])
                if modified:
                    self.assertEqual(date.fromisoformat(modified).isoformat(), modified)

                for node in page.structured_data:
                    if node.get("@type") == "BreadcrumbList":
                        items = node["itemListElement"]
                        self.assertEqual(items[-1]["item"], url)
                        for item in items:
                            self.assertIn(item["item"], sitemap, "Breadcrumb needs a canonical sitemap URL")
        self.assertSetEqual(pages, set(sitemap))
        host = urlsplit(SITE).netloc
        for url, hrefs in page_links.items():
            targets = (urlsplit(urljoin(url, href)) for href in hrefs)
            with self.subTest(url=url):
                self.assertFalse({target.path for target in targets if target.netloc == host} & alias_paths,
                                 "Link to a noncanonical English alias")


if __name__ == "__main__":
    PublishedPages.site_dir = Path(sys.argv.pop(1))
    unittest.main()
