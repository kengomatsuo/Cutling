//
//  MacPickerStyle.swift
//  Cutling: every size and colour of the Mac picker, from docs/plans/mac-picker/mocks/spec.json.
//
//  A value that is not here is not in the picker. Names follow the spec's groups (`tokens.row.tile` is `Row.tile`).
//

#if os(macOS)
import SwiftUI
import AppKit

enum MacPickerStyle {
    enum Panel { static let w: CGFloat = 400, h: CGFloat = 560, radius: CGFloat = 24, pad: CGFloat = 10 }
    enum Search { static let h: CGFloat = 36, font: CGFloat = 15, icon: CGFloat = 14, padX: CGFloat = 12, gap: CGFloat = 8 }
    enum Circle { static let size: CGFloat = 36, icon: CGFloat = 15, gap: CGFloat = 6, glyphBox: CGFloat = 24 }
    enum Scope { static let h26: CGFloat = 36, thumbInset26: CGFloat = 4, h: CGFloat = 28, font: CGFloat = 12.5, top: CGFloat = 8, bottom: CGFloat = 6, thumbInset: CGFloat = 2 }
    enum List { static let insetX: CGFloat = 8, bottom: CGFloat = 8 }
    enum Row {
        static let h: CGFloat = 48, radius: CGFloat = 12, padX: CGFloat = 8, tile: CGFloat = 30, tileRadius: CGFloat = 8
        static let glyph: CGFloat = 15, gap: CGFloat = 10, title: CGFloat = 13, sub: CGFloat = 11.5, lineGap: CGFloat = 1
        static let sheen = 0.16
    }
    enum Header { static let h: CGFloat = 26, font: CGFloat = 11, padX: CGFloat = 10, padBottom: CGFloat = 5 }
    enum Trailing { static let font: CGFloat = 11.5, keycap: CGFloat = 18, keycapRadius: CGFloat = 5, keycapGlyph: CGFloat = 10, gap: CGFloat = 5 }
    enum HoverCircle { static let size: CGFloat = 26, icon: CGFloat = 12, gap: CGFloat = 4 }
    enum Choice { static let h: CGFloat = 34, font: CGFloat = 13, glyph: CGFloat = 12, padX: CGFloat = 10, radius: CGFloat = 9 }
    enum Bar {
        static let h: CGFloat = 52, inset: CGFloat = 10, radius: CGFloat = 16, title: CGFloat = 12, icon: CGFloat = 26
        static let button: CGFloat = 26, buttonFont: CGFloat = 12, padX: CGFloat = 12
    }
    enum Fill {
        static let cardRadius: CGFloat = 14, cardPad: CGFloat = 14, cardFont: CGFloat = 14, cardLine: CGFloat = 22
        static let pillRadius: CGFloat = 6, pillPadX: CGFloat = 5, titleH: CGFloat = 28, titleTile: CGFloat = 20
        static let titleFont: CGFloat = 12.5, actionH: CGFloat = 30, actionFont: CGFloat = 13, actionPadX: CGFloat = 14, titlePadX: CGFloat = 6
    }
    /// `tokens.sug`, `tokens.cap` and `tokens.hint` of docs/plans/smart-fill-ins/mocks/spec.json.
    enum Sug {
        static let h: CGFloat = 44, glyph: CGFloat = 24, glyphIcon: CGFloat = 12, title: CGFloat = 13, titleLine: CGFloat = 16
        static let sub: CGFloat = 11.5, subLine: CGFloat = 14, lineGap: CGFloat = 1, gap: CGFloat = 10, padX: CGFloat = 8, radius: CGFloat = 12
    }
    enum Cap { static let h: CGFloat = 26, font: CGFloat = 11.5, icon: CGFloat = 12, gap: CGFloat = 6, padX: CGFloat = 16, top: CGFloat = 4 }
    enum Offer {
        static let radius: CGFloat = 14, pad: CGFloat = 14, icon: CGFloat = 30, iconGlyph: CGFloat = 15, iconRadius: CGFloat = 9
        static let title: CGFloat = 14, body: CGFloat = 13, bodyLine: CGFloat = 18, foot: CGFloat = 11.5, gap: CGFloat = 10
        static let button: CGFloat = 28, buttonFont: CGFloat = 12.5, buttonPadX: CGFloat = 14, buttonGap: CGFloat = 8, top: CGFloat = 8
    }
    enum Hint { static let gap: CGFloat = 14 }
    enum Peek {
        static let w: CGFloat = 300, radius: CGFloat = 18, pad: CGFloat = 12, imageRadius: CGFloat = 10, font: CGFloat = 12.5
        static let line: CGFloat = 18, meta: CGFloat = 11, button: CGFloat = 26, gap: CGFloat = 8
    }
    enum Empty { static let icon: CGFloat = 40, title: CGFloat = 15, gap: CGFloat = 8, button: CGFloat = 30, padX: CGFloat = 44, lift: CGFloat = 24 }
    enum Caret { static let w: CGFloat = 2, h: CGFloat = 18 }
    static let pressedOpacity = 0.55
    static let hairline: CGFloat = 0.5
    static let pinSize: CGFloat = 9
    static let monoFont: CGFloat = 11.5
    static let fadeH: CGFloat = 70
    static let focusRing: CGFloat = 1.5

    /// The spec's `colors.light` and `colors.dark`, one dynamic colour each.
    enum Palette {
        static let label = dyn(0x000000, 0.88, 0xFFFFFF, 0.92)
        static let secondary = dyn(0x000000, 0.66, 0xFFFFFF, 0.68)
        static let tertiary = dyn(0x000000, 0.34, 0xFFFFFF, 0.36)
        static let control = dyn(0x000000, 0.06, 0xFFFFFF, 0.10)
        static let hover = dyn(0x000000, 0.055, 0xFFFFFF, 0.08)
        static let hoverStrong = dyn(0x000000, 0.12, 0xFFFFFF, 0.18)
        static let thumb = dyn(0xFFFFFF, 0.92, 0xFFFFFF, 0.22)
        static let card = dyn(0xFFFFFF, 0.58, 0xFFFFFF, 0.07)
        static let bar = dyn(0xFFFFFF, 0.78, 0x3A3A3E, 0.86)
        static let separator = dyn(0x000000, 0.09, 0xFFFFFF, 0.10)
        /// The asset's accent: `#17BB8A`, and `#007350` under Increase Contrast.
        static let accent = Color.accentColor
        static let accentText = dyn(0x006647, 1, 0x4BE0B0, 1)
        /// The system's text colour on selected, emphasised content: white on the accent, as Finder and Mail draw it.
        static let onAccent = Color(nsColor: .alternateSelectedControlTextColor)
        static let onAccentSecondary = onAccent.opacity(0.76)
        static let pill = dyn(0x17BB8A, 0.20, 0x17BB8A, 0.30)
        static let pillIdle = dyn(0x000000, 0.08, 0xFFFFFF, 0.12)
        static let historyTile = dyn(0x000000, 0.09, 0xFFFFFF, 0.12)
        static let systemBlue = Color(nsColor: .systemBlue)
        static let danger = Color(nsColor: .systemRed)
        static let onDanger = Color.white
        static let onTile = Color.white
        static let onTileDark = Color.black.opacity(0.78)
        static let selTile = onAccent.opacity(0.14)
        static let keycapOnAccent = onAccent.opacity(0.14)
        static let paper = Color.white

        private static func dyn(_ light: UInt32, _ lightAlpha: Double, _ dark: UInt32, _ darkAlpha: Double) -> Color {
            func ns(_ hex: UInt32, _ alpha: Double) -> NSColor {
                NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
            }
            return Color(nsColor: NSColor(name: nil) { appearance in
                appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? ns(dark, darkAlpha) : ns(light, lightAlpha)
            })
        }
    }

    /// The selected row, as Apple's apps draw one: the person's accent (`selectedContentBackgroundColor`, AppKit's "background for
    /// selected content in a key window") with white text. Under the Multicolor setting the system would apply Cutling's own accent
    /// (#17BB8A, 2.47:1 against white), so there the selection is Cutling's deep green #007350 (5.89:1), the asset's Increase Contrast accent.
    enum Selection {
        /// "AppleAccentColor" is absent from the global defaults exactly when the accent is Multicolor.
        static var isMulticolor: Bool { UserDefaults.standard.object(forKey: "AppleAccentColor") == nil }
        static var fill: Color { isMulticolor ? deepGreen : Color(nsColor: .selectedContentBackgroundColor) }
        static let deepGreen = Color(red: PickerSelectionInk.fill.r / 255, green: PickerSelectionInk.fill.g / 255, blue: PickerSelectionInk.fill.b / 255)
        /// Second line, pin and chosen mark on the selection (see `PickerSelectionInk`).
        static let secondaryInk = Color.white.opacity(PickerSelectionInk.secondaryAlpha)
        static let badge = Color.black.opacity(PickerSelectionInk.badgeBlackAlpha)
        /// The row's background in the list: inset 8 pt from its sides, 12 pt corners.
        static var background: some View {
            RoundedRectangle(cornerRadius: Row.radius, style: .continuous).fill(fill).padding(.horizontal, List.insetX)
        }
    }

    /// Tile colours whose symbol is drawn dark (`colors.darkGlyphOn`).
    static let darkGlyphColors: Set<String> = ["yellow", "mint", "cyan"]
}

extension View {
    /// The panel's surface: Liquid Glass where the system has it, a popover material below macOS 26.
    /// Used by the menu bar popover's content; the shortcut's panel gets the same from AppKit (`PickerPanelSurface`).
    @ViewBuilder
    func pickerSurface() -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: MacPickerStyle.Panel.radius, style: .continuous))
        } else {
            self.background(.regularMaterial, in: RoundedRectangle(cornerRadius: MacPickerStyle.Panel.radius, style: .continuous))
        }
    }
}

/// The panel's glass: the regular variant (the HIG's for components with a significant amount of text), with a black tint in dark
/// appearance so the list's text holds 4.5:1 over a bright backdrop (measured: titles 3.3:1 and second lines 2.5:1 without it,
/// 8.7:1 and 5.5:1 with a 0.5 tint; light appearance needs none).
@available(macOS 26.0, *)
private final class LegibleGlassView: NSGlassEffectView {
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateTint()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateTint()
    }

    private func updateTint() {
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        tintColor = dark ? NSColor.black.withAlphaComponent(0.5) : nil
    }
}

/// The shortcut's panel surface in AppKit: `NSGlassEffectView` (macOS 26, AppKit/NSGlassEffectView.h in the macOS 27.2 SDK,
/// lines 23-47) around the hosted picker, and an `NSVisualEffectView` popover material, rounded by its mask, below that.
@MainActor
enum PickerPanelSurface {
    static func wrap(_ content: NSView) -> NSView {
        let radius = MacPickerStyle.Panel.radius
        if #available(macOS 26.0, *) {
            let glass = LegibleGlassView()
            glass.cornerRadius = radius
            #if DEBUG
            // Experiments for the glass variant (the HIG's regular for text-heavy panels is the default): `-SNAPSHOT_GLASS clear`,
            // `-SNAPSHOT_GLASS_DIM 0.35` (a black tint of that alpha).
            if UserDefaults.standard.string(forKey: "SNAPSHOT_GLASS") == "clear" { glass.style = .clear }
            if let dim = UserDefaults.standard.string(forKey: "SNAPSHOT_GLASS_DIM").flatMap(Double.init) { glass.tintColor = NSColor.black.withAlphaComponent(dim) }
            #endif
            glass.contentView = content
            // The window's shadow follows what is drawn: the content is clipped to the glass's corners too.
            content.wantsLayer = true
            content.layer?.cornerRadius = radius
            content.layer?.cornerCurve = .continuous
            content.layer?.masksToBounds = true
            glass.wantsLayer = true
            glass.layer?.cornerRadius = radius
            glass.layer?.cornerCurve = .continuous
            glass.layer?.masksToBounds = true
            return glass
        }
        let effect = NSVisualEffectView()
        effect.material = .popover
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = radius
        effect.layer?.cornerCurve = .continuous
        effect.layer?.masksToBounds = true
        content.translatesAutoresizingMaskIntoConstraints = false
        effect.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: effect.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: effect.trailingAnchor),
            content.topAnchor.constraint(equalTo: effect.topAnchor),
            content.bottomAnchor.constraint(equalTo: effect.bottomAnchor),
        ])
        return effect
    }
}
#endif
