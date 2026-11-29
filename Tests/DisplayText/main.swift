import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String, _ note: String = "", line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

let mark = "\u{0301}"
// Combining marks stack without end in Zalgo text; a line keeps six on a letter.
check(("a" + String(repeating: mark, count: 50)).limitingCombiningMarks().unicodeScalars.count == 7, "a stack of 50 marks is cut to 6")
check(("ab" + String(repeating: mark, count: 50)).limitingCombiningMarks().unicodeScalars.count == 8, "each letter gets its own six")
check((("a" + String(repeating: mark, count: 9)) + ("b" + String(repeating: mark, count: 9))).limitingCombiningMarks().unicodeScalars.count == 14, "two stacked letters both keep six")
check("Hello, world".limitingCombiningMarks() == "Hello, world", "plain text is untouched")
check("བྲྀ".limitingCombiningMarks() == "བྲྀ", "Tibetan's stacked vowels stay")
check("ที่".limitingCombiningMarks() == "ที่", "Thai tone marks stay")
check("👨‍👩‍👧‍👦".limitingCombiningMarks() == "👨‍👩‍👧‍👦", "a ZWJ family stays whole")
check("❤️".limitingCombiningMarks() == "❤️", "emoji with a variation selector stays")
check("".limitingCombiningMarks() == "", "empty stays empty")

// A name on a card is one line.
check("Name\nwith\r\nbreaks\u{2028}end".onOneLine == "Name with breaks end", "line breaks in a name read as spaces")
check("Plain name".onOneLine == "Plain name", "a name with no breaks is the same")

// Control characters draw as boxes; line breaks and tabs stay.
check("before\u{0000}after\u{0007}\u{001B}\u{007F}end".droppingControlCharacters == "beforeafterend", "NUL, bell, escape and delete go")
check("a\tb\nc\r\nd".droppingControlCharacters == "a\tb\nc\r\nd", "tab and line breaks stay")
check("👨‍👩‍👧‍👦 \u{200B}\u{202E}x".droppingControlCharacters == "👨‍👩‍👧‍👦 \u{200B}\u{202E}x", "joiners and bidi marks stay")

// A preview is stored when a cutling is saved: about 150 visible characters, cut where its markup is closed.
let marker = "\u{2060}"
check(DisplayPreview.value(String(repeating: "a", count: 10_000), rich: false).count == DisplayPreview.visibleLimit, "plain 10,000 is cut to the limit")
check(DisplayPreview.value("short", rich: false) == "short", "short text is whole")
check(DisplayPreview.value("", rich: false) == "", "empty is empty")
let blanks = String(repeating: "word ", count: 28) + "{\(marker)Customer name}"
check(DisplayPreview.value(blanks, rich: false) == String(repeating: "word ", count: 28), "a fill-in cut in two goes whole: \(DisplayPreview.value(blanks, rich: false).suffix(12))")
check(!DisplayPreview.value(String(repeating: "x", count: 149) + "{\(marker)Name}", rich: false).hasSuffix("{"), "a brace alone at the cut goes")
let bold = String(repeating: "plain ", count: 20) + "**" + String(repeating: "bold ", count: 100) + "** after"
check(DisplayPreview.value(bold, rich: true) == String(repeating: "plain ", count: 20), "a rich cut inside bold stops before its marker")
let link = String(repeating: "word ", count: 40) + "^[underlined phrase](underline: true) tail " + String(repeating: "more ", count: 50)
let cutLink = DisplayPreview.value(link, rich: true)
check(cutLink.contains("^[underlined phrase](underline: true)"), "a closed link stays whole")
let openLink = String(repeating: "word ", count: 58) + "^[underlined phrase](underline: true) tail " + String(repeating: "more ", count: 50)
check(!DisplayPreview.value(openLink, rich: true).contains("^"), "a link the cut would split is dropped with its caret")
check(DisplayPreview.value("**bold** and *italic*", rich: true) == "**bold** and *italic*", "short rich text is whole")
check(DisplayPreview.name("Name\nwith\u{0000}breaks") == "Name withbreaks", "a name is one line without controls")
check(DisplayPreview.name(String(repeating: "N", count: 500)).count == DisplayPreview.nameLimit, "a name is cut to the limit")

if failures == 0 { print("all passed") } else { print("\(failures) failed"); exit(1) }
