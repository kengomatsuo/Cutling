//
//  MacEditorParts.swift
//  Cutling: the parts of the Mac cutling editor that are not the iPhone's: the tile that opens one popover for colour and icon.
//

#if os(macOS)
import SwiftUI
import AppKit

/// The cutling's tile as the button that changes its icon and colour: one popover holds both, so a visit sets both.
struct MacIconTileButton: View {
    @Binding var icon: String
    @Binding var color: Color
    let onPickedIcon: () -> Void
    @State private var shown = false

    private var tileDark: Bool {
        Cutling.paletteKeys.contains { key in Cutling.palette[key] == color && MacPickerStyle.darkGlyphColors.contains(key) }
    }

    var body: some View {
        Button { shown = true } label: {
            MacTile(symbol: icon, tint: color, size: .editor, darkGlyph: tileDark)
                .shadow(color: .black.opacity(0.16), radius: 1, y: 1)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(MacPickerStyle.Palette.label)
                        .frame(width: 16, height: 16)
                        .background(MacPickerStyle.Palette.thumb, in: Circle())
                        .shadow(color: .black.opacity(0.18), radius: 1, y: 0.5)
                        .offset(x: 4, y: 4)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Change Icon")
        .popover(isPresented: $shown, arrowEdge: .bottom) {
            MacIconColourPopover(icon: $icon, color: $color, onPickedIcon: onPickedIcon)
        }
    }
}

/// Colours on top (the default and the twelve named, and a wheel for any colour), then search, eight categories and the grid.
private struct MacIconColourPopover: View {
    @Binding var icon: String
    @Binding var color: Color
    let onPickedIcon: () -> Void
    @State private var search = ""
    @State private var category: SFSymbolCatalog.Category = .objects

    private let columns = Array(repeating: GridItem(.fixed(36), spacing: 4.6), count: 7)

    private var entries: [SFSymbolEntry] { search.isEmpty ? category.entries : SFSymbolCatalog.search(search) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Color").font(.system(size: 12, weight: .semibold)).foregroundStyle(MacPickerStyle.Palette.secondary)
            HStack(spacing: 8) {
                swatch(Cutling.defaultTint, isOn: color == Cutling.defaultTint) { color = Cutling.defaultTint }
                ForEach(Cutling.paletteKeys, id: \.self) { key in
                    if let tint = Cutling.palette[key] { swatch(tint, isOn: color == tint) { color = tint } }
                }
                ZStack {
                    Circle().fill(AngularGradient(colors: [.red, .orange, .yellow, .green, .cyan, .indigo, .pink, .red], center: .center))
                    ColorPicker("", selection: $color, supportsOpacity: false).labelsHidden().opacity(0.02)
                }
                .frame(width: 20, height: 20)
            }
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 12)).foregroundStyle(MacPickerStyle.Palette.secondary)
                TextField("Search icons", text: $search).textFieldStyle(.plain).font(.system(size: 13))
            }
            .padding(.horizontal, 10).frame(height: 28)
            .background(MacPickerStyle.Palette.control, in: Capsule())
            if search.isEmpty {
                HStack(spacing: 2) {
                    ForEach(SFSymbolCatalog.Category.allCases) { item in
                        Button { category = item } label: {
                            Image(systemName: item.icon).font(.system(size: 13))
                                .frame(maxWidth: .infinity).frame(height: 24)
                                .background(category == item ? MacPickerStyle.Palette.thumb : .clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.rawValue)
                    }
                }
            }
            ScrollView {
                if entries.isEmpty {
                    ContentUnavailableView.search(text: search)
                } else {
                    LazyVGrid(columns: columns, spacing: 4.6) {
                        ForEach(entries) { entry in
                            let on = icon == entry.name
                            Button { icon = entry.name; onPickedIcon() } label: {
                                Image(systemName: entry.name).font(.system(size: 17))
                                    .frame(width: 36, height: 36)
                                    .foregroundStyle(on ? MacPickerStyle.Palette.onAccent : MacPickerStyle.Palette.label)
                                    .background(on ? MacPickerStyle.Palette.accent : .clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(entry.name)
                        }
                    }
                }
            }
            .frame(height: 220)
        }
        .padding(12)
        .frame(width: 316)
    }

    private func swatch(_ tint: Color, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle().fill(tint).frame(width: 20, height: 20)
                .overlay { if isOn { Circle().strokeBorder(MacPickerStyle.Palette.label, lineWidth: 2).padding(-4) } }
        }
        .buttonStyle(.plain)
    }
}
#endif
