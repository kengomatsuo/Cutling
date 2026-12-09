#!/usr/bin/env python3
"""Writes docs/research/shortcuts-icons/sf-symbols.json from the Mac's own SF Symbols tables (SFSymbols.framework's
CoreGlyphs.bundle): every public symbol in Apple's order with the release it came in, its SF Symbols categories, and
whether Apple restricts it to naming its own product. gen-shortcuts-symbols.py reads the snapshot, so the catalog
does not change with the Mac's OS until this is run again.

python3 scripts/snapshot-sf-symbols.py
"""
import json, subprocess
R = '/System/Library/PrivateFrameworks/SFSymbols.framework/Versions/A/Resources/CoreGlyphs.bundle/Contents/Resources/'
load = lambda name: json.loads(subprocess.check_output(['plutil', '-convert', 'json', '-o', '-', R + name]))
avail = load('name_availability.plist')
cats = load('symbol_categories.plist')
order = load('symbol_order.plist')
restricted = load('symbol_restrictions.strings')
years = avail['year_to_release']
symbols = [{'name': n, 'year': avail['symbols'][n], 'categories': cats.get(n, []), 'restricted': n in restricted}
           for n in order if n in avail['symbols']]
out = {'releases': {y: {'iOS': v['iOS'], 'macOS': v['macOS']} for y, v in sorted(years.items())}, 'symbols': symbols}
json.dump(out, open('docs/research/shortcuts-icons/sf-symbols.json', 'w'), indent=0, ensure_ascii=False)
print(len(symbols), 'symbols')
