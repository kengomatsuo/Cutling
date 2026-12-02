// Runs every case of the fill-in logic (Ifs, lookups, Shortcut results and their kept values) through the app's own
// Placeholders.swift and ShortcutResults.swift, compiled for this Mac, and prints each failure:
//
//   scripts/logic-check/run.sh
//
// The project has no unit test target; these files are Foundation only, so they compile here as they are.

import Foundation

var failures = 0
var passed = 0
func check(_ ok: Bool, _ what: String, file: String = #file, line: Int = #line) {
    if ok { passed += 1 } else { failures += 1; print("FAIL line \(line): \(what)") }
}
func eq<T: Equatable>(_ got: T, _ want: T, _ what: String, line: Int = #line) {
    check(got == want, "\(what): got \(String(reflecting: got)), want \(String(reflecting: want))", line: line)
}

// A fixed clock: Wednesday 2026-12-02 10:30 in UTC, en_US.
var utc = Calendar(identifier: .gregorian)
utc.timeZone = TimeZone(identifier: "UTC")!
utc.locale = Locale(identifier: "en_US")
func at(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int) -> Date {
    utc.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
}
let wednesday = at(2026, 12, 2, 10, 30)
let saturday = at(2026, 12, 5, 18, 0)

func render(_ source: String, _ values: [String: String]? = [:], now: Date = wednesday, latest: [String: String] = [:]) -> String {
    let context = Placeholders.Context(values: values, now: now, locale: Locale(identifier: "en_US"),
                                       timeZone: TimeZone(identifier: "UTC")!, clipboard: nil, counters: [:], latest: latest)
    return Placeholders(source).render(context).text
}

// MARK: Conditions: every test, true and false

typealias C = Placeholders.Condition
let parsed: [(String, C?)] = [
    ("Plan is \"Pro\"", C(subject: "Plan", test: .equals("Pro"))),
    ("Plan is Pro", C(subject: "Plan", test: .equals("Pro"))),
    ("Plan is 'Pro'", C(subject: "Plan", test: .equals("Pro"))),
    ("Plan is “Pro”", C(subject: "Plan", test: .equals("Pro"))),
    ("Plan is not Pro", C(subject: "Plan", test: .notEquals("Pro"))),
    ("Note contains urgent", C(subject: "Note", test: .contains("urgent"))),
    ("Name is empty", C(subject: "Name", test: .empty)),
    ("Name is not empty", C(subject: "Name", test: .notEmpty)),
    ("day is weekend", C(subject: "day", test: .equals("weekend"))),
    ("day is not Monday", C(subject: "day", test: .notEquals("Monday"))),
    ("time before 12:00", C(subject: "time", test: .before(720))),
    ("time after 17", C(subject: "time", test: .after(1020))),
    ("time after 9:05", C(subject: "time", test: .after(545))),
    ("time before 25:00", nil),
    ("time before 12:60", nil),
    ("time is 12:00", nil),
    ("Plan before 12:00", nil),
    ("Plan", nil),
    ("is Pro", nil),
    ("{Plan} is Pro", nil),
    ("Status is not empty", C(subject: "Status", test: .notEmpty)),
    ("Note is empty please", C(subject: "Note", test: .equals("empty please"))),
    ("Gift is it", C(subject: "Gift", test: .equals("it"))),
]
for (text, want) in parsed { eq(Placeholders.condition(text), want, "condition(\(text))") }

let values = ["plan": "Pro", "note": "This is URGENT now", "name": "", "café": "Crème"]
let holds: [(C, Bool)] = [
    (C(subject: "Plan", test: .equals("pro")), true),          // case ignored
    (C(subject: "Plan", test: .equals(" Pro ")), true),        // spaces ignored
    (C(subject: "Plan", test: .equals("Free")), false),
    (C(subject: "Plan", test: .notEquals("Free")), true),
    (C(subject: "Plan", test: .notEquals("PRO")), false),
    (C(subject: "Note", test: .contains("urgent")), true),
    (C(subject: "Note", test: .contains("later")), false),
    (C(subject: "Note", test: .contains("")), false),
    (C(subject: "Name", test: .empty), true),
    (C(subject: "Name", test: .notEmpty), false),
    (C(subject: "Missing", test: .empty), true),                // never written reads empty
    (C(subject: "Missing", test: .equals("")), true),
    (C(subject: "Café", test: .equals("creme")), true),         // accents ignored
    (C(subject: "Plan", test: .before(600)), false),            // clock tests only on time
]
for (condition, want) in holds { eq(Placeholders.holds(condition, values, now: wednesday, calendar: utc), want, "holds(\(condition))") }

// Day and time, on a Wednesday 10:30 and a Saturday 18:00.
let clock: [(String, Date, Bool)] = [
    ("day is weekend", wednesday, false), ("day is weekend", saturday, true),
    ("day is weekday", wednesday, true), ("day is weekday", saturday, false),
    ("day is Wednesday", wednesday, true), ("day is wednesday", wednesday, true), ("day is Thursday", wednesday, false),
    ("day is not Wednesday", wednesday, false), ("day is Saturday", saturday, true),
    ("day is Funday", wednesday, false), ("day is not Funday", wednesday, true),
    ("time before 12:00", wednesday, true), ("time before 10:30", wednesday, false), ("time after 10:30", wednesday, true),
    ("time after 17:00", saturday, true), ("time before 18:00", saturday, false), ("time after 0", wednesday, true),
    ("time before 24", saturday, true),
]
for (text, date, want) in clock {
    eq(Placeholders.holds(Placeholders.condition(text)!, [:], now: date, calendar: utc), want, "\(text) at \(date)")
}

// MARK: Ifs: chains, Otherwise, nesting, defaults, broken markers

let chain = "{#if Plan is Pro}A{:else if Plan is Team}B{:else if Plan contains free}C{:else}D{/if}"
eq(render(chain, ["plan": "Pro"]), "A", "first arm")
eq(render(chain, ["plan": "team"]), "B", "second arm")
eq(render(chain, ["plan": "Free trial"]), "C", "third arm")
eq(render(chain, ["plan": "Other"]), "D", "Otherwise")
// Plan is compared with two values, so it is asked as a choice (Pro, Team) and reads its first option until filled.
eq(render(chain, [:]), "A", "nothing filled reads the choice's default")
eq(render("{#if Plan is Pro}A{/if}!", ["plan": "Team"]), "!", "no arm holds, no Otherwise")
eq(render("{#if Plan is Pro}A{:else if Plan is Pro}B{/if}", ["plan": "Pro"]), "A", "the first that holds wins")
eq(render("{Plan: Pro | Team}{#if Plan is Pro} pays{:else} free{/if}", [:]), "Pro pays", "unfilled choice reads its default")
eq(render("{Plan: Pro | Team}{#if Plan is Pro} pays{:else} free{/if}", ["plan": "Team"]), "Team free", "choice decides")
let nested = "{#if A is 1}x{#if B is 2}y{:else}z{/if}{:else}w{/if}"
eq(render(nested, ["a": "1", "b": "2"]), "xy", "nested inner arm")
eq(render(nested, ["a": "1", "b": "3"]), "xz", "nested inner Otherwise")
eq(render(nested, ["a": "0", "b": "2"]), "w", "outer Otherwise skips the inner If")
eq(render("Hi {#if Name is not empty}{Name}{:else}there{/if}!", ["name": "Ana"]), "Hi Ana!", "blank inside an arm")
eq(render("Hi {#if Name is not empty}{Name}{:else}there{/if}!", ["name": "  "]), "Hi there!", "spaces count as empty")
eq(render("a{/if}b"), "a{/if}b", "End If with no If is text")
eq(render("a{:else}b"), "a{:else}b", "Otherwise with no If is text")
eq(render("a{#if X is 1}b"), "a{#if X is 1}b", "unclosed If is text")
eq(render("{#if X is 1}a{:else}b{:else}c{/if}", ["x": "2"]), "b", "a second Otherwise is never reached")
eq(render("{#if day is weekend}rest{:else}work{/if}", [:], now: saturday), "rest", "day If on Saturday")
eq(render("{#if time before 12:00}{greeting}{:else}later{/if}", [:]), "Good morning", "time If at 10:30")

// MARK: Lookups

let courier = "{#lookup Courier: JNE = jne.co.id | J&T = jet.co.id | * = our page}"
eq(render(courier, ["courier": "jne"]), "jne.co.id", "lookup row, case ignored")
eq(render(courier, ["courier": "J&T"]), "jet.co.id", "lookup second row")
eq(render(courier, ["courier": "SiCepat"]), "our page", "lookup falls back to *")
eq(render("{#lookup Courier: JNE = jne.co.id}", ["courier": "x"]), "", "no match and no * types nothing")
eq(render("{#lookup Op: a \\= b = eq | c \\| d = bar}", ["op": "a = b"]), "eq", "escaped equals in a key")
eq(render("{#lookup Op: a \\= b = eq | c \\| d = bar}", ["op": "c | d"]), "bar", "escaped bar in a key")
let table = Placeholders.Lookup(subject: "Op", rows: [.init(key: "a=b", value: "x|y")], fallback: "f=g")
eq(Placeholders.lookup(String(Placeholders.lookupToken(table).dropFirst("#lookup ".count))), table, "lookup round trip")
eq(Placeholders.lookup("Courier JNE = x"), nil, "lookup without colon")
eq(Placeholders.lookup("Courier: nothing here"), nil, "lookup without rows")
let lookupFields = Placeholders("{#lookup Courier: JNE = a | TIKI = b}").fields
eq(lookupFields.map(\.label), ["Courier"], "a lookup's subject is asked for")
eq(lookupFields.first?.options ?? [], ["JNE", "TIKI"], "its keys are the choices")

// MARK: Fields an If asks for

eq(Placeholders("{#if Size is S}s{:else if Size is M}m{/if}").fields.first?.options ?? [], ["S", "M"],
   "a subject compared with two values becomes a choice")
eq(Placeholders("{#if Size is S}s{/if}").fields.first?.options ?? ["x"], [], "one compared value stays a blank")
eq(Placeholders("{#if time before 12:00}a{/if}").fields.count, 0, "time asks nothing")
eq(Placeholders("{#if day is weekend}a{/if}").fields.count, 0, "day asks nothing")
let live = Placeholders("{Kind: Gift | Order}{#if Kind is Gift}{Recipient}{:else}{Order #}{/if}")
eq(live.liveFields([:]).map(\.label), ["Kind", "Recipient"], "live fields follow the default arm")
eq(live.liveFields(["kind": "Order"]).map(\.label), ["Kind", "Order #"], "live fields follow the chosen arm")
eq(live.fields.map(\.label), ["Kind", "Recipient", "Order #"], "all fields across arms")

// MARK: Shortcut result tokens

func shortcutRef(_ token: String) -> Placeholders.ShortcutRef? { Placeholders(token).shortcuts.first?.shortcut }
eq(shortcutRef("{shortcut name=\"Weather\"}"), .init(name: "Weather"), "name only")
eq(shortcutRef("{shortcut name=\"Track\" input=\"Order #\"}"), .init(name: "Track", input: "Order #"), "with input")
eq(shortcutRef("{shortcut name=\"Rate\" fresh=\"30m\"}"), .init(name: "Rate", fresh: 1800), "fresh minutes")
eq(shortcutRef("{shortcut name=\"Rate\" fresh=\"2h\"}"), .init(name: "Rate", fresh: 7200), "fresh hours")
eq(shortcutRef("{shortcut name=\"Rate\" fresh=\"3\"}"), .init(name: "Rate", fresh: 10800), "fresh bare number is hours")
eq(shortcutRef("{shortcut name=\"Rate\" fresh=\"1d\"}"), .init(name: "Rate", fresh: 86400), "fresh days")
eq(shortcutRef("{shortcut name=\"Rate\" fresh=\"0m\"}"), .init(name: "Rate"), "fresh zero falls back to an hour")
eq(shortcutRef("{shortcut name=\"Rate\" fresh=\"1w\"}"), .init(name: "Rate"), "fresh unknown unit falls back")
eq(shortcutRef("{shortcut name=\"Rate\" input=\"  \"}"), .init(name: "Rate"), "blank input is none")
eq(shortcutRef("{shortcut name=“Curly”}"), .init(name: "Curly"), "curly quotes")
eq(shortcutRef("{shortcut name=\"\"}"), nil, "empty name is not a Shortcut result")
eq(shortcutRef("{shortcut name=Weather}"), nil, "unquoted name is not a Shortcut result")
for ref in [Placeholders.ShortcutRef(name: "A \"b\""), .init(name: "T", input: "Order #", fresh: 5400), .init(name: "D", fresh: 172800), .init(name: "H", fresh: 7200)] {
    let back = shortcutRef("{" + Placeholders.shortcutText(ref) + "}")
    eq(back, Placeholders.ShortcutRef(name: ref.name.replacingOccurrences(of: "\"", with: "'"), input: ref.input, fresh: ref.fresh), "shortcutText round trip \(ref)")
}
let withInput = Placeholders("{shortcut name=\"Track\" input=\"Order #\"}")
eq(withInput.fields.map(\.label), ["Order #", "Track"], "a Shortcut result's input blank is asked first")
eq(Placeholders("{Weather} {shortcut name=\"Weather\"}").fields.map(\.key), ["weather", "shortcut:weather"],
   "a blank and a Shortcut result with one name stay apart")
eq(Placeholders("{shortcut name=\"Weather\"}").fields.first?.valueKind, nil, "a Shortcut result gets no value suggestions")

// Rendering a Shortcut result: a run's value, a kept value where nothing runs, the token as written otherwise.
let weather = "It is {shortcut name=\"Weather\"} today"
eq(render(weather, ["shortcut:weather": "sunny"]), "It is sunny today", "value from a run")
eq(render(weather, nil, latest: ["shortcut:weather": "rainy"]), "It is rainy today", "kept value where nothing runs")
eq(render(weather, nil), weather, "nothing kept: the token stays as written")
eq(render(weather, [:]), "It is  today", "filled with nothing types nothing")
eq(render("{#if Weather is sunny}🌞{:else}☁️{/if}{shortcut name=\"Weather\"}", ["shortcut:weather": "Sunny"]), "🌞Sunny",
   "an If reads a Shortcut result by its name")
eq(render("{#if Weather contains rain}☔{/if}{shortcut name=\"Weather\"}", ["shortcut:weather": "Light rain"]), "☔Light rain", "contains on a Shortcut result")
eq(render("{#if Weather contains rain}☔{/if}", ["shortcut:weather": "Light rain"]), "", "an If on a name with no Shortcut result in the text asks a blank, which is empty")
eq(render("{#if Weather is empty}none{/if}", ["shortcut:weather": ""]), "none", "an empty result is empty")
eq(render("{#lookup Weather: sunny = 🌞 | * = ?}{shortcut name=\"Weather\"}", ["shortcut:weather": "SUNNY"]), "🌞SUNNY",
   "a lookup reads a Shortcut result")
eq(render("{#if Weather is sunny}a{:else}b{/if}{Weather}{shortcut name=\"Weather\"}", ["weather": "sunny", "shortcut:weather": "rain"]),
   "asunnyrain", "a blank named like the shortcut wins in an If")

// MARK: Kept results (ShortcutResults)

eq(ShortcutResults.clean(nil), nil, "clean nil")
eq(ShortcutResults.clean(""), nil, "clean empty")
eq(ShortcutResults.clean(" \n\t\n"), nil, "clean whitespace")
eq(ShortcutResults.clean("hi\n\n"), "hi", "clean drops trailing line breaks")
eq(ShortcutResults.clean("hi\r\n"), "hi", "clean drops CRLF")
eq(ShortcutResults.clean("  hi  "), "  hi  ", "clean keeps inner spaces")
eq(ShortcutResults.clean("a\nb\n"), "a\nb", "clean keeps inner lines")
eq(ShortcutResults.clean(String(repeating: "x", count: 2500))?.count, 2000, "clean caps at 2000")
eq(ShortcutResults.clean(String(repeating: "👨‍👩‍👧", count: 2001))?.count, 2000, "cap counts characters, not bytes")
eq(ShortcutResults.key(name: " Track ", input: " AB12 "), ShortcutResults.key(name: "track", input: "ab12"), "keys ignore case and edges")
check(ShortcutResults.key(name: "Track", input: nil) == ShortcutResults.key(name: "Track", input: ""), "no input and empty input share a key")
check(ShortcutResults.key(name: "Track", input: "a") != ShortcutResults.key(name: "Track", input: "b"), "inputs keep apart")

let dir = FileManager.default.temporaryDirectory.appendingPathComponent("logic-check-\(UUID().uuidString)")
try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
let file = dir.appendingPathComponent("ShortcutResults.json")
let t0 = at(2026, 12, 2, 9, 0)
check(!ShortcutResults.save("  \n", name: "Weather", input: nil, now: t0, to: file), "saving nothing keeps nothing")
eq(ShortcutResults.all(from: file).count, 0, "no file written for nothing")
check(ShortcutResults.save("sunny\n", name: "Weather", input: nil, now: t0, to: file), "save")
eq(ShortcutResults.latest(name: "weather", input: nil, from: file)?.value, "sunny", "latest reads it back cleaned")
check(ShortcutResults.save("rain", name: "WEATHER", input: nil, now: t0.addingTimeInterval(60), to: file), "save again")
eq(ShortcutResults.latest(name: "Weather", input: nil, from: file)?.value, "rain", "a newer result replaces")
ShortcutResults.save("Delivered", name: "Track", input: "AB12", now: t0, to: file)
ShortcutResults.save("In transit", name: "Track", input: "CD34", now: t0, to: file)
eq(ShortcutResults.latest(name: "Track", input: "ab12", from: file)?.value, "Delivered", "per input")
eq(ShortcutResults.latest(name: "Track", input: "CD34", from: file)?.value, "In transit", "per input 2")
eq(ShortcutResults.latest(name: "Track", input: nil, from: file)?.value, nil, "no input has none")

let weatherField = Placeholders("{shortcut name=\"Weather\"}").fields[0]
let trackFields = Placeholders("{shortcut name=\"Track\" input=\"Order #\"}").shortcuts
let shortFresh = Placeholders("{shortcut name=\"Weather\" fresh=\"30m\"}").fields[0]
let after = { (minutes: Double) in t0.addingTimeInterval(60 + minutes * 60) }
eq(ShortcutResults.fresh([weatherField], values: [:], now: after(59), from: file), ["shortcut:weather": "rain"], "fresh inside the hour")
eq(ShortcutResults.fresh([weatherField], values: [:], now: after(60), from: file), ["shortcut:weather": "rain"], "fresh at exactly the hour")
eq(ShortcutResults.fresh([weatherField], values: [:], now: after(61), from: file), [:], "stale after the hour")
eq(ShortcutResults.fresh([shortFresh], values: [:], now: after(31), from: file), [:], "fresh=30m stale at 31")
eq(ShortcutResults.fresh(trackFields, values: ["order #": "AB12"], now: t0, from: file), ["shortcut:track": "Delivered"], "fresh for its input")
eq(ShortcutResults.fresh(trackFields, values: ["order #": "ZZ99"], now: t0, from: file), [:], "no result for another input")
eq(ShortcutResults.fresh(trackFields, values: [:], now: t0, from: file), [:], "input blank still empty: none yet")
eq(ShortcutResults.fresh(trackFields, values: ["order #": ""], now: t0, from: file), [:], "input blank empty string: none yet")
eq(ShortcutResults.input(of: trackFields[0], values: ["order #": "AB12"]), "AB12", "input of a field")
eq(ShortcutResults.input(of: trackFields[0], values: [:]), "", "input of an unfilled field is empty")
eq(ShortcutResults.input(of: weatherField, values: ["order #": "x"]), nil, "a result with no input has none")
check(ShortcutResults.latest(for: weatherField, values: [:], from: file) != nil, "latest(for:) without input")
let past = ShortcutResults.Entry(value: "x", date: t0.addingTimeInterval(3600))
check(ShortcutResults.isFresh(past, for: weatherField, now: t0), "a result dated ahead counts as fresh")
check(!ShortcutResults.isFresh(past, for: Placeholders.Field(label: "x", options: []), now: t0), "a plain blank is never fresh")

for i in 0..<205 { ShortcutResults.save("v\(i)", name: "N\(i)", input: nil, now: t0.addingTimeInterval(Double(1000 + i)), to: file) }
let kept = ShortcutResults.all(from: file)
eq(kept.count, 200, "the file keeps 200 results")
check(kept[ShortcutResults.key(name: "N204", input: nil)] != nil, "the newest is kept")
check(kept[ShortcutResults.key(name: "Weather", input: nil)] == nil, "the oldest go first")
try! "not json".write(to: file, atomically: true, encoding: .utf8)
eq(ShortcutResults.all(from: file).count, 0, "a broken file reads as none")
check(ShortcutResults.save("ok", name: "W", input: nil, now: t0, to: file), "saving over a broken file")
eq(ShortcutResults.all(from: file).count, 1, "and starts fresh")
eq(ShortcutResults.all(from: dir.appendingPathComponent("missing.json")).count, 0, "no file reads as none")
check(!ShortcutResults.save("x", name: "W", input: nil, now: t0, to: nil), "no App Group: nothing saved")
try? FileManager.default.removeItem(at: dir)

// MARK: Written conditions round trip

for condition in [C(subject: "Plan", test: .equals("Pro")), C(subject: "Plan", test: .notEquals("A is B")), C(subject: "Note", test: .contains("x")),
                  C(subject: "Name", test: .empty), C(subject: "Name", test: .notEmpty), C(subject: "time", test: .before(545)),
                  C(subject: "time", test: .after(1020)), C(subject: "day", test: .equals("weekend"))] {
    eq(Placeholders.condition(Placeholders.conditionText(condition)), condition, "conditionText round trip")
}

print("logic-check: \(passed) passed, \(failures) failed")
exit(failures == 0 ? 0 : 1)
