// Stands in for the app model so CodeDetector.swift and RichText.swift compile with the real Placeholders.swift.
import SwiftUI
enum CutlingKind { case text, image }
struct CutlingPreview { var name: String; var value: String; var format: TextFormat }
struct Cutling { var name = ""; var value: String; var format: TextFormat?; var kind: CutlingKind = .text; var preview: CutlingPreview? }
extension Placeholders.Context {
    static func now(values: [String: String]?, clipboard: String?) -> Self {
        Self(values: values, now: Date(), locale: .autoupdatingCurrent, timeZone: .autoupdatingCurrent, clipboard: clipboard)
    }
}
enum FillInPills {
    enum Piece { case text(String), token(String) }
    static func split(_ value: String) -> [Piece] { [.text(value)] }
    static func inline(_ token: String, size: CGFloat) -> Text { Text(token) }
}
