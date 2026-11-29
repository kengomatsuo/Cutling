//
//  MacPickerRow.swift
//  Cutling: one row of the Mac picker, its tile, its trailing hint, and its group header.
//

#if os(macOS)
import SwiftUI
import AppKit
import TipKit

/// What the right end of the selected row says.
enum RowTrailing: Equatable {
    case none, copy, paste, copied
}

private typealias Style = MacPickerStyle

struct MacPickerRow: View, Equatable {
    let model: MacPickerModel
    let row: PickerRow
    let isSelected: Bool
    let trailing: RowTrailing
    /// The preview is open on this row.
    let previewShown: Bool
    let tourActive: Bool

    @EnvironmentObject private var store: CutlingStore
    @State private var hovered = false
    #if DEBUG
    @ObservedObject private var promoDirector = PromoTakeDirector.shared
    /// A directed promo take shows hover and press without the owner's pointer.
    private var shownHovered: Bool { hovered || promoDirector.hoveredRow == row.cutling.id }
    private var shownPressed: Bool { promoDirector.pressedRow == row.cutling.id }
    #else
    private var shownHovered: Bool { hovered }
    private var shownPressed: Bool { false }
    #endif

    private var cutling: Cutling { row.cutling }
    private var qualifies: Bool { MacPickerModel.previewQualifies(cutling) }

    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.row == b.row && a.isSelected == b.isSelected && a.trailing == b.trailing
            && a.previewShown == b.previewShown && a.tourActive == b.tourActive
    }

    var body: some View {
        HStack(spacing: Style.HoverCircle.gap) {
            Button { model.activate(cutling) } label: {
                HStack(spacing: Style.Row.gap) {
                    PickerTile(cutling: cutling, isHistory: row.isHistory, isSelected: isSelected)
                    texts
                    Spacer(minLength: 0)
                    if isSelected, trailing != .none { trailingHint }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if (shownHovered && !tourActive) || previewShown { hoverButtons }
        }
        .padding(.horizontal, Style.Row.padX)
        .frame(height: Style.Row.h)
        .background { rowShape.fill(fill) }
        .contentShape(rowShape)
        .opacity(shownPressed ? Style.pressedOpacity : 1)
        .onHover { hovered = $0 }
        .popover(isPresented: Binding(get: { previewShown }, set: { if !$0 { model.previewing = nil } }), arrowEdge: .trailing) {
            MacPickerPreview(cutling: cutling, imageURL: cutling.imageFilename.map { store.imagesDirectory.appendingPathComponent($0) }, onSaveToDisk: { model.saveImageToDisk(cutling) })
        }
        .contextMenu { menuItems }
        .accessibilityActions { menuItems }
    }

    /// Concentric with the panel's corners where a row meets them, 12 pt elsewhere (SwiftUICore.swiftinterface:17279, :17398, :17426).
    private var rowShape: AnyShape {
        if #available(macOS 26.0, *) {
            return AnyShape(ConcentricRectangle(corners: .concentric(minimum: .fixed(Style.Row.radius)), isUniform: true))
        }
        return AnyShape(RoundedRectangle(cornerRadius: Style.Row.radius, style: .continuous))
    }

    private var fill: Color {
        if isSelected { return Style.Palette.accent }
        return shownHovered ? Style.Palette.hover : .clear
    }

    // MARK: Text

    private var texts: some View {
        VStack(alignment: .leading, spacing: Style.Row.lineGap) {
            HStack(spacing: Style.Trailing.gap) {
                title
                if row.showsPin {
                    Image(systemName: "pin.fill")
                        .font(.system(size: Style.pinSize))
                        .foregroundStyle(isSelected ? Style.Palette.onAccentSecondary : Style.Palette.tertiary)
                }
            }
            .frame(height: 16)
            subtitle
                .font(.system(size: Style.Row.sub))
                .foregroundStyle(isSelected ? Style.Palette.onAccentSecondary : Style.Palette.secondary)
                .lineLimit(1)
                .frame(height: 14, alignment: .leading)
        }
        .foregroundStyle(isSelected ? Style.Palette.onAccent : Style.Palette.label)
    }

    @ViewBuilder
    private var title: some View {
        if row.isHistory {
            let value = historyTitle
            if HistoryKindCache.kind(for: cutling) == .code {
                Text(verbatim: value).font(.system(size: Style.monoFont, design: .monospaced)).lineLimit(1)
            } else {
                Text(verbatim: value).font(.system(size: Style.Row.title)).lineLimit(1)
            }
        } else {
            Text(verbatim: cutling.name).font(.system(size: Style.Row.title, weight: .medium)).lineLimit(1)
        }
    }

    private var historyTitle: String {
        switch cutling.kind {
        case .image: cutling.name
        case .text: Self.oneLine(cutling)
        }
    }

    @ViewBuilder
    private var subtitle: some View {
        if row.isHistory {
            Text(verbatim: "\(HistoryKindCache.name(for: cutling)) · \(MacPickerModel.timeText(cutling.createdDate))")
        } else if cutling.kind == .image {
            Text(verbatim: Self.relativeDate(cutling.createdDate))
        } else {
            Self.valueLine(cutling, pillSize: 11, selected: isSelected)
        }
    }

    /// The text on one line, line breaks as spaces; the whole value goes to the line, which truncates it.
    private static func oneLine(_ cutling: Cutling) -> String {
        MacPickerLogic.oneLine(Cutling.previewSource(cutling.plainValue))
    }

    /// A text cutling's value with each fill-in drawn as the editor's pill, never its braces.
    private static func valueLine(_ cutling: Cutling, pillSize: CGFloat, selected: Bool) -> Text {
        let shown = MacPickerLogic.oneLine(Cutling.previewSource(cutling.plainValue))
        let line = shown.isEmpty ? String(localized: "Empty") : shown
        guard cutling.textFormat != .code else { return Text(verbatim: line) }
        let pieces = FillInPills.split(line)
        if pieces.count <= 1, case .text? = pieces.first { return Text(verbatim: line) }
        return pieces.reduce(Text(verbatim: "")) { text, piece in
            switch piece {
            case .text(let run): text + Text(verbatim: run)
            case .token(let token): text + FillInPills.inline(token, size: pillSize)
            }
        }
    }

    nonisolated(unsafe) private static let relative: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()
    private static func relativeDate(_ date: Date) -> String { relative.localizedString(for: date, relativeTo: Date()) }

    // MARK: Trailing

    private var trailingHint: some View {
        HStack(spacing: Style.Trailing.gap) {
            if trailing == .copied {
                Image(systemName: "checkmark").font(.system(size: Style.Row.title, weight: .semibold))
                Text("Copied")
            } else {
                Text(trailing == .paste ? "Paste" : "Copy")
                Image(systemName: "return")
                    .font(.system(size: Style.Trailing.keycapGlyph, weight: .semibold))
                    .frame(width: Style.Trailing.keycap, height: Style.Trailing.keycap)
                    .background(Style.Palette.keycapOnAccent, in: RoundedRectangle(cornerRadius: Style.Trailing.keycapRadius, style: .continuous))
            }
        }
        .font(.system(size: Style.Trailing.font, weight: .medium))
        .foregroundStyle(trailing == .copied ? Style.Palette.onAccent : Style.Palette.onAccentSecondary)
        .fixedSize()
        .padding(.leading, 6)
    }

    @ViewBuilder
    private var hoverButtons: some View {
        if row.isHistory {
            hoverCircle("plus", help: "Save as Cutling") { model.saveFromHistory(cutling) }
        } else if qualifies, !tourActive {
            hoverCircle("eye", help: "Preview", on: previewShown) { model.preview(cutling) }
        }
        Menu { menuItems } label: { circleGlyph("ellipsis") }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(.plain)
            .fixedSize()
            .help("More")
    }

    private func hoverCircle(_ symbol: String, help: LocalizedStringKey, on: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { circleLabel(symbol, on: on) }
            .buttonStyle(.plain)
            .help(help)
    }

    private func circleGlyph(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: Style.HoverCircle.icon, weight: .semibold))
            .foregroundStyle(Style.Palette.label)
            .frame(width: Style.HoverCircle.size, height: Style.HoverCircle.size)
            .background(Style.Palette.thumb, in: Circle())
            .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
            .contentShape(Circle())
    }

    private func circleLabel(_ symbol: String, on: Bool) -> some View {
        Image(systemName: symbol)
            .font(.system(size: Style.HoverCircle.icon, weight: .semibold))
            .foregroundStyle(on ? Style.Palette.onAccent : Style.Palette.label)
            .frame(width: Style.HoverCircle.size, height: Style.HoverCircle.size)
            .background(on ? Style.Palette.accent : Style.Palette.thumb, in: Circle())
            .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
    }

    // MARK: Menu (a right-click and the ellipsis share it)

    @ViewBuilder
    private var menuItems: some View {
        Button("Copy") { model.activate(cutling) }
            .keyboardShortcut(.return, modifiers: [])
        if cutling.textFormat == .rich, cutling.kind == .text {
            Button("Copy as Plain Text") { model.activate(cutling, plainOnly: true) }
                .keyboardShortcut(.return, modifiers: .option)
        }
        Divider()
        if row.isHistory {
            Button("Save as Cutling") { model.saveFromHistory(cutling) }
                .keyboardShortcut("s", modifiers: .command)
            if cutling.kind == .image {
                Button("Save as File\u{2026}") { model.saveImageToDisk(cutling) }
            }
            Divider()
            Button("Remove from History", role: .destructive) { model.remove(cutling, isHistory: true) }
                .keyboardShortcut(.delete, modifiers: .command)
        } else {
            Button(cutling.isPinned ? "Unpin" : "Pin") { model.togglePin(cutling) }
                .keyboardShortcut("p", modifiers: [.command, .shift])
            if qualifies {
                Button("Preview") { model.preview(cutling) }
                    .keyboardShortcut("y", modifiers: .command)
            }
            if cutling.kind == .image {
                Button("Save as File\u{2026}") { model.saveImageToDisk(cutling) }
            }
            Divider()
            Button("Edit\u{2026}") { model.edit(cutling) }
                .keyboardShortcut("e", modifiers: .command)
            Button("Duplicate") { model.duplicate(cutling) }
                .keyboardShortcut("d", modifiers: .command)
            Divider()
            Button("Delete", role: .destructive) { model.remove(cutling, isHistory: false) }
                .keyboardShortcut(.delete, modifiers: .command)
        }
    }
}

/// The 30 pt tile at the left of a row: the cutling's colour with its symbol in white, a picture, or a neutral tile for history.
struct PickerTile: View {
    @EnvironmentObject private var store: CutlingStore
    let cutling: Cutling
    let isHistory: Bool
    let isSelected: Bool
    @State private var image: NSImage?

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: MacPickerStyle.Row.tileRadius, style: .continuous) }

    var body: some View {
        Group {
            if cutling.kind == .image, let filename = cutling.imageFilename {
                picture(filename)
            } else if isHistory {
                Image(systemName: HistoryKindCache.symbol(for: cutling))
                    .font(.system(size: MacPickerStyle.Row.glyph))
                    .foregroundStyle(isSelected ? MacPickerStyle.Palette.onAccent : MacPickerStyle.Palette.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(isSelected ? MacPickerStyle.Palette.selTile : MacPickerStyle.Palette.historyTile, in: shape)
            } else {
                coloured(symbol: cutling.icon)
            }
        }
        .frame(width: MacPickerStyle.Row.tile, height: MacPickerStyle.Row.tile)
    }

    private func coloured(symbol: String) -> some View {
        let base = cutling.tintColor
        let dark = cutling.color.map(MacPickerStyle.darkGlyphColors.contains) ?? false
        return Image(systemName: symbol)
            .font(.system(size: MacPickerStyle.Row.glyph, weight: .semibold))
            .foregroundStyle(dark ? MacPickerStyle.Palette.onTileDark : MacPickerStyle.Palette.onTile)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(LinearGradient(colors: [base.mix(with: .white, by: MacPickerStyle.Row.sheen), base], startPoint: .top, endPoint: .bottom), in: shape)
    }

    @ViewBuilder
    private func picture(_ filename: String) -> some View {
        if let image {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: MacPickerStyle.Row.tile, height: MacPickerStyle.Row.tile)
                .background(MacPickerStyle.Palette.paper)
                .clipShape(shape)
                .overlay(shape.strokeBorder(MacPickerStyle.Palette.separator, lineWidth: MacPickerStyle.hairline))
        } else {
            // The file is missing, or still loading: the photo symbol on a tile, as today.
            coloured(symbol: "photo").task(id: filename) { image = store.loadThumbnail(named: filename) }
        }
    }
}

/// The kind a history row names, worked out once per item (never in a row's body) and kept by id.
@MainActor
enum HistoryKindCache {
    private static var kinds: [UUID: HistoryKind] = [:]

    static func kind(for cutling: Cutling) -> HistoryKind {
        if let known = kinds[cutling.id] { return known }
        if kinds.count > 500 { kinds.removeAll() }
        let text = cutling.plainValue
        let kind = HistoryKind.of(text, isImage: cutling.kind == .image, isCode: cutling.kind == .text && TextFormat.looksLikeCode(text))
        kinds[cutling.id] = kind
        return kind
    }

    static func name(for cutling: Cutling) -> String {
        switch kind(for: cutling) {
        case .text: String(localized: "Text")
        case .image: String(localized: "Image")
        case .code: String(localized: "Code")
        case .url: String(localized: "URL")
        case .email: String(localized: "Email")
        case .phone: String(localized: "Phone Number")
        }
    }

    static func symbol(for cutling: Cutling) -> String {
        switch kind(for: cutling) {
        case .text, .image: "doc.on.clipboard"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .url: "link"
        case .email: "envelope"
        case .phone: "phone"
        }
    }
}

/// A group's header: its name, its count, and Clear History on the first day of History.
struct PickerGroupHeader: View {
    let header: PickerHeader
    let armed: Bool
    let onClear: () -> Void
    let tip: (any Tip)?

    var body: some View {
        HStack(alignment: .bottom, spacing: Style.Trailing.gap) {
            Group {
                switch header.title {
                case .key(let key): Text(key)
                case .text(let text): Text(verbatim: text)
                }
            }
            .font(.system(size: Style.Header.font, weight: .semibold))
            .foregroundStyle(Style.Palette.secondary)
            if let count = header.count {
                Text("\(count)")
                    .font(.system(size: Style.Header.font, weight: .medium).monospacedDigit())
                    .foregroundStyle(Style.Palette.tertiary)
            }
            Spacer(minLength: 0)
            if header.hasClear { clearButton }
        }
        .padding(.horizontal, Style.Header.padX)
        .padding(.bottom, Style.Header.padBottom)
        .frame(height: Style.Header.h, alignment: .bottom)
    }

    @ViewBuilder
    private var clearButton: some View {
        let button = Button(action: onClear) {
            if armed {
                Text("Clear History?")
                    .font(.system(size: Style.Header.font, weight: .semibold))
                    .foregroundStyle(Style.Palette.onDanger)
                    .padding(.horizontal, Style.Choice.padX)
                    .padding(.vertical, 2)
                    .background(Style.Palette.danger, in: Capsule())
                    .padding(.bottom, -2)
            } else {
                Text("Clear History")
                    .font(.system(size: Style.Header.font, weight: .medium))
                    .foregroundStyle(Style.Palette.accentText)
            }
        }
        .buttonStyle(.plain)
        if let tip {
            button.popoverTip(tip, arrowEdge: .bottom)
        } else {
            button
        }
    }
}
#endif
