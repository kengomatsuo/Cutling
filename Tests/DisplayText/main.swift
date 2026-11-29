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

if failures == 0 { print("all passed") } else { print("\(failures) failed"); exit(1) }
