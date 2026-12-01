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
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif
    @State private var searchText = ""
    /// What the sheet opened with, so the iPad's close button can put it back (its check button keeps the change).
    @State private var opened: (icon: String, color: Color?)?
    /// The sheet's top bar height: none on the iPhone Duo's outer screen, where the close button moves to the side column.
    @State private var topInset: CGFloat = 56
    /// The colour card's inner width: Shortcuts fits as many 48 pt wells a row as leave 15 pt between them, six on an
    /// iPhone and eight in the iPad's sheet, spread to fill the row.
    @State private var swatchRowWidth: CGFloat = 364

    init(selectedIcon: Binding<String>, color: Binding<Color>? = nil) {
        _selectedIcon = selectedIcon
        self.color = color
    }

    /// Cutling's own green first, then the system colours in hue order, in rows of six as Shortcuts lays its colours out
    /// (iOS 27.2, measured on iPhone: 48 pt wells, 15 pt apart, rows 76 pt apart); the last well is the system colour
    /// picker, so a colour chosen before stays reachable.
    private static let swatches: [Color] = [
        Cutling.defaultTint, .red, .orange, .yellow, .green,
        .mint, .teal, .cyan, .blue, .indigo,
        .purple, .pink, .brown, .gray,
    ]

    /// As many symbols a row as fit 52 pt each, 60 pt between rows: seven on an iPhone, ten in the iPad's sheet, as
    /// Shortcuts measures.
    private let symbolColumns = [GridItem(.adaptive(minimum: 52), spacing: 0)]
    /// The iPad's form sheet: Shortcuts gives it a title, a check button and the icon on a card of its own.
    private var isRegular: Bool {
        #if os(iOS)
        sizeClass == .regular
        #else
        true
        #endif
    }
    private var tint: Color { color?.wrappedValue ?? Cutling.defaultTint }

    /// The sheet behind the cards: Shortcuts' is a neutral grey (244, 244, 244) in light, not the grouped background's blue-grey.
    private var sheetFill: Color {
        #if os(iOS)
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? .systemGroupedBackground : UIColor(white: 244 / 255, alpha: 1) })
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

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
                    if isRegular { previewCard } else { preview.padding(.bottom, 45) }
                    if let color { colorCard(color) }
                    symbolCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
            #if os(iOS)
            .background(sheetFill)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationTitle(isRegular ? Text("Choose Icon") : Text(verbatim: ""))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        // On the iPad the check keeps the change and the close puts back what the sheet opened with.
                        if isRegular, let opened {
                            selectedIcon = opened.icon
                            if let original = opened.color { color?.wrappedValue = original }
                        }
                        dismiss()
                    } label: { Image(systemName: "xmark") }
                        .accessibilityLabel(Text("Close"))
                        .accessibilityIdentifier("iconPickerClose")
                }
                if isRegular {
                    ToolbarItem(placement: .confirmationAction) {
                        Button { dismiss() } label: { Image(systemName: "checkmark") }
                            .buttonStyle(.borderedProminent)
                            .accessibilityLabel(Text("Done"))
                            .accessibilityIdentifier("iconPickerDone")
                    }
                }
            }
        }
        .onAppear { if opened == nil { opened = (selectedIcon, color?.wrappedValue) } }
        #if os(iOS)
        .presentationDragIndicator(.hidden)
        #endif
        #if os(macOS)
        .frame(minWidth: 360, idealWidth: 420, minHeight: 400, idealHeight: 560)
        #endif
    }

    /// The icon as it will look: its symbol, white, on its colour, glowing in its colour, as Shortcuts shows it (90 pt,
    /// 65 pt above the colours).
    private var preview: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(tint.gradient)
            .frame(width: 90, height: 90)
            .overlay(Image(systemName: selectedIcon).symbolVariant(.fill).font(.system(size: 44, weight: .medium)).foregroundStyle(.white))
            // A tight glow of the icon's colour, as Shortcuts lights its icon (about 7 pt round it before it fades).
            .shadow(color: tint.opacity(0.45), radius: 14, y: 4)
            // 53 pt under the sheet's top when no top bar holds the close button (measured on the Duo), 8 pt under the bar.
            .padding(.top, max(8, 53 - topInset))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Icon"))
            .accessibilityIdentifier("iconPreview")
    }

    /// The iPad's preview, as Shortcuts lays it: the icon at 68 pt, no halo, alone on a white card 180 pt tall.
    private var previewCard: some View {
        RoundedRectangle(cornerRadius: 15, style: .continuous)
            .fill(tint.gradient)
            .frame(width: 68, height: 68)
            .overlay(Image(systemName: selectedIcon).symbolVariant(.fill).font(.system(size: 34, weight: .medium)).foregroundStyle(.white))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Icon"))
            .accessibilityIdentifier("iconPreview")
            .frame(maxWidth: .infinity, minHeight: 180)
            .background(cardFill, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func colorCard(_ color: Binding<Color>) -> some View {
        // As many 48 pt wells as leave at least 14 pt between them (Shortcuts: 6 on iPhone, 5 on the Duo's outer screen,
        // 8 in the iPad's sheet), spread to fill the row.
        let perRow = max(1, Int((swatchRowWidth + 14) / 62))
        let gap = perRow > 1 ? (swatchRowWidth - CGFloat(perRow) * 48) / CGFloat(perRow - 1) : 0
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(48), spacing: gap), count: perRow), spacing: 28) {
            ForEach(Array(Self.swatches.enumerated()), id: \.offset) { _, swatch in
                let chosen = Cutling.hexString(from: swatch) == Cutling.hexString(from: color.wrappedValue)
                Button { color.wrappedValue = swatch } label: {
                    Circle().fill(swatch.gradient)
                        .frame(width: 48, height: 48)
                        .overlay(Circle().strokeBorder(chosen ? Color.accentColor : .clear, lineWidth: 3).padding(-5))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
            ColorPicker(selection: color, supportsOpacity: false) { Text("Other Color") }
                .labelsHidden()
                .scaleEffect(1.7)
                .frame(width: 48, height: 48)
        }
        .padding(.vertical, 21)
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width - 44 } action: { swatchRowWidth = max(48, $0) }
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
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func symbols(_ entries: [SFSymbolEntry]) -> some View {
        LazyVGrid(columns: symbolColumns, spacing: 6) {
            ForEach(entries) { entry in
                let chosen = selectedIcon == entry.name
                Button { selectedIcon = entry.name } label: {
                    // Filled and system grey, about 28 pt, as Shortcuts draws its symbols.
                    Image(systemName: entry.name)
                        .symbolVariant(.fill)
                        .font(.system(size: 26))
                        .foregroundStyle(chosen ? AnyShapeStyle(.white) : AnyShapeStyle(Color.gray))
                        .frame(maxWidth: .infinity, minHeight: 54)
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
