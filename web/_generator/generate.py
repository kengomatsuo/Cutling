#!/usr/bin/env python3
"""
Static site generator for Cutling docs.

Generates localized HTML pages from templates + JSON translation files.
Localized pages use their lowercased locale codes. The canonical US
English pages live at the root, with redirects for their old locale paths.

Uses the repo-root locales.json as the single source of truth for all
supported locales.

Usage:
    python3 web/_generator/generate.py            # Build all languages
    python3 web/_generator/generate.py ja de-DE   # Build specific locales only
"""

import argparse
import html as html_lib
import json
import os
import re
import shutil
import subprocess
import sys
import unicodedata
from pathlib import Path

import ai_facts
import ai_files
import indexnow
import live
from live import LIVE_CAPS

SCRIPT_DIR = Path(__file__).parent
DOCS_DIR: Path
TEMPLATES_DIR = SCRIPT_DIR / "templates"
# Cloudflare Web Analytics for *.matsuokengo.com (one site, split by host); traffic.ts in claude-house-rules reads it.
CF_BEACON = '<script defer src="https://static.cloudflareinsights.com/beacon.min.js" data-cf-beacon=\'{"token": "ca9784aea0cc4bf699f79f2ac42e5e31"}\'></script>'
TRANSLATIONS_DIR = SCRIPT_DIR / "translations"

# Find locales.json: check two levels up (web/_generator/ layout) then one level up (legacy)
_repo_root_candidates = [SCRIPT_DIR.parent.parent, SCRIPT_DIR.parent]
REPO_ROOT = next((p for p in _repo_root_candidates if (p / "locales.json").exists()), SCRIPT_DIR.parent)
LOCALES_FILE = REPO_ROOT / "locales.json"

DEFAULT_LOCALE = "en-US"
CANONICAL_PATHS = json.loads((SCRIPT_DIR / "canonical-locales.json").read_text(encoding="utf-8"))
FILM_POSTER = "/film/poster-{language}.avif"
FILM_SOURCE = "/film/cutling-{language}.mp4"
FILM_CAPTIONS = "/film/cutling-en.vtt"

# Directory badges appear on each localized homepage for publisher verification.
# Reciprocal placement links carry sponsored nofollow to identify the exchange.
DIRECTORY_BADGES = [
    '<a href="https://www.producthunt.com/products/cutling?embed=true&amp;utm_source=badge-featured&amp;utm_medium=badge&amp;utm_campaign=badge-cutling" target="_blank" rel="noopener noreferrer"><img alt="Cutling on Product Hunt" width="250" height="54" src="https://api.producthunt.com/widgets/embed-image/v1/featured.svg?post_id=1310871&amp;theme=light"></a>',
    '<a href="https://nativeshelf.com/cutling?ref=badge" target="_blank" title="Featured on NativeShelf.com" rel="sponsored nofollow"><img src="https://nativeshelf.com/badge/dark.png?v=6" alt="Featured on NativeShelf.com" width="232" height="68" /></a>',
    '<a href="https://macpip.com/apps/cutling?ref=badge"><img src="https://macpip.com/badge/cutling.svg" width="214" height="58" alt="Cutling, Best Utility winner at the MacPip Awards 2026"></a>',
    '<a href="https://macbase.app/apps/cutling?ref=badge" target="_blank" rel="noopener sponsored nofollow"><img src="https://macbase.app/badge/featured-on-macbase.svg" width="313" height="100" alt="Cutling is featured on MacBase" style="height:44px;width:auto"></a>',
    '<a href="https://macbrowse.com" rel="sponsored nofollow"><img src="https://macbrowse.com/badge/listed-light.svg" width="220" height="48" alt="Listed on Mac Browse"></a>',
    '<a href="https://macappindex.com/apps/cutling?ref=badge" target="_blank" title="Cutling on Mac App Index"><img src="https://macappindex.com/apps/cutling/badge.svg?theme=light&height=56" alt="Cutling on Mac App Index" width="224" height="56" /></a>',
    '<a href="https://macnative.io/apps/cutling?utm_source=macnative-badge&utm_medium=referral" target="_blank" rel="noopener sponsored nofollow"><img src="https://macnative.io/badge?kind=listed&theme=light&slug=cutling" alt="Listed on MacNative" width="212" height="58" /></a>',
    '<a href="https://ipip.fyi/apps/cutling?ref=badge"><img src="https://ipip.fyi/badge/cutling.svg" alt="Cutling on iPip" width="220" height="56"></a>',
    '<a href="https://postyourstartup.com/startup/cutling?ref=badge" target="_blank" rel="sponsored nofollow"><img src="https://postyourstartup.com/api/badge/cutling?theme=light" alt="Featured on PostYourStartup" width="212" height="55" /></a>',
    '<a href="https://ailaun.ch/projects/cutling?utm_source=badge" target="_blank" rel="noopener noreferrer sponsored nofollow"><img src="https://ailaun.ch/ailaunch/images/badges/featured-on-light.svg" width="150" height="44" alt="Featured on AI Launch" style="height:44px;width:auto"/></a>',
    '<a href="https://www.nxgntools.com/tools/cutling?utm_source=cutling" target="_blank" rel="noopener" style="display: inline-block; width: auto;"><img src="https://www.nxgntools.com/api/embed/cutling?type=FIND_US_ON" width="260" height="48" alt="Find us on NxGn Tools" style="height: 48px; width: auto;" /></a>',
    '<a href="https://dodolaunch.com/p/cutling?ref=badge" target="_blank" rel="sponsored nofollow"><img src="https://dodolaunch.com/badge/cutling?theme=light" alt="Cutling on DodoLaunch" width="250" height="54" /></a>',
    '<a href="https://alternativeto.net/software/cutling/about/?utm_source=badge&utm_medium=referral" target="_blank"><img src="https://alternativeto.net/static/badges/badge-compact-color.svg" alt="Cutling | AlternativeTo" width="173" height="56" style="width:173px;height:56px" /></a>',
    '<a href="https://indieappcatalog.com/app/5527"><img src="https://indieappcatalog.com/badge/listed-on-indie-app-catalog-black.svg" alt="Listed on Indie App Catalog" width="183" height="40"></a>',
    '<a href="https://twelve.tools" target="_blank" rel="sponsored nofollow"><img src="https://twelve.tools/badge1-light.svg" alt="Featured on Twelve Tools" width="200" height="54"></a>',
    '<a href="https://hauntboard.com/products/cutling" target="_blank" rel="sponsored nofollow"><img src="https://hauntboard.com/badges/cutling.svg?style=found&theme=light" alt="Found on Hauntboard" width="245" height="54" /></a>',
    '<a href="https://neeed.directory/products/cutling?utm_source=cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://neeed.directory/badges/neeed-badge-light.svg" alt="Featured on neeed.directory" width="139" height="44" /></a>',
    '<a href="https://productwatch.io/products/cutling?utm_source=badge" target="_blank" rel="sponsored nofollow"><img src="https://productwatch.io/backend/api/v1/badge/featured?productId=15e303a6-81c2-41a0-ada6-def70408f32a&darkMode=false" width="260" height="54" alt="Cutling on ProductWatch" style="max-width:250px;height:auto" /></a>',
    '<a href="https://startupfa.me/s/cutling?utm_source=cutling.matsuokengo.com" target="_blank" rel="sponsored nofollow"><img src="https://startupfa.me/badges/featured-badge-small.webp" alt="Cutling - Featured on Startup Fame" width="655" height="105" /></a>',
    '<a href="https://findly.tools/cutling?utm_source=cutling" target="_blank" rel="noopener noreferrer sponsored nofollow"><img src="https://findly.tools/badges/findly-tools-badge-light.svg" alt="Featured on Findly.tools" width="139" height="44" /></a>',
    '<a href="https://www.scrolllaunch.com/products/cutling?ref=badge" target="_blank" rel="noopener sponsored nofollow"><img src="https://www.scrolllaunch.com/api/badge/cutling?variant=launched&theme=light" alt="Cutling - Featured on ScrollLaunch" width="188" height="48" /></a>',
    '<a href="https://queststack.io/" title="Featured on QuestStack" target="_blank" rel="noopener sponsored nofollow"><img src="https://queststack.io/badge/queststack-ember.svg" alt="Featured on QuestStack" width="226" height="57" /></a>',
    '<a href="https://bricklaun.ch/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://bricklaun.ch/badge/brick-launch-badge-a-light.svg" alt="Featured on Brick Launch" width="176" height="54" /></a>',
    '<a href="https://daniellaunches.com" target="_blank" rel="sponsored nofollow"><img src="https://daniellaunches.com/badge.svg" alt="Featured on DanielLaunches" width="200" height="44" /></a>',
    '<a href="https://swipetolaunch.com/p/cutling?ref=badge" target="_blank" rel="noopener sponsored nofollow"><img src="https://swipetolaunch.com/api/badge/cutling" alt="Featured on SwipeToLaunch" width="220" height="48" /></a>',
    '<a href="https://saasbison.com" target="_blank" rel="sponsored nofollow"><img src="https://saasbison.com/badge.png" alt="Featured on SaaSBison" width="834" height="226" /></a>',
    '<a href="https://dododirectory.com" target="_blank" rel="sponsored nofollow"><img src="https://dododirectory.com/badge-light.png" alt="Featured on DodoDirectory" width="834" height="226" /></a>',
    '<a href="https://sumodir.com" target="_blank" rel="sponsored nofollow"><img src="https://sumodir.com/badge.png" alt="Featured on SumoDir" width="834" height="226" /></a>',
    '<a href="https://easylaunch.dev/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://easylaunch.dev/badge/easylaunch-badge-light.svg" alt="Featured on EasyLaunch" width="188" height="56" /></a>',
    '<a href="https://wallof.tools/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://wallof.tools/badge/toolwall-badge-light.svg" alt="Featured on Wall of Tools" width="188" height="56" /></a>',
    '<a href="https://launchstreak.dev/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://launchstreak.dev/badge/launch-streak-badge-light.svg" alt="Launched on Launch Streak" width="248" height="68" /></a>',
    '<a href="https://skylaun.ch/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://skylaun.ch/badge/skylaunch-badge-light.svg" alt="Featured on Sky Launch" width="188" height="56" /></a>',
    '<a href="https://fastlaunch.dev/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://fastlaunch.dev/badge/fastlaunch-badge-light.svg" alt="Featured on Fast Launch" width="188" height="56" /></a>',
    '<a href="https://lemonlaunch.dev/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://lemonlaunch.dev/badge/lemonlaunch-badge-light.svg" alt="Featured on LemonLaunch" width="188" height="56" /></a>',
    '<a href="https://tool-list.dev/productivity/cutling" target="_blank" rel="noopener sponsored nofollow"><img src="https://tool-list.dev/badge/toolwall-badge-light.svg" alt="Featured on Tool List" width="188" height="56" /></a>',
    '<a href="https://ailaunch.space/" target="_blank" rel="noopener noreferrer sponsored nofollow"><img src="https://ailaunch.space/assets/badges/featured.svg" alt="Featured on AILaunchSpace" width="225" height="61" /></a>',
    '<a href="https://indielaunch.dev/?ref=badge" target="_blank" rel="noopener sponsored nofollow"><img src="https://indielaunch.dev/badges/indielaunch-light.svg" alt="Featured on IndieLaunch" width="200" height="54" /></a>',
    '<a href="https://indielineup.com/product/cutling?ref=badge" rel="sponsored nofollow"><img src="https://indielineup.com/badge/cutling.svg" alt="Featured on IndieLineup" width="182" height="46"></a>',
    '<a href="https://saaslineup.com/product/cutling?ref=badge" rel="sponsored nofollow"><img src="https://saaslineup.com/badge/cutling.svg" alt="Featured on SaaSLineup" width="182" height="46"></a>',
    '<a href="https://themicrosaasdir.com/product/cutling?ref=badge" rel="sponsored nofollow"><img src="https://themicrosaasdir.com/badge/cutling.svg" alt="Featured on TheMicroSaaSDir" width="182" height="46"></a>',
    '<a href="https://thesaasdir.com/product/cutling?ref=badge" rel="sponsored nofollow"><img src="https://thesaasdir.com/badge/cutling.svg" alt="Featured on TheSaaSDir" width="182" height="46"></a>',
    '<a href="https://letslaunch.today/product/cutling" target="_blank" rel="sponsored nofollow"><img src="https://letslaunch.today/badge/cutling.svg" alt="Cutling on LetsLaunch" width="250" height="54" /></a>',
    '<a href="https://toolcurio.com" target="_blank" rel="sponsored nofollow"><img src="https://toolcurio.com/badge-light.png" alt="Featured on Toolcurio" width="200" height="54" /></a>',
    '<a href="https://postmake.io" target="_blank" rel="noopener sponsored nofollow"><img src="https://postmake.io/postmake_badge_light.png" alt="Featured on the Postmake directory" width="606" height="192" /></a>',
    '<a href="https://hotools.com/" title="HoTools - Online Tools Directory" rel="sponsored nofollow">HoTools</a>',
    '<a href="https://webspot.app" target="_blank" rel="noopener noreferrer sponsored nofollow"><img src="https://webspot.app/featured-light.svg" width="152" height="44" alt="Featured on Webspot" style="height:54px;width:auto" /></a>',
    '<a href="https://gets.tools" target="_blank" rel="noopener noreferrer sponsored nofollow"><img src="https://gets.tools/badge/badge_light.svg" alt="Featured on Gets.Tools" width="125" height="44" /></a>',
    '<a href="https://www.productlaunchify.com/projects/cutling" target="_blank" rel="noopener noreferrer sponsored nofollow" title="Featured on Product Launchify"><img src="https://www.productlaunchify.com/images/badges/powered-by-light.svg" alt="Featured on Product Launchify" width="231" height="55" /></a>',
    '<a href="https://www.pavelaunch.com/p/17495a35-3563-43b5-b059-a2ac29560c9c" target="_blank" rel="noopener sponsored nofollow"><img src="https://www.pavelaunch.com/api/embed?type=featured&amp;theme=light" alt="On PaveLaunch" width="200" height="54" /></a>',
]
BADGE_STRIP = ('<div class="listed-on"><p class="listed-on-label">Listed on</p><div class="directory-badges">'
               + "".join(DIRECTORY_BADGES) + "</div></div>")

# The caps and features of the Cutling version live on the App Store: live.py, shared with ai_facts.py.

TRANSLATION_ALIASES = {
    "no": "nb",
}

TEMPLATES = [
    "index.html",
    "mac/index.html",
    "download/index.html",
    "faq/index.html",
    "support/index.html",
    "privacy/index.html",
    "terms/index.html",
]


def load_json(path):
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def load_locales():
    return load_json(LOCALES_FILE)


def web_code(locale_code):
    """Lowercase locale code for use in URL paths."""
    return locale_code.lower()


def fill_caps(translation):
    """Writes LIVE_CAPS into a locale's copy, grouped the way that locale writes 10,000 (10,000, 10.000, 10 000 or 10000)."""
    written = re.search(r"10([.,\s٬]?)[0٠۰]{3}", translation.get("faq_a6", ""))
    separator = written.group(1) if written else ","
    filled = {}
    for key, value in translation.items():
        if isinstance(value, str):
            value = value.replace("{{IOS_MINIMUM}}", live.IOS_MINIMUM)
            for token, cap in LIVE_CAPS.items():
                value = value.replace("{{" + token + "}}", f"{cap:,}".replace(",", separator))
        filled[key] = value
    return filled


def load_translation_file(path):
    return live.apply_keys(fill_caps(load_json(path)))


def resolve_translation(locale_code):
    """Load a translation file and report whether it came from a fallback."""
    # Exact match (e.g. en-AU.json, zh-Hans.json)
    path = TRANSLATIONS_DIR / f"{locale_code}.json"
    if path.exists():
        return load_translation_file(path), "exact"

    # Base language fallback (e.g. ar-SA -> ar, de-DE -> de)
    base = locale_code.split("-")[0]
    fallback = TRANSLATIONS_DIR / f"{base}.json"
    if fallback.exists():
        print(f"  Fallback: {locale_code} -> {base}")
        return load_translation_file(fallback), f"fallback:{base}"

    # Alias fallback (e.g. no -> nb)
    alias = TRANSLATION_ALIASES.get(locale_code) or TRANSLATION_ALIASES.get(base)
    if alias:
        alias_path = TRANSLATIONS_DIR / f"{alias}.json"
        if alias_path.exists():
            print(f"  Alias: {locale_code} -> {alias}")
            return load_translation_file(alias_path), f"alias:{alias}"

    return None, None


def load_translation(locale_code):
    """Load a translation file, with fallback to base language and aliases."""
    translation, _ = resolve_translation(locale_code)
    return translation


def compute_root(template_depth):
    """Path from a localized page to the site root."""
    return "/".join([".."] * (template_depth + 1))


def compute_lang_prefix(template_depth):
    """Path from output file to language root (for same-language links)."""
    return "/".join([".."] * template_depth) if template_depth > 0 else "."


def build_language_picker(locales, available_codes, current_code, template_rel):
    """Generate the <li> HTML for the language picker dropdown."""

    current_name = current_code
    for loc in locales:
        if loc["code"] == current_code:
            current_name = loc["name"]
            break

    links = []
    for loc in locales:
        code = loc["code"]
        if code not in available_codes:
            continue
        name = loc["name"]
        href = page_url(code, template_rel).removeprefix(SITE)

        active = ' class="active"' if code == current_code else ""
        links.append(f'                        <li><a href="{href}"{active}>{name}</a></li>')

    links_html = "\n".join(links)
    return (
        f'<li class="lang-picker">\n'
        f'                <details class="lang-dropdown-wrapper">\n'
        f'                    <summary>{current_name}</summary>\n'
        f'                    <ul class="lang-dropdown">\n'
        f'{links_html}\n'
        f'                    </ul>\n'
        f'                </details>\n'
        f'            </li>'
    )


def validate_translation(locale_code, translation, reference_keys):
    """Print missing and extra keys compared to en.json."""
    trans_keys = {k for k in translation if not k.startswith("_")}
    ref_keys = {k for k in reference_keys if not k.startswith("_")}

    missing = ref_keys - trans_keys
    extra = trans_keys - ref_keys

    if missing:
        print(f"  Missing keys for {locale_code} ({len(missing)}):")
        for key in sorted(missing):
            print(f"    - {key}")
    if extra:
        sample = ", ".join(sorted(extra)[:5])
        suffix = "..." if len(extra) > 5 else ""
        print(f"  WARNING: {locale_code} has {len(extra)} extra keys: {sample}{suffix}")


def report_translation_status(locale_code, translation, source):
    """Print whether a locale is missing an exact translation file."""
    exact_path = TRANSLATIONS_DIR / f"{locale_code}.json"
    if source != "exact":
        if exact_path.exists():
            return
        print(f"  MISSING TRANSLATION FILE: {locale_code}.json -> using {source}")
    elif not exact_path.exists():
        print(f"  MISSING TRANSLATION FILE: {locale_code}.json")


# The stylesheet is inlined into every page's head: at about 5 KB gzipped it costs less than the round
# trip a <link> makes the first paint wait for. style.css still ships for 404.html and older caches.
INLINE_CSS = re.sub(r"\s*\n\s*", "\n", re.sub(r"/\*.*?\*/", "", (SCRIPT_DIR.parent / "style.css").read_text(encoding="utf-8"), flags=re.S)).strip()


def speed_up(html, root):
    """Head and image delivery shared by every generated page: the stylesheet inline, the app icon at
    192 px instead of the 512 px PNG, and third-party footer badges loaded only when scrolled near."""
    html = re.sub(r'<link rel="stylesheet" href="[^"]*/style\.css">', lambda _: f"<style>{INLINE_CSS}</style>", html, count=1)
    html = re.sub(r'(<img [^>]*src=")' + re.escape(root) + r'/icon\.png"', r"\1" + root + '/icon-192.webp"', html)
    return html


def lazy(markup):
    """Below-the-fold images from other sites never compete with the first paint."""
    return markup.replace("<img ", '<img loading="lazy" decoding="async" ')


def film_player(language, title):
    poster = FILM_POSTER.format(language=language)
    source = FILM_SOURCE.format(language=language)
    captions = f'<track kind="captions" src="{FILM_CAPTIONS}" srclang="en" label="English">' if language == "en" else ""
    return (f'<video class="film-video" controls playsinline preload="none" aria-label="{esc_attr(title)}" '
            f'poster="{poster}" width="1920" height="1080" src="{source}">{captions}</video>')


def generate_page(template_content, translation, en_translation, locale_code, is_rtl, root, lang_prefix, picker_html, template_rel):
    """Replace all placeholders in a template with translated values."""
    html = live.apply_blocks(template_content)

    campaign = page_campaign(template_rel)
    html = html.replace("{{STORE_IOS}}", esc_attr(store_url(campaign)))
    html = html.replace("{{STORE_MAC}}", esc_attr(store_url(campaign if campaign == "web-mac" else campaign + "-mac", mac=True)))

    html = html.replace("{{IMG}}", f"{root}/img/{web_code(locale_code)}")
    html = html.replace("{{ROOT}}", root)
    html = html.replace("{{LANG_PREFIX}}", lang_prefix)
    html = html.replace("{{LANG_CODE}}", locale_code)
    html = html.replace("{{DIR_ATTR}}", ' dir="rtl"' if is_rtl else "")
    html = html.replace("{{LANGUAGE_PICKER}}", picker_html)
    if "{{FILM}}" in html:
        language = locale_code.split("-")[0]
        film = ""
        if language in ("en", "id", "ja"):
            link = '<p><a href="/watch/">Watch with a transcript</a></p>' if language == "en" else ""
            film = f'<section class="film">{film_player(language, translation["hero_title"])}{link}</section>'
        html = html.replace("{{FILM}}", film)
    html = html.replace("</head>", f'    <script src="{root}/store-source.js" defer></script>\n</head>', 1)
    html = html.replace("</head>", f"    {CF_BEACON}\n</head>", 1)
    html = html.replace("{{DIRECTORY_BADGES}}", "")

    for key in en_translation:
        if key.startswith("_"):
            continue
        placeholder = "{{" + key + "}}"
        if placeholder in html:
            value = translation.get(key, en_translation[key]).replace('href="../', f'href="{lang_prefix}/')
            html = html.replace(placeholder, value)

    return speed_up(html, root)


def clean_generated(locales):
    """Remove previously generated language subdirectories."""
    for loc in locales:
        lang_dir = DOCS_DIR / web_code(loc["code"])
        if lang_dir.exists():
            shutil.rmtree(lang_dir)
            print(f"  Cleaned: {lang_dir.name}/")

    # Folders that should never be deleted
    protected_names = {
        "_generator", "img", "faq", "support", "privacy", "mac", "download", "terms",
        ".git", ".claude", "Cutling.xcodeproj"
    }

    # Also clean old-style directories (pre-migration short codes)
    for entry in DOCS_DIR.iterdir():
        if not entry.is_dir():
            continue
        name = entry.name
        if name in protected_names or name.startswith("."):
            continue
        current_web_codes = {web_code(loc["code"]) for loc in locales}
        # Only a folder named like a language code is an old locale's: hand-made folders (film/, the explainer films) stay.
        if name not in current_web_codes and re.fullmatch(r"[a-z]{2,3}(-[a-z]{2,4})?", name) and name not in ("img", "mac"):
            shutil.rmtree(entry)
            print(f"  Cleaned (legacy): {name}/")


ROOT_REDIRECT_TEMPLATE = """<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="color-scheme" content="dark light">
    <link rel="icon" type="image/x-icon" href="{router_path}favicon.ico">
    <style>
        html, body {{ margin: 0; padding: 0; min-height: 100vh; }}
        body {{ background: #fafafa; }}
        @media (prefers-color-scheme: dark) {{ body {{ background: #1c1c1e; }} }}
    </style>
</head>
<body>
    <script src="{router_path}locale-router.js"></script>
</body>
</html>"""


def generate_root_redirect_pages():
    """Generate 404.html; the root pages themselves are the English pages (see main)."""
    # 404.html: GitHub Pages serves this for any unmatched URL.
    # fuzzy-redirect.js handles typos and aliases before falling back to locale preference.
    html_404 = ROOT_REDIRECT_TEMPLATE.format(router_path="./").replace(
        "locale-router.js", "fuzzy-redirect.js"
    )
    out_path = DOCS_DIR / "404.html"
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(html_404)
    print("  Generated 404.html")


SITE = "https://cutling.matsuokengo.com"
# IndexNow keys are public by design: <key>.txt at the site root proves ownership.
INDEXNOW_KEY = "c27785c94a2066218caa0af8c11655f9"
# English-only pages: not translated, hreflang "en" and x-default only, each linked from every English
# footer. One per search intent; each template is templates/<slug>/index.html, and every rival fact in
# it names the page it was read from and the date (the HTML comment at the top of the template).
# campaign is the App Store ct= of the page's buttons (30 characters at most, "-mac" added for the Mac).
GUIDE_PAGES = [
    {"slug": "watch", "path": "watch/", "link": "Video walkthrough", "campaign": "web-watch", "type": "WebPage",
     "published": "2026-12-22", "crumb": "Video walkthrough", "title": "Paste saved text with Cutling",
     "description": ("Watch how to save an address once and paste it from the Cutling keyboard on iPhone or iPad. "
                     "The walkthrough also shows how to find saved snippets on Mac."),
     "video_date": "2026-11-10T01:29:35Z", "video_duration": "PT1M49S"},
    {"slug": "compare", "link": "Compare", "campaign": "web-compare", "type": "WebPage",
     "published": "2026-11-07", "crumb": "Compare",
     "title": "Cutling vs Paste, Clipboard++ and iOS text replacement",
     "description": ("How Cutling compares with Paste, Clipboard++, iOS text replacement and Universal Clipboard: "
                     "price model, keyboard, Mac, sync and what each privacy label says.")},
    {"slug": "paste-alternative", "link": "Paste alternative", "campaign": "web-paste-alt", "type": "Article",
     "published": "2026-11-20", "crumb": "Paste alternative",
     "title": "Paste alternative you pay for once: Cutling vs Paste",
     "description": ("Paste starts at $3.99 a month. Cutling is US $4.99 once for iPhone, iPad, and Mac." if live.is_live("paid") else
                     "Paste starts at $3.99 a month. Cutling is free for five saved snippets; US $4.99 once unlocks more on "
                     "iPhone, iPad, and Mac.")},
    {"slug": "iphone-keyboard-address-bank-details", "link": "Address and bank details keyboard",
     "campaign": "web-keyboard-howto", "type": "Article", "published": "2026-11-20",
     "crumb": "Address and bank details keyboard",
     "title": "Paste your address and bank details from the iPhone keyboard",
     "description": ("Use the iPhone keyboard for addresses, bank details, and saved replies. Set up Cutling and learn "
                     "when to use Text Replacement or paste a formatted signature.")},
    {"slug": "best-snippet-keyboards-iphone", "link": "Snippet keyboards compared",
     "campaign": "web-snippet-keyboards", "type": "Article", "published": "2026-11-20",
     "crumb": "Snippet keyboards compared",
     "title": "Best snippet keyboards for iPhone without a subscription",
     "description": ("Eight snippet keyboards and text expanders for iPhone and iPad you can use without "
                     "subscribing, with prices, free limits, Full Access and sync read from each App Store listing.")},
    {"slug": "best-clipboard-managers-mac-iphone", "link": "Mac clipboard managers",
     "campaign": "web-mac-clipboards", "type": "Article", "published": "2026-11-20",
     "crumb": "Mac clipboard managers",
     "title": "Best clipboard managers for Mac that sync with iPhone",
     "description": ("Paste, PastePal, Cutling, Raycast, Maccy and ClipBook: which keep your clipboard history "
                     "or snippets in step with an iPhone, what each costs, and what macOS does on its own.")},
    {"slug": "back-up-iphone-text-replacements", "link": "Back up text replacements",
     "campaign": "web-textrep-backup", "type": "Article", "published": "2026-11-29",
     "crumb": "Back up text replacements",
     "title": "Back up iPhone text replacements, with or without a Mac",
     "description": ("An iPhone has no export for Text Replacement. How to keep a copy from a Mac, in a note, or in "
                     "one tap on the iPhone, and what to do if yours vanished.")},
    {"slug": "iphone-clipboard-history", "link": "iPhone clipboard history",
     "campaign": "web-iphone-clipboard", "type": "Article", "published": "2026-12-24",
     "crumb": "iPhone clipboard history", "title": "Where is the clipboard on iPhone?",
     "description": ("See what you just copied on iPhone, find text after the next copy replaces it, "
                     "and save addresses or replies you want to paste again.")},
    {"slug": "android-to-iphone-clipboard", "link": "Clipboard after Android",
     "campaign": "web-android-switch", "type": "Article", "published": "2026-11-29",
     "crumb": "Android to iPhone clipboard",
     "title": "Android to iPhone: where did my clipboard history go?",
     "description": ("An iPhone keeps only the last thing you copied. Where your Gboard and Samsung clips went, how to "
                     "bring pinned ones across, and how to keep them one tap away.")},
    {"slug": "mercari-teikeibun", "locale": "ja", "link": "メルカリの定型文",
     "campaign": "web-ja-mercari", "type": "Article", "published": "2026-11-29",
     "crumb": "メルカリの定型文",
     "title": "メルカリの定型文 例文集｜タップでコピーしてそのまま使える",
     "description": ("商品説明、値下げ交渉への返信、購入のお礼、発送連絡、受取評価のお願い、評価コメントまで。"
                     "メルカリで使う定型文を場面ごとにまとめ、タップひとつでコピーできるようにしました。")},
]
# Layout the guide pages need beyond style.css: numbered steps, smaller tables, sub-headings, one-tap phrases.
GUIDE_CSS = """<style>
        .section ol { padding-inline-start: 22px; margin-bottom: 16px; }
        .section ol li { font-size: 15px; color: var(--ink-2); margin-bottom: 8px; padding-inline-start: 4px; }
        .section h3 { font-size: 16px; font-weight: 600; color: var(--ink); margin: 24px 0 8px; }
        .compare.compare-narrow { min-width: 620px; }
        .container-compare .faq-item { max-width: 640px; margin-inline: auto; }
        [hidden] { display: none !important; }
        .phrase-list { display: grid; gap: 12px; margin: 12px 0 20px; }
        .phrase { display: flex; align-items: flex-start; gap: 12px; padding: 14px 14px 14px 16px;
                  border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); }
        .phrase-text { flex: 1; margin: 0; white-space: pre-wrap; font-size: 15px; line-height: 1.6; color: var(--ink); }
        .phrase-copy { flex: none; min-width: 72px; min-height: 44px; padding: 0 14px; border: 0; border-radius: 999px;
                       font: inherit; font-size: 14px; font-weight: 600; cursor: pointer;
                       background: var(--accent); color: var(--on-accent); }
        .phrase-copy:hover { background: var(--accent-hover); }
        .phrase-copy.is-copied { background: var(--tint); color: var(--accent); }
        @media (max-width: 480px) { .phrase { flex-direction: column; } .phrase-copy { align-self: stretch; } }
    </style>"""
APP_ID = "6759476314"
PROVIDER_TOKEN = "127609326"  # the developer account's pt=, the same on every campaign link


def store_url(campaign, mac=False):
    """Apple's campaign link, so App Store Connect counts views and downloads per campaign (ct, 30 chars at most).
    mt=12 and platform=mac open the Mac listing; mt=8 the iPhone and iPad one."""
    assert len(campaign) <= 30, campaign
    tail = "&mt=12&platform=mac" if mac else "&mt=8"
    return f"https://apps.apple.com/app/apple-store/id{APP_ID}?pt={PROVIDER_TOKEN}&ct={campaign}{tail}"


def page_campaign(template_rel):
    """One campaign per page: web-home, web-download, web-mac; a guide page names its own."""
    slug = template_rel.removesuffix("index.html").strip("/")
    page = next((p for p in GUIDE_PAGES if p["slug"] == slug), None)
    return page["campaign"] if page else "web-" + (slug or "home")


def guide_locale(page):
    return page.get("locale", DEFAULT_LOCALE)


def guide_path(page):
    return page.get("path", f"{web_code(guide_locale(page))}/{page['slug']}/")


def guide_links(indent, locale=DEFAULT_LOCALE):
    """The footer links to every guide page written in this locale, one <li> each."""
    return "\n".join(f'{indent}<li><a href="/{guide_path(p)}">{p["link"]}</a></li>'
                     for p in GUIDE_PAGES if guide_locale(p) == locale)


# Each .phrase-copy button copies its .phrase-text, line breaks kept and source indentation dropped.
PHRASE_COPY_JS = """<script>document.addEventListener('click',function(e){var b=e.target.closest('.phrase-copy');if(!b)return;
var t=b.parentNode.querySelector('.phrase-text').textContent.split('\\n').map(function(l){return l.trim()}).join('\\n').trim(),
label=b.dataset.label||(b.dataset.label=b.textContent),done=document.documentElement.lang.indexOf('ja')===0?'コピーしました':'Copied';
function ok(){b.textContent=done;b.classList.add('is-copied');setTimeout(function(){b.textContent=label;b.classList.remove('is-copied')},1600)}
function old(){var a=document.createElement('textarea');a.value=t;a.setAttribute('readonly','');a.style.position='fixed';a.style.opacity='0';
document.body.appendChild(a);a.select();try{document.execCommand('copy');ok()}catch(_){}a.remove()}
navigator.clipboard&&navigator.clipboard.writeText?navigator.clipboard.writeText(t).then(ok,old):old()})</script>"""


METADATA_DIR = REPO_ROOT / "fastlane" / "metadata"

# hreflang takes ISO 639-1 language codes (Google: localized-versions). Filipino has
# no 639-1 code of its own; Tagalog's "tl" is the one Google accepts.
HREFLANG_OVERRIDES = {"fil": "tl"}

# Each page's description is built from that page's own translated text, so every
# language gets a unique one (Google's snippet guidelines; Bing flags pages without).
DESCRIPTION_KEYS = {
    "index.html": ["pain1_a"],
    "mac/index.html": ["mac_hero_subtitle"],
    "support/index.html": ["support_subtitle", "faq_q2", "faq_q3", "faq_q5"],
    "faq/index.html": ["faq_q1", "faq_q7", "faq_q13", "faq_q15", "faq_q8", "faq_q6"],
    "download/index.html": ["download_ios_desc", "download_mac_desc"],
    "privacy/index.html": ["privacy_summary", "privacy_collection_text"],
    "terms/index.html": ["terms_intro", "terms_payment_text"],
}
TITLE_KEYS = {
    "mac/index.html": "page_title_mac", "support/index.html": "page_title_support",
    "faq/index.html": "page_title_faq", "download/index.html": "page_title_download",
    "privacy/index.html": "page_title_privacy", "terms/index.html": "page_title_terms",
}
FAQ_PAIRS = [f"faq_{n}" for n in (1, 2, 3, 4, 5, 6, 7, 10, 12, 13, 14, 15, 11, 8, 9)]


def plain(value):
    """Translated HTML as plain text, with Cutling's caps filled."""
    text = html_lib.unescape(re.sub(r"<[^>]+>", "", value or ""))
    return re.sub(r"\s+", " ", text).strip()


def text_width(text):
    """Characters as a results page lays them out: CJK and full-width count twice."""
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text)


def page_description(translation, keys, limit=160, most=200):
    """Whole sentences from the given keys: as many as fit in limit, and a short
    first pass may take one more sentence up to most (widths, CJK counted twice)."""
    sentences = [x for key in keys
                 for x in re.split(r"(?<=[.!?。！？])\s*", plain(translation.get(key, ""))) if x]
    out = ""
    for sentence in sentences:
        cjk = re.match(r"[\u3000-\u9fff]", sentence)
        joined = out + sentence if cjk or not out else f"{out} {sentence}"
        if out and text_width(joined) > (most if text_width(out) < 100 else limit):
            break
        out = joined
    return out


def sub_page_title(code, template_rel, translation):
    title = plain(translation.get(TITLE_KEYS[template_rel], ""))
    if template_rel == "mac/index.html":
        subtitle = plain(translation["mac_history_title"])
    else:
        subtitle = store_text(code, "subtitle") or store_text(DEFAULT_LOCALE, "subtitle")
    return f"{title} - {subtitle}" if subtitle and subtitle not in title else title


def hreflang(code):
    return HREFLANG_OVERRIDES.get(code, code)


def page_url(code, template_rel):
    # The primary US English pages are canonical at the site root.
    page_dir = os.path.dirname(template_rel)
    base = f"{SITE}/" if code == DEFAULT_LOCALE else f"{SITE}/{web_code(code)}/"
    return base + (f"{page_dir}/" if page_dir else "")


def canonical_url(code, template_rel):
    path = page_url(code, template_rel).removeprefix(SITE)
    return SITE + CANONICAL_PATHS.get(path, path)


def store_text(code, field):
    """A field of the App Store listing for this locale, already written per language."""
    path = METADATA_DIR / code / f"{field}.txt"
    return path.read_text(encoding="utf-8").strip() if path.exists() else ""


def live_price():
    """The US App Store price, read at build time so the structured data never goes stale."""
    import urllib.request
    try:
        with urllib.request.urlopen(f"https://itunes.apple.com/lookup?id={APP_ID}&country=us", timeout=15) as r:
            result = json.load(r)["results"][0]
        return f'{result["price"]:.2f}', result["currency"]
    except Exception as e:  # offline build: leave the offer out instead of guessing a price
        print(f"  WARNING: no live price ({e}); structured data ships without an offer")
        return None, None


def esc_attr(value):
    return (value.replace("&", "&amp;").replace('"', "&quot;")
            .replace("<", "&lt;").replace(">", "&gt;"))


def head_tags(code, template_rel, translation, available_codes, locales, price, title):
    """Canonical, hreflang set, description, Open Graph and, on home pages, JSON-LD."""
    canonical = canonical_url(code, template_rel)
    tags = [f'<link rel="canonical" href="{canonical}">']
    for loc in locales:
        if loc["code"] in available_codes:
            tags.append(f'<link rel="alternate" hreflang="{hreflang(loc["code"])}" href="{page_url(loc["code"], template_rel)}">')
    tags.append(f'<link rel="alternate" hreflang="x-default" href="{page_url(DEFAULT_LOCALE, template_rel)}">')

    is_home = template_rel == "index.html"
    description = page_description(translation, DESCRIPTION_KEYS.get(template_rel, ()))
    if description:
        tags.append(f'<meta name="description" content="{esc_attr(description)}">')

    tags += [
        '<meta property="og:type" content="website">',
        f'<meta property="og:title" content="{esc_attr(title)}">',
        '<meta property="og:site_name" content="Cutling">',
        f'<meta property="og:url" content="{canonical}">',
        f'<meta property="og:image" content="{SITE}/og.png">',
        '<meta property="og:image:width" content="1200">',
        '<meta property="og:image:height" content="630">',
        '<meta name="twitter:card" content="summary_large_image">',
    ]
    if description:
        tags.append(f'<meta property="og:description" content="{esc_attr(description)}">')

    if is_home:
        app = {
            "@context": "https://schema.org",
            # MobileApplication with a named icon file and screenshots, so image lookups
            # tie Cutling to its own icon instead of a screenshot or another clipboard app's.
            "@type": "MobileApplication",
            "name": store_text(code, "name") or "Cutling",
            "alternateName": "Cutling",
            "applicationCategory": "UtilitiesApplication",
            "applicationSubCategory": "Keyboard and clipboard manager",
            "operatingSystem": "iOS, iPadOS, macOS",
            "url": canonical,
            "image": {"@type": "ImageObject", "url": f"{SITE}/cutling-app-icon.png", "width": 512, "height": 512,
                      "caption": "Cutling app icon"},
            "sameAs": [f"https://apps.apple.com/app/id{APP_ID}"],
            "installUrl": store_url("web-schema"),
            "inLanguage": code,
            "author": {"@type": "Person", "name": "Kenneth Fang", "url": "https://matsuokengo.com"},
        }
        if description:
            app["description"] = description
        if price[0]:
            app["offers"] = {"@type": "Offer", "price": price[0], "priceCurrency": price[1]}
        # Google reads the site name from WebSite on the subdomain's root page and every copy of it
        # (each locale home duplicates the root); without it the result shows "matsuokengo.com".
        site = {"@type": "WebSite", "@id": f"{SITE}/#site", "name": "Cutling",
                "alternateName": ["Cutling - Clipboard Keyboard", "cutling.matsuokengo.com"], "url": f"{SITE}/"}
        ld = {"@context": "https://schema.org", "@graph": [site, {k: v for k, v in app.items() if k != "@context"}]}
        tags.append('<script type="application/ld+json">' + json.dumps(ld, ensure_ascii=False).replace("</", "<\\/") + "</script>")
    elif template_rel in TITLE_KEYS:
        graph = [{"@type": "BreadcrumbList", "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "Cutling", "item": canonical_url(code, "index.html")},
            {"@type": "ListItem", "position": 2, "name": plain(translation.get(TITLE_KEYS[template_rel], "")),
             "item": canonical}]}]
        if template_rel == "faq/index.html":
            graph.append({"@type": "FAQPage", "mainEntity": [
                {"@type": "Question", "name": plain(translation[f"faq_q{k[4:]}"]),
                 "acceptedAnswer": {"@type": "Answer", "text": plain(translation[f"faq_a{k[4:]}"])}}
                for k in FAQ_PAIRS if f"faq_q{k[4:]}" in translation and f"faq_a{k[4:]}" in translation]})
        ld = {"@context": "https://schema.org", "@graph": graph}
        tags.append('<script type="application/ld+json">' + json.dumps(ld, ensure_ascii=False).replace("</", "<\\/") + "</script>")
    return "\n    ".join(tags)


def home_title(code, translation):
    """The store name and subtitle carry the searched words; the slogan does not."""
    name, subtitle = store_text(code, "name"), store_text(code, "subtitle")
    return f"{name} | {subtitle}" if name and subtitle else translation.get("page_title_home")


def guide_date(page):
    source = TEMPLATES_DIR / page["slug"] / "index.html"
    last_edit = subprocess.run(
        ["git", "-C", str(REPO_ROOT), "log", "-1", "--format=%cs", "--", str(source)],
        capture_output=True, text=True, check=False,
    ).stdout.strip()
    return max(page["published"], last_edit)


def faq_pairs(page_html):
    """The question and answer of each <details class="faq-item"> on a page, as plain text."""
    return [(plain(q), plain(a)) for q, a in re.findall(
        r'<details class="faq-item">\s*<summary>(.*?)</summary>\s*<div class="faq-answer">(.*?)</div>\s*</details>',
        page_html, re.S)]


def item_list(page_html):
    """Each <h2 data-item="url">Name</h2> of a list article, in page order, for its ItemList."""
    return [{"@type": "ListItem", "position": n, "name": plain(name), "url": url}
            for n, (url, name) in enumerate(re.findall(r'<h2 data-item="([^"]+)"[^>]*>(.*?)</h2>', page_html, re.S), 1)]


def guide_ld(page, url, template):
    """The page's own schema.org nodes: WebPage or Article, its breadcrumb, and an ItemList or FAQPage
    when the page carries ranked items or questions."""
    home = page_url(guide_locale(page), "index.html")
    main = {"@context": "https://schema.org", "@type": page["type"], "url": url,
            "inLanguage": hreflang(guide_locale(page)).split("-")[0],
            "datePublished": page["published"], "dateModified": guide_date(page)}
    if page["type"] == "Article":
        main.update({"headline": page["title"], "description": page["description"],
                     "image": f"{SITE}/og.png", "mainEntityOfPage": url,
                     "author": {"@type": "Person", "name": "Kenneth Johannes Fang", "url": home}})
    else:
        main["name"] = page["title"]
    ld = [main, {"@context": "https://schema.org", "@type": "BreadcrumbList", "itemListElement": [
        {"@type": "ListItem", "position": 1, "name": "Cutling", "item": home},
        {"@type": "ListItem", "position": 2, "name": page["crumb"], "item": url}]}]
    items = item_list(template)
    if items:
        ld.append({"@context": "https://schema.org", "@type": "ItemList", "name": page["title"],
                   "itemListOrder": "https://schema.org/ItemListUnordered", "itemListElement": items})
    faqs = faq_pairs(template)
    if faqs:
        ld.append({"@context": "https://schema.org", "@type": "FAQPage", "mainEntity": [
            {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in faqs]})
    if "video_date" in page:
        ld.append({"@context": "https://schema.org", "@type": "VideoObject", "url": url,
                   "name": page["title"], "description": page["description"], "inLanguage": "en",
                   "uploadDate": page["video_date"], "duration": page["video_duration"],
                   "thumbnailUrl": SITE + FILM_POSTER.format(language="en"),
                   "contentUrl": SITE + FILM_SOURCE.format(language="en")})
    return ld


def write_guide_page(page, en_translation, locales, available_codes, price):
    """templates/<slug>/index.html holds the page's <main>; _guide_frame.html gives every such page
    the same head, nav and footer, in the page's own language."""
    locale = guide_locale(page)
    translation = load_translation(locale) if locale != DEFAULT_LOCALE else en_translation
    template = (TEMPLATES_DIR / "_guide_frame.html").read_text(encoding="utf-8").replace(
        "{{PAGE_MAIN}}", (TEMPLATES_DIR / page["slug"] / "index.html").read_text(encoding="utf-8").rstrip())
    template = template.replace('<html lang="en-US">', f'<html lang="{locale}">', 1)
    path = guide_path(page)
    url = f"{SITE}/{path}"
    title, description = page["title"], page["description"]
    if "video_date" in page:
        captions = (SCRIPT_DIR.parent / FILM_CAPTIONS.lstrip("/")).read_text(encoding="utf-8")
        transcript = " ".join(line for block in captions.strip().split("\n\n")[1:]
                              for line in block.splitlines()[1:])
        template = (template.replace("{{WATCH_PLAYER}}", film_player("en", title))
                    .replace("{{WATCH_TITLE}}", esc_attr(title))
                    .replace("{{WATCH_TRANSCRIPT}}", html_lib.escape(transcript)))
    unlock_price = ", US $4.99" if price[1] == "USD" else ""
    price_cell = ("US $4.99 once, for iPhone, iPad and Mac. No subscription." if live.is_live("paid") else
                  f"Free to download with five saved snippets. Optional one-time unlock{unlock_price}. No subscription.")
    template = fill_caps({"faq_a6": translation.get("faq_a6", ""), "page": template})["page"].replace("{{SITE}}", SITE)
    core_prefix = page_url(locale, "index.html").removeprefix(SITE).rstrip("/")
    template = template.replace("{{CORE_PREFIX}}", core_prefix)
    ld = guide_ld(page, url, template)
    tags = [f'<link rel="canonical" href="{url}">',
            f'<link rel="alternate" hreflang="{hreflang(locale).split("-")[0]}" href="{url}">',
            f'<link rel="alternate" hreflang="x-default" href="{url}">',
            f'<meta name="description" content="{esc_attr(description)}">',
            '<meta property="og:type" content="website">',
        '<meta property="og:site_name" content="Cutling">',
            f'<meta property="og:title" content="{esc_attr(title)}">',
            f'<meta property="og:description" content="{esc_attr(description)}">',
            f'<meta property="og:url" content="{url}">',
            f'<meta property="og:image" content="{SITE}/og.png">',
            '<meta property="og:image:width" content="1200">',
            '<meta property="og:image:height" content="630">',
            '<meta name="twitter:card" content="summary_large_image">']
    tags += ['<script type="application/ld+json">' + json.dumps(x, ensure_ascii=False).replace("</", "<\\/") + "</script>" for x in ld]
    tags.append(GUIDE_CSS)
    template = (template.replace("</head>", "    " + "\n    ".join(tags) + "\n</head>", 1)
                .replace("{{PAGE_TITLE}}", esc_attr(title))
                .replace("{{CUTLING_PRICE_CELL}}", price_cell)
                .replace("{{GUIDE_LINKS}}", guide_links("            ", locale).lstrip()))
    depth = len(Path(path).parts) - 1
    root, prefix = compute_root(depth), compute_lang_prefix(depth)
    html = generate_page(template, translation, en_translation, locale, False, root, prefix,
                         build_language_picker(locales, available_codes, locale, "index.html"),
                         f"{page['slug']}/index.html")
    if "phrase-copy" in html:
        html = html.replace("</body>", f"    {PHRASE_COPY_JS}\n</body>", 1)
    left = sorted(set(re.findall(r"\{\{[A-Za-z_]+\}\}", html)))
    assert not left, f"{page['slug']}: placeholders left unfilled: {left}"
    out = DOCS_DIR / path / "index.html"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(html, encoding="utf-8")
    print(f"  Generated {path}")


def write_indexnow_key():
    (DOCS_DIR / f"{INDEXNOW_KEY}.txt").write_text(INDEXNOW_KEY, encoding="utf-8")


def write_sitemap_and_robots(locales, available_codes):
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">']
    codes = [l["code"] for l in locales if l["code"] in available_codes]
    # Shared translation and App Store metadata files do not record individual page edits.
    for code in codes:
        for t in TEMPLATES:
            url = page_url(code, t)
            if url != canonical_url(code, t):
                continue
            lines.append("  <url>")
            lines.append(f"    <loc>{url}</loc>")
            for alt in codes:
                lines.append(f'    <xhtml:link rel="alternate" hreflang="{hreflang(alt)}" href="{page_url(alt, t)}"/>')
            lines.append(f'    <xhtml:link rel="alternate" hreflang="x-default" href="{page_url(DEFAULT_LOCALE, t)}"/>')
            lines.append("  </url>")
    for page in GUIDE_PAGES:
        url = f"{SITE}/{guide_path(page)}"
        lines += ["  <url>", f"    <loc>{url}</loc>", f"    <lastmod>{guide_date(page)}</lastmod>",
                  f'    <xhtml:link rel="alternate" hreflang="{hreflang(guide_locale(page)).split("-")[0]}" href="{url}"/>',
                  f'    <xhtml:link rel="alternate" hreflang="x-default" href="{url}"/>', "  </url>"]
    lines.append("</urlset>")
    (DOCS_DIR / "sitemap.xml").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"  Generated sitemap.xml ({lines.count('  <url>')} URLs)")


def write_store_source():
    """store-source.js: gives the App Store buttons the visit's source as their campaign token (same file as Undirect's)."""
    (DOCS_DIR / "store-source.js").write_text((TEMPLATES_DIR.parent / "store-source.js").read_text(encoding="utf-8"), encoding="utf-8")


def write_lang_suggest(locales, available_codes):
    """lang-suggest.js: offers the visitor's language on the English root pages, never redirects."""
    names = {web_code(l["code"]): l["name"] for l in locales if l["code"] in available_codes}
    src = (TEMPLATES_DIR.parent / "lang-suggest.src.js").read_text(encoding="utf-8")
    (DOCS_DIR / "lang-suggest.js").write_text(
        src.replace("/*LANG_NAMES*/{}", json.dumps(names, ensure_ascii=False)), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output-dir", type=Path, help="Output directory (default: ./build-dir.sh output / site)")
    parser.add_argument("locales", nargs="*", help="Specific locale codes to build")
    indexnow_phase = parser.add_mutually_exclusive_group()
    indexnow_phase.add_argument("--prepare-indexnow", action="store_true", help="prepare changed sitemap URLs for deployment")
    indexnow_phase.add_argument("--indexnow", action="store_true", help="send the prepared URLs after deployment")
    args = parser.parse_args()

    global DOCS_DIR
    DOCS_DIR = args.output_dir or Path(subprocess.check_output([str(REPO_ROOT / "build-dir.sh")], text=True).strip()) / "site"
    DOCS_DIR = DOCS_DIR.resolve()
    DOCS_DIR.mkdir(parents=True, exist_ok=True)

    if args.prepare_indexnow:
        indexnow.prepare(SITE, DOCS_DIR, DOCS_DIR.parent / "indexnow-plan.json")
        return
    if args.indexnow:
        indexnow.notify(SITE, INDEXNOW_KEY, DOCS_DIR.parent / "indexnow-plan.json")
        return

    specific_web_locales = {web_code(arg) for arg in args.locales} if args.locales else None

    locales = load_locales()
    en_translation = load_translation(DEFAULT_LOCALE)
    if not en_translation:
        print(f"ERROR: No translation found for default locale {DEFAULT_LOCALE}!")
        sys.exit(1)

    en_keys = {k for k in en_translation if not k.startswith("_")}

    templates = {}
    for t in TEMPLATES:
        path = TEMPLATES_DIR / t
        with open(path, "r", encoding="utf-8") as f:
            templates[t] = f.read()

    available_codes = set()
    for loc in locales:
        translation, _ = resolve_translation(loc["code"])
        if translation is not None:
            available_codes.add(loc["code"])

    if not specific_web_locales:
        print("Cleaning generated directories...")
        clean_generated(locales)

    price = live_price()
    generated_count = 0
    for loc in locales:
        code = loc["code"]
        is_rtl = loc["rtl"]
        is_default = code == DEFAULT_LOCALE

        if specific_web_locales and web_code(code) not in specific_web_locales:
            continue

        translation, source = resolve_translation(code)
        if not translation:
            continue

        print(f"Generating: {code} ({loc['name']}) -> {web_code(code)}/")
        report_translation_status(code, translation, source)
        validate_translation(code, translation, en_keys)

        for template_rel in TEMPLATES:
            template_content = templates[template_rel]
            template_depth = template_rel.count("/")

            at_root = is_default and not specific_web_locales
            root = "" if at_root else compute_root(template_depth)
            lang_prefix = root if is_default else compute_lang_prefix(template_depth)

            picker_html = build_language_picker(
                locales, available_codes, code, template_rel
            )

            page_template = template_content
            links = guide_links("            ", code)
            if links:
                page_template = page_template.replace(
                    '</ul>\n        <p class="copyright">',
                    "    " + links.lstrip() + '\n        </ul>\n        <p class="copyright">')
            if template_rel == "index.html":
                title, title_key = home_title(code, translation), "page_title_home"
                # Every home page carries the directory badges: a directory's checker may land on
                # /en-us/ through the root's canonical or open any language's home, and a check that
                # misses the badge unlists the app.
                page_template = page_template.replace("{{DIRECTORY_BADGES}}", lazy(BADGE_STRIP))
            else:
                title, title_key = sub_page_title(code, template_rel, translation), TITLE_KEYS[template_rel]
            page_template = page_template.replace("{{" + title_key + "}}", esc_attr(title))
            page_template = page_template.replace(
                "</head>", "    " + head_tags(code, template_rel, translation, available_codes, locales, price, title) + "\n</head>", 1)

            html = generate_page(
                page_template, translation, en_translation,
                code, is_rtl, root, lang_prefix, picker_html, template_rel
            )

            router = f'<script src="{root}/locale-router.js"></script>'
            if at_root:
                html = html.replace(router, f'<script src="{root}/lang-suggest.js" defer></script>')
                out_path = DOCS_DIR / template_rel
            else:
                html = html.replace(router,
                                    f"<script>try{{localStorage.setItem('cutling_lang_preference','{web_code(code)}')}}catch(e){{}}</script>")
                out_path = DOCS_DIR / web_code(code) / template_rel

            out_path.parent.mkdir(parents=True, exist_ok=True)
            out_path.write_text(html, encoding="utf-8")

            generated_count += 1

    if not specific_web_locales:
        print("Generating 404, sitemap, robots.txt and lang-suggest.js...")
        generate_root_redirect_pages()
        write_sitemap_and_robots(locales, available_codes)
        redirects = []
        for template_rel in TEMPLATES:
            destination = page_url(DEFAULT_LOCALE, template_rel).removeprefix(SITE)
            alias = f"/{web_code(DEFAULT_LOCALE)}{destination}"
            redirects.extend(f"{source} {destination} 301"
                             for source in (alias.rstrip("/"), alias, alias + "index.html"))
            redirects.append(f"{alias}index.md {destination}index.md 301")
        (DOCS_DIR / "_redirects").write_text("\n".join(redirects) + "\n", encoding="utf-8")
        write_lang_suggest(locales, available_codes)
        write_store_source()
        for page in GUIDE_PAGES:
            write_guide_page(page, en_translation, locales, available_codes, price)
        summary = page_description(en_translation, DESCRIPTION_KEYS["index.html"])
        fx = ai_facts.facts(SITE, en_translation, store_text(DEFAULT_LOCALE, "name"), summary,
                            store_url("llms"), store_url("llms", mac=True), "kenneth@matsuokengo.com", len(available_codes))
        fx["pages"] += [(page["link"], page["description"], guide_path(page)) for page in GUIDE_PAGES]
        ai_files.write(DOCS_DIR, SITE, fx, lambda rel: (DOCS_DIR / rel / "index.html", f"{SITE}/{rel}"))
        print("  Generated llms.txt, llms-full.txt, robots.txt, .well-known and core and guide index.md pages")
        write_indexnow_key()

    print(f"\nDone! Generated {generated_count} pages.")


if __name__ == "__main__":
    main()
