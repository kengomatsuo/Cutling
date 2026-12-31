---
name: deploy.sh — project deploy script
description: deploy.sh is the single entry point for all deploy operations (iOS and Mac App Store + website).
type: project
originSessionId: ebe753d6-b48d-4160-952d-6a3d002d01fd
---
`deploy.sh` lives at the repo root and handles the store and the website. Commands: `docs/deploy-commands.md`.

**Website:** edit templates/translations/CSS under `web/` on `main`, then run `./deploy.sh web`. The site is built outside the repo, in the temp folder `./build-dir.sh` names, and goes to the Cloudflare Worker `cutling-site`.
