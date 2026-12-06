---
paths:
  - "web/**"
---

# Website

**The website is `cutling.matsuokengo.com`,** served at the domain root by the Cloudflare Worker `cutling-site`; `./deploy.sh web` builds and deploys it. DNS records are added through the API with the token named in [docs/website-domain.md](../../docs/website-domain.md), never by asking the owner to click.

**Website copy is composed per locale from a meaning brief, never translated.** `web/_generator/INTENT.md` states what each key must MEAN; each `web/_generator/translations/<locale>.json` is written from it without reading `en-US.json`. Gate every file on `python3 web/_generator/validate_translations.py`.

**`web/_generator/ai_files.py` is one file kept identical in undirect and Cutling; each site says what it is in its own `ai_facts.py`.** A change to one copy is made to the other in the same turn, so both sites keep serving the same llms.txt, robots.txt and `.well-known` shapes.

**`web/_generator/store-source.js` is one file kept identical in undirect and Cutling.** It gives every App Store button the visit's source as its campaign token (`?ref=`, `?utm_source=`, `?ct=` or the referring site), so App Store Connect > Campaigns names a source the same way for both apps; a change to one copy is made to the other in the same turn. A new App Store link anywhere else is a campaign link with `pt` and its own `ct`, listed in `docs/plans/app-store-growth/campaigns.md` in the undirect repo.
