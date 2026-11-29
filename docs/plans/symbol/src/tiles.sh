#!/bin/sh
# Renders the Apple symbol tiles the pictures use (sym/, not kept in git: they are Apple's artwork) and indexes them in sf.js.
#   sh tiles.sh
cd "$(dirname "$0")" && mkdir -p sym
swift symbols.swift sym doc.on.clipboard doc.on.clipboard.fill doc.on.clipboard:semibold doc.on.clipboard:medium doc.on.doc \
  swatchpalette swatchpalette.fill tag tag.fill rectangle.on.rectangle.angled rectangle.portrait.on.rectangle.portrait.angled \
  rectangle.portrait.on.rectangle.portrait.angled.fill rectangle.stack square.stack square.stack.3d.up menucard lanyardcard bookmark \
  scissors paperclip list.clipboard clipboard leaf folder.badge.plus folder.fill.badge.plus doc.badge.plus doc.fill.badge.plus \
  photo.badge.plus photo.badge.plus:medium text.badge.plus text.badge.plus:medium rectangle.stack.badge.plus rectangle.stack.fill.badge.plus \
  applelogo wifi battery.75percent switch.2 magnifyingglass moon.fill display speaker.wave.2.fill key.fill shippingbox.fill timer \
  airplane antenna.radiowaves.left.and.right flashlight.on.fill camera.fill plus sun.max.fill lock.rotation play.fill forward.fill \
  backward.fill rectangle.on.rectangle eyeglasses book star square.and.arrow.up xmark message.fill envelope.fill note.text \
  dot.radiowaves.left.and.right square.and.arrow.down text.quote clock.arrow.circlepath square.and.pencil photo.on.rectangle.angled \
  arrow.up.forward.app chevron.left chevron.right arrow.up:semibold xmark.circle.fill command personalhotspot bell.fill \
  plus.forwardslash.minus safari ellipsis link gear trash questionmark.circle power icloud internaldrive menubar.rectangle textformat wand.and.stars
sips -Z 400 ../../../../Cutling/Assets.xcassets/AppIcon-Default.imageset/AppIcon-Default.png --out sym/appicon.png >/dev/null
python3 - <<'PY'
import os, re, subprocess, json
d = {}
for f in sorted(os.listdir('sym')):
    if f.endswith('.png') and f != 'appicon.png':
        out = subprocess.run(['sips', '-g', 'pixelWidth', '-g', 'pixelHeight', 'sym/' + f], capture_output=True, text=True).stdout
        d[f[:-4]] = [int(re.search(r'pixelWidth: (\d+)', out).group(1)), int(re.search(r'pixelHeight: (\d+)', out).group(1))]
open('sf.js', 'w').write('// Apple symbol tiles in sym/ (rendered at 400 pt by symbols.swift): name -> [width, height] in pixels.\nwindow.SF = ' + json.dumps(d) + ';\n')
print(len(d), 'tiles')
PY
