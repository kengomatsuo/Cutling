---
name: Website source structure on main branch
description: Where the Cutling website source lives and how the build works
type: project
originSessionId: ebe753d6-b48d-4160-952d-6a3d002d01fd
---
Website source lives in `web/` on the `main` branch (tracked):
- `web/_generator/generate.py` — static site generator (outputs localized HTML)
- `web/_generator/templates/` — HTML templates: `index.html` and one folder per other page
- `web/_generator/translations/` — per-locale JSON translation files
- `web/style.css`, `web/locale-router.js`, `web/icon.png`, `web/film/` — static assets
- `locales.json` at repo root — shared source of truth for locale list (used by both iOS and the generator)

Generated output goes to `$(./build-dir.sh)/site`, a temp folder outside the repo, and the Cloudflare Worker `cutling-site` serves it.
