import AppKit

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}
func names(_ query: String, added: Bool = false) -> [String] {
    ShortcutsSymbolCatalog.search(query).filter { $0.added == added }.map(\.spokenName)
}

// Shortcuts' own answers, walked on iOS 27.2 (ChooseIconWalkUITests): a word typed finds the symbols whose name has a
// word beginning with it, each drawing once, in Shortcuts' order. Its starry-eyed face, its faces and its cartoon hearts are
// drawings of its own with no SF Symbol, so they are not in the catalog.
check(names("star") == ["Magic Wand With Stars", "Star", "Star Half Filled", "Sparkles Stars", "Moon Stars"], "star: Shortcuts' five that are SF Symbols, in its order, got \(names("star"))")
check(names("heart") == ["Heart", "Heart Badge Bolt", "Heart Clipboard Doctor"], "heart: Shortcuts' three that are SF Symbols, got \(names("heart"))")
check(!names("star").contains("Asterisk"), "a word's middle does not match (Asterisk for star)")
check(names("STAR") == names("star") && names("  star ") == names("star"), "case and outer spaces do not matter")
check(names("moon st") == ["Moon Stars"], "every word typed must begin a word of the name, got \(names("moon st"))")
check(ShortcutsSymbolCatalog.search("").isEmpty && ShortcutsSymbolCatalog.search("   ").isEmpty, "nothing typed finds nothing")
check(ShortcutsSymbolCatalog.search("qqqq").isEmpty, "a word no name holds finds nothing")

// Cutling's own symbols answer the same way and come after Shortcuts'.
let star = ShortcutsSymbolCatalog.search("star")
check(star.map(\.added) == star.map(\.added).sorted { !$0 && $1 }, "Cutling's own results follow Shortcuts'")
check(Set(star.map(\.symbol)).count == star.count, "a drawing is found once")

// The catalog: Shortcuts' 31 sections in its order with Cutling's Documents and Layout, no drawing of Cutling's own
// shown twice, every place its own.
let sections = ShortcutsSymbolCatalog.sections
let all = sections.flatMap(\.symbols)
check(sections.map(\.id).filter { $0 != "Documents" && $0 != "Layout" }.count == 30, "Shortcuts' sections but People, whose 21 drawings are all its own, got \(sections.count - 2)")
check(!sections.contains { $0.id == "People" }, "no People section: none of its drawings is an SF Symbol")
check(sections.first?.id == "Maps", "Maps comes first")
check(Set(all.map(\.id)).count == all.count, "every cell has its own place")
for section in sections {
    let own = section.symbols.filter(\.added).map(\.symbol)
    check(Set(own).count == own.count, "\(section.id): one of Cutling's own symbols twice")
    check(Set(own).isDisjoint(with: section.symbols.filter { !$0.added }.map(\.symbol)), "\(section.id): one of Cutling's own repeats Shortcuts'")
    if let firstAdded = section.symbols.firstIndex(where: \.added) {
        check(section.symbols[firstAdded...].allSatisfy(\.added), "\(section.id): Cutling's own symbols follow Shortcuts'")
    }
}
let added = Set(all.filter(\.added).map(\.symbol)), shortcuts = Set(all.filter { !$0.added }.map(\.symbol))
// The whole SF Symbols catalogue, read from the bundled JSON: each symbol in every category Apple files it in, once a
// section, filled where SF Symbols has a fill.
check(all.count == 6157, "6,157 cells, got \(all.count)")
check(Set(all.map(\.symbol)).count > 4100, "over 4,100 drawings, got \(Set(all.map(\.symbol)).count)")
for section in sections { let own = section.symbols.filter(\.added).map(\.symbol); check(Set(own).count == own.count, "\(section.id): an added drawing twice") }
check(sections.first { $0.id == "Objects & Tools" }?.symbols.filter { $0.symbol == "wrench.adjustable.fill" && !$0.added }.count == 2, "Shortcuts' Wrench and Wrench Adjustable both stay")
check(all.contains { $0.symbol == "person.number.sign.rectangle.fill" } && !all.contains { $0.symbol == "person.number.sign.rectangle" }, "the ID card is offered filled only")
check(all.contains { $0.symbol == "desktopcomputer" }, "a symbol with no fill keeps its name")
for symbol in ["laptopcomputer", "ipad", "faceid", "touchid", "printer.fill", "tent.fill", "bold", "italic", "underline"] {
    check(all.contains { $0.symbol == symbol }, "\(symbol), offered before Shortcuts' list, is back")
}
let unknown = Set(all.filter { $0.since == nil }.map(\.symbol)).filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil }
check(unknown.isEmpty, "every symbol drawn on the oldest OS exists: \(unknown.sorted().prefix(10))")
// The square root of x: one drawing under two names in iOS, shown once, and a card carrying the older name still finds it.
check(all.filter { $0.symbol == "radicand.squareroot" || $0.symbol == "x.squareroot" }.count == 1, "the square root of x is shown once")
check(ShortcutsSymbolCatalog.drawing(of: "x.squareroot") == "radicand.squareroot", "the older name leads to the drawing shown")
check(ShortcutsSymbolCatalog.drawing(of: "star.fill") == "star.fill", "a current name is its own drawing")
// Shortcuts' symbols that are SF Symbols and were once left out or shown as another drawing.
for symbol in ["tv.and.hifispeaker.fill", "applewatch.radiowaves.left.and.right", "iphone.radiowaves.left.and.right", "applewatch.side.right",
               "homepod.fill", "homepodmini.fill", "homepod.2.fill", "basketball.fill", "baseball.fill", "soccerball.inverse", "camera.filters"] {
    check(shortcuts.contains(symbol), "\(symbol) is offered as Shortcuts' own")
}
// A drawing of Shortcuts' own is never stood in for by another symbol.
for name in ["Rocket", "Pile Of Poop", "Skull", "Calculator", "Face With Starry Eyes", "Tiger", "Cartoon Heart"] {
    check(!all.contains { $0.spokenName == name && !$0.added }, "\(name) has no SF Symbol and no stand-in")
}
// Sizes: most symbols at full size, the wide and tall ones smaller, none larger.
check(all.allSatisfy { $0.scale > 0.5 && $0.scale <= 1 }, "every scale is between a half and one")
check(all.first { $0.symbol == "bicycle" }.map { $0.scale < 0.85 } == true, "the bicycle is drawn smaller, as Shortcuts draws it (33 pt of 42.5)")
check(all.first { $0.symbol == "car.fill" }?.scale == 1, "the car is drawn at full size")

if failures == 0 { print("ChooseIconSearch: all pass (\(all.count) cells, \(shortcuts.count) of Shortcuts' symbols, \(added.count) of Cutling's own)") }
exit(failures == 0 ? 0 : 1)
