---
paths:
  - "docs/aso/**"
  - "fastlane/**"
  - "CutlingUITests/**"
---

- `./deploy.sh snap --all` takes about 14 minutes per locale (about 14 hours for all); raw captures stay on disk (gitignored) and are reused.
- `./deploy.sh frame` writes the store frames to `fastlane/frames/<locale>/<device>-NN.png`, the only folder the upload lanes read; `fastlane/readback.rb` also reads the custom product pages' frames. iPhone and iPad frames come from `fastlane/compose/creative/cpp` (page `main`, words in `cpp/words/`); Mac and iPhone Duo frames from `fastlane/compose/creative/v2` (words in `v2/words/<locale>.json`). App strings, dates and numbers shown in frames are in `docs/aso/screens-2.0/locale-facts.json`. Each build publishes only its own devices.
- Custom product pages are built with `python3 build.py <page> --all` in `fastlane/compose/creative/cpp` (frames in `cpp/out/<page>/<locale>/`), uploaded with `fastlane/custom_product_pages.rb docs/aso/cpp-2.0/<spec>.json` (`cpp-personal-details`, `cpp-quick-replies`, and `cpp-english` for the other three pages), and `--readback` with the same spec compares every image with disk. Pages: Personal details and Notes you paste are Keys; Quick replies and Clipboard history are Night flight; Text expander is Don't type it. `./deploy.sh frame_cpp` now feeds only the site's link preview.
- deliver can leave a frame twice when it retries an upload that had already landed: `scripts/fl-ruby.sh fastlane/readback.rb` names such a set `DUPLICATE`, and `scripts/fl-ruby.sh fastlane/repair_screenshot_sets.rb [IOS|MAC_OS] <locale> --apply` makes the set match disk, keeping the `COMPLETE` copy.
- Header and search banners (5244x2950, one per page and language) come from `fastlane/compose/creative/cpp/banners.py <page> --all` and go up with `undirect/Support/AppStore/banner.py upload` and `place` under a new prefix per render, because a rerun keeps an image already uploaded under its name; `banner.py show` reads them back.
