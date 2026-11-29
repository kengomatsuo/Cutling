import Foundation
var fails = 0
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { print("ok  ", name) } else { fails += 1; print("FAIL", name, "\n   got: \(got)\n  want: \(want)") }
}

// 2026-11-20 14:05 UTC, a Friday
let now = Date(timeIntervalSince1970: 1_795_183_500)
var ctx = Placeholders.Context(values: [:], now: now, locale: Locale(identifier: "en_US"), timeZone: TimeZone(identifier: "UTC")!)
/// Foundation puts a narrow no-break space before AM/PM; tests compare with a plain one.
func render(_ s: String, _ c: Placeholders.Context = ctx, markdown: Bool = false) -> String {
    Placeholders(s, markdown: markdown).render(c).text.replacingOccurrences(of: "\u{202F}", with: " ")
}

// Date stamps
check("date", render("Today is {date}."), "Today is Nov 20, 2026.")
check("date short", render("{date:short}"), "11/20/26")
check("date long", render("{date:long}"), "November 20, 2026")
check("date pattern", render("{date:yyyy-MM-dd}"), "2026-11-20")
check("time", render("{time}"), "2:05 PM")
check("datetime", render("{datetime}"), "Nov 20, 2026 at 2:05 PM")
check("day", render("{day}"), "Friday")
check("date +3d", render("{date +3d}"), "Nov 23, 2026")
check("date -1w", render("{date -1w}"), "Nov 13, 2026")
check("date +1M is a month", render("{date +1M:yyyy-MM-dd}"), "2026-12-20")
check("date +1mo is a month", render("{date +1mo:yyyy-MM-dd}"), "2026-12-20")
check("time +30m is minutes", render("{time +30m}"), "2:35 PM")
check("several offsets", render("{date +1y +2d:yyyy-MM-dd}"), "2027-11-22")
check("date +1y no spaces", render("{date+1y:yyyy}"), "2027")
check("time +2h", render("{time +2h}"), "4:05 PM")
check("case-insensitive name", render("{Date:yyyy}"), "2026")
var de = ctx; de.locale = Locale(identifier: "de_DE")
check("date follows locale", render("{date:long}", de), "20. November 2026")
check("day follows locale", render("{day}", de), "Freitag")
var th = ctx; th.locale = Locale(identifier: "th_TH")
check("pattern keeps Gregorian year", render("{date:yyyy}", th), "2026")

// Fill-in fields
let t = Placeholders("Hi {Name}, your {Plan: Basic | Pro} plan renews {date +30d:yyyy-MM-dd}. Thanks, {name}!")
check("fields unique in order", t.fields.map(\.label), ["Name", "Plan"])
check("options", t.fields[1].options, ["Basic", "Pro"])
var filled = ctx; filled.values = ["name": "Sarah", "plan": "Pro"]
check("filled", t.render(filled).text, "Hi Sarah, your Pro plan renews 2026-12-20. Thanks, Sarah!")
check("defaults when empty", t.render(ctx).text, "Hi , your Basic plan renews 2026-12-20. Thanks, !")
var raw = ctx; raw.values = nil
check("unfilled keeps source", t.render(raw).text, "Hi {Name}, your {Plan: Basic | Pro} plan renews 2026-12-20. Thanks, {name}!")
check("default value", Placeholders("{City: Jakarta}").fields.first?.options, ["Jakarta"])
check("unicode label", Placeholders("{名前}さん").fields.first?.label, "名前")
check("label with #", Placeholders("Order {Order #}").fields.first?.label, "Order #")

// Things that are not tokens
check("code braces", Placeholders("func a() { return 1 }").hasTokens, false)
check("spaced label is text", Placeholders("{ Name }").hasTokens, false)
check("spaced stamp still works", render("{ date:yyyy }"), "2026")
check("json", Placeholders(#"{"a": 1}"#).hasTokens, false)
check("empty braces", Placeholders("{}").hasTokens, false)
check("multi-line braces", Placeholders("{Name\n}").hasTokens, false)
check("label too long", Placeholders("{" + String(repeating: "a", count: 41) + "}").hasTokens, false)
check("template literal", Placeholders("${x}").fields.map(\.label), ["x"]) // documented: Code cutlings skip expansion
check("escaped brace plain", render(#"\{date} and {date:yyyy}"#), "{date} and 2026")
check("escaped brace markdown kept", render(#"\{date\}"#, markdown: true), #"\{date\}"#)
check("bad offset is text", Placeholders("{date +3x}").hasTokens, false)
check("unknown word is a field", Placeholders("{Company}").fields.first?.label, "Company")

// Markdown (Formatted cutlings): labels read through escapes, values escaped
let md = Placeholders(#"**Hi {first\_name}**"#, markdown: true)
check("markdown label unescaped", md.fields.first?.label, "first_name")
var mdv = ctx; mdv.values = ["first_name": "A*B"]
check("markdown value escaped", md.render(mdv, escape: { $0.replacingOccurrences(of: "*", with: #"\*"#) }).text, #"**Hi A\*B**"#)

// Cursor
let c = Placeholders("Dear {cursor},\nThanks")
let r = c.render(ctx)
check("cursor removed", r.text, "Dear ,\nThanks")
check("cursor offset", r.charactersAfterCursor, 8)
check("no cursor", Placeholders("x").render(ctx).charactersAfterCursor, nil)

// Clipboard
var clip = ctx; clip.clipboard = "PO-1234"
check("clipboard", render("Ref {clipboard}", clip), "Ref PO-1234")
check("clipboard unknown kept", render("Ref {clipboard}"), "Ref {clipboard}")

// Chunks for the keyboard
check("chunks", Placeholders("Hi {Name}, on {date:yyyy}{cursor}. Bye {Name}").chunks(ctx), [
    .text("Hi "), .field(Placeholders.Field(label: "Name", options: [])), .text(", on 2026"), .cursor, .text(". Bye "), .field(Placeholders.Field(label: "Name", options: [])),
])

// Raycast forms
let rc = Placeholders(#"{argument name="Tone" default="friendly" options="formal, friendly"} {date format="yyyy-MM-dd" offset="+2d"}"#)
check("raycast argument", rc.fields.first?.options, ["friendly", "formal"])
check("raycast date", rc.render(ctx).text, "friendly 2026-11-22")
check("raycast offsets", render(#"{date offset="+2y +5M" format="yyyy-MM"}"#), "2029-04")
check("raycast locale", render(#"{day locale="fr-FR"}"#), "vendredi")

// Marked mode: only braces Cutling inserted (with the invisible marker) are fill-ins.
let typedBraces = Placeholders("\\textbf{bold} and Hello {name}", marked: true)
check("marked: typed braces stay text", typedBraces.render(ctx).text, "\\textbf{bold} and Hello {name}")
check("marked: typed braces have no fields", typedBraces.hasTokens, false)
let markedReply = Placeholders("Hi {\u{2060}Name}, {\u{2060}date:yyyy-MM-dd}", marked: true)
var markedValues = ctx; markedValues.values = ["name": "Sarah"]
check("marked: inserted fill-in", markedReply.render(markedValues).text, "Hi Sarah, 2026-11-20")
check("marked: fields", markedReply.fields.map(\.label).joined(separator: ","), "Name")
check("marked helper", Placeholders.marked("date"), "{\u{2060}date}")

extension FillInEdit {
    /// The stamp with `change` applied; a blank is returned as it is.
    func changed(_ change: (inout Placeholders.Stamp) -> Void) -> FillInEdit {
        guard case .stamp(var stamp) = self else { return self }
        change(&stamp)
        return .stamp(stamp)
    }
}

// Editing a pill: a marked token read into a model and written back (FillInEdit.swift).
func edit(_ body: String) -> FillInEdit? { FillInEdit(token: Placeholders.marked(body)) }
check("edit: blank", edit("Name"), .blank(label: "Name", choices: []))
check("edit: blank with default", edit("City: Jakarta"), .blank(label: "City", choices: ["Jakarta"]))
check("edit: choice", edit("Plan: Basic | Pro | Team"), .blank(label: "Plan", choices: ["Basic", "Pro", "Team"]))
check("edit: raycast argument reads as a blank", edit(#"argument name="Tone" default="warm" options="warm, formal""#), .blank(label: "Tone", choices: ["warm", "formal"]))
check("edit: date", edit("date"), .stamp(Placeholders.Stamp(kind: .date)))
check("edit: date offset and style", edit("date +1d:long"), .stamp(Placeholders.Stamp(kind: .date, offset: [.init(amount: 1, unit: .day)], style: .long)))
check("edit: pattern", edit("date:yyyy-MM-dd"), .stamp(Placeholders.Stamp(kind: .date, style: .pattern("yyyy-MM-dd"))))
check("edit: cursor has nothing to edit", edit("cursor"), nil)
check("edit: clipboard has nothing to edit", edit("clipboard"), nil)
check("edit: a locale is not edited", edit(#"day locale="fr-FR""#), nil)
check("edit: text is not a pill", FillInEdit(token: "hello"), nil)
check("write: blank", FillInEdit.blank(label: "Name", choices: []).token, Placeholders.marked("Name"))
check("write: choice", FillInEdit.blank(label: "Plan", choices: ["Basic", "Pro"]).token, Placeholders.marked("Plan: Basic | Pro"))
check("write: label loses syntax characters", FillInEdit.blank(label: " {A:b|c}\n", choices: [" x ", ""]).token, Placeholders.marked("Abc: x"))
check("write: empty label is refused", FillInEdit.blank(label: "{}", choices: []).isValid, false)
check("write: a keyword label is refused", FillInEdit.blank(label: "Date", choices: []).isValid, false)
check("write: a normal label is valid", FillInEdit.blank(label: "Name", choices: []).isValid, true)
check("write: date", FillInEdit.stamp(.init(kind: .date)).token, Placeholders.marked("date"))
check("write: offsets and style", FillInEdit.stamp(.init(kind: .datetime, offset: [.init(amount: -3, unit: .day), .init(amount: 1, unit: .month)], style: .short)).token, Placeholders.marked("datetime -3d +1M:short"))
check("write: time in minutes", FillInEdit.stamp(.init(kind: .time, offset: [.init(amount: 30, unit: .minute)])).token, Placeholders.marked("time +30m"))
check("write: pattern", FillInEdit.stamp(.init(kind: .date, style: .pattern("HH:mm"))).token, Placeholders.marked("date:HH:mm"))
for body in ["Name", "Plan: A | B", "date", "day", "time +2h", "date +1y +2d:long", "date -1w:yyyy-MM-dd", "datetime:full", "City: Jakarta"] {
    check("round trip \(body)", edit(body)?.token, Placeholders.marked(body))
}

// A custom pattern from the date editor: written as typed, read back the same, refused when it cannot round-trip.
func pattern(_ p: String) -> FillInEdit { .stamp(.init(kind: .date, style: .pattern(p))) }
check("custom: pattern with spaces and quotes", pattern("EEEE d MMM 'at' h:mm a").token, Placeholders.marked("date:EEEE d MMM 'at' h:mm a"))
check("custom: pattern renders", render(pattern("EEEE d MMM 'at' h:mm a").token.replacingOccurrences(of: "\u{2060}", with: "")), "Friday 20 Nov at 2:05 PM")
check("custom: braces and line breaks dropped", pattern(" {yyyy}\n ").token, Placeholders.marked("date:yyyy"))
check("custom: round trip", edit("date -1d:EEE d MMM"), pattern("EEE d MMM").changed { $0.offset = [.init(amount: -1, unit: .day)] })
check("custom: empty pattern is refused", pattern("  ").isValid, false)
check("custom: braces only is refused", pattern("{}").isValid, false)
check("custom: a style word is refused", pattern("Long").isValid, false)
check("custom: a pattern is valid", pattern("yyyy").isValid, true)
check("custom: weekday pattern", render("{day:EEE}"), "Fri")

// A date pill's spoken name: the kind, then when.
let en = Locale(identifier: "en_US")
check("name: date", Placeholders.Stamp(kind: .date).name(locale: en), "Date")
check("name: weekday", Placeholders.Stamp(kind: .day).name(locale: en), "Weekday")
check("name: tomorrow", Placeholders.Stamp(kind: .date, offset: [.init(amount: 1, unit: .day)]).name(locale: en), "Date, Tomorrow")
check("name: in 3 days", Placeholders.Stamp(kind: .day, offset: [.init(amount: 3, unit: .day)]).name(locale: en), "Weekday, In 3 days")
check("name: time in 30 minutes", Placeholders.Stamp(kind: .time, offset: [.init(amount: 30, unit: .minute)]).name(locale: en), "Time, In 30 minutes")
check("name: a week ago", Placeholders.Stamp(kind: .datetime, offset: [.init(amount: -1, unit: .week)]).name(locale: en), "Date and Time, Last week")
check("moment: none", Placeholders.Stamp.moment([], locale: en), nil)
check("moment: German", Placeholders.Stamp.moment([.init(amount: 1, unit: .day)], locale: Locale(identifier: "de_DE")), "Morgen")

// Values read at use: week, time zone, greeting, place, clipboard parts, counters.
check("week number (ISO)", render("Week {week}"), "Week 47")
check("greeting afternoon", render("{greeting}"), "Good afternoon")
check("language", render("{language}"), "English")
check("country", render("{country}"), "United States")
check("currency", render("{currency}"), "USD")
var clipped = ctx; clipped.clipboard = "See https://example.com/a?b=1 or mail ana@example.com today"
check("clipboard link", render("{clipboard:link}", clipped), "https://example.com/a?b=1")
check("clipboard email", render("{clipboard:email}", clipped), "ana@example.com")
check("clipboard link missing", render("[{clipboard:link}]"), "[]")
check("link needs the clipboard", Placeholders("{clipboard:link}").usesClipboard, true)
check("counter starts at 1", render("INV-{counter}"), "INV-1")
var counted = ctx; counted.counters = ["": 7, "Invoice": 42]
check("counter next value", render("#{counter}", counted), "#7")
check("named counter", render("INV-{counter:Invoice}", counted), "INV-42")
check("counters listed once", Placeholders("{counter:Invoice} {counter:Invoice} {counter}").counters, ["Invoice", ""])
check("marked week", Placeholders(Placeholders.marked("week"), marked: true).render(ctx).text, "47")


// A blank's kind (FillInValueKind.swift): written as `suggest="…"`, read back, inferred from the label.
check("kind: written", FillInEdit.blank(label: "Order number", choices: [], suggest: .order).token, Placeholders.marked(#"argument name="Order number" suggest="order""#))
check("kind: read back", edit(#"argument name="Order number" suggest="order""#), .blank(label: "Order number", choices: [], suggest: .order))
check("kind: nothing round-trips", edit(#"argument name="Note" suggest="none""#), .blank(label: "Note", choices: [], suggest: FillInValueKind.none))
check("kind: automatic writes the plain token", FillInEdit.blank(label: "Order number", choices: [], suggest: nil).token, Placeholders.marked("Order number"))
check("kind: a default is kept", FillInEdit.blank(label: "City", choices: ["Jakarta"], suggest: .address).token, Placeholders.marked(#"argument name="City" default="Jakarta" suggest="address""#))
check("kind: a choice never carries one", FillInEdit.blank(label: "Plan", choices: ["A", "B"], suggest: .name).token, Placeholders.marked("Plan: A | B"))
check("kind: quotes in a label cannot break the token", FillInEdit(token: FillInEdit.blank(label: "Say \"hi\"", choices: [], suggest: .name).token), .blank(label: "Say hi", choices: [], suggest: .name))
check("kind: unknown word is automatic", edit(#"argument name="X" suggest="zzz""#), .blank(label: "X", choices: []))
let kindField = Placeholders(Placeholders.marked(#"argument name="Reference" suggest="amount""#), marked: true).fields[0]
check("kind: written wins over the label", kindField.valueKind, .amount)
check("kind: a choice has none", Placeholders.Field(label: "Name", options: ["a", "b"]).valueKind, nil)
check("kind: Nothing has none", Placeholders.Field(label: "Name", options: [], suggest: FillInValueKind.none).valueKind, nil)
for (label, kind) in [("Name", FillInValueKind.name), ("Order number", .order), ("Delivery date", .date), ("Amount", .amount),
                      ("Email address", .email), ("Phone number", .phone), ("Ship to", .address), ("Order date", .date),
                      ("Refund order number", .order), ("Customer", .name), ("Nama pelanggan", .name), ("Nomor resi", .order),
                      ("Tanggal kirim", .date), ("Jumlah", .amount), ("注文番号", .order), ("お名前", .name), ("配達日", .date), ("メールアドレス", .email)] {
    check("kind: label \(label)", FillInValueKind.infer(fromLabel: label), kind)
}
check("kind: an unrelated label", FillInValueKind.infer(fromLabel: "Greeting line"), nil)
check("kind: a word inside a word is no match", FillInValueKind.infer(fromLabel: "Update"), nil)

// Programmable cutlings (ASG156): Shortcut results, If / Otherwise / End If, lookup tables.
let sc = Placeholders(#"USD 1 = {shortcut name="Today's rate"} right now."#)
check("shortcut: is a field", sc.fields.map(\.key), ["shortcut:today's rate"])
check("shortcut: label is its name", sc.fields.first?.label, "Today's rate")
check("shortcut: no value kind", sc.fields.first?.valueKind, nil)
var rate = ctx; rate.values = ["shortcut:today's rate": "Rp 16.245"]
check("shortcut: typed", sc.render(rate).text, "USD 1 = Rp 16.245 right now.")
check("shortcut: listed", sc.shortcuts.count, 1)
let scIn = Placeholders(#"Status: {shortcut name="Track" input="Order number" fresh="30m"}"#)
check("shortcut: input becomes a blank first", scIn.fields.map(\.label), ["Order number", "Track"])
check("shortcut: fresh", scIn.fields[1].shortcut?.fresh, 1800)
check("shortcut: written back", Placeholders.shortcutText(scIn.fields[1].shortcut!), #"shortcut name="Track" input="Order number" fresh="30m""#)
check("shortcut: needs a name", Placeholders(#"{shortcut input="x"}"#).hasTokens, false)
check("shortcut: a blank and a shortcut of one name stay apart", Placeholders(#"{Track} {shortcut name="Track"}"#).fields.count, 2)

let plan = Placeholders(#"Hi {Name}, {#if Plan is "Pro"}your Pro plan includes support.{:else if Plan is "Team"}your team plan is on.{:else}upgrade any time.{/if} Bye"#)
func with(_ values: [String: String]) -> Placeholders.Context { var c = ctx; c.values = values; return c }
check("if: subject nobody wrote is a choice", plan.fields.map(\.label), ["Name", "Plan"])
check("if: its choices", plan.fields[1].options, ["Pro", "Team"])
check("if: first arm", plan.render(with(["name": "Sari", "plan": "pro"])).text, "Hi Sari, your Pro plan includes support. Bye")
check("if: else if", plan.render(with(["name": "Sari", "plan": "Team"])).text, "Hi Sari, your team plan is on. Bye")
check("if: otherwise", plan.render(with(["name": "Sari", "plan": "Basic"])).text, "Hi Sari, upgrade any time. Bye")
check("if: default is the first choice", plan.render(with(["name": "Sari"])).text, "Hi Sari, your Pro plan includes support. Bye")
let nested = Placeholders("{Plan: Basic | Pro}{#if Plan is Pro} with {Seats} seats{#if Seats is not empty}!{/if}{/if}.")
check("if: fields in every arm", nested.fields.map(\.label), ["Plan", "Seats"])
check("if: live fields skip an arm not typed", nested.liveFields(["plan": "Basic"]).map(\.label), ["Plan"])
check("if: live fields follow the choice", nested.liveFields(["plan": "Pro"]).map(\.label), ["Plan", "Seats"])
check("if: nested", nested.render(with(["plan": "Pro", "seats": "5"])).text, "Pro with 5 seats!.")
check("if: nested empty", nested.render(with(["plan": "Pro", "seats": ""])).text, "Pro with  seats.")
check("if: chunks follow values", nested.chunks(with(["plan": "Basic"])).count, 2)
check("if: unclosed is text", Placeholders("{#if A is b}x").render(ctx).text, "{#if A is b}x")
check("if: stray end is text", Placeholders("x{/if}").render(ctx).text, "x{/if}")
check("if: stray else is text", Placeholders("x{:else}y").render(ctx).text, "x{:else}y")
check("if: contains", Placeholders("{Note}{#if Note contains urgent}!{/if}").render(with(["note": "Very URGENT"])).text, "Very URGENT!")
check("if: is empty", Placeholders("{Name}{#if Name is empty}there{/if}").render(with(["name": ""])).text, "there")
// ctx is Friday 14:05 UTC
check("if: day is weekday", render("{#if day is weekend}closed{:else}open{/if}"), "open")
check("if: day by name", render("{#if day is Friday}TGIF{/if}"), "TGIF")
check("if: time before", render("{#if time before 12:00}morning{:else if time before 17:00}afternoon{:else}evening{/if}"), "afternoon")
check("if: day needs no blank", Placeholders("{#if day is weekend}x{/if}").fields.count, 0)
check("if: written back", Placeholders.conditionText(Placeholders.condition(#"Plan is not "Pro""#)!), #"Plan is not "Pro""#)
check("if: time written back", Placeholders.conditionText(Placeholders.condition("time after 9:30")!), "time after 9:30")
check("if: time needs a clock", Placeholders.condition("time is late") == nil, true)
check("if: a label needs a test", Placeholders.condition("Plan") == nil, true)
check("if: on a shortcut result", Placeholders(#"{shortcut name="Status"}{#if Status is Delivered} ✓{/if}"#).render(with(["shortcut:status": "Delivered"])).text, "Delivered ✓")

let courier = Placeholders(#"Track it at {#lookup Courier: JNE = jne.co.id/track | J&T = jet.co.id \| track | * = our page}."#)
check("lookup: subject is a choice of its keys", courier.fields.first?.options, ["JNE", "J&T"])
check("lookup: picks", courier.render(with(["courier": "jne"])).text, "Track it at jne.co.id/track.")
check("lookup: escaped bar", courier.render(with(["courier": "J&T"])).text, "Track it at jet.co.id | track.")
check("lookup: fallback", courier.render(with(["courier": "SiCepat"])).text, "Track it at our page.")
let typedCourier = Placeholders("{Courier} {#lookup Courier: JNE = a | POS = b}")
check("lookup: keys become an unwritten blank's choices", typedCourier.fields.first?.options, ["JNE", "POS"])
check("lookup: round trip", Placeholders.lookup(String(Placeholders.lookupToken(courier.lookupForTest!).dropFirst("#lookup ".count))), courier.lookupForTest)
let long = "{#lookup Code: " + (1...200).map { "k\($0) = v\($0)" }.joined(separator: " | ") + "}"
check("lookup: a long table is one token", Placeholders(long).render(with(["code": "k150"])).text, "v150")
check("marked: an If only counts when marked", Placeholders("{#if A is b}x{/if}", marked: true).hasTokens, false)
check("marked: an If", Placeholders(Placeholders.marked("#if A is b") + "x" + Placeholders.marked("/if"), marked: true).render(with(["a": "b"])).text, "x")
// A 1.6 parser reads none of the new tokens as a blank: none of them is a label.
for body in [#"shortcut name="X""#, "#if A is b", ":else", "/if", "#lookup A: b = c"] {
    check("old: \(body) is no label", Placeholders.isLabel(body), false)
}

// The editor's programmable parts (FillInEdit.swift) round-trip through their tokens.
let scEdit = FillInEdit.shortcut(.init(name: "Track", input: "Order number", fresh: 1800))
check("edit: shortcut round trip", FillInEdit(token: scEdit.token), scEdit)
let ifEdit = FillInEdit.condition(.init(subject: "Plan", test: .notEquals("Pro")))
check("edit: if round trip", FillInEdit(token: ifEdit.token), ifEdit)
check("edit: a new If types Otherwise and End If", Placeholders(ifEdit.insertion, marked: true).pieces.count == 1 && Placeholders(ifEdit.insertion, marked: true).decides, true)
let lkEdit = FillInEdit.lookup(.init(subject: "Courier", rows: [.init(key: "J=T", value: "a|b")], fallback: "c"))
check("edit: lookup round trip with = and |", FillInEdit(token: lkEdit.token), lkEdit)
check("edit: time if round trip", FillInEdit(token: FillInEdit.condition(.init(subject: "time", test: .before(570))).token), .condition(.init(subject: "time", test: .before(570))))
check("edit: a shortcut needs a name", FillInEdit.shortcut(.init(name: " ")).isValid, false)


print(fails == 0 ? "ALL PASS" : "\(fails) FAILED"); exit(fails == 0 ? 0 : 1)

extension Placeholders {
    var lookupForTest: Lookup? {
        for case .lookup(let lookup) in pieces { return lookup }
        return nil
    }
}
