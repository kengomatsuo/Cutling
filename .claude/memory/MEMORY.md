# Memory Index

- [Project architecture & targets](project_architecture.md) — 8 targets, shared code, compilation flags, bundle IDs, entitlements, app group
- [Data model & CutlingStore](project_data_model.md) — Cutling struct, limits (5,000 text / 500 image), persistence, Darwin notifications, image handling
- [Extensions (keyboard, share, action, widgets)](project_extensions.md) — keyboard features, ShareView, ControlWidgets
- [UI views & app lifecycle](project_ui_and_app.md) — All views, deep links (cutling://), quick actions, iCloud sync, background tasks, localization
- [Use existing translations](feedback_localization.md) — Always reference existing Localizable.strings before writing new translations
- [Cutling name translations](reference_cutling_translations.md) — How "Cutling" is localized per-language (transliterated or kept Latin)
- [deploy.sh — project deploy script](project_deploy_script.md) — `./deploy.sh` is the one entry point for store and website deploys
- [Website source structure on main branch](project_website_structure.md) — source in `web/`, output to `$(./build-dir.sh)/site` (temp, outside the repo), served by the Worker `cutling-site`
- [Release notes workflow](project_release_notes.md) — separate iOS and Mac sources; other locales are written from a brief
- [ASO metadata workflow](reference_aso_metadata.md) — name/subtitle/keywords rules, 160-char budget, dedup, verify with `fastlane/verify_metadata.sh`
