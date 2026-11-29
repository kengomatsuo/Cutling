# Website domain

The website and docs moved from `kengomatsuo.github.io/Cutling` to
`cutling.matsuokengo.com` on 2026-08-15: GitHub Pages serving the `gh-pages` branch, a
Cloudflare DNS-only CNAME to `kengomatsuo.github.io`. The App Store listing URLs and the
Sparkle appcast sit on a domain that survives any move off GitHub Pages.

Three things break the site if forgotten:

1. `web/CNAME` must be copied into the built site by `deploy_web`. gh-pages becomes exactly the built site, so a
   CNAME that lives only on `gh-pages` is wiped and the custom domain unsets without a
   message.
2. The site is served at the domain root, so `SITE_BASE` in `web/locale-router.js` and
   `web/fuzzy-redirect.js` stays `''`, never `'/Cutling'`.
3. The Cloudflare record stays DNS-only (grey cloud) unless SSL/TLS mode is Full (Strict).
   The proxy blocks GitHub's certificate issuance.

## DNS records

Zone `matsuokengo.com`, id `ca38f216238ea0cd50ab8c48ae70fc89`. Add records through the API
with the Zone > DNS > Edit token in the macOS login keychain, never by asking the owner to
click:

    security find-generic-password -s cloudflare-api-token -a matsuokengo -w

Use it as a Bearer token against `https://api.cloudflare.com/client/v4`. The
`wrangler login` OAuth token in `~/Library/Preferences/.wrangler/config/default.toml`
cannot do this: it carries `zone:read` and no DNS write, so creating a record returns
`403 {"code": 10000, "message": "Authentication error"}`. The token was set up on
2026-08-15 during the move.

## The shared AI files

`web/_generator/ai_files.py` has been one file kept identical in undirect and
Cutling since 2026-11-20; each site says what it is in its own `ai_facts.py`.

## Moved to Cloudflare (2026-11-29)

GitHub suspended the `kengomatsuo` account on 2026-11-29 and GitHub Pages stopped serving the
site. `cutling.matsuokengo.com` is now the Custom Domain of the Cloudflare Worker `cutling-site`,
which serves the built site as static assets (`web-host/wrangler.jsonc`, wrangler pinned in
`web-host/package.json`). `./deploy.sh web` builds, then runs `wrangler deploy --assets <the built
site>`; `web/CNAME` is no longer copied. A static file must stay under 25 MiB, Cloudflare's limit
per asset, so the three explainer films in `web/film/` were re-encoded to 20.6 to 23.0 MB
(H.264 1.4 Mb/s, AAC 128 kb/s). The Sparkle appcast still names a DMG on GitHub Releases
(`v1.5.4-mac`), which the suspension also took down.
