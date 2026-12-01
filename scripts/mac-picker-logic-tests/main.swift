// Run: scripts/mac-picker-logic-tests/run.sh  (compiles Cutling/Mac/MacPickerLogic.swift with this file and runs it)
import Foundation

var failures = 0
func check(_ name: String, _ ok: Bool) {
    if ok { print("ok   \(name)") } else { print("FAIL \(name)"); failures += 1 }
}

// A value with line breaks shows on one line (MP-2 criterion 2).
check("a\\nb reads a b", MacPickerLogic.oneLine("a\nb") == "a b")
check("blank lines and indents collapse", MacPickerLogic.oneLine("  a \n\n   b\r\nc ") == "a b c")
check("only line breaks is empty", MacPickerLogic.oneLine("\n\n") == "")

// Arrow keys stop at the ends and do not wrap (MP-3 contexts).
check("down from the last row stays", MacPickerLogic.moved(4, by: 1, count: 5) == 4)
check("up from the first row stays", MacPickerLogic.moved(0, by: -1, count: 5) == 0)
check("down moves one", MacPickerLogic.moved(1, by: 1, count: 5) == 2)

// The selection after a removal and after a search removes the selected row.
check("removing a middle row selects the next", MacPickerLogic.selection(afterRemoving: "b", from: ["a", "b", "c"]) == "c")
check("removing the last row selects the one before", MacPickerLogic.selection(afterRemoving: "c", from: ["a", "b", "c"]) == "b")
check("removing the only row selects nothing", MacPickerLogic.selection(afterRemoving: "a", from: ["a"]) == nil)
check("a chosen row still on screen stays selected", MacPickerLogic.effectiveSelection("b", in: ["a", "b"]) == "b")
check("a chosen row gone selects the first", MacPickerLogic.effectiveSelection("z", in: ["a", "b"]) == "a")
check("an empty list selects nothing", MacPickerLogic.effectiveSelection("z", in: [String]()) == nil)

// History is headed by day.
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "UTC")!
let noon = Date(timeIntervalSince1970: 1_796_000_000)
let groups = MacPickerLogic.groupedByDay([noon, noon.addingTimeInterval(-60), noon.addingTimeInterval(-86_400)], date: { $0 }, calendar: calendar)
check("two days make two groups", groups.count == 2 && groups[0].items.count == 2 && groups[1].items.count == 1)

// The kind a history row names.
check("a link is a URL", HistoryKind.of("https://cutling.matsuokengo.com", isCode: false) == .url)
check("an address is Email", HistoryKind.of("alex@example.com", isCode: false) == .email)
check("a phone number is a Phone Number", HistoryKind.of("+1 (555) 014-2233", isCode: false) == .phone)
check("a tracking number is Text", HistoryKind.of("1Z 999 AA1 01 2345 6784", isCode: false) == .text)
check("an IBAN is Text", HistoryKind.of("DE89 3704 0044 0532 0130 00", isCode: false) == .text)
check("a sentence with a link is Text", HistoryKind.of("see https://example.com now", isCode: false) == .text)
check("code is Code", HistoryKind.of("let x = 1;", isCode: true) == .code)
check("an image is Image", HistoryKind.of("Screenshot", isImage: true, isCode: false) == .image)

// The fill-in's arrow keys.
check("down from nothing takes the first choice", MacPickerLogic.choice(after: nil, step: 1, in: ["Sarah", "Alex"]) == "Sarah")
check("down from the first takes the second", MacPickerLogic.choice(after: "Sarah", step: 1, in: ["Sarah", "Alex"]) == "Alex")
check("up from typed text takes the last", MacPickerLogic.choice(after: "Sa", step: -1, in: ["Sarah", "Alex"]) == "Alex")
check("no choices gives nothing", MacPickerLogic.choice(after: nil, step: 1, in: []) == nil)

// Search forgives typos: a word may be one slip off from four letters, two from eight, and a half-typed word still counts.
check("an exact piece matches", MacPickerLogic.fuzzyMatches("addr", in: "home address 12") )
check("a swapped pair matches", MacPickerLogic.fuzzyMatches("adress", in: "home address 12"))
check("a missing letter matches", MacPickerLogic.fuzzyMatches("hoem", in: "home address"))
check("a wrong letter matches", MacPickerLogic.fuzzyMatches("adrdess", in: "home address"))
check("a half-typed word with a slip matches", MacPickerLogic.fuzzyMatches("adrde", in: "home address"))
check("every word of the search must match", !MacPickerLogic.fuzzyMatches("hoem zebra", in: "home address"))
check("two slips in a short word do not match", !MacPickerLogic.fuzzyMatches("hxxe", in: "home address"))
check("a three-letter word takes no slip", !MacPickerLogic.fuzzyMatches("hxm", in: "home address"))
check("an unrelated word does not match", !MacPickerLogic.fuzzyMatches("invoice", in: "home address"))
check("two slips in a long word match", MacPickerLogic.fuzzyMatches("signatrue block", in: "email signature block"))
check("an empty search matches", MacPickerLogic.fuzzyMatches("", in: "x"))
check("the quick hotkey digit maps to a row index", MacPickerLogic.rowIndex(forDigit: "1") == 0 && MacPickerLogic.rowIndex(forDigit: "9") == 8)
check("zero and letters are no row", MacPickerLogic.rowIndex(forDigit: "0") == nil && MacPickerLogic.rowIndex(forDigit: "a") == nil)

// Every string on the selected row clears 4.5:1 (the ink does not change with the appearance, so light and dark are the same numbers).
for appearance in ["light", "dark"] {
    for (name, ratio) in PickerSelectionInk.strings {
        check("selected row, \(appearance): \(name) \(String(format: "%.2f", ratio)):1 >= 4.5", ratio >= 4.5)
    }
}
check("white on the bright #17BB8A would fail (2.47:1)", PickerSelectionInk.contrast((255, 255, 255), (23, 187, 138)) < 3)
check("white on the deep green is 5.89:1", abs(PickerSelectionInk.contrast((255, 255, 255), PickerSelectionInk.fill) - 5.89) < 0.02)

exit(failures == 0 ? 0 : 1)
