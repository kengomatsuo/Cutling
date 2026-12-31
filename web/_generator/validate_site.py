"""Certify the generated website before its assets are published."""

import json
import re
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
CANONICAL_PATHS = json.loads(Path(__file__).with_name("canonical-locales.json").read_text(encoding="utf-8"))
# Every language's home carries the same approved directory links. The Findly badge exchange is qualified.
LISTED_ON = {"producthunt.com", "nativeshelf.com", "macbase.app", "macbrowse.com", "macappindex.com",
             "macnative.io", "ipip.fyi", "alternativeto.net", "indieappcatalog.com", "findly.tools"}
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
        self.in_main = False
        self.primary_text = []

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if tag == "main":
            self.in_main = True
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
        if self.in_main and data.strip():
            self.primary_text.append(" ".join(data.split()))
        if self.text_content == "title":
            self.title += data
        elif self.text_content == "script":
            node = json.loads(data)
            self.structured_data.extend(node.get("@graph", [node]))

    def handle_endtag(self, tag):
        if tag == "main":
            self.in_main = False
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

        pages = {}
        canonical_pages = set()
        page_links = {}
        metadata_urls = {}
        watch_url = f"{SITE}/watch/"
        for file in self.site_dir.rglob("index.html"):
            relative = file.relative_to(self.site_dir).as_posix().removesuffix("index.html")
            url = f"{SITE}/{relative}"
            page = PageMarkup()
            page.feed(file.read_text(encoding="utf-8"))
            pages[url] = page
        for url, page in pages.items():
            with self.subTest(url=url):
                page_links[url] = page.links
                for asset in page.assets:
                    if url in english_aliases:
                        self.assertEqual(urljoin(english_aliases[url], asset), urljoin(url, asset),
                                         f"Asset resolves differently from a redirected English URL: {asset}")
                    address = urlsplit(urljoin(url, asset))
                    if address.netloc == urlsplit(SITE).netloc and address.path.startswith("/img/"):
                        image = self.site_dir / address.path.lstrip("/")
                        self.assertTrue(image.is_file(), f"Missing screenshot: {asset}")
                        with image.open("rb") as source:
                            header = source.read(12)
                        self.assertEqual((header[:4], header[8:12]), (b"RIFF", b"WEBP"), f"Invalid WebP: {asset}")
                path = urlsplit(url).path
                canonical = SITE + CANONICAL_PATHS.get(path, path)
                self.assertEqual(page.canonicals, [canonical])
                if canonical == url:
                    canonical_pages.add(url)
                else:
                    self.assertIn(canonical, pages)
                    preferred = pages[canonical]
                    self.assertEqual(preferred.canonicals, [canonical])
                    self.assertTrue(page.language.startswith("en-") and preferred.language.startswith("en-"))
                    self.assertEqual((page.title, page.description, page.primary_text),
                                     (preferred.title, preferred.description, preferred.primary_text),
                                     "Regional canonical requires identical primary content")
                for field in PREVIEW_FIELDS:
                    values = page.preview.get(field, [])
                    self.assertTrue(len(values) == 1 and values[0], f"Expected one nonempty {field}")
                self.assertEqual(page.preview["og:url"], [canonical], "Share preview URL differs from canonical")
                self.assertFalse({"noindex", "none"}.intersection(page.robots))
                self.assertEqual(url in sitemap, url == canonical)
                language = page.language.strip().casefold()
                self.assertTrue(language, "Missing page language")
                for label, value in (("title", page.title), ("description", page.description)):
                    normalized = " ".join(value.split()).casefold()
                    self.assertTrue(normalized, f"Missing page {label}")
                    key = (language, label, normalized)
                    self.assertNotIn(key, metadata_urls, f"Duplicate {label} for {language}: {metadata_urls.get(key)}")
                    metadata_urls[key] = url

                entry = sitemap[canonical]
                alternates = alternate_links[canonical]
                self.assertCountEqual(page.alternates, alternates)
                self.assertEqual(len(alternates), len(dict(alternates)), "Duplicate hreflang code")
                self.assertIn("x-default", dict(alternates))
                self.assertIn(canonical, {target for _, target in alternates})
                for _, target in alternates:
                    self.assertIn(target, sitemap, "Hreflang must target a canonical sitemap URL")
                    self.assertEqual(pages[target].canonicals, [target], "Hreflang target must be self-canonical")
                    self.assertCountEqual(pages[target].alternates, alternates, "Unreciprocated alternate group")

                modified = entry.findtext(f"{SITEMAP_NS}lastmod")
                dates = [node["dateModified"] for node in page.structured_data
                         if node.get("url") == canonical and "dateModified" in node]
                self.assertEqual(dates, [modified] if modified else [])
                if modified:
                    self.assertEqual(date.fromisoformat(modified).isoformat(), modified)

                for node in page.structured_data:
                    if node.get("@type") == "Article" and isinstance(node.get("about"), dict):
                        self.assertNotEqual(node["about"].get("@type"), "SoftwareApplication",
                                            "Cutling software application markup belongs on the app homepage")
                    if node.get("@type") == "BreadcrumbList":
                        items = node["itemListElement"]
                        self.assertEqual(items[-1]["item"], canonical)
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
        self.assertSetEqual(canonical_pages, set(sitemap))
        self.assertTrue({SITE + path for path in CANONICAL_PATHS} <= set(pages), "Missing configured regional alternate")
        self.assertIn(watch_url, sitemap, "Sitemap needs the watch page")
        self.assertIn(watch_url, {urljoin(f"{SITE}/", link) for link in page_links[f"{SITE}/"]})
        host = urlsplit(SITE).netloc
        for url, hrefs in page_links.items():
            targets = (urlsplit(urljoin(url, href)) for href in hrefs)
            with self.subTest(url=url):
                self.assertFalse({target.path for target in targets if target.netloc == host} & alias_paths,
                                 "Link to a noncanonical English alias")


    def test_every_home_lists_the_kept_directories_as_plain_links(self):
        root = PageMarkup()
        root.feed((self.site_dir / "index.html").read_text(encoding="utf-8"))
        homes = ({urlsplit(href).path for _, href in root.alternates} | {"/"}
                 | {path for path in CANONICAL_PATHS if path.count("/") == 2})
        self.assertGreater(len(homes), 1, "Homes include canonical hreflang targets and regional aliases")
        for path in sorted(homes):
            with self.subTest(home=path):
                html = (self.site_dir / path.lstrip("/") / "index.html").read_text(encoding="utf-8")
                award_url = "https://macpip.com/awards/2026#aw-utilities"
                award_badge = "https://macpip.com/badge/cutling.svg"
                self.assertEqual(html.count(award_badge), 1, "Use one official MacPip award badge")
                self.assertRegex(
                    html,
                    r'<a class="hero-award" href="' + re.escape(award_url)
                    + r'"[^>]*>\s*<img src="' + re.escape(award_badge) + r'"[^>]*>'
                    + r'\s*<span>Best Utility · MacPip Awards 2026</span>\s*</a>',
                )
                self.assertLess(html.index('class="cta-row"'), html.index('class="hero-award"'))
                self.assertLess(html.index('class="hero-award"'), html.index('class="hero-media"'))
                strip = re.search(r'<div class="directory-badges">(.*?)</div></div>', html, re.S)
                self.assertTrue(strip, "Missing Listed-on strip")
                anchors = re.findall(r"<a [^>]*>", strip.group(1))
                hosts = [urlsplit(re.search(r'href="([^"]+)"', a).group(1)).hostname.removeprefix("www.") for a in anchors]
                self.assertCountEqual(hosts, LISTED_ON)
                for a, host in zip(anchors, hosts):
                    if host == "findly.tools":
                        self.assertIn('href="https://findly.tools/cutling?utm_source=cutling"', a)
                        rel = re.search(r'rel="([^"]+)"', a)
                        self.assertTrue(rel, "Findly badge link must be qualified")
                        self.assertTrue({"sponsored", "nofollow"} <= set(rel.group(1).split()))
                    else:
                        self.assertNotRegex(a, r'rel="[^"]*\b(nofollow|sponsored|ugc)\b', "Existing badge links must stay plain")

if __name__ == "__main__":
    PublishedPages.site_dir = Path(sys.argv.pop(1))
    unittest.main()
