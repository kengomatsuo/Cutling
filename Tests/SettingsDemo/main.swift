// Checks for Cutling/SettingsDemoScript.swift: the words of the Settings picture and its two loops.
// Run: bash Tests/SettingsDemo/run.sh
import Foundation

var failed = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    print(ok ? "ok  " : "FAIL", name, ok ? "" : detail()); if !ok { failed += 1 }
}

// MARK: Words, from the sentences of all 76 locales

let root = CommandLine.arguments[1]
let keyboardsKey = "Tap **Keyboards** and enable **Cutling**."
let fullAccessKey = "Turn on **Allow Full Access** so the keyboard can copy images to your clipboard."

/// The value of `key` in one Localizable.strings, read as the property list it is.
func value(_ key: String, in folder: String) -> String? {
    let url = URL(fileURLWithPath: "\(root)/Cutling/\(folder)/Localizable.strings")
    guard let dict = NSDictionary(contentsOf: url) as? [String: String] else { return nil }
    return dict[key]
}

let folders = try FileManager.default.contentsOfDirectory(atPath: "\(root)/Cutling").filter { $0.hasSuffix(".lproj") }.sorted()
check("76 locale folders", folders.count == 76, "\(folders.count)")
var incomplete: [String] = []
for folder in folders {
    let words = SettingsWords(keyboardsSentence: value(keyboardsKey, in: folder) ?? "",
                              fullAccessSentence: value(fullAccessKey, in: folder) ?? "")
    if !words.isComplete { incomplete.append(folder) }
}
check("every locale's sentences carry the three words as bold runs", incomplete.isEmpty, "\(incomplete)")

let de = SettingsWords(keyboardsSentence: value(keyboardsKey, in: "de.lproj") ?? "", fullAccessSentence: value(fullAccessKey, in: "de.lproj") ?? "")
check("german words", de.keyboards == "Tastaturen" && de.allowFullAccess == "Vollen Zugriff erlauben" && de.appName == "Cutling", "\(de)")
let ja = SettingsWords(keyboardsSentence: value(keyboardsKey, in: "ja.lproj") ?? "", fullAccessSentence: value(fullAccessKey, in: "ja.lproj") ?? "")
check("japanese words", ja.keyboards == "キーボード" && ja.allowFullAccess == "フルアクセスを許可", "\(ja)")
let none = SettingsWords(keyboardsSentence: "Tap Keyboards and enable Cutling.", fullAccessSentence: "")
check("a sentence with no bold run gives no word and is incomplete", none.keyboards == "" && none.appName == "" && !none.isComplete)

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
