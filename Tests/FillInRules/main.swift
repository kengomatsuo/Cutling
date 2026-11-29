import Foundation

// Stubs for what FillIn.swift and FillInPills.swift hold in the app, which pull in the whole store.
enum FillInMemory {
    static let maxValueLength = 200
    nonisolated(unsafe) static var recentValues: [String: [String]] = [:]
    static func recent(for field: Placeholders.Field) -> [String] { recentValues[field.key] ?? [] }
}
enum FillInClock { static var now: Date { Date(timeIntervalSince1970: 1_795_928_400) } }
extension Placeholders.Context {
    static func now(values: [String: String]? = [:], clipboard: String? = nil) -> Self {
        Self(values: values, now: FillInClock.now, locale: Locale(identifier: "en_US"), timeZone: TimeZone(identifier: "UTC")!,
             clipboard: clipboard, counters: [:])
    }
}

setvbuf(stdout, nil, _IONBF, 0)
var fails = 0
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { print("ok  ", name) } else { fails += 1; print("FAIL", name, "\n   got: \(got)\n  want: \(want)") }
}

/// A session started as the keyboard and the Messages app start one.
/// Braces in `text` are Cutling's own, as a saved cutling marks them.
func session(_ text: String) -> FillSession {
    let marked = text.replacingOccurrences(of: "{", with: "{\(Placeholders.marker)")
    var s = FillSession(cutlingID: UUID(), chunks: [], fields: [], smartSpacing: false, source: marked, clipboard: "", auto: [])
    s.refresh()
    return s
}
func words(_ pieces: [FillInSentence.Piece]) -> String {
    pieces.map { if case .word(let w) = $0 { return w }; if case .field(let f) = $0 { return "[\(f.label)]" }; return "…" }.joined()
}

var s = session("Hi {Name}, your order ships today.")
check("one blank", s.fields.map(\.label), ["Name"])
let trims = FillInSentence.trims(s)
check("first trim is the whole sentence", words(trims[0].before) + "[Name]" + words(trims[0].after), "Hi [Name], your order ships today.")
check("the last trim is the blank alone", words(trims.last!.before) + words(trims.last!.after), "……")
check("words drop from the longer side first", words(trims[1].after), ", your order ships…")
check("spoken with the label", FillInSentence.spoken(s), "Hi Name, your order ships today.")

check("finished values fill a missing blank with its default", s.finishedValues[s.fields[0].key], "")
check("nothing given, nothing remembered", s.rememberedValues.isEmpty, true)
check("render with no value uses the default", FillInText.render(s.chunks, values: [:]).text, "Hi , your order ships today.")
s.values[s.fields[0].key] = "Maya"
check("render fills the value", FillInText.render(s.chunks, values: s.values).text, "Hi Maya, your order ships today.")
check("spoken with the value", FillInSentence.spoken(s), "Hi Maya, your order ships today.")
check("a given value is remembered", s.rememberedValues, [s.fields[0].key: "Maya"])
s.suggested = [s.fields[0].key]
check("a suggestion is not remembered", s.rememberedValues.isEmpty, true)
s.suggested = nil

let cursor = session("Dear {Name},{cursor} thanks")
check("cursor offset counts what follows", FillInText.render(cursor.chunks, values: [cursor.fields[0].key: "Al"]).afterCursor, 7)

// Values offered: the current value first, then values used before, at most `room`.
var named = session("Hi {Name}")
FillInMemory.recentValues[named.fields[0].key] = ["Maya", "Jonas", "Aiko", "Sam", "Lea", "Noor"]
check("recent values, room 5", FillInValues.choices(for: named, room: 5).map(\.text), ["Maya", "Jonas", "Aiko", "Sam", "Lea"])
named.values[named.fields[0].key] = "Ola"
check("the current value leads and is chosen", FillInValues.choices(for: named, room: 3).map { "\($0.text)\($0.chosen ? "*" : "")" }, ["Ola*", "Maya", "Jonas"])

let choice = session("Size {Size: S | M | L}")
check("a choice shows its options, the first chosen", FillInValues.choices(for: choice, room: 6).map { "\($0.text)\($0.chosen ? "*" : "")" },
      ["S*", "M", "L"])

print(fails == 0 ? "all fill-in rule checks passed" : "\(fails) failed")
exit(fails == 0 ? 0 : 1)
