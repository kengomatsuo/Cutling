---
paths:
  - "web/**"
---

- The site is `cutling.matsuokengo.com`, the Cloudflare Worker `cutling-site`; `./deploy.sh web` builds and deploys it. DNS records go through the Cloudflare API with the token named in `docs/website-domain.md`.
- Copy is written per locale from `web/_generator/INTENT.md`, never translated from `en-US.json`; `python3 web/_generator/validate_translations.py` checks the files.
- `web/_generator/ai_files.py` and `web/_generator/store-source.js` are kept identical in undirect and Cutling; each site describes itself in its own `ai_facts.py`.
- An App Store link outside `store-source.js` is a campaign link with `pt` and its own `ct`, listed in undirect's `docs/plans/app-store-growth/campaigns.md`.
