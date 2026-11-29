// Per-draw cost of a key's or card's preview on the stress texts. Before (-D OLD): the raw value is cut and parsed in every draw.
// After: the preview was stored when the cutling was saved, so a draw reads it. Run: Tests/PreviewBench/run.sh [tree] (-O, this Mac;
// an iPhone is several times slower).
import Foundation

func t(_ label: String, _ n: Int = 200, _ f: () -> Void) {
    let s = Date(); for _ in 0..<n { f() }
    print(label.padding(toLength: 22, withPad: " ", startingAt: 0), String(format: "%8.3f ms per draw", Date().timeIntervalSince(s) * 1000 / Double(n)))
}
let zalgo = String(repeating: "Z̀́̂̃̄̅̆̇̈̉̊̋a̛̖̗̘̙l", count: 600)
let plain10k = String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 225)
let word10k = String(repeating: "abcdefghij", count: 1000)
let rich = String(repeating: "**Bold** and _italic_ with a [link](https://example.com) and `code`. ", count: 140)
let short = "Kind regards, Alex"
let longName = String(repeating: "A very long name that never ends ", count: 15)
#if OLD
func draw(_ value: String, _ format: TextFormat) { _ = Cutling.previewPieces(value, format: format) }
func name(_ raw: String) { _ = raw.droppingControlCharacters.onOneLine.limitingCombiningMarks() }
let stored: [String: String] = [:]
#else
// Made once when the cutling is saved; the draw only reads it.
func store(_ value: String, rich: Bool) -> String { DisplayPreview.value(value, rich: rich) }
let storedValues = ["short": short, "plain10k": store(plain10k, rich: false), "word10k": store(word10k, rich: false),
                    "zalgo": store(zalgo, rich: false), "rich": store(rich, rich: true)]
func draw(_ value: String, _ format: TextFormat) {
    let key = value == short ? "short" : value == plain10k ? "plain10k" : value == word10k ? "word10k" : value == zalgo ? "zalgo" : "rich"
    _ = Cutling.previewPieces(storedValues[key]!, format: format)
}
let storedName = DisplayPreview.name(longName)
func name(_ raw: String) { _ = storedName }
#endif
t("short plain") { draw(short, .plain) }
t("10k plain") { draw(plain10k, .plain) }
t("10k one word") { draw(word10k, .plain) }
t("10k Zalgo") { draw(zalgo, .plain) }
t("10k formatted", 20) { draw(rich, .rich) }
t("500-character name") { name(longName) }
#if !OLD
t("save: 10k formatted", 20) { _ = store(rich, rich: true) }
t("save: 10k Zalgo", 20) { _ = store(zalgo, rich: false) }
#endif
