// Checks for Cutling/SettingsDemoScript.swift: the words of the Settings picture and its two loops.
// Run: bash Tests/SettingsDemo/run.sh
import Foundation

var failed = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    print(ok ? "ok  " : "FAIL", name, ok ? "" : detail()); if !ok { failed += 1 }
}

// MARK: Words: iOS's own, for the language Settings is in

let root = CommandLine.arguments[1]
let table = (NSDictionary(contentsOf: URL(fileURLWithPath: "\(root)/Cutling/SettingsWords.plist")) as? SettingsWords.Table) ?? [:]
check("the table holds iOS 17's words and iOS 26's", table["old"]?.isEmpty == false && table["new"]?.isEmpty == false, "\(table.keys)")
for system in ["old", "new"] {
    let incomplete = (table[system] ?? [:]).filter { !SettingsWords($0.value).isComplete }.keys.sorted()
    check("\(system): every language has every word", incomplete.isEmpty, "\(incomplete)")
}
func words(_ languages: [String], new: Bool = true) -> SettingsWords { SettingsWords.resolve(table, newSystem: new, languages: languages) }
func name(_ languages: [String]) -> String { SettingsWords.language(among: Array((table["new"] ?? [:]).keys), for: languages) }

let en = words(["en-US"])
check("english words", en.keyboards == "Keyboards" && en.allowFullAccess == "Allow Full Access" && en.settings == "Settings"
      && en.backgroundAppRefresh == "Background App Refresh" && en.cellularData == "Cellular Data"
      && en.footer == "When using one of these keyboards, the keyboard can access all the data you type."
      && en.footerLink == "About Third-Party Keyboards & Privacy…", "\(en)")
check("the header carries the app's name", en.allowAccess(to: "Cutling") == "Allow Cutling to Access" && words(["en-US"], new: false).allowAccess(to: "Cutling") == "Allow Cutling To Access")
check("a place written %[tt]@ takes the name too", { var w = SettingsWords(); w.allowAccess = "允許%[tt]@取用"; return w.allowAccess(to: "Cutling") == "允許Cutling取用" }())
check("german words", words(["de-DE"]).keyboards == "Tastaturen" && words(["de-DE"]).allowFullAccess == "Vollen Zugriff erlauben")
check("japanese words", words(["ja-JP"]).keyboards == "キーボード" && words(["ja-JP"]).allowFullAccess == "フルアクセスを許可")
check("iOS 17 and iOS 26 name Allow Full Access differently in Hebrew", words(["he"], new: false).allowFullAccess != words(["he"]).allowFullAccess)
check("a language iOS has no Settings in falls to the person's next one", name(["et-EE", "ru-RU", "en"]) == "ru" && name(["fa", "en-GB"]) == "en_GB")
check("and to English with nothing else", name(["et"]) == "en" && name([]) == "en" && words(["sw"]).keyboards == "Keyboards")
check("regional names", name(["zh-Hant-HK"]) == "zh_HK" && name(["zh-Hans-CN"]) == "zh_CN" && name(["zh-Hant-TW"]) == "zh_TW"
      && name(["pt-PT"]) == "pt_PT" && name(["pt-BR"]) == "pt_BR" && name(["es-MX"]) == "es_419" && name(["fr-CA"]) == "fr_CA"
      && name(["nb-NO"]) == "no" && name(["en-AU"]) == "en_AU",
      "\(["zh-Hant-HK", "zh-Hans-CN", "zh-Hant-TW", "pt-PT", "pt-BR", "es-MX", "fr-CA", "nb-NO", "en-AU"].map { name([$0]) })")

// The lines beside the picture name what it shows: each locale's two sentences carry iOS 26's words as their bold runs.
let keyboardsKey = "Tap **Keyboards** and enable **Cutling**."
let fullAccessKey = "Turn on **Allow Full Access** so the keyboard can copy images to your clipboard."

/// The value of `key` in one Localizable.strings, read as the property list it is.
func value(_ key: String, in folder: String) -> String? {
    let url = URL(fileURLWithPath: "\(root)/Cutling/\(folder)/Localizable.strings")
    guard let dict = NSDictionary(contentsOf: url) as? [String: String] else { return nil }
    return dict[key]
}
func boldRuns(_ markup: String) -> [String] {
    markup.components(separatedBy: "**").enumerated().filter { $0.offset % 2 == 1 }.map(\.element)
}

let folders = try FileManager.default.contentsOfDirectory(atPath: "\(root)/Cutling").filter { $0.hasSuffix(".lproj") }.sorted()
check("76 locale folders", folders.count == 76, "\(folders.count)")
var differing: [String] = []
for folder in folders {
    let ios = words([String(folder.dropLast(6))])
    let first = boldRuns(value(keyboardsKey, in: folder) ?? ""), second = boldRuns(value(fullAccessKey, in: folder) ?? "")
    if first.first != ios.keyboards || second.first != ios.allowFullAccess || first.count != 2 { differing.append(folder) }
}
check("every locale's sentences name Keyboards and Allow Full Access as iOS 26 does", differing.isEmpty, "\(differing)")

// MARK: The add loop (7 s)

typealias S = SettingsDemoScript
let add = S.self
func st(_ mode: SettingsDemoMode, _ t: Double) -> SettingsDemoState { S.state(mode, at: t) }

check("add: period 7 s", S.period(.add) == 7)
check("add: starts on Cutling's page with nothing lit", st(.add, 0) == SettingsDemoState(page: .app))
check("add: mark on Keyboards at 1.2", st(.add, 1.2).mark == .keyboards && st(.add, 1.19).mark == nil)
check("add: tap darkens the row at 1.8", st(.add, 1.85).rowPressed && !st(.add, 1.79).rowPressed)
check("add: second page pushes at 1.9, mark gone, row released", { let s = st(.add, 1.95); return s.page == .keyboards && s.mark == nil && !s.rowPressed }())
check("add: mark on the Cutling switch at 3.2", st(.add, 3.2).mark == .cutlingSwitch && !st(.add, 3.2).cutlingOn)
check("add: switch on at 3.8", st(.add, 3.8).cutlingOn && !st(.add, 3.79).cutlingOn)
check("add: Allow Full Access grows in at 4.1, left off", { let s = st(.add, 4.1); return s.fullAccessShown && !s.fullAccessOn }())
check("add: dissolve at 6.6", st(.add, 6.6).dissolved && !st(.add, 6.59).dissolved)
check("add: Full Access is never turned on", S.steps(.add).allSatisfy { st(.add, $0.at).fullAccessOn == false })
check("add: still frame at 5 is the end", S.still(.add) == st(.add, 5) && S.still(.add).fullAccessShown && S.still(.add).cutlingOn)

// MARK: The Full Access loop (4.4 s)

check("fullAccess: period 4.4 s", S.period(.fullAccess) == 4.4)
check("fullAccess: starts with Cutling on, Allow Full Access off", { let s = st(.fullAccess, 0); return s.page == .keyboards && s.cutlingOn && s.fullAccessShown && !s.fullAccessOn }())
check("fullAccess: mark on the Allow Full Access switch at 1", st(.fullAccess, 1).mark == .fullAccessSwitch)
check("fullAccess: turns on at 1.6", st(.fullAccess, 1.6).fullAccessOn && !st(.fullAccess, 1.59).fullAccessOn)
check("fullAccess: dissolve at 4", st(.fullAccess, 4).dissolved)
check("fullAccess: still frame at 0.5 is the start", S.still(.fullAccess) == st(.fullAccess, 0) && S.still(.fullAccess).mark == nil)

// MARK: Both loops end on a rest and every step lies inside the loop

for mode in [SettingsDemoMode.add, .fullAccess] {
    let steps = S.steps(mode)
    check("\(mode): steps in time order", zip(steps, steps.dropFirst()).allSatisfy { $0.at <= $1.at })
    check("\(mode): the dissolve is the last step and leaves 0.4 s to end", steps.last?.event == .dissolve && abs((steps.last?.at ?? 0) + 0.4 - S.period(mode)) < 1e-9)
    check("\(mode): nothing is pressed at the seam", { let s = st(mode, S.period(mode)); return !s.rowPressed && !s.markPressed }())
}

// MARK: The globe loop (5 s)

typealias G = GlobeDemoScript
check("globe: period 5 s", G.period == 5)
check("globe: mark on the globe at 0.8, not yet pressed", { let s = G.state(at: 0.8); return s.markVisible && !s.markOnName && !s.pressed }())
check("globe: press at 1, list closed", { let s = G.state(at: 1.0); return s.pressed && !s.listOpen }())
check("globe: list opens at 1.5 and the press stays", { let s = G.state(at: 1.5); return s.listOpen && s.pressed }())
check("globe: mark slides to the name at 2", G.state(at: 2).markOnName && !G.state(at: 1.99).markOnName)
check("globe: row lights at 2.45", G.state(at: 2.45).rowLit && !G.state(at: 2.44).rowLit)
check("globe: release at 3 closes the list, unseen mark, Cutling's keys", { let s = G.state(at: 3.0); return !s.markVisible && !s.listOpen && !s.pressed && s.cutlingKeys }())
check("globe: the mark glides back to the globe only while unseen", G.steps.filter { $0.event == .glideBack }.allSatisfy { !G.state(at: $0.at).markVisible })
check("globe: dissolve at 4.6 leaves 0.4 s", G.state(at: 4.6).dissolved && abs(4.6 + 0.4 - G.period) < 1e-9)
check("globe: still frame has the list open and the row lit", { let s = G.state(at: G.stillAt); return s.listOpen && s.rowLit && s.markOnName }())
check("globe: steps in time order", zip(G.steps, G.steps.dropFirst()).allSatisfy { $0.at <= $1.at })

print(failed == 0 ? "all passed" : "\(failed) failed")
exit(failed == 0 ? 0 : 1)
