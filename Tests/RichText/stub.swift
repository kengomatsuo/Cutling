// Stands in for the app model so RichText.swift compiles alone.
import Foundation
enum CutlingKind { case text, image }
struct CutlingPreview { var name: String; var value: String; var format: TextFormat }
struct Cutling { var name = ""; var value: String; var format: TextFormat?; var kind: CutlingKind = .text; var preview: CutlingPreview? }
/// The fill-in marker's stand-in (Placeholders.swift): `{`, the marker, the body, `}`.
enum Placeholders { static let marker: Character = "\u{2060}" }
import SwiftUI
/// The fill-in pills' stand-in: no tokens, so previews are plain styled text.
enum FillInPills {
    enum Piece { case text(String), token(String) }
    static func split(_ value: String) -> [Piece] { [.text(value)] }
    static func inline(_ token: String, size: CGFloat) -> Text { Text(token) }
}
