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
PREVIEW_FIELDS = ("og:title", "og:type", "og:description", "og:url", "og:image", "twitter:card")


class PageMarkup(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []
        self.assets = []
        self.videos = []
        self.captions = []
        self.canonicals = []
        self.alternates = []
        self.robots = []
        self.structured_data = []
        self.language = ""
        self.title = ""
        self.description = ""
        self.preview = {}
        self.text_content = None

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if tag == "html":
            self.language = attributes.get("lang", "")
        if tag == "a" and "href" in attributes:
            self.links.append(attributes["href"])
        if tag in ("script", "img", "video", "source"):
            self.assets.extend(attributes[name] for name in ("src", "poster") if attributes.get(name))
        if tag == "video":
            self.videos.append(attributes)
        if tag == "track" and attributes.get("kind") == "captions":
            self.captions.append(attributes)
        if tag == "link" and attributes.get("rel") == "canonical":
            self.canonicals.append(attributes["href"])
        if tag == "link" and attributes.get("rel") == "alternate" and "hreflang" in attributes:
            self.alternates.append((attributes["hreflang"], attributes["href"]))
        if tag == "meta":
            name = attributes.get("name", "").lower()
            content = attributes.get("content", "")
            if name in ("robots", "googlebot", "bingbot"):
                self.robots.extend(content.lower().replace(",", " ").split())
            elif name == "description":
                self.description = content
            field = attributes.get("property") or name
            if field in PREVIEW_FIELDS:
                self.preview.setdefault(field, []).append(content.strip())
        if tag == "title" or (tag == "script" and attributes.get("type") == "application/ld+json"):
            self.text_content = tag

    def handle_data(self, data):
        if self.text_content == "title":
            self.title += data
        elif self.text_content == "script":
            node = json.loads(data)
            self.structured_data.extend(node.get("@graph", [node]))

    def handle_endtag(self, tag):
        if tag == self.text_content:
            self.text_content = None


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
        english_aliases = {}
        for url, links in alternate_links.items():
            if dict(links).get("en-US") == url:
                destination = urlsplit(url).path
                alias = f"/en-us{destination}"
                english_aliases[url] = SITE + alias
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
        metadata_urls = {}
        watch_url = f"{SITE}/watch/"
        for file in self.site_dir.rglob("index.html"):
            relative = file.relative_to(self.site_dir).as_posix().removesuffix("index.html")
            url = f"{SITE}/{relative}"
            with self.subTest(url=url):
                page = PageMarkup()
                page.feed(file.read_text(encoding="utf-8"))
                page_links[url] = page.links
                if url in english_aliases:
                    for asset in page.assets:
                        self.assertEqual(urljoin(english_aliases[url], asset), urljoin(url, asset),
                                         f"Asset resolves differently from a redirected English URL: {asset}")
                pages.add(url)
                self.assertEqual(page.canonicals, [url])
                for field in PREVIEW_FIELDS:
                    values = page.preview.get(field, [])
                    self.assertTrue(len(values) == 1 and values[0], f"Expected one nonempty {field}")
                self.assertEqual(page.preview["og:url"], [url], "Share preview URL differs from canonical")
                self.assertFalse({"noindex", "none"}.intersection(page.robots))
                self.assertIn(url, sitemap)
                language = page.language.strip().casefold()
                self.assertTrue(language, "Missing page language")
                for label, value in (("title", page.title), ("description", page.description)):
                    normalized = " ".join(value.split()).casefold()
                    self.assertTrue(normalized, f"Missing page {label}")
                    key = (language, label, normalized)
                    self.assertNotIn(key, metadata_urls, f"Duplicate {label} for {language}: {metadata_urls.get(key)}")
                    metadata_urls[key] = url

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
                    if node.get("@type") == "Article" and isinstance(node.get("about"), dict):
                        self.assertNotEqual(node["about"].get("@type"), "SoftwareApplication",
                                            "Cutling software application markup belongs on the app homepage")
                    if node.get("@type") == "BreadcrumbList":
                        items = node["itemListElement"]
                        self.assertEqual(items[-1]["item"], url)
                        for item in items:
                            self.assertIn(item["item"], sitemap, "Breadcrumb needs a canonical sitemap URL")
                if url == watch_url:
                    self.assertEqual(len(page.videos), 1, "Watch page needs one native video player")
                    player = page.videos[0]
                    self.assertIn("controls", player)
                    videos = [node for node in page.structured_data if node.get("@type") == "VideoObject"]
                    self.assertEqual(len(videos), 1, "Watch page needs one VideoObject")
                    video = videos[0]
                    self.assertEqual(video["url"], url)
                    for field, asset in (("contentUrl", "src"), ("thumbnailUrl", "poster")):
                        self.assertTrue(player.get(asset), f"Video player missing {asset}")
                        self.assertEqual(video[field], urljoin(url, player[asset]))
                    self.assertTrue(all(video.get(key) for key in ("name", "description", "uploadDate", "duration")))
                    self.assertEqual(len(page.captions), 1, "Watch page needs English captions")
                    self.assertEqual(page.captions[0]["srclang"], "en")
                    caption = urlsplit(urljoin(url, page.captions[0]["src"]))
                    self.assertEqual(caption.netloc, urlsplit(SITE).netloc)
                    caption_file = self.site_dir / caption.path.lstrip("/")
                    self.assertTrue(caption_file.is_file(), "Missing staged captions")
                    self.assertTrue(caption_file.read_text(encoding="utf-8").startswith("WEBVTT\n"))
        self.assertSetEqual(pages, set(sitemap))
        self.assertIn(watch_url, sitemap, "Sitemap needs the watch page")
        self.assertIn(watch_url, {urljoin(f"{SITE}/", link) for link in page_links[f"{SITE}/"]})
        host = urlsplit(SITE).netloc
        for url, hrefs in page_links.items():
            targets = (urlsplit(urljoin(url, href)) for href in hrefs)
            with self.subTest(url=url):
                self.assertFalse({target.path for target in targets if target.netloc == host} & alias_paths,
                                 "Link to a noncanonical English alias")


if __name__ == "__main__":
    PublishedPages.site_dir = Path(sys.argv.pop(1))
    unittest.main()
