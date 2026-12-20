#!/usr/bin/env python3
"""Writes Cutling/ShortcutsSymbolCatalog.swift from the tables in docs/research/shortcuts-icons/.

python3 scripts/gen-shortcuts-symbols.py > Cutling/ShortcutsSymbolCatalog.swift  (also writes Cutling/ShortcutsSymbols.json)

choose-icon-iphone-27.2.tsv is Shortcuts' own list in its order (scripts/match-shortcuts-symbols.py's output, then
checked by eye, drawing against drawing): section, Shortcuts' spoken name, SF Symbol name, score, runner-up, score, how
it was matched. A row marked "none" is one of Shortcuts' own drawings with no SF Symbol and is left out; every other row
becomes a cell, also where Shortcuts shows one drawing under two names in a section (Wrench and Wrench Adjustable).

restored-symbols.tsv is every symbol Cutling offered before it took Shortcuts' list, not in that list: each goes to
the end of its section; Documents and Layout are sections of Cutling's own. A symbol whose drawing the catalog already
holds under a newer name (same-drawing.tsv, from iOS 27.2's own table of renamed symbols) is not added a second time.

sf-symbols.json is the whole SF Symbols catalogue with Apple's categories (scripts/snapshot-sf-symbols.py).

symbol-scales.tsv is how much smaller than its 26 pt medium Shortcuts draws the symbols too wide or tall for its cell:
measured on its screen for its own symbols, fitted to the same box for Cutling's.
"""
import re, json, sys
DIR = 'docs/research/shortcuts-icons/'
read = lambda name: [l.rstrip('\n').split('\t') for l in open(DIR + name) if l.strip()]
rows = read('choose-icon-iphone-27.2.tsv')
same = dict(read('same-drawing.tsv'))
scales = {name: float(scale) for name, scale, _ in read('symbol-scales.tsv')}
sections = []  # (section, [(symbol, spoken name, added by Cutling)], symbols in it)
for sec, label, name, score, _, _, how in rows:
    if how == 'none': continue
    if not sections or sections[-1][0] != sec: sections.append((sec, [], set()))
    if name in sections[-1][2]: print(f'{sec}: {name} again, as {label}', file=sys.stderr)
    sections[-1][2].add(name)
    sections[-1][1].append((name, label, False))
NEW_AFTER = {'Documents': 'Objects', 'Layout': 'Shapes'}
spoken = lambda n: ' '.join(w for w in n.replace('.', ' ').split() if w != 'fill').capitalize()
offered = lambda name: any(name in seen for _, _, seen in sections)
for sec, name in read('restored-symbols.tsv'):
    if offered(name) or offered(same.get(name, name)): continue
    target = next((t for t in sections if t[0] == sec), None)
    if target is None:
        after = next(i for i, t in enumerate(sections) if t[0] == NEW_AFTER[sec])
        target = (sec, [], set()); sections.insert(after + 1, target)
    target[2].add(name)
    target[1].append((name, spoken(name), True))
q = lambda x: json.dumps(x, ensure_ascii=False)

# Then the whole SF Symbols catalogue (sf-symbols.json, snapshot-sf-symbols.py's copy of the Mac's own tables): each
# symbol in every one of its SF Symbols categories, as the SF Symbols app files it, at the end of that section in
# Apple's order. One form a drawing: the filled one where SF Symbols has it; no language variants (.ar, .hi, .rtl);
# none Apple restricts to naming its own products. A symbol Apple files in no category takes its nearest parent's
# ("app.badge" goes where "app" does).
sf = json.load(open(DIR + 'sf-symbols.json'))
releases = sf['releases']
year = {s['name']: s['year'] for s in sf['symbols']}
CATEGORY = {'communication': 'Communication', 'weather': 'Weather', 'maps': 'Maps', 'objectsandtools': 'Objects & Tools',
            'devices': 'Devices', 'cameraandphotos': 'Camera & Photos', 'gaming': 'Gaming', 'connectivity': 'Connectivity',
            'transportation': 'Transportation', 'automotive': 'Automotive', 'accessibility': 'Accessibility',
            'privacyandsecurity': 'Privacy & Security', 'human': 'Human', 'home': 'Home', 'fitness': 'Fitness',
            'nature': 'Nature', 'editing': 'Editing', 'textformatting': 'Text Formatting', 'media': 'Media',
            'keyboard': 'Keyboard', 'commerce': 'Commerce', 'time': 'Time', 'health': 'Health', 'shapes': 'Shapes',
            'arrows': 'Arrows', 'indices': 'Indices', 'math': 'Math', 'variable': 'Variable'}
LANGUAGES = {'ar', 'hi', 'rtl', 'he', 'zh', 'ja', 'th', 'te', 'or', 'kn', 'gu', 'ml', 'pa', 'sat', 'mr', 'bn', 'mni', 'ko',
             'si', 'ta', 'el', 'ru', 'my', 'km'}
info = {s['name']: s for s in sf['symbols']}
filed = lambda n: [CATEGORY[c] for c in info[n]['categories'] if c in CATEGORY] if n in info else []
def categories(name):
    parts = name.split('.')
    for k in range(len(parts), 0, -1):
        stem = '.'.join(parts[:k])
        found = filed(stem) or filed(stem + '.fill')
        if found: return found
    return []
plain = lambda n: n.replace('.fill', '')
version = lambda v: tuple(int(x) for x in v.split('.'))
newer = lambda y: version(releases[y]['iOS']) > (17, 0) or version(releases[y]['macOS']) > (14, 6)
def filled(name):
    """Its filled form where SF Symbols has one no newer than the symbol itself (or than the oldest OS), else the name."""
    if '.fill' in name.split('.') or name + '.fill' not in year: return name
    fill = name + '.fill'
    return fill if not newer(year[fill]) or name not in year or year[fill] <= year[name] else name
section_of = {t[0]: t for t in sections}
for s in sf['symbols']:
    name = s['name']
    if s['restricted'] or name.rsplit('.', 1)[-1] in LANGUAGES: continue
    if '.fill' not in name and name + '.fill' in info: continue
    for sec in dict.fromkeys(categories(name)):
        target = section_of[sec]
        if name in target[2] or plain(name) in {plain(n) for n in target[2]}: continue
        target[2].add(name)
        target[1].append((name, spoken(name), True))
print('''//
//  ShortcutsSymbolCatalog.swift
//  Cutling
//
//  Choose Icon's symbols as Shortcuts offers them (iOS 27.2): its sections in its order, each symbol under the name
//  Shortcuts speaks for it, read from its own screen by ChooseIconWalkUITests, matched to SF Symbol names by shape
//  (scripts/match-shortcuts-symbols.py) and checked by eye, drawing against drawing. Shortcuts' own drawings that are
//  no SF Symbol (its animals and faces, Apple's app marks, ports) are left out; docs/research/shortcuts-icons/ names
//  them. After Shortcuts' symbols each section holds the symbols Cutling offered before it took this list, then every
//  other SF Symbol Apple files in that category (docs/research/shortcuts-icons/sf-symbols.json), filled where it can be.
//  Generated by scripts/gen-shortcuts-symbols.py: change the tables, not this file.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

struct ShortcutsSymbol: Identifiable, Hashable {
    /// Its place in the catalog: Shortcuts shows some drawings in more than one section, and one twice in a section.
    let id: Int
    /// The SF Symbol name.
    let symbol: String
    /// Shortcuts' name for it, in English; for a symbol of Cutling's own, its SF Symbol name in words.
    let spokenName: String
    /// 1, or how much smaller than the others Shortcuts draws it to fit its cell.
    var scale: CGFloat = 1
    /// Offered by Cutling, not by Shortcuts.
    var added = false

    /// Every symbol, Shortcuts' own and the rest, is held under its filled name where SF Symbols has a fill the oldest
    /// OS draws (the generator picks it: Shortcuts' ID card is outline, its fill is not), and drawn hierarchical, so a
    /// symbol with no fill (a Mac, an iPhone) shows its screen lighter as Shortcuts does.
    init(id: Int, symbol: String, spokenName: String, scale: CGFloat = 1, added: Bool = false) {
        self.id = id
        self.symbol = symbol
        self.spokenName = spokenName
        self.scale = scale
        self.added = added
    }
}

struct ShortcutsSymbolSection: Identifiable {
    let id: String
    /// The title, from SymbolSections.strings: iOS's own words for the SF Symbols category where it has one
    /// (SFSymbols.framework's `sfsymbols-category-*` strings), else Cutling's. A table of their own, since some of the
    /// words ("Time") mean other things in Localizable.strings.
    let title: LocalizedStringResource
    let symbols: [ShortcutsSymbol]
}

extension Bundle {
    /// The app's own bundle, also from inside an extension (an .appex sits in the app's PlugIns folder).
    static let cutlingApp: Bundle = {
        let url = Bundle.main.bundleURL
        guard url.pathExtension == "appex" else { return .main }
        return Bundle(url: url.deletingLastPathComponent().deletingLastPathComponent()) ?? .main
    }()
}

enum ShortcutsSymbolCatalog {
    /// A search as Shortcuts answers it: the symbols whose name has a word beginning with each word typed ("star" finds
    /// Star, Moon Stars and Face With Starry Eyes, not Asterisk), each drawing once, in the catalog's order. Shortcuts'
    /// own symbols come first, so its results lead; Cutling's follow.
    static func search(_ query: String) -> [ShortcutsSymbol] {
        let wanted = words(query)
        guard !wanted.isEmpty else { return [] }
        var seen = Set<String>()
        let found = sections.flatMap(\\.symbols).filter { symbol in
            let have = words(symbol.spokenName)
            return wanted.allSatisfy { word in have.contains { $0.hasPrefix(word) } } && seen.insert(symbol.symbol).inserted
        }
        return found.filter { !$0.added } + found.filter(\\.added)
    }

    private static func words(_ text: String) -> [Substring] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }
    }

    /// The name the catalog holds a drawing under: iOS renamed some symbols, and a card can still carry the older name.
    static func drawing(of symbol: String) -> String { renamed[symbol] ?? symbol }

    private static let renamed: [String: String] = [''')
shown = {name for _, syms, _ in sections for name, _, _ in syms}
for old, new in sorted(same.items()):
    if new in shown and old not in shown: print(f'        {q(old)}: {q(new)},')
print('''    ]

    /// Every section, read once on first use from ShortcutsSymbols.json in the app's bundle (also from an extension): the
    /// 6,000 symbols as a Swift literal cost the compiler gigabytes on every build and preview. Only the symbols this OS
    /// draws: one it lacks would be an empty cell.
    static let sections: [ShortcutsSymbolSection] = load()

    /// Loads the sections on a background thread, so Choose Icon's first frame finds them made (`undrawn` asks the OS
    /// about every symbol the first time on each OS version).
    static func prepare() async {
        await Task.detached(priority: .utility) { _ = sections }.value
    }

    /// The names this OS draws no symbol for, as the OS answers (a release table missed some on iOS 17.2). At 1.3 s for
    /// the catalog the answer is kept per OS version in the App Group, so the app and its extensions ask once.
    private static func undrawn(_ names: [String]) -> Set<String> {
        let os = ProcessInfo.processInfo.operatingSystemVersionString
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling") ?? .standard
        if defaults.string(forKey: "symbolsAskedOn") == os, let kept = defaults.stringArray(forKey: "symbolsUndrawn") { return Set(kept) }
        nonisolated(unsafe) let drawn = UnsafeMutableBufferPointer<Bool>.allocate(capacity: names.count)
        defer { drawn.deallocate() }
        DispatchQueue.concurrentPerform(iterations: names.count) { place in
            #if canImport(UIKit)
            drawn[place] = UIImage(systemName: names[place]) != nil
            #else
            drawn[place] = NSImage(systemSymbolName: names[place], accessibilityDescription: nil) != nil
            #endif
        }
        let undrawn = names.indices.filter { !drawn[$0] }.map { names[$0] }
        defaults.set(undrawn, forKey: "symbolsUndrawn")
        defaults.set(os, forKey: "symbolsAskedOn")
        return Set(undrawn)
    }

    private static func load() -> [ShortcutsSymbolSection] {
        guard let url = Bundle.cutlingApp.url(forResource: "ShortcutsSymbols", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        let rows = raw.map { $0["symbols"] as? [[Any]] ?? [] }
        let undrawn = undrawn(Array(Set(rows.joined().compactMap { $0.first as? String })))
        var place = 0
        return zip(raw, rows).map { section, rows in
            let key = section["id"] as? String ?? ""
            // Each row: name, spoken name, then scale and added, each left out where it is the default.
            let symbols = rows.compactMap { row -> ShortcutsSymbol? in
                defer { place += 1 }
                guard let name = row.first as? String, !undrawn.contains(name) else { return nil }
                return ShortcutsSymbol(id: place, symbol: name, spokenName: row.count > 1 ? row[1] as? String ?? "" : "",
                                       scale: CGFloat(row.count > 2 ? row[2] as? Double ?? 1 : 1),
                                       added: row.count > 3 ? (row[3] as? Int ?? 0) == 1 : false)
            }
            return ShortcutsSymbolSection(id: key, title: LocalizedStringResource(String.LocalizationValue(key), table: "SymbolSections",
                                                                                  bundle: .atURL(Bundle.cutlingApp.bundleURL)), symbols: symbols)
        }
    }
}''')

catalog = []
for sec, syms, _ in sections:
    rows, held = [], set()
    for name, label, added in syms:
        shown_name = filled(name)
        # One drawing once a section. Shortcuts' own repeats stay (its Wrench and Wrench Adjustable, one drawing under two
        # names); only an outline of its own that filling turned into a neighbour's drawing (its TV, now its Television) goes.
        if shown_name in held and (added or shown_name != name): continue
        held.add(shown_name)
        row = [shown_name, label, scales.get(name, scales.get(shown_name, 1)), 1 if added else 0]
        while len(row) > 2 and (len(row) != 3 or row[-1] == 1) and (len(row) != 4 or row[-1] == 0):
            row.pop()
        rows.append(row)
    catalog.append({'id': sec, 'symbols': rows})
with open('Cutling/ShortcutsSymbols.json', 'w') as f:
    json.dump(catalog, f, ensure_ascii=False, separators=(',', ':'))
print(sum(len(c['symbols']) for c in catalog), 'symbols in Cutling/ShortcutsSymbols.json', file=sys.stderr)
