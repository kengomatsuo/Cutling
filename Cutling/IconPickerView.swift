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
    /// The search field has the keyboard.
    @State private var searchFocused = false
    /// Searching, as Shortcuts shows it: while the field is focused or holds words, the colours step aside, the symbols'
    /// card rises under the icon, and a round × beside the field ends the search (filmed on iOS 27.2).
    private var searching: Bool { searchShown }
    /// Set in its own animated transaction, apart from the keyboard: ended in the same pass as the keyboard hid, the layout
    /// snapped back between two frames while only the x faded (filmed, iOS 27.2).
    @State private var searchShown = false
    /// The large icon has scrolled under the top bar: Shortcuts then shows the icon small in the bar's middle.
    @State private var iconInBar = false
    /// The sheet's top bar height: none on the iPhone Duo's outer screen, where the close button moves to the side column.
    @State private var topInset: CGFloat = 56
    /// The colour card's inner width, which sets how many wells a row holds.
    @State private var swatchRowWidth: CGFloat = 364

    init(selectedIcon: Binding<String>, color: Binding<Color>? = nil) {
        _selectedIcon = selectedIcon
        self.color = color
    }

    /// Shortcuts' fifteen colours, in its order, each read at its well's base from its Choose Icon (iOS 27.2); it offers
    /// no colour wheel, and a card keeps a colour it already has.
    private static let swatches: [Color] = [
        "fa5665", "ff7d5d", "f7a246", "fab801", "38c554",
        "01cba7", "01aff6", "1281ff", "3c5dbe", "804cbe",
        "b671e2", "f583d2", "7f8994", "89a38e", "a78a6a",
    ].compactMap { Cutling.color(fromHex: $0) }

    /// Shortcuts' fill for a colour: the colour mixed with 11.5 % white at the top, the colour itself at the bottom, a
    /// straight line between (measured on its wells and its icon; SwiftUI's `.gradient` shifts it about twice as far).
    static func fill(_ color: Color) -> LinearGradient {
        let c = color.resolve(in: EnvironmentValues())
        let lift: Float = 0.115
        let top = Color(red: Double(c.red + (1 - c.red) * lift), green: Double(c.green + (1 - c.green) * lift),
                        blue: Double(c.blue + (1 - c.blue) * lift))
        return LinearGradient(colors: [top, color], startPoint: .top, endPoint: .bottom)
    }

    /// Shortcuts draws its symbols in iOS's system grey (142, 142, 147 in light), lighter than SwiftUI's `gray`.
    #if os(iOS)
    private static let symbolGrey = Color(uiColor: .systemGray)
    #else
    private static let symbolGrey = Color(nsColor: .systemGray)
    #endif
    /// The symbol card's inner width, which sets how many symbols a row holds.
    @State private var symbolRowWidth: CGFloat = 384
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
            // The sheet's width sets each card's columns. A GeometryReader takes the width it is offered, never its content's:
            // measured on the scroll view or the cards, the columns kept the screen's width the iPad's sheet first laid out at.
            GeometryReader { sheet in
            ScrollView {
                VStack(spacing: 16) {
                    // 65 pt from the icon to the colours under a top bar, 35 pt where the close button sits in the side
                    // column (the iPhone Duo's outer screen), as Shortcuts measures on each.
                    preview.padding(.bottom, topInset > 30 ? 48 : 18)
                    // Shortcuts blurs its colours away as the symbols rise into their place, with no scaling (filmed, iOS 27.2).
                    if let color, !searching { colorCard(color).transition(.modifier(active: BlurFade(amount: 1), identity: BlurFade(amount: 0))) }
                    symbolCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                // Shortcuts' field rises to just under the icon fast at first and slowing with no overshoot, halfway in 85 ms
                // and settled by 0.42 s (iPhone 18 Pro Max, iOS 27.2, frame by frame); a 0.42 s spring here reached halfway
                // 15 ms later and settled 0.1 s later.
                .animation(.smooth(duration: 0.36), value: searching)
                .onChange(of: searchFocused) { _, focused in
                    if focused || !searchText.isEmpty { withAnimation(.smooth(duration: 0.36)) { searchShown = focused || !searchText.isEmpty } }
                }
                .onChange(of: searchText) { _, text in
                    if !text.isEmpty, !searchShown { withAnimation(.smooth(duration: 0.36)) { searchShown = true } }
                }
            }
            .scrollDismissesKeyboard(.immediately)
            // Shortcuts' top edge is iOS 26's soft scroll edge: content fades under the close button with no band, where
            // the hard style drew a lighter strip with a line under it (filmed while searching, iOS 27.2).
            .modifier(SoftTopEdge())
            .onChange(of: sheet.size.width, initial: true) { _, width in
                swatchRowWidth = max(48, width - 32 - 44)
                symbolRowWidth = max(50, width - 32 - 24)
            }
            }
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
            #if os(iOS)
            .background(sheetFill)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                // Once the large icon has scrolled away, the icon sits small in the middle of the bar, as in Shortcuts
                // (26.7 pt, level with the close button).
                ToolbarItem(placement: .principal) {
                    iconTile(side: 26.7, corner: 7, glyph: 13)
                        .opacity(iconInBar ? 1 : 0)
                        .animation(.easeOut(duration: 0.2), value: iconInBar)
                        .accessibilityHidden(!iconInBar)
                }
                // Shortcuts' sheet has only a close button, on iPhone and iPad alike; a pick shows at once.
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

    /// The icon as it will look: its symbol, white, on its colour, glowing in its colour, as Shortcuts shows it (90 pt,
    /// 65 pt above the colours).
    /// The icon as a tile: its symbol, white, on Shortcuts' fill of its colour.
    private func iconTile(side: CGFloat, corner: CGFloat, glyph: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .fill(Self.fill(tint))
            .frame(width: side, height: side)
            .overlay(Image(systemName: selectedIcon).symbolVariant(.fill).font(.system(size: glyph, weight: .medium)).foregroundStyle(.white))
    }

    private var preview: some View {
        // 89 pt with Shortcuts' corner (22.5 pt), measured on iPhone against its icon.
        iconTile(side: 89, corner: 22.5, glyph: 44)
            // A wide soft glow of the icon's colour, as Shortcuts lights its icon.
            // Shortcuts' reaches 32 pt past the icon on iPhone (measured with the same grey on both).
            .shadow(color: tint.opacity(0.32), radius: 25, y: 4)
            .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).maxY < 0 } action: { iconInBar = $0 }
            // 53 pt under the sheet's top when no top bar holds the close button (measured on the Duo), 8 pt under the bar.
            .padding(.top, max(8, 53 - topInset))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Icon"))
            .accessibilityIdentifier("iconPreview")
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
                    Circle().fill(Self.fill(swatch))
                        .frame(width: 48, height: 48)
                        .overlay(Circle().strokeBorder(chosen ? Color.accentColor : .clear, lineWidth: 3).padding(-5))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    /// Gaps measured on Shortcuts (iPhone, iOS 27.2): a section title's ink 26 pt under the field, its symbols' row
    /// 7 pt under the title, and the next title after a section's last row.
    private var symbolCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            #if os(iOS)
            // iOS's own search field: its magnifier, placeholder and clear button.
            // Shortcuts' field (iPhone 18 Pro Max, iOS 27.2): 32 to 408 at rest; searching, 32 to 350 with its x at 360 to 404.
            HStack(spacing: 10) {
                SystemSearchField(text: $searchText, focused: $searchFocused, placeholder: String(localized: "Search Symbols"))
                    .frame(height: 44)
                if searching {
                    // Shortcuts' end-search button: a 44 pt circle of the field's fill with an x, which clears the words and
                    // puts the keyboard away.
                    Button {
                        // In the same motion as the way in: Shortcuts slides its field back down over 0.4 s, where this
                        // jumped there between two frames (filmed, iOS 27.2).
                        withAnimation(.smooth(duration: 0.36)) {
                            searchText = ""
                            searchShown = false
                        }
                        // The keyboard goes on the next turn, once the layout's motion has begun.
                        DispatchQueue.main.async { searchFocused = false }
                    } label: {
                        Image(systemName: "xmark").font(.system(size: 17, weight: .medium)).foregroundStyle(.primary)
                            .frame(width: 44, height: 44)
                            .background(Color(uiColor: .tertiarySystemFill), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Cancel"))
                    .accessibilityIdentifier("iconSearchCancel")
                    // Fades in at full size as the field narrows, as Shortcuts' does.
                    .transition(.opacity)
                }
            }
            .padding(.leading, 4)
            .padding(.trailing, searching ? 8 : 4)
            .padding(.bottom, 21)
            #else
            TextField("Search Symbols", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("iconSearch")
            #endif

            if searchText.isEmpty {
                ForEach(ShortcutsSymbolCatalog.sections) { section in
                    // In line with the first symbol's glyph, 18 pt inside the card, as Shortcuts sets its section titles.
                    Text(section.title).font(.title3.weight(.semibold)).padding(.leading, 6).padding(.bottom, 8)
                    symbols(section.symbols).padding(.bottom, 20)
                }
            } else {
                let found = ShortcutsSymbolCatalog.search(searchText)
                if found.isEmpty {
                    ContentUnavailableView.search(text: searchText).frame(maxWidth: .infinity)
                } else {
                    symbols(found)
                }
            }
        }
        .padding(.top, 13)
        .padding(.bottom, 16)
        .padding(.horizontal, 12)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    /// Shortcuts' symbol grid: 50 pt cells, as many a row as leave 2 pt between them (seven on an iPhone, ten in the
    /// iPad's sheet), spread to fill the row, rows 58 pt apart.
    private func symbols(_ entries: [ShortcutsSymbol]) -> some View {
        let perRow = max(1, Int((symbolRowWidth + 2) / 52))
        let gap = perRow > 1 ? (symbolRowWidth - CGFloat(perRow) * 50) / CGFloat(perRow - 1) : 0
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(50), spacing: gap), count: perRow), spacing: 8) {
            ForEach(entries) { entry in
                let chosen = selectedIcon == entry.id
                Button { selectedIcon = entry.id } label: {
                    // The exact symbol Shortcuts shows, system grey: the names are Shortcuts' own (filled where its are),
                    // and SF Symbols draws a watch's or laptop's screen lighter by itself. Forcing the fill variant breaks that.
                    Image(systemName: entry.id)
                        .font(.system(size: 27))
                        .foregroundStyle(chosen ? AnyShapeStyle(.white) : AnyShapeStyle(Self.symbolGrey))
                        .frame(width: 50, height: 50)
                        .background(chosen ? tint : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // VoiceOver reads iOS's own name for the symbol, in the reader's language; tests find it by its name.
                .accessibilityIdentifier(entry.id)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
    }
}

/// iOS 26's soft scroll edge at the top; earlier systems keep their own bar.
private struct SoftTopEdge: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, macOS 26, *) { content.scrollEdgeEffectStyle(.soft, for: .top) } else { content }
    }
}

/// The colours' way out while searching: blurred and faded together, as Shortcuts lets its colour card go.
private struct BlurFade: ViewModifier {
    let amount: CGFloat
    func body(content: Content) -> some View { content.blur(radius: 12 * amount).opacity(1 - amount) }
}

#if os(iOS)
/// UIKit's search field in SwiftUI, sized and filled as Shortcuts' Search Symbols measures (iOS 27.2): a 44 pt grey
/// capsule of the system's tertiary fill, with the system's magnifier, placeholder, clear button and keyboard behaviour.
/// UISearchBar would add its own margins and fix the field at 36 pt.
private struct SystemSearchField: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    let placeholder: String

    func makeUIView(context: Context) -> UISearchTextField {
        let field = UISearchTextField()
        // Shortcuts' placeholder is the secondary label grey, and its magnifier full black at medium weight.
        field.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: UIColor.secondaryLabel])
        if let glass = field.leftView as? UIImageView {
            glass.tintColor = .label
            glass.preferredSymbolConfiguration = UIImage.SymbolConfiguration(weight: .medium)
        }
        field.borderStyle = .none
        field.backgroundColor = .tertiarySystemFill
        field.layer.cornerRadius = 22
        field.layer.cornerCurve = .continuous
        field.clipsToBounds = true
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.returnKeyType = .search
        // The Search key stays grey until there is something to search for, as on Shortcuts' keyboard.
        field.enablesReturnKeyAutomatically = true
        field.accessibilityIdentifier = "iconSearch"
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateUIView(_ field: UISearchTextField, context: Context) {
        if field.text != text { field.text = text }
        if !focused, field.isFirstResponder { field.resignFirstResponder() }
    }

    func makeCoordinator() -> Coordinator { Coordinator(text: $text, focused: $focused) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        let text: Binding<String>
        let focused: Binding<Bool>
        init(text: Binding<String>, focused: Binding<Bool>) { self.text = text; self.focused = focused }
        func textFieldDidBeginEditing(_ field: UITextField) { withAnimation(.smooth(duration: 0.36)) { focused.wrappedValue = true } }
        func textFieldDidEndEditing(_ field: UITextField) { withAnimation(.smooth(duration: 0.36)) { focused.wrappedValue = false } }
        @objc func changed(_ field: UITextField) { text.wrappedValue = field.text ?? "" }
        /// The keyboard's Search key closes the keyboard and keeps the results, as in Shortcuts.
        func textFieldShouldReturn(_ field: UITextField) -> Bool { field.resignFirstResponder(); return true }
    }
}
#endif

#if os(iOS)
/// Choose Icon as people see it: a sheet over the grid, for comparing with Shortcuts' screens.
#Preview("Choose Icon sheet") {
    Color(uiColor: .systemGroupedBackground)
        .ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            // Shortcuts' reference state: its grey, a stack of squares, the grey well chosen.
            IconPickerView(selectedIcon: .constant("square.stack.3d.up.fill"), color: .constant(Cutling.color(fromHex: "7f8994") ?? .gray))
        }
}
#endif
