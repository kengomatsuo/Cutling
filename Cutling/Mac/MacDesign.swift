//
//  MacDesign.swift
//  Cutling: the shared parts of the Mac windows (tile, capsule button, keycap, glass window surface),
//  from docs/plans/mac-windows/mocks/spec.json. The picker's tokens stay in MacPickerStyle.
//

#if os(macOS)
import SwiftUI
import AppKit

enum MacDesign {
    /// Sizes of the tile: 28 on a Settings card, 30 in a list, 40 in the unlock hero, 44 as the editor's icon button.
    enum TileSize {
        case card, row, unlock, editor
        var side: CGFloat { switch self { case .card: 28; case .row: 30; case .unlock: 40; case .editor: 44 } }
        var radius: CGFloat { switch self { case .card: 7; case .row: 8; case .unlock: 10; case .editor: 12 } }
        var glyph: CGFloat { switch self { case .card: 15; case .row: 15; case .unlock: 19; case .editor: 22 } }
    }

    enum Capsule { static let h: CGFloat = 30, padX: CGFloat = 16, font: CGFloat = 13 }
    enum Key { static let size: CGFloat = 22, radius: CGFloat = 6, font: CGFloat = 12, gap: CGFloat = 3, inline: CGFloat = 18, inlineFont: CGFloat = 11 }
    enum Window { static let radius: CGFloat = 20 }

    /// The spec's `colors.light` and `colors.dark` values the windows add to the picker's palette.
    enum Palette {
        static let warnText = dyn(0x7D4400, 1, 0xFFB340, 1)
        static let dangerText = dyn(0xA8140A, 1, 0xFFA29C, 1)
        static let accentIcon = dyn(0x12A77B, 1, 0x17BB8A, 1)
        static let formCard = dyn(0x000000, 0.045, 0xFFFFFF, 0.06)
        static let button = dyn(0x000000, 0.085, 0xFFFFFF, 0.13)
        static let keycap = dyn(0xFFFFFF, 1, 0xFFFFFF, 0.16)
        static let focus = dyn(0x17BB8A, 0.45, 0x17BB8A, 0.55)
        static let ok = dyn(0x1EAE64, 1, 0x30D158, 1)
        static let warn = dyn(0xF09A00, 1, 0xFF9F0A, 1)
        static let segHistory = dyn(0x5E8BD9, 1, 0x6E9BEA, 1)
        static let segDeleted = dyn(0xF2994A, 1, 0xFFA552, 1)
        static let segOther = dyn(0x000000, 0.30, 0xFFFFFF, 0.36)
        static let well = dyn(0x000000, 0.035, 0xFFFFFF, 0.04)
        static let armed = Color(red: 0xD7 / 255, green: 0x28 / 255, blue: 0x1C / 255)

        static func dyn(_ light: UInt32, _ lightAlpha: Double, _ dark: UInt32, _ darkAlpha: Double) -> Color {
            func ns(_ hex: UInt32, _ alpha: Double) -> NSColor {
                NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
            }
            return Color(nsColor: NSColor(name: nil) { appearance in
                appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? ns(dark, darkAlpha) : ns(light, lightAlpha)
            })
        }
    }
}

/// A tile filled with a colour, the symbol in white (dark on yellow, mint and cyan), with the picker's sheen.
struct MacTile: View {
    let symbol: String
    let tint: Color
    var size: MacDesign.TileSize = .row
    var darkGlyph = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size.radius, style: .continuous)
        Image(systemName: symbol)
            .font(.system(size: size.glyph, weight: .semibold))
            .foregroundStyle(darkGlyph ? MacPickerStyle.Palette.onTileDark : MacPickerStyle.Palette.onTile)
            .frame(width: size.side, height: size.side)
            .background(LinearGradient(colors: [tint.mix(with: .white, by: MacPickerStyle.Row.sheen), tint], startPoint: .top, endPoint: .bottom), in: shape)
    }
}

/// A capsule button: 30 pt tall, the default one green with dark text.
struct MacCapsuleButtonStyle: ButtonStyle {
    var prominent = false
    var destructive = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: MacDesign.Capsule.font, weight: prominent ? .semibold : .medium))
            .foregroundStyle(prominent ? MacPickerStyle.Palette.onAccent : (destructive ? MacDesign.Palette.dangerText : MacPickerStyle.Palette.label))
            .padding(.horizontal, MacDesign.Capsule.padX)
            .frame(height: MacDesign.Capsule.h)
            .background(prominent ? MacPickerStyle.Palette.accent : MacDesign.Palette.button, in: Capsule())
            .opacity(enabled ? (configuration.isPressed ? MacPickerStyle.pressedOpacity : 1) : 0.45)
            .contentShape(Capsule())
    }
}

/// One key of a shortcut, 22 pt (18 pt inside a sentence).
struct MacKeycap: View {
    let key: String
    var inline = false

    var body: some View {
        let side = inline ? MacDesign.Key.inline : MacDesign.Key.size
        Text(verbatim: key)
            .font(.system(size: inline ? MacDesign.Key.inlineFont : MacDesign.Key.font, weight: .medium))
            .foregroundStyle(MacPickerStyle.Palette.label)
            .frame(minWidth: side, minHeight: side)
            .padding(.horizontal, inline ? 2 : 3)
            .background(MacDesign.Palette.keycap, in: RoundedRectangle(cornerRadius: MacDesign.Key.radius, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 0, y: 0.5)
    }
}

/// The shortcut as keycaps, one per key.
struct MacKeycaps: View {
    let keys: [String]
    var inline = false

    var body: some View {
        HStack(spacing: MacDesign.Key.gap) { ForEach(Array(keys.enumerated()), id: \.offset) { MacKeycap(key: $0.element, inline: inline) } }
    }
}

/// The shortcut as keycaps inside a sentence: the keycaps drawn once to an image that sits in the text line.
@MainActor
func macKeycapsText(_ keys: [String], scheme: ColorScheme) -> Text {
    let renderer = ImageRenderer(content: MacKeycaps(keys: keys, inline: true).environment(\.colorScheme, scheme))
    renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
    guard let image = renderer.nsImage else { return Text(verbatim: keys.joined()) }
    return Text(Image(nsImage: image)).baselineOffset(-4)
}

extension View {
    /// The picker's glass for a window you do not work in: Liquid Glass on macOS 26 and later, a material below.
    @ViewBuilder
    func macGlassWindow() -> some View {
        if #available(macOS 26.0, *) {
            self.containerBackground(for: .window) { Rectangle().fill(.clear).glassEffect(.regular, in: Rectangle()) }
        } else {
            self.containerBackground(.regularMaterial, for: .window)
        }
    }
}
#endif
