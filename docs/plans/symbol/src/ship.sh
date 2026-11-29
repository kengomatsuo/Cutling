#!/bin/sh
# Puts what this folder draws into the app: the three symbolsets the app uses into its asset catalogs, and the action
# extension's icon (the outline at Regular, 1024 px, black on clear). Run after `bun build.mjs`; `bun check.mjs` then
# confirms the catalogs hold this folder's files byte for byte. It changes no code.
#   sh src/ship.sh
set -e
cd "$(dirname "$0")"
repo=../../../..
swift svg2png.swift ../action-icon/AppIcon.svg ../action-icon/AppIcon.png 1024
for n in cutling cutling.fill; do cp ../Symbols/$n.symbolset/$n.svg ../Symbols/$n.symbolset/Contents.json $repo/Cutling/Assets.xcassets/$n.symbolset/; done
cp ../Symbols/cutling.badge.plus.symbolset/cutling.badge.plus.svg ../Symbols/cutling.badge.plus.symbolset/Contents.json $repo/CutlingWidgets/Assets.xcassets/cutling.badge.plus.symbolset/
cp ../Symbols/cutling.badge.plus.symbolset/cutling.badge.plus.svg ../Symbols/cutling.badge.plus.symbolset/Contents.json $repo/CutlingKeyboard/Assets.xcassets/cutling.badge.plus.symbolset/
cp ../action-icon/AppIcon.png $repo/CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png
echo "shipped: cutling, cutling.fill (Cutling), cutling.badge.plus (CutlingWidgets, CutlingKeyboard), AppIcon.png (CutlingAction)"
