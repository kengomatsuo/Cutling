//
//  IconPickerView.swift
//  Cutling
//
//  Choose Icon, laid out as Shortcuts lays out its own (iOS 27): a close button, the icon large on its colour with a
//  glow, the colours as a grid of swatches in one card, then Search Symbols and every category of symbols in another,
//  one scroll. Picking a colour or a symbol changes the preview at once and the sheet stays open. Without a colour
//  binding (the Share extension's cards have no colour) only the symbols show.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI

struct IconPickerView: View {
    @Binding var selectedIcon: String
    var color: Binding<Color>?
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    init(selectedIcon: Binding<String>, color: Binding<Color>? = nil) {
        _selectedIcon = selectedIcon
        self.color = color
    }

    /// Cutling's own green first, then the system colours in hue order, three rows of five as Shortcuts has; the last
    /// well is the system colour picker, so a colour chosen before stays reachable.
    private static let swatches: [Color] = [
        Cutling.defaultTint, .red, .orange, .yellow, .green,
        .mint, .teal, .cyan, .blue, .indigo,
        .purple, .pink, .brown, .gray,
    ]

    private let symbolColumns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 6)
    private var tint: Color { color?.wrappedValue ?? Cutling.defaultTint }

    /// The cards stand on the sheet as grouped sections do: white on grey in light, raised grey on black in dark.
    private var cardFill: Color {
        #if os(iOS)
        Color(uiColor: .secondarySystemGroupedBackground)
        #else
        Color(nsColor: .controlBackgroundColor)
        #endif
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    preview
                    if let color { colorCard(color) }
                    symbolCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
            #if os(iOS)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel(Text("Close"))
                        .accessibilityIdentifier("iconPickerClose")
                }
            }
        }
        #if os(iOS)
        .presentationDragIndicator(.hidden)
        #endif
        #if os(macOS)
        .frame(minWidth: 360, idealWidth: 420, minHeight: 400, idealHeight: 560)
        #endif
    }

    /// The icon as it will look: its symbol, white, on its colour, with the colour's glow behind, as Shortcuts shows it.
    private var preview: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(tint.gradient)
            .frame(width: 104, height: 104)
            .overlay(Image(systemName: selectedIcon).font(.system(size: 50, weight: .medium)).foregroundStyle(.white))
            .shadow(color: tint.opacity(0.45), radius: 28)
            .padding(.top, 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Icon"))
            .accessibilityIdentifier("iconPreview")
    }

    private func colorCard(_ color: Binding<Color>) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 14) {
            ForEach(Array(Self.swatches.enumerated()), id: \.offset) { _, swatch in
                let chosen = Cutling.hexString(from: swatch) == Cutling.hexString(from: color.wrappedValue)
                Button { color.wrappedValue = swatch } label: {
                    Circle().fill(swatch.gradient)
                        .frame(width: 54, height: 54)
                        .padding(5)
                        .overlay(Circle().strokeBorder(chosen ? Color.accentColor : .clear, lineWidth: 3))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
            ColorPicker(selection: color, supportsOpacity: false) { Text("Other Color") }
                .labelsHidden()
                .scaleEffect(1.9)
                .frame(width: 64, height: 64)
        }
        .padding(16)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var symbolCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search Symbols", text: $searchText)
                    .accessibilityIdentifier("iconSearch")
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    #endif
                if !searchText.isEmpty {
                    Button { searchText = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Clear text"))
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(.fill.tertiary, in: Capsule())

            if searchText.isEmpty {
                ForEach(SFSymbolCatalog.Category.allCases) { category in
                    Text(LocalizedStringKey(category.rawValue)).font(.title3.weight(.semibold))
                    symbols(category.entries)
                }
            } else {
                let found = SFSymbolCatalog.search(searchText)
                if found.isEmpty {
                    ContentUnavailableView.search(text: searchText).frame(maxWidth: .infinity)
                } else {
                    symbols(found)
                }
            }
        }
        .padding(16)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func symbols(_ entries: [SFSymbolEntry]) -> some View {
        LazyVGrid(columns: symbolColumns, spacing: 6) {
            ForEach(entries) { entry in
                let chosen = selectedIcon == entry.name
                Button { selectedIcon = entry.name } label: {
                    Image(systemName: entry.name)
                        .font(.system(size: 24))
                        .foregroundStyle(chosen ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(chosen ? tint : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(entry.name)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
    }
}
